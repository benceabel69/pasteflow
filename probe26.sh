#!/bin/bash
# What two taps of Command do on macOS 26 and 15, with keys pressed by software. Only for GitHub's throwaway Macs.
set -u
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
OUT="$PWD/results"; mkdir -p "$OUT"
echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)) $(uname -m)"
for tool in drive hotkeys screen; do swiftc -O -o /tmp/$tool $tool.swift 2>/dev/null & done
mkdir -p /tmp/Watch.app/Contents/MacOS; swiftc -O -o /tmp/Watch.app/Contents/MacOS/Watch watch.swift 2>/dev/null & wait
cat > /tmp/Watch.app/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.watch</string><key>CFBundleExecutable</key><string>Watch</string><key>CFBundleName</key><string>Watch</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
P
codesign -s - -f /tmp/Watch.app 2>/dev/null
n=0; look() { n=$((n + 1)); sleep "${2:-4}"; screencapture -x "$OUT/$n-$1.png"; /tmp/screen; ps -axo comm | grep -iE "/(Siri|SiriNCService|assistantd)$" | sed 's/^/   running: /'; /tmp/drive tap esc; sleep 1; }
state() { /tmp/hotkeys | grep "hotkey 176"; }
echo "=== as it comes"; state; /tmp/drive double cmd; look as-it-comes
echo "=== its shortcut off for now"; /tmp/hotkeys off 176; state; /tmp/drive double cmd; look off; /tmp/hotkeys on 176
echo "=== on again"; state; /tmp/drive double cmd; look on-again
echo "=== Siri switched on"
defaults write com.apple.assistant.support "Assistant Enabled" -bool true
defaults write com.apple.Siri StatusMenuVisible -bool true
defaults write com.apple.SetupAssistant DidSeeSiriSetup -bool true
killall cfprefsd assistantd siriactionsd Siri SystemUIServer ControlCenter 2>/dev/null; sleep 6
state; /tmp/drive double cmd; look siri-on 6
echo "=== Siri on, its shortcut off for now"; /tmp/hotkeys off 176; state; /tmp/drive double cmd; look siri-on-off; /tmp/hotkeys on 176
echo "=== what an app without permission hears"; open /tmp/Watch.app; sleep 3; /tmp/drive double cmd; /tmp/drive tap cmd+c; /tmp/drive tap a; /tmp/drive double shift; sleep 1; cat /tmp/watch.txt | head -60
exit 0
