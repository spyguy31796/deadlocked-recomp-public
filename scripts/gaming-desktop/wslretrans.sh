#!/usr/bin/env bash
# translate with the current entries/overlays and rebuild the Linux ps2run (log ~/deadlocked/logs/retrans.log)
set -e -o pipefail
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
cd ~/deadlocked/src/ps2-web-recomp
g=games/deadlocked
GEN=$(sed -n 's/^PS2_GENERATED[^=]*=//p' build/native-deadlocked/CMakeCache.txt)
echo "GEN=$GEN"
ls $GEN | wc -l
build/tools/eerecomp $g/core.elf --entries $g/entries.txt --overlays $g/overlays --out "$GEN" | tail -1
ls $GEN | wc -l
cmake build/native-deadlocked > ~/deadlocked/logs/retrans-cmake.log 2>&1
start=$(date +%s)
ninja -C build/native-deadlocked ps2run > ~/deadlocked/logs/retrans-ninja.log 2>&1 || { grep -m5 error ~/deadlocked/logs/retrans-ninja.log; tail -5 ~/deadlocked/logs/retrans-ninja.log; exit 1; }
echo "ninja ok in $(( $(date +%s) - start )) s"; sha1sum build/native-deadlocked/ps2run
