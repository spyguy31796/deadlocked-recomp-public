# b2explore.sh FRAMES ROUNDS [press specs...] -> port.sh exploring rounds with our patches applied; log ~/deadlocked/logs/b2explore.log
set -o pipefail
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
P=~/deadlocked/src/ps2-web-recomp; cd $P
git diff --quiet || git checkout -q -- runtime host recomp scripts
for p in $DL_WIN/scripts/patches/*.patch; do git apply "$p" || { echo "FAILED $p"; exit 1; }; done
ninja -C build/tools eerecomp vurecomp > ~/deadlocked/logs/b2tools.log 2>&1 || { tail -20 ~/deadlocked/logs/b2tools.log; exit 1; }
F=$1; R=$2; shift 2; PR=()
if [ "$1" = level ]; then PR=(--press 1900:start --press 2200:cross --press 2500:cross --press 2800:cross --press 3100:right --press 3250:cross); for ((f = 3700; f < F; f += 300)); do PR+=(--press $f:cross); done; elif [ "$1" = movie ]; then PR=(--state ~/deadlocked/private/states/newgame.state); for ((f = 100; f < F; f += 200)); do PR+=(--press $f:start); done; elif [ "$1" = menu ]; then PR=(--press 1900:start); for ((f = 2100; f < F; f += 150)); do PR+=(--press $f:cross); done; else for s in "$@"; do PR+=(--press "$s"); done; fi
bash scripts/port.sh deadlocked ~/deadlocked/private/disc.iso --native-only --frames $F --rounds $R "${PR[@]}" > ~/deadlocked/logs/b2explore.log 2>&1
echo "exit $?"; tail -25 ~/deadlocked/logs/b2explore.log