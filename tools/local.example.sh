# Copy to tools/local.sh and keep what you need. Paths here are examples.
export PATH="/c/Blood/bin:/c/LLVM/bin:$PATH"
export BLOOD_CC='C:\LLVM\bin\clang.exe'
# where Blood keeps its database, caches and packages
# export BLOOD_DB='C:\blood\db' BLOOD_CACHE_DIR='C:\blood\cache' BLOOD_PKG_CACHE='C:\blood\pkgs'
# temporary files; the tests make their made-up drives here
# export TEMP='C:\temp' TMP='C:\temp' TMPDIR=/c/temp
# where the app and the test programs are built (build\app and build\dev when not set)
# export OUT='C:\out\idam' DEV='C:\out\idam-dev'
# fewer compilers at once, for less memory
# export BLOOD_JOBS=2
