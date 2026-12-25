import Foundation
import StrandAnalytics
import WhoopProtocol

// Compare the PSG harness's single-block selection with all detected blocks in the labelled span.
// Also vary the signal padding. Truncation uses study boundaries and cannot be deployed on a phone.
// A prefix replay uses the same labelled clock twice. The second comparison only counts
// changes to epochs the first pass already had. Unlabelled epochs count in neither pass.
struct Revision: Equatable {
    let before, after, flips, truth: Int
    var deltaMinutes: Double { Double(after - before) / 2 }
    var sharedMinutes: Double { Double(flips) / 2 }
    var errorMinutes: Double { Double(after - truth) / 2 }
}

func revision(labels: [String?], partial: Set<Int>, complete: Set<Int>, limit: Int) -> Revision {
    precondition((0...labels.count).contains(limit))
    let labelled = Set(labels.indices.filter { labels[$0] != nil })
    let earlier = partial.intersection(labelled).filter { $0 < limit }
    let final = complete.intersection(labelled)
    return Revision(before: earlier.count, after: final.count,
                    flips: earlier.symmetricDifference(final).filter { $0 < limit }.count,
                    truth: labelled.filter { labels[$0] != "wake" }.count)
}

func replay(_ night: WasoReport.Night, limit: Int?) -> Set<Int> {
    let start = night.lightsOut
    let finish = start + night.labels.count * 30
    let stop = limit.map { start + $0 * 30 } ?? (finish + 10800)
    let tz = (23 * 3600 - (start % 86400) + 86400) % 86400
    let sessions = SleepStager.detectSleep(
        hr: night.hr.filter { $0.ts >= start - 21600 && $0.ts < stop },
        gravity: night.grav.filter { $0.ts >= start - 21600 && $0.ts < stop },
        tzOffsetSeconds: tz, useSleepStagerV2: true)
    var asleep = Set<Int>()
    // Integer clock, half-open segments, one midpoint per label. Repeated blocks cannot double-count.
    for session in sessions {
        for s in session.stages where !SleepStageVocabulary.isWake(s.stage) {
            let from = max(0, (s.start - start) / 30)
            let to = min(limit ?? night.labels.count, (s.end - start) / 30 + 1)
            guard from < to else { continue }
            for i in from..<to {
                let t = start + 30 * i + 15
                if s.start <= t && t < s.end { asleep.insert(i) }
            }
        }
    }
    return asleep
}

func prefixCheck(root: String, ids: [String]) {
    // Includes a score that looks stable in total despite two changed labels, a missing
    // label, and a prediction outside the prefix that the early read must never count.
    let toy: [String?] = ["wake", nil, "light", "rem"]
    precondition(revision(labels: toy, partial: [0, 1, 3], complete: [1, 2], limit: 3)
        == Revision(before: 1, after: 1, flips: 2, truth: 2))
    precondition(revision(labels: toy, partial: [], complete: [2, 3], limit: 1)
        == Revision(before: 0, after: 2, flips: 0, truth: 2))
    let percentages = [50, 75, 90, 100]
    var rows = [[Revision]](repeating: [], count: percentages.count)
    for id in ids {
        guard let night = WasoReport.load(root: root, id: id) else { fatalError("Missing subject input") }
        let full = replay(night, limit: nil)
        for (i, pct) in percentages.enumerated() {
            let n = night.labels.count * pct / 100
            let part = replay(night, limit: n)
            let row = revision(labels: night.labels, partial: part, complete: full, limit: n)
            rows[i].append(row)
        }
    }
    print("Paired replay, endpoint = fraction of labelled span. Full replay includes available follow-up.")
    for (pct, results) in zip(percentages, rows) {
        let visible = results.filter { $0.before > 0 }
        print("prefix %", pct, "N", results.count, "missing early", results.count - visible.count,
              "missing final", results.filter { $0.after == 0 }.count,
              "visible", visible.count, "delta >= 30m", visible.filter { abs($0.deltaMinutes) >= 30 }.count,
              "shared changes >= 5m", visible.filter { $0.sharedMinutes >= 5 }.count)
        if !visible.isEmpty {
            print("  visible median abs delta", f(median(visible.map { abs($0.deltaMinutes) })),
                  "median shared changed minutes", f(median(visible.map(\.sharedMinutes))))
        }
    }
    print("Full MAE against PSG", f(mean(rows[0].map { abs($0.errorMinutes) })))
}

