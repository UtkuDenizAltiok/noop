import Foundation
import StrandAnalytics
import WhoopProtocol

/// Exercises the actual pairing and widget code on synthetic inputs. No application defaults or database.
@main
struct CoverageCheck {
    static func main() {
        checkQuarters()
        checkExpiry()
    }

    private static func checkQuarters() {
        let start = 1_767_268_800
        var gaps = 0, duplicates = 0, restored = 0, unchanged = 0
        for code in [1, 2] {
            for ticks in [800, 1000, 1300] {
                let full = (0...900).map { index in
                    StepSample(ts: start + index, counter: (65_500 + ticks * index / 900) % 65_536,
                               activityClass: code)
                }
                for i in full.indices {
                    var partial = full
                    let lost = partial.remove(at: i)
                    if StepsCounter.stepsInWindow(partial) == ticks { unchanged += 1 }
                    if StepCalibration.pairedTicks(partial, start: start) == nil { gaps += 1 }
                    partial.insert(lost, at: i)
                    if StepCalibration.pairedTicks(partial, start: start) == ticks { restored += 1 }
                    partial[i] = full[i > 0 ? i - 1 : 1]
                    if StepCalibration.pairedTicks(partial, start: start) == nil { duplicates += 1 }
                }
            }
        }
        print("Excluded gaps", gaps, "excluded duplicates", duplicates, "correct late fills", restored,
              "single losses retaining ordinary count", unchanged)
        guard gaps == 5406, duplicates == 5406, restored == 5406 else { exit(1) }
    }

    private static func checkExpiry() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let midnight = Date(timeIntervalSince1970: 1_767_225_600)
        var longest = 0.0, maxEntries = 0
        for i in 0..<86400 {
            let at = midnight.addingTimeInterval(Double(i))
            let end = midnight.addingTimeInterval(i < 14400 ? 14400 : 100800)
            var snap = WidgetSnapshot(recovery: 77, bpm: 58, batteryPct: 29, bonded: true, updated: at)
            snap.scoreDay = i < 14400 ? "2025-12-31" : "2026-01-01"
            snap.connected = true
            snap.heartSampleAt = at
            snap = snap.recordingTrace([])
            let dates = snap.timelineDates(from: at, calendar: calendar)
            guard dates.first == at,
                  zip(dates, dates.dropFirst()).allSatisfy({ $1.timeIntervalSince($0) >= 300 }),
                  let removal = dates.first(where: { $0 >= end }), removal.timeIntervalSince(end) < 300,
                  snap.forDisplay(at: removal, calendar: calendar).recovery == nil,
                  snap.forDisplay(at: end.addingTimeInterval(-1), calendar: calendar).recovery == 77,
                  snap.forDisplay(at: end, calendar: calendar).recovery == nil,
                  let pulseEnd = dates.first(where: { $0.timeIntervalSince(at) > 900 }),
                  snap.heartReading(at: pulseEnd).bpm == nil else {
                print("Unexpected timeline at second", i)
                exit(1)
            }
            longest = max(longest, removal.timeIntervalSince(end))
            maxEntries = max(maxEntries, dates.count)
        }
        print("UTC start seconds", 86400, "max entries", maxEntries, "largest planned day expiry delay", longest)
    }
}
