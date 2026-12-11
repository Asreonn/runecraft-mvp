"""V4 combat geometry on the reference simulator's one-dimensional path."""

from copy import copy
from dataclasses import fields, make_dataclass, replace
from functools import cache
from heapq import merge
from math import atan2, cos, fmod, hypot, inf, radians, sin, tau
from weakref import ref


def focus_prioritize(candidates, pos, prefer=("focus",)):
    return sorted(candidates, key=lambda e: (_status_rank(e, prefer), abs(e.x - pos), e.id))


def make_hit_uid(w, tag, op_uid, eid):
    if hasattr(w, "next_hit_uid"):
        return w.next_hit_uid(tag, eid)
    w._geometry_hit_seq = getattr(w, "_geometry_hit_seq", 0) + 1
    return f"{tag}|{op_uid}|{eid}|{w._geometry_hit_seq}"


def expanding_ring(w, p, P, carry, _target, pos, ctx, natives, subs, el, scale):
    max_r = float(P.get("r", 1.0))
    center_exclude = float(P.get("center_exclude", 0.0))
    rc = w.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 0.5)) * scale)
    delay = float(P.get("delay", 0.0))
    if delay > 0.0:
        delay += w.late_graft(p, rc)
    tower = int(ctx.tower)
    epoch = _epoch(w, tower)
    wave = dict(kind="ring", pos=pos, max_r=max_r, cur_r=0.0,
                speed=max(0.25, float(P.get("speed", 3.0))),
                front_width=max(0.15, float(P.get("front_width", 0.35))),
                center_exclude=center_exclude, hit_eids=set(), op=p, carry=list(carry),
                natives=natives, subs=subs, ctx=rc, el=el, tower=tower, epoch=epoch)
    world_ref = ref(w)

    def start():
        world = world_ref()
        if world is None or _epoch(world, tower) != epoch:
            return
        _count(world, "prop.ExpandingRing.start")
        _active_waves(world).append(wave)

    if delay > 0.0:
        _count(w, "ring.scheduled")
        w.later(delay, start)
    else:
        start()


def traveling_wave(w, p, P, carry, target, pos, ctx, natives, subs, el, scale):
    origin = target.x if target is not None else pos
    dir_x = _dir_x(_event_dir(w, ctx, target, pos))
    rc = w.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 0.55)) * scale)
    rc.dir = dir_x
    hit_eids = set()
    if target is not None and P.get("exclude_origin_target", True):
        hit_eids.add(target.id)
    tower = int(ctx.tower)
    _count(w, "prop.TravelingWave.start")
    _active_waves(w).append(dict(
        kind="wave", shape=str(P.get("shape", "fan")), pos=origin, dir=dir_x,
        max_d=float(P.get("length", P.get("r", 1.8))), cur_d=0.0,
        speed=max(0.25, float(P.get("speed", 3.0))),
        front_width=max(0.15, float(P.get("front_width", 0.35))),
        fan_cos=cos(radians(float(P.get("fan_deg", 75.0)) * 0.5)),
        width=float(P.get("width", 0.45)), hit_eids=hit_eids, op=p, carry=list(carry),
        natives=natives, subs=subs, ctx=rc, el=el, tower=tower, epoch=_epoch(w, tower),
    ))


