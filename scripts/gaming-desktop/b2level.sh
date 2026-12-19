# b2level.sh FRAMES -> b2run with the menu path to a new game, then START every 200 frames (skip movies); saves a state at 3600
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
F=${1:-9000}; S=~/deadlocked/private/states; mkdir -p $S
A="--press 1900:start --press 2200:cross --press 2500:cross --press 2800:cross --press 3100:right --press 3250:cross --press 3500:cross --save-state 3600:$S/newgame.state"
for ((f = 3700; f < F; f += 200)); do A="$A --press $f:${B2KEY:-start}"; done
PS2ARGS="$A $PS2EXTRA" bash $DL_WIN/scripts/b2run.sh $F "${@:2}" | tail -4