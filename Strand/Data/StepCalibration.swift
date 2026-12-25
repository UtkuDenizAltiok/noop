import Foundation
import StrandAnalytics
import WhoopStore
import WhoopProtocol
#if os(iOS)
import CoreMotion
#endif

/// Calibrates a WHOOP 5.0 or MG strap's step counter against the iPhone's own pedometer (Utku, 27 Nov 2026: steps
/// were not precise; he does not always carry the phone).
///
/// The strap counts "ticks" of its motion counter while it judges the wearer to be walking or running
/// (`StepsCounter`), and NOOP divides them by `ProfileStore.stepTicksPerStep`, which nobody could set without
/// counting steps by hand (it stayed at 1.0). A phone in a pocket counts steps where pedometers count best: in a
/// treadmill study, phone apps were within -6.7 % to +6.2 % of the observed steps and wrist devices within
/// -22.7 % to -1.5 % (Case et al., JAMA 2015;313:625-626; a treadmill shortens strides, so free walking can differ).
///
/// So the phone is a measuring stick, never the source: over the last 7 days (what iOS keeps), NOOP pairs the two
/// counts in 15-minute windows in which BOTH saw real walking (the phone carried, the strap worn), and the median
/// of the windows' ticks-per-step becomes the divisor. Daily steps still come from the strap alone, all day,
/// whether the phone is carried or not; days without the phone simply add no windows. Guard rails: at least two
/// hours of qualifying windows, a ratio between 0.5 and 3, and windows that agree with each other (spread under half
/// the median). iOS only: Android keeps the manual divisor.
enum StepCalibration {

    /// The setting: calibrate with the iPhone automatically. On unless the wearer turns it off.
    static let enabledKey = "steps.calibrateWithPhone"
    /// Legacy unscoped result, as JSON (`Result`).
    static let resultKey = "steps.phoneCalibration"
    /// Legacy run timestamp. New comparisons use each source's `minimumIntervalSeconds`.
    static let lastRunKey = "steps.phoneCalibration.lastRun"
    /// The last run's qualifying windows, for the developer file (`LabSnapshot`), as JSON.
    static let windowsKey = "steps.phoneCalibration.windows"

    static let windowSeconds = 15 * 60
    /// A window counts when the phone counted at least this many steps in it (a third of the window at an
    /// ordinary walking cadence of 100 a minute).
    static let minPhoneSteps = 500
    /// ...and the strap saw walking in it too: it was worn and counting.
    static let minStrapTicks = 100
    /// Two hours of qualifying windows before a divisor is trusted.
    static let minWindows = 8
    static let ratioBounds = 0.5...3.0
    /// The windows must agree: the spread between the middle half of their ratios under half the median.
    static let maxRelativeSpread = 0.5
    static let lookbackDays = 7
    static let minimumIntervalSeconds = 20 * 3600

    /// One window's two counts.
    struct Pair: Codable, Equatable {
        let start: Int
        let phoneSteps: Int
        let strapTicks: Int
    }

    /// A calibration: the divisor and what it was learned from.
    struct Result: Codable, Equatable {
        let ticksPerStep: Double
        let windows: Int
        let phoneSteps: Int
        let at: Int
    }

    static func qualifies(_ pair: Pair) -> Bool {
        pair.phoneSteps >= minPhoneSteps && pair.strapTicks >= minStrapTicks
    }

    /// The divisor from paired windows, or nil when there is not enough walking, the ratio is implausible, or the
    /// windows disagree. Median and quartiles by nearest rank on the sorted ratios.
    static func calibrate(_ pairs: [Pair], now: Int) -> Result? {
        let used = pairs.filter(qualifies)
        let ratios = used.map { Double($0.strapTicks) / Double($0.phoneSteps) }.sorted()
        guard ratios.count >= minWindows else { return nil }
        func rank(_ q: Double) -> Double { ratios[min(ratios.count - 1, Int((q * Double(ratios.count - 1)).rounded()))] }
        let median = rank(0.5)
        guard ratioBounds.contains(median), (rank(0.75) - rank(0.25)) / median <= maxRelativeSpread else { return nil }
        return Result(ticksPerStep: (median * 100).rounded() / 100, windows: ratios.count,
                      phoneSteps: used.reduce(0) { $0 + $1.phoneSteps }, at: now)
    }

