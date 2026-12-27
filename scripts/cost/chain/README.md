# The chain that ran Stage 0's suites (copies for a resume)

These are copies of the scratch scripts that drove Stage 0 of `docs/design/COST-native-parity.md` on 2026-12-27, kept
here because the session's scratchpad is not durable. They carry the scratchpad's absolute path
(`/private/tmp/claude-501/s/518981355033/scratchpad`, `S` below) and the worktree's: edit both lines at the top of a
script if either moved. The handoff `docs/progress/M8b-d100-cost-stage0-kit.md` (Next) says what to run.

| File | What it is |
|---|---|
| `chain.sh` | Runs the steps of `S/s0/chain.queue` one at a time (`<name> <command>` per line, the first line popped before each step), moves each step's `S/s0/out` to `S/s0/out-<name>`, sleeps 120 s between steps. Stop: `touch S/s0/chain.stop` (no further step starts), then `kill -TERM "$(cat S/s0/run.pid)"` for a running lane. Resume: remove `S/s0/chain.stop` and start it again. |
| `queue-2026-12-27.txt` | The queue as it stood when the chain was paused on 2026-12-27 17:00 (before `pebuild7`). |
| `pe-build7.sh` | The build step of the eighth set of floor pages: typechecks the overlay, builds both apps into `S/s0b`, checks that the binaries carry the new pages' markers, swaps them into `S/s0/apps` (the old ones go to `S/s0/apps-old7`); on any failure the old apps stay and the lanes that need the new pages are skipped. |
| `hostwatch.sh` | Records the host's idle share and load every 10 s while a process lives. |
| `read-rowsbg.sh`, `read-rowsbg3.sh` | The reading order of the seventh and the eighth set from a lane's `phases-<tag>.txt`: notes first, then the pairs. |
| `early.py` | A mid-lane look at a device's `busy.log` (notes, touch marks, the second drag's finger frames). Indicative only. |
| `incl.py` | Inclusive weights of named frames from a lane's folded stacks. |

If the scratchpad is gone: build the kit again (`scripts/cost/run.sh -S floor2 --build-only -o <dir>`), put these
scripts where their paths point, and start from the handoff's Next.
