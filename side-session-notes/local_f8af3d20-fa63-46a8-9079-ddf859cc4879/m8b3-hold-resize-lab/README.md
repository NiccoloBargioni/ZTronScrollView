# Hold-during-resize seam scenarios (M8b-3, branch claude/cool-stonebraker-0015c9 at 18620ed)
Scenario names are in scen.sh: ROT (5 rotations with a refresh hold, headerless, top/bottom/leading/trailing/overlay), RES (8 width /
height-0.4 resizes with a hold, incl. header .openGap/.followContent/.stretch), NEW (5 bottom / trailing / overlay / vbottom
height resizes), HDR (3 header rotations with a hold). Forced lane = the same names with "-forced" (27.0 + -ZTronForceAllFallbacks).
Lanes: 27.0 (iPhone 18 Pro), 17.5 (iPhone 15 Pro), forced. Runner: runlane.sh (bash; it calls scripts/seam/measure.sh; edit its paths
to your worktree and simulators). Analysis: an.sh <scenario-dir>... = scripts/seam/holdgap.py (headerless, .openGap base 302,302) and
the header probe probe1 (header scenarios; the probe tools live in the lead's scratchpad, see an.sh). gaps.py <dir> flags recordings
with a frame gap (host load): rerun those.
PASS: indicator 0 frames over the content (a translucent frame counts since 18620ed's holdgap), 0 missing except D66's hidden
frames (headerless custom indicator, resize begun with nothing visible), overlay maxStep < 0.5 of the travel.
Reference results at 18620ed: the fixer's notes (lead scratchpad fu/notes.md) and docs/progress/M8b-s6.md "Review of item 21 follow-ups".
