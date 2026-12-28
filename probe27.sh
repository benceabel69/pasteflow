#!/bin/bash
# When does an app that's running learn that it was allowed in System Settings?
set -u
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)) $(uname -m)"
A=/tmp/Trust.app; mkdir -p $A/Contents/MacOS; swiftc -O -o $A/Contents/MacOS/Trust trust.swift || exit 1
cat > $A/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.trust</string><key>CFBundleExecutable</key><string>Trust</string><key>CFBundleName</key><string>Trust</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
P
codesign -s - -f $A 2>/dev/null
DB="/Library/Application Support/com.apple.TCC/TCC.db"
codesign -d -r- $A 2>/dev/null | sed -n 's/^.*designated => //p' | csreq -r- -b /tmp/requirement
row() { sudo sqlite3 "$DB" "INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, indirect_object_identifier_type, indirect_object_identifier, flags, last_modified) VALUES ('kTCCService$1', 'test.trust', 0, $2, 3, 1, X'$(xxd -p /tmp/requirement | tr -d '\n')', 0, 'UNUSED', 0, CAST(strftime('%s','now') AS INTEGER));"; }
note() { echo "$*" >> /tmp/trust.txt; }
echo "=== the services in the database"; sudo sqlite3 "$DB" "select service, client, auth_value from access" | cut -c1-120 | sort | uniq | head -30
open -g $A; sleep 4
note "       -- allowed in the database, tccd started again"; row Accessibility 2; sudo pkill -x tccd; sleep 7
note "       -- the notice that settings changed (Darwin)"; notifyutil -p com.apple.tcc.access.changed; sleep 5
note "       -- the notice of accessibility (distributed)"; swift -e 'import Foundation; DistributedNotificationCenter.default().postNotificationName(Notification.Name("com.apple.accessibility.api"), object: nil, userInfo: nil, deliverImmediately: true)' 2>/dev/null; sleep 5
note "       -- started again"; pkill -x Trust; sleep 1; cp /tmp/trust.txt /tmp/first.txt; open -g $A; sleep 5; cat /tmp/first.txt /tmp/trust.txt
note ""; echo "=== taken away again while it runs"; : > /tmp/second.txt; row Accessibility 0; sudo pkill -x tccd; sleep 7; cat /tmp/trust.txt | tail -3
exit 0
