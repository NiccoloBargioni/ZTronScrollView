# PARITY-s2 raw readouts (branch claude/laughing-archimedes-87d9f9)
- `PARITY <os> <path> <label> | <stateInfo>` lines from `PositionParityUITests` (pane n = SwiftUI, b = SwiftUI under our twins,
  z = ours, zt = our twin above ours). Pre-fix ours: g27 (27.0), g265 (26.5), g186 (18.6). Post-fix: v27 / v186 / v265
  (assertions + dumps), g175 / r175 (17.5, ours only + 17.5's id binding), t175 (17.5 twin-off control), n186 (narrow content).
- `python3 ga.py <lane> '<label regex>' goy,git,gkh,grh,pv [panes=n,b,z,zt] [tol]` prints the values per pane and flags
  differences from the first pane. Geometry keys: g{ox,oy} offset, g{il,it,ib,ir} insets, g{cw,ch} content, g{kw,kh}
  container, g{rx,ry,rw,rh} visible rect, g{bx,by,bw,bh} bounds, gz zoom; pv rows visible, oy/id/seq position readouts.
- Report: docs/design/PARITY-geometry.md; handoff docs/progress/PARITY-s2.md. Devices: ps2-devices.txt (delete when done).
