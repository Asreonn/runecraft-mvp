"""Generic route-space propagation and fields; the Python path is one dimensional.

No lane collision or visibility geometry is simulated here. Route identity, spawn
floor, fixed anchors, delivery ownership and actual travel still match runtime.
"""
from copy import copy
from dataclasses import replace
from math import floor

import sim_geometry

EPS = 1e-9
ROUTE_CARRY_FAMILIES = frozenset({"Damage", "ApplyStatus", "ForceMove", "ModifyIncomingDamage", "ManaSiphon", "ThresholdCounter"})


def count(w, key, amount=1):
    w.stats[key] = w.stats.get(key, 0) + amount


def active(e):
    return (e is not None and e.alive and not e.leaked and getattr(e, "explored", True)
            and e.x >= float(e.spawn_s) - EPS)


def route_payload(w, payload):
    # Propagators and field creators never recursively become their own payload.
    return [o for o in payload if o.family in ROUTE_CARRY_FAMILIES]


def capture(w, ctx, target, pos):
    """Capture the source before damage/movement, even for a lethal source hit."""
    return replace(ctx, path_s=target.x if target is not None else (ctx.path_s if ctx.path_s is not None else pos),
                   route_id=getattr(target, "route_id", ctx.route_id) if target is not None else ctx.route_id,
                   route_seed_eid=target.id if target is not None else -1)


def members(w, anchor, radius, route_id, exclude=-1):
    return sorted((e for e in w.alive() if active(e) and e.id != exclude
                   and e.route_id == route_id and abs(e.x - anchor) <= radius + EPS),
                  key=lambda e: (abs(e.x - anchor), e.id))


def field_contains(f, e):
    return active(e) and e.route_id == f.route_id and abs(e.x - f.anchor_s) <= f.r + EPS


def contact(w, ctx, uid, eid):
    w.delivery_seq += 1
    return replace(ctx, hit_uid=uid, valid_hit_uid=uid, hit_event="", hit_target=-1,
                   delivery=w.delivery_seq, route_seed_eid=eid, route_pressure_nodes={}, route_pressure_applied=frozenset())


def control_config(w):
    return w.vnext.get("route_control", {})


def regenerate(w, e, distance):
    if distance <= 0:
        return
    cfg = control_config(w)
    cap = float(cfg.get("credit_max", 1.0))
    e.natural_forward += distance
    count(w, "route.walked", distance)
    e.rewind_credit = min(cap, e.rewind_credit + distance * float(cfg.get("regen_per_tile", 0.25)))


def move_route(w, e, delta, ctx):
    if not active(e) or e.x >= w.route_end - 0.02 - EPS or w.shield_delivery(e, ctx):
        count(w, "route.move.blocked")
        return 0.0
    delta *= max(0.0, min(1.0, ctx.power)) * e.control_factor()
    if w.t < e.frozen_until:
        from sim import INTER
        delta *= float(INTER["frozen_pushed_short"]["effect"]["dist_mult"])
    cap = float(control_config(w).get("credit_max", 1.0))
    if delta < 0:
        delta *= max(0.0, min(1.0, e.rewind_credit / cap)) if cap > 0 else 0.0
        delta = max(delta, -max(0.0, e.rewind_credit))
    start = e.x
    end = min(w.route_end - 0.02, max(e.spawn_s, start + delta))
    actual = end - start
    if abs(actual) <= EPS:
        count(w, "route.move.zero")
        return 0.0
    # Debit before bleed callbacks: a nested source cannot spend this credit twice.
    if actual < 0:
        e.rewind_credit = max(0.0, e.rewind_credit + actual)
        e.route_rewound -= actual
        count(w, "route.backward", -actual)
        count(w, "route.rewound", -actual)
    else:
        count(w, "route.forward", actual)
        count(w, "route.pulled_forward", actual)
    w.move(e, -actual, forced=True, ctx=ctx)
    count(w, "route.actual_travel", abs(actual))
    return actual


def movement_phases(ops):
    phases = {"before_force_move", "pre_damage", "pre_tick_damage"}
    return ([o for o in ops if o.params.get("event_phase") in phases],
            [o for o in ops if o.params.get("event_phase") not in phases])


def begin_movement_delivery(w):
    w._route_defer_level += 1


