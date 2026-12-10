#!/bin/bash
# fu: runlane.sh <label> <udid> <dd> <forced:0|1> <list-names...>  (bash word-splits the lists)
FU=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/fu
source "$FU/scen.sh"
label="$1"; udid="$2"; dd="$3"; forced="$4"; shift 4
sc=()
for l in "$@"; do if [ -n "${!l}" ]; then for x in ${!l}; do if [ "$forced" = 1 ]; then sc+=("$x-forced"); else sc+=("$x"); fi; done; else if [ "$forced" = 1 ]; then sc+=("$l-forced"); else sc+=("$l"); fi; fi; done
echo "scenarios: ${#sc[@]}"
exec "$FU/lane.sh" "$label" "$udid" "$dd" "${sc[@]}"
