"""RuneCraft rune recipe resolver: parse -> canonical -> compile -> describe -> cost.

Reference implementation of data/rune_mechanics_v1.json. Pure stdlib, deterministic.
Recipe grammar:  rune<grade>{ability:[recipe, recipe], ability:[...]}
  e.g.  fire3{burn:[electric3{chain:[ice1]}]}

Nothing here knows about specific rune pairs: every result comes from the
generic families + the carrier compatibility table in the spec.
"""
from __future__ import annotations

import json
import math
import re
from dataclasses import dataclass, field, replace
from pathlib import Path
from data_override import load_data
import rune_modes

ROOT = Path(__file__).resolve().parents[2]
SPEC_PATH = ROOT / "data" / "rune_mechanics_v1.json"


HOST_ONLY = {"SummonVolcano", "SummonGolem", "SummonHive", "MeteorCall"}   # summons: host runtime at depth 0, mini summons when grafted
PAYLOAD = {"Damage", "ApplyStatus", "ForceMove", "CreateGroundField", "ModifyIncomingDamage", "ManaSiphon"}
PROPAGATORS = {"ChainTransfer", "Pierce", "AreaImpact", "SpawnFragments", "MultiImpact", "PathGather", "PathStream"}
ALLY_PAYLOAD = {"Guard", "Intercept", "CadenceRamp"}
RUNTIME_PAYLOAD = PAYLOAD | ALLY_PAYLOAD | {"OnDeath", "OnKill", "Link", "ThresholdCounter", "HeadReader", "Decompression"}
RUNTIME_PROPAGATORS = PROPAGATORS | {
    "Fork", "Line", "Wave", "Ring", "Replay", "Volley", "Relay", "MeteorFall", "Aura",
    "ExpandingRing", "TravelingWave", "ScatteredImpacts", "InvokeNativeAttack",
}
FAMILIES = HOST_ONLY | RUNTIME_PAYLOAD | RUNTIME_PROPAGATORS
SUPPORT_OPERATORS = {
    key for key, row in json.loads((ROOT / "data" / "support_projections_v1.json").read_text())["operators"].items()
    if row
}


class RecipeError(ValueError):
    def __init__(self, code: str, msg: str):
        super().__init__(f"{code}: {msg}")
        self.code = code


def _check_families(value, path, errors):
    if isinstance(value, dict):
        if "family" in value:
            family = value["family"]
            if not isinstance(family, str) or family not in FAMILIES:
                errors.append(f"{path}: unknown family {family!r}")
        for key, child in value.items():
            if isinstance(child, (dict, list)):
                _check_families(child, f"{path}.{key}", errors)
    elif isinstance(value, list):
        for index, child in enumerate(value):
            _check_families(child, f"{path}[{index}]", errors)


def catalog_errors(rune_id, rune):
    errors = []
    for key, definition in rune["ops"].items():
        _check_families(definition, f"{rune_id}.ops.{key}", errors)
    for ability in rune["abilities"]:
        path = f"{rune_id}.{ability['id']}"
        graft = ability.get("graft", {})
        for key, definition in graft.get("ops", {}).items():
            _check_families(definition, f"{path}.graft.ops.{key}", errors)
        for key, definition in graft.items():
            if key != "ops":
                _check_families(definition, f"{path}.graft.{key}", errors)
        if "v4" in ability:
            operator = ability["v4"].get("operator", "")
            if not isinstance(operator, str) or operator not in SUPPORT_OPERATORS:
                errors.append(f"UNRESOLVED_SUPPORT_PROJECTION {path} (operator {operator or '?'})")
    return errors


def load_spec(path: Path = SPEC_PATH) -> dict:
    spec = load_data(path)
    errors = []
    for rid, r in spec["runes"].items():
        errors.extend(catalog_errors(rid, r))
        r["id"] = rid
        r["ability_by_id"] = {a["id"]: a for a in r["abilities"]}
    if errors:
        raise RecipeError("catalog", f"{path}: " + "; ".join(errors))
    return spec


SPEC = load_spec()
BLESSING = load_data(ROOT / "data" / "structures_v1.json")["blessing"]


# ---------------------------------------------------------------- parse

@dataclass
class Node:
    rune: str
    grade: int
    grafts: dict = field(default_factory=dict)  # ability_id -> [Node]

    pick: str = ""  # trailing fields preserve every legacy positional Node API
    blessed: bool = False
    root_replacement: "Node | None" = None

    def to_json(self) -> dict:
        out = {"rune": self.rune, "grade": self.grade, "grafts": {a: [k.to_json() for k in kids] for a, kids in self.grafts.items()}}
        if self.pick:
            out["pick"] = self.pick
        if self.blessed:
            out["blessed"] = True
        if self.root_replacement is not None:
            out["root_replacement"] = self.root_replacement.to_json()
        return out

    @classmethod
    def from_json(cls, data):
        rr = data.get("root_replacement")
        return cls(
            data["rune"],
            int(data["grade"]),
            {a: [cls.from_json(k) for k in kids] for a, kids in data.get("grafts", {}).items()},
            data.get("pick", ""),
            data.get("blessed", False),
            cls.from_json(rr) if isinstance(rr, dict) and rr else None,
        )

    def size(self) -> int:
        extra = self.root_replacement.size() if self.root_replacement is not None else 0
        return 1 + extra + sum(c.size() for cs in self.grafts.values() for c in cs)

    def depth(self) -> int:
        depths = [c.depth() for cs in self.grafts.values() for c in cs]
        if self.root_replacement is not None:
            depths.append(self.root_replacement.depth())
        return 1 + max(depths, default=0)


_TOKEN = re.compile(r"\s*([a-z_]+\d|[a-z_]+|[{}\[\]:,!()=])")


def parse(text: str, spec: dict = SPEC) -> Node:
    toks = [m.group(1) for m in _TOKEN.finditer(text)]
    if "".join(toks) != re.sub(r"\s+", "", text):
        raise RecipeError("syntax", f"unparsable recipe: {text!r}")
    pos = 0

    def peek():
        return toks[pos] if pos < len(toks) else None

    def take(expect=None):
        nonlocal pos
        t = peek()
        if t is None or (expect and t != expect):
            raise RecipeError("syntax", f"expected {expect!r} at token {pos} in {text!r}")
        pos += 1
        return t

    def node() -> Node:
        t = take()
        m = re.fullmatch(r"([a-z_]+)(\d)", t)
        if not m:
            raise RecipeError("syntax", f"expected rune+grade, got {t!r}")
        rid, g = m.group(1), int(m.group(2))
        if rid not in spec["runes"]:
            raise RecipeError("unknown_rune", rid)
        if not 1 <= g <= 5:
            raise RecipeError("bad_grade", t)
        n = Node(rid, g)
        for _ in range(2):
            if peek() == "=" and n.root_replacement is None:
                take("=")
                take("(")
                n.root_replacement = node()
                take(")")
            elif peek() == ":" and not n.pick:
                take(":")
                n.pick = take()
            else:
                break
        if peek() == "!":
            take("!")
            n.blessed = True
        if peek() == "{":
            take("{")
            while peek() != "}":
                ab = take()
                take(":")
                take("[")
                kids = []
                while peek() != "]":
                    kids.append(node())
                    if peek() == ",":
                        take(",")
                take("]")
                n.grafts.setdefault(ab, []).extend(kids)
                if peek() == ",":
                    take(",")
            take("}")
        return n

    root = node()
    if pos != len(toks):
        raise RecipeError("syntax", f"trailing tokens in {text!r}")
    validate(root, spec)
    return root


def validate(n: Node, spec: dict = SPEC) -> None:
    if n.rune not in spec["runes"]:
        raise RecipeError("unknown_rune", n.rune)
    aliases = spec.get("ability_migrations", {}).get(n.rune, {})
    if n.pick in aliases:
        n.pick = aliases[n.pick]
    for old, new in aliases.items():
        if old in n.grafts:
            n.grafts.setdefault(new, []).extend(n.grafts.pop(old))
    r = spec["runes"][n.rune]
    errors = catalog_errors(n.rune, r)
    if errors:
        raise RecipeError("catalog", "; ".join(errors))
    if not isinstance(n.blessed, bool):
        raise RecipeError("syntax", "invalid blessing marker")
    if n.root_replacement is not None:
        if not isinstance(n.root_replacement, Node):
            raise RecipeError("root_invalid", "invalid root_replacement")
        rr_err = rune_modes.validate_root_replacement(spec, n, n.root_replacement)
        if rr_err:
            raise RecipeError(rr_err["code"], str(rr_err.get("reason", rr_err["code"])))
        validate(n.root_replacement, spec)
    ability_by_id = {a["id"]: a for a in r["abilities"]}
    if n.pick:
        picked = ability_by_id.get(n.pick)
        if picked is None:
            raise RecipeError("unknown_ability", f"{n.rune} has no ability {n.pick!r}")
        if picked["grade"] > n.grade:
            raise RecipeError("locked_on_donor", f"{r['tr']} G{n.grade}: '{picked['tr']}' {gde(picked['grade'])} açılır")
    if n.pick:
        slot = ability_by_id[n.pick]["slot"]
        if slot != n.pick and slot in n.grafts and slot not in ability_by_id:
            n.grafts.setdefault(n.pick, []).extend(n.grafts.pop(slot))
    for ab, kids in n.grafts.items():
        a = ability_by_id.get(ab)
        if a is None:
            raise RecipeError("unknown_ability", f"{n.rune} has no ability {ab!r}")
        if a["grade"] > n.grade:
            raise RecipeError("locked_on_receiver",
                              f"{r['tr']} G{n.grade}: '{a['tr']}' {gde(a['grade'])} açılır")
        for k in kids:
            validate(k, spec)


