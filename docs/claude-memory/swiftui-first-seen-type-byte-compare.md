---
name: swiftui-first-seen-type-byte-compare
description: "SwiftUI re-runs a view of a type it has only just met unless its value is byte-identical (padding included); first-use flakes, rebuild-sensitive"
metadata:
  node_type: memory
  type: project
  originSessionId: 96951e18-8854-4cfa-9e31-8944c6201e92
  modified: 2026-11-17T12:14:22.931Z
---

ERASE-s2 (2026-10-21, D43) measured that a view holding a `Binding` re-ran its body on parent evaluations while SwiftUI had only just met the view's type: once per type per test process, so only the first cases or first `-test-iterations` repetition show it. That was on 27.0 (both OS paths) and, rarely, on 17.5. A type compared for a while goes through `Binding`'s own diff and stays at 0. Only the very same `Binding` over a padding-free value fixed it. With 6 padding bytes inside `ZTronRefreshState`, the identical cached binding still failed 11 of 14 fresh processes. The failure rate swung with unrelated rebuilds: a comment edit took it from 1 of 4 runs to 6 of 6. Inferred mechanism: a byte-for-byte compare until the type's comparison layout is ready.

SHEET-s6 debug (2026-11-08, 26.5) saw the same window with a `@State`-holding content and plain environment flips. Early in a process every flip re-ran the content once, for any key, and then nothing for any key. The cut-off fell at a different point in each run, about 2–4 s in. `SheetYieldTests`' "flag ≤ unrelated key" test therefore failed whenever the unrelated run landed after the window. This failed at main 5 of 6. Fix (commit 7524b9f): a `FirstUseContent<Tag>` per case, warmed on throw-away windows until a round costs 0, then both runs are measured on the settled type.

d100-ui2 (2026-11-16, 27.0 forced) hit the same window inside the library. Early environment changes re-ran ScrollContainer, then both header slots, and in some processes HeaderHost, so `header.builder` ran at a rotation (T10). The cause was an inline 176-byte `HeaderSpec` (a closure plus enums with payloads and padding) that compared unequal. The fix boxed it behind one reference (`HeaderSpecBox`, 6f18e00): the slots hold 2 pointers and a flag.

**Why:** the user's standing rule is no body re-runs for unchanged content (SPEC S4). "Once per container evaluation" in ERASE-s1 was this first-use effect, misread as deterministic.

**How to apply:** to measure a re-run, use one view type per case (a generic `View<Tag>`, see `FirstSeenParent<Tag>` in ErasedUserViewTests) and fresh test processes, not iterations. A green run after a rebuild proves little: re-run several fresh processes. Anything the library hands a user view should be the identical value while unchanged, and library-defined value types should have no inner padding (widest stored property first). See [[user-views-outside-per-frame-leaves]] and [[viewmodifier-bare-content-never-evaluated]].
