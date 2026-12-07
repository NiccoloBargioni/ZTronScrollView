#!/bin/bash
# cost5-E vrun.sh <udid> <outdir> <label> [extra]: label <scen>-<sp>-<cfg>-<rep>; sp n (1 s pull at 1 s) | f (0.3 s at 1 s) | L (1 s at 4 s) | M (0.3 s at 4 s)
# Meter starts 0.4 s (n, f) / 0.7 s (L, M: launch latency, cost4-T's void) before the nominal pull.
# cfg: NT (costnative in app $NB), F (seam lab, app $FB), T (seam lab, app $TB), off / offK / C3 / E (seam lab, engine app $EB with flags)
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
U=$1; O=$2; L=$3; shift 3; X=("$@"); E4T=${E4TOK:-fast,restskip,tickcache,bridgewarm}
IFS=- read -r sc sp cfg rep <<<"$L"
case $sp in
  n) PA=(-ZTronSpikePullDur 1 -ZTronSpikePullHold 1); T0=0.6; W=4.3; WT_=6.5 ;;
  f) PA=(-ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1); T0=0.6; W=2.6; WT_=4.8 ;;
  L) PA=(-ZTronSpikePullDur 1 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 4); T0=3.3; W=4.4; WT_=9.5 ;;
  M) PA=(-ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1 -ZTronSpikePullDelay 4); T0=3.3; W=2.9; WT_=7.8 ;;
esac
BW=(-ZTronGapCBusy $T0,$W)
FF=(); [ "${FORCED:-0}" = 1 ] && FF=(-ZTronForceAllFallbacks)
SA=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull 360 "${PA[@]}" "${FF[@]}")
case $cfg in
  NT) bid=${NB:?}; A=(costnative -CKNS 2.5 -CKNWhat all "${PA[@]}" "${FF[@]}") ;;
  F) bid=${FB:?}; A=("${SA[@]}") ;;
  T) bid=${TB:?}; A=("${SA[@]}") ;;
  off) bid=${EB:?}; A=("${SA[@]}") ;;
  offK) bid=${EB:?}; A=("${SA[@]}" "${KF[@]}") ;;
  C3) bid=${EB:?}; A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}") ;;
  E) bid=${EB:?}; A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}" -ZTronE4 "$E4T${E4X:-}") ;;
  Eb|Ef|E0|Ens|Efd|Epd|Ed|EL|ELf|ELfd) bid=${EB:?}; B4=fast,restskip,tickcache,bridgewarm
    case $cfg in Eb) T=$B4,privwarmb ;; Ef) T=$B4,fwarm ;; E0) T=$B4 ;; Ens) T=$E4T,noset ;; Efd) T=$B4,fwarm,drywarm ;; Epd) T=$B4,privwarm,drywarm ;;
      Ed) T=$B4,drywarm ;; EL) T=$E4T ;; ELf) T=$B4,fwarm ;; ELfd) T=$B4,fwarm,drywarm ;; esac
    E3X=(-ZTronE3 gate,objckvo); case $cfg in EL*) E3X=(-ZTronE3 gate,objckvo,lean) ;; esac
    A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3X[@]}" -ZTronE4 "$T${E4X:-}") ;;
  Ebs) bid=${EB:?}; A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}" -ZTronE4 "$E4T${E4X:-}" -ZTronE6Slots boundslot) ;;
  Eb0) bid=${EB:?}; A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}" -ZTronE4 "$E4T${E4X:-}" -ZTronE6Slots nobound) ;;
  En|Ens2) bid=${EB:?}; case $cfg in En) T=$E4T,nosnd ;; Ens2) T=$E4T,noset ;; esac
    A=("${SA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}" -ZTronE4 "$T${E4X:-}") ;;
  P3t|P3i|P3b|P3o|P3x|P3z) bid=${EB:?}; case $cfg in P3x) Z=noinner,nobound ;; P3z) Z=noinner,nobound,notick ;; P3t) Z=notick ;; P3i) Z=noinner ;; P3b) Z=nobound ;; P3o) Z=innerout ;; esac
    A=("${SA[@]}" -ZTronSpikeRaster probe "${ALL[@]:2}" "${KF[@]}" "${P2[@]}" "${E3[@]}" -ZTronE6Slots $Z) ;;
  P3) bid=${EB:?}; A=("${SA[@]}" -ZTronSpikeRaster probe "${ALL[@]:2}" "${KF[@]}" "${P2[@]}" "${E3[@]}") ;;
esac
WAIT=${WAITX:-$WT_} bash $G/bin/costrun.sh $U $O $L $bid "${A[@]}" "${X[@]}" "${BW[@]}"