    /// Freeze the active strap's progress once per run. Later samples may arrive during the phone queries.
    static func windowStarts(hour: Int, syncedThrough: Int) -> [Int] {
        stride(from: hour, to: hour + 3600, by: windowSeconds).filter { $0 + windowSeconds <= syncedThrough }
    }

    /// Learning needs matched time on both sides. A later sync timestamp says nothing about holes
    /// inside the walk. The active strap query returns 1 Hz counters in ascending order, including
    /// both ends. For 900 seconds of differences we need 901 consecutive counter readings.
    /// A sparse interval can still contribute ordinary daily steps. Never use it to set the scale.
    static func pairedTicks(_ samples: [StepSample], start: Int) -> Int? {
        guard start <= Int.max - windowSeconds, samples.count == windowSeconds + 1,
              samples.enumerated().allSatisfy({ index, row in row.ts == start + index }) else { return nil }
        return StepsCounter.stepsInWindow(samples)
    }

    // Only the iPhone learns from the phone. Keep its fits local and separate from the
    // portable manual setting. A device identifier must never enter a lab result or backup.
    static let bookKey = "steps.phoneCalibration.bySource"

    struct Entry: Codable, Equatable {
        var lastRun: Int
        var result: Result?
        var divisor: Double?
    }

    struct Book: Codable, Equatable {
        var entries: [String: Entry] = [:]
        var latest: String?

        static func read(_ data: Data?) -> Self {
            data.flatMap { try? JSONDecoder().decode(Self.self, from: $0) } ?? Self()
        }

        func due(_ id: String, now: Int) -> Bool {
            guard let last = entries[id]?.lastRun, last <= now else { return true }
            return last <= now - minimumIntervalSeconds
        }

        /// A failed comparison keeps that strap's earlier divisor. Never copy a different strap's.
        mutating func record(_ result: Result?, id: String, now: Int, fallback: Double) {
            var entry = entries[id] ?? Entry(lastRun: now)
            if let result, ratioBounds.contains(result.ticksPerStep), result.windows >= minWindows {
                let previous = entry.divisor ?? fallback
                if abs(previous - result.ticksPerStep) >= 0.02 { entry.divisor = result.ticksPerStep }
                entry.result = result
            }
            entry.lastRun = now
            entries[id] = entry
            latest = id
        }

        func scales(manual: Double, enabled: Bool) -> Scales {
            let byOwner: [String: Double] = enabled ? entries.compactMapValues { entry in
                guard let value = entry.divisor, ratioBounds.contains(value) else { return nil }
                return value
            } : [:]
            return Scales(manual: manual, byOwner: byOwner)
        }
    }

    struct Scales: Sendable {
        let manual: Double
        var byOwner: [String: Double] = [:]

        func divisor(for owner: String) -> Double { byOwner[owner] ?? manual }

        /// Keep counter streams separate, sum fractional steps and round only once per cycle.
        func count(ticks: [String: Int]) -> Int {
            let owners = ticks.keys.sorted()
            guard !owners.allSatisfy({ divisor(for: $0) == manual }) else {
                return Int((Double(ticks.values.reduce(0, +)) / max(manual, 0.5)).rounded())
            }
            let total = owners.reduce(0.0) { $0 + Double(ticks[$1] ?? 0) / max(divisor(for: $1), 0.5) }
            return Int(total.rounded())
        }
    }

    static var book: Book { Book.read(UserDefaults.standard.data(forKey: bookKey)) }

    static func scales(manual: Double) -> Scales {
        #if os(iOS)
        book.scales(manual: manual, enabled: isEnabled)
        #else
        Scales(manual: manual)
        #endif
    }

