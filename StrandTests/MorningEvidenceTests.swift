import Foundation
import XCTest
import WhoopStore
@testable import Strand

final class MorningEvidenceTests: XCTestCase {
    #if DEBUG
    func testEveryDemoNightHasOneClockAndEfficiency() async throws {
        struct Segment: Decodable { let start, end: Int; let stage: String }
        let store = try await WhoopStore.inMemory()
        try await AppleDemoSeeder.seed(into: store)
        let nights = try await store.sleepSessions(deviceId: AppleDemoSeeder.whoop, from: 0,
                                                   to: Int(Date.distantFuture.timeIntervalSince1970), limit: 500)
        XCTAssertEqual(nights.count, 120)
        var spanErrors = 0, efficiencyErrors = 0
        for night in nights {
            let json = try XCTUnwrap(night.stagesJSON)
            let segments = try JSONDecoder().decode([Segment].self, from: Data(json.utf8))
            var cursor = night.startTs, asleep = 0
            for segment in segments {
                XCTAssertEqual(segment.start, cursor)
                XCTAssertGreaterThan(segment.end, cursor)
                if segment.stage != "wake" { asleep += segment.end - cursor }
                cursor = segment.end
            }
            if cursor != night.endTs { spanErrors += 1 }
            let pct = Double(asleep) * 100 / Double(night.endTs - night.startTs)
            if abs(pct - (night.efficiency ?? 0)) > 0.051 { efficiencyErrors += 1 }
        }
        XCTAssertEqual(spanErrors, 0)
        XCTAssertEqual(efficiencyErrors, 0)
    }
    #endif
}

extension MorningEvidenceTests {
    func testMissingDayCannotBorrowAdviceFromLatestDay() {
        let days = (1...24).map { n in
            DailyMetric(day: String(format: "2026-03-%02d", n), totalSleepMin: 480, efficiency: 91,
                        deepMin: 90, remMin: 100, lightMin: 290, disturbances: 2, restingHr: 51 + n % 4,
                        avgHrv: 68 + Double(n % 6), recovery: 85, strain: 40, exerciseCount: 1,
                        spo2Pct: nil, skinTempDevC: nil, respRateBpm: nil)
        }
        XCTAssertNotEqual(MorningReadout.readiness(days, selected: "2026-03-24").level, .insufficient)
        for key in ["2026-03-26", "2026-02-28", "2026-03-20"] {
            XCTAssertEqual(MorningReadout.readiness(days.filter { $0.day != key }, selected: key).level, .insufficient)
        }
    }

    @MainActor
    func testDatedReadingKeepsItsOwnSource() {
        let march = "2026-03-29", february = "2026-02-20"
        let hint = { (own: Bool, previous: String?) in
            MorningReadout.vitalHint("today", hasOwn: own, priorDay: previous)
        }
        XCTAssertEqual(hint(true, march), "today")
        XCTAssertEqual(hint(true, nil), "today")
        XCTAssertNil(hint(false, nil))
        XCTAssertTrue(hint(false, march)?.contains(MorningReadout.recordedDate(march)) == true)
        XCTAssertTrue(hint(false, february)?.contains(MorningReadout.recordedDate(february)) == true)
        XCTAssertNotEqual(hint(false, march), hint(false, february))
    }

    func testStepSourceAndMissingDay() {
        let rows = ["2026-03-28": 7200.0, "2026-03-29": 0.0, "2026-03-31": 300.0]
        let step = { (day: String, measured: Int?, apple: Int?, strapOnly: Bool) in
            MorningReadout.steps(for: day, measured: measured, apple: apple, estimates: rows, strapOnly: strapOnly)
        }
        XCTAssertNil(step("2026-03-30", nil, nil, true).count)
        XCTAssertNil(step("2026-04-01", nil, 900, true).count)
        XCTAssertEqual(step("2026-03-29", nil, 900, true), .init(count: 0, imported: false))
        XCTAssertEqual(step("2026-03-28", 0, 900, true), .init(count: 0, imported: false))
        XCTAssertEqual(step("2026-03-28", nil, 900, false), .init(count: 900, imported: true))
        XCTAssertEqual(step("2026-03-28", nil, nil, false), .init(count: 7200, imported: false))
    }

    func testHistoryCannotBeInferredFromLiveConnection() {
        func notice(_ receiving: Bool = false, pending: Bool = false, empty: Bool = false,
                    failed: Bool = false, night: Bool = false, connected: Bool = true, whoop: Bool = true) -> MorningHistory? {
            MorningHistory.resolve(whoop: whoop, connected: connected, receiving: receiving, pending: pending,
                                   empty: empty, failed: failed, hasNight: night)
        }
        XCTAssertNil(notice())
        XCTAssertNil(notice(true, pending: true, connected: false))
        XCTAssertNil(notice(true, whoop: false))
        XCTAssertEqual(notice(true, pending: true, empty: true, failed: true, night: true), .receiving)
        XCTAssertEqual(notice(pending: true, night: true), .pending)
        XCTAssertEqual(notice(empty: true), .empty)
        XCTAssertNil(notice(empty: true, night: true))
        XCTAssertEqual(notice(pending: true, failed: true), .interrupted)
        XCTAssertNil(notice(failed: true, night: true))
        XCTAssertNil(notice(night: true))
    }

