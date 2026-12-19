#!/bin/bash
# deadlocked.sh: play Ratchet: Deadlocked (ps2-web-recomp build) in a window, on the desktop or from Steam Game Mode.
# Steam Game Mode: Steam > Add a Non-Steam Game > browse to this file; Properties > Launch options may add, for example,
#   PS2_PAD=modern %command%
# Everything lives next to this script (default ~/deadlocked-test): ps2run, lib/, core.elf, your own disc.iso, memcard, logs.
# Env: PS2_PAD=modern (trigger layout, see docs/PLAY.md) | PS2_VSYNC=0 (no vsync) | PS2_WINDOWED=1 (no fullscreen) | PS2_WIDESCREEN=0 (4:3; default 16:9) | PS2_FPS_LOG=1
#
# Settings launcher: when Steam starts this script (SteamAppId / SteamGameId / SteamOverlayGameId set) and launcher/ is
# installed, the settings menu opens first; PLAY there starts the game with DEADLOCKED_DIRECT=1. Started any other way
# (terminal, test scripts) the game starts directly, as before. DEADLOCKED_LAUNCHER=1 forces the menu, =0 never shows it.
# Settings: config.ini next to this script (launcher/deadlocked_launcher.py writes it). Precedence: a variable already in
# the environment (e.g. Steam launch options) > config.ini > defaults. DEADLOCKED_PRINT_ENV=1 prints the env and the
# ps2run command that would run, then exits (headless check).
D=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
cd "$D" || exit 1
if [ "${DEADLOCKED_DIRECT:-0}" != 1 ] && [ "${DEADLOCKED_PRINT_ENV:-}" != 1 ] && [ -x "$D/launcher/launcher.sh" ]; then
  from_steam=0
  [ -n "${SteamAppId:-}${SteamGameId:-}${SteamOverlayGameId:-}" ] && from_steam=1
  # Also look up the parent chain for Steam's reaper ("reaper SteamLaunch AppId=..."), in case the env vars are missing.
  pp=$PPID; for _ in 1 2 3 4 5 6; do
    [ "$from_steam" = 1 ] && break; [ -n "$pp" ] && [ "$pp" -gt 1 ] 2>/dev/null || break
    tr '\0' ' ' < "/proc/$pp/cmdline" 2>/dev/null | grep -q 'reaper SteamLaunch' && from_steam=1
    pp=$(awk '/^PPid:/{print $2}' "/proc/$pp/status" 2>/dev/null)
  done
  if [ "${DEADLOCKED_LAUNCHER:-}" = 1 ] || { [ "${DEADLOCKED_LAUNCHER:-}" != 0 ] && [ "$from_steam" = 1 ]; }; then
    exec "$D/launcher/launcher.sh" "$@"
  fi
fi
mkdir -p logs saves
for f in ps2run core.elf disc.iso; do [ -e "$f" ] || { echo "missing $D/$f" >&2; exit 1; }; done
# One copy at a time; never touch any other process.
if pgrep -x ps2run >/dev/null; then echo "ps2run is already running, not starting a second one" >&2; exit 3; fi

# --- config.ini (env wins: every value is applied with := ) ---
CFG="${DEADLOCKED_CONFIG:-$D/config.ini}"
cfg() { [ -f "$CFG" ] || return 0; awk -F= -v s="[$1]" -v k="$2" '/^\[/{in_=($0==s)} in_ { kk=$1; gsub(/[ \t]/,"",kk); if (kk==k) { v=$2; sub(/[ \t]+[#;].*$/,"",v); gsub(/^[ \t]+|[ \t\r]+$/,"",v); print v; exit } }' "$CFG"; }
v=$(cfg video widescreen);       [ -n "$v" ] && : "${PS2_WIDESCREEN:=$v}"        # 0 = 4:3, 1 = 16:9 (default)
v=$(cfg video hud_fix);          [ "$v" = 0 ] && : "${PS2_WS_HUD:=0}"            # 0 = pass-1 stretched HUD in 16:9
v=$(cfg video resolution_scale); case "$v" in 2|3) : "${PS2_SCALE:=$v}";; esac   # 1 = native (default), 2, 3
v=$(cfg video display);          [ "$v" = windowed ] && : "${PS2_WINDOWED:=1}"   # fullscreen (default) | windowed
v=$(cfg video vsync);            [ "$v" = fifo ] && : "${PS2_VSYNC:=fifo}"; [ "$v" = off ] && : "${PS2_VSYNC:=0}"
v=$(cfg controls pad);           [ "$v" = modern ] && : "${PS2_PAD:=modern}"     # ds2 (default) | modern
v=$(cfg controls quit_combo);    [ "$v" = 0 ] && : "${PS2_QUIT_COMBO:=0}"
v=$(cfg debug fps_log);          [ "$v" = 1 ] && : "${PS2_FPS_LOG:=1}"
for e in PS2_SCALE PS2_WS_HUD PS2_VSYNC PS2_PAD PS2_QUIT_COMBO PS2_FPS_LOG; do [ -n "${!e+x}" ] && export "$e"; done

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
if [ "${DEADLOCKED_PRINT_ENV:-}" = 1 ]; then
  for e in PS2_WIDESCREEN PS2_WS_HUD PS2_SCALE PS2_WINDOWED PS2_VSYNC PS2_PAD PS2_QUIT_COMBO PS2_FPS_LOG; do [ -n "${!e+x}" ] && printf '%s=%s\n' "$e" "${!e}"; done
  printf 'cmd:'; printf ' %q' ./ps2run core.elf --disc disc.iso --memcard saves/memcard0.ps2 --misses logs/misses.txt $MODE $WS "$@"; printf '\n'
  exit 0
fi
LD_LIBRARY_PATH="$D/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" exec ./ps2run core.elf --disc disc.iso \
  --memcard saves/memcard0.ps2 --misses logs/misses.txt $MODE $WS "$@" 2> "logs/play-$STAMP.log"
