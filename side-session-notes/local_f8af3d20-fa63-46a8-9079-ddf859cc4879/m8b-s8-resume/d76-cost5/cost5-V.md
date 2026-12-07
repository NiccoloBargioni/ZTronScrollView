# cost5-V: independent verify of cost5-C / cost5-A / cost5-E (2026-11-09)

Label cost5-V, sims s5v-27 (iPhone 18 Pro, 27.0) / s5v-175 (iPhone 15 Pro, 17.5), deleted at the end.
Scratch: /private/tmp/.../s8/d76-cost5/cost5-V (wiped by a reboot; everything that matters is here).

## Builds (all detached worktrees of the repo; nothing touched in keen-lichterman-cfa1e6)
- Tip at start: a3f190c (claude/cool-stonebraker-0015c9; the branch is 4e47af8 at the end, no Sources commit after a3f190c).
- HT5V = 6b7d6aa = a3f190c + cost4-T.patch (applies clean) + D11 by hand: `ContentInteractionGate(blocked: storage.isDragging)`,
  `HeaderInteractionGate` -> `content.disabled(state.storage.isDragging)` (the same two code lines as cost5-C 4a0f47b and
  cost5-A c19ea29, which differ only in comments).
- HT6V = 11e31f8 = HT5V + `git diff 4a0f47b 4a6134c` (cost5-C: D11 tests + HT6 drawn feed + test rewrites) + `git diff c19ea29
  dc0e8fb` (cost5-A: cuts 1/2/4 + fixed cut3 + A2 argv + AppearLab), both `git apply --3way`, NO conflicts (DemoApp screen switch
  merged). The two spike patches are byte-equal to those commit ranges (checked).
- HT6CV = da4f3a1 = HT5V + cost5-C delta only (attribution of A vs C on the C2 row).
- C4a = cost5-C's own final tree 4a6134c (fa4278b base), for the ScrollTo isolation.
- E5 = cost5-E's apps Ed.app / Er.app (built 14:02 / 14:16 from 9ca5607, base 72ca7fc + cost4-V Part 2 + D11 port), copied and
  re-signed under my bundle ids. Base 72ca7fc is 36 Sources commits behind the tip (2448 insertions).
- Engine port of cost5-C's r0 cut (HT6): NOT ported. HT6's two hunks conflict on 72ca7fc (they presuppose D79's drawn-motion
  window and `restSeen`, absent there). A port means rebasing E onto the tip (M8b-s9). The engine start row (E vs off + KF in one
  build) is not decided by HT6 anyway: both sides carry the same base.
- Patch: cost5-V.patch = `git diff a3f190c 11e31f8` (HT6V, base a3f190c).

## Harness
cost5-C's plane/vrun/costrun/vv5 (16.11 voids; FULL only at >= 16 valid pairs), cost5-A's apl/apv, cost5-E's plane/vrun/apv for the
engine. 16.9 fixes: vv5 never labels < 16 [FULL]; every loop runs under bash; pxdiff also reports the count with the bottom 60 px
(home-indicator band) masked. My batches ran 17 reps so voids still leave 16 pairs.
Raw data of cost5-C (v27pD-a) and cost5-E (B127pD, B127fD, B227fD, B127pR, B227pR, AP27fD, AP27pR) re-analysed with the same vv5.
cost5-E's orphaned chain (pid 53558, started before its agent stopped) kept running 27fD B2 / AP and the whole 27pR lane until
~23:00; it is not mine and I did not stop it; its outputs are analysed below as E-chain data.

## Results
Section 17 of d76-magnified.md is this report (verdicts, A9 tables, recipe, deltas, M1 checks, findings, risks); its text is
also in cost5-V-data.tgz (sec17.md) with every vv5 / apv verdict file, run log and hosted / UI log summary.
Timeline: A2 + order 19:13; hosted 27 full 19:17-19:44; UI 27 19:44-19:53; C2 27pD B1 20:36-21:24; ScrollTo isolation 21:25-21:30;
C2 27pD B2 21:30-22:09; 27fD 22:09-22:28; 17.5 D 22:55-23:07; 17.5 R 23:07-23:25; 17.5 hosted subset 23:25-23:32; engine 17.5 D
23:32-23:59; 27pR 23:59-00:21; appear 27pD 00:21-00:25. Cost lock lost ~19:54-20:36 and 22:28-22:55 to cost5-E's orphan chain.
Mapping onto the branch at the end: `git log a3f190c..claude/cool-stonebraker-0015c9 -- Sources/` is empty (branch 4e47af8), so
cost5-V.patch applies as is.
