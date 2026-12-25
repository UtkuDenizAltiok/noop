# Sync, battery estimates and scores after a transfer

25 December 2026 · iPhone 446 · Mac 202 · Android 561

A band can have a working live pulse, old history and an unfinished calculation at the same time.
This review follows those states through the app. It uses synthetic records, published research and
public code. There was no physical band for this round. No pairing command, firmware, radio interval,
health threshold or sensor decoding rule changed.

## What other projects do well

The [earlier comparison](seven-projects-2026-12-25.md) covered walks, steps and widgets. For this
pass I read the specific files linked below. A design in another app is a lead to test, and shared
ancestry can make two implementations the same piece of evidence.

| Project | Specific observation | NOOP decision |
| --- | --- | --- |
| [OpenStrap Edge](https://github.com/OpenStrap/edge/blob/f1bfd8dd88ab9babca7c787951ece4001fd91551/lib/sync/sync_policy.dart) | Separate policies for a transfer that never starts and a stream that goes quiet. Battery events during replay need special care. | Treat restored times, receipt and calculation as separate events. Preserve the existing empty-offload and retry guards. |
| [NOOP Forge](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandCore/Sources/StrandCore/StrapSyncHealth.swift) | Separates when history was recorded, when it arrived and when contact was last seen. | A saved timestamp now restores the label without generating a completion or starting a new scoring job. A fresh pulse cannot settle history. |
| [OpenHoop](https://github.com/DarioDML/OpenHoop/blob/a07cd5edf198ab067dec1f19f23d922ee37ade2d/apps/mobile/src/data/explainMissing.ts) | Makes the reason for a missing reading depend on the time window and available samples. Its [transfer code](https://github.com/DarioDML/OpenHoop/blob/a07cd5edf198ab067dec1f19f23d922ee37ade2d/packages/core/src/sync.ts) distinguishes idle from incoming records. | Keep the difference between receiving, pending, interrupted and locally updating visible in Simple mode. Avoid a fixed countdown to a verdict. |
| [Meridian](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/ble/ReconnectBackoff.kt) | Can try again quickly after a healthy link and considers repeated quick drops. Its Apple rescore policy and scheduler matched NOOP's starting files. | A faster retry could help a brief drop or waste battery out of range. Keep NOOP's bounded retries until a matched hardware trace can distinguish those cases. |
| [MOVA](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/Strand/Data/RescoreBackgroundPolicy.swift) | The same background spacing policy, with essentially the same Android [backoff](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/android/app/src/main/java/com/mova/ble/ReconnectBackoff.kt). | Test what happens when work is already running. A sound interval alone does not ensure every caller obeys it. |
| [Aura](https://github.com/gdorgian/aura/tree/4424a73e7a97fb097b1fca25eda0554c53ca5a8e) | The public material describes the experience. I could not verify a transport or scoring implementation there. | Keep the short explanation first and avoid claiming a measured comparison. |
| [Strap Lab](https://straplab.org/) | Its public page describes firmware research and a browser flasher. | Kept outside the app. No firmware operation was performed, and a flasher is insufficient evidence that a specific band works. |

[Gadgetbridge](https://freeyourgadget.codeberg.page/gadgetbridge_org/basics/features/sync/) also
separates activity synchronization from merely being connected and provides spacing between fetches.
[Apple's Bluetooth guidance](https://developer.apple.com/library/archive/documentation/NetworkingInternetWeb/Conceptual/CoreBluetooth_concepts/BestPracticesForInteractingWithARemotePeripheralDevice/BestPracticesForInteractingWithARemotePeripheralDevice.html)
and [Android's background guidance](https://developer.android.com/develop/connectivity/bluetooth/ble/background)
support avoiding unnecessary scans. Apple still hands a dropped link to Core Bluetooth and spaces
immediately failing requests. Android retains its capped reconnect delay. A replacement should be
tested with the actual firmware before changing either. An emulator cannot establish radio reliability.

### What the reconnect tests cover

- On iPhone and Mac the first unexpected drop requests a standing connection immediately. If that
  request fails in under two seconds, the app spaces the next attempt to 30 seconds from the last
  request. A later failure goes back to the system immediately. See
  [BLEManagerReconnectPolicyTests](https://github.com/UtkuDenizAltiok/noop/blob/483d21b78eaabd3b9646073325b78e2c2a45ad2e/StrandTests/BLEManagerReconnectPolicyTests.swift).
- On Android the reconnect delays grow from three seconds to a minute. After six failed attempts,
  the scan policy selects balanced power. The direct and passive connection decision also depends on
  whether Android still holds the link. See the [reconnect tests](https://github.com/UtkuDenizAltiok/noop/tree/483d21b78eaabd3b9646073325b78e2c2a45ad2e/android/app/src/test/java/com/noop/ble)
  for those decisions, including `ReconnectBackoffTest`, `ScanPowerBackoffTest` and
  `PassiveReconnectDecisionTest`.
- Once connected, `BackfillPolicy`, `Whoop5EmptyOffloadTracker` and `PendingSyncDiagnostic` have tests
  on both platforms. Check a clock ahead of the phone, an apparently missing interval, one empty
  transfer, repeated empty transfers and a transfer that stores records. The connection policies
  govern how often to try. Only a recording on the intended band can show how soon the OS actually
  resumes a connection and how much history arrives.

## Transfer completion and work in flight

- The Apple launch path already reads the store. A restored date was causing a second dashboard refresh
  and a scoring request. Real transfer completions now have their own signal. Two transfers with the
  same timestamp still reach the coalescer.
- A transfer finishing during scoring previously reached the general forced-retry path. It lost the
  unchanged-data check and bypassed the normal 30-minute background spacing. The queue now waits for
  the existing calculation, keeps one pending request and returns to the ordinary scheduler. No new
  periodic check was added. A foreground action or an explicit edit retains its normal behavior.
- The scheduler captures its request before the first database wait. A newer transfer survives an
  older calculation finishing. A matching retry can clear only after a completed calculation and
  an identical, nonempty input signature. An interrupted attempt still needs a real pass.
- A test injected 100 completions during scoring. It saw zero early database refreshes and one
  refresh once idle. Thirty more completions during publication produced exactly one trailing pass.
  A concurrent edit and a new burst during a database read have their own test.
- The dashboard now uses the same history horizon at launch, after a transfer and after scoring.
  The old short refresh could drop earlier history from the view until a full pass ran. This never
  deleted those records from the store. A long history can make the individual refresh more expensive.
- Today and Sleep keep their provisional wording through the actual refresh. Optional answers retain
  the night the person saw. A changed source or dashboard revision drops the mixed score fields
  and keeps the response, uncertainty and approximate times.

## Cost and freshness

The [change detector benchmark](../tools/sync-cost.py) executes the full SQL from `41201121a`
and the new Swift store statement. Run `python3.12 dist/tools/sync-cost.py` from the app checkout.
In-memory SQLite 3.53.4, warm process CPU time per query, median of twelve alternating trials.
The source count and row count describe the initial fixture, before inserting extra edge cases.

| Initial sources | Rows each in HR and R-R | Beat channels | Before | After |
| ---: | ---: | --- | ---: | ---: |
| 1 | 2,000 | Mixed | 0.110 ms | 0.037 ms |
| 1 | 600,000 | 5 and 7 | 42.831 ms | 10.103 ms |
| 4 | 600,000 | Mixed | 30.094 ms | 7.412 ms |
| 4 | 600,000 | 6 | 22.049 ms | 9.329 ms |

All 16 returned columns matched after each mutation, including a late row, retired or unknown owners,
registry-only changes, suspect or unlabelled beats, movement, temperature, breathing, oxygen and steps.
The original check scanned heart-rate timestamps across the whole history. The new one uses the existing
device and timestamp index to seek the end of each owner's range. Beat counts reuse indexed totals and
remove only the suspect subset. See [SQLite's query planner](https://www.sqlite.org/optoverview.html#the_min_max_optimization).
The test covers the existing signature's semantics. It cannot detect every in-place edit to an existing
row. The dedicated edit and repair paths remain important. CPU savings for a single query do not
establish an improvement in whole-app energy, radio traffic or battery life.

A second run on the release commit matched all 16 columns again. On the three large histories it
used 76.1%, 75.0% and 56.7% less CPU for this query respectively. All 64 dashboard comparisons
also reproduced on the second run.

## Battery and dashboard tests

Run `python3.12 dist/tools/dashboard-reads.py` from the app checkout. It reconstructs the SELECTs
from the actual Swift store clauses. The parity ledger verifies the corresponding Android strings.
The Swift and JVM tests also exercise the production accessors or database statements.

- **Battery.** Both platforms used ascending order before limiting a 14-day estimate to 2,000 rows.
  A deliberately dense fixture has 2,520 readings eight minutes apart. The old selection ended 69 hours
  and 20 minutes early, at 16%. The latest value after a simulated recharge was 91.5%. The new read
  takes the most recent valid levels first, then restores chronological order for the estimator.
  Zero stays valid. Missing percentages, negative values, values above 100 and another strap are
  excluded. Raw export pagination and the discharge formula are unchanged. The Apple buffer keeps
  400 entries, so its seed now requests only that many. Same-second corrections replace the older
  value and a backward clock change drops future points from the live buffer.
- **Scope.** The independent selection check matched all 64 cases over 76,843 generated rows. The
  stress chart uses imported values from the active device and then the canonical import. For fitness
  age, VO₂ max and vitality, the latest eligible date wins. On that date, imported readings precede
  computed ones and the active source wins within a layer. A 4,000-day dense two-source example
  reduced the potential Apple rows returned by the four card reads from 56,000 to 8,012, or 252
  when the visible daily history spans 120 days. These are row counts for the fixture.
- **Refresh.** A series-only update and a different active source with identical daily rows both
  failed to advance the Apple dashboard in the first replay. Each now refreshes once. A repeated
  refresh with the same data stops. Android shares a lifecycle-bound [Room observation](https://developer.android.com/training/data-storage/room/async-queries)
  between Today and Stress, with duplicate filtering. Room can still rerun a query on other writes
  to the same table. The indexed limits bound what it returns. One iPhone widget publish now reads
  two days of Rest to resolve today's logical or local date instead of a decade of rows.
- **Stress.** A pulse-only comparison could keep a stale curve if motion or beat intervals arrived
  later. Each source now gets counts and latest timestamps over the same local-day window. An
  earlier gap fill changes the count even if the latest time stands still. There are six covering-index
  searches per source in the synthetic plan. This adds indexed reads at the existing cadence, with
  no new timer. The screen, producer and Android widget refresh all use the same input rule.
  A same-count, same-timestamp edit in place can still evade this test.
- **Missing measurements.** An invalid saved Stress value could become an extreme score. Readings
  outside the app's 0–3 scale are now discarded. A saved zero is valid. Nonpositive overnight
  heart rates and nonfinite or nonpositive HRV are excluded from this display's inputs. The
  existing weighting and bands stay fixed. The Swift and Kotlin tests agree on 4,096 cases,
  including missing values. The test hashes the score at six decimals, stored flag, selected
  vitals and trend length to `2532007731697866904`. Agreement is a software check.

## Checks beyond the changed code

These 152 existing cases passed in the full analytics run. They are a subset of the 2,191
tests in that package. The [test files](https://github.com/UtkuDenizAltiok/noop/tree/483d21b78eaabd3b9646073325b78e2c2a45ad2e/Packages/StrandAnalytics/Tests/StrandAnalyticsTests)
use the suite names below followed by `Tests.swift`. They protect the app's assumptions.
They cannot establish agreement with a reference device.

| Reading | What the tests check | Suites | Tests |
| --- | --- | --- | ---: |
| Battery | A recharge starts a new discharge interval. Sparse readings have a fallback. | BatteryEstimator | 13 |
| Steps | Counter wraparound, missing data, isolated bed movement versus a night walk, changed sources and windows | StepsDaily, SleepAwareStepCounter, StepsMotionCache | 33 |
| HRV and resting pulse | A gap must not join two unrelated beats. Duplicates are tracked separately. A nap cannot stand in for the main night. | HrvGapAware, HRVAnalyzerDuplicatePair, PrimaryNightRestingHRDaily | 18 |
| Oxygen and breathing | Exclude out-of-session samples and invalid values. Reject fragmentary breathing data. | Spo2CandidateNightly, VendorRespRate | 17 |
| Skin temperature and older readings | Distinguish an absolute value from a change. Check date cutoffs across month and year boundaries. | SkinTempDisplay, VitalCarryStaleness | 23 |
| Recovery, exercise load and stress | Unusable optional baselines, changing sample intervals, gaps in activity and too few beats | RecoveryOptionalBaselineUsable, StrainSampleDuration, StressIndex | 18 |
| Fitness and vitality estimates | Reference inputs for the existing formulas and the minimum number of factors | FitnessAgeEngine, VitalityEngine | 30 |

## Why the physiology stayed conservative

- The [overnight ECG comparison](https://pubmed.ncbi.nlm.nih.gov/40834291/) includes WHOOP 4.0
  and 13 adults. It cannot certify this app's WHOOP 5.0 results. The [HRV review](https://pubmed.ncbi.nlm.nih.gov/29668452/)
  also found that agreement varied with exercise. Motion and usable beat intervals should reach the
  existing model before interpreting a stress curve. That curve does not establish how someone feels.
- A [59-study review of free-living step counts](https://pubmed.ncbi.nlm.nih.gov/42492741/) found
  that wear location matters. The [INTERLIVE protocol](https://bjsm.bmj.com/content/55/14/780)
  describes comparing step counts against a reference under different conditions. Keep the
  [per-strap calibration and day-boundary tests](measurement-continuity-2026-12-25.md). Do not
  correct all walks using one phone total or a partially carried phone.
- The [earlier multi-cohort sleep review](morning-evidence-2026-12-25.md) already showed how late
  data can move the detected night. The symptom here was a stale or premature display. An estimated
  bedtime and a subjective check-in remain context. They do not train a stage boundary.
- The same change detector covers respiratory rate, oxygen, skin temperature, step, sleep, event,
  pulse, movement and beat tables. Testing that input changes are noticed is distinct from showing
  that a sensor is calibrated. No new accuracy claim for these channels, Charge, Rest, Effort or
  fitness estimates follows from this work.

## What to verify on a real WHOOP 5.0

A normal wear period is enough. Never force a firmware change or depletion for a test.

1. Record the firmware and app build privately. Check initial connection, a normal disconnect and
   return, transfer completion and a populated night separately. Distinguish no transfer start,
   a stall, an empty completion and a calculation still running.
2. Compare completed transfers, bytes, duplicates, forced passes, CPU and write volume per worn hour
   in similar windows. Separate foreground, background and charging. Use the existing energy reports
   to compare like-for-like days. Phone energy and band discharge require separate measurements.
3. Check one weekend or night crossing a day boundary, motion or intervals arriving behind pulse,
   source changes and the first estimate after a recharge. Look for out-of-date prompts, provisional
   scores that never settle, steps that jump, and history that disappears. Check the original rows
   before changing any model. Keep strap identifiers, diagnostic exports and personal values private.

## Release verification

- The local run of `bash dist/tools/verify.sh` reported 651 store, 2,191 analytics, 327 importer
  and 2,552 Mac tests. Three were skipped, two optional Xiaomi exports and an iOS-only data
  protection check. There were no test failures. The unsigned Mac test host logged a system Shortcuts
  registration warning. This run cannot establish live Shortcuts integration. The 127 governance tests,
  translation audit, parity checks and iPhone simulator build passed. No parity allowances were added.
- The six Mac suites on reconnection, pairing loops, history timing, pending sync, empty transfers and
  battery during transfers passed all 55 tests. The iPhone Release build was prepared with the widget
  and passed the local signing and feed checks.
- [GitHub Android CI](https://github.com/UtkuDenizAltiok/noop/actions/runs/51846146385) built the
  debug app and reported 6,807 JVM tests, six skipped and zero failures or errors. Android code and
  workflow were unchanged between that run and the release source. No Android emulator was used.
- Reopened the app with synthetic data on a temporary iPhone 17e. Reviewed the guide, Today, Sleep,
  Trends and the morning check-in. Today showed a disconnected strap and the same night length
  as Sleep. The three subjective questions retained the uncertainty option. The app alone used a
  morning time zone to reach the prompt. The simulator was removed after the walk.
- [Swift Packages CI](https://github.com/UtkuDenizAltiok/noop/actions/runs/51849007441) passed
  after retrying three jobs that never received a Mac runner. [Android on main](https://github.com/UtkuDenizAltiok/noop/actions/runs/51849007507)
  repeated the counts above. The [release workflow](https://github.com/UtkuDenizAltiok/noop/actions/runs/51849007329)
  built both Android 561 variants, iPhone 446 including the widget and the universal Mac 202 from
  [483d21b78](https://github.com/UtkuDenizAltiok/noop/commit/483d21b78eaabd3b9646073325b78e2c2a45ad2e).
  The [follow-up](https://github.com/UtkuDenizAltiok/noop/commit/35ed5c3b0adaaf8b37b1eb1f5693522b27076bff)
  changed only the two size entries in the AltStore feed. The public feed, main, release target,
  tag and downloaded files were checked. All five public SHA-256 digests matched the staged packages.
  The spreadsheet was unchanged.
