# usage: b2run.sh FRAMES [extra env assignments...]  -> headless ps2run of Deadlocked, log in ~/deadlocked/logs/b2run.log
set -o pipefail
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
P=~/deadlocked/src/ps2-web-recomp; G=$P/games/deadlocked
cd $P
# Re-apply only when the patch set changed: a checkout + re-apply touches generated.hpp and costs a ~4 min rebuild.
PSUM=$(cat $DL_WIN/scripts/patches/*.patch | sha1sum | cut -c1-40)
STAMP=~/deadlocked/logs/applied.stamp
if [ "$(cat $STAMP 2>/dev/null)" != "$PSUM $(git diff | sha1sum | cut -c1-40)" ]; then
  git diff --quiet || { git diff > ~/deadlocked/logs/prev-applied.diff; git checkout -q -- runtime host recomp scripts; }
  for p in $DL_WIN/scripts/patches/*.patch; do
    git apply "$p" && echo "applied $(basename $p)" || { echo "FAILED $p"; exit 1; }
  done
  echo "$PSUM $(git diff | sha1sum | cut -c1-40)" > $STAMP
fi
ninja -C build/native-deadlocked ps2run > ~/deadlocked/logs/b2ninja.log 2>&1 || { tail -30 ~/deadlocked/logs/b2ninja.log; exit 1; }
F=${1:-900}; shift
rm -rf $G/run-shots; mkdir -p $G/run-shots
env "$@" PS2_GPU_LOW_POWER=1 timeout 900 build/native-deadlocked/ps2run games/deadlocked/core.elf --disc games/deadlocked/disc.iso \
  --memcard $G/run.ps2 --frames $F --frames-dir $G/run-shots --frame-every 150 $PS2ARGS > ~/deadlocked/logs/b2run.log 2>&1
echo "exit $?"
grep -v -E '^\[iop\] thread|^\[ee\]   r' ~/deadlocked/logs/b2run.log | tail -60