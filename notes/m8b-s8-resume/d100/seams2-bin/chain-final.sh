#!/bin/bash
B="/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/seams2-bin"; OUT=/private/tmp/claude-501/s/811058051006/scratchpad/s11/s2work/out; WT=/private/tmp/claude-501/s/811058051006/scratchpad/s11/d100-seams2
SU=$(cat "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/seams-logs/suites.txt")
"$B/unit3.sh" f27 iOS-27-0 iPhone-18-Pro $OUT $WT $SU ZTronScrollViewTests/NativeSeamParityTests ZTronScrollViewTests/SeamProbeTests
"$B/unit3.sh" f175 iOS-17-5 iPhone-15-Pro $OUT $WT $SU ZTronScrollViewTests/NativeSeamParityTests ZTronScrollViewTests/SeamProbeTests
"$B/unit3.sh" f186 iOS-18-6 iPhone-16-Pro $OUT $WT ZTronScrollViewTests/SeamProbeTests
"$B/unit3.sh" f265 iOS-26-5 iPhone-17-Pro $OUT $WT ZTronScrollViewTests/SeamProbeTests
LOAD=24 "$B/unit3.sh" l84-27 iOS-27-0 iPhone-18-Pro $OUT $WT "ZTronScrollViewTests/SeamProbeTests/aClockMotionStartedOutsideATickDrawsNoEnd(path:)" "ZTronScrollViewTests/SeamProbeTests/aCommandMadeInsideATickDrawsNoEnd(path:kind:)"
LOAD=24 "$B/unit3.sh" l84-175 iOS-17-5 iPhone-15-Pro $OUT $WT "ZTronScrollViewTests/SeamProbeTests/aClockMotionStartedOutsideATickDrawsNoEnd(path:)" "ZTronScrollViewTests/SeamProbeTests/aCommandMadeInsideATickDrawsNoEnd(path:kind:)"
echo CHAIN DONE > $OUT/chain-final.status
