#!/bin/bash
# Which keys an app hears that gets its permission while it runs. Only for GitHub's throwaway Macs.
set -u
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)) $(uname -m)"
mkdir -p /tmp/Taps.app/Contents/MacOS
swiftc -O -o /tmp/Taps.app/Contents/MacOS/Taps taps.swift & swiftc -O -o /tmp/press press.swift & wait
cat > /tmp/Taps.app/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.taps</string><key>CFBundleExecutable</key><string>Taps</string><key>CFBundleName</key><string>Taps</string><key>CFBundlePackageType</key><string>APPL</string><key>LSUIElement</key><true/></dict></plist>
P
codesign -s - -f /tmp/Taps.app 2>/dev/null
codesign -d -r- /tmp/Taps.app 2>/dev/null | sed -n 's/^.*designated => //p' | csreq -r- -b /tmp/requirement; R="$(xxd -p /tmp/requirement | tr -d '\n')"
DB="/Library/Application Support/com.apple.TCC/TCC.db"
allow() { sudo sqlite3 "$DB" "INSERT OR REPLACE INTO access (service, client, client_type, auth_value, auth_reason, auth_version, csreq, indirect_object_identifier_type, indirect_object_identifier, flags, last_modified) VALUES ('kTCCServiceAccessibility', 'test.taps', 0, 2, 3, 1, X'$R', 0, 'UNUSED', 0, CAST(strftime('%s','now') AS INTEGER));"; sudo pkill -x tccd; }
takeBack() { sudo sqlite3 "$DB" "DELETE FROM access WHERE client = 'test.taps';"; sudo pkill -x tccd; sleep 2; /tmp/press notice; }
for round in 1 2 3 4; do
  echo "=== $round. The permission comes while it runs"
  rm -f /tmp/taps.txt; open /tmp/Taps.app; sleep 3; (/tmp/press 22 &)
  allow
  # As a person does it, the notice follows at once. In the big test it follows two seconds later.
  [ $((round % 2)) = 1 ] && sleep 2; /tmp/press notice
  for _ in $(seq 1 40); do grep -q "at the end" /tmp/taps.txt && break; sleep 0.5; done
  cat /tmp/taps.txt; pkill -x Taps; sleep 1; pkill -x press; sleep 1
  if [ $round = 4 ]; then
    echo "=== Opened again, it has the permission from the start"
    rm -f /tmp/taps.txt; (/tmp/press 12 &); open /tmp/Taps.app
    for _ in $(seq 1 40); do grep -q "at the end" /tmp/taps.txt && break; sleep 0.5; done; cat /tmp/taps.txt
  fi
  takeBack; sleep 1
done
exit 0
