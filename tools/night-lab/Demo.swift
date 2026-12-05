import Foundation
@testable import StrandAnalytics
import WhoopProtocol

// Synthetic nights for `--demo`: a check that the lab runs end to end and that every method recovers a
// truth it was given. The physiology and the strap's faults below are ASSUMPTIONS (stage-dependent heart
// rate, breathing-driven RSA, a slower 0.1 Hz wave, beat noise; dropouts, missed and extra beats, PPG timing
// noise, motion in wake). Demo numbers say how the methods behave under these assumptions, never how the
// real strap behaves: that needs real nights and a chest strap.

struct SplitMix {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> Double { Double(next() >> 11) / Double(UInt64(1) << 53) }
    mutating func range(_ lo: Double, _ hi: Double) -> Double { lo + (hi - lo) * unit() }
    mutating func normal() -> Double {
        let a = max(unit(), 1e-12), b = unit()
        return (-2 * log(a)).squareRoot() * cos(2 * Double.pi * b)
    }
}

enum Demo {
    /// Per stage: mean heart rate (bpm), RSA amplitude (ms), 0.1 Hz amplitude (ms), breathing (per minute).
    static let physiology: [String: (hr: Double, rsa: Double, lf: Double, breaths: Double)] = [
        "wake": (63, 12, 30, 15.5), "light": (55, 28, 20, 14.0), "deep": (51, 38, 10, 13.2), "rem": (58, 16, 28, 15.8),
    ]

    static func nights(count: Int, seed: UInt64) -> [Night] {
        var g = SplitMix(state: seed)
        var out: [Night] = []
        let base = 1_793_746_800
        for k in 0..<count {
            let z = g.normal()   // the night's hidden recovery state: higher = better recovered
            let start = base + k * 86_400 + Int(g.range(-1800, 3600))
            let stages = hypnogram(start: start, &g)
            let end = stages.last!.end
            // Breathing moves from night to night (SD ~0.4 per minute; two nights of 28 a fever-like +1.5).
            let breathShift = 0.4 * g.normal() + (k % 14 == 9 ? 1.5 : 0)
            let beats = beatTrain(stages: stages, start: start, end: end, z: z, breathShift: breathShift, &g)
            var n = Night(label: "demo-\(k + 1)", start: start, end: end, stages: stages,
                          rr: degrade(beats, &g), hr: [])
            n.hr = strapHR(beats, start: start, end: end, &g)
            n.refRR = beats.map { RRInterval(ts: Int($0.t.rounded(.down)), rrMs: Int($0.rr.rounded())) }
            n.refHR = Methods.hrFromBeats(n.refRR)
            n.refName = "synthetic chest strap (the clean beats)"
            n.rested = min(5, max(1, (3 + z + 0.7 * g.normal()).rounded()))
            let asleep = beats.filter { Stages.isSleep($0.stage) }, deepBeats = beats.filter { $0.stage == "deep" }
            n.trueBreathing = ["sleep": mean(asleep.map(\.breaths)) ?? .nan, "deep": mean(deepBeats.map(\.breaths)) ?? .nan]
            out.append(n)
        }
        return out
    }

    static func hypnogram(start: Int, _ g: inout SplitMix) -> [StageSegment] {
        var segs: [StageSegment] = []
        var t = start
        func add(_ stage: String, _ minutes: Double) {
            let d = max(60, Int(minutes * 60))
            segs.append(StageSegment(start: t, end: t + d, stage: stage)); t += d
        }
        add("wake", g.range(8, 25))
        let deep = [35.0, 25, 12, 4, 0], rem = [8.0, 15, 22, 28, 32]
        for c in 0..<5 {
            add("light", g.range(15, 30))
            let d = deep[c] * g.range(0.7, 1.3)
            if d >= 2 { add("deep", d) }
            add("light", g.range(10, 25))
            add("rem", rem[c] * g.range(0.7, 1.3))
            if g.unit() < 0.45 { add("wake", g.range(2, 9)) }
        }
        add("wake", g.range(3, 8))
        return segs
    }

