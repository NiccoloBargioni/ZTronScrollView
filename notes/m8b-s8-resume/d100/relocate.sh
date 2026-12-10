#!/bin/bash
# Copy archived lane scripts to a new machine's folder and rewrite the old Mac's absolute paths.
# Usage: NOTES=<archive>/notes/m8b-s8-resume SCRATCH=<scratch> REPO=<main clone> [UILOCK=<lock dir>] [WT=<your worktree>] \
#        relocate.sh <dest folder> <source folder>...   (sources relative to NOTES, e.g. d100/bin2 d100/cost69/bin)
# Each source goes to <dest>/<source with / replaced by _> (d100/bin2 -> <dest>/d100_bin2). A script that sources another
# relocated folder's file (lib.sh) is pointed at the relocated copy. Old scratch paths become $SCRATCH, the old notes folder
# becomes $NOTES, the old repo $REPO, the UI lock $UILOCK, old worktrees under .claude/worktrees $WT.
# Afterwards it lists every line that still names the old Mac: fix those by hand (per-lane worktrees and devices mostly).
set -euo pipefail
: "${NOTES:?set NOTES}" "${SCRATCH:?set SCRATCH}" "${REPO:?set REPO}"
export NOTES SCRATCH REPO
export UILOCK="${UILOCK:-$REPO/.git/ztron-ui-lane.lock}" WT="${WT:-$SCRATCH/wt}"
export NOTES_ROOT="$(dirname "$NOTES")"
dest="$1"; shift; mkdir -p "$dest"
MAPS=""
for src in "$@"; do
  src="${src%/}"; d="$dest/${src//\//_}"; mkdir -p "$d"
  cp -R "$NOTES/$src/." "$d/"
  MAPS+="$NOTES/$src"$'\t'"$d"$'\n'
done
export MAPS
find "$dest" -type f \( -name '*.sh' -o -name '*.py' -o -name '*.txt' -o -name '*.zsh' \) -print0 | xargs -0 perl -pi -e '
  BEGIN { @m = map { [split /\t/] } grep { length } split /\n/, $ENV{MAPS}; }
  s{(?:/private)?/tmp/claude-501/[^\s"\x27]*?/scratchpad}{$ENV{SCRATCH}}g;
  s{/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume}{$ENV{NOTES}}g;
  s{/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879}{$ENV{NOTES_ROOT}}g;
  s{/Users/admin/Documents/ZTronScrollView/\.git/ztron-ui-lane\.lock}{$ENV{UILOCK}}g;
  s{/Users/admin/Documents/ZTronScrollView/\.claude/worktrees/[A-Za-z0-9._-]+}{$ENV{WT}}g;
  s{/Users/admin/Documents/ZTronScrollView}{$ENV{REPO}}g;
  for my $p (@m) { my ($o, $n) = @$p; s{\Q$o\E/((?:[A-Za-z0-9._-]+/)*[A-Za-z0-9._-]+\.(?:sh|py|txt))}{$n/$1}g; }
  s{\$N/(bin2|cost69/bin|rex-bin|fu-bin|seams-bin|seams2-bin)(?=["/\s]|$)}{ my $k = "$ENV{NOTES}/d100/$1"; my ($hit) = grep { $_->[0] eq $k } @m; $hit ? $hit->[1] : "\$N/$1" }ge;
'
find "$dest" -name '*.sh' -exec chmod +x {} +
echo "relocated into $dest:"; ls "$dest"
echo "lines still naming the old Mac:"
grep -rnE "/Users/admin|claude-501/(s/[0-9]+/scratchpad/s(9|11)|-Users-admin)|$NOTES/d100/[A-Za-z0-9._/-]+\.(sh|py)" "$dest" || echo "(none)"
