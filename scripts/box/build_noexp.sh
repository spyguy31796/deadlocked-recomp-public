#!/bin/bash
export PATH=/workspace/recomp-team/deadlocked/tools/env/bin:$PATH
export CXX=/workspace/recomp-team/deadlocked/tools/env/bin/clang++ CC=/workspace/recomp-team/deadlocked/tools/env/bin/clang
cd /workspace/recomp-team/deadlocked/bx/src
time bash scripts/port.sh deadlocked games/deadlocked/disc.iso --native-only --no-explore
echo "build exit $?"
