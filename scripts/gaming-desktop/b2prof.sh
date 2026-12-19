# b2prof.sh FRAMES FROM [START presses...] -> from the new-game state into the level, then VU1 program timing
# (patch 0005, PS2_VU1_PROF) and wall time per frame (PS2_TIME) over frames FROM..FROM+600. Outputs private.
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
F=${1:-1500}; FROM=${2:-4500}; shift 2; A="--load-state $HOME/deadlocked/private/states/newgame.state"
# --load-state makes --press frames count on from the snapshot (3600), so subtract it: absolute 3700 is --press 100.
# (Before this fix the STARTs landed at 7300+, the intro movie was never skipped, and the window profiled an FMV with no VU1 calls.)
for f in ${B2PRESS:-3700 3900 4100 4300}; do A="$A --press $((f - 3600)):start"; done
PS2ARGS="$A $PS2EXTRA" bash $DL_WIN/scripts/b2run.sh $F PS2_VU1_PROF=$FROM,600 PS2_TIME=$FROM,600 "$@" | tail -3
grep -E '^\[(time|vu1-prof)\]|did not end' ~/deadlocked/logs/b2run.log | tail -24 | cut -c1-200
bash $DL_WIN/scripts/shots.sh ${B2TAG:-b2-p1} >/dev/null; python3 $DL_WIN/scripts/contact.py $DL_WIN/shots/${B2TAG:-b2-p1} 4
