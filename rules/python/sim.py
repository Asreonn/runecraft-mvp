"""Deterministic 1D-path combat simulation for compiled rune recipes.

The path is the x axis (tiles); enemies walk +x. Towers stand beside the path.
Every behaviour is a generic family handler driven by the compiled op lists from
resolver.compile_recipe -- there is no rune-pair code anywhere in this file.
"""
from __future__ import annotations

import crit  # ST3 critical hits (twin of scripts/crit.gd)
import copy
import math
from pathlib import Path
from dataclasses import dataclass, field, replace

from artifacts import Effects
import resolver
import enemy_support
import enemy_auras
import golem_defense
import sim_geometry
import sim_routes
from sim_statuses import ALLY_PAYLOAD, CombatStatuses, DOTS, TIME_DOTS
from resolver import SPEC, HOST_ONLY, compile_recipe

REF = SPEC["reference"]
UNLIMITED = 1 << 40
BUD = dict(SPEC["budgets"])
BUD.setdefault("applications_per_root_event", UNLIMITED)
BUD.setdefault("max_generation_hard", UNLIMITED)
INTER = {i["id"]: i for i in SPEC["interactions"]}

PAYLOAD = set(resolver.PAYLOAD) | ALLY_PAYLOAD | {"OnDeath", "OnKill", "Link", "ThresholdCounter"}
PROPAGATORS = set(resolver.PROPAGATORS) | {
    "Fork", "Line", "Wave", "Ring", "Replay", "Volley", "Relay", "MeteorFall", "Aura",
    "ExpandingRing", "TravelingWave", "ScatteredImpacts", "InvokeNativeAttack",
}
V4_WAVES = {"ExpandingRing", "TravelingWave", "ScatteredImpacts"}


# ---------------------------------------------------------------- world objects

@dataclass
class Enemy:
    id: int
    x: float
    hp: float
    max_hp: float
    alive: bool = True
    leaked: bool = False
    st: dict = field(default_factory=dict)      # (status, uid) or str key -> dict
    frozen_until: float = -1.0
    frozen_by: object = None
    frozen_tower: object = None
    stun_until: float = -1.0
    stun_icd: dict = field(default_factory=dict)
    control_resist: float = 0.0
    cc_res: float = 0.0
    cc_last: float = -1e9
    cc_grace_until: float = -math.inf
    support: dict = field(default_factory=dict)
    support_next_at: float = -1.0
    shield: float = 0.0
    max_shield: float = 0.0
    shield_broken: bool = False
    haste: float = 0.0
    aura: dict = field(default_factory=dict)
    kind: str = "normal"
    armor: float = None
    base_speed: float = 1.0
    speed_cap: float = 3.5
    armor_cap: float = 1.0
    control_resist_cap: float = 1.0
    contact_dps: float = None
    spawn_s: float | None = None
    route_id: int = 0
    explored: bool = True
    rewind_credit: float = 1.0
    natural_forward: float = 0.0
    route_rewound: float = 0.0

    def __post_init__(self):
        if self.spawn_s is None:
            self.spawn_s = min(0.0, self.x)

    def strongest_status_value(self, parameter):
        return max([0.0] + [float(v.get(parameter, 0.0)) for v in self.st.values() if v.get("left", 1.0) > 0])

    def effective_control_resist(self) -> float:
        return min(self.control_resist_cap, max(0.0, self.control_resist + self.strongest_status_value("control_resist_up") - self.strongest_status_value("control_resist_down")))

    def effective_armor(self) -> float:
        base_armor = self.armor if self.armor is not None else REF["wave"]["armor_pct"]
        return min(self.armor_cap, max(0.0, base_armor + self.strongest_status_value("armor_up") - max((v["pct"] for v in self.get("shred") if v.get("left", 1.0) > 0.0), default=0.0)))

    def control_factor(self) -> float:
        return 1.0 - self.effective_control_resist()

    def has(self, status: str) -> bool:
        return any(k == status or (k[0] == status if isinstance(k, tuple) else k.startswith(status + "|")) for k in self.st)

    def get(self, status: str):
        return [v for k, v in self.st.items() if (k[0] == status if isinstance(k, tuple) else k.startswith(status + "|"))]


@dataclass
class Field:
    x: float
    r: float
    left: float
    native: list
    subs: list
    gen: int
    kind: str
    tower: int
    dur: float = 0.0
    next_tick: float = 0.0
    instance_id: int = 0
    event_ops: dict = field(default_factory=dict)
    event_meta: dict = field(default_factory=dict)
    event_entries: dict = field(default_factory=dict)
    admitted: dict = field(default_factory=dict)
    members: dict = field(default_factory=dict)
    reentry_until: dict = field(default_factory=dict)
    power: float = 1.0
    picked: bool = False
    source_uid: str = ""
    duration: float = 0.0
    artifact_prepared: bool = False
    artifact_status_mult: float = 1.0
    artifact_child: bool = False
    r03_child: bool = False
    tick_interval: float = REF["field_tick_s"]
    route_flow: dict | None = None
    anchor_s: float = 0.0
    anchor_cell: int = 0
    route_id: int = 0
    route_ctx: object = None
    route_carry: list = field(default_factory=list)
    route_op: object = None
    route_epoch: int = 0
    route_tick: int = 0
    route_expires_at: float = 0.0


@dataclass
class Ctx:
    gen: int = 0
    budget: dict = field(default_factory=lambda: {"left": UNLIMITED})
    power: float = 1.0
    carried: list = field(default_factory=list)   # payload carried by propagation (e.g. the ticking status)
    tag: str = "hit"
    tower: int = 0
    mini_attack: bool = False
    reaction_queue: object = None
    event_damage: float = 0.0     # damage of the enclosing hit / tick (lets its reactions run on a lethal hit)
    link_damage: float = 0.0      # DoT tick damage available to Link without re-triggering ManaSiphon conversion
    converter: object = None
    converters: list = field(default_factory=list)
    conv: object = None           # {"real": HP of this event already converted to mana} (each HP converts once)
    late_conv: object = None      # {"left": enclosing hit HP no converter took}: the first reaction siphon converts it
    hit_event: str = ""          # delivery classification; overflow does not turn shield_hit into hp_hit
    hit_target: int = -1
    artifact_grafts: dict = field(default_factory=dict)
    artifact_repeats: list = field(default_factory=list)
    artifact_event_owned: bool = False
    artifact_position: float = None
    direct_hit: bool = False
    artifact_repeat: bool = False
    artifact_status_mult: float = 1.0
    artifact_child: bool = False
    host_carry: bool = False                      # host-carried effect (host_ctx): a status-only area keeps its chill
    crit: object = None                           # ST3 attack crit snapshot (rules/python/crit.py), shared by dependent hits
    lineage: set = field(default_factory=set)
    dir: float = 0.0
    source_effect: str = ""
    source_target_id: int = -1
    event_statuses: set = field(default_factory=set)
    replay_payload: list | None = None   # actual host delivery when different from propagation carry
    pressure_counted: bool = False
    delivery: int = -1            # F7 UC03: one id per delivery (root event), carried by child contexts
    graft_gated: bool = False     # F7 crafting gate already applied to this event's grafts
    hit_uid: str = ""
    valid_hit_uid: str = ""
    killed_target: int = -1       # A phased payload may already have removed this target's last HP.
    propagation_lineage: frozenset = frozenset()
    path_s: float | None = None
    route_id: int = 0
    route_seed_eid: int = -1
    route_payload: list | None = None
    route_pressure_nodes: dict | None = None
    route_pressure_applied: frozenset = frozenset()
    route_carry_node: str = ""
    route_carry_scale: float | None = None


