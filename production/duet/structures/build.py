"""Run model scripts. Usage: python3 build.py [--preview] [-j N] id [id ...]"""
import os, subprocess, sys, json, re
from concurrent.futures import ThreadPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[1:]
env = dict(os.environ)
if "--preview" in args:
    args.remove("--preview"); env["PREVIEW"] = "1"
j = 1
if "-j" in args:
    i = args.index("-j"); j = int(args[i + 1]); del args[i:i + 2]
statf = os.path.join(HERE, "stats.json")
stats = json.load(open(statf)) if os.path.exists(statf) else {}
def run(mid):
    r = subprocess.run([sys.executable, os.path.join(HERE, mid, mid + ".py")], env=env,
                       capture_output=True, text=True)
    m = re.search(r"\[%s\] faces=(\d+) tris=(\d+)" % mid, r.stdout)
    if r.returncode or not m:
        return mid, None, (r.stdout + r.stderr)[-1500:]
    return mid, int(m.group(2)), ""
with ThreadPoolExecutor(j) as ex:
    for mid, tris, err in ex.map(run, args):
        if tris is None:
            print("FAIL", mid, err)
        else:
            stats[mid] = tris; print("ok", mid, tris)
json.dump(stats, open(statf, "w"), indent=1, sort_keys=True)
