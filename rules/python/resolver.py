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
from dataclasses import dataclass, field
from pathlib import Path
from data_override import load_data

ROOT = Path(__file__).resolve().parents[2]
SPEC_PATH = ROOT / "data" / "rune_mechanics_v1.json"


def load_spec(path: Path = SPEC_PATH) -> dict:
    spec = load_data(path)
    for rid, r in spec["runes"].items():
        r["id"] = rid
        r["ability_by_id"] = {a["id"]: a for a in r["abilities"]}
    return spec


SPEC = load_spec()
BLESSING = load_data(ROOT / "data" / "structures_v1.json")["blessing"]
HOST_ONLY = {"SummonVolcano", "SummonGolem", "SummonHive", "MeteorCall"}   # summons: host runtime at depth 0, mini summons when grafted
PAYLOAD = {"Damage", "ApplyStatus", "ForceMove", "CreateGroundField", "ModifyIncomingDamage", "ManaSiphon"}
PROPAGATORS = {"ChainTransfer", "Pierce", "AreaImpact", "SpawnFragments", "MultiImpact"}


class RecipeError(ValueError):
    def __init__(self, code: str, msg: str):
        super().__init__(f"{code}: {msg}")
        self.code = code


# ---------------------------------------------------------------- parse

@dataclass
class Node:
    rune: str
    grade: int
    grafts: dict = field(default_factory=dict)  # ability_id -> [Node]

    pick: str = ""  # trailing fields preserve every legacy positional Node API
    blessed: bool = False

    def to_json(self) -> dict:
        out = {"rune": self.rune, "grade": self.grade, "grafts": {a: [k.to_json() for k in kids] for a, kids in self.grafts.items()}}
        if self.pick:
            out["pick"] = self.pick
        if self.blessed:
            out["blessed"] = True
        return out

    @classmethod
    def from_json(cls, data):
        return cls(data["rune"], int(data["grade"]), {a: [cls.from_json(k) for k in kids] for a, kids in data.get("grafts", {}).items()}, data.get("pick", ""), data.get("blessed", False))

    def size(self) -> int:
        return 1 + sum(c.size() for cs in self.grafts.values() for c in cs)

    def depth(self) -> int:
        return 1 + max((c.depth() for cs in self.grafts.values() for c in cs), default=0)


_TOKEN = re.compile(r"\s*([a-z_]+\d|[a-z_]+|[{}\[\]:,!])")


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
        if peek() == ":":
            take(":")
            n.pick = take()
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
    r = spec["runes"][n.rune]
    if not isinstance(n.blessed, bool):
        raise RecipeError("syntax", "invalid blessing marker")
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
    s = f"{n.rune}{n.grade}" + (f":{n.pick}" if n.pick else "") + ("!" if n.blessed else "")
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
    """'v2' (current) or 'v1' (old graft model, kept selectable for measurements)."""
    return spec["coefficients"].get("model", "v1")


def _scale(params: dict, depth: int, spec: dict) -> dict:
    c = spec["coefficients"]
    dd = c["v1"]["depth_damage"] if model(spec) == "v1" and "v1" in c else c["depth_damage"]
    kd, kc = dd ** depth, c["depth_control"] ** depth
    out = {}
    for k, v in params.items():
        if isinstance(v, (int, float)) and not isinstance(v, bool):
            if k in c.get("economy_params", []) and model(spec) != "v1":
                v = v * c["depth_economy"] ** depth
            elif k in c["damage_params"]:
                v = v * kd
            elif k in c["control_params"]:
                v = v * kc
        elif k == "native" and isinstance(v, list):
            v = [dict(o, **_scale({kk: vv for kk, vv in o.items()}, depth, spec)) for o in v]
        out[k] = v
    return out


