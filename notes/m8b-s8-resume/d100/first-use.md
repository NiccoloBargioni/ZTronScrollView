# d100-first-use (2026-12-09)
Branch claude/d100-first-use from b8aafda. Worktree s11/d100-first-use (removed at the end). Scripts: d100/fu-bin (loop.sh = n fresh-process runs on one device, unit3.sh, uilane3.sh, chain-full.sh, chain-ui.sh). Logs: s11/fu-work/out (deleted with the work dir).
A. Review: 07b9775 holds: newer command wins (48 rows green), zero-height report and late layout were the holes (items 89, 90, fixed). f2dea10 weakened `motion` (15-20 Hz drawing passed): item 87 fixed.
B. Item 70: not reproduced (52 isolated fresh-process runs 27.0: 6+25 idle, 15 under 24 burners at b8aafda; 6 under 24 burners with 9fe6e3a library; 1 whole HeaderFittingScrollHostedTests run; full 27.0 and 17.5): header = content in the first frames. withKnownIssue removed; no cause found.
C. Item 65: order-dependent rows green in full 27.0 and 17.5 (4985b95).
Full hosted 4985b95: 27.0 1001 tests / 18 issues (13 known; item 44 x4; parallax row); 17.5 1001 tests: item 44 + my late rows' stale first sample (test fixed; FirstUseWarm + HeaderFittingContent re-run green on 17.5 b1-175 38 tests, 27.0 b1-27).
UI 4985b95: ProofUITests, HeaderUITests, ShortCollapseUITests, SeamLabUITests.testAppear: 27.0 48/48, 17.5 48/48.
