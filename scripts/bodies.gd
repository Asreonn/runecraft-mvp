extends RefCounted
## Tower bodies V2 (VN3-2a, 2026-11-18; data/tower_bodies_v2.json, docs/design/vn3/VN3_PLAN.md K1–K4 as amended 19 Nov).
## A body is the tower's identity: its attacks per second, a multiplier on the rune's hit power and one mechanic that
## reshapes the rune's attack. User 2026-11-19: **a tower has no basic attack of its own — only the rune hits**; the
## body's damage stat becomes `rune_mult` (data rune_power). Rules:
## - one attack timer; projectile/beam runes fire on the body's rhythm, period = (rune attack_s / reference) / body APS;
## - a tower without a rune does nothing; other rune kinds (summons, fields, meteors…) keep their own delivery and
##   get the same multiplier through tower.power_mult();
## - echoes never echo, death waves never cause death waves, bounces never revisit a target (lineage stays intact);
## - support (Marker's damage-taken mark, Resonance's attack-speed aura) is credited as `support.<tid>`, never as the
##   supporter's own damage.
## Grade (G) only scales numbers; no grade adds a mechanic.

const RoadRoute := preload("res://scripts/world/road_route.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")
const PATH := "res://data/tower_bodies_v2.json"
const PHYS := "physical"
const PIERCE_BOLT_SPEED := 9.0  # tiles/s (18 world units/s): straight piercing bolt readable at zoom 24

static var _data: Dictionary = {}
## Runtime extension registries (Phase D): register new tower bodies or mechanics without editing core match blocks.
## Mechanic hooks dict keys (all optional Callables): "step", "attack", "hit_mult", "on_hit", "on_death".
static var custom_mechanics: Dictionary = {}
## Tests / headless measurement: land hits at once instead of after the projectile flight (same damage, same order).
static var instant := false
## Measurement only (tools/vn3/recovered_build_probe.gd --legacy): the pre-2026-11-19 model — a body payload on every
## landing, runes at ×1 — so the new rune-only multiplier can be calibrated against the old totals. Never set in play.
static var legacy_body_hit := false


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_merge_supporters(_data)
	return _data


## Supporter system (2026-11-24): the 14 supporter bodies (data/supporter_bodies_v1.json) join the registry as role
## "supporter" with no damage / APS of their own, so inventory, merging, shop pools, unlocks and saves need no new
## code. They never attack (tower.step); the support runtime (scripts/support/) drives them.
static func _merge_supporters(d: Dictionary) -> void:
	var sb: Dictionary = preload("res://scripts/support/support_data.gd").bodies()
	for id in sb:
		var b: Dictionary = sb[id].duplicate(true)
		b["role"] = "supporter"
		b["damage"] = 0
		b["aps"] = 0.0
		b["dmg_mult"] = [1.0, 1.0, 1.0, 1.0, 1.0]
		b["aps_mult"] = [1.0, 1.0, 1.0, 1.0, 1.0]
		b["mechanic"] = "support"
		b["values"] = {}
		b["crit_chance"] = 0.0
		b["crit_mult"] = 1.0
		d.bodies[id] = b


## "attacker" (every body of tower_bodies_v2.json, and the neutral legacy tower) or "supporter".
static func role(body_id: String) -> String:
	return str(def(body_id).get("role", "attacker")) if body_id != "" else "attacker"


static func attacker_ids() -> Array:
	return ids().filter(func(id): return role(id) == "attacker")


static func supporter_ids() -> Array:
	return ids().filter(func(id): return role(id) == "supporter")


