import Foundation
import StrandAnalytics

/// Synthetic inputs into the shipping selectors. A disagreement demonstrates a policy difference.
/// This probe does not run the detector, score a person or decide that a daytime sleep is a night.
@main
struct SleepBoundaryCheck {
    typealias Cycle = PhysiologicalSteps
    typealias Block = Cycle.SleepBlock

    static func main() {
        let options = Array(CommandLine.arguments.dropFirst())
        guard options.isEmpty || options == ["--require-agreement"] else {
            print("Use --boundaries [--require-agreement]")
            exit(2)
        }

        let seconds = 3600
        var discrepancies = 0
        for offset in [-7 * seconds, 0, 5 * seconds + 45 * 60] {
            let midnight = 1_767_225_600 - offset
            func opens(_ block: Block, habitual: Int? = nil) -> Bool {
                Cycle.classifyForCycle([block], offsetSec: offset, habitualMidsleepSec: habitual)
                    .contains { $0.kind == .mainSleep }
            }
            var different = 0, sensitive = 0, shiftDifferent = 0
            for minute in 0..<1440 {
                let start = midnight + minute * 60, end = start + 7 * seconds
                let block = Block(onset: start, end: end)
                let sleep = SleepStageTotals.NightBlock(start: start, end: end)
                let selected = SleepStageTotals.mainNightGroupIndices([sleep], offsetSec: offset) == [0]
                if opens(block) != selected { different += 1 }
                let trained = (minute * 60 + 7 * seconds / 2) % 86400
                let aligned = SleepStageTotals.mainNightGroupIndices(
                    [sleep], offsetSec: offset, habitualMidsleepSec: trained) == [0]
                if opens(block, habitual: trained) != aligned { shiftDifferent += 1 }
                // A regular schedule and crossing midnight are each sufficient timing evidence.
                // Keep reporting unconstrained calendar-day disagreement, even when intentional.
                if (end >= midnight + 86400 && !opens(block)) || !opens(block, habitual: trained) {
                    print("Missing early or habitual main sleep", minute)
                    exit(1)
                }

                let earlier = Block(onset: start, end: end, editedOnset: start - 1800)
                let later = Block(onset: start, end: end, editedOnset: start + 1800)
                if opens(earlier) != opens(later) { sensitive += 1 }
                guard opens(Block(onset: start, end: end, kind: .mainSleep)),
                      !opens(Block(onset: start, end: end, kind: .nap)) else {
                    print("Explicit classification lost at local minute", minute)
                    exit(1)
                }
            }

            // Protect a short night from a longer unclassified afternoon block on the same wake date.
            let overnight = Block(onset: midnight - seconds, end: midnight + 3 * seconds, id: "overnight")
            let afternoon = Block(onset: midnight + 12 * seconds, end: midnight + 17 * seconds, id: "afternoon")
            for order in [[overnight, afternoon], [afternoon, overnight]] {
                let selected = Cycle.classifyForCycle(order, offsetSec: offset, habitualMidsleepSec: nil)
                    .filter { $0.kind == .mainSleep }.map(\.id)
                guard selected == ["overnight"] else {
                    print("Review the long afternoon control", selected)
                    exit(1)
                }
            }
            print("Offset seconds", offset, "starts", 1440, "disagreements", different,
                  "habit aligned", shiftDifferent, "plus/minus 30 minutes sensitive", sensitive)
            discrepancies += different + shiftDifferent
        }
        if options.contains("--require-agreement"), discrepancies > 0 {
            print("Sleep and step-cycle selectors differ. Review both writers before changing policy.")
            exit(1)
        }
    }
}
