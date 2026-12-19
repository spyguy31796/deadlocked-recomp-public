#!/bin/bash
# smrun.sh TAG [FRAMES] [FROM] [env...] (extra env comes last, so PS2_VU1_PROF=99999,1 turns the profiler off) -- Steam Machine cold boot, same input script as b2cold.sh. Everything stays in ~/deadlocked-test.
T=${1:-sm1}; F=${2:-4750}; FROM=${3:-4400}; shift 3 2>/dev/null
D=~/deadlocked-test; cd $D
busy=$(pgrep -a -f 'SteamLaunch|reaper|proton|wine|ps2run|[Ll]ifeline' | grep -v -e oom_reaper -e smrun.sh)
[ -n "$busy" ] && { echo "BUSY, not launching:"; echo "$busy"; exit 3; }
A="--press 1900:start --press 2200:cross --press 2500:cross --press 2800:cross --press 3100:right --press 3250:cross --press 3500:cross"
for ((f = 3700; f < F; f += 200)); do A="$A --press $f:start"; done
mkdir -p logs shots/$T; rm -f shots/$T/* run-$T.ps2
env PS2_VU1_PROF=$FROM,300 PS2_TIME=$FROM,300 PS2_GPU_LOW_POWER=1 LD_LIBRARY_PATH=$D/lib "$@" timeout 900 ./ps2run core.elf --disc disc.iso \
  --memcard run-$T.ps2 --frames $F --frames-dir shots/$T --frame-every 150 $A > logs/run-$T.log 2>&1 &
echo "pid $!" > logs/run-$T.pid; wait $!; echo "exit $?"
grep -E '^\[(time|vu1-prof|gpu)\]|did not end' logs/run-$T.log | head -12 | cut -c1-230
