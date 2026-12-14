import Foundation
@testable import StrandAnalytics
import WhoopProtocol
import WhoopStore

/// Synthetic isolation of the edit writer. No personal data and no manual change to the stored vitals.
@main
struct EditProbe {
    static func main() async throws {
        let start = 22 * 3600, end = start + 8 * 3600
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
        let original = CachedSleepSession(startTs: start, endTs: end, efficiency: 1,
            restingHr: SleepStager.sessionRestingHR(start: start, end: end, hr: hr),
            avgHrv: SleepStager.sessionAvgHRV(start: start, end: end, rr: rr), stagesJSON: "[]")
        for (name, a, b) in [("control", start, end), ("onset", start+3600, end),
                              ("wake", start, end-3600), ("both", start+3600, end-3600)] {
            let db = try await WhoopStore.inMemory()
            let id = "fixture-noop"
            try await db.upsertSleepSessions([original], deviceId: id)
            try await db.applySleepEdit(deviceId: id, detectedStartTs: start, newStartTs: a,
                                        newEndTs: b, stagesJSON: "[]")
            let rows = try await db.sleepSessions(deviceId: id, from: 0, to: end+1, limit: 3)
            guard rows.count == 1, let row = rows.first, row.startTs == start, row.userEdited,
                  row.effectiveStartTs == a, row.endTs == b, let r = row.restingHr, let h = row.avgHrv,
                  let targetR = SleepStager.sessionRestingHR(start: a, end: b, hr: hr),
                  let targetH = SleepStager.sessionAvgHRV(start: a, end: b, rr: rr) else {
                throw CocoaError(.coderReadCorrupt)
            }
            print(name, "HRV stored/fresh", h, targetH, "RHR stored/fresh", r, targetR,
                  r == targetR && abs(h-targetH) < 0.001 ? "consistent" : "mismatch")
        }
    }
}
