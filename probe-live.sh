#!/bin/bash
# The published PasteFlow updates itself to the newest one from pasteflow.ai, on a clean Mac.
FROM=v0.3.11; TO=20; NAME=0.3.12
ID=com.huftek.pasteflow; APP=/Applications/PasteFlow.app
CACHE=~/Library/Caches/$ID/org.sparkle-project.Sparkle; LOG=~/Library/Logs/PasteFlow/diagnostics.log
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
build() { defaults read $APP/Contents/Info CFBundleVersion 2>/dev/null; }
within() { local end=$((SECONDS + $1)); shift; while [ $SECONDS -lt $end ]; do "$@" >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
check() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS  $name"; else echo "FAIL  $name"; fi; }
isNew() { [ "$(build)" = "$TO" ]; }
isGone() { ! pgrep -x PasteFlow; }
echo "macOS $(sw_vers -productVersion), $(uname -m)"
curl -sSfL -o /tmp/old.dmg "https://github.com/benceabel69/pasteflow/releases/download/$FROM/PasteFlow.dmg"
hdiutil attach -nobrowse -quiet -mountpoint /tmp/old /tmp/old.dmg && ditto /tmp/old/PasteFlow.app $APP; hdiutil detach -quiet /tmp/old
defaults write $ID shareUsageStats -bool false; defaults write $ID hasSeenWelcome -bool true
echo "      starts as build $(build)"
open $APP
check "The old one opens" within 20 pgrep -x PasteFlow
check "It finds the new one and gets it ready" within 150 pgrep -f "org.sparkle-project.Sparkle.*Autoupdate|$ID-sparkle-updater|Autoupdate $ID"
sleep 6; find "$CACHE" -maxdepth 4 2>/dev/null | sed "s|$HOME|~|" | head -12
osascript -e "tell application id \"$ID\" to quit" >/dev/null 2>&1 || pkill -x PasteFlow
within 10 isGone || pkill -9 -x PasteFlow
check "It's build $TO once it has quit" within 90 isNew
echo "      is build $(build), $(defaults read $APP/Contents/Info CFBundleShortVersionString)"
check "Its signature is whole" codesign --verify --deep --strict $APP
check "Apple has checked it" bash -c "spctl -a -vv $APP 2>&1 | grep -q 'Notarized Developer ID'"
pgrep -x PasteFlow >/dev/null || open $APP
check "The new one opens" within 20 pgrep -x PasteFlow
check "It says so in its own log" within 10 grep -q "launched version=$NAME" "$LOG"
sleep 5; check "It keeps running" pgrep -x PasteFlow
check "No crash report" bash -c "! ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i pasteflow"
grep -E "launched|updates" "$LOG" | cut -c1-170 | tail -8 | sed 's/^/      /'
