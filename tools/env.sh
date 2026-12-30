# Source this in Git Bash, from the project's folder, before building or testing:  . tools/env.sh
# Settings of one computer (where Blood and Clang are, where output goes) belong in tools/local.sh, which
# git ignores; tools/local.example.sh shows them. Without it, blood and clang are taken from PATH.
if [ -f tools/local.sh ]; then . tools/local.sh; fi
# OUT holds the app and nothing else; DEV what is only for building and testing it
export OUT="${OUT:-$(cygpath -w "$PWD/build/app")}" DEV="${DEV:-$(cygpath -w "$PWD/build/dev")}"
if [ -z "$BLOOD_CC" ] && command -v clang > /dev/null; then export BLOOD_CC="$(cygpath -w "$(command -v clang)")"; fi
mkdir -p "$(cygpath -u "$OUT")" "$(cygpath -u "$DEV")"
command -v blood > /dev/null || echo "blood is not on PATH: install it, or set PATH in tools/local.sh"