def canonical(n: Node, spec: dict = SPEC) -> str:
    r = spec["runes"][n.rune]
    s = f"{n.rune}{n.grade}"
    if n.root_replacement is not None:
        s += f"=({canonical(n.root_replacement, spec)})"
    if n.pick:
        s += f":{n.pick}"
    if n.blessed:
        s += "!"
    parts = []
    for a in r["abilities"]:  # ability order = grade order, fixed by spec
        kids = n.grafts.get(a["id"])
        if kids:
            parts.append(f"{a['id']}:[{','.join(canonical(k, spec) for k in sorted_kids(kids, spec))}]")
    return s + ("{" + ",".join(parts) + "}" if parts else "")


def sorted_kids(kids, spec: dict = SPEC):
    return sorted(kids, key=lambda k: (spec["runes"][k.rune]["order"], -k.grade, canonical(k, spec)))


# ---------------------------------------------------------------- compile

@dataclass
class Op:
    uid: str
    family: str
    params: dict
    rune: str
    grade: int
    depth: int
    abilities: list            # ability ids of the source rune that use this op
    slots: dict = field(default_factory=dict)       # slot -> [Op]
    slot_meta: dict = field(default_factory=dict)   # slot -> {carrier, ability, verb}
    carrier: str = ""          # carrier where this op was attached (host: '')
    verb: str = ""             # chain verb inherited from the receiving ability
    node: str = ""             # recipe node path that produced this op (blessings, presentation, pressure)
    transformed_by: list = field(default_factory=list)   # vNext transform grafts applied to this status op
    patched_by: list = field(default_factory=list)       # vNext summon patches applied to this summon op

    def to_json(self) -> dict:
        return {"uid": self.uid, "family": self.family, "params": _round(self.params),
                "src": f"{self.rune}{self.grade}", "depth": self.depth, "abilities": self.abilities,
                "carrier": self.carrier,
                "slots": {k: [o.to_json() for o in v] for k, v in sorted(self.slots.items())}}


@dataclass
class Rejection:
    path: str
    donor: str
    family: str
    reason: str


@dataclass
class Compiled:
    root: Node
    canonical: str
    ops: list                  # root event list (host natives + merged event-slot grafts)
    rejected: list
    notes: list                # locked-ability notes for donors
    artifacts: tuple = ()

    def to_json(self) -> dict:
        return {"canonical": self.canonical, "ops": [o.to_json() for o in self.ops],
                "rejected": [r.__dict__ for r in self.rejected], "notes": self.notes}


def grade_stats(rune: dict, g: int) -> dict:
    out = {}
    for k in range(1, g + 1):
        out.update(rune["grades"].get(str(k), {}))
    return out


def _resolve(v, stats):
    if isinstance(v, str) and v.startswith("$"):
        return stats.get(v[1:], 0)
    if isinstance(v, dict):
        return {k: _resolve(x, stats) for k, x in v.items()}
    if isinstance(v, list):
        return [_resolve(x, stats) for x in v]
    return v


def model(spec: dict) -> str:
    """The graft model in use. vNext (2026-11-09) is the only compiled model."""
    return spec["coefficients"].get("model", "vnext")


def _round(x):
    if isinstance(x, float):
        return round(x, 3)
    if isinstance(x, dict):
        return {k: _round(v) for k, v in x.items()}
    if isinstance(x, list):
        return [_round(v) for v in x]
    return x


def compile_recipe(recipe, spec: dict = SPEC, artifacts=None) -> Compiled:
    """Rune Kit vNext compiler (twin of rune_lib.compile_recipe). Natives run every open ability; a graft node runs
    only its picked ability (an unpicked legacy donor runs each open ability as its own pick). Graft ops inherit the
    host context (element, status, summon, carrier, trigger pressure) and are power-normalized once by R = N / N0."""
    root = parse(recipe, spec) if isinstance(recipe, str) else recipe
    validate(root, spec)
    rejected, notes = [], []
    ops = _compile_node(root, 0, {}, "r", rejected, notes, spec, root.grade)
    _apply_blessings(ops, root, spec)
    _plan_event(ops, spec)
    if not ops:
        raise RecipeError("empty", canonical(root, spec))
    return Compiled(root, canonical(root, spec), ops, rejected, notes, tuple(artifacts or ()))


def bless(node: Node) -> bool:
    """One permanent blessing identity; paying its curse is the structure transaction's job."""
    if node.blessed:
        return False
    validate(node)
    node.blessed = True
    return True


def _apply_blessings(ops, root, spec):
    paths = []

    def collect(node, path):
        if rune_modes.any_blessed_in_chain(node):
            paths.append(path)
        gmap = rune_modes.collect_replacement_grafts(node) if node.root_replacement is not None else node.grafts
        for ability, kids in gmap.items():
            for i, kid in enumerate(sorted_kids(kids, spec)):
                collect(kid, f"{path}.{ability}{i}")

    def scale(params, main):
        for key, value in params.items():
            if isinstance(value, (int, float)) and not isinstance(value, bool) and (key in BLESSING["damage_params"] or (main and key in BLESSING["main_effect_params"])):
                value *= BLESSING["multiplier"]
                params[key] = min(value, 1.0) if key == "pct" else value
            elif key == "native" and isinstance(value, list):
                for native in value:
                    scale(native, False)

    collect(root, "r")
    if not paths:
        return
    root_blessed = bool(rune_modes.any_blessed_in_chain(root))
    for op in _walk(ops):
        source = op.node
        if any(source == path or source.startswith(path + ".") for path in paths):
            scale(op.params, op.depth == 0 and root_blessed)


# ---------------------------------------------------------------- vNext pressure model

def _pv(spec):
    return spec["vnext"]["pressure"]


def area_targets(r: float, spec: dict = SPEC) -> float:
    return 1.0 + float(_pv(spec)["crowd_density"]) * math.pi * r * r


def root_ctx(rune_id: str, grade: int, spec: dict = SPEC) -> dict:
    r = spec["runes"][rune_id]
    s = grade_stats(r, grade)
    w = float(_pv(spec)["window_s"])
    kind = r["kind"]
    if kind == "meteor":
        rate = w / float(s.get("period", 3.0))
    elif kind == "volcano":
        life = float(s.get("life", 6.0))
        rate = w / float(s.get("period", 2.5)) * float(s.get("blobs", 1)) * life / (life + 1.0)
    elif kind == "golem":
        rate = w / 1.0 * 0.8
    elif kind == "hive":
        rate = float(s.get("beetles", 2)) * w / 1.0 * 0.75
    else:
        rate = w / float(r.get("attack_s", spec["reference"]["attack_period_s"]))
    return {"rate": rate, "targets": 1.0, "element": r["element"], "rune": rune_id, "grade": grade}


def slot_ctx(h: dict, carrier: str, p: dict, spec: dict = SPEC) -> dict:
    pv = _pv(spec)
    w = float(pv["window_s"])
    rate = float(h.get("rate", 0.0))
    tg = max(1.0, float(h.get("targets", 1.0)))
    out = dict(h)
    out["carrier"] = carrier
    if "route_flow" in p and carrier == "field":
        c = contacts_per_trigger("CreateGroundField", p, spec)
        out["rate"] = rate * c
        out["targets"] = max(1.0, 2.0 * float(p.get("route_radius", p.get("r", 0.0))) * float(pv.get("route_density", 1.0)))
    elif carrier in ("dot_tick", "movement"):
        dur = float(p.get("dur", 4.0))
        cov = min(1.0, rate * dur / (w * tg)) if w > 0.0 else 1.0
        per = w / max(0.05, float(p.get("interval", 1.0))) if carrier == "dot_tick" else w * float(pv["move_tiles_s"])
        out["rate"] = tg * cov * per
        out["targets"] = tg
    elif carrier == "retarget":
        n = float(p.get("hops", p.get("n", p.get("k", 1.0))))
        if "length" in p:
            n = 1.3
            if "direction" in p:
                out["rate"] = rate * contacts_per_trigger("PathStream", p, spec)
                out["targets"] = contacts_per_trigger("PathStream", p, spec)
                return out
        out["rate"] = rate * max(1.0, n) * float(pv["success"])
        out["targets"] = max(1.0, n * float(pv["success"]))
    elif carrier in ("impact_area", "decompression_splash"):
        t = area_targets(float(p.get("r", p.get("nova_r", p.get("slam_r", 0.5)))), spec)
        out["rate"] = rate * t
        out["targets"] = t
    elif carrier == "field":
        fd = float(p.get("trail_dur", p.get("dur", 4.0)))
        out["rate"] = rate * min(fd, w) * float(pv["field_targets"])
        out["targets"] = float(pv["field_targets"])
    elif carrier == "threshold":
        n2 = float(p.get("threshold", p.get("max", p.get("max_stacks", p.get("max_int", pv["default_threshold"])))))
        out["rate"] = rate / max(1.0, n2)
        out["targets"] = 1.0
    elif carrier == "death":
        out["rate"] = rate * float(pv["kill_share"])
        out["targets"] = 1.0
    elif carrier == "heal":
        out["rate"] = rate * float(pv["heal_share"])
    return out


