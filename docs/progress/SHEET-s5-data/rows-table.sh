#!/bin/bash
# SHEET-s5 rows: one matrix per group (case x OS, per variant, against native) with the group's own readout fields.
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-silly-poitras-7287e7/f86631f8-2852-46df-9381-f98a8fae0da3/scratchpad
cd /Users/admin/Documents/ZTronScrollView/.claude/worktrees/silly-poitras-7287e7 || exit 1
T="python3 scripts/sheet-parity-table.py $SP/results/sheetp.txt --matrix --os ${OSES:-17.5,18.5,27.0}"
case "$1" in
  K) $T --case K1,K2,K3,K4,K5,K6,K7,K8,K9,K10,K11,K12,K13,K14,K15,K16 --variant "${2:-proxy}" --fields k.sl,k.st,k.pk,k.dt,k.cc,k.tf,k.bt,kb,kbMax ;;
  G) $T --case G1,G2,G3,G4,G5,G6,G7,G8 --variant "${2:-proxy}" --fields inXMin,inXMax,inYMin,inYMax,nl ;;
  Z) $T --case Z1,Z2,Z3,Z4,Z5,Z6 --variant "${2:-proxy}" --fields z,zMax,zx,zxMin,zxMax,zp,zt ;;
  H) $T --case H1,H2,H3,H4 --variant "${2:-proxy}" --fields hdr,hdrMin,hdrMax ;;
  Q) $T --case Q1,Q2,Q3,Q4 --variant "${2:-proxy}" --fields nav ;;
  O) $T --case O1,O2,O3,O4,O5,O6 --variant "${2:-proxy}" --fields oc,oc.mark,oc.ok,oc.no ;;
  F) $T --case F1,F2,F3,B3,A2,C4,B1,D1,D2,M1 --variant "${2:-proxy}" --fields r2.n,r2.zero,r2.v,r2.end ;;
  R) $T --case R1,R2,A1 --variant "${2:-proxy}" --fields uk,ukMin,ukMax,ukTop,ukTopAtMin,rf.runs,rf.trig,rf.holdMax ;;
  *) $T --case "$1" --variant "${2:-proxy}" ;;
esac
