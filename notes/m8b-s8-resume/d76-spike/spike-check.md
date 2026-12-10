# spike-check (adversarial check of d76 spike) 2026-12-08/09
Verdict: drop-the-lead. Full write-up: d76-magnified.md section 19. Raw: spike-check-logs/ (res/chk27.txt frame checker re-run, res/tsan.txt, res/sample.txt, out/cb-*.busy cost diagnostic, bin/ scripts adapted from spike-build).
Re-run on 426f6a6, 27.0 p device d76sp-spike-check-27 (deleted): checker rows reproduce the build's; TSan+MTC 16/16 clean; sample main busy off 265/118, E 815/896, A 125/122; cost diagnostic (informal) max frame off 2.9 / E 3.9 / A 5.5 ms, window sum 25.6 / 56.6 / 31.8.
Not run: formal C2, A1-A10, hosted suites, coverage, 17.5, forced, Release.
