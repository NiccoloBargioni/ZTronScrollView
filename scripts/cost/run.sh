#!/bin/bash
# Item 107 cost kit entry point: the A/B frame-timing run of a candidate (D) against the tip (T). See README.md.
#
#   scripts/cost/run.sh [-D sha] [-T sha] [-l lanes] [-b batches] [-r reps] [-c configs] [-s speeds] [-o dir] [--settle s] [--tag t] [--keep]
#
# Everything the run makes (worktrees, DerivedData, apps, devices) is deleted at the end unless --keep; <dir>/out keeps the
# logs, the per-lane tables and runs.tsv. Never run two of these at once on one machine (the UI lane lock serialises them, but
# the load gate would void both).
KIT="$(cd "$(dirname "$0")" && pwd)"
REPO="$(git -C "$KIT" rev-parse --show-toplevel)" || exit 1
export REPO
D=HEAD; T=ef9bf89; LANES=27p; BATCHES=1; REPS=18; CFGS=long,short,nh; SPEEDS="n f"; SCRATCH=""; SETTLE=240; KEEP=0; TAG=""; BUILD=1
usage() { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; cat <<'U'
  -D sha       candidate (default HEAD); the harness (harness/D.patch) must apply to its demo
  -T sha       reference (default ef9bf89, the tip); the harness (harness/T.patch) must apply
  -l lanes     comma list of 27p (27.0 preferred), 27f (27.0 forced = iOS 15-16 path), 175 (17.5; preferred path);
               "27f:2,175:1" = two batches of 27f then one of 175 (default 27p, -b batches each)
  -b n         batches per lane (default 1); each batch = a new device boot
  -r n         reps per batch including the discarded warm-up rep 0 (default 18: 17 pairs per cell and batch)
  -c list      long,short,nh (default all three; configs/cfg-i7.txt)
  -s "n f"     speeds (default "n f": 300 and 1000 pt/s drags)
  -o dir       scratch dir (default ${TMPDIR:-/tmp}/ztron-cost-<pid>)
  --settle s   seconds between install and the first rep (default 240: rep 1 starts >= 5 min after the boot)
  --tag t      prefix of the lane names in out/ and runs.tsv (default none)
  --keep       keep worktrees, DerivedData, apps and devices
  --no-build   reuse <dir>/apps and <dir>/wt-* of an earlier --keep run
  Overrides: COST_RUNTIME / COST_DEVTYPE (e.g. iOS-27-0 / iPhone-18-Pro) replace the lane presets.
U
}
while [ $# -gt 0 ]; do case "$1" in
  -D) D="$2"; shift 2;; -T) T="$2"; shift 2;; -l) LANES="$2"; shift 2;; -b) BATCHES="$2"; shift 2;; -r) REPS="$2"; shift 2;;
  -c) CFGS="$2"; shift 2;; -s) SPEEDS="$2"; shift 2;; -o) SCRATCH="$2"; shift 2;; --settle) SETTLE="$2"; shift 2;;
  --tag) TAG="$2"; shift 2;; --keep) KEEP=1; shift;; --no-build) BUILD=0; shift;; -h|--help) usage; exit 0;;
  *) echo "unknown option $1" >&2; usage >&2; exit 2;; esac; done
[ "$REPS" -ge 2 ] 2>/dev/null || { echo "-r must be >= 2 (rep 0 is discarded)" >&2; exit 2; }
SCRATCH="${SCRATCH:-${TMPDIR:-/tmp}/ztron-cost-$$}"; SCRATCH="${SCRATCH%/}"
mkdir -p "$SCRATCH/out" || exit 1
SCRATCH="$(cd "$SCRATCH" && pwd)"; OUT="$SCRATCH/out"; export COST_LOG="$OUT/progress.log"
source "$KIT/lib.sh"
for tool in git xcrun xcodebuild python3 codesign; do command -v $tool >/dev/null || { echo "missing tool: $tool" >&2; exit 2; }; done

