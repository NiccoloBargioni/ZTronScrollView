#!/bin/bash
# i15b unit run: unit.sh <label> <udid> <dd> <src> <only-testing suites...>  (session unit lock, trap release)
ME=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/i15b-15path-resize
S8="$(dirname "$ME")"
label="$1"; udid="$2"; dd="$3"; src="$4"; shift 4
L="$S8/unit.lock"; held=0
trap '[ "$held" = 1 ] && rm -rf "$L"' EXIT INT TERM
until mkdir "$L" 2>/dev/null; do sleep 75; done
held=1
printf 'i15b-15path-resize\nlane %s\nstart %s\npid %s\n' "$label" "$(date '+%F %T')" "$$" > "$L/owner"
echo "[i15b] $(date '+%F %T') unit $label started (load $(uptime | sed 's/.*averages: //'))" >> "$S8/PROGRESS.md"
args=()
for s in "$@"; do args+=("-only-testing:ZTronScrollViewTests/$s"); done
mkdir -p "$ME/logs/$label.tmp"
export TMPDIR="$ME/logs/$label.tmp/"
ZS_DEST="platform=iOS Simulator,id=$udid" "$src/scripts/test.sh" -derivedDataPath "$dd" "${args[@]}"
rc=$?
echo "[i15b] $(date '+%F %T') unit $label done rc=$rc" >> "$S8/PROGRESS.md"
exit $rc