def contacts_per_trigger(family: str, p: dict, spec: dict = SPEC) -> float:
    pv = _pv(spec)
    c = 1.0
    if family == "PathGather":
        c = max(1.0, 2.0 * float(p.get("route_radius", 0.0)) * float(pv.get("route_density", 1.0)))
    elif family == "PathStream":
        c = max(1.0, float(p.get("length", 0.0)) * float(pv.get("route_density", 1.0)) * float(pv["success"]))
    elif family in ("AreaImpact", "Ring", "ExpandingRing", "Decompression"):
        c = area_targets(float(p.get("r", 0.5)), spec)
    elif family == "SpawnFragments":
        c = float(p.get("n", 1)) * float(pv["success"])
    elif family in ("Fork", "Volley"):
        c = float(p.get("k", p.get("n", 1))) * float(pv["success"])
    elif family == "ChainTransfer":
        c = float(p.get("hops", 1)) * float(pv["success"])
    elif family == "Pierce":
        c = float(p.get("n", 1)) * float(pv["success"])
    elif family in ("Line", "Wave"):
        c = 1.3
    elif family == "TravelingWave":
        c = 1.6
    elif family in ("MultiImpact", "ScatteredImpacts"):
        c = float(p.get("n", 1)) * area_targets(float(p.get("r", 0.3)), spec)
    elif family == "MeteorFall":
        c = float(p.get("n", 1)) * area_targets(float(p.get("r", 0.45)), spec)
    elif family == "SummonVolcano":
        c = float(p.get("life", 6)) / max(0.1, float(p.get("period", 2.5))) * float(p.get("blobs", 1)) * 0.9
    elif family == "SummonGolem":
        c = float(p.get("life", 10)) / max(0.1, float(p.get("attack_s", 1.0))) * 0.8
    elif family == "SummonHive":
        c = float(p.get("beetles", 2)) * float(p.get("life", 10)) / max(0.1, float(p.get("bite_s", 1.0))) * 0.75
    elif family == "OnKill":
        if bool(p.get("child_event", False)):
            c = float(pv["kill_share"])
        else:
            c = float(pv["kill_share"]) * float(p.get("life", 4)) / max(0.1, float(p.get("bite_s", 1.0))) * 0.75
    elif family == "CreateGroundField":
        if "route_flow" in p:
            ticks = math.floor((float(p.get("dur", 1.0)) + 1e-9) / max(0.05, float(p.get("tick_interval", 1.0))))
            targets = max(1.0, 2.0 * float(p.get("route_radius", p.get("r", 0.0))) * float(pv.get("route_density", 1.0)))
            c = ticks * targets
        else:
            c = float(p.get("dur", 1.0)) * float(pv["field_targets"])
    elif family == "OnDeath":
        c = float(pv["kill_share"]) * 3.0
    elif family == "ThresholdCounter":
        c = 1.0 / max(1.0, float(p.get("threshold", 3)))
    elif family in ("InvokeNativeAttack", "Intercept", "CadenceRamp"):
        c = 1.0
    every = float(p.get("every", 0))
    if every > 1.0:
        c /= every
    return c


def pressure_contacts(family: str, p: dict, h: dict, spec: dict = SPEC) -> float:
    if family == "ApplyStatus" and p.get("status", "") in spec["vnext"]["statuses_dot"]:
        dot = slot_ctx(h, "dot_tick" if p["status"] != "bleed" else "movement", p, spec)
        return float(dot["rate"]) * max(1.0, float(p.get("max_stacks", 1)) * 0.5 + 0.5)
    return float(h.get("rate", 0.0)) * contacts_per_trigger(family, p, spec)


def native_ctx(rune_id: str, grade: int, ability: dict, spec: dict = SPEC) -> dict:
    r = spec["runes"][rune_id]
    stats = grade_stats(r, grade)
    h = root_ctx(rune_id, grade, spec)
    for key in ability["ops"]:
        d = r["ops"][key]
        if "under" in d:
            parent = r["ops"][d["under"][0]]
            for a in r["abilities"]:
                if a["slot"] == d["under"][1] and d["under"][0] in a["ops"]:
                    return slot_ctx(h, a["carrier"], _resolve(parent, stats), spec)
    trig = ability.get("vnext", {}).get("native_trigger", "")
    if trig and trig in r["ability_by_id"]:
        a2 = r["ability_by_id"][trig]
        owner = r["ops"][a2["ops"][-1]]
        return slot_ctx(h, a2["carrier"], _resolve(owner, stats), spec)
    return h


def pressure_mult(ops_defs: list, h: dict, native: dict, depth: int, donor_grade: int, host_grade: int, spec: dict = SPEC) -> dict:
    n = 0.0
    n0 = 0.0
    for d in ops_defs:
        n += pressure_contacts(d["family"], d, h, spec)
        n0 += pressure_contacts(d["family"], d, native, spec) if d["family"] not in HOST_ONLY else float(native.get("rate", 0.0))
    pv = _pv(spec)
    r = max(1.0, n / n0) if n0 > 0.0 else 1.0
    depth_k = float(pv["depth_base"]) ** max(0, depth - 1)
    q = 1.0 + float(pv["quality_host_grade"]) * max(0, host_grade - donor_grade)
    econ_k = float(pv.get("economy_depth_base", pv["depth_base"])) ** max(0, depth - 1)   # VN2-B: deep mana grafts do not snowball
    return {"m": r ** -float(pv["alpha"]) * depth_k * q, "econ": r ** -float(pv["economy_alpha"]) * econ_k,
            "n": n, "n0": n0, "r": r}


# ---------------------------------------------------------------- compile

_INLINE_SLOTS = ("attack", "impact", "then")


def _bind(v, stats, element):
    if isinstance(v, str):
        if v == "@element":
            return element
        if v.startswith("$"):
            return stats.get(v[1:], 0)
        return v
    if isinstance(v, dict):
        return {k: _bind(x, stats, element) for k, x in v.items()}
    if isinstance(v, list):
        return [_bind(x, stats, element) for x in v]
    return v


def _make_op(d: dict, uid: str, n: Node, depth: int, carrier: str, verb: str, node_path: str) -> Op:
    from copy import deepcopy
    params = {k: deepcopy(v) for k, v in d.items() if k not in ("family", "under")}
    op = Op(uid=uid, family=d["family"], params=params, rune=n.rune, grade=n.grade, depth=depth, abilities=[],
            carrier=carrier, verb=verb, node=node_path)
    for slot in _INLINE_SLOTS:
        if isinstance(params.get(slot), list):
            kids = [_make_op(kd, f"{uid}.{slot}{i}", n, depth, carrier, verb, node_path) for i, kd in enumerate(params[slot])]
            del params[slot]
            op.slots[slot] = kids
            op.slot_meta[slot] = {"carrier": "entity_attack" if slot == "attack" else ("impact_hit" if slot == "impact" else "threshold")}
    return op


def _scale_op(op: Op, m: float, econ: float, spec: dict) -> None:
    if op.family == "PathGather" and "dist" in op.params:
        op.params["dist"] = float(op.params["dist"]) * min(1.0, max(0.0, m))
    _scale_params(op.params, m, econ, spec)
    for slot in _INLINE_SLOTS:
        for kid in op.slots.get(slot, []):
            _scale_op(kid, m, econ, spec)


def _scale_same_depth(op: Op, target_depth: int, m: float, econ: float, spec: dict) -> None:
    if op.family == "PathGather" and "dist" in op.params:
        op.params["dist"] = float(op.params["dist"]) * min(1.0, max(0.0, m))
    _scale_params(op.params, m, econ, spec)
    for kids in op.slots.values():
        for kid in kids:
            if int(kid.depth) == target_depth:
                _scale_same_depth(kid, target_depth, m, econ, spec)


def _carry_pressure_same_depth(op: Op, target_depth: int, info: dict) -> None:
    op.params["pressure"] = info
    for kids in op.slots.values():
        for kid in kids:
            if int(kid.depth) == target_depth:
                _carry_pressure_same_depth(kid, target_depth, info)


def _scale_params(p: dict, m: float, econ: float, spec: dict) -> None:
    c = spec["coefficients"]
    for k, v in list(p.items()):
        if isinstance(v, (int, float)) and not isinstance(v, bool):
            if k in c.get("economy_params", []):
                p[k] = float(v) * econ
            elif k in c["damage_params"] and k not in ("power", "frac"):
                p[k] = float(v) * m
        elif k == "route_flow" and isinstance(v, dict):
            if "dist" in v:
                v["dist"] = float(v["dist"]) * min(1.0, max(0.0, m))
        elif k == "native" and isinstance(v, list):
            for x in v:
                _scale_params(x, m, econ, spec)
    if "frac" in p or "power" in p or ("pct" in p and "range" in p):
        p["scale"] = float(p.get("scale", 1.0)) * m


def _own(op: Op, ability_id: str) -> None:
    op.abilities.append(ability_id)
    for slot in _INLINE_SLOTS:
        for kid in op.slots.get(slot, []):
            _own(kid, ability_id)


def _carry_pressure(op: Op, info: dict) -> None:
    op.params["pressure"] = info
    for slot in _INLINE_SLOTS:
        for kid in op.slots.get(slot, []):
            _carry_pressure(kid, info)


def _transformable(o, spec) -> bool:
    return o is not None and o.family == "ApplyStatus" and (o.params.get("status", "") in spec["vnext"]["statuses_dot"] or o.params.get("status", "") == "mana_mark")


def _host_status(ops: list, depth: int, spec: dict):
    for o in ops:
        if o.depth == depth and o.family == "ApplyStatus" and _transformable(o, spec):
            return o
    return None


def _host_summon(ops: list, depth: int, family: str = ""):
    for o in ops:
        if o.depth == depth and o.family in HOST_ONLY and (not family or o.family == family):
            return o
    return None


