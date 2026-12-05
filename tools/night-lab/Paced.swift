import Foundation
import SQLite3
@testable import StrandAnalytics
import WhoopProtocol

// The paced-breathing check: a breathing rate KNOWN in advance, from NOOP's own Breathe tab, against which the
// heartbeat-rhythm (RSA) breathing estimate is scored. It needs nothing but the WHOOP 5.0 and NOOP: the wearer
// lies still and follows a pace for ten minutes (Presence Mid 2.4 s in / 2.4 s out = 12.5 per minute;
// Presence Regular 3.8 s / 3.8 s = 7.9 per minute), notes the start time, and the beats reach the backup with
// the next sync. Controlled breathing at set rates is the standard known-truth test for respiration estimated
// from heartbeats.

struct PacedSession {
    let label: String
    let pace: Double          // breaths per minute, known
    let start: Int            // the session's first second; the first minute and last 30 s are not scored
    let end: Int
    let rr: [RRInterval]
}

enum Paced {
    /// The catalog's own timings (BreathProtocolCatalog: presence_mid, presence_regular), in breaths per minute.
    static let presenceMid = 60.0 / 4.8
    static let presenceRegular = 60.0 / 7.6

    static func report(_ sessions: [PacedSession]) {
        guard !sessions.isEmpty else { return }
        print("\nPaced breathing: the estimate against the pace that was followed")
        print("  The shipped estimator needs five minutes without a gap in the strap's beats, so the check slides a")
        print("  5-min span every 30 s over the session (its first minute and last 30 s left out) and scores the spans")
        print("  that give a value. app = shipped rule; both = finer peak timing and gap-tolerant windows. Neither clamped")
        print("  to the app's 8-25 range here, so slow paces can be scored too.")
        print("  " + pad("session", 26) + "pace   spans: app / both    app median  both median   beats  HR  RMSSD")
        var errApp: [Double] = [], errFine: [Double] = []
        for s in sessions {
            let a = s.start + 60, b = s.end - 30
            var apps: [Double] = [], fines: [Double] = [], spans = 0
            var t = a
            while t + 300 <= b {
                spans += 1
                let x = Breathing.rate(s.rr, start: t, end: t + 300, refinePeaks: false, clamp: false)
                let y = Breathing.rate(s.rr, start: t, end: t + 300, refinePeaks: true, clamp: false, splitAtGaps: true)
                if x.isFinite { apps.append(x) }
                if y.isFinite { fines.append(y) }
                t += 30
            }
            let ma = median(apps), mf = median(fines)
            if let ma { errApp.append(ma - s.pace) }
            if let mf { errFine.append(mf - s.pace) }
            let inWin = s.rr.filter { $0.ts >= a && $0.ts <= b }
            let nn = inWin.map { Double($0.rrMs) }
            let hr = mean(nn).map { 60_000 / $0 }
            let clean = HRVAnalyzer.cleanRRGapAware(nn)
            let rmssd = HRVAnalyzer.rmssdGapAware(clean.nn, clean.contiguous)
            print("  " + pad(s.label, 26) + f(s.pace, 4) + "   " + pad("\(apps.count) / \(fines.count) of \(spans)", 17)
                  + f(ma, 11, 2) + f(mf, 13, 2) + f(Double(inWin.count), 8, 0) + f(hr, 4, 0) + f(rmssd, 7, 0))
        }
        if !errApp.isEmpty {
            print("  error against the pace: app mean \(f(mean(errApp), 1, 2, sign: true)) (|error| "
                  + "\(f(mean(errApp.map(abs)), 1, 2)), \(errApp.count) sessions with a value), both changes mean "
                  + "\(f(mean(errFine), 1, 2, sign: true)) (|error| \(f(mean(errFine.map(abs)), 1, 2)), "
                  + "\(errFine.count) sessions) per minute")
        }
    }

