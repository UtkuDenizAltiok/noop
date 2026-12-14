import Foundation
import StrandAnalytics
import WhoopProtocol

// Compare the PSG harness's single-block selection with all detected blocks in the labelled span.
// Also vary the signal padding. Truncation uses study boundaries and cannot be deployed on a phone.
let root = CommandLine.arguments[1]
let ids = SleepAccel.subjectIDs(root: root)
precondition(!ids.isEmpty)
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
