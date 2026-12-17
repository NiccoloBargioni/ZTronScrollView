#!/bin/bash
D=/private/tmp/claude-501/s/817649778206/scratchpad/p4
W=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/picker-s4
U=913D3F92-49B4-4127-B909-E40DBC00BA90
T=ZTronScrollViewDemoUITests/UIKitControlsUITests
rm -f $D/logs/ui-s0x-def-27.log $D/logs/ui-s0x-nat-27.log
$D/uilane.sh $W s0x-def-27 $U $D/dd-default -only-testing:$T/testWheelsPagerSliderTMP -only-testing:$T/testWheelsPagerSliderAbsorbing
$D/uilane.sh $W s0x-nat-27 $U $D/dd-default --native -only-testing:$T/testWheelsPagerSliderAbsorbing -only-testing:$T/testWheelsPlainSliderAbsorbing
echo done > $D/logs/s0x.done
