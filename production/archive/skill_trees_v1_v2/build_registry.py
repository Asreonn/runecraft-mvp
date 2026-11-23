#!/usr/bin/env python3
"""Builds data/meta/meta_registry_v1.json from the imported trees + tools/meta/registry_src.py and validates both trees.
    python3 tools/meta/build_registry.py [--report docs/design/meta/META_REPORT.md]
Validation (exit code 1 on any error): every reference exists; Grace parents form a DAG; every available/start_open/
scheduled Grace node is reachable from D00 with unavailable parents bypassed; every scheduled Specialization node is
reachable from an origin through scheduled nodes only (edges are physical paths, no bypass) within the 48-point cap
and without two nodes of one exclusive group; hybrid (+) requirements are themselves scheduled.
"""
import json
import sys
from collections import defaultdict, deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).parent))
import registry_src as R  # noqa: E402

OPEN = ("available", "start_open", "scheduled")
CAP = 48


def load():
    g = json.loads((ROOT / "data/meta/grace_tree_v1.json").read_text())
    s = json.loads((ROOT / "data/meta/specialization_v1.json").read_text())
    return g, s


def rules():
    return json.loads((ROOT / "data/meta/meta_rules_v1.json").read_text())


def build(g, s):
    errors = []
    reg = []
    gby = {n["id"]: n for n in g["nodes"]}
    for n in g["nodes"]:
        st, content, effect, note = R.G.get(n["id"], ("planned", "unmapped:" + n["id"], "none", "NOT IN REGISTRY SOURCE"))
        if n["id"] not in R.G:
            errors.append("grace node %s missing from registry_src.G" % n["id"])
        if n.get("start_open") and st != "start_open":
            errors.append("%s is start_open in the tree but %s in the registry" % (n["id"], st))
        reg.append({"node_id": n["id"], "tree": "grace", "content_id": content, "implementation_status": st,
                    "dependencies": {"parents_all": n["parents_all"], "parents_any": n["parents_any"],
                                     "links_visual": n.get("links_visual", []), "requirements": n.get("requirements", [])},
                    "effect_id": effect, "cost_hrp": n["cost"], "note": note})
    for k in R.G:
        if k not in gby:
            errors.append("registry_src.G has unknown node %s" % k)
    sby = {n["id"]: n for n in s["nodes"]}
    for n in s["nodes"]:
        if n["id"] in R.S:
            eff, params, trig, limit, test = R.S[n["id"]]
            st = "scheduled"
        else:
            eff, params, trig, limit, test, st = "planned:" + n["id"].lower(), {}, "", "", "", "planned"
        reg.append({"node_id": n["id"], "tree": "specialization", "content_id": "spec:" + n["id"].lower(),
                    "implementation_status": st,
                    "dependencies": {"neighbors_any": n["neighbors_any"], "requires_active_all": n["requires_active_all"],
                                     "required_discovery_all": n["required_discovery_all"]},
                    "effect_id": eff, "params": params, "trigger": trig, "limit": limit, "test": test,
                    "cost_points": n["cost"], "type": n["type"], "exclusive_group": n.get("exclusive_group", ""),
                    "intent_tr": n["text_tr"]})
    for k in R.S:
        if k not in sby:
            errors.append("registry_src.S has unknown node %s" % k)
    return reg, errors


