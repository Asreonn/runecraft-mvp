"""Run v3 build modifiers, faith-tree entries and v3 artifact combat hooks (Python twin of
scripts/meta/build_mods.gd, scripts/meta/faith_tree.gd mod_entries and scripts/v3_artifacts.gd).
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
_FAITH_CACHE = None
_ART_V3_CACHE = None
_MOD_CAPS = None


def _cap(stat, value):
    global _MOD_CAPS
    if _MOD_CAPS is None:
        path = ROOT / "data" / "meta" / "progression_v1.json"
        _MOD_CAPS = json.loads(path.read_text(encoding="utf-8"))["mods"]["caps"]
    bounds = _MOD_CAPS.get(stat)
    return max(bounds[0], min(float(value), bounds[1])) if bounds else float(value)


def faith_tree_data():
    global _FAITH_CACHE
    if _FAITH_CACHE is None:
        p = ROOT / "data" / "meta" / "faith_tree_v1.json"
        _FAITH_CACHE = json.loads(p.read_text(encoding="utf-8")) if p.exists() else {"nodes": []}
    return _FAITH_CACHE


def artifacts_v3_data():
    global _ART_V3_CACHE
    if _ART_V3_CACHE is None:
        p = ROOT / "data" / "artifacts_v3.json"
        _ART_V3_CACHE = json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}
    return _ART_V3_CACHE


def v3_artifact_entry(aid: str) -> dict:
    d = artifacts_v3_data()
    for grp in ("keep", "new", "start"):
        if aid in d.get(grp, {}):
            return d[grp][aid]
    return {}


def v3_artifact_param(aid: str, key: str, fallback: float = 0.0) -> float:
    return float(v3_artifact_entry(aid).get("params", {}).get(key, fallback))


def v3_artifact_mod_entries(ids) -> list:
    out = []
    for aid in ids or ():
        artifact = v3_artifact_entry(str(aid))
        for row in artifact.get("mods", []):
            mod = dict(row)
            if "value_param" in mod:
                mod["value"] = float(artifact["params"][mod["value_param"]]) - float(mod.get("value_base", 0.0))
            out.append(mod)
    return out


def faith_mod_entries(ranks: dict) -> list:
    """Twin of scripts/meta/faith_tree.gd mod_entries(account) for a {node_id: rank} map."""
    out = []
    if not ranks:
        return out
    for n in faith_tree_data().get("nodes", []):
        r = int(ranks.get(str(n["id"]), 0))
        if r <= 0:
            continue
        for e in n.get("effects", []):
            if str(e.get("stat", "")) == "effect_flag":
                out.append({"stat": "effect_flag", "value": str(e.get("value", "")), "params": dict(e.get("params", {}))})
                continue
            row = {"stat": str(e["stat"]), "kind": str(e.get("kind", "inc")), "value": float(e.get("per_rank", 0.0)) * r}
            if "filter" in e:
                row["filter"] = e["filter"]
            if "params" in e:
                row["params"] = e["params"]
            if row["kind"] == "flag":
                row["kind"] = "flat"
                row["value"] = 1.0
            out.append(row)
    return out


def _matches(filt: dict, ctx: dict) -> bool:
    if not filt:
        return True
    for k, want in filt.items():
        if k not in ctx:
            return False
        have = ctx[k]
        if isinstance(want, list):
            if have not in want:
                return False
        elif isinstance(want, bool):
            if bool(have) != want:
                return False
        elif str(have) != str(want):
            return False
    return True


class BuildMods:
    """Generic modifier engine matching scripts/meta/build_mods.gd."""

    def __init__(self, entries=None):
        self.entries = []
        self.flags = {}
        self._stats = set()
        if entries:
            self.add_entries(entries)

    def add_entries(self, es):
        for e in es or ():
            if not isinstance(e, dict) or "stat" not in e:
                continue
            if str(e["stat"]) == "effect_flag":
                self.flags[str(e.get("value", ""))] = dict(e.get("params", {}))
                continue
            self.entries.append(e)
            self._stats.add(str(e["stat"]))

    def any(self, stat: str) -> bool:
        return stat in self._stats

    def value(self, stat: str, base: float, ctx: dict = None) -> float:
        if stat not in self._stats:
            return _cap(stat, base)
        ctx = ctx or {}
        flat = 0.0
        inc = 0.0
        more = 1.0
        set_v = None
        for e in self.entries:
            if str(e["stat"]) != stat or not _matches(e.get("filter", {}), ctx):
                continue
            kind = str(e.get("kind", "inc"))
            val = float(e.get("value", 0.0))
            if kind == "flat":
                flat += val
            elif kind == "inc":
                inc += val
            elif kind == "more":
                more *= 1.0 + val
            elif kind == "set":
                set_v = val if set_v is None else min(set_v, val)
        v = (float(base) + flat) * (1.0 + inc) * more
        if set_v is not None:
            v = set_v
        return _cap(stat, v)

    def values(self, stat: str) -> list:
        out = []
        for entry in self.entries:
            if str(entry["stat"]) == stat and entry["value"] not in out:
                out.append(entry["value"])
        return out

    def flat(self, stat: str, ctx: dict = None) -> float:
        if stat not in self._stats:
            return 0.0
        ctx = ctx or {}
        s = 0.0
        for e in self.entries:
            if str(e["stat"]) == stat and str(e.get("kind", "")) == "flat" and _matches(e.get("filter", {}), ctx):
                s += float(e.get("value", 0.0))
        return s

    def has_flag(self, stat: str) -> bool:
        return any(str(e["stat"]) == stat and str(e.get("kind", "")) == "flag"
                   and (not isinstance(e.get("value"), bool) or e["value"])
                   for e in self.entries)

    def has_entry(self, stat: str, ctx: dict = None) -> bool:
        if stat not in self._stats:
            return False
        ctx = ctx or {}
        for e in self.entries:
            if str(e["stat"]) == stat and _matches(e.get("filter", {}), ctx):
                if str(e.get("kind", "")) == "flag" and isinstance(e.get("value"), bool) and not e["value"]:
                    continue
                return True
        return False

    def entry_params(self, stat: str, ctx: dict = None) -> dict:
        if stat not in self._stats:
            return {}
        ctx = ctx or {}
        for e in self.entries:
            if str(e["stat"]) == stat and _matches(e.get("filter", {}), ctx):
                p = e.get("params", {})
                return p if isinstance(p, dict) else {}
        return {}


def op_ctx(op, ctx, dot: bool = False) -> dict:
    p = op.params if hasattr(op, "params") else op.get("params", {})
    rune = str(getattr(op, "rune", "") if hasattr(op, "rune") else op.get("rune", ""))
    depth = int(getattr(op, "depth", 0) if hasattr(op, "depth") else op.get("depth", 0))
    mini = bool(getattr(ctx, "mini_attack", False))
    summon = mini or bool(getattr(ctx, "summon_attack", False))
    el = str(p.get("element", getattr(ctx, "element", "") or ""))
    return {
        "dot": dot,
        "status": str(p.get("status", "")) if dot else "",
        "element": el,
        "rune": rune,
        "native": depth == 0 and not mini,
        "summon": summon,
    }


def has_art(world, aid: str) -> bool:
    return aid in getattr(world, "artifacts", ())


def golem_hp_mult(world) -> float:
    m = 1.0
    bm = getattr(world, "mods", None)
    if bm is not None and bm.any("v3_golem_hp"):
        m *= bm.value("v3_golem_hp", 1.0, {"rune": "golem"})
    if has_art(world, "V3_STONE_GIANT"):
        m *= v3_artifact_param("V3_STONE_GIANT", "hp_mult", 1.5)
    return m


def hive_beetle_bonus(world) -> int:
    add = 0
    bm = getattr(world, "mods", None)
    if bm is not None and bm.any("v3_hive_beetles_add"):
        add += int(bm.flat("v3_hive_beetles_add", {"rune": "hive"}))
    if has_art(world, "V3_QUEEN_BEE"):
        add += int(v3_artifact_param("V3_QUEEN_BEE", "add", 2.0))
    return add


def v3_hit_mult(world, e, element: str) -> float:
    arts = getattr(world, "artifacts", ())
    if not arts:
        return 1.0
    m = 1.0
    if "V3_BLIND_AIM" in arts and e.has("blind"):
        m *= v3_artifact_param("V3_BLIND_AIM", "mult", 1.25)
    if "V3_GROUNDING" in arts and element == "electric" and e.has("wet"):
        m *= v3_artifact_param("V3_GROUNDING", "mult", 1.5)
    if "V3_BRITTLE_ICE" in arts and (world.t < e.frozen_until or e.has("frozen")):
        m *= v3_artifact_param("V3_BRITTLE_ICE", "mult", 2.0)
        e.frozen_until = -1.0
        for k in [k for k in e.st if (k[0] if isinstance(k, tuple) else str(k).split("|")[0]) == "frozen"]:
            e.st.pop(k, None)
    return m


def v3_damage_mult(world, e) -> float:
    arts = world.artifacts
    mult = 1.0
    if "V3_BARE_TARGET" in arts and e.effective_armor() <= 0.001:
        mult *= v3_artifact_param("V3_BARE_TARGET", "mult", 1.25)
    if "V3_HOT_GROUND" in arts and any(world.field_contains(f, e) for f in world.fields):
        mult *= v3_artifact_param("V3_HOT_GROUND", "mult", 1.2)
    return mult
