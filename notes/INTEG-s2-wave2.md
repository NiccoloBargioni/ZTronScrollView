# INTEG-s2 · wave 2 subset · 2026-11-03 · decision (b) → variant (b2), done, main at dc4892e

Branch `claude/integ-wave-2-b2`, from main a82f144, without row 9. `PanGestureAdapter.swift` is byte-identical to a82f144.
The reference branch `claude/integ-wave-1-60dda2` stays at bde9dd7: rows 9/10/13 with D40 + D85.
Main is untouched at a82f144 until every lane is green. No push. No branch deleted.

## Commits on the b2 branch
- 6980bc7: the demo part of b84302c (MixedTopologyScreen, MixedTopologyUITests, case `mixed`). 0d00c02 builds on it.
- 15dd33b = 0d00c02 and 1bc7ba0 = a0ba8de (row 10, `cherry-pick -x`).
  - D47 before D49; open item 13 after 11.
  - SPEC: only the "Inside SwiftUI's own `ScrollView`" bullet.
  - DBG-s5's item 12 stays on sharp-banach.
- 34d1868: merge keen-lichterman. 82a420a: merge upbeat-mendeleev (row 13).
  - UIKIT-pan.md == 9e6d448.
  - Item 14 and UIKITPAN-s1.md read C2 = option (b), and Next = U3.
  - The U2 core is not wired.
- ecbc1ce: `MixedProbeAnchor` rename, the D73 + D60 unit test, and the wheel expectation.
  - The wheel expectation is a required fix: item 39 on 26+, item 37 below.
  - It is still not strict, exactly as on main.
- 88548e7: D86 recorded.
  - Last sentence = (b2).
  - Open item 39.
  - Item 40 reserved for M9-s1.
  - The D84 append.
  - SPEC S12 wheel sentence.
  - Plan rows 9/10/13; State rows.
  - Next free: D87, open item 41.

## Verified so far on the b2 tip (passed / failed)
- Build green.
- Unit `ZTronScrollViewTests`, 0 loop warnings on every OS:

  | OS | Result |
  |---|---|
  | 27.0 | 798/798 |
  | 17.5 | 798/798 |
  | 18.5 | 798/798 |
  | 26.5 | 797/798 |

  - The 26.5 red is `ChromeLeafTests.aScriptedScrollAndZoom…` (preferred) under load 28. It passed 3/3 alone, the same flake seen on bde9dd7.
  - 798 = bde9dd7's 805 minus the 6 D40 PanAttachTests and the D85 test.
- Physics 119, arbitration 39 (packages untouched since a82f144).
- Demo UI on code tip 88548e7 (passed / failed / skipped), one lane at a time under the lock:

  | Lane | Result |
  |---|---|
  | 27.0 preferred | 208/0/32 |
  | 27.0 `--forced` | 187/1/52 |
  | 27.0 `--uikit` | 188/0/52 |
  | 17.5 preferred | 207/1/32 |
  | 17.5 `--forced` | 187/0/53 |
  | 18.5 targeted | 138/5/0 |
  | 26.5 targeted + ContentOverlay | 147/0/0 |

  - The two single reds passed 3/3 alone (load flakes): 27.0 f `NestedPagerUITests.testAutomaticVerticalListScrollsAndHorizontalPages`, 17.5 p `HeaderUITests.testAHeaderButtonWorksAtPartialHeightAndHidesAtZero`.
  - 18.5: `SheetUITests` Y1–Y5 (item 10) fail with identical numbers on base a82f144: no regression.

## Done (2026-11-07)
- dc4892e: docs commit on `claude/integ-wave-2-b2` (handoff INTEG-s2.md, Orchestration last-updated / totals / log row, STATE).
- main fast-forwarded a82f144 → dc4892e in the main checkout. Not pushed; no branch deleted.
- `claude/picker-hitview-spike` not merged: it waits for the user's decision on PICKER-s1.
