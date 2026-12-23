#!/bin/bash
# Item 107 cost kit entry point: the A/B frame-timing run of a candidate (D) against the tip (T), or with -N against native (item 108). See README.md.
#
#   scripts/cost/run.sh [-D sha] [-T sha | -N | -S suites] [-l lanes] [-b batches] [-r reps] [-c configs] [-s speeds] [-o dir] [--settle s] [--tag t] [--keep]
#
# Everything the run makes (worktrees, DerivedData, apps, devices) is deleted at the end unless --keep; <dir>/out keeps the
# logs, the per-lane tables and runs.tsv. Never run two of these at once on one machine (the UI lane lock serialises them, but
# the load gate would void both).
KIT="$(cd "$(dirname "$0")" && pwd)"
REPO="$(git -C "$KIT" rev-parse --show-toplevel)" || exit 1
export REPO
D=HEAD; T=ef9bf89; LANES=27p; BATCHES=1; REPS=18; CFGS=long,short,nh; SPEEDS="n f"; SCRATCH=""; SETTLE=240; KEEP=0; TAG=""; BUILD=1; NATIVE=0
SUITES=""; BUILDONLY=0; MINP=10
usage() { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; cat <<'U'
  -D sha       candidate (default HEAD); the harness (harness/D.patch) must apply to its demo
  -T sha       reference (default ef9bf89, the tip); the harness (harness/T.patch) must apply
  -N           reference = native instead of T (item 108): NT = the D app's own native page (-ZTronShortHost nativeScroll,
               T16 baseline b), configs/cfg-nt.txt, pairs NT-<cfg>:D-<cfg>; no T worktree, build or install
  -S suites    Stage 0 of docs/design/COST-native-parity.md: comma list of the suites of configs/cells-s0.txt (phases, floor,
               size, smoke). A suite is a list of cells `label|program|args` (a program = the gesture script of one launch)
               and its pairs ref:candidate, read per phase of each gesture by phases.py (out/phases-<lane>.txt, the raw rows
               in out/rows-<lane>.tsv.gz). Builds the candidate twice from one worktree: D = Debug, R = Release (the
               verdict's build), with the UI tests. Ignores -c and -s.
  --minpairs n the fewest valid pairs a per-phase verdict needs (-S only; default 10)
  --build-only stop after the builds and keep everything (then: --no-build -o <dir>)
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
  --tag) TAG="$2"; shift 2;; --keep) KEEP=1; shift;; --no-build) BUILD=0; shift;; -N) NATIVE=1; shift;; -h|--help) usage; exit 0;;
  -S) SUITES="$2"; shift 2;; --minpairs) MINP="$2"; shift 2;; --build-only) BUILDONLY=1; KEEP=1; shift;;
  *) echo "unknown option $1" >&2; usage >&2; exit 2;; esac; done
[ "$REPS" -ge 2 ] 2>/dev/null || { echo "-r must be >= 2 (rep 0 is discarded)" >&2; exit 2; }
SCRATCH="${SCRATCH:-${TMPDIR:-/tmp}/ztron-cost-$$}"; SCRATCH="${SCRATCH%/}"
mkdir -p "$SCRATCH/out" || exit 1
SCRATCH="$(cd "$SCRATCH" && pwd)"; OUT="$SCRATCH/out"; export COST_LOG="$OUT/progress.log"
source "$KIT/lib.sh"
for tool in git xcrun xcodebuild python3 codesign; do command -v $tool >/dev/null || { echo "missing tool: $tool" >&2; exit 2; }; done

Dsha=$(git -C "$REPO" rev-parse --verify "$D^{commit}") || { echo "D: no such commit: $D" >&2; exit 2; }
if [ -n "$SUITES" ]; then
  Tsha=native; WTS=D; SIDES=D; REF=NT; CFGSRC="$KIT/configs/cells-s0.txt"; BIDS="dev.ztron.cost.D"
elif [ "$NATIVE" = 1 ]; then
  Tsha=native; WTS=D; SIDES=D; REF=NT; CFGSRC="$KIT/configs/cfg-nt.txt"; BIDS="dev.ztron.cost.D"
