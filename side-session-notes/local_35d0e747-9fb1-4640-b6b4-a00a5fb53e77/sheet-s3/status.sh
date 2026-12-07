#!/bin/bash
# compact status of my running lanes: log, mtime, tests done, failures, derived-data tag
for f in $(ls -t ${TMPDIR:-/tmp}/ztronscroll-log* | head -30); do
  if grep -q 'sweet-payne-efd027' "$f" 2>/dev/null && [ -n "$(pgrep -f "xcodebuild test" | head -1)" ]; then
    tag=$(grep -oE 'dd/dd[A-Z0-9]+' "$f" | head -1)
    [ -z "$tag" ] && continue
    echo "$(basename $f | sed 's/ztronscroll-log.//') $(stat -f %Sm -t %T $f) $tag done=$(grep -cE '^Test Case .* (passed|failed)' $f) fail=$(grep -cE '^Test Case .* failed' $f)"
  fi
done | sort -k3,3 -k2,2r | awk '!seen[$3]++'