def _mul(params: dict, k: float, spec: dict) -> dict:
    """Damage- and control-class numbers x k (off-carrier power), natives included; everything else unchanged."""
    c = spec["coefficients"]
    out = {}
    for n, v in params.items():
        if isinstance(v, (int, float)) and not isinstance(v, bool) and (n in c["damage_params"] or n in c["control_params"]):
            v = v * k
        elif n == "native" and isinstance(v, list):
            v = [dict(o, **_mul({kk: vv for kk, vv in o.items()}, k, spec)) for o in v]
        out[n] = v
    return out


def _make_mini(op, built: dict, spec: dict) -> None:
    """Decision 16: a grafted summon becomes a mini summon. Its attacks deal the donor node's Damage of the same
    ability x power; shorter life, one blob / beetle, no slam; cooldown icd per tower and graft node."""
    ms = spec["graft_everywhere"]["mini_summon"]
    p = op.params
    p["mini"] = 1
    p["native"] = [{"family": "Damage", "element": d.params["element"], "amount": d.params["amount"] * ms["power"]}
                   for d in built.values() if d.family == "Damage" and set(d.abilities) & set(op.abilities)]
    p.update(ms["set"].get(op.family, {}))
    if op.family == "MeteorCall":
        p["icd"] = p["period"] * ms["meteor_icd_periods"]
    else:
        p["life"] = p["life"] * ms["life"]
        p["icd"] = p["life"] + ms["icd_after_s"]


def _round(x):
    if isinstance(x, float):
        return round(x, 3)
    if isinstance(x, dict):
        return {k: _round(v) for k, v in x.items()}
    if isinstance(x, list):
        return [_round(v) for v in x]
    return x


def compile_recipe(recipe, spec: dict = SPEC, artifacts=None) -> Compiled:
    root = parse(recipe, spec) if isinstance(recipe, str) else recipe
    validate(root, spec)
    rejected, notes = [], []
    ops = _compile_node(root, 0, 1.0, None, "", "r", rejected, notes, spec)
    if model(spec) == "v2":
        _widen(ops, spec)
    _host_grade_scale(ops, root.grade, spec)
    _area_balance(ops, spec)
    _apply_blessings(ops, root, spec)
    _plan_event(ops, spec)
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
        if node.blessed:
            paths.append(path)
        for ability, kids in node.grafts.items():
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
    for op in _walk(ops):
        source = op.uid.rsplit(".", 2)[0]
        if any(source == path or source.startswith(path + ".") for path in paths):
            scale(op.params, op.depth == 0 and root.blessed)


def _host_grade_scale(ops: list, host_grade: int, spec: dict) -> None:
    """BA18 B: a grafted op's damage-class numbers x (1 + k * max(0, host grade - donor grade)); host = tower
    rune. k = coefficients.host_grade_scale, 0 / absent = off. Host ops (depth 0) are never scaled."""
    k = spec["coefficients"].get("host_grade_scale", 0.0)
    if not k:
        return
    dmg = spec["coefficients"]["damage_params"]

    def mul(params, m):
        for n, v in params.items():
            if isinstance(v, (int, float)) and not isinstance(v, bool) and n in dmg:
                params[n] = v * m
            elif n == "native" and isinstance(v, list):
                for o in v:
                    mul(o, m)
    for op in ops:
        if op.depth > 0:
            m = 1.0 + k * max(0, host_grade - op.grade)
            if m != 1.0:
                mul(op.params, m)
        for children in op.slots.values():
            _host_grade_scale(children, host_grade, spec)


def _area_balance(ops: list, spec: dict) -> None:
    """AO6: one spec coefficient for area carry and ground damage, once after depth/width.

    Activation, radii, single-target hits/DoT and economy rates keep their authored values.
    Like any AreaImpact fraction, area carry also scales its carried ForceMove distance.
    """
    factor = spec["coefficients"].get("area_secondary_damage", 1.0)
    for op in ops:
        p = op.params
        if op.family == "AreaImpact":
            p["frac"] *= factor
        elif op.family == "CreateGroundField":
            for native in p.get("native", []):
                if native["family"] == "Damage":
                    native["amount"] *= factor
        elif op.family == "ApplyStatus" and "trail_dps" in p:
            p["trail_dps"] *= factor
        for children in op.slots.values():
            _area_balance(children, spec)


