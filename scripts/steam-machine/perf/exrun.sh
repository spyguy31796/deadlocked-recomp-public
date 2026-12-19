#!/bin/bash
# exrun.sh BIN TAG combat|pause: headless timing + state at a fixed frame (combat: 4000-7000, state 6500; pause: 4400-4700, state 4740)
B=$1; T=$2; S=$3; D=~/deadlocked-test; cd $D
pgrep -f 'SteamLaunch|steam_app_[0-9]' >/dev/null && { echo GAME-RUNNING; exit 3; }
pgrep -x 'ps2run(\.p[0-9a-z]+)?' >/dev/null && { echo BUSY; exit 3; }
if [ "$S" = combat ]; then A="$(cat play-script.txt)"; F=7000; W=4000,3000; SS=6500
else A="--press 1900:start --press 2200:cross --press 2500:cross --press 2800:cross --press 3100:right --press 3250:cross --press 3500:cross"; for ((f = 3700; f < 4750; f += 200)); do A="$A --press $f:start"; done; F=4750; W=4400,300; SS=4740; fi
rm -f run-$T.ps2 logs/ex-$T.state
env PS2_TIME=$W PS2_GPU_LOW_POWER=1 LD_LIBRARY_PATH=$D/lib "${@:4}" timeout -s KILL 900 ./$B core.elf --disc disc.iso --memcard run-$T.ps2 --frames $F --save-state $SS:logs/ex-$T.state $A > logs/run-$T.log 2>&1
rm -f run-$T.ps2
echo "$T $(grep -oE 'frames [0-9-]+: [0-9.]+ ms per frame' logs/run-$T.log) $(grep -oE 'stopped after [0-9]+ frames, [0-9]+ cycles' logs/run-$T.log) state $(sha256sum logs/ex-$T.state | cut -c1-16)"