def step_waves(w, dt):
    active = _active_waves(w)
    if not active:
        return
    deferred = []
    for wave in active[:]:
        tower, epoch = wave["tower"], wave["epoch"]
        if _epoch(w, tower) != epoch:
            active.remove(wave)
            continue
        ring = wave["kind"] == "ring"
        front = "cur_r" if ring else "cur_d"
        limit = wave["max_r"] if ring else wave["max_d"]
        prev = wave[front]
        cur = min(limit, prev + wave["speed"] * dt)
        wave[front] = cur
        half_width = 0.5 * wave["front_width"]
        lower = max(wave["center_exclude"] if ring else 0.0, prev - half_width)
        upper = cur + half_width
        matches = []
        for e in w.alive():
            if e.id in wave["hit_eids"]:
                continue
            d = _wave_distance(wave, e.x - wave["pos"])
            if lower <= d <= upper:
                matches.append((d, e.id, e))
        for _, _, e in sorted(matches):
            if _epoch(w, tower) != epoch:
                break
            if not _is_alive(e):
                continue
            wave["hit_eids"].add(e.id)
            _count(w, "prop.ExpandingRing.hit" if ring else "prop.TravelingWave.hit")
            _deliver_hit(w, deferred, wave["op"], "ring" if ring else "wave",
                         wave["carry"], wave["subs"], wave["natives"], e, wave["ctx"], wave["ctx"])
        if cur >= limit - 1e-6 or _epoch(w, tower) != epoch:
            active.remove(wave)
    _run_deferred(w, deferred)


def scattered_impacts(w, p, P, carry, target, pos, ctx, natives, subs, el, scale):
    n = max(1, int(P.get("n", 3)))
    spread = float(P.get("spread", 0.75))
    r = float(P.get("r", 0.45))
    delay = float(P.get("delay", 0.25))
    stagger_s = float(P.get("stagger_s", 0.15))
    power = float(ctx.power) * float(P.get("frac", 0.55)) * scale
    tower = int(ctx.tower)
    epoch = _epoch(w, tower)
    base = target.x if _is_alive(target) else pos
    scat_carry = list(carry)
    world_ref = ref(w)
    for i in range(n):
        angle = tau * i / n + fmod(tower, 7) * 0.37
        dist = spread * (0.45 + 0.55 * (i % 2))
        at = base + cos(angle) * dist
        sc = w.child_ctx(ctx, ctx.gen + 1, power)
        fire_delay = delay + i * stagger_s + w.late_graft(p, sc)

        def impact(at=at, sc=sc):
            world = world_ref()
            if world is None or _epoch(world, tower) != epoch:
                return
            _count(world, "prop.ScatteredImpacts.impact")
            candidates = [e for e in world.alive() if abs(e.x - at) <= r]
            deferred = []
            for e in focus_prioritize(candidates, at):
                if _epoch(world, tower) != epoch:
                    break
                if not _is_alive(e):
                    continue
                _count(world, "prop.ScatteredImpacts.hit")
                _deliver_hit(world, deferred, p, "scatter", scat_carry, subs, natives, e, sc, sc)
            _run_deferred(world, deferred)

        _count(w, "prop.ScatteredImpacts.scheduled")
        w.later(fire_delay, impact)


def area_impact_v4(w, p, P, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale):
    shape = str(P.get("shape", "disc"))
    grounded_only = bool(P.get("grounded_only", False))
    stagger_dur = float(P.get("stagger_dur", 0.0))
    max_targets = int(P.get("max_targets", 0))
    r = float(P["r"])
    bm = getattr(w, "mods", None)
    if bm is not None and bm.any("area_radius"):
        r = bm.value("area_radius", r, {"rune": str(getattr(p, "rune", "")), "element": el})
    c = w.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 0.6)) * scale)
    area_carry = carry if float(P.get("frac", 0.0)) > 0.0 or P.get("carry_status", False) else []
    candidates = [e for e in w.alive() if abs(e.x - pos) <= r
                  and not (grounded_only and getattr(e, "airborne", False))]
    if shape == "splash" and max_targets > 0:
        candidates = [e for e in candidates if e is not target and e.id not in visited]
        candidates = focus_prioritize(candidates, pos)[:max_targets]
        _count(w, "prop.AreaImpact.splash")
    if shape == "ground_slam":
        _count(w, "prop.AreaImpact.ground_slam")
    for e in candidates:
        if not _is_alive(e):
            continue
        if e.id in visited:
            local_natives = natives if e is target else []
            _deliver_hit(w, deferred, p, "area", area_carry, subs, local_natives, e, c, ctx, apply_carry=False)
        else:
            _count(w, "prop.AreaImpact.hit")
            _deliver_hit(w, deferred, p, "area", area_carry, subs, natives, e, c, ctx)
        if stagger_dur > 0.0 and _is_alive(e):
            sd = w.control_dur(e, stagger_dur * e.control_factor())
            if sd > 0.0:
                e.stun_until = max(e.stun_until, w.t + sd)
                _count(w, "stun.ground_slam")


