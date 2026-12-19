#!/bin/bash
# Box test of the 0080 quit combo (patch 0080): window mode on SDL dummy video/audio, scripted virtual pad (PS2_TEST_VPAD), throwaway card, recorder to ./rec/ only.
# wt.sh BIN TAG "VPAD SPEC" FRAMES [extra args/env as VAR=val ...] : window-mode (SDL dummy video/audio) run with a scripted virtual pad
B=$1; T=$2; V=$3; F=$4; shift 4
G=/workspace/recomp-team/deadlocked/bx/src/games/deadlocked; cd /workspace/recomp-team/deadlocked/work/t0080; mkdir -p rec
export LD_LIBRARY_PATH=/workspace/recomp-team/deadlocked/tools/env/lib
rm -f card-$T.ps2 rec/$T.rec rec/$T.card
S=$(date +%s.%N)
env SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy PS2_GPU_LOW_POWER=1 PS2_INTERP=1 PS2_INPUT_REC=$PWD/rec/$T.rec PS2_TEST_VPAD="$V" "$@" timeout -s KILL 300 $B $G/core.elf --disc $G/disc.iso --memcard card-$T.ps2 --window --frames $F $PRESSES > $T.log 2>&1
RC=$?
E=$(date +%s.%N)
echo "$T rc=$RC wall=$(python3 -c "print(round($E - $S,2))") $(grep -E 'halted:|stopped after|\[quit\]|\[mc\] final|\[input\] recording closed|\[vpad\]' $T.log | tr '\n' '|')"
