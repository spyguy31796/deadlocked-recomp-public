set -e
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
cd ~/deadlocked/src
[ -d OpenRAC ] || git clone -q https://github.com/OpenRAC/OpenRAC.git
cd OpenRAC && git log -1 --format='OpenRAC %H %ci'
git submodule update --init --depth 1 games/rac4/decomp
python3 tools/sources.py apply rac4/decomp
cd ~/deadlocked/src
[ -d ps2-web-recomp ] || git clone -q https://github.com/snuri00/ps2-web-recomp.git
mkdir -p ~/deadlocked/private/disc && cd ~/deadlocked/private/disc
7z e -y ../disc.iso SCUS_974.65 SYSTEM.CNF > /dev/null
sha1sum SCUS_974.65   # expect aa91b1c3b9b1a244320c47580b77342ef9856e95 (rac4-decomp README)
