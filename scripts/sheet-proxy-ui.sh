#!/bin/bash
# S3 step 6 (docs/design/SHEET-parity.md §14.2): the demo's sheet rows on the library's proxy path. The harness (SheetUIHarness)
# reads ZS_SP_VARIANT and ZS_SP_ARGS from the test runner's environment; this script sets them to `ours` and `-ZTronSheetProxy on`
# (DEBUG: SheetProxyGate.isLive), plus any ZS_SP_EXTRA (space-separated launch arguments, e.g. `-ZTronSheetProxyRoute representable`).
# The demo's own probes stay behind `-ZTronSheetOption`; `ours` is the library's ZTronScrollView in the sheet.
# usage: scripts/sheet-proxy-ui.sh <destination> [--forced] [--uikit] [-only-testing:ZTronScrollViewDemoUITests/<Class>/<method> ...]
#   S1's rows: SheetParityUITests: P1-P8, A1-A4, B1-B3, C1, C2, C4, C5 (also M, D, N, I, R, X, E, F); SheetRowsUITests: K1-K16, G1-G8,
#   Z1-Z6, H1-H7, W1-W5, Q1-Q4, O1-O6.
# Run one lane at a time (ztron-ui-lane.lock) on a private simulator.
cd "$(dirname "$0")/.." || exit 1
args="-ZTronSheetProxy on ${ZS_SP_EXTRA:-}"
ZS_SP_VARIANT=ours TEST_RUNNER_ZS_SP_VARIANT=ours ZS_SP_ARGS="$args" TEST_RUNNER_ZS_SP_ARGS="$args" exec scripts/test-demo-ui.sh "$@"
