#!/bin/bash
# Builds Idam.app, and drive, its test. On a Mac only, from anywhere:  bash mac/build.sh
# Needs blood, Xcode's command line tools and node (for the icon). Output goes to $OUT, else build/mac.
set -e
cd "$(dirname "$0")/.."
OUT="${OUT:-$PWD/build/mac}"
APP="$OUT/Idam.app/Contents"
mkdir -p "$OUT" "$APP/MacOS" "$APP/Resources"
blood build mac --release --opt s --emit staticlib --emit-header "$OUT/idam.h" -o "$OUT/libidam.a"
say() { sed -n "s/^pub const $1: str = \"\(.*\)\"/\1/p" core/about.blood; }
FLAGS="-Os -fobjc-arc -Wall -Wextra -Wno-unused-parameter -mmacosx-version-min=15.0 -I$OUT -framework Cocoa -Wl,-dead_strip"
clang $FLAGS mac/shell.m "$OUT/libidam.a" -o "$APP/MacOS/idam"
clang $FLAGS mac/drive.m "$OUT/libidam.a" -o "$OUT/drive"
strip -Sx "$APP/MacOS/idam"
sed "s/VERSION/$(say VERSION)/; s/COPYRIGHT/$(say COPYRIGHT)/" mac/Info.plist > "$APP/Info.plist"
plutil -lint "$APP/Info.plist"
node mac/icns.js "$APP/Resources/app.icns"
# the license goes with every copy: macOS shows this file under About
{ printf '{\\rtf1\\ansi\\f0\\fs20 '; sed 's/$/\\par/' LICENSE; printf '}'; } > "$APP/Resources/Credits.rtf"
# no Apple account: a signature without a name, which Apple chips want before they run anything
codesign --force --sign - "$OUT/Idam.app"
codesign --verify --strict "$OUT/Idam.app"
echo "figure app: program $(stat -f %z "$APP/MacOS/idam") bytes, all files $(find "$OUT/Idam.app" -type f -exec stat -f %z {} + | awk '{n += $1} END {print n}') bytes"
