#!/bin/zsh
# d76:design container check: clane.sh <udid> <tag> [extra launch args]
D=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-eval/design
U=$1; T=$2; shift 2; X=("$@")
O=$D/shots/c-$T; mkdir -p $O; rm -f $O/done
COM=(-ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1 -ZTronSeamContentText 1 $X)
H=(-ZTronSeamHold 1 -ZTronSeamHoldProbe 0 -ZTronSeamHoldHeight 60)
$D/tools/shot.sh $U $O rest-off 5 $COM
$D/tools/shot.sh $U $O h60-off 6 $COM $H
$D/tools/shot.sh $U $O h60-proto 6 $COM $H -ZTronSpikeRaster exact -ZTronSpikeRasterLog 1
$D/tools/shot.sh $U $O h60-clip 6 $COM $H -ZTronSpikeRaster exact -ZTronSpikeRasterLog 1 -ZTronSpikeRasterBound clip
$D/tools/shot.sh $U $O h60-outer 6 $COM $H -ZTronSpikeRaster exact -ZTronSpikeRasterLog 1 -ZTronSpikeRasterBound outer
$D/tools/shot.sh $U $O pull-off 3.2 $COM -ZTronSpikePull 120
$D/tools/shot.sh $U $O pull-proto 3.2 $COM -ZTronSpikePull 120 -ZTronSpikeRaster exact -ZTronSpikeRasterLog 1
$D/tools/shot.sh $U $O pull-outer 3.2 $COM -ZTronSpikePull 120 -ZTronSpikeRaster exact -ZTronSpikeRasterLog 1 -ZTronSpikeRasterBound outer
$D/tools/shot.sh $U $O after-proto 8 $COM -ZTronSpikePull 120 -ZTronSpikeRaster exact
$D/tools/shot.sh $U $O after-outer 8 $COM -ZTronSpikePull 120 -ZTronSpikeRaster exact -ZTronSpikeRasterBound outer
$D/tools/shot.sh $U $O rest-outer 5 $COM -ZTronSpikeRaster exact -ZTronSpikeRasterBound outer
touch $O/done
