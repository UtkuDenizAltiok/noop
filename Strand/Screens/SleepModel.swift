import SwiftUI
import Foundation
import StrandDesign
import StrandAnalytics
import WhoopStore

// MARK: - Shared sleep model
//
// The value types and the pure derivation pipeline behind the Sleep tab. Extracted out of
// `SleepView` so the SAME model can be built by another host (e.g. the Today tab's hosted sleep
// card) without a `SleepView` instance. Nothing here reads view state: `SleepModel.build(_:)` is a
// pure function of its `SleepModelInputs`. The Sleep-tab renderers still live on `SleepView` and read
// the fields below; only the DATA-BUILDING moved here. Behaviour is byte-identical to the previous
// `SleepView.buildModel()` — see that call site's history for the per-line rationale.

struct Stages {
    var awake: Double
    var light: Double
    var deep: Double
    var rem: Double
    /// All stages (includes awake) — total time-in-bed minutes.
    var total: Double { awake + light + deep + rem }
    /// Asleep time = total minus awake.
    var asleep: Double { light + deep + rem }
}

struct Night {
    let session: CachedSleepSession
    let stages: Stages
    /// Only actual recorded segments. Totals-only imports have no sequence to draw. (#77)
    var realSegments: [SleepInterval]? = nil
    /// The actual stored block(s) this merged Night was built from. `session` above is a SYNTHETIC
    /// merge for display; an edit must target a real row, so it resolves it from here by identity
    /// rather than re-scanning by wake time. (#318)
    var sourceBlocks: [CachedSleepSession] = []

    /// Per-epoch MOTION for the MAIN-night GROUP, laid fragment-by-fragment in the SAME order `intervals`
    /// lays the group's stage timeline (#407). Empty when no group fragment has a persisted `motionJSON`
    /// (older rows) — the Sleep tab then shows an honest empty state instead of a fabricated zero trace.
    /// This is read off the already-resolved group, NOT a re-resolution of the night.
    var motionEpochs: [Double] = []

    /// The LEARNED habitual midsleep (local time-of-day seconds) the owning view loaded for the user — the
    /// SAME value the engine threaded into the daily total — so `editTarget` resolves the SAME main block
    /// the hero and the analytics rollup did, for a shift/late sleeper too. nil = cold-start band. (#547)
    var habitualMidsleepSec: Int? = nil

    /// The night's four clock times (`SleepClockTimes.of`), worked out once when the night is built.
    var clock: SleepClockTimes.Times? = nil

    /// The real stored block a sleep-time edit writes against — the day's MAIN block, resolved by the
    /// SAME shared selector (`SleepView.mainNightSession` → `SleepStageTotals.mainNightIndex`) the hero,
    /// the naps card, and `AnalyticsEngine.analyzeDay` use, so all of them and the edit affordance agree
    /// (no re-derived overnight gate). Passes the same learned habitual the hero used, so the edit target
    /// matches the hero block even for a shift/late sleeper. Its `startTs` is a genuine detected key, so
    /// `applySleepEdit` matches. nil when there's no underlying block (a synthetic stub) — the edit
    /// affordance is then hidden. (#318, #518, #547)
    var editTarget: CachedSleepSession? {
        SleepView.mainNightSession(sourceBlocks, habitualMidsleepSec: habitualMidsleepSec)
    }

    /// The `startTs` of every block in the day's bridged MAIN-night GROUP (the winning block plus the
    /// fragments bridged into it, #561), so the naps card excludes ALL of them — only blocks OUTSIDE the
    /// group are naps. Without this the tab treated every block except the single winner as a nap and a
    /// biphasic night rendered as phantom naps. (#555)
    var mainGroupStarts: Set<Int> {
        Set(SleepView.mainNightGroup(sourceBlocks, habitualMidsleepSec: habitualMidsleepSec).map { $0.startTs })
    }

    /// Total time in bed in minutes (from reconstructed stages).
    var timeInBed: Double { stages.total }

    /// The wall-clock start of the night (for the Hypnogram's clock labels).
    var onsetDate: Date { Date(timeIntervalSince1970: TimeInterval(session.effectiveStartTs)) }

    /// A time axis implies we know when each stage occurred. For aggregate imports or an
    /// inconsistent timeline, both cards already have a duration-only breakdown.
    var intervals: [SleepInterval] {
        guard let segments = realSegments, segments.count >= 2,
              MorningReadout.hasCoherentStages(self) else { return [] }
        return segments
    }

    /// Keep a stored efficiency on its own night. If absent, only this night's stages can supply it.
    var stageEfficiencyPct: Double? {
        if let stored = session.efficiency, stored.isFinite, (0...100).contains(stored) {
            return stored <= 1.0 ? stored * 100 : stored
        }
        guard timeInBed > 0 else { return nil }
        return min(100, stages.asleep / timeInBed * 100)
    }

