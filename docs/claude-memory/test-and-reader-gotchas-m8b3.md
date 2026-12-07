---
name: test-and-reader-gotchas-m8b3
description: Swift Testing / SwiftUI traps met in M8b-s3: Int literal sums in #expect, async tests vs global counters, readers with empty content never update
metadata:
  type: feedback
  modified: 2026-11-17T14:42:17.480Z
---

Three traps that cost runs in M8b-s3 (scaling header, 2026-10-25):

1. `#expect(x == 62 + 240)` with `x: CGFloat` printed `302.0` vs `302` and FAILED: the literal sum was evaluated as Int inside the macro. Write the constant (`== 302`) in expectations.
2. An `async` test (needed when the code under test hops with `DispatchQueue.main.async`, see [[shared-checkout-verify-in-worktree]]) suspends and lets other suites run on the main actor; they call `ZTronRenderCounters.reset()`, so global counters read across an `await` are flaky in a full run (17.5 full suite: 2 failures, alone green). Worse, the async test's hosted window keeps rendering during OTHER suites' `pump`s and breaks their counters (ChromeLeafTests 25 vs 20). Prefer deferring library work with `RunLoop.main.perform(inModes: [.common])` (a nested run loop / `pump` drains it) so the test can stay synchronous; synchronous tests are atomic (`pump` cannot run other suites' jobs).
2b. (UIKITPAN-s5, 2026-11-17) The body is atomic, the suite's `init()` → body gap is NOT: Swift Testing suspends between them, so another suite's `init()` runs in between. Suites that set conflicting process-wide hooks in `init()` (`ControlClaimRoutePolicy.override` `.anchor` vs `.sheetCheck`) flip each other's: 18.5 built route A's leaf in an anchor test. Fix in the repo: the `.claimHooks` suite trait (`Tests/ZTronScrollViewTests/ClaimHooksTrait.swift`, a `TestScoping` FIFO gate held per suite, restores the hooks after it); give any new suite that sets those hooks the trait.
3. `ZTronScrollReader` whose content is EMPTY at its first render (`{ v in if let v { … } }` with v nil) never updates: SwiftUI does not instantiate the `.background(ReaderProbe)` of an empty view. Deliver a non-optional value (the header reader returns an all-zero geometry) or host the probe elsewhere.

**Why:** each looked like a library bug and took a debug run to tell apart.
**How to apply:** check these three before debugging a reader that never updates or a counter assertion that fails only in the full suite.
