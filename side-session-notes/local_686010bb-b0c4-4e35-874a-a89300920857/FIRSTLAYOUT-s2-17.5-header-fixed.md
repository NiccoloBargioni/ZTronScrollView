# FIRSTLAYOUT-s2: the 17.5 sheet's collapsed scaling header is fixed (D90)

- Branch `claude/practical-maxwell-f7f562`, not pushed or merged. The fix is in 2e4cbc5; tests and docs are in 8906cf2 and 565f901. SHEET-s5
  (7b6717e, 9c32495) is merged in.
- Handoff: `docs/progress/FIRSTLAYOUT-s2.md`. Data: `docs/progress/FIRSTLAYOUT-s2-sheetp.txt`.
- D90 is taken; the next free number is D91.

Root cause: a 17.5 `.sheet` first reports a **72 × 0** viewport. `applyViewport`'s pre-layout branch recorded the header's 240 pt
`adjustedContentInset.top` there but left the offset at 0. The first real layout (393 × 409.7, bottom safe area 34) then saw 0 as
"not at the start edge" and kept it, so the header opened collapsed (0 / 64). 18.5 delivers large-first; 27.0 delivers the selected
detent first.

Fix: the pre-layout branch now applies the start-edge rule to an inset change (`ResizeMath.startEdge`): no clamp, no anchor, the
offset only (S4). Rotation and resize (S7) are untouched.

Coverage:
- `PreLayoutInsetTests`: 6 tests × 2 OS paths. Four of the five state tests fail on the pre-fix tree.
- `SheetRowsUITests` H5 and H6 (strict at rest) are new.
- Unit: 828 on 17.5 and 27.0. 27.0's single red, a ChromeLeaf frame count at load ~800, passed alone.
- H1–H6 were green on 17.5, 18.5 and 27.0 for ours, proxy and native.
- With the proxy, H1–H4 equal native by movement on all three OSes.
- Ours without the proxy still differs on H1 and H3 (stretch), and on H4 for 18.5 (D46). Those are D87 rows, not first layout.

For S2 or S3 merges: only `ZTronScrollState.swift` (the pre-layout branch), `ResizeMath.swift` (one new function) and the new test file
touch library code and tests. The demo changes extend SHEET-s5's `SheetScreen.swift`, `SheetS1Probes.swift` and
`SheetParityUITests.swift` (the DEBUG `-ZTronSheetEvents` readout, H5 and H6).