def _patch_status(op: Op, patch: dict, spec: dict) -> float:
    p = op.params
    rules = spec["vnext"]["transform_keys"]
    old_max = max(1.0, float(p.get("max_stacks", 1)))
    old_acc = float(p.get("accel", 1.0)) if float(p.get("accel", 1.0)) > 0.0 else 1.0
    for k, v in patch.items():
        if k == "extra_max_stacks":
            p["extra_max_stacks"] = max(int(p.get("extra_max_stacks", 0)), int(v))
            continue
        rule = rules.get(k, "max")
        if k not in p or float(p.get(k, 0)) == 0.0:
            p[k] = v
        elif rule == "min":
            p[k] = min(float(p[k]), float(v))
        elif rule == "add":
            p[k] = float(p[k]) + float(v)
        else:
            p[k] = max(float(p[k]), float(v))
    new_max = old_max + float(p.get("extra_max_stacks", 0))
    new_acc = float(p.get("accel", 1.0)) if float(p.get("accel", 1.0)) > 0.0 else 1.0
    before = old_max / old_acc ** (old_max - 1.0)
    after = new_max / new_acc ** (new_max - 1.0)
    return max(1.0, after / before)


def _imprint_op(path: str, n: Node, depth: int, element: str, carrier: str, adapter: str, spec: dict) -> Op:
    a = spec["vnext"]["adapters"].get(adapter, spec["vnext"]["adapters"]["imprint"])
    if adapter == "micro_mark":
        d = {"family": "ApplyStatus", "status": "mana_mark", "mark_pct": float(a["mark_pct"]), "r": 1.0, "dur": float(a["dur"]), "adapter": adapter}
    else:
        d = {"family": "ApplyStatus", "status": "imprint", "element": element, "dur": float(a["dur"]), "max_stacks": 1,
             "amp": float(a["amp_per_level"]), "adapter": "imprint"}
    return _make_op(d, f"{path}.{n.rune}{n.grade}.imprint", n, depth, carrier, "", path)


def _slot_host(h: dict, a: dict, owner, node_ops: list, depth: int, spec: dict) -> dict:
    carrier = a["carrier"]
    p = owner.params if owner is not None else {}
    out = slot_ctx(h, carrier, p, spec)
    if owner is not None and owner.family != "ApplyStatus" and owner.family not in ("ChainTransfer", "Pierce", "AreaImpact", "SpawnFragments", "Fork"):
        c = contacts_per_trigger(owner.family, owner.params, spec)
        out["rate"] = float(h.get("rate", 0.0)) * c
        out["targets"] = max(1.0, c)
    out["depth"] = depth
    out["status"] = None
    out["summon"] = None
    if _transformable(owner, spec):
        out["status"] = owner
    elif a["slot"] == "event":
        out["status"] = _host_status(node_ops, depth, spec)
    if owner is not None and owner.family in HOST_ONLY:
        out["summon"] = owner
    elif a["slot"] == "event":
        out["summon"] = _host_summon(node_ops, depth)
    return out


def _chain_verb(a: dict, spec: dict) -> str:
    return a.get("chain_verb") or spec["carriers"][a["carrier"]]["chain_verb"]


def _attach(out: list, owner, slot: str, a: dict, children: list, spec: dict) -> None:
    if not children:
        return
    if owner is None:
        out.extend(children)
        return
    owner.slots.setdefault(slot, []).extend(children)
    owner.slot_meta[slot] = {"carrier": a["carrier"], "ability": a["id"], "verb": _chain_verb(a, spec)}
    for option in ("exit_reasons", "allow_dead"):
        if option in a:
            owner.slot_meta[slot][option] = a[option]


def _compile_kids(n: Node, a: dict, kids: list, depth: int, sh: dict, path: str, rejected, notes, spec, host_grade) -> list:
    children = []
    sh["verb"] = _chain_verb(a, spec)
    for i, k in enumerate(sorted_kids(kids, spec)):
        children += _compile_node(k, depth, sh, f"{path}.{a['id']}{i}", rejected, notes, spec, host_grade)
    return children


def _compile_node(n: Node, depth: int, host: dict, path: str, rejected, notes, spec, host_grade) -> list:
    craft_mode = rune_modes.resolve_craft_mode(spec, n, depth)
    if depth == 0:
        if craft_mode == rune_modes.MODE_ROOT_REPLACEMENT:
            src = rune_modes.effective_root(n)
            sr = spec["runes"][src.rune]
            sstats = grade_stats(sr, src.grade)
            sopen = [a for a in sr["abilities"] if a["grade"] <= src.grade]
            merged_grafts = rune_modes.collect_replacement_grafts(n)
            return _compile_native(src, sr, sstats, sopen, path, rejected, notes, spec, src.grade, merged_grafts, True)
        r0 = spec["runes"][n.rune]
        stats0 = grade_stats(r0, n.grade)
        open0 = [a for a in r0["abilities"] if a["grade"] <= n.grade and (not n.pick or a["id"] == n.pick)]
        return _compile_native(n, r0, stats0, open0, path, rejected, notes, spec, host_grade)
    if craft_mode == rune_modes.MODE_NATIVE_ATTACK:
        return _compile_native_attack(n, depth, host, path, rejected, notes, spec, host_grade)
    r = spec["runes"][n.rune]
    stats = grade_stats(r, n.grade)
    open_abs = [a for a in r["abilities"] if a["grade"] <= n.grade and (not n.pick or a["id"] == n.pick)]
    if depth > 0 and not n.pick:
        locked = [a for a in r["abilities"] if a["grade"] > n.grade]
        if locked:
            nxt = locked[0]
            notes.append({"path": path, "text": _text("compile_locked", rune=_rune_name(n.rune, spec),
                grade=n.grade, ability=_ability_name(n.rune, nxt), unlock=gde(nxt["grade"]))})
    out = []
    for a in open_abs:
        out += _compile_graft(n, r, stats, a, depth, host, path, rejected, notes, spec, host_grade)
    return out


def _compile_native(n: Node, r: dict, stats: dict, open_abs: list, path: str, rejected, notes, spec, host_grade, extra_grafts: dict | None = None, replace_grafts: bool = False) -> list:
    built: dict = {}
    out = []
    element = r["element"]
    for a in open_abs:
        for key in a["ops"]:
            if key not in built:
                d = _bind(r["ops"][key], stats, element)
                op = _make_op(d, f"{path}.{n.rune}{n.grade}.{key}", n, 0, "", "", path)
                built[key] = op
                under = r["ops"][key].get("under")
                if under and under[0] in built:
                    parent = built[under[0]]
                    slot = under[1]
                    parent.slots.setdefault(slot, []).append(op)
                    for ab2 in r["abilities"]:
                        if ab2["slot"] == slot and under[0] in ab2["ops"] and slot not in parent.slot_meta:
                            parent.slot_meta[slot] = {"carrier": ab2["carrier"], "ability": ab2["id"], "verb": _chain_verb(ab2, spec)}
                else:
                    out.append(op)
            built[key].abilities.append(a["id"])
    h = root_ctx(n.rune, n.grade, spec)
    h["depth"] = 0
    for a in open_abs:
        kids = list((extra_grafts or {}).get(a["id"], [])) if replace_grafts else list(n.grafts.get(a["id"], []))
        if not replace_grafts and extra_grafts and a["id"] in extra_grafts:
            kids.extend(extra_grafts[a["id"]])
        if not kids:
            continue
        owner = None
        for key in a["ops"]:
            if key in built:
                owner = built[key]
        if a["slot"] == "event":
            owner = None
        sh = _slot_host(h, a, owner, out, 0, spec)
        children = _compile_kids(n, a, kids, 1, sh, path, rejected, notes, spec, host_grade)
        _attach(out, owner, a["slot"], a, children, spec)
    return out


