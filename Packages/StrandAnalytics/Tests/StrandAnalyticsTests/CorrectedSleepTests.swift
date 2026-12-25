import XCTest
import WhoopProtocol
import WhoopStore
@testable import StrandAnalytics

final class CorrectedSleepTests: XCTestCase {
    func testEditedIntervalAndLateBeatsUseOnlyTheRemainingWindow() throws {
        let start = 1_768_514_400, end = start + 8 * 3600, a = start + 3600, b = end - 3600
        let day = AnalyticsEngine.dayString(end, offsetSec: 0)
        let old = SleepSession(start: start, end: end, efficiency: 1,
            stages: [StageSegment(start: start, end: end, stage: "light")], restingHR: 45, avgHRV: 99)
        let stages = try JSONEncoder().encode([StageSegment(start: a, end: b, stage: "light")])
        let edit = CachedSleepSession(startTs: start, endTs: b, efficiency: 0.1, restingHr: 45, avgHrv: 99,
            stagesJSON: String(decoding: stages, as: UTF8.self), userEdited: true, startTsAdjusted: a)
        let hr = stride(from: start, to: end, by: 10).map { HRSample(ts: $0, bpm: $0 < a ? 52 : 60) }
        let beats = (start..<end).map { t in
            RRInterval(ts: t, rrMs: 1000 + (t.isMultiple(of: 2) ? 10 : -10), srcChannel: .whoop5Historical)
        }
        let nap = SleepSession(start: end + 4 * 3600, end: end + 4 * 3600 + 1800, efficiency: 1,
            stages: [], restingHR: 42, avgHRV: 60)
        for mask in 0..<8 {
            let rr = mask & 1 == 0 ? beats.filter { $0.ts < a } : beats
            let windows = mask & 2 == 0 ? [old] : [old, nap]
            let result = AnalyticsEngine.analyzeDay(day: day, hr: hr, rr: rr, profile: UserProfile(),
                tzOffsetSeconds: 0, providedSleep: windows, correctedSleep: [edit], deepHrvWindow: mask & 4 != 0)
            let first = try XCTUnwrap(result.cachedSleep.first)
            XCTAssertEqual(result.cachedSleep.count, windows.count)
            XCTAssertEqual(first.startTs, a)
            XCTAssertEqual(first.endTs, b)
            XCTAssertEqual(first.efficiency, 1)
            XCTAssertEqual(first.restingHr, 60)
            XCTAssertEqual(first.avgHrv, mask & 1 == 0 ? nil : 20)
            XCTAssertEqual(result.daily.restingHr, 60)
            XCTAssertEqual(result.daily.totalSleepMin, 360)
            if let expected = [nil, 20.0, 60.0, 23.076923076923077, nil, nil, nil, nil][mask] {
                XCTAssertEqual(try XCTUnwrap(result.daily.avgHrv), expected, accuracy: 1e-10)
            } else { XCTAssertNil(result.daily.avgHrv) }
        }
    }

    func testWakeDateMoveDropsTheOldTwinAndDoesNotInventMissingHeartData() {
        let midnight = 1_767_225_600
        let start = midnight - 8 * 3600
        let old = SleepSession(start: start, end: midnight + 3600, efficiency: 1, stages: [],
                               restingHR: 43, avgHRV: 80)
        let edit = CachedSleepSession(startTs: start, endTs: midnight - 60, efficiency: 1,
            restingHr: 43, avgHrv: 80, stagesJSON: nil, userEdited: true, startTsAdjusted: start)
        let before = AnalyticsEngine.analyzeDay(day: "2025-12-31", profile: UserProfile(),
            providedSleep: [old], correctedSleep: [edit])
        let after = AnalyticsEngine.analyzeDay(day: "2026-01-01", profile: UserProfile(),
            providedSleep: [old], correctedSleep: [edit])
        XCTAssertEqual(before.cachedSleep.count, 1)
        XCTAssertNil(before.daily.restingHr)
        XCTAssertNil(before.daily.avgHrv)
        XCTAssertTrue(after.cachedSleep.isEmpty)
        XCTAssertNil(after.daily.restingHr)
        XCTAssertNil(after.daily.avgHrv)
    }
}
