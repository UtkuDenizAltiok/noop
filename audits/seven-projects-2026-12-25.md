# Seven projects, two changes to NOOP and one new test of the day boundary

25 December 2026 · Compared with [NOOP 13 build 443](https://github.com/UtkuDenizAltiok/noop/tree/dadac45fbb0c211f8cd37b239a237795258d814c) · [Changes for iPhone 444](https://github.com/UtkuDenizAltiok/noop/compare/dadac45fbb...e3165cf5c)

The useful question is what happens when the evidence runs out. Can a battery update revive an old pulse?
Can a walk with a missing middle change how every subsequent walk is counted? Does an estimated bedtime move a day's steps?
The first two were reproducible and fixed on iPhone. The third exposed a difference between two selectors that still needs work on both platforms.

This review covers selected public source paths, project descriptions, release metadata and controlled NOOP replays.
It does not rank clinical accuracy. No third-party binary, flasher or firmware ran. No external implementation was incorporated.
The links below pin the source reviewed. Live sites and release feeds can change.

## What the seven projects add

### 1. [OpenStrap](https://github.com/OpenStrap)

- [Edge's widget](https://github.com/OpenStrap/edge/blob/f1bfd8dd88ab9babca7c787951ece4001fd91551/ios/OpenStrapWidget/StrapWidgetKit.swift) limits how long the last snapshot remains current and distinguishes calibration from missing data. Its 26-hour limit cannot decide whether a pulse is live. A new snapshot can contain an old reading. NOOP now tracks the time of the sample and the day of the score separately.
- [History ownership](https://github.com/OpenStrap/edge/blob/f1bfd8dd88ab9babca7c787951ece4001fd91551/lib/data/coverage_resolver.dart), [live coverage](https://github.com/OpenStrap/edge/blob/f1bfd8dd88ab9babca7c787951ece4001fd91551/lib/data/live_coverage_policy.dart) and [sync decisions](https://github.com/OpenStrap/edge/blob/f1bfd8dd88ab9babca7c787951ece4001fd91551/lib/sync/sync_policy.dart) address different questions. Which source owns this interval? Which part is covered? Has the transfer finished? We tested a direct consequence. A timestamp beyond the end of a walk cannot prove its middle arrived.
- [Step profiles](https://github.com/OpenStrap/edge/blob/f1bfd8dd88ab9babca7c787951ece4001fd91551/lib/data/step_calibration.dart) separate device family and wearing position. [Supervised calibration](https://github.com/OpenStrap/edge/blob/f1bfd8dd88ab9babca7c787951ece4001fd91551/lib/compute/step_calibration_fit.dart) and [cadence](https://github.com/OpenStrap/edge/blob/f1bfd8dd88ab9babca7c787951ece4001fd91551/lib/compute/step_cadence.dart) use other inputs. Its [motion analysis](https://github.com/OpenStrap/analytics/blob/1c00461205ff860c454cabd70f50d68a9a05aab5/lib/src/onehz/motion/steps.dart) explains the limits of counting individual footsteps from one motion sample a second. NOOP reads differences in a cumulative strap counter. Checking its one-second coverage does not count one step per second.
- [Sleep accounting](https://github.com/OpenStrap/analytics/blob/1c00461205ff860c454cabd70f50d68a9a05aab5/lib/src/onehz/sleep/accounting.dart) preserves time with no observation. [Heart-only inference](https://github.com/OpenStrap/analytics/blob/1c00461205ff860c454cabd70f50d68a9a05aab5/lib/src/onehz/sleep/hr_fallback.dart) and [stage aggregation](https://github.com/OpenStrap/analytics/blob/1c00461205ff860c454cabd70f50d68a9a05aab5/lib/src/onehz/sleep/hypnogram_aggregator.dart) deserve separate tests when motion drops. Preserve gaps in NOOP. Never assume every missing minute was awake or asleep. [Beat quality](https://github.com/OpenStrap/analytics/blob/1c00461205ff860c454cabd70f50d68a9a05aab5/lib/src/onehz/clinical/hrv_jitter_evidence.dart) also matters before using HRV.
- The [protocol overview](https://github.com/OpenStrap/protocol/blob/49bc6535aa889e5fdf2cd74bc7b24cf934c6ec17/README.md) and [research overview](https://github.com/OpenStrap/research/blob/c6be09c4021546e4693dcf74da25d7b793ff8a40/README.md) supplied context. The detailed review focused on Edge and Analytics. No protocol change followed.

### 2. [Strap Lab](https://straplab.org/)

The public site links to [Codeberg](https://codeberg.org/straplab/straplab/src/commit/47fee44cf74aa892e0422cec8318e0a33af29a9d/README.md).
This was a review of the landing page, repository metadata, documentation and safety disclosures only.
The site's own aggregate includes read-only checks. It has no breakdown proving that a particular version,
strap model and third-party app can recover a full night of stored data. Treat pairing, live readings,
saved history and a second connection as four separate observations. Keep the existing
[used-band check](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/README.md#checking-a-used-whoop-50). No firmware recommendation follows from those counters.

### 3. [Meridian](https://github.com/adityaaravind/meridian)

Eight of ten targeted Android files were byte identical to the comparison baseline.
That includes [cycle steps](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/analytics/PhysiologicalSteps.kt), [estimated steps](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/analytics/StepsEstimateEngine.kt),
[edit guard](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/analytics/SleepEditGuard.kt), [reclipping](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/analytics/SleepWindowReclip.kt),
[HRV readiness](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/analytics/HRVReadiness.kt), [confidence](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/analytics/ScoreConfidence.kt),
[sync attribution](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/ble/LastSyncAttribution.kt) and [widget snapshot](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/widget/WidgetSnapshot.kt).

The two differences were useful. [Calibration layout](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/ui/StepsCalibrationScreen.kt) protects the footer from the navigation bar.
Check small Android screens with gesture and button navigation when that target can run.
[Disjoint sleep edits](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/android/app/src/main/java/com/noop/analytics/SleepGroupEdit.kt) can reuse the longest fragment. NOOP declines an edit with no overlap.
Keep that safeguard when the time is only a guess.

The comparison extended to the four differing Swift analytics paths. [HRV](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/Packages/StrandAnalytics/Sources/StrandAnalytics/HRVAnalyzer.swift) lacks NOOP's additional
segment checks in the SDNN index. [Sleep](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/Packages/StrandAnalytics/Sources/StrandAnalytics/SleepStager.swift), [the alternative stager](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/Packages/StrandAnalytics/Sources/StrandAnalytics/SleepStagerV2.swift)
and [daily analytics](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/Packages/StrandAnalytics/Sources/StrandAnalytics/AnalyticsEngine.swift) diverge. Different defaults do not establish which estimates are closer to a measured night.
The checked-in [AltStore file](https://github.com/adityaaravind/meridian/blob/e33bb4667743a54f07a96351d51c8ff192bb5b4c/altstore-source.json) points to the original NOOP project. It is poor evidence of a separate Meridian iPhone build.

### 4. [OpenHoop](https://github.com/DarioDML/OpenHoop)

- [Widget data](https://github.com/DarioDML/OpenHoop/blob/ef303ece0a54abce72452b7e188d040dda127038/apps/mobile/src/lib/widgetSnapshot.ts) separates the day, last sync and calibration state. [Future entries](https://github.com/DarioDML/OpenHoop/blob/ef303ece0a54abce72452b7e188d040dda127038/apps/mobile/src/widgets/iosPayload.ts) plan for midnight and age changes even when the app is closed. This prompted the widget expiry test. NOOP uses its own logical day and keeps an early completed night.
- [Record gaps](https://github.com/DarioDML/OpenHoop/blob/ef303ece0a54abce72452b7e188d040dda127038/packages/core/src/recordGaps.ts), [the history ledger](https://github.com/DarioDML/OpenHoop/blob/ef303ece0a54abce72452b7e188d040dda127038/packages/core/src/historyLedger.ts) and [diagnostics](https://github.com/DarioDML/OpenHoop/blob/ef303ece0a54abce72452b7e188d040dda127038/packages/core/src/syncDiagnostics.ts) helped frame the interrupted-walk experiment. Counting discontinuities does not establish how many steps occurred in each one.
- [Missing readings](https://github.com/DarioDML/OpenHoop/blob/ef303ece0a54abce72452b7e188d040dda127038/apps/mobile/src/data/explainMissing.ts) and [readiness reasons](https://github.com/DarioDML/OpenHoop/blob/ef303ece0a54abce72452b7e188d040dda127038/packages/core/src/day/readiness.ts) distinguish a new user, a day still in progress and insufficient signal. [Wake bouts](https://github.com/DarioDML/OpenHoop/blob/ef303ece0a54abce72452b7e188d040dda127038/apps/mobile/src/data/sleepDerived.ts) break at missing epochs. Retain the single plain answer on Today, with the cause one tap away. Test the cause after a restart and late history.
- The [evidence table](https://github.com/DarioDML/OpenHoop/blob/ef303ece0a54abce72452b7e188d040dda127038/docs/evidence.md) links individual algorithms to studies. Each method still needs validation with this device, sampling pattern and implementation.

### 5. [MOVA](https://github.com/evoveotech/mova)

The [daily recommendation](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/android/app/src/main/java/com/mova/analytics/recommendation/DailyRecommendations.kt) rejects conflicting observations for the same wake date.
It handles sleep opportunity separately, then requires evidence from both HRV and resting pulse for its combined response.
History is restricted to the same source and earlier dates. The [snapshot](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/android/app/src/main/java/com/mova/data/RecommendationSnapshot.kt) and
[import evidence](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/android/app/src/main/java/com/mova/ingest/RecommendationImportEvidence.kt) make useful cases for testing an import that arrives while Today is open.

The [per-strap calibration document](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/specs/009-per-strap-calibration-sync.md) is a draft.
It does not establish that calibration follows a replacement device. Its [Swift fit](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/Packages/StrandAnalytics/Sources/StrandAnalytics/StepsCounter.swift) uses day-level inputs.
A phone left on a table for part of the day can give a misleading daily comparison.
Keep NOOP's matched quarters. The [step engine](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/android/app/src/main/java/com/mova/analytics/StepsEstimateEngine.kt) and
[cycle selector](https://github.com/evoveotech/mova/blob/cbf64ed81ef185aef2e6ef1967233715da0648e8/android/app/src/main/java/com/mova/analytics/PhysiologicalSteps.kt) match ours after normalizing the Kotlin package name.
The original file bytes differ. Review coverage before making any change to the divisor.

### 6. [Aura](https://github.com/gdorgian/aura)

The [public description](https://github.com/gdorgian/aura/blob/4424a73e7a97fb097b1fca25eda0554c53ca5a8e/README.md) emphasizes a short interpretation first. This fits Simple mode.
The reviewed tree contained documentation, images, licensing and a distribution feed, with no inspectable scoring implementation.
Its [published feed](https://github.com/gdorgian/aura/blob/4424a73e7a97fb097b1fca25eda0554c53ca5a8e/sidestore-source.json) declares `com.noopapp.noop`. A matching signed identifier can replace NOOP.
A feed alone cannot establish what every sideloading tool signs. The [iPhone guide](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/docs/IOS.md#install-sideload)
now recommends a backup before trying another app. There is no claim of database compatibility.

### 7. [NOOP Forge](https://github.com/DX23876/noop_forge)

Forge is a separate continuation with its own [distribution feed](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/altstore-source.json).
[Score age](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandDesign/Sources/StrandDesign/ScoreFreshness.swift), [Today carry](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandCore/Sources/StrandCore/TodaySnapshot.swift),
[the widget](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/StrandiOSShared/WidgetSnapshot.swift) and [live pulse selection](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandCore/Sources/StrandCore/LiveHeartRateResolver.swift)
show why score day, snapshot creation and sensor time need different checks.
A dated view can explain a carry. Small undated widgets now leave the older value blank.

[Sync health](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandCore/Sources/StrandCore/StrapSyncHealth.swift), [night completeness](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandAnalytics/Sources/StrandAnalytics/SleepWindowSettledness.swift),
[missing nights](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandAnalytics/Sources/StrandAnalytics/MissingNightRule.swift) and [sleep edits](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/NoopCoreJNI/Sources/NoopCore/CoreSleepEdit.swift) make separate decisions.
A delay alone cannot prove sleep is complete. Test a gap, a later fill and two identical refreshes.
The most consequential difference was [which sleep opens a step day](https://github.com/DX23876/noop_forge/blob/a43a820d9bff51f888d6c343b80945e7dee79751/Packages/StrandAnalytics/Sources/StrandAnalytics/PhysiologicalSteps.swift).
An early bedtime can qualify there if no qualifying overnight group exists. The experiment below checks the cost of our current gate.

## How much source is shared?

For the [443 baseline](https://github.com/UtkuDenizAltiok/noop/tree/dadac45fbb0c211f8cd37b239a237795258d814c)
and the three related trees below, compare files at matching paths. Each entry gives **identical files / matching paths**.
Only compare regular source blobs with the indicated extension. A matching blob means the same file contents.
Different comments or a package rename count as different bytes. Neither a shared file nor a unique one proves accuracy or actual runtime use.

| Production source in NOOP | [Meridian](https://github.com/adityaaravind/meridian/tree/e33bb4667743a54f07a96351d51c8ff192bb5b4c) | [MOVA](https://github.com/evoveotech/mova/tree/cbf64ed81ef185aef2e6ef1967233715da0648e8) | [Forge](https://github.com/DX23876/noop_forge/tree/a43a820d9bff51f888d6c343b80945e7dee79751) |
| --- | ---: | ---: | ---: |
| Swift analytics, 124 files | 118 / 122 | 50 / 106 | 76 / 123 |
| Shared app, 322 Swift files | 244 / 289 | 55 / 263 | 74 / 261 |
| iPhone, 18 Swift files | 16 / 18 | 1 / 17 | 3 / 17 |
| Shared widget code, 7 Swift files | 7 / 7 | 1 / 7 | 3 / 6 |
| Widget extension, 8 Swift files | 8 / 8 | 3 / 5 | 1 / 7 |
| Android, 541 Kotlin files | 377 / 536 | 0 / 482 | 237 / 463 |

To reproduce, use the Git tree at each linked revision. Compare the intersection of paths below
`Packages/StrandAnalytics/Sources/StrandAnalytics/`, `Strand/`, `StrandiOS/`, `StrandiOSShared/`,
`StrandiOSWidgets/` and `android/app/src/main/java/com/noop/`. Normalize MOVA's Android **directory**
from `com/mova/` to `com/noop/` for the path match only. Compare original Git blob IDs without modifying their contents.
For example, the package statements change even where the step logic agrees.
The targeted reading went deeper into selected paths, including two independent implementations.
The public file set comprised 92 source, documentation and configuration files across nine GitHub trees,
plus the Strap Lab public materials. This count describes the comparison set, not line-by-line coverage.

## What changed in build 444

### A walk with a missing middle

The [strap query](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/Packages/WhoopStore/Sources/WhoopStore/Reads.swift) returns readings from both ends of a quarter in timestamp order.
The [ordinary counter](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/Packages/StrandAnalytics/Sources/StrandAnalytics/StepsCounter.swift) can legitimately recover some movement from a fragment.
The old pairing logic could then compare the fragment with the phone's **entire** 15 minutes.
Even eight mutually consistent ratios can be wrong in the same direction.

The synthetic control used eight 900-second walks, 800 phone steps and 1,000 strap ticks per complete walk.
The counter wraps once. In the half-walk case, 500 retained ticks per walk yielded a plausible 0.63 after rounding, against 1.25 for complete walks.
The phone is a comparison source here. The test makes no claim that it counts every step in real life.

| Input offered eight times | Previously admitted | Admitted now | Implication |
| --- | ---: | ---: | --- |
| Complete one-second series | 8 | 8 | Same counts and fitted value |
| Missing first half | 8 | 0 | A later sync time can hide a late start |
| Missing last half with later history available | 8 | 0 | A later sample can belong to a different walk |
| Long gap inside the interval | 8 | 0 | Both end timestamps can be present |
| One missing interior second | 8 | 0 | A counter can bridge the gap, but the activity label inside it is unknown |

[iPhone pairing](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/Strand/Data/StepCalibration.swift) now requires all 901 consecutive timestamps needed for 900 differences.
A duplicate cannot substitute for a missing second. A late fill can qualify on a subsequent pass.
Only learning has this requirement. Ordinary strap counts, existing fitted settings, manual Android calibration,
the minimum of eight eligible quarters, median and variability checks remain unchanged. A source that routinely
delivers sparse data may take longer to calibrate or retain its previous scale indefinitely.
Full temporal coverage does not catch mislabeled movement or a phone left behind.
See the [regression cases](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/StrandTests/StepCalibrationTests.swift) and [standing step policy](../features/steps.md).

A [second sweep](../tools/step-window/coverage.swift) removed each of 901 timestamps in turn from six complete intervals
of varying tick rates and walking or running labels. The guard declined all 5,406 gaps and all 5,406 duplicate substitutions.
Restoring each reading returned the full total every time. The ordinary counter had retained the original total for 5,396 of the single gaps.
That is an important cost. A strict comparison can give up a usable walk. These synthetic streams have constant activity,
so they cannot settle the cost of a missing classification exactly when a person stops walking.

### When a fresh snapshot contains stale measurements

The [publisher](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/StrandiOS/Widgets/WidgetPublish.swift) and [display policy](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/StrandiOSShared/WidgetSnapshot.swift) keep separate evidence for each value.

| Observation | Expected behavior |
| --- | --- |
| One pulse, then battery publishes 2, 8, 15, 16, 60, 181 and 240 minutes later | No extra heartbeat or new minute on the graph. The old number cannot return after the graph empties. |
| New pulse with the same numerical value | A minute can be recorded even if the smoothed number does not change. During the synthetic steady stream, requests occurred at minutes 0, 5 and 10. |
| 18,000 synthetic callback invocations over three minutes | Three steady update offers, without an extra timer. A separate throttle also limits changing readings. This is a stress test, not a sensor frequency claim. |
| Age over two minutes | Small score faces omit the pulse. The heart card dims the last reading and retains its actual receipt time for display and VoiceOver. |
| Age over 15 minutes | The pulse headline disappears. A recent graph can remain within its three-hour window. A connection indicator also expires after 15 minutes without a new status snapshot. Battery remains the last known percentage. |
| Older saved format without timestamps | The widget can decode it. Unsupported readings stay blank until the app writes a fresh snapshot. |
| Charge missing, Effort is zero | Show zero Effort. Do not copy yesterday's Charge. Require Rest to share the selected date. |
| Paired but disconnected | The connection indicator uses reported connection state. A pairing flag alone cannot turn it green. |

These are display rules **when an entry is evaluated**. [WidgetKit](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date)
controls when entries appear. NOOP prepares future entries at least five minutes apart and keeps the existing 15-minute reload request.
A separate sweep started a fresh snapshot at each of 86,400 UTC seconds. At most five entries were needed in those cases. The final planned score expiry could land up to 299 seconds after rollover, before any system delay.
The local and logical day both matter. The latter follows the app's existing four elapsed hours from local midnight,
including the spring and autumn clock changes. The completed-night exception remains.
This change covers [Home and Lock Screen scores](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/StrandiOSWidgets/NOOPWidget.swift) and [Heart Rate](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/StrandiOSWidgets/HeartRateWidget.swift).
It does not change the watch, Live Activity, stored heart records or the high pulse alert.

[Automated checks](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/StrandTests/WidgetReadingTests.swift) cover timing, graph retention, rollback, partial days, legacy snapshots and both clock changes.
The SwiftUI bodies for small, medium and heart cards were also rendered on macOS with synthetic data.
Dark previews covered five future entries. Light previews covered disconnection, zero Effort, a future day and the empty state.
These are view checks outside the system widget host. Physical iPhone timing, VoiceOver speech and Bluetooth behavior still require device verification.

## Open findings from the comparisons

### The same seven hours can be treated differently

[Sleep's main block selector](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/Packages/StrandAnalytics/Sources/StrandAnalytics/SleepStageTotals.swift)
scores timing as a preference. [The step cycle selector](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/Packages/StrandAnalytics/Sources/StrandAnalytics/PhysiologicalSteps.swift)
first restricts unclassified candidates by duration and start hour. [Day cycle integration](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/Strand/Data/DayCycleIntelligenceIntegration.swift)
uses the result for a boundary. The Kotlin [classification](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/android/app/src/main/java/com/noop/analytics/PhysiologicalSteps.kt)
and [caller](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/android/app/src/main/java/com/noop/analytics/PhysiologicalStepCycleEngine.kt) also need to be tested before any fix.

The [new synthetic probe](../tools/step-window/boundaries.swift) supplies one unclassified seven-hour block at every local start minute.
It compares the two Swift selectors. Repeated at UTC−07, UTC and UTC+05:45, the results per offset were identical.

| Case per clock offset | Result |
| --- | ---: |
| 1,440 start times with no prior schedule | 540 different decisions |
| Habitual midpoint placed exactly at the middle of the seven hours | 540 different decisions |
| Shift just the effective start by half an hour in either direction, holding wake time fixed | 120 starts with a different cycle decision |
| Explicit main sleep and explicit nap inputs | Both preserved for all 1,440 starts |
| A four-hour overnight block competing with five hours in the afternoon | Overnight selected in both input orders |

For the isolated block, the disagreement runs from 11:00 through 19:59 local. A 19:59 start can fail the step-day gate and a 20:00 start can pass.
This is a sweep of constructed inputs. It does not estimate the percentage of people affected or count the steps that moved.
It tests the selectors after detection. An optional check-in answer does not perform an edit.

**Decision.** Keep explicit naps protected. Evaluate an early-night fallback against long naps,
daytime workers, split nights, delayed sync and missing next-night boundaries before modifying either implementation.
Compare which wake date owns each step, activity and Effort interval, including across a time-zone change.
No shift in the day boundary was released.

### Two checks still block changes to past scores

1. **Manual edits.** With fixed stages, six of eight writer passes disagreed with a fresh calculation for the edited interval.
   Supplying the recalculated inputs to both test writers reduced this to zero. Five additional comparisons with sparse, late or nap data
   still showed changed-window discrepancies. A complete fix must reconcile session, daily row, Charge and next baseline,
   preserve imports and survive a second sync. See the [earlier replay](morning-evidence-2026-12-25.md#a-sleep-edit-with-sparse-beats-a-nap-or-late-data).
2. **Previous step scales.** The 26-day replay again found three complete older days using an earlier scale. The isolated preview
   repaired them only because the original scale and coverage were known. The [ambiguity example](morning-evidence-2026-12-25.md#why-a-step-recalibration-cannot-safely-rewrite-every-old-day)
   explains why an automatic rewrite is unsafe. The current profile still stores one scale. A replacement strap may inherit it.
   Preserve intentional manual settings. Record and test source ownership before considering a per-device change.

## Independent checks and limits

- [INTERLIVE's step validation guidance](https://bjsm.bmj.com/content/55/14/780) separates duration alignment, reference methods and testing conditions.
  The new check enforces temporal alignment. For accuracy, compare matched walks with independently observed counts across speeds,
  free arm movement, restricted arms and everyday activity. Hold out entire walks and people. Report how many windows were excluded as well as error on retained ones.
- A [2026 systematic review of sleep and subjective reports](https://pubmed.ncbi.nlm.nih.gov/41946254/) found limited agreement.
  Keep subjective answers optional and separate from detected time. A [2026 review against polysomnography](https://pubmed.ncbi.nlm.nih.gov/43207355/)
  reported different performance across stages and limited evidence. Neither review validates this implementation.
  Retain the [two-cohort comparison](morning-evidence-2026-12-25.md) and require participant-level holdouts for any change to the detector.
- A three-night synthetic heart replay checked the calculation path only. No physiological accuracy claim follows.
  A credible comparison needs time-aligned reference beats, motion and coverage information, and recordings from more than one person.
  Check missingness, duplicate timestamps, off-wrist periods and banked beats before scoring HRV.
  Preserve the distinction between [the SDNN export and RMSSD](https://github.com/UtkuDenizAltiok/noop/blob/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701/StrandiOS/Health/HealthKitBridge.swift).

### Reproduce from the app checkout

The following commands use synthetic inputs and the existing developer tools. The two commands marked as expected failures
are stricter open-work checks. They run separately from release verification. Neither writes an app database.

```bash
bash dist/tools/night-lab/run.sh --demo --count 3
bash dist/tools/step-window/run.sh --coverage
bash dist/tools/step-window/run.sh --boundaries
bash dist/tools/step-window/run.sh --boundaries --require-agreement   # expected failure
bash dist/tools/step-window/run.sh
bash dist/tools/step-window/run.sh --preview --require-consistent
python3.12 -I dist/tools/step-window/compare.py
bash dist/tools/sleep-edit/run.sh --require-consistent               # expected failure
bash dist/tools/sleep-edit/run.sh --clipped-inputs
bash dist/tools/sleep-edit/run.sh --scenarios
```

The report comparison matched the Swift fit in all 512 synthetic sets, with 205 accepted and 307 rejected.
Those sets start from already paired counts. The new tests exercise coverage **before** the fit.
For connected testing, first confirm a fresh pulse, a disconnect and a new connection.
Then verify that a known interval recorded away from the phone returns with its original times, once, and survives relaunch.
Only then compare a completed night and a counted walk. No firmware or extra permission is needed for the synthetic checks.

## Verification record

For [build 444](https://github.com/UtkuDenizAltiok/noop/commit/5552686592fa8ca0782fb6ce47efb6f79d6dff38)
the release suite passed 646 storage tests, 2,187 analytics tests, 326 import tests,
2,531 hosted app tests and 127 checks of the cross-platform rules. That is 5,817 passes.
The two optional Xiaomi checks lacked a fixture and the file-protection test requires an iOS host.
The separate 129 focused checks overlap that count. Both Apple targets built.
The strict sleep edit and cycle-selection probes above remain open outside the release suite.
No Android change or runtime test was made. GitHub declined Android CI dispatch with HTTP 422.
All 92 downloaded comparison files matched their pinned Git blob IDs. No third-party source files or individual health records are included here.

The [demo walkthrough](../tools/demo-walk.sh) now compares two frames before accepting a capture.
A single high-contrast frame previously passed while the rings were counting up and Sleep was fading in.
The second walkthrough retried both transitions on a temporary iPhone 17e. Checked the first-use guide, Today, Sleep and Trends.
After settling, Effort matched the suggested range card's current total, Rest agreed on Today and Sleep,
and a disconnected strap was clearly indicated. The evening launch with check-ins enabled showed Today.
The morning sheet was not verified in this walk. Both temporary simulators were removed.

The [shared release](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest) was updated using the
[documented fallback](../WORKFLOW.md#when-github-actions-cannot-start) after the testing workflow also declined dispatch.
Only the IPA changed. The Mac ZIP, both APKs and Lift Log retained the same file IDs and bytes.
All five downloaded files matched the prepared checksums. The public AltStore source and its GitHub copy matched.
The release used iPhone source [e3165cf5c](https://github.com/UtkuDenizAltiok/noop/commit/e3165cf5c01fa392c2c6c9aff4b56a24eef0a701).
Keep the existing installation and update with the same Apple ID.
