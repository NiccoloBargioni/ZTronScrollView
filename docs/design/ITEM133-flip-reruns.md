# Item 133 · `PickerAbsorbModifierTests.switchingAtRunTime…` re-runs the content body on 27.0 alone (design, ITEM134-s0, 2026-12-19)

Status: design, not built; nothing was run for it. Owner: the PICKER-s4 line (S1's test), on `claude/clever-gates-ecddbc` or any
branch above `claude/picker-s4`. Line numbers are the item 132 branch's (b544e9c). The handoff `docs/progress/wheel_picker_fixes_handoff.md`
lists this red beside the merge; it also aborts `scripts/coverage-uikit.sh --run`.

## 1. The item

`Orchestration.md` item 133 (`claude/clever-gates-ecddbc`, ITEM130-s1, 2026-12-18): alone on a 27.0 simulator,
`PickerAbsorbModifierTests.switchingAtRunTimeKeepsTheContentsStateAndRunsNoContentBody` reports content bodies 3 → 4 to 7 across
the test's four modifier flips; at D118's base e7b69ed in 7 of 9 runs, at the D119 commits in every run alone; green in the branch's
full suite and its first coverage run. No view of the slider route changed in D119, and the base fails alike, so it is not D119's.

The runs (`docs/progress/ITEM130-s1-data/readouts/picker-absorb-runs.txt`, 23 fresh processes): 21 red, 2 green. In 17 of the red
runs both arguments (`explicit` true and false) report 3 → 7, one extra body per flip; the other four stop part-way (3 → 4, 5 or 6)
or fail for one argument only. Only the bodies assertion fails: the identity assertion (`appears == 1`, the `@State` mark kept) passes.

## 2. What the test and the library do at a flip

- The test (`Tests/ZTronScrollViewTests/PickerDeclineTests.swift:571-632`): `Flipping` rebuilds `ZTronScrollView(.vertical, state:) {
  FlipContent() }` with `.ztronScrollPickersAbsorbDrags(…)` or the environment value itself; `FlipContent` is input-free with a
  `@State` mark (byte-identical on every rebuild, by design: a `UUID()` would re-run). Four flips, `pump(0.15)` each; the oracle is
  zero extra content bodies, one appearance, the mark kept. The suite is `.serialized, .claimHooks`; the preferred path only.
- The library: `ZTronScrollView.init` stores `content()` (`ZTronScrollView.swift:23`); `PanGestureAdapter.body` resolves the setting
  per body (`PickerProbeMode.resolve`, `PanGestureAdapter.swift:75-76`) and `UIKitObserverAttach` keeps a constant structure: the
  background is always there, only its contents follow the probe mode (`PanGestureAdapter.swift:547-565`, `PickerProbeHost` under
  `.id(probe)`). That is S1's fix for gap 6 of `PICKER-default-on.md` §3, and the passing identity assertion shows it holds.

## 3. Evidence and the likely cause

The signature matches a measured SwiftUI behaviour, not a ZTron change:

- D43 / ERASE-s2 and SHEET-s6 (`SheetYieldTests.swift:383-387`, `docs/claude-memory/swiftui-first-seen-type-byte-compare.md`):
  while SwiftUI has only just met a view type it re-runs that view's body on every update of its parent, for any environment key,
  until some seconds into the process; the cut-off falls at a different point in each run (2–4 s in). A `@State`-holding content
  under plain environment flips showed exactly one body per flip, then none.
- Alone, the test is the process's first and only work, and its four flips (≈ 0.6 s of pumps after a cold host) fall inside that
  window: one extra body per flip, 3 → 7. A cut-off that lands mid-test gives 3 → 4, 5 or 6. In the full suite the process is warm,
  so the type is settled: green. The base commit fails alike: nothing on the branch caused it.
- Ruled out by the readouts: a structural flip (the identity assertion would fail; it does not); D42's per-frame leaf re-run (that
  is every frame, not once per flip).

Not yet ruled out, and §4 tells them apart: a first-seen wrapper value in the library that compares unequal across flips (T10's
`HeaderSpec` case, fixed by a box), or the probe route's asynchronous attach writing an environment value the content reads. Either
would be a library defect with its own fix (§5.2); neither matches "green in the full suite" as well as the window does.

## 4. Step 1: confirm (27.0, the suite alone, five fresh processes each)

1. `Self._printChanges()` as the first line of `FlipContent.body` (scratch, DEBUG). The window prints `@self` noise with no named
   dependency; a library writer prints the environment key or the changed property.
2. A native twin in the same rig: the same `FlipContent` inside SwiftUI's `ScrollView`, under the same four flips of
   `.environment(\.ztronPickersAbsorbDrags, …)` (an unrelated key for native). The same one body per flip confirms the window.
3. The timing proof: host `Flipping` on a throw-away window and flip it until a round of four flips adds no body, then run the real
   measurement. Green across five processes confirms, and is the fix's shape.

## 5. The fix

### 5.1 If §4 confirms the window: the test warms the type (D43's method, oracle unchanged)

As `SheetYieldTests.flagCostsNothingBeyondAnyKey` (`SheetYieldTests.swift:407-432`): before the measured run, host `Flipping` on
throw-away windows and run the four flips until one round costs the content nothing (bounded, about 20 rounds); then the measured
run on a fresh window with today's assertions as they are: zero extra bodies, `appears == 1`, the marks kept. The oracle does not
change (the user's rule: a changed oracle must equal native; this one is unchanged). If the bound is hit the test stays red, and that
is then a real defect. One warm-up per argument keeps the two cases independent; `FlipContent` can take a `Tag` generic per argument
as `FirstUseContent<Tag>` does, so each case meets a fresh type and the warm-up is the same for both.

Also: the sibling in `PickerDeclineTests` that went red once (ITEM130-s1; find it in the gate readouts): if it asserts a body count on
a `@State` content under a flip, the same warm-up; otherwise leave it.

### 5.2 If §4 names a writer: fix the library, the test stays

- An environment key written by the probe's attach (scope, hub) that changes under a flip: the writer must hold its value across
  flips (the scope and the hub are per tree position and must not follow the mode).
- A wrapper value that compares unequal (padding, a closure, an enum with payload): box it behind one reference, as `HeaderSpecBox`
  did for T10.

### 5.3 The coverage gate

`scripts/coverage-uikit.sh --run` aborts on a red unit run; with the test green it runs through. The script is not changed here
(ITEM130-s1 used a scratch copy that reports instead of aborting; making that the script's behaviour is a separate choice).

## 6. Tests and gate

- `PickerAbsorbModifierTests` alone on 27.0, five fresh processes (`scripts/test.sh -only-testing:ZTronScrollViewTests/PickerAbsorbModifierTests`,
  not `-test-iterations`: they do not repeat Swift Testing tests), then in the full unit suite; 17.5 one run.
- `scripts/coverage-uikit.sh --run` through, with PICKER-s4's list of suites.
- Nothing else is touched for 5.1. For 5.2 the touched file's own suite and, if it is under `Gesture/UIKit/`, its 100 % coverage.

## 7. Notes

`ContentGatePulseTests.thePulseDrops…` (27.0, 1 run in 3 alone, on the base too) and `ChromeLeafTests` under load are listed next to
item 133 in the handoff. They may share the window; they are not this item. If §4's `_printChanges` run is cheap to repeat on the
first, do it and record the answer in that test's item.
