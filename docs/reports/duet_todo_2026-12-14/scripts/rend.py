import sys, subprocess, importlib, pathlib, shutil
ROOT = pathlib.Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "tools"))
RESVG = shutil.which("resvg") or "resvg"   # resvg 0.44 on PATH, same as the factory
OUT = ROOT / "tests/artifacts/duet_todo_prev"
def png(svg_bytes, out):
    p = subprocess.run([RESVG, "-", "-c"], input=svg_bytes, capture_output=True, check=True)
    open(out, "wb").write(p.stdout); return out
def items(mod="duet_todo", only=None):
    m = importlib.import_module(f"asset_factory_2d.exporters.{mod}")
    for id, state, w, h, make, mg, ct in m.plan():
        if only and only not in id: continue
        yield id, state, w, h, make
if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[1] if len(sys.argv) > 1 else None
    for id, state, w, h, make in items(only=only):
        for sc in (1, 2):
            png(make(sc), str(OUT / f"{id}__{state}{'@2x' if sc==2 else ''}.png"))
    print("ok")
