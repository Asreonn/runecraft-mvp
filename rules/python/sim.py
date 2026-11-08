"""Deterministic 1D-path combat simulation for compiled rune recipes.

The path is the x axis (tiles); enemies walk +x. Towers stand beside the path.
Every behaviour is a generic family handler driven by the compiled op lists from
resolver.compile_recipe -- there is no rune-pair code anywhere in this file.
"""
from __future__ import annotations

import copy
import math
from dataclasses import dataclass, field, replace

from artifacts import Effects
import resolver
import enemy_support
import enemy_auras
import golem_defense
from resolver import SPEC, HOST_ONLY, PAYLOAD, PROPAGATORS, compile_recipe

REF = SPEC["reference"]
BUD = SPEC["budgets"]
INTER = {i["id"]: i for i in SPEC["interactions"]}


# ---------------------------------------------------------------- world objects

@dataclass
class Enemy:
    id: int
    x: float
    hp: float
    max_hp: float
    alive: bool = True
    leaked: bool = False
    st: dict = field(default_factory=dict)      # (status, uid) -> dict
    frozen_until: float = -1.0
    frozen_by: object = None
    frozen_tower: object = None
    stun_until: float = -1.0
    stun_icd: dict = field(default_factory=dict)
    control_resist: float = 0.0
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
        return any(k[0] == status for k in self.st)

    def get(self, status: str):
        return [v for k, v in self.st.items() if k[0] == status]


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


@dataclass
class Ctx:
    gen: int
    budget: dict
    power: float = 1.0
    carried: list = field(default_factory=list)   # payload carried by propagation (e.g. the ticking status)
    tag: str = "hit"
    tower: int = 0
    mini_attack: bool = False
    reaction_queue: object = None
    event_damage: float = 0.0     # damage of the enclosing hit / tick (lets its reactions run on a lethal hit)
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


