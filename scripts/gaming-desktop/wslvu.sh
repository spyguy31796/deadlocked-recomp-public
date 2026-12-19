# wslvu.sh: WSL tree, re-apply only the vu_micro.cpp parts of 0004/0005 and relink ps2run (no full rebuild).
source "$(dirname "${BASH_SOURCE[0]}")/envrc.sh"
cd ~/deadlocked/src/ps2-web-recomp
git checkout -q -- runtime/src/vu_micro.cpp
for p in 0004-vu0-runs-alongside-ee 0005-vu1-program-profile; do git apply --include=runtime/src/vu_micro.cpp $DL_WIN/scripts/patches/$p.patch || { echo "FAILED $p"; exit 1; }; done
echo "$(cat $DL_WIN/scripts/patches/*.patch | sha1sum | cut -c1-40) $(git diff | sha1sum | cut -c1-40)" > ~/deadlocked/logs/applied.stamp
ninja -C build/native-deadlocked ps2run > ~/deadlocked/logs/b2ninja.log 2>&1; echo "ninja $?"; grep -E 'error' ~/deadlocked/logs/b2ninja.log | head
