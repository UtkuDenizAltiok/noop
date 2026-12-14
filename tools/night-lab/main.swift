import Foundation
import SQLite3
@testable import StrandAnalytics
import WhoopProtocol

// See README.md. Usage:
//   night-lab <noop-backup.sqlite> [--nights]     the wearer's nights (a private copy; prints aggregates)
//   night-lab --demo [--count N] [--nights]       synthetic nights with a known truth (a self-test)

let usage = """
usage: night-lab <noop-backup.sqlite> [--nights] [--paced "yyyy-MM-dd HH:mm,minutes,pace"]...
       night-lab --demo [--count N] [--nights]
       night-lab --benchmark-breaths < peak-times-ms.json
"""
let args = Array(CommandLine.arguments.dropFirst())
func value(after flag: String) -> String? {
    guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
    return args[i + 1]
}
func values(after flag: String) -> [String] {
    args.indices.filter { args[$0] == flag && $0 + 1 < args.count }.map { args[$0 + 1] }
}

// MARK: - Reading a backup

enum Backup {
    static func load(_ path: String) -> (nights: [Night], note: String) {
        var db: OpaquePointer?
        // immutable: a backup is a WAL-mode file with no -wal/-shm beside it, which a plain read-only open refuses.
        guard sqlite3_open_v2("file:\(path)?mode=ro&immutable=1", &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil)
                == SQLITE_OK else { print("cannot open \(path)"); exit(1) }
        func rows(_ sql: String, _ body: (OpaquePointer) -> Void) {
            var st: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &st, nil) == SQLITE_OK, let s = st else {
                print("bad sql: \(sql)\n\(String(cString: sqlite3_errmsg(db)))"); exit(1)
            }
            while sqlite3_step(s) == SQLITE_ROW { body(s) }
            sqlite3_finalize(s)
        }
        func text(_ s: OpaquePointer, _ i: Int32) -> String? {
            sqlite3_column_type(s, i) == SQLITE_NULL ? nil : String(cString: sqlite3_column_text(s, i))
        }
        func q(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "''") + "'" }

        struct Row { let dev: String; let start: Int; let end: Int; let stages: String?; let hrv: Double?; let rhr: Int?; let edited: Bool }
        var all: [Row] = []
        rows("""
            SELECT deviceId, COALESCE(startTsAdjusted, startTs), endTs, stagesJSON, avgHrv, restingHr, userEdited FROM sleepSession
            WHERE endTs - COALESCE(startTsAdjusted, startTs) >= 10800 ORDER BY 2
            """) {
            all.append(Row(dev: text($0, 0) ?? "", start: Int(sqlite3_column_int64($0, 1)), end: Int(sqlite3_column_int64($0, 2)),
                           stages: text($0, 3),
                           hrv: sqlite3_column_type($0, 4) == SQLITE_NULL ? nil : sqlite3_column_double($0, 4),
                           rhr: sqlite3_column_type($0, 5) == SQLITE_NULL ? nil : Int(sqlite3_column_int64($0, 5)),
                           edited: sqlite3_column_int($0, 6) != 0))
        }
        // NOOP's own detected nights live under "<device>-noop"; an imported vendor night under the device id.
        let computed = all.filter { $0.dev.hasSuffix("-noop") }
        let sessions = computed.isEmpty ? all : computed

        var rested: [String: Double] = [:]
        rows("SELECT day, numericValue FROM journal WHERE question = 'Check-in: rested (1-5)' AND numericValue IS NOT NULL") {
            if let d = text($0, 0) { rested[d] = sqlite3_column_double($0, 1) }
        }
        var devices: [String: (model: String?, brand: String?)] = [:]
        rows("SELECT id, model, brand FROM pairedDevice") {
            if let id = text($0, 0) { devices[id] = (text($0, 1), text($0, 2)) }
        }

        let dayFmt = DateFormatter(); dayFmt.dateFormat = "yyyy-MM-dd"
        let labelFmt = DateFormatter(); labelFmt.dateFormat = "MM-dd HH:mm"
        // A long daytime nap and the main night can both end on the same day. One check-in
        // gets one vote. Prefer the longest qualifying session, then the earliest finish.
        let primary = Dictionary(grouping: sessions.indices) { i in
            dayFmt.string(from: Date(timeIntervalSince1970: TimeInterval(sessions[i].end)))
        }.mapValues { indices in
            indices.max { a, b in
                let lhs = sessions[a], rhs = sessions[b]
                let x = lhs.end - lhs.start, y = rhs.end - rhs.start
                return x == y ? lhs.end > rhs.end : x < y
            }
        }
        var nights: [Night] = []
        for (index, s) in sessions.enumerated() {
            let base = s.dev.hasSuffix("-noop") ? String(s.dev.dropLast(5)) : s.dev
            var tagged = false
            rows("SELECT 1 FROM rrInterval WHERE deviceId = \(q(base)) AND srcChannel IN (5, 6, 7) LIMIT 1") { _ in tagged = true }
            let whoop5 = Whoop5RR.usesCanonicalSource(model: devices[base]?.model, brand: devices[base]?.brand,
                                                      hasTaggedIntervals: tagged)
            // Mirror WhoopStore.rrIntervals for the session. History and standard BLE often carry the
            // same beats at slightly different times. Combining them can double the apparent coverage.
            let eligible = """
                deviceId = \(q(base)) AND ts BETWEEN \(s.start) AND \(s.end)
                AND (tsSuspect IS NULL OR tsSuspect <> 1)
                """
            let channel = whoop5 ? """
                AND srcChannel = (SELECT MIN(srcChannel) FROM rrInterval
                                  WHERE \(eligible) AND srcChannel IN (5, 7))
                """ : ""
            var rr: [RRInterval] = [], hr: [HRSample] = []
            rows("""
                SELECT ts, rrMs FROM rrInterval WHERE \(eligible) \(channel)
                ORDER BY ts, ord, rrMs, seq
                """) { rr.append(RRInterval(ts: Int(sqlite3_column_int64($0, 0)), rrMs: Int(sqlite3_column_int64($0, 1)))) }
            rows("SELECT ts, bpm FROM hrSample WHERE deviceId = \(q(base)) AND ts >= \(s.start) AND ts <= \(s.end) ORDER BY ts") {
                hr.append(HRSample(ts: Int(sqlite3_column_int64($0, 0)), bpm: Int(sqlite3_column_int64($0, 1))))
            }
            var stages = (s.stages?.data(using: .utf8)).flatMap { try? JSONDecoder().decode([StageSegment].self, from: $0) } ?? []
            stages.sort { $0.start < $1.start }
            let endDate = Date(timeIntervalSince1970: TimeInterval(s.end))
            var n = Night(label: labelFmt.string(from: Date(timeIntervalSince1970: TimeInterval(s.start))),
                          start: s.start, end: s.end, stages: stages, rr: rr, hr: hr)
            let day = dayFmt.string(from: endDate)
            if primary[day] == index { n.rested = rested[day] }
            n.edited = s.edited
            n.storedHRV = s.hrv
            n.storedRHR = s.rhr
            // A reference: another device's unlabelled beats (a chest strap over standard Bluetooth heart rate)
            // covering at least half the night. Oura's labelled channels never qualify.
            var refDev: String?, refCount = 0
            rows("""
                SELECT deviceId, COUNT(*) FROM rrInterval WHERE ts >= \(s.start) AND ts <= \(s.end)
                AND deviceId <> \(q(base)) AND srcChannel IS NULL GROUP BY deviceId ORDER BY COUNT(*) DESC LIMIT 1
                """) { refDev = text($0, 0); refCount = Int(sqlite3_column_int64($0, 1)) }
            if let d = refDev, Double(refCount) >= 0.5 * Double(s.end - s.start) / 1.2 {
                rows("""
                    SELECT ts, rrMs FROM rrInterval WHERE deviceId = \(q(d)) AND ts >= \(s.start) AND ts <= \(s.end)
                    AND (tsSuspect IS NULL OR tsSuspect <> 1) ORDER BY ts, ord, seq
                    """) { n.refRR.append(RRInterval(ts: Int(sqlite3_column_int64($0, 0)), rrMs: Int(sqlite3_column_int64($0, 1)))) }
                rows("SELECT ts, bpm FROM hrSample WHERE deviceId = \(q(d)) AND ts >= \(s.start) AND ts <= \(s.end) ORDER BY ts") {
                    n.refHR.append(HRSample(ts: Int(sqlite3_column_int64($0, 0)), bpm: Int(sqlite3_column_int64($0, 1))))
                }
                if n.refHR.isEmpty { n.refHR = Methods.hrFromBeats(n.refRR) }
                n.refName = devices[d].map { [$0.brand, $0.model].compactMap { $0 }.joined(separator: " ") } ?? "another device"
            }
            nights.append(n)
        }
        sqlite3_close(db)
        var note = "\(nights.count) sessions of 3 h or more from \(computed.isEmpty ? "the backup's sessions" : "NOOP's own detected sessions")"
        let edits = sessions.filter(\.edited).count
        if edits > 0 {
            note += "\nEdited sessions: \(edits). Replayed with corrected times. Stored HRV and resting HR may predate edits."
        }
        return (nights, note)
    }
}