    func testLatestScoresStayProvisionalUntilTheActualLocalRefreshEnds() {
        func notice(connected: Bool = true, receiving: Bool = false, pending: Bool = false,
                    failed: Bool = false, updating: Bool = true) -> MorningHistory? {
            MorningHistory.resolve(whoop: true, connected: connected, receiving: receiving,
                                   pending: pending, empty: false, failed: failed, hasNight: true,
                                   updating: updating)
        }
        XCTAssertEqual(notice(receiving: true), .receiving)
        XCTAssertEqual(notice(pending: true), .pending)
        XCTAssertEqual(notice(pending: true, failed: true), .interrupted)
        XCTAssertEqual(notice(), .updating)
        XCTAssertEqual(notice(connected: false), .updating)
        XCTAssertNil(notice(updating: false))
        XCTAssertNil(notice(connected: false, updating: false))
    }

    private func sampleNight(end: Int = 1_800_000_000, awake: Double = 60) -> Night {
        let row = CachedSleepSession(startTs: end - 8 * 3600, endTs: end, efficiency: nil,
                                     restingHr: nil, avgHrv: nil, stagesJSON: nil)
        return Night(session: row, stages: Stages(awake: awake, light: 260, deep: 80, rem: 80))
    }

    func testStageTotalsMustAgreeWithTheClockAndEachOther() {
        XCTAssertTrue(MorningReadout.hasCoherentStages(sampleNight()))
        XCTAssertTrue(MorningReadout.hasCoherentStages(sampleNight(awake: 60.1)))
        XCTAssertFalse(MorningReadout.hasCoherentStages(sampleNight(awake: 47)))
        XCTAssertFalse(MorningReadout.hasCoherentStages(sampleNight(awake: 79)))
        var night = sampleNight()
        night.realSegments = [.init(stage: .deep, start: 0, end: 5000),
                              .init(stage: .light, start: 5100, end: 13000),
                              .init(stage: .rem, start: 12900, end: 28800)]
        XCTAssertFalse(MorningReadout.hasCoherentStages(night), "A gap and overlap can cancel in the total")
    }

    func testWakeDateUsesCalendarDaysAcrossClockChange() throws {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Berlin"))
        let wake = try XCTUnwrap(berlin.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 8)))
        let night = sampleNight(end: Int(wake.timeIntervalSince1970))
        XCTAssertNil(MorningReadout.previousWake(night, now: wake.addingTimeInterval(3600), calendar: berlin))
        XCTAssertEqual(MorningReadout.previousWake(night, now: wake.addingTimeInterval(23 * 3600), calendar: berlin), wake)
        XCTAssertEqual(MorningReadout.previousWake(night, now: wake.addingTimeInterval(70 * 86400), calendar: berlin), wake)
    }
}

extension MorningEvidenceTests {
    func testImportedTotalsHaveNoInventedStageOrder() {
        let night = sampleNight()
        XCTAssertTrue(night.intervals.isEmpty)
        XCTAssertEqual(night.stages.asleep, 420)
    }

    func testOnlyRecordedAndContinuousStagesCanBeDrawnAgainstTheClock() {
        var night = sampleNight()
        night.realSegments = [.init(stage: .deep, start: 0, end: 4800),
                              .init(stage: .light, start: 4800, end: 20400),
                              .init(stage: .awake, start: 20400, end: 24000),
                              .init(stage: .rem, start: 24000, end: 28800)]
        XCTAssertEqual(night.intervals.count, 4)
        night.realSegments?[1].start = 5400
        XCTAssertTrue(night.intervals.isEmpty)
        night.realSegments?[1].start = 4200
        XCTAssertTrue(night.intervals.isEmpty)
    }
}

extension MorningEvidenceTests {
    @MainActor
    func testReturningWearerIsDifferentFromFirstUse() {
        func row(_ key: String, _ minutes: Double?) -> DailyMetric {
            DailyMetric(day: key, totalSleepMin: minutes, efficiency: nil, deepMin: nil, remMin: nil, lightMin: nil,
                        disturbances: nil, restingHr: nil, avgHrv: nil, recovery: nil, strain: nil, exerciseCount: nil,
                        spo2Pct: nil, skinTempDevC: nil, respRateBpm: nil)
        }
        let rows = [row("2026-03-16", 420), row("2026-03-31", nil), row("2026-04-04", 450), row("2025-11-28", 330)]
        XCTAssertNil(MorningReadout.lastSleepBeforeBreak([], today: "2026-03-31"))
        XCTAssertNil(MorningReadout.lastSleepBeforeBreak(rows, today: "2026-03-30"))
        XCTAssertEqual(MorningReadout.lastSleepBeforeBreak(rows, today: "2026-03-31"), "2026-03-16")
        XCTAssertNil(MorningReadout.lastSleepBeforeBreak(rows + [row("2026-03-30", 370)], today: "2026-03-31"))
        XCTAssertNil(MorningReadout.lastSleepBeforeBreak(rows + [row("2026-03-31", 390)], today: "2026-03-31"))
    }
}
