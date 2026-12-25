#!/usr/bin/env bash
# The full verification loop for the checked-out branch, cheapest first. Each step's log is kept.
#   bash dist/tools/verify.sh            everything
#   bash dist/tools/verify.sh --quick    skip the Xcode app targets (macOS tests, iOS build)
# Android is not local: gh workflow run "Android CI" --repo UtkuDenizAltiok/noop --ref <branch>
set -uo pipefail
TOOLS=$(cd "$(dirname "$0")" && pwd)
REPO=${NOOP_REPO:-$(cd "$TOOLS/../.." && pwd)}
# The handbook can be reached as app/dist (a link) or as the sibling ../handbook: then the app is ../app.
[ -e "$REPO/.git" ] || REPO=$(cd "$TOOLS/../../app" 2>/dev/null && pwd || echo "$REPO")
cd "$REPO"
# Keep logs with the project build caches across runs and temporary directory cleanups.
WORK="${NOOP_TOOLS_DIR:-$HOME/Library/Caches/noop-handbook}"
OUT="$WORK/verify/$(git rev-parse --short HEAD)"; DD="$WORK/verify/derived"
mkdir -p "$OUT"
failed=0 failures=""

step() {  # step <name> <command…>
  local name=$1; shift
  printf '  %-20s' "$name"
  if "$@" >"$OUT/$name.log" 2>&1; then echo "ok"; else echo "FAILED — $OUT/$name.log"; failed=1; failures+=" $name"; fi
  grep -h -E "Executed [0-9]+ tests|^Ran [0-9]+ test|\*\* BUILD (SUCCEEDED|FAILED)" "$OUT/$name.log" | tail -1 | sed 's/^[[:space:]]*/      /'
}

macos_tests() {
  # A separate preferences domain protects the user's macOS app even when a test uses .standard.
  # Require both a successful runner and an executed suite. A partial suite can print passing counts
  # before a crash, packaging failure or test-host timeout.
  local args=(test -project Strand.xcodeproj -scheme Strand -destination platform=macOS
              -derivedDataPath "$DD/mac" -jobs 4 CODE_SIGNING_ALLOWED=NO
              BUNDLE_ID_PREFIX=com.noopapp.unittests)
  xcodebuild "${args[@]}" || return 1
  grep -Fq "Test Suite 'All tests' passed" "$OUT/macos-tests.log" &&
    grep -Eq 'Executed [1-9][0-9]* tests?,.* 0 failures' "$OUT/macos-tests.log" &&
    grep -Fq '** TEST SUCCEEDED **' "$OUT/macos-tests.log"
}

ios_build() {
  local args=(build -project Strand.xcodeproj -scheme NOOPiOS -destination "generic/platform=iOS Simulator"
              -derivedDataPath "$DD/ios" -jobs 4 CODE_SIGNING_ALLOWED=NO)
  xcodebuild "${args[@]}"
}

governance() (   # a subshell, so the cd cannot leak into the steps that follow
  cd "${1:-.}/Tools" && "$PY" -m unittest tests.test_parity_ledger tests.test_parity_governance_acceptance \
    tests.test_rr_legacy_preservation_contract tests.test_parity_disposition_kinds
)

# The same tests on a fresh checkout of HEAD. The swift steps above leave Packages/*/.build behind, and a base
# older than upstream #2259 scans build output: on 16 Sep that added a `test-only-callsite|Packages/StrandAnalytics`
# failure the branch did not have.
governance_clean() (
  W="$(mktemp -d)/governance"
  git worktree add -q --detach "$W" HEAD || exit 1
  governance "$W"; rc=$?
  git worktree remove --force "$W"
  exit $rc
)

# The parity tools need Python 3.12+ (CI's version; 3.9 lacks tarfile's extraction filter).
PY=python3
for v in python3.13 python3.12; do command -v "$v" >/dev/null && { PY=$v; break; }; done
modern_python() { "$PY" -c 'import sys; sys.exit(sys.version_info < (3, 12))'; }

# NOOP 13 is its own project (27 Nov 2026): the base is the project's own main on GitHub.
git fetch -q origin
echo "verifying $(git rev-parse --abbrev-ref HEAD) @ $(git rev-parse --short HEAD) on origin/main $(git rev-parse --short origin/main)"
for p in WhoopStore StrandAnalytics StrandImport; do step "swift-$p" swift test --package-path "Packages/$p"; done
step doc-lint          "$PY" Tools/doc_comment_lint.py
step i18n              "$PY" Tools/i18n_audit.py --ci origin/main
step parity-ledger     "$PY" Tools/parity_ledger.py
if modern_python; then
  # The branch's OWN base, not the moving tip: against a newer main, other changes read as debt of this
  # branch (16 Sep: a constant removed on the base).
  step parity-ratchet    "$PY" Tools/parity_ratchet.py --base "$(git merge-base HEAD origin/main)" --offline
  if [ -z "$(git status --porcelain)" ]; then
    step parity-governance governance_clean
  else
    echo "  (uncommitted changes: governance runs in place and can read build output under Packages/*/.build)"
    step parity-governance governance
  fi
else
  echo "  parity-ratchet      SKIPPED — needs Python 3.12+ ($("$PY" --version 2>&1)); not verified"
  echo "  parity-governance   SKIPPED — needs Python 3.12+; not verified"
  failed=1
fi
if [ "${1:-}" != "--quick" ]; then
  step xcodegen        xcodegen generate
  step macos-tests     macos_tests
  step ios-build       ios_build
fi
echo "logs: $OUT"
if [ $failed = 0 ]; then result="all steps passed"; elif [ -n "$failures" ]; then result="FAILED:$failures"
else result="steps SKIPPED, not verified"; fi
bash "$TOOLS/checkpoint.sh" event "verify${1:+ $1} $(git rev-parse --abbrev-ref HEAD) @ $(git rev-parse --short HEAD): $result — $OUT"
[ $failed = 0 ] && echo "all steps passed" || echo "some steps FAILED — read their logs; compare with origin/main before blaming the branch"
exit $failed