def finish_movement_delivery(w):
    w._route_defer_level -= 1
    if w._route_defer_level:
        return
    while w._route_field_transitions:
        transitions = w._route_field_transitions
        w._route_field_transitions = []
        for f, e, entering, reason, budget in transitions:
            w.deliver_field_transition(f, e, entering, reason, budget)


def route_pressure(w, op, ctx):
    # Context copies share the per-node receipt, so the route producer and its
    # carried operations count once per node while distinct donor nodes count.
    return min(1.0, max(0.0, w.pressure_hit(op, ctx)))


def mark_pressure_applied(op, ctx):
    pr = op.params.get("pressure", {})
    if pr:
        ctx.route_pressure_applied = ctx.route_pressure_applied | {f"{ctx.tower}|{pr.get('node', '')}"}


def gather(w, p, carry, target, pos, ctx):
    import resolver
    import v3_mods
    P = p.params
    if ctx.path_s is None or not w.route_active:
        count(w, "route.no_route")
        return
    anchor = ctx.path_s
    bm = getattr(w, "mods", None)
    rune_id = str(getattr(p, "rune", "wind"))
    radius = float(P.get("route_radius", 0.5))
    if bm is not None and bm.any("v3_wind_gather_radius"):
        radius = bm.value("v3_wind_gather_radius", radius, {"rune": rune_id})
    gather_dist = float(P.get("dist", 0.0))
    if bm is not None and bm.any("v3_wind_gather_strength"):
        gather_dist = bm.value("v3_wind_gather_strength", gather_dist, {"rune": rune_id})
    snapshot = [(e, e.x) for e in members(w, anchor, radius, ctx.route_id,
                      ctx.route_seed_eid if P.get("exclude_seed", True) else -1)]
    subs = p.slots.get("gather", [])
    pre, post = movement_phases(subs)
    for e, source_s in snapshot:
        if not active(e):
            continue
        uid = w.next_hit_uid(f"gather|{p.uid}", e.id)
        c = w.delivery_ctx(replace(contact(w, ctx, uid, e.id), path_s=source_s), e)
        c.power *= float(P.get("scale", 1.0)) * route_pressure(w, p, c)
        mark_pressure_applied(p, c)
        if w.shield_delivery(e, c):
            count(w, "route.move.blocked")
            continue
        dist = min(abs(anchor - source_s), max(0.0, gather_dist))
        if dist <= EPS:
            continue
        delta = (1 if anchor > source_s else -1) * dist
        # Do not manufacture a pre-phase gather event for fully resisted or
        # exhausted requests. Physical blockers are a Godot-only limitation.
        if c.power <= EPS or e.control_factor() <= EPS or (delta < 0 and e.rewind_credit <= EPS):
            count(w, "prop.PathGather.move_rejected")
            continue
        if pre:
            w.run_event(pre, e, e.x, c, carrier="forced_move")
        if not active(e):
            continue
        begin_movement_delivery(w)
        try:
            actual = move_route(w, e, delta, c)
            if abs(actual) > EPS:
                count(w, "prop.PathGather.hit")
                if active(e) and bm is not None and bm.has_entry("v3_wind_gather_wet", {"rune": "wind"}):
                    wp = bm.entry_params("v3_wind_gather_wet", {"rune": "wind"})
                    w_op = resolver.Op(uid="v3_wind_wet", family="ApplyStatus",
                                       params={"status": "wet", "dur": float(wp.get("wet_s", 2.0))},
                                       rune="wind", grade=1, depth=0, abilities=[])
                    w.apply_status(e, w_op, c)
                    count(w, "v3.wind_gather_wet")
                if active(e) and v3_mods.has_art(w, "V3_STORM_CLOUD"):
                    sc_s = v3_mods.v3_artifact_param("V3_STORM_CLOUD", "s", 2.0)
                    sc_cond = resolver.Op(uid="v3_storm_cloud_cond", family="ApplyStatus",
                                          params={"status": "conductive", "dur": sc_s},
                                          rune="wind", grade=1, depth=0, abilities=[])
                    sc_wet = resolver.Op(uid="v3_storm_cloud_wet", family="ApplyStatus",
                                         params={"status": "wet", "dur": sc_s},
                                         rune="wind", grade=1, depth=0, abilities=[])
                    w.apply_status(e, sc_cond, c)
                    w.apply_status(e, sc_wet, c)
                    count(w, "v3.storm_cloud")
                if post and active(e):
                    c.carried = []
                    w.run_event(post, e, e.x, c, carrier="forced_move")
        finally:
            finish_movement_delivery(w)


