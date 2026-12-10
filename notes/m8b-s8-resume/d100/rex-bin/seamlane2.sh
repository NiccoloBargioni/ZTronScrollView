#!/bin/bash
# d100-rest-expanded seam lane: seamlane2.sh <label> <runtime> <devtype> <outroot> <scenario-file>
# scenario-file lines: <name> <test> [--forced] <launch args...>. Takes the seam lock, then the UI lane lock; a private
# d100- device (booted, light); scripts/seam/measure.sh per scenario; deletes the device; releases both locks.
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/rex-bin/lib.sh"
label="$1"; rt="$2"; dt="$3"; out="$4"; sc="$5"
DD="${DDUI:-$G/dd-ui}"
mkdir -p "$out"; st="$out/$label.status"; : > "$st"
udid=""
cleanup() { rmdev "$udid"; droplocks; echo "RELEASED $(date +%T)" >> "$st"; }
trap cleanup EXIT
trap 'exit 130' INT TERM
echo "WAITLOCK $(date +%T)" >> "$st"
takelock "$LSEAM" "seam lane $label"
takelock "$LUI" "seam lane $label (d100-fitting-scroll)"
echo "LOCKED $(date +%T) load $(load1)" >> "$st"
read -r udid appearance < <(mkdev "d100r2-rex-s-$label" "$dt" "$rt")
[ -n "$udid" ] || { echo "ABORT create" >> "$st"; exit 4; }
echo "DEVICE $udid appearance $appearance sha $(git -C "${WT:-$W}" rev-parse --short HEAD) tree $(git -C "${WT:-$W}" rev-parse --short HEAD^{tree})" >> "$st"
cd "${WT:-$W}" || exit 5
while read -r name test rest; do
  [ -z "$name" ] && continue; case "$name" in \#*) continue ;; esac
  gate "$udid"
  echo "RUN $name $(date +%T) load $(load1)" >> "$st"
  ZS_SEAM_DD="$DD" ZS_SEAM_TIMEOUT=900 scripts/seam/measure.sh "$udid" "$test" "$out/$name" -- $rest > "$out/$name.log" 2>&1 < /dev/null
  echo "END $name rc $? $(date +%T) load $(load1)" >> "$st"
done < "$sc"
echo DONE >> "$st"
