import Foundation
import Combine

/// Serialize the work after a history transfer. A second transfer must not turn a passive
/// background refresh into a forced recomputation while scores are already being written.
@MainActor
final class HistoryRefreshQueue: ObservableObject {
    @Published private(set) var updating = false
    private(set) var pending = false
    private var debouncing = false
    private var draining = false

    private var protectedToken: String?

    private func protectRunningPass() {
        // Persist the handoff even if iOS suspends us before the debounce timer fires.
        if let protectedToken, protectedToken == RescoreBackgroundScheduler.currentOwedToken,
           RescoreBackgroundScheduler.isRescoreOwed { return }
        protectedToken = RescoreBackgroundScheduler.markRescoreOwed()
    }

    func receivedCompletion(scoring: Bool) {
        if scoring { protectRunningPass() }
        debouncing = true
        if !updating { updating = true }
    }

    /// Keep a durable request if a running pass might already have read the input.
    func enqueue(scoring: Bool) {
        debouncing = false
        if scoring { protectRunningPass() }
        pending = true
        if !updating { updating = true }
    }

    /// A score ending wakes the queue through AppModel's computing observer. No polling.
    func drain(scoring: () -> Bool, refresh: () async -> Void, finish: () async -> Void) async {
        guard pending, !draining, !debouncing, !scoring() else { return }
        draining = true
        defer {
            draining = false
            if !pending && !debouncing { updating = false }
        }
        while pending && !debouncing && !scoring() {
            protectedToken = nil
            pending = false
            await refresh()
            // An edit, a foreground activation or a new analysis can race the database read.
            if scoring() {
                protectRunningPass()
                pending = true
                return
            }
            // A newer batch arrived during the read. Wait for its trailing edge.
            if debouncing || pending { continue }
            await finish()
        }
    }
}
