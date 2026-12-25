# Steps: how NOOP counts them, and the decided next work

Utku, 27–28 Nov 2026: step counting must be as precise as possible; he does not always carry the iPhone (it can
lie on a table while he walks with the strap). Analysed on 28 Nov (chat 11, read-only); he asked for the work to be
done in the session after his two weeks of wear, with verification. **This page is the plan; follow it in order.**

## How it works today (13.0.0)

- **The strap is the only source of daily steps.** A WHOOP 5.0/MG reports a motion counter; `StepsCounter.
  stepsInWindow` keeps its increments only while the strap's own activity class is walking or running (all
  increments for legacy unclassed data). Divide ticks by the scale for the source. The manual fallback
  is in the profile and defaults to 1.0. On iPhone with automatic calibration on, each strap can learn
  its own scale. The daily cache includes the selected scale. For a day with multiple sources, count
  each segment under its own strap, add its fractional steps and round once. Workout details use the
  workout source. Mac and Android keep the manual scale.
- **The iPhone calibrates the divisor, iOS only** (`Strand/Data/StepCalibration.swift`, `StepCalibrationViews.swift`,
  `StrandTests/StepCalibrationTests.swift`). It reads the phone's own motion chip through Core Motion
  (`WorkoutPedometer.steps` → `CMPedometer.queryPedometerData`), **not the Health app**: Health mixes sources (an
  Apple Watch, other apps) and could even hold numbers derived from NOOP, which would make the calibration chase
  itself. The motion chip keeps 7 days and answers any span, so minute resolution exists; NOOP deliberately uses
  15-minute windows because single minutes are dominated by edge effects (walk start/stop, the two devices'
  clocks, the strap's history arriving in chunks).
- **When NOOP learns a scale.** With iPhone calibration enabled, foreground runs for the same strap are at least
  20 hours apart. NOOP looks back seven days. Each 15-minute comparison needs ≥ 500 phone steps, ≥ 100 strap
  ticks and, from build 444, all 901 one-second strap timestamps including both endpoints. These
  are conditions for comparison. They cannot establish continuous wear or that the phone was carried
  for the whole interval. At least eight eligible windows are needed. The median ticks per step must
  be in 0.5–3 and the interquartile range at most half the median. Apply a change of ≥ 0.02.
  Evidence for using the phone as the reference: phone apps −6.7 to +6.2 %, wrist devices −22.7 to −1.5 % of
  observed treadmill steps (Case et al., JAMA 2015;313:625-626). The windows of the last run are kept for the
  developer file (`steps.phoneCalibration.windows`, read by `tools/lab.py`).

### Changing straps from iPhone 445

Store each automatic fit and its retry time locally, separate from the portable manual fallback.
A failed attempt keeps that source's prior fit. Turning automatic calibration off selects manual
scaling. The source keys stay out of exports and backups. For a legacy scale, require the stored pairs
to reproduce the fit, the current setting to match and exactly one source to reproduce the ticks in
eight complete windows. Without that evidence leave the old setting alone. Two physical straps that
use one stored identifier remain indistinguishable by this check.

## Edge cases checked (28 Nov, updated 25 Dec)

| Case | What happens | Verdict |
|---|---|---|
| Phone on a table, walking with the strap | phone < 500 steps → window skipped; the walk still counts from the strap | correct |
| Strap off, phone carried | strap < 100 ticks → skipped | correct |
| Phone carried for part of a window, then put down | A consistent bias can survive the spread check. | Still possible. A complete strap record cannot establish how long the phone was in a pocket. |
| Strap history has a missing edge or middle | Excluded from the iPhone comparison. Can qualify after a late fill on a subsequent pass. | Daily counts keep the existing strap rules. |
| Driving or cycling with the phone in a pocket | phones can count false steps, but the strap counts ticks only while it judges walking → usually < 100 → skipped | robust |
| Arm not swinging (pushing a cart or stroller, carrying bags, treadmill rails) | the wrist under-counts; such windows enter the median like any walk | the wrist's limit: the divisor fits the wearer's usual mix, not each walk |
| Walking vs running | one divisor for both | acceptable; check on real windows (item 4) |
| A new strap | The phone compares the active device only. The profile keeps one divisor and an automatic run needs enough paired walks. | A previous fit can remain after a switch. Check before attributing a change to gait. |
| No phone walking for a week | no run; the divisor stays | fails safe |

## Gaps found, and the decided order of work

1. **Motion & Fitness on iPhone** (14 Dec iPhone update, based on the November draft). The row explains
   when to tap Calibrate now, how to restore permission and when a step counter is unavailable. A failed
   comparison can mean missing history or inconsistent counts, so the row no longer claims too little walking.
   A manual request reads a short interval first. Opening the app during the prompt cannot start a second run.
   Automatic runs still require existing access. No Android change, as Android keeps manual calibration.
2. **Limit pairing to the active strap's sync progress** (same update). Read its last sample through now
   once. Only compare quarters ending by that timestamp. Use that same device for every pair, with no fallback
   to another counter. A missing sample history does not start the 20-hour wait. Build 444 also checks
   exact coverage inside each interval before admitting a pair. The [interrupted walk experiment](../audits/seven-projects-2026-12-25.md#a-walk-with-a-missing-middle)
   reproduced a biased result even for eight matching ratios. Full coverage is deliberately strict.
   A single missing second can defer learning and a source with a lower cadence may never qualify.
   The [follow-up](../audits/measurement-continuity-2026-12-25.md) keeps the walking thresholds.
   A main sleep lasting at least three hours that reaches local midnight can open a step cycle even
   with an early bedtime. Daytime sleep can qualify with a matching learned sleep schedule.
   Explicit naps stay excluded.
3. **Older days can keep the earlier factor** (14 Dec, code trace). A change of 0.02 in the divisor is an
   absolute change and can mean different percentages. The [26-day experiment](../audits/morning-evidence-2026-12-25.md#why-a-step-recalibration-cannot-safely-rewrite-every-old-day)
   reproduced the difference on 25 Dec. The isolated preview fixed three synthetic daily totals with a
   known original factor. Two possible histories with the same retained data required different corrections.
   **No backfill shipped.** Before any write, establish the original source, window, per-day scale and
   completeness. Test device changes, late fills, day boundaries and mixed manual and automatic factors
   in Swift and Kotlin. Preserve imports and incomplete rows. A current profile value cannot reconstruct
   the past by itself.
4. **Calibration review completed privately, 14 Dec.** Checked raw pairs and day cycles. Held out whole dates and compared the existing median with a trimmed ratio of sums on matched periods. No support for changing the estimator, raising the threshold or fitting running separately. There were no full-day phone totals or labels for walking style. Build 441 re-reads saved profile inputs on activation and before scoring. A successful prior calibration need not equal the active divisor. Preserve a manual setting. Check the live profile against saved preferences before using it as evidence for a completed pass.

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
