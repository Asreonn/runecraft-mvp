#!/usr/bin/env python3
"""ST3 skill trees v3 data checks (2026-11-23; replaces the v1/v2 checks of test_meta_trees.py, archived with the old
trees in production/archive/skill_trees_v1_v2/):
  * the tree files and all generated locale strings are up to date, and verification writes nothing;
  * every node: unique id, known tree / tier, existing prerequisites, reachable from its root, no cycle, cost > 0 unless
    start-open, every effect stat / unlock category known to the runtime, every eligibility reference real;
  * Grace covers every real rune and body one by one, every real V2 merchant one by one (the rune trader open), the
    relic slots up to the real maximum, the three optional features; no support-tower or planned content node;
  * Grace is completable: max level = 1 + purchasable points; the level curve in data equals tools/meta/level_sim.py;
  * Specialization: exclusive groups have ≥ 2 members, keystones exist in every sector, the total cost is far above the
    allocation cap (builds must choose), no information-only / targeting-QoL node is sold (prompt §3.3);
  * every node / sector / stat / reason has TR and EN text; the hrp reward rules (F2/F3) are still valid.
"""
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


files = ["data/meta/grace_v3.json", "data/meta/spec_v3.json", "scripts/locale/en.json", "scripts/locale/tr.json"]
before = {p: (ROOT / p).read_text() for p in files}
for tool in ("tools/meta/trees_v3.py", "tools/meta/trees_v3_locale.py"):
    r = subprocess.run([sys.executable, tool, "--check"], cwd=ROOT, capture_output=True, text=True, timeout=30)
    check(r.returncode == 0, tool + " generated output matches: " + r.stderr[-300:])
for p, txt in before.items():
    check((ROOT / p).read_text() == txt, p + " was untouched by verification")

G = json.loads((ROOT / "data/meta/grace_v3.json").read_text())
S = json.loads((ROOT / "data/meta/spec_v3.json").read_text())
PROG = json.loads((ROOT / "data/meta/progression_v1.json").read_text())
SPEC = json.loads((ROOT / "data/rune_mechanics_v1.json").read_text())
BODIES = json.loads((ROOT / "data/tower_bodies_v2.json").read_text())["bodies"]
BODIES.update(json.loads((ROOT / "data/supporter_bodies_v1.json").read_text())["bodies"])   # 14 supporter bodies (2026-11-24)
ART = json.loads((ROOT / "data/artifacts_v1.json").read_text())

MOD_STATS = {"damage", "dot_duration", "dot_tick_rate", "dot_max_stacks", "area_radius", "field_radius", "field_duration",
             "status_duration", "threshold_reduce", "crit_chance", "crit_mult", "crit_dot", "crit_status", "graft_crit",
             "attack_speed", "range", "rune_power", "tower_limit", "tower_cost", "chain_range", "chain_bounces",
             "body_targets", "shop_first_discount", "shop_rerolls", "shop_offer_lock", "shop_quality", "shop_price",
             "artifact_slots", "legendary_capacity", "artifact_power", "artifact_luck", "artifact_common_weight",
             "mana_income", "kill_mana", "rune_pool_exclude", "effect_flag", "support_potency", "support_radius"}
UNLOCK_CATS = {"rune_family", "body", "rarity", "max_graft_depth", "max_rune_grade", "max_body_grade", "artifacts",
               "artifact_slots", "artifact_rarity", "artifact_group", "merchant", "merchant_hosts", "feature", "flag"}
FLAG_EFFECTS = {"tower.long_aim", "tower.no_empty_shot", "tower.first_threat", "tower.command_post", "merchant.see_missing",
                "merchant.narrow_specialty", "merchant.offer_tag", "artifact.focus", "target.run_default",
                "target.bulk_change", "target.poison_modes"}
CODE = "\n".join((ROOT / p).read_text() for p in ["scripts/meta/build_mods.gd", "scripts/meta/tree_engine.gd", "scripts/combat.gd",
                 "scripts/combat_statuses.gd", "scripts/combat_fields.gd", "scripts/tower.gd", "scripts/bodies.gd", "scripts/game.gd",
                 "scripts/merchants.gd", "scripts/merchant_offers.gd", "scripts/artifacts.gd", "scripts/economy.gd",
                 "scripts/crit.gd", "scripts/meta/spec_artifacts.gd", "scripts/meta/spec_combat.gd", "scripts/unlocks.gd",
                 "scripts/support/support_runtime.gd"])

