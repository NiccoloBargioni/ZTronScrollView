# d100-ui2 lane library (sourced by the lane scripts; bash only).
W=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/d100-fitting-scroll
N="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100"
S9=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-m8-2-7-chrome-763730/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s9
G="$S9/d100-ui2"
LUI=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock
LSEAM="$S9/seam.lock"; LUNIT="$S9/unit.lock"; LCOST="$S9/cost.lock"
HELD=()

prog() { echo "$(date '+%F %T') d100-ui2: $*" >> "$N/PROGRESS.md"; }
load1() { sysctl -n vm.loadavg | awk '{print $2}'; }
# Before every boot or build: processes < 3300, 1-min load < 300, >= 8 GB free (60 s steps).
# gate [udid]: with a udid (my own booted lane device), its processes are not counted (the pre-boot condition: others +
# host < 3300); the device adds ~250 processes, which the pre-boot check already allowed for.
devprocs() {
  [ -n "$1" ] || { echo 0; return; }
  local p; p=$(ps -A -o pid=,command= | awk -v U="$1" '/launchd_sim/ && index($0, U) {print $1; exit}')
  [ -n "$p" ] || { echo 0; return; }
  ps -A -o ppid= | awk -v P="$p" '$1==P' | wc -l
}
gate() {
  until [ $(( $(ps -A | wc -l) - $(devprocs "${1:-}") )) -lt 3300 ] \
        && [ "$(sysctl -n vm.loadavg | awk '{print int($2)}')" -lt "${GATE_LOAD:-300}" ] \
        && [ "$(df -g /private/tmp | tail -1 | awk '{print $4}')" -ge 8 ]; do sleep 60; done
}
# takelock <dir> <what>: mkdir lock; a lock older than 4 h whose owner pid is dead is stale (removed); never breaks a live owner.
takelock() {
  local L="$1" what="$2" pid age
  until mkdir "$L" 2>/dev/null; do
    if [ -d "$L" ]; then
      age=$(( $(date +%s) - $(stat -f %m "$L" 2>/dev/null || date +%s) ))
      pid=$(grep -ao 'pid [0-9]*' "$L/owner" 2>/dev/null | head -1 | awk '{print $2}')
      if [ "$age" -gt 14400 ] && [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then
        prog "stale lock $L (age ${age}s, owner pid $pid dead): removed"; rm -rf "$L"; continue
      fi
    fi
    sleep 60
  done
  printf 'label d100-ui2 %s\npid %s\nstart %s\n' "$what" "$$" "$(date '+%F %T')" > "$L/owner"
  HELD+=("$L")
}
mine() { [ "$(grep -ao 'pid [0-9]*' "$1/owner" 2>/dev/null | head -1)" = "pid $$" ]; }
droplocks() { local L; for L in "${HELD[@]}"; do mine "$L" && rm -rf "$L"; done; HELD=(); }
# mkdev <name> <devtype> <runtime>: a private device, booted, light; prints the udid.
mkdev() {
  local name="$1" dt="$2" rt="$3" u a
  gate
  u=$(xcrun simctl create "$name" "com.apple.CoreSimulator.SimDeviceType.$dt" "com.apple.CoreSimulator.SimRuntime.$rt") || return 1
  [ -n "$u" ] || return 1
  gate
  xcrun simctl boot "$u" >/dev/null 2>&1; xcrun simctl bootstatus "$u" -b >/dev/null 2>&1
  xcrun simctl ui "$u" appearance light >/dev/null 2>&1
  a=$(xcrun simctl ui "$u" appearance 2>/dev/null)
  [ "$a" = "light" ] || { xcrun simctl ui "$u" appearance light >/dev/null 2>&1; a=$(xcrun simctl ui "$u" appearance 2>/dev/null); }
  echo "$u $a"
}
rmdev() { [ -n "$1" ] || return 0; xcrun simctl shutdown "$1" >/dev/null 2>&1; xcrun simctl delete "$1" >/dev/null 2>&1; }
# until-loop wait of <s> seconds (no bare sleep)
pause() { local t=$((SECONDS + $1)); until [ $SECONDS -ge $t ]; do sleep 5; done; }
# killtree <pid>: the process and all its descendants (TERM).
killtree() { local c; for c in $(pgrep -P "$1"); do killtree "$c"; done; kill "$1" 2>/dev/null; }
