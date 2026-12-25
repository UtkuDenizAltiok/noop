# Backlog — making NOOP the best app for WHOOP straps

Ordered by value to Utku (a WHOOP 5.0 on an iPhone) and to every user. **A list is a poor predictor** (`RULES.md` 12):
real days and strap logs found every bug that mattered, so each item is checked against the code and upstream before
work starts, and the measurement comes first. Each item becomes ONE small PR. Lower usage means the same work done
cheaper, never less work (`RULES.md`, 28 Sep).

## Simple mode and the developer loop

The first test for each screen is whether a new wearer can tell what it means and what to do next.
Follow [Simple mode](features/simple-mode.md#ten-rules-for-every-simple-screen). Use the
[developer export](features/lab.md) to check what the app actually told the wearer. Keep detailed
diagnostics in the developer tools. Build 441 renamed the entry to “Feedback and developer export”.
The [25 Dec review](audits/morning-evidence-2026-12-25.md) covers the dated Today and Sleep displays,
provisional results during transfers, and mixed step factors. Next check a disconnected interval and a
device change. Compare the day behind the reading across phone, widget and watch, including a refresh
that runs before any new history. Keep older readings clearly dated and advice current. The compact-screen replay showed a low-Charge
headline and an explanation that repeated the advice. Where a measured driver is available, make the
second line name it plainly. Check the source date, mixed signals and missing readings before changing copy.

## Measurement priorities from 14 December

See the [measurement review](audits/whoop5-2026-12-14/README.md) for reproducible results and tests.
The iPhone step update shipped. Make corrected sleep times and partial sync consistent across each
night's readings and score. Resolve older step totals and simplify the nap and sleep questions.
Keep the scoring weights until independent tests show an improvement. Current order lives in [State](STATE.md).

## Next, from Utku's 27 Nov feedback (chats 10 and 11)

No data from Utku until he offers it (Rules, 27 Nov): each item is decided from public evidence (PSG datasets in
`~/datasets/`, `Tools/SleepPSG`) and checked on his developer file only later.

**Step counting (28 Nov)** is tracked in [Steps](features/steps.md). See State for current priorities.

Done in chat 11 (details in [Simple mode → Chat 11](features/simple-mode.md)): wake inside the night and the final
awakening (`applyWakeRescoring`), S11's regularity half (the Sleep Regularity Index), REM measured (no change).

1. **Build 441** limits nap prompts and separates uncertain answers. Keep thresholds until supported by independent evidence. The separate manual sleep editor still needs the checks in [State](STATE.md).
2. **Private review complete.** Checked REM share, band state, regularity, steps, check-in associations and S12 including prior-only baselines and standardization. The new [public-data comparison](audits/whoop5-2026-12-14/feedback.md) found opposite directions of REM bias. Keep the formulas. Use future voluntary snapshots to separate morning calculations from later revisions.
3. **S13 needs a nocturnal norm:** a published distribution of the night's lowest heart rate and of nightly RMSSD
   by age (Natarajan et al., Lancet Digit Health 2020, for RMSSD; read it in full first). The daytime-like Fitbit
   norm (Quer 2020) is not the same measurement.
4. **Vitality's regularity input** still uses 1 - CV of sleep durations; switch it to the stored Sleep Regularity
   Index only with its own evidence (its reference 0.75 was set on the proxy's scale).

## Measurement precision — the night lab (30 Nov)

Utku asked for NOOP's readings and calculations to be as precise and scientific as possible, possibly beyond
WHOOP's. The [night lab](tools/night-lab/README.md) computes the shipped nightly numbers beside candidate methods
from the same beats; it is the evidence step before any change (Rules 2 and 3).

There is no route to WHOOP's own numbers. Analysing the latest WHOOP Android app with REA was asked for on 30 Nov
and not done:

- the scores are computed on WHOOP's servers, so the app does not hold them;
- WHOOP's terms very likely forbid taking the app apart;
- the clean-room rule applies.

Truth instead comes from known-truth tests with the strap and NOOP alone, and from public PSG datasets.

The known-truth tests:
- paced breathing in NOOP's Breathe tab;
- the morning check-in for sleep times;
- the iPhone pedometer for steps;
- the strap's own SpO₂ console events for the byte-82 candidate.

The datasets:
- sleep-accel, on disk;
- MMASH, open, 23 MB: chest-strap beats and actigraphy sleep, 22 healthy men;
- DREAMT, free, but a PhysioNet account and the data use agreement are needed: wrist PPG beats beside ECG,
  breathing belts, SpO₂ and PSG stages, 100 sleep-clinic patients.

No extra devices (owner's decision, 30 Nov): item 4 below stays an option, not a plan.

**What WHOOP and independent studies have published** (facts, used as candidates and targets with attribution;
read 30 Nov). The lab now carries the published definitions as `last5SWS`.

- **Definitions** (Miller, Capodilupo et al., PLOS ONE 2020, [PMC7728254](https://pmc.ncbi.nlm.nih.gov/articles/PMC7728254)):
  - resting HR: the mean over the final 5 minutes of the night's last slow-wave sleep episode;
  - HRV: RMSSD over the same window;
  - breathing rate: the median over the main sleep, from PPG.
  - These are the research definitions of 2020. WHOOP's current HRV is a weighted average favouring slow-wave and
    later sleep (WHOOP's data-science lead, community forum, Aug 2025).
- **Heart rate and HRV against ECG** (Bellenger et al., Sensors 2021, [PMC8160717](https://pmc.ncbi.nlm.nih.gov/articles/PMC8160717);
  WHOOP 2.0, 6 healthy adults, 15 nights; final 5 min of the final slow-wave episode):
  - HR: bias ≤ 0.39 %.
  - RMSSD during WHOOP-staged slow-wave sleep: bias 8.54 ± 6.65 %, limits of agreement 25.75 %.
  - The strap's intervals needed an artefact filter first; a strong Kubios filter agreed best. This supports
    item 5 (beat cleaning).
- **Sleep against PSG** (Schyvens et al., Sleep Advances 2025, [zpaf021](https://academic.oup.com/sleepadvances/article/6/2/zpaf021/8090472);
  62 adults, suspected apnoea and healthy; WHOOP 4.0 n = 40):
  - total sleep time +24.46 min and WASO −19.15 min (verbatim);
  - epoch kappa about 0.37, sensitivity 93.6 %, specificity 40.1 % (from a summary of the results; check the tables
    before quoting);
  - all six devices spanned kappa 0.21–0.53, the best being Apple Watch Series 8 at 0.53.
  - NOOP's 0.37–0.44 on sleep-accel is a different, healthy cohort: the same range, not a proof of equality.
- **WHOOP's own claims (company pages, not peer review):**
  - sleeping HR within about 1 bpm of ECG;
  - sleeping respiratory rate within about 1 breath per minute of a reference;
  - SpO₂ measured overnight with red and infrared light, typical 95–100 %;
  - skin temperature against a baseline from the previous 90 nights.

1. **Breathing (found in the code):**
   - *The ladder:* `respRateFromRR` times breath peaks to 0.25 s, so the nightly rate can only take a few values
     (12.6, 13.3, 14.1 …).
   - *The gaps:* it also drops every 5-minute window holding a gap in the beats.
   - *Candidates:* sub-sample peak timing (`+fine`) and gap-tolerant windows (`+gaps`); both together beat the
     shipped estimator in the demo.
   - *14 Dec:* the combined candidate did not lower mean absolute error on BIDMC. Keep it in the lab.
     Investigate the low bias against independent breathing references. A complementary check is paced breathing (NOOP's
     Breathe tab, Presence Mid, 12.5 per minute; [night lab](tools/night-lab/README.md)). It needs no device
     beyond the WHOOP 5.0.
2. **HRV includes awake windows:** test the `sleep`, `sleep30` and `combined` variants on the developer file and
   on chest-strap nights.
3. **Resting heart rate definition:** the floor reads below an asleep or deep-sleep mean. Choose the definition
   with real nights and say in the app what it is.
4. **Reference nights:**
   - A chest strap (Polar H10) over standard Bluetooth heart rate while the WHOOP stores the night. The lab finds
     it in the backup by itself.
   - An overnight recording pulse oximeter that exports its readings, for the SpO₂ candidate at R18 byte 82.
     `Tools/linux-capture/validate_spo2_candidate.py` already reads the app's `v18AuxSample`, but it compares
     with WHOOP's export CSV only. It needs an oximeter-file input: a small addition, made once the device's
     file format is known.
5. **Beat cleaning:** the Malik 20 % rule stands in for Lipponen–Tarvainen 2019 (`HRVAnalyzer.swift`'s own note).
   Compare the two only on chest-strap nights; synthetic artefacts cannot rank them.

## Priority — 9 Oct 2026

**Current focus (Utku, 5 Nov 2026): the human-friendly NOOP project.** Its ordered roadmap (plain wording pass,
Simple mode for the remaining screens, two-readout fixes, Android twin, then biometrics) lives in
[Simple mode → Start here](features/simple-mode.md); the evidence-first biometric queue below still applies.

Translation work is lowest priority (plain English wording is a priority since 5 Nov) under [Utku's latest instruction](RULES.md#settled-decisions).
The saved, unfinished spectral wording change is parked in State; do not use it to restart language work.

The [sensor/biometric audit](audits/biometric-pipeline-2026-10-07/README.md) records production-source review and
runnable synthetic evidence; [whole-app priorities and replay](audits/charge-baseline-usability-2026-10-08/README.md)
extend it. Active PRs, delivery and phone observations live in [State](STATE.md), completed repairs in
[History](HISTORY.md). The next independent biometric candidate is spectral power units, grid resolution and
discarded time together; the [deeper 8 Oct assessment](audits/stress-load-cancellation-2026-10-08/README.md)
adds a timing prerequisite: history emits several R-R rows at one record timestamp, so reconstructing precise
beat times cannot mean blindly using row `ts`. Validate original/rejected interval time, record continuity,
clock splices, missing blocks and coarse timestamps against known varying signals before choosing the estimator.
No physiological accuracy claim without independent truth. Standard-HR truncated fields were selected for the
[current bounded repair](audits/standard-hr-integrity-2026-10-09/README.md); implementation/local proof are saved,
required software verification/PR/testing delivery and basic real-WHOOP acceptance are complete in State. Optical/ratio descriptions remain a separate low-priority candidate.
The [buffer-reuse assessment](audits/hrv-clean-buffer-2026-10-08/README.md) confirms that the original
Apple's pure parser, Android's pure parser and the WHOOP client's inline parser all skip declared energy bytes
without checking completeness and accept a final half R-R word. The Bluetooth SIG HRS/Profile require preserving
valid zero-interval notifications and ignoring RFU flags; those controls remain in the active repair; validate
unchanged valid packets on hardware. The same assessment records the 2026 HRV rigor guideline's wearable-input/
cleaning/usable-data requirements without claiming the existing filter is scientifically validated. The Stress cancellation repair is verified and delivered; current status is in
State. Retain successful results and two-phase loading. Other screens' broad cancellation catches are candidates
only after caller/publication evidence; no global refactor is included. External
[#2725](https://github.com/ryanbr/noop/pull/2725) already covers Android Stress core failure retry/cancellation;
our #2738 deliberately leaves that call unchanged. Recheck its merge/status before any further core work. Source coverage and physiological tuning need a private raw backup/independent references.

[Upstream cleanup tracker #2708](https://github.com/ryanbr/noop/issues/2708) already lists candidates;
recheck each against current source, preserve useful rationale and avoid another tracker. Guide navigation and
retirement of completed execution recipes are handled in existing PR #2717; status lives in State.
Network/privacy reconciliation is delivered through PR #2737; its source-backed inventory/audit and live CI status
are in State. Later documentation candidates from #2708 include stale schema summaries and the unimplemented
SQLCipher suggestion; verify them independently and keep one authoritative home. Network-related source comments
also need a separate bounded review: the Android manifest comment omits the default-on update check, and AI headers
still claim key/question-only and text-only traffic. No source-comment or runtime change is included in #2737.
Item 9's storage discussion remains parked under
[issue #2720](https://github.com/ryanbr/noop/issues/2720); its evidence and condition for implementation are below.

## Performance and science evidence

A. **Background re-scoring (battery).** On the owner's phone (private logs and MetricKit) the 30-min spacing (#2612)
   with #2574/#2575 cut background re-scoring to about a third of its passes and CPU. A backgrounded pass costs ~8 s CPU against ~1.5 s in
   the foreground for the same work (every stage ~6×, same rows read; consistent with iOS's efficiency cores), so
   CPU-seconds overstate background energy; iOS's own energy numbers are the better judge. Open: the fingerprint is
   still the largest warm cost (25 %); keeping today's R-R window across passes (17 %) — with passes now ~2.5 an hour,
   worth it only if a measurement says so. By-name GRDB reads ~4 %.
   **Later logs (build 429):** about 24–32 CPU-s an hour. **New finding — queued duplicates:** an offload that completes while a pass runs is queued (#899-A) and,
   when that pass ends, re-runs as a full `trigger=forced` pass with neither `skipIfUnchanged` nor the 30-min spacing
   (`IntelligenceEngine.analyzeRecent`'s `defer` re-arm; `RescoreBackgroundPolicy.decide` exempts `passInProgress`
   from spacing, #1681). Five such pairs on 2–3 Oct, ~40 CPU-s. Upstream PR #2646 (kavemang, merged 4 Oct at `f46671f6`) rewrites
   that very block: recheck the finding on current upstream before considering routing the re-arm through
   `RescoreBackgroundScheduler.run` when
   backgrounded (debt recorded, settled by the next offload past the spacing). Live HR flushes move the
   fingerprint every minute, so `newData=yes` nearly always and `skipIfUnchanged` alone would not help. Disk writes
   of about 200 MB a day (MetricKit, two days
   Sep) for a few MB of new rows: find what writes (strap log rewrites? WAL checkpoints?) before guessing.
   **7 Oct verified small optimisation:** [PR #2724](https://github.com/ryanbr/noop/pull/2724) computes resting-HR
   bins/diagnostic in one row walk, preserving the same results and gates. Seven alternating Swift `-O` trials:
   93.9–97.3% less CPU for dense eight-hour nights; 88.4% for sparse cadence. About **2.6 ms per night pair** saved,
   not a full-pass/phone-energy result. [Reproducible audit](audits/rhr-one-pass-2026-10-07/README.md).
   This does not resolve the larger fingerprint, relaunch/config-invalidation or disk-write costs above/below.
B. **Cold passes: midnight and relaunches** (the owner's logs: a background relaunch cost about 58 s of CPU, its queued twin another
   34 s cold again — `configDropped(sleepConsistency)` after the first pass changed it — and midnight 34 s: about
   a third of a night's re-scoring CPU). The first pass after midnight reused 0 of 7 days (33 s CPU,
   53 s elapsed, backgrounded): the day rollover seems to invalidate every cached night; find which key moves (the
   window, a baseline, the day index) — the same scores, cheaper, is the aim. iOS's night-time relaunch cost a cold
   pass of 20 s CPU with the background assertion EXPIRED mid-pass (iOS was about to suspend it). Two foreground
   relaunches cost ~5 s each. **A relaunch costs a cold pass.** iOS relaunches NOOP in the background after it ends
   (his swipes, mostly: asked
   28 Sep); the per-day reuse cache is in memory (`IntelligenceEngine.dayScanCache`), so the first pass re-scores every
   night (sim, his data: 4.4 vs 1.2 s CPU warm). Persisting that cache with its config signature would make a relaunch
   warm with the same scores (upstream named it the remaining lever in #1538). Worth it only if the owner's logs show many
   relaunches. Also check: the termination flush logs no `flush-succeeded` (are the last ~10 s of live rows lost, or
   does history cover them?), and the 339 MB peak memory in the background (MetricKit 26 Sep).
C. **Sleep staging against PSG** (`Tools/SleepPSG`: PhysioNet sleep-accel and, since 30 Sep, DREAMT in `~/datasets/dreamt`,
   restricted: local only, aggregates only). Deep over-call: #2576 (deep prior 0.15). The RSA term: `dreamt-psg`
   (respWeight 0.6 → 0.3; DREAMT section 8: 61/28 subjects, Utku's yes 30 Sep). Still open: (a) REM stays over-called
   with the term off too (DREAMT REM/sleep 17.4 vs 14.0; the owner's nights too, private): the REM emission, the
   clock ramp or the transition rows — section 8 per stratum before any change, and never a base rate fitted to
   DREAMT (#437). (b) Wake is badly under-called on DREAMT (6.9 vs 25.1 % of the night; sleep-accel −4.9 pp) — the
   #437 trap on the other side: a clinical cohort's wake is not a healthy night's. (c) The per-night z-score blows a
   near-constant feature up to ±10 (the V2-flag synthetic night, sd 0.00016): a floor on the z-score's sd would stop
   a feature with no spread from voting at all; test it on DREAMT and sleep-accel before proposing.
   **Tried 1 Oct (do not repeat blind):** joint logistic REM-vs-light weights, both PSG sets: hrVar 0.35/0.34 (recipe
   0.6), move −0.28/−0.23 (−0.6), clock 2.24/2.19 (1.0), hr 0.87 vs 0.26 (cohorts disagree). Run through the recipe
   (local sections 9/10 on `noop-dreamt`, uncommitted): clock ×1.5–2 explodes REM (45–62 % of sleep); hrVar 0.35 fixes
   sleep-accel's REM share (27.6 → 23.7 vs 24.2) at neutral κ (16/14) but nothing on DREAMT; move −0.25 helps DREAMT
   (51/38), hurts sleep-accel (12/17). Per-epoch logistic weights do not transfer to the HMM. No REM change.
D. **A night's start moved 20 h later** (29–30 Sep log): a pass late in the evening re-detected the previous night
   67 min earlier (#1284 "heal", total sleep +29 min); the only new data was that evening's rows. Which start is right
   is ambiguous (the added hour looks like restless time in bed); that later data can move an earlier night's onset is
   the question. Reproduce on the 30 Sep backup (detection with the stream cut before vs after that evening) before
   anything; check upstream's own sleep-detection commits since 0c982899 (4a827f90, 7f1e42f7, b9e1a3ce).

## Next candidates

- **Full view, wrong or doubled claims found 6 Nov (upstream, both platforms where the code exists):** (1) the
  readiness `.insufficient` summary says "Still learning your baseline" whenever today's row is missing, i.e.
  every morning before the night syncs, for anyone with history; (2) the carried-score caption says "Last
  night" for a score up to two days old; (3) Health's "Recovery contributors" repeat the Charge drivers with a
  different (simple-average) baseline and a "14 days" footnote that contradicts the 4-night seed. Simple mode
  already avoids all three. Tracked as F1–F3 in [Simple mode → Design v5](features/simple-mode.md).
- **One-decimal figures formatted through Foundation's locale formatter** can differ from Android at a tie and
  print "-+0.0" (finding 16). Skin temperature fixed; audit the others with a twin oracle before claiming.

**REA feasibility and voluntary community help (latest scope, 10 Oct).**
[Assessment and published questions](audits/rea-whoop-2026-10-09/README.md) cover syncing, sleep/workouts,
calculations, screens and battery use. Await community advice/prior work; no original app inspected or benefit
from REA demonstrated. Earlier acquisition/setup notes are reference only. Read the latest private continuation
boundary linked from State before proposing execution; outreach does not authorize an implementation.

1. **A score reviewed against the literature, one per session** — recovery, strain, HRV (RMSSD windowing, artefact
   rejection), resting HR, respiration, SpO2. Read `StrandAnalytics` for it, its tests and open issues, compare with
   published methods, propose only what evidence supports (`RULES.md` 2); test against truth where a dataset exists.
2. **How often NOOP syncs in the background on a normal day** — triggers per hour (strap events, periodic, foreground,
   connect) from the owner's logs; each is a radio exchange on both devices. Then decide whether any trigger is redundant.
3. **The Live HR banner's steady re-push** every 15 s exists only to beat a 30-s stale date; with WRIST_OFF handled live
   (#2437), a 60-s stale date would halve it (`features/live-hr-banner.md` §6). Decide from the owner's logs.
4. **The night sky's render cost.** Light appearance: fixed in #2619 (its stars lift a pixel ≤ 1.34 levels; 1.9–2.2 +
   22.1 → 0.00 + 0.02 CPU-s/min). Dark appearance, by design (visible twinkle), 1 Oct 03:41: NOOP 1.97 + render 21.82
   CPU-s/min on Today. Lever: the twinkle at 10 fps instead of 20 (pow(sin,6) flares last ~0.5 s), ~half the cost —
   a visible-quality trade, Utku's call. Sweep 1 Oct (light, night): Trends/Sleep/Coach/More 0.00 + 0.01–0.02.
5. **A second dead-code cleanup** (#2417 removed 707 lines and was welcomed). Unreferenced on 24 Sep (`141cbd93`, whole-
   word grep, Swift app + packages / Android main), re-check each on today's `main` and Android (`RULES.md` 9):
   `Collector.bufferedCount`, `ImuSessionFileStore.prepareForRead`, `BLEManager.uploadIntervalSeconds`,
   `NavRouter.openTrends`/`openLiveSession`,
   `BiofeedbackPrefs.clearLockedPace`/`useResonancePace`, `SleepView.napMaxHours`, `BatteryGuidedCapture.currentStatus`,
   `CoachBriefScheduler.widgetBriefText`/`widgetBriefDate`, `AICoach.aiCoachPrivacyNote`, `Profile.avatarImage`,
   `Repository.hasAnyHistory`,
   `BehaviorStore.didRecalibrateCharge`, `JournalCatalog.setSortIndex`, `SkinTempBackfillWalker.totalAttempted`,
   `HealthKitBridge.foregroundCatchUp`. Live elsewhere (not dead): `uploadTimer`, `captureRawAccel`,
   `clearEcgRawDataGate`, `clearKey`, `availableKeys`, `recalibrateChargeBaseline`. On Android only
   (`cycleAwarenessHidden`, `numericJournalSeries`): likely iOS features without an entry point — verify the intended
   feature surface and preserve its behaviour before deciding whether to remove them.
   `periphery` (Homebrew) scans for unused Swift declarations.
5b. **Next cleanup round:** Android's animated `LiquidSky` composable has no call site (only `LiquidSkyStatic` is
   used); `NavRouter.openTrends` / `openLiveSession` and `BehaviorStore.didRecalibrateCharge` were KEPT on purpose
   (named hooks) — re-check only if their surfaces are dropped. The midnight cold re-score (`configDropped
   (sleepConsistency)`) is correct invalidation; cheaper only by splitting `analyzeDay` into a config-free part
   (streams, staging, HRV) and a cheap config-dependent score — a two-platform refactor, ~2 % of daily CPU for him,
   more for 21-night users (the pass risks iOS's background deadline, #1538).
6. **The macOS unit tests start the whole app, Bluetooth included** (28 Sep: `StrandTests` runs hosted in "NOOP
   Staging", which creates a `CBCentralManager` and opens a window on the developer's Mac; no connect seen). Candidate
   upstream PR: skip BLE start and windows when hosting unit tests. Check how upstream wants it first; build both apps.
7. **Android's live-HR smoothing counts emissions, not time** (`AppViewModel.ingestHr`, window 5; iOS takes a 10-s
   median). Display only; a parity question for the maintainers before a change.
8. **The largest files** (`BLEManager.swift` 7.4k lines, `TodayView.swift` 6.0k, `IntelligenceEngine.swift` 3.5k,
   `Repository.swift` 3.5k, `WhoopBleClient.kt` 8.7k): split only where it removes real duplication or bug risk.

9. **Apple deletion markers are missing from `.noopbak` (confirmed 7 Oct).** Production export/restore on
   `8e94d559` with a real migrated synthetic store: fresh defaults restore raw/profile/journal data but lose the
   suppression markers; same-device restores retain local markers, and unrelated destination markers also survive.
   Marker-only backups omit settings entirely. #2660's hidden-list choices are absent too; its backup code is identical.
   28 assertions passed; the exact finding is loss of the detector guard, which can permit a deleted night to return.
   Android keeps `dismissedSleep`/`managementVisible` in its database; source audit and a synthetic DB/container
   fixture confirm those travel together (Android runtime restore not run). Both platforms reject the other's full
   database, despite their common ZIP/settings contract. Preferred discussion direction: an optional versioned
   deletion-state archive entry, preserving Apple global versus Android device scope, atomically restoring both
   suppression and visibility, and keeping the profile whitelist unchanged. A database migration is the alternative
   and must explicitly address old id-free Apple spans. **No implementation before the storage discussion.**
   [Issue #2720](https://github.com/ryanbr/noop/issues/2720) is published with Utku's approval; storage direction is
   pending. Exact posted body and runnable evidence: ignored `private/session-2026-10-07-backup/`. No personal export needed.

10. **Android's Polish and Portuguese deleted-sleep strings** use the computer sense of "sleep" ("uśpienie",
    "suspensão"; one pt line keeps "sleep" in English); iOS has the corrected ones since `ios-deleted-sleep`. A small
    Android strings PR. **Deferred at lowest priority by Utku, 8 Oct; do not spend tokens on it.**
11. **MetricKit payloads came empty on 2–3 Oct** (begin = end, "exits: none"), after full ones on 26 and 29 Sep.
    Check whether a reinstall/update resets MetricKit's window before relying on it for a before/after.

## Upstream reliability to watch (help only with evidence from the owner's logs)

- **#2387 / #1466** — syncs that take "ages" (iOS, WHOOP 4.0); the maintainers are on it (#2390 merged).
- **#2384** — Android live HR stops updating on a 5.0/MG. **#2270** — Android OutOfMemoryError in
  `LiquidRender.wavePolygon`. Android; no device here.

## Completed or rejected — do not repeat

These are historical findings; the release and active PRs live in State.

- **#2371, the WHOOP 5 500 ms R-R filler** — #2569 merged 28 Sep (HR < 100, checked on the owner's backup).
- **The Liquid Today animation** — #2444 merged 27 Sep (Today by day 6.7 + 22.6 → 0.00 + 0.11 CPU-s/min).
- **`AppModel.purgeImportTemp()` deleting `noop-*` in the shared temp folder** — our #2446, fixed upstream in #2453.
- **The automatic follow-up offload after each history sync** — dropped 24 Sep: two small commands and one or two
  replies in the same second, guarding against a strap that stops mid-history (#364/#451); not worth a BLE change.
- **Checked and clean (23 Sep):** forced unwraps / `try!` / `as!` (none unguarded), network use (update check off by
  default; AI and Oura opt-in), widgets / Watch / notification dedup, formatters in hot paths, stale reads in
  `@Published` sinks (#2416/#2418/#2437), timer leeway (keep-alive exact on purpose, #1052), guarded divisions.
