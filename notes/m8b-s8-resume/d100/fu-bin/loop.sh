#!/bin/bash
# loop.sh <label> <runtime> <devtype> <outdir> <worktree> <n> <only-testing...>: one device, n fresh-process runs of the same selection (unit.lock held throughout).
source "$(dirname "$0")/lib.sh"
label="$1"; rt="$2"; dt="$3"; out="$4"; wt="$5"; n="$6"; shift 6
DD="${DDUNIT:-$G/dd-unit}"
mkdir -p "$out"; st="$out/$label.status"; : > "$st"
udid=""
BURN=()
cleanup() { for p in "${BURN[@]}"; do kill "$p" 2>/dev/null; done; rmdev "$udid"; droplocks; echo "RELEASED $(date +%T)" >> "$st"; }
trap cleanup EXIT
trap 'exit 130' INT TERM
echo "WAITLOCK $(date +%T)" >> "$st"
takelock "$LUNIT" "loop $label (d100-first-use)"
echo "LOCKED $(date +%T) load $(load1)" >> "$st"
read -r udid appearance < <(mkdev "d100r2-first-use-l-$label" "$dt" "$rt")
[ -n "$udid" ] || { echo "ABORT create" >> "$st"; exit 4; }
echo "DEVICE $udid sha $(git -C "$wt" rev-parse --short HEAD)$(git -C "$wt" diff --quiet HEAD && echo "" || echo +wip)" >> "$st"
args=(); for t in "$@"; do args+=("-only-testing:$t"); done
for i in $(seq 1 ${LOAD:-0}); do yes > /dev/null & BURN+=($!); done
cd "$wt" || exit 5
for i in $(seq 1 "$n"); do
  gate "$udid"
  ZS_DEST="id=$udid" scripts/test.sh -derivedDataPath "$DD" "${args[@]}" > "$out/$label.$i.log" 2>&1
  echo "RUN $i RC $? $(date +%T) load $(load1)" >> "$st"
  full=$(grep -o 'full log: .*' "$out/$label.$i.log" | tail -1 | sed 's/full log: //'); [ -n "$full" ] && [ -f "$full" ] && mv "$full" "$out/$label.$i.full.log"
done
echo DONE >> "$st"
