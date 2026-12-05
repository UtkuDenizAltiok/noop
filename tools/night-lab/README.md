# The night lab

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
bash dist/tools/night-lab/run.sh --demo [--count 28] [--nights]

# The wearer's nights: unpack the developer file with lab.py first, then point the lab at its database
python3.12 -I dist/tools/lab.py dist/private/inbox/noop-lab-….zip
bash dist/tools/night-lab/run.sh dist/private/lab/<name>/backup/noop-backup.sqlite [--nights]

# ... plus a paced-breathing session the wearer did (start, minutes, breaths per minute)
bash dist/tools/night-lab/run.sh <noop-backup.sqlite> --paced "2026-12-03 22:10,15,12.5"
```

The database path comes first. `--paced` can be repeated.

- It builds in `~/Library/Caches/noop-handbook/night-lab` against `~/Developer/noop/app`; set `NOOP_APP` to use
  another checkout.
- It reads the database read-only.
- `--nights` adds one line per night.

**Privacy.** A real run's output describes the owner's nights. It stays on the Mac. Only aggregates may go into
the handbook ([Workflow](../../WORKFLOW.md) → Privacy).

## What it reads

- **Nights:** NOOP's own detected sessions of 3 hours or more (`<device>-noop`), with NOOP's stages.
- **Strap beats:** read exactly as the app scores a WHOOP 5: channels 5 and 7, nothing flagged suspect.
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
