#!/bin/bash
# Where PasteFlow stands still when it's opened from its disk image. Only for GitHub's throwaway Macs.
set -u
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Only for GitHub's Macs."; exit 2; }
OUT="$PWD/results"; mkdir -p "$OUT"
echo "macOS $(sw_vers -productVersion) $(uname -m)"
swiftc -O -o /tmp/drive drive.swift 2>/dev/null
xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");Safari;$(uuidgen)" app.dmg
hdiutil attach -nobrowse app.dmg >/dev/null 2>&1; START=$SECONDS
at() { echo "$((SECONDS - START)) s: $*"; }
(open /Volumes/PasteFlow/PasteFlow.app &)
for i in $(seq 1 60); do /tmp/drive press CoreServicesUIAgent Open >/dev/null 2>&1 && break; sleep 2; done; at "Open pressed"
for i in $(seq 1 60); do pgrep -x PasteFlow >/dev/null && break; sleep 1; done; at "it runs"
for n in 1 2 3 4 5; do
  sample PasteFlow 2 -file "$OUT/sample-$n.txt" >/dev/null 2>&1; at "sample $n"
  /tmp/drive windows PasteFlow; screencapture -x "$OUT/$n.png"; sleep 20
done
sample iconservicesagent 2 -file "$OUT/icons.txt" >/dev/null 2>&1; ps -axo pid,etime,%cpu,comm | grep -iE "icon|PasteFlow|lsd" | head
awk '/Call graph/,/Total number/' "$OUT/sample-3.txt" | head -90
exit 0
