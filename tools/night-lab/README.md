# The night lab

A check-in is assigned once per local end date, to the longest qualifying session and then the earliest finish in a tie. Missing and uncertain answers do not enter correlations. For stored versus fresh measurements run the [synthetic edit probe](../../audits/whoop5-2026-12-14/feedback.md) after building this tool.

NOOP's shipped nightly **HRV**, **resting heart rate** and **breathing rate** beside candidate methods, all
computed from the same beats. A health number changes only with evidence ([Rules](../../RULES.md) 2 and 3). This
tool produces that evidence from the wearer's developer file, a chest-strap night or synthetic nights, before
anything ships. Built 30 Nov 2026 after Utku asked for NOOP's readings to be as precise and scientific as possible.

The shipped numbers come from the app's own functions (`@testable import StrandAnalytics`), not from a copy.
The two places where the lab must re-implement app code check themselves against the app on every run, and the
run prints the result:

- the beat cleaner, which the lab needs with its kept indices exposed;
- the breathing estimator, which carries one candidate change.

## Run it

```bash
# Synthetic nights with a known truth: a self-test, no personal data
bash dist/tools/night-lab/run.sh --demo --count 28
# Regression tests using the freshly built executable and temporary SQLite fixtures
python3.12 -I dist/tools/night-lab/test_replay.py

# The wearer's nights: unpack the developer file with lab.py first, then point the lab at its database
python3.12 -I dist/tools/lab.py dist/private/inbox/noop-lab-….zip
bash dist/tools/night-lab/run.sh dist/private/lab/<name>/backup/noop-backup.sqlite [--nights]

# ... plus a paced-breathing session the wearer did (start, minutes, breaths per minute)
bash dist/tools/night-lab/run.sh <noop-backup.sqlite> --paced "2026-12-03 22:10,15,12.5"
```

The database path comes first. `--paced` can be repeated.

- It builds in `~/Library/Caches/noop-handbook/night-lab` against `~/Developer/noop/app`; set `NOOP_APP` to use
  another checkout.
- It reads a self-contained database read-only. For a database copied with a write-ahead log, use SQLite
  `.backup` on a private working copy first. An immutable connection cannot see an outstanding WAL.
- `--nights` adds one line per night.

**Privacy.** A real run's output describes the owner's nights. It stays on the Mac. Only aggregates may go into
the handbook ([Workflow](../../WORKFLOW.md) → Privacy).

## What it reads

- **Nights** use the corrected start if present, with a minimum duration of three hours after correction.
  Computed sessions (`<device>-noop`) have priority. An edit can change the times and stages while leaving
  the saved heart measurements untouched. Compare edited and unedited nights separately. A missing replay
  counts as a mismatch whenever the session has a stored result. HRV matches within 0.05 ms, resting HR
  to the same whole beat per minute.
- **WHOOP 5 beats** use a single source per session, as in the app's `WhoopStore.rrIntervals` priority order.
  Use history (5) if present, otherwise standard Bluetooth (7). Suspect rows cannot win that decision.
  The lab requests one session at a time. The app can request a wider window and may choose a different
  source when history is partial. Paced experiments use their own selection below.
- **Strap heart rate:** the strap's `hrSample` rows.
- **Check-ins:** the morning "rested" answer (`Check-in: rested (1-5)`), matched to the night that ends that day.
- **The reference:** used whenever another device's unlabelled beats cover at least half the night. That is a
  chest strap over standard Bluetooth heart rate (a Polar H10, for example), worn while the WHOOP keeps the night
  in its own memory. Oura's labelled channels never qualify.

## The methods

