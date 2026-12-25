# Workflow

How work on NOOP 13 is done. The app's `AGENTS.md` and `docs/CONTRIBUTING.md` still apply; this page adds what
this project and its owner need. Commands run from `~/Developer/noop/app` (the app checkout); the handbook's tools
are reached there as `dist/tools/` (a link to `../handbook`), and each tool explains itself in its first lines.

## 1. Privacy: what stays on the owner's Mac

The `main` and `handbook` branches are public. The owner's personal data never goes into either, in any commit.

- **Private** means anything about Utku as a person: his strap logs, backups and developer files; heart rate, HRV,
  sleep stages or any reading from the owner's nights and days, with or without times; device and phone-usage
  figures (MetricKit, battery); where he is (time zone, places); age, body or health details; his messages quoted
  beyond the project decision they record.
- **Where it lives:** `~/Developer/noop/noop-private-utku/` (outside every repository). The handbook reaches it as
  `handbook/private` (a link, ignored by git), so the tools' inbox and event log (`dist/private/lab-inbox/`,
  `dist/private/events.log`) land there. Its `README.md` lists what is inside.
- **The owner allows the working agent to read and use it** to develop and check NOOP (27 Nov 2026): his real
  nights are the best evidence there is. Use it locally; publish only conclusions that contain none of it, worded as
  "checked on the owner's nights (private)", never his numbers.
- **Before every push**, run `bash dist/tools/privacy-check.sh` (it scans the handbook and the app's tracked
  docs for the usual leaks: figures from the owner's nights, a phone model, MetricKit figures, places, e-mail
  addresses). Fix every hit or
  explain why it is not personal. Commits use the GitHub noreply address already set in `git config user.email`.
- Public PSG datasets (PhysioNet sleep-accel) are not private; a restricted one (DREAMT) is used locally and only
  its aggregates are published.

## 2. Verification

`bash dist/tools/verify.sh` runs the whole loop, cheapest first, and names each log: package tests (WhoopStore,
StrandAnalytics, StrandImport), doc-comment lint, the i18n gate against `origin/main`, parity ledger, parity ratchet,
parity governance tests (on a clean checkout of HEAD), `xcodegen`, macOS tests, iOS build. `--quick` skips the Xcode
app targets. For another worktree: `NOOP_REPO=<path> bash dist/tools/verify.sh`. About 25 minutes in full.

- **Commit before `verify.sh`, and run one at a time** (it tests a clean checkout of HEAD; two runs share the build
  cache and the macOS test host). A failing step does not stop the run. Check the result of every step.
- **Tests need no permission clicks.** Use the generated Strand test action and the same
  `BUNDLE_ID_PREFIX=com.noopapp.unittests` override as `verify.sh` for focused local Mac runs.
  The test action selects an empty scene before app startup. Inject synthetic location clients,
  private preferences and test collectors. Never grant, revoke or reset a person's system permissions
  for a test. Treat an unexpected prompt as a defect. The Mac check requires a successful runner,
  a passing full suite and the completion marker.
- **Android is tested on GitHub.** Run `gh workflow run "Android CI" --repo UtkuDenizAltiok/noop --ref <branch>`
  for changes under `android/`. Require a green result on the actual Kotlin changes. The workflow summary
  reports JVM test counts and analysis method sizes. The testing build separately assembles and checks
  both APKs. Do not install an Android SDK, run an emulator or add remote simulations.
