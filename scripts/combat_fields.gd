extends RefCounted
## Stateless ground-field lifecycle, cell merging and periodic tick execution extracted from scripts/combat.gd.
## Operates directly on `cb.fields` so callers/tests reading `combat.fields` share the exact array with zero RefCounted cycles.

const CombatRoutes := preload("res://scripts/combat_routes.gd")
const SpecTowers := preload("res://scripts/meta/spec_towers.gd")
const SpecCombat := preload("res://scripts/meta/spec_combat.gd")


## Fields are grid cells: a field covers exactly the cell it was created in (tile_pos space,
## cell centres are integer coordinates). Same kind + same tower on the same cell refreshes instead of stacking.
static func cellv(p: Vector2) -> Vector2:
	return Vector2(roundf(p.x), roundf(p.y))


## Any ground-field producer (including status trails) carries authored lifecycle slots.
static func field_event_data(o: Dictionary) -> Dictionary:
	var event_ops: Dictionary = {}
	var event_meta: Dictionary = {}
	var event_entries: Dictionary = {}
	for slot in o.slots:
		var meta: Dictionary = o.get("slot_meta", {}).get(slot, {})
		var carrier: String = str(meta.get("carrier", slot))
		if carrier in ["field_enter", "field_exit"]:
			if not event_ops.has(carrier):
				event_ops[carrier] = []
				event_entries[carrier] = []
			event_entries[carrier].append({"ops": o.slots[slot], "meta": meta})
			event_ops[carrier].append_array(o.slots[slot])
			event_meta[carrier] = meta
	return {"event_ops": event_ops, "event_meta": event_meta, "event_entries": event_entries}


static func make_field(cb, pos: Vector2, o: Dictionary, ctx: Dictionary) -> void:
	var p: Dictionary = o.params
	if cb.get("support") != null and cb.support.active:
		p = cb.support.patch_params(o, p, ctx)          # supporter field extension (×duration / ×radius)
	if p.has("route_flow"):
		CombatRoutes.make_field(cb, pos, o, ctx)
		return
	var picked: bool = p.get("delivery", "") == "event_position"
	var tick_slot: String = str(p.get("tick_slot", "field"))
	var tick_carrier: String = str(o.get("slot_meta", {}).get(tick_slot, {}).get("carrier", tick_slot))
	var subs: Array = [] if picked and tick_carrier in ["field_enter", "field_exit"] else o.slots.get(tick_slot, [])
	var nat := []
	for n in p.get("native", []):
		var params: Dictionary = n.duplicate()
		params.erase("family")
		nat.append({"family": n.family, "uid": o.uid + ".native." + n.family, "params": params, "slots": {}})
	var rm: float = SpecTowers.field_radius(cb.game, int(ctx.tower)) if SpecCombat.spec_of(cb) != null else 1.0     # F7 UT20
	if rm != 1.0: cb.count("tower.field_base")
	var fdur := float(p.dur)
	var bm = cb.game.get("mods") if cb.game != null else null
	if bm != null and (bm.any("field_radius") or bm.any("field_duration")):     # ST3 Area & Ground / Long Trail
		var fc := {"rune": str(o.get("rune", "")), "kind": str(p.get("kind", ""))}
		rm *= bm.value("field_radius", 1.0, fc)
		fdur *= bm.value("field_duration", 1.0, fc)
		cb.count("mods.field")
	var gspec = cb.game.get("spec") if cb.game != null else null
	var default_tick: float = float(gspec.reference.get("field_tick_s", 1.0)) if gspec is Dictionary and gspec.has("reference") else 1.0
	var interval := float(p.get("tick_interval", default_tick))
	add_field(cb, {"pos": pos, "r": float(p.r) * rm, "left": fdur, "dur": fdur, "native": nat,
		"expand": float(p.get("expanded", 0.0)) * rm if rm == 1.0 else maxf(float(p.get("expanded", 0.0)), float(p.r) * rm), "subs": subs,
		"gen": int(ctx.gen), "kind": p.kind, "tower": ctx.tower, "next_tick": cb.game.now + interval, "tick_interval": interval,
		"element": cb.visual_element(o, ctx), "picked": picked, "source": o.uid, "power": float(ctx.power) if picked else 1.0, "artifact_child": ctx.get("artifact_child", false), "artifact_status_mult": ctx.get("artifact_status_mult", 1.0)}.merged(field_event_data(o)), ctx.budget)


static func add_field(cb, f: Dictionary, event_budget = null) -> void:
	cb.effects.prepare_field(f)
	if f.has("route_flow"):
		f["created_at"] = cb.game.now
		f["expires_at"] = cb.game.now + float(f.left)
	f.pos = cellv(f.pos)
	for x in cb.fields:
		if x.tower == f.tower and x.kind == f.kind and x.pos == f.pos and bool(x.get("artifact_child", false)) == bool(f.get("artifact_child", false)) and (not x.get("picked", false) and not f.get("picked", false) or x.get("source", "") == f.get("source", "")) and x.get("route_id", "") == f.get("route_id", ""):
			if f.has("route_flow"):
				x.expires_at = maxf(float(x.expires_at), float(f.expires_at))
				x.left = maxf(0.0, float(x.expires_at) - cb.game.now)
			else:
				x.left = maxf(x.left, f.left)
			x.dur = maxf(x.dur, f.dur)
			cb.count("field.created_logical")
			cb.count("field.merged")
			return
	cb.count("field.created_logical")
	cb._fid += 1
	f.fid = cb._fid                       # stable identity: field dictionaries change every tick
	cb.fields.append(f)
	if f.get("picked", false):
		cb.count("field.created." + str(f.kind))
	cb.game.vfx.field_start(f)
	cb.membership.add(f, event_budget)
	if not f.has("route_flow"):
		cb.effects.extend_field(f, event_budget)


