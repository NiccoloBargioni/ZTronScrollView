---
name: cost-measurement-harness-facts
description: "Traps in the A9 (b′) per-frame cost batches (cost6-V, d100-ui2, 2026-11-17)"
metadata:
  node_type: memory
  type: project
  originSessionId: d65ceda0-af75-476a-a14f-6da695c85c10
  modified: 2026-11-17T12:14:32.600Z
---

Facts from the round-6 cost batches. Their write-up is §18 of the side-session note `m8b-s8-resume/d76-magnified.md`.

**Simulator boot bias.** In batches that started within 5 min of a simulator boot, the first run was the candidate's dearest or second-dearest start frame of 17 (7.25 / 7.35 / 6.06 ms). In batches that did not follow a boot, the same run ranked 5th, 9th and 16th. §18.7 item 2 proposes one discarded warm-up rep; that change is the user's call. Waiting 5 min after a boot is plain hygiene.

**Per-batch p95 over 17 reps is the maximum,** so one run decides it. On 17.5 both ZTron and native have heavy start-frame tails: native's r0 median is 7.3–9.7 ms, with runs up to 16.2 ms. §18.7 item 4 proposes pooling two batches, where p95 becomes the second-largest of 33–34 values.

**Native's r0 drifts between batches,** by up to ±1 ms on the same lane. A "costs what the tip costs" claim therefore needs the tip as a config inside the same interleaved batch (§18.7 item 1). Comparing across days cannot separate a change from drift.

**Any `UIViewRepresentable` in an animated SwiftUI subtree turns SwiftUI's AsyncRenderer off** for the whole animation. This costs +0.4–0.6 ms per frame, and +1.1–2.1 ms at r1–r2 for the D76 engine's probes. Confirmed by `sample`: the off path has an AsyncRenderer thread, and any probe build has none.

**XCUITest turns accessibility on in the app under test,** and the state is the same for every config on one OS, so paired runs share it. Cost simulators were set to `ApplicationAccessibilityEnabled 0`.

**Swift trap for scratch switches.** `return  // comment` followed by a statement compiles as `return <next expression>`. A "guard off" build was silently still guard-on; only the compiler warning revealed it. Write `return;`.

**Why:** each of these turned PASS into FAIL, or the reverse, in round 6.

**How to apply:**
- Put the tip in every fold-candidate batch.
- Start rep 1 at least 5 min after a boot.
- Report r0 per batch.
- Read single-run p95 fails on 17.5 against CPU time vs off-CPU time before calling a regression.
- Keep UIKit probes out of animated subtrees unless that cost is the thing being measured.

See [[feedback-parity-without-appeal]] for the cost bar and [[shared-simulators-use-private-clones]] for the lanes.
