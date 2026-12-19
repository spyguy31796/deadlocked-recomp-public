set -ex
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
R=~/deadlocked/src/OpenRAC
cd $R
ln -sf ~/deadlocked/private/disc.iso baserom/SCUS_974.65.iso
mkdir -p games/rac4/decomp/baserom
cp ~/deadlocked/private/disc/SCUS_974.65 games/rac4/decomp/baserom/SCUS_974.65
(cd games/rac4/decomp && bash tools/setup_asm.sh)
python3 tools/build_port.py rac4-ntsc --disc baserom/SCUS_974.65.iso
