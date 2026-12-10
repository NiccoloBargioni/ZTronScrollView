#!/bin/bash
# cost5-E lane5.sh <tag> <udid> <D|R> [parts="B1 AP B2"]: one timing lane on the engine build (E5 = E + port + D11 port + lean slots,
# tokens fast,restskip,tickcache,bridgewarm): B1 = NT offK E (16 reps x n f L M, interleaved ABAB rotated), AP = seam-lab appear off E
# (12 reps), B2 = offK E (16 reps x n f L M; the second independent start-row batch). FORCED=1 for 27.0 f. Cost lock per batch (plane/ape).
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
TAG=$1; U=$2; CFG=$3; PARTS=${4:-B1 AP B2}
if [ $CFG = D ]; then E=$BP.ed; else E=$BP.er; fi
for p in $PARTS; do
  case $p in
    B1) NB=$E EB=$E LANE=$TAG bash $G/bin/plane.sh $U B1$TAG 16 "n f L M" "NT offK E" > $G/logs/B1$TAG.out 2>&1 ;;
    B2) NB=$E EB=$E LANE=$TAG bash $G/bin/plane.sh $U B2$TAG 16 "n f L M" "offK E" > $G/logs/B2$TAG.out 2>&1 ;;
    AP) EB=$E LANE=$TAG bash $G/bin/ape.sh $U AP$TAG 12 "off E" > $G/logs/AP$TAG.out 2>&1 ;;
  esac
  echo "PART $p $TAG DONE $(date +%T)" >> $G/logs/lanes.out
  sleep 90
done
echo "LANE $TAG DONE $(date +%T)" >> $G/logs/lanes.out
