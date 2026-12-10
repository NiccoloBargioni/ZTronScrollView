#!/bin/bash
# usage: unit3.sh <worktree>   unit103.sh on 18.5, 17.5, 27.0 in turn (waits for a running 18.5 lane first). Writes unit3.txt.
D="$(cd "$(dirname "$0")" && pwd)"; W=$1; out="$D/unit3.txt"; : > "$out"
while pgrep -f "dd-unit-185" > /dev/null || pgrep -f "unit103.sh .* 185" > /dev/null; do sleep 15; done
for os in 185 175 27; do
  "$D/unit103.sh" "$W" "$os" > /dev/null
  echo "$os: $(grep -a 'Test run with' "$D/u103-$os.log" | tail -1) $(tail -1 "$D/u103-$os.log")" >> "$out"
done
echo done >> "$out"
cat "$out"
