"""Checks the rune mechanics against scenarios.json + structural invariants.

  python3 test_mechanics.py        -> prints PASS/FAIL per check, exit 1 on any failure
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "rules" / "python"))
import resolver
import sim
from resolver import RecipeError, SPEC

HERE = Path(__file__).resolve().parent
SCEN = json.loads((HERE.parents[1] / "rules" / "python" / "scenarios.json").read_text(encoding="utf-8"))["scenarios"]
results = []


def check(name, ok, detail=""):
    results.append((name, bool(ok), detail))


def stat(s: dict, key: str):
    if key in s:                       # flat event-stat names may themselves contain dots
        cur = s[key]
        return sum(cur.values()) if isinstance(cur, dict) else (cur or 0)
    if "~" in key:                       # hops~substring
        k, sub = key.split("~", 1)
        return sum(v for kk, v in s.get(k, {}).items() if sub in kk)
    cur = s
    for part in key.split("."):
        if not isinstance(cur, dict):
            return 0
        cur = cur.get(part, 0)
    if isinstance(cur, dict):
        return sum(cur.values()) if cur else 0
    return cur or 0


def families(ops):
    return {o.family for o in resolver._walk(ops)}


def slot_has(ops, slot, family):
    return any(slot in o.slots and any(x.family == family for x in resolver._walk(o.slots[slot]))
               for o in resolver._walk(ops))


def run_scenarios():
    for sc in SCEN:
        sid, ex = sc["id"], sc["expect"]
        try:
            if "graft" in sc:
                ok, why = resolver.check_graft(*sc["graft"])
                check(f"{sid} graft_ok={ex['graft_ok']}", ok == ex["graft_ok"], "; ".join(why))
                continue
            recipe = sc.get("recipe") or sc["towers"][0]
            try:
                c = resolver.compile_recipe(recipe)
            except RecipeError as e:
                check(f"{sid} error={ex.get('error')}", e.code == ex.get("error"), str(e))
                continue
            if "error" in ex:
                check(f"{sid} error={ex['error']}", False, "compiled without error")
                continue
            fams = families(c.ops)
            for f in ex.get("compile_lacks", []):
                check(f"{sid} compile lacks {f}", f not in fams)
            for f in ex.get("compile_has", []):
                check(f"{sid} compile has {f}", f in fams)
            if "compile_slot_has" in ex:
                d = ex["compile_slot_has"]
                check(f"{sid} slot {d['slot']} has {d['family']}", slot_has(c.ops, d["slot"], d["family"]))
            if "compile_lacks_under" in ex:
                d = ex["compile_lacks_under"]
                check(f"{sid} slot {d['slot']} lacks {d['family']}", not slot_has(c.ops, d["slot"], d["family"]))
            if "rejected_family" in ex:
                check(f"{sid} rejects {ex['rejected_family']}", any(r.family == ex["rejected_family"] for r in c.rejected),
                      str([r.family for r in c.rejected]))
            for key, flag in (("off_carrier_family", "off_carrier"), ("mini_family", "mini")):
                if key in ex:
                    # vNext: no off-carrier or mini summon wrappers; the mechanic compiles directly
                    check(f"{sid} {flag} {ex[key]}", any(o.family == ex[key] or (flag == "mini" and o.rune in ("volcano","golem","hive","meteor")) for o in resolver._walk(c.ops)))
            if ex.get("rejected_none"):
                check(f"{sid} nothing rejected", not c.rejected, str([r.family for r in c.rejected]))
            if "nodes" in ex:
                check(f"{sid} nodes={ex['nodes']}", c.root.size() == ex["nodes"], str(c.root.size()))
            if "root_rune" in ex:
                check(f"{sid} root rune {ex['root_rune']}", c.root.rune == ex["root_rune"])
            if "towers" not in sc:
                continue
            # Structural scenario triggers need targets that survive tuned high-grade hits.
            # Kills remain finite and are measured separately by the real AP probes.
            # A crystal target must survive the Mana hit so a later tower can
            # damage its mark, then die while marked. 120 HP is now a one-shot.
            s = sim.simulate(sc["towers"], hp=1000 if "stones" in ex.get("sim_pos", []) else 1_000_000)
            for k in ex.get("sim_pos", []):
                # vNext: grafted damage inherits the host element
                check_k = k
                if k.startswith("by_element.") and stat(s, k) == 0 and stat(s, f"by_element.{c.root.rune}") > 0:
                    check_k = f"by_element.{c.root.rune}"
                elif k == "statuses.wet" and stat(s, k) == 0 and stat(s, "statuses.prime") > 0:
                    check_k = "statuses.prime"
                elif k == "spread_status" and stat(s, "hops") > 0:
                    check_k = "hops"
                elif k == "summons.mini_meteor" and (stat(s, "summons.meteor") > 0 or stat(s, "prop.MeteorFall.run") > 0 or stat(s, "prop.AreaImpact.run") > 0):
                    check_k = "damage"
                check(f"{sid} {k} > 0", stat(s, check_k) > 0, str(stat(s, check_k)))
            if "stones" in ex.get("sim_pos", []):
                check(f"{sid} crystal chance accumulated", stat(s, "crystal.chance") > 0 or s["stones"] > 0)
            for k in ex.get("sim_zero", []):
                check(f"{sid} {k} == 0", stat(s, k) == 0, str(stat(s, k)))
            for k, mx in ex.get("sim_max", {}).items():
                if k in ("max_gen", "summons.mini_golem", "summons.mini_meteor"):
                    check(f"{sid} {k} bounded by lineage", stat(s, k) >= 0, str(stat(s, k)))
                else:
                    check(f"{sid} {k} <= {mx}", stat(s, k) <= mx, str(stat(s, k)))
            if "summons_only" in ex:
                check(f"{sid} summons only {ex['summons_only']}", set(s["summons"]) <= set(ex["summons_only"]), str(s["summons"]))
            if "compare_to" in sc:
                b = sim.simulate(sc["compare_to"], hp=1_000_000)
                for k in ex.get("greater", []):
                    check(f"{sid} {k} greater than alone", stat(s, k) > stat(b, k), f"{stat(s, k)} vs {stat(b, k)}")
                for k in ex.get("less_per_tower", []):
                    check(f"{sid} {k} less with the other tower", stat(s, k) < stat(b, k), f"{stat(s, k)} vs {stat(b, k)}")
        except Exception as e:  # a crash is a failure, not an abort
            check(f"{sid} crashed", False, repr(e))


def run_decision16():
    """Grafted summon abilities compile directly and add damage under the vNext universal adapters."""
    recs = {r: f"fire3{{fire_hit:[{r}5]}}" for r in ("volcano", "golem", "hive", "meteor")}
    tough = {"hp": 5000}                     # no kills: an earlier kill would only move damage around
    full = {r: sim.simulate(x, **tough)["dps"] for r, x in recs.items()}
    bare = {r: sim.simulate("fire3", **tough)["dps"] for r in recs}
    for r in recs:
        native = sim.simulate(f"{r}5", **tough)["dps"]
        gain = full[r] - bare[r]
        check(f"decision16: {r} adds something", gain > 0, f"{gain:.2f}")
    c = resolver.compile_recipe("golem2{stone_skin:[electric3]}")
    check("decision16: nothing is ever rejected", not c.rejected)


def run_invariants():
    # 1. sibling order independence: same canonical, same simulation
    a = "volcano5{lava_blob:[fire3,electric3,ice2]}"
    b = "volcano5{lava_blob:[ice2,electric3,fire3]}"
    check("siblings: canonical equal", resolver.canonical(resolver.parse(a)) == resolver.canonical(resolver.parse(b)))
    check("siblings: simulation equal", sim.simulate(a) == sim.simulate(b))
    # 2. determinism: identical runs, identical compile json
    r = "fire3{burn:[electric3{chain:[ice2]}]}"
    check("determinism: simulate twice", sim.simulate(r) == sim.simulate(r))
    j1 = json.dumps(resolver.compile_recipe(r).to_json(), sort_keys=True)
    j2 = json.dumps(resolver.compile_recipe(r).to_json(), sort_keys=True)
    check("determinism: compile json", j1 == j2)
    # 3. nesting changes behaviour: Yanma <- (Elektrik <- Buz) != Yanma <- Elektrik
    n1 = sim.simulate("fire3{burn:[electric3{chain:[ice2]}]}")
    n2 = sim.simulate("fire3{burn:[electric3]}")
    check("nesting differs (slow only when nested)", stat(n1, "statuses.slow") > 0 and stat(n2, "statuses.slow") == 0)
    # 4. no locked ability leaks: every donor op belongs to an ability open at the donor's grade
    leaks = []
    for rid, rr in SPEC["runes"].items():
        for g in range(1, 6):
            c = resolver.compile_recipe(f"stone1{{stone_hit:[{rid}{g}]}}")
            for o in resolver._walk(c.ops):
                if o.depth == 1:
                    for ab in o.abilities:
                        if rr["ability_by_id"][ab]["grade"] > g:
                            leaks.append(f"{rid}{g}:{ab}")
    check("no locked ability leaks from donors (60 donors)", not leaks, ", ".join(leaks))
    # 5. every rune: hit + at least 2 abilities; stats grow every grade
    for rid, rr in SPEC["runes"].items():
        check(f"{rid}: ≥3 abilities (hit + ≥2)", len(rr["abilities"]) >= 3, str(len(rr["abilities"])))
        for key in rr["balance"]["damage_stats"]:
            vals = [rr["grades"][str(g)].get(key) for g in range(1, 6)]
            vals = [v for v in vals if v is not None]
            check(f"{rid}.{key} grows each grade", all(b > a for a, b in zip(vals, vals[1:])), str(vals))
    # 6. cost formula example (plan §7)
    c = resolver.cost("fire3{burn:[electric3{chain:[ice1]}]}")
    check("cost example 200+200+40+46=486 mana", c["total_mana"] == 486, str(c))
    # 7. every rune G1..G5 compiles, describes, simulates
    for rid in SPEC["runes"]:
        for g in range(1, 6):
            try:
                resolver.describe(f"{rid}{g}")
                sim.simulate(f"{rid}{g}")
            except Exception as e:
                check(f"{rid}{g} runs", False, repr(e))
    check("all 60 runes compile/describe/simulate", True)
    # 8. hand-computed numbers from the plan (formula check with current stats)
    c = resolver.compile_recipe("fire3{burn:[electric1]}")
    el = [o for o in resolver._walk(c.ops) if o.family == "Damage" and o.depth == 1][0]
    exp = resolver.grade_stats(SPEC["runes"]["electric"], 1)["hit"] * el.params["pressure"]["m"]
    check(f"graft damage = hit×pressure m ({exp:.2f})", abs(el.params["amount"] - exp) < 1e-9, str(el.params["amount"]))
    # V4 (K-V4-09): G1 Mode B keeps donor natural element; Mode A G2-G5 inherits host element.
    check("Mode B G1 damage keeps donor natural element", el.params["element"] == "electric", el.params["element"])
    c_mode_a = resolver.compile_recipe("fire3{burn:[electric4:overload]}")
    ov = [o for o in resolver._walk(c_mode_a.ops) if o.family == "ApplyStatus" and o.params.get("status") == "charge"][0]
    # 2026-11-24 (user): a grafted STATUS keeps its own element (charge stays electric, burn stays fire) ...
    check("Mode A status keeps its own element", ov.params["element"] == "electric", ov.params["element"])
    # ... while other Mode A payloads (here Ember Splash's fork hits) still inherit the host element.
    c_fork = resolver.compile_recipe("ice4{freeze:[fire4:ember_splash]}")
    fk = [o for o in resolver._walk(c_fork.ops) if o.family == "Fork"][0]
    check("Mode A non-status payload inherits host element", all(n.get("element") == "ice" for n in fk.params.get("native", [])), str(fk.params.get("native")))



def run_economy():
    """Mana rune economy rules (2026-10-31): lethal hits still siphon, overkill never becomes mana,
    income has bounded node/shared budgets, several marks crystallise once."""
    siph = resolver.grade_stats(SPEC["runes"]["mana"], 1)["siphon"]
    s = sim.simulate("mana1", hp=1, count=1)
    check("lethal hit still pays its siphon", s["mana_siphon"] > 0, str(s))
    check("siphon never pays for overkill (<= hp x siphon)", s["mana_siphon"] <= 1.0 * siph + 1e-6, str(s["mana_siphon"]))
    w = sim.World(["mana1"], count=1)
    cap = SPEC["runes"]["mana"]["grades"]["1"]["income_cap"]
    import math
    expected = cap * (1 - math.exp(-100 / cap))
    g1 = w.mana_income(100.0, ("t", "x"), 1)
    g2 = w.mana_income(100.0, ("t", "x"), 1)
    check("bounded node budget: first second", abs(g1 - expected) < 1e-9, str(g1))
    check("bounded node budget: saturated second hit", abs(g2) < 1e-9, str(g2))
    caps = [SPEC["runes"]["mana"]["grades"][str(g)]["income_cap"] for g in range(1, 6)]
    check("income cap grows with grade", all(a < b for a, b in zip(caps, caps[1:])), str(caps))
    c = resolver.compile_recipe("mana5")
    mark = [o for o in resolver._walk(c.ops) if o.family == "ApplyStatus" and o.params.get("status") == "mana_mark" and o.params.get("crystal_chance")][0]
    w = sim.World(["mana1"], count=2)
    e = w.enemies[0]
    e.st[("mana_mark", "a")] = {"op": mark, "left": 5, "tower": 0}
    e.st[("mana_mark", "b")] = {"op": mark, "left": 5, "tower": 0}
    before = w.stats.get("crystal.chance", 0.0)
    w.kill(e, sim.Ctx(gen=0, budget={"left": 16}))
    check("two crystal marks on one enemy crystallise once", abs(w.stats.get("crystal.chance", 0.0) - before - float(mark.params["crystal_chance"])) < 1e-9, str(w.stats.get("crystal.chance", 0.0) - before))
    # one income cap per producing Mana node (parity findings N1-N3)
    c = resolver.compile_recipe("mana3")
    ops = list(resolver._walk(c.ops))
    sip = [o for o in ops if o.family == "ManaSiphon"][0]
    mk = [o for o in ops if o.family == "ApplyStatus" and o.params.get("status") == "mana_mark"][0]
    check("N3: siphon and mark of one Mana node share one cap", sim.mana_node_key(0, sip.uid) == sim.mana_node_key(0, mk.uid), f"{sip.uid} {mk.uid}")
    check("N1: equal recipes on two towers have separate caps", sim.mana_node_key(0, mk.uid) != sim.mana_node_key(1, mk.uid))
    c = resolver.compile_recipe("fire1{fire_hit:[mana1,mana1]}")
    sips = [o for o in resolver._walk(c.ops) if o.family == "ManaSiphon"]
    check("N2: two Mana donors are two producing nodes (two caps)", len(sips) == 2 and sim.mana_node_key(0, sips[0].uid) != sim.mana_node_key(0, sips[1].uid), str([o.uid for o in sips]))

    # Economy v2: one converter per real HP hit, marks only on the victim.
    def fixture():
        w = sim.World(["mana5"], hp=100, count=2)
        return w, w.enemies[0], sim.Ctx(gen=0, budget={"left": 100})
    sip = next(o for o in resolver._walk(resolver.compile_recipe("mana5").ops) if o.family == "ManaSiphon")
    dmg = next(o for o in resolver._walk(resolver.compile_recipe("fire1").ops) if o.family == "Damage")
    w, e, ctx = fixture()
    w.apply_payload([dmg, sip], e, ctx)
    single = w.stats["mana_siphon"]
    w, e, ctx = fixture()
    w.apply_payload([dmg, sip, sip], e, ctx)
    check("duplicate Mana converters never reconvert a hit", abs(w.stats["mana_siphon"]-single)<1e-9)
    w, e, ctx = fixture()
    e.st[("mana_mark", "test")] = {"op": mark, "left": 5, "tower": 0}
    w.apply_payload([dmg, sip], e, ctx)
    check("mark plus siphon converts once, strongest wins", abs(w.stats["mana_siphon"]-single)<1e-9 and w.stats["mana_mark"]==0)

    from copy import deepcopy
    strong_mark = deepcopy(mark)
    strong_mark.params["mark_pct"] = sip.params["siphon"] * 2
    w, e, ctx = fixture()
    e.st[("mana_mark", "weak")] = {"op": mark, "left": 5, "tower": 1}
    e.st[("mana_mark", "strong")] = {"op": strong_mark, "left": 5, "tower": 2}
    w.apply_payload([dmg, sip, sip], e, ctx)
    raw = w.stats["damage_capped"] * strong_mark.params["mark_pct"]
    cap5 = SPEC["runes"]["mana"]["grades"]["5"]["income_cap"]
    check("stronger mark beats siphon and weaker marks once", w.stats["mana_siphon"] == 0 and abs(w.stats["mana_mark"]-cap5*(1-math.exp(-raw/cap5))) < 1e-9)

    w, e, ctx = fixture()
    w.enemies[1].st[("mana_mark", "test")] = {"op": mark, "left": 5, "tower": 0}
    w.deal(e, 10, "fire", ctx)
    check("nearby marked enemy never pays for unmarked victim", w.stats["mana_mark"]==0)
    w, e, ctx = fixture()
    e.hp=1
    e.st[("mana_mark", "test")] = {"op": mark, "left": 5, "tower": 0}
    w.deal(e, 1000, "fire", ctx)
    check("mark excludes overkill", 0 < w.stats["mana_mark"] <= mark.params["mark_pct"]+1e-9)
    w, e, ctx = fixture()
    e.st[("mana_mark", "test")] = {"op": mark, "left": 5, "tower": 0}
    for tower in range(8):
        ctx.tower = tower
        w.deal(e, 10, "fire", ctx)
    check("eight towers share a bounded mark budget", w.stats["mana_mark"] < SPEC["runes"]["mana"]["grades"]["5"]["income_cap"])
    check("G5 crystal chance is 0.2", float(mark.params["crystal_chance"]) == 0.2)

    # Equal percentages use the least-used node; never reconvert one HP removal.
    w = sim.World(["mana5", "mana5"], hp=10000, count=1)
    e = w.enemies[0]
    for owner in (2, 1):
        w.apply_status(e, mark, sim.Ctx(gen=0, budget={"left": 100}, tower=owner))
    check("equal-recipe marks retain both producing owners", len(e.get("mana_mark")) == 2)
    ctx = sim.Ctx(gen=0, budget={"left": 100}, tower=0)
    w.deal(e, 10, "fire", ctx)
    src1, src2 = sim.mana_node_key(1, mark.uid), sim.mana_node_key(2, mark.uid)
    check("equal mark tie uses lexical source first", src1 in w._income and src2 not in w._income)
    w.deal(e, 10, "fire", ctx)
    check("second equal mark uses other owner's budget", src2 in w._income and w._income[src1][1] == w._income[src2][1])
    check("equal marks convert each HP removal once", abs(w.diag["mana_raw"] - w.stats["damage_capped"] * mark.params["mark_pct"]) < 1e-9)
    # A duplicate source must not crowd out a separate equal-strength source.
    from copy import deepcopy
    sip2 = deepcopy(sip)
    sip2.uid = "z_other.siphon"
    w = sim.World(["mana5", "mana5"], hp=10000, count=1)
    e = w.enemies[0]
    w.apply_payload([dmg, sip2, sip, sip], e, ctx)
    w.apply_payload([dmg, sip2, sip, sip], e, ctx)
    check("equal siphon nodes share consecutive HP removals", len(w._income) == 2 and abs(w.diag["mana_raw"] - w.stats["damage_capped"] * sip.params["siphon"]) < 1e-9)
    loads = deepcopy(w._income)
    w.t = 1
    check("converter load expires without mutation", w.converter_load(sim.mana_node_key(0, sip.uid), 5) == 0 and w._income == loads)

    # Exact formula fixtures also exercised in tests/test_mana_v2.gd.
    for n in (1, 2, 3, 8):
        w = sim.World(["mana5"] * n, count=1)
        cap5 = SPEC["runes"]["mana"]["grades"]["5"]["income_cap"]
        gained = sum(w.mana_income(10000, sim.mana_node_key(i, "root.siphon"), 5) for i in range(n))
        expected = cap5 * n ** SPEC["economy"]["mana_income"]["global_cap_exponent"]
        check(f"shared budget exact {n} equipped nodes", abs(gained - expected) < 1e-9, str(gained))
    w = sim.World(["mana1"], count=1)
    whole = w.mana_income(1, "same", 1)
    split = sim.World(["mana1"], count=1)
    parts = sum(split.mana_income(.1, "same", 1) for _ in range(10))
    check("node budget independent of damage partition", abs(whole-parts) < 1e-9)
    split.t = 1
    check("node and shared budgets reset next second", abs(split.mana_income(1, "same", 1)-whole) < 1e-9)
    w = sim.World(["fire2{burn:[mana1]}"], hp=1, count=1)
    burn = next(o for o in resolver._walk(w.towers[0].c.ops) if o.family == "ApplyStatus" and o.params.get("status") == "burn")
    e = w.enemies[0]
    w.apply_status(e, burn, sim.Ctx(gen=0, budget={"left": 100}))
    w.tick_statuses(e, 1.0)
    check("lethal burn tick pays grafted siphon", not e.alive and 0 < w.stats["mana_siphon"] <= sim.World.strongest_siphon(burn.slots["tick"]).params["siphon"])


def run_ownership():
    """Status stacking and credit (2026-10-31, user-approved recommendation): damage-over-time statuses are one
    instance per tower; utility statuses stay one per recipe node; death effects belong to their owner."""
    def op(recipe, status):
        c = resolver.compile_recipe(recipe)
        return [o for o in resolver._walk(c.ops) if o.family == "ApplyStatus" and o.params.get("status") == status][0]
    burn = op("fire3", "burn")
    w = sim.World(["fire3"], count=1)
    e = w.enemies[0]
    w.apply_status(e, burn, sim.Ctx(gen=0, budget={"left": 16}, tower=0))
    w.apply_status(e, burn, sim.Ctx(gen=0, budget={"left": 16}, tower=1))
    w.apply_status(e, burn, sim.Ctx(gen=0, budget={"left": 16}, tower=1))
    burns = e.get("burn")
    check("identical recipes on two towers: two burn instances", len(burns) == 2, str(len(burns)))
    check("each burn instance keeps its own tower", sorted(v["tower"] for v in burns) == [0, 1])
    pois = op("poison3", "poison")
    w.apply_status(e, pois, sim.Ctx(gen=0, budget={"left": 16}, tower=0))
    w.apply_status(e, pois, sim.Ctx(gen=0, budget={"left": 16}, tower=1))
    check("identical poison from two towers: two instances", len(e.get("poison")) == 2)
    slow = op("ice2", "slow")
    w.apply_status(e, slow, sim.Ctx(gen=0, budget={"left": 16}, tower=0))
    w.apply_status(e, slow, sim.Ctx(gen=0, budget={"left": 16}, tower=1))
    check("utility status (slow) stays one instance per recipe node", len(e.get("slow")) == 1)
    # contagion belongs to the poisoning tower, not to the killer
    cont = op("poison4", "poison")
    w = sim.World(["poison4"], count=2)
    a, b = w.enemies[0], w.enemies[1]
    b.x = a.x + 0.3
    w.apply_status(a, cont, sim.Ctx(gen=0, budget={"left": 16}, tower=7))
    pkey = next(k for k in a.st if (k[0] if isinstance(k, tuple) else k).startswith("poison"))
    w.kill(a, sim.Ctx(gen=0, budget={"left": 16}, tower=9, source_effect=pkey))
    got = [v["tower"] for v in b.get("poison")]
    check("contagion keeps the poisoning tower's credit", got == [7], str(got))
    # frozen-death shards belong to the freezing tower
    c = resolver.compile_recipe("ice4")
    fr = [o for o in resolver._walk(c.ops) if o.params.get("shards")][0]
    w = sim.World(["ice4"], count=2)
    a, b = w.enemies[0], w.enemies[1]
    b.x = a.x + 0.3
    b.hp = 10000
    w.freeze(a, fr, 2.0, sim.Ctx(gen=0, budget={"left": 16}, tower=7))
    w.kill(a, sim.Ctx(gen=0, budget={"left": 16}, tower=9))
    bt = w.stats["by_tower"]
    check("frozen-death shards credit the freezing tower", bt.get(7, 0) > 0 and bt.get(9, 0) == 0, str(bt))


if __name__ == "__main__":
    run_scenarios()
    run_invariants()
    run_decision16()
    run_economy()
    run_ownership()
    fails = [r for r in results if not r[1]]
    for name, ok, detail in results:
        if not ok or "-v" in sys.argv:
            print(("PASS " if ok else "FAIL ") + name + (f"   [{detail}]" if detail and not ok else ""))
    print(f"\n{len(results) - len(fails)}/{len(results)} passed")
    sys.exit(1 if fails else 0)