def pierce_v4(w, p, P, carry, target, pos, ctx, deferred, visited, natives, scale, el):
    origin = target.x if target is not None else pos
    dir_x = _dir_x(_event_dir(w, ctx, target, pos))
    rng = float(P.get("range", 2.5))
    width = float(P.get("width", 0.35))
    directional = bool(P.get("directional", True))
    matches = []
    if directional and width >= 0.0:
        for e in w.alive():
            proj = (e.x - origin) * dir_x
            if 1e-4 < proj <= rng and e.id not in visited:
                matches.append((proj, e.id, e))
    if not directional and target is not None:
        visited.add(target.id)
    ordered = iter(sorted(matches))
    subs = p.slots.get("pierce", [])
    bm = getattr(w, "mods", None)
    rune_id = str(getattr(p, "rune", ""))
    max_n = int(P.get("n", 1))
    if bm is not None and bm.any("v3_rune_pierce_targets"):
        max_n = int(bm.value("v3_rune_pierce_targets", float(max_n), {"rune": rune_id, "element": el}))
    if bm is not None and rune_id == "light" and bm.has_entry("v3_light_infinite_pierce", {"rune": "light"}):
        max_n = 999
    pierce_pow = float(P.get("power", 1.0))
    cp_mult = bm.value("v3_chain_pierce_power", 1.0, {"rune": rune_id, "element": el}) if bm is not None else 1.0
    for k in range(1, max_n + 1):
        if directional:
            e = next((e for _, _, e in ordered if _is_alive(e) and e.id not in visited), None)
        else:
            e = w.nearest(origin, exclude=visited, within=0.9)
        if e is None:
            _count(w, "prop.Pierce.no_target")
            break
        visited.add(e.id)
        _count(w, "prop.Pierce.hit")
        if hasattr(w, "_hop"):
            w._hop(getattr(p, "verb", "") or "ışın delerek")
        power = float(ctx.power) * scale * (pierce_pow ** k) * cp_mult
        c = w.child_ctx(ctx, ctx.gen + 1, power)
        c.dir = dir_x
        _deliver_hit(w, deferred, p, "pierce", carry, subs, natives, e, c, ctx)


def angle_split_fork(w, p, P, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale):
    origin = target.x if target is not None else pos
    dx, dy = _event_dir(w, ctx, target, pos)
    k = max(1, int(P.get("k", 2)))
    spread = radians(float(P.get("spread_deg", 35.0)))
    rng = float(P.get("range", 1.8))
    max_angle = max(spread * 0.75, radians(30.0))
    frac = float(P.get("frac", 1.0))
    if target is not None:
        visited.add(target.id)
    for i in range(k):
        da = 0.0 if k == 1 else -spread + 2.0 * spread * i / (k - 1)
        sx, sy = dx * cos(da) - dy * sin(da), dx * sin(da) + dy * cos(da)
        sector_x = _dir_x((sx, sy))
        matches = []
        for e in w.alive():
            dist = abs(e.x - origin)
            if not 1e-4 < dist <= rng or e.id in visited:
                continue
            # Embed the path on the x-axis for sector admission and angular ordering.
            angle = atan2(abs(sy), sx if e.x > origin else -sx)
            if angle <= max_angle:
                matches.append((_status_rank(e, ("focus", "conductive")), angle, dist, e.id, e))
        _count(w, "fork.branch")
        if not matches:
            _count(w, "prop.Fork.miss")
            continue
        e = min(matches)[4]
        visited.add(e.id)
        c = w.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * frac * scale)
        c.dir = sector_x
        _count(w, "prop.Fork.hit")
        _count(w, "prop.Prism.hit")
        _deliver_hit(w, deferred, p, "prism", carry, subs, natives, e, c, ctx)


