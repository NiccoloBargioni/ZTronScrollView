#!/bin/bash
S=/private/tmp/claude-501/s/040398301381/scratchpad/s12; O=$S/cost78-out; : > $O/cpu.all
for r in 1 2 3 4 5 6; do
  for t in d100-cost78-T d100-cost78; do
    [ $((r%2)) = 0 ] && t=$([ $t = d100-cost78 ] && echo d100-cost78-T || echo d100-cost78)
    $S/cost78-count.sh $t cpu-$t-r$r CostCpuScratchTests
    L=$(grep -o 'full log: .*' $O/cpu-$t-r$r.txt | sed 's/full log: //')
    grep -a '^CPU' "$L" | sed "s/^/$t r$r load=$(sysctl -n vm.loadavg | awk '{print $2}') /" >> $O/cpu.all
    rm -f "$L"
  done
done
echo DONE >> $O/cpu.all
