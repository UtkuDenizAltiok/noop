import XCTest
@testable import Strand

/// Snapshot creation, calendar attribution and receipt of a reading are three different events.
final class WidgetReadingTests: XCTestCase {
    private let noon = Date(timeIntervalSince1970: 1_767_268_800) // 2026-01-01 12:00 UTC
    private var utc: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    private func sample(_ time: Date) -> WidgetSnapshot {
        var snap = WidgetSnapshot(recovery: 79, bpm: 66, batteryPct: 63, bonded: true, updated: time,
                                  effort: 28, rest: 83, hrv: 48, restingHr: 53,
                                  effortDisplay: "5.9", effortWhoop: true)
        snap.scoreDay = "2026-01-01"
        snap.heartSampleAt = time
        snap.connected = true
        return snap
    }

    func testSteadyPulseOffersOnlyRealMinutesAndRecoversAfterClockChange() {
        var clock = WidgetPulseClock()
        var offers: [Int] = []
        for tick in 0..<18_000 {
            let at = noon.addingTimeInterval(Double(tick) / 100)
            if clock.record(at: at) { offers.append(tick) }
        }
        XCTAssertEqual(offers, [0, 6_000, 12_000])
        XCTAssertEqual(clock.receivedAt, noon.addingTimeInterval(179.99))
        XCTAssertTrue(clock.record(at: noon.addingTimeInterval(-15)))
        XCTAssertEqual(clock.receivedAt, noon.addingTimeInterval(-15))
    }

    func testGraphExpiresAndAClockRollbackCannotDrawFuturePoints() {
        let old = sample(noon).recordingTrace([])
        let later = noon.addingTimeInterval(10801)
        XCTAssertTrue(old.timelineDates(from: noon, calendar: utc).contains { $0 >= later })
        let future = [HrPoint(ts: 1_767_268_900, bpm: 68)]
        XCTAssertEqual(HrTrace.prune(future, nowSec: 1_767_268_800), [])
    }

    func testBatteryPublishDoesNotCreateAnotherMinuteOfHeartRate() {
        var first = sample(noon).recordingTrace([])
        let recorded = first.hrSeries ?? []
        XCTAssertEqual(recorded.count, 1)
        for minutes in [2, 8, 15, 16, 60, 181, 240] {
            first.updated = noon.addingTimeInterval(Double(minutes * 60))
            first.batteryPct = 62
            first = first.recordingTrace(first.hrSeries ?? [])
            XCTAssertEqual(first.hrSeries, minutes <= 180 ? recorded : [])
            if minutes > 15 { XCTAssertNil(first.heartReading(at: first.updated).bpm) }
        }
    }

    func testSteadyRealPulseStillMakesANewPointWithoutReloadEveryMinute() {
        let original = sample(noon).recordingTrace([])
        var next = original
        next.updated = noon.addingTimeInterval(80)
        next.heartSampleAt = noon.addingTimeInterval(72)
        XCTAssertFalse(WidgetSnapshot.renderedContentChanged(from: original, to: next))
        let trace = next.recordingTrace(original.hrSeries ?? [])
        XCTAssertEqual(trace.hrSeries?.map(\.bpm), [66, 66])
        XCTAssertEqual(trace.hrSeries?.last?.ts, Int64(noon.timeIntervalSince1970) + 60)
        next.updated = noon.addingTimeInterval(1800)
        next.heartSampleAt = next.updated
        XCTAssertTrue(WidgetSnapshot.renderedContentChanged(from: original, to: next))
    }

    func testAgeUsesReceiptTimeEvenAfterTheEntireTraceHasExpired() {
        let snap = sample(noon.addingTimeInterval(59)).recordingTrace([])
        let exact = noon.addingTimeInterval(59)
        XCTAssertEqual(snap.heartReading(at: exact).bpm, 66)
        XCTAssertFalse(snap.heartReading(at: exact.addingTimeInterval(120)).stale)
        XCTAssertTrue(snap.heartReading(at: exact.addingTimeInterval(121)).stale)
        XCTAssertNil(snap.forDisplay(at: exact.addingTimeInterval(121), calendar: utc).bpm)
        XCTAssertEqual(snap.heartReading(at: exact.addingTimeInterval(900)).bpm, 66)
        for seconds in [901, 10801, 86400] {
            XCTAssertNil(snap.heartReading(at: exact.addingTimeInterval(Double(seconds))).bpm)
        }
    }

    func testUnknownAndFutureReadingsNeverBecomeLive() throws {
        var old = sample(noon)
        old.scoreDay = nil
        old.connected = nil
        old.heartSampleAt = nil
        let legacy = try JSONDecoder().decode(WidgetSnapshot.self, from: JSONEncoder().encode(old))
        XCTAssertNil(legacy.heartReading(at: noon).bpm)
        XCTAssertNil(legacy.forDisplay(at: noon, calendar: utc).recovery)
        XCTAssertEqual(legacy.forDisplay(at: noon, calendar: utc).batteryPct, 63)
        XCTAssertTrue(legacy.recordingTrace([]).hrSeries?.isEmpty == true)
        old.heartSampleAt = noon.addingTimeInterval(90)
        XCTAssertNil(old.heartReading(at: noon).bpm)
        XCTAssertTrue(old.recordingTrace([]).hrSeries?.isEmpty == true)
        old.scoreDay = "2026-01-02"
        XCTAssertNil(old.forDisplay(at: noon, calendar: utc).effort)
    }