else
  Tsha=$(git -C "$REPO" rev-parse --verify "$T^{commit}") || { echo "T: no such commit: $T (fetch it first)" >&2; exit 2; }
  WTS="D T"; SIDES="D T"; REF=T; CFGSRC="$KIT/configs/cfg-i7.txt"; BIDS="dev.ztron.cost.D dev.ztron.cost.T"
fi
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

# Configs: the chosen subset of the config file (cfg-i7.txt: D-long, T-long, ...; -N: cfg-nt.txt: D-long, NT-long, ...).
# -S: the cells of the chosen suites of cells-s0.txt (`suite|label|program|args`) and their pairs (`pairs|suite|ref:cfg ...`).
CFGFILE="$SCRATCH/cfg.txt"; : > "$CFGFILE"; PAIRS=""; PROFILE=""
if [ -n "$SUITES" ]; then
  for s in ${SUITES//,/ }; do
    grep -q "^$s|" "$CFGSRC" || { echo "unknown suite '$s' ($(grep -v '^#' "$CFGSRC" | grep -v '^pairs|' | grep '|' | cut -d'|' -f1 | sort -u | tr '\n' ' '))" >&2; exit 2; }
    grep "^$s|" "$CFGSRC" | cut -d'|' -f2- >> "$CFGFILE"
    PAIRS="$PAIRS $(grep "^pairs|$s|" "$CFGSRC" | cut -d'|' -f3- | tr '\n' ' ')"
  done
  awk '!seen[$0]++' "$CFGFILE" > "$CFGFILE.u" && mv "$CFGFILE.u" "$CFGFILE"
  grep -q '@bid=dev.ztron.cost.R ' "$CFGFILE" && { SIDES="$SIDES R"; BIDS="$BIDS dev.ztron.cost.R"; }
  NCELLS=$(grep -c '|' "$CFGFILE"); PROFILE=$(cut -d'|' -f1 "$CFGFILE" | awk '!seen[$0]++' | tr '\n' ',' | sed 's/,$//')
  export COST_CELLS="$CFGFILE" BATCHMAX="${BATCHMAX:-$(( NCELLS * REPS * 30 + 900 ))}" COST_BUILD_TESTS=1
else
  for c in ${CFGS//,/ }; do
    grep -q "^D-$c|" "$CFGSRC" || { echo "unknown config '$c' (long, short, nh)" >&2; exit 2; }
    grep "^D-$c|" "$CFGSRC" >> "$CFGFILE"; grep "^$REF-$c|" "$CFGSRC" >> "$CFGFILE"; PAIRS="$PAIRS $REF-$c:D-$c"
  done
fi

# 1. Worktrees + harness (git apply --check first).
if [ "$BUILD" = 1 ]; then
  for side in $WTS; do
    sha=$Dsha; w=$WD; [ $side = T ] && { sha=$Tsha; w=$WT; }
    rm -rf "$w"; git -C "$REPO" worktree prune; git -C "$REPO" worktree add --detach "$w" "$sha" >/dev/null 2>&1 || { echo "git worktree add failed for $side ($sha)" >&2; exit 1; }
    if ! git -C "$w" apply --check "$KIT/harness/$side.patch" 2>"$OUT/apply-$side.err"; then
      echo "The harness does not apply to $side ($sha): refresh scripts/cost/harness/$side.patch (and the overlay files in harness/overlay/)" >&2
      echo "against that demo; see README.md, 'Refreshing the harness'. git said:" >&2; sed 's/^/  /' "$OUT/apply-$side.err" >&2; exit 1
    fi
    git -C "$w" apply "$KIT/harness/$side.patch" || exit 1
    cp -R "$KIT/harness/overlay/Demo/." "$w/Demo/"
  done
  prog "D=$Dsha T=$Tsha ref=$REF ${SUITES:+suites=$SUITES }configs=$CFGS lanes=$LANES batches=$BATCHES reps=$REPS speeds='$SPEEDS' settle=$SETTLE"
  # 2. Builds (one at a time).
  [ "$WTS" = D ] || "$KIT/build-app.sh" "$WT" T dev.ztron.cost.T "$DDT" "$APPS" || { echo "build of T failed: $APPS/build-T.log" >&2; exit 1; }
  "$KIT/build-app.sh" "$WD" D dev.ztron.cost.D "$DDD" "$APPS" || { echo "build of D failed: $APPS/build-D.log" >&2; exit 1; }
  case " $SIDES " in *" R "*)
    "$KIT/build-app.sh" "$WD" R dev.ztron.cost.R "$DDD" "$APPS" Release || { echo "build of R (Release) failed: $APPS/build-R.log" >&2; exit 1; };; esac
  rm -rf "$DDT"
fi
[ "$BUILDONLY" = 1 ] && { echo "built and kept: $SCRATCH (apps in $APPS); continue with --no-build -o $SCRATCH"; exit 0; }
# One label, one cell: suites that reuse a label with other arguments (attr's sampled cells carry phases' labels) cannot
# share a batch; build them together, run them apart.
if [ -n "$SUITES" ]; then
  dup=$(cut -d'|' -f1 "$CFGFILE" | sort | uniq -d | tr '\n' ' ')
  [ -z "$dup" ] || { echo "suites $SUITES give these labels to more than one cell: $dup(run those suites in separate calls)" >&2; exit 2; }
fi

# 3. Lanes.
preset() { case "$1" in
  27p) echo "iOS-27-0 iPhone-18-Pro";; 27f) echo "iOS-27-0 iPhone-18-Pro --forced";; 175) echo "iOS-17-5 iPhone-15-Pro";;
  *) echo "unknown lane '$1' (27p, 27f, 175)" >&2; return 1;; esac; }
