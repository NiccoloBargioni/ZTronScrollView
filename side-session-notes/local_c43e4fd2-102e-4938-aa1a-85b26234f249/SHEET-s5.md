# SHEET-s5 (S1 spike): done 2026-11-08

- Branch: `claude/silly-poitras-7287e7`, 18 commits f62e185..7b6717e (not pushed, not merged). It contains main dc4892e and
  `claude/sheet-s4-parity` 8a3b2f8. Main has since moved: PICKER-s2 merged, D88 used, D89 is the next free number.
- Handoff: `docs/progress/SHEET-s5.md`.
- Data: `docs/progress/SHEET-s5-data/` (`sheetp.txt` with 885 rows, `tables.md`, `findings.md`, the lane scripts).
- Design: `docs/design/SHEET-parity.md`. The header, §3 "(d) on S1's rows", §5 items 1–3 and 5–11, §9 and §10 are updated.
- Item 10 is solved by the hit route. The parity suite equals native in every comparable case on 17.5, 18.5 and 27.0, so no Fable search is
  needed.
- Open for S3: K2 on 17.x / 18.x; K13 and K16 on 27.0; nz G1 / G4; zn G4; the occlusion mark on ≤ 17; the refresh trigger at large on 18.5
  and 27.0.
- Follow-up outside D87: on 17.5 our scaling header starts collapsed in a sheet, even without the proxy.
- The new estimate is ≈ 16.5–22 points.
- D89 (user, 2026-11-08): S1's recommendations accepted as the basis for S2, recorded at 9c32495 on `claude/silly-poitras-7287e7`. Next free: D90.
