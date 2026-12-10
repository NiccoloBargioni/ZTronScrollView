#!/bin/bash
# d100-first-use hosted lane: unit3.sh <label> <runtime> <devtype> <outdir> <worktree> <only-testing...> (unit.lock per run, own device
# d100r2-first-use-u-<label>, own derived data; scripts/test.sh with ZS_DEST).
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/fu-bin/lib.sh"
label="$1"; rt="$2"; dt="$3"; out="$4"; wt="$5"; shift 5
DD="${DDUNIT:-$G/dd-unit}"
mkdir -p "$out"; st="$out/$label.status"; : > "$st"
udid=""
BURN=()
cleanup() { for p in "${BURN[@]}"; do kill "$p" 2>/dev/null; done; rmdev "$udid"; droplocks; echo "RELEASED $(date +%T)" >> "$st"; }
trap cleanup EXIT
trap 'exit 130' INT TERM
echo "WAITLOCK $(date +%T)" >> "$st"
takelock "$LUNIT" "unit $label (d100-first-use)"
echo "LOCKED $(date +%T) load $(load1)" >> "$st"
read -r udid appearance < <(mkdev "d100r2-first-use-u-$label" "$dt" "$rt")
[ -n "$udid" ] || { echo "ABORT create" >> "$st"; exit 4; }
echo "DEVICE $udid appearance $appearance sha $(git -C "$wt" rev-parse --short HEAD)$(git -C "$wt" diff --quiet HEAD && echo "" || echo +wip)" >> "$st"
args=(); for t in "$@"; do args+=("-only-testing:$t"); done
gate "$udid"
for i in $(seq 1 ${LOAD:-0}); do yes > /dev/null & BURN+=($!); done
[ -n "${LOAD:-}" ] && echo "LOAD ${LOAD} burners, 1-min load $(load1)" >> "$st"
cd "$wt" || exit 5
ZS_DEST="id=$udid" scripts/test.sh -derivedDataPath "$DD" "${args[@]}" > "$out/$label.log" 2>&1
echo "RC $? $(date +%T) load $(load1)" >> "$st"
full=$(grep -o 'full log: .*' "$out/$label.log" | tail -1 | sed 's/full log: //'); [ -n "$full" ] && [ -f "$full" ] && mv "$full" "$out/$label.full.log"
echo DONE >> "$st"
