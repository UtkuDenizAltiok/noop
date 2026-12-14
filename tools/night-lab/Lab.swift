import Foundation
@testable import StrandAnalytics
import WhoopProtocol

// The night lab: NOOP's shipped nightly HRV, resting heart rate and breathing rate beside candidate methods,
// computed from the same beats, so a change is chosen by evidence (handbook features/night-lab.md).
// The shipped numbers come from the app's own functions (`@testable`), never from a copy.

// MARK: - Input

/// One night: NOOP's session span and stages, the strap's beats and heart rate, and, when a chest strap was
/// worn the same night, its beats and heart rate as the reference.
struct Night {
    var label: String
    var start: Int
    var end: Int
    var stages: [StageSegment]
    var rr: [RRInterval]
    var hr: [HRSample]
    var refRR: [RRInterval] = []
    var refHR: [HRSample] = []
    var refName: String? = nil
    var rested: Double? = nil
    var edited = false
    var storedHRV: Double? = nil
    var storedRHR: Int? = nil
    /// Demo only: the breathing rate the synthetic night was generated with (per minute), asleep and in deep sleep.
    var trueBreathing: [String: Double] = [:]
}

// MARK: - Statistics

func lowerBound(_ xs: [Int], _ v: Int) -> Int {
    var lo = 0, hi = xs.count
    while lo < hi { let m = (lo + hi) / 2; if xs[m] < v { lo = m + 1 } else { hi = m } }
    return lo
}
func mean(_ xs: [Double]) -> Double? { xs.isEmpty ? nil : xs.reduce(0, +) / Double(xs.count) }
/// Same rule as `HRVAnalyzer.median` (the mean of the two middle values for an even count).
func median(_ xs: [Double]) -> Double? {
    guard !xs.isEmpty else { return nil }
    let s = xs.sorted(), n = s.count
    return n % 2 == 1 ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2
}
func percentile(_ xs: [Double], _ p: Double) -> Double? {
    guard !xs.isEmpty else { return nil }
    let s = xs.sorted(), pos = p * Double(s.count - 1)
    let lo = Int(pos.rounded(.down)), hi = min(lo + 1, s.count - 1)
    return s[lo] + (s[hi] - s[lo]) * (pos - Double(lo))
}
func sampleSD(_ xs: [Double]) -> Double? {
    guard xs.count >= 2, let m = mean(xs) else { return nil }
    return (xs.reduce(0) { $0 + ($1 - m) * ($1 - m) } / Double(xs.count - 1)).squareRoot()
}
func ranks(_ xs: [Double]) -> [Double] {
    let order = xs.indices.sorted { xs[$0] < xs[$1] }
    var r = [Double](repeating: 0, count: xs.count)
    var i = 0
    while i < order.count {
        var j = i
        while j + 1 < order.count && xs[order[j + 1]] == xs[order[i]] { j += 1 }
        for k in i...j { r[order[k]] = Double(i + j) / 2 + 1 }
        i = j + 1
    }
    return r
}
func pearson(_ a: [Double], _ b: [Double]) -> Double? {
    guard a.count == b.count, a.count >= 3, let ma = mean(a), let mb = mean(b) else { return nil }
    var sab = 0.0, saa = 0.0, sbb = 0.0
    for i in a.indices { let x = a[i] - ma, y = b[i] - mb; sab += x * y; saa += x * x; sbb += y * y }
    return saa > 0 && sbb > 0 ? sab / (saa * sbb).squareRoot() : nil
}
func spearman(_ a: [Double], _ b: [Double]) -> Double? { pearson(ranks(a), ranks(b)) }

// MARK: - Stages

enum Stages {
    /// The stage at `t` in sorted, non-overlapping segments; "?" outside them.
    static func at(_ t: Int, _ segs: [StageSegment]) -> String {
        var lo = 0, hi = segs.count - 1
        while lo <= hi {
            let m = (lo + hi) / 2
            if t < segs[m].start { hi = m - 1 } else if t >= segs[m].end { lo = m + 1 } else { return segs[m].stage }
        }
        return "?"
    }
    static func isSleep(_ s: String) -> Bool { s == "light" || s == "deep" || s == "rem" }
}

// MARK: - Beat cleaning (the app's rule, with the kept indices exposed)

