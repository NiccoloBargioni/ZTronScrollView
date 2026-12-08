---
name: workflow-resume-cache-facts
description: "Workflow resumeFromRunId replay rules measured 2026-11-04 — keys chain on earlier calls AND their results, a failed call re-runs where it stood, so inject finished later steps via args or run the rest fresh from saved result files"
metadata:
  node_type: memory
  type: reference
  originSessionId: d65ceda0-af75-476a-a14f-6da695c85c10
  modified: 2026-11-09T17:17:12.418Z
---

Measured on 2026-11-04, retrying two agents that a network drop killed (ENOTFOUND at 01:24). The runs were M8b-s8 wf_e133c631-eff and d76-gaps wf_9935ef5c-54e.

- **Cache keys chain on the calls before them.** The journal key is `v2:<hash>`. Moving an unchanged call ahead of the one before it gave it a new key. It then re-ran live: gap-B, stopped within a minute. Never reorder or remove earlier calls in a resume script.
- **A recorded failure re-runs at its position, with its original prompt and the same key.** The journal marks it `"type":"failed"`, and the agent() call had returned null. On resume it is not replayed as null. The re-run doesn't see any note you add elsewhere, so drop a hint file where it will look (its scratch dir).
- **Agents killed by TaskStop leave only a `started` entry.** They re-run on resume and do not break the replay of earlier calls.
- **Recipe to retry one failed step without re-running the finished steps after it:**
  1. Keep every call before it byte-identical.
  2. Give the failed step its retry note (a new prompt).
  3. Skip the calls of the steps that finished after it.
  4. Pass their recorded journal results in through `args` (for example `args.injected[key]`, read from the journal's `result` entries).

  Worked for M8b-s8 r5: designs, plan and s1 replayed; s2 retried; s3 and s4 injected.
- **Watch for the moment between agents.** Stop a run right after the agent you need finishes, when the next one has just started. A background until-loop on journal.jsonl is enough (grep for the agent's `result` or the next label's `started`).
- **Results are part of the chain (measured 08:50).** A call that re-runs and returns a new result gives every call after it a new key. In d76-gaps r3, gap-A re-ran, and gap-B then started live although its prompt was unchanged; stopped within a minute. So a retried step never lets the finished steps after it replay. Either inject their results through `args`, or save their results to files (from the journal's `result` entries) and run the remaining steps as a fresh workflow that reads those files (d76-gaps-verify, wf_dcc5aa22-0be).

- **Stopping a run does not stop its agents' background chains (measured 12:42).** Chains that agents launched detached (parent 1: lane/suite runners, `until …; do sleep` waiters) keep running after TaskStop. They start their next lanes and hold the UI, seam and unit locks. After a stop:
  1. Find the processes that reference the scratch path.
  2. Freeze and SIGKILL the chain scripts first. A TERM trap would run its handler and then let the chain go on.
  3. TERM the xcodebuild family.
  4. Release only the locks whose owner file names the stopped agent and whose PID is dead.
  5. Shut down that agent's sims.
  Run kill loops under `/bin/bash`: zsh does not split `$VAR`, so `kill $LIST` silently kills nothing.

- **Never SendMessage a workflow agent (2026-11-09).** A reply to a workflow agent's message resumed a copy of it that had no task context. It could do nothing useful, and its hand-back finished it. Fix what blocks it (a lock, disk space) and let the original continue.
- **Disk full (ENOSPC on /tmp/claude-501) fails every Bash call at once.** Agents that die then return null, and a run can "complete" with its last steps null. Its output file is empty, so read journal.jsonl. A dead lock holder leaves its mkdir lock behind. Recover with the retry recipe above. You can embed injected args in the script as a literal: the prompts and keys stay the same.

Related: [[shared-simulators-use-private-clones]], [[user-italian-ultracode-resume]].
