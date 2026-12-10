#!/bin/bash
# buildv.sh <name> <bid> <flags...>: builds the scratch tree s with SWIFT_ACTIVE_COMPILATION_CONDITIONS and installs apps/<name>.app
source "/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/m8b-s8-resume/d100/cost69/bin/lib.sh"
name=$1; bid=$2; shift 2
exec "$NB/build.sh" "$S11/d100-cost69/s" "$name" Debug "$bid" "SWIFT_ACTIVE_COMPILATION_CONDITIONS=\$(inherited) $*"
