# INTEG-s1 · wave 1 landed (2026-11-01)

- main fast-forwarded cc4be69 → 71c9380, then the numbering fix and the locked reruns, now 1d7669e (not pushed). Branch `claude/integ-wave-1-60dda2`. Handoff: `docs/progress/INTEG-s1.md`.
- Rows 1–8 merged; c7172be = test-only D52 extension (HostingViews), user-approved under three conditions, all met.
- Tip demo UI (passed / failed / skipped): 27.0 p 199/1/18, f 180/0/39, u 180/0/39; 17.5 p 200/1/18, f 180/0/39. Both reds were 3/3 when re-run alone.
- Unit 753 ×3 on each OS, 0 loop warnings; contract 39, physics 119.
- Open (no library defect found):
  - 18.5 Sheet Y1–Y5 are red on main too (item 10, SHEET-s3 refused, D74; SHEET-s4 evaluates).
  - 26.5 catch-while-editing test is bound to XCUI tap latency (3/3 under the lock, tap 0.40–0.43 s).
  - The ButtonDrag edge test with two drag samples released at velocity 0 once.
- Numbers (2026-11-02): next free D76, open item 34 (D74 = SHEET-s3 refused; D75 + items 27–33 = M8b-3). Messages sent to M8b-3 and DBG-s12.
- Absorbed branches not deleted (needs the user's yes).
- The user's one-UI-lane lock rule appeared at 16:32. INTEG-s1 lanes after that ran in parallel without the lock.
