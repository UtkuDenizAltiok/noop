import Foundation
@testable import StrandAnalytics
import WhoopProtocol

// The app's heartbeat-rhythm (RSA) breathing estimator, step for step (`SleepStager.respRateFromRR`), with ONE
// candidate change behind `refinePeaks`: each breath peak's time is refined between the 4 Hz grid points by a
// three-point parabola (the standard sub-sample peak interpolation). Without it a breath interval can only be a
// whole number of quarter seconds, so a window's median, and the night's, sits on a coarse ladder
// (60/4.75 = 12.6, 60/4.5 = 13.3, 60/4.25 = 14.1 per minute). With `refinePeaks: false` the result must equal
// the app's own function on every call (`checked`, `mismatches`).

enum Breathing {
    static var checked = 0
    static var mismatches = 0

    /// `clamp: false` keeps an estimate outside the app's plausible range (8-25 per minute), for paced tests
    /// below 8 per minute; the breath-interval limits (2.5-10 s) still apply.
    /// `splitAtGaps: true` is the second candidate: a window holding a gap in the beats is no longer dropped
    /// whole; only the breath intervals whose peaks lie within the detrending half-window (4 s) of a gap are
    /// left out, so no interval spans a gap and none is read from the gap's distorted edges.
    static func rate(_ rr: [RRInterval], start: Int, end: Int, refinePeaks: Bool, clamp: Bool = true,
                     splitAtGaps: Bool = false) -> Double {
        let v = estimate(rr, start: start, end: end, refinePeaks: refinePeaks, clamp: clamp, splitAtGaps: splitAtGaps)
        if !refinePeaks && clamp && !splitAtGaps && checked < 5000 {
            checked += 1
            let app = SleepStager.respRateFromRR(rr, start: start, end: end)
            if !(app == v || (app.isNaN && v.isNaN)) { mismatches += 1 }
        }
        return v
    }

    private static func estimate(_ rr: [RRInterval], start: Int, end: Int, refinePeaks: Bool, clamp: Bool,
                                 splitAtGaps: Bool) -> Double {
        let nan = Double.nan
        if end <= start { return nan }
        let rows = rr.enumerated().filter { $0.element.ts >= start && $0.element.ts <= end }
            .sorted { ($0.element.ts, $0.offset) < ($1.element.ts, $1.offset) }.map(\.element)
            .filter { Double($0.rrMs) >= HRVAnalyzer.rrMinMs && Double($0.rrMs) <= HRVAnalyzer.rrMaxMs }
        if rows.count >= 30 {
            let fraction = HRVAnalyzer.beatAccurateFraction(tsSec: rows.map(\.ts), rrMs: rows.map { Double($0.rrMs) })
            if !HRVAnalyzer.beatValuesAreTrustworthy(beatAccurateFraction: fraction) { return nan }
        }
        let filtered = rows.map { Double($0.rrMs) }
        if filtered.count < 30 { return nan }
        var beatTimes = [Double](repeating: 0, count: filtered.count)
        var spliceAtS: [Double] = []
        var acc = 0.0
        for i in filtered.indices {
            if i > 0 {
                let wallStepS = Double(rows[i].ts - rows[i - 1].ts)
                if wallStepS - filtered[i] / 1000.0 > SleepStager.rsaGapToleranceS { spliceAtS.append(acc) }
            }
            acc += filtered[i] / 1000.0
            beatTimes[i] = acc
        }
        let totalSpanS = beatTimes[beatTimes.count - 1]
        if totalSpanS < SleepStager.rsaWindowS / 2.0 { return nan }
        let dt = 1.0 / SleepStager.rsaResampleHz
        let nGrid = Int(totalSpanS / dt) + 1
        if nGrid < 8 { return nan }
        var grid = [Double](repeating: 0, count: nGrid)
        var seg = 0
        for g in 0..<nGrid {
            let t = Double(g) * dt
            while seg < beatTimes.count - 2 && beatTimes[seg + 1] < t { seg += 1 }
            let t0 = beatTimes[seg], t1 = beatTimes[seg + 1], v0 = filtered[seg], v1 = filtered[seg + 1]
            grid[g] = t1 <= t0 ? v0 : v0 + min(max((t - t0) / (t1 - t0), 0), 1) * (v1 - v0)
        }
        let halfW = max(1, Int((SleepStager.rsaDetrendWindowS * SleepStager.rsaResampleHz / 2.0).rounded()))
        var detrended = [Double](repeating: 0, count: nGrid)
        for i in 0..<nGrid {
            let lo = max(0, i - halfW), hi = min(nGrid - 1, i + halfW)
            var sum = 0.0
            for j in lo...hi { sum += grid[j] }
            detrended[i] = grid[i] - sum / Double(hi - lo + 1)
        }
        if SleepStager.standardDeviation(detrended) <= 1e-9 { return nan }
        let spliceGrid = spliceAtS.map { Int($0 / dt) }
        let minDist = max(2, Int((SleepStager.rsaMinPeakDistanceS * SleepStager.rsaResampleHz).rounded()))
        let windowSamples = max(minDist * 3, Int((SleepStager.rsaWindowS * SleepStager.rsaResampleHz).rounded()))
        var perWindowRates: [Double] = []
        var w = 0
        while w < nGrid {
            let wEnd = min(nGrid, w + windowSamples)
            let spliced = spliceGrid.contains { $0 >= w && $0 < wEnd }
            if (!spliced || splitAtGaps) && wEnd - w >= minDist * 3 {
                let gapsHere = spliceGrid.filter { $0 >= w - halfW && $0 < wEnd + halfW }.map { $0 - w }
                let win = Array(detrended[w..<wEnd])
                let peaks = SleepStager.findPeaks(win, distance: minDist, height: 0.0)
                if peaks.count >= 3 {
                    let at: [Double] = peaks.map { p in
                        guard refinePeaks, p > 0, p < win.count - 1 else { return Double(p) }
                        let a = win[p - 1], b = win[p], c = win[p + 1], den = a - 2 * b + c
                        guard den < 0 else { return Double(p) }
                        return Double(p) + max(-0.5, min(0.5, 0.5 * (a - c) / den))
                    }
                    var intervals: [Double] = []
                    for i in 1..<at.count {
                        if splitAtGaps && gapsHere.contains(where: { Double($0) >= at[i - 1] - Double(halfW)
                                                                       && Double($0) <= at[i] + Double(halfW) }) { continue }
                        let ivS = (at[i] - at[i - 1]) * dt
                        if ivS >= SleepStager.rsaMinBreathIntervalS && ivS <= SleepStager.rsaMaxBreathIntervalS {
                            intervals.append(ivS)
                        }
                    }
                    if intervals.count >= 2 {
                        let med = HRVAnalyzer.median(intervals)
                        if med > 0.0 { perWindowRates.append(60.0 / med) }
                    }
                }
            }
            w += windowSamples
        }
        if perWindowRates.isEmpty { return nan }
        let m = HRVAnalyzer.median(perWindowRates)
        return !clamp || SleepStager.respPlausibleRangeBpm.contains(m) ? m : nan
    }
}