## Castle shelf (user 2026-11-24, data castle_shelf): `slots` random COMMON bodies of this run, at least
## `min_attackers` of them Attackers (fallback: lowest open Attacker rarity); the rest from every open common body.
## Deterministic per run seed, so a loaded save shows the same shelf.
static func castle_shelf(game) -> Array:
	if game != null and game.has_method("is_tutorial") and game.is_tutorial():
		return preload("res://scripts/tutorial_world.gd").config().body_shelf.duplicate()
	var cfg: Dictionary = data().get("castle_shelf", {"slots": 4, "rarity": "common", "min_attackers": 2})
	var u = game.get("unlocks") if game != null else null
	var open: Array = u.filter("body", pool_ids(game), rarity) if u != null else pool_ids(game)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(game.get("seed_value")) if game != null and game.get("seed_value") != null else 0, "castle_shelf"])
	var shuffled := func(a: Array) -> Array:
		var b: Array = a.duplicate()
		for i in range(b.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = b[i]
			b[i] = b[j]
			b[j] = tmp
		return b
	var want := str(cfg.rarity)
	var out: Array = []
	var atk: Array = shuffled.call(open.filter(func(id): return role(id) == "attacker" and rarity(id) == want))
	for id in atk:
		if out.size() < int(cfg.min_attackers):
			out.append(id)
	if out.size() < int(cfg.min_attackers):
		for r in rarity_order():
			var more: Array = shuffled.call(open.filter(func(id): return role(id) == "attacker" and rarity(id) == r and not id in out))
			for id in more:
				if out.size() < int(cfg.min_attackers):
					out.append(id)
	var rest: Array = shuffled.call(open.filter(func(id): return rarity(id) == want and not id in out))
	for id in rest:
		if out.size() < int(cfg.slots):
			out.append(id)
	return out


static func rarity_order() -> Array:
	return data().rarities


## Bodies that random sources (merchants, packs, rewards) may draw for this run: supporters only on runs started with
## the supporters_v1 modifier, so old saves and frozen fixtures regenerate the same offers.
static func pool_ids(game) -> Array:
	var on: bool = game != null and game.get("campaign") != null and bool(game.campaign.run.get("modifiers", {}).get("supporters_v1", false))
	return ids() if on else attacker_ids()


static func register_body(body_id: String, body_def: Dictionary) -> void:
	data().bodies[body_id] = body_def.duplicate(true)


static func ids() -> Array:
	return data().bodies.keys()


static func unregister_body(body_id: String) -> void:
	if not _data.is_empty():
		_data.bodies.erase(body_id)


static func register_mechanic(mech_id: String, hooks: Dictionary) -> void:
	custom_mechanics[mech_id] = hooks.duplicate()


static func unregister_mechanic(mech_id: String) -> void:
	custom_mechanics.erase(mech_id)


static func has(body_id: String) -> bool:
	return body_id != "" and data().bodies.has(body_id)


static func def(body_id: String) -> Dictionary:
	return data().bodies.get(body_id, {})


static func rarity(body_id: String) -> String:
	return str(def(body_id).get("rarity", "common"))


static func _gi(grade: int) -> int:
	return clampi(grade, 1, int(data().max_grade)) - 1


static func damage(body_id: String, grade: int) -> float:
	var d := def(body_id)
	return float(d.damage) * float(d.dmg_mult[_gi(grade)]) if not d.is_empty() else 0.0


static func aps(body_id: String, grade: int) -> float:
	var d := def(body_id)
	return float(d.aps) * float(d.aps_mult[_gi(grade)]) if not d.is_empty() else 0.0


## Multiplier on the rune's hit power for this body and grade (data rune_power; provisional, see DECISIONS).
static func rune_mult(body_id: String, grade: int) -> float:
	var d := def(body_id)
	if d.is_empty() or legacy_body_hit:
		return 1.0
	var rp: Dictionary = data().get("rune_power", {})
	return float(rp.get("base", 1.0)) + float(rp.get("per_damage", 0.5)) * float(d.damage) / maxf(0.01, float(rp.get("damage_ref", 9.0))) \
		* (1.0 + float(rp.get("grade_step", 0.25)) * float(clampi(grade, 1, int(data().max_grade)) - 1))


## A mechanic value at this grade (5-element arrays index by grade; scalars are shared by every grade).
static func value(body_id: String, key: String, grade: int, default: Variant = 0.0) -> Variant:
	var v = def(body_id).get("values", {}).get(key, default)
	return v[_gi(grade)] if v is Array else v


static func mechanic(body_id: String) -> String:
	return str(def(body_id).get("mechanic", ""))


# ------------------------------------------------------------------ timing

## Strongest aura over this tower (its own included); auras never stack. Returns [pct, supporter tid].
static func resonance_on(t) -> Array:
	var best := [0.0, -1]
	for o in t.game.towers:
		if not is_instance_valid(o) or mechanic(o.body_id) != "aura":
			continue
		var r := float(value(o.body_id, "radius", o.body_grade, 2.5)) + preload("res://scripts/meta/spec_towers.gd").aura_add(t.game)   # F7 UT14
		if Vector2(o.cell).distance_to(Vector2(t.cell)) <= r + 0.01:
			var p := float(value(o.body_id, "aps_aura", o.body_grade))
			if p > float(best[0]):
				best = [p, o.tid]
	return best


## Attacks per second multiplier applied on top of the body's own APS (artifacts x resonance aura).
static func speed_mult(t) -> float:
	var res := resonance_on(t)
	if int(res[1]) >= 0 and int(res[1]) != t.tid:
		t.game.combat.support_src[t.tid] = [int(res[1]), float(res[0])]
	else:
		t.game.combat.support_src.erase(t.tid)
	var mult: float = t.game.artifacts.attack_speed_mult(t) * (1.0 + float(res[0]))
	var bm = t.game.get("mods") if t.game != null else null
	if bm != null and bm.has_entry("v3_multi_flow_haste", {"body": str(t.body_id)}) and float(t.get_meta("v3_flow_until", -1.0)) > float(t.game.now):
		var fp: Dictionary = bm.entry_params("v3_multi_flow_haste", {"body": str(t.body_id)})
		mult *= 1.0 + float(int(t.get_meta("v3_flow_stacks", 0))) * float(fp.get("per_stack", 0.05))
	return mult


static func period(t, target = null) -> float:
	var ref := float(t.game.spec.reference.attack_period_s)
	var rune_s := float(t.rdef.get("attack_s", ref)) if t.rune != null and t.kind in ["projectile", "beam"] else ref
	return (rune_s / ref) / maxf(0.05, aps(t.body_id, t.body_grade) * t.game.pace("attack_speed") * t.attack_speed(target))


# ------------------------------------------------------------------ attack

## The body's attack step. `rune_rides`: projectile/beam runes ride on the body attack; summon runes do not.
static func step(t, dt: float, attack_dt: float = -1.0) -> void:
	if attack_dt < 0.0: attack_dt = dt
	var m := mechanic(t.body_id)
	if m == "traps":
		_update_traps(t, dt)
	var custom_step: Callable = custom_mechanics.get(m, {}).get("step", Callable())
	if custom_step.is_valid():
		custom_step.call(t, attack_dt)
	if not legacy_body_hit and (t.rune == null or not t.kind in ["projectile", "beam"]):
		return                                    # no basic attack: only a rune hits (user 2026-11-19)
	t.body_timer -= attack_dt
	if t.body_timer > 0.0:
		return
	var target = t.pick()
	if target == null:
		return
	t.body_timer = period(t, target) + t.carry(t.body_timer, attack_dt)
	t._begin_attack()
	t.body_attacks += 1
	attack(t, target, false)
	var every := int(value(t.body_id, "every", t.body_grade, 0)) if m == "echo" else 0
	if every > 0 and t.body_attacks % every == 0:
		var g: int = t.rune_gen
		var power := float(value(t.body_id, "echo_power", t.body_grade, 0.35))
		var eid: int = target.get_instance_id()
		t.game.combat.count("body.echo")
		t.game.combat.schedule(float(value(t.body_id, "delay", t.body_grade, 0.5)), func():
			var e = instance_from_id(eid)
			if is_instance_valid(t) and g == t.rune_gen and e != null and e.alive and not e.leaked:
				attack(t, e, true, power))


## One full attack (body hit + riding rune event) on `target`, reshaped by the body's mechanic.
static func attack(t, target, echo: bool, power := 1.0) -> void:
	var bid: String = t.body_id
	var m := mechanic(bid)
	var G: int = t.body_grade
	match m:
		"focus":
			if t.body_focus_eid == target.eid:
				t.body_focus_stacks = mini(t.body_focus_stacks + 1, int(value(bid, "focus_stacks", G, 2)))
			else:
				t.body_focus_eid = target.eid
				t.body_focus_stacks = 1
			power *= 1.0 + float(value(bid, "per_stack", G, 0.1)) * (t.body_focus_stacks - 1)
		"rhythm":
			if not echo and t.body_attacks % int(value(bid, "every", G, 4)) == 0:
				power *= float(value(bid, "mult", G, 1.6))
				t.game.combat.count("body.rhythm")
	match m:
		"bounce":
			var hit = {target.eid: true}
			_hit(t, target, power, echo)
			var from = target
			var f := float(value(bid, "falloff", G, 0.7))
			var bm_b = t.game.get("mods") if t.game != null else null
			var n_bounces := int(value(bid, "bounces", G, 1)) + _extra_targets(t, m, target)
			if bm_b != null:
				var tags := _target_tags(t, m)
				n_bounces += int(bm_b.flat("chain_bounces", tags))
				n_bounces = maxi(1, roundi(bm_b.value("v3_chain_bounces_mult", float(n_bounces), tags)))
				f = bm_b.value("v3_chain_hop_power", f, tags)
			var cp_b: float = float(bm_b.value("v3_chain_pierce_power", 1.0)) if bm_b != null and bm_b.any("v3_chain_pierce_power") else 1.0
			for k in n_bounces:
				var nxt = _nearest(t, from, float(value(bid, "range", G, 1.8)), hit)
				if nxt == null: break
				hit[nxt.eid] = true
				t.game.vfx.beam(t.game.vfx.hit_point(from), t.game.vfx.hit_point(nxt), _el(t))
				_hit(t, nxt, power * pow(f, k + 1) * cp_b, echo, true)
				V3Artifacts.on_chain_hit(t.game.combat, nxt, {"grade": G}, t.root_ctx())
				from = nxt
		"split":
			var targets: Array = t.in_range()
			targets.erase(target)
			targets.push_front(target)
			var n := mini(targets.size(), int(value(bid, "targets", G, 2)) + _extra_targets(t, m, target))
			var share := float(value(bid, "split_power", G, 0.6))
			for i in n:
				_hit(t, targets[i], power * share, echo, i > 0)
		"pierce":
			var max_hits := int(value(bid, "targets", G, 2)) + _extra_targets(t, m, target)
			var width := float(value(bid, "width", G, 0.45))
			var f := float(value(bid, "falloff", G, 0.8))
			var bm_p = t.game.get("mods") if t.game != null else null
			var cp_p: float = float(bm_p.value("v3_chain_pierce_power", 1.0)) if bm_p != null and bm_p.any("v3_chain_pierce_power") else 1.0
			if instant:
				var line: Array = _line(t, target, max_hits, width)
				for i in line.size():
					_hit(t, line[i], power * pow(f, i) * (cp_p if i > 0 else 1.0), echo, i > 0)
			else:
				_fire_pierce_bolt(t, target, max_hits, width, power, f, cp_p, echo)
		"traps":
			_hit(t, target, power, echo)
			if not echo: _lay_trap(t, target)
		_:
			var custom_attack: Callable = custom_mechanics.get(m, {}).get("attack", Callable())
			if custom_attack.is_valid():
				custom_attack.call(t, target, echo, power)
			else:
				_hit(t, target, power, echo)


## ST3 Ricochet Route: extra bounce / split / pierce targets from the build (mechanic filter in the node data).
static func _extra_targets(t, mech: String, target = null) -> int:
	var bm = t.game.get("mods") if t.game != null else null
	var sup := int(t.game.combat.support.body_extra(t.tid, mech, target)) if t.game != null and t.game.combat != null and t.game.combat.get("support") != null else 0
	if sup != 0:
		t.game.combat.count("support.body_extra.%s" % mech)
	if bm == null:
		return sup
	var tags := _target_tags(t, mech)
	var extra := int(bm.flat("body_targets", tags))
	if mech == "pierce":
		extra += int(bm.flat("v3_rune_pierce_targets", tags))
	return extra + sup


static func _target_tags(t, mech: String) -> Dictionary:
	return {"mechanic": mech, "body": str(t.body_id), "rune": str(t.rune.get("rune", t.rune.get("id", ""))) if t.rune is Dictionary else "", "element": _el(t)}


## Deliver one hit: the projectile/beam flight (shared VFX), then the body payload + the rune event on arrival.
static func _hit(t, e, power: float, echo: bool, secondary := false) -> void:
	var bid: String = t.body_id
	var G: int = t.body_grade
	var m := mechanic(bid)
	if m == "execute" and e.max_hp > 0.0 and e.hp / e.max_hp < float(value(bid, "threshold", G, 0.4)):
		var mult := float(value(bid, "mult", G, 1.15))
		if e.kind == "boss": mult = minf(mult, float(value(bid, "boss_mult_cap", G, 1.25)))
		power *= mult
		t.game.combat.count("body.execute")
	elif m == "proximity":
		var curve: Curve3D = e.path if "path" in e and RoadRoute.is_network(e.path) else t.game.wb.curve
		var len_tiles: float = curve.get_baked_length() * 0.5
		power *= 1.0 + float(value(bid, "near_bonus", G)) * clampf(e.s / maxf(1.0, len_tiles), 0.0, 1.0)
	var custom_mult: Callable = custom_mechanics.get(m, {}).get("hit_mult", Callable())
	if custom_mult.is_valid():
		power *= float(custom_mult.call(t, e, power, echo))
	var ctx: Dictionary = t.root_ctx()
	ctx.power = float(ctx.power) * power
	ctx["body_attack_number"] = int(t.body_attacks)
	if echo:
		ctx["body_echo"] = true
	if secondary and m != "traps":
		ctx["body_secondary"] = true
	var g: int = t.rune_gen
	var rides: bool = t.rune != null and t.kind in ["projectile", "beam"]
	var eid: int = e.get_instance_id()
	var land := func():
		var tt = instance_from_id(eid)
		if not is_instance_valid(t) or g != t.rune_gen or tt == null or not tt.alive or tt.leaked:
			return
		_on_land(t, tt, ctx, power, rides)
	if secondary or instant or (rides and t.kind == "beam"):
		if not secondary and not instant:
			t.game.vfx.beam(t._muzzle(), t.game.vfx.hit_point(e), _el(t))
		land.call()
		return
	var timing_from: Vector3 = t.global_position + Vector3(0, t.SIM_RUNE_Y, 0)
	t.game.vfx.projectile(t._muzzle(), e, _el(t), t.rune.rune if t.rune != null else "stone", Callable(), timing_from)
	t.game.combat.schedule(maxf(0.18, timing_from.distance_to(e.global_position) / 15.0), land)   # L4: sim-time landing


static func _on_land(t, e, ctx: Dictionary, _power: float, rides: bool) -> void:
	var cb = t.game.combat
	cb.count("body.hit")                          # one landing of the (rune) attack; the body adds no damage of its own
	var bm = t.game.get("mods") if t.game != null else null
	if bm != null and bm.has_entry("v3_multi_flow_haste", {"body": str(t.body_id)}):
		var fp: Dictionary = bm.entry_params("v3_multi_flow_haste", {"body": str(t.body_id)})
		var max_st := maxi(1, int(fp.get("max_stacks", 5)))
		var cur_st := int(t.get_meta("v3_flow_stacks", 0)) if float(t.get_meta("v3_flow_until", -1.0)) > float(t.game.now) else 0
		t.set_meta("v3_flow_stacks", mini(max_st, cur_st + 1))
		t.set_meta("v3_flow_until", float(t.game.now) + 3.0)
		cb.count("v3.multi_flow_haste")
	if legacy_body_hit:
		var body_ctx: Dictionary = ctx.duplicate(false)
		body_ctx["src"] = "body"
		cb.deal(e, damage(t.body_id, t.body_grade) * t.game.pace("hit_damage") * _power, PHYS, body_ctx)
	if rides and e.alive:
		cb.run_event(t.hit_ops, e, e.tile_pos(), ctx)
	if e.alive:
		_on_hit_effects(t, e, ctx)
	V3Artifacts.on_heavy_hammer(cb, t, e, ctx)


## Marker / Current / Disruptor riders (utility statuses: one shared source each, strongest wins, never stack).
static func _on_hit_effects(t, e, ctx: Dictionary) -> void:
	var bid: String = t.body_id
	var G: int = t.body_grade
	var cb = t.game.combat
	var m := mechanic(bid)
	var uid := "body." + bid
	match m:
		"mark":
			var pct := float(value(bid, "taken", G))
			var cur = e.st.get("lit|" + uid)
			if cur == null or float(cur.get("left", 0.0)) <= 0.0 or pct >= float(cur.get("pct", 0.0)):
				cb.apply_status(e, _status_op("lit", {"pct": pct, "dur": float(value(bid, "dur", G, 3.0)) + preload("res://scripts/meta/spec_towers.gd").support_extra(t.game)}, uid), ctx)   # F7 UT17
		"slow_tile":
			var pct := minf(float(value(bid, "slow", G)), float(value(bid, "slow_cap", G, 0.35)))
			cb.apply_status(e, _status_op("slow", {"pct": pct, "dur": float(value(bid, "dur", G, 2.0))}, uid), ctx)
		"disrupt":
			var dur := float(value(bid, "dur", G, 3.0))
			var cur = e.st.get("shred|" + uid)
			var ab := float(value(bid, "armor_break", G))
			if cur == null or float(cur.get("left", 0.0)) <= 0.0 or ab >= float(cur.get("pct", 0.0)):
				cb.apply_status(e, _status_op("shred", {"pct": ab, "dur": dur}, uid), ctx)
			var hc := float(value(bid, "heal_cut", G))
			var old: Dictionary = e.get_meta("body_heal_cut", {})
			if old.is_empty() or float(old.until) <= t.game.now or hc >= float(old.pct):
				e.set_meta("body_heal_cut", {"pct": hc, "until": t.game.now + dur, "tower": t.tid})
		_:
			var custom_hit: Callable = custom_mechanics.get(m, {}).get("on_hit", Callable())
			if custom_hit.is_valid():
				custom_hit.call(t, e, ctx)



static func _status_op(status: String, params: Dictionary, uid: String) -> Dictionary:
	var p := params.duplicate()
	p["status"] = status
	return {"family": "ApplyStatus", "params": p, "slots": {}, "uid": uid, "depth": 0}


## Disruptor's heal cut on `e` at time `now` (enemy_support reads it next to poison's suppression).
static func heal_cut(e, now: float) -> float:
	var hc: Dictionary = e.get_meta("body_heal_cut", {}) if e.has_meta("body_heal_cut") else {}
	return float(hc.pct) if not hc.is_empty() and float(hc.until) > now else 0.0


# ------------------------------------------------------------------ Death-wave bodies (Harvest and data-driven equivalents)

## Called by combat.kill. Every death_wave tower whose range holds the dead enemy releases one wave (strongest only per
## death, credited to that tower). A death caused by a death wave never makes another wave.
static func on_death(game, e, ctx: Dictionary) -> void:
	for mech_id in custom_mechanics:
		var custom_death: Callable = custom_mechanics[mech_id].get("on_death", Callable())
		if custom_death.is_valid():
			custom_death.call(game, e, ctx)
	if ctx.get("death_wave", false):
		return
	var best = null
	var best_frac := 0.0
	for t in game.towers:
		if not is_instance_valid(t) or mechanic(t.body_id) != "death_wave":
			continue
		var c := Vector2(t.cell)
		if Vector2(e.global_position.x * 0.5, -e.global_position.z * 0.5).distance_to(c) > t.range_tiles() + 0.01:
			continue
		var f := float(value(t.body_id, "wave_frac", t.body_grade))
		if f > best_frac:
			best_frac = f
			best = t
	if best == null:
		return
	var cb = game.combat
	var wctx: Dictionary = cb.ctx_new(best.tid, 0, null, 1.0)
	wctx["death_wave"] = true
	wctx["src"] = "body"
	wctx["intent_uid"] = "body." + str(best.body_id)         # VN3 audit C3: attributed to the body, not "unattributed"
	cb.count("body.death_wave")
	var r := float(value(best.body_id, "radius", best.body_grade, 1.2))
	var amount = best_frac * float(e.max_hp)
	if not game.vfx.event("death_wave", e.global_position, "poison", {"mode": "area", "R": r * 2.0}):    # exact wave radius
		game.vfx.ring(e.global_position, Color(0.75, 0.95, 0.55), r * 2.0)
	for o in cb.alive():
		if o != e and o.tile_pos().distance_to(e.tile_pos()) <= r:
			cb.deal(o, amount, PHYS, wctx)


# ------------------------------------------------------------------ Trapper

static func _lay_trap(t, target) -> void:
	var cap := int(value(t.body_id, "traps", t.body_grade, 1))
	if t.traps.size() >= cap:
		return
	var at: Vector2i = t.game.wb.world_to_cell(RoadRoute.actor_point(t.game, target, target.s + 1.0))
	if t.traps.any(func(x): return x.cell == at):
		return
	var marker := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.12, 0.5)
	marker.mesh = box
	t.game.add_child(marker)
	marker.position = t.game.cell_world(at) + Vector3(0, 0.06, 0)
	t.traps.append({"cell": at, "left": float(value(t.body_id, "life", t.body_grade, 8.0)), "node": marker})


