#!/bin/bash
# cost6-E after.sh <pid> <cmd...>: run cmd after pid exits (sim exclusivity between my own chains)
p=$1; shift; while kill -0 $p 2>/dev/null; do sleep 15; done; exec "$@"
