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
