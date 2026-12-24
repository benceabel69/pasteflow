#!/usr/bin/env bash
# Checks the plugin's scripts on this machine with made-up pictures. Meant for a throwaway CI
# machine: it puts test files in the folder where screenshots are normally saved.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
shot="$root/plugins/pasteflow/skills/shot/scripts/shot.sh"
failed=0

check() { # name, what we got, a pattern it must match
  if [[ "$2" == $3 ]]; then echo "ok    $1"; else echo "WRONG $1"; echo "      got:      $2"; echo "      expected: $3"; failed=1; fi
}
minutes_ago() { # file, minutes
  local when; when="$(date -v-"$2"M +%Y%m%d%H%M 2>/dev/null || date -d "$2 minutes ago" +%Y%m%d%H%M)"; touch -t "$when" "$1"
}
picture() { # file, minutes ago
  base64 -d > "$1" <<< 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='
  echo "$1" >> "$1" # no two the same: doubles are left out on purpose
  minutes_ago "$1" "$2"
}
paths() { cut -f2; }
opens() { # the path must be a real picture. Byte by byte: grep on a Mac gives up on a PNG's first one otherwise.
  if [ -s "$1" ] && head -c 4 "$1" | LC_ALL=C grep -q PNG; then echo yes; else echo "no: $1"; fi
}

# A folder of its own.
own="$(mktemp -d)"
picture "$own/one.png" 200; picture "$own/two.png" 70; picture "$own/three with spaces.png" 5
echo "not a picture" > "$own/notes.txt"
export SCREENSHOT_DIR="$own"
check "newest one"            "$("$shot" | paths)"                         "*three with spaces.png"
check "one line by default"   "$("$shot" | wc -l | tr -d ' ')"            "1"
check "age in minutes"        "$("$shot" 1 | cut -f1)"                     "[4-6] minutes ago"
check "last two, in order"    "$("$shot" 2 | paths | tr '\n' '|')"        "*three with spaces.png|*two.png|"
check "age in hours"          "$("$shot" 2 | tail -1 | cut -f1)"           "1 hour ago"
check "more than there are"   "$("$shot" 9 | wc -l | tr -d ' ')"          "3"
cp "$own/two.png" "$own/copy of two.png"; minutes_ago "$own/copy of two.png" 60
check "the same picture twice" "$("$shot" 9 | wc -l | tr -d ' ')"         "3"
check "a strange number"      "$("$shot" 'x; echo hi' | wc -l | tr -d ' ')" "1"
check "the path opens"        "$(opens "$("$shot" 1 | paths)")"           "yes"
empty="$(mktemp -d)"
check "an empty folder"       "$(SCREENSHOT_DIR="$empty" "$shot" | head -1)" "No screenshots found. Looked in: *"
unset SCREENSHOT_DIR

# The folder the system saves screenshots to.
case "$(uname -s)" in
  Darwin)
    place="$HOME/Desktop"; name=$'Screenshot 2026-12-24 at 1.02.03\xe2\x80\xafAM.png'
    mkdir -p "$place"; picture "$place/holiday.png" 1; picture "$place/$name" 2
    got="$("$shot" 1 | paths)"
    check "macOS: a photo is skipped, the odd space in the name is handled" "$(opens "$got")$(printf %s "$got" | LC_ALL=C grep -c '[^ -~]')" "yes0"

    # A PasteFlow history with a screenshot that is on the Desktop too, a copied picture, and one marked Sensitive.
    app="$HOME/Library/Application Support/PasteFlow"
    if [ -e "$app" ]; then echo "PasteFlow is installed here, skipping its part"; else
      mkdir -p "$app/Images" "$app/Sensitive"
      cp "$place/$name" "$app/Images/A.png"
      picture "$app/Images/B.png" 1; picture "$app/Images/C.png" 1; picture "$app/Sensitive/C.png" 1
      sqlite3 "$app/history.sqlite" "
        create table item (source text, imageFile text, createdAt datetime);
        insert into item values
          ('screenshotFolder', 'A.png', strftime('%Y-%m-%d %H:%M:%f', 'now', '-110 seconds')),
          ('clipboard', 'B.png', strftime('%Y-%m-%d %H:%M:%f', 'now', '-5 seconds')),
          ('screenshotClipboard', 'C.png', strftime('%Y-%m-%d %H:%M:%f', 'now', '-40 seconds'));"
      got="$("$shot" 3)"
      check "macOS: PasteFlow's newest, as the blurred copy" "$(printf '%s\n' "$got" | head -1)" "less than a minute ago*/PasteFlow/Sensitive/C.png"
      check "macOS: the double is left out" "$(printf '%s\n' "$got" | grep -c .)" "2"
      check "macOS: a copied picture isn't a screenshot" "$(printf '%s\n' "$got" | grep -c 'B.png')" "0"
    fi
    ;;
  Linux)
    place="$HOME/Pictures/Screenshots"; mkdir -p "$place"; picture "$place/Screenshot From 2026-12-24 01-02-03.png" 2
    check "Linux: found" "$("$shot" 1 | paths)" "*/Pictures/Screenshots/Screenshot From 2026-12-24 01-02-03.png"
    ;;
  *)
    place="$(cygpath -u "$USERPROFILE")/Pictures/Screenshots"; mkdir -p "$place"
    picture "$place/Screenshot 2026-12-24 010203.png" 2; picture "$place/Képernyőkép 2026-12-24.png" 1
    got="$("$shot" 2 | paths)"
    check "Windows: two found, newest first" "$(printf '%s|' $(printf %s "$got" | tr ' ' '_'))" "*Képernyőkép_2026-12-24.png|*Screenshot_2026-12-24_010203.png|"
    check "Windows: the path opens" "$(opens "$(printf '%s\n' "$got" | head -1)")" "yes"
    ;;
esac
exit $failed
