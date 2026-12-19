# b2cold.sh FRAMES FROM [env...] -> cold boot, menu path to a new game, START every 200 frames (no state saved);
# PS2_VU1_PROF (patch 0005) and PS2_TIME over FROM..FROM+300. Log ~/deadlocked/logs/b2run.log, shots private.
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
F=${1:-4750}; FROM=${2:-4400}; shift 2
A="--press 1900:start --press 2200:cross --press 2500:cross --press 2800:cross --press 3100:right --press 3250:cross --press 3500:cross"
for ((f = 3700; f < F; f += 200)); do A="$A --press $f:${B2KEY:-start}"; done
PS2ARGS="$A $PS2EXTRA" bash $DL_WIN/scripts/b2run.sh $F PS2_VU1_PROF=$FROM,300 PS2_TIME=$FROM,300 "$@" | tail -2
grep -E '^\[(time|vu1-prof|gpu)\]|did not end' ~/deadlocked/logs/b2run.log | head -30 | cut -c1-230
[ -n "$B2TAG" ] && { bash $DL_WIN/scripts/shots.sh $B2TAG >/dev/null; python3 $DL_WIN/scripts/contact.py $DL_WIN/shots/$B2TAG 6; }
cp ~/deadlocked/logs/b2run.log ~/deadlocked/logs/b2run-${B2TAG:-cold}.log
