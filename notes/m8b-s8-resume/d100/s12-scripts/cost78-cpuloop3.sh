#!/bin/bash
S=/private/tmp/claude-501/s/040398301381/scratchpad/s12; O=$S/cost78-out; : > $O/cpu3.all
TREES=(d100-cost78-T d100-cost78 d100-cost78-U)
for r in 1 2 3 4 5; do
  for i in 0 1 2; do t=${TREES[$(( (i + r) % 3 ))]}
    $S/cost78-count.sh $t cpu3-$t-r$r CostCpuScratchTests
    L=$(grep -o 'full log: .*' $O/cpu3-$t-r$r.txt | sed 's/full log: //')
    grep -a '^CPU' "$L" | sed "s/^/$t r$r load=$(sysctl -n vm.loadavg | awk '{print $2}') /" >> $O/cpu3.all
    rm -f "$L"
  done
done
echo DONE >> $O/cpu3.all
