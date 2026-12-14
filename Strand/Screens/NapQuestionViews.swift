import SwiftUI
import StrandDesign
import StrandAnalytics

/// Looks for naps to ask about when NOOP comes to the front (`NapQuestions`). Attached once, at the iOS root.
struct NapQuestionRunner: ViewModifier {
    @EnvironmentObject var repo: Repository
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .task { await run() }
            .onChangeCompat(of: scenePhase) { phase in
                if phase == .active { Task { await run() } }
            }
    }

    @MainActor
    private func run() async {
        guard scenePhase == .active else { return }
        await NapQuestions.runIfDue(repo: repo)
    }
}

extension View {
    /// Ask about likely naps on the Sleep tab (`NapQuestionRunner`).
    func asksAboutNaps() -> some View { modifier(NapQuestionRunner()) }
}

/// The rounded time is only a prompt. A Yes adds the original measured interval.
struct NapQuestionCard: View {
    @EnvironmentObject var repo: Repository
    @EnvironmentObject var intelligence: IntelligenceEngine
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(NapQuestions.pendingKey) private var pendingData: Data?
    @State private var question: NapCandidate?
    @State private var saving = false

    var body: some View {
        VStack(spacing: 0) {
            if let question {
                NoopCard(tint: StrandPalette.restColor) {
                    VStack(alignment: .leading, spacing: NoopMetrics.space2) {
                        Text("Did you nap around \(Night.clockString(NapQuestions.roundedMiddle(question)))?")
                            .font(StrandFont.headline)
                            .foregroundStyle(StrandPalette.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Your wrist was still and your heart rate settled then. A wrist cannot always tell quiet rest from sleep, so NOOP asks instead of guessing.")
                            .font(StrandFont.footnote)
                            .foregroundStyle(StrandPalette.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: NoopMetrics.space2) {
                            NoopButton("Yes, add it", systemImage: "checkmark", kind: .primary, fullWidth: true) {
                                answer(question, .yes)
                            }
                            NoopButton("No", systemImage: "xmark", kind: .secondary, fullWidth: true) {
                                answer(question, .no)
                            }
                        }
                        .disabled(saving)
                        NoopButton("Not sure", systemImage: "questionmark", kind: .secondary, fullWidth: true) {
                            answer(question, .unsure)
                        }
                        .disabled(saving)
                    }
                }
            }
        }
        .task(id: pendingData) { refreshQuestion() }
        .onChangeCompat(of: scenePhase) { phase in
            if phase == .active { refreshQuestion() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refreshQuestion() }
    }

    private func refreshQuestion() {
        guard scenePhase == .active, !saving else { return }
        question = NapQuestions.offer(NapQuestions.pending, now: Date())
    }

    private func answer(_ c: NapCandidate, _ response: NapQuestions.Answer) {
        guard !saving, NapQuestions.offer(NapQuestions.pending, now: Date()) == c else {
            refreshQuestion()
            return
        }
        saving = true
        NapQuestions.markAnswered(c, answer: response)
        question = nil
        guard response == .yes else { saving = false; return }
        Task {
            await repo.addManualNap(startTs: c.start, endTs: c.end)
            await intelligence.analyzeRecent()
            await repo.refresh()
            saving = false
        }
    }
}