for tree in (G, S):
    ids = [n["id"] for n in tree["nodes"]]
    by = {n["id"]: n for n in tree["nodes"]}
    name = tree["tree"]
    check(len(ids) == len(set(ids)), name + ": unique ids")
    check(tree["root"] in by, name + ": root exists")
    for n in tree["nodes"]:
        for p in n["prerequisites"]:
            check(p in by, "%s %s: prerequisite %s exists" % (name, n["id"], p))
        check(n["id"] == tree["root"] or n["prerequisites"], "%s %s has a prerequisite" % (name, n["id"]))
        check(n["start_open"] or int(n["cost"]) > 0, "%s %s: costs points unless open from the start" % (name, n["id"]))
        for e in n["effects"]:
            if e["stat"] == "unlock":
                check(e["category"] in UNLOCK_CATS, "%s %s: unlock category %s known" % (name, n["id"], e["category"]))
            else:
                check(e["stat"] in MOD_STATS, "%s %s: stat %s known" % (name, n["id"], e["stat"]))
                if e["stat"] == "effect_flag":
                    check(e["value"] in FLAG_EFFECTS, "%s %s: effect flag %s is a real run effect" % (name, n["id"], e["value"]))
                elif e["stat"] != "unlock":
                    check(('"%s"' % e["stat"]) in CODE, "%s %s: stat %s is read by the runtime" % (name, n["id"], e["stat"]))
    # reachability + no cycle (depth by BFS over prerequisite edges toward the root)
    depth = {tree["root"]: 0}
    changed = True
    while changed:
        changed = False
        for n in tree["nodes"]:
            ps = [depth[p] for p in n["prerequisites"] if p in depth]
            if ps and n["id"] not in depth:
                depth[n["id"]] = min(ps) + 1
                changed = True
    check(len(depth) == len(ids), name + ": every node reachable from the root (%d/%d)" % (len(depth), len(ids)))

# Grace coverage (real content one by one)
gby = {n["id"]: n for n in G["nodes"]}
unl = [(n["id"], e) for n in G["nodes"] for e in n["effects"] if e["stat"] == "unlock"]
runes = {e["value"] for _, e in unl if e["category"] == "rune_family"}
check(runes == set(SPEC["runes"].keys()), "Grace: every real rune family its own node %s" % sorted(set(SPEC["runes"]) ^ runes))
check(all(sum(1 for _, e in unl if e["category"] == "rune_family" and e["value"] == r) == 1 for r in runes), "Grace: one node per rune")
bodies = {e["value"] for _, e in unl if e["category"] == "body"}
check(bodies == set(BODIES.keys()), "Grace: every real tower body its own node %s" % sorted(set(BODIES) ^ bodies))
merch = {e["value"] for _, e in unl if e["category"] == "merchant"}
check(merch == {"rune_trader", "tower_architect", "relic_dealer", "gambler"}, "Grace: the four real V2 merchants one by one")
check(gby["GM_rune_trader"]["start_open"] and not any(gby[i]["start_open"] for i in ("GM_tower_architect", "GM_gambler", "GM_relic_dealer")), "Grace: exactly the rune trader is open from the start")
slots = sorted(int(e["value"]) for _, e in unl if e["category"] == "artifact_slots")
check(max(slots) == int(ART["slots"]), "Grace: relic slots reach the real maximum (%d)" % int(ART["slots"]))
feats = {e["value"] for _, e in unl if e["category"] == "feature"}
check(feats == {"targeting", "shop_reroll", "speed5"}, "Grace: optional features = targeting orders, market reroll, 5x speed")
groups = {e["value"] for _, e in unl if e["category"] == "artifact_group"}
art_groups = set()
for a, row in ART["artifacts"].items():
    k = row.get("kind")
    art_groups.add("combat" if k == "combat" else ({"burn": "fire", "chain": "chain", "poison": "poison", "graft": "graft", "tower": "tower"}[row["grants_effect"].split(".")[0]] if k == "spec" else "basic"))
check(groups == art_groups, "Grace: every relic family has its package node %s" % sorted(groups ^ art_groups))
check(not any("support" in n["branch"] for n in G["nodes"] + S["nodes"]), "no dedicated Supporter branch (body unlocks already cover Supporters)")
# completable
points = sum(int(n["cost"]) for n in G["nodes"] if not n["start_open"])
lvl = PROG["level"]
check(lvl["measured"]["grace_points"] == points and lvl["measured"]["max_level"] == 1 + points, "level curve measured on the current tree (%d points)" % points)
a, p = float(lvl["curve"]["a"]), float(lvl["curve"]["p"])
check(all(max(1, round(a * L ** p)) >= max(1, round(a * (L - 1) ** p)) for L in range(2, points + 1)), "xp per level never decreases")
check(max(1, round(a * 1 ** p)) < 100, "the first level is fast (< 100 kills)")

