#!/usr/bin/env bash
# Prints the newest screenshots on this computer, newest first: age, a tab, the path.
#
#   shot.sh [how many, 1 to 10]
#
# Set SCREENSHOT_DIR to look in one folder of your own. The script reads file names and dates.
# It copies a picture only when Claude couldn't open the original: a format it doesn't read, or a
# name with special characters in it. Those copies go to a private temporary folder for a day.
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
count="${1:-1}"
case "$count" in '' | *[!0-9]*) count=1 ;; esac
[ "${#count}" -gt 2 ] && count=10
[ "$count" -lt 1 ] && count=1
[ "$count" -gt 10 ] && count=10

is_picture() {
  case "$1" in
    *.[pP][nN][gG] | *.[jJ][pP][gG] | *.[jJ][pP][eE][gG] | *.[wW][eE][bB][pP] | *.[gG][iI][fF] | *.[hH][eE][iI][cC] | *.[tT][iI][fF][fF]) return 0 ;;
  esac
  return 1
}

# Names that screenshot apps use, for folders that hold other pictures too.
is_named_like_one() {
  case "${1##*/}" in
    [Ss]creenshot* | [Ss]creen\ [Ss]hot* | [Ss]creen_[Ss]hot* | [Ss]creencast* | CleanShot* | SCR-* | [Ff]lameshot* | [Bb]ildschirmfoto* | Capture\ d* | Captura\ de\ * | Schermata\ * | Schermafbeelding\ *) return 0 ;;
  esac
  return 1
}

