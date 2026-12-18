#!/usr/bin/env python3
# Takes the machine-wide UI-lane lock (a directory) as soon as it is free: polls os.mkdir every 2 ms (another session's chain
# re-takes it within tens of ms between its back-to-back lanes, so a 30 s or 0.2 s poll never gets a turn). Exits 0 holding it.
import os, sys, time
lock = sys.argv[1]
while True:
    try:
        os.mkdir(lock)
        sys.exit(0)
    except FileExistsError:
        time.sleep(0.002)
