#!/bin/bash
# wslsync.sh: bring the WSL tree to the repo patch set in ~/deadlocked/patches-sync (0006 is Windows-only and left out).
# The patches go onto a clean d8a0a45 copy, and only files whose content changed are rsynced into the tree, so unchanged
# headers keep their mtimes (no full rebuild). Then build vurecomp, compile the VU0 programs from the private recording
# (VU0REC, default the Windows capture) into the PS2_GENERATED folder at build time, and relink ps2run.
# Generated VU0 code contains game micro-code: it stays in the private build folder and never goes into git.
set -e -o pipefail
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
P=~/deadlocked/src/ps2-web-recomp; S=~/deadlocked/patches-sync; T=~/deadlocked/tmp-sync
REC=${VU0REC:-$DL_WIN/win/vu0rec}
rm -rf $T; mkdir -p $T
git -C $P archive d8a0a45 | tar -x -C $T
cd $T
for p in $S/*.patch; do git apply "$p" || { echo "FAILED $p"; exit 1; }; done
echo "applied $(ls $S/*.patch | wc -l) patches"
rsync -rc --itemize-changes --exclude=.git $T/ $P/ | grep -v '^\.' | head -40 || true
rm -rf $T
cd $P
GEN=$(sed -n 's/^PS2_GENERATED[^=]*=//p' build/native-deadlocked/CMakeCache.txt)
echo "PS2_GENERATED=$GEN"
ninja -C build/native-deadlocked vurecomp > ~/deadlocked/logs/wslsync-vurecomp.log 2>&1 || { tail -20 ~/deadlocked/logs/wslsync-vurecomp.log; exit 1; }
VR=$(find build/native-deadlocked -name vurecomp -type f -perm -u+x | head -1)
OUT=~/deadlocked/private/gen-vu0; rm -rf $OUT; mkdir -p $OUT
$VR --vu0 $REC $OUT | tail -2
rm -f $GEN/vu0_*.cpp; cp $OUT/vu0_*.cpp $GEN/
# a new generated file needs a cmake re-glob
# (0040: the Steam Machine build is configured once with -DPS2_VU0_FLAGS=-march=x86-64-v3; the cache keeps it.
#  0040 always adds -ffp-contract=off for those files. Exactness: PS2_VU0_CHECK=1 run on the SM, 0 differ.)
cmake build/native-deadlocked > ~/deadlocked/logs/wslsync-cmake.log 2>&1
ninja -C build/native-deadlocked ps2run > ~/deadlocked/logs/b2ninja.log 2>&1 || { grep -m5 error ~/deadlocked/logs/b2ninja.log; tail -5 ~/deadlocked/logs/b2ninja.log; exit 1; }
echo "ninja ok"; sha1sum build/native-deadlocked/ps2run