enum Clean {
    /// `HRVAnalyzer`'s range filter and Malik 20 % local-median rule, returning the ORIGINAL indices it keeps,
    /// so a time-aware variant can also see where the strap went silent. Spot-checked against
    /// `HRVAnalyzer.cleanRRGapAware` (`checked`, `mismatches`): the kept values must be identical.
    static func keptIndices(_ v: [Double]) -> [Int] {
        var ranged: [Int] = []
        for i in v.indices where v[i] >= HRVAnalyzer.rrMinMs && v[i] <= HRVAnalyzer.rrMaxMs { ranged.append(i) }
        let r = HRVAnalyzer.ectopicWindowRadius
        if ranged.count <= r { return ranged }
        var kept: [Int] = []
        var nb: [Double] = []
        for k in ranged.indices {
            let lo = max(0, k - r), hi = min(ranged.count - 1, k + r)
            nb.removeAll(keepingCapacity: true)
            for j in lo...hi where j != k { nb.append(v[ranged[j]]) }
            if nb.count < 2 { kept.append(ranged[k]); continue }
            let med = median(nb)!
            if med <= 0 || abs(v[ranged[k]] - med) / med <= HRVAnalyzer.ectopicThreshold { kept.append(ranged[k]) }
        }
        return kept
    }
    static var checked = 0
    static var mismatches = 0
}

// MARK: - Windows

/// One five-minute window of beats.
struct Win {
    let center: Int
    let stage: String
    let clean: Int
    /// Clean beat-time over the window length: how much of the window the beats actually cover.
    let covered: Double
    /// RMSSD over beats adjacent in the stored series: the app's rule.
    let rmssd: Double?
    /// RMSSD that also skips a difference across a dropout (wall-clock step longer than the beat by more
    /// than the app's own breathing splice tolerance, `SleepStager.rsaGapToleranceS`).
    let rmssdGap: Double?
}

enum Windows {
    static func make(_ rr: [RRInterval], start: Int, end: Int, stages: [StageSegment], step: Int,
                     len: Int = 300) -> [Win] {
        let ts = rr.map(\.ts)
        var out: [Win] = []
        var t = start
        while t + len <= end {
            let i0 = lowerBound(ts, t), i1 = lowerBound(ts, t + len)
            let vals = rr[i0..<i1].map { Double($0.rrMs) }
            let tts = Array(ts[i0..<i1])
            let kept = Clean.keptIndices(vals)
            if Clean.checked < 2000 {
                Clean.checked += 1
                if HRVAnalyzer.cleanRRGapAware(vals).nn != kept.map({ vals[$0] }) { Clean.mismatches += 1 }
            }
            var ss = 0.0, n = 0, ssG = 0.0, nG = 0, cov = 0.0
            for k in kept.indices {
                let idx = kept[k]
                cov += vals[idx]
                guard k > 0, kept[k - 1] == idx - 1 else { continue }
                let d = vals[idx] - vals[idx - 1]
                ss += d * d; n += 1
                if Double(tts[idx] - tts[idx - 1]) - vals[idx] / 1000 <= SleepStager.rsaGapToleranceS {
                    ssG += d * d; nG += 1
                }
            }
            let enough = kept.count >= HRVAnalyzer.minBeats
            out.append(Win(center: t + len / 2, stage: Stages.at(t + len / 2, stages), clean: kept.count,
                           covered: cov / Double(len * 1000),
                           rmssd: enough && n > 0 ? (ss / Double(n)).squareRoot() : nil,
                           rmssdGap: enough && nG > 0 ? (ssG / Double(nG)).squareRoot() : nil))
            t += step
        }
        return out
    }
}

// MARK: - The methods

/// A method's short name and what it does, in the order the report prints them.
struct Method { let name: String; let what: String }

enum Methods {
    static let minCovered = 0.6