def _compile_node(n: Node, depth: int, coef: float, carrier, verb: str, path: str,
                  rejected, notes, spec) -> list:
    r = spec["runes"][n.rune]
    stats = grade_stats(r, n.grade)
    mode = spec.get("graft_pick_mode", "picked")
    expanded = bool(n.pick) and depth > 0 and mode == "all_open"
    open_abs = [a for a in r["abilities"] if a["grade"] <= n.grade and (not n.pick or expanded or a["id"] == n.pick)]
    if depth > 0 and not n.pick:
        locked = [a for a in r["abilities"] if a["grade"] > n.grade]
        if locked:
            nxt = locked[0]
            notes.append({"path": path, "text": f"✗ {r['tr']} G{n.grade}: '{nxt['tr']}' yok ({r['tr']} {gde(nxt['grade'])} açılır)"})
    # one Op per op key, in ability order
    built: dict[str, Op] = {}
    order = []
    for a in open_abs:
        definitions = a["graft_export"] if n.pick and (not expanded or a["id"] == n.pick) else {key: r["ops"][key] for key in a["ops"]}
        definitions = dict(definitions)
        if n.pick and depth > 0 and mode == "picked_plus_hit":
            for base in r["abilities"]:
                if base["grade"] == 1:
                    for key in base["ops"]:
                        if r["ops"][key]["family"] == "Damage":
                            definitions.setdefault(key, r["ops"][key])
        for key, d in definitions.items():
            if key not in built:
                params = _resolve({k: v for k, v in d.items() if k != "family"}, stats)
                if n.pick and d["family"] == "CreateGroundField":
                    params["tick_slot"] = a["slot"]
                params = _scale(params, depth, spec)
                if depth > 0 and d["family"] == "Damage":
                    params["amount"] = params["amount"] * coef
                op = Op(uid=f"{path}.{n.rune}{n.grade}.{key}", family=d["family"], params=params,
                        rune=n.rune, grade=n.grade, depth=depth, abilities=[], carrier=carrier or "",
                        verb=verb)
                built[key] = op
                order.append(op)
            built[key].abilities.append(a["id"])
    # grafted contributions are never rejected (decision 16): summons become mini summons, families the carrier
    # does not allow run off-carrier (reduced power, rate-limited)
    out = []
    for op in order:
        if depth > 0:
            if op.family in HOST_ONLY:
                _make_mini(op, built, spec)
                if n.pick:
                    op.params["picked"] = 1
                    owner = r["ability_by_id"][n.pick] if n.pick in op.abilities else next(a for a in open_abs if a["id"] in op.abilities)
                    op.params.update(_resolve(owner.get("graft_mini_set", {}), stats))
            elif op.family not in spec["carriers"][carrier]["allows"]:
                oc = spec["graft_everywhere"]["off_carrier"]
                op.params = _mul(op.params, oc["power"], spec)
                op.params["off_carrier"] = max(oc.get("family_icd_s", {}).get(op.family, oc["icd_s"]), spec["carriers"][carrier].get("off_carrier_min_icd_s", 0.0))
        out.append(op)
    kept = {id(o) for o in out}
    # attach this node's own grafts
    for a in open_abs:
        kids = n.grafts.get(a["id"])
        if not kids:
            continue
        car = a["carrier"]
        ccoef = spec["carriers"][car]["coef"]
        cverb = a.get("chain_verb") or spec["carriers"][car]["chain_verb"]
        children = []
        for i, k in enumerate(sorted_kids(kids, spec)):
            children += _compile_node(k, depth + 1, ccoef if a["slot"] != "event" or depth == 0 else coef,
                                      car, cverb, f"{path}.{a['id']}{i}", rejected, notes, spec)
        if model(spec) == "v1":
            _diminish(children, depth + 1, spec)
        if a["slot"] == "event":
            out += children
        else:
            # attach to the (first kept) op of this ability
            keys = [key for key in a["ops"] if key in built]
            if not keys and n.pick:
                keys = a["graft_export"]
            host_ops = [built[k] for k in keys if id(built[k]) in kept]
            if not host_ops:
                continue
            tgt = host_ops[-1]
            tgt.slots.setdefault(a["slot"], []).extend(children)
            tgt.slot_meta[a["slot"]] = {"carrier": car, "ability": a["id"], "verb": cverb}
            for key in ("exit_reasons", "allow_dead"):
                if key in a:
                    tgt.slot_meta[a["slot"]][key] = a[key]
    if depth == 0 and not out:
        raise RecipeError("empty", canonical(n, spec))
    if depth > 0 and not out and n.grafts:
        pass
    for op in order:
        if op.params.get("mini"):
            op.slots["attack"] = _mini_attack(out, spec)
            if op.family == "SummonGolem":
                from copy import deepcopy
                op.slots["incoming"] = deepcopy([o for o in out if o.family == "ModifyIncomingDamage"])
            op.slot_meta["attack"] = {"carrier": "entity_attack"}
    return out


