#!/bin/bash
# Questions for macOS 27 only: its Macs are free at once.
set -u
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
OUT="$PWD/results"; mkdir -p "$OUT"
echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)) $(uname -m)"
for tool in drive screen swallow; do swiftc -O -o /tmp/$tool $tool.swift 2>/dev/null & done
mkdir -p /tmp/Watch.app/Contents/MacOS; swiftc -O -o /tmp/Watch.app/Contents/MacOS/Watch watch.swift 2>/dev/null &
wait
cat > /tmp/Watch.app/Contents/Info.plist <<'E'
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.watch</string><key>CFBundleExecutable</key><string>Watch</string><key>CFBundleName</key><string>Watch</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
E
codesign -s - -f /tmp/Watch.app 2>/dev/null
drive() { /tmp/drive "$@"; }
echo "=== What an app without any permission hears"
(/tmp/drive pad /tmp/pad.txt >/dev/null 2>&1 &); sleep 2
open -g /tmp/Watch.app; sleep 3; echo "-- two taps of Command, Command C, the letter a, Control Option V"
drive double cmd; sleep 0.5; echo "....C" >> /tmp/watch.txt; drive tap cmd+c; sleep 0.5; drive tap a; sleep 0.5; drive tap ctrl+alt+v; sleep 1
cat /tmp/watch.txt; screencapture -x "$OUT/1-no-permission.png"; /tmp/screen; pkill -x Watch; sleep 1
echo "-- the same app, now with event taps"; open -g /tmp/Watch.app --args taps; sleep 3; drive double cmd; sleep 0.3; drive tap a; sleep 1; cat /tmp/watch.txt; screencapture -x "$OUT/2-taps.png"; /tmp/screen; pkill -x Watch
echo "=== A held key that a tap swallows"
(/tmp/swallow > /tmp/swallow.txt 2>&1 &); sleep 1; drive hold cmd+v 700; sleep 1; cat /tmp/swallow.txt
exit 0