def _active_waves(w):
    if not hasattr(w, "active_waves"):
        w.active_waves = []
    return w.active_waves


def _epoch(w, tower):
    return w.mini_owner_epochs.get(tower, 0)


def _count(w, key):
    w.stats[key] = w.stats.get(key, 0) + 1


def _is_alive(e):
    return e is not None and e.alive and not e.leaked


def _dir_x(direction):
    return -1.0 if direction[0] < 0.0 else 1.0


def _event_dir(w, ctx, target, pos):
    value = ctx.dir
    if isinstance(value, (tuple, list)):
        dx, dy = value
        length = hypot(dx, dy)
        if length > 0.01:
            return dx / length, dy / length
        value = 0.0
    if abs(value) > 0.01:
        return (-1.0 if value < 0.0 else 1.0), 0.0
    for tower in w.towers:
        if tower.id == ctx.tower:
            rel = (target.x if target is not None else pos) - tower.x
            if abs(rel) > 0.01:
                return (-1.0 if rel < 0.0 else 1.0), 0.0
    return 1.0, 0.0


def _wave_distance(wave, rel):
    if wave["kind"] == "ring":
        return abs(rel)
    proj = rel * wave["dir"]
    if wave["shape"] == "fan":
        dist = abs(rel)
        return dist if dist > 1e-4 and proj / dist >= wave["fan_cos"] else -inf
    return proj if wave["width"] >= 0.0 else -inf


def _status_rank(e, prefer):
    return next((i for i, status in enumerate(prefer) if e.has(status)), len(prefer))


@cache
def _contact_type(base):
    # World.delivery_ctx uses dataclasses.replace, which drops ad hoc attributes.
    # Preserve the UID even on older Ctx versions without contact fields.
    missing = [(name, str, "") for name in ("hit_uid", "valid_hit_uid")
               if name not in base.__dataclass_fields__]
    return make_dataclass("GeometryContact", missing, bases=(base,)) if missing else base


def _hit_context(ctx, uid):
    contact_type = _contact_type(type(ctx))
    if contact_type is type(ctx):
        return replace(ctx, hit_uid=uid, valid_hit_uid=uid)
    values = {f.name: getattr(ctx, f.name) for f in fields(ctx) if f.init}
    values.update(hit_uid=uid, valid_hit_uid=uid)
    return contact_type(**values)


def _deliver_hit(w, deferred, p, tag, carry, subs, natives, e, ctx, native_parent, apply_carry=True):
    uid = make_hit_uid(w, tag, p.uid, e.id)
    c = _hit_context(ctx, uid)
    if not w.admit_impact_contact(c, e):
        return
    was_alive = _is_alive(e)
    real0 = w.stats["damage_capped"]
    post = subs
    if apply_carry:
        pre = w.gate(w.phase_ops(subs, "pre_damage", True), c)
        post = w.phase_ops(subs, "pre_damage", False)
        # Both lists have compiler order. Carry wins event_order ties as in GDScript.
        merged = list(merge(carry, pre, key=lambda o: int(o.params.get("event_order", 1050))))
        if merged:
            w.apply_payload(merged, e, c)
    if natives and _is_alive(e):
        nc = w.child_ctx(native_parent, native_parent.gen + 1, float(native_parent.power))
        nc.impact_group_uid = ""
        nc.impact_group_seen = set()
        nc.dir = c.dir
        w.apply_payload(natives, e, _hit_context(nc, uid))
    if post:
        cc = copy(c)
        cc.carried = carry if apply_carry else []
        dealt_here = w.stats["damage_capped"] - real0
        if dealt_here > 0.0:
            cc.link_damage = dealt_here
        if was_alive and not e.alive:
            cc.killed_target = e.id
        deferred.append((post, e, cc))


def _run_deferred(w, deferred):
    for ops, e, ctx in deferred:
        w.run_event(ops, e, e.x, ctx)
