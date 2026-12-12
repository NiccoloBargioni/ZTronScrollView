import statistics as st,sys
d={}
for l in open(sys.argv[1]):
    if not l.startswith("d100"): continue
    r=l.split(); kv={x.split("=")[0]:int(x.split("=")[1]) for x in r if "=" in x and x.split("=")[0].endswith("_us")}
    w={"d100-cost78-T":"T","d100-cost78":"cut","d100-cost78-U":"U"}[r[0]]
    d.setdefault((r[4],r[5]),{}).setdefault(w,[]).append(kv)
for k,v in sorted(d.items()):
    print(k,{w:len(x) for w,x in v.items()})
    for n in ["med_us","p95_us","first_us","trkfirst_us","trkmed_us"]:
        print("  %-12s"%n," ".join("%s %s med %.0f |"%(w,sorted(x[n] for x in v[w]),st.median(x[n] for x in v[w])) for w in ["T","cut","U"] if w in v))
