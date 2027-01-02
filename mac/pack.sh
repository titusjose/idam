#!/bin/bash
# Packs the built app for people who try it, and checks the packed copy: signature, and that it opens.  bash mac/pack.sh
set -e
cd "$(dirname "$0")/.."
OUT="${OUT:-$PWD/build/mac}"; ZIP="$OUT/Idam-mac-trial.zip"; T="$(mktemp -d)"
mkdir "$T/Idam trial"
ditto "$OUT/Idam.app" "$T/Idam trial/Idam.app"
cp mac/try.txt "$T/Idam trial/Read me first.txt"
rm -f "$ZIP"
ditto -c -k --norsrc --keepParent "$T/Idam trial" "$ZIP"
mkdir "$T/new"
ditto -x -k "$ZIP" "$T/new"
APP="$T/new/Idam trial/Idam.app"
codesign --verify --strict "$APP"
"$APP/Contents/MacOS/idam" & P=$!
sleep 3
kill -0 $P
kill $P
rm -rf "$T"
echo "ok     the packed app is whole and opens"
echo "figure download $(stat -f %z "$ZIP") bytes"
