# MULTIVIEW content design · 2026-10-21 · side session (Architect, Opus 5.5)
Commit 0033aa4 on branch claude/unruffled-tesla-e0c4b5 (NOT main; orchestrator merges/cherry-picks):
docs/design/MULTIVIEW-content.md (149 lines) + Tests/ZTronScrollViewTests/MultiViewContentTests.swift (measurement only, 9/9 green
on 27.0 iPhone 18 Pro and 17.5 iPhone 15, both OSPaths). Raw MULTIVIEW| lines: multiview-measurements-27.0.txt / -17.5.txt here.
Measured: native ScrollView = implicit VStack (centre, 8 pt) on ALL axis sets (horizontal too), keeps @State across an axis flip.
ZTron 16+ already lays out { A; B } like native (onGeometryChange in ContentSizeMeasure is the first unary node -> implicit VStack);
ZTron 15/forced: centred ZStack overlap, content size = A only, one content space per element. Container never per element
(1 viewport/transform/indicators/refresh/clock). M6b overlay host per element on every path (2 hosts). Corrects M6b-s1's open item.
Proposal D44 (free on main + git log --all): `VStack { content }` first in ScrollContainer.body, every axis set, always applied.
Open questions Q1 axis (strict VStack parity), Q2 always, Q3 cross-axis centring (native centres narrow content, ZTron x=0 — separate
item), Q4 no opt-out. Not done: Orchestration.md / handoff / SPEC / parity matrix (orchestrator + clerk), no production code.

## Update 2026-10-21 (implementation, user's request "fix iOS 15 path, settle open questions by parity")
Branch claude/unruffled-tesla-e0c4b5: ee6d113 (D44/D45 code + tests + docs), ffbfac1 (merge of main 9b2d636), cf693ae (follow-up).
D42/D43 were taken by ERASE-s1/s2 on other branches -> this work is D44 (implicit VStack, wrapper view ImplicitScrollStack built
in init) and D45 (non-scroll axis hugs the content; two-axis small content centred < iOS 27, top-leading from 27; content host =
frames on every path, ScrollContentLayout removed because a Layout measuring its subview re-ran content bodies on 17.5).
Tests: unit 645 pre-merge (27.0 green, 17.5 one ChromeLeaf load flake), merged 653 + touched suites x2 green; demo UI 27.0
preferred 157/0 failures, 17.5 preferred only the 2 known (pager Q3, text field e8c5674), forced lanes' extras green alone.
Open: iOS 15/16 runtimes unmeasured; untried pager fix for Q3 (simultaneity by page descendant, spike pager line 108).
