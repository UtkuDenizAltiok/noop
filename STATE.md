# State

Updated **25 Dec 2026**. Current facts and unfinished work only; finished work is in [History](HISTORY.md).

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

**[Shared testing release](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest), 25 Dec.**
The iPhone IPA is build 444 and the universal Mac ZIP is build 200. Install over the existing app on iPhone
with the same Apple ID. Both APKs and Lift Log remain on the same page. Windows runs developer tests only.
The iPhone source is `e3165cf5c`. Mac 200 remains from `a1b60c4a3`. The AltStore entry, main,
public tag and release target are at `555268659`.
All five public downloads and the public feed matched the checked files. The in-app update check still targets
the original project. Use the shared page until both app checks can be migrated and tested.

The [review of seven projects](audits/seven-projects-2026-12-25.md) covers the iPhone step comparison
and widgets. The phone needs a full interval before a walk can influence calibration. Daily steps are
still strap-only. Open the app once after updating. Widget pulses expire by receipt time, daily
scores use the selected date, and pairing alone cannot light the connection indicator.
A secondhand strap can still inherit the current profile scale. Never overwrite it before checking
the source, a deliberate manual choice and fresh paired walks. No firmware or live band was tested.

The [permission review](audits/permissions-2026-12-25.md) covers setup, alarms and paused GPS workouts.
Mac tests run separately from the normal app. Use the [verification procedure](WORKFLOW.md#2-verification)
and [preview compiler output](WORKFLOW.md#8-caches) before cleanup. Build outputs were cleared after
checking the release. Run verification to regenerate the app before a new simulator walk.

The [morning review](audits/morning-evidence-2026-12-25.md) covers the simulator, public sleep data,
step history and sources. Prioritize improvements to existing features. There was no hardware or firmware
test. A live pulse alone cannot tell whether saved history syncs. Avoid drawing a firmware conclusion from
a single empty transfer.

- GitHub Actions declined the testing build and Android CI with HTTP 422 on 25 Dec despite reporting
  enabled. The APKs retain their original code and build inputs from `d0b8954e`. No Android runtime test.
  Retry Android CI before Kotlin work.
- **What 13.0.0 holds beyond 12.0.0:** Simple mode v6 (steps 1–7), the high heart rate warning, the developer loop
  (morning check-in, developer export), the sleep onset and the wake rescoring (PSG-measured), "fell asleep / woke",
  the nap questions, one sleep need (own or automatic by age), the Sleep Regularity Index in Rest, the week's WHO
  minutes from heart rate, the iPhone step calibration, F17, F12, and every fix listed in History since September.

### Open work, in order

0. **Corrected sleep times and heart metrics** (14 Dec). In both implementations of `sleepEditedDaily`,
   edited sleep fields can coexist with heart metrics from the original interval. See the acceptance test in
   [the review](audits/whoop5-2026-12-14/README.md). A controlled Swift replay now reproduces the disagreement in the session, persisted daily row, Charge and next baseline inputs across two writes. See the [experiment](audits/whoop5-2026-12-14/feedback.md#following-a-manual-edit-through-charge). The [additional probe](audits/morning-evidence-2026-12-25.md#a-sleep-edit-with-sparse-beats-a-nap-or-late-data) covers late and sparse inputs, a nap and an import on the same clock. The production fix is still open.
1. **Sync, steps and sleep feedback**
   - Since build 442, NOOP dates carried readings and avoids stale guidance. Apple Today and Sleep mark active and
     pending transfers using known state. Check coverage after a disconnect or restart and through the
     next completed computation. Extend a tested rule to every reader, including morning check-ins,
     notifications, widgets and Android. A live pulse and a successful transfer are separate observations.
   - The older-day issue is now [reproduced](features/steps.md). A blind rescale can corrupt partial days.
     Check strap changes and original factor provenance before any write. Preserve incomplete and imported
     days. Keep daily steps strap-only. Leave walking thresholds unchanged.
   - [Cycle boundaries](audits/seven-projects-2026-12-25.md#the-same-seven-hours-can-be-treated-differently)
     can differ from Sleep for an early bedtime. Reproduce with `bash dist/tools/step-window/run.sh --boundaries`
     after building the night lab. Protect explicit naps, verify ownership of each day and test shift work
     on both platforms before changing the selector.
2. **F11, one-decimal parity** (cosmetic): 97 Swift and 80 Kotlin sites print one-decimal figures; at a value just
   under a half (0.15 is stored as 0.1499…) Swift's `%.1f` and Java's `String.format` can print different last
   digits. No score or stored value is affected; the iPhone shows the Swift side. Pair the shared figures, one
   rounding helper per platform with an oracle, Android first where only its text differs. The site list is
   regenerated with `grep -rn '%.1f'` over the app targets and `android/app/src/main`.
3. **Full-view follow-up.** Repeat F1, F13, F2 and F5 on Android and check the remaining surfaces against
   the Apple [dated-reading changes](audits/morning-evidence-2026-12-25.md). F3 (Health's different
   contributor baseline), F6 (Stress chip truncation), F16 (wrist-alert settings), F18 (Live Sessions
   background ticking) and F21 (sleep trend average) remain to be checked. See
   [Simple mode](features/simple-mode.md) for the v5 findings.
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
  `handbook/private`), `datasets/` (Sleep-Accel, BIDMC, selected AAUWSS 1.1 files and BIDSleep 1.0.1 labels). Build products and logs: `~/Library/Caches/noop-handbook/`.
  The simulator is "iPhone 18 Pro". Toolchain: Xcode 27.2, XcodeGen, gh, Python 3.12.

## Next safe action

Work only on the next owner message. From the app checkout run `bash dist/tools/checkpoint.sh status --net`.
Start with an offered export or phone symptom, especially whether a fresh disconnected interval subsequently
appears in history on a WHOOP 5.0. No extra export is required.

Otherwise retry Android CI and trace the [manual sleep edit](audits/whoop5-2026-12-14/feedback.md#following-a-manual-edit-through-charge).
Run `bash dist/tools/night-lab/run.sh --demo --count 3` followed by
`bash dist/tools/sleep-edit/run.sh --require-consistent` (known failure) and
`bash dist/tools/sleep-edit/run.sh --clipped-inputs` (diagnostic control passes).
Run `bash dist/tools/sleep-edit/run.sh --scenarios` and port the sparse, late, nap and imported controls to Kotlin.
Use both cached and fresh raw inputs through session persistence and the baseline fold. A daily-only adjustment would still leave stale session and
baseline inputs. Keep scoring code unchanged until both implementations can be tested.
