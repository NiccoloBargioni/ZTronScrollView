#!/bin/bash
# usage: static.sh <udid> <ddname> <os-label> <mode>...
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-ecstatic-ramanujan-bd7af2/3841191a-d6c3-4d45-9d60-c646beb09b07/scratchpad
udid="$1"; ddn="$2"; os="$3"; shift 3
tests=(); for m in "$@"; do tests+=("PanUITests/testZZStatic_$m"); done
SHOW=60 $S/run.sh "static-$os" preferred "$udid" "$ddn" "${tests[@]}"
