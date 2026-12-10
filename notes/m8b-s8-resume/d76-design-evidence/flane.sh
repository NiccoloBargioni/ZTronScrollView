#!/bin/zsh
# d76:design platform-view (TextField) density check: flane.sh <udid> <tag>
D=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-eval/design
U=$1; T=$2
O=$D/shots/f-$T; mkdir -p $O; rm -f $O/done
COM=(-ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1 -ZTronSeamHeaderExtra field)
H=(-ZTronSeamHold 1 -ZTronSeamHoldProbe 0 -ZTronSeamHoldHeight 60)
$D/tools/shot.sh $U $O rest-off 5 $COM
$D/tools/shot.sh $U $O h60-off 6 $COM $H
$D/tools/shot.sh $U $O h60-skip 6 $COM $H -ZTronSpikeRaster exact
$D/tools/shot.sh $U $O h60-touch 6 $COM $H -ZTronSpikeRaster exact -ZTronSpikeRasterForeign touch -ZTronSpikeRasterLog 1
$D/tools/shot.sh $U $O h60-views 6 $COM $H -ZTronSpikeRaster exact -ZTronSpikeRasterForeign touch -ZTronSpikeRasterViews 1 -ZTronSpikeRasterLog 1
$D/tools/shot.sh $U $O after-touch 8 $COM -ZTronSpikePull 120 -ZTronSpikeRaster exact -ZTronSpikeRasterForeign touch
$D/tools/shot.sh $U $O after-views 8 $COM -ZTronSpikePull 120 -ZTronSpikeRaster exact -ZTronSpikeRasterForeign touch -ZTronSpikeRasterViews 1
touch $O/done