static func remove_field_enemy(cb, e, reason: String = "despawned") -> void:
	cb.membership.remove_enemy(e, reason)


static func in_field_kind(cb, e, kind: String) -> bool:
	for f in cb.fields:
		if str(f.kind) == kind and (CombatRoutes.inside(f, e) if f.has("route_flow") else (e.tile_pos() - f.pos).length() <= float(f.r)):
			return true
	return false


static func native_amount(f: Dictionary) -> float:
	for o in f.get("native", []):
		if str(o.get("family", "")) == "Damage": return float(o.params.amount)
	return 0.0


static func ash_field(cb, pos: Vector2, r: float, dur: float, dps: float, tower: int, expand: float, why: String) -> void:
	var nat: Array = [{"family": "Damage", "uid": "spec.ash", "params": {"amount": dps, "element": "fire"}, "slots": {}}] if dps > 0.0 else []
	add_field(cb, {"pos": pos, "r": r, "left": dur, "dur": dur, "native": nat, "subs": [], "gen": 0, "kind": "ash",
		"element": "fire", "tower": tower, "expand": expand, "next_tick": cb.game.now + 0.3})
	cb.count(why)


static func update_fields(cb, dt: float) -> void:
	if cb.fields.is_empty():
		return
	cb.membership.step()
	var touched := {}
	for f in cb.fields.duplicate():
		if f.has("route_flow"):
			CombatRoutes.step_field(cb, f, dt)
			continue
		f.left -= dt
		if f.left <= 0.0:
			cb.fields.remove_at(cb.fields.find(f))
			cb.membership.remove(f, "field_expired")
			cb.game.vfx.field_end(f)
			cb.effects.field_expired(f)
			if str(f.kind) == "fire_trail" and SpecCombat.fx(cb, "burn.ash_trail"):
				ash_field(cb, f.pos, float(f.r), SpecCombat.fxp(cb, "burn.ash_trail", "dur_s", 1.5), native_amount(f) * SpecCombat.fxp(cb, "burn.ash_trail", "dps_frac", 0.3), int(f.tower), float(f.get("expand", 0.0)), "burn.ash_trail")
			continue
		if cb.game.now + 0.0001 >= f.next_tick:
			f.next_tick = maxf(f.next_tick, cb.game.now - dt) + float(f.get("tick_interval", 1.0))
			var picked: bool = bool(f.get("picked", false))
			var batch: Dictionary = {"left": int(cb.BUD.applications_per_root_event)}
			var subs: Array = f.subs
			if cb.intent_measure: cb.count("intent.field_tick_batches")
			for e in cb.alive():
				var k := "%d|%s|%d" % [e.eid, f.kind, f.tower]
				if picked:
					k += "|" + str(f.get("source", ""))
				if (cellv(e.tile_pos()) == f.pos or (float(f.get("expand", 0.0)) > 0.0 and (e.tile_pos() - f.pos).length() <= float(f.r))) and not touched.has(k):
					touched[k] = true
					cb.count("field.hit")
					if SpecCombat.fx(cb, "burn.heat_mark"): SpecCombat.heat_mark(cb, e)
					if cb.intent_measure: cb.intent_field_depth += 1
					if f.get("artifact_child", false):
						var child: Dictionary = cb.ctx_new(f.tower, int(f.gen), batch, float(f.get("power", 1.0)))
						child["element"] = str(f.get("element", child.element))
						child.artifact_child = true
						child.artifact_status_mult = f.get("artifact_status_mult", 1.0)
						var fuid0: String = cb.next_hit_uid("field_tick", e.eid)
						child["hit_uid"] = fuid0
						child["valid_hit_uid"] = fuid0
						cb.run_event(f.native + subs, e, e.tile_pos(), child)
					elif picked:
						cb.count("field.picked_tick." + str(f.kind))
						var pctx: Dictionary = cb.ctx_new(f.tower, int(f.gen) + 1, batch, float(f.power))
						pctx["element"] = str(f.get("element", pctx.element))
						var fuid1: String = cb.next_hit_uid("field_tick", e.eid)
						pctx["hit_uid"] = fuid1
						pctx["valid_hit_uid"] = fuid1
						cb.run_event(f.native + subs, e, e.tile_pos(), pctx)
					else:
						var nctx: Dictionary = cb.ctx_new(f.tower, f.gen)
						nctx["element"] = str(f.get("element", nctx.element))
						var fuid2: String = cb.next_hit_uid("field_tick", e.eid)
						nctx["hit_uid"] = fuid2
						nctx["valid_hit_uid"] = fuid2
						cb.run_event(f.native + subs, e, e.tile_pos(), nctx)
					if cb.intent_measure: cb.intent_field_depth -= 1
