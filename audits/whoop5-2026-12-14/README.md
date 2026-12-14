# WHOOP 5.0 measurement review · 14 December 2026

**Priority decision.** A morning score should describe one complete night. Fix which data the app uses before
changing how it scores those data. The reference build is NOOP 13.0.0. The iPhone calibration update leaves
sleep, heart rate, HRV, breathing, Charge and Effort formulas unchanged.

## 1. Two sources of disagreement

**The developer reports used overlapping heartbeats.** A WHOOP 5 can record the same beats in both strap
history and live Bluetooth. The app already chooses one source. The old night lab read both together, so a
synthetic night with two copies of the signal reported 200% coverage. It then dropped missing HRV results
from the denominator in its replay check. The updated lab chooses history (channel 5) when eligible in the
session, otherwise standard Bluetooth (7), ignoring suspect rows and live duplicates. The test checks the
same result as history alone, including 100% coverage on the fixture. The quick report also separates devices.
A stored number that cannot be replayed is now a mismatch. See the [night lab](../../tools/night-lab/README.md).
The app selects its source over a wider scan window. A partially synced night can still differ.

**Sleep edits can leave old heart measurements attached to a corrected night.** Checked on the owner's nights
(private). In the app, `Repository.editSleepTimes` re-stages the corrected interval. `MetricsCache.applySleepEdit`
updates the start adjustment, end and stages, leaving HRV and resting HR unchanged. Both implementations of
`IntelligenceEngine.sleepEditedDaily` replace sleep duration, efficiency and stage totals. Neither replaces the
heart inputs there. A change to these readings could affect Charge. The size of that effect has not been measured.
The night lab now evaluates the corrected interval and reports edited and untouched sessions separately.

**Next repair and acceptance test.** Generate a night with distinct early and late heart rates and beat
variability. Move each boundary separately and together. The saved session, daily row, history used for the next
baseline, and displayed score inputs must agree with a fresh calculation over the corrected main night. Repeat
with a nap, an imported summary, an overnight date change, insufficient data and a sync that finishes after
the edit. Preserve the original session key and the wearer's correction. Test both platforms with the same
fixtures. Keep a provisional state through history transfer and the subsequent successful re-score.
A failed transfer must not silently promote partial data or leave the interface permanently busy.

## 2. Sleep against a laboratory reference

Replayed the shipped sleep detection on [Walch et al., PhysioNet sleep-accel v1.0.0](https://physionet.org/content/sleep-accel/1.0.0/)
(2019, Open Data Commons Attribution 1.0). The 31 subjects contributed 26,773 labelled 30-second intervals.
The wrist motion and heart rate came from Apple Watch. No beat intervals were available for the breathing input.
These results measure this algorithm on that cohort. They do not establish WHOOP 5.0 hardware accuracy.

| Measure | Result |
|---|---:|
| Falling asleep, mean absolute error | 8.6 min |
| Final awakening, mean absolute error | 12.3 min |
| Total sleep, average signed error | +18.5 min |
| Total sleep, mean absolute error | 21.2 min |
| Sleep intervals correctly identified | 98.4% |
| Wake intervals correctly identified | 41.8% |

The shipped wake correction reduced average absolute sleep error from 22.1 to 21.2 min. It helped 21 people
and hurt 6. Turning off the quiet-wrist heart-rate rule in the diagnostic reduced absolute error to 17.6 min
but lowered four-stage agreement (κ 0.439 to 0.422) and doubled the number of large underestimates from one
to two. Keep the current setting. Investigate sustained quiet wake and final awakening separately, compare
against held-out subjects and a second cohort, and report both missed sleep and missed wake. In the separate
staging-only baseline, REM occupied 26.44% of all labelled intervals versus 21.98% in the reference. Do not
subtract that difference from an individual's night.

## 3. Heart, breathing and coaching

- **Heart rate variability (HRV).** Charge gives HRV the largest base weight (0.55). Compare the same
  five-minute windows before evaluating new weights. Report usable minutes, rejected intervals, gaps and
  stability with missing data. Compare the current whole-session RMSSD to sleep-only windows and a calculation
  that never joins beats across a gap. [Bellenger et al.](https://pmc.ncbi.nlm.nih.gov/articles/PMC8160717/)
  found that interval filtering mattered for an older WHOOP model. A private replay establishes consistency
  only. Test accuracy against independent ECG where available in public research data.
- **Resting heart rate.** The current value is the lowest qualifying five-minute mean. Label it clearly and
  keep the overnight average separate. Changing definitions would also change the personal baseline.
- **Breathing.** With 28 synthetic nights and varying known rates, the shipped estimator produced five distinct
  values. Timing peaks between samples and excluding only intervals near gaps produced 25. Mean absolute error
  fell from 1.00 to 0.86 breaths/min, with a remaining bias of −0.86. Keep this in the lab. Compare the same
  sessions at several rates and report how often each method returns no value. A requested pace alone cannot
  confirm how a person actually breathed. A reference breathing signal is needed for an accuracy claim.
- **Training.** Keep morning energy and reported workout effort independent of the model being tested.
  Compare Charge to the same morning's check-in collected before showing scores. Compare Effort to perceived
  exertion and duration separately for strength, steady aerobic and interval sessions. Use earlier weeks for
  fitting and later weeks for evaluation. A single high score should never give medical clearance to train.
  [Saw et al.](https://pubmed.ncbi.nlm.nih.gov/26423706/) support monitoring athletes' self-reports.
- **Oxygen and temperature.** Keep unverified optical fields out of advice. A decoder matching a strap event
  confirms interpretation of the field only. Do not infer clinical accuracy from this or from a flat night.
- **Efficiency.** Compare CPU, storage writes and Bluetooth activity before and after each change. Replay the
  same input and require identical results before claiming a speed or battery improvement.

## 4. Independent breathing check

The [BIDMC benchmark](../../tools/night-lab/README.md#independent-breathing-reference) uses 53 eight-minute
hospital recordings with two sets of manual breath annotations from an independent impedance signal.
Mean absolute disagreement between annotators was 0.285 breaths/min. Each method returned an estimate on
every recording. The same recordings contribute to both rows. These are separate input tests, not 106 people.

| Beat source | Current mean absolute error | Finer timing | Gap handling | Both changes | Both minus current, paired 95% bootstrap interval |
|---|---:|---:|---:|---:|---:|
| ECG | 2.720 | 2.825 | 2.720 | 2.825 | +0.105 [−0.005, +0.227] |
| Optical pulse | 2.787 | 2.951 | 2.775 | 2.932 | +0.145 [−0.024, +0.300] |

All values are breaths/min. The shipped estimator averaged about two breaths/min low on each input.
Restricting the comparison to the 52 recordings with reference rates inside 8–25 did not change the
direction of the comparison. The intervals include zero. The apparent benefit in the simulation failed to
repeat here. Keep the candidate in the lab. Investigate weak breathing modulation and the difference
between median cycle length and whole-recording breath counts. Do not add a fixed offset. These clinical
signals, the peak detectors and the recording lengths differ from overnight WHOOP data.

## Repeat the checks

From the app folder with the public data in the sibling datasets folder:

```bash
for section in baseline onset waso; do
  swift run --package-path Tools/SleepPSG -c release sleeppsg --dataset ../datasets --section "$section"
done
bash dist/tools/night-lab/run.sh --demo --count 28
python3.12 -I dist/tools/night-lab/test_replay.py
```

The timing figures above come from section 9 and the sleep/wake figures from the SHIPPED row of section 10.
The staging-only baseline has different boundaries. Results from the synthetic night lab are engineering tests.
