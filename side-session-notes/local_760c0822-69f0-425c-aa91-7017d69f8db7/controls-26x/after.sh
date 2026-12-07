#!/bin/bash
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-competent-engelbart-ce0375/37cb43c2-d4c2-4e6b-94d0-75b8f5e3dbc4/scratchpad
$SP/matrix.sh f UIKitControlsUITests 265:A1C587D6-9D5F-45CD-8013-69C39FE7DCB2 185:85340644-810A-4C40-9580-E6EE26506697 175:B87DE726-E502-4737-B668-3D06AAE1EFA8
# 26.0 one lane at a time (two parallel 26.0 clones hung twice)
$SP/lane.sh f260 D6809C0F-F30E-4FF2-85CA-4B4B31FA5370 ddA preferred UIKitControlsUITests > $SP/out/lane-f260-pref.txt 2>&1
$SP/lane.sh f260 D6809C0F-F30E-4FF2-85CA-4B4B31FA5370 ddA forced UIKitControlsUITests > $SP/out/lane-f260-forced.txt 2>&1
echo AFTERDONE | tee -a $SP/results.txt
