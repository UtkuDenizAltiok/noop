import Foundation
@testable import StrandAnalytics
import WhoopProtocol
import WhoopStore

/// A controlled edit, followed by two writes and a comparison with an independently clipped signal.
@main
struct EditProbe {
    static func main() async throws {
        let start = 1768514400  // 2026-01-15 22:00 UTC
        let end = start + 8 * 3600
        var hr: [HRSample] = [], rr: [RRInterval] = []
        var ms = start * 1000
        for t in start..<end {
            let early = t < start + 3600, late = t >= end - 3600
            let rate = early ? 50 : late ? 60 : 75
            let swing = early ? 30 : late ? 20 : 10
            hr.append(HRSample(ts: t, bpm: rate))
            while ms < (t + 1) * 1000 {
                let v = 60000 / rate + (rr.count.isMultiple(of: 2) ? swing : -swing)
                rr.append(RRInterval(ts: ms / 1000, rrMs: v, srcChannel: .whoop5Historical))
                ms += v
            }
        }
        func stages(_ a: Int, _ b: Int) throws -> String {
            String(decoding: try JSONEncoder().encode([StageSegment(start: a, end: b, stage: "light")]), as: UTF8.self)
        }
        let day = AnalyticsEngine.dayString(end, offsetSec: 0)
        let clippedInputs = CommandLine.arguments.contains("--clipped-inputs")
        print(clippedInputs ? "Diagnostic with clipped input at both writers" : "Current writer inputs")
        func daily(_ key: String, _ minutes: Double, _ r: Int?, _ h: Double?) -> DailyMetric {
            DailyMetric(day: key, totalSleepMin: minutes, efficiency: 1, deepMin: 0, remMin: 0,
                        lightMin: minutes, disturbances: 0, restingHr: r, avgHrv: h, recovery: nil,
                        strain: nil, exerciseCount: nil)
        }
        let history = (1...15).map { i in
            daily(String(format: "2026-01-%02d", i), 480, 58 + i % 5, Double(20 + i % 9))
        }
        func baseline(_ rows: [DailyMetric]) -> ChargeBaselines.Resolved {
            ChargeBaselines.resolve(imported: [], own: rows, anchorDay: rows.last!.day,
                                    hrvEpoch: 0, recoveryEpoch: 0)
        }
        let seed = baseline(history)
        let fixed = AnalyticsEngine.ProfileBaselines(hrv: seed.hrv, restingHR: seed.restingHR)
        func score(_ row: DailyMetric) -> DailyMetric {
            EngineProbe.recomputeRecoveryDaily(row, nightlySkinTempC: nil, baselines: fixed)
        }
        var mismatches = 0
        let original = CachedSleepSession(startTs: start, endTs: end, efficiency: 1,
            restingHr: SleepStager.sessionRestingHR(start: start, end: end, hr: hr),
            avgHrv: SleepStager.sessionAvgHRV(start: start, end: end, rr: rr), stagesJSON: try stages(start, end))
        for (name, a, b) in [("control", start, end), ("onset", start+3600, end),
                              ("wake", start, end-3600), ("both", start+3600, end-3600)] {
            let db = try await WhoopStore.inMemory()
            let id = "fixture-noop"
            try await db.upsertSleepSessions([original], deviceId: id)
            try await db.applySleepEdit(deviceId: id, detectedStartTs: start, newStartTs: a,
                                        newEndTs: b, stagesJSON: try stages(a, b))
            let rows = try await db.sleepSessions(deviceId: id, from: 0, to: end+1, limit: 3)
            guard rows.count == 1, let row = rows.first, row.startTs == start, row.userEdited,
                  row.effectiveStartTs == a, row.endTs == b, row.restingHr == nil, row.avgHrv == nil,
                  let targetR = SleepStager.sessionRestingHR(start: a, end: b, hr: hr),
                  let targetH = SleepStager.sessionAvgHRV(start: a, end: b, rr: rr) else {
                throw CocoaError(.coderReadCorrupt)
            }
            print(name, "fresh HRV", targetH, "RHR", targetR)
            let minutes = Double(b-a) / 60
            let reference = score(daily(day, minutes, targetR, targetH))
            let input = SleepSession(start: start, end: end, efficiency: 1,
                stages: AnalyticsEngine.decodeStages(original.stagesJSON),
                restingHR: original.restingHr, avgHRV: original.avgHrv)
            for pass in 1...2 {
                let current = try await db.sleepSessions(deviceId: id, from: 0, to: end+1, limit: 3)
                guard let edited = current.first, current.count == 1 else { throw CocoaError(.coderReadCorrupt) }
                let pulse = clippedInputs ? hr.filter { $0.ts >= a && $0.ts < b } : hr
                let beats = clippedInputs ? rr.filter { $0.ts >= a && $0.ts < b } : rr
                let analyzed = AnalyticsEngine.analyzeDay(day: day, hr: pulse, rr: beats, profile: UserProfile(),
                    tzOffsetSeconds: 0, providedSleep: [input], correctedSleep: [edited])
                guard let fresh = analyzed.cachedSleep.first, fresh.startTs == a, fresh.endTs == b else {
                    throw CocoaError(.coderReadCorrupt)
                }
                let adjusted = EngineProbe().sleepEditedDaily(analyzed.daily, detected: analyzed.cachedSleep,
                    editsByStart: [a: edited], habitualMidsleepSec: nil)
                let scored = score(adjusted)
                try await db.persistComputedScores(dailyMetrics: [scored], metricPoints: [], provenance: [],
                                                   deviceId: id, from: day, to: day)
                try await db.updateEditedSleepVitals(deviceId: id, detectedStartTs: start,
                    start: a, end: b, efficiency: fresh.efficiency,
                    restingHr: fresh.restingHr, avgHrv: fresh.avgHrv)
                let saved = try await db.dailyMetrics(deviceId: id, from: day, to: day)
                let after = try await db.sleepSessions(deviceId: id, from: 0, to: end+1, limit: 3)
                guard after.count == 1, after.first?.effectiveStartTs == a, after.first?.endTs == b,
                      after.first?.stagesJSON == row.stagesJSON, let result = saved.first, saved.count == 1,
                      result.totalSleepMin == minutes, let actual = result.recovery,
                      let expected = reference.recovery else { throw CocoaError(.coderReadCorrupt) }
                let observed = baseline(history + saved)
                let desired = baseline(history + [reference])
                let agrees = result.avgHrv == reference.avgHrv && result.restingHr == reference.restingHr
                    && observed.hrvHistory == desired.hrvHistory && observed.restingHRHistory == desired.restingHRHistory
                    && after.first?.avgHrv == reference.avgHrv && after.first?.restingHr == reference.restingHr
                    && actual == expected
                if !agrees { mismatches += 1 }
                print(name, "pass", pass, "minutes", minutes, "Charge stored/reference", actual, expected,
                      "HRV baseline equal", observed.hrv == desired.hrv,
                      "pulse baseline equal", observed.restingHR == desired.restingHR)
                if name == "control" && !agrees { throw CocoaError(.coderReadCorrupt) }
            }
        }
        print("Disagreements across eight passes", mismatches)
        if (clippedInputs || CommandLine.arguments.contains("--require-consistent")) && mismatches > 0 { exit(1) }
    }
}
