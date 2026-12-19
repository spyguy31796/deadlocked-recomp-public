#!/bin/bash
# hgprof.sh BIN TAG: real-path hangar pan (s5100, stats 5110-6600) under perf record -k mono -F 4999 (user only), throwaway card
B=$1; T=$2
cd ~/deadlocked-test
pgrep -f 'SteamLaunch|steam_app_[0-9]' >/dev/null && { echo GAME-RUNNING; exit 3; }
pgrep -x 'ps2run(\.p[0-9a-z]+)?' >/dev/null && { echo BUSY; exit 3; }
export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-0 PS2_WINDOWED=1 PS2_FRAME_LOG=1
rm -f logs/throwaway.ps2
BIN=$B timeout -s KILL 120 ./deadlocked-ab.sh --load-state states/s5100.state --axis 5:rx:0x00:400 --axis 420:rx:0xFF:400 --axis 840:rx:0x00:300 --axis 1150:ry:0x00:120 --frames 1500 >/dev/null 2>&1 &
for i in $(seq 100); do P=$(pgrep -x "${B:0:15}") && break; sleep 0.1; done
perf record -k mono -F 4999 -e cycles:u -p $P -o logs/perf-$T.data >/dev/null 2>&1 & wait
rm -f logs/throwaway.ps2
F=$(ls -t logs/frames-* | head -1); echo "$T $F $(python3 fstats.py $F,5110,6600 | cut -d' ' -f2-)"
