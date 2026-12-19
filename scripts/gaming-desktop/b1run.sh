# b1run.sh [FRAMES] -> openrac-rac4-ntsc, hidden window, screenshots every 150 frames (private), log ~/deadlocked/logs/b1run.log
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
O=~/deadlocked/src/OpenRAC; D=~/deadlocked/private/openrac-data; S=~/deadlocked/private/b1-shots/r1
F=${1:-1800}; rm -rf $S; mkdir -p $S; cd $O
export DISPLAY=${DISPLAY:-:0} WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-0} XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/mnt/wslg/runtime-dir}
OPENRAC_HIDDEN=1 SDL_AUDIODRIVER=dummy OPENRAC_SHOT=150:$S/f OPENRAC_PRESS=${OPENRAC_PRESS:-300:8:10,600:8:10,900:8:10,1200:8:10,1400:40:5,1600:10:5} \
  timeout 900 port/build/release/openrac-rac4-ntsc --data $D --window --no-card --skip-movies $B1FLAGS --frames $F > ~/deadlocked/logs/b1run.log 2>&1
echo "exit $?"; ls $S | tr '\n' ' '; echo; grep -iE 'error|missing|display startup|fps|stopped|frame' ~/deadlocked/logs/b1run.log | head -30; tail -15 ~/deadlocked/logs/b1run.log