Dsha=$(git -C "$REPO" rev-parse --verify "$D^{commit}") || { echo "D: no such commit: $D" >&2; exit 2; }
Tsha=$(git -C "$REPO" rev-parse --verify "$T^{commit}") || { echo "T: no such commit: $T (fetch it first)" >&2; exit 2; }
WD="$SCRATCH/wt-D"; WT="$SCRATCH/wt-T"; DDD="$SCRATCH/dd-D"; DDT="$SCRATCH/dd-T"; APPS="$SCRATCH/apps"
CHILD=""
cleanup() {
  [ -n "$CHILD" ] && kill -0 "$CHILD" 2>/dev/null && killtree "$CHILD"
  if [ "$KEEP" = 0 ]; then
    for w in "$WD" "$WT"; do [ -d "$w" ] && git -C "$REPO" worktree remove --force "$w" >/dev/null 2>&1; done
    rm -rf "$DDD" "$DDT" "$APPS"
  fi
  git -C "$REPO" worktree prune
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# Configs: the chosen subset of configs/cfg-i7.txt (labels D-long, T-long, ...).
CFGFILE="$SCRATCH/cfg.txt"; : > "$CFGFILE"; PAIRS=""
for c in ${CFGS//,/ }; do
  grep -q "^D-$c|" "$KIT/configs/cfg-i7.txt" || { echo "unknown config '$c' (long, short, nh)" >&2; exit 2; }
  grep "^[DT]-$c|" "$KIT/configs/cfg-i7.txt" >> "$CFGFILE"; PAIRS="$PAIRS T-$c:D-$c"
done

# 1. Worktrees + harness (git apply --check first).
if [ "$BUILD" = 1 ]; then
  for side in D T; do
    sha=$Dsha; w=$WD; [ $side = T ] && { sha=$Tsha; w=$WT; }
    rm -rf "$w"; git -C "$REPO" worktree add --detach "$w" "$sha" >/dev/null 2>&1 || { echo "git worktree add failed for $side ($sha)" >&2; exit 1; }
    if ! git -C "$w" apply --check "$KIT/harness/$side.patch" 2>"$OUT/apply-$side.err"; then
      echo "The harness does not apply to $side ($sha): refresh scripts/cost/harness/$side.patch (and the overlay files in harness/overlay/)" >&2
      echo "against that demo; see README.md, 'Refreshing the harness'. git said:" >&2; sed 's/^/  /' "$OUT/apply-$side.err" >&2; exit 1
    fi
    git -C "$w" apply "$KIT/harness/$side.patch" || exit 1
    cp -R "$KIT/harness/overlay/Demo/." "$w/Demo/"
  done
  prog "D=$Dsha T=$Tsha configs=$CFGS lanes=$LANES batches=$BATCHES reps=$REPS speeds='$SPEEDS' settle=$SETTLE"
  # 2. Builds (one at a time).
  "$KIT/build-app.sh" "$WT" T dev.ztron.cost.T "$DDT" "$APPS" || { echo "build of T failed: $APPS/build-T.log" >&2; exit 1; }
  "$KIT/build-app.sh" "$WD" D dev.ztron.cost.D "$DDD" "$APPS" || { echo "build of D failed: $APPS/build-D.log" >&2; exit 1; }
  rm -rf "$DDT"
fi

# 3. Lanes.
preset() { case "$1" in
  27p) echo "iOS-27-0 iPhone-18-Pro";; 27f) echo "iOS-27-0 iPhone-18-Pro --forced";; 175) echo "iOS-17-5 iPhone-15-Pro";;
  *) echo "unknown lane '$1' (27p, 27f, 175)" >&2; return 1;; esac; }
export COST_CFG="$CFGFILE" COST_WT="$WD" COST_DD="$DDD" COST_APPS="$APPS" SETTLE SPEEDS DEVPREFIX="ztron-c107-$$-"
first=1; DONELANES=""
for spec in ${LANES//,/ }; do
  lane="${spec%%:*}"; nb="$BATCHES"; case "$spec" in *:*) nb="${spec##*:}";; esac
  read -r rt dt fl <<<"$(preset "$lane")"; [ -n "$rt" ] || exit 2
  [ -n "${COST_RUNTIME:-}" ] && rt="$COST_RUNTIME"; [ -n "${COST_DEVTYPE:-}" ] && dt="$COST_DEVTYPE"
  for k in $(seq 1 "$nb"); do
    [ $first = 1 ] || pause 90   # stagger boots by >= 60 s
    first=0
    prog "lane $TAG$lane$k ($rt / $dt) start"
    FORCEDFLAG="$fl" "$KIT/lane.sh" "$TAG$lane$k" "$rt" "$dt" "$OUT/raw" "$REPS" &
    CHILD=$!; wait $CHILD; rc=$?; CHILD=""
    [ $rc = 0 ] || prog "lane $TAG$lane$k exited rc=$rc (its table uses what it logged)"
  done
  DONELANES="$DONELANES $lane:$nb"
done

# 4. Pool the batches of each lane, analyse, print.
: > "$OUT/runs.tsv"
for spec in $DONELANES; do
  lane="${spec%%:*}"; nb="${spec##*:}"; names=""
  for k in $(seq 1 "$nb"); do names="$names $TAG$lane$k"; done
  python3 "$KIT/pool.py" "$OUT/raw" "$TAG$lane" $names
  python3 "$KIT/analyze.py" --dump "$OUT/runs.tsv" "$OUT/raw/pool" "$TAG$lane" "${PAIRS# }" | tee "$OUT/table-$TAG$lane.txt"
  python3 "$KIT/mdtable.py" "$OUT/table-$TAG$lane.txt" > "$OUT/table-$TAG$lane.md"
  grep -h "^BATCH\|^RC\|^DEVICE" "$OUT"/raw/$TAG$lane*.status | sed "s/^/status $TAG$lane: /"
done
echo "tables, logs and runs.tsv: $OUT"
