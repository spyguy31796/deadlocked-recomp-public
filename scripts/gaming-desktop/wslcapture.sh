#!/usr/bin/env bash
# usage: wslcapture.sh RAM.bin MISS...   capture overlay images holding the misses, seed entries, translate
set -euo pipefail
cd ~/deadlocked/src/ps2-web-recomp
g=games/deadlocked
cp "$1" $g/explore_ram.bin; shift
printf '%s\n' "$@" > $g/misses.txt
python3 -I scripts/windows.py capture $g/core.elf $g/explore_ram.bin --extra $g/windows.txt $g/overlays $g/misses.txt
ls $g/overlays | wc -l
python3 -I scripts/seed_windows.py $g/overlays $g/entries.txt
python3 -I - $g/entries.txt $g/misses.txt <<'PY'
import sys
entries, misses = sys.argv[1], sys.argv[2]
def token(t):
    name, _, at = t.rpartition(':')
    return (name + ':' if name else '') + '%x' % int(at, 16)
known = {token(t) for t in open(entries).read().split()}
new = sorted({token(t) for t in open(misses).read().split()} - known)
open(entries, 'a').write(''.join(t + '\n' for t in new))
print('added', len(new))
PY
wc -l $g/entries.txt