    /// One subtitle for Sleep and the optional Today card. A fraction calculated over only
    /// classified minutes is not the fraction of the full night spent asleep.
    func stageSubtitle(simple: Bool, oura: Bool) -> String {
        guard MorningReadout.hasCoherentStages(self), let efficiency = stageEfficiencyPct else {
            return String(localized: "Stage times don’t match the whole night. Sleep efficiency is unavailable here.")
        }
        let duration = SimpleDayPlan.durationText(timeInBed)
        let pct = "\(Int(efficiency.rounded()))%"
        let caption = oura ? String(localized: "raw on-device stages")
            : simple ? String(localized: "stages are estimates") : String(localized: "stages approximate (on-device)")
        if simple {
            let base = String(localized: "\(duration) in bed, asleep for \(pct) of it")
            return realSegments == nil ? base : base + " · " + caption
        }
        if realSegments != nil {
            return String(localized: "\(duration) in bed · \(pct) efficiency · \(caption)")
        }
        return String(localized: "\(duration) in bed · \(pct) efficiency")
    }

    /// When the wearer fell asleep and woke (`SleepClockTimes`, the one funnel every readout of these times
    /// uses), falling back to the night's own start and end when it carries no sleep timeline.
    var fellAsleepTs: Int { clock?.fellAsleep ?? session.effectiveStartTs }
    var wokeTs: Int { clock?.woke ?? session.endTs }
    var fellAsleepText: String { Night.clockString(fellAsleepTs) }
    var wokeText: String { Night.clockString(wokeTs) }
    /// "In bed from 00:02 to 08:05", shown under the two times when getting into bed or up differs from
    /// falling asleep or waking by a minute or more; nil otherwise (an imported or corrected night).
    var inBedNote: String? {
        guard let clock, clock.fellAsleep - clock.inBed >= 60 || clock.up - clock.woke >= 60 else { return nil }
        return String(localized: "In bed from \(Night.clockString(clock.inBed)) to \(Night.clockString(clock.up))")
    }
    var dateLabel: String { Night.dateFmt.string(from: Date(timeIntervalSince1970: TimeInterval(session.effectiveStartTs))) }

    /// Date label that becomes a span when the night crosses midnight (onset on a different
    /// calendar day from wake) — e.g. "Fri 13 → Sat 14 Jun" — otherwise a single date. Lets an
    /// aggregated day that started the previous evening read honestly. (#170)
    var spanLabel: String {
        let onsetDay = Date(timeIntervalSince1970: TimeInterval(session.effectiveStartTs))
        let wakeDay  = Date(timeIntervalSince1970: TimeInterval(session.endTs))
        let cal = Calendar.current
        // A night that BEGINS after midnight has onset and wake on one calendar date, and naming it
        // by that date makes it repeat the date the row above already leads with: the carousel is
        // keyed by wake day, so the night before it woke on this same date. Name it by the evening it
        // belongs to instead, its wake day minus one, which is what the cross-midnight branch below
        // already leads with and what Android prints (#2199).
        //
        // `byAdding:` rather than subtracting 86_400 seconds: a DST day is 23 or 25 hours long and
        // the arithmetic form lands on the wrong calendar date.
        if cal.isDate(onsetDay, inSameDayAs: wakeDay) {
            let nightDay = cal.date(byAdding: .day, value: -1, to: wakeDay) ?? wakeDay
            return Night.dateFmt.string(from: nightDay)
        }
        return "\(Night.spanFmt.string(from: onsetDay)) → \(Night.dateFmt.string(from: wakeDay))"
    }

    /// A unix-second timestamp as a device-locale clock string ("11:42 PM" / "23:42"). Shared so the nap
    /// rows format their windows identically to the Asleep/Woke row. (#508)
    static func clockString(_ ts: Int) -> String {
        timeFmt.string(from: Date(timeIntervalSince1970: TimeInterval(ts)))
    }

    // Clock for the Asleep/Woke row — the times people read at a glance. The "jmm" skeleton
    // follows the device's 12-/24-hour setting ("11:42 PM" or "23:42") instead of forcing one
    // on everyone, matching the HR-tooltip / workout times (#337).
    /// #1821: routed through `AppClock` so the Clock format setting reaches every night time on screen -
    /// this is the formatter behind the sleep card's ASLEEP/WOKE values in the report. It used the `jmm`
    /// template, whose `j` resolves the hour from the locale, which is how a reader's explicit 12-hour
    /// choice was being discarded. `AppClock` caches per resolved template, so this is no more expensive
    /// than the `static let` it replaces and it responds when the setting changes.
    private static var timeFmt: DateFormatter { AppClock.hourMinuteFormatter() }
    private static let dateFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEE d MMM"; return f
    }()
    /// Onset side of a cross-midnight span — no month (the wake side carries it): "Fri 13".
    private static let spanFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEE d"; return f
    }()
}

/// Memoized result of every expensive SleepView derivation. Built once per data change in
/// `SleepModel.build(_:)` and read by the subviews, so full passes over the day rows / sleep sessions
/// and timeline validation no longer run on every render.
struct SleepModel {
    /// (latest, latestDay, typical mean, full history) per metric — mirrors SleepView's per-tile series.
    /// `latestDay` is the yyyy-MM-dd the `latest` value was carried from (nil when there is no latest
    /// value, or when the latest value IS today's). #1946: a carried prior-day value is stamped with its
    /// day so it is not passed off as tonight's read.
    typealias Metric = (latest: Double?, latestDay: String?, typical: Double?, series: [Double])

