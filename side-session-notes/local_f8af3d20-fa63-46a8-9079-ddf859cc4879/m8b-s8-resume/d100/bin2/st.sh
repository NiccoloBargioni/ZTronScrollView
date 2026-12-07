#!/bin/bash
# compact status of every d100-ui2 lane
N="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100"
echo "$(date +%T) load $(sysctl -n vm.loadavg | awk '{print $2, $3}') procs $(ps -A | wc -l | tr -d ' ') ui-lock: $(head -1 /Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock/owner 2>/dev/null | cut -c1-60)"
for f in "$N"/ui3/*.status "$N"/seam2/*/*.status "$N"/seam2/*.status "$N"/unit2/*.status "$N"/cost2/*/*.status; do
  [ -f "$f" ] || continue
  t=$(stat -f %m "$f"); [ $(( $(date +%s) - t )) -lt 5400 ] || continue
  echo "$(basename "$f" .status): $(tail -1 "$f" | cut -c1-90)"
done
