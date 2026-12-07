# M8b-s3 (scaling header) — working notes of session dreamy-gagarin-5b45a9

Branch: `claude/cool-stonebraker-0015c9` (worktree `.claude/worktrees/dreamy-gagarin-5b45a9`), based on main 13bfa4a. Not merged.

Private simulators of this session (delete when done; other sessions: don't use them):
- 27.0 unit: `m8b3-27` 84A0C762-DE94-41FA-A018-A149883DB171 (clone of iPhone 18 Pro)
- 27.0 UI: `m8b3-27ui` B1123BF4-45FA-4A2F-A221-B2E5384185F2 (fresh iPhone 18 Pro)
- 17.5: `m8b3-17` A1CB8FBD-8E9C-4647-AFD4-CC85C645C527 (fresh iPhone 15 Pro; the clone got "stuck in creation")

Findings worth knowing outside this session:
- `ZTronScrollReader` whose content is EMPTY at its first render (e.g. `{ v in if let v { … } }` while the value is nil) never
  updates afterwards: SwiftUI does not instantiate the `.background(ReaderProbe)` of an empty view, so the probe never runs.
  Pre-existing in `State/ZTronScrollReader.swift`; the header reader avoids it by always delivering a value. Follow-up candidate.
- Swift Testing `#expect(x == 62 + 240)` with `x: CGFloat` evaluated the literal sum as Int and failed although x == 302.0:
  write the constant (`302`) in expectations.
- An accessibility `.contain` container reports the union of its children's frames (overflow included, not clipped): measure a
  clipped frame with a childless element in a background.