class World:
    def __init__(self, recipes, hp=None, count=None, tower_xs=None, seconds=None, artifacts=None, wave=1, map_index=1):
        self.summon_hp_scale = golem_defense.hp_scale(SPEC, wave, map_index)
        self.artifacts = list(artifacts or [])
        self.bud = BUD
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
        self._field_seq = 0
        self.field_events = []   # diagnostic transition records; existing combat stats stay stable
        self.pending_meteors = {}
        self.minis = []           # mini summons from grafted summon donors (decision 16)
        self.icd = {}             # (tower, op uid) -> time the rate-limited op may run again
        self.timers = []          # (time, seq, fn)
        self._seq = 0
        self.towers = []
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
        # diagnostics only (never part of stats/parity): propagators by recipe depth
        self.diag = {"prop_run": {}, "prop_blocked_gen": {}, "prop_blocked_budget": {}, "prop_targets": {},
                     "mana_raw": 0.0}

    # -- scheduling
    def later(self, delay, fn):
        self._seq += 1
        self.timers.append((self.t + delay, self._seq, fn))

    def alive(self):
        return [e for e in self.enemies if e.alive and not e.leaked]

    def nearest(self, x, exclude=(), within=99.0, prefer=None):
        best = None
        for e in self.alive():
            if e.id in exclude:
                continue
            d = abs(e.x - x)
            if d > within:
                continue
            key = (0 if prefer and e.has(prefer) else 1, d, e.id)
            if best is None or key < best[0]:
                best = (key, e)
        return best[1] if best else None

    # -- main loop
    def run(self):
        steps = int(round(self.seconds / self.dt))
        for _ in range(steps):
            self.step()
            if not self.alive() and self.stats["clear_time"] is None:
                self.stats["clear_time"] = round(self.t, 2)
                break
        return self.stats

    def step(self):
        dt = self.dt
        self.t += dt
        # timers
        due = sorted([x for x in self.timers if x[0] <= self.t + 1e-9])
        self.timers = [x for x in self.timers if x[0] > self.t + 1e-9]
        for _, _, fn in due:
            fn()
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
            spd = REF["wave"]["speed_tiles_s"] * e.base_speed
            if self.t < e.frozen_until or self.t < e.stun_until:
                spd = 0.0
            else:
                slow = max([v["pct"] for v in e.get("slow")] + [v.get("slow_pct", 0.0) for v in e.st.values()] + [0.0])
                spd *= max(0.2, 1.0 - slow * e.control_factor()) * (1.0 + getattr(e, 'haste', 0.0))
                if getattr(e, 'speed_cap', 0.0) > 0:
                    spd = min(spd, e.speed_cap)
            if spd > 0:
                self.move(e, spd * dt, forced=False)
            if e.x > 18.0 and e.alive:
                e.leaked = True
                if e.aura:
                    enemy_auras.update_auras(self.enemies)
                self.stats["leaked"] += 1
                self.remove_enemy_from_fields(e, "leaked")
        # fields (overlapping fields of the same kind+tower do not stack: one hit per enemy per tick)
        touched = set()
        for f in list(self.fields):
            f.left -= dt
            if f.left <= 0:
                self.remove_field(f, "field_expired")
                self.effects.field_expired(f)
                continue
            if f not in self.fields:
                continue
            self.sync_field(f)
            if f.kind == "whirlpool":
                pass
            if self.t + 1e-9 >= f.next_tick:
                f.next_tick = self.t + REF["field_tick_s"]
                tick_budget = {"left": BUD["applications_per_root_event"]}
                if f.picked and f.gen >= BUD.get("max_generation_hard", 8):
                    continue
                for e in self.alive():
                    key = (e.id, f.kind, f.tower, f.source_uid) if f.picked else (e.id, f.kind, f.tower)
                    if abs(e.x - f.x) <= f.r and key not in touched:
                        touched.add(key)
                        ctx = Ctx(gen=f.gen + int(f.picked), budget=tick_budget if f.picked else {"left": BUD["applications_per_root_event"]}, power=f.power, tag="field", tower=f.tower, artifact_child=f.artifact_child, artifact_status_mult=f.artifact_status_mult)
                        self.run_event(f.native + f.subs, e, e.x, ctx, carrier="field")
        self.update_minis(dt)
        # towers
        for tw in self.towers:
            tw.update(dt)

    # -- core: one event at one target
    def delivery_ctx(self, ctx, target):
        return replace(ctx, hit_event="shield_hit" if target.shield > 0 else "hp_hit", hit_target=target.id)

    def shield_delivery(self, e, ctx):
        return e.shield > 0 or (ctx.hit_event == "shield_hit" and ctx.hit_target == e.id)

    def run_event(self, ops, target, pos, ctx: Ctx, carrier="hit"):
        ctx=replace(ctx,artifact_grafts={},artifact_repeats=[],artifact_event_owned=True)
        if target is not None:
            ctx = self.delivery_ctx(ctx, target)
        ctx.artifact_position = pos
        ops = self.gate(ops, ctx)
        if ctx.tag == 'golem_damaged' and ops and ctx.budget['left'] > 0:
            self.stats['golem.defense_trigger'] = self.stats.get('golem.defense_trigger', 0) + 1
        for o in ops:
            if o.family in HOST_ONLY and o.params.get("mini"):
                self.effects.graft(o, target, ctx)
                self.spawn_mini(o, target, pos, ctx)
        payload = [o for o in ops if o.family in PAYLOAD]
        props = [o for o in ops if o.family in PROPAGATORS]
        if ctx.gen < BUD.get("max_generation_hard", 1 << 30):      # the no-spread sentinel is not a generation
            self.stats["max_gen"] = max(self.stats["max_gen"], ctx.gen)
        positional = [o for o in payload if o.family == "CreateGroundField" and o.params.get("delivery") == "event_position"]
        if target is not None:
            self.apply_payload(payload, target, ctx, event_pos=pos)
        elif positional and ctx.budget["left"] > 0 and ctx.gen < BUD.get("max_generation_hard", 8):
            ctx.budget["left"] -= 1
            self.stats["applications"] += 1
            for o in positional:
                self.effects.graft(o, target, ctx)
                self.make_field(pos, o, ctx)
        carry = [o for o in payload if o.family != "CreateGroundField"] + ctx.carried
        v2 = resolver.model(SPEC) == "v2"
        for p in props:
            d = self.diag
            if v2 and ctx.budget["left"] <= 0:
                d["prop_blocked_budget"][p.depth] = d["prop_blocked_budget"].get(p.depth, 0) + 1
                continue           # nothing downstream can apply anything: no empty recursion
            if not ctx.gen < gen_limit(p):
                d["prop_blocked_gen"][p.depth] = d["prop_blocked_gen"].get(p.depth, 0) + 1
                continue
            if ctx.budget["left"] <= 0:
                d["prop_blocked_budget"][p.depth] = d["prop_blocked_budget"].get(p.depth, 0) + 1
            d["prop_run"][p.depth] = d["prop_run"].get(p.depth, 0) + 1
            artifact_budget_before=ctx.budget["left"]
            self.propagate(p, carry, target, pos, ctx)
            if ctx.budget["left"]<artifact_budget_before: self.effects.graft(p, target, ctx)
        self.effects.flush(ctx)
        used = BUD["applications_per_root_event"] - ctx.budget["left"]
        self.stats["max_budget_used"] = max(self.stats["max_budget_used"], used)

    # -- decision 16: rate-limited grafts (off-carrier ops, mini summons): once per cooldown per tower + graft node
    def gate(self, ops, ctx: Ctx):
        out = None
        for i, o in enumerate(ops):
            p = o.params
            if p.get('mini') and ctx.budget['left']<=0 and (self.effects.has('E02') or self.effects.has('L03')):
                if out is None: out=list(ops[:i])
                continue
            cd = p.get("off_carrier") or (p.get("icd") if p.get("mini") else 0)
            if cd:
                if out is None:
                    out = list(ops[:i])
                key = (ctx.tower, o.uid)
                if self.t + 1e-9 < self.icd.get(key, -1.0):
                    continue
                self.icd[key] = self.t + cd
            if out is not None:
                out.append(o)
        return ops if out is None else out

    def active_units(self, tower):
        return self.pending_meteors.get(tower,0)+sum(m['tower']==tower for m in self.minis)

    def can_spawn(self, tower):
        return not self.effects.has('L03') or self.active_units(tower)+self.effects.summon_units()<=self.effects.param('L03','active_units_per_tower')

    def spawn_mini(self, o, target, pos, ctx: Ctx):
        if not self.can_spawn(ctx.tower): return
        for _ in range(self.effects.summon_units()):
            self._spawn_one(o,target,pos,ctx)

    def _spawn_one(self, o, target, pos, ctx: Ctx):
        p = o.params
        x = target.x if target is not None else pos
        nat = o.slots.get("attack", [])
        kind = {"SummonVolcano": "volcano", "SummonGolem": "golem", "SummonHive": "hive", "MeteorCall": "meteor"}[o.family]
        self.stats["summons"]["mini_" + kind] = self.stats["summons"].get("mini_" + kind, 0) + 1
        if kind == "meteor":
            self.pending_meteors[ctx.tower]=self.pending_meteors.get(ctx.tower,0)+1
            land = x + REF["wave"]["speed_tiles_s"] * p["delay"] * 0.9

            def impact(land=land, nat=nat, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult):
                self.pending_meteors[tower]=max(0,self.pending_meteors.get(tower,0)-1)
                n = self.nearest(land, within=0.35)
                self.run_event(nat, n, land, self.mini_ctx(tower), carrier="impact_hit")
            self.later(p["delay"], impact)
            return
        self.minis.append({"o": o, "kind": kind, "x": x + (0.5 if kind == "volcano" else 0.0), "left": p["life"],
                           "cd": 0.4, "t": None, "nat": nat, "tower": ctx.tower, "n": 0,
                           "brood_state": {"extra":0,"mark":None},
                           "pending_birth": self.birth_pending(o, x, Ctx(0, {"left": BUD["applications_per_root_event"]}, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult))})
        if kind == 'golem':
            golem_defense.start(self, self.minis[-1], p, o.slots.get('incoming', []))

    def mini_ctx(self, tower):
        self.stats["mini_payload.attack"] += 1
        return Ctx(gen=0, budget={"left": BUD["applications_per_root_event"]}, tag="mini", tower=tower, mini_attack=True, power=self.effects.summon_damage(), artifact_status_mult=self.effects.summon_damage())

    def update_minis(self, dt):
        for m in list(self.minis):
            m["left"] -= dt
            m["cd"] -= dt
            if m["left"] <= 0:
                if m['kind'] == 'golem':
                    golem_defense.ended(self, m)
                m["alive"] = False
                m["pending_birth"] = []
                self.minis.remove(m)
                continue
            P = m["o"].params
            if m["kind"] == "volcano":
                if m["cd"] <= 0:
                    m["cd"] = P["period"]
                    near = sorted([e for e in self.alive() if abs(e.x-m["x"]) <= P["reach"]], key=lambda e:(abs(e.x-m["x"]),e.id))
                    if near:
                        eruption_ctx = self.mini_ctx(m["tower"]) if P.get("picked") else None
                        for i in range(int(P.get("blobs",1)) if P.get("picked") else 1):
                            t = near[i % len(near)]
                            ops = m["nat"] + (m["o"].slots.get("extra_blobs",[]) if i > 0 else [])
                            def land(t=t, m=m, ops=ops, eruption_ctx=eruption_ctx):
                                if t.alive and not t.leaked:
                                    self.run_event(ops, t, t.x, eruption_ctx or self.mini_ctx(m["tower"]), carrier="entity_attack")
                            self.later(P["flight"], land)
                continue
            golem = m["kind"] == "golem"
            if golem and not golem_defense.step(self, m, dt, m['tower'], self.effects.summon_damage()):
                golem_defense.ended(self, m)
                m['pending_birth'] = []
                self.minis.remove(m)
                continue
            if not golem and P.get("picked") and P.get("focus"):
                state = m["brood_state"]
                mark = state["mark"]
                if mark is None or not mark.alive or mark.leaked:
                    mark = state["mark"] = self.nearest(m["x"],within=2.5)
                    if mark is not None:
                        self.run_event(m["o"].slots.get("mark",[]),mark,mark.x,self.mini_ctx(m["tower"]),carrier="mark")
                m["t"] = mark
            t = m["t"]
            if t is None or not t.alive or t.leaked:
                t = m["t"] = self.nearest(m["x"], within=4.0 if golem else 2.5)
            if t is None:
                continue
            dx = t.x - m["x"]
            reach = 0.5 if golem else 0.3
            if abs(dx) > reach * 0.6:
                m["x"] += math.copysign(min(abs(dx) - reach * 0.5, P["speed"] * dt), dx)
            if abs(t.x - m["x"]) <= reach and m["cd"] <= 0:
                m["cd"] = P["attack_s"] if golem else P["bite_s"]
                self.first_contact(m, t, Ctx(0, {"left": BUD["applications_per_root_event"]}, tower=m["tower"]))
                m["n"] += 1
                if golem and P.get("picked") and P.get("slam_r") and P.get("slam_every") and m["n"] % int(P["slam_every"]) == 0:
                    ops = m["nat"] + m["o"].slots.get("slam",[])
                    ctx = self.mini_ctx(m["tower"])
                    for enemy in list(self.alive()):
                        if abs(enemy.x-m["x"]) <= P["slam_r"]:
                            self.run_event(ops,enemy,enemy.x,ctx,carrier="impact_area")
                else:
                    was = t.alive
                    self.run_event(m["nat"], t, t.x, self.mini_ctx(m["tower"]), carrier="entity_attack")
                    state = m["brood_state"]
                    if not golem and P.get("picked") and P.get("brood") and was and not t.alive and state["extra"] < BUD["extra_beetles_from_brood"] and self.can_spawn(m["tower"]):
                        state["extra"] += 1
                        child = dict(m, t=None, cd=0.4, n=0)
                        child["pending_birth"] = self.birth_pending(m["o"],m["x"],self.mini_ctx(m["tower"]))
                        self.minis.append(child)

    def apply_payload(self, payload, e: Enemy, ctx: Ctx, carried_status_ops=(), event_pos=None):
        spatial = ctx.gen < BUD.get("max_generation_hard", 8) and any(o.family == "CreateGroundField" and o.params.get("delivery") == "event_position" for o in payload)
        if (not e.alive and ctx.event_damage <= 0 and not spatial) or ctx.budget["left"] <= 0:
            if ctx.budget["left"] <= 0:
                self.stats["rejected_events"] += 1
            return
        ctx.budget["left"] -= 1
        ctx = self.delivery_ctx(ctx, e)
        refract = self.retarget_interaction(payload, e, ctx)
        self.stats["applications"] += 1
        owns_queue = ctx.reaction_queue is None
        ctx = replace(ctx, reaction_queue=[] if owns_queue else ctx.reaction_queue,
                      conv={"real": 0.0} if owns_queue else ctx.conv,
                      converter=None, converters=[o for o in payload if o.family == "ManaSiphon"])
        before = self.stats["damage_capped"]
        hit_mult = self.effects.hit_bonus(e,ctx) if any(o.family=="Damage" for o in payload) else 1.0
        for o in payload:
            positional = o.family == "CreateGroundField" and o.params.get("delivery") == "event_position"
            if positional and ctx.gen >= BUD.get("max_generation_hard", 8):
                continue
            if not e.alive and not positional:
                continue       # lethal payloads retain positional fields and later siphon arbitration
            f = o.family
            if not (self.shield_delivery(e,ctx) and f in ("ApplyStatus","ForceMove")):
                self.effects.graft(o,e,ctx)
            if f == "Damage":
                self.deal(e, o.params["amount"] * ctx.power * hit_mult, o.params["element"], ctx, cause=o.uid)
            elif f == "ApplyStatus":
                self.apply_status(e, o, ctx)
            elif f == "CreateGroundField":
                if positional and str(o.params.get("tick_slot", "")) == "trail" and e.alive:
                    self.grant_trailing(e, o, ctx)
                else:
                    self.make_field(event_pos if positional and event_pos is not None else e.x, o, ctx)
            elif f == "ForceMove":
                self.push(e, o, ctx)
        # a reaction (e.g. the freeze of a lethal hit) carries the hit's HP that no converter took yet: its own
        # strongest siphon converts that once (economy: each HP converts once)
        late = ctx.late_conv
        if late is not None and late["left"] > 0:
            sop = self.strongest_siphon(payload)
            if sop is not None:
                raw = late["left"] * sop.params["siphon"]
                self.diag["mana_raw"] += raw
                gained = self.mana_income(raw, mana_node_key(ctx.tower, sop.uid), sop.grade)
                self.stats["mana"] += gained
                self.stats["mana_siphon"] += gained
                late["left"] = 0.0
        if owns_queue:
            dealt = self.stats["damage_capped"] - before
            self.settle_reactions(ctx, dealt + ctx.event_damage, max(0.0, dealt - ctx.conv["real"]))

        if refract is not None:
            self.propagate(refract, [o for o in payload if o.family != "CreateGroundField"], e, e.x, ctx)

        if not ctx.artifact_event_owned: self.effects.flush(ctx)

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
            if state["busy"] or state["left"] <= 0 or not self.interaction_target(e, row["if_target"]) or ctx.gen >= BUD["max_generation_hard"]:
                return None
            return resolver.Op(uid="interaction:" + row["id"], rune="", grade=1, depth=0, abilities=[], family="ChainTransfer", params={"hops": state["left"], "power": min(1., max(0., float(cfg["power"]))), "interaction": row["id"], "range": max(0., float(cfg["range_tiles"]))}, slots={}, verb="kırılır")
        return None

    @staticmethod
    def strongest_siphon(payload):
        return max((o for o in payload if o.family == "ManaSiphon"), key=lambda o: o.params["siphon"], default=None)

    def converter_load(self, src, grade):
        """Nonmutating current-second raw usage, normalized by node capacity."""
        b = self._income.get(src)
        if b is None or b[0] != int(self.t):
            return 0.0
        cap = SPEC["runes"]["mana"]["grades"][str(max(1, min(5, grade)))]["income_cap"]
        return b[1] / cap

    def effect_event(self, ops, e, ctx):
        if not ops:
            return
        child = Ctx(ctx.gen, ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult)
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
        """Bound each node smoothly, then share a sublinear equipped-node budget per second."""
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
        amount *= 1.0 - e.effective_armor() * (1.0 - min(1.0, max(0.0, armor_bypass)))
        amount *= 1.0 + max((v["pct"] for v in e.get("lit") if v.get("left", 1.0) > 0.0), default=0.0)
        if element == "electric" and e.has("wet"):
            amount *= INTER["wet_conducts"]["effect"]["damage_mult"]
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
                    candidates = {}
                    def candidate_ov(op, owner, pct, why):
                        src = mana_node_key(owner, op.uid)
                        if src not in candidates or pct > candidates[src]["pct"]:
                            candidates[src] = dict(op=op, owner=owner, pct=pct, why=why, src=src)
                    for op in ctx.converters or ([ctx.converter] if ctx.converter is not None else []):
                        candidate_ov(op, ctx.tower, op.params["siphon"], "mana_siphon")
                    for v in e.get("mana_mark"):
                        candidate_ov(v["op"], v.get("tower", 0), v["op"].params["mark_pct"], "mana_mark")
                    best = None
                    for v in candidates.values():
                        v["load"] = self.converter_load(v["src"], v["op"].grade)
                        if best is None or v["pct"] > best["pct"] + 1e-12 or (abs(v["pct"] - best["pct"]) <= 1e-12 and (v["load"], v["src"]) < (best["load"], best["src"])):
                            best = v
                    if best is not None:
                        raw = real * best["pct"]
                        self.diag["mana_raw"] += raw
                        g = self.mana_income(raw, best["src"], best["op"].grade)
                        s["mana"] += g
                        s[best["why"]] += g
                        if ctx.conv is not None:
                            ctx.conv["real"] += real
                    s["by_element"][element] = s["by_element"].get(element, 0) + overflow
                    s["by_tower"][ctx.tower] = s["by_tower"].get(ctx.tower, 0) + overflow
                    ck = cause.split(".")[-1] if cause else "?"
                    s["by_cause"][ck] = s["by_cause"].get(ck, 0) + overflow
                    e.hp -= overflow
                    if e.hp <= 0:
                        self.kill(e, ctx)
            return

        s["hp_hits"] = s.get("hp_hits", 0) + 1
        real = min(amount, e.hp)
        s["damage"] += amount
        s["damage_capped"] += real
        candidates = {}
        def candidate(op, owner, pct, why):
            src = mana_node_key(owner, op.uid)
            if src not in candidates or pct > candidates[src]["pct"]:
                candidates[src] = dict(op=op, owner=owner, pct=pct, why=why, src=src)
        for op in ctx.converters or ([ctx.converter] if ctx.converter is not None else []):
            candidate(op, ctx.tower, op.params["siphon"], "mana_siphon")
        for v in e.get("mana_mark"):
            candidate(v["op"], v.get("tower", 0), v["op"].params["mark_pct"], "mana_mark")
        best = None
        for v in candidates.values():
            v["load"] = self.converter_load(v["src"], v["op"].grade)
            if best is None or v["pct"] > best["pct"] + 1e-12 or (abs(v["pct"] - best["pct"]) <= 1e-12 and (v["load"], v["src"]) < (best["load"], best["src"])):
                best = v
        if best is not None:
            raw = real * best["pct"]
            self.diag["mana_raw"] += raw
            g = self.mana_income(raw, best["src"], best["op"].grade)
            s["mana"] += g
            s[best["why"]] += g
            if ctx.conv is not None:
                ctx.conv["real"] += real
        s["by_element"][element] = s["by_element"].get(element, 0) + amount
        s["by_tower"][ctx.tower] = s["by_tower"].get(ctx.tower, 0) + amount
        ck = cause.split(".")[-1] if cause else "?"
        s["by_cause"][ck] = s["by_cause"].get(ck, 0) + amount
        e.hp -= amount
        if e.hp <= 0:
            self.kill(e, ctx)

    def kill(self, e: Enemy, ctx: Ctx):
        artifact_snapshot = self.effects.snapshot(e) if self.effects.has("E01") or self.effects.has("L05") else []
        e.alive = False
        if e.kind == "mage" or e.aura:
            enemy_auras.on_mage_death(e, self.enemies)
        self.remove_enemy_from_fields(e, "died", event_budget=ctx.budget)
        self.stats["kills"] += 1
        self.stats["stones"] += 1
        self.stats["mana"] += SPEC["economy"]["mana_per_kill"]
        crystal_marks = [v for v in e.get("mana_mark") if v["op"].params.get("crystal")]
        if crystal_marks:      # several marks on one enemy still crystallise once (the best one)
            v = max(crystal_marks, key=lambda v: v["op"].params["crystal"])
            self.stats["stones"] += int(v["op"].params["crystal"])
            subs = v["op"].slots.get("crystal", [])
            tgt = self.nearest(e.x, exclude={e.id}, within=1.0)
            if subs and tgt is not None:     # credited to the marking tower, not to the killer
                self.run_event(subs, tgt, tgt.x, Ctx(gen=1, budget={"left": BUD["applications_per_root_event"]}, tower=v.get("tower", ctx.tower)), carrier="death")
        if self.stats["first_kill"] is None:
            self.stats["first_kill"] = round(self.t, 2)
        root = Ctx(gen=0, budget={"left": BUD["applications_per_root_event"]}, tag="death", tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult)
        # frozen death shards (source authority: the freezing op must carry shards)
        if self.t < e.frozen_until and e.frozen_by is not None and e.frozen_by.params.get("shards"):
            op = e.frozen_by
            self.stats["shards"] += 1
            subs = op.slots.get("shards", [])
            seek = any(s.family == "ChainTransfer" for s in subs)
            hit = set()
            for i in range(int(op.params["shards"])):
                tgt = self.nearest(e.x, exclude=hit | {e.id}, within=1.5 if seek else 0.6)
                if tgt is None:
                    break
                hit.add(tgt.id)
                c = Ctx(gen=1, budget=root.budget, tag="shard", tower=e.frozen_tower if e.frozen_tower is not None else ctx.tower)
                self.deal(tgt, op.params["shard_dmg"], "ice", c, cause="shard")
                self.run_event(subs, tgt, tgt.x, c, carrier="retarget")
                self._hop("buz parçası " + ("hedef arayıp seker" if seek else "düşer"))
        # poison contagion
        for v in e.get("poison"):
            if v["op"].params.get("contagion"):
                tgt = self.nearest(e.x, exclude={e.id}, within=1.5)
                if tgt is not None:
                    self.stats["contagion"] += 1
                    stacks = max(1, math.ceil(v["stacks"] * v["op"].params["contagion"]))
                    owner = v.get("tower", ctx.tower)      # the poisoning tower owns the contagion
                    self.apply_status(tgt, v["op"], Ctx(gen=1, budget=root.budget, tower=owner), stacks=stacks)
                    self.run_event(v["op"].slots.get("infect", []), tgt, tgt.x, Ctx(gen=1, budget=root.budget, tower=owner), carrier="death")

        self.effects.death(e,artifact_snapshot,ctx)

    # -- statuses
    def apply_status(self, e: Enemy, o, ctx: Ctx, stacks=1):
        if self.shield_delivery(e, ctx):
            self.stats["shield_blocked_statuses"] = self.stats.get("shield_blocked_statuses", 0) + 1
            return
        o=self.effects.status_op(o,ctx)
        p, s = self.effects.status_params(o), o.params["status"]
        for row in INTER.values():
            if row["on"] == "ApplyStatus:" + s and "pct_mult" in row["effect"] and self.interaction_target(e, row["if_target"]):
                p = dict(p, pct=p.get("pct", 0.) * row["effect"]["pct_mult"])
        if ctx.mini_attack:
            key = "mini_payload.status." + s
            self.stats[key] = self.stats.get(key, 0) + 1
        key = (s, o.uid)
        if s in ("burn", "poison", "bleed", "mana_mark"):   # preserve producing tower ownership
            key = (s, ctx.tower, o.uid)
        self.stats["statuses"][s] = self.stats["statuses"].get(s, 0) + 1
        if ctx.gen > 0:
            self.stats["spread_status"] += 1
        cur = e.st.get(key)
        artifact_before = cur.get("stacks",cur.get("int",0)) if cur else 0
        if s == "burn":
            dur = p["dur"]
            if e.has("wet"):
                dur *= INTER["wet_douses_burn"]["effect"]["duration_mult"]
                for k in [k for k in e.st if k[0] == "wet"]:
                    del e.st[k]
            if cur:
                cur["left"] = max(cur["left"], dur)
                cur["dps"] = max(cur["dps"], p["dps"])
                cur["gen"] = min(cur["gen"], ctx.gen)
            else:
                e.st[key] = {"op": o, "dps": p["dps"], "left": dur, "next": 1.0, "gen": ctx.gen,
                             "last_drop": e.x, "last_drop_t": self.t, "tower": ctx.tower}
        elif s == "mana_mark":
            e.st[key] = {"op": o, "left": p["dur"], "tower": ctx.tower}
            subs = o.slots.get("mark", [])
            if subs:
                self.run_event(subs, e, e.x, Ctx(gen=ctx.gen, budget=ctx.budget, tag="apply", tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult), carrier="status_apply")
        elif s in ("slow", "wet", "shred", "blind", "lit"):
            e.st[key] = {"op": o, "pct": p.get("pct", 0.0), "left": p["dur"],
                         "control_resist_down": p.get("control_resist_down", 0.0), "slow_pct": p.get("slow_pct", 0.0)}
            subs = o.slots.get("apply", []) + o.slots.get("lit", [])
            if subs:
                self.run_event(subs, e, e.x, Ctx(gen=ctx.gen, budget=ctx.budget, tag="apply", tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult), carrier="status_apply")
        elif s == "stun":
            if self.t >= e.stun_icd.get(o.uid, -1):
                e.stun_until = max(e.stun_until, self.t + p["dur"] * e.control_factor())
                e.stun_icd[o.uid] = self.t + p.get("icd", 0)
                subs = o.slots.get("stun", [])
                if subs:
                    self.run_event(subs, e, e.x, Ctx(gen=ctx.gen, budget=ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult), carrier="status_apply")
        elif s == "cold":
            v = cur or e.st.setdefault(key, {"op": o, "stacks": 0, "left": self.effects.duration(4.0)})
            v["stacks"] += p["per_hit"]
            v["left"] = self.effects.duration(4.0)
            thr = p["threshold"] - (INTER["wet_freezes_faster"]["effect"]["threshold_minus"] if e.has("wet") else 0)
            if p.get("freeze") and self.effects.effective(e,v["stacks"]) >= max(1, thr):
                v["stacks"] = 0
                self.freeze(e, o, p["freeze"], ctx)
                if p.get("nova_r"):
                    for n in self.alive():
                        if n.id != e.id and abs(n.x - e.x) <= p["nova_r"]:
                            self.stats["nova_frozen"] += 1
                            self.freeze(n, o, p["freeze"] * 0.5, ctx, nova=True)
                            nsubs = o.slots.get("nova", [])
                            if nsubs:
                                self.run_event(nsubs, n, n.x, Ctx(gen=ctx.gen, budget=ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult), carrier="impact_area")
        elif s == "charge":
            v = cur or e.st.setdefault(key, {"op": o, "stacks": 0, "left": self.effects.duration(4.0)})
            v["stacks"] += 1
            v["left"] = self.effects.duration(4.0)
            if self.effects.effective(e,v["stacks"]) >= p["max"]:
                v["stacks"] = 0
                self.stats["discharges"] += 1
                self.deal(e, p["burst"], "electric", ctx, cause="discharge")
                if e.alive and p.get("stun"):
                    e.stun_until = max(e.stun_until, self.t + self.effects.duration(p["stun"]) * e.control_factor())
                subs = o.slots.get("discharge", [])
                if subs and e.alive:
                    self.run_event(subs, e, e.x, Ctx(gen=ctx.gen, budget=ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult), carrier="threshold")
        elif s == "poison":
            mx = int(p.get("max_stacks", 1))
            if cur:
                was = cur["stacks"]
                cur["stacks"] = min(mx, cur["stacks"] + stacks)
                cur["left"] = p["dur"]
                if mx > 1 and was < mx <= self.effects.effective(e,cur["stacks"]):
                    subs = o.slots.get("threshold", [])
                    if subs:
                        self.run_event(subs, e, e.x, Ctx(gen=ctx.gen, budget=ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult), carrier="threshold")
            else:
                e.st[key] = {"op": o, "stacks": min(mx, stacks), "left": p["dur"], "next": 1.0, "gen": ctx.gen, "tower": ctx.tower}
                if self.effects.has('L04') and self.effects.effective(e,min(mx,stacks))>=mx:
                    subs=o.slots.get('threshold',[])
                    if subs: self.run_event(subs,e,e.x,replace(ctx, direct_hit=False),carrier='threshold')
        elif s == "bleed":
            mx = int(p.get("max_int", 1))
            if cur:
                was = cur["int"]
                cur["int"] = min(mx, cur["int"] + 1)
                cur["left"] = p["dur"]
                if mx > 1 and was < mx <= self.effects.effective(e,cur["int"]):
                    subs = o.slots.get("threshold", [])
                    if subs:
                        self.run_event(subs, e, e.x, Ctx(gen=ctx.gen, budget=ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult), carrier="threshold")
                    if p.get("rupture"):
                        self.stats["ruptures"] += 1
                        cur["int"] = 1
                        self.deal(e, p["rupture"], "blood", ctx, cause="rupture")
                        rs = o.slots.get("rupture", [])
                        if rs and e.alive:
                            self.run_event(rs, e, e.x, Ctx(gen=ctx.gen, budget=ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult), carrier="impact_hit")
            else:
                e.st[key] = {"op": o, "int": 1, "left": p["dur"], "acc": 0.0, "gen": ctx.gen, "tower": ctx.tower}
                if self.effects.has('L04') and self.effects.effective(e,1)>=mx:
                    subs=o.slots.get('threshold',[])
                    if subs: self.run_event(subs,e,e.x,replace(ctx,direct_hit=False),carrier='threshold')
                    if p.get('rupture'):
                        self.stats['ruptures']+=1
                        self.deal(e,p['rupture'],'blood',ctx,cause='rupture')
                        rs=o.slots.get('rupture',[])
                        if rs and e.alive: self.run_event(rs,e,e.x,replace(ctx,direct_hit=False),carrier='impact_hit')

        self.effects.applied(e,o,ctx,artifact_before)

    def freeze(self, e: Enemy, o, dur, ctx: Ctx, nova=False):
        if self.shield_delivery(e, ctx):
            return
        dur = self.effects.duration(dur) * e.control_factor()
        immunity = float(SPEC.get("statuses", {}).get("cold", {}).get("reapply_immunity_s", 0.0))
        if immunity > 0 and e.frozen_by is not None and self.t < e.frozen_until + immunity:
            self.stats["freeze_immune"] = self.stats.get("freeze_immune", 0) + 1
            return
        e.frozen_until = max(e.frozen_until, self.t + dur)
        if self.artifacts or hasattr(e,"artifact_frozen_child"):
            e.artifact_frozen_child=ctx.artifact_child or o.params.get("artifact_child",False)
        e.frozen_by = o
        e.frozen_tower = ctx.tower
        self.stats["frozen"] += 1
        subs = o.slots.get("freeze", [])
        if subs and not nova:
            self.effect_event(subs, e, ctx)

    def tick_statuses(self, e: Enemy, dt):
        for key in list(e.st.keys()):
            if key not in e.st:
                continue
            v = e.st[key]
            v["left"] -= dt
            s = key[0]
            if s == "burn":
                p = v["op"].params
                # Standing still / frozen: move() never fires its distance step, so refresh the same strip
                # piece on a short timer instead (matches scripts/combat.gd tick_statuses).
                if p.get("trail_dps") and self.t - v.get("last_drop_t", -1e9) >= p.get("trail_dur", 1.0) * 0.5:
                    v["last_drop"] = e.x
                    v["last_drop_t"] = self.t
                    self.add_field(Field(e.x - 0.15, p["trail_r"], p["trail_dur"],
                                         [_dmg_op(p["trail_dps"], "fire", "trail")], v["op"].slots.get("trail", []),
                                         v["gen"], "fire_trail", v["tower"], next_tick=self.t + 0.3,
                                         **self.field_event_data(v["op"])), "burn")
            elif s == "trailing":
                if self.t - v.get("last_drop_t", -1e9) >= v["op"].params.get("dur", 1.0) * 0.5:
                    self.trailing_drop(e, v)
            if s in ("burn", "poison"):
                v["next"] -= dt
                if v["next"] <= 1e-9 and v["left"] > -dt:
                    v["next"] += REF["tick_s"]
                    op = v["op"]
                    if s == "burn":
                        dmg, el = v["dps"], "fire"
                    else:
                        dmg, el = op.params["dps"] * (1 + op.params.get("stack_bonus", 0.5) * (self.effects.effective(e,v["stacks"],op.params.get("max_stacks",1)+self.effects.param("L01","poison_cap_bonus",0)) - 1)), "poison"
                    # a status instance propagates at most once (its first tick); later ticks only pay out
                    gen = v["gen"] if not v.get("spread") else no_spread_gen()
                    v["spread"] = True
                    root = Ctx(gen=gen, budget={"left": BUD["applications_per_root_event"]}, tag="tick",
                               carried=[op], tower=v["tower"])
                    root.reaction_queue = []
                    root.conv = {"real": 0.0}
                    root.converters = [o for o in op.slots.get("tick", []) if o.family == "ManaSiphon"]
                    subs = op.slots.get("tick", [])
                    pre = self.phase_ops(subs, "pre_tick_damage", True)
                    post = self.phase_ops(subs, "pre_tick_damage", False)
                    real0 = self.stats["damage_capped"]
                    if pre:
                        self.stats["phase.pre_tick_damage"] += len(pre)
                        self.run_event(pre, e, e.x, root, carrier="dot_tick")
                    self.deal(e, dmg, el, root, cause=f"{s}_tick",
                              armor_bypass=op.params.get("armor_bypass", 0.0) if s == "poison" else 0.0)
                    if e.alive and post:
                        self.run_event(post, e, e.x, root, carrier="dot_tick")
                    dealt = self.stats["damage_capped"] - real0
                    self.settle_reactions(root, dealt, max(0.0, dealt - root.conv["real"]))
                    if not e.alive:
                        return
            if v["left"] <= 0 and key in e.st:
                self.effects.expiring(e,key,v)
                del e.st[key]

    # -- movement
    def move(self, e: Enemy, dist, forced: bool, ctx=None):
        e.x += dist if not forced else -dist
        event_budget = ctx.budget if ctx is not None else self._field_budget if self._field_budget is not None else {"left": BUD["applications_per_root_event"]}
        for f in list(self.fields):
            self.sync_field(f, "pushed_out" if forced else "walked_out", event_budget=event_budget, moved_enemy=e)
        for key, v in list(e.st.items()):
            if key[0] == "bleed" and e.alive:
                p = v["op"].params
                dmg = p["per_tile"] * dist * (1 + p.get("int_step", 0.25) * (self.effects.effective(e,v["int"],p.get("max_int",1)) - 1))
                self.stats["bleed_forced" if forced else "bleed_walk"] += dmg
                c = Ctx(gen=v["gen"], budget={"left": BUD["applications_per_root_event"]}, tag="move", tower=v["tower"])
                self.deal(e, dmg, "blood", c, cause="bleed_move")
                v["acc"] += dist
                while v["acc"] >= 1.0 and e.alive:
                    v["acc"] -= 1.0
                    subs = v["op"].slots.get("move", [])
                    if subs:
                        self.run_event(subs, e, e.x, c, carrier="movement")
            if key[0] == "burn" and e.alive and not forced:
                p = v["op"].params
                if p.get("trail_dps") and abs(e.x - v["last_drop"]) >= p.get("trail_r", 0.35):
                    v["last_drop"] = e.x
                    v["last_drop_t"] = self.t
                    self.add_field(Field(e.x - 0.15, p["trail_r"], p["trail_dur"],
                                         [_dmg_op(p["trail_dps"], "fire", "trail")], v["op"].slots.get("trail", []),
                                         v["gen"], "fire_trail", v["tower"], next_tick=self.t + 0.3,
                                         **self.field_event_data(v["op"])), "burn", event_budget=event_budget)
            if key[0] == "trailing" and e.alive and not forced:
                if abs(e.x - v["last_drop"]) >= v["op"].params["r"]:
                    self.trailing_drop(e, v)

    def push(self, e: Enemy, o, ctx: Ctx):
        if self.shield_delivery(e, ctx):
            return
        subs = o.slots.get("push", [])
        pre = self.phase_ops(subs, "before_force_move", True)
        if pre:
            self.stats["phase.before_force_move"] += len(pre)
            self.run_event(pre, e, e.x, Ctx(ctx.gen, ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult))
        if not e.alive:
            return
        d = o.params["dist"] * min(1.0, ctx.power) * e.control_factor()
        if e.has("burn"):
            d *= INTER["burning_push"]["effect"]["dist_mult"]
        if self.t < e.frozen_until:
            d *= INTER["frozen_pushed_short"]["effect"]["dist_mult"]
        self.stats["push.with_bleed" if e.has("bleed") else "push.without_bleed"] += 1
        self.stats["pushed_tiles"] += d
        self.move(e, d, forced=True, ctx=ctx)
        post = self.phase_ops(subs, "before_force_move", False)
        if post and e.alive:
            self.run_event(post, e, e.x, Ctx(gen=ctx.gen, budget=ctx.budget, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult), carrier="forced_move")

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
            self.stats["shield_blocked_statuses"] = self.stats.get("shield_blocked_statuses", 0) + 1
            return
        # A picked ability whose own slot is "trail" (generic authored property, e.g. fire_trail)
        # gives the TARGET a trailing condition instead of one field at the hit point: Godot parity
        # in scripts/combat.gd _grant_trailing/_trailing_drop.
        key = ("trailing", o.uid)
        dur = self.effects.duration(o.params.get("dur", 1.0))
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
        self.make_field(e.x, v["op"], Ctx(gen=v["gen"], budget={"left": BUD["applications_per_root_event"]},
                                           tower=v["tower"], power=v["power"]))

    def make_field(self, x, o, ctx: Ctx):
        p = o.params
        nat = [_inline_op(n, o) for n in p.get("native", [])]
        tick_slot = p.get("tick_slot", "field")
        subs = [] if o.slot_meta.get(tick_slot, {}).get("carrier") in ("field_enter", "field_exit") else o.slots.get(tick_slot, [])
        self.add_field(Field(x, p["r"], p["dur"], nat, subs, ctx.gen, p["kind"], ctx.tower,
                             next_tick=self.t, power=ctx.power, picked=p.get("delivery") == "event_position", source_uid=o.uid, artifact_child=ctx.artifact_child, artifact_status_mult=ctx.artifact_status_mult, **self.field_event_data(o)), "hit", event_budget=ctx.budget)

    def add_field(self, f: Field, origin: str, event_budget=None):
        self.effects.prepare_field(f)
        if self.artifacts:
            for existing in self.fields:
                if (existing.x,existing.tower,existing.kind,existing.source_uid,existing.artifact_child)==(f.x,f.tower,f.kind,f.source_uid,f.artifact_child):
                    existing.left=max(existing.left,f.left)
                    existing.duration=max(existing.duration,f.duration)
                    return
        mine = [x for x in self.fields if x.tower == f.tower]
        while len(mine) >= BUD["fields_per_tower"]:
            self.remove_field(mine[0], "field_replaced", event_budget=event_budget)
            mine = [x for x in self.fields if x.tower == f.tower]
        self._field_seq += 1
        f.instance_id = self._field_seq
        self.fields.append(f)
        self.sync_field(f, event_budget=event_budget)
        self.effects.extend_field(f,origin,event_budget)
        self.stats["fields"][f.kind] = self.stats["fields"].get(f.kind, 0) + 1
        self.stats["fields_from"][origin] = self.stats["fields_from"].get(origin, 0) + 1

    def field_transition(self, f, e, entering, reason, budget=None):
        # Membership is committed before dispatch: nested movement/removal cannot repeat it.
        if entering:
            f.members[e.id] = e
            f.admitted[e.id] = self.t + 1e-9 >= f.reentry_until.get(e.id, -1)
            if f.admitted[e.id]:
                f.reentry_until[e.id] = self.t + BUD.get("field_reentry_icd_s", 1.0)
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
        entries = f.event_entries.get(carrier, [{"ops":f.event_ops.get(carrier, []),
                                                  "meta":f.event_meta.get(carrier, {})}])
        config = SPEC.get("field_events", {})
        previous_budget = self._field_budget
        self._field_budget = previous_budget if previous_budget is not None else budget if budget is not None else {"left": BUD["applications_per_root_event"]}
        try:
            for entry in entries:
                ops, meta = entry["ops"], entry["meta"]
                if not entering and reason not in meta.get("exit_reasons", config.get("default_exit_reasons", ["walked_out", "pushed_out", "field_expired"])):
                    continue
                if not ops or f.gen + 1 > BUD.get("max_generation_hard", 8):
                    continue
                terminal = reason in ("died", "leaked", "despawned")
                if terminal or not e.alive or e.leaked:
                    if not meta.get("allow_dead", config.get("allow_dead", False)):
                        continue
                    target = e if not e.alive else None
                else:
                    target = e
                self.run_event(ops, target, e.x, Ctx(f.gen + 1, self._field_budget,
                               power=f.power, tower=f.tower, tag=carrier, artifact_child=f.artifact_child, artifact_status_mult=f.artifact_status_mult), carrier=carrier)
        finally:
            self._field_budget = previous_budget

    def sync_field(self, f, reason="walked_out", event_budget=None, moved_enemy=None):
        if f not in self.fields:
            return
        budget = event_budget if event_budget is not None else {"left": BUD["applications_per_root_event"]}
        if moved_enemy is None:
            for eid, deadline in list(f.reentry_until.items()):
                if eid not in f.members and deadline <= self.t + 1e-9:
                    f.reentry_until.pop(eid, None)
            current = {e.id: e for e in self.alive() if abs(e.x - f.x) <= f.r}
            previous = list(f.members.items())
        else:
            e = moved_enemy
            current = {e.id:e} if e.alive and not e.leaked and abs(e.x - f.x) <= f.r else {}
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
            if eid not in f.members and e.alive and not e.leaked and (moved_enemy is not None or e in self.enemies) and abs(e.x - f.x) <= f.r:
                self.field_transition(f, e, True, "entered", budget)

    def remove_enemy_from_fields(self, e, reason="despawned", event_budget=None):
        budget = self._field_budget if self._field_budget is not None else event_budget if event_budget is not None else {"left": BUD["applications_per_root_event"]}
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
        budget = event_budget if event_budget is not None else {"left": BUD["applications_per_root_event"]}
        for e in list(f.members.values()):
            self.field_transition(f, e, False, reason, budget)
        f.reentry_until.clear()
        f.admitted.clear()

    # -- propagators (carry the event payload to new targets)
    def propagate(self, p, carry, target, pos, ctx: Ctx):
        fam, P = p.family, p.params
        reaction = ctx.budget.get("interaction_retargets", {}).get(P.get("interaction"))
        visited = reaction["visited"] if reaction is not None else ({target.id} if target else set())
        if reaction is not None:
            reaction["busy"] = True
        if fam == "Pierce":
            for state in self.retarget_states(carry, ctx):
                visited.update(state["visited"])
        # v2: selected enablers merge with the carried payload for one target application.
        # Remaining nested sub-events stay breadth-first. v1 delivers those after each hop.
        deferred = [] if resolver.model(SPEC) == "v2" else None

        def sub(ops, n, c, carrier):
            if deferred is None:
                self.run_event(ops, n, n.x, c, carrier=carrier)
            else:
                deferred.append((ops, n, c, carrier))

        def transfer(carry, ops, n, c, carrier):
            pre = self.gate(self.phase_ops(ops, "pre_damage", True), c)
            post = self.phase_ops(ops, "pre_damage", False)
            # Stable merge of compiler order, with carried ops winning equal priority like Godot.
            merged, i, j = [], 0, 0
            while i < len(carry) or j < len(pre):
                if j >= len(pre) or (i < len(carry) and carry[i].params.get("event_order", 1050) <= pre[j].params["event_order"]):
                    merged.append(carry[i])
                    i += 1
                else:
                    merged.append(pre[j])
                    j += 1
            self.apply_payload(merged, n, c)
            sub(post, n, c, carrier)

        def nxt(power):
            self.diag["prop_targets"][p.depth] = self.diag["prop_targets"].get(p.depth, 0) + 1
            return Ctx(gen=ctx.gen + 1, budget=ctx.budget, power=power, tower=ctx.tower, mini_attack=ctx.mini_attack, artifact_child=ctx.artifact_child, artifact_repeat=ctx.artifact_repeat, artifact_status_mult=ctx.artifact_status_mult)
        if fam == "ChainTransfer":
            cur = target
            for k in range(1, int(P["hops"]) + 1):
                if cur is None:
                    break
                if reaction is not None and (reaction["left"] <= 0 or ctx.budget["left"] <= 0 or not self.interaction_target(cur, INTER[P["interaction"]]["if_target"])):
                    break
                for state in self.retarget_states(carry, ctx):
                    visited.update(state["visited"])
                rng = BUD["chain_range_tiles"] * (INTER["wet_conducts"]["effect"]["chain_range_mult"] if cur.has("wet") else 1)
                if reaction is not None:
                    rng = P["range"]
                n = self.nearest(cur.x, exclude=visited, within=rng, prefer="wet" if reaction is None else None)
                if n is None:
                    break
                visited.add(n.id)
                if reaction is not None:
                    reaction["left"] -= 1
                c = nxt(ctx.power * P["power"] ** k)
                transfer(carry, p.slots.get("jump", []), n, c, "retarget")
                self._hop(p.verb or "seker")
                cur = n
        elif fam == "Pierce":
            for k in range(1, int(P["n"]) + 1):
                for state in self.retarget_states(carry, ctx):
                    visited.update(state["visited"])
                n = self.nearest(target.x if target else pos, exclude=visited, within=0.9)
                if n is None:
                    break
                visited.add(n.id)
                c = nxt(ctx.power * P["power"] ** k)
                transfer(carry, p.slots.get("pierce", []), n, c, "retarget")
                self._hop("ışın deler")
        elif fam == "AreaImpact":
            # carried payload hits the others; the area's own grafts hit everyone inside (main target too)
            c = nxt(ctx.power * P["frac"])
            for n in self.alive():
                if abs(n.x - pos) > P["r"] and n.id not in visited:
                    continue
                if n.id not in visited:
                    transfer(carry, p.slots.get("area", []), n, c, "impact_area")
                else:
                    sub(p.slots.get("area", []), n, c, "impact_area")
        elif fam == "SpawnFragments":
            for i in range(int(P["n"])):
                n = self.nearest(pos, exclude=visited, within=1.0)
                if n is None:
                    break
                visited.add(n.id)
                c = nxt(ctx.power * P["frac"])
                transfer(carry, p.slots.get("fragment", []), n, c, "retarget")
                self._hop("parça")
        elif fam == "MultiImpact":
            for i in range(int(P["n"])):
                px = pos + P["spread"] * (1 if i % 2 == 0 else -1) * (1 + i // 2)
                n = self.nearest(px, exclude=visited, within=0.35)
                if n is None:
                    continue
                visited.add(n.id)
                c = nxt(ctx.power * P["frac"])
                transfer(carry, p.slots.get("mini", []), n, c, "impact_hit")
        if reaction is not None:
            reaction["busy"] = False
        for ops, n, c, carrier in deferred or []:
            self.run_event(ops, n, n.x, c, carrier=carrier)


    def _hop(self, verb):
        self.stats["hops"][verb] = self.stats["hops"].get(verb, 0) + 1


def gen_limit(p) -> int:
    """Generations a propagator may run below. v1: max_generation. v2: authored nesting consumes one generation
    per recipe level, so a propagator of depth d gets max_generation + (d - 1), capped by max_generation_hard."""
    if resolver.model(SPEC) == "v1":
        return BUD["max_generation"]
    return min(BUD["max_generation"] + max(0, p.depth - 1), BUD["max_generation_hard"])


def no_spread_gen() -> int:
    """Generation used for the later ticks of a status (it spreads only on its first tick)."""
    return BUD["max_generation"] if resolver.model(SPEC) == "v1" else BUD["max_generation_hard"]


def mana_node_key(tower, uid):
    """One income cap per producing Mana rune node: tower + the node's recipe path (uid without the op key)."""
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

class Tower:
    def __init__(self, world: World, tid: int, x: float, c):
        self.w, self.id, self.x, self.c = world, tid, x, c
        self.rune = SPEC["runes"][c.root.rune]
        self.kind = self.rune["kind"]
        # depth-0 summon / armour ops drive the host runtime; grafted (mini) summons stay in the event ops
        self.hit_ops = [o for o in c.ops if o.depth > 0 or (o.family not in HOST_ONLY and o.family != "ModifyIncomingDamage")]
        self.summon = next((o for o in c.ops if o.family in HOST_ONLY and o.depth == 0), None)
        self.artifact_echo_count = 0
        self.timer = 0.3
        self.entity = None
        self.beetles = []
        self.verb_tag = self.kind
        self.target = None

    def pick(self):
        """Sticky 'first' targeting: keep the current target while it stays in range."""
        tg = self.in_range()
        if self.target is not None and self.target in tg:
            return self.target
        self.target = tg[0] if tg else None
        return self.target

    def in_range(self):
        r = REF["tower_range_tiles"]
        off = REF["tower_offset_from_path_tiles"]
        es = [e for e in self.w.alive() if math.hypot(e.x - self.x, off) <= r]
        return sorted(es, key=lambda e: (-e.x, e.id))

    def root_ctx(self, tag="hit"):
        return Ctx(gen=0, budget={"left": BUD["applications_per_root_event"]}, tag=tag, tower=self.id, direct_hit=self.kind in ("projectile","beam","meteor"))

    def update(self, dt):
        w = self.w
        self.timer -= dt
        if w.effects.has('L03') and self.kind in ('volcano','golem','hive','meteor'):
            if self.timer<=0:
                target=self.pick()
                if target is not None and w.can_spawn(self.id):
                    op=copy.deepcopy(self.summon)
                    op.params.update(picked=1,native_legion=True)
                    op.slots['attack']=self.hit_ops
                    if self.kind == 'golem':
                        op.slots['incoming'] = [o for o in self.c.ops if o.family == 'ModifyIncomingDamage']
                    w.spawn_mini(op,target,target.x,self.root_ctx())
                    self.timer=op.params['period'] if self.kind=='meteor' else op.params['life']+1.5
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
                    land = t.x + REF["wave"]["speed_tiles_s"] * P["delay"] * 0.9
                    w.stats["summons"]["meteor"] = w.stats["summons"].get("meteor", 0) + 1

                    def impact(land=land):
                        n = w.nearest(land, within=0.35)
                        w.run_event(self.hit_ops, n, land, self.root_ctx(), carrier="impact_hit")
                    w.later(P["delay"], impact)
        elif self.kind == "volcano":
            self.update_volcano(dt)
        elif self.kind == "golem":
            self.update_golem(dt)
        elif self.kind == "hive":
            self.update_hive(dt)

    # volcano: a mountain spouting lava blobs around itself
    def update_volcano(self, dt):
        w, P = self.w, self.summon.params
        v = self.entity
        if v is None:
            if self.timer <= 0:
                tg = self.in_range()
                if tg:
                    self.entity = {"x": tg[0].x + 1.0, "left": P["life"], "next": 0.5}
                    w.stats["summons"]["volcano"] = w.stats["summons"].get("volcano", 0) + 1
            return
        v["left"] -= dt
        v["next"] -= dt
        if v["left"] <= 0:
            self.entity = None
            self.timer = 1.0
            return
        if v["next"] <= 0:
            v["next"] = P["period"]
            near = sorted([e for e in w.alive() if abs(e.x - v["x"]) <= P["reach"]], key=lambda e: (abs(e.x - v["x"]), e.id))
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

    # golem: walks to the nearest enemy and punches
    def update_golem(self, dt):
        w, P = self.w, self.summon.params
        g = self.entity
        if g is None:
            if self.timer <= 0 and self.in_range():
                self.entity = {"x": self.x, "left": P["life"], "cd": 0.0, "n": 0, "target": None}
                golem_defense.start(w, self.entity, P, self.c.ops)
                w.stats["summons"]["golem"] = w.stats["summons"].get("golem", 0) + 1
            return
        g["left"] -= dt
        g["cd"] -= dt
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
            if P.get("slam_r") and P.get("slam_every") and g["n"] % int(P["slam_every"]) == 0:
                dmg = [o for o in self.hit_ops if o.family == "Damage" and o.depth == 0]
                subs = self.summon.slots.get("slam", [])
                for e in [e for e in w.alive() if abs(e.x - g["x"]) <= P["slam_r"]]:
                    w.run_event(dmg + subs, e, e.x, self.root_ctx("slam"), carrier="impact_area")
            else:
                w.run_event(self.hit_ops, t, t.x, self.root_ctx("punch"), carrier="entity_attack")

    # hive: nest + beetles
    def update_hive(self, dt):
        w, P = self.w, self.summon.params
        h = self.entity
        if h is None:
            if self.timer <= 0:
                tg = self.in_range()
                if tg:
                    self.entity = {"x": tg[0].x + 1.5, "left": P["life"], "spawn": 0.0, "extra": 0, "mark": None}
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
            b["cd"] -= dt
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
                if was and not t.alive and P.get("brood") and h["extra"] < BUD["extra_beetles_from_brood"]:
                    h["extra"] += 1
                    self.spawn_beetle(h)

    def spawn_beetle(self, h):
        w = self.w
        b = {"x": h["x"], "cd": 0.0, "t": None}
        b["pending_birth"] = w.birth_pending(self.summon, h["x"], self.root_ctx("birth"))
        self.beetles.append(b)



def simulate(recipes, **kw) -> dict:
    if isinstance(recipes, str):
        recipes = [recipes]
    w = World(recipes, **kw)
    s = w.run()
    s["seconds"] = round(w.t, 2)
    s["dps"] = round(s["damage"] / w.t, 2)
    s["dps_capped"] = round(s["damage_capped"] / w.t, 2)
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
