# cost-V: independent skeptic of cost-K (D76 engine cost cut), 2026-11-07, session d65ceda0

Verdict on the spike: **partly**. Its outcome ("target not met") is confirmed on every lane. Most of its numbers
reproduce; four do not (drops at 1 s, the 4 s start frame, "no resets on 17.5", and "K not separable on 17.5 normal").
The cut K (K2 + K4 + K5 + K6) is regression-free on every row re-measured, but it does not bring A9 (b′) within reach:
on 17.5 the engine stays above the paragraph-only native N at the median and p95, and the pull-start frame is above
native on every lane (27.0: C2; 17.5: the engine's first raise). A Release build does not change the picture (17.5).

## 1. Setup

- Worktree `cost-V/wt` at 72ca7fc + `cost-K.patch` (applied on its own; checked identical to gap-V.patch +
  cost-K-delta.patch by tree hash). No source change of my own: `cost-V.patch` = that tree's diff.
- Debug build (own derived data), plus a Release build of the same tree (`-configuration Release`) for 17.5 and 27.0 p.
- Own simulators v-27 (iPhone 18 Pro, 27.0) and v-175 (iPhone 15 Pro, 17.5), one booted at a time, appearance light,
  ApplicationAccessibilityEnabled 0 (read back 0 after boot).
- Meter: the spike's `GapCBusyMeter` (busy per display-link frame, windows = 1 s / 0.3 s after pull start and release
  start; drop = interval > 25 ms in the windows; start = max busy of the first 3 pull frames). Configs per rep,
  interleaved: P25 all, P25 K, N25, P25 off, NT25, P15 all, P15 K, N15, P15 off, NT15 (+ NSV25 on normal Debug).
  K = all + `-ZTronCostFast 1 -ZTronCostLazyDebug 1 -ZTronCostNoFade 1`. Every run's 1-min load at start and end is
  kept; a run with either ≥ 30 is retaken (`vretake.sh`; one retake needed, 17.5 fast P25 off r2). All runs used here:
  load 5–29.
- Pull 1 s after the screen appears (the scenario of 12.5 / 12.13) unless "late" (pull at 4 s).
- Tools: `cost-V-tools.tgz` (vrun / vplane / vretake / vdrops / vmem / vprof / vseamV / rowsA7 + summarizers
  vtable / vcompact / vdropsum / vstores). Tables: `cost-V-tables.tgz`.

## 2. A9 per lane (cut build K, run for run)

