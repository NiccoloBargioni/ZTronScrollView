#!/bin/bash
# usage: sync-wt.sh <sha>   -- moves the experiment tree to <sha> and re-applies the throwaway test patches (ZS_PAN_MODE everywhere, probes)
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-sharp-banach-dadf23/e38f44ae-2249-4580-846c-96f5c5be9943/scratchpad
cd $SP/wt || exit 1
git checkout -q -- . && git checkout -q --detach "$1" || exit 1
cp $SP/ZZPanMode.swift $SP/ZZModeProbeUITests.swift Demo/ZTronScrollViewDemoUITests/
for f in NestedPagerUITests ZoomUITests TargetsUITests PagerUITests ImageUITests ResizeUITests RefreshUITests ObservationUITests; do
  sed -i '' -E '/app\.launchArguments = /s/$/ + zsPanModeArgs/' Demo/ZTronScrollViewDemoUITests/$f.swift
done
git log --oneline -1
# mixed-topology probe (exp tree only)
cp $SP/mixed/ZZMixedScreen.swift Demo/ZTronScrollViewDemo/ZZMixedScreen.swift
cp $SP/mixed/ZZMixedProbeUITests.swift Demo/ZTronScrollViewDemoUITests/ZZMixedProbeUITests.swift
grep -q 'case "mixed"' Demo/ZTronScrollViewDemo/DemoApp.swift || sed -i '' 's/            case "sheet": SheetScreen()/            case "sheet": SheetScreen()\
            case "mixed": MixedScreen()/' Demo/ZTronScrollViewDemo/DemoApp.swift
cp $SP/ZZLoadMoreProbeUITests.swift Demo/ZTronScrollViewDemoUITests/ZZLoadMoreProbeUITests.swift
cp $SP/ZZFlingProbeUITests.swift Demo/ZTronScrollViewDemoUITests/ZZFlingProbeUITests.swift
cp $SP/ZZCatchDragProbeUITests.swift Demo/ZTronScrollViewDemoUITests/ZZCatchDragProbeUITests.swift
