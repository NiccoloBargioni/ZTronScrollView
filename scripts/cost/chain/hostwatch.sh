#!/bin/bash
# hostwatch.sh <pid> <log> [seconds]: one wall-clock host sample (`MM-DD HH:MM:SS idle% load1`) every [seconds] (default 10)
# while <pid> lives. The idle share is the kernel's CPU ticks over one second (it cannot wrap as the load average does).
pid="$1"; log="$2"; n="${3:-10}"
cpuidle() { iostat -n 0 -c 2 -w 1 2>/dev/null | awk 'NR > 1 && $3 ~ /^[0-9]+$/ {v = $3} END {if (v != "") print v}'; }
while kill -0 "$pid" 2>/dev/null; do
  echo "$(date '+%m-%d %H:%M:%S') $(cpuidle) $(sysctl -n vm.loadavg | awk '{print $2}')" >> "$log"
  sleep $((n - 1))
done
