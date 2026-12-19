# b2state.sh FRAMES [env..] -> from the new-game state, START every 200 frames; shots to shots/b2-s<tag>
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
F=${1:-3000}; shift; A="--load-state $HOME/deadlocked/private/states/${B2STATE:-newgame}.state"
for ((f = 100; f < F; f += 200)); do A="$A --press $f:${B2KEY:-start}"; done
PS2ARGS="$A $PS2EXTRA" bash $DL_WIN/scripts/b2run.sh $F "$@" | tail -3
grep -E '^\[thread\] 1 |did not end|^\[vif1\]' ~/deadlocked/logs/b2run.log | head -5 | cut -c1-160
bash $DL_WIN/scripts/shots.sh ${B2TAG:-b2-s} >/dev/null; python3 $DL_WIN/scripts/contact.py $DL_WIN/shots/${B2TAG:-b2-s} 6