| Metric | Method | What it does |
|---|---|---|
| HRV | `app` | Shipped. 5-minute windows back to back over the whole session, awake time included; plain mean. |
| | `sleep` | As `app`, asleep windows only. |
| | `sleep30` | Asleep; 5-minute windows moved on every 30 s. |
| | `s30+gap` | `sleep30`, with no successive difference taken across a dropout. |
| | `s30+cover` | `sleep30`, keeping only windows at least 60 % covered by clean beats. |
| | `s30+log` | `sleep30`, averaged on the log scale. |
| | `s30+deepLate` | `sleep30`, with deep sleep counting double and later windows counting more. These are NOOP's own untuned weights, after WHOOP's public description. |
| | `combined` | Asleep, 30 s steps, dropout-aware, at least 60 % covered, log-scale mean. |
| | `lastSWS` | The last run of deep-sleep windows, the app's own trace comparator. |
| | `last5SWS` | RMSSD over the final 5 minutes of the night's last deep stretch (at least 5 min). This is the published research definition (Miller, Capodilupo et al., PLOS ONE 2020; Bellenger et al., Sensors 2021). |
| Resting HR | `app` | Shipped: the lowest well-filled 5-minute mean. |
| | `sleepMean` | Mean while asleep. |
| | `deepMean` | Mean in deep sleep. |
| | `lastDeep` | Mean in the last deep stretch. |
| | `p10` | 10th percentile of the asleep 5-minute means. |
| | `last5SWS` | Mean over the final 5 minutes of the last deep stretch: the same published definition. |
| Breathing | `app` | Shipped: heartbeat-rhythm (RSA) estimate over the session. |
| | `sleep`, `deep` | The same estimate per asleep or deep stretch, median. |
| | `+fine` | Breath peaks timed between the 4 Hz grid points (a three-point parabola). |
| | `+gaps` | A window with a gap in the beats is kept, minus the breath intervals within 4 s of the gap. The shipped estimator drops such a window whole. |

## The paced-breathing check (a known truth from the strap and NOOP alone)

The wearer follows a known breathing pace in NOOP's own Breathe tab, so the breathing rate is known in advance.
This is the standard controlled-breathing test for a breathing rate estimated from heartbeats.

- **Where:** in bed, lying still and awake, the strap worn as at night, after a few quiet minutes.
- **What:** Breathe → "Presence Mid" (2.4 s in, 2.4 s out = 12.5 per minute, inside the night range NOOP
  reports). Picking it sets the session length to 15 minutes. Another evening, optionally, "Presence Regular"
  (3.8 s / 3.8 s = 7.9 per minute).
- **No strap buzz (checked in the code, 1 Dec):** Automations → Haptics → "Breathing pacer" is on by default and
  buzzes the strap on every inhale and exhale. A vibration at the breathing pace could shift or drop beats in
  step with the breathing, the very rhythm the test measures. Turn it off for the session and follow the Breathe
  screen's "Audio cues" (muted by the silent switch) or its moving circle.