def _mini_attack(ops, spec):
    from copy import deepcopy
    ms = spec["graft_everywhere"]["mini_summon"]
    out = []
    for op in ops:
        if op.family not in ms["attack_families"]:
            continue
        copy = deepcopy(op)
        copy.params = _mul(copy.params, ms["power"], spec)
        copy.slots = {slot: _mini_attack(kids, spec) for slot, kids in op.slots.items()}
        out.append(copy)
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


def _diminish(ops: list, depth: int, spec: dict) -> None:
    """Same-element grafted Damage at one event: biggest x1, next x0.5, ..."""
    mult = spec["coefficients"]["sibling_same_damage"]
    by_el: dict = {}
    for o in ops:
        if o.family == "Damage" and o.depth == depth:
            by_el.setdefault(o.params["element"], []).append(o)
    for lst in by_el.values():
        lst.sort(key=lambda o: (-o.params["amount"], o.uid))
        for i, o in enumerate(lst):
            o.params["amount"] *= mult[min(i, len(mult) - 1)]


def _width_family(o: Op, spec: dict):
    """(family key, scaled param names) of a grafted op, or (None, None) when width never scales it."""
    wp = spec["coefficients"]["width_params"]
    f, p = o.family, o.params
    if f == "Damage":
        return ("Damage", p["element"]), wp["Damage"]
    if f == "ApplyStatus":
        k = f"ApplyStatus:{p['status']}"
        return ((k,), wp[k]) if k in wp else (None, None)
    if f == "CreateGroundField":
        return (f, p["kind"]), wp[f]
    if f in wp:
        return (f,), wp[f]
    return None, None


def _width_value(o: Op, names) -> float:
    n = names[0]
    if n.startswith("native."):
        return sum(x.get(n[7:], 0) for x in o.params.get("native", []))
    return o.params.get(n, 0)


def _widen(ops: list, spec: dict) -> None:
    """Rune Mechanics v2 width rule, applied to every op list (one event, or one sub-event slot), recursively.
    Grafted ops (depth > 0) of one effect family are ranked strongest first; rank r is scaled by decay^r.
    Adding a weaker graft never lowers the family total (it ranks last); there is no floor, so a family on one
    event stays below 1 / (1 - decay) times its strongest graft."""
    decay = spec["coefficients"]["width_decay"]
    groups: dict = {}
    for o in ops:
        if o.depth == 0:
            continue
        key, names = _width_family(o, spec)
        if key is not None:
            groups.setdefault(key, (names, []))[1].append(o)
    for names, lst in groups.values():
        lst.sort(key=lambda o: (-_width_value(o, names), o.uid))
        for r, o in enumerate(lst):
            m = decay ** r
            if m == 1.0:
                continue
            for n in names:
                if n.startswith("native."):
                    o.params["native"] = [dict(x, **{n[7:]: x[n[7:]] * m}) if n[7:] in x else x for x in o.params.get("native", [])]
                elif n in o.params:
                    o.params[n] = o.params[n] * m
    for o in ops:
        for slot in o.slots.values():
            _widen(slot, spec)