    func testLiveRefreshCannotDateOldScoresOrBondAsCurrentConnection() {
        var snap = sample(noon)
        snap.updated = noon.addingTimeInterval(3 * 86400)
        snap.connected = false
        snap.heartSampleAt = snap.updated
        let shown = snap.forDisplay(at: snap.updated, calendar: utc)
        XCTAssertEqual(shown.bpm, 66)
        XCTAssertEqual(shown.connected, false)
        XCTAssertNil(shown.recovery)
        XCTAssertNil(shown.effort)
        XCTAssertNil(shown.effortDisplay)
        XCTAssertNil(shown.rest)
        XCTAssertNil(shown.hrv)
        XCTAssertNil(shown.restingHr)
        XCTAssertNil(snap.forDisplay(at: snap.updated.addingTimeInterval(901), calendar: utc).connected)
        var changed = snap
        changed.scoreDay = "2026-01-04"
        XCTAssertTrue(WidgetSnapshot.renderedContentChanged(from: snap, to: changed))
        changed = snap
        changed.connected = true
        XCTAssertTrue(WidgetSnapshot.renderedContentChanged(from: snap, to: changed))
    }

    func testLogicalRolloverEvenWhenPreviousPublishWasAfterMidnight() {
        let three = noon.addingTimeInterval(15 * 3600)
        let four = three.addingTimeInterval(3600)
        var snap = sample(three)
        XCTAssertEqual(snap.forDisplay(at: three, calendar: utc).recovery, 79)
        XCTAssertNil(snap.forDisplay(at: four, calendar: utc).recovery)
        XCTAssertTrue(WidgetSnapshot.liveUpdateRequiresFullBuild(previous: snap, now: four, calendar: utc))
        snap.scoreDay = "2026-01-02"
        XCTAssertEqual(snap.forDisplay(at: three, calendar: utc).recovery, 79)
        XCTAssertEqual(snap.forDisplay(at: four, calendar: utc).recovery, 79)
    }

    func testTimelineCanRetirePulseAndScoresEvenWhenTheAppStaysClosed() {
        let snap = sample(noon)
        let dates = snap.timelineDates(from: noon, calendar: utc)
        XCTAssertEqual(dates.first, noon)
        XCTAssertTrue(dates.contains { snap.heartReading(at: $0).stale })
        XCTAssertTrue(dates.contains { snap.heartReading(at: $0).bpm == nil })
        XCTAssertTrue(dates.contains { snap.forDisplay(at: $0, calendar: utc).recovery == nil })
        XCTAssertTrue(zip(dates, dates.dropFirst()).allSatisfy { $1.timeIntervalSince($0) >= 300 })
        XCTAssertLessThanOrEqual(dates.count, 5)
    }

    func testAnUnchangedStreamRenewsItsTimelineInfrequentlyAndStopsOnSilence() {
        var stored: WidgetSnapshot?
        var requests: [Int] = []
        for minute in 0...21 {
            var next = sample(noon.addingTimeInterval(Double(minute * 60)))
            if minute > 10 { next.heartSampleAt = stored?.heartSampleAt }
            let reload = WidgetSnapshot.renderedContentChanged(from: stored, to: next)
            if reload { requests.append(minute) }
            if reload || next.hasNewHeartPoint(after: stored) {
                next.timelineRequestedAt = reload ? next.updated : stored?.timelineRequestedAt
                stored = next.recordingTrace(stored?.hrSeries ?? [])
            }
        }
        XCTAssertEqual(requests, [0, 5, 10])
        XCTAssertEqual(stored?.hrSeries?.count, 11)
    }

    func testRollingBackTheClockDoesNotReenableCachedValues() {
        var snap = sample(noon)
        snap.heartSampleAt = noon.addingTimeInterval(-90)
        let earlier = noon.addingTimeInterval(-60)
        let visible = snap.forDisplay(at: earlier, calendar: utc)
        XCTAssertNil(visible.bpm)
        XCTAssertNil(visible.recovery)
        XCTAssertNil(visible.connected)
        XCTAssertNil(snap.heartReading(at: earlier).bpm)
        XCTAssertTrue(WidgetSnapshot.renderedContentChanged(from: snap, to: sample(earlier)))
    }

    func testLogicalDayMatchesTodayAtBothClockChangesWithZeroEffort() throws {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Berlin"))
        for (month, day, prior, hour) in [(3, 29, "2026-03-28", 5), (10, 25, "2026-10-24", 3)] {
            let start = try XCTUnwrap(berlin.date(from: DateComponents(year: 2026, month: month, day: day)))
            let end = start.addingTimeInterval(4 * 3600)
            XCTAssertEqual(berlin.component(.hour, from: end), hour)
            var snap = sample(start)
            snap.scoreDay = prior
            snap.effort = 0
            XCTAssertEqual(snap.forDisplay(at: end.addingTimeInterval(-1), calendar: berlin).effort, 0)
            XCTAssertNil(snap.forDisplay(at: end, calendar: berlin).effort)
            XCTAssertTrue(snap.timelineDates(from: start, calendar: berlin).contains(end))
            XCTAssertTrue(WidgetSnapshot.liveUpdateRequiresFullBuild(previous: snap, now: end, calendar: berlin))
        }
    }

    func testUndatedWidgetUsesOnlySelectedDayAndRestFromThatDay() throws {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: app.appendingPathComponent("StrandiOS/Widgets/WidgetPublish.swift"), encoding: .utf8)
        XCTAssertTrue(source.contains("Repository.resolveToday("))
        XCTAssertFalse(source.contains("restSeries.last?.value"))
        XCTAssertTrue(source.contains("source: \"my-whoop\", days: 2"))
        XCTAssertTrue(source.contains("logicalKey == Repository.logicalDayKey(finished)"))
        XCTAssertTrue(source.contains("model.lastHeartSampleAt"))
        XCTAssertTrue(source.contains("snap.hasNewHeartPoint(after: previous)"))
    }
}