    /// Attribute an old, unlabelled fit only if the stored pairs reproduce it and a single
    /// registered source reproduces all eight counter deltas. Unknown/manual values stay put.
    static func legacyOwner(_ result: Result, pairs: [Pair], manual: Double, candidates: [String],
                            read: (String, Int) async throws -> [StepSample]) async throws -> String? {
        guard result.ticksPerStep == manual, manual != 1,
              calibrate(pairs, now: result.at) == result else { return nil }
        let proof = pairs.filter(qualifies).suffix(minWindows)
        guard Set(proof.map(\.start)).count == minWindows else { return nil }
        var matched: String?
        candidate: for id in Set(candidates) {
            for pair in proof {
                let rows = try await read(id, pair.start)
                guard pairedTicks(rows, start: pair.start) == pair.strapTicks else { continue candidate }
            }
            guard matched == nil else { return nil }
            matched = id
        }
        return matched
    }

    static var isEnabled: Bool { UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true }

    /// What iOS lets NOOP do with the phone's step counter (Motion & Fitness), in a form the macOS build shares.
    enum PhoneAccess: Equatable {
        /// The device has no step counter (or this is the Mac).
        case unavailable
        /// iOS has not asked yet: it asks the first time NOOP reads the steps ("Calibrate now").
        case notAsked
        /// The wearer said no, or the phone restricts it: only the iPhone's Settings can change that.
        case denied
        case allowed
    }

    #if os(iOS)
    // A permission prompt can bring the app back to the foreground, triggering the automatic runner.
    @MainActor private static var running = false

    static var phoneAccess: PhoneAccess {
        guard CMPedometer.isStepCountingAvailable() else { return .unavailable }
        switch CMPedometer.authorizationStatus() {
        case .authorized: return .allowed
        case .notDetermined: return .notAsked
        default: return .denied
        }
    }
    #else
    static var phoneAccess: PhoneAccess { .unavailable }
    #endif

    /// Whether iOS lets NOOP read the phone's steps (Motion & Fitness).
    static var phoneStepsAllowed: Bool { phoneAccess == .allowed }

    /// Losing permission takes precedence over an earlier result. A failed pairing can also mean
    /// that the two counters disagreed or that strap history is missing.
    enum Note: Equatable { case learned, askOnce, denied, notEnough, explain, unavailable }

    static func note(access: PhoneAccess, hasResult: Bool, lastRunFound: Bool?) -> Note {
        switch access {
        case .unavailable: return .unavailable
        case .denied: return .denied
        case .notAsked: return .askOnce
        case .allowed: return hasResult ? .learned : (lastRunFound == false ? .notEnough : .explain)
        }
    }

