#!/bin/bash
# hgshot.sh BIN TAG FROM N: real-path hangar pan, burst of N window shots every 0.2 s once the (buffered) frame log passes FROM;
# each shot's CLOCK_MONOTONIC ns is saved, mapped to the emulated frame afterwards from the frame log's mono columns.
B=$1; T=$2; S=$3; N=${4:-10}
cd ~/deadlocked-test
pgrep -x 'ps2run(\.p[0-9a-z]+)?' >/dev/null && { echo BUSY; exit 3; }
export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-0 PS2_WINDOWED=1 PS2_FRAME_LOG=1
rm -f logs/throwaway.ps2
A="--load-state states/s5100.state --axis 5:rx:0x00:400 --axis 420:rx:0xFF:400 --axis 840:rx:0x00:300 --axis 1150:ry:0x00:120 --frames 1500"
BEFORE=$(ls -t logs/frames-* | head -1)
BIN=$B timeout -s KILL 120 ./deadlocked-ab.sh $A >/dev/null 2>&1 & J=$!
mkdir -p shots/ms-$T; : > shots/ms-$T/times.txt
for i in $(seq 1500); do F=$(ls -t logs/frames-* | head -1); [ "$F" != "$BEFORE" ] && [ "$(tail -1 $F | cut -d' ' -f1)" -ge $S ] 2>/dev/null && break; sleep 0.05; done
for k in $(seq $N); do t=$(python3 -c 'import time;print(time.clock_gettime_ns(time.CLOCK_MONOTONIC))'); spectacle -b -n -a -o shots/ms-$T/s$k.png >/dev/null 2>&1; echo "s$k $t" >> shots/ms-$T/times.txt; sleep 0.1; done
wait $J; RC=$?
rm -f logs/throwaway.ps2
F=$(ls -t logs/frames-* | head -1)
python3 - $F shots/ms-$T/times.txt <<'P'
import sys
fr=[(int(x[8]),int(x[0])) for x in (l.split() for l in open(sys.argv[1]) if l[0]!='#') if len(x)>8]
fr.sort()
for l in open(sys.argv[2]):
    n,t=l.split(); t=int(t)
    f=[f for e,f in fr if e<=t]
    print(n, 'frame', (f[-1]+1) if f else '?')
P
echo "rc=$RC $F"
