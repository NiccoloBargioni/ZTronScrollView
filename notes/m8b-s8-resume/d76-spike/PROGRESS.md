engine-base 18:30 worktree up
2026-12-08 18:37:23 engine-base: device 27.0 C6C93657-6BBE-4235-8AEB-30ABF41D2167 created
engine-base 18:38 step1-3 committed (engine cleaned, capability, scope gate); next: coverage tests + hosted lanes
engine-base 19:57 merged tick into HeaderStretchEffect (extra GeometryEffect modifier changed the 15-path .fit(min:300) measure order: aFitHeaderPulledMeasuresAtTheSlotWidth, green on tip, red with any tick modifier, green with it merged); full hosted 27.0 re-run in flight
engine-base 20:24 committed; full hosted 27.0: 966 tests/93 suites, reds = known list only; next 17.5 hosted, coverage run, UI lanes
2026-12-08 20:25:10 engine-base: device 17.5 887B63E0-30D7-42E5-88A6-97E633C3C2D6 created
engine-base 20:52 hosted 17.5: 966 tests/93 suites, reds = known (item 44 x4, item 54 x2); starting demo UI 27.0 preferred
engine-base 21:06 demo UI 27.0 preferred (HeaderUITests, ProofUITests, InteractionGateUITests, SeamLabUITests): 46 tests, 0 failures; starting 17.5 preferred
engine-base 21:15 demo UI 17.5 preferred: 46 tests, 0 failures; starting coverage runs
engine-base 21:23 DONE: claude/d76-engine-s9 = c842d8b; cleanup done (devices, DDs, worktree, locks)
spike-build 21:28 engine async path written; building
2026-12-08 21:30:14 spike-build: device 27.0 EDAEC5FE-C667-4708-8084-8FB9F336A8C8
spike-build 21:48 A works on 27.0 p (0 stale after locate, async on); batteries running; blocker found: layers rebuilt at probe leave -> geometry locate
2026-12-08 21:54:16 spike-build: device 17.5 79D657E4-0F77-4986-8A76-279DB254A60D
spike-build 22:02 batteries 27p, 175 done; 27f running; findings: 1 stale frame at each pull start (post-flip locate), content changes mid-pull stale; APK variant (keep+KVO) 0 stale steady-state
spike-build 22:30 free disk 7 GB on the Data volume (not mine; mine ~4.5 GB incl. 2 devices): lanes waiting at the gate; 27p/175/27f batteries + 27p TSan done
spike-build 23:11 XCUI finger drag NOT run: the machine-wide UI lock was held by another session (UIKITPAN-s5 integ-27) the whole time; queued script killed
2026-12-08 23:33:57 spike-build: 17.5 device deleted (disk < 8 GB, not mine); 17.5 battery + TSan (old tsan.app) done
spike-build 23:41 hosted 27.0 final sha: async suite 13/13; TSan hosted (Async + Engine suites, 38 tests) pass, 0 TSan reports
2026-12-08 23:48:28 spike-build: DONE: claude/spike-async-engine = 426f6a6; cleanup done (device, worktrees, DDs); feasible=false (see spike-build.md)
spike-check 23:49 started; worktrees w (spike) base (engine-s9)
2026-12-08 23:52:31 spike-check: device 27.0 9106C16F-B6D5-4E6D-B04C-837B452D268C; spike sha 426f6a6 app built
2026-12-08 23:56:56 spike-check: re-ran 27.0 p battery (off E A AR pn pf; E A APK app tick fin ref mrp): reproduces the build's numbers; building TSan app
spike-check 00:07 DONE: section 19 appended (drop-the-lead); cleanup done
