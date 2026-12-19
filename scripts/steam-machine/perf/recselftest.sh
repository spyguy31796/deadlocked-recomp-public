#!/bin/bash
# recselftest.sh BIN: input recorder (0077) self-test. Real path (window, throwaway empty card) with the pause-script presses
# for 4750 frames records logs/input-*.rec; then headless: scripted with PS2_INPUT_REC (reference list) and a replay of the
# real-path recording without presses (state at 4740). Prints cycles, state shas and whether the (poll, port, state) and
# frame sequences match. Recordings stay on the Steam Machine (never commit them).
B=${1:-ps2run}; D=~/deadlocked-test; cd $D
pgrep -f 'SteamLaunch|steam_app_[0-9]' >/dev/null && { echo GAME-RUNNING; exit 3; }
pgrep -x 'ps2run(\.p[0-9a-z]+)?' >/dev/null && { echo BUSY; exit 3; }
A="--press 1900:start --press 2200:cross --press 2500:cross --press 2800:cross --press 3100:right --press 3250:cross --press 3500:cross"; for ((f = 3700; f < 4750; f += 200)); do A="$A --press $f:start"; done
export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-0 PS2_WINDOWED=1
ls logs/input-*.rec 2>/dev/null > /tmp/rt53.before
rm -f logs/tw-rt.ps2
MC=logs/tw-rt.ps2 BIN=$B timeout -s KILL 300 ./deadlocked-ab.sh $A --frames 4750 >/dev/null 2>&1
rm -f logs/tw-rt.ps2
R=$(ls logs/input-*.rec | grep -vxF -f /tmp/rt53.before | tail -1); echo "real-path recording: $R $(stat -c %s $R) bytes"
L=$(ls -t logs/play-*.log | head -1); echo "real path: $(grep -oE 'stopped after [0-9]+ frames, [0-9]+ cycles' $L) $(grep '\[input\]' $L)"
rm -f logs/tw-h1.ps2 logs/rt-h1.state
env PS2_GPU_LOW_POWER=1 PS2_INPUT_REC=logs/selftest-ref.rec LD_LIBRARY_PATH=lib timeout -s KILL 900 ./$B core.elf --disc disc.iso --memcard logs/tw-h1.ps2 --frames 4750 --save-state 4740:logs/rt-h1.state $A > logs/rt-h1.log 2>&1
rm -f logs/tw-h1.ps2
echo "headless scripted: $(grep -oE 'stopped after [0-9]+ frames, [0-9]+ cycles' logs/rt-h1.log) state $(sha256sum logs/rt-h1.state | cut -c1-16)"
rm -f logs/tw-h2.ps2 logs/rt-h2.state
env PS2_GPU_LOW_POWER=1 PS2_INPUT_PLAY=$R LD_LIBRARY_PATH=lib timeout -s KILL 900 ./$B core.elf --disc disc.iso --memcard logs/tw-h2.ps2 --frames 4750 --save-state 4740:logs/rt-h2.state > logs/rt-h2.log 2>&1
rm -f logs/tw-h2.ps2
echo "headless replay: $(grep -oE 'stopped after [0-9]+ frames, [0-9]+ cycles' logs/rt-h2.log) state $(sha256sum logs/rt-h2.state | cut -c1-16) $(grep '\[input\]' logs/rt-h2.log | cut -c1-160)"
python3 - "$R" logs/selftest-ref.rec <<'P'
import sys,struct
def ld(p):
    d=open(p,'rb').read(); i=d.index(b'\n',8)+1; b=d[i:]
    return [struct.unpack('<IIBBH4s16s',b[k:k+32]) for k in range(0,len(b)-31,32)]
a,b=ld(sys.argv[1]),ld(sys.argv[2])
ka=[(e[0],e[2],e[3],e[4],e[5],e[6]) for e in a]; kb=[(e[0],e[2],e[3],e[4],e[5],e[6]) for e in b]
print('entries real',len(a),'headless',len(b),'identical (poll,port,state):',ka==kb)
fa=[e[1] for e in a]; fb=[e[1] for e in b]
print('frames identical:',fa==fb, 'first diffs', [(x,y) for x,y in zip(a,b) if x!=y][:3])
P
