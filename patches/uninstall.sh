#!/bin/sh
# Uninstall all mocha crDroid 10 patches (reverse-apply only patch content,
# never touches any other local modifications).
# Usage: from the ANDROID BUILD ROOT: sh device/xiaomi/mocha/patches/uninstall.sh

rootdirectory="$PWD"
patchroot="$rootdirectory/device/xiaomi/mocha/patches"

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

if [ ! -d "$rootdirectory/build/make" ] || [ ! -d "$rootdirectory/frameworks" ]; then
    echo "${RED}ERROR: run this script from the Android build root (e.g. /mnt/crd/crd10)${NC}"
    exit 1
fi

# Reverse in reverse order of application
patches=$(cd "$patchroot" && find . -name "*.patch" | sed 's|^\./||' | sort -r)

rc=0
removed=0
skipped=0
for p in $patches ; do
    repo=$(dirname "$p")
    abs="$patchroot/$p"
    if (cd "$rootdirectory/$repo" && git apply --reverse --check "$abs" 2>/dev/null); then
        printf "%b\n" "${GREEN}Reverting${NC} $p"
        (cd "$rootdirectory/$repo" && git apply --reverse "$abs") || rc=1
        removed=$((removed+1))
    elif (cd "$rootdirectory/$repo" && git apply --check "$abs" 2>/dev/null); then
        printf "%b\n" "${GREEN}Not applied${NC} $p"
        skipped=$((skipped+1))
    else
        printf "%b\n" "${RED}FAILED (cannot reverse cleanly)${NC} $p"
        rc=1
    fi
done

echo ""
printf "%b\n" "Done. ${GREEN}reverted=$removed${NC} not-applied=$skipped"
[ $rc -eq 0 ] || printf "%b\n" "${RED}Some patches failed to revert - see messages above${NC}"
cd "$rootdirectory"
exit $rc
