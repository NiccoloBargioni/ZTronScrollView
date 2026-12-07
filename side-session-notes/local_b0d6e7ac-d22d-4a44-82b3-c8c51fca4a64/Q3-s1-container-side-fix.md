# Q3-s1: container-side fix for spike Q3 (iOS 17.5), 2026-10-21
Branch `claude/spike-q3-descendant-simultaneous`, commit be292d7 (spike app and docs only; ScrollArbitration API and library untouched).
- Below 18 the pager grants simultaneity to recognizers inside the touched page (`other.view?.isDescendant(of: page)`) and,
  when its pan begins, cancels them (`isEnabled = false; true`). Q3 = YES: all 7 ArbitrationSpikeUITests green on 17.5
  (final clean run 7/7).
- Simultaneity ALONE is not enough: the page's DragGesture keeps tracking (pAfter 9-10), and a container-owned drag that
  starts on a Button pages AND fires the Button (2/2 runs). Hence the cancel step.
- ZTronPages can adopt it on 15-17 only with its own UIScrollView pager subclass. Today it uses UIPageViewController,
  whose private scroll view owns the pan delegate, and the 18+ name rule has the same precondition.
- Not measured: 15/16, device, a real ZTronScrollView page in a UIKit pager. The demo PagerUITests pager is SwiftUI
  (PagerScreen.swift), so this rule does not touch testPagerArbitration.
Details: docs/design/MC-contract.md §6 note E addendum; docs/progress/Q3-s1.md.
