#!/bin/bash
# run1.sh <label> <runtime> <devtype> <worktree> <tests...>
SC=/private/tmp/claude-501/s/040398301381/scratchpad/s12
label=$1; rt=$2; dt=$3; wt=$4; shift 4
out=$SC/out/$label; mkdir -p $out
nohup $SC/lane/bin/watch.sh $out/$label.status "$wt" > /dev/null 2>&1 &
$SC/lane/bin/unit3.sh $label $rt $dt $out "$wt" "$@"