static func _update_traps(t, dt: float) -> void:
	for trap in t.traps.duplicate():
		trap.left -= dt
		var victim = null
		for e in t.game.combat.alive():
			if e.cell() == trap.cell:
				victim = e
				break
		if trap.left <= 0.0 or victim != null:
			if victim != null and trap.left > 0.0:
				t.game.combat.count("body.trap")
				_hit(t, victim, float(value(t.body_id, "trap_power", t.body_grade, 1.5)), false, true)
			if is_instance_valid(trap.node): trap.node.queue_free()
			t.traps.erase(trap)


# ------------------------------------------------------------------ helpers

static func _el(t) -> String:
	return str(t.rdef.get("element", "stone")) if t.rune != null else "stone"


static func _nearest(t, from, r: float, exclude: Dictionary):
	var best = null
	var bd := INF
	for o in t.game.combat.alive():
		if exclude.has(o.eid) or not t.game.cell_visible(o.cell()):
			continue
		var d: float = o.tile_pos().distance_to(from.tile_pos())
		if d <= r and (d < bd or (d == bd and best != null and o.eid < best.eid)):
			bd = d
			best = o
	return best


## G4 / H11: visible straight piercing bolt from tower through target to end of range; hits enemies in the line
## at exact pass time with unchanged falloff. Gameplay runs in combat.active_bolts; VFX bolt is display-only.
static func _fire_pierce_bolt(t, target, max_hits: int, width: float, power: float, falloff: float, cp: float, echo: bool) -> void:
	var origin := Vector2(float(t.cell.x), -float(t.cell.y))
	var raw_dir: Vector2 = target.tile_pos() - origin
	var dir: Vector2 = raw_dir.normalized() if raw_dir.length_squared() > 1e-8 else Vector2.RIGHT
	var reach: float = maxf(float(t.range_tiles()) * 1.5, raw_dir.length() + 1.0)
	var rides: bool = t.rune != null and t.kind in ["projectile", "beam"]
	t.game.combat.active_bolts.append({
		"tower": weakref(t),
		"rune_gen": t.rune_gen,
		"origin": origin,
		"dir": dir,
		"reach": reach,
		"dist": 0.0,
		"speed": PIERCE_BOLT_SPEED,
		"width": width,
		"max_hits": maxi(1, max_hits),
		"hits": 0,
		"hit_eids": {},
		"power": power,
		"falloff": falloff,
		"cp": cp,
		"echo": echo,
		"rides": rides,
		"el": _el(t),
	})
	var vfx = t.game.get("vfx")
	if vfx != null:
		var from_w: Vector3 = t._muzzle()
		var end_tile: Vector2 = origin + dir * reach
		var end_cell := Vector2i(roundi(end_tile.x), roundi(-end_tile.y))
		var target_y: float = vfx.hit_point(target).y if vfx.has_method("hit_point") else (t.game.cell_height(end_cell) + 0.55)
		var to_w := Vector3(end_tile.x * 2.0, maxf(t.game.cell_height(end_cell) + 0.45, target_y), end_tile.y * 2.0)
		var dur: float = reach / PIERCE_BOLT_SPEED
		var grade: int = int(t.rune.grade) if t.rune != null else 1
		if vfx.has_method("pierce_bolt"):
			vfx.pierce_bolt(from_w, to_w, dur, _el(t), grade)
		else:
			vfx.projectile(from_w, target, _el(t), t.rune.rune if t.rune != null else "stone", Callable(), from_w)


