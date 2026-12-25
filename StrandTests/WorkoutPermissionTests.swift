import CoreLocation
import XCTest
@testable import Strand

@MainActor
final class WorkoutLocationSpy: WorkoutLocationClient {
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    private(set) var requests = 0
    private(set) var starts = 0
    private(set) var stops = 0
    func requestWhenInUseAuthorization() { requests += 1 }
    func startUpdatingLocation() { starts += 1 }
    func stopUpdatingLocation() { stops += 1 }
}

@MainActor
final class WorkoutPermissionTests: XCTestCase {
    private let client = WorkoutLocationSpy()
    private var created = 0
    private let start: Int64 = 1_750_000_000_000
    private let suite = "noop.workouts.tests.\(UUID().uuidString)"
    private lazy var defaults = UserDefaults(suiteName: suite)!

    private func recorder() -> GpsWorkoutRecorder {
        let suite = self.suite
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: suite) }
        return GpsWorkoutRecorder(routeDefaults: defaults) { [unowned self] _ in
            created += 1
            return client
        }
    }

    private func fix(_ second: Int, latitude: Double) -> CLLocation {
        CLLocation(coordinate: .init(latitude: latitude, longitude: 0), altitude: 0,
                   horizontalAccuracy: 5, verticalAccuracy: 5,
                   timestamp: Date(timeIntervalSince1970: Double(start) / 1000 + Double(second)))
    }

    func testFreshStartRequestsOnlyOnUserActionAndHonoursDenial() {
        let rec = recorder()
        XCTAssertEqual(created, 0)
        rec.start(startMs: start)
        XCTAssertEqual(client.requests, 1)
        XCTAssertEqual(client.starts, 0)
        rec.pause()
        client.authorizationStatus = .denied
        rec.resume()
        XCTAssertEqual(client.requests, 1)
        XCTAssertEqual(client.starts, 0)
        rec.stop()
    }

    func testPausedRestoreDoesNotCreateClientUntilResume() {
        let rec = recorder()
        rec.restore(startMs: start, pausedAtMs: start + 5_000, pausedDurationMs: 0)
        XCTAssertFalse(rec.isRecording)
        XCTAssertEqual(created, 0)
        XCTAssertEqual(client.requests, 0)
        rec.resume()
        XCTAssertEqual(created, 1)
        XCTAssertEqual(client.requests, 1)
        rec.stop()
    }

    func testActiveRestoreOnlyRestartsAnAuthorizedRoute() {
        let rec = recorder()
        rec.restore(startMs: start, pausedAtMs: nil, pausedDurationMs: 0)
        XCTAssertEqual(client.requests, 0)
        XCTAssertEqual(client.starts, 0)
        client.authorizationStatus = .authorizedAlways
        rec.restore(startMs: start, pausedAtMs: nil, pausedDurationMs: 0)
        XCTAssertEqual(client.requests, 0)
        XCTAssertEqual(client.starts, 1)
        rec.stop()
        rec.resume()
        XCTAssertFalse(rec.isRecording)
        XCTAssertEqual(client.starts, 1)
    }

    func testPauseSavesShortRouteAndRestoreDoesNotLoseItOrStartTracking() {
        client.authorizationStatus = .authorizedAlways
        let first = recorder()
        first.start(startMs: start)
        first.receive([fix(0, latitude: 51), fix(5, latitude: 51.0002)])
        first.pause()
        XCTAssertEqual(client.stops, 1)
        XCTAssertEqual(ActiveRouteStore.load(from: defaults)?.count, 2)
        let second = recorder()
        second.restore(startMs: start, pausedAtMs: start + 6_000, pausedDurationMs: 0)
        XCTAssertEqual(client.starts, 1)
        second.receive([fix(10, latitude: 51.0004)])
        XCTAssertEqual(second.pointCount, 2)
        XCTAssertEqual(second.distanceM, first.distanceM, accuracy: 0.01)
        XCTAssertEqual(ActiveRouteStore.load(from: defaults)?.count, 2)
        second.stop()
        XCTAssertNil(ActiveRouteStore.load(from: defaults))
    }

    func testCachedFixBeforeStartAndOutOfOrderFixesDoNotAddDistance() {
        client.authorizationStatus = .authorizedAlways
        let rec = recorder()
        rec.start(startMs: start)
        rec.receive([fix(-200, latitude: 40), fix(0, latitude: 51), fix(-1, latitude: 10),
                     fix(0, latitude: 10), fix(5, latitude: 51.0002)])
        XCTAssertEqual(rec.pointCount, 2)
        XCTAssertEqual(rec.distanceM, 22.24, accuracy: 0.1)
        rec.stop()
    }

    func testCachedPositionCannotReplaceAValidSavedRoute() {
        client.authorizationStatus = .authorizedAlways
        let rec = recorder()
        let saved = [WorkoutRoutePoint(lat: 51, lon: 0, accuracyM: 5, tMs: start + 3_000)]
        ActiveRouteStore.store(saved, into: defaults)
        rec.restore(startMs: start, pausedAtMs: nil, pausedDurationMs: 0)
        rec.receive([fix(-60, latitude: 30), fix(3, latitude: 51), fix(6, latitude: 51.0001)])
        XCTAssertEqual(rec.pointCount, 2)
        XCTAssertEqual(rec.capturedRoute()?.points?.first, saved.first)
        XCTAssertEqual(ActiveRouteStore.load(from: defaults), saved)
        rec.stop()
    }
}

#if DEBUG
@MainActor
final class MacTestHostTests: XCTestCase {
    func testHostedTestsSkipOrdinaryStartup() {
        XCTAssertTrue(StrandLaunch.isTestHost)
        XCTAssertEqual(ProcessInfo.processInfo.environment["NOOP_UNIT_TESTS"], "1")
    }

    func testNormalLaunchAndXCTestFallbacks() {
        XCTAssertFalse(StrandLaunch.usesTestHost([:]))
        XCTAssertFalse(StrandLaunch.usesTestHost(["NOOP_UNIT_TESTS": "0", "XCTestBundlePath": ""]))
        XCTAssertTrue(StrandLaunch.usesTestHost(["NOOP_UNIT_TESTS": "1"]))
        XCTAssertTrue(StrandLaunch.usesTestHost(["XCTestConfigurationFilePath": "unit-tests"]))
        XCTAssertTrue(StrandLaunch.usesTestHost(["XCTestBundlePath": "unit-tests"]))
    }
}
#endif