def check_graft(host_recipe: str, ability: str, donor_recipe: str, spec: dict = SPEC):
    """Craft-table check: is the donor accepted on that slot? Returns (ok, reasons)."""
    host = parse(host_recipe, spec)
    donor = parse(donor_recipe, spec)
    r = spec["runes"][host.rune]
    a = r["ability_by_id"].get(ability)
    if a is None:
        return False, [f"unknown_ability: {ability}"]
    if a["grade"] > host.grade:
        return False, [f"locked_on_receiver: '{a['tr']}' {r['tr']} {gde(a['grade'])} açılır"]
    probe = Node(host.rune, host.grade, {ability: [donor]})
    c = compile_recipe(probe, spec)
    donor_ops = [o for o in _walk(c.ops) if o.depth == 1]
    if not donor_ops:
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
    s = f"{x:.1f}" if abs(x - round(x)) > 1e-6 else f"{int(round(x))}"
    return s.replace(".", ",")


def _pct(x) -> str:
    return _f(x * 100)


def op_text(o: Op, spec: dict = SPEC) -> str:
    t = _op_text(o, spec)
    if o.params.get("off_carrier"):
        t += f" (taşıyıcı dışı: en çok {_f(o.params['off_carrier'])} sn'de bir)"
    return t


_MINI_TR = {"SummonVolcano": "mini volkan", "SummonGolem": "mini golem", "SummonHive": "mini kovan", "MeteorCall": "tek meteor"}


def _op_text(o: Op, spec: dict = SPEC) -> str:
    p, el = o.params, spec["element_tr"]
    f = o.family
    if p.get("mini"):
        nat = ", ".join(_op_text(Op("", x["family"], x, o.rune, o.grade, o.depth, []), spec) for x in p.get("native", []))
        life = f" {_f(p['life'])} sn" if "life" in p else ""
        return f"{_MINI_TR[f]}{life} ({nat}; en çok {_f(p['icd'])} sn'de bir)"
    if f == "Damage":
        return f"{_f(p['amount'])} {el[p['element']]} hasarı"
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
            t = f"zehir {_f(p['dps'])}/sn × {_f(p['dur'])} sn"
            if p.get("max_stacks", 1) > 1:
                t += f", {_f(p['max_stacks'])} yığına kadar"
            if p.get("heal_supp"):
                t += f", iyileşme −%{_pct(p['heal_supp'])}"
            if p.get("contagion"):
                t += f", ölünce %{_pct(p['contagion'])} bulaşma"
            return t
        if s == "wet":
            return f"ıslaklık {_f(p['dur'])} sn"
        if s == "shred":
            return f"zırh −%{_pct(p['pct'])} ({_f(p['dur'])} sn)"
        if s == "blind":
            return f"kamaşma {_f(p['dur'])} sn"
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
    if f == "ForceMove":
        return f"{_f(p['dist'])} karo geri itiş"
    if f == "ManaSiphon":
        return f"bu olaydaki hasarın %{_pct(p['siphon'])}'i mana"
    if f == "ChainTransfer":
        return f"{o.verb or 'seker'}: {_f(p['hops'])} hedef (her sekmede ×{_f(p['power'])})"
    if f == "Pierce":
        return f"{_f(p['n'])} hedef delme (×{_f(p['power'])})"
    if f == "AreaImpact":
        return f"{_f(p['r'])} karo alan (%{_pct(p['frac'])})"
    if f == "SpawnFragments":
        return f"{_f(p['n'])} parça (%{_pct(p['frac'])})"
    if f == "MultiImpact":
        return f"{_f(p['n'])} küçük meteor (%{_pct(p['frac'])})"
    if f == "CreateGroundField":
        nat = ", ".join(_op_text(Op("", x["family"], x, o.rune, o.grade, o.depth, []), spec) for x in p.get("native", []))
        kind = {"lava_pool": "lav birikintisi", "fire_field": spec["runes"]["fire"]["ability_by_id"]["fire_trail"]["tr"]}.get(p["kind"], p["kind"])
        return f"{kind} {_f(p['dur'])} sn ({nat}/sn)"
    if f == "ModifyIncomingDamage":
        return f"golem %{_pct(p['pct'])} az hasar alır"
    return f


