#!/usr/bin/env python3
"""hostidle.py <pid> [seconds=2]: while process <pid> lives, one line per interval:

    <monotonic seconds> <the host's idle CPU share over the interval, percent> <1-min load average>

The first column is the clock of the meter's rows (mach_absolute_time in seconds, CACurrentMediaTime in the app), so a sample
can be laid over a run. The load average of a saturated Mac wraps (lib.sh, calm); the idle share is read from the kernel's
CPU ticks and cannot. lane.sh runs this beside a batch (<lane>-b0.host.log) and writes its summary as HOSTIDLE in the status
file; phases.py files each run's lowest sample as the note host.idle.min and, with COST_IDLEMIN, voids the runs below it."""
import ctypes, ctypes.util, os, sys, time

lib = ctypes.CDLL(ctypes.util.find_library('c'))
lib.mach_host_self.restype = ctypes.c_uint
HOST = lib.mach_host_self()


def ticks():
    """The host's CPU ticks since boot: user, system, idle, nice (host_statistics, HOST_CPU_LOAD_INFO = 3)."""
    buf = (ctypes.c_uint * 4)()
    n = ctypes.c_uint(4)
    return list(buf) if lib.host_statistics(ctypes.c_uint(HOST), 3, buf, ctypes.byref(n)) == 0 else None


def alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except ProcessLookupError:
        return False
    except PermissionError:
        return True


def main():
    pid = int(sys.argv[1])
    step = float(sys.argv[2]) if len(sys.argv) > 2 else 2.0
    a = ticks()
    while alive(pid):
        time.sleep(step)
        b = ticks()
        if a and b:
            d = [(y - x) & 0xffffffff for x, y in zip(a, b)]
            if sum(d):
                print('%.2f %.0f %.2f' % (time.monotonic(), 100.0 * d[2] / sum(d), os.getloadavg()[0]), flush=True)
        a = b


if __name__ == '__main__':
    main()
