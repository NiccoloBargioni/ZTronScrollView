# HDRSHEET-s1 (D94, renumbered from D92): the header swallows a sheet's drag by default

From the user, in the FIRSTLAYOUT-s2 session: "make it a viewmodifier: default header swallows the drag. Must be consistent across all devices."

The work is on branch `claude/practical-maxwell-f7f562`: 3107636 (code, tests, demo), 50b78de (docs) and f12c0d9 (renumber D92 → D94; REFDELAY-s1 took D92 and D93 first) and 68e0822 (the push gate). It is not pushed or merged.

- API: `View.ztronScrollHeaderSwallowsSheetDrag(_ swallows: Bool = true)`, an environment value defaulting to `true`.
- Mechanism: `SheetHeaderRoom` in `Gesture/UIKit/SheetProxyCore.swift`, part of D87's (d) proxy core. It gives the proxy 10 000 pt of top inset, and past our edge the offset follows our rubber band. S3 (the shell) wires it, so it is not live in the library yet.
- Measured with the demo proxy on 17.5 / 18.5 / 27.0:
  - swallow passed 10/10 on each OS;
  - `false` passed 8/8 and equals native;
  - without the proxy, 18.5 still shares the drag (D46), so consistency needs (d).
- Details: `docs/progress/HDRSHEET-s1.md` and `docs/design/SHEET-parity.md` §13.
- The user amended D94: once the header is collapsed, a push up expands the sheet (the push gate, in the proxy pan's `shouldBegin`). Swallow passed 12/12 with W4 and W5 on 17.5, 18.5 and 27.0; the sheet's way stays native.
