# Steps: how NOOP counts them, and the decided next work

Utku, 27–28 Nov 2026: step counting must be as precise as possible; he does not always carry the iPhone (it can
lie on a table while he walks with the strap). Analysed on 28 Nov (chat 11, read-only); he asked for the work to be
done in the session after his two weeks of wear, with verification. **This page is the plan; follow it in order.**

## How it works today (13.0.0)

- **The strap is the only source of daily steps.** A WHOOP 5.0/MG reports a motion counter; `StepsCounter.
  stepsInWindow` keeps its increments only while the strap's own activity class is walking or running (all
  increments for legacy unclassed data). Steps = ticks ÷ `ProfileStore.stepTicksPerStep` (the "divisor"; default
  1.0). The divisor is in the engine's config signature (`IntelligenceEngine` "stepTicksPerStep"), so a change
  re-scores the analysis window; `WorkoutDetailView` divides a workout's ticks at display.
- **The iPhone calibrates the divisor, iOS only** (`Strand/Data/StepCalibration.swift`, `StepCalibrationViews.swift`,
  `StrandTests/StepCalibrationTests.swift`). It reads the phone's own motion chip through Core Motion
  (`WorkoutPedometer.steps` → `CMPedometer.queryPedometerData`), **not the Health app**: Health mixes sources (an
  Apple Watch, other apps) and could even hold numbers derived from NOOP, which would make the calibration chase
  itself. The motion chip keeps 7 days and answers any span, so minute resolution exists; NOOP deliberately uses
  15-minute windows because single minutes are dominated by edge effects (walk start/stop, the two devices'
  clocks, the strap's history arriving in chunks).
- **The rule:** once a day when NOOP comes to the front (at most every 20 h; switch "Calibrate steps with my iPhone",
  on by default), over the last 7 days, each 15-minute window counts only when the phone counted ≥ 500 steps (it was
  carried while walking, ~5 min at 100/min) **and** the strap counted ≥ 100 ticks in it (worn and walking). The
  divisor is the median of the windows' ticks-per-step if there are ≥ 8 windows (2 h), the median lies in 0.5–3, and
  the middle half agrees (IQR ≤ half the median); otherwise nothing changes. It is set when it moves by ≥ 0.02.
  Evidence for using the phone as the reference: phone apps −6.7 to +6.2 %, wrist devices −22.7 to −1.5 % of
  observed treadmill steps (Case et al., JAMA 2015;313:625-626). The windows of the last run are kept for the
  developer file (`steps.phoneCalibration.windows`, read by `tools/lab.py`).

## Edge cases checked (28 Nov)

| Case | What happens | Verdict |
|---|---|---|
| Phone on a table, walking with the strap | phone < 500 steps → window skipped; the walk still counts from the strap | correct |
| Strap off, phone carried | strap < 100 ticks → skipped | correct |
| Phone carried for part of a window, then put down | that window's ratio is too high; one of ≥ 8, the median does not move (3 such windows in 15 leave it unchanged); many → the spread check rejects the run, the old divisor stays | robust, fails safe |
| Strap history not yet synced for a recent window | `strapStepTicks` nil or low → skipped or an outlier | robust; item 2 below makes it exact |
| Driving or cycling with the phone in a pocket | phones can count false steps, but the strap counts ticks only while it judges walking → usually < 100 → skipped | robust |
| Arm not swinging (pushing a cart or stroller, carrying bags, treadmill rails) | the wrist under-counts; such windows enter the median like any walk | the wrist's limit: the divisor fits the wearer's usual mix, not each walk |
| Walking vs running | one divisor for both | acceptable; check on real windows (item 4) |
| A new strap | `importedReadIds` reads the active strap first; the divisor relearns within a week | correct |
| No phone walking for a week | no run; the divisor stays | fails safe |

## Gaps found, and the decided order of work

1. **Motion & Fitness on iPhone** (14 Dec iPhone update, based on the November draft). The row explains
   when to tap Calibrate now, how to restore permission and when a step counter is unavailable. A failed
   comparison can mean missing history or inconsistent counts, so the row no longer claims too little walking.
   A manual request reads a short interval first. Opening the app during the prompt cannot start a second run.
   Automatic runs still require existing access. No Android change, as Android keeps manual calibration.
2. **Limit pairing to the active strap's sync progress** (same update). Read its last sample through now
   once. Only compare quarters ending by that timestamp. Use that same device for every pair, with no fallback
   to another counter. A missing sample history does not start the 20-hour wait. This check covers a missing
   tail. It cannot prove there are no gaps inside the history. Test the latter before changing any thresholds.
3. **Older days can keep the earlier factor** (14 Dec, code trace). A change of 0.02 in the divisor is an
   absolute change, not always 2%. `StepCalibration.runIfDue` calls `IntelligenceEngine.analyzeRecent()`
   with a 21-day default. Only days in the pass reach `persistComputedScores`. A workout read uses the current
   factor. Reproduce the mismatch with at least 22 synthetic days, including one missing raw samples. Test
   an isolated update of computed steps with no changes to imported values, sleep, workouts, or other scores.
   Avoid reprocessing the whole physiological history for a step-only change.
4. **With the owner's developer file (after his two weeks):** read the stored windows (`steps.phoneCalibration.
   windows`) and `ticksPerStepInUse` with `tools/lab.py`: how many windows qualified, their ratios and spread, how
   many look like partial carries, walking vs running windows, and the strap's daily steps against the phone's on
   days he carried it. Decide only from that whether the 500-step threshold (≈ 5 min of walking in a window)
   should rise to ≈ 1,000 (fewer partial-carry windows, but fewer windows) or whether running needs its own divisor.
   Without such evidence the method stays as it is. Run the pocket-walk test below with it.

Not to do: read the Health app for calibration (mixed sources, possible feedback loop); use minute windows (edge
effects); let the phone ever supply daily steps (Utku, 27 Nov: the phone is not always carried; confirmed 5 Dec).

## The owner's cases (5 Dec) and the decision

Utku, 5 Dec 2026: sometimes he wears the strap without the phone, sometimes he carries the phone without the strap
(one is left behind and the two disconnect), sometimes he walks with his hands in his pockets in the cold, sometimes
he swings his arms; the count must be as precise, correct and logical as possible. **Daily steps stay strap-only**
(he chose it and the agent agrees; Rules → Settled decisions): long walks with only the phone are rare; adding the
phone's count would need a wear test for every window, could count a walk twice or lose its edges, and would build
one history out of two measuring methods with different errors (Case et al. 2015, above).

| Case | 13.0.0 | Work |
|---|---|---|
| Strap, no phone | counted from the strap | none |
| Phone, no strap | not counted (Apple Health keeps the phone's own count) | none, by decision |
| One left behind, the two disconnected | the strap keeps about 14 days and re-offloads; the phone's motion chip keeps 7 days | item 2 keeps unsynced windows out of the calibration |
| Strap on, hands in pockets | the wrist under-counts that walk | the pocket-walk test |
| Arm swing that varies | one divisor fits the usual mix | the pocket-walk test |

**The pocket-walk test (with item 4):** when two walking styles are common (arms swinging, hands in pockets), the
windows' ticks per step can form two clusters. The median then fits the larger cluster and biases the daily totals,
and the spread check (IQR ≤ half the median) may refuse every run, so the old divisor stays. On the days he carried
the phone, compare the strap's daily steps under (a) the median and (b) a trimmed ratio of sums (drop the outer
quarter of windows on each side, then total ticks ÷ total phone steps) against the phone's own count. Change the
rule only if (b) is closer (Engineering rule 2); otherwise it stays.

## Using the 14 Dec iPhone update

Install over the current app. In Settings, leave “Calibrate steps with my iPhone” on. If prompted by the
row, tap “Calibrate now” and grant Motion & Fitness access. If access was previously denied, the row points
to the iPhone privacy settings. The strap remains the daily source even when permission is denied.
