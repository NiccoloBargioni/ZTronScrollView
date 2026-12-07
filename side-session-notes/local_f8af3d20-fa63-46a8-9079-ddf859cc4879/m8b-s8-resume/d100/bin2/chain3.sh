#!/bin/bash
# d100-ui2 chain3: UI / seam lanes from a worktree (WT, default the scratch wt-fix: 9035d46 + G0 + the T10 fix) with its
# own derived data (DDUI, default dd-fixui), one lane at a time, 90 s gaps. Steps file lines:
#   ui <label> <runtime> <devtype> <forced 0|1> <iterations> <test ids under ZTronScrollViewDemoUITests/...>
#   seam <label> <runtime> <devtype> <scenario file>
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/bin2/lib.sh"
B="$N/bin2"; O="${OUT:-$N/ui3}"; SE="$N/seam2"
export WT="${WT:-$G/wt-fix}" DDUI="${DDUI:-$G/dd-fixui}"
steps="${1:?steps file}"
mkdir -p "$O"
first=1
while read -r kind label rt dt a b rest; do
  [ -z "$kind" ] && continue; case "$kind" in \#*) continue ;; esac
  [ -f "$G/stop.chain3" ] && { prog "chain3 stopped before $label"; break; }
  [ $first = 1 ] || pause 90
  first=0
  if [ "$kind" = ui ]; then
    T=""; for t in $rest; do T="$T ZTronScrollViewDemoUITests/$t"; done
    X=""; [ "$b" -gt 1 ] && X="-test-iterations $b"
    XARGS="$X" bash "$B/uilane2.sh" "$label" "$rt" "$dt" "$a" "$O" $T < /dev/null
    prog "lane $label ($(sed -n 's/^RC \([0-9]*\).*sha \([0-9a-f]*\) tree \([0-9a-f]*\).*/rc \1 at \2 tree \3/p' "$O/$label.status")): $(grep -a 'Executed' "$O/$label.summary" | tail -1 | sed 's/^[[:space:]]*//')"
  else
    bash "$B/seamlane2.sh" "$label" "$rt" "$dt" "$SE/$label" "$a" < /dev/null
    prog "seam lane $label: $(grep -c '^END' "$SE/$label/$label.status") scenario(s) ($(grep '^END' "$SE/$label/$label.status" | tr '\n' ' '))"
  fi
done < "$steps"
echo DONE > "$O/chain3.done"