    /// #1946: the caption for a metric tile whose `latest` value was carried from a prior day.
    /// Returns nil when the value is NOT carried (today's own, or no value) so the caller falls through
    /// to the normal "vs typical" caption. When carried, returns "Carried · <date>" so a prior night's
    /// number is never passed off as tonight's read. Pure + unit-testable. Mirror EXACTLY in Kotlin.
    static func carriedMetricCaption(latestDay: String?, latest: Double?) -> String? {
        guard let latestDay, latest != nil else { return nil }
        return String(localized: "Carried · \(Self.shortDayLabel(latestDay))")
    }

    /// "12 Jul" for a "yyyy-MM-dd" key — the SAME format `TodayView.carriedCaption` uses for the
    /// recovery carry stamp, so a carried Rest on Today and a carried metric on Sleep read identically.
    static func shortDayLabel(_ key: String) -> String {
        guard let date = dayKeyParser.date(from: key) else { return key }
        return Self.shortDayFormatter.string(from: date)
    }

    private static let dayKeyParser: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        return f
    }()

    private static let shortDayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = AppLanguage.activeLocale
        f.setLocalizedDateFormatFromTemplate("dMMM")
        return f
    }()

    let night: Night
    /// Stage intervals for the hypnogram — computed once (Night.intervals is a computed
    /// property; it was previously re-derived on each access during render).
    let intervals: [SleepInterval]
    /// True when `night` is the stage-less STUB for a newest day that failed to merge (#940: e.g.
    /// an impossible hand-edit staged all-awake). The hero then renders the honest no-stage-data
    /// header for it, exactly as the navigated ◀/▶ stub path does, while the tiles / ledger /
    /// trends (all full-history) stay up. It must NEVER blank the whole tab: every older night is
    /// still in the DB and the edit/delete affordance must stay reachable to fix the bad night.
    let isStubNight: Bool

    let performance: Metric
    let efficiency: Metric
    let consistency: Metric
    let hoursVsNeeded: Metric
    let restorative: Metric
    let respiratory: Metric
    let sleepDebt: Metric
    /// True when `sleepDebt.latest` is WHOOP's own exported figure for that night (an imported value wins
    /// verbatim for its day) rather than NOOP's ledger, so the tile can say whose number it is: the Sleep
    /// tab's debt ledger always shows NOOP's own, and without a label the two read as one fact disagreeing.
    let sleepDebtFromWhoop: Bool

    let typicalTotalMin: Double?
    let typicalDeepMin: Double?
    let typicalRemMin: Double?
    let typicalLightMin: Double?

    let trendPoints: [TrendPoint]

    /// Recency-weighted sleep-debt estimate across the latest 14 usable nights, with
    /// raw per-night deltas for context. Computed once per data change.
    let sleepDebtLedger: SleepDebtLedger

    /// The normative nightly need (minutes) the debt ledger measures against (`debtNeedMin`), resolved
    /// once per data change so the Simple-mode hero can say "asleep · needed" against the SAME need.
    let normativeNeedMin: Double
}

/// Explicit inputs for `SleepModel.build(_:)` — a snapshot of the repository state the builder reads.
/// The Sleep tab fills these from its `Repository` + loaded session/motion state; another host can
/// supply the same fields to get a byte-identical model.
struct SleepModelInputs {
    /// The cached per-day metric rows (`Repository.days`).
    let days: [DailyMetric]
    /// One-per-night sessions (`Repository.sleeps`) — the `navSessions` fallback and the
    /// consistency bedtime-spread series read this directly.
    let sleeps: [CachedSleepSession]
    /// Every un-deduplicated sleep block (`SleepView.allSessions`); empty until the fuller list loads,
    /// in which case the builder falls back to `sleeps` exactly as `navSessions` did.
    let allSessions: [CachedSleepSession]
    /// Per-day imported WHOOP figures (`Repository.importedSleep`) — export-verbatim tile values.
    let importedSleep: [String: ImportedSleepFigures]
    /// The learned habitual midsleep (local seconds) the engine threaded into the daily totals.
    let habitualMidsleepSec: Int?
    /// Per-epoch motion keyed by detected block start (`SleepView.motionByStart`).
    let motionByStart: [Int: [Double]]
}

// MARK: - Pure derivation pipeline
//
// Every static below is the pure form of a computed that previously lived on `SleepView` and read
// `self`/`repo`. They now take their inputs explicitly, so `build(_:)` and the Sleep-tab renderer/nav
// wrappers on `SleepView` share ONE source of truth for the math (no duplication). The stage-decode
// seams (`SleepView.decodeStages` / `decodeSegments` / `decodedAsleepMinutes`) and the shared
// main-night selectors (`SleepView.mainNightGroup`, `napSleepMinutes`, `stubDaySession`) stay on
// `SleepView` because they are reused by other screens/tests; these statics call them.
extension SleepModel {