def describe(recipe, spec: dict = SPEC) -> str:
    """Text shown on the OUTPUT rune after crafting (no preview before)."""
    c = recipe if isinstance(recipe, Compiled) else compile_recipe(recipe, spec)
    n = c.root
    r = spec["runes"][n.rune]
    by_path: dict = {}
    for o in _walk(c.ops):
        by_path.setdefault(o.uid.rsplit(".", 2)[0], []).append(o)
    rej: dict = {}
    for x in c.rejected:
        rej.setdefault(x.path, []).append(x)
    notes = {x["path"]: x["text"] for x in c.notes}
    picked_name = " · " + r["ability_by_id"][n.pick]["tr"] if n.pick else ""
    lines = [f"{r['tr']} G{n.grade}{picked_name}" + (f"  · {n.size() - 1} aşı, derinlik {n.depth() - 1}" if n.size() > 1 else "")]
    lines += _node_lines(n, "r", 0, by_path, rej, notes, spec)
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
        if op['family'] == 'AreaImpact' and isinstance(op['frac'], (int, float)):
            t[key + '_frac_pct'] = _pct(op['frac'] * spec['coefficients'].get('area_secondary_damage', 1.0))
    return _Default(t)


def _node_lines(n: Node, path: str, depth: int, by_path, rej, notes, spec) -> list:
    r = spec["runes"][n.rune]
    out = []
    ind = "    " * depth
    if depth == 0:
        t = _tmpl(r, n.grade, spec)
        for a in r["abilities"]:
            if n.pick and a["id"] != n.pick:
                continue
            if a["grade"] > n.grade:
                out.append(f"  🔒 {a['tr']} ({gde(a['grade'])} açılır)")
                continue
            desc = "; ".join(op_text(op, spec) for op in by_path.get("r", []) if a["id"] in op.abilities) if n.blessed else a["desc_tr"].format_map(t)
            out.append(f"• {a['tr']}: {desc}")
            out += _kid_lines(n, a, path, depth, by_path, rej, notes, spec)
        return out
    return out


def _kid_lines(n: Node, a: dict, path: str, depth: int, by_path, rej, notes, spec) -> list:
    out = []
    kids = n.grafts.get(a["id"], [])
    car = spec["carriers"][a["carrier"]]["tr"]
    ind = "    " * (depth + 1)
    for i, k in enumerate(sorted_kids(kids, spec)):
        kp = f"{path}.{a['id']}{i}"
        kr = spec["runes"][k.rune]
        own = [o for o in by_path.get(kp, []) if o.depth == depth + 1]
        body = "; ".join(op_text(o, spec) for o in own) or "katkı yok"
        picked_name = " · " + kr["ability_by_id"][k.pick]["tr"] if k.pick else ""
        out.append(f"{ind}↳ {kr['tr']} G{k.grade}{picked_name} — {car}: {body}")
        for x in rej.get(kp, []):
            out.append(f"{ind}    ✗ {spec['family_tr'][x.family]} taşınmadı: {x.reason}")
        if kp in notes:
            out.append(f"{ind}    {notes[kp]}")
        for ka in kr["abilities"]:
            if ka["grade"] <= k.grade and (not k.pick or ka["id"] == k.pick) and k.grafts.get(ka["id"]):
                out.append(f"{ind}    [{kr['tr']} · {ka['tr']}]")
                out += _kid_lines(k, ka, kp, depth + 1, by_path, rej, notes, spec)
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
