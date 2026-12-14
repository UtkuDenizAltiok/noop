import Foundation
@testable import StrandAnalytics
import WhoopProtocol

/// Offline benchmark only. One row per recording, with peak locations in milliseconds.
/// No breath labels enter this process. Keep failures in their original positions as JSON null.
enum BreathBenchmark {
    static func run() throws {
        let recordings = try JSONDecoder().decode([[Int]].self, from: FileHandle.standardInput.readDataToEndOfFile())
        let estimates: [[Double?]] = recordings.map { peaks in
            guard let first = peaks.first, let last = peaks.last, first >= 0, last <= 480_000,
                  zip(peaks, peaks.dropFirst()).allSatisfy({ $0 < $1 }) else {
                return Array(repeating: nil, count: 4)
            }
            let rr = zip(peaks, peaks.dropFirst()).map { previous, current in
                RRInterval(ts: current / 1000, rrMs: current - previous)
            }
            let shipped = SleepStager.respRateFromRR(rr, start: 0, end: 480)
            func candidate(fine: Bool, gaps: Bool) -> Double {
                Breathing.rate(rr, start: 0, end: 480, refinePeaks: fine, splitAtGaps: gaps)
            }
            return [shipped, candidate(fine: true, gaps: false), candidate(fine: false, gaps: true),
                    candidate(fine: true, gaps: true)].map { $0.isFinite ? $0 : nil }
        }
        FileHandle.standardOutput.write(try JSONEncoder().encode(estimates))
    }
}
