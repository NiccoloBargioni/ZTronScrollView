---
name: viewmodifier-bare-content-never-evaluated
description: "A SwiftUI ViewModifier whose body only returns `content` (after a side effect or @Environment read) is never evaluated; read environment in a leaf View in a background"
metadata:
  node_type: memory
  type: project
  originSessionId: f8e76c03-fa2f-4f56-89dd-186d7035b62c
  modified: 2026-10-21T08:46:35.855Z
---

`NativeScrollEnabledReader` was `struct …: ViewModifier { @Environment(\.isScrollEnabled) var enabled; func body(content:) { sink(enabled); return content } }`. Its body never ran (DEBUG counter stayed 0 on 27.0; same on 17.5), so `PanCoordinator.nativeScrollEnabled` was always `true` and SwiftUI's `.scrollDisabled` did nothing to a `ZTronScrollView` until DBG-s6 (D38). The same code as a leaf `View` (`.background(Reader { … })`, body returns `Color.clear.frame(width: 0, height: 0)`) ran once and followed every flip. Presumably nothing reads the output of a bare `_ViewModifier_Content`, so the body attribute is never demanded; a body that returns `content.background(...)`/`.onAppear(...)` is evaluated (ArbitrationRegistration, ScrollTargetLayoutModifier are fine).

**Why:** the bridge was never tested end to end (unit tests set `nativeScrollEnabled` by hand), so the dead reader survived for months.

**How to apply:** an environment reader that feeds a cold sink is a leaf `View` in a background (pattern: `TargetEnvironmentCapture`, `NativeIndicatorVisibilityReader`), and its test hosts the real bridge in a `UIHostingController` and flips the modifier (`NativeScrollEnabledTests`). Prove a suspect body runs with a `ZTronRenderCounters.increment` in it before trusting it. See [[ui-test-harness-gotchas]] (a readout that grows resizes the viewport: the "9 pt offset").