let root = CommandLine.arguments[1]
let ids = SleepAccel.subjectIDs(root: root)
precondition(!ids.isEmpty)
if CommandLine.arguments.contains("--prefix") {
    prefixCheck(root: root, ids: ids)
    exit(0)
}
struct Result {
    let count: Int
    let single: Double
    let union: Double
    let late: Double?
    let sleepKept: Double
    let wakeFound: Double
}
func measure(_ night: WasoReport.Night, pad: Int?) -> Result {
    let a = night.lightsOut, b = a + night.labels.count * 30
    let lo = a - (pad ?? 21600), hi = b + (pad ?? 10800)
    let tz = (23 * 3600 - (a % 86400) + 86400) % 86400
    let sessions = SleepStager.detectSleep(hr: night.hr.filter { $0.ts >= lo && $0.ts < hi },
        gravity: night.grav.filter { $0.ts >= lo && $0.ts < hi }, tzOffsetSeconds: tz,
        useSleepStagerV2: true).filter { $0.start < b && $0.end > a }
    let longest = sessions.max { min(b, $0.end) - max(a, $0.start) < min(b, $1.end) - max(a, $1.start) }
    func asleep(_ s: SleepSession, _ t: Int) -> Bool {
        s.stages.contains { $0.start <= t && t < $0.end && !SleepStageVocabulary.isWake($0.stage) }
    }
    var truth = 0, predicted = 0, selected = 0, awake = 0, tp = 0, tn = 0
    for (i, label) in night.labels.enumerated() {
        guard let label else { continue }
        let t = a + i * 30 + 15
        let sleep = sessions.contains { asleep($0, t) }
        if sleep { predicted += 1 }
        if let longest, asleep(longest, t) { selected += 1 }
        if label == "wake" { awake += 1; if !sleep { tn += 1 } }
        else { truth += 1; if sleep { tp += 1 } }
    }
    let final = longest?.stages.filter { !SleepStageVocabulary.isWake($0.stage) }.map(\.end).max()
    let late = night.finalIdx.flatMap { i in final.map { Double($0 - a - (i+1)*30) / 60 } }
    return Result(count: sessions.count, single: Double(selected-truth)/2, union: Double(predicted-truth)/2,
                  late: late, sleepKept: Double(tp)/Double(truth), wakeFound: Double(tn)/Double(awake))
}
var groups = [[Result]](repeating: [], count: 3)
for id in ids {
    guard let night = WasoReport.load(root: root, id: id) else { fatalError("Missing subject input") }
    for (i, pad) in [nil, 600, 0].enumerated() { groups[i].append(measure(night, pad: pad)) }
}
for (label, rows) in zip(["available", "10 minutes", "no context"], groups) {
    let errors = rows.map { abs($0.union) }
    let late = rows.compactMap(\.late)
    print(label, "N", rows.count, "missing", rows.filter { $0.count == 0 }.count,
          "split", rows.filter { $0.count > 1 }.count,
          "main MAE", f(mean(rows.map { abs($0.single) })), "union MAE", f(mean(errors)),
          "median", f(median(errors)), "union bias", f(mean(rows.map(\.union))),
          "wake found %", f(100*mean(rows.map(\.wakeFound).filter(\.isFinite))),
          "sleep kept %", f(100*mean(rows.map(\.sleepKept).filter(\.isFinite))),
          "last wake main N", late.count, "MAE", f(mean(late.map(abs))))
}
