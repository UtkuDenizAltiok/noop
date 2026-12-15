# What independent measurements can tell us

14 December 2026 · NOOP 13 · Public evidence and synthetic fixtures only

**Keep quiet wakefulness, split nights and manual edits at the top of the list.** A second laboratory dataset changes the picture. Improving the average on a single study can hurt on another. Leave the sleep, breathing and recovery formulas unchanged until the input problems are isolated. A rough diary entry can identify a night worth investigating. It cannot establish the exact sleep boundary.

## Two independent laboratory comparisons

I ran NOOP's shipped sleep detector on wrist heart rate and motion from two studies with simultaneous polysomnography (PSG). PSG provides sleep and wake labels from a sleep study. These are engineering checks on different devices. Neither cohort measured NOOP on a WHOOP 5.0. The earlier cohort has already informed NOOP's design. Treat Aalborg as a replication cohort, and reserve another untouched cohort for any future tuning.

| Shipped detector, one main block | [Sleep-Accel 1.0.0](https://physionet.org/content/sleep-accel/1.0.0/) | [Aalborg 1.1](https://zenodo.org/records/16919071) |
|---|---:|---:|
| Wrist device | Apple Watch | Empatica E4 |
| People retained | 31 | 11 of 13 |
| Labelled half-minutes | 26,773 | 9,634 |
| Mean absolute error in total sleep | 21.2 min | 53.7 min |
| Average signed difference | +18.5 min | −7.2 min |
| Sleep correctly identified, mean across nights | 98.4% | 90.0% |
| Wake correctly identified, mean across nights | 41.8% | 39.7% |
| Mean sleep/wake agreement beyond chance, κ | 0.439 | 0.326 |
| Four-class staging κ, pooled, separate staging test | 0.371 | 0.227 |
| REM share error in staging test | +4.46 percentage points | −4.82 percentage points |

Findings from the two replays

- Removing the quiet-wrist heart-rate constraint reduced absolute duration error on Sleep-Accel to 17.6 minutes but raised it to 54.1 at Aalborg. Agreement fell to 0.422 and 0.310. A global REM correction also goes the wrong way for one cohort.
- I ran a second check using the exact midpoint of each labelled epoch. Three of the 11 Aalborg recordings split into multiple detected sessions, compared with zero of 31 in Sleep-Accel. Counting all intersecting blocks reduced Aalborg's duration error from 53.6 to 39.9 minutes, yet only 34.8% of wake was found and sleep was overestimated by 27.4 minutes on average. Sleep-Accel stayed at 21.2 minutes. This diagnoses the single-block benchmark. The phone has its own rules for joining blocks and separating naps.
- The second check used up to six hours of leading and three hours of trailing context from the harness. Trimming to ten minutes on each side lowered the main block's final wake error from 61.7 to 4.8 minutes at Aalborg but raised it from 12.3 to 15.8 on Sleep-Accel. The exact lab boundaries are unavailable in daily use. A trimmed test leaks timing information. Wear and activity outside scoring also differ. Do not copy this trimming rule to the phone.
- The midpoint check and the original harness use different epoch alignment. Keep them separate. Subject counts are small, particularly for split recordings. Epochs within a night are dependent. Report people, missed nights, signed errors and wake performance alongside pooled scores.

### Reproduce

Walch et al., [Sleep-Accel](https://physionet.org/content/sleep-accel/1.0.0/), ODC Attribution 1.0. Djanian et al., [Aalborg University Wearable Sleep Study 1.1](https://zenodo.org/records/16919071), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), [study](https://doi.org/10.1088/1361-6579/ae5458). Use the two local study directories outside Git. Only the needed archive members were extracted for Aalborg, with member CRC checks. There was no whole-archive checksum verification. No pickle data were loaded.

The adapter converts manual labels and HR and ACC files to the harness's legacy text layout. Its banner always names the original study. Identify each run by its **input directory**. Exclude subjects 12 and 13 for PSG restarts. Apply the [authors' clock offsets](https://github.com/sdjanian/sf_sleep/blob/main/preprocessing/aauwss_sleep_dataset_alignment.py) to subjects 1–3 (+1 hour local) and 4–11 (+2 hours). Use one-second means of 32 samples per axis in g. Keep missing labels and gaps on their original clock. Wrist coverage spanned all 11 label intervals. Motion separation between wake and sleep was stronger at the specified alignment than with a one-hour shift either way. That is a coarse clock check only. No beat-derived breathing input was supplied.

```sh
python3.12 -I dist/tools/test_aalborg.py
out=$(mktemp -d)
python3.12 -I dist/tools/aalborg.py ../datasets/aauwss-1.1 "$out/aalborg"
for dataset in ../datasets/motion-and-heart*/ "$out/aalborg"; do
  swift run --package-path Tools/SleepPSG -c release sleeppsg --dataset "$dataset" --section all
done
bash dist/tools/night-lab/run.sh --demo --count 3
bash dist/tools/sleep-context/run.sh "$out/aalborg" ../datasets/motion-and-heart*/
bash dist/tools/sleep-edit/run.sh
```

### Other references and what each adds

- The next replication should cover home wear, different sleep patterns and two independent human scorers. [Wearanize+](https://doi.org/10.1093/sleepadvances/zpaf094) has a [synchronized research subset](https://github.com/Niloy333/Wearanize_plus) and [repository terms](https://doi.org/10.34973/j6jf-9e62). Check rights and synchronization before use. [DREAMT 2.2](https://physionet.org/content/dreamt/2.2.0/) adds clinical diversity and simultaneous PSG, ECG and wrist signals under controlled access. Neither dataset was run here.
- A [six-device PSG comparison](https://pubmed.ncbi.nlm.nih.gov/40303381/) and an [overnight ECG comparison](https://pubmed.ncbi.nlm.nih.gov/40834291/) include WHOOP 4.0. They help choose reference methods. The [Apple exercise heart-rate report](https://www.apple.com/health/pdf/Heart_Rate_Accuracy_Study_2026.pdf) includes WHOOP 5.0 and is manufacturer research. None validates this app's sleep stages, HRV aggregation, recovery or stress thresholds.
- [INTERLIVE's step validation protocol](https://bjsm.bmj.com/content/55/14/780) and a [free-living comparison against observed steps](https://pubmed.ncbi.nlm.nih.gov/42456002/) support testing multiple walking contexts. A phone comparison can detect disagreement. It cannot label pocket walking, establish complete daily carry or supply a gold standard. Hold out entire days when comparing calibration methods.
- I repeated the [BIDMC](https://physionet.org/content/bidmc/1.0.0/) benchmark on 53 hospital recordings. Against manually annotated breaths the mean absolute errors were 2.720 breaths/min from ECG timing and 2.787 from optical pulse timing. Combining peak interpolation and new gap handling gave 2.825 and 2.932 respectively. Both paired bootstrap intervals for the change included zero. This short hospital test does not establish accuracy on a whole night. See the [original protocol](README.md).

## Synthetic edit check

The in-memory probe exercises the real session edit writer and the shipped HRV and resting pulse functions. Eight hours span midnight. The first and last hours have different beat intervals and pulse rates from the middle. It checks the immutable key and effective times, originally leaving stage content empty to isolate persistence. The 15 Dec extension supplies controlled light-sleep stages.

| Saved interval | Stored HRV / recomputed ms | Stored resting pulse / recomputed bpm |
|---|---:|---:|
| Same interval | 27.5 / 27.5 | 50 / 50 |
| First hour removed | 27.5 / 22.86 | 50 / 60 |
| Last hour removed | 27.5 / 25.71 | 50 / 50 |
| Both removed | 27.5 / 20 | 50 / 75 |

The mismatch is reproducible in storage without any wearer estimate. The initial probe stopped at the edit writer. A full fix needs the [daily and baseline acceptance checks](README.md) on both platforms. Build 441 removes the implicit edit from the check-in. The explicit Sleep tab editor is unchanged.

## Following a manual edit through Charge

15 December 2026 · synthetic Swift test on `a1ef6f69c`

The updated [probe](../../tools/sleep-edit/main.swift) compiles the edit and recovery methods from the current iPhone source using [extract.py](../../tools/sleep-edit/extract.py). It uses the real store, session calculations, daily persistence, baseline resolver and Charge scorer. The same 15 prior synthetic days, eight-hour need and missing consistency apply in both arms. One stage fills each interval to isolate timing. Each pass persists a daily row, re-serves the detected session and reads back both. A separate baseline calculation includes the saved day to check its effect on future comparisons.

| Window | Minutes saved on both passes | Charge with current inputs | Charge with interval-specific inputs |
|---|---:|---:|---:|
| Unchanged | 480 | 88.0 | 88.0 |
| First hour removed | 420 | 86.4 | 42.7 |
| Last hour removed | 420 | 86.4 | 82.8 |
| Both removed | 360 | 84.7 | 4.7 |

The strict test catches six disagreements across eight passes. Every edited case changed the subsequent HRV baseline relative to the reference. The resting pulse baseline changed when the first hour was removed. Feeding recalculated values to both the session and daily writers restored agreement on every pass. This is a positive control for where the correction belongs. The deliberately extreme changes illustrate a failure mode. They cannot estimate an individual wearer's error.

```sh
bash dist/tools/sleep-edit/run.sh --require-consistent
# This second diagnostic deliberately supplies corrected inputs. Keep it separate from the acceptance test.
bash dist/tools/sleep-edit/run.sh --clipped-inputs
```

The probe exercises a controlled subset of the pipeline. It bypasses raw ingestion, main-night choice across multiple blocks, the production first-pass baseline assembly and actual Bluetooth sync. It does not test the Android implementation. Run the full acceptance matrix in [the review](README.md) before changing stored results.

For subsequent evaluation, follow [Menghini et al.](https://pubmed.ncbi.nlm.nih.gov/32882005/) for paired comparisons by night and epoch. Separate input consistency checks from validation against external sleep measurements. Include signed error, limits of agreement, failures to return an estimate and separate wake and sleep performance. Keep the participant as the unit when estimating uncertainty on repeated nights.