(b′) = K's total ≤ native at median, p95 and pull-start frame, run for run. N = native paragraph grown 15→15·s in the
seam lab (title not grown: it is NOT the same visual as the engine's header); NT = standalone native header with both
texts grown (the same visual). Percentages: K / native − 1 per rep.

| Lane | (a) visit+writes K | (b) increment ≤ N | (b′) med ≤ N | (b′) p95 ≤ N | (b′) start ≤ N | (b′) med ≤ NT | (c) drops | (d) stores | (e) after release |
|---|---|---|---|---|---|---|---|---|---|
| 27.0 p normal | P15 med 0.28 p95 0.39 max 1.02 first 0.21; P25 0.19 / 0.37 / 1.25 / 0.24 | 8/8 | P15 2/4 (+7 −13 +2 −6), P25 4/4 (−2 −4 −28 −0) | 4/4, 2/4 | 0/4, 0/4 (K 10.0–15.6 vs N 1.6–4.5) | 2/4, 3/4 | 20 P25 pulls: K 0, off 1, N 0, all 0 | ≤ s²·rest +0.08 % | K +0.70 / +0.74 MB vs N +2.62 / +3.90 |
| 27.0 p fast | — | 5/6 (one N outlier 2.09) | 1/3 (+0 −11 +23), 1/3 (+91 +6 −2) | 1/3, 0/3 (+31 +30 +10) | 0/3, 0/3 | 2/3, 2/3 | 20 P25 pulls: K 2 (both start frame), off 5 (4 runs), N 0, all 1 | — | — |
| 27.0 p late (4 s) | — | 6/6 | 2/3 (−5 −2 +15), 2/3 (−11 +1 −4) | 3/3, 2/3 | 2/3, 1/3 (+18 +79 −35) | 3/3, 2/3 | 0 K | — | — |
| 27.0 f normal | P15 0.24 / 0.38 / 0.57 / 0.23; P25 0.21 / 0.35 / 0.50 / 0.21 | 6/6 | 3/3 (−22 −6 −10), 2/3 (−8 −11 +5) | 3/3, 1/3 (−6 +1 +20) | 0/3, 0/3 | 3/3, 3/3 | 0 K in 6 | ≤ +0.08 % | K +0.57 MB vs N +3.99 |
| 27.0 f fast | — | 6/6 | 2/3 (−26 −7 +19), 2/3 (−9 +1 −16) | 1/3, 0/3 (+62 +34 +5) | 1/3, 1/3 | 2/3, 3/3 | K 1 of 6 runs (start) | — | — |
| 17.5 normal | P15 0.33 / 0.47 / 0.82 / 0.82; P25 0.29 / 0.45 / 0.81 / 0.59 | 7/8 (one N outlier 2.03) | **P15 0/4 (+0 +10 +22 +91), P25 1/4 (+10 +29 −13 +6)** | 1/4, 0/4 | 0/4, 0/4 (K 4.6–11.4 vs N 2.0–3.8) | 3/4, 4/4 | 0 | ≤ +0.08 % | K +4.86 / +7.35 MB vs N +7.92 / +8.53 |
| 17.5 fast | — | 5/6 | 2/3 (−15 +8 −5), 1/3 (−17 +65 +19) | 2/3, 0/3 | 1/3, 0/3 | 3/3, 2/3 | 0 | — | — |
| 17.5 late (4 s) | — | 6/6 | 0/3 (+7 +3 +32), 1/3 (−1 +5 +1) | 3/3, 0/3 (+9 +8 +10) | 0/3, 1/3 (K 3.6–5.5 vs N 3.0–4.2) | 3/3, 3/3 | 0 | — | — |
| 17.5 Release normal | — | — | 2/3 (−9 −1 +5), 0/3 (+5 +2 +9) | 2/3, 2/3 | 0/3, 0/3 | 3/3, 3/3 | 0 | — | — |
| 17.5 Release fast | — | — | 3/3, 1/3 (+38 −5 +47) | 3/3, 1/3 | 0/3, 0/3 | 3/3, 0/3 | 0 | — | — |

27.0 p Release: §8.

## 3. Cost table (busy ms per pulled frame, ranges over reps, load < 30; med / p95 / max / start / drops)

See `cost-V-tables.tgz:compact.txt` for every config; the rows that decide (b′):

```
27.0 p normal (n4, load 5-11)       N15 3.65-3.96 / 4.91-5.54 / 9.2 / 1.6-4.0 / 0   N25 3.97-4.12 / 5.26-5.52 / 8.7 / 3.7-4.5 / 0
  P15 off 0.93-1.22 / 1.38-1.66 / 13.6 / 4.4-13.6   all 3.45-3.98 / 4.38-4.97 / 16.7 / 3.3-16.7   K 3.44-3.94 / 4.37-4.97 / 14.8 / 10.0-14.8
  P25 off 1.08-1.45 / 1.44-2.11 / 11.8 / 4.9-11.8   all 3.63-4.14 / 5.20-5.73 / 23.2 / 5.4-23.2 / 2   K 2.85-4.10 / 4.91-5.82 / 15.6 / 10.3-15.6
  NT15 3.23-4.28 / 5.60-5.93   NT25 4.01-4.41 / 5.83-6.37   NSV25 4.03-4.35 / 5.76-6.31 / start 4.7-5.2
27.0 p fast (n3, load 6-11)         N15 3.69-3.70 / 4.65-5.06   N25 2.09-3.97 / 4.44-5.29
  P15 off 0.95-1.20 / start 9.3-10.4   all 2.87-4.05 / 4.83-5.44 / 4.8-21.4   K 3.27-4.55 / 4.39-6.46 / 5.3-19.3
  P25 off 1.19-1.23 / start 10.5-11.1  all 3.84-4.21 / 6.21-7.51 / 12.0-21.1   K 3.83-4.21 / 5.81-6.33 / 10.3-18.7
27.0 f normal (n3, load 6-15)       N15 3.77-4.01 / 5.10-5.25   N25 3.51-4.64 / 5.00-5.87
  P15 off 1.21-1.52 / start 8.5-11.3   all 3.25-3.51 / 4.30-4.59 / 12.9-13.3   K 2.94-3.77 / 4.47-4.98 / 11.5-16.5
  P25 off 1.18-1.20 / start 1.3-11.6   all 3.48-4.24 / 5.11-5.66 / 5.6-14.1   K 3.68-4.12 / 5.54-6.00 / 14.1-15.8
27.0 f fast (n3, load 5-10)         N25 3.80-3.97 / 4.62-5.71   P25 K 3.34-3.84 / 5.65-9.23 / 1.8-18.7 / 1 drop
27.0 p late (n3, load 6-8)          N15 3.26-3.87 / start 1.5-4.7   K15 3.49-3.79 / 4.26-4.66 / 2.9-3.1   off15 start 1.0-1.8
                                    N25 4.00-4.13 / start 2.9-4.0   K25 3.67-4.06 / 4.96-5.64 / 1.8-7.2   off25 start 1.0-5.2
17.5 normal (n4, load 8-27)         N15 2.03-3.44 / 2.90-4.69 / start 2.0-3.6   N25 3.03-3.64 / 4.25-4.97 / 2.6-3.8
  P15 off 0.77-1.19 / start 3.7-4.7   all 3.81-4.06 / 4.92-5.15 / 1.7-5.4   K 3.41-3.87 / 4.39-5.08 / 4.7-7.6
  P25 off 1.11-1.18 / start 3.8-4.7   all 3.86-4.18 / 5.21-5.71 / 5.3-6.9   K 3.18-3.90 / 4.84-5.31 / 4.6-11.4
  NT15 3.05-4.10   NT25 3.93-4.45 / 5.36-5.83 / start 6.4-13.9   NSV25 3.81-4.57
17.5 late (n3, load 5-11)           N15 2.41-3.40   K15 3.17-3.63   N25 3.74-4.05 / 4.88-5.02   K25 3.93-4.00 / 5.35-5.49
17.5 Release normal (n3, load 5-8)  N15 3.41-3.73   K15 3.38-3.82   N25 3.83-3.87 / 4.93-5.37 / start 2.6-3.1   K25 3.89-4.22 / 5.04-5.42 / 3.9-6.8   off25 1.09-1.43
```

## 4. What the cut buys (K vs all, same rep)

- Busy median K / all − 1: 27.0 p normal P15 −1 −0 +3 +5 %, P25 +6 +8 −31 +1 %; 27.0 f normal −16 +16 +4 / −9 −3 +6 %;
  17.5 normal −10 −15 −8 −3 / −9 −1 −24 −1 %; 17.5 late −4 −14 −13 / −1 −3 −1 %; 17.5 fast −14 +2 −18 / −18 −2 +6 %;
  17.5 **Release** normal 0 −12 −1 / +20 −3 +4 %.
- So on 17.5 Debug K ≤ all in 15 of 17 runs (the spike said not separable on 17.5 normal: refuted in K's favour), but in
  Release the gain is not separable: the part of K that shows on 17.5 is mostly K4 (DEBUG-only diagnostics), which does
  not ship.
- Profile, 17.5, 2 reps each, pull at 6 s, load 6–9 (ms per window frame): P15 all 3.81 (engine 0.41, debug 0.08,
  s.graph 0.71, KVO 0.17, display 1.79) vs K 3.49 (0.32, 0.02, 0.62, 0.13, 1.79); P25 all 3.98 (0.39, 0.04, 0.55, 0.14,
  2.34) vs K 4.18 (0.27, 0.02, 0.69, 0.12, 2.52). Engine −0.09 / −0.12, debug −0.06 / −0.02, KVO −0.04 / −0.02 are
  consistent with the spike's 0.1–0.2 ms; K5's graph saving shows at P15 (−0.09) and not at P25 (+0.14, noise).
- The excess over N is structural: display of the raised texts (1.8–2.5 ms per frame at s 1.5–2.5) + the off path
  (1.0–1.5 ms: SwiftUI graph and the chrome) vs N's display 1.3–1.8 + text layout 1.3–1.5. The off path barely
  changes in Release (17.5 P25 off 1.09–1.43 vs Debug 1.11–1.18), so it is SwiftUI / AttributeGraph work, not ZTron's
  unoptimized Swift.

## 5. Regressions on the cut (all+KF vs all, own simulators, reg.sh / rowsA7.sh)

| Row | 27.0 p | 27.0 f | 17.5 |
|---|---|---|---|
| A1 12 held sizes, all vs all+KF | 12/12 0 px | 12/12 0 px | 12/12 0 px |
| A1 checker (fast, normal P15, normal P25 × 2) | 0 of 768 magnified off 1:1 | 0 of 775 | 0 of 785 |
| A2 groups A–E after a 120 pt pull + release (off+KF vs all+KF) and at rest | 0 px ×5, 0 px ×5 | 0 px ×5, 0 px ×5 | 0 px ×5, 0 px ×5 |
| A4 rest / h60 / pull / fast / end-of-hold, off and K | 1/1/1 everywhere | 1/1/1 | 1/1/1 |
| A6 field / UILabel / draw view at 60 / 120 | 0 px ×6 | 0 px ×6 | 0 px ×6 |
| A7 rows (text tick, appear, width, rotate, dark at a 120 pt hold with field + label) | K 0 off in 10/10 (417–432 magnified each), all 0 in 5/5, off 430–432 (calibration) | not run | K 0 in 10/10, all 0 in 5/5, off 428–430 |
| A8 lookups | hops 2, no miss / refusal line | same | same |
| K6 observer: SwiftUI `contentsScale` resets re-applied | 91 | 91 | 2 (extras group A; spike: "none on 17.5") |
| A3 seam rows (kcut) | PASS 5/5 (\|seam\| ≤ 0.5, lateral ≤ 0.42, jumps ≤ 0.12); fling-hold = D69 (76.7 vs 78.0 pt, jumps 0.19 / 0.19 / 0.07 both) — second attempt, locks 22:21–22:28 | not run (locks) | see §6 |
| A7 flicks with field + label | K 0, 0; all 0, 0; off 227 | not run | see §6 |

Not re-measured: A1 bursts (pixel bursts), A5.

## 6. A3 and A7 flicks (17.5, seam + UI locks 21:58–22:05, load 5–8)

| Row (17.5, kcut = all + KF) | Result |
|---|---|
| pull, header text | PASS: gap 0.167, overlap 0, lateral 0, jumps 0.06 |
| pull, header + content text | PASS: 0.167 / 0.167, lateral 0, jumps 0.03 |
| rotation at a 120 pt hold | PASS: 0.167 / 0.087, lateral 0.250, jumps ≤ 0.13 |
| app-animated width at a 60 pt hold | PASS: 0.167 / 0, lateral 0.269, jumps 0.07 |
| app banner refit pull | PASS: 0.5 / 0.167, lateral 0, jumps 0.06 |
| fling-hold (kcut) vs D69 (rxoff) | both print FAIL on overlap (74.5 vs 77.3 pt: the collapsed-header geometry case), jumps 0.13 / 0.13 / 0.07 in both = D69 |
| A7 flicks, header text + `TextField` + `UILabel` (checker, q outside 0.98–1.02) | K **9, 11** of 265 magnified frames off 1:1; all 10, 10 of 266; off 229 of 266 (calibration). The 12.7 defect is unchanged by the cut (still fails). |

27.0 p A3 + flicks: run on the second attempt (§5).

## 7. Claims

| Claim (cost-K) | Status | Evidence (cost-V) |
|---|---|---|
| Target (b′) not met; outcome open | confirmed | §2: start frame fails on every lane; 17.5 median P15 0/4, P25 1/4 vs N |
| 27.0 p / f: engine level with native within ±10 %, not ≤ run for run | partly | medians −28…+23 % vs N; p95 on fast pulls +5…+62 % above N (0/3 on P25 fast both 27.0 lanes) |
| 17.5 P25 +10–20 % over N, ≤ NT in most runs | confirmed | +6 +10 +29 −13 % (normal), +5 +2 +9 % (Release), +1 +5 −1 % (late); vs NT ≤ in 4/4, 3/3, 3/3 |
| C2: 27.0 start frame 12–25 ms with the engine off at a 1 s pull vs native 2–6 | confirmed | off start 4.4–13.6 (p), 8.5–21.0 (f); K 10–19; N 1.6–4.9 |
| C2 gone at ≥ 3 s; with a 4 s pull K's start ≤ N in 5/6 | **refuted (number)** | 27.0 p late: K start ≤ N in 3/6 (2.9–3.1 vs 1.5–4.7; 1.8–7.2 vs 2.9–4.0); off start 1.0–5.2 |
| Drops at 1 s: 20 P25 normal pulls K 5 vs N 0 | **not reproduced** | 20 P25 normal: K 0, off 1, N 0, all 0; fast: K 2 (start frame), off 5, N 0, all 1 |
| K saves 0.1–0.2 ms/frame in the profile | confirmed (engine + debug + KVO) | 17.5 P15 −0.19, P25 −0.16 in those categories; graph (K5) ±0.1 noise |
| K not separable in busy on 17.5 normal | **refuted** | K ≤ all in 15/17 17.5 Debug runs (−1 … −24 %); in Release not separable (K4 is DEBUG-only) |
| No regressions (0 px, checker 0, 1/1/1, 0 misses) | confirmed | §5 on three lanes |
| K6: 91 resets re-applied on 27.0 p / f, none on 17.5 | partly | 91 / 91 confirmed; 17.5 had 2 (extras A), re-applied, A2 0 px |
| A3 27.0 p PASS with kcut | confirmed | 5/5 PASS, fling-hold = D69 |
| Release would lower the off path (risk) | measured | 17.5 Release: off unchanged, verdict unchanged |

## 8. 27.0 p Release (3 reps each, load 4–28)

- Normal: K vs N med P15 2/3 (−2 +2 −56 %), P25 3/3 (−10 −34 −1 %); p95 3/3, 2/3; start 1/3, 0/3. C2 is **not** a
  Debug artefact: off start 8.4–19.0 (P15), 13.5–28.2 (P25) vs N 2.3–5.2; drops off 2, all 4, K 1, N 0 (of 3 each).
- Fast: K vs N med P15 1/3 (+28 −62 +66 %), P25 0/3 (+51 +30 +4 %); p95 3/3, 0/3 (+104 +24 +14 %); start 0/3, 0/3
  (K 9.9–11.0 vs N 1.6–4.4).
- Low-busy reps (a whole window at 1.3–2.1 ms) occur in native and engine runs alike (N 2.03, 2.09, 2.12; K 1.35,
  1.87; all 1.36): a meter / host artefact, which is one more reason a strict run-for-run ≤ is not decidable.

## 9. Recipe, rule text, criteria, real 15/16, pre-existing, risks

Section 13 of `d76-magnified.md` (written from this file) carries them in full. Short form: recipe = K2 + K6 as
engine behaviour, K5 only after its fade-switch risk is measured, K4 DEBUG-only, K1 not; §5 rule text: none; §7: name
the reference (NT is "the same text"), state (b′) statistically (over 76 paired runs K ≤ N at the median in exactly 38),
keep the start frame at 1 s and ≥ 3 s, add a fast-pull p95 row.

## 10. Housekeeping

Simulators v-27 / v-175 deleted, worktree removed and pruned, locks released (seam + UI held 21:58–22:05 and
22:18–22:28), every chain finished before return; traces deleted after export.