    /// The browsable DAY list: every block grouped by the calendar day it ENDS on (matching the
    /// dashboard's per-night merge), newest day first, blocks within a day oldest→newest. Each day
    /// is ONE ◀/▶ stop. Mirrors the former `SleepView.navDays`. (#170)
    static func navDays(navSessions: [CachedSleepSession]) -> [[CachedSleepSession]] {
        let cal = Calendar.current
        func endDay(_ s: CachedSleepSession) -> Date {
            cal.startOfDay(for: Date(timeIntervalSince1970: TimeInterval(s.endTs)))
        }
        let groups = Dictionary(grouping: navSessions, by: endDay)
        return groups.keys.sorted(by: >).map { key in
            (groups[key] ?? []).sorted { $0.effectiveStartTs < $1.effectiveStartTs }
        }
    }

    /// The night's DISPLAYED onset (bedtime): the first fragment that is NOT a spurious leading
    /// pre-onset awake stub, falling back to the earliest onset when the whole group is stub-like.
    /// Mirrors the former `SleepView.nightOnsetTs`. (#736, #259)
    static func nightOnsetTs(_ group: [CachedSleepSession]) -> Int {
        guard let first = group.first else { return 0 }
        let refAsleepMin = group.map {
            SleepView.decodedAsleepMinutes($0.stagesJSON, effectiveStartTs: $0.effectiveStartTs)
        }.max() ?? 0
        for frag in group {
            if !isPreOnsetAwakeStub(frag, refAsleepMin: refAsleepMin) { return frag.effectiveStartTs }
        }
        return first.effectiveStartTs
    }

    /// Fragment-level spurious-stub test, decoding the fragment's span + asleep minutes and delegating
    /// to the shared pure rule on `SleepView`. Mirrors the former `SleepView.isPreOnsetAwakeStub(_:)`. (#736)
    static func isPreOnsetAwakeStub(_ frag: CachedSleepSession, refAsleepMin: Double = 0) -> Bool {
        let spanMin = Double(frag.endTs - frag.effectiveStartTs) / 60.0
        let asleepMin = SleepView.decodedAsleepMinutes(frag.stagesJSON,
                                                       effectiveStartTs: frag.effectiveStartTs)
        return SleepView.isPreOnsetAwakeStub(spanMin: spanMin, asleepMin: asleepMin, refAsleepMin: refAsleepMin)
    }

    /// Build the hero `Night` for a day around its MAIN-night GROUP, bridged the way
    /// `AnalyticsEngine.analyzeDay` bridges it. Mirrors the former `SleepView.mergeDay`. Returns nil
    /// if the group decodes to no usable stages. (#170, #318, #518, #555, #561, #736, #364, #407)
    static func mergeDay(_ sessions: [CachedSleepSession],
                         habitualMidsleepSec: Int?,
                         motionByStart: [Int: [Double]]) -> Night? {
        let fullGroup = SleepView.mainNightGroup(sessions, habitualMidsleepSec: habitualMidsleepSec)
        guard let last = fullGroup.last else { return nil }
        let onset = nightOnsetTs(fullGroup), wake = last.endTs
        let group = fullGroup.drop { $0.effectiveStartTs < onset }
        var stages = Stages(awake: 0, light: 0, deep: 0, rem: 0)
        var segs: [SleepInterval] = []
        var motion: [Double] = []
        for frag in group {
            if let seg = SleepView.decodeSegments(frag.stagesJSON, sessionStart: frag.effectiveStartTs), seg.stages.total > 0 {
                stages.awake += seg.stages.awake; stages.light += seg.stages.light
                stages.deep  += seg.stages.deep;  stages.rem   += seg.stages.rem
                let shift = TimeInterval(frag.effectiveStartTs - onset)
                for iv in seg.intervals {
                    segs.append(SleepInterval(stage: iv.stage, start: iv.start + shift, end: iv.end + shift))
                }
            } else if let st = SleepView.decodeStages(frag.stagesJSON), st.total > 0 {
                stages.awake += st.awake; stages.light += st.light
                stages.deep  += st.deep;  stages.rem   += st.rem
            }
            if let m = motionByStart[frag.startTs] { motion.append(contentsOf: m) }
        }
        // A missing span between fragments is unobserved. Inserting a synthetic awake
        // interval here would turn a recording gap into an apparent measured awakening.
        guard stages.asleep > 0 else { return nil }
        let eff = stages.total > 0 ? stages.asleep / stages.total : nil
        let synth = CachedSleepSession(startTs: onset, endTs: wake, efficiency: eff,
                                       restingHr: nil, avgHrv: nil, stagesJSON: nil)
        let realSegs = segs.isEmpty ? nil : segs.sorted { $0.start < $1.start }
        return Night(session: synth, stages: stages, realSegments: realSegs, sourceBlocks: sessions,
                     motionEpochs: motion, habitualMidsleepSec: habitualMidsleepSec,
                     clock: SleepClockTimes.of(Array(group)))
    }

