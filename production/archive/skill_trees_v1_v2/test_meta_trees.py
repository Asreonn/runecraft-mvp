#!/usr/bin/env python3
"""Grace Tree / Specialization Web data checks (user 2026-11-20): the data files are regenerated from the GDD and the
registry source and must be up to date; every reference exists; the Grace DAG has no cycle; every playable node is
reachable (unavailable parents bypassed); every scheduled specialization node is reachable through scheduled nodes
within 48 points; registry statuses match the decisions (G1–G3 + rare/epic start open, the 13 families and 14 bodies
mapped to real ids, future content 'planned')."""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ok = 0
fail = 0


def check(cond, msg):
    global ok, fail
    if cond:
        ok += 1
    else:
        fail += 1
        print("FAIL:", msg)


before = {p: (ROOT / p).read_text() for p in ["data/meta/grace_tree_v1.json", "data/meta/specialization_v1.json", "data/meta/meta_registry_v1.json"]}
r1 = subprocess.run([sys.executable, "tools/meta/import_gdd.py"], cwd=ROOT, capture_output=True, text=True)
r2 = subprocess.run([sys.executable, "tools/meta/build_registry.py"], cwd=ROOT, capture_output=True, text=True)
check(r1.returncode == 0, "importer runs: " + r1.stderr[-300:])
check(r2.returncode == 0, "registry validation passes:\n" + r2.stdout[-1500:])
for p, txt in before.items():
    check((ROOT / p).read_text() == txt, p + " is up to date (re-run tools/meta/import_gdd.py + build_registry.py)")

reg = json.loads((ROOT / "data/meta/meta_registry_v1.json").read_text())
st = {n["node_id"]: n for n in reg["nodes"]}
t = reg["totals"]
check(t["grace_nodes"] == 143 and t["spec_nodes"] == 202, "node counts 143 / 202")
check(t["grace_cost_gdd_v1"] == 183 and t["spec_points_full"] == 357, "GDD v1 totals preserved (183 / 357)")
for k in ["DR11", "DR12", "DT08", "DT09", "DT12", "DT13"]:
    check(st[k]["implementation_status"] == "start_open" and st[k]["cost_hrp"] == 0, k + " start_open and free")
for k in ["DR13", "DR14", "DT10", "DT11"]:
    check(st[k]["implementation_status"] == "available" and st[k]["cost_hrp"] > 0, k + " (G4/G5) purchasable")
fams = set()
for n in reg["nodes"]:
    if n["implementation_status"] == "available" and n["effect_id"].startswith("unlock.rune_family:"):
        fams |= set(n["effect_id"].split(":", 1)[1].split(","))
spec = json.loads((ROOT / "data/rune_mechanics_v1.json").read_text())
start = json.loads((ROOT / "data/unlocks_v1.json").read_text())["start"]
check(fams | set(start["rune_families"]) == set(spec["runes"].keys()), "13 real families covered: " + str(sorted(set(spec["runes"]) - fams - set(start["rune_families"]))))
bodies = set()
for n in reg["nodes"]:
    if n["implementation_status"] == "available" and n["effect_id"].startswith("unlock.body:"):
        bodies |= set(n["effect_id"].split(":", 1)[1].split(","))
bd = json.loads((ROOT / "data/tower_bodies_v2.json").read_text())["bodies"]
legend = {k for k, v in bd.items() if v["rarity"] == "legendary"}
check(bodies | set(start["bodies"]) | legend == set(bd), "14 real bodies covered: " + str(sorted(set(bd) - bodies - set(start["bodies"]) - legend)))
for k in ["DR07", "DR08", "DF07", "DS07", "DE01", "D12"]:
    check(st[k]["implementation_status"] == "planned", k + " stays planned (content not in game)")
for n in reg["nodes"]:
    if n["tree"] == "specialization" and n["implementation_status"] == "scheduled" and n["type"] != "origin":
        check(n["effect_id"] and n["trigger"] and n["test"], n["node_id"] + " has effect, trigger and test")