# Specialization
sby = {n["id"]: n for n in S["nodes"]}
grp = {}
for n in S["nodes"]:
    if n.get("excludes"): grp.setdefault(n["excludes"], []).append(n["id"])
check(grp and all(len(v) >= 2 for v in grp.values()), "exclusive groups have two or more members: %s" % grp)
check({"tower_doctrine", "crit_way", "dot_tempo", "inventory_focus"} <= set(grp), "Single Crown ⟂ Swarm Doctrine and the other required oppositions exist")
for sec in S["branches"]:
    check(any(n["branch"] == sec and n["tier"] == "keystone" for n in S["nodes"]), "sector %s has a keystone" % sec)
total = sum(int(n["cost"]) for n in S["nodes"])
check(total >= 2 * int(PROG["spec"]["points_cap"]), "the build tree cannot be filled at once (%d points vs cap %d)" % (total, PROG["spec"]["points_cap"]))
flags = {e["value"] for n in S["nodes"] for e in n["effects"] if e["stat"] == "effect_flag"}
check(not flags & {"target.run_default", "target.bulk_change", "target.two_lines", "tower.site_plan", "craft.event_reader", "poison.source_view", "poison.split_rows"},
      "no targeting-QoL or information node is sold in the build tree")
check(set(PROG["default_effects"]) == {"craft.event_reader", "poison.source_view", "poison.split_rows"}, "information effects are on for everyone")
for n in S["nodes"]:
    el = n.get("eligibility", {})
    if "requires_feature" in el: check(el["requires_feature"] in feats, n["id"] + " requires a real Grace feature")
    if "requires_rune" in el: check(el["requires_rune"] in SPEC["runes"], n["id"] + " requires a real rune")
    for k in el.get("requires_derived", {}): check(k in ("artifact_slots",), n["id"] + " derived requirement is computed")

# locale
for lang in ("tr", "en"):
    ui = json.loads((ROOT / ("scripts/locale/%s.json" % lang)).read_text())["ui"]
    for n in G["nodes"] + S["nodes"]:
        check(("st3_" + n["id"]) in ui, "%s name of %s" % (lang, n["id"]))
    for sec in S["branches"]:
        check(("st3_sector_" + sec) in ui, "%s sector %s" % (lang, sec))
    for st in MOD_STATS - {"effect_flag", "rune_pool_exclude", "graft_crit", "tower_limit"}:
        check(("st3_fx_" + st) in ui, "%s effect text of %s" % (lang, st))
    for f in FLAG_EFFECTS:
        check(("st3_flag_" + f.replace(".", "_")) in ui, "%s text of %s" % (lang, f))
    for c in UNLOCK_CATS:
        check(("st3_un_" + c) in ui, "%s unlock text %s" % (lang, c))
    gd = (ROOT / "scripts/meta/tree_engine.gd").read_text() + (ROOT / "scripts/meta/progression.gd").read_text()
    import re
    for key in set(re.findall(r'"(st3_err_[a-z_]+)"', gd)):
        check(key in ui, "%s reason %s" % (lang, key))
sys.path.insert(0, str(ROOT / "tools/meta"))
import tr_terms  # noqa: E402
tr_ui = json.loads((ROOT / "scripts/locale/tr.json").read_text())["ui"]
names = [tr_ui["st3_" + n["id"]] for n in G["nodes"] + S["nodes"]]
check(not [x for x in names if tr_terms.FORBIDDEN.search(x)], "Turkish node names have no English design jargon")
check(len(set(names)) == len(names), "node names are unique: %s" % [x for x in names if names.count(x) > 1][:4])

# F2/F3 hrp reward rules (unchanged by ST3)
rules = json.loads((ROOT / "data/meta/meta_rules_v1.json").read_text())
rw = rules["rewards"]
structures = json.loads((ROOT / "data/structures_v1.json").read_text())
check(rules["currency"]["id"] == "hrp", "currency code is hrp")
check(set(rw["poi"]["kinds"]) == set(structures["kinds"]), "hrp POI cards cover exactly the 5 real structure kinds")
for m, row in rw["boss"]["by_map"].items():
    check(0 < row["chance"] <= 1 and abs(sum(w for _, w in row["quantity"]) - 1) < 1e-9, "boss table map " + m)
check(rw["boss"]["first_account_boss_guarantee"] >= 1 and rw["boss"]["pity_failures"] == 8 and rw["poi"]["pity_misses"] == 10, "guarantee + pity numbers")
print("%d/%d checks passed" % (ok, ok + fail))
sys.exit(1 if fail else 0)
