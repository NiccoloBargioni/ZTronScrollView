#!/bin/bash
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-gallant-rubin-fc758d/49a4885d-bb15-468d-9ba1-6d1e1e5413a9/scratchpad
U27=400B5E69-A8F3-4DEB-8113-3CD4D6EBE2A7; U175=75CAC4F8-0386-4D79-A1C6-03DD003BEDA3; U185=FCE76010-BCE2-43F5-AD1D-699D03B7CE03; U265=D8C2F4E6-1081-4A79-99DC-7CC057D255EC
W="UIKitControlsUITests/testWheelDatePickerTurnsTheMonthWheel UIKitControlsUITests/testCompactDatePickerDragMeasure"
for t in PlainDatePicker PlainPicker PlainSlider NestedDatePicker NestedPicker NestedSlider PagerDatePicker PagerPicker PagerHorizontalSwipeOnTheWheelMeasure PlainFillerDragScrolls PagerFillerSwipePages; do W="$W UIKitControlsUITests/testWheels$t"; done
TRIO="UIKitControlsUITests ButtonDragUITests PanUITests"
run() { "$SP/lane.sh" "$@"; sleep 90; }
case "$1" in
  a) true
     run n27 $U27 dd-picker "--picker --native" $W
     run b27 $U27 dd-default "" $W ;;
  b) run p175 $U175 dd-picker "--picker" $TRIO
     run n175 $U175 dd-picker "--picker --native" $W
     run b175 $U175 dd-default "" $W ;;
  c) run p185 $U185 dd-picker "--picker" $TRIO
     run n185 $U185 dd-picker "--picker --native" $W
     run b185 $U185 dd-default "" $W ;;
  d) run p265 $U265 dd-picker "--picker" $TRIO
     run n265 $U265 dd-picker "--picker --native" $W
     run b265 $U265 dd-default "" $W ;;
esac
