---
name: user-italian-ultracode-resume
description: "The user writes in Italian, resumes sessions from Orchestration.md and explicitly asks for ultracode workflows at xhigh effort despite the repo's cost warnings"
metadata:
  node_type: memory
  type: user
  originSessionId: 30ead14a-de7f-421e-96de-bf3e670d705e
  modified: 2026-10-18T22:40:03.869Z
---

The user (Niccolò) writes short Italian prompts ("Riprendi da orchestration.md usa effort xhigh ultracode"). They
start every session by pointing at `Orchestration.md` and expect the next unticked step there to be executed.
They opt into multi-agent `ultracode` workflows and xhigh effort explicitly, even though `Orchestration.md`'s cost
notes warn that fan-out burned a weekly budget once: honour the request but keep workflows lean (one builder at a
time, measure before fixing, parallelism only for read-only review and test runs on the two simulators).

**How to apply:** reply in Italian, keep final replies to the 8-line CLAUDE.md limit, run the measurement/fix/verify
phases as separate small workflows and commit between them.
