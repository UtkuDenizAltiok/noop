# The developer loop: check-ins and the developer file

Utku's request (26 Nov 2026, chat 8), in two parts. First: "You may even create an additional export feature so
that you can get feedback from my whoop 5.0 - noop ... so it will be a improving loop". Then, refining it:
"this help improve noop should be for you (or any ai agent or a developer that develops this project) not for
the user ... you can use any type of data you want or even create a new thing or data to export if you think it
will benefit your developing and improving process ... Make the best noop app that also can be self improving
in this loop". He is not a coder; he answers a few questions and carries one file.

## The loop

1. **The phone collects.** Everything NOOP records (the database), what the strap and the app did (the strap
   log), and the one thing no sensor gives: the wearer's own account (the morning check-in).
2. **The wearer shares one file.** At the agreed review, let the strap finish syncing. A morning after
   the check-in is ideal, but the file can be made later. In Simple mode open **More** and under **Help**
   tap **Feedback and developer export** from build 441 onward (**Report a problem** in 440). That opens Test Centre. In the full view choose **More → Test Centre**.
   Under **Developer export**, tap **Make the developer file** and AirDrop the ZIP to the Mac. It can
   stay in Downloads. The agent handles the private inbox. No additional vendor export is needed.
3. **The architect analyses.** `python3.12 -I dist/tools/lab.py <file>` unpacks it into `dist/private/lab/`
   (ignored, never committed or uploaded) and prints the aggregates: check-ins against the scores, sleep-time
   feedback, what the Simple screens concluded, the Stress band shares, coverage.
4. **The architect improves and checks on his own history.** A candidate algorithm is evaluated offline on the
   backup's data with independent references, synthetic controls and optional check-ins as context (Rules 2 and 3: evidence first, both
   platforms, landed as instrumentation or behind a switch while the evidence is thin).
5. **A new build ships; the next file shows whether it helped.** Only aggregates enter the handbook, in the
   record below.

The phone side never sends anything by itself: the file leaves only through the share sheet, to his own Mac.
That keeps NOOP inside its offline rule (`AGENTS.md`: no server, no telemetry).

## What the developer file holds (`noop-lab-yyMMdd-HHmm.zip`)

| Entry | What | Why the developer needs it |
|---|---|---|
| `README.md` | What each entry is, the check-in questions, how to read it | A new agent can start from the file alone |
| `lab.json` (schema 1) | App and device facts, the settings the algorithms read (age, sex, height, weight, HRmax), the strap model, check-in counts, **retrospective Stress** using the baseline at export, optional nap feedback from 441, **what Simple Trends says** for every range and chart, **the week**: the engine's sentences and balance beside Simple mode's lines, chips and adherence, the Workouts "Last 7 days" figures | What the app concluded at export time, which the backup alone cannot say without running the app |
| `noop-backup.noopbak` | The verified backup: `noop-backup.sqlite` (raw streams, day rows, sleep sessions with corrections beside detected times, workouts, journal) and `settings.json` | Replay: every algorithm can be re-run offline on the real data |
| `report.txt`, `meta.json`, raw capture, last crash | The Test Centre bundle, scrubbed of identifiers, capped at 20 MB | What the strap and the app did: syncs, drops, clock drift, decoding |

## What a report can establish

The Test Centre switch defaults to off. Automatic check-ins run in the foreground from 04:00 or 90 minutes before the usual wake time, whichever is later, until 14:00. “Not now” snoozes for an hour. “Skip today” suppresses the prompt for that day. A manual check-in is possible through Test Centre.

- **Build 441.** Rested, slept well and relaxed accept 1–5 or “Not sure”. An uncertain answer counts as completed and has no numeric value. Do not assign a midpoint or zero. The timing question is optional. It asks for agreement within about half an hour when a qualifying night is available. If wrong, the wearer can estimate going to bed and getting up in quarter hours or leave either unknown. These are diary estimates. They do not edit the measured sleep. For Simple mode only, a same-day rested answer of 1 or 2 can soften otherwise upbeat guidance. It cannot change a score.
- **Build 446.** Keep the night that was offered. At save time compare the stored source and dashboard revision with the ones at presentation. If either changed, keep the answers and approximate times, mark the record as updating and omit the score snapshot. A missing score in this case cannot be read as a zero. The [sync review](../audits/sync-and-battery-2026-12-25.md) explains why.
- **Storage.** The keys stay compatible with earlier backups. One journal write includes the answers and a versioned JSON note on the rested row (`NOOP check-in v1 `). It holds the time of save, manual and updating flags, optional same-day scores, displayed boundaries, timing judgment and optional local clock estimates in minutes. This is a save-time observation. It cannot prove which score was seen. Separate manual, updating and missing readings. Compare with export-time values to measure revisions. When more than one session qualifies on one date the night lab assigns one rating to the longest, breaking ties by earliest end.
- **Nap feedback.** At most one distinct candidate per local day. Ask about a rounded midpoint. Only Yes adds the detected interval. Keep the candidate, answer and answer time for the last 300 responses in local preferences and the voluntary developer file under `napFeedback`. Older files have no such field. Unknowns, skipped questions and explicit negatives are different.

