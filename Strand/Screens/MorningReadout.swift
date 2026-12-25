import SwiftUI
import StrandAnalytics
import StrandDesign
import WhoopStore

/// Display decisions for the Apple dashboards. Never write these back into a score or a daily row.
enum MorningReadout {
    @MainActor
    static func historicalNight(_ key: String?, today: String) -> String? {
        guard let key, TodayView.maxDayOffset(earliestDayKey: key, todayKey: today) > Baselines.staleDays
        else { return nil }
        return key
    }

    @MainActor
    static func lastSleepBeforeBreak(_ days: [DailyMetric], today: String) -> String? {
        // The baseline can reset while all of the wearer's earlier nights are still on file.
        // Look for recorded sleep, not a pulse, a row of daytime activity, or a diary entry.
        let last = days.lazy.filter { $0.day <= today && ($0.totalSleepMin ?? 0) > 0 }.map(\.day).max()
        return historicalNight(last, today: today)
    }

    @MainActor
    static func recordedDate(_ key: String) -> String {
        TodayView.dayParser.date(from: key)?.formatted(
            Date.FormatStyle(date: .abbreviated, time: .omitted).locale(AppLanguage.activeLocale)) ?? key
    }

    @MainActor
    static func returnMessage(_ key: String) -> String {
        let date = recordedDate(key)
        return String(localized: "Your last recorded night ended on \(date). Wear your strap overnight and sync in the morning for a fresh reading.")
    }

    /// One row can be fresh while the next two come from different prior nights.
    @MainActor
    static func vitalHint(_ guidance: String? = nil, hasOwn: Bool, priorDay: String?) -> String? {
        if hasOwn { return guidance }
        guard let priorDay else { return nil }
        let date = recordedDate(priorDay)
        return String(localized: "From \(date)")
    }

    static func readiness(_ days: [DailyMetric], selected: String) -> ReadinessEngine.Readiness {
        // The engine's nil default intentionally evaluates the latest stored row. A dashboard
        // has an explicit date even when the row for that date hasn't arrived.
        ReadinessEngine.evaluate(days: days, today: selected)
    }

    struct Steps: Equatable {
        let count: Double?
        let imported: Bool
    }

    /// Keep the tile, its source link and "usually" on one rule. Imported Apple totals remain
    /// available in their own detail. They do not fill holes in a WHOOP wearer's step history.
    static func steps(for day: String, measured: Int?, apple: Int?, estimates: [String: Double],
                      strapOnly: Bool) -> Steps {
        if let measured { return Steps(count: Double(measured), imported: false) }
        if !strapOnly, let apple { return Steps(count: Double(apple), imported: true) }
        return Steps(count: estimates[day], imported: false)
    }

    /// A ratio of classified minutes can describe the entire interval only if the two agree
    /// at the displayed precision. Count neither a missing stretch nor overlapping labels as bed time.
    static func hasCoherentStages(_ night: Night) -> Bool {
        let span = Double(night.session.endTs) - Double(night.session.effectiveStartTs)
        guard span > 0, night.stages.total > 0,
              (span / 60).rounded() == night.stages.total.rounded() else { return false }
        guard let segments = night.realSegments else { return true }  // totals-only import
        var cursor: TimeInterval = 0
        for segment in segments {
            guard segment.start == cursor, segment.end > cursor else { return false }
            cursor = segment.end
        }
        return cursor == span
    }

    static func previousWake(_ night: Night, now: Date, calendar: Calendar) -> Date? {
        let wake = Date(timeIntervalSince1970: TimeInterval(night.session.endTs))
        return calendar.isDate(wake, inSameDayAs: now) ? nil : wake
    }
}

/// A connection (even a live pulse) says nothing about whether last night's records arrived.
/// Rely on the collector's existing events. Never infer a firmware restriction from an empty sync.
enum MorningHistory: Equatable {
    case receiving, pending, empty, interrupted

    static func resolve(whoop: Bool, connected: Bool, receiving: Bool, pending: Bool, empty: Bool,
                        failed: Bool, hasNight: Bool) -> Self? {
        guard whoop, connected else { return nil }
        if receiving { return .receiving }
        if !hasNight && empty { return .empty }
        if failed && (pending || !hasNight) { return .interrupted }
        if pending { return .pending }
        return nil
    }

    var message: String {
        switch self {
        case .receiving:
            return String(localized: "Still syncing. Your scores may change as more of the night arrives.")
        case .pending:
            return String(localized: "Your strap has more data. Keep it nearby and sync before using these scores.")
        case .empty:
            return String(localized: "Connected, but no new history came through. Wear the strap for a while, then sync again.")
        case .interrupted:
            return String(localized: "Check Bluetooth and keep your strap nearby, then sync again.")
        }
    }
}

/// Only this small leaf observes live heartbeats. One history transfer can span many chunks.
/// Retain the provisional wording across chunk boundaries and the post-sync scoring debounce.
struct MorningHistoryMonitor: View {
    @EnvironmentObject private var live: LiveState
    @EnvironmentObject private var intelligence: IntelligenceEngine
    let hasNight: Bool
    @Binding var notice: MorningHistory?

    private struct Input: Equatable {
        let next: MorningHistory?
        let connected: Bool
        let computing: Bool
    }

    var body: some View {
        let next = MorningHistory.resolve(whoop: live.activeIsWhoop, connected: live.connected,
                                          receiving: live.backfilling, pending: live.historyPendingSync,
                                          empty: live.historySyncExperimental || live.sustainedEmptyOffload,
                                          failed: live.lastSyncError != nil, hasNight: hasNight)
        let input = Input(next: next, connected: live.activeIsWhoop && live.connected, computing: intelligence.computing)
        Color.clear.frame(width: 0, height: 0).task(id: input) {
            if notice == .receiving, input.connected, next != .receiving, next != .interrupted {
                if input.computing { return }
                // AppModel queues a calculation two seconds after HISTORY_COMPLETE.
                try? await Task.sleep(nanoseconds: 3_000_000_000)
            }
            guard !Task.isCancelled else { return }
            if notice != next { notice = next }
        }
    }
}
