#!/bin/bash
# Makes a made-up disk of some 60 MB in a new folder.  bash mac/make.sh FOLDER [MANY]
# MANY: that many small files in folders of 20 instead, to time a scan.
set -e
[ -n "$1" ] && [ ! -e "$1" ] || { echo "Name a folder that does not exist yet."; exit 2; }
mkdir -p "$1"; cd "$1"; touch .practice
if [ -n "$2" ]; then
    node -e 'const fs = require("fs"); for (let i = 0; i < +process.argv[1]; i++) { const d = `Applications/d${i / 400 | 0}/e${i / 20 | 0}`; if (i % 20 === 0) fs.mkdirSync(d, { recursive: true }); fs.writeFileSync(`${d}/f${i}`, "x"); }' "$2"
    exit
fi
f() { mkdir -p "$(dirname "$2")"; dd if=/dev/urandom of="$2" bs=1024 count="$1" 2>/dev/null; }          # KB, file
H=Users/tester
f 9000 "$H/Movies/Holiday in Munnar.mov"; f 7000 "$H/Documents/Backup of old phone.zip"; f 6000 "$H/Downloads/installer.dmg"
f 5000 "$H/Documents/Kitchen plans.pdf"; f 4000 "$H/Desktop/Recording.m4a"; f 3000 "$H/Documents/പുഴ Füße 日本.mov"; f 2500 "$H/Documents/back\\slash: and 'quote'.bin"
f 2000 "$H/Music/Interview.wav"; f 1500 "$H/Documents/Work/Report/figures.xlsx"; f 1200 "$H/Downloads/Fonts.zip"; f 900 "Users/Shared/Scans.tiff"
# none of these may be offered for the Trash
f 8000 "$H/Pictures/Photos Library.photoslibrary/originals/A/1.heic"; f 3500 "$H/Documents/Talk.key/Data/film.mov"; f 2200 "$H/Documents/Work/.git/objects/pack/p.pack"
f 2600 "$H/Library/Caches/com.example.browser/data"; f 1800 "$H/Library/Mail/V10/box.mbox/1.emlx"; f 700 "$H/Library/Mobile Documents/note.bin"; f 800 "$H/.cache/tool/blob"; f 600 "$H/.ssh/known"; f 500 "$H/.Trash/thrown away.txt"
f 1500 "$H/Library/Developer/Xcode/DerivedData/App/build.o"; f 1300 "$H/.npm/_cacache/package"; f 1700 "$H/Library/Application Support/MobileSync/Backup/1/Manifest.db"
f 5200 "Applications/Example.app/Contents/MacOS/example"; f 1000 "private/var/log/system.log"
# one file with two names, links that lead out, into the disk and in a circle, a folder that is closed
ln "$H/Music/Interview.wav" "$H/Documents/same as the interview.wav"
ln -s /Users "$H/Documents/everybody"; ln -s "$PWD" "$H/Documents/around"; ln -s "$PWD/$H/Movies/Holiday in Munnar.mov" "$H/Desktop/film link"
mkdir -p "$H/Documents/closed"; f 400 "$H/Documents/closed/secret"; chmod 000 "$H/Documents/closed"
