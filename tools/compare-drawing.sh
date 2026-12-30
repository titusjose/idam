# Builds the app a second and third time with Direct2D (graphics card, and in software), in a copy, from the
# version the comparison was made with: its drawing is simpler than the app's is now. The exes go to the dev folder.
. tools/env.sh
for kind in 0 1; do
  W=${TMPDIR:-/tmp}/d2d-$kind; mkdir -p $W; git archive v0.1.0 workspace.blood core walk cli win | tar x -C $W
  { cat spikes/d2d/draw.blood; echo "const KIND: u32 = $kind"; } > $W/win/draw.blood
  sed -i 's/"CreateCompatibleBitmap", "CreateDIBSection"/"D2D1CreateFactory", "DWriteCreateFactory", "@indirect"/; s/"BitBlt", "PatBlt", "GdiFlush", "SetBkMode", "SetTextColor", "DrawTextW", //; s/, "IntersectClipRect", "SelectClipRgn"//; s/"shell32"\]/"shell32", "d2d1", "dwrite"]/' $W/win/package.blood
  sed -i 's/provide { User, Bell, Draw } {/provide { std.Unsafe } { provide { User, Bell, Draw } {/; s/provide { User, Proc, Bell, Draw,/provide { std.Unsafe } { provide { User, Proc, Bell, Draw,/' $W/win/main.blood
  node -e "const fs=require('fs'),f='$(cygpath -m $W)/win/main.blood';let s=fs.readFileSync(f,'utf8');s=s.replace(/\n        0\n    \}\n\}/,'\n        0\n    } }\n}').replace(/\n    \}\n\}\s*$/,'\n    } }\n}\n');fs.writeFileSync(f,s)"
  (cd $W && export BLOOD_DB="$(cygpath -w ${TMPDIR:-/tmp})\\d2d-db-$kind" && blood check --all-errors 2>&1 | head -${LINES_SHOWN:-30} && blood build win -o "$(cygpath -m "$DEV")/idam-d2d-$kind.exe" 2>&1 | tail -3)
done
