---
name: m1-mac-ios15-16-lane
description: The user has a second Mac (M1) that runs the iOS 15.0 and 16.0 simulator runtimes; plan to use it as a remote verification lane
metadata:
  node_type: memory
  type: project
  originSessionId: d65ceda0-af75-476a-a14f-6da695c85c10
  modified: 2026-11-02T11:15:55.592Z
---

The user has an M1 Mac that can run the iOS 15.0 and 16.0 simulator runtimes (said 2026-11-02). This Mac (macOS 27,
Xcode 27.0) cannot, so until then the 15-16 path was only tested as "forced" (27.0 + -ZTronForceAllFallbacks).

Plan proposed 2026-11-02 (pending the user's setup): the M1 is a read-only measurement lane: a session there over a saved SSH
connection (none saved yet; the user adds it in Claude desktop), on a pinned commit, running build, unit and UI suites, and the seam lab on
15.0 and 16.0. It reports to the lead; fixes stay on this Mac (one writer per branch). It needs no `ztron-ui-lane.lock` (that lock
covers this Mac only). The code reaches it through GitHub: the user OK'd pushing `claude/cool-stonebraker-0015c9` to origin (first push 127e064, 2026-11-02; branch only, never main).
Open: the M1's macOS/Xcode versions. Building with Xcode 16.x / Swift 6.0 relies on D3 (newer-SDK symbols behind `#if compiler`),
which no one has tried yet. Related: [[content-wrapper-body-reruns]] (iOS 15.0 sim needs macOS <= 14), [[feedback-no-animation-skips]].