// MARK: - Report

func f(_ v: Double?, _ w: Int, _ d: Int = 1, sign: Bool = false) -> String {
    guard let v, v.isFinite else { return String(repeating: " ", count: max(0, w - 1)) + "–" }
    let s = String(format: sign ? "%+.\(d)f" : "%.\(d)f", v)
    return String(repeating: " ", count: max(0, w - s.count)) + s
}
func pad(_ s: String, _ w: Int) -> String { s.count >= w ? s : s + String(repeating: " ", count: w - s.count) }

struct Side { var hrv: [String: Double] = [:]; var rhr: [String: Double] = [:]; var br: [String: Double] = [:] }

func table(_ title: String, _ methods: [Method], strap: [[String: Double]], ref: [[String: Double]?],
           cover: [Double], rested: [Double?]) {
    let hasRef = ref.contains { $0 != nil }
    let hasRested = rested.contains { $0 != nil }
    print("\n\(title)")
    print("  " + pad("method", 14) + "nights   mean     SD   CV%  ρ cover" + (hasRested ? "  ρ rested" : "")
          + (hasRef ? "  │ vs chest strap: bias    MAE     r" : ""))
    for m in methods {
        var vals: [Double] = [], cov: [Double] = [], rv: [Double] = [], rs: [Double] = [], s: [Double] = [], r: [Double] = []
        for i in strap.indices {
            guard let v = strap[i][m.name] else { continue }
            vals.append(v); cov.append(cover[i])
            if let a = rested[i] { rv.append(v); rs.append(a) }
            if let rf = ref[i], let t = rf[m.name] { s.append(v); r.append(t) }
        }
        let mu = mean(vals), sdv = sampleSD(vals)
        let cv = (mu != nil && sdv != nil && mu! > 0) ? 100 * sdv! / mu! : nil
        var line = "  " + pad(m.name, 14) + f(Double(vals.count), 6, 0) + f(mu, 7) + f(sdv, 7) + f(cv, 6)
            + f(spearman(vals, cov), 9, 2, sign: true)
        if hasRested { line += f(rv.count >= 5 ? spearman(rv, rs) : nil, 10, 2, sign: true) }
        if hasRef {
            let err = zip(s, r).map { $0 - $1 }
            line += "  │" + String(repeating: " ", count: 15) + f(mean(err), 7, 1, sign: true)
                + f(mean(err.map(abs)), 7) + f(pearson(s, r), 6, 2)
        }
        print(line)
    }
    for m in methods { print("    \(pad(m.name, 13)) \(m.what)") }
}