- **How to breathe:** gentle, normal-sized breaths that only follow the timing; stop if dizzy.
- **Afterwards:** note the start time. NOOP saves no time for a Breathe session (only the last result's text),
  so the lab cannot find the session by itself. A screenshot taken when pressing Start records the time.
- **Getting the beats:** they reach the backup with the next sync. The lab reads the one WHOOP 5 transport
  carrying the most beats in that span, so no beat counts twice.
- **What it reports:** it slides a 5-minute span every 30 s across the session, leaving out the first minute and
  the last 30 s. It reports how many spans each method could measure and its median against the pace.

## How to read the tables

- **vs chest strap:** each method on the strap's beats against the same method on the chest strap's beats.
  - *bias* and *MAE* are the strap's error.
  - *r* is how closely it follows the chest strap from night to night.
- **ρ cover:** rank correlation with how much of the night the clean strap beats cover. A sound method should not
  move with it.
- **ρ rested:** rank correlation with the morning check-in. This is n-of-1 evidence, not proof of physiology.

## Findings

### 14 Dec 2026

Fixed overlapping sources and made missing replays visible. The [measurement review](../../audits/whoop5-2026-12-14/README.md)
covers the checks, the sleep-edit issue, and why the synthetic results have not changed the scoring formulas.

### 30 Nov 2026

- **The breathing rate sits on a ladder (structural, read in the code).**
  - The cause: `SleepStager.respRateFromRR` times each breath peak to the nearest 0.25 s of its 4 Hz grid and
    returns 60 / the median interval.
  - The effect: the night's value lands on a few rungs, such as 60/4.75 = 12.6, 60/4.5 = 13.3 and
    60/4.25 = 14.1 per minute.
  - In the demo, 28 nights gave 5 distinct values with the shipped estimator, against 28 with `+fine`.
  - Following the breathing rate the nights were generated with, `+fine` scored r 0.81 → 0.86 over the whole
    session, 0.79 → 0.87 asleep and 0.79 → 0.86 in deep sleep.
  - Every RSA variant read low against that generated rate: about −0.9 per minute over the session and about
    −0.3 in deep sleep. Whether the real strap does too needs a breathing reference.
- **HRV.** Under the demo's assumed faults, the shipped whole-session mean read +3.0 ms against its own value on
  clean beats, and asleep-only read +1.7 ms. The other levers changed little on synthetic data. That does not rank
  them on real nights, which need the developer file and chest-strap nights.
- **Resting HR.** The shipped floor reads about 4 bpm below the asleep mean on the demo nights, as the FAQ says it
  does against WHOOP. Which definition is right is a choice NOOP has to state and test. It is not a bug.

The demo's physiology and fault model are assumptions. Its numbers test the lab, not the strap.

### 30 Nov 2026, later: gaps

- **A gap in the beats throws away whole windows.** The shipped estimator drops any 5-minute window containing a
  gap: a wall-clock step more than 3 s longer than its beat, the #977 splice rule.
  - The lab now prints, per backup, the share of asleep 5-minute windows with no gap.
  - Under the demo's assumed dropout rate that share was 23 %. The real figure comes from the developer file.
- **Candidate `+gaps`.** It keeps such a window but leaves out every breath interval within 4 s of the gap, so
  no interval spans a gap.
- **`fine+gaps` (both changes) in the demo:**
  - Against the generated rate: r 0.81 → 0.88 and MAE 1.00 → 0.86 per minute over the session; r 0.79 → 0.86 in
    deep sleep.
  - Against the clean beats: r 0.90 → 0.99.
  - On paced sessions every span gave a value, against 0 to 8 of 8 with the shipped rule. |error| was 0.22 per
    minute against 0.26, over six sessions instead of five.
  - Synthetic, so it only shows the candidates behave as intended. The paced check on the real strap decides.

### Open questions for real nights

1. Does NOOP's breathing estimate partly follow heart rate? With fewer beats per breath, RSA is sampled more
   coarsely. The demo hints at it: the estimate's error against mean heart rate gave ρ +0.36.
2. How much do awake windows move the shipped HRV on real nights?
3. Does the floor-type resting HR pick up artefact bins on the 5.0?
4. How many asleep 5-minute windows have no gap on the 5.0? That decides how much `+gaps` matters.
5. The strap narrates its own SpO₂ computations in its console ("SIGPROC: generated a valid SPO2 during sleep").
   If the R18 byte-82 candidate changes right after those events, in a developer file whose strap log covers the
   same night, that is evidence it is the strap's own SpO₂ output. Build the check when such a file exists.

## Independent breathing reference

Use the [PhysioNet BIDMC PPG and Respiration Dataset v1.0.0](https://physionet.org/content/bidmc/1.0.0/)
(Pimentel, Johnson, Charlton and Clifton, Open Data Commons Attribution License 1.0).
See [Pimentel et al., IEEE Transactions on Biomedical Engineering](https://doi.org/10.1109/TBME.2016.2613124)
and [Pollard et al., PhysioNet](https://doi.org/10.1038/s44360-026-00096-z). Keep data outside Git.

From the app folder, after the demo build above:

```bash
python3.12 -I dist/tools/night-lab/test_breaths.py
mkdir -p ../datasets/bidmc-1.0.0
curl -fL https://physionet.org/files/bidmc/1.0.0/bidmc_data.mat -o ../datasets/bidmc-1.0.0/bidmc_data.mat
uv run --no-project --python 3.12 --with scipy==1.18.1 --with wfdb==6.3.0 python dist/tools/night-lab/bidmc.py ../datasets/bidmc-1.0.0/bidmc_data.mat
```

The Python reader checks the file hash. It detects ECG peaks with XQRS and optical pulse peaks separately
using a fixed 0.5–5 Hz bandpass and prominence rule. Only peak times go to the Swift executable. It runs the
shipped estimator and three lab variants without access to the labels. Two people independently marked
breaths on the impedance signal. Their mean breath count divided by eight minutes is the reference.

Report how often each method returns an estimate, then compare errors on the same recordings. Count each
recording once, with a paired bootstrap by recording. Include the full cohort and the subset where the
reference falls in the app's output range. These short hospital recordings test failure modes and sensitivity
to the source of beat intervals. They cannot establish accuracy during sleep on a WHOOP 5.0.
