# State

Updated **14 Dec 2026**. Current facts and unfinished work only; finished work is in [History](HISTORY.md).

## Now

**Product priority, reaffirmed 14 Dec.** [Simple mode](features/simple-mode.md) should answer the
wearer's question in plain words first. Today gives one clear suggestion for the day, explains why and
says when data is still arriving. Put supporting numbers and technical detail one tap away. Keep the
full view and Lift Log available. Apply this to every change, including the feedback questions.

**The planned two-week [developer export](features/lab.md) is pending.** The owner knows how to send it.
When it arrives, review it first. Check the strap data and syncs, then compare morning answers with what
NOOP told the wearer about the day, sleep and stress. Review the walking comparisons and the December
notes about sleep and nap questions. Explain the most useful finding and what will change in everyday
language. Keep the detailed analysis private. Wait for confirmation of the AirDrop.

NOOP 13 is independent. The public [iPhone update](https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest)
is 13.0.0 (440), built from `main` at `632ca8e7b` on 14 Dec. Install over the existing app.

- The iPhone file was built locally, uploaded and downloaded again. SHA-256 starts with `08940f775e4126ae`.
  The four other files and the tag still point to `d0b8954e`. This is intentional. See History.
- **Build service** returned HTTP 422 (Actions disabled) despite reporting the workflow active and repository
  permissions enabled. No remote run started. Check whether it works before the next release or Android test.
  The iPhone update has already shipped. Do not redispatch it just to align the tag.
- The [measurement review](audits/whoop5-2026-12-14/README.md) records new evidence on sleep edits,
  heartbeats, public sleep recordings and the BIDMC breathing benchmark. No physiological scoring formula was changed.
- **What 13.0.0 holds beyond 12.0.0:** Simple mode v6 (steps 1–7), the high heart rate warning, the developer loop
  (morning check-in, developer export), the sleep onset and the wake rescoring (PSG-measured), "fell asleep / woke",
  the nap questions, one sleep need (own or automatic by age), the Sleep Regularity Index in Rest, the week's WHO
  minutes from heart rate, the iPhone step calibration, F17, F12, and every fix listed in History since September.
- The December database has been checked locally. It is not a full developer export. The archive marked
  sim-demo is synthetic. Use a new developer file only when offered.

### Open work, in order

0. **Corrected sleep times and heart metrics** (14 Dec). In both implementations of `sleepEditedDaily`,
   edited sleep fields can coexist with heart metrics from the original interval. See the acceptance test in
   [the review](audits/whoop5-2026-12-14/README.md). Start with an end-to-end synthetic reproduction.
1. **Sync, steps and sleep feedback** (separate verified changes):
   - **Older step counts.** The recent pass defaults to 21 days. Follow [Steps](features/steps.md) item 3.
     Test the mixed factors before any backfill. Keep daily steps strap-only. Item 4 still needs real
     calibration windows. Leave the walking thresholds unchanged.
   - **A night shown before its data has arrived.** After about 20 hours in which NOOP could not run, the strap's
     history came in one burst; a re-score in the middle of it showed the first block of a fragmented night as the
     whole night, and the full night replaced it minutes later, after `HISTORY_COMPLETE`. A figure shown as final
     that changes minutes later is Engineering rule 3 in small: keep a night provisional ("Still syncing") while the
     history that covers it is still arriving, through one gate every reader uses (the same idea as Steps item 2).
   - **Sleep and nap questions without exact minutes** (Rules → Settled decisions, 5 Dec): the check-in's "Wrong"
     asks about when the wearer went to bed and got up, in quarter hours with "Not sure", and NOOP re-scores the night
     inside that window instead of storing the guess; the nap question becomes yes / no / not sure about a rounded
     time, at most one a day, its thresholds tuned on his answers. Those answers are not in the developer file yet:
     a Yes is a manual nap in the database, a No only an id in UserDefaults `naps.answeredQuestions`; add them to
     the export.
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
  `handbook/private`), `datasets/` (PhysioNet sleep-accel and BIDMC). Build products and logs: `~/Library/Caches/noop-handbook/`.
  The simulator is "iPhone 18 Pro". Toolchain: Xcode 27.2, XcodeGen, gh, Python 3.12.

## Next safe action

Run `bash dist/tools/checkpoint.sh status --net` in the app folder. Expect the mixed release above. When
the owner reports the AirDrop, follow [the export checklist](features/lab.md#what-the-architect-does-with-a-file-the-checklist)
before changing scores. While the file is pending, item 0 can be reproduced on synthetic data.
