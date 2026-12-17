#!/bin/sh
# Check whether all mocha crDroid 10 patches can be applied cleanly.
# Usage: from the ANDROID BUILD ROOT: sh device/xiaomi/mocha/patches/check.sh
# (dry-run only, nothing is modified)

rootdirectory="$PWD"
patchroot="$rootdirectory/device/xiaomi/mocha/patches"

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

if [ ! -d "$rootdirectory/build/make" ] || [ ! -d "$rootdirectory/frameworks" ]; then
    echo "${RED}ERROR: run this script from the Android build root (e.g. /mnt/crd/crd10)${NC}"
    exit 1
fi

patches=$(cd "$patchroot" && find . -name "*.patch" | sed 's|^\./||' | sort)

rc=0
ok=0
fail=0
for p in $patches ; do
    repo=$(dirname "$p")
    abs="$patchroot/$p"
    if (cd "$rootdirectory/$repo" && git apply --check "$abs" 2>/dev/null); then
        printf "%b\n" "${GREEN}OK${NC}       $p"
        ok=$((ok+1))
    elif (cd "$rootdirectory/$repo" && git apply --reverse --check "$abs" 2>/dev/null); then
        printf "%b\n" "${GREEN}APPLIED${NC} $p"
        ok=$((ok+1))
    else
        printf "%b\n" "${RED}BROKEN${NC} $p"
        fail=$((fail+1))
        rc=1
    fi
done

echo ""
printf "%b\n" "Summary: ${GREEN}ok/applied=$ok${NC} ${RED}broken=$fail${NC}"
cd "$rootdirectory"
exit $rc
