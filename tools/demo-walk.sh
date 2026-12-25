#!/usr/bin/env bash
# Capture first use, Today, Sleep, Trends and the morning sheet on a disposable phone.
# Run from app/ after verify.sh. Inspect the PNGs. Launch success alone cannot tell if a screen is legible.
set -euo pipefail
device=${1:-iPhone-17e}
appearance=${2:-light}
case "$appearance" in light|dark) ;; *) echo "Use light or dark" >&2; exit 2 ;; esac
cache="${NOOP_TOOLS_DIR:-$HOME/Library/Caches/noop-handbook}"
app="$cache/verify/derived/ios/Build/Products/Debug-iphonesimulator/NOOP.app"
[ -f "$app/Info.plist" ] || { echo "Run verify.sh to build the iOS simulator app" >&2; exit 1; }
bundle=$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")
[ "$bundle" = com.noopapp.noop ] && [ "$(plutil -extract DTPlatformName raw "$app/Info.plist")" = iphonesimulator ] || exit 1
export NOOP_SHOTS
NOOP_SHOTS=$(mktemp -d "$cache/demo-walk.XXXXXXXX")
echo "Screens for $device ($appearance) in $NOOP_SHOTS"
tools=$(cd "$(dirname "$0")" && pwd)
swiftc "$tools/demo-frame.swift" -o "$NOOP_SHOTS/demo-frame"
sim=$(xcrun simctl create "NOOP demo $(basename "$NOOP_SHOTS")" "com.apple.CoreSimulator.SimDeviceType.$device")
[[ "$sim" =~ ^[A-Fa-f0-9-]{36}$ ]] || exit 1
cleanup() {
  xcrun simctl shutdown "$sim" >/dev/null 2>&1 || true
  xcrun simctl delete "$sim"
}
trap cleanup EXIT
export NOOP_SIM="$sim"
xcrun simctl bootstatus "$sim" -b > "$NOOP_SHOTS/boot.log"
xcrun simctl ui "$sim" appearance "$appearance"
xcrun simctl install "$sim" "$app"
launch() {
  xcrun simctl launch --terminate-running-process "$sim" "$bundle" --demo-seed -noop.simpleMode YES "$@"
}
shoot() {
  local delay previous="$NOOP_SHOTS/previous.png" current="$NOOP_SHOTS/$1.png"
  bash "$tools/sim-shot.sh" "$1" "${NOOP_DEMO_WAIT:-8}" >/dev/null
  for delay in 3 4 6 10 15; do
    mv "$current" "$previous"
    bash "$tools/sim-shot.sh" "$1" "$delay" >/dev/null
    if "$NOOP_SHOTS/demo-frame" "$current" "$previous"; then
      rm -f "$previous"
      echo "$current"
      return 0
    fi
    echo "$1 is empty or still changing" >&2
  done
  echo "Inspect $NOOP_SHOTS/$1.png before proceeding" >&2
  return 1
}
launch -checkIn.enabled NO
sleep 45
launch -checkIn.enabled NO
shoot welcome
launch -noop.simpleWelcomeSeen YES -checkIn.enabled NO
shoot today
for screen in sleep trends; do
  launch -noop.simpleWelcomeSeen YES -checkIn.enabled NO --demo-screen "$screen"
  shoot "$screen"
done
# Time of day can gate this sheet. Confirm which screen actually appeared.
launch -noop.simpleWelcomeSeen YES -checkIn.enabled YES
shoot check
