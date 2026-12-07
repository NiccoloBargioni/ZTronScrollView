---
name: feedback-contested-behaviour-becomes-api
description: "When a behaviour choice cannot please everyone, or a fix would change an established look, the user wants an API option (enum parameter) with the default they pick; the default's defect still gets fixed"
metadata:
  node_type: memory
  type: feedback
  originSessionId: d65ceda0-af75-476a-a14f-6da695c85c10
  modified: 2026-11-02T15:02:16.704Z
---

When a design decision has no answer that suits every app (the user's words: "not possible to give an answer that makes
everyone happy"), don't ask the user to pick one behaviour. Expose it: an enumeration parameter (or a Bool-driven method) on
the API that owns the behaviour, defaulting to the recommended choice. Put it where the behaviour lives: D63 (where short
content sits under a scaling header) only affects views with a header, so it became an enum parameter of `withScalingHeader`,
defaulting to D63's top alignment (user ruling, 2026-11-02, D75).

Same day, D76: the i28 designer fixed `.stretch`'s blurred header text by changing the look (text keeps its point size, only
the layout grows). The user made that an enum parameter too, defaulting to the EXISTING look, `keepTextMagnified` (the user's
case name), and the default still has to be fixed (magnified AND crisp).

**Why:** the library serves many apps; a contested default plus an escape hatch beats a forced choice. A fix that changes an
established look is a behaviour change, not a fix.

**How to apply:** when writing up a decision that is a matter of taste rather than right or wrong, propose it as an option
with a default and name the API site; ask the user only about the default. When a fix would change an established look, keep
the old look as the default case (and still fix its defect there) and offer the new look as another case. Related:
[[feedback-no-animation-skips]], [[feedback-parity-without-appeal]].
