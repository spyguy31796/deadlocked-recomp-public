set -x -o pipefail
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
cd ~/deadlocked/src/OpenRAC
grep -i RETAIL port/build/release/CMakeCache.txt
cmake -S port -B port/build/release -U 'OPENRAC_RAC4_NTSC_RETAIL_IMAGE' -DOPENRAC_RAC4_NTSC_RETAIL_IMAGE= > /dev/null
grep -i RETAIL port/build/release/CMakeCache.txt
python3 tools/build_port.py rac4-ntsc 2>&1 | grep -v -E 'warning:|^\s+[0-9]+ \||^\s+\||\^' | tail -40
ls -la port/build/release/openrac-rac4-ntsc* 2>&1