def _compile_native_attack(n: Node, depth: int, host: dict, path: str, rejected, notes, spec, host_grade) -> list:
    has_rr = n.root_replacement is not None
    src = rune_modes.effective_root(n)
    r = spec["runes"][src.rune]
    stats = grade_stats(r, src.grade)
    element = r["element"]
    carrier = host.get("carrier", "event")
    verb = host.get("verb", "")
    g1_ab = r["abilities"][0]
    open_abs = [a for a in r["abilities"] if a["grade"] <= src.grade]
    built: dict = {}
    native_ops = []
    for a in open_abs:
        for key in a["ops"]:
            if key not in built:
                d = _bind(r["ops"][key], stats, element)
                op = _make_op(d, f"{path}.{src.rune}{src.grade}.{key}", src, depth, carrier, verb, path)
                built[key] = op
                under = r["ops"][key].get("under")
                if under and under[0] in built:
                    parent = built[under[0]]
                    slot = under[1]
                    parent.slots.setdefault(slot, []).append(op)
                    for ab2 in r["abilities"]:
                        if ab2["slot"] == slot and under[0] in ab2["ops"] and slot not in parent.slot_meta:
                            parent.slot_meta[slot] = {"carrier": ab2["carrier"], "ability": ab2["id"], "verb": _chain_verb(ab2, spec)}
                else:
                    native_ops.append(op)
            built[key].abilities.append(a["id"])
    summon_op = None
    for op in native_ops:
        if op.family in HOST_ONLY:
            summon_op = op
            break
    payload_slot = "attack"
    if summon_op is not None and summon_op.family == "MeteorCall":
        payload_slot = "impact"
        fall_def = {
            "family": "MeteorFall",
            "n": 1,
            "delay": float(stats.get("delay", 0.8)),
            "spread": 0.0,
            "r": 0.45,
            "element": element,
            "native_attack": 1,
            "donor_rune": src.rune,
            "donor_grade": src.grade,
        }
        wrapper = _make_op(fall_def, f"{path}.{src.rune}{src.grade}.meteor", src, depth, carrier, verb, path)
        wrapper.abilities.append(g1_ab["id"])
        wrapper.slots["impact"] = [op for op in native_ops if op is not summon_op]
        wrapper.slot_meta["impact"] = {"carrier": "impact_hit", "ability": g1_ab["id"], "verb": _chain_verb(g1_ab, spec)}
    elif summon_op is not None:
        payload_slot = "attack"
        wrapper = summon_op
        wrapper.params["mini"] = 1
        wrapper.params["picked"] = 1
        wrapper.params["element"] = element
        wrapper.params["native_attack"] = 1
        wrapper.params["donor_rune"] = src.rune
        wrapper.params["donor_grade"] = src.grade
        atk_ops = []
        inc_ops = []
        for op in native_ops:
            if op is summon_op:
                continue
            if op.family == "ModifyIncomingDamage":
                inc_ops.append(op)
            else:
                atk_ops.append(op)
        if atk_ops:
            wrapper.slots["attack"] = atk_ops
            wrapper.slot_meta["attack"] = {"carrier": "entity_attack", "ability": g1_ab["id"], "verb": _chain_verb(g1_ab, spec)}
        if inc_ops:
            wrapper.slots["incoming"] = inc_ops
            wrapper.slot_meta["incoming"] = {"carrier": "defense"}
    else:
        payload_slot = "attack"
        inv_def = {
            "family": "InvokeNativeAttack",
            "kind": r["kind"],
            "element": element,
            "donor_rune": src.rune,
            "donor_grade": src.grade,
            "native_attack": 1,
        }
        wrapper = _make_op(inv_def, f"{path}.{src.rune}{src.grade}.native_attack", src, depth, carrier, verb, path)
        wrapper.abilities.append(g1_ab["id"])
        wrapper.slots["attack"] = native_ops
        wrapper.slot_meta["attack"] = {"carrier": g1_ab["carrier"], "ability": g1_ab["id"], "verb": _chain_verb(g1_ab, spec)}
    native_r = root_ctx(src.rune, src.grade, spec)
    scale_def = dict(wrapper.params)
    scale_def["family"] = wrapper.family
    info = pressure_mult([scale_def], host, native_r, depth, src.grade, host_grade, spec)
    info["node"] = path
    _scale_same_depth(wrapper, depth, info["m"], info["econ"], spec)
    _carry_pressure_same_depth(wrapper, depth, info)
    payload_list = wrapper.slots.setdefault(payload_slot, [])
    sub_h = root_ctx(src.rune, src.grade, spec)
    c_trig = contacts_per_trigger(wrapper.family, wrapper.params, spec)
    sub_h["rate"] = float(host.get("rate", 0.0)) * c_trig
    sub_h["targets"] = max(1.0, c_trig)
    sub_h["depth"] = depth
    merged_b_grafts = rune_modes.collect_replacement_grafts(n, g1_ab["id"]) if has_rr else {g1_ab["id"]: n.grafts.get(g1_ab["id"], [])}
    for a in open_abs:
        kids = list(merged_b_grafts.get(a["id"], []))
        if not kids:
            continue
        owner = None
        for key in a["ops"]:
            if key in built and (summon_op is None or built[key] is not summon_op):
                owner = built[key]
        if owner is None and summon_op is not None and summon_op.family != "MeteorCall" and a["id"] != g1_ab["id"] and a["slot"] != "event":
            for key in a["ops"]:
                if key in built and built[key] is summon_op:
                    owner = wrapper
                    break
        if a["slot"] == "event":
            owner = None
        sh = _slot_host(sub_h, a, owner, payload_list, depth, spec)
        sh["element"] = element
        if owner is None:
            sh["rate"] = float(sub_h["rate"])
        children = _compile_kids(src, a, kids, depth + 1, sh, path, rejected, notes, spec, host_grade)
        _attach(payload_list, owner, a["slot"], a, children, spec)
    return [wrapper]


def _compile_graft(n: Node, r: dict, stats: dict, a: dict, depth: int, host: dict, path: str, rejected, notes, spec, host_grade) -> list:
    if "graft" not in a:
        return []  # a native-only (test) ability has no donor form
    ad = rune_modes.resolve_adapter(spec, a, host)
    if not ad["ok"]:
        rejected.append(Rejection(path, f"{n.rune}{n.grade}", str(a.get("v4", {}).get("operator", a["id"])), str(ad["reason"])))
        return []
    g = a["graft"]
    element = host.get("element", r["element"])
    carrier = host.get("carrier", "event")
    verb = host.get("verb", "")
    out = []
    owner = None
    owner_slot = g.get("owner_slot", a["slot"])
    native = native_ctx(n.rune, n.grade, a, spec)
    hs = host.get("summon")
    sp = g.get("summon_patch", {})
    if sp and hs is not None and (not sp.get("family", "") or hs.family == sp["family"]):
        bound = _bind(sp, stats, element)
        for k, v in bound.get("params", {}).items():
            hs.params[k] = v
        if "incoming" in bound:
            inc = _make_op(bound["incoming"], f"{path}.{n.rune}{n.grade}.incoming", n, depth, carrier, verb, path)
            inc.abilities.append(a["id"])
            hs.slots.setdefault("incoming", []).append(inc)
            owner = inc  # the subtree reacts when the guarded unit is hit
            owner_slot = a["slot"]
        hs.patched_by.append({"node": path, "rune": n.rune, "grade": n.grade, "ability": a["id"], "depth": depth,
                              "patch": bound.get("params", {}), "incoming": bound.get("incoming", {}), "target": hs.family})
    elif ad["adapter"] == "threshold_counter" and "counter_fallback" in g:
        cf_def = _bind(g["counter_fallback"], stats, element)
        info_cf = pressure_mult([cf_def], host, native, depth, n.grade, host_grade, spec)
        info_cf["node"] = path
        op_cf = _make_op(cf_def, f"{path}.{n.rune}{n.grade}.counter", n, depth, carrier, verb, path)
        _own(op_cf, a["id"])
        op_cf.params["adapter"] = "threshold_counter"
        _scale_op(op_cf, info_cf["m"], info_cf["econ"], spec)
        _carry_pressure(op_cf, info_cf)
        out.append(op_cf)
        owner = op_cf
        owner_slot = a["slot"]
    elif ad["adapter"] == "cadence_ramp" and "cadence_fallback" in g:
        cr_def = _bind(g["cadence_fallback"], stats, element)
        op_cr = _make_op(cr_def, f"{path}.{n.rune}{n.grade}.cadence", n, depth, carrier, verb, path)
        _own(op_cr, a["id"])
        op_cr.params["adapter"] = "cadence_ramp"
        op_cr.params["pressure"] = {"m": 1.0, "econ": 1.0, "n": 0.0, "n0": 0.0, "r": 1.0, "node": path}
        out.append(op_cr)
        owner = op_cr
        owner_slot = a["slot"]
    elif g["mode"] == "transform":
        st = host.get("status")
        made = False
        if st is None:
            st = _imprint_op(path, n, depth, element, carrier, g.get("adapter", "imprint"), spec)
            st.abilities.append(a["id"])
            out.append(st)
            host["status"] = st
            made = True
        patch = _bind(g["patch"], stats, element)
        f = rune_modes.apply_transform_normalized(spec, st, patch, depth)
        st.transformed_by.append({"node": path, "rune": n.rune, "grade": n.grade, "ability": a["id"], "depth": depth,
                                  "patch": patch, "f": f, "target": st.params.get("status", ""), "imprint": made})
        owner = st
        owner_slot = a["slot"]
        if made:
            st.params["pressure"] = {"m": 1.0, "econ": 1.0, "n": 0.0, "n0": 0.0, "r": 1.0, "node": path}
    else:
        # User 2026-11-24: a grafted STATUS keeps its own element (burn stays fire); other payloads inherit the host's
        defs = [_bind(d, stats, r["element"] if d.get("family") == "ApplyStatus" else element) for d in g["ops"].values()]
        info = pressure_mult(defs, host, native, depth, n.grade, host_grade, spec)
        info["node"] = path
        for key, d in zip(g["ops"].keys(), defs):
            op = _make_op(d, f"{path}.{n.rune}{n.grade}.{key}", n, depth, carrier, verb, path)
            _own(op, a["id"])
            if op.family == "CreateGroundField":
                op.params["tick_slot"] = a["slot"]
            if ad["anchor_fallback"]:
                op.params["anchor_fallback"] = ad["anchor_fallback"]
            _scale_op(op, info["m"], info["econ"], spec)
            _carry_pressure(op, info)
            if op.family in HOST_ONLY:
                op.params["mini"] = 1
                op.params["picked"] = 1
            out.append(op)
        own = g.get("owner", "")
        if not own:
            owner = out[-1] if out else None
        else:
            parts = own.split(".")
            for op in out:
                if op.uid.endswith("." + parts[0]):
                    owner = op
            if owner is not None and len(parts) == 3:
                owner = owner.slots.get(parts[1], [])[int(parts[2])]
    kids = n.grafts.get(a["id"])
    if kids:
        nested_owner = owner
        if g.get("inline_grafts") or (owner is not None and owner.family == "ApplyStatus" and g["mode"] != "transform" and a["slot"] == "event"):
            nested_owner = None
        sh = _slot_host(host, a, nested_owner, out, depth, spec)
        sh["element"] = element
        if nested_owner is None:
            sh["rate"] = host.get("rate", 0.0)
        children = _compile_kids(n, a, kids, depth + 1, sh, path, rejected, notes, spec, host_grade)
        _attach(out, nested_owner, owner_slot, a, children, spec)
    return out