if args == ["--benchmark-breaths"] {
    do { try BreathBenchmark.run() }
    catch {
        FileHandle.standardError.write(Data("Expected arrays of peak times in milliseconds.\n".utf8))
        exit(2)
    }
    exit(0)
}

let demo = args.contains("--demo")
let loaded: (nights: [Night], note: String)
var pacedSessions: [PacedSession] = []
if demo {
    let count = Int(value(after: "--count") ?? "") ?? 21
    loaded = (Demo.nights(count: count, seed: 2026_11_30),
              "DEMO: \(count) synthetic nights. The physiology and the strap's faults are assumptions, so these "
              + "numbers test the lab, not your strap.")
    pacedSessions = Paced.demo(seed: 2026_12_01)
} else if let path = args.indices.first(where: { !args[$0].hasPrefix("--") && ($0 == 0 || !args[$0 - 1].hasPrefix("--")) })
            .map({ args[$0] }) {
    loaded = Backup.load(path)
    pacedSessions = Paced.fromBackup(path, specs: values(after: "--paced"))
} else {
    print(usage); exit(2)
}
let nights = loaded.nights
print("NOOP night lab: \(loaded.note)")
guard !nights.isEmpty else {
    print("No nights to analyse.")
    Paced.report(pacedSessions)
    exit(0)
}