# --- F2/F3 rules (user 2026-11-20): central policy, grade gates, hrp tables tied to real game data
rules = json.loads((ROOT / "data/meta/meta_rules_v1.json").read_text())
check(rules["currency"]["id"] == "hrp", "currency code is hrp")
check(rules["policy"]["channel"] in rules["policy"]["waive_unready_parents"], "policy channel is defined")
check(rules["policy"]["waive_unready_parents"]["release"] is False, "release channel checks every parent")
check(st["DR04"]["implementation_status"] == "available", "Wind family DR04 is implemented behind its unlock")
check(rules["policy"]["purchasable_statuses"] == ["available"], "only available nodes are purchasable (planned/scheduled never)")
stats = {k for k in rules["stats"] if k != "doc"}
g = {n["id"]: n for n in json.loads((ROOT / "data/meta/grace_tree_v1.json").read_text())["nodes"]}
for k in ["DR13", "DR14", "DT10", "DT11"]:
    n = g[k]
    check(n.get("requirements") and all(r["stat"] in stats for r in n["requirements"]), k + " has measurable experience gates")
    check(set(n["parents_gdd_v1"]) == set(n["parents_all"]) | set(n["links_visual"]), k + " keeps every GDD link (gate or drawn)")
check(not any(p in ("DR06", "DF18", "DT04", "DT07") for k in ["DR13", "DR14", "DT10", "DT11"] for p in g[k]["parents_all"]),
      "grade gates do not require a specific family/body purchase or an unbuilt catalyst")
check(g["DR14"]["requirements"] == [{"stat": "families_used_in_combat", "min": 3}, {"stat": "cross_family_crafts", "min": 1}], "G5 = 3 families + a cross-family craft")
rw = rules["rewards"]
structures = json.loads((ROOT / "data/structures_v1.json").read_text())
check(set(rw["poi"]["kinds"]) == set(structures["kinds"]), "hrp POI cards cover exactly the 5 real structure kinds")
for kind, c in rw["poi"]["kinds"].items():
    check(0 < c["chance"] < 1 and c["mode"] == "append", kind + " POI card chance valid, card is an added alternative")
for m, row in rw["boss"]["by_map"].items():
    check(0 < row["chance"] <= 1 and abs(sum(w for _, w in row["quantity"]) - 1) < 1e-9 and all(q >= 1 for q, _ in row["quantity"]), "boss table map " + m)
check(rw["boss"]["first_account_boss_guarantee"] >= 1 and rw["boss"]["pity_failures"] == 8 and rw["poi"]["pity_misses"] == 10, "guarantee + pity numbers (GDD 1.3: 3/4 → F8 hrp_sim tuning 8/10)")
check(rw["reward_multiplier"]["charge"] == 2 and rw["boss"]["multiplier_eligible"], "Charge x2 kept in the data model")
check(rules["spec_capacity"]["max"] == 48 and rules["spec_capacity"]["cost_hrp"] == 1, "spec capacity 1 hrp = +1, cap 48")
sp = rules["spec"]
sched_effects = {n["effect_id"] for n in reg["nodes"] if n["tree"] == "specialization" and n["implementation_status"] == "scheduled"}
check(all(e in sched_effects for e in sp["ready_effects"]), "spec ready_effects name real scheduled effects")
check(sp["default_oath"] in json.loads((ROOT / "data/meta/specialization_v1.json").read_text())["origins"], "default oath exists")
check(all(n["implementation_status"] != "planned" or not any(n["effect_id"].startswith(px) for px in sp["ready_prefixes"]) for n in reg["nodes"] if n["tree"] == "specialization"), "no planned node matches a ready prefix")
for lang in ("tr", "en"):
    loc = json.loads((ROOT / ("scripts/locale/%s.json" % lang)).read_text())
    ui = loc.get("ui", loc)
    for st_id in stats:
        check(("stat_" + st_id) in ui, "%s locale labels requirement stat %s" % (lang, st_id))
sys.path.insert(0, str(ROOT / "tools/meta"))
import tr_terms  # noqa: E402
for tree in ("grace_tree_v1", "specialization_v1"):
    nodes = json.loads((ROOT / ("data/meta/%s.json" % tree)).read_text())["nodes"]
    left = [(n["id"], tr_terms.FORBIDDEN.findall(n["name_tr"] + " " + n["text_tr"])) for n in nodes
            if tr_terms.FORBIDDEN.search(n["name_tr"] + " " + n["text_tr"])]
    check(not left, "%s: player Turkish has no English design jargon (tools/meta/tr_terms.py) %s" % (tree, left[:3]))
    names = [n["name_tr"] for n in nodes]
    check(len(set(names)) == len(names), "%s: node names are unique" % tree)
print("%d/%d checks passed" % (ok, ok + fail))
sys.exit(1 if fail else 0)
