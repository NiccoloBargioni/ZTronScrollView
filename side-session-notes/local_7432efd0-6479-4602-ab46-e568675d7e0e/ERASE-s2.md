# ERASE-s2 (open item 11) — done, commit 7ee65a1 on claude/wonderful-clarke-c88ce4 (on top of ERASE-s1 215c62b; neither is in main yet)
- Cause: a binding holder re-ran while SwiftUI had only just met its view type (first cases of a test process), 27.0 and rarely 17.5.
- Fix (D43): the same Binding while the edge's state is unchanged + ZTronRefreshState without inner padding (dragPosition first).
  Either alone failed (11/14 and 3/3 fresh processes red on 27.0); both: 23/24 green on 27.0, 8/8 on 17.5.
- Test hint for any re-run measurement: one view type per case, fresh test processes; results are rebuild-sensitive otherwise.
- Handoff: docs/progress/ERASE-s2.md.
