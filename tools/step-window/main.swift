import Foundation
import GRDB
import StrandAnalytics
import WhoopProtocol
@testable import WhoopStore

/// Synthetic UTC calendar days. Isolate a change of divisor, not a change of strap, gait or sleep.
@main
struct StepWindow {
    static func main() async {
        do { try await run() }
        catch { print("Step-window check failed:", error); exit(1) }
    }

    static func run() async throws {
        let options = Set(CommandLine.arguments.dropFirst())
        guard options.isSubset(of: ["--preview", "--require-consistent"]) else { throw Failure.usage }
        let preview = options.contains("--preview")
        let fixture = try await WhoopStore.inMemory()
        let raw = "test-strap", computed = "test-computed", external = "test-import"
        let days = 26, epoch = 1767225600  // 1 Jan 2026 UTC
        func base(_ i: Int) -> Int { epoch + i * 86400 }
        func key(_ i: Int) -> String { AnalyticsEngine.dayString(base(i), offsetSec: 0) }
        let last = days - 1
        let pairs = (0..<8).map { i in
            StepCalibration.Pair(start: base(last) + i * 900, phoneSteps: 800, strapTicks: 1000)
        }
        guard let fit = StepCalibration.calibrate(pairs, now: base(days)), fit.ticksPerStep == 1.25,
              StepCalibration.calibrate(Array(pairs.dropLast()), now: base(days)) == nil,
              window == 21 else { throw Failure.setup }
        // One workout comprises the whole day's walking. Each train crosses the counter wrap.
        // Include non-locomotion, then a different walking duration on each day.
        func motion(_ i: Int) -> [StepSample] {
            (0...(605 + 10 * i)).map { j in
                StepSample(ts: base(i) + 36000 + j, counter: (65500 + j * 2) % 65536,
                           activityClass: j <= 5 ? 0 : (i.isMultiple(of: 2) ? 1 : 2))
            }
        }
        func scored(_ i: Int, _ samples: [StepSample], _ divisor: Double) -> DailyMetric {
            let heart = (0..<900).map { HRSample(ts: base(i) + 36000 + $0, bpm: 105 + i) }
            return AnalyticsEngine.analyzeDay(day: key(i), hr: heart, dayHr: heart, daySteps: samples,
                        profile: UserProfile(stepTicksPerStep: divisor), tzOffsetSeconds: 0).daily
        }
        func retained(_ i: Int) async throws -> [StepSample] {
            try await fixture.stepSamples(deviceId: raw, from: base(i), to: base(i+1) - 1, limit: 5000)
        }
        func all(_ device: String) async throws -> [DailyMetric] {
            try await fixture.dailyMetrics(deviceId: device, from: key(0), to: key(last)).sorted { $0.day < $1.day }
        }
        func write(_ rows: [DailyMetric]) async throws {
            let tags = rows.map { ScoreInputProvenanceRow(day: $0.day, key: "strain", sourceId: raw) }
            try await fixture.persistComputedScores(dailyMetrics: rows, metricPoints: [], provenance: tags,
                                                    deviceId: computed, from: rows.first!.day, to: rows.last!.day)
        }
        var original = [DailyMetric]()
        for i in 0..<days {
            let stream = motion(i)
            let row = scored(i, stream, 1)
            guard row.steps == 1200 + i * 20 else { throw Failure.setup }
            original.append(row)
            // Mimic loss of the raw input on one day and a truncated stream on another.
            let keep: [StepSample] = i == 1 ? [] : i == 2 ? Array(stream.prefix(355)) : stream
            _ = try await fixture.insert(Streams(steps: keep), deviceId: raw)
        }
        try await write(original)
        _ = try await fixture.upsertDailyMetrics(original, deviceId: external)
        let sleep = CachedSleepSession(startTs: epoch, endTs: epoch + 28800, efficiency: 93, restingHr: 57,
                                         avgHrv: 44, stagesJSON: nil)
        let workout = WorkoutRow(startTs: epoch + 36000, endTs: epoch + 36605, sport: "Walking", source: external,
            durationS: 605, energyKcal: nil, avgHr: nil, maxHr: nil, strain: nil, distanceM: nil,
            zonesJSON: nil, notes: nil, steps: 777)
        _ = try await fixture.upsertSleepSessions([sleep], deviceId: computed)
        _ = try await fixture.upsertWorkouts([workout], deviceId: external)
        func sleeps() async throws -> [CachedSleepSession] {
            try await fixture.sleepSessions(deviceId: computed, from: epoch, to: base(days), limit: 50)
        }
        func workouts() async throws -> [WorkoutRow] {
            try await fixture.workouts(deviceId: external, from: epoch, to: base(days), limit: 50)
        }
        let untouched = try await all(external), beforeSleep = try await sleeps(), beforeWorkout = try await workouts()
        guard untouched.count == days, beforeSleep.count == 1, beforeWorkout.count == 1 else { throw Failure.setup }
        let profile = UserProfile(stepTicksPerStep: fit.ticksPerStep)
        var recent = [DailyMetric]()
        for i in (days - window)..<days {
            let row = scored(i, try await retained(i), fit.ticksPerStep)
            recent.append(row)
        }
        try await write(recent)
        let before = try await all(computed)
        guard before.count == days else { throw Failure.setup }
        // The previous scale is known in this fixture. A user's old records may have several scales.
        let previousProfile = UserProfile(stepTicksPerStep: 1)
        // An adversarial control for old histories. Two different pasts can leave exactly the
        // same stored count and retained samples. Even the old-count check is then insufficient.
        let full = motion(0)
        let short = Array(full.dropLast(120))
        let savedA = scored(0, full, 1.25).steps
        let savedB = scored(0, short, 1).steps
        let newA = scored(0, full, 1.5).steps
        let newB = scored(0, short, 1.5).steps
        guard savedA == 960, savedB == savedA, newA == 800, newB == 640 else { throw Failure.setup }
        print("Ambiguous past: saved 960, same 960 retained ticks. New targets 800 and 640.")
        var missing = 0, partial = 0, changes = 0, differences = 0
        for i in 0..<days {
            let samples = try await retained(i)
            if samples.isEmpty { missing += 1; continue }
            guard let ticks = StepsCounter.stepsInWindow(samples) else { throw Failure.setup }
            let target = workoutCount(ticks: ticks, profile: profile)
            let recorded = workoutCount(ticks: ticks, profile: previousProfile)
            if i < days - window && recorded != before[i].steps {
                partial += 1
                print("Unmatched input would give", target,
                      "instead of", scored(i, motion(i), fit.ticksPerStep).steps ?? -1)
                continue
            }
            if preview, i < days - window, before[i].steps != target {
                // In-memory counterfactual only. Never open a path, run a migration or load a real profile.
                try await fixture.syncWrite { db in
                    try db.execute(sql: "UPDATE dailyMetric SET steps = ? WHERE deviceId = ? AND day = ? AND steps = ?",
                                   arguments: [target, computed, key(i), before[i].steps])
                    guard db.changesCount == 1 else { throw Failure.changedOtherData }
                }
                changes += 1
            }
        }
        let after = try await all(computed)
        guard after.count == days, try await all(external) == untouched, try await sleeps() == beforeSleep,
              try await workouts() == beforeWorkout else { throw Failure.changedOtherData }
        for i in 0..<days {
            guard try await fixture.scoreInputSource(deviceId: computed, day: key(i), key: "strain") == raw
            else { throw Failure.changedOtherData }
            if i == 1 || i == 2 {
                guard after[i] == original[i] else { throw Failure.changedOtherData }
                continue
            }
            let expected = scored(i, motion(i), fit.ticksPerStep)
            guard expected.steps == 960 + 16 * i else { throw Failure.setup }
            if after[i].steps != expected.steps {
                differences += 1
                print("Still on the old scale, day", i+1, "saved", after[i].steps ?? -1, "current", expected.steps ?? -1)
            }
            // The seeded rows differ only in steps. A change to another field is an error.
            guard after[i] == (preview || i >= days - window ? expected : original[i])
            else { throw Failure.changedOtherData }
        }
        print("Days", days, "recent", window, "missing", missing, "partial", partial,
              "old rows updated", changes, "disagreements on complete days", differences)
        guard missing == 1, partial == 1, changes == (preview ? 3 : 0),
              differences == (preview ? 0 : 3) else { throw Failure.unexpected }
        if options.contains("--require-consistent"), differences > 0 { throw Failure.mixedScales }
    }

    enum Failure: Error { case usage, setup, changedOtherData, unexpected, mixedScales }
}
