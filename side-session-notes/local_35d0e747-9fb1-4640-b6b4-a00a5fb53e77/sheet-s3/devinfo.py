import json, subprocess, sys
udid = sys.argv[1]
d = json.loads(subprocess.check_output(['xcrun','simctl','list','devices','-j']))
for rt, devs in d['devices'].items():
    for x in devs:
        if x['udid'] == udid:
            print(x.get('deviceTypeIdentifier',''), rt)
            sys.exit(0)
sys.exit(1)
