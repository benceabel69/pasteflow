#!/bin/bash
# When does an app that's running learn that it was allowed in System Settings, and may it press keys then?
set -u
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)) $(uname -m)"
A=/tmp/Trust.app; mkdir -p $A/Contents/MacOS; swiftc -O -o $A/Contents/MacOS/Trust trust.swift || exit 1
swiftc -O -o /tmp/hear hear.swift || exit 1
cat > $A/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.trust</string><key>CFBundleExecutable</key><string>Trust</string><key>CFBundleName</key><string>Trust</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
P
codesign -s - -f $A 2>/dev/null
DB="/Library/Application Support/com.apple.TCC/TCC.db"
codesign -d -r- $A 2>/dev/null | sed -n 's/^.*designated => //p' | csreq -r- -b /tmp/requirement
row() { sudo sqlite3 "$DB" "INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, indirect_object_identifier_type, indirect_object_identifier, flags, last_modified) VALUES ('kTCCService$1', 'test.trust', 0, $2, 3, 1, X'$(xxd -p /tmp/requirement | tr -d '\n')', 0, 'UNUSED', 0, CAST(strftime('%s','now') AS INTEGER));"; }
note() { echo "$*" >> /tmp/trust.txt; }
mine() { echo "rows of the test app: $(sudo sqlite3 "$DB" "select service, auth_value from access where client = 'test.trust'" | tr '\n' ' ') $(sqlite3 "$HOME/Library/Application Support/com.apple.TCC/TCC.db" "select service, auth_value from access where client = 'test.trust'" | tr '\n' ' ')"; }
press() { : > /tmp/heard.txt; echo "press $1" > /tmp/order.txt; sleep 2.5; note "       -- the other program: $(tr '\n' ' ' < /tmp/heard.txt)"; }
/tmp/hear >> /tmp/heard.txt 2>&1 &
sleep 1
open -g $A; sleep 11
note "       -- before anything is allowed: $(mine)"; press 7
note "       -- allowed in the database, tccd started again"; row Accessibility 2; sudo pkill -x tccd; sleep 5
press 8
note "       -- the app itself says that accessibility changed"; echo notice > /tmp/order.txt; sleep 3
press 9
note "       -- $(mine)"
note "       -- started again"; pkill -x Trust; sleep 1; cp /tmp/trust.txt /tmp/first.txt; open -g $A; sleep 4; press 11
cat /tmp/first.txt /tmp/trust.txt
screencapture -x /tmp/screen.png 2>/dev/null; ls -l /tmp/screen.png 2>/dev/null | awk '{print "picture", $5}'
exit 0
