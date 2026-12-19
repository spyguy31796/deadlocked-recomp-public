#!/bin/bash
# build-pgo.sh gen|use [PROFDATA] : profile-guided ps2run builds (0081).
#   gen : bld-pgogen, -fprofile-generate=<dir on the Steam Machine>; the instrumented ps2run writes
#         a .profraw at exit (window.cpp calls the weak __llvm_profile_write_file before _Exit).
#   use : bld-pgo, -fprofile-use=PROFDATA (llvm-profdata merge -o pgo.profdata *.profraw).
# Same options as the normal native build otherwise. PGO changes code layout/inlining only, not FP
# semantics, so it is exact by construction; do NOT add -march globally (allows FMA contraction).
# The profile is generated from game code and stays local (never committed).
set -e
R=/workspace/recomp-team/deadlocked; E=$R/tools/env/bin; S=$R/bx/src
MODE=$1; P=${2:-$R/bx/pgo/pgo1.profdata}; RAW=${PGO_RAW_DIR:-/home/deck/deadlocked-test/rp/pgo}
if [ "$MODE" = gen ]; then D=$S/bld-pgogen; F="-fprofile-generate=$RAW"
elif [ "$MODE" = use ]; then D=$S/bld-pgo; F="-fprofile-use=$P -Wno-profile-instr-unprofiled -Wno-profile-instr-out-of-date -Wno-backend-plugin"
else echo "usage: $0 gen|use [profdata]"; exit 1; fi
cmake -S $S -B $D -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=$E/clang -DCMAKE_CXX_COMPILER=$E/clang++ \
  -DCMAKE_LINKER=$E/ld.lld -DCMAKE_C_FLAGS="$F" -DCMAKE_CXX_FLAGS="$F" -DPS2_BUILD_TESTS=OFF \
  -DPS2_GENERATED=$S/generated/deadlocked -DPS2_WGPU_DIR=$S/third_party/wgpu-native -DPS2_VU0_FLAGS=-march=znver4
ninja -C $D ps2run
sha1sum $D/ps2run
# Training (Steam Machine, real path, PS2_INPUT_REC=0, throwaway cards): arena challenge from a state near
# Recorded arena session (1900 frames), old arena (combat script 7000 frames), hangar pan (s5100). Then on the box:
#   $E/llvm-profdata merge -o $P <copied *.profraw>