static func step_bolts(cb, dt: float) -> void:
	if dt <= 0.0 or cb.active_bolts.is_empty():
		return
	for i in range(cb.active_bolts.size() - 1, -1, -1):
		var bolt: Dictionary = cb.active_bolts[i]
		var t = (bolt.tower as WeakRef).get_ref()
		if t == null or not is_instance_valid(t) or int(bolt.rune_gen) != int(t.rune_gen):
			cb.active_bolts.remove_at(i)
			continue
		var prev_d: float = float(bolt.dist)
		var next_d: float = minf(float(bolt.reach), prev_d + float(bolt.speed) * dt)
		bolt.dist = next_d
		var origin: Vector2 = bolt.origin
		var dir: Vector2 = bolt.dir
		var width: float = float(bolt.width)
		var hit_eids: Dictionary = bolt.hit_eids
		var matches: Array = []
		for o in cb.alive():
			if hit_eids.has(o.eid):
				continue
			var rel: Vector2 = o.tile_pos() - origin
			var along: float = rel.dot(dir)
			if along >= maxf(0.0, prev_d - 0.15) and along <= next_d + 0.15 and along <= float(bolt.reach) and absf(rel.cross(dir)) <= width:
				matches.append([along, o])
		matches.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1].eid < b[1].eid)
		var bid: String = t.body_id
		var G: int = t.body_grade
		var m := mechanic(bid)
		var vfx = t.game.get("vfx")
		for row in matches:
			if int(bolt.hits) >= int(bolt.max_hits):
				break
			var e = row[1]
			if not e.alive or e.leaked:
				continue
			var hit_idx := int(bolt.hits)
			bolt.hits = hit_idx + 1
			hit_eids[e.eid] = true
			var pwr: float = float(bolt.power) * pow(float(bolt.falloff), hit_idx) * (float(bolt.cp) if hit_idx > 0 else 1.0)
			if m == "execute" and e.max_hp > 0.0 and e.hp / e.max_hp < float(value(bid, "threshold", G, 0.4)):
				var mult := float(value(bid, "mult", G, 1.15))
				if e.kind == "boss": mult = minf(mult, float(value(bid, "boss_mult_cap", G, 1.25)))
				pwr *= mult
				cb.count("body.execute")
			var custom_mult: Callable = custom_mechanics.get(m, {}).get("hit_mult", Callable())
			if custom_mult.is_valid():
				pwr *= float(custom_mult.call(t, e, pwr, bool(bolt.echo)))
			var ctx: Dictionary = t.root_ctx()
			ctx.power = float(ctx.power) * pwr
			ctx["dir"] = dir
			if bool(bolt.echo):
				ctx["body_echo"] = true
			if hit_idx > 0:
				ctx["body_secondary"] = true
			if vfx != null and vfx.has_method("hit") and vfx.has_method("hit_point"):
				vfx.hit(vfx.hit_point(e), str(bolt.el), false, {"intensity": 0.85, "dir": Vector3(dir.x, 0.0, dir.y)})
			_on_land(t, e, ctx, pwr, bool(bolt.rides))
		if next_d >= float(bolt.reach) - 1e-5 or int(bolt.hits) >= int(bolt.max_hits):
			cb.active_bolts.remove_at(i)


## Up to n enemies on the line from the tower through `target` (target first, then by distance), within `width` tiles.
static func _line(t, target, n: int, width: float) -> Array:
	var origin := Vector2(float(t.cell.x), -float(t.cell.y))
	var dir: Vector2 = (target.tile_pos() - origin).normalized()
	var reach = t.range_tiles() * 1.5
	var out: Array = [target]
	var rest: Array = []
	for o in t.game.combat.alive():
		if o == target:
			continue
		var rel: Vector2 = o.tile_pos() - origin
		var along := rel.dot(dir)
		if along > 0.0 and along <= reach and absf(rel.cross(dir)) <= width:
			rest.append([along, o])
	rest.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1].eid < b[1].eid)
	for r in rest:
		if out.size() >= n: break
		out.append(r[1])
	return out
