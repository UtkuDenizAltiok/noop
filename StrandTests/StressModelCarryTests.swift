import XCTest
import WhoopStore
@testable import Strand

/// StressModel carry (#543). The Today "Stress" metric derives against a 30-day RHR/HRV baseline. Today's
/// own daily row is often vitals-less until the overnight is analyzed (especially right after an app update
/// relaunches and re-runs the analyze pass), and every OTHER Today vital carries last night's value — Stress
/// used to be the one card that didn't, so it dropped to "Calibrating" while the rest showed numbers. These
/// pin the carry: score the newest day that actually has RHR/HRV. Twin of the Android StressModelTest.
final class StressModelCarryTests: XCTestCase {

    private func day(_ d: String, rhr: Int?, hrv: Double?) -> DailyMetric {
        DailyMetric(day: d, totalSleepMin: nil, efficiency: nil, deepMin: nil, remMin: nil,
                    lightMin: nil, disturbances: nil, restingHr: rhr, avgHrv: hrv, recovery: nil,
                    strain: nil, exerciseCount: nil)
    }

    // 31 days that all carry RHR + HRV: a full 30-day baseline plus one more scorable day.
    private var baseline: [DailyMetric] {
        (1...30).map { day(String(format: "2026-06-%02d", $0), rhr: 55, hrv: 60) }
            + [day("2026-07-01", rhr: 55, hrv: 60)]
    }

    func testVitalsLessTodayCarriesInsteadOfCalibrating() {
        // Control: today HAS vitals → builds (unchanged).
        XCTAssertNotNil(StressModel(days: baseline + [day("2026-07-02", rhr: 58, hrv: 45)], stored: []))
        // The fix: today has NO RHR/HRV yet (the post-update window) but a prior day does → carries, not nil.
        XCTAssertNotNil(StressModel(days: baseline + [day("2026-07-02", rhr: nil, hrv: nil)], stored: []),
                        "a vitals-less today must carry the last day with RHR/HRV, not calibrate")
    }

    func testInvalidStoredValuesAndMissingVitalsCannotInventAStressBand() {
        let d = "2026-07-02"
        let bad = day(d, rhr: 0, hrv: .nan)
        for value in [Double.nan, .infinity, -.infinity, -1, 3.01] {
            XCTAssertNil(StressModel(days: [bad], stored: [(d, value)]))
        }
        let prior = day("2026-07-01", rhr: 0, hrv: -1)
        XCTAssertNil(StressModel(days: [prior, day(d, rhr: 62, hrv: 51)], stored: []))
        for value in [0.0, 3.0] {
            let model = StressModel(days: [bad], stored: [(d, value)])
            XCTAssertEqual(model?.score, value)
            XCTAssertNil(model?.rhrToday)
            XCTAssertNil(model?.hrvToday)
        }
    }

    func testInvalidRowDoesNotReplaceRealStressOrDistortItsBaseline() throws {
        let latest = day("2026-07-02", rhr: 62, hrv: 51)
        let rows = [day("2026-06-29", rhr: 53, hrv: 66), day("2026-06-30", rhr: 59, hrv: 58)]
        let expected = try XCTUnwrap(StressModel(days: rows + [latest], stored: []))
        let actual = try XCTUnwrap(StressModel(days: rows + [
            day("2026-07-01", rhr: -1, hrv: .infinity), latest,
            day("2026-07-03", rhr: 0, hrv: 0)
        ], stored: [("2026-07-03", 90)]))
        XCTAssertEqual(actual.score, expected.score, accuracy: 1e-12)
        XCTAssertEqual(actual.dayKey, "2026-07-02")
        XCTAssertEqual(actual.fullTrend.count, expected.fullTrend.count)
        XCTAssertEqual(actual.rhrDelta, 6)
        XCTAssertEqual(actual.hrvDelta, -11)
    }

    // Same 4,096 cases as StressModelTest. Feed low-to-high bytes of the score
    // in millionths and the selected inputs into 64-bit FNV-1a.
    func testStressEvidenceOracle() {
        let rates: [Int?] = [nil, -1, 0, 42, 51, 56, 70, 91]
        let intervals: [Double?] = [nil, .nan, .infinity, -1, 0, 35, 59, 81]
        let saved: [Double?] = [nil, .nan, -.infinity, -1, 0, 2.25, 3, 5]
        var hash: UInt64 = 14_695_981_039_346_656_037
        for n in 0..<4096 {
            let i = n / 512
            let history = [day("2026-07-01", rhr: 52, hrv: 64),
                           day("2026-07-02", rhr: rates[i], hrv: intervals[7-i]),
                           day("2026-07-03", rhr: rates[n%8], hrv: intervals[(n/8)%8])]
            let stored: [(day: String, value: Double)] = saved[(n/64)%8].map { [("2026-07-03", $0)] } ?? []
            let m = StressModel(days: history, stored: stored)
            let fields: [Int] = [m.map { Int(($0.score * 1_000_000).rounded()) } ?? -1,
                                 m?.usingStored == true ? 1 : 0, m?.rhrToday ?? -1,
                                 m?.hrvToday.map { Int($0) } ?? -1, m?.fullTrend.count ?? -1]
            for field in fields {
                for shift in stride(from: 0, to: 32, by: 8) {
                    hash = (hash ^ UInt64((field >> shift) & 255)) &* 1_099_511_628_211
                }
            }
        }
        XCTAssertEqual(hash, 2532007731697866904)
    }

    func testNoVitalsAnywhereStillCalibrates() {
        // Genuine cold start: no day has RHR/HRV and nothing stored → honestly calibrating (nil).
        let days = (1...5).map { day("2026-07-0\($0)", rhr: nil, hrv: nil) }
        XCTAssertNil(StressModel(days: days, stored: []))
    }

    func testStoredStressOnLatestVitalsLessDayIsUsedNotSkipped() {
        // An imported latest day carries a STORED stress value but no RHR/HRV (e.g. a Xiaomi / Garmin /
        // WHOOP export). The original gate honoured it; the carry must NOT skip it back to an older vitals
        // day. The stored 2.5 must win over any derived carry.
        let days = baseline + [day("2026-07-02", rhr: nil, hrv: nil)]
        let model = StressModel(days: days, stored: [(day: "2026-07-02", value: 2.5)])
        XCTAssertNotNil(model)
        XCTAssertEqual(model?.score ?? -1, 2.5, accuracy: 0.001,
                       "the latest day's stored stress must win over a carry")
    }
}