def _plan_event(ops, spec, carrier=""):
    phases = spec["event_phases"]
    consumers = {op.family + ":" + op.params.get("element", op.params.get("status", "")) for op in ops}
    for op in ops:
        status = op.params.get("status", "")
        key = op.family + (":" + status if status else "")
        phase = phases["families"].get(op.family, "after_effect")
        if op.family == "ApplyStatus":
            rule = phases["statuses"].get(status, phase)
            if isinstance(rule, dict):
                if consumers.intersection(rule["before"]):
                    phase = rule["phase"]
            else:
                phase = rule
        phase = phases["carriers"].get(carrier, {}).get(key, phase)
        op.params["event_phase"] = phase
        op.params["event_order"] = phases["order"][phase] * 100 + (phases["status_priority"].get(status, 50) if phase in ("pre_damage", "pre_tick_damage") else 50)
        for slot, kids in op.slots.items():
            _plan_event(kids, spec, op.slot_meta.get(slot, {}).get("carrier", ""))
        if "birth" in op.slots:
            op.params["birth_delivery"] = dict(spec["event_delivery"]["spawn"])
    ops.sort(key=lambda op: op.params["event_order"])


def check_graft(host_recipe: str, ability: str, donor_recipe: str, spec: dict = SPEC):
    """Craft-table check: is the donor accepted on that slot? Returns (ok, reasons)."""
    host = parse(host_recipe, spec)
    donor = parse(donor_recipe, spec)
    eff = rune_modes.effective_root(host)
    r = spec["runes"][eff.rune]
    a = r["ability_by_id"].get(ability)
    if a is None:
        return False, [f"unknown_ability: {ability}"]
    if a["grade"] > eff.grade:
        return False, [f"locked_on_receiver: '{a['tr']}' {r['tr']} {gde(a['grade'])} açılır"]
    probe = Node(host.rune, host.grade, {ability: [donor]}, root_replacement=host.root_replacement)
    c = compile_recipe(probe, spec)
    donor_found = any(
        o.depth == 1
        or any(int(entry.get("depth", 0)) == 1 for entry in (o.transformed_by + o.patched_by))
        for o in _walk(c.ops)
    )
    if not donor_found:
        return False, [f"uyumsuz: {x.reason}" for x in c.rejected] or ["uyumsuz"]
    return True, [x.reason for x in c.rejected]


def _walk(ops):
    for o in ops:
        yield o
        for v in o.slots.values():
            yield from _walk(v)


# ---------------------------------------------------------------- describe (output rune text)

def gde(g) -> str:
    """'G3'te' / 'G2'de' with Turkish vowel harmony + consonant assimilation."""
    return f"G{g}'{ {1: 'de', 2: 'de', 3: 'te', 4: 'te', 5: 'te'}[int(g)] }"


def _f(x) -> str:
    s = f"{x:.3f}".rstrip("0").rstrip(".")
    if s == "-0":
        s = "0"
    return s.replace(".", ",")


def _pct(x) -> str:
    return _f(x * 100)


def op_text(o: Op, spec: dict = SPEC) -> str:
    t = _op_text(o, spec)
    if o.params.get("every", 0) > 1:
        key = "op_every_target" if o.params.get("every_scope") == "target" else "op_every"
        t += _text(key, n=int(o.params["every"]))
    return t


_TEXT = json.loads((ROOT / "scripts" / "locale" / "tr.json").read_text(encoding="utf-8"))
_SPREAD_CARRIERS = {"dot_tick", "status_apply", "threshold", "forced_move", "movement", "mark"}
_SPREADERS = {"ChainTransfer", "Pierce", "AreaImpact", "SpawnFragments", "MultiImpact", "Fork", "Line", "Wave",
              "Ring", "Replay", "Volley", "Relay", "ExpandingRing", "TravelingWave", "ScatteredImpacts", "PathStream"}
_RETARGETS = {"SpawnFragments", "ChainTransfer", "Pierce", "Fork", "Line"}
_SLOT_TRIGGERS = {slot: "slot_trigger_" + slot for slot in ("infect", "echo", "harvest", "refresh", "extra_blobs")}


def _text(key: str, **values) -> str:
    return _TEXT["templates"][key].format(**values)


def _ability_name(rune_id: str, ability: dict) -> str:
    return _TEXT["runes"].get(rune_id, {}).get("abilities", {}).get(ability["id"], {}).get("name", ability["tr"])


def _rune_name(rune_id: str, spec: dict) -> str:
    return _TEXT["runes"].get(rune_id, {}).get("name", spec["runes"][rune_id]["tr"])


def _op_payload(o: Op, spec: dict, slot: str = "") -> str:
    ops = [x for x in o.slots.get(slot, []) if x.node == o.node]
    ops += [Op("", x["family"], x, o.rune, o.grade, o.depth, []) for x in o.params.get("native", [])]
    return " ".join(op_text(x, spec) for x in ops)


def _op_text(o: Op, spec: dict = SPEC) -> str:
    p, el = o.params, spec["element_tr"]
    f = o.family
    if o.family == "HeadReader":
        return _text("op_head_reader", pct=_pct(o.params["head_rate"]))
    if o.family == "Decompression":
        p = o.params
        text = _text("op_decompression", bonus=_pct(p["head_bonus"]),
                     share=_pct(p["splash_frac"]), radius=_f(p["r"]))
        return text + (_text("op_pressure_wave_spread") if p["spread_head"] > 0 else "")

    if p.get("mini"):
        return _text("op_mini", kind=_TEXT["mini_kind"][f], effects=_op_payload(o, spec, "attack"),
                     life=_text("op_mini_life", life=_f(p["life"])) if "life" in p else "")
    if f == "InvokeNativeAttack":
        src = f"{_rune_name(o.rune, spec)} G{o.grade}"
        ops = " ".join(op_text(x, spec) for x in _visible_ops(o.slots.get("attack", [])) if x.node == o.node)
        return _text("op_invoke_native", src=src, effects=ops)
    if f == "MeteorFall":
        key = "op_meteor_fall_one" if p["n"] == 1 else "op_meteor_fall"
        return _text(key, count=p["n"], delay=_f(p["delay"]), effects=_op_payload(o, spec, "impact"))
    if f == "Fork":
        zero = p["frac"] == 0 and p.get("carry_status")
        key = "op_fork_status" if zero else "op_fork"
        key += "_one" if p["k"] == 1 else ""
        return (_text(key, count=p["k"], pct=_pct(p["frac"] * p.get("scale", 1)), every="") +
                " " + _op_payload(o, spec)).strip()
    if f == "ThresholdCounter":
        return _text("op_threshold_counter", n=p["threshold"], damage=_f(p["burst"]), element=el.get(p.get("element"), "mana"))
    if f in {"ExpandingRing", "TravelingWave", "ScatteredImpacts"}:
        key = {"ExpandingRing": "op_expanding_ring", "TravelingWave": "op_traveling_wave",
               "ScatteredImpacts": "op_scattered_impacts"}[f]
        return _text(key, pct=_pct(p.get("frac", 1) * p.get("scale", 1)), radius=_f(p.get("r", 0)),
                     length=_f(p.get("length", 0)), count=p.get("n", 1), spread=_f(p.get("spread", 0)))
    if f not in ("Damage", "ApplyStatus", "ForceMove", "PathGather", "PathStream", "ChainTransfer", "Pierce", "AreaImpact", "SpawnFragments",
                 "MultiImpact", "CreateGroundField", "ModifyIncomingDamage", "ManaSiphon", "SummonVolcano",
                 "SummonGolem", "SummonHive", "MeteorCall"):
        return spec.get("family_tr", {}).get(f, f)
    if f == "Damage":
        return _text("op_damage", amount=_f(p["amount"]), element=el[p["element"]])
    if f == "ApplyStatus":
        s = p["status"]
        if s == "burn":
            t = f"yanma {_f(p['dps'])}/sn × {_f(p['dur'])} sn"
            if p.get("trail_dps"):
                t += f", arkasında ateş izi {_f(p['trail_dps'])}/sn ({_f(p['trail_dur'])} sn)"
            return t
        if s == "slow":
            return f"%{_pct(p['pct'])} yavaşlatma ({_f(p['dur'])} sn)"
        if s == "cold":
            t = f"{_f(p['threshold'])} soğukta {_f(p['freeze'])} sn donma"
            if p.get("shards"):
                t += f", donmuş ölümde {_f(p['shards'])} parça × {_f(p['shard_dmg'])}"
            if p.get("nova_r"):
                t += f", donunca {_f(p['nova_r'])} karo çevre de donar"
            return t
        if s == "charge":
            return f"{_f(p['max'])} yükte boşalma +{_f(p['burst'])} elektrik, {_f(p['stun'])} sn şok"
        if s == "poison":
            text = _text("op_poison", dur=_f(p["dur"]), dps=_f(p["dps"]))
            stacks = p.get("max_stacks", 1) + p.get("extra_max_stacks", 0)
            if stacks > 1:
                text += _text("op_stacks", stacks=stacks)
            if p.get("accel", 1) < 1:
                text += _text("op_increased_tick_rate")
            if p.get("armor_bypass"):
                text += _text("op_poison_bypass", pct=_pct(p["armor_bypass"]))
            if p.get("persist"):
                text += _text("op_poison_persist", pct=_pct(p["persist"]))
            if p.get("heal_supp"):
                text += _text("op_heal_supp", pct=_pct(p["heal_supp"]))
            if p.get("acid_shred"):
                text += _text("op_acid", pct=_pct(p["acid_shred"]))
            if p.get("contagion_n"):
                text += _text("op_contagion", count=p["contagion_n"])
            return text
        if s == "wet":
            return f"ıslaklık {_f(p['dur'])} sn"
        if s == "shred":
            return f"zırh −%{_pct(p['pct'])} ({_f(p['dur'])} sn)"
        if s == "blind":
            return _text("op_blind", dur=_f(p["dur"]), resist_pct=_pct(p.get("control_resist_down", 0)),
                         slow_pct=_pct(p.get("slow_pct", 0)))
        if s == "lit":
            return f"aydınlatma: +%{_pct(p['pct'])} alınan hasar ({_f(p['dur'])} sn)"
        if s == "mana_mark":
            t = f"mana işareti {_f(p['dur'])} sn: {_f(p['r'])} karo çevresindeki hasarın %{_pct(p['mark_pct'])}'i mana"
            if p.get("crystal"):
                t += f", ölünce +{_f(p['crystal'])} mana taşı"
            return t
        if s == "stun":
            return f"{_f(p['dur'])} sn sersemletme"
        if s == "bleed":
            t = f"kanama {_f(p['per_tile'])}/karo ({_f(p['dur'])} sn)"
            if p.get("max_int", 1) > 1:
                t += f", yoğunluk {_f(p['max_int'])} kata kadar"
            if p.get("rupture"):
                t += f", tavanda yırtılma {_f(p['rupture'])}"
            return t
        return s
    if f == "PathGather":
        return f"yolda {_f(p.get('route_radius', 0))} karo içinden {_f(p.get('dist', 0))} karo yakınsama"
    if f == "PathStream":
        return f"yolda geriye {_f(p.get('length', 0))} karo tek geçiş (×{_f(p.get('frac', 1))})"
    if f == "ForceMove":
        return f"{_f(p['dist'])} karo geri itiş"
    if f == "ManaSiphon":
        return f"bu olaydaki hasarın %{_pct(p['siphon'])}'i mana"
    if f == "ChainTransfer":
        return _text("op_chain_one" if p["hops"] == 1 else "op_chain", hops=p["hops"],
                     power=_f(p["power"] * p.get("scale", 1)))
    if f == "Pierce":
        return _text("op_pierce", count=p["n"], power=_f(p["power"] * p.get("scale", 1)))
    if f == "AreaImpact":
        if p["frac"] == 0 and p.get("fallback_status") and not p.get("native"):
            return _text("op_area_status", radius=_f(p["r"]), status=_TEXT["statuses"][p["fallback_status"]])
        if p["frac"] == 0 and p.get("native"):
            return _text("op_area_payload", radius=_f(p["r"]), effect=_op_payload(o, spec))
        return _text("op_area", radius=_f(p["r"]), pct=_pct(p["frac"] * p.get("scale", 1)))
    if f in {"SpawnFragments", "MultiImpact"}:
        return _text("op_fragments" if f == "SpawnFragments" else "op_meteors",
                     count=p["n"], pct=_pct(p["frac"] * p.get("scale", 1)))
    if f == "CreateGroundField":
        if p.get("route_flow"):
            flow = p["route_flow"]
            action = "geriye akış" if flow.get("mode") == "rewind" else "merkeze çekiş"
            text = f"yolda {_f(p.get('route_radius', p.get('r', 0)))} karo {action}, tikte {_f(flow.get('dist', 0))} karo, {_f(p['dur'])} sn / {_f(p.get('tick_interval', 0.5))} sn"
            if p.get("carry_host"):
                text += f", konak yükü ×{_f(p.get('frac', 1))}"
            return text
        nat = ", ".join(_op_text(Op("", x["family"], x, o.rune, o.grade, o.depth, []), spec) for x in p.get("native", []))
        kind = {"lava_pool": "lav birikintisi", "fire_field": spec["runes"]["fire"]["ability_by_id"]["fire_trail"]["tr"]}.get(p["kind"], p["kind"])
        return f"{kind} {_f(p['dur'])} sn ({nat}/sn)"
    if f == "ModifyIncomingDamage":
        return f"golem %{_pct(p['pct'])} az hasar alır"
    return f


