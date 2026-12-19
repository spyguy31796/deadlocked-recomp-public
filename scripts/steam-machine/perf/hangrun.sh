#!/bin/bash
# hangrun.sh BIN TRIES: hangar state-load under gdb; on a hang, two all-thread backtraces 4 s apart
B=$1; N=${2:-4}
cd ~/deadlocked-test
export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-0 PS2_WINDOWED=1 PS2_FRAME_LOG=1 GDBX=$PWD/hang.gdb
A="--load-state states/s5100.state --axis 5:rx:0x00:400 --axis 420:rx:0xFF:400 --axis 840:rx:0x00:300 --axis 1150:ry:0x00:120 --frames 1500"
for t in $(seq $N); do
  pgrep -x 'ps2run(\.p[0-9a-z]+)?' >/dev/null && { echo BUSY; exit 3; }
  rm -f logs/throwaway.ps2
  O=logs/gdb-$B-$t.txt
  BIN=$B timeout -s KILL 150 ./dgdb.sh $A > $O 2>&1 & J=$!
  sleep 50
  P=$(pgrep -x "${B:0:15}")
  if [ -n "$P" ]; then echo "try $t: still running at 50 s (pid $P) -> hang"; kill -INT $P; sleep 6; kill -INT $P; wait $J; echo "rc=$?"; echo $O; break
  else wait $J; echo "try $t: finished: $(grep -o 'stopped after[^:]*' $(ls -t logs/play-* | head -1))"; fi
done
rm -f logs/throwaway.ps2