    /// Run once a day when switched on and allowed: pair the windows, store the result, and when the divisor moves
    /// by 0.02 or more, set it and re-score. `force` ignores the once-a-day spacing (the Settings button), and is
    /// also what asks iOS for permission the first time: it asks with one small read and waits for the answer
    /// before pairing. Returns the result, or nil.
    @MainActor
    @discardableResult
    static func runIfDue(repo: Repository, profile: ProfileStore, intelligence: IntelligenceEngine,
                         force: Bool = false) async -> Result? {
        #if os(iOS)
        guard isEnabled, !running, CMPedometer.isStepCountingAvailable() else { return nil }
        let id = repo.deviceId
        let manual = profile.stepTicksPerStep
        running = true
        defer { running = false }
        if force, phoneAccess == .notAsked {
            // The first read is what makes iOS ask; its answer arrives with the read's result.
            let probeEnd = Int(Date().timeIntervalSince1970)
            _ = await WorkoutPedometer.steps(fromSec: probeEnd - 60, toSec: probeEnd)
            // If the read returned before the wearer answered, wait for the answer (at most 30 s, a tap's work).
            for _ in 0..<60 {
                guard phoneAccess == .notAsked else { break }
                do { try await Task.sleep(nanoseconds: 500_000_000) } catch { return nil }
            }
        }
        guard let store = await repo.storeHandle(), repo.deviceId == id, isEnabled else { return nil }
        let defaults = UserDefaults.standard
        var history = book
        let now = Int(Date().timeIntervalSince1970)
        if history.entries.isEmpty, let old = defaults.data(forKey: resultKey),
           let result = try? JSONDecoder().decode(Result.self, from: old),
           let bytes = defaults.data(forKey: windowsKey),
           let windows = try? JSONDecoder().decode([Pair].self, from: bytes),
           let devices = try? DeviceRegistryStore(dbQueue: store.registryWriter).all(),
           let owner = try? await legacyOwner(result, pairs: windows, manual: manual,
               candidates: devices.map(\.id) + [id, Repository.whoopSource], read: { source, start in
                   try await store.stepSamples(deviceId: source, from: start, to: start + windowSeconds,
                                               limit: windowSeconds + 1)
               }) {
            guard isEnabled, !Task.isCancelled, repo.deviceId == id, profile.stepTicksPerStep == manual else { return nil }
            history.entries[owner] = Entry(lastRun: result.at, result: result, divisor: result.ticksPerStep)
            history.latest = owner
            guard let data = try? JSONEncoder().encode(history) else { return nil }
            defaults.set(data, forKey: bookKey)
            // The profile is now solely the manual fallback. The old owner keeps its own fit.
            profile.stepTicksPerStep = 1
            defaults.removeObject(forKey: resultKey)
            defaults.removeObject(forKey: lastRunKey)
            await intelligence.analyzeRecent()
        }
        let fallback = profile.stepTicksPerStep
        guard phoneStepsAllowed, repo.deviceId == id, isEnabled, force || history.due(id, now: now) else { return nil }
        let firstHour = (now - lookbackDays * 86_400) / 3600 * 3600 + 3600
        guard let latest = try? await store.stepSampleBefore(deviceId: id, before: now + 1),
              latest.ts >= firstHour + windowSeconds else { return nil }

        // A workout can fall back to an older strap. Calibration must use the SAME counter for
        // the sync boundary and every pair, even when the active strap has a gap.
        var pairs: [Pair] = []
        for hour in stride(from: firstHour, to: now / 3600 * 3600, by: 3600) {
            guard !Task.isCancelled, isEnabled, repo.deviceId == id else { return nil }
            let starts = windowStarts(hour: hour, syncedThrough: latest.ts)
            guard let last = starts.last else { break }
            // Even the coarse check needs only the part already synced.
            guard let hourSteps = await WorkoutPedometer.steps(fromSec: hour, toSec: last + windowSeconds),
                  hourSteps >= minPhoneSteps else { continue }
            for start in starts {
                let end = start + windowSeconds
                guard let phone = await WorkoutPedometer.steps(fromSec: start, toSec: end),
                      phone >= minPhoneSteps else { continue }
                guard let samples = try? await store.stepSamples(deviceId: id, from: start, to: end, limit: 200_000)
                else { return nil }
                guard let ticks = pairedTicks(samples, start: start) else { continue }
                pairs.append(Pair(start: start, phoneSteps: phone, strapTicks: ticks))
            }
        }
        guard !Task.isCancelled, isEnabled, phoneStepsAllowed, repo.deviceId == id else { return nil }
        guard fallback == profile.stepTicksPerStep else { return nil }
        let previous = history.scales(manual: fallback, enabled: true).divisor(for: id)
        let result = calibrate(pairs, now: now)
        history.record(result, id: id, now: now, fallback: fallback)
        guard let data = try? JSONEncoder().encode(history),
              let windows = try? JSONEncoder().encode(Array(pairs.suffix(300))) else { return nil }
        defaults.set(windows, forKey: windowsKey)
        defaults.set(data, forKey: bookKey)
        defaults.removeObject(forKey: resultKey)
        defaults.removeObject(forKey: lastRunKey)
        if previous != history.scales(manual: fallback, enabled: true).divisor(for: id) {
            await intelligence.analyzeRecent()
        }
        return result
        #else
        return nil
        #endif
    }
}
