#!/bin/bash
# cost78-count.sh <tree> <label>
S=/private/tmp/claude-501/s/040398301381/scratchpad/s12; U=$(cat $S/cost78.udid)
mkdir -p $S/cost78-out
cd $S/$1 && ZS_DEST="id=$U" scripts/test.sh -derivedDataPath $S/dd-$1 -only-testing:ZTronScrollViewTests/${3:-CostCountScratchTests} > $S/cost78-out/$2.txt 2>&1
echo rc=$? >> $S/cost78-out/$2.txt
