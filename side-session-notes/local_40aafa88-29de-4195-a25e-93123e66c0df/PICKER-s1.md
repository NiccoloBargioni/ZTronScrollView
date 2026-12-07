# PICKER-s1 (spike, items 37-39) — hand-over note
Branch `claude/picker-hitview-spike` (base claude/integ-wave-2-b2 88548e7), worktree gallant-rubin-fc758d. Off by default (`ZTRON_PICKER_DECLINE`, `scripts/test-demo-ui.sh --picker`).
Design: docs/design/PICKER-decline.md · handoff: docs/progress/PICKER-s1.md · Orchestration item 39 has a one-line pointer (merge note: that line was edited in place).
Result: wheel drags absorbed (y = 0, plain / nested / pager) on 17.5, 18.5, 26.5, 27.0, same as native; UIKitControls 21/21, ButtonDrag 3/3, Pan 20/20 on all four with the flag.
17.5 touch.view: the hit view is the picker's own UIPickerTableViewWrapperCell → the walk reaches UIPickerView / _UIDatePickerView / UIKitPickerView on every OS; U1's trap does not apply.
Harness finding: the old native preference reader in UIKitControlsScreen stayed at 0 while native scrolled → NativeScrollProbe (UIKit, demo only).
Decision pending (user): ship as default = SPEC S2 amendment (passive UIKit window recognizer on every OS).
Logs: PICKER-s1/<lane>.sum.log (p = --picker, n = native, b = no flag; 27/175/185/265). Clones pk-* deleted after the run.
