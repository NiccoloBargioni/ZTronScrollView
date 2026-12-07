#!/bin/bash
# cost4-E vrun.sh <udid> <outdir> <label> [extra]: label <scen>-<sp>-<cfg>-<rep>; sp n (1 s pull at 1 s) | f (0.3 s at 1 s) | L (1 s at 4 s) | M (0.3 s at 4 s)
# Meter from >= 0.4 s before the pull. cfg: NT (costnative, texts grown, same app), off, offK (off + KF), C3 (ALL+KF+P2+E3), C3<tok> (C3 + -ZTronE4 <tok>)
# C3E = C3 + -ZTronE4 $E4TOK (default fast,restskip,tickcache,bridgewarm,privwarm); C3EL = C3E + -ZTronE4LateProbe $E4LP (0.1)
# APP (bundle) chooses the build: default $BX.
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-E/env.sh
U=$1; O=$2; L=$3; shift 3; X=("$@")
IFS=- read -r sc sp cfg rep <<<"$L"
case $sp in
  n) PA=(-ZTronSpikePullDur 1 -ZTronSpikePullHold 1); T0=0.6; W=4.0; WT_=6.0 ;;
  f) PA=(-ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1); T0=0.6; W=2.2; WT_=4.4 ;;
  L) PA=(-ZTronSpikePullDur 1 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 4); T0=3.4; W=4.3; WT_=9.3 ;;
  M) PA=(-ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 4); T0=3.4; W=2.8; WT_=7.8 ;;
esac
BW=(-ZTronGapCBusy $T0,$W)
FF=(); [ "${FORCED:-0}" = 1 ] && FF=(-ZTronForceAllFallbacks)
SA=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull 360 "${PA[@]}" "${FF[@]}")
bid=${APP:-$BX}
case $cfg in
  NT) A=(costnative -CKNS 2.5 -CKNWhat all "${PA[@]}" "${FF[@]}") ;;
  off) A=("${SA[@]}") ;;
  offK) A=("${SA[@]}" "${KF[@]}") ;;
  C3) A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}") ;;
  P3) A=("${SA[@]}" -ZTronSpikeRaster probe "${ALL[@]:2}" "${KF[@]}" "${P2[@]}" "${E3[@]}") ;;
  C3E) A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}" -ZTronE4 "${E4TOK:-fast,restskip,tickcache,bridgewarm,privwarm}") ;;
  C3EL) A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}" -ZTronE4 "${E4TOK:-fast,restskip,tickcache,bridgewarm,privwarm}" -ZTronE4LateProbe ${E4LP:-0.1}) ;;
  C3*) A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}" -ZTronE4 "${cfg#C3}") ;;
esac
WAIT=$WT_ bash $G/bin/costrun.sh $U $O $L $bid "${A[@]}" "${X[@]}" "${BW[@]}"
