#!/usr/bin/env python3
"""Tree v2 (Claude, 2026-11-23; docs/archive/design/skill_tree_v2.md): the 36 combat-rule Specialization effects become
artifacts. Each artifact `X<v1 node id>` carries `grants_effect` (same effect code, params from meta_registry_v1.json);
names / descriptions come from the existing node translations (EN scripts/locale/meta_en.json, TR node name_tr/text_tr).
Rarity follows the old node weight: road → common, notable → rare, keystone → epic. Idempotent: rewrites only rows with `grants_effect`.
"""
import json, os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
P = lambda *a: os.path.join(ROOT, *a)
MOVED = ["burn.ash_crown", "burn.ash_legacy", "burn.ash_trail", "burn.ember_strike", "burn.first_ignition", "burn.flame_wave",
         "burn.heat_mark", "burn.keep_strongest", "chain.bridge", "chain.first_hop", "chain.focus", "chain.graft_seal",
         "chain.no_recent", "chain.prefer_unhit", "chain.spread", "chain.storm_net", "chain.track_load", "poison.clock",
         "poison.contagious_end", "poison.intensify", "poison.plague", "poison.threshold_mark", "graft.first_bond",
         "graft.repeat_filter", "graft.second_place", "graft.delayed_warning", "tower.combined_defense", "tower.crossfire",
         "tower.distributed_realm", "tower.field_base", "tower.outer_line", "tower.road_cutter", "tower.sibling_mark",
         "tower.spread_watch", "tower.support_band", "tower.wide_defense"]
RARITY = {"road": "common", "notable": "rare", "keystone": "epic", "origin": "rare"}
SOURCES = {"common": ["boss", "caravan", "cave", "altar"], "rare": ["boss", "caravan", "cave", "altar"], "epic": ["boss", "boss_final", "keeper"]}


def main():
    reg = json.load(open(P("data/meta/meta_registry_v1.json")))["nodes"]
    v1 = {n["id"]: n for n in json.load(open(P("production/archive/skill_trees_v1_v2/specialization_v1.json")))["nodes"]}
    meta_en = json.load(open(P("scripts/locale/meta_en.json")))["spec"]
    art_p = P("data/artifacts_v1.json")
    art = json.load(open(art_p))
    loc = {lang: json.load(open(P("scripts/locale/%s.json" % lang))) for lang in ("en", "tr")}
    for k in [k for k in art["artifacts"] if "grants_effect" in art["artifacts"][k]]:     # only rows this tool wrote
        del art["artifacts"][k]
    for eff in MOVED:
        row = next(r for r in reg if r.get("tree") == "specialization" and r.get("effect_id") == eff)
        nid = row["node_id"]
        node = v1[nid]
        aid = "X" + nid                       # X = moved Specialization effect (S01-S05 are the simple artifacts)
        rarity = RARITY.get(node["type"], "common")
        art["artifacts"][aid] = {"rarity": rarity, "kind": "spec", "name_key": "artifact_%s_name" % aid,
                                 "desc_key": "artifact_%s_desc" % aid, "params": {}, "icon": "icon_pa_harvest",
                                 "sources": SOURCES[rarity], "grants_effect": eff}
        en = meta_en.get(nid, {})
        loc["en"]["ui"]["artifact_%s_name" % aid] = en.get("name", node["name_tr"])
        loc["en"]["ui"]["artifact_%s_desc" % aid] = en.get("text", node["text_tr"])
        loc["tr"]["ui"]["artifact_%s_name" % aid] = node["name_tr"]
        loc["tr"]["ui"]["artifact_%s_desc" % aid] = row.get("intent_tr") or node["text_tr"]
    open(art_p, "w").write(json.dumps(art, indent=2, ensure_ascii=False) + "\n")
    for lang, d in loc.items():
        open(P("scripts/locale/%s.json" % lang), "w").write(json.dumps(d, indent=2, ensure_ascii=False) + "\n")
    print("artifacts:", len(art["artifacts"]), "(+%d spec)" % len(MOVED))


if __name__ == "__main__":
    main()
