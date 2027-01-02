#!/bin/bash
# Tests the built app in made-up disks, and keeps pictures and figures in $OUT/pictures.  bash mac/test.sh
# Made-up files only. Two small files with odd names end up in the Trash.
cd "$(dirname "$0")/.."
OUT="${OUT:-$PWD/build/mac}"; PICS="$OUT/pictures"; T="$(mktemp -d "$HOME/idam-test.XXXXXX")"; D="$T/disk"; bad=0
mkdir -p "$PICS"
wrong() { echo "WRONG  $*"; bad=$((bad + 1)); }
bash mac/make.sh "$D"
# the Finder writes a .DS_Store where it opens a window
sums() { (cd "$D" && find . -type f -not -name .DS_Store -not -path './Users/tester/Documents/closed/*' -exec shasum -a 256 {} + | sort -k 2); }
# an independent count: each file once, whatever its names
read -r FILES BYTES < <(find "$D" -type f -exec stat -f '%i %b' {} + 2>/dev/null | sort -u | awk '{n++; b += $2 * 512} END {print n, b}')
HOME_BYTES=$(find "$D/Users/tester" -type f -exec stat -f '%i %b' {} + 2>/dev/null | sort -u | awk '{b += $2 * 512} END {print b}')
sums > "$T/before" 2>/dev/null
# a second disk, in a file: with what may be listed for the Trash, and what may not
hdiutil create -quiet -size 80m -fs APFS -volname "Idam test" "$T/other.dmg" && hdiutil attach -quiet "$T/other.dmg" || wrong "no second disk"
trap 'hdiutil detach -quiet -force "/Volumes/Idam test" 2>/dev/null' EXIT
(cd "/Volumes/Idam test" && touch .practice && mkdir Films 2027-01-01.backup Photos.photoslibrary .hidden && for f in 4000:"Films/Long film.mov" 2500:loose.zip 1500:2027-01-01.backup/old 1200:Photos.photoslibrary/p 1100:.hidden/h; do dd if=/dev/urandom of="${f#*:}" bs=1024 count="${f%%:*}" 2>/dev/null; done)
"$OUT/drive" --practice "$D" --out "$PICS" > "$T/log" 2>&1 || wrong "the window"
cat "$T/log"
grep -q "^found $FILES files $BYTES bytes 1 closed" "$T/log" && echo "ok     find counts the same: $FILES files, $BYTES bytes" || wrong "find counts $FILES files, $BYTES bytes, 1 closed folder"
grep -q "^folder tester $HOME_BYTES bytes" "$T/log" && echo "ok     find counts the same in the folder tester: $HOME_BYTES bytes" || wrong "find counts $HOME_BYTES bytes in the folder tester"
sed "s|^.*/disk/||" "$PICS/list.txt" > "$T/list"; rm -f "$PICS/list.txt"
for no in photoslibrary .key/ .git Library .cache .ssh .Trash Applications private closed/ .practice 'film link'; do grep -qF -- "$no" "$T/list" && wrong "offered for the Trash: $no"; done
head -4 "$T/list"
# of all files, just those four may be gone: two in the Trash, two that the test took away itself
sums > "$T/after" 2>/dev/null
[ "$(diff "$T/before" "$T/after" | grep -c '^[<>]')" = 4 ] && echo "ok     all other files are as they were" || { wrong "other files changed"; diff "$T/before" "$T/after"; }
head -2 "$T/list" | while read -r f; do n="$(basename "$f")"; was="$(grep -F "  ./$f" "$T/before" | cut -d' ' -f1)"
    if ! ls "$HOME/.Trash" > /dev/null 2>&1; then echo "note   macOS does not let this shell look into the Trash"; elif [ "$(shasum -a 256 < "$HOME/.Trash/$n" | cut -d' ' -f1)" = "$was" ]; then echo "ok     in the Trash, unharmed: $n"; else echo "WRONG  not in the Trash: $n"; touch "$T/lost"; fi; done
[ -e "$T/lost" ] && bad=$((bad + 1))

bash mac/make.sh "$T/many" 40000
"$OUT/drive" --practice "$T/many" --out "$PICS" --time || wrong "timing"

# the app itself, as people start it: nothing is pressed, so it reads nothing
"$OUT/Idam.app/Contents/MacOS/idam" & P=$!
sleep 4
if kill -0 $P 2>/dev/null; then
    echo "figure app opened: resident $(($(ps -o rss= -p $P) / 1024)) MB, processor time $(ps -o time= -p $P | tr -d ' ')"
    footprint $P 2>/dev/null | grep -i -m1 'footprint:' || true
    screencapture -x "$PICS/screen-app.png" || true
    kill $P
else wrong "the app does not stay open"; fi
"$OUT/Idam.app/Contents/MacOS/idam" --practice "$HOME" && wrong "a folder without .practice was taken"
chmod 700 "$D/Users/tester/Documents/closed"
rm -rf "$T"
echo "$bad wrong in all"
[ "$bad" = 0 ]
