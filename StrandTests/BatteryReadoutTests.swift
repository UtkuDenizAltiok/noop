import XCTest
import StrandAnalytics
@testable import Strand

/// The Battery live-readout resolver: maps the registry's three liveReadout ids to short display strings
/// bound directly to LiveState's banked battery state, returning "--" when there is no estimate yet
/// (#713, Test Centre). No em-dashes.
@MainActor
final class BatteryReadoutTests: XCTestCase {

    func testReadoutResolvesCurrentSocDaysLeftAndSlopeSource() {
        let live = LiveState()
        let h = 3600
        live.bankBatterySample(100, now: 0)
        live.bankBatterySample(90, now: 10 * h)   // 1 %/h measured, 90% -> 90h -> 3.8 days
        XCTAssertEqual(live.batteryReadout("currentSoc"), "90%")
        XCTAssertEqual(live.batteryReadout("estimateDaysLeft"), "~3.8 days")
        XCTAssertEqual(live.batteryReadout("slopeSource"), "measured")
    }

    func testBatteryHistoryCannotReplaceALiveCorrectionOrAdmitInvalidLevels() {
        let live = LiveState()
        live.bankBatterySample(75, now: 500)
        live.seedBatterySamples([(500, 60), (200, 80), (200, 81), (400, .nan), (2, 101), (3, -1)])
        XCTAssertEqual(live.batterySamples.map { $0.soc }, [80, 75])
        live.bankBatterySample(76, now: 500)
        XCTAssertEqual(live.batterySamples.map { $0.soc }, [80, 76])
        live.bankBatterySample(76, now: 400)
        XCTAssertEqual(live.batterySamples.map { $0.ts }, [200, 400])
        live.bankBatterySample(76, now: 401)
        XCTAssertEqual(live.batterySamples.count, 2)
        var notifications: [Double] = []
        live.onBatteryUpdate = { notifications.append($0) }
        for value in [Double.nan, .infinity, -1, 101, 100, 0] { live.setBattery(value) }
        XCTAssertEqual(notifications, [100, 0])
        XCTAssertEqual(live.batteryPct, 0)
    }

    func testReadoutUnknownIdIsDash() {
        let live = LiveState()
        XCTAssertEqual(live.batteryReadout("currentSoc"), "--")
        XCTAssertEqual(live.batteryReadout("nope"), "--")
    }
}
