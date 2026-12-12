#!/bin/bash
# buildv.sh <name> <bid> <flags...>: builds the scratch tree s with SWIFT_ACTIVE_COMPILATION_CONDITIONS and installs apps/<name>.app
source "/private/tmp/claude-501/s/040398301381/scratchpad/s12/c78bin/d100_cost69_bin/lib.sh"
name=$1; bid=$2; shift 2
exec "$NB/build.sh" "$S11/d100-cost69/s" "$name" Debug "$bid" "SWIFT_ACTIVE_COMPILATION_CONDITIONS=\$(inherited) $*"
