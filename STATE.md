# State

Updated **15 Dec 2026**. Current facts and unfinished work only; finished work is in [History](HISTORY.md).

## Now

**Product priority, reaffirmed 14 Dec.** [Simple mode](features/simple-mode.md) should answer the
wearer's question in plain words first. Today gives one clear suggestion for the day, explains why and
says when data is still arriving. Put supporting numbers and technical detail one tap away. Keep the
full view and Lift Log available. Apply this to every change, including the feedback questions.

**The planned developer export was reviewed locally on 14 Dec.** Keep the report in the private lab directory. No reminder, repeat request or new deadline. [Build 441](features/lab.md) separates estimates from sleep edits, accepts uncertainty, captures available scores, limits nap questions and recovers saved profile inputs. See [the second sleep cohort and synthetic edit probe](audits/whoop5-2026-12-14/feedback.md).

**Delivery and timing, 15 Dec.** Work only when the owner messages. Own the investigation and priorities in
each requested session. No scheduled work, reminders or deadline for a new file. The owner may offer another
developer ZIP after a few nights. Keep personal files and their findings private. Use the
[public release procedure](WORKFLOW.md#4-public-builds-for-android-macos-and-iphone) for everyone.

**[Shared testing release](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest).**
The Android release APK, debug APK, universal Mac ZIP, [iPhone build 441](https://github.com/UtkuDenizAltiok/noop/releases/download/testing-latest/NOOP-ios-unsigned-v13.0.0.ipa)
and Lift Log spreadsheet belong together. Update in place on iPhone. No action for anyone already using 441.
The iPhone and Mac apps use Apple code at `a1ef6f69c`. The packaging and download guides are at `3b7baf774`.
Main, the release target and the public tag all point to that commit. All five public downloads and the
AltStore source matched the checked files on 15 Dec.
Android APKs are retained from `d0b8954e` with identical Android source and build steps. Windows runs developer
tests only. The AltStore source lists the rolling build. The in-app update check still targets the original
project. Use the shared page until both app checks can be migrated and tested.

- GitHub Actions declined both the testing build and Android CI with HTTP 422 on 15 Dec despite reporting
  enabled. Retry Android CI before Kotlin work. No Android device test was run.
- **What 13.0.0 holds beyond 12.0.0:** Simple mode v6 (steps 1–7), the high heart rate warning, the developer loop
  (morning check-in, developer export), the sleep onset and the wake rescoring (PSG-measured), "fell asleep / woke",
  the nap questions, one sleep need (own or automatic by age), the Sleep Regularity Index in Rest, the week's WHO
  minutes from heart rate, the iPhone step calibration, F17, F12, and every fix listed in History since September.

### Open work, in order

0. **Corrected sleep times and heart metrics** (14 Dec). In both implementations of `sleepEditedDaily`,
   edited sleep fields can coexist with heart metrics from the original interval. See the acceptance test in
   [the review](audits/whoop5-2026-12-14/README.md). A controlled Swift replay now reproduces the disagreement in the session, persisted daily row, Charge and next baseline inputs across two writes. See the [experiment](audits/whoop5-2026-12-14/feedback.md#following-a-manual-edit-through-charge). The production fix is still open.
1. **Sync, steps and sleep feedback** (separate verified changes):
   - **Sleep screen on return.** The simulator reproduced a missing-night banner above a prominent old
     Rest score. Its date appears much lower down. The light theme also leaves the verdict nearly invisible
     on the faded background. Label the score with its own date and check contrast with the banner present.
     See [the demo walk](audits/demo-walk-2026-12-15.md) for a separate time-in-bed discrepancy.
   - **Older step counts.** The recent pass defaults to 21 days. Follow [Steps](features/steps.md) item 3.
     Test the mixed factors before any backfill. Keep daily steps strap-only. Item 4 was reviewed privately. Leave the walking thresholds unchanged.
   - **A night shown before its data has arrived.** After about 20 hours in which NOOP could not run, the strap's
     history came in one burst; a re-score in the middle of it showed the first block of a fragmented night as the
     whole night, and the full night replaced it minutes later, after `HISTORY_COMPLETE`. A figure shown as final
     that changes minutes later is Engineering rule 3 in small: keep a night provisional ("Still syncing") while the
     history that covers it is still arriving, through one gate every reader uses (the same idea as Steps item 2).
2. **F11, one-decimal parity** (cosmetic): 97 Swift and 80 Kotlin sites print one-decimal figures; at a value just
   under a half (0.15 is stored as 0.1499…) Swift's `%.1f` and Java's `String.format` can print different last
   digits. No score or stored value is affected; the iPhone shows the Swift side. Pair the shared figures, one
   rounding helper per platform with an oracle, Android first where only its text differs. The site list is
   regenerated with `grep -rn '%.1f'` over the app targets and `android/app/src/main`.
3. **Full-view fixes that used to wait for the original maintainers** (now ordinary NOOP work, each its own change,
   both platforms where the code exists; details in [Simple mode](features/simple-mode.md) → Design v5 findings):
   F1 (readiness says "Still learning your baseline" every morning before the night syncs), F13 (with no row for
   today the readiness verdict reads an older night), F2 (a carried score captioned "Last night" when older), F3
   (Health's recovery contributors repeat the Charge drivers with another baseline), F5 (the Sleep ring's "of 100"
   faint on the light face), F6 (Stress chips truncated at phone width), F16 (the wrist-alerts switch does not cover
   heart-rate-zone coaching), F18 (Live Sessions' background tick), F21 (the sleep trend's average).
4. **The Android twin of Simple mode** and `noop.simpleMode` in the `.noopbak` whitelist on both platforms
   (Simple mode is iOS-only today). Large; plan it in steps like v6.
5. **The handbook's old history (owner's choice).** The pages on GitHub are clean since 27 Nov, but the `handbook`
   branch's older commits still hold the personal details that were removed. The owner said yes, but the agent's
   safety check refuses rewriting public history. The local branch `handbook-clean` holds the same files as one
   clean commit (the full old history is in the private `backups/`). The owner can replace the branch himself in
   Terminal: `cd ~/Developer/noop/handbook && git push --force-with-lease=handbook:$(git rev-parse origin/handbook)
   origin handbook-clean:handbook && git reset --soft handbook-clean` (recreate `handbook-clean` from the current
   tree first if the handbook changed since: `git branch -f handbook-clean $(git commit-tree HEAD^{tree} -m "…")`).
   GitHub keeps unreachable old commits for a while; only GitHub support can purge them, on his request.
6. **Needs evidence first:** S13 (a nocturnal norm for resting heart rate and RMSSD by age, Backlog); W2 (the
   heart rate warning's on/off at the limit, only if it annoys in real use); Vitality's regularity input.

## Where everything is

- **Repository:** [UtkuDenizAltiok/noop](https://github.com/UtkuDenizAltiok/noop). `main` = the product (13.0.0);
  `handbook` = this handbook. History branches (kept): the 17 branches of the old pull requests to the original
  repository, `feat/simple-mode`, `feat/developer-loop`, `feat/high-hr-warning`, `feat/v6-step7-and-feedback`,
  `testing-stack`, `testing-build` and the tag `fork/ships-template` (the pipeline before 27 Nov). The original
  repository is not a remote any more; GitHub still labels the repository "forked from ryanbr/noop", which is
  harmless (only GitHub support can remove the label, on the owner's request).
- **The release the owner installs from:** `https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest`
  (bundle `com.noopapp.noop`, "NOOP Staging"; five files: iPhone `.ipa`, Mac `.zip`, two Android `.apk`, the Lift
  Log program template).
- **Calibration update** builds on the November draft `e2552574`. The local branch `codex/step-calibration` is merged into `main` at the same commit.
- **On the owner's Mac:** `~/Developer/noop/` holds `app/` (main), `handbook/` (this branch; linked as
  `app/dist`), `noop-private-utku/` (his private files, never published; its `README.md` lists them; reached as
  `handbook/private`), `datasets/` (PhysioNet sleep-accel, BIDMC and selected AAUWSS 1.1 files). Build products and logs: `~/Library/Caches/noop-handbook/`.
  The simulator is "iPhone 18 Pro". Toolchain: Xcode 27.2, XcodeGen, gh, Python 3.12.

## Next safe action

On the next owner message, start with any new phone symptom or offered file. Otherwise run `bash dist/tools/checkpoint.sh status --net` from the app. Verify the shared tag against main and distinguish the commit used for each package.
Run `bash dist/tools/night-lab/run.sh --demo --count 3` then `bash dist/tools/sleep-edit/run.sh --require-consistent` (currently fails) and `bash dist/tools/sleep-edit/run.sh --clipped-inputs` (diagnostic control passes).
Trace both platforms from the raw scan through the baseline fold before daily scoring. Build matching fixtures including sparse beats, a nap, imported data and a late sync. A daily-only adjustment would still leave stale session and baseline inputs. No new export is required for this work.
