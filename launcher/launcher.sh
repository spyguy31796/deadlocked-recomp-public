#!/usr/bin/env bash
# Deadlocked Recomp settings launcher. deadlocked.sh starts this when Steam launches it (DEADLOCKED_DIRECT=1 skips it).
# Uses pygame-ce (bundles SDL2): the Lifeline launcher venv if present, else a per-user venv under the game folder.
# First run without pygame needs network (pip downloads pygame-ce); falls back to `pip install --user`.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
GAME="${DEADLOCKED_DIR:-$(dirname "$HERE")}"
VENV="$GAME/launcher-venv"; LOG="$GAME/launcher.log"
has_pg() { "$1" -c 'import pygame' >/dev/null 2>&1; }
PY=""
for cand in "$VENV/bin/python" "$HOME/lifeline-recomp/launcher-venv/bin/python" python3; do
  if { [ "$cand" = python3 ] && command -v python3 >/dev/null; } || [ -x "$cand" ]; then
    if has_pg "$cand"; then PY="$cand"; break; fi
  fi
done
if [ -z "$PY" ]; then
  echo "first run: installing pygame (needs network) ..." >&2
  if { python3 -m venv "$VENV" && "$VENV/bin/python" -m pip install -q --only-binary=:all: pygame-ce; } >>"$LOG" 2>&1 && has_pg "$VENV/bin/python"; then PY="$VENV/bin/python"
  elif python3 -m pip install -q --user --only-binary=:all: pygame-ce >>"$LOG" 2>&1 && has_pg python3; then PY=python3
  fi
fi
if [ -z "$PY" ]; then
  # Never block play because the menu can't start: run the game directly with the saved settings.
  echo "Deadlocked launcher: could not start pygame (details: $LOG); starting the game directly" >&2
  DEADLOCKED_DIRECT=1 exec "$GAME/deadlocked.sh" "$@"
fi
exec "$PY" "$HERE/deadlocked_launcher.py" "$@"
