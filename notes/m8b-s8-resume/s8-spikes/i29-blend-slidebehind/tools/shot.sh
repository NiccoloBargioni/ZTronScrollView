#!/bin/bash
# usage: shot.sh <udid> <out.png> <wait-s> -- <launch args...>
udid="$1"; out="$2"; wait="$3"; shift 3; [ "$1" = "--" ] && shift
xcrun simctl terminate "$udid" dev.ztron.ZTronScrollViewDemo >/dev/null 2>&1
xcrun simctl launch "$udid" dev.ztron.ZTronScrollViewDemo "$@" >/dev/null || exit 1
sleep "$wait"
xcrun simctl io "$udid" screenshot --type=png "$out" >/dev/null 2>&1 || exit 1
xcrun simctl terminate "$udid" dev.ztron.ZTronScrollViewDemo >/dev/null 2>&1
echo "$out"