def _visible_ops(ops, parent=None):
    for op in ops:
        if op.node != parent:
            yield op
        for slot, children in op.slots.items():
            if slot != "incoming":
                yield from _visible_ops(children, op.node if slot in ("attack", "impact", "then") else None)


def _display_node(n: Node, spec: dict, root=False) -> Node:
    if not n.root_replacement or (not root and not rune_modes.is_g1_pick(spec, n.rune, n.pick)):
        return n
    return replace(rune_modes.effective_root(n), pick="",
                   grafts=rune_modes.collect_replacement_grafts(n, "" if root else n.pick))


def describe(recipe, spec: dict = SPEC) -> str:
    """Describe the compiled rune in the reference's Turkish output."""
    c = recipe if isinstance(recipe, Compiled) else compile_recipe(recipe, spec)
    n = _display_node(c.root, spec, root=True)
    by_path: dict = {}
    seen = set()
    for o in _visible_ops(c.ops):
        if o.uid not in seen:
            by_path.setdefault(o.node, []).append(o)
            seen.add(o.uid)
    for o in _walk(c.ops):
        for entry in o.transformed_by + o.patched_by:
            params = {"patch": entry["patch"], "target": entry["target"], "host": o.params}
            by_path.setdefault(entry["node"], []).append(Op(o.uid, "Transform", params, entry["rune"],
                entry["grade"], entry["depth"], [entry["ability"]], node=entry["node"]))
    rejected: dict = {}
    for rejection in c.rejected:
        rejected.setdefault(rejection.path, []).append(rejection)
    notes = {x["path"]: x["text"] for x in c.notes}
    title = f"{_rune_name(n.rune, spec)} G{n.grade}"
    if c.root is not n:
        title = _text("op_root_replacement", dst=f"{_rune_name(c.root.rune, spec)} G{c.root.grade}", src=title)
    lines = [title]
    rune = spec["runes"][n.rune]
    values = _tmpl(rune, n.grade, spec)
    for a in rune["abilities"]:
        name = _ability_name(n.rune, a)
        if n.pick and n.pick != a["id"]:
            lines.append(_text("grade_unlock", grade=a["grade"], ability=name))
            continue
        if a["grade"] > n.grade:
            lines.append(_text("ability_locked", ability=name, grade=a["grade"], unlock=gde(a["grade"])))
            continue
        entry = _TEXT["runes"].get(n.rune, {}).get("abilities", {}).get(a["id"], {})
        desc = entry.get("desc", a["desc_tr"]).format_map(values)
        if n.blessed or c.root is not n:
            desc = " ".join(op_text(o, spec) for o in by_path.get("r", []) if a["id"] in o.abilities)
        lines.append(_text("ability_line", grade=a["grade"], ability=name, desc=desc))
        lines += _kid_lines(n, a, "r", 0, by_path, rejected, notes, spec)
    return "\n".join(lines)


def _tmpl(r: dict, g: int, spec: dict = SPEC) -> dict:
    stats = grade_stats(r, g)
    t = {"freeze_immunity": _f(spec.get("statuses", {}).get("cold", {}).get("reapply_immunity_s", 0.0))}
    for k, v in stats.items():
        if k in ('trail_dps', 'pool_dps'):
            v *= spec['coefficients'].get('area_secondary_damage', 1.0)
        t[k] = _f(v) if isinstance(v, (int, float)) else v
        if isinstance(v, (int, float)):
            t[k + "_pct"] = _pct(v)
    for key, op in r['ops'].items():
        for parameter, value in op.items():
            # grade references ("$bite_s") resolve from this grade's stats (Godot twin: rune_lib.gd, 4 Dec)
            if isinstance(value, str) and value.startswith("$") and type(stats.get(value[1:])) in (int, float):
                value = stats[value[1:]]
            if type(value) in (int, float):
                field = f"op_{key}_{parameter}"
                t[field] = _f(value)
                t[field + "_pct"] = _pct(value)
        if op['family'] == 'AreaImpact' and isinstance(op['frac'], (int, float)):
            t[key + '_frac_pct'] = _pct(op['frac'] * spec['coefficients'].get('area_secondary_damage', 1.0))
    return _Default(t)


def _story_trigger(rune: dict, a: dict, host_ops: list) -> str:
    for op in reversed(host_ops):
        if a["id"] not in op.abilities:
            continue
        if a["carrier"] == "retarget" and op.family in _RETARGETS and "trigger_key" not in a:
            return _text("story_target_" + op.family)
        if a["carrier"] == "threshold" and op.family == "ApplyStatus":
            p = op.params
            key, count = {
                "cold": ("story_cold", p.get("threshold")),
                "charge": ("story_charge_stacks", p.get("max")),
                "poison": ("story_poison", p.get("stack_threshold", p.get("max_stacks"))),
                "bleed": ("story_bleed", p.get("max_int")),
            }.get(p["status"], ("", None))
            if count is not None:
                if p["status"] == "charge" and op.depth == 0 and any(
                        x.family == "Damage" and x.params["element"] == p["element"] for x in host_ops):
                    key = "story_charge"
                return _text(key, n=_f(count))
    family = rune["ops"][a["ops"][-1]]["family"] if a["ops"] else ""
    key = "story_target_" + family if a["carrier"] == "retarget" and family in _RETARGETS else _SLOT_TRIGGERS.get(a["slot"], "slot_trigger_" + a["carrier"])
    return _text(a.get("trigger_key", key), ability=a["tr"])