# One line per picture in a folder: seconds since 1970, the path, and the path again (see below).
#   list <folder> all|named|marked
list() {
  [ -d "$1" ] || return 0
  local file
  for file in "$1"/*; do
    [ -f "$file" ] && is_picture "$file" || continue
    case "$2" in
      named) is_named_like_one "$file" || continue ;;
      # macOS marks every screenshot it takes, whatever the language and the name.
      marked) is_named_like_one "$file" || xattr -p com.apple.metadata:kMDItemIsScreenCapture "$file" >/dev/null 2>&1 || continue ;;
    esac
    row "$file"
  done
}

row() { printf '%s\t%s\t%s\n' "$(taken "$1")" "$1" "$1"; }

# The PasteFlow app moves screenshots from the Desktop into its own history. This lists the
# screenshots in it and nothing else. One marked Sensitive there is listed as its blurred copy,
# with the original last, which is only used to leave out doubles.
pasteflow_shots() {
  local app="$HOME/Library/Application Support/PasteFlow" when file
  [ -f "$app/history.sqlite" ] && command -v sqlite3 >/dev/null || return 0
  sqlite3 -readonly -separator $'\t' "$app/history.sqlite" "
    select strftime('%s', createdAt), imageFile from item
    where source in ('screenshotFolder', 'screenshotClipboard') and imageFile is not null
    order by createdAt desc limit $count" 2>/dev/null |
    while IFS=$'\t' read -r when file; do
      [ -f "$app/Images/$file" ] || continue
      if [ -f "$app/Sensitive/$file" ]; then printf '%s\t%s\t%s\n' "$when" "$app/Sensitive/$file" "$app/Images/$file"
      else printf '%s\t%s\t%s\n' "$when" "$app/Images/$file" "$app/Images/$file"; fi
    done
}

on_mac=false
case "$(uname -s)" in
  Darwin) on_mac=true ;;
esac

taken() {
  if $on_mac; then stat -f %B "$1"; else stat -c %Y "$1"; fi
}

windows_shots() { # $1 = the .ps1 file as a Windows path, $2 = the tool that turns a Windows path back
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$1" "$count" </dev/null | tr -d '\r' | while IFS=$'\t' read -r age path; do
    if [ -n "$path" ]; then printf '%s\t%s\n' "$age" "$("$2" -u "$path")"; else printf '%s\n' "$age"; fi
  done
}

if [ -n "${SCREENSHOT_DIR:-}" ]; then
  where="$SCREENSHOT_DIR"
  found="$(list "$SCREENSHOT_DIR" all)"
elif $on_mac; then
  where="$(defaults read com.apple.screencapture location 2>/dev/null || true)"
  where="${where/#\~/$HOME}"
  [ -d "$where" ] || where="$HOME/Desktop"
  found="$(
    list "$where" marked
    # Screenshots kept somewhere else, from the last 30 days.
    mdfind 'kMDItemIsScreenCapture == 1 && kMDItemContentTypeTree == "public.image" && kMDItemFSCreationDate >= $time.now(-2592000)' 2>/dev/null |
      while IFS= read -r file; do [ -f "$file" ] && is_picture "$file" && row "$file"; done
    pasteflow_shots
  )"
elif [ -n "${MSYSTEM:-}" ] && command -v cygpath >/dev/null; then
  windows_shots "$(cygpath -w "$here/shot.ps1")" cygpath
  exit
elif grep -qi microsoft /proc/version 2>/dev/null && command -v wslpath >/dev/null && command -v powershell.exe >/dev/null; then
  windows_shots "$(wslpath -w "$here/shot.ps1")" wslpath
  exit
else
  pictures="$(xdg-user-dir PICTURES 2>/dev/null || true)"
  # Without a setting for it, xdg-user-dir answers with the home folder.
  [ -d "$pictures" ] && [ "$pictures" != "$HOME" ] || pictures="$HOME/Pictures"
  where="$pictures/Screenshots"
  found="$(
    list "$pictures/Screenshots" all
    list "$pictures" named
    list "$HOME/Desktop" named
  )"
fi

if [ -z "$found" ]; then
  echo "No screenshots found. Looked in: $where"
  echo "If they're saved somewhere else, set SCREENSHOT_DIR to that folder."
  exit 0
fi

age() {
  local seconds=$(($(date +%s) - $1)) number unit
  if [ "$seconds" -lt 60 ]; then echo "less than a minute ago"; return; fi
  if [ "$seconds" -lt 3600 ]; then number=$((seconds / 60)) unit=minute
  elif [ "$seconds" -lt 86400 ]; then number=$((seconds / 3600)) unit=hour
  else number=$((seconds / 86400)) unit=day; fi
  [ "$number" -eq 1 ] || unit="${unit}s"
  echo "$number $unit ago"
}

copies="${TMPDIR:-/tmp}"
copies="${copies%/}/latest-screenshots-$(id -u)"

# A path Claude can type and open. $2 names the copy, when one is needed.
openable() {
  local file="$1" name
  name="${file##*/}"
  case "$name" in
    *.[hH][eE][iI][cC] | *.[tT][iI][fF][fF]) ;;
    # macOS puts a special space before AM and PM, which gets lost when a path is typed again.
    *) if [ -z "$(printf %s "$file" | LC_ALL=C tr -d ' -~')" ]; then printf %s "$file"; return; fi ;;
  esac
  mkdir -p -m 700 "$copies" 2>/dev/null
  if [ ! -O "$copies" ] || [ -L "$copies" ]; then printf %s "$file"; return; fi
  find "$copies" -type f -mtime +1 -delete 2>/dev/null
  local copy="$copies/screenshot-$2"
  case "$name" in
    *.[hH][eE][iI][cC] | *.[tT][iI][fF][fF])
      if command -v sips >/dev/null && sips -s format png "$file" --out "$copy.png" >/dev/null 2>&1; then printf %s "$copy.png"; else printf %s "$file"; fi ;;
    *)
      copy="$copy.$(printf %s "${name##*.}" | tr '[:upper:]' '[:lower:]')"
      if cp "$file" "$copy" 2>/dev/null; then printf %s "$copy"; else printf %s "$file"; fi ;;
  esac
}

printf '%s\n' "$found" | sort -t $'\t' -k1,1nr -k2 | {
  number=0
  shown=()
  while IFS=$'\t' read -r when file original; do
    [ "$number" -lt "$count" ] || break
    # The same picture can be on the Desktop and in PasteFlow.
    for other in ${shown[@]+"${shown[@]}"}; do
      if [ "$other" = "$original" ] || cmp -s "$other" "$original"; then continue 2; fi
    done
    shown+=("$original")
    number=$((number + 1)) # part of the copy's name: two screens give two screenshots in the same second
    printf '%s\t%s\n' "$(age "$when")" "$(openable "$file" "$when-$number")"
  done
}
