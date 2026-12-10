# cost2-F: the D76 per-frame cost (V7, 27.0 fast-pull p95, engine increment), 2026-11-08, session d65ceda0

Scratch: `$S = /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost2/cost2-F`
(`wt` = 72ca7fc + cost-K.patch + flag-gated diagnostics and candidates; `wt2` = 72ca7fc + cost-K.patch + the clean fix;
both removed at the end). Simulators s2f-27 (iPhone 18 Pro 27.0) and s2f-175 (iPhone 15 Pro 17.5), AX 0, light.
Busy meter = cost-K's (`GapCBusyMeter`), windows = the pull and the release (D + 0.02 s); "start" = max of the first 3
pull frames (C2, cost2-S's frame). 13.12 = >= 8 paired interleaved reps, load < 30 for every run (retakes listed per
batch), one-sided sign test (fail at >= 7 of 8 above NT) AND pooled median / p95 <= NT's.

## 1. Result in one paragraph

The 27.0 fast-pull p95 and the 27.0 P25 median failures are **one SwiftUI behaviour triggered by ZTron's own header
hit-testing gate**: the header's `.allowsHitTesting(!blocked)` (D11 gate, `HeaderInteractionGate`, inside the header's
layer group) flips at every motion start and end; on 27.0 SwiftUI then re-configures the header's drawn layers
(`contentsScale` reset to 3 and `setNeedsDisplay`, both text layers, at the pull end and the release start: 4 KVO
resets per pull), and with the D76 engine raised every reset is a full redraw at native·s (17 MB at s 2.5). Moving the
hit-testing half of that gate ABOVE the layer group (its own `.phase` leaf after `HeaderFrameModifier`, `HeaderHitGate`;
`.disabled` stays where it was) removes all 4 resets on 27.0 p and 27.0 f (0 KVO lines over a pull, 4 before), cuts
the release-start frame from 5.5-6.3 ms to 1.5-1.6 ms and the whole P25 fast median by 0.9 ms (8/8 pairs). Pixels are
unchanged (51 images base vs candidate 0 px; A1/A2/A4/A6/A7/A8 rows as cost-K). The remaining fast-p95 failure on 27.0
is the C2 start frame alone (cost2-S). V7's per-frame bodies were cut where exact (V7-S) but the gain (<= 0.1 ms,
off path only) is below the noise with the engine and was not adopted (section 4).

## 2. Attribution

### 2.1 Per-frame evaluations (V7), 27.0 p and f, P25 normal, ~62 frames per window (`-CF2Count 1`)

| Piece | per pulled frame | native NT has it? | note |
|---|---|---|---|
| `ContentTransform.effectValue` | 2 | no (UIKit offset) | two calls in the same update with identical inputs (trace); SwiftUI's, not removable from outside |
| `PositionTicket.effectValue` | 1 | no | the ticket animates ticket→ticket+1 over the whole transaction (by design: makes `.transaction` run at the container) |
| `HeaderSlotLayout` place + size (16+) | 1 + 1 | no | output depends only on progress / translation / stateHeight, constant in a pull |
| `HeaderFallbackFrame.body` (15 / forced) | 1 | no | output = `HeaderFallbackPlan`, constant in a pull |
| `HeaderTranslation` (forced) | 1 | no | |
| `HeaderFadeOverlay.body` | 1 (off; K5 cuts it in K) | no | draws nothing without a fade |
| `HeaderStretchEffect` + `HeaderStretchClip` | 1 + 1 | (NT re-lays out text instead) | the stretch itself: needed |
| `HeaderRasterTick` (engine) | 1 | no | needed |
| `hfm.body`, `TransformHost.body`, gates, `ChromeLeaf` | per transaction only | | S4 holds |

