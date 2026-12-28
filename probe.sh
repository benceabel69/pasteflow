#!/bin/bash
# Questions about macOS that only a real one can answer. Only for GitHub's throwaway Macs.
set -u
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
OUT="$PWD/results"; mkdir -p "$OUT"; APP=/Applications/PasteFlow.app; ID=com.huftek.pasteflow
echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)) $(uname -m)"
for tool in drive hotkeys reader screen nothing; do swiftc -O -o /tmp/$tool $tool.swift 2>/dev/null & done
mkdir -p /tmp/Watch.app/Contents/MacOS; swiftc -O -o /tmp/Watch.app/Contents/MacOS/Watch watch.swift 2>/dev/null &
clang -O1 -o /tmp/keyboard keyboard.c -framework IOKit -framework CoreFoundation &
wait
cat > /tmp/Watch.app/Contents/Info.plist <<'E'
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.watch</string><key>CFBundleExecutable</key><string>Watch</string><key>CFBundleName</key><string>Watch</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
E
codesign -s - -f /tmp/Watch.app 2>/dev/null
drive() { /tmp/drive "$@"; }
hand() { sudo /tmp/keyboard "$@"; }           # a keyboard, as far as macOS can tell
n=0; picture() { n=$((n + 1)); screencapture -x "$OUT/$n-$1.png"; }
panel() { drive windows PasteFlow | grep -v "layer 25" | grep -q . && echo "open" || echo "closed"; }
printf '127.0.0.1 pasteflow.ai www.pasteflow.ai\n' | sudo tee -a /etc/hosts >/dev/null
defaults write $ID shareUsageStats -bool false

echo "=== 1. Reading text in pictures"
/tmp/reader

echo "=== 2. Two taps of Command as the machine comes, from a real keyboard"
/tmp/hotkeys | grep -E "hotkey 176|settings file"; hand double cmd; sleep 3; /tmp/screen; picture "taps-as-it-comes"; drive tap esc
echo "--- with Siri on"
defaults write com.apple.assistant.support "Assistant Enabled" -bool true
defaults write com.apple.Siri StatusMenuVisible -bool true
defaults write com.apple.Siri SiriPrefStashedStatusMenuVisible -bool true
defaults write com.apple.Siri VoiceTriggerUserEnabled -bool false
defaults write com.apple.SetupAssistant DidSeeSiriSetup -bool true
killall cfprefsd assistantd siriactionsd Siri SystemUIServer ControlCenter 2>/dev/null; sleep 6
/tmp/hotkeys | grep -E "hotkey 176|settings file"; hand double cmd; sleep 4; /tmp/screen; picture "taps-siri-on"; drive tap esc; sleep 1
echo "--- its shortcut switched on, as System Settings does it"
defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 176 '<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>1048576</integer><integer>4293918719</integer></array><key>type</key><string>modifier</string></dict></dict>'
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u; sleep 3
/tmp/hotkeys | grep -E "hotkey 176|settings file"; hand double cmd; sleep 4; /tmp/screen; picture "taps-shortcut-on"; drive tap esc; sleep 1
echo "--- a key that doesn't exist at the second press"
(/tmp/nothing > /tmp/nothing.txt 2>&1 &); sleep 1; hand double cmd; sleep 4; cat /tmp/nothing.txt; /tmp/screen; picture "taps-and-nothing"; pkill -x nothing; drive tap esc; sleep 1
echo "--- its shortcut switched off for now, as an app can"
/tmp/hotkeys off 176; /tmp/hotkeys | grep "hotkey 176"; hand double cmd; sleep 4; /tmp/screen; picture "taps-shortcut-off"; /tmp/hotkeys on 176; drive tap esc; sleep 1

echo "=== 3. What an app without any permission hears"
open /tmp/Watch.app; sleep 3
echo "-- from a keyboard: two taps of Command, Command C, Control Option V"; hand double cmd; hand tap cmd+c; hand tap ctrl+alt+v
sleep 1; cat /tmp/watch.txt; : > /tmp/watch.txt; picture "no-permission"; /tmp/screen
pkill -x Watch; sleep 1
echo "-- the same app, now with event taps"; open /tmp/Watch.app --args taps; sleep 3; hand double cmd; hand tap a; sleep 1; cat /tmp/watch.txt; picture "no-permission-taps"; /tmp/screen
pkill -x Watch; drive tap esc; sleep 1

echo "=== 4. What PasteFlow's setup meets"
mkdir -p /tmp/dmg; hdiutil attach -nobrowse -readonly -mountpoint /tmp/dmg pack/*.dmg >/dev/null 2>&1; cp -R /tmp/dmg/PasteFlow.app $APP
open $APP; sleep 8; picture "welcome"; drive read PasteFlow | head -20
drive press PasteFlow Continue; sleep 2; drive press PasteFlow "Allow Pasting"; sleep 8; picture "allow-pasting"; /tmp/screen
echo "-- the page in System Settings"; drive read "System Settings" | head -60
osascript -e 'tell application id "com.huftek.pasteflow" to quit' >/dev/null 2>&1; pkill -x "System Settings"; sleep 2

echo "=== 5. With its permission, from a real keyboard"
codesign -d -r- $APP 2>/dev/null | sed -n 's/^designated => //p' | csreq -r- -b /tmp/requirement; R="$(xxd -p /tmp/requirement | tr -d '\n')"
for what in Accessibility ListenEvent PostEvent; do sudo sqlite3 "/Library/Application Support/com.apple.TCC/TCC.db" "INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, indirect_object_identifier_type, indirect_object_identifier, flags, last_modified) VALUES ('kTCCService$what', '$ID', 0, 2, 3, 1, X'$R', 0, 'UNUSED', 0, CAST(strftime('%s','now') AS INTEGER));"; done
sudo pkill -x tccd; defaults write $ID hasSeenWelcome -bool true; open $APP; sleep 8; drive tap esc; sleep 2
(/tmp/drive pad /tmp/pad.txt >/dev/null 2>&1 &); sleep 3; printf %s "pasted text" | pbcopy; sleep 2
echo "before: $(panel)"; hand double cmd; sleep 1; echo "after two taps of Command: $(panel)"; sleep 3; echo "three seconds later: $(panel)"; /tmp/screen; picture "both"; drive tap esc; sleep 2
echo "before: $(panel)"; hand hold cmd+v 900; sleep 1; echo "after holding Command V: $(panel), the text window has: $(cat /tmp/pad.txt)"; picture "held"; drive tap esc; sleep 2
hand tap cmd+v; sleep 2; echo "after a short Command V: $(panel), the text window has: $(cat /tmp/pad.txt)"
drive hold cmd+v 900; sleep 1; echo "after holding it by software: $(panel), the text window has: $(cat /tmp/pad.txt)"
exit 0
