---
name: user-views-outside-per-frame-leaves
description: Never build a user view inside a per-frame ChromeLeaf; on 27.0 preferred @State/@Binding views re-run every frame. Equatable needs ErasedViewCache.
metadata:
  node_type: memory
  type: project
  originSessionId: fffb9017-6edb-4515-99af-cd7fc6e31a73
  modified: 2026-10-21T16:21:05.092Z
---

ERASE-s1 (2026-10-21, D42) measured that a user view rebuilt inside a per-frame `ChromeLeaf` closure re-ran its body every frame on 27.0's preferred path when it held `@State` or an object-backed `@Binding`, even though nothing about it changed (plain values, input-free views and `.constant` bindings did not). `EquatableView` inside `AnyView` does not gate a body either (17.5, 27.0).

**Why:** the user's standing rule is no unnecessary re-renders of content that does not depend on geometry; SwiftUI's diff of dynamic properties is not reliable across OS versions.

**How to apply:** build user views in the indicator/host body (runs on state changes and container evaluations) and let the leaf reuse that same `AnyView`; route `Equatable` user views through `ErasedViewCache` (`Helpers/ErasedUserView.swift`). Applies to M8b-3 header subviews and M8-4 sticky/parallax. In hosted "parent re-evaluation" tests make the closures capture the changing value: 27.0 skips a child whose closures capture equal values. See [[viewmodifier-bare-content-never-evaluated]] and [[ui-test-harness-gotchas]].
