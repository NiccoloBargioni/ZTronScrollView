#!/bin/bash
# Item 107 cost kit: shared shell helpers (sourced by run.sh, lane.sh, build-app.sh; bash only).
# Expects COST_LOG (a progress file) to be set by the caller; REPO from `git rev-parse --show-toplevel`.

REPO="${REPO:-$(git rev-parse --show-toplevel)}"
# The machine-wide demo UI lane lock lives in the main repository's git dir (shared by every worktree and every session).
UILOCK="$(git -C "$REPO" rev-parse --path-format=absolute --git-common-dir)/ztron-ui-lane.lock"
HELD=()

prog() { echo "$(date '+%F %T') cost: $*" >> "${COST_LOG:-/dev/null}"; echo "$(date '+%T') cost: $*" >&2; }
load1() { sysctl -n vm.loadavg | awk '{print $2}'; }
# calm <limit>: three readings of the 1-min load, 10 s apart, all below <limit>. One reading is not enough. On 2026-12-23 this
# Mac had about 1850 runnable threads for hours (six simulators of other sessions) and its load average, which the kernel
# keeps as a 32-bit fixed-point number, wrapped at about 1000 every 45 s: it then read 10 to 60 for a few seconds and climbed
# back by about 130 per 5 s. Every gate that read it once opened within minutes. Readings 20 s apart cannot share a wrap.
# For a timing limit (<limit> of 100 or less) each reading also needs the host's idle CPU share over one second at or above
# CALM_IDLE percent (default 40; 0 = no such check): the idle share comes from the kernel's CPU ticks, so no wrap can make a
# saturated Mac (0 % idle) read as a calm one, whatever its load average shows. 40 and not 10: on 2026-12-23 the one dip of a
# Mac saturated for fourteen hours read load 17 with 16 % of the CPUs idle, passed at 10 and started a batch (see steady).
cpuidle() { iostat -n 0 -c 2 -w 1 2>/dev/null | awk 'NR > 1 && $3 ~ /^[0-9]+$/ {v = $3} END {if (v != "") print v}'; }
calm() {
  local i idle floor="${CALM_IDLE:-40}"
  for i in 1 2 3; do
    [ "$(sysctl -n vm.loadavg | awk '{print int($2)}')" -lt "$1" ] || return 1
    if [ "$1" -le 100 ] && [ "$floor" -gt 0 ]; then
      idle=$(cpuidle); [ -z "$idle" ] || [ "$idle" -ge "$floor" ] || return 1
    fi
    [ $i = 3 ] || sleep 10
  done
}
# steady <limit> [hold]: calm, and calm again at every check through <hold> seconds (default CALM_HOLD, 300; a coarse limit
# above 100 has no hold). What a batch waits for: it needs hours and its boot six minutes, and calm alone looks at 20 s. On
# 2026-12-23 a Mac that other sessions kept saturated read calm for less than six minutes; the batch that started in it took
# the machine-wide UI lane lock at load 183 and held it for 22 min of launches and waits, for one warm-up run.
steady() {
  local hold="${2:-${CALM_HOLD:-300}}" t0
  [ "$1" -le 100 ] || hold=0
  calm "$1" || return 1
  t0=$SECONDS
  while [ $((SECONDS - t0)) -lt "$hold" ]; do
    sleep 20
    calm "$1" || return 1
  done
  return 0
}
# Number of processes launched by a booted simulator device (so that our own device is not counted against the limit).
devprocs() {
  [ -n "${1:-}" ] || { echo 0; return; }
  local p; p=$(ps -A -o pid=,command= | awk -v U="$1" '/launchd_sim/ && index($0, U) {print $1; exit}')
  [ -n "$p" ] || { echo 0; return; }
  ps -A -o ppid= | awk -v P="$p" '$1==P' | wc -l
}
# gate [udid] [dir]: wait until the per-user process count is below 3300 (the per-user limit is 4000), the 1-min load is
# below GATE_LOAD on three readings (calm; default 300: a coarse "machine is not wedged" gate; the timing gate is 30, in
# lane.sh) and at least 8 GB
# are free on the volume of <dir> (default $TMPDIR). Checked before every build and every boot.
gate() {
  local dir="${2:-${TMPDIR:-/tmp}}"
  until [ $(( $(ps -u "$(id -u)" | wc -l) - $(devprocs "${1:-}") )) -lt 3300 ] \
        && calm "${GATE_LOAD:-300}" \
        && [ "$(df -g "$dir" | tail -1 | awk '{print $4}')" -ge 8 ]; do sleep 60; done
}
# simready: `simctl list devices` answers within SIMREADY_S (default 30) seconds. On 2026-12-23 a CoreSimulator service saturated by
# other sessions answered after 80 min, a boot took 44 min and xcodebuild then found no simulator at all (exit 70): the load gate
# alone does not see that. simgate waits until it answers.
simready() {
  local p t
  xcrun simctl list devices >/dev/null 2>&1 & p=$!
  t=$((SECONDS + ${SIMREADY_S:-30}))
  while kill -0 "$p" 2>/dev/null; do
    if [ $SECONDS -ge $t ]; then kill "$p" 2>/dev/null; wait "$p" 2>/dev/null; return 1; fi
    sleep 1
  done
  wait "$p"
}
simgate() { local said=0; until simready; do [ $said = 1 ] || { prog "CoreSimulator does not answer within ${SIMREADY_S:-30} s: waiting"; said=1; }; sleep 60; done; }
# takelock <dir> <what>: mkdir lock with an owner file (label, pid, start). A lock older than 4 h whose owner pid is dead is
# stale (removed); a live owner's lock is never broken: wait.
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
    sleep 30
  done
  printf 'label %s\npid %s\nstart %s\n' "$what" "$$" "$(date '+%F %T')" > "$L/owner"
  HELD+=("$L")
}
mine() { [ "$(grep -ao 'pid [0-9]*' "$1/owner" 2>/dev/null | head -1)" = "pid $$" ]; }
droplocks() { local L; for L in "${HELD[@]:-}"; do [ -n "$L" ] && mine "$L" && rm -rf "$L"; done; HELD=(); }
rmdev() { [ -n "${1:-}" ] || return 0; xcrun simctl shutdown "$1" >/dev/null 2>&1; xcrun simctl delete "$1" >/dev/null 2>&1; }
# pause <s>: an until-loop wait (no bare sleep).
pause() { local t=$((SECONDS + $1)); until [ $SECONDS -ge $t ]; do sleep 5; done; }
# killtree <pid>: the process and all its descendants (TERM).
killtree() { local c; for c in $(pgrep -P "$1"); do killtree "$c"; done; kill "$1" 2>/dev/null; }