- **A fork can still block runs after the API says enabled.** If dispatch returns 422, compare the
  repository Actions settings and workflow state with the signed-in [Actions page](https://github.com/UtkuDenizAltiok/noop/actions).
  On 25 Dec the fork acknowledgement on that page was the missing step. Review the workflows before
  re-enabling them. Verify by dispatching Android CI and checking its conclusion. Leave unrelated
  disabled workflows and token permissions alone.
- **Build both Apple targets locally** (`Strand` for macOS, `NOOPiOS` for iOS); nothing else compiles app-target
  Swift before shipping. `xcodegen` rewrites `StrandiOS/Resources/Info.plist`: `git checkout` it afterwards.
- **A new test must be seen to fail:** copy the changed file aside with its sha256, break the rule, run the test,
  watch it go red, restore, `shasum -c`. Tests run inside a copy of NOOP on the Mac: fail, never crash.
- **A failing GitHub run emails the owner.** Announce a run that is meant to fail before starting it.
- **Run the app.** Simulator walks catch layout, copy and reload bugs no test does. `dist/tools/sim-shot.sh
  <name>` takes a screenshot; `xcrun simctl launch "iPhone 18 Pro" com.noopapp.noop --demo-seed` seeds 120 demo days
  (no strap heart rate, so the engine's pass ends at once: values it stores, such as the sleep need or the sleep
  regularity index, cannot be seen there; prove them with tests). More simulator recipes: `features/simple-mode.md`
  → "How to work".
  For a clean run, use `bash dist/tools/demo-walk.sh iPhone-17e light` or
  `bash dist/tools/demo-walk.sh iPhone-SE-3rd-generation dark` after verification. The tool creates a temporary
  simulator, installs the debug build and saves screenshots locally before removing only that simulator.
  It compares two captures of the central screen area and retries when content is blank or still moving.
  Inspect every screen. Stable captures can still show the wrong screen. Time of day can gate the check-in.
  To check the morning sheet in the evening, prefix the demo command with
  `SIMCTL_CHILD_TZ=America/Los_Angeles` if that zone is in the morning. Choose a zone where the
  app sees about 10 or 11 am. This changes the launched process's local time zone for this test only.
  Confirm the sheet actually appeared. The simulator status bar may still show the host time.
  Also check a retained demo store after time away.
  Keep examples synthetic. A simulator cannot establish how the strap syncs or how accurate its readings are.
- **Report faithfully:** a failing step is named with its log; a skipped step is said to be skipped.

### Reading a strap log

The owner saves it from More → App → Test Centre → Strap log → Save…; it holds personal data: read it from the
private folder, quote only what a finding needs, never commit it. `python3 dist/tools/hr-timeline.py <log>` shows
heart rate, silences, wrist on/off, banner steps and app runs; `python3 dist/tools/strap-log.py <log> runs|taps|
steps` lists app runs, double-taps and Lift Log steps. One log covers about the last day (2 MB cap, #2386). A log
proves what NOOP did and when, never what iOS drew.

## 3. Parity: Swift and Kotlin byte-identical

Android is an independent reimplementation; analytics and stored data must be byte-identical (app `AGENTS.md`).

- **Oracle, not reading:** compile the Swift side standalone (`swiftc -O twin.swift main.swift`) over thousands of
  generated inputs, print an FNV-1a hash and a few cases, and paste them as the Kotlin test's expected literals; the
  same generator in a Swift test pins the other direction (examples: `SleepWakeRescoringTests`,
  `SleepRegularityIndexTests`). `dist/tools/oracle/` is an older harness to copy.
- **Ledger and ratchet:** `Tools/parity_ledger.py` must report no new finding; a new twin pair needs
  `--refresh-derived --base origin/main`, never a hand edit. Nested functions count as functions: write small
  helpers as closures. Ratchet against `origin/main`. Python 3.12 (`/opt/homebrew/bin/python3.12`) runs these tools.

## 4. Public builds for Android, macOS and iPhone

`main` is the product and the build branch. The workflow "Testing build (fork)" builds iOS, macOS and Android from
the ref it is given and refreshes the shared public testing release at
`https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest` (bundle `com.noopapp.noop`, "NOOP Staging").

1. `verify.sh` all steps passed on the commit; Android CI for Kotlin changes; a local Release iPhone build:
   `xcodebuild -project Strand.xcodeproj -scheme NOOPiOS -configuration Release -destination 'generic/platform=iOS'
   -derivedDataPath ~/Library/Caches/noop-handbook/build/release CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO
   CODE_SIGN_IDENTITY="" build`. Review the changes in `docs/releases/testing.md` before publishing.
2. Refresh the rolling AltStore entry from the actual prepared package before final verification.
   Run `python3.12 -I dist/tools/testing-source.py "$ipa" YYYY-MM-DD` with the publication date.
   Check the version, release links and instructions in README and the iPhone guide. Fast-forward
   `main` to the verified commit and push it (never force-push `main`).
3. Run `gh workflow run "Testing build (fork)" --repo UtkuDenizAltiok/noop --ref main` once.
   The current downloads stay available through compilation. The publish job waits for all three jobs,
   checks the four staged packages plus the template with `Tools/testing-release.py`, updates changed
   downloads in place and verifies the server digests before touching the tag and release notes.
   The first line is machine-readable for update checks. Keep its three platform counters and order.
   A file replacement is a separate operation for each download. Preserve a verified copy of the
   previous set through the final public check. A failed upload needs inspection of all five files.
   A change of filenames needs a deliberate release migration. Artifacts expire after one day.
   A queued Mac job may be cancelled before it ever gets a runner. Check the job annotations and
   whether any steps ran. For a confirmed capacity failure, wait for the other jobs to finish and
   [retry the affected jobs](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/re-run-workflows-and-jobs)
   with `gh run rerun <run-id> --failed --repo UtkuDenizAltiok/noop`. Recheck every dependency and
   the final set of artifacts. Reconcile any partial uploads before retrying a publication failure.
4. `bash dist/tools/release-check.sh <main sha> "<a new English string>"`: the release targets that commit, five
   files, the `.ipa` downloads (HTTP 200), and the string's German translation is inside it.
   Also run the five-file check below. Check the AltStore entry against the final uploaded IPA with
   `python3.12 -I dist/tools/testing-source.py "$ipa" YYYY-MM-DD --check`. If packaging changed its size,
   reconcile only the size fields from the actual GitHub artifact, check the feed and commit.
   Run the privacy check, push the metadata change, fast-forward the tag and update the release
   target to match. Keep the executable source commit in the notes. Verify the public feed and
   repeat the five-file and release checks on the final commit before announcing the release.
5. Tell the owner plainly that the build is ready and whether it is **just update** (install over the app with
   AltStore; keeps everything) or **wipe and reinstall** (only for an edited shipped migration or a stored value
   changing meaning; a new migration never needs it). The 27 Nov 13.0.0 install was a deliberate fresh start.

**The phone's signing lasts 7 days** (AltStore with a free Apple ID). AltStore → My Apps → Refresh All renews it,
with AltServer running on the Mac (same Wi-Fi, or a cable); installing a build through AltStore renews NOOP's own.
If it has run out (tapping says the app is "not available"), reinstall AltStore first (AltServer → Install AltStore…
→ the phone, with the same Apple ID), then Refresh All. Nothing is lost while the apps stay installed, and the
strap's history fills the gap. Never delete NOOP or AltStore to fix it, and never use another Apple ID (that installs
a second, empty NOOP beside the first).

### When GitHub Actions cannot start

Back up all five downloads and record the original tag, notes, asset IDs and SHA-256 digests before touching
the rolling release. Check that nobody else is publishing. Build the changed Apple targets locally from the
verified source, following `.github/workflows/fork-testing-build.yml`.

- Prepare the iPhone Release app as above, remove the embedded Watch folder from a **copy**, run
  `Tools/prepare-ios-sideload-app.sh` and package `Payload/NOOP.app` as `NOOP-ios-unsigned-v<version>.ipa`.
- Build the Mac Release scheme Strand for generic macOS with `ARCHS="x86_64 arm64" ONLY_ACTIVE_ARCH=NO`.
  Verify both architectures, ad hoc sign the app and use `ditto -c -k --keepParent` for the ZIP.
- Keep existing Android APKs only after comparing their build inputs with the original build commit, including
  the `android/` tree and the workflow's build commands. If Kotlin changed, wait for Android CI. Preserve the
  spreadsheet if it matches the tracked one. Keep unchanged binaries byte for byte.
- Check all five files locally. Recheck the release before replacing only changed assets with
  `gh release upload testing-latest … --clobber`. Advance the rolling tag to verified main by fast-forward.
  Update the release target and notes, with the actual source links and SHA-256 for each file.
  Keep the existing public prerelease and explain any retained builds. Compare remote digests and downloads.

### Five-file check

From `app/`, use a directory containing the five known packages. For a hosted build, use the build outputs
or the authenticated GitHub assets checked against their workflow, commits and digests. A download compared
with another download checks delivery only.

```sh
python3.12 -I dist/tools/public-release.py "$packages" --local-only
python3.12 -I dist/tools/public-release.py "$packages"
```

The second command checks main, the tag, release target and visibility, file list, sizes, digests and public
downloads. Both check package identities, Apple signatures, the iPhone widget and feed, the Mac build number and architectures,
APK manifests and presence of a signing block, and the spreadsheet. Android CI remains necessary for Android
tests. The older `iphone-release-check.py` is an additional iPhone check only. Give the
[shared GitHub release](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest) to the owner.

The branches `testing-stack` and `testing-build` and the tag `fork/ships-template` belong to the old pipeline (up to
27 Nov 2026) and are kept as history; `tools/retired/ship-build.sh` is that pipeline's script.

## 5. Git

- **Branches:** `main` (the product), `handbook` (this handbook), feature branches named for their change. A feature
  branch is verified, then `main` fast-forwards (or merges) to it. The 17 branches of the old pull requests to the
  original repository (`fix/…`, `codex/…`, `ios-…`, `dreamt-psg`) and the earlier feature branches are history:
  their work is in `main`; keep them (deleting a pull request's branch would close that pull request).
- **Worktrees:** the app checkout is `~/Developer/noop/app` (`main`); the handbook is `~/Developer/noop/handbook`.
  For a separate branch, add a worktree under `~/Developer/noop/work/<name>` and remove it when the branch is merged.
- **Before any history rewrite, tag the old tip** `backup/<what>` locally; retired refs go into a bundle in the
  private folder's `backups/`, never onto GitHub. Force-push only with a pinned lease read by `git rev-parse`.
- **Versions:** `MARKETING_VERSION` in `project.yml` and `versionName` in `android/app/build.gradle.kts` change
  together (13.0.0 from 27 Nov); build numbers (`CURRENT_PROJECT_VERSION`, `versionCode`) increase independently.
  The in-app "What's New" comes from `docs/releases/v<version>.md` through `Tools/appchangelog-gen.py` (needs
  PyYAML; a private virtual environment is fine), with the same items in `CHANGELOG.md`.
- **zsh** does not word-split `$VAR` and expands globs: run such commands through `bash -c`. In zsh write
  `"${VAR}:refs/…"`, never `"$VAR:refs/…"` (`:r` is a zsh modifier).

## 6. Conventions and traps

- **Design tokens only** (`StrandPalette`, `StrandFont`, `NoopMetrics`; Android `Palette`/`Metrics`); warnings use
  `statusWarning`. A disabled `.noopPrimary` button does not dim itself: add `.opacity(… disabledOpacity)`.
- **Row structs take no default parameter values**, so a new column is a compile error at every call site.
- **Booleans are `.integer` 0/1**; any `deviceId` table goes in `deviceScopedTables`.
- **`onChange(of:perform:)` stays single-parameter** (the macOS 13 target).
- **Strings:** every new English string gets all nine locales (de/es/fr/pt-PT gate; it/pl/ru/zh ratchet; an English
  echo fails): `dist/tools/xcstrings-add.py` adds, rewords or drops entries without reformatting the catalogue;
  merge catalogue conflicts by key with `dist/tools/xcmerge.py`.
- **Doc comments:** insert a new declaration above a neighbour's doc comment, never between it and its declaration
  (`Tools/doc_comment_lint.py` then reports at the wrong line on purpose).
- **The Mac's time zone can change between sessions:** count whole days on a UTC calendar and pin a summer-time zone
  in any test that differences days.

## 7. Measuring usage

Rule 1: no usage claim without a number, before and after.
- **CPU in the simulator:** `bash dist/tools/usage.sh "<label>" 60 20` (NOOP and the render server over the same
  window, plus the footprint). Measure Release over demo data, alternating old and new builds; a still screen is the
  control. A pure computation can be timed directly in a small release-mode benchmark over realistic synthetic input
  (as for the Stress readouts, 27 Nov).
- **On the owner's phone:** iOS's MetricKit report (#2420) is written into the strap log once a day; a normal day's
  log before and after a change is the real measurement. Count radio work (syncs, commands, reconnects) and pushes
  from the log.
- **Instruments** (`xcrun xctrace record --template 'Time Profiler' --attach <pid>`) when a number needs a cause;
  `dist/tools/rescore-profile/` aggregates a profile.

## 8. Caches

Keep long build output in `~/Library/Caches/noop-handbook/`. Read the summary first and narrow down
to failed steps. Record evidence and the next safe action before long operations. Keep release backups
and the logs needed to investigate failures. Nothing private belongs in the build cache.

- Avoid concurrent builds and simulator walks. Use a disposable device for a real UI change, wait for
  boot to finish and let the walk remove its own device. Use in-process previews for isolated states.
  Do not remove personal simulators or runtimes.
- After checking the public downloads and finishing simulator work, run
  `python3.12 -I dist/tools/build-space.py` from the app checkout. Review its size and folder list.
  Use `--apply` when idle to remove the listed compiler products. A later build will regenerate them.
  Run the preview again to confirm. The tool leaves dependency checkouts, logs, installers, archives,
  databases and research alone. Report the measured size, which can differ from the free space change.
- The cleaner accepts only the listed Xcode output paths for this workspace and recognized Swift package
  output. Test with `python3.12 -I dist/tools/test_build_space.py` in synthetic directories.

## 9. Maintaining this handbook

- Keep State true at every milestone and at the end of every session; move finished events into History as one
  entry. Rules keep their numbers. Settled science is not rewritten silently.
- `bash dist/tools/checkpoint.sh save "what"` saves locally; `bash dist/tools/backup.sh "what"` commits and pushes,
  folding local checkpoints into one milestone; `bash dist/tools/checkpoint.sh status --net` shows the handbook,
  every worktree, running jobs, recent GitHub runs and the release. After editing either tool, run
  `bash dist/tools/test-checkpoint.sh`.
