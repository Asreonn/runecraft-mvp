"""Data fixes from VFX critic round 10 (MiMo, 22 Nov 2026): first-frame element stamps on bursts and deaths, droplets
for liquids, blood as an anime star + drops."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "data/vfx_styles_v1.json")
d = json.load(open(P)); F = d["families"]; EF = F["element_flip"]
stamp = lambda size, **kw: dict({"layer": "flip", "tex": "hit_star", "size": size, "life": 0.13, "hdr": 1.5, "tone": "deep", "stamp": 1}, **kw)
F["burst"] = [L for L in F["burst"] if not L.get("stamp")] + [stamp(0.6, world=True)]
for k, lst in d["deaths"].items():
    if k == "boss": continue
    d["deaths"][k] = [L for L in lst if not L.get("stamp")] + [stamp(0.32, world=True)]
drops = lambda size, **kw: dict({"layer": "flip", "tex": "drops", "size": size, "life": 0.45, "hdr": 1.0, "blend": "mix", "alpha": 1.0,
                                 "tone": "deep", "n": 3, "scatter": 1.0, "drops": 1}, **kw)
for el in ("poison", "water", "blood"):
    for kind, size in (("area", 0.22), ("burst", 0.3)):
        row = [L for L in EF[el].get(kind, []) if not L.get("drops")]
        EF[el][kind] = row + [drops(size, **({"world": True} if kind == "burst" else {}))]
EF["blood"]["area"] = [L for L in EF["blood"]["area"] if L.get("tex") != "hit_spike"] + [
    {"layer": "flip", "tex": "hit_spike", "size": 0.38, "life": 0.3, "hdr": 1.3, "tone": "deep"}]
open(P, "w").write(json.dumps(d, indent=1, ensure_ascii=False) + "\n")
print("round-10 fixes applied")
