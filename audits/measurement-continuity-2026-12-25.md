# Which readings belong to this night, strap and day?

25 December 2026. Scope covers iPhone 445, universal Mac 201 and Android 560. These are software
checks using synthetic inputs. They establish what NOOP does with the readings it receives.
Accuracy on a wrist, reconnection, background delivery, actual vibrations and firmware compatibility
still require a strap. No private recording was used in the published tests.

## A corrected night should use the corrected heart readings

The [earlier replay](whoop5-2026-12-14/feedback.md#following-a-manual-edit-through-charge) reproduced
a mismatch. Changing the night could change its length while leaving old heart readings in the session,
Charge and later baseline inputs. A guess in a morning check-in remains a guess. Only an explicit change
to the recorded session bounds enters this path.

Both engines now bring timed corrections into daily analysis before scoring. A correction can shift the
wake date, so the old detection must be suppressed even on its former date. Preserve the detected storage
key, use the effective interval for samples and use the corrected wake date for day membership. Reuse the
existing staging, resting heart rate and variability calculations. Missing readings stay missing. Keep
manual naps and imported records separate. Matching heart-rate samples alone cannot prove that the beat
intervals or stages are unchanged. Re-read affected windows even when the ordinary cache would match.

When saving new heart readings and efficiency, check the original key, corrected start and end against
the stored row. A late analysis must leave a newer edit alone. Existing analysis limits still apply.
This change does not recreate raw samples or rewrite arbitrary older nights.

| Synthetic Swift replay | Before | After |
| --- | ---: | ---: |
| Disagreements over two writes each for no edit, onset, wake, both | 6 of 8 | 0 of 8 |
| Separate comparison with sparse data, late arrivals, a repeat and naps | 5 of 5 | 0 of 5 |
| Reference run with inputs already limited to the intended interval | 0 of 8 | 0 of 8 |

The repeat checks cover daily storage, the session and what enters the next baseline. An added application
test uses a different active strap, sparse beats and later beat data with unchanged heart-rate samples.
The paired Swift and Kotlin cases exercise the retained interval and a wake across midnight.
The storage-level check protects a new edit from an older writer. This fixes data selection.
It establishes no new clinical accuracy for Charge, sleep staging or the underlying sensor.

## Which sleep starts the step day?

[The first sweep](seven-projects-2026-12-25.md#the-same-seven-hours-can-be-treated-differently) found a
one-minute boundary at 20:00. An early seven-hour night ending after midnight could be excluded from
the step day. Both implementations now accept eligible groups reaching local midnight and use the existing
full sleep schedule match for a daytime group. The minimum stays at three hours. An explicit nap stays a nap.

Each row below repeats with identical results at UTC−07, UTC and UTC+05:45. Each offset covers a
seven-hour block starting at all 1,440 local minutes.

| Decisions per offset | Before | After |
| --- | ---: | ---: |
| Different from Sleep with a matching habitual midpoint | 540 | 0 |
| Different from Sleep with no established schedule | 540 | 360 |
| Sensitive to a 30-minute change in reported start with fixed wake | 120 | 60 |

The remaining 360 starts are wholly daytime with no learned schedule. A long nap is possible. The
diagnostic option `--require-agreement` deliberately still reports that difference. An ordinary
`--boundaries` run checks early nights, learned schedules, explicit labels and competing candidates.
A separate grid in both languages covers 25,920 combinations of duration, start, offset and history,
including the second below three hours. The decision digest is `a921393b38abc085` in both suites.

## New strap and older steps

Automatic calibration on iPhone is now local to each stored strap source. It can wait for complete
walks without borrowing a fit or a retry deadline from another identified source. Apply the right scale
to each part of a mixed day and round once at the end. Use the same source for workout details.
Phone totals never fill in a strap day. Manual mode remains available.

Only attribute an older automatic fit to a strap when the saved comparisons reproduce it, the active
setting agrees and exactly one candidate matches eight distinct complete windows. Ambiguous old settings
stay in place. If two devices share one stored source identifier, the application cannot infer physical
identity from that key. See [the step contract](../features/steps.md).

The coverage replay tried 5,406 individual omissions, 5,406 duplicate timestamps and 5,406 repairs.
Every incomplete or duplicated comparison was excluded, every repaired one restored. The ordinary step
counter still gave its original total in 5,396 of the omission cases. Matching a total alone would hide gaps.
The [historical preview](morning-evidence-2026-12-25.md#why-a-step-recalibration-cannot-safely-rewrite-every-old-day)
still corrects three older synthetic days when the old divisor is known. The same saved inputs can also
represent different past scales. There is no automatic mass rescale of old days.

## Live pulse and the high heart rate warning

Switching the Apple app's active source clears the warning interval and episode. An invalid pulse
cannot reactivate a paused warning. Short gaps on one strap still use the existing time and coverage
tests. The monitor tests check the source change. The [standalone replay](../tools/alert-replay/main.swift)
also checks all 90 reset positions in a 90-second synthetic window.

For each of 4,005 placements of one continuous gap, the last reading remained present. With a steady
120 bpm signal and a 110 bpm setting, 1,588 traces had sufficient coverage and 2,417 waited. A separate
trace ends with six seconds below the limit and four above. The full trace would stay quiet. Removing a
block of readings changed 140 decisions, including 12 with a single observation left in the recent window.
These numbers enumerate a particular input grid. They are **not** wearable error rates.

| Hypothetical minimum observed seconds in the last ten | Changed decisions still present | Steady high decisions deferred |
| --- | ---: | ---: |
| Current behaviour on this grid | 140 | 0 |
| 3 | 114 | 26 |
| 5 | 82 | 60 |
| 8 | 23 | 126 |

This experiment uses one sample per second. It tests a possible extra condition after the existing
long-window rule. Repeated readings in a single second should not be counted as independent seconds.
A stricter rule can also delay a warning during a sustained high interval. No limit, duration, coverage
or vibration rule was retuned. Check timing, dropouts, recent sample count and device changes on actual
recordings before deciding on a new rule. No one needs to try to provoke a warning.

## What external evidence supports

- [Apple’s September 2026 heart rate comparison](https://www.apple.com/health/pdf/Heart_Rate_Accuracy_Study_2026.pdf)
  includes WHOOP 5 and a Polar H10 reference. It distinguishes activities, checks reference coverage,
  aligns timestamps and compares both individual samples and session averages. This vendor study is
  useful for test design. It does not evaluate NOOP or establish an alert cutoff.
- [Nocturnal heart rate and variability validation](https://pmc.ncbi.nlm.nih.gov/articles/PMC12367097/)
  used 13 healthy adults across 536 nights in total, including the earlier WHOOP 4.0. Time selection
  matters when comparing nightly averages. An earlier device's agreement with ECG cannot validate a
  WHOOP 5.0 running a different analysis.
- [INTERLIVE step-count recommendations](https://pmc.ncbi.nlm.nih.gov/articles/PMC8273687/)
  distinguish reference quality from synchronization and distinguish laboratory from daily-life walking.
  A carried phone can supply a comparison. It cannot certify true steps for every walk.
- [FDA pulse oximetry guidance](https://www.fda.gov/medical-devices/products-and-medical-procedures/pulse-oximeters)
  describes limitations including circulation and skin pigmentation. These tests give no grounds to
  alter oxygen thresholds or derive a correction factor. In the 28-night synthetic night lab the beat
  cleaning check matched the app on 2,000 windows and the breathing estimator matched on 230 calls.
  Matching the implementation checks the lab harness only.

## Delivery and repeatability

The optional update check uses [this project's testing release](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest).
It verifies the release header, a usable platform asset and the appropriate build counter.
Existing installations before this release need the direct page. The setting remains optional.

The signed-in Actions page required acknowledgement of disabled fork workflows even though the API
said enabled. The [initial Android check](https://github.com/UtkuDenizAltiok/noop/actions/runs/51825248435)
then ran. The updated scoring method exceeded the project's instrumentation budget. Extracting the
edited-session writes and the per-source stored-sleep reconciliation brought it to 54,848 bytes against
the unchanged 55,700 limit. [Android CI](https://github.com/UtkuDenizAltiok/noop/actions/runs/51829099283)
reported 6,798 JVM tests, six skipped and no failures or errors. Android testing and assembly run on
GitHub with no emulator.

The shared build uses [GitHub workflow artifacts](https://docs.github.com/en/actions/tutorials/store-and-share-data)
to stage both Apple packages and both APKs before replacing any downloads. The validator checks the set
including the spreadsheet, generates the build line and records SHA-256 values. The workflow compares
server digests. Publication updates files individually and can still be interrupted during an upload.
Follow the [public verification procedure](../WORKFLOW.md#4-public-builds-for-android-macos-and-iphone).

Run these synthetic checks from the app checkout.

```sh
bash dist/tools/night-lab/run.sh --demo --count 28
bash dist/tools/sleep-edit/run.sh --require-consistent
bash dist/tools/sleep-edit/run.sh --clipped-inputs
bash dist/tools/sleep-edit/run.sh --scenarios --require-consistent
bash dist/tools/step-window/run.sh --coverage
bash dist/tools/step-window/run.sh --boundaries
bash dist/tools/step-window/run.sh --preview --require-consistent
bash dist/tools/alert-replay/run.sh
```

## Screen checks and limits

The local verification completed 5,704 package and Mac tests, including three skips, plus 127 governance
tests. The 162 core Python checks include six synthetic release cases. The public IPA check now rejects
a missing German translation. The earlier helper printed a warning and returned success for a deliberately
absent key. The corrected helper rejected that key and accepted an existing translated one.

Reviewed the welcome guide, Today, Sleep and Trends on a light iPhone 17e and a dark iPhone SE
(third generation). The evening run displayed Today with check-ins enabled. A morning time zone confined
to the second app process showed the morning sheet, its deferral option and the uncertainty choices.
On the small screen, the main recommendation and Effort range are visible before scrolling. The rest of
the supporting text can fall behind the bottom navigation until the user scrolls. Both devices used
synthetic data and were removed. These checks do not exercise physical Bluetooth or real push delivery.
