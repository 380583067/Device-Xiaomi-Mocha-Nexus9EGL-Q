#!/bin/sh
# Install all crDroid 10 / LineageOS 17.1 compatibility patches for mocha.
# Usage: from the ANDROID BUILD ROOT (the directory that contains bionic/,
# frameworks/, system/, ...): sh device/xiaomi/mocha/patches/install.sh
#
# 分类目录说明 / Category layout (patch dir == target repo path):
#   bionic/libm                   - libm map symbol exposure
#   build/soong                   - soong UI PATH tool allowlist (host gcc)
#   frameworks/av                 - legacy color conversion fixes
#   frameworks/base               - WMS animations / DPM / IMms / GLSurfaceView
#   frameworks/native             - SurfaceFlinger optional HWC + libui fixes
#   hardware/interfaces           - hwc2on1adapter fence leak fix
#   kernel/xiaomi/mocha           - kernel host tool (unifdef) gcc13 fix
#   system/apex/apexer            - apexer use bundled mke2fs.conf
#   system/core                   - su file permission (adb root)
#   system/extras                 - su daemon mode
#   vendor/lineage                - kernel HOSTCC use system gcc

rootdirectory="$PWD"
patchroot="$rootdirectory/device/xiaomi/mocha/patches"

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

if [ ! -d "$rootdirectory/build/make" ] || [ ! -d "$rootdirectory/frameworks" ]; then
    echo "${RED}ERROR: run this script from the Android build root (e.g. /mnt/crd/crd10)${NC}"
    exit 1
fi

# Collect every patch file (stable order), target repo = directory below $patchroot
patches=$(cd "$patchroot" && find . -name "*.patch" | sed 's|^\./||' | sort)

rc=0
applied=0
skipped=0
for p in $patches ; do
    repo=$(dirname "$p")
    abs="$patchroot/$p"
    if (cd "$rootdirectory/$repo" && git apply --check "$abs" 2>/dev/null); then
        printf "%b\n" "${GREEN}Applying${NC} $p"
        (cd "$rootdirectory/$repo" && git apply "$abs") || rc=1
        applied=$((applied+1))
    elif (cd "$rootdirectory/$repo" && git apply --reverse --check "$abs" 2>/dev/null); then
        printf "%b\n" "${GREEN}Already applied${NC} $p"
        skipped=$((skipped+1))
    else
        printf "%b\n" "${RED}FAILED (does not apply)${NC} $p"
        rc=1
    fi
done

echo ""
printf "%b\n" "Done. ${GREEN}applied=$applied${NC} already-applied=$skipped"
[ $rc -eq 0 ] || printf "%b\n" "${RED}Some patches failed - see messages above${NC}"
cd "$rootdirectory"
exit $rc