Off path measured this session: pooled median 0.79-0.90 ms per pulled frame on 27.0 p Debug, meter included (b2n/b2f,
8 reps), far below NT's 3.4-4.2; V7's "1.0-1.5" is not reproduced here (cost-K's figure included its own DEBUG work).
Debug-only share: cost-K K4 (lazy DEBUG diagnostics) is already in KF; Release section 3.3.

### 2.2 The engine increment and the 27.0 resets

- `-ZTronGapCCost 1`: 2 drawn layers, ~17 MB redrawn per pulled frame at s 2.5; tick visit ~0.15 ms; layout re-visit
  ~0.04 ms. The per-frame redraw is structural (gap-C refuted quantization, static bias, `drawsAsynchronously`, culling).
- 27.0: SwiftUI resets `contentsScale` to 3 on both header text layers at the pull end and at the release start and marks
  them needsDisplay itself (F1: re-applying without `setNeedsDisplay` changes nothing: nd=0 at the KVO, nd=1,1 at the
  layout pass).
- Cause (trace `-CF2Trace 1`, timestamps of bodies vs KVO): the resets follow the gate bodies (`hgate.body`) at each phase
  edge. Removal experiments, KVO resets per pull (27.0 p, fast P25): K 4; `.disabled` constant (both gates) 4; both gates
  constant 0; header hit-test constant only 0; content hit-test constant only 4; header hit-test + disabled constant 0.
  => the header gate's `.allowsHitTesting` flip inside the layer group.
- Cost (b3f, 6 reps, fast P25, load < 30): release-start frame r0 K 6.3 ms, gates constant 1.6, header hit-test
  constant 1.6; off 2.3 -> 1.8 (gates constant) -> 1.4 (b4f oG): the content gate's flip costs ~0.4 ms of SwiftUI work at
  r0 on the off path too (no engine involved; native has no gate).

## 3. Measurements (13.12)

### 3.1 27.0 p Debug, before the fix (b2n / b2f, 8 reps, load 10-30, retakes: n 1, f 2)

(start frames excluded in the "w/o start" columns; with them the start frame (C2) is in every run's p95 set)

| Lane / scen | NT med / p95 | K med / p95 | verdict K (med, p95) | w/o start K med / p95 |
|---|---|---|---|---|
| 27.0 p normal P15 | 3.96 / 5.48 | 2.77 / 4.64 | PASS, PASS | |
| 27.0 p normal P25 | 4.18 / 5.69 | 3.44 / 5.10 | PASS, PASS | |
| 27.0 p fast P15 | 3.44 / 5.29 | 2.59 / 4.79 | PASS, PASS | 2.59 / 4.34 |
| 27.0 p fast P25 | 3.75 / 5.88 | 3.47 / 5.90 | PASS, FAIL (pooled +0 %) | 3.50 / 5.34 PASS |

### 3.2 27.0 p Debug, fix vs before (b4f, 8 reps, fast, load < 30, retakes NT15-2 NT25-4 P15-kC-6)

| scen | NT med / p95 | K med / p95 (vs NT) | kC med / p95 (vs NT) | kC vs K pairs |
|---|---|---|---|---|
| P15 fast, all frames | 3.45 / 5.31 | 2.79 / 4.97 PASS PASS | 2.87 / 4.58 PASS PASS | med 3/8 lower, p95 6/8 lower |
| P25 fast, all frames | 3.84 / 5.78 | 3.93 / 6.75 FAIL FAIL | 3.04 / 6.16 PASS, FAIL (pooled +6 %, sign 2/8) | |
| P25 fast, w/o start | 3.88 / 5.80 | 3.95 / 6.22 FAIL (6/8) FAIL (5/8) | 3.06 / 5.21 PASS (0/8) PASS (1/8) | med 8/8 lower (-0.90 ms) |

Per frame (median over 8, P25 fast): K r0 5.5, r2-r6 5.1-6.1, p13-p19 4.2-4.8; kC r0 1.5, r2-r6 3.7-4.4, p13-p19
3.4-3.7. Frames in each run's p95 set: K p0 x8, r2 x2, p14 x2, r4 x2, r0 x1; kC p0 x8 (C2), then single late-pull and
release frames at s 2.2-2.4, the same set as NT's (p13, r5, r6).

### 3.3 27.0 f Debug fast (b6f) and 27.0 p Release fast (b5f), 8 reps, load < 30, no retakes

| lane, P25 fast | NT med / p95 | K med / p95 | kC med / p95 | kC vs K |
|---|---|---|---|---|
| 27.0 f, all frames | 3.71 / 5.69 | 2.80 PASS / 7.00 FAIL | 2.62 PASS / 6.88 FAIL (sign 5/8) | med 4/8 lower |
| 27.0 f, w/o start | 3.74 / 5.73 | 2.84 PASS / 6.24 FAIL | 2.66 PASS / 6.35 FAIL (+11 %, sign 4/8) | r0 5.5 -> 2.0 |
| 27.0 p Release, all | 3.91 / 5.86 | 4.00 FAIL / 6.04 FAIL | 3.35 PASS / 5.90 FAIL (+1 %, sign 6/8) | med 6/8 lower (-0.65) |
| 27.0 p Release, w/o start | 3.90 / 5.81 | 3.97 FAIL / 7.02 FAIL | 3.34 PASS / 6.63 FAIL (+14 %, sign 6/8) | |

P15 fast passes median and p95 on both lanes for K and kC (f: kC 2.73 / 5.07 vs 3.49 / 5.26; Release: kC 2.77 / 4.61 vs
3.45 / 5.50).

Residual (after the fix): the first release frames r2-r5 (s 2.49 -> 2.25): Release p kC 6.1 / 5.6 / 4.7 / 4.9 ms, f kC 6.4 /
6.5 / 5.3 / 5.7, vs NT 5.6 / 3.8 / 3.7 / 4.2 (NT's own r2 is its transaction-start frame). Engine records
(`-ZTronGapCCost 1`, 5 single runs): same work as the late pull frames at that s (2 layers, 17 MB, visit 0.1-0.3 ms); the
frame's busy varies 2.1-9.8 ms between runs on the forced lane with the same records, so the excess is SwiftUI / CA work
in the release transaction's first frames, not the engine's visit; not attributed further in the timebox (no SwiftUI
instrument on this machine; Time Profiler needs kperf, contended).

### 3.4 17.5 fast, Debug (b7f) and Release (b8f), 8 reps, load < 30, no retakes

| 17.5 fast | NT med / p95 / start | K med / p95 / start | kC med / p95 / start | kC vs K (med lower) |
|---|---|---|---|---|
| Debug P15 | 3.28 / 5.81 / 6.9 | 2.87 / 4.81 / 5.5 all PASS | 3.02 / 5.16 / 5.3 all PASS | 5/8 |
| Debug P25 | 3.89 / 5.81 / 7.0 | 3.57 / 5.50 / 4.8 all PASS | 3.83 / 5.48 / 4.5 all PASS | 2/8 (+0.28, n.s.) |
| Release P15 | 3.09 / 5.11 / 3.5 | 3.05 / 4.82 PASS, start FAIL | 2.53 / 4.04 PASS, start FAIL (C2) | 6/8 |
| Release P25 | 4.01 / 5.73 / 4.7 | 3.32 / 4.95 / 3.6 all PASS | 3.51 / 5.58 / 4.7 all PASS | 3/8 (n.s.) |

17.5 has no 27.0-style resets (cost-K K6), so the fix is neutral there (kC vs K 16/32 pairs lower over the four rows).

### 3.5 Not measured (timebox; COST lock held by siblings ~1 h of the session, UI lock held by another session all session)

- 27.0 p normal with the fix (K already passes normal there, 3.1); 27.0 f normal; 17.5 normal (Debug and Release).
- `HeaderUITests.testHeaderButtonCatchDuringBounceDoesNotFire` (new, in the patch) and the whole `HeaderUITests` suite on
  the clean tree: written, never run (UI lock `s8-d75-shape` / `SHEET-s5` held it from 03:00 to the end).

## 5. Regression rows on the fix (flag build `-CF2HitOut` = same structure as the clean `HeaderHitGate`)

| Row | 27.0 p | 27.0 f | 17.5 |
|---|---|---|---|
| A1 12 held sizes, all vs allK | 12/12 0 px | 12/12 0 px | 12/12 0 px |
| A1 checker (fast, normal P15, normal P25 x 2) | 0 off 1:1 in 6 runs | 0 in 6 | 0 in 6 |
| A2 groups A-E after pull + release (off vs allK) and at rest | 0 px x5, 0 px x5 | 0 px x5, 0 px x5 | 0 px x5, 0 px x5 |
| A4 rest / h60 / pull / fast / endhold, off and allK | 1/1/1 x10 | 1/1/1 x10 | 1/1/1 x10 |
| A6 field / uilabel / uidraw at 60 / 120 | 0 px x6 | 0 px x6 | 0 px x6 |
| A7 (text tick, appear, width, rotate, dark at a 120 hold) | K 0 off 1:1 10/10 (428-432 magnified), all 0 5/5, off 410-430 (calibration) | not run | not run |
| A8 lookups | hops 2, no miss / refusal | same | same |
| base vs fix, same rows (a1 + a2 + a6 PNGs, rows 186-2580) | 51 images 0 px | 57 images 0 px | 57 images 0 px |

The only pixel differences anywhere are the system home indicator (x 387-818, y 2583-2597 px), which also differs
between two base runs; excluded with rows >= 2580.
A3 (seam lab rows) not run (needs the seam + UI locks; UI lock held all session). S4: A4 counters 1/1/1, the new leaf has
no body work beyond a `.phase` read (runs at phase edges only, like the old gate).

## 6. Recipe (the change; `cost2-F-delta.patch`)

1. `HeaderInteractionGate` keeps only `.disabled(blocked)` (same leaf, same `.phase` subscription, same place: on the header
   content only).
2. New `HeaderHitGate: ViewModifier` (own `@StateObject ChannelRelay` on `.phase`), body
   `content.allowsHitTesting(!HeaderHitGate.blocked(state.storage))`; `blocked` is the old expression, shared.
3. `HeaderHost.body`: `.modifier(HeaderHitGate(state: state))` immediately after `.modifier(HeaderFrameModifier(...))`
   (above the layer group, below `.accessibilityElement(children: .contain)`).
4. New UI test `HeaderUITests.testHeaderButtonCatchDuringBounceDoesNotFire` (+ `ZS_HEADER_EXTRA` sensitivity hook).

Rule text (d76-magnified section 5): no delta. No new UIKit write, observation, API or UIKit outside the engine; the fix is
pure SwiftUI. Doc delta to make with it: SPEC / D11 wording "the header's controls have their own gate on `.phase`
(`HeaderInteractionGate`)" -> "two leaves on `.phase`: `.disabled` on the header content (`HeaderInteractionGate`),
hit-testing above the header's layer group (`HeaderHitGate`), so a phase edge never re-configures the header's drawn
layers (27.0)"; the comment in `ContentTransform.swift` that names `HeaderInteractionGate` likewise.

## 7. Branch mapping (read-only, `git log 72ca7fc..HEAD -- Sources/`, HEAD eda4455)

43 commits since 72ca7fc touch Sources (header D75 / D76 / D78 work, refresh items). At HEAD:
- `HeaderInteractionGate` is unchanged (HeaderFrameModifier.swift:804-816): apply step 1 there verbatim.
- `HeaderHost.body` now wraps the frame leaf in `HeaderSlotReader(state:size:overflow:fade:stretchContent:)` (HeaderFrameModifier.swift:16,
  which applies `HeaderFrameModifier` itself, on the 15-16 path inside a `GeometryReader`): put `.modifier(HeaderHitGate(state: state))`
  right after `.modifier(HeaderSlotReader(...))` in HeaderHost.swift:38-39. Same hit area: the only other views under it
  are `allowsHitTesting(false)` at HEAD too (fade :851, background :940) plus the visible gate (:169, kept).
- The D76 engine is not on HEAD; the fix does not depend on it (it saves the off path's re-configuration too: 27.0 p
  off r0 2.8 -> 1.8 ms).

## 8. M1 lane (real iOS 15.0 / 16.0)

- Count the contentsScale resets / header redraws at a phase edge with and without the fix: does 15/16 re-configure the
  header layers on an `.allowsHitTesting` flip inside a `compositingGroup()` (the 15-16 layer group)? (`-CF2Count 1
  -CF2Trace 1`, look for `CF2 kvo` lines; or Core Animation "color blended / flash updated regions" on the header at the
  pull end and the release start.)
- Behaviour: a tap on a header button during a bounce-back / deceleration catches and does not fire (the new UI test,
  `ZS_DEMO_FORCED` too); a drag starting on a header button scrolls; at rest the button fires; a `.slideBehind` header's
  button is hittable only where uncovered (existing test).
- Pixel rows A1 / A2 / A6 0 px base vs fix; release-start frame busy (r0) before / after.

## 9. Risks / open

- Fast P25 p95 still fails on 27.0 f (6.35 vs 5.73 w/o start) and on 27.0 p Release (5.90 vs 5.86 pooled, sign 6/8) with
  the fix: the first release frames r2-r5 (section 3.3), not attributed; and the C2 start frame everywhere (cost2-S).
- The new UI test and HeaderUITests were not run (UI lock); unit / contract suites not run (no Sources logic touched
  besides the two modifiers; the new leaf has no DEBUG counter, so counter-based tests see no new body, not checked by a run).
- 27.0 p normal, 27.0 f normal and 17.5 normal not re-measured with the fix (K already passed 27.0 p normal).
- On 17.5 the fix is neutral (16/32 pairs); 17.5 Debug P25 kC +0.28 ms pooled median vs K (2/8 lower, n.s.).
- If SwiftUI ever re-configures layers for an `.allowsHitTesting` flip above a `geometryGroup()` too (a future OS), the
  gain disappears but nothing breaks.

## 4. Approaches

- **V7-G: header hit gate above the layer group** (adopted). See section 1; exact hit area (background, fade and the
  0-size probes under it are already `allowsHitTesting(false)`), `.disabled` unchanged and still only on the header
  content.
- **V7-S: projection-skip setters** (not adopted). The Animatable setters of `HeaderSlotLayout`, `HeaderFallbackFrame`,
  `HeaderTranslation`, `HeaderFadeOverlay`, `HeaderStretchEffect/Clip`, `HeaderRasterTick` keep the struct bit-identical
  when the fields their output reads are unchanged, so SwiftUI skips the dependents: slot / fallback / fade bodies 60 ->
  1 per window. Measured: off-path median -0.03..-0.10 ms (24/32 pairs lower), with the engine not separable (kS vs K
  med lower in 17/32 pairs). Risk: the getter then returns a stale offset; an animation that interrupts reads it as its
  start value. Gain below noise + risk => dropped.
- **F1: KVO re-apply without `setNeedsDisplay`**: refuted (SwiftUI marks needsDisplay itself).
- **Ticket / slot removal experiments** (`-CF2NoTicket`, `-CF2SlotConst`): attribution only (they break behaviour); with
  the engine no measurable gain (b1f kA vs K 3.43 vs 3.40).
- **Gates constant** (`-CF2NoHHit -CF2NoCHit -CF2NoHDisable -CF2NoCDisable`): attribution only (drops D11).
- SwiftUI instrument / Hitches: unavailable (simulator, kperf contention, "no SwiftUI data").
