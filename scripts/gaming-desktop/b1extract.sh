# b1run.sh: extract rac4 data (once, private) and run openrac-rac4-ntsc hidden-window with screenshots
set -o pipefail
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
O=~/deadlocked/src/OpenRAC; D=~/deadlocked/private/openrac-data; S=~/deadlocked/private/b1-shots
cd $O
if [ ! -e $D/.extracted ]; then
  mkdir -p $D && python3 tools/extractor.py -g rac4 -e --proj-path $D ~/deadlocked/private/disc.iso > ~/deadlocked/logs/b1extract.log 2>&1 || { tail -30 ~/deadlocked/logs/b1extract.log; exit 1; }
  touch $D/.extracted
fi
tail -5 ~/deadlocked/logs/b1extract.log; find $D -maxdepth 3 | head -20
DATA=$(dirname $(find $D -name SYSTEM.CNF -print -quit 2>/dev/null) 2>/dev/null); echo "data guess: $DATA"