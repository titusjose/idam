# Builds the app and the test program. In Git Bash, from the project's folder:  bash tools/build.sh
. tools/env.sh
blood build win --release --opt s -o "$(cygpath -m "$OUT")/idam.exe" && blood build cli --release --opt s -o "$(cygpath -m "$DEV")/scan.exe"
