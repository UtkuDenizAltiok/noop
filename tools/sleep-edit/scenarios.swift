import Foundation
@testable import StrandAnalytics
import WhoopProtocol
import WhoopStore

/// Compare the app's post-analysis edit substitution with a fixed, changed time window.
/// Synthetic stage boundaries are supplied explicitly. This is not a detection-accuracy test.
@main
struct Scenarios {
    enum Failure: Error { case setup, comparison, source, changedBounds }

    static func main() async {
        do { try await run() }
        catch { print("Scenario failed:", error); exit(1) }
    }

    static func run() async throws {
        let start = 1768514400, end = start + 8 * 3600, a = start + 3600, b = end - 3600
        let day = AnalyticsEngine.dayString(end, offsetSec: 0)
        let nap = end + 8 * 3600, napEnd = nap + 1800
        func block(_ lo: Int, _ hi: Int) -> SleepSession {
            SleepSession(start: lo, end: hi, efficiency: 1,
                stages: [StageSegment(start: lo, end: hi, stage: "light")], restingHR: nil, avgHRV: nil)
        }
        let hr = stride(from: start, to: end, by: 10).map {
            HRSample(ts: $0, bpm: $0 < a ? 52 : 60)
        } + stride(from: nap, to: napEnd, by: 10).map { HRSample(ts: $0, bpm: 65) }
        func beats(_ lo: Int, _ hi: Int, swing: Int) -> [RRInterval] {
            (lo..<hi).map { t in
                RRInterval(ts: t, rrMs: 1000 + (t.isMultiple(of: 2) ? swing : -swing),
                           srcChannel: .whoop5Historical)
            }
        }
        // Identical pulse stream in both arms. Vary only beat availability and timing.
        let prior = beats(start, a, swing: 28)
        let interior = beats(a, b, swing: 10)
        let napBeats = beats(nap, napEnd, swing: 30)
        let stages = String(decoding: try JSONEncoder().encode(block(a, b).stages), as: UTF8.self)
        let id = "fixture-noop", vendor = "import-fixture"
        let db = try await WhoopStore.inMemory()
        let imported = CachedSleepSession(startTs: start, endTs: end, efficiency: 0.91, restingHr: 57,
                                         avgHrv: 44, stagesJSON: nil)
        try await db.upsertSleepSessions([imported], deviceId: vendor)
        func stored(_ owner: String) async throws -> CachedSleepSession {
            let rows = try await db.sleepSessions(deviceId: owner, from: start, to: end, limit: 3)
            guard rows.count == 1, let row = rows.first else { throw Failure.setup }
            return row
        }
        let untouched = try await stored(vendor)
        func same(_ x: Double?, _ y: Double?) -> Bool {
            if let x, let y { return abs(x - y) < 0.001 }
            return x == y
        }
        func ms(_ v: Double?) -> String { v.map { String(format: "%.2f", $0) } ?? "missing" }
        var mismatches = 0
        let strict = CommandLine.arguments.contains("--require-consistent")
        let trials = [("edges only", prior, false), ("late interior", prior + interior, false),
                      ("repeat after sync", prior + interior, false),
                      ("with nap", prior + interior + napBeats, true), ("nap and sparse night", prior + napBeats, true)]
        for (index, trial) in trials.enumerated() {
            let (label, rr, hasNap) = trial
            func analyze(_ lo: Int, _ hi: Int, _ edits: [CachedSleepSession] = []) -> AnalyticsEngine.DayResult {
                let windows = [block(lo, hi)] + (hasNap ? [block(nap, napEnd)] : [])
                return AnalyticsEngine.analyzeDay(day: day, hr: hr, rr: rr, profile: UserProfile(),
                    tzOffsetSeconds: 0, providedSleep: windows, correctedSleep: edits)
            }
            let original = analyze(start, end)
            let clipped = analyze(a, b)
            let count = hasNap ? 2 : 1
            guard original.cachedSleep.count == count, clipped.cachedSleep.count == count,
                  let originalRow = original.cachedSleep.first(where: { $0.startTs == start }),
                  let main = clipped.cachedSleep.first(where: { $0.startTs == a }) else { throw Failure.setup }
            if index == 0 {
                try await db.upsertSleepSessions([originalRow], deviceId: id)
                try await db.applySleepEdit(deviceId: id, detectedStartTs: start,
                                            newStartTs: a, newEndTs: b, stagesJSON: stages)
            }
            let edit = try await stored(id)
            let scored = analyze(start, end, [edit])
            let actual = EngineProbe().sleepEditedDaily(scored.daily, detected: scored.cachedSleep,
                         editsByStart: [a: edit], habitualMidsleepSec: nil)
            guard let fresh = scored.cachedSleep.first(where: { $0.startTs == a }) else { throw Failure.setup }
            try await db.updateEditedSleepVitals(deviceId: id, detectedStartTs: start, start: a, end: b,
                                                  efficiency: fresh.efficiency, restingHr: fresh.restingHr, avgHrv: fresh.avgHrv)
            let after = try await stored(id)
            guard after.userEdited, after.startTs == start, after.effectiveStartTs == a,
                  after.endTs == b, after.stagesJSON == stages else { throw Failure.changedBounds }
            guard try await stored(vendor) == untouched else { throw Failure.source }
            let expected = clipped.daily
            print(label, "minutes observed/reference", actual.totalSleepMin ?? -1, expected.totalSleepMin ?? -1,
                  "RHR", actual.restingHr ?? -1, expected.restingHr ?? -1,
                  "HRV", ms(actual.avgHrv), ms(expected.avgHrv), "reference main HRV", ms(main.avgHrv))
            guard main.restingHr == 60, expected.restingHr == 60, original.daily.restingHr == 52,
                  actual.totalSleepMin == 360, actual.totalSleepMin == expected.totalSleepMin
            else { throw Failure.comparison }
            if index == 0 || index == 4 {
                guard main.avgHrv == nil, hasNap ? same(expected.avgHrv, 60) : expected.avgHrv == nil
                else { throw Failure.comparison }
            } else {
                let pooled = hasNap ? (20.0 * 360 + 60 * 30) / 390 : 20.0
                guard same(main.avgHrv, 20), same(expected.avgHrv, pooled) else { throw Failure.comparison }
            }
            if actual.restingHr != expected.restingHr || !same(actual.avgHrv, expected.avgHrv)
                || after.restingHr != main.restingHr || !same(after.avgHrv, main.avgHrv) { mismatches += 1 }
        }
        print("Five synthetic comparisons. Stable key and import preserved. Changed-window differences", mismatches)
        if strict && mismatches > 0 { throw Failure.comparison }
    }
}