var strap: [Side] = [], ref: [Side?] = [], cover: [Double] = [], wake: [Double] = [], gapFree: [Double] = []

for n in nights {
    var s = Side()
    s.hrv = Methods.hrvValues(n.rr, n); s.rhr = Methods.rhrValues(n.hr, n); s.br = Methods.breathingValues(n.rr, n)
    strap.append(s)
    if n.refRR.isEmpty { ref.append(nil) } else {
        var r = Side()
        r.hrv = Methods.hrvValues(n.refRR, n); r.rhr = Methods.rhrValues(n.refHR, n); r.br = Methods.breathingValues(n.refRR, n)
        ref.append(r)
    }
    cover.append(Methods.coverage(n.rr, n))
    if let gf = Methods.gapFreeShare(n.rr, n) { gapFree.append(gf) }
    let awake = n.stages.filter { !Stages.isSleep($0.stage) }.reduce(0) { $0 + $1.end - $1.start }
    wake.append(Double(awake) / Double(max(1, n.end - n.start)))
}

let refNights = ref.compactMap { $0 }.count
let restedNights = nights.compactMap(\.rested).count
print("Coverage of the night by clean strap beats: median \(f(median(cover).map { $0 * 100 }, 1, 0)) %; "
      + "awake share of the session: median \(f(median(wake).map { $0 * 100 }, 1, 0)) %; asleep 5-min windows "
      + "with no gap in the beats (all the breathing estimator can use): median \(f(median(gapFree).map { $0 * 100 }, 1, 0)) %")
print("Chest-strap reference on \(refNights) of \(nights.count) nights"
      + (refNights > 0 ? " (\(Set(nights.compactMap(\.refName)).joined(separator: ", ")))" : "")
      + "; morning check-ins (rested) on \(restedNights).")
// Measure against every stored value. A missing replay is a failed match too. Edited sessions
// are shown separately because the saved heart readings may still refer to the detected window.
func replayMatches(_ indices: [Int]) -> String {
    func matches(_ results: [Bool]) -> String {
        results.isEmpty ? "no stored values" : "\(results.filter { $0 }.count)/\(results.count)"
    }
    let hrv = indices.compactMap { i in
        nights[i].storedHRV.map { stored in
            strap[i].hrv["app"].map { abs(stored - $0) < 0.05 } ?? false
        }
    }
    let rhr = indices.compactMap { i in
        nights[i].storedRHR.map { stored in
            strap[i].rhr["app"].map { Int($0) == stored } ?? false
        }
    }
    return "HRV \(matches(hrv)), resting HR \(matches(rhr))"
}
if !demo {
    print("Replay matches against stored nights (missing replays count as mismatches): \(replayMatches(Array(nights.indices))).")
    let edited = nights.indices.filter { nights[$0].edited }
    if !edited.isEmpty {
        print("  Unedited: \(replayMatches(nights.indices.filter { !nights[$0].edited }))")
        print("  Edited: \(replayMatches(edited))")
    }
}
print("Mirror checks: beat cleaning identical to the app's on \(Clean.checked - Clean.mismatches)/\(Clean.checked) windows; "
      + "breathing estimator identical to the app's on \(Breathing.checked - Breathing.mismatches)/\(Breathing.checked) calls.")

