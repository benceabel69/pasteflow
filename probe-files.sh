#!/bin/bash
# When does macOS ask about files, after somebody copied one in Finder? Only for GitHub's throwaway Macs.
set -u
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
OUT="$PWD/results"; mkdir -p "$OUT" /tmp/probes
echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)) $(uname -m)"
swiftc -O -swift-version 5 -o /tmp/fileprobe probe-files.swift 2>&1 | grep error: | head; swiftc -O -o /tmp/drive drive.swift 2>/dev/null
P=/tmp/fileprobe; n=0
# An app of its own for every try, so that no answer of macOS carries over.
make() {
  local app="/tmp/probes/$1.app"; mkdir -p "$app/Contents/MacOS"; cp $P "$app/Contents/MacOS/probe"
  cat > "$app/Contents/Info.plist" <<X
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.files.$1</string><key>CFBundleExecutable</key><string>probe</string><key>CFBundleName</key><string>$1</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>1</string><key>CFBundleVersion</key><string>1</string><key>LSUIElement</key><true/><key>NSDesktopFolderUsageDescription</key><string>Probe</string><key>NSDocumentsFolderUsageDescription</key><string>Probe</string><key>NSDownloadsFolderUsageDescription</key><string>Probe</string></dict></plist>
X
  codesign -s - -f "$app" 2>/dev/null
}
look() { $P windows | sort > /tmp/now.txt; comm -13 /tmp/before.txt /tmp/now.txt; }
# try <name> <steps> <paths…>: an app without permissions does these things. What's on screen afterwards that wasn't before?
try() {
  local name="$1" steps="$2"; shift 2
  [ -d "/tmp/probes/$name.app" ] || make "$name"
  rm -f /tmp/probes/out.txt; $P windows | sort > /tmp/before.txt
  echo "   $name"
  open -n -a "/tmp/probes/$name.app" --args app /tmp/probes/out.txt "$steps" "$@"
  local end=$((SECONDS + 9))
  while [ $SECONDS -lt $end ] && ! grep -q "      done" /tmp/probes/out.txt 2>/dev/null; do sleep 0.3; done
  sleep 1.2; cat /tmp/probes/out.txt 2>/dev/null; grep -q "      done" /tmp/probes/out.txt 2>/dev/null || echo " <- it never came back"
  local new; new="$(look)"
  if echo "$new" | grep -q UserNotificationCenter; then n=$((n + 1)); echo "      >>> macOS ASKS: $(echo "$new" | tr '\n' ';')"; screencapture -x "$OUT/$n-$name.png"
  elif [ -n "$new" ]; then echo "      new windows: $(echo "$new" | tr '\n' ';')"; fi
  pkill -f "/tmp/probes/$name.app" ; pkill -x UserNotificationCenter; sleep 0.6
}
# A real copy: Finder shows the file, and somebody presses ⌘C.
copy() {
  $P text; open -R "$1"; sleep 2.5
  /tmp/drive tap cmd+c; sleep 1.2
  $P types > /tmp/types.txt; grep -q file-url /tmp/types.txt || { sleep 2; /tmp/drive tap cmd+c; sleep 1.5; $P types > /tmp/types.txt; }
  grep -q file-url /tmp/types.txt && echo "=== copied in Finder: $1" || { echo "=== NOT COPIED: $1"; cat /tmp/types.txt; $P windows; screencapture -x "$OUT/not-copied.png"; }
}
$P picture /tmp/whale.png
for place in Documents Desktop Downloads; do
  mkdir -p "$HOME/$place/Trip"; for name in whale second; do cp /tmp/whale.png "$HOME/$place/$name.png"; done
  echo "words" > "$HOME/$place/notes.txt"; cp /tmp/whale.png "$HOME/$place/Trip/deep.png"
done
echo "=== without a copy: is the question seen at all?"
try control-documents path,stat,icon,read "$HOME/Documents/whale.png"
try control-desktop path,read "$HOME/Desktop/whale.png"
for place in Documents Desktop; do
  copy "$HOME/$place/whale.png"; [ $place = Documents ] && cat /tmp/types.txt
  try "stat-$place" string,stat,gone
  try "icon-$place" string,icon
  try "thumb-$place" string,thumb
  try "names-$place" names,read
  try "string-$place" string,read
  try "objects-$place" objects,stat,icon,thumb,picture,read,other,folder "$HOME/$place/whale.png" "$HOME/$place/second.png"
  $P text
  try "objects-$place" path,read "$HOME/$place/whale.png"
  try "write-$place" write "$HOME/$place/whale.png"; $P types
  try "after-write-$place" objects,read
  try "show-$place" path,reveal,wait "$HOME/$place/whale.png"
  try "open-$place" path,open,wait "$HOME/$place/whale.png"
  pkill -x Preview
  xattr "$HOME/$place/whale.png" "$HOME/$place" | sed 's/^/      attribute: /'
done
copy "$HOME/Downloads/whale.png"
try string-Downloads string,stat,read
try objects-Downloads objects,read
copy "$HOME/Documents/Trip"; cat /tmp/types.txt
try folder-Documents objects,stat,icon,thumb
echo "=== several"
open "$HOME/Documents"; sleep 2; $P text; /tmp/drive tap cmd+a; sleep 0.5; /tmp/drive tap cmd+c; sleep 1.5; $P types
try several-Documents objects,read
echo "=== another disk"
hdiutil create -quiet -size 20m -fs APFS -volname Stick /tmp/stick.dmg && hdiutil attach -quiet /tmp/stick.dmg; cp /tmp/whale.png /Volumes/Stick/
try control-disk path,stat,icon,read /Volumes/Stick/whale.png
copy /Volumes/Stick/whale.png
try string-disk string,stat,icon,read
try objects-disk objects,read
echo "=== what tccd wrote down"
sqlite3 "$HOME/Library/Application Support/com.apple.TCC/TCC.db" "select service, client, auth_value from access where client like 'test.files%'"
log show --last 12m --style compact --predicate 'process == "tccd" AND eventMessage CONTAINS "test.files"' 2>/dev/null | grep -E "PROMPT|prompt" | sed -E 's/^(.{0,23}).*(AUTHREQ_PROMPTING|PROMPT)/\1 \2/' | cut -c1-220 | head -30
exit 0
