source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
G=~/deadlocked/src/ps2-web-recomp/games/deadlocked/${2:-run-shots}; OUT=$DL_WIN/shots/${1:-b2-r2}
mkdir -p $OUT; ls $G | wc -l; python3 $DL_WIN/scripts/ppm2png.py $G $OUT 2>&1 | tail -2; ls $OUT | tr '\n' ' '