    /// `--paced "yyyy-MM-dd HH:mm,minutes,pace"`: read the strap's beats for that span from the backup, from the one
    /// WHOOP 5 transport carrying most beats there (history, standard or live), so no beat is counted twice.
    static func fromBackup(_ path: String, specs: [String]) -> [PacedSession] {
        var db: OpaquePointer?
        guard sqlite3_open_v2("file:\(path)?mode=ro&immutable=1", &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil)
                == SQLITE_OK else { print("cannot open \(path)"); exit(1) }
        defer { sqlite3_close(db) }
        func rows(_ sql: String, _ body: (OpaquePointer) -> Void) {
            var st: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &st, nil) == SQLITE_OK, let s = st else { print("bad sql: \(sql)"); exit(1) }
            while sqlite3_step(s) == SQLITE_ROW { body(s) }
            sqlite3_finalize(s)
        }
        let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd HH:mm"
        var out: [PacedSession] = []
        for spec in specs {
            let parts = spec.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 3, let t0 = df.date(from: parts[0]), let minutes = Double(parts[1]),
                  let pace = Double(parts[2]) else {
                print("--paced wants \"yyyy-MM-dd HH:mm,minutes,pace\", got \(spec)"); exit(2)
            }
            let start = Int(t0.timeIntervalSince1970), end = start + Int(minutes * 60)
            var best: (dev: String, ch: Int, n: Int)? = nil
            rows("""
                SELECT deviceId, srcChannel, COUNT(*) FROM rrInterval WHERE ts >= \(start) AND ts <= \(end)
                AND srcChannel IN (5, 6, 7) AND (tsSuspect IS NULL OR tsSuspect <> 1)
                GROUP BY deviceId, srcChannel ORDER BY COUNT(*) DESC LIMIT 1
                """) {
                best = (String(cString: sqlite3_column_text($0, 0)), Int(sqlite3_column_int64($0, 1)), Int(sqlite3_column_int64($0, 2)))
            }
            var rr: [RRInterval] = []
            if let b = best {
                rows("""
                    SELECT ts, rrMs FROM rrInterval WHERE deviceId = '\(b.dev.replacingOccurrences(of: "'", with: "''"))'
                    AND srcChannel = \(b.ch) AND ts >= \(start) AND ts <= \(end)
                    AND (tsSuspect IS NULL OR tsSuspect <> 1) ORDER BY ts, ord, seq
                    """) { rr.append(RRInterval(ts: Int(sqlite3_column_int64($0, 0)), rrMs: Int(sqlite3_column_int64($0, 1)))) }
            }
            out.append(PacedSession(label: "\(parts[0]) (\(parts[1]) min, ch \(best.map { String($0.ch) } ?? "–"))",
                                    pace: pace, start: start, end: end, rr: rr))
        }
        return out
    }

    /// Synthetic paced sessions for `--demo`: lying still, breathing locked to the pace with a little
    /// breath-to-breath wobble, slower breathing giving the larger RSA it gives in people. Strap faults as in
    /// `Demo.degrade`, with gaps rarer than at night.
    static func demo(seed: UInt64) -> [PacedSession] {
        var g = SplitMix(state: seed)
        var out: [PacedSession] = []
        let base = 1_795_000_000
        let plan: [(String, Double)] = [("Presence Mid", presenceMid), ("Presence Regular", presenceRegular),
                                        ("Presence Mid", presenceMid), ("Presence Regular", presenceRegular),
                                        ("own pace 15", 15), ("own pace 10", 10)]
        for (k, p) in plan.enumerated() {
            let start = base + k * 3_600, end = start + 600
            let hr = 64 + 4 * g.normal()
            let rsa = (p.1 < 9 ? 60.0 : 30.0) * exp(0.2 * g.normal())
            var beats: [Demo.Beat] = []
            var t = Double(start), phase = g.range(0, 2 * .pi), lf = g.range(0, 2 * .pi), ar = 0.0
            while t < Double(end) {
                ar = 0.6 * ar + 5 * g.normal()
                let rr = 60_000 / hr + rsa * sin(phase) + 15 * sin(lf) + ar
                beats.append(Demo.Beat(t: t, rr: rr, stage: "light", breaths: p.1))
                let dt = rr / 1000
                phase += 2 * .pi * p.1 * (1 + 0.03 * g.normal()) / 60 * dt
                lf += 2 * .pi * 0.1 * dt
                t += dt
            }
            // A still, awake wearer: about one gap a quarter of an hour (an assumption; the real rate is measured).
            out.append(PacedSession(label: "demo \(p.0)", pace: p.1, start: start, end: end,
                                    rr: Demo.degrade(beats, &g, asleepDropout: 0.0012)))
        }
        return out
    }
}