class World(CombatStatuses):
    def sync_artifact_effects(self):
        """Tree v2 (docs/design/skill_tree_v2.md): combat-rule effects moved from the Specialization tree to artifacts.
        Adds the effect of every owned artifact with `grants_effect` (params from the meta registry, like Godot
        SpecWeb.params_of_effect); never overrides an effect that is already on."""
        import json as _json
        from artifacts import DATA as _ART
        reg = getattr(World, "_spec_params", None)
        if reg is None:
            rows = _json.load(open(Path(__file__).resolve().parents[2] / "data/meta/meta_registry_v1.json"))["nodes"]
            reg = {}
            for r in rows:
                if r.get("tree") == "specialization" and r.get("effect_id") and r["effect_id"] not in reg:
                    reg[r["effect_id"]] = dict(r.get("params") or {})
            World._spec_params = reg
        for aid in self.artifacts:
            eff = _ART["artifacts"].get(aid, {}).get("grants_effect", "")
            if eff and eff not in self.spec_fx:
                self.spec_fx[eff] = dict(reg.get(eff, {}))

    def __init__(self, recipes, hp=None, count=None, tower_xs=None, seconds=None, artifacts=None, wave=1, map_index=1):
        self.summon_hp_scale = golem_defense.hp_scale(SPEC, wave, map_index)
        self.artifacts = list(artifacts or [])
        self.bud = BUD
        self.vnext = SPEC.get("vnext", {})
        self.effects = Effects(self)
        w = REF["wave"]
        self.t = 0.0
        self.dt = REF["dt"]
        self.seconds = seconds or REF["sim_seconds"]
        hp = hp or w["hp"]
        n = count or w["count"]
        self.enemies = [Enemy(i, -i * w["spacing_tiles"], hp, hp, control_resist=float(w.get("control_resist", 0.0))) for i in range(n)]
        self.fields: list[Field] = []
        self.field_event_counts = {}
        self._field_budget = None
        self._route_defer_level = 0
        self._route_field_transitions = []
        self._field_seq = 0
        self.field_events = []   # diagnostic transition records; existing combat stats stay stable
        self.pending_meteors = {}
        self.mini_owner_epochs = {}
        self.minis = []           # mini summons from grafted summon donors (vNext: full life, no cooldown)
        self.icd = {}
        self.timers = []          # (time, seq, fn)
        self._seq = 0
        self._hit_uid_seq = 0
        self.active_waves = []
        self.route_streams = []
        self.route_end = 18.0
        self.route_active = True
        self._route_seq = 0
        self.threshold_counters = {}
        self.link_graph = {}
        self.relay_targets = {}
        self.cadence_ramps = {}
        self.intercept_wards = []
        self.tower_wards = {}
        self.towers = []
        self.crit_on = False     # ST3 crits (rules/python/crit.py); reference scenarios stay crit-free
        self.crit_mods = {}      # crit_chance_flat / crit_chance_set / crit_mult_flat / crit_dot / graft_crit
        self.spec_fx = {}        # F7 Specialization effects of the run: effect_id -> params (Godot scripts/meta/spec_effects.gd)
        self.sync_artifact_effects()     # tree v2: owned artifacts' `grants_effect` join the set (Godot SpecEffects.sync_artifacts)
        self.threat_focus = {}   # UT13: {eid, until} of the first elite seen (one wave per World)
        self.ignite_log = {}     # UF09: tower -> [times of new ignitions]
        self.flame_cd = {}       # UF09: tower -> time a new flame wave may trigger
        self.wide_trail = {}     # UF09: tower -> next trail piece is wide
        self.delivery_seq = 0    # UC03
        self.delivery_fired = {} # UC03: delivery -> {graft uid}
        self.graft_seen = {}     # UC07/UC09: (tower, uid, enemy id) -> {t, credit}
        self.hit_memory = {}     # UE01/UE05: tower -> {enemy id: last time this tower damaged it}
        self.chain_memory = {}   # UE03: tower -> {enemy id: last time this tower chained onto it}
        self.auras = []
        self.counters = {}
        self._every_contacts = {}
        self._target_every_keys = {}
        self.pressure_window = {}
        self.crystal_acc = {}
        self.castle_ward = {"pct": 0.0, "until": -1.0}
        self.damage_real = 0.0
        self.marks_live = 0

        tower_xs = tower_xs or [6.0 + 0.0 * i for i in range(len(recipes))]
        for i, rec in enumerate(recipes):
            c = compile_recipe(rec)
            self.towers.append(Tower(self, i, tower_xs[i], c))
        s = self.stats = {
            "damage": 0.0, "damage_capped": 0.0, "by_element": {}, "by_cause": {}, "by_tower": {},
            "kills": 0, "leaked": 0, "hops": {}, "max_gen": 0, "max_budget_used": 0,
            "applications": 0, "frozen": 0, "nova_frozen": 0, "pushed_tiles": 0.0,
            "bleed_walk": 0.0, "bleed_forced": 0.0, "fields": {}, "fields_from": {},
            "statuses": {}, "summons": {}, "shards": 0, "contagion": 0, "discharges": 0,
            "ruptures": 0, "max_beetles": 0, "spread_status": 0, "rejected_events": 0,
            "mana": 0.0, "mana_siphon": 0.0, "mana_mark": 0.0, "stones": 0,
            "mini_payload.attack": 0, "mini_payload.status.cold": 0, "birth.pending": 0,
            "birth.delivered_at_birth": 0, "birth.delivered_first_contact": 0,
            "push.with_bleed": 0, "push.without_bleed": 0, "phase.pre_tick_damage": 0, "phase.before_force_move": 0,
        }
        s["first_kill"] = None
        s["clear_time"] = None
        self._global_income = [-1, 0.0]
        self._income = {}      # mana income soft cap: source -> [second, amount]
        self.diag = {"prop_run": {}, "prop_blocked_gen": {}, "prop_blocked_budget": {}, "prop_targets": {},
                     "mana_raw": 0.0}

    # -- scheduling
    def later(self, delay, fn):
        self._seq += 1
        self.timers.append((self.t + max(0.0, delay), self._seq, fn))

    def alive(self):
        return [e for e in self.enemies if e.alive and not e.leaked]

    def cur_speed(self, e) -> float:
        """Tiles per second this step (freeze/stun, slow, haste, cap)."""
        spd = REF["wave"]["speed_tiles_s"] * e.base_speed
        if self.t < e.frozen_until or self.t < e.stun_until:
            return 0.0
        slow = max([v["pct"] for v in e.get("slow")] + [v.get("slow_pct", 0.0) for v in e.st.values()] + [0.0])
        spd *= max(0.2, 1.0 - slow * e.control_factor()) * (1.0 + getattr(e, 'haste', 0.0))
        if getattr(e, 'speed_cap', 0.0) > 0:
            spd = min(spd, e.speed_cap)
        return spd

    # ------------------------------------------------------------------ F7 fire specializations (Godot combat.gd)
    def burning(self, e):
        for k, v in e.st.items():
            ks = k if isinstance(k, str) else "|".join(str(x) for x in k)
            if ks.startswith("burn|") and float(v.get("left", 0.0)) > 0.0:
                return True
        return False

    def fire_hit_mult(self, e, element, ctx):
        """UF02 ember strike, UF10 opener, UF01 heat mark — fire Damage payload hits only."""
        fx = self.spec_fx
        if element != "fire" or not fx:
            return 1.0
        m = 1.0
        if "burn.ember_strike" in fx and self.burning(e):
            m *= float(fx["burn.ember_strike"].get("hit", 1.15))
            ctx.ember_hit = True
            self.stats["burn.ember_strike"] = self.stats.get("burn.ember_strike", 0) + 1
        if "burn.ash_legacy" in fx and getattr(ctx, "direct_hit", False) and not getattr(e, "uf10_opened", False):
            e.uf10_opened = True
            m *= float(fx["burn.ash_legacy"].get("first_fire_hit", 0.8))
            self.stats["burn.ash_legacy.opener"] = self.stats.get("burn.ash_legacy.opener", 0) + 1
        if "burn.heat_mark" in fx and getattr(e, "heat_mark_until", -1.0) >= self.t:
            e.heat_mark_until = -1.0
            m *= float(fx["burn.heat_mark"].get("fire_hit", 1.1))
            self.stats["burn.heat_mark.hit"] = self.stats.get("burn.heat_mark.hit", 0) + 1
        return m

    def heat_mark(self, e):
        fx = self.spec_fx["burn.heat_mark"]
        if not self.burning(e) or getattr(e, "heat_mark_cd", -1.0) > self.t:
            return
        e.heat_mark_until = self.t + float(fx.get("mark_s", 2.0))
        e.heat_mark_cd = self.t + float(fx.get("per_target_cd_s", 4.0))
        self.stats["burn.heat_mark"] = self.stats.get("burn.heat_mark", 0) + 1

    def burn_fx(self, e, key, cur, p, ctx, dur):
        """Godot combat._burn_fx: UF02 no refresh, UF03 strongest stays, UF05 first ignition, UF09 flame wave. <0 = drop."""
        fx = self.spec_fx
        st = self.stats
        if cur is not None and getattr(ctx, "ember_hit", False):
            st["burn.ember_strike.no_refresh"] = st.get("burn.ember_strike.no_refresh", 0) + 1
            return -1.0
        if cur is None and "burn.keep_strongest" in fx:
            for k in list(e.st.keys()):
                ks = k if isinstance(k, str) else "|".join(str(x) for x in k)
                if ks.startswith("burn|") and ks != key and float(e.st[k].get("left", 0.0)) > 0.0:
                    if float(e.st[k]["dps"]) >= float(p.get("dps", 0.0)):
                        st["burn.keep_strongest.kept"] = st.get("burn.keep_strongest.kept", 0) + 1
                        return -1.0
                    del e.st[k]
                    st["burn.keep_strongest.replaced"] = st.get("burn.keep_strongest.replaced", 0) + 1
        if cur is None and "burn.first_ignition" in fx and not self.burning(e) \
                and self.t - getattr(e, "burn_seen", -1e9) >= float(fx["burn.first_ignition"].get("fresh_s", 5.0)):
            dur *= float(fx["burn.first_ignition"].get("dur", 1.4))
            st["burn.first_ignition"] = st.get("burn.first_ignition", 0) + 1
        if cur is None and "burn.flame_wave" in fx:
            fw = fx["burn.flame_wave"]
            tw = ctx.tower
            lit = [t for t in self.ignite_log.get(tw, []) if self.t - t <= float(fw.get("window_s", 3.0))] + [self.t]
            self.ignite_log[tw] = lit
            if len(lit) >= int(fw.get("ignites", 4)) and self.t >= self.flame_cd.get(tw, -1e9):
                self.wide_trail[tw] = True
                self.flame_cd[tw] = self.t + float(fw.get("cd_s", 6.0))
                self.ignite_log[tw] = []
                st["burn.flame_wave"] = st.get("burn.flame_wave", 0) + 1
        e.burn_seen = self.t
        return dur

    # ------------------------------------------------------------------ F7 poison specializations (Godot combat.gd)
    def poison_mark(self, e, cur, max_st):
        before = int(self.spec_fx["poison.threshold_mark"].get("before", 1))
        at = max_st - before <= int(cur["stacks"]) < max_st
        if at and not getattr(e, "poison_marked", False):
            e.poison_marked = True
            self.stats["poison.threshold_mark"] = self.stats.get("poison.threshold_mark", 0) + 1
        elif not at:
            e.poison_marked = False

    def poison_death(self, e):
        """UP06 contagious end / UP10 plague; copies are marked no_spread."""
        fx = self.spec_fx
        plague = "poison.plague" in fx
        if not plague and "poison.contagious_end" not in fx:
            return
        n = int(fx["poison.plague"].get("targets", 2)) if plague else 1
        rng = 1.5 if plague else float(fx["poison.contagious_end"].get("range_tiles", 1.5))
        for k, v in list(e.st.items()):
            ks = k if isinstance(k, str) else "|".join(str(x) for x in k)
            if not ks.startswith("poison|") or float(v.get("left", 0.0)) <= 0.0 or v.get("no_spread"):
                continue
            stacks = int(v["stacks"]) if plague else max(1, int(math.floor(int(v["stacks"]) * float(fx["poison.contagious_end"].get("frac", 0.5)))))
            hit = {e.id}
            for _ in range(n):
                tgt = self.nearest(e.x, exclude=hit, within=rng)
                if tgt is None:
                    break
                hit.add(tgt.id)
                before = set(tgt.st.keys())
                self.apply_status(tgt, v["op"], self.ctx_new(int(v["tower"]), 0), stacks)
                for nk, nv in tgt.st.items():
                    nks = nk if isinstance(nk, str) else "|".join(str(x) for x in nk)
                    if nks.startswith("poison|") and int(nv.get("tower", -1)) == int(v["tower"]):
                        nv["no_spread"] = True
                key = "poison.plague" if plague else "poison.contagious_end"
                self.stats[key] = self.stats.get(key, 0) + 1

    # ------------------------------------------------------------------ F7 crafting specializations (Godot combat.gd)
    def late_graft(self, p, c):
        """UC05 delayed warning: a grafted delayed node lands later and harder."""
        if int(getattr(p, "depth", 0)) <= 0 or "graft.delayed_warning" not in self.spec_fx:
            return 0.0
        fx = self.spec_fx["graft.delayed_warning"]
        c.power = float(c.power) * float(fx.get("power", 1.15))
        self.stats["graft.delayed_warning"] = self.stats.get("graft.delayed_warning", 0) + 1
        return float(fx.get("delay_s", 0.25))

    def graft_gate(self, ops, target, pos, ctx, carrier):
        """Godot combat._graft_gate: UC03 first bond, UC09 repeat filter, UC07 second place."""
        fx, st = self.spec_fx, self.stats
        keep = []
        for o in ops:
            if int(getattr(o, "depth", 0)) <= 0 or target is None or ctx.tower is None:
                keep.append(o)
                continue
            uid = str(o.uid)
            if "graft.first_bond" in fx:
                fired = self.delivery_fired.setdefault(ctx.delivery, set())
                if uid in fired:
                    st["graft.first_bond.blocked"] = st.get("graft.first_bond.blocked", 0) + 1
                    continue
                fired.add(uid)
                st["graft.first_bond"] = st.get("graft.first_bond", 0) + 1
                self.graft_alone(o, target, pos, ctx, float(fx["graft.first_bond"].get("power", 1.15)), target, carrier)
                continue
            k = (ctx.tower, uid, target.id)
            rec = self.graft_seen.setdefault(k, {})
            since = self.t - rec.get("t", -1e9)
            if "graft.repeat_filter" in fx and since <= float(fx["graft.repeat_filter"].get("window_s", 0.2)):
                rec["credit"] = min(float(fx["graft.repeat_filter"].get("cap", 2.0)) - 1.0, rec.get("credit", 0.0) + 1.0)
                st["graft.repeat_filter.merged"] = st.get("graft.repeat_filter.merged", 0) + 1
                continue
            if "graft.second_place" in fx and since <= float(fx["graft.second_place"].get("window_s", 1.0)):
                other = self.nearest(target.x, exclude={target.id}, within=1.5)
                if other is not None:
                    st["graft.second_place"] = st.get("graft.second_place", 0) + 1
                    self.graft_alone(o, target, other.x, ctx, 1.0, other, carrier)
                    continue
            mult = 1.0 + rec.get("credit", 0.0)
            rec["credit"] = 0.0
            rec["t"] = self.t
            if mult != 1.0:
                st["graft.repeat_filter.boosted"] = st.get("graft.repeat_filter.boosted", 0) + 1
                self.graft_alone(o, target, pos, ctx, mult, target, carrier)
            else:
                keep.append(o)
        return keep

    def graft_alone(self, o, target, pos, ctx, mult, to, carrier):
        c = copy.copy(ctx)
        c.power = float(ctx.power) * mult
        c.graft_gated = True
        self.run_event([o], to, to.x if to is not target else pos, c, carrier=carrier)

    def in_field_kind(self, e, kind):
        return any(f.kind == kind and abs(e.x - f.x) <= f.r for f in self.fields)

    @staticmethod
    def native_amount(f):
        for o in f.native:
            if o.family == "Damage":
                return float(o.params["amount"])
        return 0.0

    def ash_field(self, x, r, dur, dps, tower, why):
        nat = [_dmg_op(dps, "fire", "ash")] if dps > 0 else []
        self.add_field(Field(x, r, dur, nat, [], 0, "ash", tower, dur=dur, next_tick=self.t + 0.3), "spec")
        self.stats[why] = self.stats.get(why, 0) + 1

    def fire_death(self, e, ctx):
        """UF07 ash crown (any burning death outside a crown), UF10 ash legacy (burn kill: 40 % of its dps)."""
        fx = self.spec_fx
        anyb, killer = None, None
        for k, v in list(e.st.items()):
            ks = k if isinstance(k, str) else "|".join(str(x) for x in k)
            if ks.startswith("burn|") and float(v.get("left", 0.0)) > 0.0:
                anyb = v
                if self._attributed(ks, v, ctx):
                    killer = v
        if anyb is None:
            return
        if "burn.ash_crown" in fx and not self.in_field_kind(e, "ash_crown"):
            c = fx["burn.ash_crown"]
            d = float(c.get("dur_s", 2.0))
            self.add_field(Field(e.x, float(c.get("radius_tiles", 1.0)), d, [], [], 0, "ash_crown", anyb["tower"], dur=d, next_tick=self.t + 0.3), "spec")
            self.stats["burn.ash_crown"] = self.stats.get("burn.ash_crown", 0) + 1
        if "burn.ash_legacy" in fx and killer is not None:
            a = fx["burn.ash_legacy"]
            self.ash_field(e.x, float(a.get("radius_tiles", 1.0)), float(a.get("dur_s", 2.0)), float(killer["dps"]) * float(a.get("dps_frac", 0.4)), killer["tower"], "burn.ash_legacy")

    def chain_mods(self, tower):
        """F7 Specialization on a tower's own chain (Godot combat.chain_mods): hop count, per-hop power, first-hop and
        late-hop factors, jump-target memories, bridge search, graft seal."""
        fx = self.spec_fx
        m = {"hops_add": 0, "power_mult": 1.0, "power_add": 0.0, "min_hops": 1, "first": 1.0, "decay": 0.0,
             "unhit": 0.0, "unhit_first": False, "no_recent": 0.0, "bridge": 0.0, "seal": 0.0}
        if tower is None or not fx:
            return m
        if "chain.spread" in fx:
            m["hops_add"] += int(fx["chain.spread"].get("hops_add", 1))
            m["power_mult"] *= float(fx["chain.spread"].get("hop_power_mult", 0.9))
        if "chain.focus" in fx:
            m["hops_add"] += int(fx["chain.focus"].get("hops_add", -1))
            m["power_add"] += float(fx["chain.focus"].get("hop_power_add", 0.1))
            m["min_hops"] = max(m["min_hops"], int(fx["chain.focus"].get("min_hops", 1)))
        if "chain.storm_net" in fx:
            m["hops_add"] += int(fx["chain.storm_net"].get("hops_add", 2))
            m["decay"] = float(fx["chain.storm_net"].get("decay_after_2", 0.15))
        if "chain.first_hop" in fx:
            m["first"] = float(fx["chain.first_hop"].get("power", 1.1))
        if "chain.prefer_unhit" in fx:
            m["unhit"] = float(fx["chain.prefer_unhit"].get("window_s", 1.5))
        if "chain.track_load" in fx:
            m["unhit"] = max(m["unhit"], float(fx["chain.track_load"].get("window_s", 3.0)))
            m["unhit_first"] = True
        if "chain.no_recent" in fx:
            m["no_recent"] = float(fx["chain.no_recent"].get("window_s", 0.5))
        if "chain.bridge" in fx:
            m["bridge"] = float(fx["chain.bridge"].get("range_mult", 1.5))
        if "chain.graft_seal" in fx:
            m["seal"] = float(fx["chain.graft_seal"].get("power", 1.25))
        return m

    def chain_pick(self, cur, visited, rng, prefer, m, k, tower, state):
        """One jump target: never a recently chained enemy (UE03); enemies this tower has not hit recently first
        (UE01, from hop 2 — UE05 from hop 1); one wider bridge search per chain (UE04)."""
        excl = set(visited)
        if m["no_recent"] > 0:
            excl |= {i for i, at in self.chain_memory.get(tower, {}).items() if self.t - at <= m["no_recent"]}
        graph = self.link_graph.get(tower)
        peers = graph.peers(cur, self.t, excl) if graph is not None else []
        n = sim_geometry.focus_prioritize(peers, cur.x, prefer)[0] if peers else None
        if n is not None:
            self.stats["chain.link_graph"] = self.stats.get("chain.link_graph", 0) + 1
        if n is None and m["unhit"] > 0 and (k >= 2 or m["unhit_first"]):
            hit = {i for i, at in self.hit_memory.get(tower, {}).items() if self.t - at <= m["unhit"]}
            n = self.nearest(cur.x, exclude=excl | hit, within=rng, prefer=prefer)
            if n is not None:
                self.stats["chain.prefer_unhit"] = self.stats.get("chain.prefer_unhit", 0) + 1
        if n is None:
            n = self.nearest(cur.x, exclude=excl, within=rng, prefer=prefer)
        if n is None and m["bridge"] > 0 and not state.get("bridged"):
            n = self.nearest(cur.x, exclude=excl, within=rng * m["bridge"], prefer=prefer)
            state["bridged"] = True
            if n is not None:
                self.stats["chain.bridge"] = self.stats.get("chain.bridge", 0) + 1
        if n is not None and m["no_recent"] > 0:
            self.chain_memory.setdefault(tower, {})[n.id] = self.t
        return n

    def nearest(self, x, exclude=(), within=99.0, prefer=None):
        preferences = (prefer,) if isinstance(prefer, str) else prefer or ()
        best = None
        for e in self.alive():
            if e.id in exclude:
                continue
            d = abs(e.x - x)
            if d > within:
                continue
            pref = next((rank for rank, status in enumerate(preferences) if e.has(status)), len(preferences))
            key = (pref, d, e.id)
            if best is None or key < best[0]:
                best = (key, e)
        return best[1] if best else None

    # -- lineage & ctx helpers
    def lineage_blocked(self, o, ctx: Ctx) -> bool:
        uid = str(getattr(o, "uid", o.get("uid", "") if isinstance(o, dict) else ""))
        if uid and uid in getattr(ctx, "lineage", set()):
            self.stats["lineage.blocked"] = self.stats.get("lineage.blocked", 0) + 1
            return True
        return False

    def with_lineage(self, ctx: Ctx, uid: str) -> Ctx:
        c = copy.copy(ctx)
        c.lineage = set(ctx.lineage)
        if uid:
            c.lineage.add(str(uid))
        return c

    def ctx_new(self, tower_id: int, gen: int = 0, budget=None, power: float = 1.0) -> Ctx:
        return Ctx(
            gen=gen,
            budget=budget if budget is not None else {"left": UNLIMITED},
            power=power,
            carried=[],
            tower=tower_id,
            event_damage=0.0,
            lineage=set(),
        )

    def next_hit_uid(self, tag: str, eid: int) -> str:
        self._hit_uid_seq += 1
        return f"{tag}|{eid}|{self._hit_uid_seq}"

    def contact_ctx(self, ctx, eid: int, tag: str = "event"):
        uid = ctx.valid_hit_uid or self.next_hit_uid(tag, eid)
        return replace(ctx, hit_uid=ctx.hit_uid or uid, valid_hit_uid=uid)

    def host_ctx(self, ctx: Ctx, op) -> Ctx:
        """vNext host carry (VN3 research G1, mirrors combat.gd host_ctx): an effect event without a payload of its own
        carries the effect that fired it, like a DoT tick carries its status."""
        c = self.child_ctx(ctx, ctx.gen, 1.0)
        c.carried = [op]
        c.host_carry = True
        c.hit_uid, c.valid_hit_uid = ctx.hit_uid, ctx.valid_hit_uid
        return c

    def child_ctx(self, ctx: Ctx, gen: int, power: float) -> Ctx:
        return Ctx(
            gen=gen,
            budget=ctx.budget,
            power=power,
            carried=[],
            tag=ctx.tag,
            tower=ctx.tower,
            mini_attack=ctx.mini_attack,
            artifact_repeat=ctx.artifact_repeat,
            artifact_child=ctx.artifact_child,
            artifact_status_mult=ctx.artifact_status_mult,
            lineage=set(ctx.lineage),
            dir=getattr(ctx, "dir", 0.0),
            source_effect=getattr(ctx, "source_effect", ""),
            source_target_id=getattr(ctx, "source_target_id", -1),
            delivery=getattr(ctx, "delivery", -1),
            propagation_lineage=ctx.propagation_lineage,
            path_s=ctx.path_s,
            route_id=ctx.route_id,
            route_seed_eid=ctx.route_seed_eid,
            crit=getattr(ctx, "crit", None),
        )

    # -- control duration (vNext resist model)
    def control_dur(self, e: Enemy, d: float) -> float:
        c = self.vnext.get("control", {})
        if not c or d <= 0.0:
            return d
        if self.t < e.cc_grace_until:
            self.stats["control.resisted"] = self.stats.get("control.resisted", 0.0) + d
            return 0.0
        base = float(c.get("boss_base", 0.3)) if e.kind == "boss" else 0.0
        res = base if self.t - e.cc_last > float(c.get("decay_after_s", 4.0)) else e.cc_res
        cap = float(c.get("resist_max", 0.75))
        eff = d * (1.0 - res)
        e.cc_res = min(cap, res + float(c.get("resist_per_s", 0.25)) * eff)
        e.cc_last = self.t
        if e.cc_res >= cap - 1e-6:
            e.cc_grace_until = max(self.t + eff, e.frozen_until, e.stun_until) + 0.5
            e.cc_res = base
        self.stats["control.resisted"] = self.stats.get("control.resisted", 0.0) + (d - eff)
        return eff

    # -- realized pressure
    def area_targets_now(self, r: float) -> float:
        return 1.0 + float(self.vnext.get("pressure", {}).get("crowd_density", 0.6)) * math.pi * r * r

    def pressure_count(self, o, ctx: Ctx, n: float):
        params = getattr(o, "params", o.get("params", {}) if isinstance(o, dict) else {})
        pr = params.get("pressure", {})
        if not pr:
            return
        node = str(pr.get("node", ""))
        key = f"{ctx.tower}|{node}"
        sec = int(math.floor(self.t))
        w = self.pressure_window.setdefault(key, {})
        w[sec] = w.get(sec, 0.0) + n
        if len(w) > 8:
            for k in list(w.keys()):
                if k < sec - 6:
                    del w[k]
        self.stats["pressure.contacts"] = self.stats.get("pressure.contacts", 0.0) + n

    def pressure_realized(self, tower: int, node: str) -> float:
        w = self.pressure_window.get(f"{tower}|{node}", {})
        sec = int(math.floor(self.t))
        window_s = int(self.vnext.get("pressure", {}).get("window_s", 6.0))
        return sum(count for k, count in w.items() if k > sec - window_s)

    def pressure_hit(self, o, ctx: Ctx) -> float:
        params = getattr(o, "params", o.get("params", {}) if isinstance(o, dict) else {})
        pr = params.get("pressure", {})
        if not pr or float(pr.get("n0", 0.0)) <= 0.0 or not bool(self.vnext.get("pressure", {}).get("realized_window", False)):
            return 1.0
        route_nodes = ctx.route_pressure_nodes
        if route_nodes is not None:
            route_key = f"{ctx.tower}|{pr.get('node', '')}"
            if route_key not in route_nodes:
                route_nodes[route_key] = True
                self.pressure_count(o, ctx, 1.0)
        elif not getattr(ctx, "pressure_counted", False):
            self.pressure_count(o, ctx, 1.0)
        if f"{ctx.tower}|{pr.get('node', '')}" in ctx.route_pressure_applied:
            return 1.0
        real = self.pressure_realized(ctx.tower, str(pr.get("node", "")))
        n0 = float(pr["n0"])
        proj = max(1.0, float(pr["n"]) / n0)
        now_r = max(1.0, real / n0)
        if now_r <= proj:
            return 1.0
        alpha = float(self.vnext.get("pressure", {}).get("alpha", 0.45))
        return (now_r / proj) ** (-alpha)

    # -- main loop
    def run(self):
        steps = int(round(self.seconds / self.dt))
        for _ in range(steps):
            self.step()
            if not self.alive() and self.stats["clear_time"] is None:
                self.stats["clear_time"] = round(self.t, 2)
                break
        return self.stats

    def _step_timers(self, dt):
        self.auras[:] = [a for a in self.auras if self._tick_lifetime(a, dt)]
        self.step_support_effects(dt)
        sim_geometry.step_waves(self, dt)
        sim_routes.step_streams(self, dt)
        due = sorted([x for x in self.timers if x[0] <= self.t + 1e-9], key=lambda x: (x[0], x[1]))
        self.timers = [x for x in self.timers if x[0] > self.t + 1e-9]
        for _, _, fn in due:
            fn()

    def step(self):
        dt = self.dt
        self.t += dt
        self._step_timers(dt)
        for e in list(self.alive()):
            if e.support:
                enemy_support.step(e, self.enemies, self.t, dt, self.stats)
        self.aura_timer = getattr(self, 'aura_timer', 0.0) + dt
        if self.aura_timer >= 0.2 - 1e-9:
            self.aura_timer %= 0.2
            enemy_auras.update_auras(self.enemies)
        # enemies: statuses + movement
        for e in list(self.alive()):
            self.tick_statuses(e, dt)
            if not e.alive:
                continue
            spd = self.cur_speed(e)
            if spd > 0:
                self.move(e, spd * dt, forced=False)
            if e.x > 18.0 and e.alive:
                e.leaked = True
                if e.aura:
                    enemy_auras.update_auras(self.enemies)
                self.stats["leaked"] += 1
                self.remove_enemy_from_fields(e, "leaked")
                self.forget_target(e)
        # fields (overlapping fields of the same kind+tower do not stack: one hit per enemy per tick)
        sim_routes.step_fields(self, dt)
        touched = set()
        for f in list(self.fields):
            if f.route_flow is not None:
                continue
            f.left -= dt
            if f.left <= 0:
                self.remove_field(f, "field_expired")
                self.effects.field_expired(f)
                if f.kind == "fire_trail" and "burn.ash_trail" in self.spec_fx:
                    fx = self.spec_fx["burn.ash_trail"]
                    self.ash_field(f.x, f.r, float(fx.get("dur_s", 1.5)), self.native_amount(f) * float(fx.get("dps_frac", 0.3)), f.tower, "burn.ash_trail")
                continue
            if f not in self.fields:
                continue
            self.sync_field(f)
            if self.t + 1e-9 >= f.next_tick:
                f.next_tick = self.t + f.tick_interval
                for e in self.alive():
                    key = (e.id, f.kind, f.tower, f.source_uid) if f.picked else (e.id, f.kind, f.tower)
                    if abs(e.x - f.x) <= f.r and key not in touched:
                        touched.add(key)
                        if "burn.heat_mark" in self.spec_fx:
                            self.heat_mark(e)
                        ctx = Ctx(gen=f.gen + int(f.picked), budget={"left": UNLIMITED}, power=f.power, tag="field", tower=f.tower, artifact_child=f.artifact_child, artifact_status_mult=f.artifact_status_mult)
                        self.run_event(f.native + f.subs, e, e.x, ctx, carrier="field")
        self.update_minis(dt)
        # towers
        for tw in self.towers:
            tw.update(dt)

    def advance(self, seconds: float, dt: float = 1.0, minis: bool = False):
        """Advance simulation time cleanly for tests / validation."""
        left = seconds
        while left > 1e-6:
            step = min(dt, left)
            self.t += step
            self._step_timers(step)
            for e in list(self.alive()):
                self.tick_statuses(e, step)
            sim_routes.step_fields(self, step)
            if minis:
                self.update_minis(step)
            left -= step

    def hit(self, recipe: str, target, tower: int = -100):
        """Execute one recipe attack at target (used by tests / validation)."""
        c = compile_recipe(recipe)
        self.run_event(c.ops, target, target.x, self.ctx_new(tower, 0, None, 1.0))
        return c

    # -- core: one event at one target
    def delivery_ctx(self, ctx, target):
        ctx = self.contact_ctx(ctx, target.id)
        if ctx.hit_target != target.id or not ctx.hit_event:
            ctx.hit_event = "shield_hit" if target.shield > 0 else "hp_hit"
            ctx.hit_target = target.id
        return ctx

    def shield_delivery(self, e, ctx):
        return e.shield > 0 or (ctx.hit_event == "shield_hit" and ctx.hit_target == e.id)

    def run_event(self, ops, target, pos, ctx: Ctx, carrier="hit"):
        ctx = sim_routes.capture(self, copy.copy(ctx), target, pos)
        ctx.artifact_grafts = {}
        ctx.artifact_repeats = []
        ctx.artifact_event_owned = True
        if not hasattr(ctx, "lineage"):
            ctx.lineage = set()
        if target is not None:
            ctx = self.delivery_ctx(ctx, target)
        elif not ctx.valid_hit_uid:
            ctx = self.contact_ctx(ctx, -1)
        ctx.artifact_position = pos
        ops = self.gate(ops, ctx)
        if getattr(ctx, "delivery", -1) < 0:
            self.delivery_seq += 1
            ctx.delivery = self.delivery_seq
        if not ctx.graft_gated and self.spec_fx and any(k in self.spec_fx for k in ("graft.first_bond", "graft.repeat_filter", "graft.second_place")):
            ops = self.graft_gate(ops, target, pos, ctx, carrier)
        if ctx.tag == 'golem_damaged' and ops:
            self.stats['golem.defense_trigger'] = self.stats.get('golem.defense_trigger', 0) + 1
        payload = []
        props = []
        for o in ops:
            fam = getattr(o, "family", "")
            p = getattr(o, "params", {})
            if fam in PAYLOAD:
                payload.append(o)
            elif fam in PROPAGATORS:
                props.append(o)
            elif p.get("mini"):
                if self.lineage_blocked(o, ctx):
                    continue
                if self.spawn_mini(o, target, pos, ctx):
                    self.effects.graft(o, target, ctx)

        ctx.route_payload = sim_routes.route_payload(self, payload + ctx.carried)
        self.stats["max_gen"] = max(self.stats.get("max_gen", 0), ctx.gen)
        if target is not None:
            was_alive = target.alive
            self.apply_payload(payload, target, ctx, event_pos=pos)
            if was_alive and not target.alive:
                ctx.killed_target = target.id
        else:
            for op in payload:
                if op.family == "CreateGroundField" and (op.params.get("delivery") == "event_position" or op.params.get("route_flow")):
                    self.effects.graft(op, None, ctx)
                    self.make_field(pos, op, ctx)
                elif op.family in ALLY_PAYLOAD:
                    self.effects.graft(op, None, ctx)
                    self.apply_ally_payload(op, pos, ctx)

        carry = [o for o in payload if o.family not in ALLY_PAYLOAD
                 and o.family not in ("CreateGroundField", "OnDeath", "OnKill", "Link")] + ctx.carried
        if ctx.replay_payload is not None:
            ctx.replay_payload = ctx.replay_payload + [o for o in payload if o.family in self.HOST_CARRY_PAYLOAD]
        for p in props:
            if self.lineage_blocked(p, ctx):
                continue
            self.effects.graft(p, target, ctx)
            self.propagate(p, carry, target, pos, ctx)

        self.effects.flush(ctx)

    def gate(self, ops, ctx: Ctx):
        # vNext: no ICD, no rate limit
        return ops

    def active_units(self, tower):
        n = self.pending_meteors.get(tower, 0)
        for m in self.minis:
            if m["tower"] == tower:
                n += 1 + len(m.get("children", []))
        return n

    def can_spawn(self, tower):
        if not self.effects.has("L03"):
            return True
        return self.active_units(tower) + self.effects.summon_units() <= self.effects.param("L03", "active_units_per_tower")

    def spawn_mini(self, o, target, pos, ctx: Ctx):
        if not self.can_spawn(ctx.tower):
            self.stats["mini.blocked_quota"] = self.stats.get("mini.blocked_quota", 0) + 1
            return False
        for _ in range(self.effects.summon_units()):
            self._spawn_one(o, target, pos, ctx)
        return True

    def _spawn_one(self, o, target, pos, ctx: Ctx):
        p = o.params
        x = target.x if target is not None else pos
        nat = o.slots.get("attack", [])
        source_power = float(ctx.power)
        if self.effects.has("L03"):
            source_power *= self.effects.summon_damage()
        epoch = self.mini_owner_epochs.setdefault(ctx.tower, 0)
        kind = {"SummonVolcano": "volcano", "SummonGolem": "golem", "SummonHive": "hive", "MeteorCall": "meteor"}[o.family]
        self.stats["summons"]["mini_" + kind] = self.stats["summons"].get("mini_" + kind, 0) + 1
        self.stats["unit.spawn." + kind] = self.stats.get("unit.spawn." + kind, 0) + 1

        lineage = set(ctx.lineage)
        lineage.add(str(o.uid))
        life = float(p.get("life", 6.0))

        m = {
            "o": o, "power": source_power, "epoch": epoch, "kind": kind,
            "x": x + (0.5 if kind == "volcano" else 0.0), "left": life, "born": self.t,
            "cd": 0.4, "t": None, "nat": nat, "tower": ctx.tower, "n": 0, "P": p,
            "lineage": lineage, "children": [], "extra": 0, "offspring": False,
            "pending_birth": self.birth_pending(o, x, self.ctx_new(ctx.tower, 0, None, source_power))
        }
        if kind == "golem":
            golem_defense.start(self, m, p, o.slots.get("incoming", []))
        elif kind == "hive":
            for _ in range(max(0, int(p.get("beetles", 1)) - 1)):
                self._add_beetle(m, False)
        self.minis.append(m)

    def spawn_helper(self, o, pos: float, ctx: Ctx):
        p = o.params
        tower = ctx.tower
        self.stats["unit.spawn.helper"] = self.stats.get("unit.spawn.helper", 0) + 1
        lineage = set(ctx.lineage)
        lineage.add(str(o.uid))
        m = {
            "o": o, "power": float(ctx.power), "epoch": self.mini_owner_epochs.setdefault(tower, 0),
            "kind": "helper", "tower": tower, "left": float(p.get("life", 4.0)), "born": self.t,
            "cd": 0.0, "t": None, "nat": o.slots.get("attack", []), "P": p, "n": 0, "extra": 0,
            "children": [], "lineage": lineage, "x": pos, "offspring": True,
            "pending_birth": []
        }
        self.minis.append(m)

    def _add_beetle(self, hive, offspring=False):
        child = {
            "o": hive["o"], "power": hive["power"], "epoch": hive["epoch"], "kind": "hive",
            "tower": hive["tower"], "cd": 0.0, "t": None, "nat": hive["nat"], "P": hive["P"],
            "n": 0, "x": hive["x"], "hive": hive, "offspring": offspring, "lineage": hive["lineage"],
            "pending_birth": self.birth_pending(hive["o"], hive["x"], self.ctx_new(hive["tower"], 0, None, hive["power"]))
        }
        hive["children"].append(child)

    def clear_mini_owner(self, tower):
        self.mini_owner_epochs[tower] = self.mini_owner_epochs.get(tower, 0) + 1
        self.pending_meteors.pop(tower, None)
        self.auras[:] = [a for a in self.auras if a["tower"] != tower]
        self.route_streams[:] = [s for s in self.route_streams if s["tower"] != tower]
        for f in list(self.fields):
            if f.route_flow is not None and f.tower == tower:
                self.remove_field(f, "despawned")
        for m in list(self.minis):
            if m['tower'] == tower:
                if m['kind'] == 'golem':
                    golem_defense.ended(self, m)
                m['alive'] = False
                m['pending_birth'] = []
                self.minis.remove(m)
        for key in list(self.counters.keys()):
            if str(key).startswith(f"{tower}|"):
                del self.counters[key]

    def mini_ctx(self, tower, power=1.0):
        self.stats["mini_payload.attack"] += 1
        return Ctx(gen=0, budget={"left": UNLIMITED}, tag="mini", tower=tower, mini_attack=True, power=power * self.effects.summon_damage(), artifact_status_mult=self.effects.summon_damage())

    def attack_ctx(self, m, power=None, relay_ctx=None):
        if not isinstance(m, dict):
            m = {"tower": int(m), "power": float(power or 1.0), "lineage": set()}
        ctx = (self.ctx_new(int(m["tower"]), 0, None, float(m["power"])) if relay_ctx is None else
               self.child_ctx(relay_ctx, relay_ctx.gen + 1, float(m["power"])))
        ctx.mini_attack = True
        ctx.lineage.update(m.get("lineage", ()))
        ctx.artifact_status_mult = self.effects.summon_damage()
        self.stats["mini_payload.attack"] = self.stats.get("mini_payload.attack", 0) + 1
        return ctx

    def update_minis(self, dt):
        for m in list(self.minis):
            m["left"] -= dt
            m["cd"] -= dt
            if m["left"] <= 0:
                if m["kind"] == "golem":
                    golem_defense.ended(self, m)
                m["alive"] = False
                m["pending_birth"] = []
                for child in m.get("children", []):
                    child["pending_birth"] = []
                m.get("children", []).clear()
                if m in self.minis:
                    self.minis.remove(m)
                continue
            P = m["P"]
            if m["kind"] == "volcano":
                if m["cd"] <= 0:
                    age = self.t - float(m.get("born", self.t))
                    ramp = float(P.get("ramp", 0.0))
                    ramp_mult = 1.0 if ramp <= 0 else (1.0 + ramp * math.floor(age / max(0.1, float(P.get("ramp_every", 2.0)))))
                    interval = float(P.get("period", 1.5)) / self.tower_speed(m["tower"]) / ramp_mult * self.aura_interval(m["tower"], m["x"], unit=m)
                    m["cd"] = interval
                    near = sim_geometry.focus_prioritize(
                        [e for e in self.alive() if abs(e.x - m["x"]) <= float(P.get("reach", 3.0))], m["x"])
                    if near:
                        shared_ctx = self.attack_ctx(m)
                        count = max(1, int(P.get("blobs", 1)))
                        for i in range(count):
                            self.stats["unit.volcano.blob"] = self.stats.get("unit.volcano.blob", 0) + 1
                            target = near[i % len(near)]
                            tid = target.id
                            ops = m["nat"] + (m["o"].slots.get("extra_blobs", []) if i > 0 else [])
                            epoch = m["epoch"]
                            tw = m["tower"]
                            def land(tid=tid, ops=ops, epoch=epoch, tw=tw, shared_ctx=shared_ctx):
                                if self.mini_owner_epochs.get(tw, 0) != epoch:
                                    return
                                tt = next((e for e in self.alive() if e.id == tid), None)
                                if tt is not None and tt.alive and not tt.leaked:
                                    self.run_event(ops, tt, tt.x, shared_ctx, carrier="entity_attack")
                            self.later(float(P.get("flight", 0.5)), land)
                continue

            golem = m["kind"] == "golem"
            if golem and not golem_defense.step(self, m, dt, m["tower"], m.get("power", 1.0) * self.effects.summon_damage()):
                golem_defense.ended(self, m)
                m["pending_birth"] = []
                if m in self.minis:
                    self.minis.remove(m)
                continue

            if golem:
                self._melee_unit(m, within=4.0, reach=0.5, every=float(P.get("attack_s", 1.5)), dt=dt)
            else:
                mother = float(P.get("mother", 0.0))
                for bug in [m] + list(m.get("children", [])):
                    if bug != m:
                        bug["cd"] -= dt
                    every = float(P.get("bite_s", 1.0)) * (mother if mother > 0.0 else 1.0)
                    self._melee_unit(bug, within=2.5, reach=0.3, every=every, dt=dt)

    def _melee_unit(self, m, within, reach, every, dt):
        home = m.get("hive", m)
        P = home["P"]
        t = m.get("t")
        if t is None or not t.alive or t.leaked:
            t = m["t"] = self.nearest(m["x"], within=within, prefer="focus")
        if t is None:
            return
        dx = t.x - m["x"]
        if abs(dx) > reach * 0.6:
            m["x"] += math.copysign(min(abs(dx) - reach * 0.5, float(P.get("speed", 2.0)) * dt), dx)
        if abs(t.x - m["x"]) <= reach and m["cd"] <= 0:
            m["cd"] = every / self.tower_speed(home["tower"]) * self.aura_interval(home["tower"], m["x"], unit=m)
            self._strike_unit(m, t)

    def _strike_unit(self, m, t, relay_ctx=None):
        home = m.get("hive", m)
        P = home["P"]
        ctx = self.contact_ctx(self.attack_ctx(home, relay_ctx=relay_ctx), t.id, "relay" if relay_ctx is not None else "mini")
        self.first_contact(m, t, ctx)
        was_alive = t.alive
        m["n"] = m.get("n", 0) + 1
        if m["kind"] == "golem" and self.slam_due(P, m["n"]):
            native = [o for o in m["nat"] if o.family == "Damage"]
            self.ground_slam(P, m["x"], native + m["o"].slots.get("slam", []), ctx)
            if float(P.get("quake", 0)) > 0:
                self._quake_unit(m["x"], t, float(P["quake"]), native, ctx)
        else:
            self.run_event(m["nat"], t, t.x, ctx, carrier="entity_attack")
        if m["kind"] == "golem" and float(P.get("intercept", 0)) > 0 and t.alive:
            self.hold_enemy(t, float(P["intercept"]))
        if m["kind"] == "hive" and float(P.get("relay", 0)) > 0 and m["n"] == 1 and t.alive:
            others = [b for b in [home] + home.get("children", []) if b is not m]
            if others:
                self.stats["unit.hive.relay"] = self.stats.get("unit.hive.relay", 0) + 1
                self.run_event(m["nat"], t, t.x, self.attack_ctx(home, relay_ctx=relay_ctx), carrier="entity_attack")
        if m["kind"] == "hive" and float(P.get("brood", 0)) > 0 and was_alive and not t.alive and not m.get("offspring", False):
            home["extra"] = home.get("extra", 0) + 1
            self.stats["unit.hive.reproduce"] = self.stats.get("unit.hive.reproduce", 0) + 1
            self._add_beetle(home, offspring=True)

    def hold_enemy(self, t, dur: float):
        d = self.control_dur(t, dur * t.control_factor())
        if d > 0.0:
            t.stun_until = max(t.stun_until, self.t + d)
            t.st["slow|intercept"] = {"op": resolver.Op(uid="intercept", family="ApplyStatus", params={"status": "slow"}, rune="", grade=1, depth=0, abilities=[]), "pct": 0.3, "left": 1.0}
            self.stats["unit.golem.intercept"] = self.stats.get("unit.golem.intercept", 0) + 1

    @staticmethod
    def slam_due(params, attacks):
        every = int(params.get("slam_every", 0))
        return every > 0 and float(params.get("slam_r", 0.0)) > 0.0 and attacks % every == 0

    def ground_slam(self, params, pos, ops, ctx):
        self.stats["unit.golem.slam"] = self.stats.get("unit.golem.slam", 0) + 1
        duration = float(params.get("slam_stagger_dur", 0.0))
        for enemy in self.alive():
            if not enemy.alive or abs(enemy.x - pos) > float(params["slam_r"]):
                continue
            if params.get("slam_grounded_only", False) and getattr(enemy, "airborne", False):
                continue
            uid = self.next_hit_uid("slam", enemy.id)
            child = replace(ctx, hit_uid=uid, valid_hit_uid=uid)
            self.run_event(ops, enemy, enemy.x, child, carrier="impact_area")
            if duration > 0.0 and enemy.alive:
                stagger = self.control_dur(enemy, duration * enemy.control_factor())
                if stagger > 0.0:
                    enemy.stun_until = max(enemy.stun_until, self.t + stagger)
                    self.stats["stun.ground_slam"] = self.stats.get("stun.ground_slam", 0) + 1

    def _quake_unit(self, gx: float, t, length: float, native: list, ctx: Ctx):
        dir_x = 1.0 if t is not None and t.x >= gx else -1.0
        to_x = gx + dir_x * length
        min_x, max_x = min(gx, to_x), max(gx, to_x)
        self.stats["unit.golem.quake"] = self.stats.get("unit.golem.quake", 0) + 1
        for enemy in list(self.alive()):
            seg_dist = max(0.0, min_x - enemy.x, enemy.x - max_x)
            if seg_dist <= 0.4:
                self.run_event(native, enemy, enemy.x, ctx, carrier="impact_area")
                if enemy.alive:
                    enemy.stun_until = max(enemy.stun_until, self.t + self.control_dur(enemy, 0.3 * enemy.control_factor()))

    def tower_speed(self, tower: int) -> float:
        return 1.0 + max((self.cadence_bonus(ramp) for (owner, _), ramp in self.cadence_ramps.items()
                          if owner == tower), default=0.0)

    def tick_rate(self, tower: int, op) -> float:
        return float(op.params.get("tick_rate", 1.0))

    def event_power(self, tower: int) -> float:
        return 1.0

    def aura_interval(self, tower: int, x: float, unit=None, tower_body=False) -> float:
        best = 1.0
        for a in self.auras:
            if a["tower"] != tower:
                continue
            anchor = a.get("anchor")
            if anchor is None:
                eligible = abs(x - a["pos"]) <= a["r"]
            elif anchor.get("fallback"):
                eligible = tower_body or (unit is None and abs(x - anchor["x"]) <= a["r"])
            else:
                eligible = not tower_body and self.anchor_live(tower, anchor) and abs(x - anchor["x"]) <= a["r"]
            if eligible:
                best = min(best, float(a["mult"]))
        return best

    def aura_power(self, e, tower: int) -> float:
        for a in self.auras:
            if not a.get("ally_only") and a["tower"] == tower and abs(e.x - a["pos"]) <= a["r"] and float(a["mult"]) > 0.0:
                return 1.0 / float(a["mult"])
        return 1.0

    def _imprint_amp(self, e: Enemy, tower: int) -> float:
        amp = 0.0
        for key, v in e.st.items():
            k_str = key if isinstance(key, str) else "|".join(str(x) for x in key)
            if not k_str.startswith(f"imprint|t{tower}|"):
                continue
            if v.get("stacks", 0) <= 0:
                continue
            amp += float(v["op"].params.get("amp", 0.0)) * float(int(v.get("stacks", 1)) - 1 + int(v.get("int", 1)) - 1)
        return amp

    def unit_near(self, tower: int, pos: float, within: float):
        best = None
        bd = within
        for m in self.minis:
            if m["tower"] != tower or not m.get("alive", True):
                continue
            d = abs(m["x"] - pos)
            if d <= bd:
                bd = d
                best = m
        for tw in self.towers:
            if tw.id == tower and tw.entity is not None and abs(tw.entity["x"] - pos) <= bd:
                best = {"native_tower": tw}
        return best

    def relay_attack(self, m, target, ctx=None):
        if "native_tower" in m:
            tower = m["native_tower"]
            child = (tower.root_ctx("relay") if ctx is None else self.child_ctx(ctx, ctx.gen + 1, 1.0))
            child = self.contact_ctx(child, target.id, "relay")
            self.run_event(tower.hit_ops, target, target.x, child, carrier="entity_attack")
        else:
            self._strike_unit(m, target, ctx)

    def guard_units(self, tower: int, pos: float, within: float, pct: float, dur: float, all_allies=False, reactions=()) -> bool:
        units = [unit for unit in self.owner_units(tower) if abs(unit["x"] - pos) <= within
                 and (all_allies or unit.get("kind") == "golem")]
        for unit in units:
            unit["guard"] = self.refresh_ward(unit.get("guard", {}), pct, dur)
            unit["guard"]["reactions"] = reactions
        return bool(units)

    def _guard(self, o, pos: float, ctx: Ctx):
        P = o.params
        pct, dur = float(P.get("pct", 0.0)), float(P.get("dur", 3.0))
        ally_only = bool(P.get("ally_only", False))
        if self.guard_units(ctx.tower, pos, float(P.get("range", 3.0)), pct, dur,
                            all_allies=ally_only, reactions=o.slots.get("defense", [])):
            self.stats["guard.unit"] = self.stats.get("guard.unit", 0) + 1
            return
        if any(tw.id == ctx.tower for tw in self.towers):
            self.tower_wards[ctx.tower] = self.refresh_ward(self.tower_wards.get(ctx.tower, {}), pct, dur)
            self.stats["guard.tower"] = self.stats.get("guard.tower", 0) + 1
        else:
            self.castle_ward.update(self.refresh_ward(self.castle_ward, pct, dur))
            self.stats["guard.castle"] = self.stats.get("guard.castle", 0) + 1

    def _link(self, e: Enemy, o, dealt: float, ctx: Ctx, effect=()):
        P = o.params if hasattr(o, "params") else o.get("params", {})
        uid = o.uid if hasattr(o, "uid") else o.get("uid", "")
        if str(uid) in ctx.lineage:
            return
        peer = str(P.get("status_peer", ""))
        best = None
        bk = (9, 1e9, 1 << 30)
        for n in self.alive():
            if n == e or n.leaked:
                continue
            d = abs(n.x - e.x)
            if d > float(P.get("range", 1.5)):
                continue
            linked = False
            for k in n.st:
                k_str = k if isinstance(k, str) else "|".join(str(x) for x in k)
                if (not peer or k_str.startswith(peer + "|")) and f"|t{ctx.tower}|" in k_str:
                    linked = True
                    break
            key = (0 if linked else 1, d, n.id)
            if key < bk:
                bk = key
                best = n
        if best is None:
            self.stats["link.no_target"] = self.stats.get("link.no_target", 0) + 1
            return
        lc = self.with_lineage(self.child_ctx(ctx, ctx.gen + 1, 1.0), str(uid))
        if dealt <= 0.0 and effect:
            copies = []
            for x in effect:
                c = copy.copy(x)
                c.slots = {}
                copies.append(c)
            self.stats["link.effect"] = self.stats.get("link.effect", 0) + 1
            self.apply_payload(copies, best, lc)
        else:
            amount = dealt * float(P.get("pct", 0.35)) * float(P.get("scale", 1.0))
            self.stats["link.reflect"] = self.stats.get("link.reflect", 0.0) + amount
            self.deal(best, amount, str(P.get("element", "blood")), lc)
        ls = o.slots.get("link", []) if hasattr(o, "slots") else o.get("slots", {}).get("link", [])
        if ls and best.alive:
            self.run_event(ls, best, best.x, lc)

    def apply_payload(self, payload, e: Enemy, ctx: Ctx, carried_status_ops=(), event_pos=None):
        has_positional = any(o.family in ALLY_PAYLOAD or (
            o.family == "CreateGroundField" and (o.params.get("delivery") == "event_position" or o.params.get("route_flow"))
        ) for o in payload)
        prior_kill = ctx.killed_target == e.id and any(o.family == "OnKill" for o in payload)
        if not e.alive and ctx.event_damage <= 0 and not has_positional and not prior_kill:
            return
        ctx.budget["left"] -= 1
        ctx = self.delivery_ctx(ctx, e)
        refract = self.retarget_interaction(payload, e, ctx)
        self.stats["applications"] += 1
        ctx.converters = [o for o in payload if o.family == "ManaSiphon"]

        applied = set(getattr(ctx, "event_statuses", set()))
        for o in payload:
            if o.family == "ApplyStatus":
                applied.add(str(o.uid))
        ctx.event_statuses = applied

        owns_queue = ctx.reaction_queue is None
        if owns_queue:
            ctx.reaction_queue = []
            ctx.conv = {"real": 0.0}

        before = self.stats["damage_capped"]
        was_alive = e.alive
        hit_mult = self.effects.hit_bonus(e, ctx) if any(o.family == "Damage" for o in payload) else 1.0

        after_ops = []
        route_power_base = ctx.power
        for o in payload:
            if ctx.route_carry_scale is not None:
                payload_node = str(o.params.get("pressure", {}).get("node", ""))
                same_node = bool(ctx.route_carry_node) and payload_node == ctx.route_carry_node
                ctx.power = route_power_base * (1.0 if same_node else ctx.route_carry_scale)
            positional = (o.family == "CreateGroundField" and (o.params.get("delivery") == "event_position" or o.params.get("route_flow")))
            if not e.alive and o.family not in ALLY_PAYLOAD and o.family not in ("ManaSiphon", "OnKill", "Link") and not positional:
                continue
            if self.shield_delivery(e, ctx) and o.family in ("ApplyStatus", "ForceMove"):
                self.stats["shield.blocked_status" if o.family == "ApplyStatus" else "shield.blocked_push"] = (
                    self.stats.get("shield.blocked_status" if o.family == "ApplyStatus" else "shield.blocked_push", 0) + 1
                )
                if o.family == "ApplyStatus":
                    self.stats["shield_blocked_statuses"] = self.stats.get("shield_blocked_statuses", 0) + 1
                continue
            self.effects.graft(o, e, ctx)
            fam = o.family
            if fam == "Damage":
                amt = float(o.params["amount"]) * ctx.power * hit_mult * self.pressure_hit(o, ctx) * self.fire_hit_mult(e, o.params["element"], ctx) * crit.hit_mult(self, o, ctx)
                self.deal(e, amt, o.params["element"], ctx, cause=o.uid,
                          armor_bypass=float(o.params.get("armor_bypass", 0.0)))
            elif fam == "ApplyStatus":
                self.apply_status(e, o, ctx)
            elif fam == "CreateGroundField":
                if o.params.get("route_flow"):
                    if not self.lineage_blocked(o, ctx):
                        self.make_field(event_pos if event_pos is not None else e.x, o, ctx)
                elif o.params.get("delivery") != "event_position":
                    self.make_field(e.x, o, ctx)
                elif positional:
                    if str(o.params.get("tick_slot", "")) == "trail" and e.alive:
                        self.grant_trailing(e, o, ctx)
                    else:
                        self.make_field(event_pos if event_pos is not None else e.x, o, ctx)
            elif fam == "ForceMove":
                self.push(e, o, ctx)
            elif fam == "OnDeath":
                self._watch_death(e, o, ctx)
            elif fam in ALLY_PAYLOAD:
                self.apply_ally_payload(o, event_pos if event_pos is not None else e.x, ctx, target=e)
            elif fam == "ThresholdCounter":
                self.threshold_counter(e, o, ctx)
            elif fam in ("OnKill", "Link"):
                after_ops.append(o)

        late = ctx.late_conv
        if late is not None and late.get("left", 0.0) > 0:
            sop = self.strongest_siphon(payload)
            if sop is not None:
                raw = late["left"] * float(sop.params["siphon"])
                self.diag["mana_raw"] += raw
                gained = self.mana_income(raw, mana_node_key(ctx.tower, sop.uid), sop.grade)
                self.stats["mana"] += gained
                self.stats["mana_siphon"] += gained
                self.stats["conv.hp"] = self.stats.get("conv.hp", 0.0) + late["left"]
                self.stats["conv.late"] = self.stats.get("conv.late", 0.0) + late["left"]
                late["left"] = 0.0

        dealt = self.stats["damage_capped"] - before
        # base mana on a damage-free host-carried effect event (mirrors combat.gd)
        if ctx.host_carry and dealt <= 0.0:
            bs = self.strongest_siphon(payload)
            if bs is not None:
                base = self.siphon_base(bs)
                if base > 0.0:
                    gained = self.mana_income(base, mana_node_key(ctx.tower, bs.uid), bs.grade)
                    self.stats["mana"] += gained
                    self.stats["mana_siphon"] += gained
                    self.stats["conv.base"] = self.stats.get("conv.base", 0.0) + base
        for o in after_ops:
            if self.lineage_blocked(o, ctx):
                continue
            if o.family == "OnKill" and (was_alive and not e.alive or prior_kill):
                self.on_kill(e, o, payload, ctx)
            elif o.family == "Link" and (dealt + float(ctx.event_damage) + float(getattr(ctx, "link_damage", 0.0))) > 0.0:
                self._link(e, o, dealt + float(ctx.event_damage) + float(getattr(ctx, "link_damage", 0.0)), ctx)
            elif o.family == "Link" and ctx.host_carry and ctx.carried:
                self._link(e, o, 0.0, ctx, ctx.carried)   # damage-free effect event: the bond passes on the effect

        if owns_queue:
            self.settle_reactions(ctx, dealt + ctx.event_damage, max(0.0, dealt - ctx.conv["real"]))

        if refract is not None:
            self.propagate(refract, [o for o in payload if o.family != "CreateGroundField"], e, e.x, ctx)

        if not ctx.artifact_event_owned:
            self.effects.flush(ctx)

    def retarget_states(self, carry, ctx):
        return [state for key, state in ctx.budget.get("interaction_retargets", {}).items() if any(o.family + ":" + o.params.get("element", "") == INTER[key]["on"] for o in carry)]

    def interaction_target(self, e, status):
        return self.t < e.frozen_until if status == "frozen" else e.has(status)

    def retarget_interaction(self, payload, e, ctx):
        for row in INTER.values():
            effect = row["effect"]
            if "retarget" not in effect or not any(o.family + ":" + o.params.get("element", "") == row["on"] for o in payload):
                continue
            cfg = effect["retarget"]
            state = ctx.budget.setdefault("interaction_retargets", {}).setdefault(row["id"], {"left": max(0, int(cfg["max_bounces"])), "visited": set(), "busy": False})
            state["visited"].add(e.id)
            if state["busy"] or state["left"] <= 0 or not self.interaction_target(e, row["if_target"]):
                return None
            return resolver.Op(uid="interaction:" + row["id"], rune="", grade=1, depth=0, abilities=[], family="ChainTransfer", params={"hops": state["left"], "power": min(1., max(0., float(cfg["power"]))), "interaction": row["id"], "range": max(0., float(cfg["range_tiles"]))}, slots={}, verb="kırılır")
        return None

    @staticmethod
    def siphon_base(op) -> float:
        g = SPEC["runes"].get("mana", {}).get("grades", {}).get(str(max(1, min(5, int(getattr(op, "grade", 1))))), {})
        return float(op.params.get("siphon", 0.0)) * float(g.get("hit", 0.0))

    @staticmethod
    def strongest_siphon(payload):
        return max((o for o in payload if o.family == "ManaSiphon"), key=lambda o: o.params["siphon"], default=None)

    def converter_load(self, src, grade):
        b = self._income.get(src)
        if b is None or b[0] != int(self.t):
            return 0.0
        cap = SPEC["runes"]["mana"]["grades"][str(max(1, min(5, grade)))]["income_cap"]
        return b[1] / cap

    def effect_event(self, ops, e, ctx, carry=()):
        if not ops:
            return
        child = Ctx(ctx.gen, ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult)
        child.carried = list(carry)
        child.lineage = set(ctx.lineage)            # the lineage guard survives an effect event (combat.gd child_ctx)
        child.hit_uid, child.valid_hit_uid = ctx.hit_uid, ctx.valid_hit_uid
        child.propagation_lineage = ctx.propagation_lineage
        if ctx.reaction_queue is not None:
            ctx.reaction_queue.append((ops, e, child))
        else:
            self.run_event(ops, e, e.x, child)

    def settle_reactions(self, ctx, damage, unconverted=0.0):
        pending = list(ctx.reaction_queue or [])
        if ctx.reaction_queue is not None:
            ctx.reaction_queue.clear()
        late = {"left": unconverted}
        for ops, e, child in pending:
            child.event_damage = damage
            child.late_conv = late
            self.run_event(ops, e, e.x, child)

    @staticmethod
    def phase_ops(ops, phase, before):
        return [o for o in ops if (o.params.get("event_phase") == phase) == before]

    def birth_pending(self, op, pos, ctx):
        ops = op.slots.get("birth", [])
        if not ops:
            return []
        delivery = op.params.get("birth_delivery", {})
        target = self.nearest(pos, within=delivery.get("radius", 0.3))
        if target is not None:
            self.stats["birth.delivered_at_birth"] += 1
            self.run_event(ops, target, target.x, ctx)
            return []
        if delivery.get("target_policy") == "first_contact":
            self.stats["birth.pending"] += 1
            return ops
        return []

    def first_contact(self, unit, target, ctx):
        if not unit.get("alive", True) or unit.get("left", 1.0) <= 0:
            unit["pending_birth"] = []
            return
        pending = unit.get("pending_birth", [])
        if not pending or target is None or not target.alive or target.leaked:
            return
        unit["pending_birth"] = []
        self.stats["birth.delivered_first_contact"] += 1
        self.run_event(pending, target, target.x, ctx)

    def mana_income(self, amount, src, grade):
        if amount <= 0:
            return 0.0
        cap = SPEC["runes"]["mana"]["grades"][str(max(1, min(5, grade)))].get("income_cap", 1e9)
        sec = int(self.t)
        b = self._income.get(src)
        if b is None or b[0] != sec:
            b = [sec, 0.0]
        gained = cap * (math.exp(-b[1] / cap) - math.exp(-(b[1] + amount) / cap))
        b[1] += amount
        self._income[src] = b
        def node_caps(node):
            out = [SPEC["runes"]["mana"]["grades"][str(node.grade)]["income_cap"]] if node.rune == "mana" else []
            return out + [c for kids in node.grafts.values() for kid in kids for c in node_caps(kid)]
        caps = [c for t in self.towers for c in node_caps(t.c.root)]
        strongest = max([cap] + caps)
        capacity = strongest * (max(sum(caps), strongest) / strongest) ** SPEC["economy"]["mana_income"]["global_cap_exponent"]
        if self._global_income[0] != sec:
            self._global_income = [sec, 0.0]
        used = self._global_income[1]
        gained = min(gained, max(0.0, capacity-used))
        self._global_income[1] += gained
        return gained

    # -- damage
    def deal(self, e: Enemy, amount, element, ctx: Ctx, cause="", armor_bypass=0.0):
        if not e.alive or amount <= 0:
            return
        amount *= self.consume_prime(e, element, ctx.tower)
        amount *= 1.0 - e.effective_armor() * (1.0 - min(1.0, max(0.0, armor_bypass)))
        amount *= 1.0 + max((v["pct"] for v in e.get("lit") if v.get("left", 1.0) > 0.0), default=0.0)
        if element == "electric" and e.has("wet"):
            amount *= INTER["wet_conducts"]["effect"]["damage_mult"]
        amount *= (1.0 + self._imprint_amp(e, ctx.tower))
        amount *= self.aura_power(e, ctx.tower)
        if element == "fire" and "burn.ash_crown" in self.spec_fx and self.in_field_kind(e, "ash_crown"):
            amount *= float(self.spec_fx["burn.ash_crown"].get("fire_taken", 1.1))    # UF07
            self.stats["burn.ash_crown.hit"] = self.stats.get("burn.ash_crown.hit", 0) + 1
        if ctx.tower is not None and ("chain.prefer_unhit" in self.spec_fx or "chain.track_load" in self.spec_fx):
            self.hit_memory.setdefault(ctx.tower, {})[e.id] = self.t
        s = self.stats

        if getattr(e, 'shield', 0.0) > 0:
            s["shield_hits"] = s.get("shield_hits", 0) + 1
            shield_dmg = min(amount, e.shield)
            s["shield_damage"] = s.get("shield_damage", 0.0) + shield_dmg
            e.shield -= shield_dmg
            if e.shield <= 0:
                if not getattr(e, 'shield_broken', False):
                    e.shield_broken = True
                    s["shield_breaks"] = s.get("shield_breaks", 0) + 1
                overflow = amount - shield_dmg
                if overflow > 0:
                    s["hp_hits"] = s.get("hp_hits", 0) + 1
                    real = min(overflow, e.hp)
                    s["damage"] += overflow
                    s["damage_capped"] += real
                    self.damage_real += real
                    self._resolve_mana_converters(e, real, ctx)
                    s["by_element"][element] = s["by_element"].get(element, 0) + overflow
                    s["by_tower"][ctx.tower] = s["by_tower"].get(ctx.tower, 0) + overflow
                    ck = cause.split(".")[-1] if cause else "?"
                    s["by_cause"][ck] = s["by_cause"].get(ck, 0) + overflow
                    s[f"dmg.{element}"] = s.get(f"dmg.{element}", 0.0) + overflow
                    self._harvest(e, real, ctx)
                    e.hp -= overflow
                    if e.hp <= 0:
                        self.kill(e, ctx)
            return

        s["hp_hits"] = s.get("hp_hits", 0) + 1
        real = min(amount, e.hp)
        s["damage"] += amount
        s["damage_capped"] += real
        self.damage_real += real
        self._resolve_mana_converters(e, real, ctx)
        s["by_element"][element] = s["by_element"].get(element, 0) + amount
        s["by_tower"][ctx.tower] = s["by_tower"].get(ctx.tower, 0) + amount
        ck = cause.split(".")[-1] if cause else "?"
        s["by_cause"][ck] = s["by_cause"].get(ck, 0) + amount
        s[f"dmg.{element}"] = s.get(f"dmg.{element}", 0.0) + amount
        self._harvest(e, real, ctx)
        e.hp -= amount
        if e.hp <= 0:
            self.kill(e, ctx)

    def _resolve_mana_converters(self, e: Enemy, real: float, ctx: Ctx):
        candidates = {}
        def candidate(op, owner, pct, why):
            src = mana_node_key(owner, op.uid)
            if src not in candidates or pct > candidates[src]["pct"]:
                candidates[src] = dict(op=op, owner=owner, pct=pct, why=why, src=src)
        for op in ctx.converters or ([ctx.converter] if ctx.converter is not None else []):
            candidate(op, ctx.tower, float(op.params["siphon"]), "mana_siphon")
        for v in e.get("mana_mark"):
            candidate(v["op"], v.get("tower", 0), float(v["op"].params["mark_pct"]), "mana_mark")
        best = None
        for v in candidates.values():
            v["load"] = self.converter_load(v["src"], v["op"].grade)
            if best is None or v["pct"] > best["pct"] + 1e-12 or (abs(v["pct"] - best["pct"]) <= 1e-12 and (v["load"], v["src"]) < (best["load"], best["src"])):
                best = v
        if best is not None:
            raw = real * best["pct"]
            self.diag["mana_raw"] += raw
            g = self.mana_income(raw, best["src"], best["op"].grade)
            self.stats["mana"] += g
            self.stats[best["why"]] = self.stats.get(best["why"], 0.0) + g
            if ctx.conv is not None:
                ctx.conv["real"] += real

    def _harvest(self, e: Enemy, real: float, ctx: Ctx):
        if real <= 0.0 or not e.has("harvest"):
            return
        self.harvest_next_damage(e, ctx)

    # -- death
    def kill(self, e: Enemy, ctx: Ctx):
        if not e.alive or e.leaked:
            return
        artifact_snapshot = self.effects.snapshot(e) if self.effects.has("E01") or self.effects.has("L05") else []
        e.alive = False
        self.forget_target(e)
        if e.kind == "mage" or e.aura:
            enemy_auras.on_mage_death(e, self.enemies)
        self.remove_enemy_from_fields(e, "died", event_budget=ctx.budget)
        self.stats["kills"] += 1
        self.stats["stones"] += 1
        self.stats["mana"] += SPEC["economy"]["mana_per_kill"]
        if self.t < e.frozen_until:
            self.stats["kill_frozen"] = self.stats.get("kill_frozen", 0) + 1
        if self.stats["first_kill"] is None:
            self.stats["first_kill"] = round(self.t, 2)

        death_budget = self.ctx_new(ctx.tower, 0).budget
        # frozen death shards (source authority: the freezing op must carry shards)
        if self.t < e.frozen_until and e.frozen_by is not None and float(e.frozen_by.params.get("shards", 0)) > 0:
            op = e.frozen_by
            self.stats["shards"] += 1
            subs = op.slots.get("shards", [])
            seek = any(s.family == "ChainTransfer" for s in subs)
            hit = {e.id}
            root = self.ctx_new(e.frozen_tower if e.frozen_tower is not None else ctx.tower, 0, death_budget)
            for i in range(int(op.params["shards"])):
                tgt = self.nearest(e.x, exclude=hit, within=1.5 if seek else 0.6)
                if tgt is None:
                    self.stats["shard_miss"] = self.stats.get("shard_miss", 0) + 1
                    continue
                hit.add(tgt.id)
                c = self.child_ctx(root, 1, 1.0)
                self.deal(tgt, float(op.params["shard_dmg"]), "ice", c, cause="shard")
                self.run_event(subs, tgt, tgt.x, c, carrier="retarget")
                self._hop("buz parçası " + ("hedef arayıp seker" if seek else "düşer"))

        # vNext death mechanics: contagion spread, crystal, death_watch
        crystal_best = None
        spreads = []
        watches = []
        for key, v in list(e.st.items()):
            if float(v.get("left", 0.0)) <= 0.0 or "op" not in v:
                continue
            k_str = key if isinstance(key, str) else "|".join(str(x) for x in key)
            s = k_str.split("|")[0]
            p = v["op"].params
            mark = (s == "mana_mark")
            owned = mark or self._attributed(k_str, v, ctx)
            if s == "death_watch":
                watches.append(v)
                continue
            if (int(p.get("contagion_n", 0)) > 0 or int(p.get("echo_n", 0)) > 0) and owned:
                spreads.append((k_str, v))
            if float(p.get("crystal_chance", 0.0)) > 0.0 and owned and (crystal_best is None or float(p["crystal_chance"]) > float(crystal_best["op"].params["crystal_chance"])):
                crystal_best = v

        if self.spec_fx:
            self.fire_death(e, ctx)
            self.poison_death(e)
        for key, value in spreads:
            self._spread_on_death(e, key, value, ctx)

        for v in watches:
            w = v["op"]
            self.stats["death_watch.trigger"] = self.stats.get("death_watch.trigger", 0) + 1
            wc = self.with_lineage(self.ctx_new(v["tower"], 0, death_budget, float(v.get("power", 1.0))), str(w.uid))
            self.run_event(w.slots.get("then", []), None, e.x, wc)

        if crystal_best is not None:
            ckey = f"{crystal_best['tower']}|{crystal_best['op'].params.get('node', crystal_best['op'].uid)}"
            chance = float(crystal_best["op"].params["crystal_chance"])
            self.crystal_acc[ckey] = self.crystal_acc.get(ckey, 0.0) + chance
            self.stats["crystal.chance"] = self.stats.get("crystal.chance", 0.0) + chance
            if self.crystal_acc[ckey] >= 1.0 - 1e-9:
                self.crystal_acc[ckey] -= 1.0
                self.stats["crystal.stone"] = self.stats.get("crystal.stone", 0) + 1
                self.stats["stones"] += 1
                subs2 = crystal_best["op"].slots.get("crystal", [])
                tgt2 = self.nearest(e.x, exclude={e.id}, within=1.0)
                if subs2 and tgt2 is not None:
                    self.run_event(subs2, tgt2, tgt2.x, self.child_ctx(self.ctx_new(crystal_best["tower"], 0), 1, 1.0))

        self.effects.death(e, artifact_snapshot, ctx)

    # -- statuses
    def freeze(self, e: Enemy, o, dur, ctx: Ctx, nova=False):
        if self.shield_delivery(e, ctx):
            return False
        immunity = float(SPEC.get("statuses", {}).get("cold", {}).get("reapply_immunity_s", 0.0))
        if immunity > 0 and e.frozen_by is not None and self.t < e.frozen_until + immunity:
            self.stats["freeze_immune"] = self.stats.get("freeze_immune", 0) + 1
            return False
        dur = self.control_dur(e, self.effects.duration(dur) * e.control_factor())
        if dur <= 0.0:
            return False
        e.frozen_until = max(e.frozen_until, self.t + dur)
        if self.artifacts or hasattr(e, "artifact_frozen_child"):
            e.artifact_frozen_child = ctx.artifact_child or o.params.get("artifact_child", False)
        e.frozen_by = o
        e.frozen_tower = ctx.tower
        self.stats["frozen"] += 1
        subs = o.slots.get("freeze", [])
        if subs and not nova:
            self.effect_event(subs, e, ctx, [o])
        return True

    def _echo_ops(self, ops: list) -> list:
        out = []
        for o in ops:
            if getattr(o, "depth", 0) > 0:
                out.append(o)
                out.append(o)
            else:
                c = copy.copy(o)
                c.slots = {k: self._echo_ops(v) for k, v in o.slots.items()}
                out.append(c)
        return out

    def _echo_grant(self, rec: dict, dur: float, trail: bool):
        until = self.t + dur
        if float(rec.get("echo_until", -1.0)) < self.t:
            rec["echo_until"] = until
            self.stats["echo.deferred_granted"] = self.stats.get("echo.deferred_granted", 0) + 1
        if trail and float(rec.get("echo_trail_until", -1.0)) < self.t:
            rec["echo_trail_until"] = until

    def _echo_take(self, rec: dict, key: str = "echo_until") -> bool:
        if key not in rec:
            return False
        ok = self.t <= float(rec[key]) + 1e-6
        del rec[key]
        self.stats["echo.deferred_used" if ok else "echo.deferred_expired"] = (
            self.stats.get("echo.deferred_used" if ok else "echo.deferred_expired", 0) + 1
        )
        return ok

    def tick_statuses(self, e: Enemy, dt: float):
        for key in list(e.st.keys()):
            if key not in e.st:
                continue
            v = e.st[key]
            k_str = key if isinstance(key, str) else "|".join(str(x) for x in key)
            s = k_str.split("|")[0]
            if s not in DOTS:
                v["left"] -= dt
            if s == "burn":
                bp = v["op"].params
                if float(bp.get("trail_dps", 0)) > 0 and self.t - float(v.get("last_drop_t", -1e9)) >= float(bp.get("trail_dur", 1.0)) * 0.5:
                    v["last_drop"] = e.x
                    v["last_drop_t"] = self.t
                    tr = float(bp["trail_r"])
                    if self.wide_trail.pop(v["tower"], False):      # F7 UF09 flame wave: this piece is wide
                        tr *= float(self.spec_fx.get("burn.flame_wave", {}).get("trail_radius", 1.5))
                        self.stats["burn.flame_wave.trail"] = self.stats.get("burn.flame_wave.trail", 0) + 1
                    self.add_field(Field(
                        e.x - 0.15, tr, float(bp["trail_dur"]),
                        [_dmg_op(float(bp["trail_dps"]), str(v.get("element", "fire")), "trail")],
                        v["op"].slots.get("trail", []), v["gen"], "fire_trail", v["tower"],
                        dur=float(bp["trail_dur"]), next_tick=self.t + 0.3, **self.field_event_data(v["op"])
                    ), "burn")
            elif s == "trailing":
                if self.t - float(v.get("last_drop_t", -1e9)) >= float(v["op"].params.get("dur", 1.0)) * 0.5:
                    self.trailing_drop(e, v)
            if s in TIME_DOTS and int(v.get("stacks", 0)) > 0:
                rate = self.tick_rate(int(v["tower"]), v["op"])
                v["next"] *= float(v.get("rate", rate)) / rate
                v["rate"] = rate
                if v["op"].params.get("cadence_ramp"):
                    prior = self.dot_cadence(v)
                    v["cadence_age"] = v.get("cadence_age", 0.0) + dt
                    v["next"] *= prior / self.dot_cadence(v)
                v["next"] -= dt
                guard = 0
                while v["next"] <= 1e-9 and int(v.get("stacks", 0)) > 0 and guard < 64:
                    guard += 1
                    v["next"] += self.dot_interval(v)
                    self._dot_tick(e, key, v)
                    if not e.alive:
                        return
                    if self.dot_interval(v) >= 1.0 - 1e-9 and rate == 1.0:
                        break
            if s in DOTS and key in e.st:
                kept = []
                kept_m = []
                ms = crit.stack_mults(v)
                for i, x in enumerate(v.get("stack_left", [])):
                    if float(x) - dt > 1e-6:
                        kept.append(float(x) - dt)
                        kept_m.append(ms[i])
                if not kept:
                    v["left"] = 0.0
                else:
                    v["stack_left"] = kept
                    v["stack_mult"] = kept_m
                    v["stacks"] = len(kept)
                    v["left"] = self._max_left(v)
            if (v["left"] <= 0.0 or (s in DOTS and int(v.get("stacks", 0)) <= 0)) and key in e.st:
                if k_str.startswith("mana_mark|"):
                    self.marks_live -= 1
                self.effects.expiring(e, key, v)
                del e.st[key]

    def _dot_tick(self, e: Enemy, key: str, v: dict):
        k_str = key if isinstance(key, str) else "|".join(str(x) for x in key)
        s = k_str.split("|")[0]
        self.stats["tick." + s] = self.stats.get("tick." + s, 0) + 1
        if s == "burn":
            e.burn_seen = self.t           # F7 UF05: when this enemy last burned
        v["ticks"] = int(v.get("ticks", 0)) + 1
        op = v["op"]
        p = op.params
        root = self.contact_ctx(self.ctx_new(int(v["tower"]), int(v["gen"]), None,
                                             self.event_power(int(v["tower"]))), e.id, "tick")
        root.carried = [op]
        root.source_effect = k_str
        root.source_target_id = int(e.id)
        root.propagation_lineage = v.get("propagation_lineage", frozenset())
        root.lineage.update(root.propagation_lineage)
        root.reaction_queue = []
        root.conv = {"real": 0.0}
        root.converters = [o for o in op.slots.get("tick", []) if o.family == "ManaSiphon"]
        subs = op.slots.get("tick", [])
        if self._echo_take(v) and subs:
            subs = self._echo_ops(subs)
        if s == "poison" and subs and "poison.clock" in self.spec_fx:
            pc = self.spec_fx["poison.clock"]
            if self.t < getattr(e, "poison_clock_until", -1.0):        # F7 UP09: once per target per cd_s, ×power
                subs = []
                self.stats["poison.clock.skipped"] = self.stats.get("poison.clock.skipped", 0) + 1
            else:
                e.poison_clock_until = self.t + float(pc.get("cd_s", 0.5))
                root.power = float(root.power) * float(pc.get("power", 1.2))
                self.stats["poison.clock"] = self.stats.get("poison.clock", 0) + 1
        pre = self.phase_ops(subs, "pre_tick_damage", True)
        post = self.phase_ops(subs, "pre_tick_damage", False)
        real0 = self.stats["damage_capped"]
        if pre:
            self.stats["phase.pre_tick_damage"] = self.stats.get("phase.pre_tick_damage", 0) + len(pre)
            self.run_event(pre, e, e.x, root)
        stacks = self.effects.effective(e, int(v["stacks"]), self.dot_max_stacks(p) + (self.effects.param("L01", "poison_cap_bonus", 0) if s == "poison" else 0))
        dmg = float(v["dps"]) * float(stacks) * (1.0 + float(p.get("int_step", 0.25)) * (int(v.get("int", 1)) - 1))
        if s == "poison" and "poison.plague" in self.spec_fx:
            dmg *= float(self.spec_fx["poison.plague"].get("tick_mult", 0.8))     # F7 UP10
        cm = crit.stack_mean(v)                                               # ST3: stored per-stack crit, no roll
        if cm != 1.0:
            dmg *= cm
            self.stats["crit.dot_tick"] = self.stats.get("crit.dot_tick", 0) + 1
        tick_alive = e.alive
        root.replay_payload = []
        if dmg > 0.0:
            amount = dmg * self.pressure_hit(op, root)
            bypass = float(p.get("armor_bypass", 0.0))
            self.deal(e, amount, str(v["element"]), root, cause=f"{s}_tick", armor_bypass=bypass)
            if tick_alive and root.power > 0:
                replay = _dmg_op(amount / root.power, str(v["element"]), f"{s}_tick")
                replay.params["armor_bypass"] = bypass
                root.replay_payload.append(replay)
        if tick_alive and not e.alive:
            root.killed_target = e.id
        root.link_damage = self.stats["damage_capped"] - real0
        if post and (e.alive or tick_alive):   # G3: a lethal tick still runs its spreaders (mirrors combat.gd)
            self.run_event(post, e, e.x, root)
        dealt = self.stats["damage_capped"] - real0
        self.settle_reactions(root, dealt, max(0.0, dealt - float(root.conv["real"])))
        if e.alive and key in e.st:
            self._dot_intensify(e, v, root)

    # -- movement
    def move(self, e: Enemy, dist, forced: bool, ctx=None):
        start = e.x
        e.x += dist if not forced else -dist
        travel = abs(e.x - start)
        if not forced:
            sim_routes.regenerate(self, e, max(0.0, e.x - start))
        dist = travel
        if self.intercept_wards:
            self.intercept_entry(e)
        event_budget = ctx.budget if ctx is not None else self._field_budget if self._field_budget is not None else {"left": UNLIMITED}
        for f in list(self.fields):
            self.sync_field(f, "pushed_out" if forced else "walked_out", event_budget=event_budget, moved_enemy=e)
        for key, v in list(e.st.items()):
            k_str = key if isinstance(key, str) else "|".join(str(x) for x in key)
            s = k_str.split("|")[0]
            if s == "bleed" and e.alive:
                p = v["op"].params
                c = self.ctx_new(int(v["tower"]), int(v["gen"]), None, self.event_power(int(v["tower"])))
                if forced and ctx is not None:
                    c.lineage.update(ctx.lineage)
                    c.propagation_lineage = ctx.propagation_lineage
                    c.delivery = ctx.delivery
                    c.hit_uid, c.valid_hit_uid = ctx.hit_uid, ctx.valid_hit_uid
                c.source_effect = k_str
                c.propagation_lineage = c.propagation_lineage | v.get("propagation_lineage", frozenset())
                c.lineage.update(c.propagation_lineage)
                rate = self.tick_rate(int(v["tower"]), v["op"])
                stacks = int(v["stacks"])
                dmg = float(v["per_tile"]) * rate * dist * stacks * (1.0 + float(p.get("int_step", 0.25)) * (self.effects.effective(e, int(v["int"]), int(p.get("max_int", 1))) - 1))
                self.stats["bleed_forced" if forced else "bleed_walk"] += dmg
                before = self.stats["damage_capped"]
                self.deal(e, dmg * self.pressure_hit(v["op"], c), str(v["element"]), c, cause="bleed_move")
                if float(p.get("link_pct", 0.0)) > 0.0 and self.stats["damage_capped"] > before:
                    self._link(e, resolver.Op(uid=str(v["op"].uid) + ".link", family="Link", params={"pct": float(p["link_pct"]), "range": float(p.get("link_range", 1.5)), "element": str(v["element"]), "status_peer": "bleed"}, rune="", grade=1, depth=0, abilities=[]), self.stats["damage_capped"] - before, c)
                v["acc"] += dist * rate
                while v["acc"] >= 1.0 and e.alive and key in e.st:
                    self.stats["tick.bleed"] = self.stats.get("tick.bleed", 0) + 1
                    v["acc"] -= 1.0
                    subs = v["op"].slots.get("move", [])
                    if self._echo_take(v) and subs:
                        subs = self._echo_ops(subs)
                    if subs:
                        mc = copy.copy(c)
                        mc.carried = [v["op"]]          # host carry: a bleed step spreads the bleed
                        self.run_event(subs, e, e.x, mc)
                    self._dot_intensify(e, v, c)
            elif s == "burn" and e.alive and not forced:
                bp = v["op"].params
                if float(bp.get("trail_dps", 0)) > 0 and abs(e.x - float(v["last_drop"])) >= float(bp.get("trail_r", 0.35)):
                    v["last_drop"] = e.x
                    v["last_drop_t"] = self.t
                    tr = float(bp["trail_r"])
                    if self.wide_trail.pop(v["tower"], False):      # F7 UF09 flame wave: this piece is wide
                        tr *= float(self.spec_fx.get("burn.flame_wave", {}).get("trail_radius", 1.5))
                        self.stats["burn.flame_wave.trail"] = self.stats.get("burn.flame_wave.trail", 0) + 1
                    self.add_field(Field(
                        e.x - 0.15, tr, float(bp["trail_dur"]),
                        [_dmg_op(float(bp["trail_dps"]), str(v.get("element", "fire")), "trail")],
                        v["op"].slots.get("trail", []), v["gen"], "fire_trail", v["tower"],
                        dur=float(bp["trail_dur"]), next_tick=self.t + 0.3, **self.field_event_data(v["op"])
                    ), "burn", event_budget=event_budget)
            elif s == "trailing" and e.alive and not forced:
                if abs(e.x - float(v["last_drop"])) >= float(v["op"].params["r"]):
                    self.trailing_drop(e, v)
            if key in e.st and s in DOTS and float(v["op"].params.get("wound_ext", 0.0)) > 0.0 and not forced:
                v["wacc"] = float(v.get("wacc", 0.0)) + dist
                while float(v["wacc"]) >= 1.0:
                    v["wacc"] -= 1.0
                    for i in range(len(v["stack_left"])):
                        v["stack_left"][i] += float(v["op"].params["wound_ext"])
                    v["left"] = self._max_left(v)
                    self.stats["wound.extend"] = self.stats.get("wound.extend", 0) + 1
                    ws = v["op"].slots.get("wound", [])
                    if ws:
                        self.run_event(ws, e, e.x, self.ctx_new(int(v["tower"]), int(v["gen"])))

    def push(self, e: Enemy, o, ctx: Ctx):
        if self.shield_delivery(e, ctx):
            return
        subs = o.slots.get("push", [])
        pre = self.phase_ops(subs, "before_force_move", True)
        if pre:
            self.stats["phase.before_force_move"] += len(pre)
            self.run_event(pre, e, e.x, self.host_ctx(ctx, o))   # host carry + lineage, as combat.gd
        if not e.alive:
            return
        d = float(o.params["dist"]) * min(1.0, ctx.power) * e.control_factor()
        if e.has("burn"):
            d *= INTER["burning_push"]["effect"]["dist_mult"]
        if self.t < e.frozen_until:
            d *= INTER["frozen_pushed_short"]["effect"]["dist_mult"]
        self.stats["push.with_bleed" if e.has("bleed") else "push.without_bleed"] += 1
        self.stats["pushed_tiles"] += d
        self.move(e, d, forced=True, ctx=ctx)
        post = self.phase_ops(subs, "before_force_move", False)
        if post and e.alive:
            self.run_event(post, e, e.x, self.host_ctx(ctx, o), carrier="forced_move")

    # -- fields
    @staticmethod
    def field_event_data(o):
        event_ops, event_meta, event_entries = {}, {}, {}
        for slot, children in o.slots.items():
            carrier = o.slot_meta.get(slot, {}).get("carrier", slot)
            if carrier in ("field_enter", "field_exit"):
                event_ops.setdefault(carrier, []).extend(children)
                event_meta[carrier] = o.slot_meta.get(slot, {})
                event_entries.setdefault(carrier, []).append({"ops":children, "meta":o.slot_meta.get(slot, {})})
        return dict(event_ops=event_ops, event_meta=event_meta, event_entries=event_entries)

    def grant_trailing(self, e: Enemy, o, ctx: Ctx):
        if self.shield_delivery(e, ctx):
            self.stats["shield.blocked_status"] = self.stats.get("shield.blocked_status", 0) + 1
            self.stats["shield_blocked_statuses"] = self.stats.get("shield_blocked_statuses", 0) + 1
            return
        key = f"trailing|t{ctx.tower}|{o.uid}"
        dur = self.effects.duration(float(o.params.get("dur", 1.0)))
        cur = e.st.get(key)
        if cur:
            cur["left"] = max(cur["left"], dur)
        else:
            e.st[key] = {"op": o, "left": dur, "last_drop": e.x, "last_drop_t": self.t,
                         "tower": ctx.tower, "gen": ctx.gen, "power": ctx.power}
        self.make_field(e.x, o, ctx)

    def trailing_drop(self, e: Enemy, v: dict):
        v["last_drop"] = e.x
        v["last_drop_t"] = self.t
        self.make_field(e.x, v["op"], self.ctx_new(v["tower"], v["gen"], power=v["power"]))

    def make_field(self, x, o, ctx: Ctx):
        if o.params.get("route_flow"):
            return sim_routes.make_field(self, x, o, ctx, Field)
        p = o.params
        nat = [_inline_op(n, o) for n in p.get("native", [])]
        tick_slot = p.get("tick_slot", "field")
        subs = [] if o.slot_meta.get(tick_slot, {}).get("carrier") in ("field_enter", "field_exit") else o.slots.get(tick_slot, [])
        interval = float(p.get("tick_interval", REF["field_tick_s"]))
        self.add_field(Field(
            x, float(p["r"]), float(p["dur"]), nat, subs, ctx.gen, p["kind"], ctx.tower,
            dur=float(p["dur"]), next_tick=self.t + interval, tick_interval=interval, power=ctx.power,
            picked=(p.get("delivery") == "event_position"), source_uid=o.uid,
            artifact_child=ctx.artifact_child, artifact_status_mult=ctx.artifact_status_mult,
            **self.field_event_data(o)
        ), "hit", event_budget=ctx.budget)

    def add_field(self, f: Field, origin: str, event_budget=None):
        self.effects.prepare_field(f)
        if f.route_flow is not None:
            f.anchor_s = f.x
            f.anchor_cell = math.floor(f.x + 0.5)
            f.route_expires_at = self.t + f.left
            if f.next_tick <= self.t + 1e-9:
                f.next_tick = self.t + f.tick_interval
        for existing in self.fields:
            if (existing.x, existing.tower, existing.kind, existing.source_uid, existing.artifact_child) == (f.x, f.tower, f.kind, f.source_uid, f.artifact_child):
                existing.left = max(existing.left, f.left)
                existing.duration = max(existing.duration, f.duration)
                return
        self._field_seq += 1
        f.instance_id = self._field_seq
        self.fields.append(f)
        self.sync_field(f, event_budget=event_budget)
        self.effects.extend_field(f, origin, event_budget)
        self.stats["fields"][f.kind] = self.stats["fields"].get(f.kind, 0) + 1
        self.stats["fields_from"][origin] = self.stats["fields_from"].get(origin, 0) + 1

    def field_transition(self, f, e, entering, reason, budget=None):
        if entering:
            f.members[e.id] = e
            f.admitted[e.id] = self.t + 1e-9 >= f.reentry_until.get(e.id, -1)
            if f.admitted[e.id]:
                f.reentry_until[e.id] = self.t + float(BUD.get("field_reentry_icd_s", 1.0))
        else:
            f.members.pop(e.id, None)
        carrier = "field_enter" if entering else "field_exit"
        count_key = carrier if entering else "field_exit." + reason
        self.field_event_counts[count_key] = self.field_event_counts.get(count_key, 0) + 1
        self.field_events.append({"field": f.instance_id, "enemy": e.id, "carrier": carrier,
                                  "reason": reason, "time": self.t})
        admitted = f.admitted.get(e.id, True) if entering else f.admitted.pop(e.id, True)
        if not admitted:
            return
        if self._route_defer_level:
            self._route_field_transitions.append((f, e, entering, reason, budget))
            return
        self.deliver_field_transition(f, e, entering, reason, budget)

    def deliver_field_transition(self, f, e, entering, reason, budget=None):
        carrier = "field_enter" if entering else "field_exit"
        entries = f.event_entries.get(carrier, [{"ops":f.event_ops.get(carrier, []),
                                                  "meta":f.event_meta.get(carrier, {})}])
        config = SPEC.get("field_events", {})
        previous_budget = self._field_budget
        self._field_budget = previous_budget if previous_budget is not None else budget if budget is not None else {"left": UNLIMITED}
        try:
            uid = self.next_hit_uid(carrier, e.id)
            for entry in entries:
                ops, meta = entry["ops"], entry["meta"]
                if not entering and reason not in meta.get("exit_reasons", config.get("default_exit_reasons", ["walked_out", "pushed_out", "field_expired"])):
                    continue
                if not ops:
                    continue
                terminal = reason in ("died", "leaked", "despawned")
                if terminal or not e.alive or e.leaked:
                    if not meta.get("allow_dead", config.get("allow_dead", False)):
                        continue
                    target = e if not e.alive else None
                else:
                    target = e
                self.run_event(ops, target, e.x, Ctx(f.gen + 1, self._field_budget,
                               power=f.power, tower=f.tower, tag=carrier, artifact_child=f.artifact_child,
                               artifact_status_mult=f.artifact_status_mult, hit_uid=uid, valid_hit_uid=uid), carrier=carrier)
        finally:
            self._field_budget = previous_budget

    @staticmethod
    def field_contains(f, e):
        return sim_routes.field_contains(f, e) if f.route_flow is not None else abs(e.x - f.x) <= f.r

    def move_route(self, e, delta, ctx):
        return sim_routes.move_route(self, e, delta, ctx)

    def sync_field(self, f, reason="walked_out", event_budget=None, moved_enemy=None):
        if f not in self.fields:
            return
        budget = event_budget if event_budget is not None else {"left": UNLIMITED}
        if moved_enemy is None:
            for eid, deadline in list(f.reentry_until.items()):
                if eid not in f.members and deadline <= self.t + 1e-9:
                    f.reentry_until.pop(eid, None)
            current = {e.id: e for e in self.alive() if self.field_contains(f, e)}
            previous = list(f.members.items())
        else:
            e = moved_enemy
            current = {e.id:e} if e.alive and not e.leaked and self.field_contains(f, e) else {}
            previous = [(e.id, e)] if e.id in f.members else []
        for eid, e in previous:
            if eid not in current:
                why = "despawned" if moved_enemy is None and e not in self.enemies else "died" if not e.alive else "leaked" if e.leaked else reason
                self.field_transition(f, e, False, why, budget)
                if why in ("died", "leaked", "despawned"):
                    f.reentry_until.pop(e.id, None)
                    f.admitted.pop(e.id, None)
        for eid, e in current.items():
            if f not in self.fields:
                break
            if eid not in f.members and e.alive and not e.leaked and (moved_enemy is not None or e in self.enemies) and self.field_contains(f, e):
                self.field_transition(f, e, True, "entered", budget)

    def remove_enemy_from_fields(self, e, reason="despawned", event_budget=None):
        budget = self._field_budget if self._field_budget is not None else event_budget if event_budget is not None else {"left": UNLIMITED}
        for f in list(self.fields):
            if e.id in f.members:
                self.field_transition(f, e, False, reason, budget)
            if reason in ("died", "leaked", "despawned"):
                f.reentry_until.pop(e.id, None)
                f.admitted.pop(e.id, None)

    def remove_field(self, f, reason="despawned", event_budget=None):
        if f not in self.fields:
            return
        self.fields.remove(f)
        budget = event_budget if event_budget is not None else {"left": UNLIMITED}
        for e in list(f.members.values()):
            self.field_transition(f, e, False, reason, budget)
        f.reentry_until.clear()
        f.admitted.clear()

    # -- propagators
    def _every_due(self, p, target, ctx: Ctx) -> bool:
        n = int(p.params.get("every", 0))
        if n <= 1:
            return True
        key = f"{ctx.tower}|{p.uid}"
        if str(p.params.get("every_scope", "node")) == "target" and target is not None:
            if not target.alive or target.leaked:
                return False
            key += f"|{target.id}"
            self._target_every_keys.setdefault(target.id, set()).add(key)
        if ctx.valid_hit_uid:
            seen = self._every_contacts.setdefault(key, set())
            if ctx.valid_hit_uid in seen:
                return False
            seen.add(ctx.valid_hit_uid)
        self.counters[key] = self.counters.get(key, 0) + 1
        if self.counters[key] % n != 0:
            self.stats["every.wait"] = self.stats.get("every.wait", 0) + 1
            return False
        self.stats["every.fire"] = self.stats.get("every.fire", 0) + 1
        return True

    def _slot_children(self, p) -> list:
        out = []
        for slot, children in p.slots.items():
            if slot in ("attack", "impact", "then", "incoming"):
                continue
            out.extend(children)
        return out

    def _natives(self, p) -> list:
        out = []
        for i, n in enumerate(p.params.get("native", [])):
            params = dict(n)
            fam = params.pop("family")
            if "pressure" in p.params:
                params["pressure"] = p.params["pressure"]
            out.append(resolver.Op(
                uid=f"{p.uid}.native{i}",
                family=fam,
                params=params,
                slots={},
                depth=p.depth,
                rune=p.rune,
                grade=p.grade,
                abilities=getattr(p, "abilities", [])
            ))
        return out

    def _deliver_natives(self, natives, n, ctx: Ctx):
        if not natives or n is None or not n.alive:
            return
        child = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power))
        child.hit_uid, child.valid_hit_uid = ctx.hit_uid, ctx.valid_hit_uid
        self.apply_payload(natives, n, child)

    def _status_copies(self, carry: list, dur_mult: float, fallback: str, p, host_carry=False) -> list:
        out = []
        for o in carry:
            if o.family != "ApplyStatus":
                continue
            c = copy.copy(o)
            c.params = dict(o.params)
            if "dur" in c.params:
                c.params["dur"] = float(c.params["dur"]) * dur_mult
            c.slots = {}
            out.append(c)
        if fallback == "slow" and (not out or (host_carry and not any(str(x.params.get("status", "")) == "slow" for x in out))):
            out.append(resolver.Op(
                uid=f"{p.uid}.chill",
                family="ApplyStatus",
                params={"status": "slow", "pct": 0.3, "dur": 1.5},
                slots={},
                depth=p.depth,
                rune=p.rune,
                grade=p.grade,
                abilities=getattr(p, "abilities", [])
            ))
        return out

    def _carry_element(self, carry: list, natives: list = ()) -> str:
        for o in list(natives) + list(carry):
            if o.family == "Damage":
                return o.params.get("element", "arcane")
        for o in carry:
            if o.family == "ApplyStatus":
                return {"burn": "fire", "poison": "poison", "slow": "ice", "cold": "ice", "bleed": "blood", "wet": "water"}.get(
                    o.params.get("status"), str(o.params.get("element", "arcane"))
                )
        return "electric"

    def _event_dir(self, ctx: Ctx, target, pos: float) -> float:
        if abs(getattr(ctx, "dir", 0.0)) > 0.01:
            return 1.0 if ctx.dir > 0 else -1.0
        for tw in self.towers:
            if tw.id == ctx.tower:
                at = target.x if target is not None else pos
                dd = at - tw.x
                if abs(dd) > 0.01:
                    return 1.0 if dd > 0 else -1.0
        return 1.0

    def _fragment_target(self, pos: float, visited: set, i: int, n: int, radial: bool):
        return self.nearest(pos, exclude=visited, within=1.0, prefer="focus")

    def _meteor_fall(self, p, natives: list, target, pos: float, ctx: Ctx):
        P = p.params
        impact = p.slots.get("impact", [])
        tw = ctx.tower
        epoch = self.mini_owner_epochs.setdefault(tw, 0)
        mc = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)))
        n_meteors = int(P.get("n", 1))
        spread = float(P.get("spread", 0.0))
        r = 0.45
        delay = float(P.get("delay", 0.5)) + self.late_graft(p, mc)
        # aim where the target will be when the meteor lands (same 0.9 lead as a native meteor call)
        base = target.x + self.cur_speed(target) * delay * 0.9 if target is not None and target.alive else pos

        for i in range(n_meteors):
            off = (1.0 if i % 2 == 0 else -1.0) * spread * (0.5 if n_meteors <= 2 else (0.5 + 0.5 * (i // 2)))
            at = base + off
            self.stats["meteor.graft.scheduled"] = self.stats.get("meteor.graft.scheduled", 0) + 1
            self.pressure_count(p, ctx, self.area_targets_now(r))
            def on_land(at=at, epoch=epoch, tw=tw, impact=impact, mc=mc, r=r):
                if self.mini_owner_epochs.get(tw, 0) != epoch:
                    self.stats["meteor.graft.cancelled"] = self.stats.get("meteor.graft.cancelled", 0) + 1
                    return
                victim = self.nearest(at, within=r)
                if victim is not None:
                    self.stats["meteor.graft.impact"] = self.stats.get("meteor.graft.impact", 0) + 1
                else:
                    self.stats["meteor.graft.miss"] = self.stats.get("meteor.graft.miss", 0) + 1
                lc = self.contact_ctx(mc, victim.id if victim is not None else -1, "meteor")
                lc.pressure_counted = True
                self.run_event(impact, victim, at, lc, carrier="impact_hit")
            self.later(delay, on_land)

    def propagate(self, p, carry, target, pos, ctx: Ctx):
        fam, P = p.family, p.params
        if not self._every_due(p, target, ctx):
            return
        self.stats[f"prop.{fam}.run"] = self.stats.get(f"prop.{fam}.run", 0) + 1
        scale = float(P.get("scale", 1.0))
        ctx = self.with_lineage(copy.copy(ctx), str(p.uid))
        if ctx.source_effect or fam in V4_WAVES or fam in ("PathGather", "PathStream") or (fam == "AreaImpact" and P.get("shape")):
            ctx.propagation_lineage = ctx.propagation_lineage | {p.uid}
        visited = {target.id} if target is not None else set()
        reaction = ctx.budget.get("interaction_retargets", {}).get(P.get("interaction"))
        if reaction is not None:
            visited = reaction["visited"]
            reaction["busy"] = True
        if fam == "Pierce":
            for state in self.retarget_states(carry, ctx):
                visited.update(state["visited"])

        natives = self._natives(p)
        subs = self._slot_children(p)
        deferred = []
        el = self._carry_element(carry, natives)

        def sub(ops, n, c):
            if ops:
                deferred.append((ops, n, c))

        def transfer(carry_ops, ops, n, c, apply_carry=True, prior_kill=False, native_ctx=None):
            pre = self.gate(self.phase_ops(ops, "pre_damage", True), c)
            post = self.phase_ops(ops, "pre_damage", False)
            merged, i, j = [], 0, 0
            src = carry_ops if apply_carry else []     # UE08 seal: slot grafts only (the payload already landed)
            while i < len(src) or j < len(pre):
                if j >= len(pre) or (i < len(src) and src[i].params.get("event_order", 1050) <= pre[j].params.get("event_order", 1050)):
                    merged.append(src[i])
                    i += 1
                else:
                    merged.append(pre[j])
                    j += 1
            was_alive = n.alive
            real0 = self.stats["damage_capped"]
            if merged:
                self.apply_payload(merged, n, c)
            if native_ctx is not None:
                self._deliver_natives(natives, n, replace(native_ctx, hit_uid=c.hit_uid, valid_hit_uid=c.valid_hit_uid))
            killed = prior_kill or (was_alive and not n.alive)
            cc = copy.copy(c)
            cc.carried = carry_ops
            dealt_here = self.stats["damage_capped"] - real0
            if dealt_here > 0.0:
                cc.link_damage = dealt_here
            cc.killed_target = n.id if killed else -1
            sub(post, n, cc)
            return killed

        if fam == "PathGather":
            sim_routes.gather(self, p, carry, target, pos, ctx)
        elif fam == "PathStream":
            sim_routes.stream(self, p, carry, target, pos, ctx)
        elif fam == "InvokeNativeAttack":
            self.stats["native_attack.invoke"] = self.stats.get("native_attack.invoke", 0) + 1
            native = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power))
            self.run_event(p.slots.get("attack", []), target, pos, native)
        elif fam == "ExpandingRing":
            sim_geometry.expanding_ring(self, p, P, carry, target, pos, ctx, natives, subs, el, scale)
        elif fam == "TravelingWave":
            sim_geometry.traveling_wave(self, p, P, carry, target, pos, ctx, natives, subs, el, scale)
        elif fam == "ScatteredImpacts":
            sim_geometry.scattered_impacts(self, p, P, carry, target, pos, ctx, natives, subs, el, scale)
        elif fam == "ChainTransfer":
            cur = target
            m = self.chain_mods(ctx.tower if reaction is None else None)
            hops = int(P.get("hops", 1))
            if hops > 0 and m["hops_add"]:
                hops = max(m["min_hops"], hops + m["hops_add"])
            base = float(P.get("power", 1.0))
            if m["power_mult"] != 1.0 or m["power_add"] != 0.0:
                base = min(1.0, max(0.0, base * m["power_mult"] + m["power_add"]))   # UE06 / UE07 (cap 1.0)
            state = {}
            for k in range(1, hops + 1):
                if cur is None:
                    break
                if reaction is not None and (reaction["left"] <= 0 or not self.interaction_target(cur, INTER[P["interaction"]]["if_target"])):
                    break
                for retarget in self.retarget_states(carry, ctx):
                    visited.update(retarget["visited"])
                rng = float(P.get("range", BUD.get("chain_range_tiles", 1.5))) * (float(INTER["wet_conducts"]["effect"]["chain_range_mult"]) if cur.has("wet") else 1.0)
                if reaction is not None:
                    rng = float(P.get("range", 1.5))
                if reaction is None:
                    n = self.chain_pick(cur, visited, rng, ("conductive", "wet", "focus"), m, k, ctx.tower, state)
                else:
                    n = self.nearest(cur.x, exclude=visited, within=rng, prefer=None)
                if n is None:
                    self.stats["prop.ChainTransfer.no_target"] = self.stats.get("prop.ChainTransfer.no_target", 0) + 1
                    break
                if reaction is not None:
                    reaction["left"] -= 1
                    self.stats["interaction." + str(P["interaction"]) + ".bounce"] = self.stats.get("interaction." + str(P["interaction"]) + ".bounce", 0) + 1
                self.stats["prop.ChainTransfer.hit"] = self.stats.get("prop.ChainTransfer.hit", 0) + 1
                visited.add(n.id)
                hop = base ** k * (m["first"] if k == 1 else 1.0) * ((1.0 - m["decay"]) ** (k - 2) if k > 2 else 1.0)
                c = self.contact_ctx(self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * scale * hop), n.id, "chain")
                c.dir = 1.0 if n.x >= cur.x else -1.0
                jump = p.slots.get("jump", [])
                if m["seal"] > 0 and jump:
                    # UE08: the chain's own grafts fire once per chain, on the first hop, ×seal; the carried payload hops on
                    killed = transfer(carry, [], n, c)
                    if k == 1:
                        cs = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * scale * hop * m["seal"])
                        cs.dir = c.dir
                        cs.hit_uid, cs.valid_hit_uid = c.hit_uid, c.valid_hit_uid
                        transfer(carry, jump, n, cs, apply_carry=False, prior_kill=killed)
                        self.stats["chain.graft_seal"] = self.stats.get("chain.graft_seal", 0) + 1
                else:
                    transfer(carry, jump, n, c)
                self._hop(p.verb or "seker")
                cur = n
        elif fam == "Pierce":
            sim_geometry.pierce_v4(self, p, P, carry, target, pos, ctx, deferred, visited, natives, scale, el)
        elif fam == "AreaImpact" and not P.get("statuses_only", False):
            sim_geometry.area_impact_v4(self, p, P, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale)
            for i, (ops, victim, child) in enumerate(deferred):
                if victim is target:
                    # The impact center already received this delivery.
                    deferred[i] = (ops, victim, replace(child, hit_uid=ctx.hit_uid, valid_hit_uid=ctx.valid_hit_uid))
        elif fam == "AreaImpact":
            c = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)) * scale)
            area_carry = self._status_copies(carry, float(P.get("status_dur_mult", 1.0)), str(P.get("fallback_status", "")), p, ctx.host_carry)
            for n in self.alive():
                inside = abs(n.x - pos) <= float(P.get("r", 1.0))
                if not inside and n.id not in visited:
                    continue
                if n.id not in visited:
                    self.stats["prop.AreaImpact.hit"] = self.stats.get("prop.AreaImpact.hit", 0) + 1
                    contact = self.contact_ctx(c, n.id, "area")
                    transfer(area_carry, subs, n, contact, native_ctx=ctx)
                else:
                    sub(subs, n, replace(c, hit_uid=ctx.hit_uid, valid_hit_uid=ctx.valid_hit_uid))
                    if target is not None and n == target and natives:
                        self._deliver_natives(natives, n, ctx)
        elif fam == "SpawnFragments":
            radial = bool(P.get("radial", False))
            for i in range(int(P.get("n", 1))):
                self.stats["fragment"] = self.stats.get("fragment", 0) + 1
                n = self._fragment_target(pos, visited, i, int(P.get("n", 1)), radial)
                if n is None:
                    self.stats["prop.SpawnFragments.miss"] = self.stats.get("prop.SpawnFragments.miss", 0) + 1
                    continue
                visited.add(n.id)
                c = self.contact_ctx(self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)) * scale), n.id, "fragment")
                self.stats["prop.SpawnFragments.hit"] = self.stats.get("prop.SpawnFragments.hit", 0) + 1
                transfer(carry, subs, n, c, native_ctx=ctx)
                self._hop("parça")
        elif fam == "MultiImpact":
            for i in range(int(P.get("n", 1))):
                px = pos + float(P.get("spread", 0.5)) * (1 if i % 2 == 0 else -1) * (1 + i // 2)
                self.stats["meteor.mini_impact"] = self.stats.get("meteor.mini_impact", 0) + 1
                n = self.nearest(px, exclude=visited, within=0.45)
                if n is None:
                    continue
                visited.add(n.id)
                c = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)) * scale)
                transfer(carry, p.slots.get("mini", []), n, self.contact_ctx(c, n.id, "impact"))
        elif fam == "Fork" and P.get("angle_split", False):
            sim_geometry.angle_split_fork(self, p, P, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale)
        elif fam == "Fork":
            from_x = target.x if target is not None else pos
            for i in range(int(P.get("k", 1))):
                self.stats["fork.branch"] = self.stats.get("fork.branch", 0) + 1
                n = self.nearest(from_x, exclude=visited, within=float(P.get("range", 1.5)), prefer=("focus", "conductive"))
                if n is None:
                    self.stats["prop.Fork.miss"] = self.stats.get("prop.Fork.miss", 0) + 1
                    continue
                visited.add(n.id)
                c = self.contact_ctx(self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)) * scale), n.id, "fork")
                c.dir = 1.0 if n.x >= from_x else -1.0
                self.stats["prop.Fork.hit"] = self.stats.get("prop.Fork.hit", 0) + 1
                fork_carry = carry if float(P.get("frac", 1.0)) > 0.0 or P.get("carry_status", False) else []
                if float(P.get("frac", 1.0)) <= 0.0 and P.get("carry_status", False):
                    fork_carry = [o for o in carry if o.family == "ApplyStatus"]
                transfer(fork_carry, subs, n, c, native_ctx=ctx)
        elif fam in ("Line", "Wave"):
            dir_x = self._event_dir(ctx, target, pos)
            from_x = target.x if target is not None else pos
            to_x = from_x + dir_x * float(P.get("length", 1.0))
            min_x, max_x = min(from_x, to_x), max(from_x, to_x)
            c = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)) * scale)
            for n in self.alive():
                if n.id in visited:
                    continue
                seg_dist = max(0.0, min_x - n.x, n.x - max_x)
                if seg_dist <= float(P.get("width", 0.5)):
                    visited.add(n.id)
                    self.stats[f"prop.{fam}.hit"] = self.stats.get(f"prop.{fam}.hit", 0) + 1
                    contact = self.contact_ctx(c, n.id, fam.lower())
                    transfer(carry, subs, n, contact, native_ctx=ctx)
                    if fam == "Wave" and float(P.get("stun", 0.0)) > 0.0 and n.alive:
                        n.stun_until = max(n.stun_until, self.t + self.control_dur(n, float(P["stun"]) * n.control_factor()))
        elif fam == "Ring":
            epoch = self.mini_owner_epochs.setdefault(ctx.tower, 0)
            rc = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)) * scale)
            ring_carry = list(carry)
            tw = ctx.tower
            self.stats["ring.scheduled"] = self.stats.get("ring.scheduled", 0) + 1
            delay = float(P.get("delay", 0.5)) + self.late_graft(p, rc)
            def on_ring(rc=rc, ring_carry=ring_carry, tw=tw, epoch=epoch, subs=subs, natives=natives, pos=pos):
                if self.mini_owner_epochs.get(tw, 0) != epoch:
                    return
                self.stats["ring.fire"] = self.stats.get("ring.fire", 0) + 1
                later = []
                for n in self.alive():
                    if abs(n.x - pos) <= float(P.get("r", 1.0)):
                        self.stats["prop.Ring.hit"] = self.stats.get("prop.Ring.hit", 0) + 1
                        pre = self.gate(self.phase_ops(subs, "pre_damage", True), rc)
                        post = self.phase_ops(subs, "pre_damage", False)
                        merged, i, j = [], 0, 0
                        while i < len(ring_carry) or j < len(pre):
                            if j >= len(pre) or (i < len(ring_carry) and ring_carry[i].params.get("event_order", 1050) <= pre[j].params.get("event_order", 1050)):
                                merged.append(ring_carry[i])
                                i += 1
                            else:
                                merged.append(pre[j])
                                j += 1
                        contact = self.contact_ctx(rc, n.id, "ring")
                        if merged:
                            later.append((merged, n, contact))
                        cc = copy.copy(contact)
                        cc.carried = ring_carry
                        if post:
                            later.append((post, n, cc))
                        self._deliver_natives(natives, n, contact)
                for d in later:
                    self.run_event(d[0], d[1], d[1].x, d[2])
            self.later(delay, on_ring)
        elif fam == "Replay":
            epoch2 = self.mini_owner_epochs.setdefault(ctx.tower, 0)
            rc2 = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)) * scale)
            rc2.carried = []
            ops2 = list(carry if ctx.replay_payload is None else ctx.replay_payload) + [p] + subs
            tw2 = ctx.tower
            tid = target.id if target is not None else -1
            self.stats["replay.scheduled"] = self.stats.get("replay.scheduled", 0) + 1
            delay = float(P.get("delay", 0.5)) + self.late_graft(p, rc2)
            def on_replay(rc2=rc2, ops2=ops2, tw2=tw2, epoch2=epoch2, tid=tid, pos=pos):
                if self.mini_owner_epochs.get(tw2, 0) != epoch2:
                    return
                tt = next((e for e in self.alive() if e.id == tid and abs(e.x - pos) <= 1.2), None)
                victim = tt if tt is not None else self.nearest(pos, within=0.6)
                self.stats["replay.fire"] = self.stats.get("replay.fire", 0) + 1
                if victim is not None:
                    self.run_event(ops2, victim, victim.x, self.contact_ctx(rc2, victim.id, "replay"))
            self.later(delay, on_replay)
        elif fam == "Volley":
            near = sim_geometry.focus_prioritize(
                [e for e in self.alive() if abs(e.x - pos) <= float(P.get("range", 2.0))], pos)
            tw3 = ctx.tower
            epoch3 = self.mini_owner_epochs.setdefault(tw3, 0)
            n_shots = int(P.get("n", 1))
            for i in range(n_shots):
                self.stats["volley.shot"] = self.stats.get("volley.shot", 0) + 1
                if not near:
                    self.stats["prop.Volley.miss"] = self.stats.get("prop.Volley.miss", 0) + 1
                    continue
                tgt = near[i % len(near)]
                tid3 = tgt.id
                vc = self.child_ctx(ctx, ctx.gen + 1, float(ctx.power))
                def on_volley(tid3=tid3, vc=vc, tw3=tw3, epoch3=epoch3, natives=natives, subs=subs):
                    if self.mini_owner_epochs.get(tw3, 0) != epoch3:
                        return
                    tt = next((e for e in self.alive() if e.id == tid3), None)
                    if tt is not None and tt.alive and not tt.leaked:
                        self.stats["prop.Volley.hit"] = self.stats.get("prop.Volley.hit", 0) + 1
                        contact = self.contact_ctx(vc, tt.id, "volley")
                        host = self.child_ctx(ctx, vc.gen, vc.power * float(P.get("frac", 1.0)) * scale)
                        host.hit_uid, host.valid_hit_uid = contact.hit_uid, contact.valid_hit_uid
                        host_payload = carry if P.get("carry_host", False) else []
                        pre = self.gate(self.phase_ops(subs, "pre_damage", True), host)
                        post = self.phase_ops(subs, "pre_damage", False)
                        was_alive = tt.alive
                        merged = sorted([*host_payload, *pre], key=lambda o: o.params.get("event_order", 1050))
                        if merged:
                            self.apply_payload(merged, tt, host)
                        self._deliver_natives(natives, tt, contact)
                        contact.carried = host_payload
                        contact.killed_target = tt.id if was_alive and not tt.alive else -1
                        if post:
                            self.run_event(post, tt, tt.x, contact)
                self.later(0.4, on_volley)
        elif fam == "Relay":
            self.relay_event(p, carry, target, pos, ctx, natives, subs)
        elif fam == "MeteorFall":
            self._meteor_fall(p, natives, target, pos, ctx)
        elif fam == "Aura":
            self.add_aura(p, pos, ctx)
            if target is not None and subs:
                self.run_event(subs, target, target.x, self.child_ctx(ctx, ctx.gen + 1, float(ctx.power)))

        if reaction is not None:
            reaction["busy"] = False
        for ops, n, c in deferred:
            self.run_event(ops, n, n.x, c)

    def _hop(self, verb):
        self.stats["hops"][verb] = self.stats["hops"].get(verb, 0) + 1


