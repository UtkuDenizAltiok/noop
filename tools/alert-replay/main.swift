// Feed the production alert engine synthetic 1 Hz input, with no app, radio or notifications.
import Foundation

private func check(_ condition: Bool, line: Int = #line) {
    guard !condition else { return }
    print("Unexpected alert result at replay line", line)
    exit(1)
}

private let config = HighHRAlertEngine.Config(thresholdBpm: 110, windowSec: 90)
private let full = 1...config.windowSec

// The first reading in the window represents one second. A later one can account
// for up to two missed seconds before it. This is an independent integer-time
// reference for a single contiguous gap, including a gap at the left boundary.
private func secondsCovered(_ gap: ClosedRange<Int>) -> Int {
    let credited = gap.lowerBound == 1 ? 0 : min(2, gap.count)
    return config.windowSec - gap.count + credited
}

private func sample(_ engine: inout HighHRAlertEngine, _ t: Int, _ value: Int) -> HighHRAlertEngine.Decision {
    engine.ingest(bpm: value, at: Double(t), config: config)
}

var traces = 0, enough = 0, changedAfterGap = 0, oneFreshSample = 0
let candidates = [3, 5, 8]
var blocks = Array(repeating: 0, count: candidates.count)
var lostSteady = blocks
for start in 1..<config.windowSec {
    for end in start..<config.windowSec {
        let missing = start...end
        let expected = secondsCovered(missing) >= 72
        var high = HighHRAlertEngine(), cooling = HighHRAlertEngine()
        for second in 0...config.windowSec where !missing.contains(second) {
            let steady = sample(&high, second, 120)
            // Six low seconds then four high. The complete recent window is below the limit.
            let low = (81...86).contains(second)
            let mixed = sample(&cooling, second, low ? 90 : 120)
            if second < config.windowSec {
                check(!steady.buzz && !mixed.buzz)
                continue
            }
            check(steady.buzz == expected)
            check(steady.phase == (expected ? .alerting : .measuring))
            traces += 1
            if expected { enough += 1 }
            let recentCount = (81...90).filter { !missing.contains($0) }.count
            for (index, minimum) in candidates.enumerated() where recentCount < minimum {
                if steady.buzz { lostSteady[index] += 1 }
                if mixed.buzz { blocks[index] += 1 }
            }
            if mixed.buzz {
                changedAfterGap += 1
                if recentCount == 1 { oneFreshSample += 1 }
            }
        }
    }
}

for at in full {
    var stream = HighHRAlertEngine()
    for t in 0..<at { _ = sample(&stream, t, 120) }
    stream.reset()
    for t in at...(at + config.windowSec) {
        let result = sample(&stream, t, 120)
        check(result.buzz == (t == at + config.windowSec))
    }
}
var reference = HighHRAlertEngine()
for second in 0...config.windowSec {
    let decision = sample(&reference, second, (81...86).contains(second) ? 90 : 120)
    check(!decision.buzz)
    if second == config.windowSec { check(decision.phase == .below) }
}
print("Single gaps", traces, "covered", enough, "waiting", traces - enough)
print("Alert decisions changed by an omitted interval", changedAfterGap,
      "including with one recent reading", oneFreshSample)
print("Source reset positions checked", full.count)
for (index, minimum) in candidates.enumerated() {
    print("Minimum fresh seconds", minimum,
          "changed mixed decisions remaining", changedAfterGap - blocks[index],
          "steady alerts deferred", lostSteady[index])
}
