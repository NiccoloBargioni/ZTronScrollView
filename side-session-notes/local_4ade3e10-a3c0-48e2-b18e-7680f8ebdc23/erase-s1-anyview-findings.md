# ERASE-s1 findings (commit 215c62b on claude/beautiful-dubinsky-9c14c5)

- Only two AnyView sites hold user views: content overlay (cached since M6b) and the custom refresh indicator (fixed, D42).
- Never build a user view inside a per-frame ChromeLeaf closure. On 27.0's preferred path a user view with `@State` or an
  object-backed `@Binding`, rebuilt inside the leaf each frame, re-ran its body every frame even when equal (plain values and
  `.constant` bindings did not). Build the view in the parent indicator body and let the leaf reuse that same AnyView
  (SwiftUI does not diff an identical AnyView). Relevant for M8b-3 header subviews and M8-4 sticky / parallax.
- `Equatable` user views must go through `ErasedViewCache` (Helpers/ErasedUserView.swift); SwiftUI's own Equatable gate does not work
  inside AnyView (17.5, 27.0).
- 27.0 skips re-evaluating a child whose closures capture equal values: a hosted "parent relabel" test with capture-free
  closures never reaches the child on 27.0. Make the test closures capture the changing value (unused).
- zsh: an unquoted `$T` holding several `-only-testing:` flags is ONE argument -> xcodebuild runs 0 tests and reports
  TEST SUCCEEDED. Use an array `"${T[@]}"` and check `Test run with N tests`.
- Open: a binding-holding indicator still re-runs once per container evaluation on 27.0 preferred (Orchestration open 11).