export COST_CFG="$CFGFILE" COST_WT="$WD" COST_DD="$DDD" COST_APPS="$APPS" SETTLE SPEEDS DEVPREFIX="ztron-c107-$$-" APPSIDES="$SIDES" BIDS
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
  if [ -n "$SUITES" ]; then
    rm -f "$OUT/rows-$TAG$lane.tsv.gz"
    python3 "$KIT/phases.py" --rows "$OUT/rows-$TAG$lane.tsv.gz" --cells --cadence --profile "$PROFILE" "$OUT/raw/pool" "$TAG$lane" \
      "${PAIRS# }" "$MINP" | tee "$OUT/phases-$TAG$lane.txt"
    # Cells run with -ZTronCostSample left stack samples: where each phase's time goes (attribute.py), per batch log.
    smp=(); for k in $(seq 1 "$nb"); do d="$OUT/raw/$TAG$lane$k-b0.samples"
      [ -d "$d" ] && smp+=(--busy "$OUT/raw/$TAG$lane$k-b0.busy.log" "$d"); done
    if [ ${#smp[@]} -gt 0 ]; then
      python3 "$KIT/attribute.py" --apps "$APPS" --dsc "${COST_DSC:-$SCRATCH/dsc}" --cache "$OUT/names-$TAG$lane.json" \
        --folded "$OUT/folded-$TAG$lane" --pairs "${PAIRS# }" "${smp[@]}" > "$OUT/attr-$TAG$lane.txt"
      echo "attribution of $TAG$lane: $OUT/attr-$TAG$lane.txt ($(grep -c '^== ' "$OUT/attr-$TAG$lane.txt") tables), stacks in $OUT/folded-$TAG$lane"
    fi
  else
    python3 "$KIT/analyze.py" --dump "$OUT/runs.tsv" "$OUT/raw/pool" "$TAG$lane" "${PAIRS# }" | tee "$OUT/table-$TAG$lane.txt"
    python3 "$KIT/mdtable.py" "$OUT/table-$TAG$lane.txt" > "$OUT/table-$TAG$lane.md"
  fi
  grep -h "^BATCH\|^RC\|^DEVICE" "$OUT"/raw/$TAG$lane*.status | sed "s/^/status $TAG$lane: /"
done
echo "tables, logs and runs.tsv (or, with -S, phases-<lane>.txt and rows-<lane>.tsv.gz): $OUT"