def _delivery_note(a: dict, ops: list) -> str:
    if a["carrier"] != "retarget":
        return ""
    for op in reversed(ops):
        if a["id"] not in op.abilities:
            continue
        p = op.params
        scale = p.get("scale", 1)
        if op.family in {"ChainTransfer", "Pierce"} and p["power"] < 1 and scale <= 1:
            return _text("graft_chain_power" if op.family == "ChainTransfer" else "graft_pierce_power", pct=_pct(p["power"]))
        if op.family in {"Fork", "SpawnFragments", "Line", "PathStream"}:
            fraction = p.get("frac", 1) * scale
            return _text("graft_delivery_power", pct=_pct(fraction)) if 0 < fraction < 1 else ""
    return ""


def _status_word(status: str) -> str:
    return _TEXT["statuses"].get(status, status)


def _pressure_note(o: Op, spec: dict) -> str:
    p = o.params
    pr = p.get("pressure", {})
    if pr.get("n0", 0) <= 0:
        return ""
    economy = any(key in p for key in spec["coefficients"].get("economy_params", []))
    if economy:
        key, factor = "graft_income_pressure", pr["econ"]
    elif (any(key in p for key in spec["coefficients"]["damage_params"]) or
          any(key in p for key in ("scale", "native_attack", "mini", "native", "route_flow"))):
        factor = pr["m"]
        key = "graft_weaker" if factor < 1 else "graft_stronger"
    else:
        return ""
    return _text(key, r=_f(pr["r"]), factor=f"{factor:.2f}".replace(".", ",")) if abs(factor - 1) >= 0.05 else ""


def _graft_details(o: Op, host_effect: str, carrier: str, siblings: list, element: str, spec: dict) -> list:
    p = o.params
    spread = (host_effect and carrier in _SPREAD_CARRIERS and o.family in _SPREADERS
              and not any(x.family in {"Damage", "ApplyStatus", "ForceMove"} for x in siblings))
    word = _text("effect_push") if host_effect == "push" else _status_word(host_effect)
    dot = host_effect in {"burn", "poison", "bleed"}
    inheritance = ""
    if spread and o.family == "ChainTransfer":
        text = _text("op_chain_status" if dot else "op_chain_spread", hops=p["hops"], status=word)
    elif spread and o.family == "SpawnFragments":
        text = _text("op_fragment_spread", count=p["n"], status=word)
    elif spread and o.family in {"Ring", "ExpandingRing"}:
        text = _text("op_ring_spread", radius=_f(p["r"]), status=word)
    elif spread and o.family in {"Line", "Wave", "TravelingWave", "PathStream"}:
        text = _text("op_line_spread", length=_f(p["length"]), status=word)
    elif spread and not p.get("fallback_status"):
        text = _text("op_spread_status_dot" if dot else "op_spread_status", status=word)
    elif o.family == "Link" and host_effect and carrier in _SPREAD_CARRIERS:
        text = _text("op_link_effect", status=word)
    elif o.family == "Transform":
        patch, target = p["patch"], p["target"]
        if "cadence_ramp" in patch:
            text = _text("op_tf_cadence", pct=_pct(patch["cadence_ramp"]), step=_f(patch.get("cadence_step_s", 2)),
                         cap=_pct(patch.get("cadence_cap", 0.6)))
        elif "extra_max_stacks" in patch:
            maximum = p["host"].get("max_stacks", 1) + p["host"].get("extra_max_stacks", 0)
            text = _text("op_tf_stacks", stacks=maximum, interval=_f(p["host"].get("accel", 1) ** (maximum - 1)))
        else:
            text = _text("graft_transform_status", status=_status_word(target))
    else:
        text = op_text(o, spec)
    own_element = spec["runes"][o.rune]["element"]
    if p.get("native_attack"):
        inheritance = _text("graft_native_element", element=spec["element_tr"][own_element])
    elif o.family == "ApplyStatus" and not p.get("adapter"):
        inheritance = ""  # a grafted status stays itself; the op text already names it
    elif not spread and not p.get("statuses_only") and element != own_element and (
            o.family in {"Damage", "ThresholdCounter"} or (o.family in _SPREADERS and o.family != "Relay")
            or (o.family == "CreateGroundField" and any(x["family"] == "Damage" for x in p.get("native", [])))):
        inheritance = _text("graft_host_element", element=spec["element_tr"][element])
    mini = _text("graft_summon") if p.get("mini") else ""
    return [part for part in (text, inheritance, mini) if part]


def _first_sentences(text: str, keep: int) -> str:
    sentences = [x for x in text.split(". ") if x]
    return text if len(sentences) <= keep else ". ".join(sentences[:keep]) + ". …"


def _kid_lines(n: Node, a: dict, path: str, depth: int, by_path, rejected, notes, spec, upstream_weakened=False, element=None) -> list:
    kids = n.grafts.get(a["id"], [])
    if not kids:
        return []
    rune = spec["runes"][n.rune]
    host_ops = by_path.get(path, [])
    trigger = _story_trigger(rune, a, host_ops)
    delivery = _delivery_note(a, host_ops)
    weakened = bool(delivery) or upstream_weakened
    host_effect = ""
    for key in a["ops"]:
        op = rune["ops"][key]
        if op["family"] in {"ApplyStatus", "ForceMove"}:
            host_effect = op.get("status", "push")
            break
    out = []
    indent = "    " * (depth + 1)
    for i, k in enumerate(sorted_kids(kids, spec)):
        kp = f"{path}.{a['id']}{i}"
        shown = _display_node(k, spec)
        kr = spec["runes"][k.rune]
        own = [op for op in by_path.get(kp, []) if op.depth == depth + 1]
        effective_element = element or rune["element"]
        parts = [_graft_details(op, host_effect, a["carrier"], own, effective_element, spec) for op in own]
        effects = " ".join(part[0] for part in parts if part)
        extras = [text for part in parts for text in part[1:]]
        # Godot mirror: the overview keeps the first three effect sentences (user 30 Nov: no wall of text).
        details = list(dict.fromkeys(([_first_sentences(effects, 3)] if effects else []) + extras
                                     + [note for o in own if (note := _pressure_note(o, spec))]))
        source = f"{_rune_name(k.rune, spec)} G{k.grade}"
        if k.pick:
            ability = kr["ability_by_id"][k.pick]
            source += f" · {_ability_name(k.rune, ability)}" + _text("graft_pick_grade", grade=ability["grade"])
        level = _text("graft_level", level=depth + 2)
        if a["carrier"] == "heal":
            out.append(_text("graft_dormant", indent=indent, level=level, source=source, ability=_ability_name(n.rune, a)))
            continue
        out.append(_text("graft_line", indent=indent, level=level, trigger=trigger, source=source,
                         body=" ".join(details) or _text("no_contribution")))
        for x in rejected.get(kp, []):
            out.append(_text("rejected_line", indent=indent, family=spec["family_tr"].get(x.family, x.family), reason=x.reason))
        if kp in notes:
            out.append(indent + "    " + notes[kp])
        for ka in spec["runes"][shown.rune]["abilities"]:
            if ka["grade"] <= shown.grade and (not shown.pick or ka["id"] == shown.pick):
                nested_element = spec["runes"][shown.rune]["element"] if any(
                    o.params.get("native_attack") for o in own) else effective_element
                out += _kid_lines(shown, ka, kp, depth + 1, by_path, rejected, notes, spec, weakened, nested_element)
    return out


class _Default(dict):
    def __missing__(self, k):
        return "?"


# ---------------------------------------------------------------- cost

def rune_value(rid: str, g: int, spec: dict = SPEC) -> float:
    e = spec["economy"]
    v = e["rune_buy_g1_mana"][spec["runes"][rid]["buy"]]
    for k in range(2, g + 1):
        v = 2 * v + e["combine"]["fee_mana_per_target_grade_minus_1"] * (k - 1)
    return v


def graft_fee(n_after: int, spec: dict = SPEC) -> float:
    fee = spec["economy"].get("graft_fee", {})
    return fee.get("base_mana", 20) * fee.get("growth", 1.3) ** (n_after - 2)


def cost(recipe, spec: dict = SPEC) -> dict:
    root = parse(recipe, spec) if isinstance(recipe, str) else recipe

    def build(n: Node):
        runes = rune_value(n.rune, n.grade, spec)
        fees, size, steps = 0.0, 1, 0
        if n.root_replacement is not None:
            kr, kf, ks, kst = build(n.root_replacement)
            runes += kr
            fees += kf
            size += ks
            steps += kst + 1
            fees += graft_fee(size, spec)
        r = spec["runes"][n.rune]
        for a in r["abilities"]:
            for k in sorted_kids(n.grafts.get(a["id"], []), spec):
                kr, kf, ks, kst = build(k)
                runes += kr
                fees += kf
                size += ks
                steps += kst + 1
                fees += graft_fee(size, spec)
        return runes, fees, size, steps

    runes, fees, size, steps = build(root)
    return {"runes_mana": round(runes), "graft_fees_mana": round(fees), "total_mana": round(runes + fees),
            "mana_stone": 0, "nodes": size, "graft_steps": steps,
            "note": "Rünler mana ile alınır ve birleştirilir; kuleler mana taşıyla kurulur."}


if __name__ == "__main__":
    import sys
    rec = sys.argv[1] if len(sys.argv) > 1 else "fire3{burn:[electric3{chain:[ice1]}]}"
    c = compile_recipe(rec)
    print(c.canonical)
    print(describe(c))
    print(cost(rec))
