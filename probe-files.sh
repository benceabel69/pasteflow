#!/bin/bash
# What may an app do with files somebody copied in Finder, and what does Finder do with files an app puts on the clipboard?
# Only for GitHub's throwaway Macs.
set -u
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
OUT="$PWD/results"; mkdir -p "$OUT" /tmp/probes
echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)) $(uname -m)"
csrutil status
swiftc -O -swift-version 5 -o /tmp/fileprobe probe-files.swift 2>&1 | grep error: | head; swiftc -O -o /tmp/drive drive.swift 2>/dev/null
P=/tmp/fileprobe
cat > /tmp/sandbox.plist <<X
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>com.apple.security.app-sandbox</key><true/></dict></plist>
X
# make <name> [sandbox]: an app of its own for every try, so that no answer of macOS carries over.
make() {
  local app="/tmp/probes/$1.app"; mkdir -p "$app/Contents/MacOS"; cp $P "$app/Contents/MacOS/probe"
  cat > "$app/Contents/Info.plist" <<X
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.files.$1</string><key>CFBundleExecutable</key><string>probe</string><key>CFBundleName</key><string>$1</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>1</string><key>CFBundleVersion</key><string>1</string><key>LSUIElement</key><true/><key>NSDesktopFolderUsageDescription</key><string>Probe</string><key>NSDocumentsFolderUsageDescription</key><string>Probe</string></dict></plist>
X
  if [ "${2:-}" = sandbox ]; then codesign -s - -f --entitlements /tmp/sandbox.plist "$app" 2>/dev/null; else codesign -s - -f "$app" 2>/dev/null; fi
}
# try <name> <steps> <paths…>: an app does these things. A name that begins with "boxed" is one in Apple's sandbox.
try() {
  local name="$1" steps="$2" out=/tmp/probes/out.txt; shift 2
  case "$name" in boxed*) out="$HOME/Library/Containers/test.files.$name/Data/out.txt"; make "$name" sandbox ;; *) make "$name" ;; esac
  rm -f "$out"; echo "   $name"
  open -n -a "/tmp/probes/$name.app" --args app /tmp/probes/out.txt "$steps" "$@"
  local end=$((SECONDS + 12))
  while [ $SECONDS -lt $end ] && ! grep -q "      done" "$out" 2>/dev/null; do sleep 0.3; done
  cat "$out" 2>/dev/null; grep -q "      done" "$out" 2>/dev/null || { echo " <- it never came back"; screencapture -x "$OUT/$name.png"; }
  $P windows | grep -i "UserNotificationCenter" | sed 's/^/      >>> macOS asks: /'
  pkill -f "/tmp/probes/$name.app"; sleep 0.4
}
copy() {
  $P text; open -R "$1"; sleep 2.5; /tmp/drive tap cmd+c; sleep 1.2
  $P types > /tmp/types.txt; grep -q file-url /tmp/types.txt || { sleep 2; /tmp/drive tap cmd+c; sleep 1.5; $P types > /tmp/types.txt; }
  grep -q file-url /tmp/types.txt && echo "=== copied in Finder: $1" || { echo "=== NOT COPIED: $1"; $P windows; screencapture -x "$OUT/not-copied.png"; }
}
# What arrives when somebody presses Command-V in an empty folder of Finder?
into() {
  mkdir -p "/tmp/in/$1"; open "/tmp/in/$1"; sleep 2.5; /tmp/drive tap cmd+v; sleep 3
  echo "      >>> in Finder: $(cd "/tmp/in/$1" && for f in *; do [ -e "$f" ] && echo "$f ($(stat -f %z "$f"))"; done | tr '\n' ';')"
  /tmp/drive tap cmd+w; sleep 0.5
}
$P picture /tmp/whale.png
for place in Documents Desktop; do cp /tmp/whale.png "$HOME/$place/whale.png"; echo words > "$HOME/$place/notes.txt"; done
echo "=== is the folder protected here at all?"
try control path,read "$HOME/Documents/whale.png"
log show --last 40s --style compact --predicate 'subsystem == "com.apple.TCC"' 2>/dev/null | grep -i "test.files\|SystemPolicyDocuments" | cut -c1-260 | head -8
sudo sqlite3 "/Library/Application Support/com.apple.TCC/TCC.db" "select service, client, auth_value from access where service like 'kTCCServiceSystemPolicy%'" | head -12
copy "$HOME/Documents/whale.png"; $P kinds
into straight-from-finder
echo "=== an app in Apple's sandbox, which has no rights to that file"
copy "$HOME/Documents/whale.png"
try boxed-control path,read "$HOME/Documents/whale.png"
try boxed-string string,stat,read
try boxed-names names,read
try boxed-objects objects,stat,read
$P text
try boxed-later path,read "$HOME/Documents/whale.png"
echo "=== files an app puts on the clipboard"
try writes-objects write "$HOME/Documents/whale.png" "$HOME/Documents/notes.txt"; $P types; into objects
try writes-names writenames "$HOME/Documents/whale.png" "$HOME/Documents/notes.txt"; $P types; into names
try boxed-writes-objects write "$HOME/Documents/whale.png"; $P types; into boxed-objects
try boxed-writes-names writenames "$HOME/Documents/whale.png"; $P types; into boxed-names
echo "=== 3000 files"
mkdir -p "$HOME/Documents/Many"; (cd "$HOME/Documents/Many" && for i in $(seq 1 3000); do : > "file $i.txt"; done)
open "$HOME/Documents/Many"; sleep 6; $P text; /tmp/drive tap cmd+a; sleep 1.5; /tmp/drive tap cmd+c; sleep 5; $P times
/tmp/drive tap cmd+w; sleep 0.5
echo "=== text with formatting"
printf '<html><body><p>Plain <b>bold</b> and <a href="https://example.com/">a link</a></p><table border="1"><tr><td>one</td><td>two</td></tr></table></body></html>' > /tmp/page.html
textutil -convert rtf /tmp/page.html -output /tmp/page.rtf
open -a TextEdit /tmp/page.rtf; sleep 4; /tmp/drive tap cmd+a; sleep 0.5; $P text; /tmp/drive tap cmd+c; sleep 1; echo "   from TextEdit"; $P kinds
$P keep; /tmp/drive tap cmd+n; sleep 2; /tmp/drive tap cmd+v; sleep 1.5; /tmp/drive tap cmd+a; sleep 0.5; $P text; /tmp/drive tap cmd+c; sleep 1
echo "   kept, pasted into TextEdit and copied again: bold $($P rtf | grep -c '\\b '), a link $($P rtf | grep -c HYPERLINK), a table $($P rtf | grep -c trowd)"
pkill -x TextEdit
open -a Safari /tmp/page.html; sleep 9; $P text; /tmp/drive tap cmd+a; sleep 0.7; /tmp/drive tap cmd+c; sleep 1.5; echo "   from Safari"; $P kinds; $P html | cut -c1-300
pkill -x Safari; screencapture -x "$OUT/end.png"
exit 0