**Research context**

- Self-reported well-being tracks acute and chronic training load more sensitively and consistently than
    common objective measures (Saw, Main and Gastin, Br J Sports Med 2016;50:281-291, systematic review of 56
    studies; read at abstract level). The short morning form scores a few items 1 to 5 (McLean et al., Int J
    Sports Physiol Perform 2010;5:367-383). Three items, one per morning number: rested ↔ Charge, slept well ↔
    Rest, relaxed ↔ Stress.
- Rank agreement over weeks can describe how the score follows a single wearer’s experience. It cannot establish physiological accuracy.
- **Sleep times**: NOOP already lets the wearer correct a night on the Sleep tab and keeps the detected onset
  beside the corrected one (`CachedSleepSession.startTs` immutable, `startTsAdjusted`, `userEdited`, #318).
  Timing feedback flags nights for review. Only the separate Sleep tab editor writes corrections in build 441. The wearer’s estimate cannot establish the exact minute.
  Limit: a corrected **wake** time replaces the detected one, so wake errors show only as "Wrong" answers
  (preserving the detected wake would need a migration and its Room twin; a candidate for later).

## What the architect does with a file (the checklist)

1. When the owner confirms the AirDrop, locate the new `noop-lab-*.zip` in Downloads or the private inbox.
   Exclude simulator demos. Copy it if needed into `dist/private/inbox/`
   (`~/Developer/noop/noop-private-utku/inbox/`), run `lab.py` and read the whole output.
2. Data health: rows per table, days covered, raw streams present (`hrSample`, `rrInterval`, `spo2Sample`,
   `respSample`, `skinTempSample`, `rawBatch`), the strap log's drops and syncs. Anything missing on a WHOOP 5.0
   is a bug candidate (upstream says 5.0's deeper metrics "are still being figured out").
3. Compare the saved settings with the live profile and the most recent calibration. Investigate discrepancies before changing any formula. Compare eligible same-day check-ins against Charge, Rest and Stress (Spearman, n); "Wrong" sleep mornings and corrected onsets.
4. Findings: S12 (Stress band shares), S14 (how often Trends says up or down on real months), F23 (engine
   balance against Simple adherence), anything new.
   Then run the [night lab](../tools/night-lab/README.md) on the file's database: shipped HRV, resting heart
   rate and breathing beside the candidate methods, against a chest-strap night when one is in the file.
5. Write aggregates only into the record below and the relevant feature page; fix first what his file shows.

## Interpreting step calibration, 25 Dec

The windows in `lab.json` come from the last completed attempt and can be newer than the last successful
fit. They are capped at 300 and carry no strap ID. The private report checks non-overlap, eligibility,
the nearest-rank median, spread, phone count, window count and time bounds against the saved result.
A match does not establish which setting was applied when a day was scored. A disagreement can be a
manual override, later failed comparison or different device. Inspect these before changing any estimate.
See the [synthetic step experiment](../audits/morning-evidence-2026-12-25.md#why-a-step-recalibration-cannot-safely-rewrite-every-old-day).
No new fields, uploads or check-in questions are needed.

## Ideas for later (each its own change)

- Workout effort rating after each session (session RPE x duration, Foster et al. 2001) against Effort.
- Preserve the detected wake time when the wearer corrects it (migration + Room twin).
- A raw-capture night on the WHOOP 5.0 (Test Centre raw data collector, already in the app) for PPG-based HRV
  and respiration work; ask Utku only with a defined question, it costs strap battery.
- The Test Centre's check-in switch also shows on the Mac app, which has no presenter for it (iOS only today).
- Per-night stream coverage is in `lab.py` (written against the simulator's empty tables, `hrSample`,
  `rrInterval`, `spo2Sample`, `respSample`, `skinTempSample`): check it on the first real file.

## Record (aggregates only)

- 14 Dec 2026. Completed the planned review privately. The previous file cannot reconstruct save-time scores. Build 441 records them where available. See the [independent tests](../audits/whoop5-2026-12-14/feedback.md). No new review date is scheduled.

- 27 Nov 2026 (chat 10): the check-in rebuilt as above; `lab.json` gained `stepCalibration` (the divisor in use,
  the last iPhone calibration and its paired 15-minute windows, `StepCalibration`). **No file is coming for now:**
  Utku declined (he wore the strap irregularly and will start fresh with the final build); do not ask for one
  until he offers it ([Rules](../RULES.md#settled-decisions), 27 Nov). The loop resumes after the fresh start.

- 26 Nov 2026: built (F1, `feat/developer-loop` `fc708070`, then `f1f90978`: the check-in is offered only while
  the app is active, because iOS wakes NOOP in the background for syncs and an offer then would use up the
  morning unseen). Checked in the simulator: the sheet before the scores, all four answers stored, the sleep
  question reading last night from the store (the in-memory list was empty at launch), the file made and read
  back by `lab.py`. No real file yet.