    /// The merged Night for the DAY `offset` stops back from the most recent (0 = last night).
    /// Mirrors the former `SleepView.decodedNight(at:)`. (#160, #170)
    static func decodedNight(at offset: Int, navDays: [[CachedSleepSession]],
                             habitualMidsleepSec: Int?, motionByStart: [Int: [Double]]) -> Night? {
        guard offset >= 0, offset < navDays.count else { return nil }
        return mergeDay(navDays[offset], habitualMidsleepSec: habitualMidsleepSec, motionByStart: motionByStart)
    }

    /// Per-local-wake-day nap credit, derived from the same day grouping and main-night selector the
    /// hero/naps card use. Mirrors the former `SleepView.napSleepMinutesByDay`.
    static func napSleepMinutesByDay(navDays: [[CachedSleepSession]], habitualMidsleepSec: Int?) -> [String: Double] {
        var result: [String: Double] = [:]
        for blocks in navDays {
            guard let endTs = blocks.first?.endTs else { continue }
            let day = Repository.localDayKey(Date(timeIntervalSince1970: TimeInterval(endTs)))
            result[day] = SleepView.napSleepMinutes(blocks, habitualMidsleepSec: habitualMidsleepSec)
        }
        return result
    }

    // MARK: Typical / need

    static func mean(_ vals: [Double]) -> Double? {
        guard !vals.isEmpty else { return nil }
        return vals.reduce(0, +) / Double(vals.count)
    }

    /// Mean total sleep duration (minutes) across nights with data — the "typical".
    static func typicalTotalMin(days: [DailyMetric]) -> Double? {
        mean(days.compactMap { $0.totalSleepMin }.filter { $0 > 0 })
    }

    /// Mean of a per-stage minutes column across days with data.
    static func typicalStageMin(days: [DailyMetric], _ key: KeyPath<DailyMetric, Double?>) -> Double? {
        mean(days.compactMap { $0[keyPath: key] }.filter { $0 > 0 })
    }

    /// The NORMATIVE per-user sleep need (minutes) the DEBT surfaces measure against — the
    /// population-anchored, age-floored, upper-quartile `personalizedNeedHours`, the SAME estimator
    /// Rest/Intelligence score against. Deliberately NOT the descriptive `sleepNeedMin` (mean total
    /// sleep): the mean drifts DOWN toward a chronic under-sleeper's own deficit and quietly erases
    /// their debt, whereas the upper-quartile floored at the ~8 h adult target only adjusts UP for
    /// genuine long sleepers. Age isn't plumbed to this screen (age: nil → adult target); wiring it
    /// would only raise it for under-18s. One need across every surface that states a need: the debt
    /// tile, the ledger, the "hours vs needed" tile and Coupled's "slept / needed" line, agreeing with the
    /// engine. (#242; need-unification from #464 by @vishk23. Hours vs needed used to divide by the
    /// descriptive mean instead, so the same screen measured one night against two different needs.)
    static func debtNeedMin(days: [DailyMetric]) -> Double {
        // v6 step 7: THE need (`SleepNeed`): the wearer's choice, else the engine's automatic need with their age.
        SleepNeed.currentHours(days: days) * 60.0
    }

    // MARK: Per-tile series (latest, typical mean, sparkline history)

    /// Build a metric from a per-day transform, keeping only finite values.
    ///
    /// `latest` is STALENESS-BOUNDED (`Baselines.vitalCarryDays`): it is the newest value only while
    /// that value's own day is recent enough to still be presented as this night's reading, and nil
    /// otherwise. Without the bound `series.last` reached back arbitrarily far — a respiratory rate
    /// last written by a WHOOP CSV import on 30 Jul kept rendering as "Respiratory 15.6" in the Night
    /// detail card two weeks later, with no date anywhere beside it, and was read (by the project's own
    /// investigation) as a current measurement. `typical` and `series` are deliberately UNBOUNDED: they
    /// are explicitly historical — the trend line and the "vs typical" mean are supposed to span the
    /// whole history, and it is only the headline number that claims to be current.
    static func metric(days: [DailyMetric], now: Date = Date(),
                       _ transform: (DailyMetric) -> Double?) -> Metric {
        let points = days.compactMap { d -> (day: String, value: Double)? in
            guard let v = transform(d), v.isFinite else { return nil }
            return (d.day, v)
        }
        let series = points.map(\.value)
        // `BodyVitalSigns.logicalDayKey` rather than `Repository.logicalDayKey`: same 04:00 boundary,
        // but self-contained, so this stays pure and independent of the @MainActor Repository.
        let fresh = Baselines.freshestCarried(points, todayKey: BodyVitalSigns.logicalDayKey(now))
        // #1946: track the day the carried value came from so the tile can stamp it. nil when there is
        // no carried value, or when the carried value IS today's own (no stamp needed for today's read).
        let todayKey = BodyVitalSigns.logicalDayKey(now)
        let latestDay = (fresh != nil && fresh!.day != todayKey) ? fresh!.day : nil
        return (fresh?.value, latestDay, mean(series), series)
    }

