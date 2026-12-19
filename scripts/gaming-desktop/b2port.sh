set -ex -o pipefail
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
P=~/deadlocked/src/ps2-web-recomp
G=$P/games/deadlocked
mkdir -p $G
python3 $DL_WIN/scripts/dl_core_elf.py ~/deadlocked/src/OpenRAC/games/rac4/decomp/baserom/SCUS_974.65.elf $G/core.elf $G/windows.txt
cd $P
bash scripts/port.sh deadlocked ~/deadlocked/private/disc.iso --native-only --frames 3600 --rounds 8