def gen_limit(p) -> int:
    return UNLIMITED


def no_spread_gen() -> int:
    return UNLIMITED


def mana_node_key(tower, uid):
    return (tower, uid.rsplit(".", 1)[0])


def _dmg_op(amount, element, tag):
    from resolver import Op
    return Op(uid=f"native.{tag}", family="Damage", params={"amount": amount, "element": element},
              rune="native", grade=0, depth=0, abilities=[])


def _inline_op(d, parent):
    from resolver import Op
    return Op(uid=f"{parent.uid}.native.{d['family']}", family=d["family"],
              params={k: v for k, v in d.items() if k != "family"}, rune=parent.rune, grade=parent.grade,
              depth=parent.depth, abilities=[])


# ---------------------------------------------------------------- towers (host runtimes)

TARGET_POLICIES = ("first", "last", "strongest", "weakest", "near_threshold", "fresh")
ELITE_KINDS = ("boss", "shielded", "mage", "support")   # Godot scripts/targeting.gd ELITE_KINDS


def choose_target(es, policy):
    """F7 targeting policy for a NEW target; `es` is in_range() order (furthest along first, then id).
    Mirrors scripts/targeting.gd: ties break by the lower enemy id."""
    if not es:
        return None
    if policy == "last":
        return min(es, key=lambda e: (e.x, e.id))
    if policy == "strongest":
        return min(es, key=lambda e: (-e.hp, e.id))
    if policy == "weakest":
        return min(es, key=lambda e: (e.hp, e.id))
    if policy == "near_threshold":
        best, bs = None, 0
        for e in es:
            st, cap = poison_state(e)
            if bs < st < cap:
                best, bs = e, st
        return best if best is not None else es[0]
    if policy == "fresh":
        return next((e for e in es if poison_state(e)[0] == 0), es[0])
    return es[0]


