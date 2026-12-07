---
name: feedback-no-animation-skips
description: "The user rejects \"documented known limit\" for any one-frame animation jump; every skip must be fixed, on the iOS 15-16 path too"
metadata:
  node_type: memory
  type: feedback
  originSessionId: d65ceda0-af75-476a-a14f-6da695c85c10
  modified: 2026-11-02T11:13:03.847Z
---

A one-frame jump or skipped animation is never acceptable as a documented limit, even when it is pre-existing, only on the
iOS 15-16 (forced) path, or the fix needs a restructure. The user, 2026-11-02, about item 15(b) / F6 (an animated width
change of a `.capped` header landing in one frame on 15-16): "This needs to be fixed... Animations skip are not acceptable."

Same day, about open items 28 (.stretch blurs header text on 15-16) and 29 (15-16: content blend modes do not reach a
.slideBehind header): "They both will be fixed". So 15-16 visual differences from 17+ are defects too, not decisions.

**Why:** the scaling header and refresher are judged on seamlessness above all ("snaps give poor quality impression"); a
"known limit" note reads to the user as shipping a defect.

**How to apply:** when a review or seam-lab run finds a jump, schedule a fix, don't close it with a SPEC "Known limit"
paragraph. If the fix is large, say so and queue it as real work, not as an open item to be decided. Applies to every lane
(27.0, 17.5, forced). Related: [[swiftui-animated-reset-presentation-jump]], [[user-italian-ultracode-resume]].