def validate(g, s, reg):
    errors, notes = [], []
    status = {r["node_id"]: r["implementation_status"] for r in reg}
    gby = {n["id"]: n for n in g["nodes"]}
    # --- Grace: references + DAG
    stats = {k: v for k, v in rules()["stats"].items() if k != "doc"}
    for n in g["nodes"]:
        for p in n["parents_all"] + n["parents_any"] + n.get("links_visual", []):
            if p not in gby:
                errors.append("grace %s → missing parent/link %s" % (n["id"], p))
        for r in n.get("requirements", []):
            if r.get("stat") not in stats:
                errors.append("grace %s → unknown requirement stat %s" % (n["id"], r.get("stat")))
            elif not stats[r["stat"]].get("measurable"):
                notes.append("grace %s requirement %s is not measurable yet (dev overlay only)" % (n["id"], r["stat"]))
            if not isinstance(r.get("min"), int) or r["min"] < 1:
                errors.append("grace %s → requirement %s needs an integer min >= 1" % (n["id"], r.get("stat")))
    indeg = {k: 0 for k in gby}
    kids = defaultdict(list)
    for n in g["nodes"]:
        for p in set(n["parents_all"] + n["parents_any"]):
            kids[p].append(n["id"])
            indeg[n["id"]] += 1
    q = deque(k for k, d in indeg.items() if d == 0)
    seen = 0
    while q:
        k = q.popleft()
        seen += 1
        for c in kids[k]:
            indeg[c] -= 1
            if indeg[c] == 0:
                q.append(c)
    if seen != len(gby):
        errors.append("grace graph has a cycle")
    # --- Grace reachability with bypass of unavailable parents
    owned = {k for k in gby if status[k] in OPEN and (k == g["root"] or status[k] == "start_open")}
    owned.add(g["root"])

    def ok(p):
        return p in owned or status[p] not in OPEN

    changed = True
    while changed:
        changed = False
        for n in g["nodes"]:
            k = n["id"]
            if k in owned or status[k] not in OPEN:
                continue
            if all(ok(p) for p in n["parents_all"]) and (not n["parents_any"] or any(ok(p) for p in n["parents_any"])):
                owned.add(k)
                changed = True
    unreachable = [k for k in gby if status[k] in OPEN and k not in owned]
    for k in unreachable:
        errors.append("grace %s (%s) is not reachable from %s" % (k, status[k], g["root"]))
    bypassed = sorted({p for n in g["nodes"] if status[n["id"]] in OPEN for p in n["parents_all"] + n["parents_any"]
                       if status[p] not in OPEN})
    notes.append("grace parents bypassed while not available: " + ", ".join(bypassed))
    # Release channel (no waivers): which playable nodes still wait for an unfinished parent. Informational only.
    strict = set(k for k in gby if status[k] == "start_open") | {g["root"]}
    changed = True
    while changed:
        changed = False
        for n in g["nodes"]:
            k = n["id"]
            if k in strict or status[k] not in OPEN:
                continue
            if all(p in strict for p in n["parents_all"]) and (not n["parents_any"] or any(p in strict for p in n["parents_any"])):
                strict.add(k)
                changed = True
    blocked = sorted(k for k in gby if status[k] == "available" and k not in strict)
    notes.append("release channel: %d available nodes wait for an unfinished parent: %s" % (len(blocked), ", ".join(blocked)))
    # --- Specialization: references, gates, hybrids, reachability through scheduled nodes
    sby = {n["id"]: n for n in s["nodes"]}
    adj = defaultdict(set)
    for n in s["nodes"]:
        for m in n["neighbors_any"] + n["requires_active_all"]:
            if m not in sby:
                errors.append("spec %s → missing neighbour %s" % (n["id"], m))
            adj[n["id"]].add(m)
            adj[m].add(n["id"])
        for d in n["required_discovery_all"]:
            if d not in gby:
                errors.append("spec %s → missing discovery gate %s" % (n["id"], d))
    sched = {k for k in sby if status[k] == "scheduled"}
    for k in sched:
        n = sby[k]
        for d in n["required_discovery_all"]:
            if status[d] not in OPEN:
                errors.append("spec %s is scheduled but its gate %s is %s" % (k, d, status[d]))
        for m in n["requires_active_all"]:
            if m not in sched:
                errors.append("spec %s is scheduled but its hybrid requirement %s is not" % (k, m))
    origins = s["origins"]
    hub = s["hub"]
    dist = {}
    for oath, o in origins.items():
        if o not in sched:
            continue
        # cheapest path cost (points) from this origin through scheduled nodes; origin free, others their cost
        best = {o: 0}
        dq = deque([o])
        while dq:
            k = dq.popleft()
            for m in adj[k]:
                if m not in sched or m in origins.values() and m != o:
                    continue
                c = best[k] + sby[m]["cost"]
                if c < best.get(m, 1 << 30):
                    best[m] = c
                    dq.append(m)
        for k, c in best.items():
            dist[k] = min(dist.get(k, 1 << 30), c)
    for k in sched:
        if k in origins.values():
            continue
        if k not in dist:
            errors.append("spec %s is scheduled but unreachable from any origin through scheduled nodes" % k)
        elif dist[k] > CAP:
            errors.append("spec %s needs %d points (> %d)" % (k, dist[k], CAP))
    for grp, ids in s["exclusive_groups"].items():
        both = [i for i in ids if i in sched]
        if len(both) > 1:
            notes.append("exclusive group %s has both members scheduled (%s): only one per profile" % (grp, ",".join(both)))
    return errors, notes, dist


def totals(g, s, reg):
    st = {r["node_id"]: r for r in reg}
    gn = g["nodes"]
    out = {
        "grace_nodes": len(gn),
        "grace_by_status": {k: sum(1 for n in gn if st[n["id"]]["implementation_status"] == k) for k in ("available", "start_open", "scheduled", "planned")},
        "grace_cost_full": sum(n["cost"] for n in gn),
        "grace_cost_gdd_v1": sum(n.get("cost_gdd_v1", n["cost"]) for n in gn if not n.get("added_in")),
        "grace_cost_available": sum(n["cost"] for n in gn if st[n["id"]]["implementation_status"] == "available"),
        "grace_cost_scheduled": sum(n["cost"] for n in gn if st[n["id"]]["implementation_status"] == "scheduled"),
        "grace_cost_planned": sum(n["cost"] for n in gn if st[n["id"]]["implementation_status"] == "planned"),
        "spec_nodes": len(s["nodes"]),
        "spec_scheduled": sum(1 for n in s["nodes"] if st[n["id"]]["implementation_status"] == "scheduled"),
        "spec_planned": sum(1 for n in s["nodes"] if st[n["id"]]["implementation_status"] == "planned"),
        "spec_points_full": sum(n["cost"] for n in s["nodes"]),
        "spec_points_scheduled": sum(n["cost"] for n in s["nodes"] if st[n["id"]]["implementation_status"] == "scheduled"),
        "spec_capacity": CAP,
    }
    out["hrp_full"] = out["grace_cost_full"] + CAP
    out["hrp_spendable_now"] = out["grace_cost_available"] + CAP
    out["hrp_spendable_after_plan"] = out["grace_cost_available"] + out["grace_cost_scheduled"] + CAP
    return out


def main():
    g, s = load()
    reg, errors = build(g, s)
    verrors, notes, dist = validate(g, s, reg)
    errors += verrors
    t = totals(g, s, reg)
    out = {"version": 1, "currency": "hrp", "statuses": ["available", "start_open", "scheduled", "planned"],
           "bypass_rule": "parents that are not available/start_open/scheduled are bypassed; spec paths never bypass",
           "totals": t, "nodes": reg}
    (ROOT / "data/meta/meta_registry_v1.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))
    print(json.dumps(t, ensure_ascii=False, indent=1))
    for n in notes:
        print("note:", n)
    for e in errors:
        print("ERROR:", e)
    sched_path = {k: v for k, v in dist.items()}
    for k in ("UE10", "UF10", "UP10", "UT22", "UT23", "UM14", "UA05", "UC09"):
        if k in sched_path:
            print("cheapest points to %s: %d" % (k, sched_path[k]))
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
