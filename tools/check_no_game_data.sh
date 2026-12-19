#!/usr/bin/env bash
# Refuse game data in git. Run by hand or from hooks/pre-commit.
#   tools/check_no_game_data.sh            check the staged changes (pre-commit)
#   tools/check_no_game_data.sh --all      check every tracked file in HEAD + index
# Rules: no file > 1 MB that git sees as binary, no game-data extension, nothing under
# local-only trees, no disc executable names, no generated/decompiled game C, no vendored
# OpenRAC / rac4-decomp / ps2-web-recomp trees (they are cloned separately, pinned by commit).
# Modelled on galerians-recomp's tools/check_no_game_data.sh.
set -euo pipefail
MAX_BYTES=$((1024 * 1024))
EXT_RE='\.(iso|chd|cso|zso|img|bin|cue|elf|irx|wad|lzo|vag|vpk|pss|ps2|mc2|psu|max|state|p2s|sstate|dmp|exe|dll|so|a|o|obj|glb|gltf|dae|png|dds|tga|ktx2?|rec|card)$'
PATH_RE='^(private|extracted|assets|disc|bios|saves|generated|build|out|baserom|toolchain)/|(^|/)(SLUS|SLES|SLPS|SCUS|SCES|SCPS)[_-][0-9]{3}\.?[0-9]{2}|(^|/)SCPH[0-9]*\.BIN$|(^|/)(openrac|OpenRAC|rac4-decomp|ps2-web-recomp|PS2Recomp)/'
# Text that only shows up in machine-translated or decompiled game code.
CONTENT_RE='(ctx->r[0-9]+ = ADD32|INCLUDE_ASM\(|glabel func_00|// recompiled from SCUS)'
ALLOW_RE='^(\.gitignore|tools/check_no_game_data\.sh|hooks/pre-commit|docs/.*\.md)$'
mode="${1:-staged}"
cd "$(git rev-parse --show-toplevel)"
if [[ "$mode" == "--all" ]]; then mapfile -t files < <(git ls-files)
else mapfile -t files < <(git diff --cached --name-only --diff-filter=ACMR); fi
fail=0
for f in "${files[@]}"; do
  [[ -z "$f" ]] && continue
  lower="$(printf '%s' "$f" | tr '[:upper:]' '[:lower:]')"
  if [[ "$lower" =~ $EXT_RE ]]; then echo "REFUSED (game-data/binary extension): $f" >&2; fail=1; continue; fi
  if [[ "$f" =~ $PATH_RE ]]; then echo "REFUSED (local-only path, disc file name or vendored upstream tree): $f" >&2; fail=1; continue; fi
  if [[ "$mode" == "--all" ]]; then spec="HEAD:$f"; git cat-file -e "$spec" 2>/dev/null || spec=":$f"; else spec=":$f"; fi
  size=$(git cat-file -s "$spec" 2>/dev/null || echo 0)
  if (( size > MAX_BYTES )); then
    if git cat-file -p "$spec" | LC_ALL=C grep -qI .; then :; else echo "REFUSED (binary larger than 1 MB, $size bytes): $f" >&2; fail=1; continue; fi
  fi
  if ! [[ "$f" =~ $ALLOW_RE ]] && git cat-file -p "$spec" 2>/dev/null | LC_ALL=C grep -qE "$CONTENT_RE"; then
    echo "REFUSED (looks like translated/decompiled game code): $f" >&2; fail=1; continue
  fi
  if [[ "$f" != tools/check_no_game_data.sh ]] && git cat-file -p "$spec" 2>/dev/null | LC_ALL=C grep -qE '(gh[opsu]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|MESHY_API_KEY=|BEGIN [A-Z ]*PRIVATE KEY)'; then
    echo "REFUSED (looks like a secret): $f" >&2; fail=1; continue
  fi
done
if (( fail )); then
  echo "check_no_game_data: refused. Disc images, dumps, extracted/generated game data stay outside the repo." >&2
  exit 1
fi
echo "check_no_game_data: OK (${#files[@]} file(s) checked, mode=${mode})"
