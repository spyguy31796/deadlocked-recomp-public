#!/bin/bash
# deadlocked.sh: play Ratchet: Deadlocked (ps2-web-recomp build) in a window, on the desktop or from Steam Game Mode.
# Steam Game Mode: Steam > Add a Non-Steam Game > browse to this file; Properties > Launch options may add, for example,
#   PS2_PAD=modern %command%
# Everything lives next to this script (default ~/deadlocked-test): ps2run, lib/, core.elf, your own disc.iso, memcard, logs.
# Env: PS2_PAD=modern (trigger layout, see docs/PLAY.md) | PS2_VSYNC=0 (no vsync) | PS2_WINDOWED=1 (no fullscreen) | PS2_WIDESCREEN=0 (4:3; default 16:9) | PS2_FPS_LOG=1
D=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
cd "$D" || exit 1
mkdir -p logs saves
for f in ps2run core.elf disc.iso; do [ -e "$f" ] || { echo "missing $D/$f" >&2; exit 1; }; done
# One copy at a time; never touch any other process.
if pgrep -x ps2run >/dev/null; then echo "ps2run is already running, not starting a second one" >&2; exit 3; fi
MODE=--fullscreen; [ "${PS2_WINDOWED:-0}" = 1 ] && MODE=--window
# 16:9 is the default (3D widened; in levels the HUD keeps 4:3 proportions, front-end/menus shown 4:3 with side bars).
# PS2_WIDESCREEN=0: 4:3 exactly as before (no --widescreen).
WS=--widescreen; [ "${PS2_WIDESCREEN:-1}" = 0 ] && WS=
# gamescope (Game Mode) gives an X11/Wayland surface; SDL picks it up. Prefer Wayland when it is there.
[ -n "$WAYLAND_DISPLAY" ] && export SDL_VIDEODRIVER=${SDL_VIDEODRIVER:-wayland,x11}
# Code the static translation never saw (new scenes, menus) runs in the EE interpreter instead of quitting the game
# ("missing code" halts ended both 2026-12-06 playtests). Each such entry point is appended to logs/misses.txt so the
# next build can translate it. PS2_INTERP=0 restores the halt.
export PS2_INTERP=${PS2_INTERP:-1}
STAMP=$(date +%Y%m%d-%H%M%S)
# PS2_FRAME_LOG=1: per-frame timings to logs/frames-STAMP.txt (see docs/PLAY.md).
[ "${PS2_FRAME_LOG:-}" = 1 ] && export PS2_FRAME_LOG="$D/logs/frames-$STAMP.txt"
LD_LIBRARY_PATH="$D/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" exec ./ps2run core.elf --disc disc.iso \
  --memcard saves/memcard0.ps2 --misses logs/misses.txt $MODE $WS "$@" 2> "logs/play-$STAMP.log"
