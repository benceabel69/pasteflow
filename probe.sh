#!/bin/bash
# Do Siri and PasteFlow both answer two taps of Command?
set -u
OUT="$PWD/results"; mkdir -p "$OUT"; APP=/Applications/PasteFlow.app; ID=com.huftek.pasteflow
echo "macOS $(sw_vers -productVersion) $(uname -m)"
swiftc -O -o /tmp/drive drive.swift; swiftc -O -o /tmp/hotkeys hotkeys.swift
drive() { /tmp/drive "$@"; }
n=0; picture() { n=$((n + 1)); screencapture -x "$OUT/$n-$1.png"; }
front() { lsappinfo info -only name "$(lsappinfo front)" | cut -d'"' -f4; }
siri() { for name in Siri "Siri AI" SiriNCService "Spotlight" "assistantd" "SiriViewService"; do drive windows "$name" 2>/dev/null | sed "s/^/   window of $name: /"; done; }
echo "--- as the machine comes"
/tmp/hotkeys; defaults read com.apple.assistant.support 2>&1 | tr -d '\n' | cut -c1-600; echo; defaults read com.apple.Siri 2>&1 | tr -d '\n' | cut -c1-900; echo
drive double cmd; sleep 3; siri; echo "in front: $(front)"; picture "taps-before"
drive tap esc; sleep 1
echo "--- with Siri on"
defaults write com.apple.assistant.support "Assistant Enabled" -bool true
defaults write com.apple.Siri StatusMenuVisible -bool true
defaults write com.apple.Siri SiriPrefStashedStatusMenuVisible -bool true
defaults write com.apple.Siri VoiceTriggerUserEnabled -bool false
defaults write com.apple.SetupAssistant DidSeeSiriSetup -bool true
killall cfprefsd assistantd siriactionsd Siri SystemUIServer ControlCenter 2>/dev/null; sleep 6
/tmp/hotkeys | grep -E "hotkey 176|settings file"
drive double cmd; sleep 4; siri; echo "in front: $(front)"; picture "taps-siri-on"
drive tap esc; sleep 1
if ! /tmp/hotkeys | grep -q "hotkey 176: enabled true"; then
  echo "--- switching its shortcut on, as the settings do: two taps of either Command key"
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 176 '<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>1048576</integer><integer>4293918719</integer></array><key>type</key><string>modifier</string></dict></dict>'
  /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u; sleep 3
  /tmp/hotkeys | grep -E "hotkey 176|settings file"
  drive double cmd; sleep 4; siri; echo "in front: $(front)"; picture "taps-shortcut-on"
  drive tap esc; sleep 1
fi
echo "--- and PasteFlow"
printf '127.0.0.1 pasteflow.ai www.pasteflow.ai\n' | sudo tee -a /etc/hosts >/dev/null
defaults write $ID shareUsageStats -bool false; defaults write $ID hasSeenWelcome -bool true
hdiutil attach -nobrowse -readonly -mountpoint /tmp/dmg pack/*.dmg >/dev/null; cp -R /tmp/dmg/PasteFlow.app $APP
codesign -d -r- $APP 2>/dev/null | sed -n 's/^designated => //p' | csreq -r- -b /tmp/requirement; R="$(xxd -p /tmp/requirement | tr -d '\n')"
for what in Accessibility ListenEvent PostEvent; do sudo sqlite3 "/Library/Application Support/com.apple.TCC/TCC.db" "INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, indirect_object_identifier_type, indirect_object_identifier, flags, last_modified) VALUES ('kTCCService$what', '$ID', 0, 2, 3, 1, X'$R', 0, 'UNUSED', 0, CAST(strftime('%s','now') AS INTEGER));"; done
sudo pkill -x tccd; open $APP; sleep 8; drive tap esc; sleep 2
(/tmp/drive pad /tmp/pad.txt >/dev/null 2>&1 &); sleep 3
echo "PasteFlow before the taps:"; drive windows PasteFlow | sed 's/^/   /'
drive double cmd
for t in 0.3 0.7 1 2; do sleep $t; echo "after another $t s: PasteFlow: $(drive windows PasteFlow | grep -v 'layer 25' | tr '\n' ';')  in front: $(front)"; done
siri; picture "taps-both"
drive type "hello"; sleep 2; siri; picture "typing-after-taps"; echo "in front: $(front)"
