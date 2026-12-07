import csv, sys
path, lo, hi = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
cols = sys.argv[4].split(',')
with open(path) as f:
    for r in csv.DictReader(f):
        fr = int(r['frame'])
        if lo <= fr <= hi:
            print(fr, ' '.join(f"{c}={r.get(c,'')}" for c in cols))
