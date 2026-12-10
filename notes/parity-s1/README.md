# PARITY-s1 raw readouts (branch claude/elastic-kirch-23bf73)
- m27b / m27c (27.0), m265 (26.5), m186 (18.6), m175b (17.5): `PARITY <os> <path> <label> | <stateInfo>` lines from the
  `PositionParityUITests.testDump…` passes (pane n = SwiftUI, b = SwiftUI under our bridge, z = ours). Earlier builds:
  m27b/m186 predate the idType/write-back rework, so their z write-backs are the old behaviour.
- `python3 an.py <lane> '<label regex>' oy,id,pt,... [tol]` prints n/b/z per key and flags mismatches (edit the S path).
- Report: docs/design/PARITY-positions.md; handoff docs/progress/PARITY-s1.md.