    /// Sleep performance %: the imported WHOOP figure when the export carried one for that day;
    /// else the REAL resolved Rest composite for that day. (#614 follow-up)
    static func performanceSeries(days: [DailyMetric], importedSleep: [String: ImportedSleepFigures]) -> Metric {
        let imported = importedSleep
        let need = SleepNeed.currentHours(days: days)   // once, not per day (`SleepNeed`, v6 step 7)
        return metric(days: days) { d in
            if let p = imported[d.day]?.performancePct { return p }   // export-verbatim
            return AnalyticsEngine.Rest.composite(daily: d, needHours: need,
                                                 consistency: SleepRegularity.consistency) // real resolved Rest composite
        }
    }

    static func efficiencySeries(days: [DailyMetric]) -> Metric {
        metric(days: days) { d in
            guard let e = d.efficiency else { return nil }
            return e <= 1.0 ? e * 100 : e
        }
    }

    /// Consistency: prefer the imported sleep_consistency series when it covers the latest night;
    /// else the APPROXIMATE rolling bedtime-spread score.
    static func consistencySeries(days: [DailyMetric], sleeps: [CachedSleepSession],
                                  importedSleep: [String: ImportedSleepFigures]) -> Metric {
        let imported = importedSleep
        if let lastDay = days.last?.day, imported[lastDay]?.consistencyPct != nil {
            let series = days.compactMap { imported[$0.day]?.consistencyPct }
            return (series.last, nil, mean(series), series)
        }
        let cal = Calendar.current
        func bedMinutes(_ s: CachedSleepSession) -> Double {
            let d = Date(timeIntervalSince1970: TimeInterval(s.effectiveStartTs))
            let comps = cal.dateComponents([.hour, .minute], from: d)
            var m = Double((comps.hour ?? 0) * 60 + (comps.minute ?? 0))
            if m < 12 * 60 { m += 24 * 60 }   // wrap evening onsets into one continuous scale
            return m
        }
        let mins = sleeps.map(bedMinutes)
        guard mins.count >= 3 else { return (nil, nil, nil, []) }
        var scores: [Double] = []
        for i in mins.indices {
            let lo = Swift.max(0, i - 13)
            let window = Array(mins[lo...i])
            guard window.count >= 3 else { continue }
            let m = window.reduce(0, +) / Double(window.count)
            let variance = window.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(window.count)
            let sd = variance.squareRoot()
            scores.append(Swift.max(0, Swift.min(100, 100 * (1 - sd / 120))))
        }
        return (scores.last, nil, mean(scores), scores)
    }

    /// Hours vs needed % = asleep / need. The imported sleep_need_min wins per day; else the NORMATIVE
    /// need (`debtNeedMin`) the debt tile, the ledger and the Rest score measure against. It divided by the
    /// wearer's own mean sleep (floored at 7.5h) before, which drifts down with a chronic deficit: a
    /// steady 6.5h sleeper read 87% of need here while the ledger beside it counted 1.5h a night of debt.
    static func hoursVsNeededSeries(days: [DailyMetric], importedSleep: [String: ImportedSleepFigures]) -> Metric {
        let imported = importedSleep
        let fallbackNeed = debtNeedMin(days: days)
        return metric(days: days) { d in
            guard let asleep = d.totalSleepMin, asleep > 0 else { return nil }
            let need = imported[d.day]?.needMin ?? fallbackNeed
            guard need > 0 else { return nil }
            return asleep / need * 100
        }
    }

    /// Restorative % = (deep + REM) / asleep — the share of the night that does the work.
    static func restorativeSeries(days: [DailyMetric]) -> Metric {
        metric(days: days) { d in
            guard let deep = d.deepMin, let rem = d.remMin,
                  let asleep = d.totalSleepMin, asleep > 0 else { return nil }
            return (deep + rem) / asleep * 100
        }
    }

    static func respiratorySeries(days: [DailyMetric]) -> Metric {
        metric(days: days) { $0.respRateBpm }
    }

    /// Sleep debt (minutes): imported `sleep_debt_min` remains export-verbatim. Otherwise use
    /// the same recency-weighted ledger as the card, including nap credit and its 14-night window.
    static func sleepDebtSeries(days: [DailyMetric], importedSleep: [String: ImportedSleepFigures],
                                napSleepMinByDay: [String: Double]) -> Metric {
        let need = debtNeedMin(days: days)   // #242: normative need, not the self-referential mean
        let credited = days.map { d in
            (day: d.day, totalSleepMin: SleepDebt.creditedSleepMin(
                mainSleepMin: d.totalSleepMin,
                napSleepMin: napSleepMinByDay[d.day] ?? 0))
        }
        let importedDebt = importedSleep.compactMapValues(\.debtMin)
        let rows = SleepDebt.debtSeries(
            series: credited,
            needHours: need / 60.0,
            importedDebtMin: importedDebt
        )
        let series = rows.map(\.value)
        return (series.last, rows.last?.day, mean(series), series)
    }

