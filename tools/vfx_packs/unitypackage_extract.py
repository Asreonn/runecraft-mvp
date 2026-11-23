"""Unpack a .unitypackage (tar.gz of <guid>/{asset,pathname}) into OUT/<pathname> without running anything from it.
    python3 -I tools/vfx_packs/unitypackage_extract.py PACKAGE OUT [ext,ext]"""
import sys, tarfile, os
pkg, out = sys.argv[1], sys.argv[2]
exts = tuple(sys.argv[3].split(",")) if len(sys.argv) > 3 else None
names, assets = {}, {}
with tarfile.open(pkg, "r:gz") as t:
    for m in t.getmembers():
        parts = m.name.strip("./").split("/")
        if len(parts) != 2 or not m.isfile():
            continue
        g, kind = parts
        if kind == "pathname":
            names[g] = t.extractfile(m).read().decode("utf-8", "replace").splitlines()[0].strip()
        elif kind == "asset":
            assets[g] = m
    n = 0
    for g, m in assets.items():
        p = names.get(g)
        if not p or (exts and not p.lower().endswith(exts)):
            continue
        p = os.path.normpath(p).lstrip("./")
        if p.startswith(".."):
            continue
        dst = os.path.join(out, p)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        with open(dst, "wb") as f:
            f.write(t.extractfile(m).read())
        n += 1
print("extracted", n)
