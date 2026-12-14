import sys, numpy as np, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import glb, roadgen as rg
OUT = sys.argv[1] if len(sys.argv) > 1 else "out"     # folder written by roadgen.py
OPEN = {"path_straight": "NS", "path_straight_specks": "NS", "path_corner": "NE", "path_t": "NES", "path_cross": "NESW", "path_end": "S",
        "river_straight": "EW", "river_corner": "NE", "river_t": "NEW", "river_cross": "NESW", "river_end": "S", "bridge_crossing": ""}
def edge(H, side):  # profile read left->right when looking from outside? use canonical: N row j=0? raster rows k = z index (k=0 north)
    return {"N": H[0, :], "S": H[-1, :], "E": H[:, -1], "W": H[:, 0]}[side]
bad = 0
for b in rg.PAL:
    ref = {}
    for t, op in OPEN.items():
        H, C = glb.raster(f"{OUT}/{b}/{t}.glb")
        fam = "river" if t.startswith("river") else "path"
        for side in "NESW":
            prof = edge(H, side)
            if t == "bridge_crossing":
                continue
            if side in op:
                key = (fam,)
                exp = np.where((np.arange(50) >= 12) & (np.arange(50) <= 37), -1 if fam == "path" else -3, 0)
                if fam == "river": exp[[10, 11, 38, 39]] = -1
                if not (prof == exp).all(): bad += 1; print("open mismatch", b, t, side, prof.tolist())
            else:
                if not (prof == 0).all(): bad += 1; print("closed not flat", b, t, side, prof.tolist())
    for t in ["camp_ground_inner","camp_ground_edge","camp_ground_corner","camp_ground_inner_corner"]:
        H, C = glb.raster(f"{OUT}/{b}/{t}.glb")
        assert (H == 0).all()
print("seam problems:", bad)