    struct Beat { let t: Double; let rr: Double; let stage: String; let breaths: Double }

    static func beatTrain(stages: [StageSegment], start: Int, end: Int, z: Double, breathShift: Double,
                          _ g: inout SplitMix) -> [Beat] {
        var beats: [Beat] = []
        var t = Double(start), phase = 0.0, lfPhase = g.range(0, 2 * .pi), ar = 0.0
        var breaths = 14.0
        while t < Double(end) {
            let stage = Stages.at(Int(t), stages)
            let p = physiology[stage] ?? physiology["light"]!
            let frac = (t - Double(start)) / Double(end - start)
            let hr = p.hr - 1.8 * z - 3 * frac
            // Breathing drifts slowly toward the stage's rate; REM breathing wanders more.
            breaths += 0.05 * (p.breaths + breathShift - breaths) + (stage == "rem" ? 0.25 : 0.05) * g.normal()
            ar = 0.6 * ar + 5 * g.normal()
            let rr = 60_000 / hr + p.rsa * exp(0.18 * z) * sin(phase) + p.lf * sin(lfPhase) + ar
            beats.append(Beat(t: t, rr: rr, stage: stage, breaths: breaths))
            let dt = rr / 1000
            phase += 2 * .pi * breaths / 60 * dt
            lfPhase += 2 * .pi * 0.1 * dt
            t += dt
        }
        return beats
    }

    /// The strap's view of the beats: dropouts (~8 % of a night), missed beats (two intervals merged), extra
    /// beats (one split), PPG peak-timing noise, and motion-corrupted intervals while awake. Stamped with
    /// whole seconds like the strap's records.
    static func degrade(_ beats: [Beat], _ g: inout SplitMix, asleepDropout: Double = 0.006) -> [RRInterval] {
        var out: [RRInterval] = []
        var i = 0, silentUntil = -1.0, prevJitter = 0.0
        while i < beats.count {
            let b = beats[i], awake = b.stage == "wake"
            if b.t < silentUntil { i += 1; prevJitter = 0; continue }
            if g.unit() < (awake ? 0.012 : asleepDropout) { silentUntil = b.t + g.range(3, 25); i += 1; continue }
            let jitter = 4 * g.normal()
            var rr = b.rr + jitter - prevJitter
            prevJitter = jitter
            if g.unit() < (awake ? 0.03 : 0.005), i + 1 < beats.count {
                rr += beats[i + 1].rr; i += 1
            } else if g.unit() < (awake ? 0.02 : 0.003) {
                let f = g.range(0.35, 0.65)
                out.append(RRInterval(ts: Int(b.t.rounded(.down)), rrMs: Int((rr * f).rounded()), srcChannel: .whoop5Historical))
                rr *= 1 - f
            }
            if awake && g.unit() < 0.05 { rr *= g.range(0.75, 1.3) }
            out.append(RRInterval(ts: Int(b.t.rounded(.down)), rrMs: Int(rr.rounded()), srcChannel: .whoop5Historical))
            i += 1
        }
        return out
    }

    /// The strap's heart rate: once a second, the last 5 s of true beats, with sensor noise (more while awake).
    static func strapHR(_ beats: [Beat], start: Int, end: Int, _ g: inout SplitMix) -> [HRSample] {
        var out: [HRSample] = []
        var j = 0
        for s in start..<end {
            while j < beats.count && beats[j].t < Double(s) - 5 { j += 1 }
            var k = j, sum = 0.0, n = 0
            while k < beats.count && beats[k].t <= Double(s) { sum += beats[k].rr; n += 1; k += 1 }
            guard n > 0 else { continue }
            let noise = (beats[k - 1].stage == "wake" ? 4.0 : 1.5) * g.normal()
            out.append(HRSample(ts: s, bpm: Int((60_000 / (sum / Double(n)) + noise).rounded())))
        }
        return out
    }
}