def stream(w, p, carry, target, pos, ctx):
    P = p.params
    if ctx.path_s is None or not w.route_active:
        count(w, "route.no_route")
        return
    w._route_seq += 1
    c = w.child_ctx(ctx, ctx.gen + 1, ctx.power * float(P.get("frac", 1.0)) * float(P.get("scale", 1.0)))
    w.route_streams.append(dict(id=w._route_seq, anchor=ctx.path_s, route_id=ctx.route_id,
        distance=0.0, length=max(0.0, float(P.get("length", 1.0))), speed=max(0.0, float(P.get("speed", 2.0))),
        width=max(0.0, float(P.get("front_width", 0.15))), direction=-1 if float(P.get("direction", -1)) < 0 else 1,
        visited={ctx.route_seed_eid}, op=p, ctx=c, carry=route_payload(w, carry) if P.get("carry_host", True) else [],
        carry_base_power=ctx.power * float(P.get("frac", 1.0)),
        subs=p.slots.get("pass", []), natives=w._natives(p), tower=ctx.tower,
        epoch=w.mini_owner_epochs.get(ctx.tower, 0)))
    count(w, "prop.PathStream.start")


def step_streams(w, dt):
    for s in list(w.route_streams):
        if w.mini_owner_epochs.get(s["tower"], 0) != s["epoch"] or not w.route_active:
            w.route_streams.remove(s)
            continue
        prev = s["distance"]
        s["distance"] = min(s["length"], prev + s["speed"] * dt)
        lo, hi = max(0.0, prev - s["width"] * 0.5), s["distance"] + s["width"] * 0.5
        targets = sorted(((e.x - s["anchor"]) * s["direction"], e.id, e, e.x) for e in w.alive()
                         if active(e) and e.route_id == s["route_id"] and e.id not in s["visited"]
                         and lo - EPS <= (e.x - s["anchor"]) * s["direction"] <= hi + EPS)
        for _, _, e, source_s in targets:
            if not active(e) or w.mini_owner_epochs.get(s["tower"], 0) != s["epoch"]:
                continue
            s["visited"].add(e.id)
            count(w, "prop.PathStream.hit")
            uid = f"{s['op'].uid}|stream:{s['id']}|pass|{e.id}"
            c = w.delivery_ctx(replace(contact(w, s["ctx"], uid, e.id), path_s=source_s), e)
            route_factor = route_pressure(w, s["op"], c)
            c.power *= route_factor
            mark_pressure_applied(s["op"], c)
            pre, post = movement_phases(s["subs"])
            if pre:
                w.run_event(pre, e, e.x, c, carrier="retarget")
            begin_movement_delivery(w)
            try:
                if active(e) and s["carry"]:
                    carry_ctx = replace(c, power=s["carry_base_power"] * route_factor,
                        route_carry_node=str(s["op"].params.get("pressure", {}).get("node", "")),
                        route_carry_scale=float(s["op"].params.get("scale", 1.0)))
                    w.apply_payload(s["carry"], e, carry_ctx)
                if active(e) and s["natives"]:
                    w.apply_payload(s["natives"], e, c)
                if post:
                    pc = copy(c)
                    pc.carried = list(s["carry"])
                    w.run_event(post, e, e.x, pc, carrier="retarget")
            finally:
                finish_movement_delivery(w)
        if s in w.route_streams and s["distance"] >= s["length"] - EPS:
            w.route_streams.remove(s)


