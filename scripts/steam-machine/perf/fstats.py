import sys
def st(f,lo,hi):
    w=[float(l.split()[1]) for l in open(f) if l[0]!='#' and lo<=int(l.split()[0])<hi]
    w.sort(); n=len(w); q=lambda p:w[min(n-1,int(p*n))]
    return f"n={n} avg={sum(w)/n:.2f} p50={q(.5):.2f} p95={q(.95):.2f} p99={q(.99):.2f} worst={w[-1]:.2f} over16.7={100*sum(x>16.7 for x in w)/n:.1f}%"
for a in sys.argv[1:]:
    f,lo,hi=a.split(','); print(f, st(f,int(lo),int(hi)))