if args.contains("--nights") {
    print("\nnight          hours cover wake │ HRV app sleep30 combined │ RHR app sleepMean deepMean │ breath app deep │ rested")
    for (i, n) in nights.enumerated() {
        let s = strap[i]
        print(pad(n.label, 14) + f(Double(n.end - n.start) / 3600, 6) + f(cover[i] * 100, 6, 0) + f(wake[i] * 100, 5, 0)
              + " │" + f(s.hrv["app"], 8) + f(s.hrv["sleep30"], 8) + f(s.hrv["combined"], 9)
              + " │" + f(s.rhr["app"], 8) + f(s.rhr["sleepMean"], 10) + f(s.rhr["deepMean"], 9)
              + " │" + f(s.br["app"], 11) + f(s.br["deep"], 5)
              + " │" + f(n.rested, 7, 0))
    }
}

table("HRV, ms (RMSSD)", Methods.hrv, strap: strap.map(\.hrv), ref: ref.map { $0?.hrv }, cover: cover,
      rested: nights.map(\.rested))
table("Resting heart rate, bpm", Methods.rhr, strap: strap.map(\.rhr), ref: ref.map { $0?.rhr }, cover: cover,
      rested: nights.map(\.rested))
table("Breathing rate, per minute", Methods.breathing, strap: strap.map(\.br), ref: ref.map { $0?.br }, cover: cover,
      rested: nights.map(\.rested))
if demo {
    let truthSleep = nights.compactMap { $0.trueBreathing["sleep"] }
    let restedAll = nights.compactMap(\.rested)
    let strapHRmean = nights.map { n in mean(n.hr.map { Double($0.bpm) }) ?? .nan }
    print("\nBreathing against the rate the demo nights were generated with (demo only; truth vs rested ρ "
          + f(spearman(truthSleep, restedAll), 1, 2, sign: true) + ", app estimate minus truth vs mean heart rate ρ "
          + f(spearman(zip(nights.indices.compactMap { strap[$0].br["app"] }, truthSleep).map { $0 - $1 }, strapHRmean), 1, 2, sign: true) + ")")
    print("  " + pad("method", 14) + "  bias    MAE     r   distinct nightly values")
    for m in Methods.breathing {
        let key = m.name.hasPrefix("deep") ? "deep" : "sleep"
        var est: [Double] = [], tru: [Double] = []
        for (i, n) in nights.enumerated() {
            if let v = strap[i].br[m.name], let t = n.trueBreathing[key], t.isFinite { est.append(v); tru.append(t) }
        }
        let err = zip(est, tru).map { $0 - $1 }
        let distinct = Set(est.map { ($0 * 100).rounded() }).count
        print("  " + pad(m.name, 14) + f(mean(err), 6, 2, sign: true) + f(mean(err.map(abs)), 7, 2)
              + f(pearson(est, tru), 6, 2) + "   \(distinct) of \(est.count)")
    }
}
Paced.report(pacedSessions)
print("""

How to read it: "vs chest strap" compares each method on the strap's beats with the SAME method on the chest
strap's beats: bias and MAE are the strap's error, r how well it follows the chest strap from night to night.
ρ cover is the rank correlation with how much of the night the strap's beats cover; a sound method should not
move with it. ρ rested is the rank correlation with the morning check-in (n-of-1, not proof of physiology).
""")
