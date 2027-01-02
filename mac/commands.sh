#!/bin/bash
# Do the tools on this Mac know the commands that advice.blood names? Only asks for help; clears nothing.  bash mac/commands.sh
bad=0
knows() { # words to look for, then the command that prints the help
    local words="$1"; shift
    command -v "$1" > /dev/null 2>&1 || { echo "note   not on this Mac: $1"; return; }
    if "$@" 2>&1 | grep -q -e "$words"; then echo "ok     $* knows $words"; else echo "WRONG  $* does not know $words"; bad=1; fi
}
knows unavailable xcrun simctl help delete
knows 'repository cache' swift package purge-cache --help
knows '--prune' brew cleanup --help
knows 'npm cache clean' npm cache --help
knows 'modcache' go help clean
knows '--all' pod cache clean --help
knows 'purge' pip3 cache --help
knows '--tarballs' conda clean --help
knows '--stop' gradle --help
knows 'prune' docker system --help
exit $bad
