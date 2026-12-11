#!/usr/bin/env python3
"""Specialization tree v2 (Claude, 2026-11-23; design docs/archive/design/skill_tree_v2.md).

User: "the skill tree should be understandable, simple, give a sense of growth and not be so dense that it scares you;
most of it can become artifacts". v1 had 202 nodes (only 58 with an effect). v2 keeps the 22 effects that grow the
player's *control and information* in four straight branches from the hub; the 36 combat-rule tweaks become artifacts
(data/artifacts_v1.json `grants_effect`).

Node ids are the v1 ids of the kept effects, so names / texts (i18n meta_name), effect ids and params (meta_registry_v1)
and existing saves keep working; only the wiring, types and costs change. All five v1 oaths map to the hub U00, so old
profiles stay valid (unknown v1 ids are dropped by the free repair, their points return).

Writes data/meta/specialization_v2.json + data/meta/specialization_layout_v2.json (deterministic).
"""
import json, math, os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
V1 = json.load(open(os.path.join(ROOT, "data/meta/specialization_v1.json")))
BY = {n["id"]: n for n in V1["nodes"]}

# branch key, Turkish title, arm angle (deg, y down), [(v1 node id, cost)] from the hub outwards; last = keystone
BRANCHES = [
    ("B1", "Komutan — Hedefleme", -45.0, [("U06", 1), ("U11", 1), ("UT06", 1), ("UT10", 2), ("UT13", 2), ("U09", 2), ("UT22", 3)]),
    ("B2", "Tüccar — Pazar ve Teklif", 45.0, [("UM01", 1), ("UM02", 1), ("UM10", 1), ("UM06", 2), ("UM14", 3)]),
    ("B3", "Eser Ustası", 135.0, [("UA01", 1), ("UA03", 1), ("UA07", 2), ("UA05", 3)]),
    ("B4", "Bilge — Bilgi ve Düzen", 225.0, [("UC01", 1), ("UP03", 1), ("UP08", 1), ("UP01", 2), ("UT01", 2), ("UT14", 3)]),
]
R0, STEP = 160.0, 125.0
NAME_FIX = {"UP08": "Zehir Hasarı Ayrımı"}      # v1 name "süreli hasar Kaynak Ayrımı" read as a sentence fragment


def node_type(i, n):
    return "keystone" if i == n - 1 else ("notable" if i >= n - 3 else "road")


def main():
    hub = dict(BY["U00"])
    hub.update({"type": "origin", "cost": 0, "neighbors_any": [], "requires_active_all": [], "required_discovery_all": [],
                "section": "B0"})
    nodes, pos = [hub], {"U00": [0.0, 0.0]}
    wedges, names, order = {}, {}, []
    for key, title, ang, chain in BRANCHES:
        order.append(key)
        names[key] = title
        wedges[key] = [ang - 45.0, ang + 45.0]
        prev = "U00"
        for i, (nid, cost) in enumerate(chain):
            v1 = dict(BY[nid])
            v1["name_tr"] = NAME_FIX.get(nid, v1["name_tr"])
            n = {"id": nid, "type": node_type(i, len(chain)), "cost": cost, "neighbors_any": [prev],
                 "requires_active_all": [], "required_discovery_all": [], "name_tr": v1["name_tr"], "text_tr": v1["text_tr"],
                 "section": key}
            nodes.append(n)
            r = R0 + STEP * i
            a = math.radians(ang)
            pos[nid] = [round(math.cos(a) * r, 2), round(math.sin(a) * r, 2)]
            prev = nid
    origins = {o: "U00" for o in V1["origins"]}       # every v1 oath → the single hub (old profiles stay valid)
    spec = {"version": 2, "source": "tools/meta/spec_v2.py (design docs/archive/design/skill_tree_v2.md)", "currency": V1["currency"],
            "hub": "U00", "capacity_max": V1["capacity_max"], "origins": origins, "exclusive_groups": {}, "nodes": nodes}
    layout = {"version": 2, "source": "tools/meta/spec_v2.py", "units": "web units; hub at (0,0), y down",
              "bridge_ring_r": R0 + STEP * 7, "routes": {}, "sector_order": order, "sector_names": names, "wedges": wedges,
              "nodes": pos}
    open(os.path.join(ROOT, "data/meta/specialization_v2.json"), "w").write(json.dumps(spec, indent=1, ensure_ascii=False) + "\n")
    open(os.path.join(ROOT, "data/meta/specialization_layout_v2.json"), "w").write(json.dumps(layout, indent=1, ensure_ascii=False) + "\n")
    print("v2: %d nodes, %d points total" % (len(nodes), sum(n["cost"] for n in nodes)))


if __name__ == "__main__":
    main()
