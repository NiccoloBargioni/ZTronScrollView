# D100 follow-ups workflow scripts

- `d100-remaining.js`: what is left after the 2026-12-10 pause (item 83 (a)/(c), item 78, the fold-candidate verify and check). The finished tracks' results are embedded and the machine paths are arguments. Run it as `docs/progress/M8b-d100-pause.md` says.
- `d100-followups-r2.js`: the script of the paused run (wf_ff83dfc0-d73), kept for reference. It holds the old Mac's paths and is not meant to be run again.
- `d100-remaining-r4.js`: what is left after the 2026-12-12 pause at 94% weekly usage. It replays the stopped r3 run's finished steps from its journal; the machine paths are arguments. Run it as `docs/progress/M8b-d100-pause2.md` says. It supersedes `d100-remaining.js`.
- `d100-remaining-r3.js`: the script of the stopped run (wf_3532452a-dd9), kept for reference. Its resume bullet names the first Mac's paths; it is not meant to be run again.