    static let hrv: [Method] = [
        Method(name: "app", what: "shipped: 5-min windows back to back, whole session (awake time included), plain mean"),
        Method(name: "sleep", what: "as app, asleep windows only (NOOP's own stages)"),
        Method(name: "sleep30", what: "asleep, 5-min windows moved on every 30 s (overlapping)"),
        Method(name: "s30+gap", what: "sleep30, no successive difference across a dropout"),
        Method(name: "s30+cover", what: "sleep30, only windows whose clean beats cover >= 60 % of them"),
        Method(name: "s30+log", what: "sleep30, averaged on the log scale (lnRMSSD)"),
        Method(name: "s30+deepLate", what: "sleep30, deep sleep counts double and later windows count more"),
        Method(name: "combined", what: "asleep, 30 s steps, dropout-aware, >= 60 % covered, log-scale mean"),
        Method(name: "lastSWS", what: "the last run of deep-sleep windows only (the app's own trace comparator)"),
        Method(name: "last5SWS", what: "RMSSD over the final 5 min of the night's last deep stretch (Miller 2020)"),
    ]
    static let rhr: [Method] = [
        Method(name: "app", what: "shipped: the lowest well-filled 5-min mean of the session"),
        Method(name: "sleepMean", what: "mean heart rate while asleep"),
        Method(name: "deepMean", what: "mean heart rate in deep sleep"),
        Method(name: "lastDeep", what: "mean heart rate in the night's last deep-sleep stretch (>= 5 min)"),
        Method(name: "p10", what: "10th percentile of the asleep 5-min means (a floor that one bad bin cannot set)"),
        Method(name: "last5SWS", what: "mean over the final 5 min of the night's last deep stretch (Miller 2020)"),
    ]
    static let breathing: [Method] = [
        Method(name: "app", what: "shipped: heartbeat-rhythm (RSA) estimate over the whole session"),
        Method(name: "app+fine", what: "as app, each breath peak timed between the 4 Hz grid points (parabola)"),
        Method(name: "app+gaps", what: "as app, a window with a gap in the beats kept, minus the breaths at the gap"),
        Method(name: "fine+gaps", what: "both changes"),
        Method(name: "deep", what: "the app's estimate per deep-sleep stretch (>= 5 min), median"),
        Method(name: "deep+both", what: "deep, with both changes"),
    ]

    /// The night's last deep-sleep stretch of at least 5 minutes, adjoining deep segments merged.
    /// Published research definition (Miller, Capodilupo et al., PLOS ONE 2020, PMC7728254): resting heart rate
    /// as the mean over the final five minutes of the last slow-wave sleep episode, HRV (RMSSD) over the same
    /// window. A fact used as a candidate with attribution (CONTRIBUTING's clean-room rule), not WHOOP code.
    static func lastDeepStretch(_ n: Night) -> (start: Int, end: Int)? {
        var runs: [(start: Int, end: Int)] = []
        for seg in n.stages where seg.stage == "deep" {
            if let last = runs.last, seg.start <= last.end { runs[runs.count - 1].end = max(last.end, seg.end) }
            else { runs.append((seg.start, seg.end)) }
        }
        return runs.last { $0.end - $0.start >= 300 }
    }

    static func hrvValues(_ rr: [RRInterval], _ n: Night) -> [String: Double] {
        var r: [String: Double] = [:]
        r["app"] = SleepStager.sessionAvgHRV(start: n.start, end: n.end, rr: rr)
        let w300 = Windows.make(rr, start: n.start, end: n.end, stages: n.stages, step: 300)
        let w30 = Windows.make(rr, start: n.start, end: n.end, stages: n.stages, step: 30)
        let s300 = w300.filter { Stages.isSleep($0.stage) }
        let s30 = w30.filter { Stages.isSleep($0.stage) }
        r["sleep"] = mean(s300.compactMap(\.rmssd))
        r["sleep30"] = mean(s30.compactMap(\.rmssd))
        r["s30+gap"] = mean(s30.compactMap(\.rmssdGap))
        r["s30+cover"] = mean(s30.filter { $0.covered >= minCovered }.compactMap(\.rmssd))
        let logs = s30.compactMap(\.rmssd).filter { $0 > 0 }.map { log($0) }
        r["s30+log"] = mean(logs).map { exp($0) }
        var sw = 0.0, swv = 0.0
        let span = Double(max(1, n.end - n.start))
        for w in s30 {
            guard let v = w.rmssd else { continue }
            let wt = (w.stage == "deep" ? 2.0 : 1.0) * (0.5 + Double(w.center - n.start) / span)
            sw += wt; swv += wt * v
        }
        r["s30+deepLate"] = sw > 0 ? swv / sw : nil
        let comb = s30.filter { $0.covered >= minCovered }.compactMap(\.rmssdGap).filter { $0 > 0 }.map { log($0) }
        r["combined"] = mean(comb).map { exp($0) }
        let appWins = SleepStager.sessionHrvWindows(start: n.start, end: n.end, rr: rr, stages: n.stages)
        r["lastSWS"] = mean(SleepStager.lastDeepRun(appWins).compactMap(\.rmssd))
        if let last = lastDeepStretch(n) {
            let w = Windows.make(rr, start: last.end - 300, end: last.end, stages: n.stages, step: 300)
            r["last5SWS"] = w.first?.rmssd
        }
        return r
    }

