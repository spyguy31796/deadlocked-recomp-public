#!/bin/bash
# symcmp.sh PERFDATA FRAMELOG FROM TO: per-symbol ms/frame on the busiest thread inside frames FROM..TO
P=$1; F=$2; A=$3; B=$4
S=$(awk -v a=$A '$1==a{printf "%.6f",$8/1e9}' $F); E=$(awk -v b=$B '$1==b{printf "%.6f",$9/1e9}' $F)
perf script -i $P --time $S,$E -F tid,ip,sym 2>/dev/null | awk -v nf=$((B-A+1)) '{t=$1; $1="";$2=""; s=substr($0,3); sub(/\(.*/,"",s); n[t]++; c[t" "s]++} END{m=0; for(t in n) if(n[t]>m){m=n[t];T=t}; printf "TOTAL %.3f\n", m/4999*1000/nf; for(k in c){split(k,x," "); if(x[1]==T) {s=substr(k,length(T)+2); printf "%.3f %s\n", c[k]/4999*1000/nf, s}}}' | sort -k1,1 -rn | head -${5:-25}