def poison_state(e):
    """(stacks, cap) of the strongest poison record on an enemy; (0, 0) = not poisoned (Godot Targeting.poison_state)."""
    best = (0, 0)
    for k, v in e.st.items():
        ks = k if isinstance(k, str) else "|".join(str(x) for x in k)
        if ks.startswith("poison|") and float(v.get("left", 0.0)) > 0.0 and int(v.get("stacks", 0)) > best[0]:
            p = v["op"].params
            best = (int(v["stacks"]), max(1, int(p.get("max_stacks", 1)) + int(p.get("extra_max_stacks", 0))))
    return best


class Tower:
    def __init__(self, world: World, tid: int, x: float, c):
        self.w, self.id, self.x, self.c = world, tid, x, c
        self.rune = SPEC["runes"][c.root.rune]
        self.kind = self.rune["kind"]
        self.hit_ops = [o for o in c.ops if o.depth > 0 or (o.family not in HOST_ONLY and o.family != "ModifyIncomingDamage")]
        self.summon = next((o for o in c.ops if o.family in HOST_ONLY and o.depth == 0), None)
        self.artifact_echo_count = 0
        self.timer = 0.3
        self.entity = None
        self.beetles = []
        self.verb_tag = self.kind
        self.target = None
        self.policy = "first"   # F7 targeting policy (Godot scripts/targeting.gd): first / last / strongest / weakest

    def pick(self):
        tg = self.in_range()
        forced = self.priority_target(tg)
        if forced is not None:
            self.target = forced
            return forced
        if self.target is not None and self.target in tg:
            return self.target
        self.target = choose_target(tg, self.policy)
        return self.target

    def priority_target(self, tg):
        """Godot game.priority_target: UT13 first elite of the wave focused for focus_s by towers that have it in range,
        UT01 the first tower always takes a boss in range."""
        w = self.w
        if not tg:
            return None
        if "tower.first_threat" in w.spec_fx:
            if not w.threat_focus:
                e = next((x for x in tg if x.kind in ELITE_KINDS), None)
                if e is not None:
                    w.threat_focus = {"eid": e.id, "until": w.t + float(w.spec_fx["tower.first_threat"].get("focus_s", 2.0))}
                    w.stats["target.first_threat"] = w.stats.get("target.first_threat", 0) + 1
            if w.threat_focus and w.t <= w.threat_focus["until"]:
                e = next((x for x in tg if x.id == w.threat_focus["eid"]), None)
                if e is not None:
                    return e
        if "tower.site_plan" in w.spec_fx and w.towers and self is w.towers[0]:
            b = next((x for x in tg if x.kind == "boss"), None)
            if b is not None:
                return b
        return None

    def in_range(self):
        r = REF["tower_range_tiles"]
        off = REF["tower_offset_from_path_tiles"]
        es = [e for e in self.w.alive() if math.hypot(e.x - self.x, off) <= r]
        return sorted(es, key=lambda e: (-e.x, e.id))

    def root_ctx(self, tag="hit"):
        # ST3: every root context is one attack of this tower → one crit roll (None when crits are off)
        self.crit_serial = getattr(self, "crit_serial", 0) + 1
        snap = crit.roll(self.w, self.id, self.crit_serial, getattr(self, "body_id", ""))
        return Ctx(gen=0, budget={"left": UNLIMITED}, tag=tag, tower=self.id, direct_hit=self.kind in ("projectile","beam","meteor"), lineage=set(), crit=snap)

    def update(self, dt):
        w = self.w
        self.timer -= dt * w.tower_speed(self.id) / w.aura_interval(self.id, self.x, tower_body=True)
        if w.effects.has('L03') and self.kind in ('volcano','golem','hive','meteor'):
            if self.timer <= 0:
                target = self.pick()
                if target is not None and w.can_spawn(self.id):
                    op = copy.deepcopy(self.summon)
                    op.params.update(picked=1, native_legion=True)
                    op.slots['attack'] = self.hit_ops
                    if self.kind == 'golem':
                        op.slots['incoming'] = [o for o in self.c.ops if o.family == 'ModifyIncomingDamage']
                    w.spawn_mini(op, target, target.x, self.root_ctx())
                    self.timer = op.params['period'] if self.kind == 'meteor' else op.params['life'] + 1.5
            return
        if self.kind in ("projectile", "beam"):
            if self.timer <= 0:
                t = self.pick()
                if t is not None:
                    self.timer = self.rune.get("attack_s", REF["attack_period_s"])
                    w.run_event(self.hit_ops, t, t.x, self.root_ctx(), carrier="projectile_hit")
        elif self.kind == "meteor":
            P = self.summon.params
            if self.timer <= 0:
                t = self.pick()
                if t is not None:
                    self.timer = P["period"]
                    land = t.x + w.cur_speed(t) * P["delay"] * 0.9
                    w.stats["summons"]["meteor"] = w.stats["summons"].get("meteor", 0) + 1

                    def impact(land=land):
                        n = w.nearest(land, within=0.45)
                        w.run_event(self.hit_ops, n, land, self.root_ctx(), carrier="impact_hit")
                    w.later(P["delay"], impact)
        elif self.kind == "volcano":
            self.update_volcano(dt)
        elif self.kind == "golem":
            self.update_golem(dt)
        elif self.kind == "hive":
            self.update_hive(dt)

    def update_volcano(self, dt):
        w, P = self.w, self.summon.params
        v = self.entity
        if v is None:
            if self.timer <= 0:
                tg = self.in_range()
                if tg:
                    self.entity = {"kind": "volcano", "x": tg[0].x + 1.0, "left": P["life"], "next": 0.5}
                    w.stats["summons"]["volcano"] = w.stats["summons"].get("volcano", 0) + 1
            return
        v["left"] -= dt
        v["next"] -= dt * w.tower_speed(self.id) / w.aura_interval(self.id, v["x"], unit=v)
        if v["left"] <= 0:
            self.entity = None
            self.timer = 1.0
            return
        if v["next"] <= 0:
            v["next"] = P["period"]
            near = sim_geometry.focus_prioritize(
                [e for e in w.alive() if abs(e.x - v["x"]) <= P["reach"]], v["x"])
            if not near:
                return
            extra = self.summon.slots.get("extra_blobs", [])
            for i in range(int(P["blobs"])):
                tgt = near[i % len(near)]
                ops = self.hit_ops + (extra if i > 0 else [])

                def land(tgt=tgt, ops=ops):
                    if tgt.alive:
                        w.run_event(ops, tgt, tgt.x, self.root_ctx("lava"), carrier="entity_attack")
                w.later(P["flight"], land)

    def update_golem(self, dt):
        w, P = self.w, self.summon.params
        g = self.entity
        if g is None:
            if self.timer <= 0 and self.in_range():
                self.entity = {"kind": "golem", "x": self.x, "left": P["life"], "cd": 0.0, "n": 0, "target": None}
                golem_defense.start(w, self.entity, P, self.c.ops)
                w.stats["summons"]["golem"] = w.stats["summons"].get("golem", 0) + 1
            return
        g["left"] -= dt
        g["cd"] -= dt * w.tower_speed(self.id) / w.aura_interval(self.id, g["x"], unit=g)
        if g["left"] <= 0:
            golem_defense.ended(w, g)
            self.entity = None
            self.timer = 1.5
            return
        t = g["target"]
        if t is None or not t.alive or t.leaked:
            t = g["target"] = w.nearest(g["x"], within=4.0)
        if t is None:
            return
        dx = t.x - g["x"]
        if abs(dx) > 0.3:
            g["x"] += math.copysign(min(abs(dx) - 0.25, P["speed"] * dt), dx)
        if not golem_defense.step(w, g, dt, self.id):
            golem_defense.ended(w, g)
            self.entity = None
            self.timer = 1.5
            return
        if abs(t.x - g["x"]) <= 0.5 and g["cd"] <= 0:
            g["cd"] = P["attack_s"]
            g["n"] += 1
            if w.slam_due(P, g["n"]):
                dmg = [o for o in self.hit_ops if o.family == "Damage" and o.depth == 0]
                subs = self.summon.slots.get("slam", [])
                w.ground_slam(P, g["x"], dmg + subs, self.root_ctx("slam"))
            else:
                w.run_event(self.hit_ops, t, t.x, self.root_ctx("punch"), carrier="entity_attack")

    def update_hive(self, dt):
        w, P = self.w, self.summon.params
        h = self.entity
        if h is None:
            if self.timer <= 0:
                tg = self.in_range()
                if tg:
                    self.entity = {"kind": "hive", "x": tg[0].x + 1.5, "left": P["life"],
                                   "spawn": 0.0, "extra": 0, "mark": None}
                    self.beetles = []
                    w.stats["summons"]["hive"] = w.stats["summons"].get("hive", 0) + 1
            return
        h["left"] -= dt
        h["spawn"] -= dt
        if h["left"] <= 0:
            self.entity, self.beetles = None, []
            self.timer = 1.5
            return
        cap = int(P["beetles"]) + h["extra"]
        if h["spawn"] <= 0 and len(self.beetles) < cap:
            h["spawn"] = P["spawn_s"]
            self.spawn_beetle(h)
        w.stats["max_beetles"] = max(w.stats["max_beetles"], len(self.beetles))
        mark = None
        if P.get("focus"):
            mark = h["mark"]
            if mark is None or not mark.alive or mark.leaked:
                mark = h["mark"] = w.nearest(h["x"], within=2.5)
                if mark is not None:
                    subs = self.summon.slots.get("mark", [])
                    if subs:
                        w.run_event(subs, mark, mark.x, self.root_ctx("mark"), carrier="mark")
        for b in self.beetles:
            b["cd"] -= dt * w.tower_speed(self.id) / w.aura_interval(self.id, b["x"], unit=b)
            t = mark if mark is not None else (b["t"] if b["t"] and b["t"].alive and not b["t"].leaked else w.nearest(b["x"], within=2.5))
            b["t"] = t
            if t is None:
                continue
            dx = t.x - b["x"]
            if abs(dx) > 0.15:
                b["x"] += math.copysign(min(abs(dx) - 0.1, P["speed"] * dt), dx)
            if abs(t.x - b["x"]) <= 0.3 and b["cd"] <= 0:
                b["cd"] = P["bite_s"]
                w.first_contact(b, t, self.root_ctx("birth"))
                was = t.alive
                w.run_event(self.hit_ops, t, t.x, self.root_ctx("bite"), carrier="entity_attack")
                if was and not t.alive and P.get("brood"):
                    h["extra"] += 1
                    self.spawn_beetle(h)

    def spawn_beetle(self, h):
        w = self.w
        b = {"kind": "hive", "x": h["x"], "cd": 0.0, "t": None}
        b["pending_birth"] = w.birth_pending(self.summon, h["x"], self.root_ctx("birth"))
        self.beetles.append(b)


def simulate(recipes, **kw) -> dict:
    if isinstance(recipes, str):
        recipes = [recipes]
    w = World(recipes, **kw)
    s = w.run()
    s["seconds"] = round(w.t, 2)
    s["dps"] = round(s["damage"] / max(0.01, w.t), 2)
    s["dps_capped"] = round(s["damage_capped"] / max(0.01, w.t), 2)
    return _round(s)


def _round(x):
    if isinstance(x, float):
        return round(x, 2)
    if isinstance(x, dict):
        return {k: _round(v) for k, v in sorted(x.items(), key=lambda kv: str(kv[0]))}
    return x


if __name__ == "__main__":
    import json
    import sys
    recs = sys.argv[1:] or ["fire3{burn:[electric3{chain:[ice2]}]}"]
    print(json.dumps(simulate(recs), ensure_ascii=False, indent=1))