    /// Whether a debt metric's latest value is WHOOP's exported figure for its day. `debtSeries` lets an
    /// imported value win verbatim for that day only, so the latest day's import decides it. Pure.
    static func debtLatestIsImported(_ debt: Metric, importedSleep: [String: ImportedSleepFigures]) -> Bool {
        guard let day = debt.latestDay else { return false }
        return importedSleep[day]?.debtMin != nil
    }

    // MARK: Trend points

    /// Trailing total-sleep trend, plotted in HOURS. Single source of truth shared with the Today
    /// host (`AsleepDurationCard`), so the Sleep-tab trend and the hosted copy are byte-identical.
    static func durationTrendPoints(days: [DailyMetric]) -> [TrendPoint] {
        AsleepDurationData.build(days: days).points
    }

    // MARK: Sleep-debt ledger

    /// The 14-night recency-weighted estimate from cached daily metrics. It measures against the
    /// normative `debtNeedMin` (the engine's `personalizedNeedHours`) — the SAME need and recurrence
    /// the local "Sleep Debt" tile uses — and credits actual asleep minutes from separate naps. (#242)
    static func debtLedger(days: [DailyMetric], napSleepMinByDay: [String: Double]) -> SleepDebtLedger {
        SleepDebt.ledger(
            series: days.map { day in
                (day: day.day, totalSleepMin: SleepDebt.creditedSleepMin(
                    mainSleepMin: day.totalSleepMin,
                    napSleepMin: napSleepMinByDay[day.day] ?? 0))
            },
            needHours: debtNeedMin(days: days) / 60.0)
    }

    /// The same ledger from the raw session lists, for a screen that has no built `SleepModel` (the Simple
    /// Today's "Tonight" row): the nap credit is derived exactly as `build` derives it (the fuller block list
    /// when it has loaded, else the one-per-night list; grouped by `navDays`; credited by
    /// `napSleepMinutesByDay`), then handed to the ledger above. One debt, whichever screen asks.
    static func debtLedger(days: [DailyMetric], sleeps: [CachedSleepSession], allSessions: [CachedSleepSession],
                           habitualMidsleepSec: Int?) -> SleepDebtLedger {
        let navSessions = allSessions.isEmpty ? sleeps : allSessions
        let napByDay = napSleepMinutesByDay(navDays: navDays(navSessions: navSessions),
                                            habitualMidsleepSec: habitualMidsleepSec)
        return debtLedger(days: days, napSleepMinByDay: napByDay)
    }

    /// How many days back from `todayKey` the ledger can reach: to the oldest of the
    /// `SleepDebt.defaultWindowNights` most recent nights with sleep, plus a margin for a block that ends on
    /// the neighbouring calendar day. A caller that reads sleep blocks only for the ledger reads this many
    /// days rather than the whole history; a day's nap credit depends on that day's blocks alone, so the
    /// shorter read gives the ledger the same figures. Never less than the margin.
    static func debtLedgerLookbackDays(days: [DailyMetric], todayKey: String) -> Int {
        let margin = 3
        let usable = days.filter { ($0.totalSleepMin ?? 0) > 0 }.map(\.day).sorted()
        guard let oldest = usable.suffix(SleepDebt.defaultWindowNights).first,
              let from = civilDay(oldest), let to = civilDay(todayKey) else { return margin }
        // Counted on the same UTC calendar the two dates are made on. On the device's own calendar a span
        // that crosses a daylight-saving change is an hour short of whole days, so `.day` came out one less
        // (3 Oct to 2 Nov read 29 in Central Europe); the margin hid it, but the figure was wrong.
        let span = civilCalendar.dateComponents([.day], from: from, to: to).day ?? 0
        return max(0, span) + margin
    }

