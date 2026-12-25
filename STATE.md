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
The verified [GitHub build](https://github.com/UtkuDenizAltiok/noop/actions/runs/51849007329) contains
iPhone 446, universal Mac 202, Android 561 in regular and debug variants and the Lift Log template.
Install over the existing iPhone app in AltStore with the same Apple ID. Keep the widget. Open NOOP
once after installing. Older versions need the direct link. These builds now check this release page
using the platform's own build number. Windows runs developer tests only.

All four app downloads were rebuilt from `483d21b78`. The AltStore entry, main, public tag and
release target are at `35ed5c3b0`. The follow-up change updated just the byte counts in the feed.
The five public downloads and the public AltStore feed matched the verified files. The temporary
simulator and reproducible compiler output were removed.

The [latest review](audits/sync-and-battery-2026-12-25.md) reviews connection and history handling
alongside seven other projects. The app now uses the newest valid battery readings, refreshes Stress on
late movement or beats, and keeps dashboard readings with the active band. On Apple devices, a burst
of transfers shares a refresh. A saved timestamp no longer starts a new scoring job. A check-in
keeps the offered night and drops mixed scores when a refresh intervenes. Keep the 30-minute
background spacing. Hardware reconnection, background delivery and energy use remain unmeasured.

The [preceding review](audits/measurement-continuity-2026-12-25.md) covers corrected sleep and heart
readings, the step day, changing straps and high heart rate alerts. An explicit sleep edit now
recomputes the affected heart readings before Charge and later baselines when the underlying samples
are available. A morning estimate stays separate. Calibration on iPhone is now per stored source.
Preserve an ambiguous old setting. Never bulk-rescale older days without evidence for each source and
the original divisor. The warning history resets on a change of active source.

The [review of seven projects](audits/seven-projects-2026-12-25.md) covers the iPhone step comparison
and widgets. The phone needs a full interval before a walk can influence calibration. Daily steps are
still strap-only. Open the app once after updating. Widget pulses expire by receipt time, daily
scores use the selected date, and pairing alone cannot light the connection indicator.

The [permission review](audits/permissions-2026-12-25.md) covers setup, alarms and paused GPS workouts.
Mac tests run separately from the normal app. Use the [verification procedure](WORKFLOW.md#2-verification)
and [preview compiler output](WORKFLOW.md#8-caches) before cleanup. Build outputs were cleared after
checking the release. Run verification to regenerate the app before a new simulator walk.

The [morning review](audits/morning-evidence-2026-12-25.md) covers the simulator, public sleep data,
step history and sources. Prioritize improvements to existing features. There was no hardware or firmware
test. A live pulse alone cannot tell whether saved history syncs. Avoid drawing a firmware conclusion from
a single empty transfer.

- The owner confirmed GitHub-only Android checks. Keep the two APKs
  together and use no Android emulator. See [Workflow](WORKFLOW.md#2-verification).
- **What 13.0.0 holds beyond 12.0.0:** Simple mode v6 (steps 1–7), the high heart rate warning, the developer loop
  (morning check-in, developer export), the sleep onset and the wake rescoring (PSG-measured), "fell asleep / woke",
  the nap questions, one sleep need (own or automatic by age), the Sleep Regularity Index in Rest, the week's WHO
  minutes from heart rate, the iPhone step calibration, F17, F12, and every fix listed in History since September.

### Open work, in order

1. **Sync, steps and sleep feedback**
   - [Build 446](audits/sync-and-battery-2026-12-25.md) separates a saved transfer time from a new
     completion. Today, Sleep and optional check-ins now include the dashboard refresh after transfer.
     Follow an interrupted or empty transfer through a restart, especially on the widget, notifications
     and Android. A live pulse and a successful transfer are separate observations. Retain the current
     radio timings until there is comparable on-band evidence. Check actual battery discharge and phone
     energy separately. The synthetic timing covers a single database read.
   - The older-day issue is now [reproduced](features/steps.md). A blind rescale can corrupt partial days.
     Check strap changes and original factor provenance before any write. Preserve incomplete and imported
     days. Keep daily steps strap-only. Leave walking thresholds unchanged.
   - [Cycle boundaries](audits/measurement-continuity-2026-12-25.md) still differ from Sleep on
     wholly daytime blocks with no learned schedule. Protect explicit naps. Test overnight schedule
     changes and changes of time zone before weakening that distinction.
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

Otherwise replay a quiet disconnect over midnight with synthetic records. Send one empty completion
and then an actual history fill. Check the widget and notification text against the dated records
at each stage. Repeat after a restart. A pulse alone does not establish that saved history arrived.
Keep developer exports optional. See the [transfer tests](audits/sync-and-battery-2026-12-25.md)
and [measurement regressions](audits/measurement-continuity-2026-12-25.md#delivery-and-repeatability).