def make_field(w, x, o, ctx, Field):
    P = o.params
    if not w.route_active:
        count(w, "route.no_route")
        return
    anchor = ctx.path_s if ctx.path_s is not None else x
    interval = max(0.05, float(P.get("tick_interval", 0.5)))
    radius = float(P.get("route_radius", P.get("r", 0.5)))
    tags = {"rune": str(getattr(o, "rune", "")), "kind": str(P["kind"])}
    radius *= w.mods.value("field_radius", 1.0, tags)
    duration = float(P["dur"]) * w.mods.value("field_duration", 1.0, tags)
    # Route fields refresh by owner, authored source, and anchor cell.
    anchor_cell = floor(anchor + 0.5)
    for f in w.fields:
        if f.route_flow is not None and (f.tower, f.source_uid, f.kind, f.anchor_cell, f.route_id) == (ctx.tower, o.uid, P["kind"], anchor_cell, ctx.route_id):
            refresh_dur = duration * float(w.effects.param("R04", "field_duration_mult", 1.0))
            f.left = max(f.left, refresh_dur)
            f.dur = max(f.dur, refresh_dur)
            f.route_expires_at = max(f.route_expires_at, w.t + refresh_dur)
            count(w, "route.field.refresh")
            return
    base = w.with_lineage(ctx, o.uid)
    base.propagation_lineage = ctx.propagation_lineage | {o.uid}
    payload = ctx.route_payload if ctx.route_payload is not None else ctx.carried
    carry = route_payload(w, payload) if P.get("carry_host", False) else []
    f = Field(anchor, radius, duration, w._natives(o), o.slots.get(P.get("tick_slot", "field"), []),
              ctx.gen, P["kind"], ctx.tower, dur=duration, next_tick=w.t + interval,
              tick_interval=interval, power=ctx.power, picked=True, source_uid=o.uid,
              route_flow=dict(P["route_flow"]), anchor_s=anchor, anchor_cell=anchor_cell, route_id=ctx.route_id,
              route_ctx=base, route_carry=carry, route_op=o, route_epoch=w.mini_owner_epochs.get(ctx.tower, 0),
              artifact_child=ctx.artifact_child, artifact_status_mult=ctx.artifact_status_mult,
              **w.field_event_data(o))
    w.add_field(f, "hit", event_budget=ctx.budget)


def step_fields(w, dt):
    for f in list(w.fields):
        if f.route_flow is None:
            continue
        if not w.route_active or w.mini_owner_epochs.get(f.tower, 0) != f.route_epoch:
            w.remove_field(f, "despawned")
            continue
        f.left = f.route_expires_at - w.t
        expires_at = f.route_expires_at
        w.grow_field(f, max(0.0, min(w.t, expires_at) - max(w.t - dt, f.route_created_at)))
        while f in w.fields and f.next_tick <= min(w.t, expires_at) + EPS:
            f.route_tick += 1
            f.next_tick += f.tick_interval
            w.sync_field(f)
            snapshot = [(e, e.x) for e in members(w, f.anchor_s, f.r, f.route_id)]
            for e, source_s in snapshot:
                if f not in w.fields or not active(e):
                    continue
                uid = f"{f.source_uid}|field:{f.instance_id}|tick:{f.route_tick}|{e.id}"
                base = f.route_ctx
                c = replace(w.child_ctx(base, f.gen + 1, f.power),
                    lineage=set(base.propagation_lineage), propagation_lineage=base.propagation_lineage,
                    tag="field", path_s=source_s, route_id=f.route_id)
                c = w.delivery_ctx(contact(w, c, uid, e.id), e)
                pressure_factor = route_pressure(w, f.route_op, c)
                count(w, "route.field.contact")
                pre, post = movement_phases(f.subs)
                if pre:
                    w.run_event(pre, e, e.x, c, carrier="field")
                if not active(e):
                    continue
                dist = max(0.0, float(f.route_flow.get("dist", 0.0)))
                delta = max(-dist, min(dist, f.anchor_s - source_s)) if f.route_flow.get("mode", "rewind") == "converge" else -dist
                begin_movement_delivery(w)
                try:
                    move_route(w, e, delta, replace(c, power=c.power * pressure_factor))
                    power = c.power * float(f.route_op.params.get("frac", 1.0)) * pressure_factor
                    if active(e) and f.route_carry:
                        carry_ctx = replace(c, power=power,
                            route_carry_node=str(f.route_op.params.get("pressure", {}).get("node", "")),
                            route_carry_scale=float(f.route_op.params.get("scale", 1.0)))
                        mark_pressure_applied(f.route_op, carry_ctx)
                        w.apply_payload(f.route_carry, e, carry_ctx)
                    if active(e) and f.native:
                        w.apply_payload(f.native, e, c)
                    if post:
                        post_ctx = copy(c)
                        post_ctx.carried = list(f.route_carry)
                        w.run_event(post, e, e.x, post_ctx, carrier="field")
                finally:
                    finish_movement_delivery(w)
            count(w, "route.field.tick")
        if f in w.fields and f.left <= EPS:
            w.remove_field(f, "field_expired")
            w.effects.field_expired(f)
