#!/bin/bash
# SHEET-s5 row lanes for one OS: rows.sh <label> <base-udid> [extra SPARGS for the proxy configs]
# Native baselines, the proxy (R1), same-axis nesting (zz / nz / zn), R2, occlusion marks, our refresher, ours (zoom).
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-silly-poitras-7287e7/f86631f8-2852-46df-9381-f98a8fae0da3/scratchpad
cd "$SP" || exit 1
label="$1"; base="$2"; px="${3:+$3 }"
R=SheetRowsUITests
K=$R/testK1_sliderThumbRight,$R/testK2_sliderThumbUp,$R/testK3_sliderTrackUp,$R/testK4_stepperTap,$R/testK5_stepperUp,$R/testK6_wheelPickerUp,$R/testK7_datePickerUp,$R/testK8_colorWellUp,$R/testK9_textFieldUp,$R/testK10_textFieldTapLarge,$R/testK11_textFieldTapMedium,$R/testK12_buttonTap,$R/testK13_buttonUp,$R/testK14_buttonDownMedium,$R/testK15_keyboardThenUp,$R/testK16_keyboardThenDown
G=$R/testG1_innerUp,$R/testG2_innerDown,$R/testG3_outerUp,$R/testG4_innerUpMedium,$R/testG5_innerDownMedium,$R/testG6_innerSwipeLeftH,$R/testG7_innerUpH,$R/testG8_innerDownMediumH
Z=$R/testZ1_pinch,$R/testZ2_doubleTap,$R/testZ3_doubleTapThenPanLeft,$R/testZ4_mediumTopDown,$R/testZ5_pinchMedium,$R/testZ6_doubleTapThenDown
H=$R/testH1_headerMediumTopDown,$R/testH2_headerLargeTopUp,$R/testH3_headerLargeOnlyNoDismissDown,$R/testH4_headerLargeMidDown
Q=$R/testQ1_pushThenUp,$R/testQ2_pushThenEdgeBack,$R/testQ3_pushMediumTopDown,$R/testQ4_pushMidDown
O=$R/testO1_overlayUpLarge,$R/testO2_overlayUpMedium,$R/testO3_overlayDownLarge,$R/testO4_overlayMidDown,$R/testO5_besideOverlayUpLarge,$R/testO6_besideOverlayMediumTopDown
F=$R/testF1_largeTopFlickUp,$R/testF2_largeMidFlickUp,$R/testF3_mediumMidFlickDown
PAR7=testB3_largeScrolledFlickDown,testA2_mediumTopFlickDown,testC4_mediumTopLongUp,testB1_largeScrolledDown,testD1_largeScrolledDownPastTheTop,testD2_largeNearTopOneLongDrag,testM1_mediumScrolledDown
OCC=testA1_mediumTopDown,testC4_mediumTopLongUp,testB1_largeScrolledDown,testC1_mediumTopUp
REF=testR1_refreshableMediumTopDown,testR2_refreshableLargeTopDown
cfgs=(
  "native|||$K,$G,$H,$Q,$O,$F,$REF"
  "proxy|${px% }||$K,$H,$Q,$O,$F,$Z,$PAR7"
  "proxy|${px}-ZTronSheetNest zz||$G"
  "proxy|${px}-ZTronSheetNest nz||$G"
  "proxy|${px}-ZTronSheetNest zn||$G"
  "proxy|${px}-ZTronSheetRelease r2||$F,$PAR7"
  "proxy|${px}-ZTronSheetOcclusion press||$O,$OCC"
)
case "$label" in *175*) ;; *) cfgs+=("proxy|${px}-ZTronSheetOcclusion repr||$O,$OCC");; esac
# The hit route again after b11f098 (layout out of SwiftUI's update): the whole suite on 27.0, the pager and nav cases on 17.5.
HIT="-ZTronSheetProxyRoute anchorless -ZTronSheetAXHost hit"
PN=testP1_pagerInSheetSwipe,testP2_pagerInSheetMediumTopUp,testP3_pagerInSheetScrolledDown,testP4_pagerInSheetMediumStripUp,testP5_pagerInSheetLargeStripDown,testP6_pagerInSheetLargeTopDown,testP7_pagerInSheetMediumTopDown,testP8_pagerInSheetMediumScrolledDown,testN1_navMediumTopDown,testN2_navLargeScrolledDown,testN3_navMediumTopUp
case "$label" in rows27) cfgs=("proxy|$HIT||" "${cfgs[@]}");; rows175) cfgs=("proxy|$HIT||$PN" "${cfgs[@]}");; esac
# Controls with the proxy cancelling control touches (56ad2b0), and Q2 with the popped-scroller harness (6f4a7f7).
cfgs+=("proxy|-ZTronSheetProxyCancel||$K,$R/testQ2_pushThenEdgeBack" "native|||$R/testQ2_pushThenEdgeBack")
cfgs+=(
  "proxy|${px}-ZTronSheetProxyRefresh -ZTronSheetOurRefresher||$REF,testA1_mediumTopDown"
  "proxy|${px}-ZTronSheetProxyRefresh||$REF"
  "proxy|-ZTronSheetProxyRoute anchorless -ZTronSheetAXHost hit -ZTronSheetProxyRefresh||$REF,testA1_mediumTopDown"
  "ours|||$Z"
)
echo "LANE $label begin $(date +%T) configs=${#cfgs[@]}" >> results.txt
./lane2.sh "$label" "$base" "${cfgs[@]}"
echo "LANE $label end $(date +%T) rc=$?" >> results.txt
