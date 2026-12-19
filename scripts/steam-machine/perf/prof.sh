#!/bin/bash
# prof.sh BIN TAG: real-path arena (play-script, 7000 frames, throwaway card) under perf record -k mono -F 4999 (user only)
B=$1; T=$2
cd ~/deadlocked-test
pgrep -f 'SteamLaunch|steam_app_[0-9]' >/dev/null && { echo GAME-RUNNING; exit 3; }
pgrep -x 'ps2run(\.p[0-9a-z]+)?' >/dev/null && { echo BUSY; exit 3; }
export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-0 PS2_WINDOWED=1 PS2_FRAME_LOG=1
rm -f logs/throwaway.ps2
BIN=$B timeout -s KILL 400 ./deadlocked-ab.sh $(cat play-script.txt) --frames 7000 >/dev/null 2>&1 &
for i in $(seq 100); do P=$(pgrep -x "${B:0:15}") && break; sleep 0.1; done
perf record -k mono -F 4999 -e cycles:u -p $P -o logs/perf-$T.data >/dev/null 2>&1 & wait
rm -f logs/throwaway.ps2
F=$(ls -t logs/frames-* | head -1); echo "$T $F $(python3 fstats.py $F,4000,7000 | cut -d' ' -f2-)"
