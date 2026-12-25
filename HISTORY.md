# History

- **25 Dec — sync completion, battery estimates and late sensor readings.**
  [The review](audits/sync-and-battery-2026-12-25.md) compares seven projects and includes runnable
  database checks. A synthetic recharge exposed a tail of 69 hours and 20 minutes missing from the
  old read. The new query kept the latest valid level. Apple now separates a restored sync time from
  a transfer, preserves pending work and groups repeated refreshes. Both platforms update Stress on
  late intervals or movement and keep dashboard readings with the active band. The two stress
  implementations agreed on 4,096 cases. Full local checks, a temporary iPhone walkthrough,
  [Android CI](https://github.com/UtkuDenizAltiok/noop/actions/runs/51849007507) and all main checks
  passed after three Swift jobs received a Mac on retry. The [shared build](https://github.com/UtkuDenizAltiok/noop/actions/runs/51849007329)
  delivered iPhone 446, universal Mac 202 and Android 561 from `483d21b78`. Verified all five
  downloads and the public feed at `35ed5c3b0`. Cleared generated build products. Radio performance
  and battery life still need a live band.

- **25 Dec — corrected nights, step days, strap changes and restored releases.**
  [The review](audits/measurement-continuity-2026-12-25.md) follows the corrected interval through
  the session, Charge and baseline. The original eight-pass replay went from six disagreements to zero.
  Both platforms matched across 25,920 step-day decisions. iPhone uses per-source automatic fits.
  Apple warnings clear on a device change. All optional update checks read this project's release.
  Recovered GitHub Actions through the fork acknowledgement, kept the Android method budget unchanged
  and passed [Android CI](https://github.com/UtkuDenizAltiok/noop/actions/runs/51831609058) with six
  skips. Full local verification passed with three skips. Reviewed Simple mode on two temporary iPhones
  including the morning sheet. The [staged build](https://github.com/UtkuDenizAltiok/noop/actions/runs/51831608693)
  preserved existing downloads through a Mac runner capacity cancellation. The retry completed iPhone
  445, universal Mac 201 and both Android 560 APKs from `8e721e53a`. Verified all five public downloads
  and the AltStore feed at `41201121a` and removed reproducible compiler output.

- **25 Dec — complete walks and dated iPhone widgets.** [The seven-project review](audits/seven-projects-2026-12-25.md)
  led to build 444, with iPhone source `e3165cf5c` and the [shared release](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest)
  at `555268659`. An interrupted quarter cannot train the iPhone step scale. Widgets distinguish receipt,
  score day and connection. The demo tool retries changing frames. Checked Simple mode on a temporary
  iPhone 17e, 86,400 timeline starts and six walks with every missing, duplicated and restored timestamp.
  Release verification passed 5,817 tests with three skips. Separate reproductions for earlier step scales,
  edited sleep vitals and disagreement between sleep and step-day boundaries stay open. Both workflow requests
  returned HTTP 422. Verified all five public downloads and the AltStore source. The Mac 200 ZIP, both APKs
  and Lift Log kept their IDs and bytes. Removed the temporary simulators and generated build products.

- **25 Dec — permission choices and interrupted routes.** [The shared testing release](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest)
  advanced to `dadac45fb`. Shipped iPhone 443 and universal Mac 200 from `a1b60c4a3`. Setup allows a
  separate choice about notifications. Reopening the app or reconnecting cannot prompt for alarm alerts.
  Paused routes stay paused, save their last points and reject stale locations on restoration.
  Mac unit tests skip normal startup and use synthetic workout data. Verification now rejects an
  interrupted runner. The [checks and limits](audits/permissions-2026-12-25.md) cover 5,801 passes,
  three skips and four separate cleanup checks. GitHub declined both workflow dispatches. The two
  Android files and Lift Log kept their original asset IDs and bytes. Verified the public AltStore
  entry and downloaded all five files. Cleared only generated products and unpacked copies.

- **25 Dec — clearer mornings and dated readings.** [The shared testing release](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest)
  and main advanced to `3469915f8`. Shipped iPhone 442 and Mac 199 from `dee705e90`. Today uses the selected
  day for advice and steps. Simple mode recognizes a break and dates each carried reading. Old or incomplete
  history no longer adds an extra bedtime target. Sleep dates the Rest score and uses a timeline only for
  recorded segments. All 120 synthetic nights now reconcile. No formula, Bluetooth, schema or firmware changes.
  The [research and reproducible checks](audits/morning-evidence-2026-12-25.md) cover 253 BIDSleep nights,
  42 paired replays, 26 synthetic step days, a private-report comparison with 512 phone calculations and
  additional manual-edit scenarios. Two known issues remain in edited heart readings and older step scales.
  The first language check found three uncatalogued phrases. Rebuilt both packages with all ten messages in
  ten languages and checked the compiled text. Final verification passed on `3469915f8` (WhoopStore 646,
  StrandAnalytics 2,187, StrandImport 327, governance 127, Mac 2,507 and iOS simulator). Three tests skipped
  in those counts, two optional Xiaomi exports and one iOS-only protection check. No real strap or Android
  runtime test. GitHub declined Android CI and the testing workflow with HTTP 422. Preserved the two APKs
  from `d0b8954e` and the spreadsheet, with their original asset IDs. Verified all five public downloads,
  the AltStore source and public tag. The release checker also rejected a substituted Mac 198 package.
  SHA-256 for the IPA is `5fdd8356d29ae29dbf50f39a2ef32a12871d173e944d550593d17e8745ec9440`.
  SHA-256 for the Mac ZIP is `c9853d83380e820a724a0504482b3eeae7882d0e13750144e7c26eb73493b2b8`.

- **15 Dec — shared public release.** [Main and testing-latest](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest)
  advanced to `3b7baf774`. Updated the installation guides, rolling AltStore feed and testing workflow.
  Rebuilt and signed the universal Mac ZIP (SHA-256 `ace16e649c4e5f9055fbc31593f6dd512ac1a07fd130e7fe4ce36799cec367c9`).
  Kept iPhone 441, both APKs and Lift Log unchanged. GitHub declined both dispatches with HTTP 422.
  Android source and build job were identical to `d0b8954e`. No Android runtime test. The complete local
  verification passed with three skips (two optional Xiaomi imports and one file protection test).
  The public checker rejected a swapped APK and an incorrect main, then verified the five public downloads
  against the prepared files. A [three-size simulator review](audits/demo-walk-2026-12-15.md) covered light
  and dark screens. Added a reusable demo walk and a check for blank launch frames.

- **15 Dec — GitHub iPhone 441.** Published verified `a1ef6f69c` to `main` and the existing testing release. Backed up 440, replaced only the IPA and updated the release title and notes. All four other asset IDs and hashes stayed unchanged. The shared tag remains on `d0b8954e`. The public download returned HTTP 200 and matched SHA-256 `8e6662250592a274036f1a5484d53d35cc7b251364813fd701322a9a27fdddab`. The new iPhone check rejected the prior package and a wrong build number, then passed against the public file. A synthetic [two-pass replay](audits/whoop5-2026-12-14/feedback.md#following-a-manual-edit-through-charge) showed how an explicit sleep edit can affect Charge. No new algorithm or automatic schedule.

- **14 Dec — private review and local iPhone 441.** App `a1ef6f69c` on `codex/morning-feedback`.
  Uncertain check-ins, one rounded nap question, same-day guidance and saved score context. Reload saved
  iPhone profile inputs after late availability. No migration or formula changes. Reviewed the offered export
  privately. See [the second PSG cohort, breathing checks and edit reproduction](audits/whoop5-2026-12-14/feedback.md).
  The review tools separate morning and later values and give each rating one vote. Seventeen synthetic
  tool tests passed. New behavior was exercised against deliberately broken controls.
  After correcting clock localization and a parity scanner name collision, all verification steps passed.
  The run started on `04ddb53e4` (unchanged packages, 646 + 2187 + 327 tests, one skip).
  The profile fix landed during that run. Rechecked final documentation, translations and ledger.
  The ratchet, clean governance (127), Mac (2496, two skips), simulator and device Release builds covered
  the final revision. Verified the seeded check-in visually, the IPA archive and signature after extraction,
  the app and widget group and the English and German strings. No physical device or Android test.
  The local file and its hash are in [State](STATE.md). Public updates remain at 440 for iPhone.

- **14 Dec — iPhone step calibration and measurement review.** `main` advanced to `632ca8e7b`.
  Motion & Fitness guidance, one permission request on explicit action, no overlapping runs and calibration
  bounded by the active strap’s latest nonfuture sample. No change to Android’s manual calibration.
  Five calibration tests passed after the new tests failed on deliberately broken behaviour. The simulator
  preview exercised four injected access states. A physical phone permission dialog and strap were not tested.
  `verify.sh` passed (WhoopStore 646, StrandAnalytics 2187, StrandImport 327 with one skip, governance 127,
  Mac 2493 with two skips, iOS simulator). The iPhone Release build also passed. GitHub declined to start
  the testing workflow (HTTP 422). The documented fallback replaced only the iPhone file on the existing
  release. Download checked byte-for-byte, HTTP 200, German permission text present, widget retained,
  SHA-256 `08940f775e4126aeaaf95ade9a9fa95e91599e2bc2d027580b87a8b6e8ecb9cf`. The other four hashes
  and the source tag remain from 27 Nov. Previous files saved under the handbook cache in
  `steps-dec14/previous`.
  The [measurement review](audits/whoop5-2026-12-14/README.md) records the developer report repairs,
  sleep-edit issue, 31-person sleep replay and 53-recording breathing benchmark. Eight lab tests passed.
  No change to heart or breathing formulas, sleep detection or score weights.

- **5 Dec — The signing ran out on day 7, nothing was lost; the owner's cases and two decisions:**
  - **What happened:** the free AltStore signing ran out on the evening of 4 Dec ("not available" on tapping). NOOP
    was still started in the background on 5 Dec (cause not identified) and re-offloaded the strap's whole history in
    one burst, heart rate complete through the gap. The owner reinstalled AltStore from AltServer with the same
    Apple ID and tapped Refresh All; NOOP kept running and kept its data. A verified copy of the database taken before
    the renewal (`xcrun devicectl device copy from`, app data container, read-only) is in the private folder.
  - **Found:** a re-score in the middle of that burst showed the first block of a fragmented night as the whole night
    until the history finished (State → open work item 1).
  - **Decided:** daily steps stay strap-only; sleep and nap questions ask for no exact minutes (Rules, 5 Dec). Pages
    updated: Rules, State, Steps (the owner's cases, the pocket-walk test), Workflow (the 7-day signing), Sessions
    (the after-two-weeks prompt), Backlog.
  - **Uploaded with it:** the 30 Nov night-lab pages and `tools/night-lab`, which that session had left unsaved
    (privacy check passed).
- **30 Nov — The night lab (Utku: "improve the readings, the mathematics, the metrics … better than WHOOP"):**
  - **REA route:** analysing the WHOOP Android app with REA was not done (Backlog → Measurement precision).
  - **The lab:** `tools/night-lab` computes the shipped nightly HRV, resting HR and breathing beside candidate
    methods.
    - It calls the app's own functions; its mirror checks are identical to the app's (2000/2000 windows and
      1240/1240 breathing calls).
    - It reads a developer file's database, including a chest strap's beats as the reference.
    - It reads the real schema; checked on the simulator file.
  - **Found:** the breathing rate sits on a 0.25 s ladder; the finer timing was better in the demo.
  - **No extra devices (Utku, same day):** the lab gained the paced-breathing check (NOOP's Breathe tab as the
    known truth) and the per-night share of gap-free windows.
  - **Found, second:** one gap in the beats makes the shipped breathing estimator drop the whole 5-minute window.
    A gap-tolerant candidate is in the lab; both breathing changes together were better in the demo.
  - **WHOOP's app with REA:** asked again with Utku's permission; still not done.
  - **Published work instead:** WHOOP's research definitions and the independent accuracy studies were read
    (Backlog → Measurement precision). The published resting HR and HRV definition went into the lab as
    `last5SWS`.
  - **Recorded:** no app change yet; the candidates are in the Backlog.
- **27 Nov — NOOP 13.0.0, its own project, and a clean project for any agent (chat 11, end):** at Utku's request
  NOOP became independent of the original repository: version 13.0.0 on both platforms (What's New from
  `docs/releases/v13.0.0.md`, the CHANGELOG's 13.0.0 section), `main` fast-forwarded to the product (`d0b8954e`,
  then docs `47135074`), the phone build from `main` (run 46037328950 success; release checked: five v13.0.0
  files, `.ipa` HTTP 200, German strings inside), the old `upstream` remote removed, the
  Lift Log template step moved into `main`'s workflow, `verify.sh` based on `origin/main`. On the Mac everything
  moved into one folder, `~/Developer/noop/` (`app/`, `handbook/`, `noop-private-utku/`, `datasets/`); 17 finished
  worktrees removed after checking each was clean and on GitHub (one parked experiment kept in a backup bundle);
  caches 19 GB → 1 GB. The handbook was rewritten for any agent (AGENTS, README, Rules, Sessions, Workflow with a
  Privacy section and `tools/privacy-check.sh`, a short State) and cleaned of the owner's personal details (figures
  from the owner's nights, strap-log times and readings, phone model and usage, places); its earlier history and pages are
  kept in his private folder (`backups/`, `handbook-personal-pages/`), and the public branch restarts from a clean
  commit. `upstream-check.sh`, `codex-setup.sh` and `ship-build.sh` moved to `tools/retired/`.
- **27 Nov — The rest of Utku's 27 Nov prompt and the final build (chat 11):** on `feat/v6-step7-and-feedback`:
  wake inside the night and the final awakening (`SleepStager.applyWakeRescoring`: Webster's 1982 rescoring rules,
  then the night ends at its last 10 minutes of unbroken sleep; both platforms; new `Tools/SleepPSG --section
  waso`: PSG kappa better for 24 of 31 subjects, worse for 3, "woke" median error 5.5 -> 1.0 min; `a1a9d3c2`,
  `002388ca`) and the Rest score's regularity part measured with the Sleep Regularity Index (Phillips 2017; one
  stored value for the engine and every screen, both platforms, the Rest page and guide say it; `3ff95086`). REM
  measured on PSG (27.5 % of sleep against 23.5 %), not changed; S12 waits for real mornings; S13 not changed
  (the published wearable norm measures a different resting heart rate). Then, at Utku's request to finish every
  open step in the project files: F17 (`901c4b4a`, the classic Charge breakdowns read the row's own night), S7
  (`2c638a91`, the week's WHO minutes from each workout's own heart rate), F12 (`d6114ca3`, Simple Stress skips the
  hidden HRV readouts, measured), S3 researched (no change). F11 handed to the next chat. Final build: see State.
- **27 Nov — the owner's phone feedback and v6 step 7, "Your own sleep need" (chat 10):** branch
  `feat/v6-step7-and-feedback` on the stack: the night's sleep starts at its first 10 minutes of unbroken sleep
  (both platforms; PhysioNet sleep-accel, 31 PSG nights: onset error 15.5 -> 9.2 min, total sleep +22.3 -> +20.7
  min; new `Tools/SleepPSG --section onset`); the Sleep tab says "Fell asleep" and "Woke" with "In bed from .. to
  .." (iOS and Android); the morning check-in no longer comes in the night, "Not now" asks again an hour later,
  "Skip today", a button to answer now, and "Wrong" corrects the night with two time pickers; one sleep need for
  the debt, tonight, the reminder and Rest, chosen (7h 0m to 9h 30m) or automatic with the age (7.5 h from 65),
  both platforms, `.noopbak` key; the iPhone learns the strap's ticks per step from its pedometer on shared walks
  (the phone a measuring stick only). Stack `50cc6307` (StrandTests 2487, 0 failures), phone build `2c23606a`
  (run 45989239030, release checked). After it, naps on iOS: the Swift twin of Android's review-card
  `NapDetector` asks "Did you nap from .. to ..?" on the Sleep tab (`5bd5b4e9`, `c12a86ff`; `verify.sh` all steps
  passed, Mac tests 2489; Android CI 45993651352), not yet shipped. Parked at Utku's request with a full context;
  he will start fresh with the final build and sends no files until he offers.
- **27 Nov — Simple mode v6 step 6, "Welcome" (chat 9):** `feat/simple-mode` `f62dc758`: "How to read NOOP" once
  over Today (presented by the tab shell after the first-run gates and any other sheet, the developer's check-in
  included; "Start here" in the guide), "Getting to know you" on Today for the first 14 nights (counts from the
  Charge baseline's own fold, each gate's constant; replaces the "Early estimate" line and Your day's count),
  More's "My strap" row and group captions, Today's low-battery line at the notification's 15 % (no "not synced"
  line: a false alarm on a 5.0 whose history sync is experimental), the guide's Tonight's goal, Steps and active
  calories, Normal/higher/lower and "How sure NOOP is" (no more "Earlier score"; Rest's WHOOP name is "Sleep
  performance"), Alarms' plain reminder line, Sleep's plain empty state. Stack `86451db1` (Mac tests 2481, 0
  failures), phone build `be30b8dc` (run 45943129095), release checked.
- **26 Nov — Simple mode v6 step 5, "Am I improving?", and the developer loop (chat 8):** step 5 `feat/simple-mode`
  `5a527b2c` (Trends and Workouts in words: a chart says up or down only beyond the wearer's own day-to-day
  spread and the noise of two averages, S14; the week's sentences from the engine's movers and a day-by-day
  check of Effort against each morning's suggested range, F23; a Rest chart; Workouts' "Last 7 days" card
  against the WHO guideline by heart rate, S15, and strength days; one calendar window for the card and the
  list, F25; zone words summed from printed shares). Stack `bc8e6df2`, phone build `2344d79c` (run
  45820069421). The developer loop, Utku's request: `feat/developer-loop` `fc708070` (Test Centre "Developer
  export": one file with `lab.json`, the backup, the Test Centre bundle and a README; the morning check-in before
  the scores, with the sleep-times question), `dist/tools/lab.py` reads it ([page](features/lab.md)).
- **22 Nov — Simple mode v6 step 4, "Is my body all right?", shipped (chat 7):** `feat/simple-mode` `88964c18`
  (the Health monitor opens with a verdict built from the readings it shows, or the illness watch's own card when
  it has something to say; each reading as a row against the band's own range, "In your normal range, 50–62.",
  judged on printed numbers, amber only outside the wearer's own normal; "Long-term estimates" with Fitness age's
  accuracy not overstated; Stress says what its number is made of, names only a reading that moved and never
  advises training; the guide's Stress entry corrected) and `99cc9650` (the sleep-debt lookback counted days on
  the device's clock, one short across a clock change; a step 1 test caught it in a summer-time zone). Found: S12,
  S13, F22. 18 + 1 new tests seen to fail. Stack `1bba3b0b`: `verify.sh` all steps passed (Mac tests 2449, 0
  failures), real-iPhone Release build ok. Phone build `2f59796e`, run 45050199828, success; release checked on 22 Nov: target `2f59796e`, five files (17:34–17:51 UTC), the `.ipa` answers HTTP 200 (sha256 `d3aea17d…`, bundle `com.noopapp.noop`, 12.1.0 (439)), and its `de.lproj` holds step 4's strings.
- **16 Nov — chat 6 closed at Utku's request before its context filled, handover for a new chat:** he asked
  that the step in hand be finished and the project parked (rule recorded). Steps 2 and 3 are shipped (the two
  entries below); nothing is half done. Added for the next chat: the code map for step 4 and what to reuse,
  "learned in chat 6" in the Simple mode page, three findings (S11, F20, F21), the consolidated phone questions
  in State. Scratch worktree, four `tmp/` branches and the Release build cache removed; every worktree clean and
  pushed; no job running.
- **16 Nov — Simple mode v6 step 3, "Sleep", shipped (chat 6):** `feat/simple-mode` `9aba63cf` (everything
  under the hero on the plain canvas so no text sits on the night picture; a readable ring named "Rest" that
  opens the Rest page; "Imported from WHOOP" in words; a "Your sleep need" card with where the need comes from;
  debt in a sentence with advice by size; "Tonight" shared with Today through one resolver; stages against the
  wearer's usual and no laboratory percentages; the trend in hours and minutes). StrandTests 2377, 0 failures;
  8 new tests seen to fail. Stack `67a24b17`: `verify.sh` all steps passed (Mac tests 2430), real-iPhone Release
  build ok. Phone build `0e3454dd`, run 43896083111, success; release checked (target, five files, `.ipa` HTTP
  200 sha256 `ac3b470f…`, `de.lproj` holds the strings of steps 2 and 3).
- **16 Nov — Simple mode v6 step 2, "Tap a score, get an answer", shipped (chat 6):** `feat/simple-mode`
  `8b59779a` (in Simple mode a ring opens a plain page: the number and its word, the last seven days against
  the wearer's usual range, what moved it, what to do, and the statistics page as the last link; the page shows
  the ring's own snapshot; Rest's four parts add up to the ring's number and say what the score really counts;
  the day timeline opens as "Heart rate" alone). Found: the shown Rest score counts a fixed 8 h night and gives
  every night half of its regularity points, so it tops out at 95 (S11). StrandTests 2369, 0 failures; 14 new
  tests seen to fail. Stack `d8ad0466`: `verify.sh` all steps passed (Mac tests 2422), real-iPhone Release build
  ok. Phone build `9b5af016`, run 43849689116, success; release checked, then replaced by step 3's build.
- **16 Nov — chat 5 closed at Utku's request (context full), handover for a new chat:** he will test step 1
  later and asked that building goes on without waiting (rule recorded). Added for the next chat: the code map
  for step 2 and a "how the architect builds" block in the Simple mode page, two helpers
  (`tools/xcstrings-add.py`, `tools/sim-shot.sh`), the updated "Continue building v6" prompt in Sessions, and
  one unverified observation (F19). Scratch worktree and two spare build caches removed; every worktree clean
  and pushed; no job running.
- **16 Nov — Simple mode v6 step 1, "Today answers", shipped (chat 5, built by the architect chat):**
  `feat/simple-mode` `053ef4bd` (score words under the rings, the early-estimate line, a headline for Your day,
  "Tonight" always with a goal that adds catch-up for sleep debt, two-way Charge bars, steps and active calories
  against the wearer's usual day, "Strap not connected" with Connect; 12 new tests, each seen to fail) and the
  warning's W1 `4e7fd6f5` (a changed setting logged once, the limit named in every line). Branch: 2355 Mac tests,
  0 failures. Stack `26f3bfe7`: `verify.sh` all steps passed (2408 Mac tests, 0 failures), real-iPhone Release
  build ok. `testing-build` `ab72270c`, run [43774881413](https://github.com/UtkuDenizAltiok/noop/actions/runs/43774881413)
  success; release target, five files, `.ipa` HTTP 200 (sha256 `f41616e3…`) and its `de.lproj` strings checked.
  Details: [diary, Round 9](features/simple-mode-diary.md#round-9-1516-nov-2026-v6-step-1-today-answers-built-by-the-architect-chat).
- **15 Nov — chat 5: the first-time-wearer walk and Design v6.** Start procedure clean (18 worktrees clean and
  pushed, no job, upstream still `2a1de760`, no maintainer comment). The architect (Fable 5.2, no helper agents,
  Utku's instruction) built the phone's exact code (`testing-stack` `25aa5f38`) for the simulator and walked
  the first launch and every Simple screen: 47 points of confusion and seven science findings
  ([diary, Round 8](features/simple-mode-diary.md#round-8-15-nov-2026-the-first-time-wearer-walk-behind-design-v6)).
  [Design v6](features/simple-mode.md#design-v6-the-most-user-friendly-noop) written: ten rules, one name per
  thing, each screen's wording, the science changes, a seven-step build plan. the owner's sleep-need question
  answered (S1: a flat 8 h for nearly everyone; sources read: NSF 2015, AASM/SRS 2015, Kitamura 2016, WHOOP's
  help pages). Two rules recorded (the architect builds itself; unscientific things are fixed with evidence).
  No app code changed; the phone build stays `218aec72`.
- **14 Nov — chat 4 closed, project tidied for the next chat:** the high heart rate warning passed all five checks
  on Utku's WHOOP 5.0 (strap logs of 12 and 14 Nov; [§12](features/high-hr-warning.md#12-hardware-evidence-utkus-whoop-50-12-and-14-nov)),
  with two small follow-ups W1/W2. Utku set the next direction: Simple mode must become the most user-friendly
  NOOP, not a shorter one (rule in [Rules](RULES.md#settled-decisions)), designed in the next chat on Fable 5.2.
  Cleanup: about 98 GB of rebuildable build folders removed (handbook caches 61 GB → 1 GB, Xcode DerivedData,
  package `.build` folders); 17 old recovery copies and the deleted branches (`tmp/stack-2026-11-05`, `…-05b`,
  `fix/wind-down-one-sleep-need`, fork `testing-stack-next`) consolidated into one verified bundle
  (`~/Library/Caches/noop-handbook/retired/noop-retired-refs-2026-11-14.bundle`, 99 refs); folder
  `~/Developer/noop-hrwarn` added for `feat/high-hr-warning`; State rewritten short (old page in the
  private archive); Simple mode split into a current page and a
  [diary](features/simple-mode-diary.md).
- **12 Nov — chat 4: architect review, two workers, phone build:** Fable 5.2 audited the whole Simple mode diff
  (F15–F18), set the roadmap, designed the [high heart rate warning](features/high-hr-warning.md); Opus 5.5 worker
  chats built "Show everything on this screen" + "Report a problem" + the Lift Log guard (`a639d47a`, `258e0bf2`)
  and the warning (`a2f9547e`..`f80aadc6`), each reviewed line by line (one buzz-gate error in the design caught
  by worker 2; five small corrections sent back). Stack `25aa5f38` (verify.sh all green, 2395 Mac tests, 0
  failures); `testing-build` `218aec72`, GitHub run 43264856702, verified by its files. GitHub first refused to
  start the workflow ("Actions has been disabled"); a Mac-built iPhone file stood in for an hour until Utku
  re-enabled Actions.
- **6 Nov (morning) — Simple mode v4 and two measurement fixes delivered:** Simple Stress and Health, honest "not in yet" and "From <date>" lines; Charge skin temperature in the reader's unit (`2d482919`) and the sleep-debt tile's WHOOP source (`a41d40d7`), both platforms, fork Android CI green, upstream PRs not yet opened (safety check). `testing-build` `5f63e6fa` (stack `af4a35d2`), run [42171643978](https://github.com/UtkuDenizAltiok/noop/actions/runs/42171643978) green, release 436150215 verified.
- **6 Nov (late evening) — plain screen subtitles:** upstream PR [#2903](https://github.com/ryanbr/noop/pull/2903) (`ea831f16`, both platforms; Android's hard-coded subtitles became translated resources; Live's title is now "Live"). Shipped in `testing-build` `1fe468c8` (stack `3f147a69`), run [42120942031](https://github.com/UtkuDenizAltiok/noop/actions/runs/42120942031) green, `testing-latest` id 435819177 verified.
- **6 Nov — Simple mode v3 (plain wording) delivered:** `feat/simple-mode` `5269b8a6`; stack `a863d3c8`; `testing-build` `4d18cf00` (merge route), run [42115214139](https://github.com/UtkuDenizAltiok/noop/actions/runs/42115214139) green, `testing-latest` five assets, IPA HTTP 200, NOOP 12.1.0 (439), release id 435778305. Branch: StrandTests 2320, Tools 338, parity 50, i18n/doc lint clean; stack: Release iPhone build, StrandTests 2337.
- **5 Nov — Simple mode v1+v2 delivered:** `testing-build` `bd98dc41` = stack `0d9c961e` (upstream 2a1de760 + the 11 earlier stack commits + Simple mode v1/v2 + #2897–#2901; #2896's swipe fix inside Simple mode) + template; run [42071541163](https://github.com/UtkuDenizAltiok/noop/actions/runs/42071541163) green, `testing-latest` five assets, IPA HTTP 200, NOOP 12.1.0 (439). Before shipping: Release build for a real iPhone and all 2331 StrandTests green. Six upstream PRs #2896–#2901 opened.
- **10 Oct — community questions actually posted and latest wording verified:** owner corrected assumed sending and authorized agent publication through signed-in Reddit/Discord. One r/NoopBand post, one NOOP `#dev-talk` message, one REA `#general` message; existing GitHub #2752/#1343 edited, no duplicates. All five final texts use owner-requested newcomer wording, ask feasibility and invite experienced help, with GitHub cross-links. Actual URLs/authors/bodies/screenshots verified; early editor failures corrected by Markdown/normal keyboard input, stale Discord previews suppressed. Scope/evidence saved privately; public links in [REA audit](audits/rea-whoop-2026-10-09/README.md#outreach-and-recovery). No original-app analysis/tool installation/app change/personal health publication. Seven own PR heads/full checks/feedback unchanged; six mergeable, #2724 existing conflict. No new watcher/task/release.
- **9 Oct — closing follow-up complete:** authorized [NOOP proposal #2752](https://github.com/ryanbr/noop/issues/2752) published once and mutually linked with [REA Q&A #1343](https://github.com/morluto/rea/discussions/1343); titles/bodies/authors/crosslinks independently read back, zero replies. Three community drafts now include both URLs; owner-instructed assumption of Reddit/Discord sending recorded with unverified external URLs/text, no duplicates/login requests. Current official REA links expose Discord/GitHub, no official subreddit found. Supplied log privately preserved byte-for-byte and newest run separated from older runs: observed 12.1.0 (436), basic live HR/R-R persistence/history acceptance passed; malformed frequency/accuracy/energy unmeasured, no repeat phone/export request. Seven own PRs retain exact heads/full green rosters/no unanswered feedback; #2724's pre-existing merge conflict recorded. Release/run/five assets unchanged, no active fork job. Original WHOOP analysis remains unstarted; no new app implementation/rebuild/release. [REA audit](audits/rea-whoop-2026-10-09/README.md), [repair audit](audits/standard-hr-integrity-2026-10-09/README.md), ignored `private/phone-acceptance-2026-10-09/` and `private/rea-2026-10-09/` own evidence.
- **9 Oct — session closed after community drafts handed to Utku:** he will post later himself, so agent publication/login requests are deferred. Three selected venues/texts retained privately; corrected GitHub #1343 remains published with zero replies. Ten clean code worktrees verified (nine pushed, detached ec329949 preserved); seven PR heads/full green rosters/feedback unchanged. f519e57b release/run/ref/tag/five assets retained; cached IPA SHA-256/CRC/plist 12.1.0 (436) and download HTTP200 rechecked. No task job/stash/Git operation remains; temporary login tabs closed, user GitHub tab retained. Current-worktree inventory corrected. Source/public audits/decisions and same-Mac private evidence preserved; original WHOOP analysis unstarted, phone acceptance/reviews pending, wording/science parked. Next Start checks existing #2747/other PR feedback, then waits if none. Closing proof: `private/rea-2026-10-09/session-close-*.json`.
- **9 Oct — community destinations selected under Utku's explicit delegation:** current upstream links r/NoopBand and Noop Community Discord; official REA invite also verified through public server/channel metadata. Selected one Reddit post and two distinct Discord audiences, with three plain drafts ready and rules/channel checks recorded. GitHub #1343 already published, zero replies at the latest check; not duplicated. Reddit network-security/login notice and Discord existing-account login prevent posting until user sign-in; Safari was in use and left alone. No relevant connector found, no Reddit/Discord message sent. Destination choice no longer depends on Utku; account access is the remaining input. Evidence/drafts in `private/rea-2026-10-09/`, findings in the existing REA audit.
- **9 Oct — original WHOOP app research scope corrected:** Utku clarified that REA should study the original WHOOP app across syncing, data/calculations, sleep/workouts, screens, performance and battery, and asked for everyday language. Initial packet-only focus corrected in the existing audit, State, Backlog and unposted community drafts; existing REA Q&A #1343 title/body edited once and independently read back exactly. No original app inspected, no tool install/app change; genuine package acquisition and scoped static analysis remain the next work. Scope/old/new posting evidence retained in `private/rea-2026-10-09/`.
- **9 Oct — REA assessment and authorized outreach:** pinned 3edb2172 source verified; registry/source version 6.2.0, Android/JADX and Apple/native boundaries inspected, no WHOOP/Bluetooth adapter found in searched families. Potential value is independently validated protocol facts, not a demonstrated score improvement. Source-owned synthetic parser readiness pilot recommended only; no install/execution/app change. User chose REA GitHub publication and will name Reddit/Discord destinations: [Q&A #1343](https://github.com/morluto/rea/discussions/1343) posted once, exact API/text/author/category and public visibility verified, zero replies at readback. Remaining drafts saved privately; seven own PR heads/full green rosters unchanged, no unanswered feedback. [Audit](audits/rea-whoop-2026-10-09/README.md).
- **9 Oct — standard-HR repair delivered as f519e57b:** #2747 d84f5a14 exact eighteen checks/seven actual workflows passed; source/body/eleven-file scope verified, no new feedback on seven own PRs. Combined f5d252c9 local iOS/Android 37922207424/all eleven Swift jobs 37922210902 passed, exact repair source and 50 schema/store/backup files preserved. Testing run 37924869961/release 407854745 passed all four builds (cleanup skipped), five assets/ref/tag/target and IPA HTTP200/CRC/GitHub digest verified: 21,960,388 bytes, SHA256 9538ceb78d6cab0d13b40b9a5742d3a3797a2233df31795b76e65e5d21bbe894. NOOP com.noopapp.noop 12.1.0 (436), widget/background capabilities retained/watch stripped; just update, installation/WHOOP acceptance pending. Monitor exit 0/shipped; staging archived/read back then temporary branch retired, all task jobs finished. Later upstream 18de275e changes Today UI only; no repair overlap/merge conflict, not included or opened as a new task. Public audit/source/CI plus private/cache deep-2026-10-09 preserve recovery.
- **9 Oct — Actions restored and Android regression proof completed:** Utku reported enabling Actions; dispatch accepted at the exact independently saved probe 25e558e5. Run 37920499670 built APK successfully, 12 tests with exactly three intended assertion failures and nine controls passed. Full source tree/workflow hashes restored before temporary branch/worktree retirement. Clean d84f5a14 pushed for final full Android 37921713840. Combined local f5d252c9 includes current upstream/five open app PRs/repair; only derived parity metadata conflicted, regenerated with 290 known findings unchanged. Ten feature source/test files and 50 schema/store/backup source files preserve their verified/installed counterparts. Combined iOS build is active; PR/delivery not yet claimed. Private/cache `deep-2026-10-09/`.
- **9 Oct — independent local checks completed and blocker checkpoint prepared:** 156 core Tools pass with canonical per-process temporary path; same four default Mac alias failures reproduced on unchanged main, no source/assertion weakening. Verified 12.1.0/436 simulator executable launched/rendered initial disclaimer on a disposable empty device, then device retired; original remains shut down/untouched. Unrun negative probe restored to the entire feature tree, hashes verified and temporary remote/local branch/worktree retired after zero-run readback; original commit/patch independently recoverable. Ten clean code worktrees, unchanged testing refs, no stash/Git operation/active fork run. Source remains local-only; current handbook preserves exact Actions recovery, not a completed delivery. Private `deep-2026-10-09/` and cache same name retain proof/draft/recovery.
- **9 Oct — standard-HR field integrity implemented locally:** d84f5a14 gates all three production readers with paired pure predicates before effects. Original Swift fails 80 new assertions, fixed probe passes, shared-predicate/caller mutations fail and restore exactly. 1,771,584 direct cases retain every 1,478,185 complete-field output and newly reject 254,325 malformed inputs. Native protocol 817 and full Apple verification passed (632/2143/327 packages, 127 governance, 2282 macOS, iOS build; existing skips only). Announced Android regression branch 25e558e5 dispatch refused HTTP 422 before any run: fork usage notice despite enabled permissions/active workflow. Owner re-enable requested; Android/PR/combined delivery remain incomplete. Both commits independently bundled/imported/full-fsck verified. [Audit](audits/standard-hr-integrity-2026-10-09/README.md).
- **9 Oct — merged-source retirement and upstream mirror completed:** four own merged-series trees proven, seven old tips independently imported/full-fsck verified from pre-merge.bundle before retiring merged source branches/worktrees. HRV worktree archived through the app. Root/fork/upstream main now eae23433, including 12.1.0 beta; testing refs still c13e8873/ef6216f8. Verified testing refresh remains part of the active repair's final combined delivery. Six remaining PRs retain exact green rosters, no new feedback after Apple verification.
- **9 Oct — session roles clarified and prompts revised:** Start recovers a new chat, finishes eligible carryover/PR obligations, then waits; Deep improvement uses the prepared chat to independently research, choose and deliver one bounded improvement; Deep search researches and saves a recommendation; Finish completes active work and essential existing obligations before handover, parking only for real blockers/limits or explicit deferrals. Canonical prompts/procedures remain in Sessions, with linked Rules/README and no duplicate prompt file. Four prompts, 45 local links and fences checked; setup unchanged and verification/privacy/parity/science/source/job recovery retained. The prior spectral candidate no longer instructs Start to open a new investigation. Verification: `private/session-prompts-2026-10-09/document-verification.json`.
- **9 Oct — four own PRs merged upstream:** #2737 `86e880db`, #2742 `54196f03`, #2738 `88654a00`, #2729 `bba256fa` + `0b729405`. Whole merged-series trees reproduce exactly from submitted heads and are contained in fetched upstream `9229293b`; all ten original heads/full green check rosters unchanged, no new comment/review to answer. Six PRs remain open and merge locally without conflict; API mergeability UNKNOWN. Main remains `8e94d559`, testing stack/build remain `c13e8873`/`ef6216f8`; merged-source retirement, main mirroring and verified testing refresh are pending existing carryover, without a new app operation during prompt revision. Readbacks/source proof: `private/session-prompts-2026-10-09/`.

- **8 Oct, 22:59 TRT — session closed after ef6216f8 installation confirmation:** Utku explicitly said he updated; no strap log, export, diary or special phone test needed for the allocation-only HRV change. Closure readback reconciled thirteen clean code worktrees (twelve pushed; detached wording candidate ec329949 preserved locally), unchanged heads/expected green rosters/comments/reviews for all ten PRs, unchanged upstream mirror, release 407179578's five assets/ref/tag and cached IPA digest. Full verify, combined iOS and ship exit files all contain 0; no local task job or active external run, stash, safety tag or unfinished Git operation. Source, tests, public audit and decisions are saved on the fork; private readbacks/logs/bundles/simulator snapshots/IPA and parked combined candidate remain on this Mac. No handover blocker; next action is one read-only upstream spectral/time comparison after standard recovery. Closure proof: `private/hrv-clean-buffer-2026-10-08/session-close.json`.

- **8 Oct — HRV improvement delivered as ef6216f8:** #2742's exact-head seventeen upstream checks and all six workflow job/step readbacks passed; open/mergeable with no maintainer review. Combined c13e8873 passed local iOS plus Android 37829415471 and eleven Swift jobs 37829420443. Release 407179578/run 37830619829 passed meta/Android/iOS/macOS jobs (cleanup skipped), uploaded five nonempty assets; monitor exited 0/shipped ef6216f8. Target/local+remote ref/tag agree, IPA HTTP200/CRC/plist/widget/background capabilities verified; 21,955,171 bytes, SHA256 af24f640c967f542c19ac2c0477577e7b0491dafd9aa11b82f9e442fc487f091 equals GitHub digest. Old stack/build/tag independently bundled/recovered/fsck before this task's safety tags/source scratch were retired. Thirteen code worktrees clean; parked wording candidate retained, no local/external task jobs. Just update; installation was unconfirmed at delivery and subsequently confirmed at session close. No special phone/data test required. [Audit](audits/hrv-clean-buffer-2026-10-08/README.md).

- **8 Oct — HRV buffer reuse verified and PR #2742 published:** original/candidate cleaned Double bits and adjacency matched directly on 137,267 cases. Final seven alternating Swift -O trials consumed complete outputs and showed 30.0–30.7% less helper CPU (about 2.2 ms per overnight-sized pair); no phone-energy/accuracy claim. Two matched original-Swift oracle tests per platform; separate Swift reset mutations and Android 37826824779 failed their intended assertions, source restored exactly and temporary ref retired. c71b48af full Apple verify: 632/2137/327 packages, all source/parity gates, 127 governance, 2267 Mac tests and iOS build (one import/two Mac existing skips); final Android 37828040856 actual build/full-unit steps passed. PR head/body verified and attached. Combined c13e8873 local iOS, Android 37829415471 and eleven Swift jobs 37829420443 passed. Simulator Stress smoke remained missing-data; original app/DB/preferences restored and verified after shutdown. Old testing refs independently bundled/recovered/fsck verified. Release ef6216f8/run 37830619829 was started; completed delivery proof is recorded above. [Audit](audits/hrv-clean-buffer-2026-10-08/README.md).

- **8 Oct, 21:08 TRT — closed after English-priority correction:** Utku made all language improvements lowest priority and requested a fresh-context handover. Scope frozen; wording branch `0285a675` clean/pushed, full local verification and exact-head Android passed, but incomplete runtime headline comparison, PR and delivery explicitly parked. Local-only combined candidate `ec329949` has a passed iOS build and remains clean/preserved; testing refs/release unchanged. Twelve code worktrees reconciled, no jobs running; nine owner invitations remain posted once with no new maintainer review. Previous simulator app, original database/preferences and normal text size restored and verified after shutdown. Source/evidence/decision locations and one next read-only spectral correctness assessment saved; private/cached evidence depends on this Mac.
- **8 Oct — requested owner review invitations:** all nine open PRs rechecked at their exact heads; full expected green rosters, mergeable, no unanswered reviews. One friendly, distinct user-benefit note tagging `@ryanbr` posted on each and read back; #2738/#2661 descriptions updated with confirmed phone observations. User explicitly authorized these comments. All URLs, exact posted text and before snapshots retained in ignored `private/review-requests-2026-10-08/`; no source/build/release duplicated.
- **8 Oct — Stress phone follow-up and explanation:** Utku reported no apparent problem and supplied the 19:30 strap log; read-only review and byte-identical private preservation complete (`private/session-2026-10-08-phone-stress/`). Completed sync, current live collection and scoring verified; earlier Bluetooth interruptions retained honestly. Log has no Stress publication diagnostics and same version cannot prove latest installation. Utku subsequently explicitly confirmed installing today's latest update through AltStore before his check. No repeat installation/test or `.noopbak` requested. Communication requirement expanded in Rules: explain changed/unchanged behavior, concrete failure example, exact phone actions and expected results. No new source/CI/release work.
- **8 Oct — deeper assessment and Stress freshness repair:** whole-system/source/primary-document review found late cancelled loads; seven original Apple interleavings lost fresh state, seven repaired cases retained it, normal controls identical. #2738 `63e19100`: six Swift/eight Kotlin tests seen to fail, both wiring guards negative-tested, all six exact-head upstream checks, full/quick local checks and exact-head Android passed. Narrowed Android to three reads around external #2725. Same-input simulator normal values/charts/raw digests matched; original DB restored. Combined stack `6c815151` local iOS + Android `37791822785` + eleven Swift jobs `37791827346` passed. Testing build/tag `c8eb1cd0`, run `37793338186`, release `406928323`: all four jobs/five assets and IPA HTTP200/CRC/identity/digest independently verified (21,955,109 bytes; SHA256 `6b4595e0dc98226e30d17d8e27395580e676f80d4f92ce5a3f13602e11794e42`). Old refs recovered/fsck before cleanup. Just update; phone validation deferred/unconfirmed. [Audit](audits/stress-load-cancellation-2026-10-08/README.md).

One line per event: what happened, what it found, the rule it produced. The lessons themselves live in `RULES.md` and
`WORKFLOW.md`; the detailed day-by-day record of the first journey is in this branch's git history before 24 Sep 2026
(`git log --before=2026-09-25 -- HISTORY.md` on the `handbook` branch).

## Journey 1 — the Lift Log and the Live HR banner (2–24 Sep 2026), finished

A gym log book built into NOOP for Utku, then the heart-rate Lock Screen banner. Seven gym sessions and nine strap logs
found every bug that mattered; each fix went upstream to `ryanbr/noop`, whose maintainers merged within hours:
- **9 Sep** #2029 catalog hygiene — the first contribution.
- **14–15 Sep** #2098 the Lift Log's storage (migration `v46-lift-log`, Room twin), #2099 the app; the maintainers added
  #2232 (Kotlin `LiftMetrics` twin) and #2233 (a parity repair our merge had needed).
- **22–23 Sep** #2386 strap log kept on disk within 2 MB; #2402 the standard-HR log line summarised; #2403 Lift Log
  rounds 3–6 (finish flow, max RPE, knock guard, restart survival, no work between taps, the Dynamic Island).
- **23 Sep, NOOP itself:** #2415 Live HR banner pushed only on change; #2416 manual workout one sample a second;
  #2417 707 lines of unused private code removed; #2418 the stress check-in takes each R-R packet once.
- **24 Sep** #2422 merged: live heart rate only while the strap measures it; the banner kept until its switch, "–"
  otherwise (Utku's decision after living with both versions); ryanbr's review answered. Utku's tests on the phone
  confirmed every case but one; the strap's WRIST_OFF dash waited ~2 min for iOS — fixed in **#2437** the same hour
  (a sink read another object's state inside a willSet: `RULES.md` 6), confirmed on the owner's phone.
- **Open at the close:** #2419 (Live notifications: one switch each), #2420 (MetricKit reports into the strap log),
  #2437.

The pattern worth remembering: the bugs that mattered were silent wrong data that passed every test and build — a
value that looks right on screen while being wrong underneath. A real session catches that; a suite does not
(`RULES.md` 3, 12). What found each Lift Log bug: `features/lift-log.md`.

## Journey 2 — NOOP, perfected (from 24 Sep 2026)

- **24 Sep, ~14:15** — Utku opened it: the whole of NOOP perfect, optimised, low usage on phone and strap, better
  algorithms and biometrics than WHOOP, clean code; me as owner and decider. The handbook was reorganised for it
  (branches `handbook`, `testing-stack`, `testing-build`; `RULES.md`, `WORKFLOW.md`, `BACKLOG.md` rewritten; the two
  finished features moved to `features/`). First survey: a 500 ms R-R filler stored as a real beat on WHOOP 5 (#2371)
  leads the backlog; half of all history syncs are an automatic follow-up that finds nothing.
- **24 Sep, 15:00–15:11** — Simulator baseline (Release, 120 demo days, `tools/usage.sh`): still screens cost nothing;
  Today 7 + 22 and Sleep 7 + 17 CPU-s a minute (NOOP + render server), all of it decorative loops.
- **24 Sep, 15:15–16:50** — The daytime sky: its breath moves ≤ 2 of 255 levels, yet it redrew at 20 fps. A first fix
  with `paused:` measured WORSE (render server 22 → 46); a plain still `Canvas` worked. `verify.sh` lost its logs
  mid-run: the macOS test host's `purgeImportTemp()` deletes `noop-*` in the shared temp folder (canary-proven);
  `verify.sh` moved to `~/Library/Caches/noop-handbook/`.
- **24 Sep, 16:30–17:03** — The hero rings: a ring since #1068 (draws `sim.level` only) but still a 60 fps loop, the
  whole sim and the tilt sensor. Stopped once filled: Today NOOP 6.8 → 1.7, Sleep 5–7 + 17–34 → 0.01 + 0.1. Turn cut
  off by an API error at 17:03; resumed 19:01.
- **24 Sep, 19:05–19:45** — The night check found the sky gate too loose (no star drawn until the brightest reaches
  opacity 0.02): the gate now follows the drawable stars. Sky + rings left the render server churning (15–51) with
  NOOP at 0: the header sync ring's paused timeline; drawn still, 0.07.
- **24 Sep, 20:20** — **PR #2444** "today: stop redrawing the sky and the rings while nothing moves" (3 commits: sky,
  hero rings, header sync ring + a census that no animation timeline is merely paused). Today by day 6.7 + 22.6 →
  0.00 + 0.11; night 6.3 → 2.0 in NOOP. Full `verify.sh` passed. Stack `3f88327f`, build **`37408cc`** shipped
  20:42 (run 36040916843; just update).
- **24 Sep** — Utku: "I accept everything you say". Issue **#2446** filed upstream: the macOS app deletes other
  programs' `noop-*` items in the shared temp folder at launch. `BACKLOG.md` 4 (the empty follow-up sync) measured and
  dropped: two small commands and one or two replies in the same second.
- **25 Sep, ~00:05** — Full check-up after two cut-offs: GitHub and this Mac identical, the testing stack proven equal
  to upstream + our four PRs, all PRs green and mergeable; ~20 GB of measuring builds cleaned.
- **25–27 Sep** — Upstream took everything: #2419 via #2480 and #2437 via #2481 (26 Sep, rebased, authorship kept,
  ryanbr's doc corrections and long praise on top), **#2420 and #2444 merged 27 Sep**, and #2446 fixed upstream in
  #2453 (scratch in a folder named for the bundle; legacy scratch swept by exact prefixes). 15 PRs of ours merged.
- **28 Sep** — Utku's check of `37408cc`: all fine; three of my test steps described things the app does not do (ring
  vibration, pull-to-sync, visible stars). The owner's private logs: a
  sync every ~9 min and a 7–9 s CPU re-score after most, each re-reading 30 h of raw data (`BACKLOG.md` A). The owner's backup
  settled #2371: the 500 ms filler appears only below ~110 bpm, never at 110–130 (`BACKLOG.md` B). Fork tidied (four
  merged branches retired, `main` mirrored to `4cdae213`); `tools/rr-fill.py` opens WAL backups (immutable).
- **28 Sep, ~10:00** — Utku: yes to background re-scores at most every 30 minutes, as its own upstream PR (he is not
  sure the maintainers want it). Session closed for a reset with everything recorded; build `0ad5ba9` on his page.
- **28 Sep, 10:10–10:55** — Background re-score spacing (`BACKLOG.md` A option 2) built on `rescore-spacing`
  (`d1f8c9bd`): one rule in `RescoreBackgroundPolicy.decide`; replayed on the owner's private logs, about 70 % less background CPU; tests seen to fail;
  verify passed bar upstream's parity drift. Fork `main` → `fcc384d2`; shipped `8fac9a2` (run 36398385255). PR waits
  on his 29 Sep strap log.
- **28 Sep, 11:00–12:10** — #2371 (`BACKLOG.md` B) built on `rr-whoop5-fill` (`b4b862e9`), both platforms: threshold
  refined to HR < 100 on the owner's backup (private), nightly RMSSD +0.1–0.3%; tests seen to fail on both platforms
  (Android via a throwaway CI branch). PR waits on upstream's parity authority repair. Shipped `eeac53e` (spacing +
  #2371, run 36405967857).
- **28 Sep, ~12:40** — Upstream re-derived its parity authority (`0e524b38`); `rr-whoop5-fill` rebased, derived refresh
  committed (`87ea199a`), full verify passed every step, Android CI green: **PR #2569** opened (#2371).
- **28 Sep, ~13:00–13:45** — Utku's questions: GitHub failure emails (upstream's parity drift on the fork's `main`, my
  missing Room `41.json`, a deliberate seen-to-fail run), a macOS "quit unexpectedly" (my test crashed the test-host
  NOOP while its fix was off; fixed before any commit), closed #2419/#2437 in the PR bar (dismissed; merged via
  #2480/#2481). #2569 went conflicting on upstream's re-derivation: rebased, refreshed (`a5afb4c0`), all green again.
  He declined a local Android SDK and switching off the fork's parity check (`RULES.md`).
- **28 Sep, 14:30–16:45** — Utku: lower usage by cheaper work, not less work (the 30-min spacing stays). Profiled a
  re-score on the owner's backup (private) in the simulator (Time Profiler): `dayStreamFingerprint` was 44% of a warm pass. One-walk
  rewrite, both platforms, equivalence tests vs the replaced statement, seen to fail on both (Android via a
  pre-announced throwaway run): warm pass 1.6 → 1.2 s CPU. **PR #2574**. Found: iOS ends NOOP several times a day
  (each relaunch = a cold pass); the sleep stager over-predicts deep (+5 pp vs PSG, upstream's SleepPSG).
- **28 Sep, 17:00–19:30** — #2569 merged (tree == ours). Shipped `1ad5353` (spacing + #2574 + merged #2569). Cold-pass
  profile: `SleepStagerV2.respRegularity` recomputed ~45M cos/sin a night (13%): per-night twiddle table, bit-identical
  on both platforms, cold pass −10%: **PR #2575**. PhysioNet sleep-accel downloaded (Utku's yes); SleepPSG baseline
  reproduced (kappa 0.363, deep +5.17 pp); per-subject split on branch `psg-priors` (`9787f7ed`): the deep prior alone
  (0.18→0.15) helps 21/31 kappa, 19/31 deep error; the awake half repeats #437. On the owner's nights (private) deep
  fell as expected and REM read high (REM needs R-R truth to fix).
- **28 Sep, 19:30–20:30** — Utku: yes to proposing the deep prior and to asking about a REM dataset. Deep base prior
  0.18 → 0.15 on both platforms with pins, SleepPSG shipped config/variants/README updated (pooled kappa 0.363 → 0.371,
  deep bias +5.17 → +1.32 pp, wake/REM identical): **PR #2576**. REM truth options found: DREAMT (wrist IBI + accel,
  restricted: Utku must register and sign a DUA), MIT-BIH slpdb (18 OSA, 632 MB, open), HMC (151, 12.9 GB, open).
- **28 Sep, 20:30** — Shipped `769113c` (spacing + #2574 + #2575 + #2576; run 36462113779). All three open PRs green,
  no review yet. Session closed for a /clear: profiling harness kept in `tools/rescore-profile/`, throwaway worktrees
  removed, simulator demo data restored, STATE rewritten.
- **28 Sep** — Cleanup for a fresh agent: ~16 GB of throwaway builds, profiling traces, logs and the scratch
  copy of the owner's backup deleted; merged-PR drafts removed from `private/`; simulator reinstalled clean from `main`;
  `BACKLOG.md` rewritten (live / watch / done), STATE rewritten; Utku chose DREAMT for REM (he registers and downloads).
- **29–30 Sep** — Utku registered at PhysioNet and downloaded DREAMT `data_64Hz` (100 participants, 14 GB) with a
  helper script; all 100 files verified against PhysioNet's SHA-256. Script deleted (it put the password on the
  command line; he chose not to worry about that password).
- **28–29 Sep** — Upstream merged #2575 (`f411030e`), #2576 (`bbeb20e8`) and #2574 (`5e204fab`); all three proven in by
  `merge-tree` on 30 Sep, their branches and worktrees retired, fork `main` mirrored to `7f396e98`.
- **30 Sep** — His strap logs of 29–30 Sep read: the 30-min spacing held (2.5–3.1 passes and 15–18 CPU-s an hour,
  from 6.8 and 54); a backgrounded pass costs ~8 s CPU against ~1.5 s in the foreground for the same work; MetricKit
  29 Sep CPU 1 h 10 m (26 Sep 1 h 36 m). **#2612** opened (the spacing, rebased on `7f396e98`, full verify green).
- **30 Sep** — DREAMT in `Tools/SleepPSG` (reader + section 8, R-R live for the first time against PSG): the RSA term is
  informative (AUC deep–REM 0.658) but twice too strong; `respWeight` 0.6 → 0.3 raises per-subject kappa for 61 of 100
  and lowers it for 28. REM fell on the owner's nights too (private, `tools/his-nights/`). The owner's yes; **#2613** opened
  (two commits, both platforms, pins, golden regenerated; Android CI green).
- **1 Oct, night** — Utku away until Friday noon; asked for general optimisation. Findings: sync cadence is no radio
  lever (#1007); the midnight cold re-score is correct invalidation (refactor-only lever); REM emission variants on
  both PSG sets — none improves both, no change; re-score memory 77 MB steady / 144 MB peak on his data (MetricKit's
  358 MB is elsewhere, no kills). Handbook history scrubbed of three per-night lines (his "you decide").
  **#2617** cleanup (15 Swift + 5 Kotlin unreferenced declarations, parity debt down); **#2618** "Use my resonance
  pace" was read by nothing (iOS ignored it, Android always 5.5); screen sweep → **#2619** light-appearance night sky
  held still (its stars lift a pixel ≤ 1.34 levels; Today 2 + 22 → 0.01 + 0.02 CPU-s/min).
- **1 Oct, morning** — the owner saw two Live HR banners. The strap log (build 429 = `a8d25c1`):
  a banner iOS ENDS (its 8-h limit, or an app update) stays on the Lock Screen up to 4 h, frozen,
  beside the fresh one NOOP starts — fix planned (`features/live-hr-banner.md` §6.0). #2618's Kotlin test seen to fail
  on the fork (run 36837267848, 1 of 6,591), description edited. Backup copies deleted; session 3 handed over.
- **1 Oct, ~11:15** — Utku: YES to the silent swiped-away reminder and to iOS's deleted-sleep list (RULES, BACKLOG 0).
- **2 Oct** — ryanbr merged #2612 (30-min background re-score spacing), #2617 (dead code), #2618 (resonance pace),
  #2619 (still light-appearance sky), rebase merges, no comments; proven in by `merge-tree` 3 Oct, branches retired.
- **3 Oct, session 4** — Frozen Live HR banner fixed: simulator proof that iOS still lists an ended banner, drops any
  update to it ("zombie") and discards it on `end(nil, .immediate)`; before/after on the simulator (frozen 85 stacked
  over live 102 → one banner); PR **#2659**. His files read (2–3 Oct logs, backup, export): re-score ~24–32 CPU-s/h,
  cold relaunch + midnight passes 127 of 415 CPU-s, queued "forced" duplicates after offloads (BACKLOG A), MetricKit
  payloads empty, no frozen banner (renewed every open), 12 radio timeouts 03:06–03:21 (no action). His two yeses
  built, each with tests seen to fail, a simulator proof and a full verify: the iOS deleted-sleep list (**#2660**) and
  the silent sync reminder (**#2661**). Stack `b6202262` shipped as **`3772b93`** (run 37136378349); "just update".
- **3 Oct, 18:19** — Utku handed the project over: a friend continues with ChatGPT 6.1. Session 4 finished the work
  in flight and readied the handbook for any AI (README "Handover").
- **3 Oct, 13:51 and 19:34** — two usage-limit interruptions mid-work. Each time the journal ("Now"), `checkpoint.sh
  status --net` and the event log showed exactly what had completed (PR #2659 opened; ship `3772b93` verified at
  19:38), so nothing was repeated or lost. A waiting loop left behind by the second (it watched for a word the ship
  tool never prints) was stopped; `WORKFLOW.md` §2 now names each tool's last words. Handbook uploaded for the handover.

- **6 Oct — folders and access restored (Codex).** Fork cloned at `~/Developer/noop`, handbook at `dist/`, and worktrees restored for all three open PRs; Git author recovered and GitHub keychain login/write access verified; Claude-only steps skipped.
- **6 Oct — developer tools restored.** Command Line Tools 27.0, Xcode 27.0, Homebrew, XcodeGen, gh and Python 3.12 installed; license/first launch complete; iOS 27.0 runtime and a fresh iPhone 17 Pro simulator boot/display check passed, then shut down.
- **6 Oct — saved state reconciled.** #2659 and #2646 merged; #2660 review/catalogue conflict and #2661 default-OFF request recorded; #2613 remains open without review. Main fast-forwarded to upstream `9f98f811`, all six fork CI workflows passed; the proven-merged banner branch was bundled locally and retired; the old staging release was preserved.
- **6 Oct — setup baseline verified.** Quick verification passed: 3094 Swift tests reported (one existing skip), no failures, all lint/i18n/parity gates and 127 governance tests passed; both macOS and iOS Simulator app builds passed; generated plist restored and code worktrees clean. Full hosted macOS tests and phone/strap checks were not run.
- **6 Oct — handbook status tool repaired.** `upstream-check.sh` stopped on an expected merge conflict under `pipefail`; it now handles merge-tree's conflict status and limits git log directly. Syntax and the full live run passed, retaining the known #2660 conflict for the next task.
- **6 Oct — restoration completed.** No app improvement or staging release; no stray job. The next task is #2660's review and catalogue conflict, then #2661's product decision, a verified stack rebuild and the pending phone checks; personal backups/datasets and the former simulator's app state were not recovered.
- **6 Oct — ownership renewed.** Utku delegated NOOP project direction, product/technical decisions, implementation, verification, releases and handbook maintenance to ChatGPT/Codex; plain explanations and numbered real-device steps remain the working agreement.
- **6 Oct — project memory consolidated.** README/RULES/WORKFLOW and backlog priorities updated; seven duplicate agent memories and obsolete copy/hook interfaces removed after retaining useful lessons; recoverable material remains in Git history.
- **6 Oct — Codex entry installed.** Canonical handbook AGENTS and a reproducible installer added; four ignored local code-worktree entries require reading both upstream and fork instructions; no global agent settings or upstream app files changed.
- **6 Oct — continuity tools verified.** Checkpoint/backup/installer sandbox passed 28 checks, including failure reporting, private exclusion, folded uploads, idempotent installation and preserving unrelated overrides; public diff and README links reviewed; temporary bootstrap CLI/link removed after the Homebrew tools were verified.
- **6 Oct — transition complete.** The handbook is the durable project record; current app baseline and release preserved. Next engineering task: #2660 review fixes and catalogue conflict, then #2661 behaviour, a verified staging release and targeted phone checks.
- **6 Oct — standard session prompts added.** README now holds the canonical start/resume and end/handover prompts; recovery reconciles actual state before repeating actions, closure preserves unfinished work and reports failed backups, and every final response ends with simple numbered next steps.
- **6 Oct — current-state cleanup.** Obsolete session-4 wording removed; release details moved out of Now into the fork record. Prompt/links/instruction checks passed and code worktrees stayed clean; no app change or new release.

- **6 Oct — #2660 review addressed.** Rebased onto `9f98f811`, preserved upstream catalogue entries, unhid fresh deletions including cap-evicted hidden markers, and made recompute copy name only the marker change and the 21-day scan; actual Repository regression seen failing then passing, full local verification and fresh simulator walkthrough passed; `e9ee598e` pushed and one review reply posted.

- **6 Oct 2026:** #2661 rebased onto `9f98f811` and unset reminder made opt-in at `7f9fc7aa`; saved choices preserved. Old fallback failed the new test; full local gates, 2,271 Mac tests (two skips, zero failures), iOS build and fresh simulator OFF check passed. Pushed, description updated and one review reply verified. Combined stack `a5168502` compiled for iOS.

- **6 Oct — review fixes delivered:** stack `a5168502` on `9f98f811` passed its combined local iOS build, fork Android `37470127956` and all eleven Swift package/tool jobs `37470132381`. Both #2660/#2661 published heads have all six upstream checks green. Testing build `6de9d6d`, base 12.0.0, run `37471192603`, shipped successfully; release/tag SHA, five nonempty assets and IPA HTTP 200 verified. Release notes updated; just update the existing app. Temporary integration worktree/branch and safety tags removed, simulator parked shut down. Phone notification/deletion/banner checks remain unconfirmed; next correctness investigation is deletion-marker backup/restore on fresh defaults.
- **6 Oct — fresh-start preference saved:** Utku chose a one-time delete-first AltStore reinstall of `6de9d6d`, superseding the update advice; actual phone install remains pending. Future sessions must explicitly classify update versus wipe. Codex awake/context toggle labels and current Mac sleep/lock timers verified; setup advice recorded, no settings changed or app rebuild needed.
- **6 Oct — fresh install and setup reported complete:** Utku says he completed the AltStore fresh install and prior Mac/Codex steps. Initial pairing/sync, silent-reminder test and a normal overnight log are the next phone checks; deleted-sleep/banner checks remain pending. No repeat install/build/ship needed; backup deletion-marker reproduction remains the next engineering investigation.

- **7 Oct — documentation and file organisation:** start/end prompts and continuity/setup consolidated in Sessions; README reduced to a file map, State to current facts, dated verification moved here, duplicated session instructions and completed backlog specs removed. Numbered engineering rules, A–D science evidence and both feature contracts preserved exactly. All handbook links/changed app anchors and GitHub rendering checked; recovery-tool sandbox passed 28 checks. Completed generated caches removed (10,804,318,208 allocated bytes); all logs retained. Existing PR descriptions cleaned with code/evidence unchanged; owner concerns remain answered. App guide navigation/current-history cleanup submitted as #2717 (`3ecf43c5`), with 439 Python tests locally (one skip) plus source/i18n gates. All three expected upstream checks passed; all four PRs are mergeable/green and await the owner.

- **7 Oct — session handover:** Git/upstream/PR/CI/release state rechecked; all five code worktrees clean and pushed,
  no running NOOP build/watch or pending local verification. Four PR heads unchanged, all 32 expected checks passed, no new
  owner concerns; staging remains `6de9d6d`. PR worktrees and ignored evidence preserved; snapshots in
  `private/session-close-2026-10-07/`. Next: recheck reviews, then synthetic deletion-marker backup/restore reproduction;
  phone checks remain pending. Final status found an unrelated CI watcher in `~/Developer/jobcu`; its working directory
  was verified and it was left running. No NOOP blocker or repeat install needed.

- **7 Oct — phone evidence and backup investigation:** build 435’s log confirms WHOOP 5/MG live/history collection; Utku confirmed the three-hour reminder at about 00:32. Main mirrored to `8e94d559`; all four PRs remain green/mergeable with no new concern. Production Apple export/restore reproduced lost deletion suppression on fresh defaults (28 synthetic assertions), while same-device defaults retain markers; Android stores them in its database. Runnable private evidence and a storage-discussion issue draft retained; no production fix/release, publication awaiting approval.

- **7 Oct — backup report published:** Utku approved reporting and delegated the decisions/follow-up; #2720 posted with the synthetic reproduction and storage alternatives, then read back to verify author and exact body. No response yet, no app change/release needed; the same approval must not be requested again.

- **7 Oct — sensor/biometric audit and first repair:** reviewed transport/clock/wear/storage, HRV/vitals, sleep, scores/baselines, confidence and export on `8e94d559`; runnable synthetic replay confirmed SDNN's missing quality gates, amplitude-cancelling spectral units, long-record grid sensitivity, empty respiration baseline consumption and truncated standard-HR fields. No accuracy tuning or hardware claim. Daily SDNN repair #2722 (`b6e53f38`) reuses both existing gates; three regressions failed before the fix on Swift and Android, then passed with an eight-case raw Double-bit oracle and supplied-sleep integration assertion. A newly unused Kotlin consumer was preserved instead of refreshing authority; the old coarse-time SDNN fixture expectation was corrected while its other measurements stayed asserted. Full verify passed: 632/2139/327 package tests, 127 governance, 2267 Mac tests + iOS build (one import/two Mac skips); fork Android `37595282200` and all 17 upstream checks green. The preceding Android regression roster was 6641/6 skips. [Detailed audit](audits/biometric-pipeline-2026-10-07/README.md), private evidence `private/session-2026-10-07-biometric-audit/`. Combined `0768710f` iOS build, Android `37596595347` and 11 Swift jobs `37596598246` passed; release is tracked in State.

- **7 Oct — biometric testing update shipped:** combined stack `0768710f` on current upstream + #2613/#2660/#2661/#2722 shipped as `01b55ac2` (run `37597587148`, release `405571964`); all four required jobs passed and five nonempty assets/tag/target/IPA HTTP 200 verified. Downloaded IPA size/digest and plist confirmed `com.noopapp.noop`, display name NOOP, 12.0.0 (435); just update preserves existing data, version header alone cannot confirm installation. Temporary stack checkout/branch and safety tags removed after old tips were bundled and verified in cache. Phone installation/normal-strap observation remain pending; next correction is unusable optional Charge baselines.

- **7–8 Oct — same-output RHR processing:** #2724 (`14783994`) replaces repeated per-bin night scans with an occupied-bin integer sum/count accumulator on Swift/Kotlin; 12 compiled original Swift outputs plus the 768-case digest match exactly. All three new Swift tests failed on an endpoint mutation, restored SHA-256, then 101 targeted tests passed. Seven alternating release-optimised trials measured dense CPU −93.9–97.3%, sparse −88.4%, about 2.6 ms saved per dense floor/diagnostic pair; process footprint 6.95 → 5.73 MB includes the harness, no phone-energy/accuracy claim. Full verify `035b6ab1` passed 632/2138/327 package, 127 governance, 2267 Mac tests + iOS build (one import/two Mac skips); final Kotlin-only warning cleanup leaves Swift/app/tool bytes unchanged. Final Android `37683254213`, all source/parity gates and 127 clean-head governance tests passed; 18 upstream PR checks green, no review. Guarded authority refresh adds the paired accumulator (224 → 225), no waiver. Combined `979a2baf` iOS, Android `37684687935` and all 11 Swift jobs `37684692663` passed. [Reproducible audit](audits/rhr-one-pass-2026-10-07/README.md); release still tracked in State.

- **8 Oct — requested session close:** Utku asked to close while testing release `f60718a9` / run `37685742398` remained active; meta/Android/iOS succeeded, Mac still building. Verified #2724 and all code/evidence preserved; exact running monitor, scratch checkout, safety tags/bundle, remaining asset verification and one resume action recorded in State. Phone installation/export deferred; no build failure or external blocker.
- **8 Oct — fresh-chat handover clarified:** Utku confirmed that ending means starting a new chat with a fresh context window; Sessions now states this explicitly and requires the canonical prompts when giving session instructions. During this follow-up, all four release jobs completed successfully at `f60718a9`, all five expected asset names appeared, and the existing monitor exited with `shipped f60718a9`. Independent asset/tag/IPA checks and safety-ref cleanup remain parked for the next chat; no new app work or phone action started.
- **8 Oct — session prompts and procedures strengthened:** Utku requested continuity without abrupt abandonment or new task sprawl. Sessions now specifies one objective, recovery before action, finishing the current short operation to a safe boundary, separate preservation of source/new files, recoverable job evidence, honest verification/delivery states and a readback of the uploaded handover. Manually reviewed interrupted-work scenarios; two canonical prompts, local links/tool paths, code fences and whitespace checked. Existing authority, deferred phone work and the release-verification resume action remain; no app changes or new release.
- **8 Oct — final close with the revised prompt:** Utku invoked the canonical end prompt. Rechecked clean/pushed PR worktrees, completed release `f60718a9`, no running build/test/release jobs, and eight named source/evidence locations. Private files, logs, the local scratch checkout and safety refs are retained. Remaining release download/tag/IPA checks and their success/failure actions stay in State; phone work remains deferred. No new app work and no handover blocker; handbook saved/uploaded for a fresh chat on this Mac.
- **8 Oct — recovered RHR delivery completed:** followed fresh-session recovery; six PR heads/green check rosters unchanged, no unanswered review, issue #2720 still awaiting direction, no active jobs. Existing run `37685742398` passed the exact four required jobs at `f60718a9` (conditional cleanup skipped), release `406156870` held five uploaded nonempty assets. Refreshed the stale local rolling tag from `01b55ac2` to the exact remote/release/build head after independently importing both old tips from `rhr-one-pass/pre-rhr-staging.bundle` into an empty Git repository and passing full `git fsck`. IPA HTTP 200, 21,953,254 bytes, all ZIP CRCs passed; app/widget identities correct and SHA-256 `41872d7c558ad1ebcdb31a6339ec78ea3795b1706b19f22063b8359f9ed18b1a` matched GitHub's digest. Release/asset identities rechecked unchanged after download. Only the recorded clean stack scratch/branch and two local safety tags retired; all seven code worktrees configured again. No app edit, rebuild, workflow dispatch or phone request. Private `release-*-f60718a9.json` reports and cached IPA/bundle/logs retained; phone work stays deferred, future installation is just update. Next code task is optional Charge baseline omission/preservation.

- **8 Oct — whole-app review and Charge eligibility repair delivered:** refreshed the pipeline/resource/validation priorities with primary-source context, then fixed the confirmed respiratory/optional-Effort BaselineState gate on Swift/Kotlin. Score, respiratory driver rows and diagnostic terms now use the same eligibility; provisional/trusted math and all weights unchanged. Six tests cover 625 score cases plus driver/trace/missing/cold-start cases; five failed on original Swift/Android, four gate mutations failed and restored exact bytes, then 70 targeted tests passed. A compiled original-math 25-case raw-bit oracle matched both platforms; all nine originally eligible pair controls unchanged. Full `3e59a667` verify passed 632/2141/327 packages, 127 governance, 2267 Mac tests + iOS build (one import/two Mac skips); Android `37740134786` actual build/unit step passed. Original `37739654819` compiled then failed exactly five expected new tests among 6643/six skips; throwaway ref retired. PR #2729 published/read back/attached, stable 17/17 upstream successes, no review. Combined `858d8c99` on unchanged upstream `8e94d559` passed local iOS, Android `37742118268` and all 11 Swift jobs `37742121423`. Release `e722e0c4` / run `37743306160` / release `406540342` passed four required jobs (cleanup skipped), five nonempty assets/tag/target/IPA HTTP 200, ZIP/plist/widget and GitHub SHA-256 digest checks (21,953,533 bytes). Monitor exited with `shipped e722e0c4`; independently recovered old stack/build bundle retained before scratch/two safety tags retired; eight code worktrees configured. WHOOP5/iPhone16 testing offer recorded; just update, no confirmed phone installation/accuracy/energy claim. Simulator launch reached initial disclaimer only and was shut down. [Research, preregistration and replay](audits/charge-baseline-usability-2026-10-08/README.md); private/cached reports/logs/IPA/bundle retained. Next correctness task is coupled spectral units/resolution/timing.

- **8 Oct — reusable deep research prompt:** added the canonical 461-word improvement prompt to [Sessions](SESSIONS.md), linked from README. It calls for original whole-system ideas, primary-source research, measured efficiency with quality preserved, one bounded verified implementation/delivery, WHOOP 5.0 phone tests and durable checkpoints. Recovery found clean/pushed code worktrees and no running jobs; current app delivery remains complete. Original start/end prompts unchanged; three prompt blocks, Markdown fences, local links and whitespace checked. App priorities and deferred phone/data tasks retain their saved status.

- **8 Oct — simplify documentation without reducing quality:** Utku rejects extra prompt copies and requests simple code/files/workflows/docs while preserving human usage/setup/contribution guidance; standing rule saved. Reviewed 126 app Markdown files and existing cleanup tracker #2708, then updated existing docs PR #2717 at `34c9eeac` rather than opening a duplicate. Retired four completed execution recipes (3,499 lines); both design bodies, useful Android manual checks, distinct Oura BLE record and 120 other pages preserved. Exact originals remain at verified GitHub commit links. Branch Markdown 127→123, net −165,323 bytes; app source/tests/tools/workflows/config unchanged. Local link/render/source-hygiene/protocol/reference/i18n checks passed; exact three-check upstream roster green (37750786309/37750786251/37750786331), actual 234/50/2/153 Tools tests. Final title/body read back, open/mergeable/no review. Handbook agent entry now links canonical procedures; Backlog/Now repeated completed facts removed, full setup and start/end prompts preserved, checkpoint/installer regressions passed. Proof in ignored `private/organisation-audit/doc-simplification-2026-10-08.json`, HTML/CI log in cache `doc-simplification-2026-10-08/`. No new app release/phone task. Next bounded cleanup: reconcile reported network/privacy-document contradictions under #2708; spectral candidate queued.

- **8 Oct — short research entry, one canonical procedure:** Utku delegates whether prompt indirection is useful. Sessions now has a 29-word research entry pointing directly to its start and research procedures in the same file. All five detailed research/quality/delivery paragraphs retained verbatim; shared recovery reused rather than copied. Start/end prompts and complete recovery/handover/setup sections unchanged; procedure target, local links/anchors, fences and whitespace checked. No expansion script, duplicate prompt file or app action. Existing documentation priority and phone/data deferrals remain.

- **8 Oct — session closed for a fresh chat:** followed Sessions end procedure with scope frozen. Eight clean/pushed code checkouts, all seven exact PR heads and expected green check counts, no unanswered reviews, upstream `8e94d559`, no running/queued fork CI or local job, Git operation, stash or temporary safety ref. Located retained documentation/Charge evidence, logs, IPA and both old-tip recovery bundles without deleting or rerunning work. Prompt simplification and docs PR delivery complete; maintainer decisions and phone/data tasks remain pending/deferred. Current handbook read back; exact next safe action remains checking #2717 before bounded privacy/network-document reconciliation. Fresh chat on this Mac is safe; private evidence remains local. Readback in ignored `private/organisation-audit/session-close-2026-10-08.json`.

- **8 Oct — network/privacy reconciliation:** #2737 (`a4f14442`) makes Privacy/security §1.1 the canonical direct-HTTP inventory and corrects permission, default/payload, AI key/brief/chart and macOS sandbox claims across six guides. Platform services are separate; practical instructions and three old anchors retained. Source-backed review plus official Android/Apple/GitHub references; all 126 Markdown targets, seven new fragment links and six GitHub-rendered pages checked. 120 other Markdown files and runtime/test/tool/workflow/config trees unchanged. Local source hygiene/i18n passed; exact-head Source/i18n/Tools runs `37777649489`/`37777649539`/`37777649601` and all three expected check-runs passed. Actual Tools suites: 234 capture (one existing skip), 50 acceptance, two R-R, 153 core. Six published blobs and PR body matched byte-for-byte; open/mergeable/no review. No app release or phone task. [Audit](audits/network-privacy-2026-10-08/README.md), private recovery/results and cached HTML/CI logs retained; spectral correctness remains next.

## Verification archive — through 6 Oct 2026

Moved from State on 7 Oct so the active handover stays short. These are dated results, not new runs.


- **Integration and ship, 6 Oct:** local combined iOS build passed at `a5168502`; fork Android `37470127956` passed
  its one job and Swift Packages `37470132381` passed all 11 expected package/tool jobs at that exact head. Expected
  names/counts and every conclusion checked, evidence in ignored `private/stack-{android,swift}-ci.json`. Both
  reviewed PR heads have six green upstream checks. Ship `6de9d6d` / run `37471192603` completed and
  assets/tag/download verified as above. No running build remains.

- **Review fixes, 6 Oct, based on `9f98f811`:** full `verify.sh` passed at #2660 `e9ee598e` and #2661 `7f9fc7aa`:
  packages 632/2,135/327 (one import skip), all lint/i18n/parity gates and 127 governance tests, Mac 2,272/2,271
  respectively (two existing skips, zero failures), both iOS builds. Generated plists restored; logs in cache
  `verify/<head>/` and `<feature>-review/verify.out`.
  #2660 actual Repository regression: five targeted tests, four expected assertions failed on old code, then passed.
  Both revised strings extracted by compiler and present in all ten built locales. Fresh simulator proved old marker
  clearing, a real fresh delete visible over an orphan hidden token, and Hide persistence after relaunch; synthetic
  data has no raw stream, so regeneration is not claimed. #2661 four targeted tests: old fallback fails the
  unset-default assertion, fix passes and saved ON/OFF persist. Native fresh screen shows OFF with the existing
  three-hour/no-sound copy. Notification delivery remains a phone check.

- **Session continuity, 6 Oct:** two canonical start/end prompts saved in README; every final response ends with
  one to three simple numbered next steps, or "No action needed" plus what comes next. Recovery uses saved state and
  actual Git/PR/CI/release evidence. End-of-session handling preserves unfinished work and names failed backups.
  Prompt requirements, instruction consistency, local README links and expected public paths checked; four clean code
  worktrees still point to the canonical handbook AGENTS. Evidence: `private/session-prompts-checks.log`.

- **ChatGPT/Codex transition, 6 Oct:** mandate and product/technical decision authority recorded in README/RULES;
  canonical handbook `AGENTS.md` added, and `codex-setup.sh` installed ignored local entries in all four code worktrees.
  Seven redundant agent-memory files and their copy/hook interfaces were removed after retaining useful facts in the
  handbook; Git history preserves them. Checkpoint/backup/installer sandbox passed 28 checks, shell syntax passed,
  and the public diff and local README links were checked. Evidence: `private/codex-transition-tool-tests.log` and
  `private/codex-transition-public.diff`. Upstream code and the previously verified app baseline are unchanged.

- **Mac setup baseline, 6 Oct, clean `main` `9f98f811`:** `verify.sh --quick` passed every step on full Xcode:
  WhoopStore 632, StrandAnalytics 2135, StrandImport 327 (one existing skip), zero failures; doc lint, i18n, parity ledger,
  ratchet and 127 governance tests passed. Logs: `~/Library/Caches/noop-handbook/verify/9f98f811/` and
  `baseline-xcode-9f98f811.out`. Initial Command Line Tools/Xcode-license failures are archived in
  `baseline-clt-9f98f811/`; they were resolved before the successful rerun.
- **App readiness, 6 Oct:** XcodeGen generated the project; `Strand` macOS and `NOOPiOS` generic iOS Simulator builds
  both passed with signing disabled. Logs: `~/Library/Caches/noop-handbook/restoration-app-builds/{mac,ios}.log`.
  The generated Info.plist difference was saved there and the tracked file restored. Hosted macOS `StrandTests`,
  phone/strap behaviour and a signed device build were not run in this setup task.
- **Tools and access, 6 Oct:** Xcode 27.0 (`27A266a`, first-launch check passed), Command Line Tools 27.0, Homebrew 7.0.8,
  XcodeGen 2.46.0, GitHub CLI 2.102.0, Python 3.12.15. iOS 27.0 runtime `24A434` installed and a simulator boot/display
  check passed. `gh auth status` confirmed `UtkuDenizAltiok` using the macOS keychain; fork ADMIN, upstream READ;
  fork push dry run succeeded. Repository-local author matches the existing handbook author. Claude-only steps skipped.
- **Fork CI, 6 Oct, mirror `9f98f811`:** all six workflows completed successfully: Android 37453629687,
  Swift Packages 37453629659 (all 11 jobs), Source Hygiene 37453629646, Parity Governance 37453629632,
  Tools Python 37453629593 and i18n 37453629544. Android validation remains in CI; no local Android SDK is needed.
- **Session checks, 6 Oct:** `checkpoint.sh status --net` confirmed clean, pushed code worktrees and no stray job.
  `upstream-check.sh` completed across all three PRs and current reviews after a small handbook-tool repair: handle
  merge-tree's expected conflict exit status, and use `git log -n 30` to avoid a `pipefail` exit through `head`.
  Bash syntax and the live run passed. The #2660 translation catalogue conflict was app work and is now resolved in its verified rebase.

- **Background re-scoring on the owner's phone** (private strap logs, build `769113c0`): with the 30-minute spacing
  about a third of the passes and of the background CPU of the days before it. A backgrounded pass ~8 s CPU (median), a
  foreground one ~1.5 s for the same work. Cold passes: midnight 33 s CPU (0/7 days reused), iOS relaunch 20 s
  (assertion expired), foreground relaunch 5 s.
  Later logs (builds `a8d25c1`, 429): about 24–32 CPU-s an hour; cold relaunches and midnight about a third of a
  night's re-scoring; queued forced duplicates ~40 CPU-s (`BACKLOG.md` A, B). MetricKit payloads empty those days.
- **Phone (MetricKit, the owner's phone, private):** background CPU fell by about a quarter between builds `37408cc`
  and `769113c0`; peak memory about 350 MB and disk writes about 200 MB a day both times.
- **Re-score cost, simulator, the owner's backup (private)** (`dist/tools/rescore-profile/`): upstream `0c982899` warm 1.6 s / cold
  4.7–5.0 s CPU; #2574 warm 1.2 s, #2575 cold 4.4–4.5 s (both merged). Next warm costs: the fingerprint (25 %) and
  re-reading today's R-R window (17 %).
- **Screens, idle 60 s, simulator, demo data, light, night (1 Oct):** Trends/Sleep/Coach/More NOOP 0.00 + render
  0.01–0.02 CPU-s/min; Today 1.9–2.2 + 22.1 on `main` → 0.00–0.01 + 0.01–0.02 with #2619; Today in DARK at night
  (twinkle by design) 1.97 + 21.82. Re-score memory on his data: 77 MB steady, 144 MB peak.
- **Sleep staging vs PSG** (`Tools/SleepPSG`): sleep-accel n = 31 (no R-R), with #2576 kappa 0.371, deep 15.09 % vs
  13.76 %. DREAMT n = 100 (R-R live; clinical, median AHI 13.5): shipped at respWeight 0.6 kappa 0.208, wake 6.9 %
  vs 25.1 %, deep 12.8 % vs 3.4 %, REM 19.9 % vs 10.5 % of the night; at 0.3 (#2613) per-subject kappa 0.204 → 0.216,
  61/28 subjects. On the owner's nights (private, `dist/tools/his-nights/`) REM fell at 0.3 and stayed high even with the term
  off (`BACKLOG.md` C).
- **Last full `verify.sh` runs, all steps passed (3 Oct, on `6ce65730`):** #2659 `a64d8474` (macOS 2,271), #2660
  `3869d0b2` (2,273), #2661 `60793987` (2,272) — WhoopStore 632 · StrandAnalytics 2114 · StrandImport 327 · doc lint · i18n ·
  ledger · ratchet · governance 127 · macOS with only the two `TodayCarryOverTests` · iOS build. Earlier: #2617
  `4d3e6c89` (run alone), #2618 `194b0687`, #2619 `7e7cf01f`
  (1 Oct); #2612 `47254b18`, #2613 `29f43bb2` (then `ca008aba`, test comments only: its tests + doc lint re-run) —
  WhoopStore 631 · StrandAnalytics 2102–2103 · StrandImport 327 · doc lint · i18n · ledger · ratchet · governance 127 ·
  macOS 2,254–2,260 with only the two `TodayCarryOverTests` · iOS build. Never run two verifies at once (shared build
  cache and test host; 1 Oct two overlapped and the result had to be redone).
