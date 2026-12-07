import lldb, time
OUT = None
def tick(frame, bp_loc, extra, internal_dict):
    d0 = frame.FindRegister('d0').GetValueAsUnsigned()
    import struct
    s = struct.unpack('d', struct.pack('Q', d0))[0]
    with open(OUT, 'a') as f: f.write('%.4f\tTICK\t%.5f\n' % (time.time(), s))
    return False
def draw(frame, bp_loc, extra, internal_dict):
    th = frame.GetThread()
    x0 = frame.FindRegister('x0').GetValueAsUnsigned()
    c = '|'.join((th.GetFrameAtIndex(i).GetFunctionName() or '?')[:50] for i in range(1, 6))
    with open(OUT, 'a') as f: f.write('%.4f\tDRAW\t%x\t%s\t%s\n' % (time.time(), x0, frame.GetFunctionName(), c))
    return False
def mark(frame, bp_loc, extra, internal_dict):
    with open(OUT, 'a') as f: f.write('%.4f\tMARK\t%s\n' % (time.time(), frame.GetFunctionName()))
    return False