    static func rhrValues(_ hr: [HRSample], _ n: Night) -> [String: Double] {
        var r: [String: Double] = [:]
        r["app"] = SleepStager.sessionRestingHR(start: n.start, end: n.end, hr: hr).map(Double.init)
        let asleep = hr.filter { $0.ts >= n.start && $0.ts <= n.end && Stages.isSleep(Stages.at($0.ts, n.stages)) }
        r["sleepMean"] = mean(asleep.map { Double($0.bpm) })
        r["deepMean"] = mean(asleep.filter { Stages.at($0.ts, n.stages) == "deep" }.map { Double($0.bpm) })
        if let last = lastDeepStretch(n) {
            r["lastDeep"] = mean(hr.filter { $0.ts >= last.start && $0.ts < last.end }.map { Double($0.bpm) })
            r["last5SWS"] = mean(hr.filter { $0.ts >= last.end - 300 && $0.ts < last.end }.map { Double($0.bpm) })
        }
        var bins: [Int: (sum: Double, count: Int)] = [:]
        for s in asleep {
            let k = (s.ts - n.start) / 300
            let b = bins[k] ?? (0, 0)
            bins[k] = (b.sum + Double(s.bpm), b.count + 1)
        }
        r["p10"] = percentile(bins.values.filter { $0.count >= SleepStager.rhrMinBinSamples }
                                .map { $0.sum / Double($0.count) }, 0.10)
        return r
    }

    static func breathingValues(_ rr: [RRInterval], _ n: Night) -> [String: Double] {
        var r: [String: Double] = [:]
        func whole(_ fine: Bool, _ gaps: Bool) -> Double? {
            let v = Breathing.rate(rr, start: n.start, end: n.end, refinePeaks: fine, splitAtGaps: gaps)
            return v.isFinite ? v : nil
        }
        func deep(_ fine: Bool, _ gaps: Bool) -> Double? {
            median(n.stages.filter { $0.stage == "deep" && $0.end - $0.start >= 300 }
                .map { Breathing.rate(rr, start: $0.start, end: $0.end, refinePeaks: fine, splitAtGaps: gaps) }
                .filter(\.isFinite))
        }
        r["app"] = whole(false, false)
        r["app+fine"] = whole(true, false)
        r["app+gaps"] = whole(false, true)
        r["fine+gaps"] = whole(true, true)
        r["deep"] = deep(false, false)
        r["deep+both"] = deep(true, true)
        return r
    }

    /// Heart rate from beats when a reference device stored beats only: one sample a second (the last beat's).
    static func hrFromBeats(_ rr: [RRInterval]) -> [HRSample] {
        var out: [HRSample] = []
        for b in rr where b.rrMs >= 300 && b.rrMs <= 2000 {
            let s = HRSample(ts: b.ts, bpm: Int((60000.0 / Double(b.rrMs)).rounded()))
            if let last = out.last, last.ts == s.ts { out[out.count - 1] = s } else { out.append(s) }
        }
        return out
    }

    /// The share of the asleep 5-min windows (back to back, as the app's breathing estimator takes them) with no
    /// gap in the beats: no wall-clock step longer than its beat by more than `SleepStager.rsaGapToleranceS`.
    /// The shipped breathing estimator drops every window with such a gap.
    static func gapFreeShare(_ rr: [RRInterval], _ n: Night) -> Double? {
        let rows = rr.filter { $0.ts >= n.start && $0.ts <= n.end && $0.rrMs >= 300 && $0.rrMs <= 2000 }
        guard rows.count > 1 else { return nil }
        let ts = rows.map(\.ts)
        var total = 0, clean = 0, t = n.start
        while t + 300 <= n.end {
            defer { t += 300 }
            guard Stages.isSleep(Stages.at(t + 150, n.stages)) else { continue }
            let i0 = lowerBound(ts, t), i1 = lowerBound(ts, t + 300)
            guard i1 - i0 >= 30 else { total += 1; continue }
            total += 1
            var ok = true
            for i in (i0 + 1)..<i1 where Double(rows[i].ts - rows[i - 1].ts) - Double(rows[i].rrMs) / 1000
                > SleepStager.rsaGapToleranceS { ok = false; break }
            if ok { clean += 1 }
        }
        return total > 0 ? Double(clean) / Double(total) : nil
    }

    /// Clean beat-time over the session span: how much of the night the strap's beats cover.
    static func coverage(_ rr: [RRInterval], _ n: Night) -> Double {
        let inSpan = rr.filter { $0.ts >= n.start && $0.ts <= n.end }.map { Double($0.rrMs) }
        let kept = Clean.keptIndices(inSpan)
        return kept.reduce(0.0) { $0 + inSpan[$1] } / 1000 / Double(max(1, n.end - n.start))
    }
}