    /// The Gregorian calendar on UTC: day keys become dates on it and are differenced on it, so a whole-day
    /// count never depends on the device's time zone.
    private static let civilCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        return calendar
    }()

    /// A `yyyy-MM-dd` day key as a date at noon UTC, for whole-day differences on `civilCalendar`. Nil for a
    /// key that is not three whole numbers.
    private static func civilDay(_ key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return civilCalendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
    }

    // MARK: - Build

    /// Build every expensive derivation exactly once, as a pure function of `inputs`. Returns nil when
    /// there is no usable latest night (the caller renders the empty state). This is the former
    /// `SleepView.buildModel()` body, re-expressed over explicit inputs. (#940)
    static func build(_ inputs: SleepModelInputs) -> SleepModel? {
        // Replicate `navSessions`: fall back to the one-per-night list until the fuller list loads.
        let navSessions = inputs.allSessions.isEmpty ? inputs.sleeps : inputs.allSessions
        let dayGroups = navDays(navSessions: navSessions)
        let habitual = inputs.habitualMidsleepSec

        // #940: ONE un-mergeable newest day must not blank the whole tab. Degrade to the SAME honest
        // stage-less stub the ◀/▶ browse shows, keeping the edit/delete affordances reachable. nil
        // only when there is genuinely no day to show.
        let night: Night
        let isStub: Bool
        if let merged = decodedNight(at: 0, navDays: dayGroups,
                                     habitualMidsleepSec: habitual, motionByStart: inputs.motionByStart) {
            night = merged
            isStub = false
        } else {
            let blocks0 = dayGroups.indices.contains(0) ? dayGroups[0] : []
            if let stubSession = SleepView.stubDaySession(blocks0, habitualMidsleepSec: habitual) {
                night = Night(session: stubSession, stages: Stages(awake: 0, light: 0, deep: 0, rem: 0),
                              sourceBlocks: blocks0, habitualMidsleepSec: habitual)
                isStub = true
            } else {
                return nil
            }
        }

        let napSleepMinByDay = napSleepMinutesByDay(navDays: dayGroups, habitualMidsleepSec: habitual)
        let sleepDebt = sleepDebtSeries(days: inputs.days, importedSleep: inputs.importedSleep,
                                        napSleepMinByDay: napSleepMinByDay)
        return SleepModel(
            night: night,
            intervals: night.intervals,
            isStubNight: isStub,
            performance: performanceSeries(days: inputs.days, importedSleep: inputs.importedSleep),
            efficiency: efficiencySeries(days: inputs.days),
            consistency: consistencySeries(days: inputs.days, sleeps: inputs.sleeps, importedSleep: inputs.importedSleep),
            hoursVsNeeded: hoursVsNeededSeries(days: inputs.days, importedSleep: inputs.importedSleep),
            restorative: restorativeSeries(days: inputs.days),
            respiratory: respiratorySeries(days: inputs.days),
            sleepDebt: sleepDebt,
            sleepDebtFromWhoop: debtLatestIsImported(sleepDebt, importedSleep: inputs.importedSleep),
            typicalTotalMin: typicalTotalMin(days: inputs.days),
            typicalDeepMin: typicalStageMin(days: inputs.days, \.deepMin),
            typicalRemMin: typicalStageMin(days: inputs.days, \.remMin),
            typicalLightMin: typicalStageMin(days: inputs.days, \.lightMin),
            trendPoints: durationTrendPoints(days: inputs.days),
            sleepDebtLedger: debtLedger(days: inputs.days, napSleepMinByDay: napSleepMinByDay),
            normativeNeedMin: debtNeedMin(days: inputs.days))
    }
}

// MARK: - The night's clock times

/// The four clock times of one night, from ONE place, so the Sleep tab, the morning check-in and anything else
/// that prints them cannot disagree ("Two readouts of one fact", AGENTS.md).
///
/// - in bed: the night's start, when the wrist went still;
/// - fell asleep: the first sleep stage on the night's timeline. On a night NOOP detected, the detection starts
///   sleep at its first persistent sleep (`SleepStager.applyPersistentOnset`, evidence in its doc);
/// - woke: the end of the last sleep stage (on PSG nights 5.5 minutes after the final awakening at the median,
///   against 12.8 for the moment the wearer started moving, `Tools/SleepPSG --section onset`);
/// - up: the night's end.
///
/// A night the wearer corrected keeps the wearer's times for both pairs, and a night with no timeline (an
/// imported night carries stage totals only) uses its start and end.
enum SleepClockTimes {

    struct Times: Equatable {
        let inBed: Int
        let fellAsleep: Int
        let woke: Int
        let up: Int
    }

    /// The times of a night made of `blocks` (one night's fragments, in any order). Nil for no blocks.
    static func of(_ blocks: [CachedSleepSession]) -> Times? {
        let sorted = blocks.sorted { $0.effectiveStartTs < $1.effectiveStartTs }
        guard let first = sorted.first, let up = sorted.map(\.endTs).max() else { return nil }
        let inBed = first.effectiveStartTs
        if sorted.contains(where: { $0.userEdited }) {
            return Times(inBed: inBed, fellAsleep: inBed, woke: up, up: up)
        }
        var asleepFrom: Int?
        var asleepTo: Int?
        for block in sorted {
            for segment in sleepSegments(block.stagesJSON, from: block.effectiveStartTs, to: block.endTs) {
                asleepFrom = min(asleepFrom ?? segment.start, segment.start)
                asleepTo = max(asleepTo ?? segment.end, segment.end)
            }
        }
        guard let asleepFrom, let asleepTo, asleepTo > asleepFrom else {
            return Times(inBed: inBed, fellAsleep: inBed, woke: up, up: up)
        }
        return Times(inBed: inBed, fellAsleep: asleepFrom, woke: asleepTo, up: up)
    }

    /// The sleep (non-wake) segments of a stored timeline, clipped to the block's own window. Empty for a
    /// stage-totals night or no JSON.
    static func sleepSegments(_ json: String?, from start: Int, to end: Int) -> [(start: Int, end: Int)] {
        guard let json, let data = json.data(using: .utf8),
              let array = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else { return [] }
        return array.compactMap { segment in
            guard let s = (segment["start"] as? NSNumber)?.intValue, let e = (segment["end"] as? NSNumber)?.intValue,
                  let stage = segment["stage"] as? String, !SleepStageVocabulary.isWake(stage) else { return nil }
            let clippedStart = max(s, start), clippedEnd = min(e, end)
            return clippedEnd > clippedStart ? (clippedStart, clippedEnd) : nil
        }
    }
}
