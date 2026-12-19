#!/bin/bash
# hg.sh BIN TAG [hangar|arena] [SHOTFRAME]: real path on a throwaway card; hangar = s5100 pan (stats 5110-6600),
# arena = play-script 7000 (stats 4000-7000). With SHOTFRAME, a spectacle shot of the game window at that frame.
B=$1; T=$2; K=${3:-hangar}; S=${4:-}
cd ~/deadlocked-test
pgrep -f 'SteamLaunch|steam_app_[0-9]' >/dev/null && { echo GAME-RUNNING; exit 3; }
pgrep -x 'ps2run(\.p[0-9a-z]+)?' >/dev/null && { echo BUSY; exit 3; }
export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-0 PS2_WINDOWED=1 PS2_FRAME_LOG=1
rm -f logs/throwaway.ps2
if [ $K = hangar ]; then
  A="--load-state states/s5100.state --axis 5:rx:0x00:400 --axis 420:rx:0xFF:400 --axis 840:rx:0x00:300 --axis 1150:ry:0x00:120 --frames 1500"; R=5110,6600; TO=120
else A="$(cat play-script.txt) --frames 7000"; R=4000,7000; TO=400; fi
BEFORE=$(ls -t logs/frames-* | head -1)
BIN=$B timeout -s KILL $TO ./deadlocked-ab.sh $A >/dev/null 2>&1 & J=$!
if [ -n "$S" ]; then
  for i in $(seq 1500); do F=$(ls -t logs/frames-* | head -1); [ "$F" != "$BEFORE" ] && [ "$(tail -1 $F | cut -d' ' -f1)" -ge $S ] 2>/dev/null && break; sleep 0.1; done
  mkdir -p shots/rp-$T; spectacle -b -n -a -o shots/rp-$T/$K-$S.png >/dev/null 2>&1; echo "shot frame $(tail -1 $F | cut -d' ' -f1)"
fi
wait $J; RC=$?
rm -f logs/throwaway.ps2
F=$(ls -t logs/frames-* | head -1); L=$(ls -t logs/play-* | head -1)
echo "$T $K rc=$RC last=$(tail -1 $F | cut -d' ' -f1) $(python3 fstats.py $F,$R | cut -d' ' -f2-) $(grep -o 'stopped after.*cycles\|window closed' $L)"
