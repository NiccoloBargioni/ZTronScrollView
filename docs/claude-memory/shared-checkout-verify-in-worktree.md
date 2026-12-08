---
name: shared-checkout-verify-in-worktree
description: Side sessions edit the main checkout at the same time; verify in a clean worktree and commit only your own hunks
metadata:
  node_type: memory
  type: project
  originSessionId: 76f05290-bb34-439f-936f-af89f0e4490e
  modified: 2026-10-20T02:02:54.353Z
---

Several side sessions (builders, debugger, nested demo, orchestrator) work in /Users/admin/Documents/ZTronScrollView at once, each with uncommitted edits in shared files (ZTronScrollState.swift, PanCoordinator.swift, Orchestration.md). A full unit run there compiles their half-done edits: during M8b-1 it showed 64 pinch / nested failures that were not from that change.

**Why:** the user's ZTronTesting app compiles main live and the lead wants every commit green, but a shared tree is never a clean baseline.

**How to apply:** `git worktree add --detach <scratchpad>/wt HEAD`, apply only your hunks there (filter `git diff -U0 HEAD -- file`, renumber the new-side starts, `git apply --unidiff-zero`), copy your new files, run `scripts/test.sh` with its own `-derivedDataPath`, then stage the same hunks in main with `git apply --cached` (never `git add` a shared file wholesale) and compare the staged blobs with the tested files. Remove the worktree afterwards. Swift `Task`s and GCD `DispatchQueue.main.asyncAfter` timers do not run inside `pump()` / `RunLoop.run` (the test is a main-queue job, the main queue is serial): make such tests `async` and suspend with `await Task.yield()` or `try? await Task.sleep(nanoseconds:)` (a hosted SwiftUI test that waits for the refresh beat did exactly that, USER-s6). See [[user-italian-ultracode-resume]] for how the user starts sessions.
