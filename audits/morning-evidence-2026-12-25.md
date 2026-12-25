# What a morning score can tell us

25 December 2026 · NOOP 13 · iPhone 442 and Mac 199

A wearer waiting for a replacement strap should be able to tell which night a result describes, whether the
phone has the whole night, and what can be done today. Those questions led to two separate experiments.
Neither changes the sleep detector, stored records, training thresholds or Bluetooth commands.

## Can stage totals recover the order of the night?

No. Before this build, `Night.intervals` drew a specific sequence even when an import contained only
durations. It split light sleep into 40%, 30% and 30%, inserted deep sleep first and REM later, and put all
wake time at the end. That gave a chart with a time axis, although many sequences fit the same totals.

The replay tested that exact display rule against **253 nights from 47 people** in
[BIDSleep 1.0.1](https://physionet.org/content/bidsleep-dataset/1.0.1/). The input was the expert-labelled
sequence alone. Collapse N1 and N2 to light and remove the 2,363 unknown epochs from both sides. Give the
old illustration the *correct* durations of the four remaining stages. Compare its stage at the centre of
each retained 30-second epoch with the recorded label, using half-open intervals. Keep fractional splits
exact. Each participant contributes one median to the second summary so frequent contributors have no
extra weight there.

| Comparison | Result |
| --- | ---: |
| Epochs assigned to a different stage | 138,901 of 215,914 (64.33%) |
| Median of the per-person median disagreement rates | 64.98% |
| Nights with a fully correct order | 0 of 253 |

This estimates error in a **retired illustration** under ideal totals. It says nothing about the percentage
of wrong sensor readings or the accuracy of NOOP’s stage detector. The reference is a home EEG headband
with single-expert review of automated labels. It has different limitations from lab polysomnography.
All label files matched the publisher's SHA-256 manifest. A second implementation using a ten-tick
grid per epoch agreed on every result.

The Sleep tab and the optional Today card now use the existing duration bar for aggregate data. A recording
gap no longer gets a fabricated awake segment. A timeline requires real ordered segments that cover the
displayed clock without gaps or overlaps. Even matching totals alone can hide a gap cancelled by an overlap.
The card withholds the whole-night efficiency claim if its minutes disagree with the session clock or its
timeline is inconsistent. A stored efficiency belongs to its own session. Other stored metrics and exported
values are unchanged. Stage predictions from a wrist remain estimates.

### Source and reproduction

This work uses data from Tzu-An Song, Yubo Zhang, Ziyuan Zhou and Joyita Dutta,
[A Multi-Night Instantaneous Heart Rate and Accelerometry Dataset with EEG Sleep Stage Labels, v1.0.1](https://doi.org/10.13026/rees-1092),
PhysioNet, 2026, available under the [Open Data Commons Attribution License 1.0](https://opendatacommons.org/licenses/by/1-0/).
See also [Song et al., IEEE Transactions on Biomedical Engineering](https://doi.org/10.1109/TBME.2025.3612158)
and [Goldberger et al., PhysioNet](https://doi.org/10.1161/01.CIR.101.23.e215).
Keep the publisher's manifest, README, licence and the 253 `BidslabNN/N/labels.mat` files outside Git in their
original hierarchy. No accelerometer or heart-rate files are needed for this specific test.

```sh
python3.12 -I dist/tools/label-order.py ../datasets/bidsleep-1.0.1-labels
```

## How much can a result change while history arrives?

A replay of 42 public recordings ran NOOP's shipped sleep detector through the existing
[context harness](../tools/sleep-context/main.swift). One study used Sleep-Accel and the second used
Aalborg. For each recording, withhold every heart and movement sample at or after a cutoff, then repeat
with all available data, including follow-up. Count the union of all detected sleep blocks at known label
midpoints. The cutoff is a fraction of the labelled span, independent of the model prediction.

| Dataset | Cutoff | Median absolute change in estimated sleep | Total changed by ≥30 min | Already received sleep/wake labels changed by ≥5 min |
| --- | ---: | ---: | ---: | ---: |
| Sleep-Accel | 50% | 231 min | 31/31 | 6/31 |
| Sleep-Accel | 75% | 117 min | 31/31 | 12/31 |
| Sleep-Accel | 90% | 48 min | 25/31 | 10/31 |
| Sleep-Accel | 100% | 2 min | 1/31 | 12/31 |
| Aalborg | 50% | 223.5 min | 11/11 | 3/11 |
| Aalborg | 75% | 108.5 min | 11/11 | 4/11 |
| Aalborg | 90% | 45.5 min | 10/11 | 6/11 |
| Aalborg | 100% | 3 min | 0/11 | 5/11 |

All 42 had some estimated sleep on every pass. Adding the missing end obviously adds time. The final column
is more informative. It counts only sleep/wake flips **before the cutoff**, even if they cancel in the total.
At 90%, this affected at least five minutes in 16 of 42 nights. At 100%, the comparison is between stopping
at the lab boundary and including available follow-up. The five- and thirty-minute bands are reporting aids,
never model thresholds. Repeated cutoffs from one night are dependent.

The full-run mean absolute errors against the known labels were 21.2 minutes for Sleep-Accel and 39.9 minutes
for Aalborg, matching the prior union replay. See [the cohort preparation, licences, clock alignment and
exclusions](whoop5-2026-12-14/feedback.md). The harness aligns lights-out to 23:00, allows up to six hours
before and three hours after, and uses no beat-derived breathing input. Broadly different errors between
these cohorts argue against fitting a global offset. The experiment is a sensitivity check on data access.
It cannot measure the likelihood of an interrupted Bluetooth transfer, model a specific firmware, reproduce
the phone's complete night selection rules or validate a WHOOP 5.0 score.

```sh
python3.12 -I dist/tools/test_aalborg.py
out=$(mktemp -d)
python3.12 -I dist/tools/aalborg.py ../datasets/aauwss-1.1 "$out/aalborg"
bash dist/tools/night-lab/run.sh --demo --count 3
bash dist/tools/sleep-context/run.sh --prefix "$out/aalborg" ../datasets/motion-and-heart*/
```

Study credits are [Walch, Sleep-Accel on PhysioNet](https://physionet.org/content/sleep-accel/1.0.0/)
under ODC-By 1.0, and [Djanian et al., Aalborg 1.1](https://zenodo.org/records/16919071)
under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The local adapter transforms HR, acceleration
and manual labels to the harness format. Only aggregate comparisons are published.

## Why a live pulse and a complete night need different messages

The comparison used public documentation, selected implementation files and issue reports. The review
involved no execution of peer binaries, code reuse, strap testing or sensor benchmarking.

| Public source reviewed | What mattered for NOOP |
| --- | --- |
| [OpenStrap Edge](https://github.com/OpenStrap/edge/tree/f1bfd8dd88ab9babca7c787951ece4001fd91551) and [Analytics](https://github.com/OpenStrap/analytics/tree/1c00461205ff860c454cabd70f50d68a9a05aab5) | A radio connection does not tell us how much history we have. An absent observation needs a distinct state. |
| [Meridian](https://github.com/adityaaravind/meridian/tree/e33bb4667743a54f07a96351d51c8ff192bb5b4c) | The smaller Android presentation and sample data make the app testable without a strap. NOOP’s sample nights were checked against their own timestamps. |
| [OpenHoop](https://github.com/DarioDML/OpenHoop/tree/a05afd2102a0b6e9a7097f2692550a7b776fa69a) | The source and uncertainty of a reading belong beside it. One blanket label can misdate individual heart readings. |
| [MOVA](https://github.com/evoveotech/mova/tree/cbf64ed81ef185aef2e6ef1967233715da0648e8) | First connection, first transfer and enough nights for a personal baseline are different milestones. |
| [Aura](https://github.com/gdorgian/aura/tree/4424a73e7a97fb097b1fca25eda0554c53ca5a8e) | A short note first helps a wearer act. Keep the numbers reachable, and do the work on the phone. |
| [NOOP Forge](https://github.com/DX23876/noop_forge/tree/a43a820d9bff51f888d6c343b80945e7dee79751) | A separate fork of the original NOOP, with its own releases. Its maintainers distinguish community reports from their own hardware checks. |
| [Strap Lab](https://straplab.org/) | An independent browser tool that can change firmware. Reading the public page gives no proof of compatibility, safety or reversibility for a particular strap. |

[OpenStrap's report](https://github.com/OpenStrap/edge/issues/673) and a
[NOOP user's report](https://github.com/ryanbr/noop/issues/2890#issuecomment-6614654919) flag WHOOP 5.0/MG
50.43.1.0 and 50.43.2.0. Some users report live heart rate but no new saved history. That does not establish
a universal version cutoff or a reliable downgrade path. For a second-hand purchase, the strongest check is
to see **new time-stamped history from that unit**, after a disconnected interval, in the intended app.
A known working firmware can change. If a test is impossible, seek a return option. No firmware, pairing
protocol or radio command changed here. An empty sync does not diagnose a firmware lock.

## What the public source code adds

A separate read of the relevant source files turned up concrete checks beyond the landing pages.

- OpenStrap separates [motion volume from step counting](https://github.com/OpenStrap/analytics/blob/1c00461205ff860c454cabd70f50d68a9a05aab5/lib/src/onehz/motion/steps.dart).
  For NOOP's 5.0, use the classed counter and keep the original sampling assumptions explicit. A cheap
  conversion of one motion magnitude per second to individual footsteps is a poor fallback.
- [OpenHoop's wake analysis](https://github.com/DarioDML/OpenHoop/blob/a05afd2102a0b6e9a7097f2692550a7b776fa69a/apps/mobile/src/data/sleepDerived.ts)
  separates bouts at a missing epoch. This agrees with checking continuity before rendering a timeline.
- [Meridian defines another step window](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/analytics/PhysiologicalSteps.kt)
  tied to main sleep onsets. Moving a boundary can change totals even for identical sensors. Keep NOOP's
  calendar day intact and compare like intervals in any follow-up.
- [MOVA's draft](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/specs/009-per-strap-calibration-sync.md)
  distinguishes a physical strap's manual setting from a phone's learned setting. This is a proposal.
  NOOP already guards the active device during a calibration pass but keeps one profile scale. Test a
  change of device before trusting an old fit on a replacement. No cloud configuration is needed.
- Forge centralizes [how old a number is](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandDesign/Sources/StrandDesign/ScoreFreshness.swift)
  and [the morning suggestion](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandAnalytics/Sources/StrandAnalytics/MorningAdvice.swift).
  In the next end-to-end check, compare the sample date with the snapshot creation date across widgets and
  wrist displays. A recent refresh can still contain an old reading.
- The [Aura tree reviewed](https://github.com/gdorgian/aura/tree/4424a73e7a97fb097b1fca25eda0554c53ca5a8e)
  had documentation, screenshots and distribution metadata. It did not expose app source for a code comparison.

## Other evidence and its limits

- A [systematic review of 20 studies](https://pubmed.ncbi.nlm.nih.gov/43207355/) found substantial variation
  across sleep stages and devices. This supports cautious wording on one night's stages. Its pooled results
  cannot serve as accuracy numbers for NOOP.
- A [review of perceived sleep and device estimates](https://pubmed.ncbi.nlm.nih.gov/41946254/) found
  limited agreement. Both can tell us something. A rough morning recollection stays optional and separate
  from the measured interval. There is no new self-report training target or score adjustment.
- [Dial et al.](https://pubmed.ncbi.nlm.nih.gov/40834291/) compared overnight heart readings with ECG.
  Their WHOOP device was a 4.0. A different sensor, algorithm and time window limit transfer. No HRV,
  resting pulse, breathing or recovery coefficients were fitted here.
- [INTERLIVE's step validation protocol](https://pubmed.ncbi.nlm.nih.gov/33361276/) explains the need for
  reference counts, varied conditions and careful synchronization. [WHOOP's November description](https://www.whoop.com/us/en/thelocker/how-whoop-counts-steps/)
  includes walks with the arm constrained and an ankle reference. Those are useful cases to test. Its results
  do not measure NOOP's movement counter or justify changing its thresholds. A phone left on a table cannot
  serve as a walking reference.


## Why a step recalibration cannot safely rewrite every old day

[Run the synthetic test](../tools/step-window/main.swift) after building the night lab. It creates a new
in-memory database, with no path argument or saved profile. It takes the phone's calibration calculation,
the current workout scaling expression and the recent-window length from app source. It calls the production
daily analysis, movement counter and database methods directly. The harness controls which days enter each
pass, without starting the phone's scheduler or testing an actual walk.

The fixture uses 26 UTC days of varied walking and running counters crossing a 16-bit wrap. A non-walking
prefix must not increase steps. One workout accounts for all walking that day. Eight artificial paired
windows change the divisor from 1 to 1.25. Seven windows do not qualify. Only the newest 21 days are scored
again. One older day has lost all raw input and another has lost the end. Three older days have full records.

| Day | Saved daily steps after the recent pass | Workout with the current divisor | Isolated preview |
| --- | ---: | ---: | ---: |
| 1 | 1,200 | 960 | 960 |
| 4 | 1,260 | 1,008 | 1,008 |
| 5 | 1,280 | 1,024 | 1,024 |

The strict comparison fails on these three complete days. The experimental update of a single column only
touches older computed rows with raw inputs that reproduce the prior count at the known prior divisor.
It preserves the other daily fields, imported daily and workout rows, strain attribution, a sleep session
and the two uncertain days. Removing the prior-count check makes the control fail. The shortened input
would yield 558 steps where the complete stream at the new divisor yields 992.

**Even that safeguard can fail on real history.** A second control gives two pasts with 960 saved steps
and identical remaining motion samples. One day started with 1,200 ticks and a divisor of 1.25, then lost
240 ticks. The other had 960 ticks at 1.0 and lost nothing. At a new divisor of 1.5 the right answers are
800 and 640. A single global previous divisor cannot distinguish them. Preserve old rows until the original
source, window, per-day scale and coverage can be established. No production backfill or new step threshold
ships in this release.

```sh
bash dist/tools/night-lab/run.sh --demo --count 3
bash dist/tools/step-window/run.sh
bash dist/tools/step-window/run.sh --require-consistent           # expected failure, mixedScales
bash dist/tools/step-window/run.sh --preview --require-consistent # synthetic control only
```

### Check the evidence in a developer file

The latest attempted comparison of phone and strap windows can differ from the last successful calibration
in a developer export. The [report reader](../tools/lab.py) now checks whether the exported quarters could
produce that success. Missing or overlapping inputs, inconsistent timestamps, too few quarters, a ratio
outside the existing bounds and too much dispersion each need a different explanation. With 300 windows
and a prior result using more, the list may have been truncated. Even a consistent list does not identify
the strap or prove the profile setting was used to score a day.

Nine private-report tests passed using synthetic input. A separate [comparison](../tools/step-window/compare.py)
extracted the Swift calibration function from source. All 512 deterministic cases agreed with the report
(205 accepted, 307 declined). Changing the comparison to require ten quarters made it fail on the eight-quarter
case. These checks cover arithmetic and reporting, not pedometer accuracy.

```sh
python3.12 -I dist/tools/test_lab.py
python3.12 -I dist/tools/step-window/compare.py
```

## A sleep edit with sparse beats, a nap, or late data

The two-pass replay raised a second question. Would changing just the heart readings in the daily row
repair every screen? These tests use fixed stage intervals so that the effect of the window can be isolated.
The heart rate and beat intervals are artificial signals varied independently. No person or strap produced
these values.

The [additional probe](../tools/sleep-edit/scenarios.swift) supplies an eight-hour light-sleep block to
the shipped Swift daily analyzer and stores a correction removing one hour at each end. It calls the app's
actual substitution method and refreshes the session using the detected input. A second analysis uses the
same sensor streams with the six-hour block from the start. In all five trials, both paths give 360 minutes,
but the resting pulse remains 52 in the edited path and is 60 in the six-hour reference. The corrected
times, stable session key and a separate import with the same clock survive.

| Input | Daily HRV after substitution (ms) | Reanalyzed with corrected bounds (ms) | Corrected main block alone (ms) |
| --- | ---: | ---: | ---: |
| Beats confined to the removed first hour | 56.00 | Missing | Missing |
| Interior beats then arrive | 25.14 | 20.00 | 20.00 |
| Same input again | 25.14 | 20.00 | 20.00 |
| Also a separate 30-minute nap | 27.19 | 23.08 | 20.00 |
| Only the removed hour and nap have beats | 56.24 | 60.00 | Missing |

The 60 ms result in the last row comes entirely from the nap. This is the existing rule for missing
beats. The separate safeguard for a main night rejected for excessive beat counts must still work. Do
not assert that a daily number is a main-night measurement or forcibly copy a single session's HRV
into the daily field. This comparison checks the consequences of the current definition. It does not
validate the definition medically. The app scheduler, cache invalidation and Android runtime are outside
the harness.

In both the [Swift engine](https://github.com/UtkuDenizAltiok/noop/blob/3469915f8e7256ba721379b86dacebe7ee1b92b1/Strand/Data/IntelligenceEngine.swift#L1953)
and [Kotlin engine](https://github.com/UtkuDenizAltiok/noop/blob/3469915f8e7256ba721379b86dacebe7ee1b92b1/android/app/src/main/java/com/noop/analytics/IntelligenceEngine.kt#L1449),
the raw daily inputs enter the baseline histories before the edit substitution. The next repair must cover
the cached pass too. Resolve the effective bounds and owner before the history fold, check the session
and daily fields after a second write, preserve imported sources, and define what to show when the edited
interval has no usable heart inputs. The phone must not treat a rough check-in as an edit.

```sh
bash dist/tools/sleep-edit/run.sh --scenarios
bash dist/tools/sleep-edit/run.sh --scenarios --require-consistent  # expected failure until repaired
```

## Delivery and limits

- Apple dashboards now select readiness by the displayed day, keep an explicit zero and use a WHOOP step
  value or an estimate for that day. Apple imports remain separate. The sleep screen dates earlier scores,
  including in the spoken description. Simple mode on iPhone distinguishes a long absence from first use,
  stamps individual carried heart readings and avoids recommending a training range or extra bedtime
  catch-up from an unfinished transfer or stale history. Explicitly chosen reminders keep their settings.
- The history message uses existing connection and transfer state and waits through the calculation after
  a transfer. It is an indicator of known work. It cannot prove a night is complete after the app restarts
  or a strap disconnects. A persistent completeness check for every consumer of a score remains open.
- The debug seeder used to disagree with its own clock and efficiency on all 120 nights in the fixture.
  The new timeline has consecutive positive intervals with the intended end time and matching efficiency
  for all 120. Existing stores are left unchanged.
- Manual sleep editing remains a separate problem. The [two-pass replay](whoop5-2026-12-14/feedback.md#following-a-manual-edit-through-charge)
  still disagreed on six of eight comparisons. The diagnostic control with heart data clipped to the
  corrected interval disagreed on none. The editor warns that heart measurements and Charge may still
  reflect the original times. Changing a daily display alone cannot fix the stored session or later baselines.
- There is no new score, threshold, telemetry, mandatory check-in or automatic rewrite of stored readings.
  No physical strap, firmware change, actual iPhone permission dialog or Android runtime was used in this
  evaluation. The Apple presentation changes do not imply matching changes in the retained Android builds.

### Simulator review

A retained synthetic store on an iPhone 18 Pro simulator was 28 nights behind. In the light theme, Sleep
showed the old date with the Rest ring and made the verdict readable below the sync warning. In the dark
theme, Today showed the previous date and the next step, with blank current scores and dates on the
carried heart readings. This run caught two extra problems, old sleep debt suggesting another hour in bed
and old readings carrying present-tense tips. Both were corrected and checked again.

After final verification a disposable iPhone SE (third generation) simulator in dark mode showed the
welcome sheet, Today, Sleep and Trends. The first launch frame needed another capture. On the fresh store
the clock ran from 23:32 to 06:44, matching 7h 12m in bed. The 6h 47m asleep corresponds to the displayed
94%. Enabling the morning prompt at 16:28 left Today on screen. This run does not verify the morning
sheet. One copy improvement remains for a later pass. In the low-Charge example, the explanation repeats
the easier-day suggestion instead of naming a specific reason.

```sh
NOOP_DEMO_WAIT=15 bash dist/tools/demo-walk.sh iPhone-SE-3rd-generation dark
```

[Public testing release](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest) ·
[Apple code](https://github.com/UtkuDenizAltiok/noop/commit/dee705e90f619d308eb8b4b59d2f4fd0e582259d) ·
[Release source](https://github.com/UtkuDenizAltiok/noop/commit/3469915f8e7256ba721379b86dacebe7ee1b92b1)
