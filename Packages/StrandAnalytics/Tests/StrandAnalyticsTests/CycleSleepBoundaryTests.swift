import XCTest
@testable import StrandAnalytics

final class CycleSleepBoundaryTests: XCTestCase {
    typealias Cycle = PhysiologicalSteps

    func testEditedEveningAndSplitNightOpenOneCycleButAfternoonDoesNotReplaceIt() {
        let early = Cycle.SleepBlock(onset: 20 * 3600, end: 22 * 3600, id: "bed", editedOnset: 19 * 3600)
        let tail = Cycle.SleepBlock(onset: 22 * 3600 + 600, end: 25 * 3600, id: "tail")
        let nap = Cycle.SleepBlock(onset: 36 * 3600, end: 43 * 3600, id: "nap")
        for order in [[nap, early, tail], [tail, nap, early]] {
            let selected = Cycle.classifyForCycle(order, offsetSec: 0, habitualMidsleepSec: nil)
            XCTAssertEqual(selected.filter { $0.kind == .mainSleep }.map(\.id).sorted(), ["bed", "tail"])
        }
        let shift = 15 * 3600 + 1800
        XCTAssertEqual(Cycle.classifyForCycle([nap], offsetSec: 0, habitualMidsleepSec: nil)[0].kind, .nap)
        XCTAssertEqual(Cycle.classifyForCycle([nap], offsetSec: 0, habitualMidsleepSec: shift)[0].kind, .mainSleep)
        let explicit = Cycle.SleepBlock(onset: nap.onset, end: nap.end, kind: .nap)
        XCTAssertEqual(Cycle.classifyForCycle([explicit], offsetSec: 0, habitualMidsleepSec: shift)[0].kind, .nap)
    }

    func testCycleBoundaryOracle() {
        var hash: UInt64 = 14695981039346656037
        var totals = [0, 0, 0, 0, 0, 0]
        for offset in [-25200, 0, 20700] {
            for minute in 0..<1440 {
                let t = minute * 60
                let start = 1_767_225_600 + t - offset
                for (i, length) in [10799, 10800, 25200].enumerated() {
                    let block = Cycle.SleepBlock(onset: start + 1800, end: start + length, editedOnset: start)
                    for (j, usual) in [nil, (t + length / 2) % 86400].enumerated() {
                        let chosen = Cycle.classifyForCycle([block], offsetSec: offset,
                                                            habitualMidsleepSec: usual)[0].kind == .mainSleep
                        if chosen { totals[2 * i + j] += 1 }
                        hash = (hash ^ (chosen ? 1 : 0)) &* 1099511628211
                    }
                }
            }
        }
        XCTAssertEqual(totals, [0, 0, 2700, 4320, 3240, 4320])
        XCTAssertEqual(String(hash, radix: 16), "a921393b38abc085")
    }
}
