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
# ready <app>: waits until it's in front with a window.
ready() {
  local end=$((SECONDS + 60))
  while [ $SECONDS -lt $end ]; do $P windows | grep -q "^$1 " && [ "$($P front)" = "$1" ] && { sleep 1.5; return 0; }; sleep 0.5; done
  echo "   $1 never came to the front, $($P front) did"; $P windows | head -5; screencapture -x "$OUT/not-$1.png"; return 1
}
tap() { /tmp/drive tap "$1"; sleep "${2:-0.7}"; }
bold() { echo "      $1: bold $($P rtf | grep -c '\\b[ \\]'), a link $($P rtf | grep -c HYPERLINK), a table $($P rtf | grep -c trowd)"; }
$P picture /tmp/whale.png
echo "=== several files"
mkdir -p /tmp/some/Trip "$HOME/Documents/Trip"
for place in /tmp/some "$HOME/Documents"; do for name in one two; do echo "words $name" > "$place/$name.txt"; done; done
for place in /tmp/some "$HOME/Documents"; do for board in own general; do for kind in names objects; do
  echo "   $kind, $board, $place"; $P put $board $kind 3 "$place/one.txt" "$place/two.txt" "$place/Trip" & sleep 1; $P list $board; wait; echo "      and when it's gone:"; $P list $board
done; done; done
echo "   ending at once"; $P put general names 0 /tmp/some/one.txt /tmp/some/two.txt /tmp/some/Trip; sleep 0.5; $P list general
echo "=== several files, pasted in Finder"
for kind in names objects; do $P put general $kind 14 "$HOME/Documents/one.txt" "$HOME/Documents/two.txt" "$HOME/Documents/Trip" & sleep 1; into "several-$kind"; wait; done
echo "=== files pasted into Terminal"
open -a Terminal; ready Terminal && { /tmp/drive type "cat > /tmp/terminal.txt"; tap return 1; $P put general names 6 "/tmp/some/one.txt" "$HOME/Documents/two.txt" & sleep 1; tap cmd+v 1.5; tap return 0.5; tap ctrl+d 1; wait; sed 's/^/      /' /tmp/terminal.txt; screencapture -x "$OUT/terminal.png"; }
pkill -x Terminal
echo "=== text with formatting"
printf '<html><body><p>Plain <b>bold</b> and <a href="https://example.com/">a link</a></p><table border="1"><tr><td>one</td><td>two</td></tr></table></body></html>' > /tmp/page.html
textutil -convert rtf /tmp/page.html -output /tmp/page.rtf
open -a TextEdit /tmp/page.rtf
if ready TextEdit; then
  tap cmd+a; $P text; tap cmd+c 1.5; echo "   from TextEdit"; $P kinds; bold copied
  $P keep; tap cmd+n 2.5; tap cmd+v 1.5; tap cmd+a; $P text; tap cmd+c 1.5; bold "kept, pasted and copied again"
fi
open -a Safari /tmp/page.html
if ready Safari; then
  sleep 4; tap cmd+a; $P text; tap cmd+c 2; echo "   from Safari"; $P kinds; $P html | cut -c1-300
  $P only html
  open -a TextEdit; if ready TextEdit; then tap cmd+n 2.5; tap cmd+v 2; tap cmd+a; $P text; tap cmd+c 1.5; bold "only its HTML, pasted into TextEdit and copied again"; fi
fi
screencapture -x "$OUT/end.png"
exit 0
