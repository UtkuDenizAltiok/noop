import XCTest
import WhoopProtocol
import StrandAnalytics
@testable import Strand

/// Pins the iPhone step calibration's rules (`StepCalibration`): only windows where both the phone and the strap
/// saw real walking count, two hours of them are needed, the divisor is their median ticks-per-step rounded to
/// hundredths, and an implausible or inconsistent set changes nothing.
final class StepCalibrationTests: XCTestCase {

    private func calPair(_ phone: Int, _ ticks: Int, _ i: Int = 0) -> StepCalibration.Pair {
        StepCalibration.Pair(start: 1_800_000_000 + i * 900, phoneSteps: phone, strapTicks: ticks)
    }

    private func walk(start: Int) -> [StepSample] {
        (0...900).map { second in
            let counter = (65_500 + 1000 * second / 900) % 65_536
            return StepSample(ts: start + second, counter: counter, activityClass: 1)
        }
    }

    func testRequireEverySecondForCalibrationButKeepOrdinarySteps() {
        let start = 1_800_000_000
        let full = walk(start: start)
        let missingMiddle = Array(full.prefix(216) + full.suffix(217))
        XCTAssertEqual(StepCalibration.pairedTicks(full, start: start), 1000)
        for partial in [Array(full.prefix(451)), Array(full.suffix(451)), missingMiddle] {
            XCTAssertNotNil(StepsCounter.stepsInWindow(partial))
            XCTAssertNil(StepCalibration.pairedTicks(partial, start: start))
        }
        // A single missing second can hide a change in activity, even if a counter delta survives.
        var late = full
        let absent = late.remove(at: 450)
        XCTAssertNil(StepCalibration.pairedTicks(late, start: start))
        late.insert(absent, at: 450)
        XCTAssertEqual(StepCalibration.pairedTicks(late, start: start), 1000)
    }

    func testCountingRowsOrCheckingOnlyTheEndsCannotEstablishCoverage() {
        let start = 1_800_000_000
        var rows = walk(start: start)
        XCTAssertNil(StepCalibration.pairedTicks(rows, start: start + 1))
        rows[500] = rows[499]
        XCTAssertNil(StepCalibration.pairedTicks(rows, start: start))
        XCTAssertNil(StepCalibration.pairedTicks([], start: start))
    }

    func testRepeatedPartialWalksCannotReplaceTheDivisor() {
        let full = walk(start: 0)
        let partial = Array(full.prefix(451))
        let previous = StepsCounter.stepsInWindow(partial)
        XCTAssertEqual(previous, 500)
        let misleading = (0..<8).map { calPair(800, previous ?? 0, $0) }
        XCTAssertEqual(StepCalibration.calibrate(misleading, now: 0)?.ticksPerStep, 0.63)
        for complete in 0...8 {
            let pairs: [StepCalibration.Pair] = (0..<8).compactMap { i in
                let start = 1_800_000_000 + i * 900
                let stream = walk(start: start)
                let rows = i < complete ? stream : Array(stream.prefix(451))
                guard let ticks = StepCalibration.pairedTicks(rows, start: start) else { return nil }
                return calPair(800, ticks, i)
            }
            XCTAssertEqual(pairs.count, complete)
            XCTAssertEqual(StepCalibration.calibrate(pairs, now: 0)?.ticksPerStep, complete == 8 ? 1.25 : nil)
        }
    }

    func testTheMedianOfWalkingWindowsBecomesTheDivisor() {
        // Eight walks at 1.10 to 1.30 ticks per step, plus windows that must not count.
        let walks = [(1000, 1100), (1200, 1380), (900, 1035), (1500, 1800), (1100, 1265), (800, 920), (1300, 1560), (1000, 1170)]
            .enumerated().map { calPair($0.element.0, $0.element.1, $0.offset) }
        let ignored = [calPair(300, 900, 20), calPair(1200, 50, 21)]   // phone barely walking; strap not counting
        let result = StepCalibration.calibrate(walks + ignored, now: 7)
        XCTAssertEqual(result?.windows, 8)
        XCTAssertEqual(result?.ticksPerStep, 1.15)   // sorted 1.10 1.15 1.15 1.15 [1.15] 1.17 1.20 1.20
        XCTAssertEqual(result?.phoneSteps, walks.reduce(0) { $0 + $1.phoneSteps })
        XCTAssertEqual(result?.at, 7)
    }

    func testTwoHoursOfWalkingAreNeeded() {
        let seven = (0..<7).map { calPair(1000, 1200, $0) }
        XCTAssertNil(StepCalibration.calibrate(seven, now: 0))
        XCTAssertNotNil(StepCalibration.calibrate(seven + [calPair(1000, 1200, 7)], now: 0))
        XCTAssertEqual(StepCalibration.minWindows, 8)
        XCTAssertEqual(StepCalibration.windowSeconds, 900)
    }

    /// Permission takes precedence over walking history, even after a previous successful calibration.
    func testTheNoteNamesTheRealReason() {
        typealias Cal = StepCalibration
        XCTAssertEqual(Cal.note(access: .denied, hasResult: false, lastRunFound: false), .denied)
        XCTAssertEqual(Cal.note(access: .denied, hasResult: true, lastRunFound: nil), .denied)
        XCTAssertEqual(Cal.note(access: .notAsked, hasResult: false, lastRunFound: false), .askOnce)
        XCTAssertEqual(Cal.note(access: .notAsked, hasResult: true, lastRunFound: nil), .askOnce)
        XCTAssertEqual(Cal.note(access: .notAsked, hasResult: false, lastRunFound: nil), .askOnce)
        XCTAssertEqual(Cal.note(access: .allowed, hasResult: false, lastRunFound: false), .notEnough)
        XCTAssertEqual(Cal.note(access: .allowed, hasResult: false, lastRunFound: nil), .explain)
        XCTAssertEqual(Cal.note(access: .allowed, hasResult: true, lastRunFound: false), .learned)
        XCTAssertEqual(Cal.note(access: .unavailable, hasResult: false, lastRunFound: false), .unavailable)
    }

    func testOnlyQuarterHoursThatEndByTheLastStrapSampleCanCalibrate() {
        let hour = 1_800_000_000
        func starts(_ elapsed: Int) -> [Int] {
            StepCalibration.windowStarts(hour: hour, syncedThrough: hour + elapsed)
        }
        XCTAssertEqual(starts(-1), [])
        XCTAssertEqual(starts(899), [])
        XCTAssertEqual(starts(900), [hour])
        XCTAssertEqual(starts(2699), [hour, hour + 900])
        XCTAssertEqual(starts(3600), [hour, hour + 900, hour + 1800, hour + 2700])
        XCTAssertEqual(starts(7200), starts(3600))
    }

    func testAnImplausibleOrInconsistentSetChangesNothing() {
        // A strap counting four ticks a step is outside 0.5 to 3.
        XCTAssertNil(StepCalibration.calibrate((0..<10).map { calPair(1000, 4000, $0) }, now: 0))
        // Windows that disagree wildly (0.6 to 2.4) are not one walking pattern.
        let scattered = [600, 900, 1200, 1500, 1800, 2100, 2400, 700, 2300, 1000].enumerated()
            .map { calPair(1000, $0.element, $0.offset) }
        XCTAssertNil(StepCalibration.calibrate(scattered, now: 0))
    }
}
