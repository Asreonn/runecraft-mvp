extends Control
## Center-screen reward pop & fly-to-destination + live 3D voxel chest opening animation (structure_ui_v3).
## Display-only: all transactions commit synchronously in scripts/structures.gd before this runs.
## Replaces legacy receipt modals with:
##   - Positive rewards: appear at screen center in their true object identity (3D rune in rune socket,
##     tower glyph on octagonal plate, relic in hexagonal reliquary, mana/stones/HRP icon + amount),
##     hold briefly, then fly along a smooth arc straight into their HUD destination (or Cave loot bag).
##   - Negative outcomes (trap, cave collapse, Seraph vanish): sleek crimson center beat
##     that pops in, holds briefly, and fades out — zero Continue click required.
##   - Caravan chests: real 3D voxel base + hinged lid (assets/props/chests/chest_<kind>_{base,lid}.glb)
##     in a transparent SubViewport at 45 deg pitch / 45 deg diagonal yaw; lid swings open with a soft
##     additive bloom and the reward pops out of the chest before flying to its destination.
## Fully skippable, honors Motion.reduced_motion, and skips 3D SubViewports in headless mode.

const Motion := preload("res://ui/ui_motion.gd")
const Assets := preload("res://scripts/runtime_assets.gd")
const GLB := preload("res://scripts/glb.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const UISkin := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")
const Fx := preload("res://ui/ui_fx.gd")
const RuneIcon := preload("res://ui/rune_icon.gd")
const RelicSocket := preload("res://ui/relic_socket.gd")
const RaritySlot := preload("res://ui/rarity_slot.gd")

static var _chest_meta: Dictionary = {}

var game
var _active: Array[Node] = []
var _deliveries: Dictionary = {}
var _next_delivery := 0


func snapshot_slots() -> Dictionary:
	var slots := _owned_slots()
	slots["rune_previous"] = game.inventory.duplicate(true)
	return slots


func _owned_slots() -> Dictionary:
	return {"rune": game.inventory.duplicate(), "body": game.armory.duplicate(), "relic": game.artifacts.belt_slots()}


func _changed_slots(before: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var after := _owned_slots()
	var rune_previous: Array = before.get("rune_previous", [])
	for kind: String in after:
		var prev: Array = before.get(kind, [])
		for i in after[kind].size():
			var item = after[kind][i]
			if kind == "relic" and item == "":
				continue
			var old = prev[i] if i < prev.size() else ("" if kind == "relic" else null)
			var in_place: bool = kind == "rune" and i < rune_previous.size() and rune_previous[i] != item
			if item != null and (not is_same(old, item) or in_place):
				if kind == "relic" and old in after[kind]: old = ""
				out.append({"kind": kind, "index": i, "item": item, "previous": rune_previous[i] if in_place else old})
	return out


func _assign_delivery(reward: Dictionary, changes: Array[Dictionary]) -> Dictionary:
	var kind := str(reward.get("kind", ""))
	if kind == "blessed_rune":
		kind = "rune"
	elif kind == "curse":
		kind = "relic"
	for change in changes:
		if change.kind != kind:
			continue
		if kind == "rune":
			if not reward.get("item") is Dictionary or game.rl.canonical(reward.item) != game.rl.canonical(change.item):
				continue
		elif kind == "body":
			var offered: Dictionary = game.structures.reward_body_item(reward.get("item", {}))
			if offered.get("tower") != change.item.get("tower") or int(offered.get("grade", 1)) != int(change.item.get("grade", 1)):
				continue
		elif kind == "relic" and reward.get("curse", reward.get("artifact")) != change.item:
			continue
		changes.erase(change)
		_next_delivery += 1
		_deliveries[_next_delivery] = change
		var result := reward.duplicate()
		if kind == "body":
			result.item = change.item
		result["_delivery"] = _next_delivery
		return result
	return reward


## The inventory view reflects prior contents while the gameplay inventory already owns the reward.
func displayed_item(kind: String, item, index: int):
	for change: Dictionary in _deliveries.values():
		if change.kind == kind and is_same(change.item, item):
			return change.previous if change.index == index else ("" if kind == "relic" else null)
	return item


func _finish_delivery(reward: Dictionary) -> void:
	var id := int(reward.get("_delivery", -1))
	if not _deliveries.has(id):
		return
	var delivered: Dictionary = _deliveries[id]
	_deliveries.erase(id)
	# A later blessing can land first. A badge for an earlier state cannot hide the landed item again.
	for prior in _deliveries.keys():
		var pending: Dictionary = _deliveries[prior]
		if prior < id and pending.kind == delivered.kind and is_same(pending.item, delivered.item):
			_deliveries.erase(prior)
	if is_instance_valid(game.hud):
		game.hud.refresh()


func _delivery_slot(reward: Dictionary) -> Control:
	var change: Dictionary = _deliveries.get(int(reward.get("_delivery", -1)), {})
	if change.is_empty():
		return null
	var hud = game.hud
	var slots: Array = hud.get_meta("artifact_slots", []) if change.kind == "relic" else (hud.armory_slots if change.kind == "body" else hud.inv_slots)
	return slots[change.index] if change.index < slots.size() else null


func setup(g) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = g
	name = "RewardFlyLayer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _chest_meta.is_empty() and Assets.exists("res://assets/props/chests/chests_meta.json"):
		_chest_meta = JSON.parse_string(Assets.text("res://assets/props/chests/chests_meta.json")).get("chests", {})


func is_playing() -> bool:
	_prune()
	return not _active.is_empty()


func skip_all() -> void:
	for n in _active:
		if is_instance_valid(n):
			_free_node_clean(n)
	_active.clear()
	if not _deliveries.is_empty():
		_deliveries.clear()
		if is_instance_valid(game.hud):
			game.hud.refresh()


func _prune() -> void:
	_active = _active.filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion())


func _free_node_clean(n: Node) -> void:
	if not is_instance_valid(n):
		return
	# Explicitly free 3D children of any SubViewport before freeing the container so zero RIDs leak on early quit
	for vp in n.find_children("*", "SubViewport", true, false):
		for c in vp.get_children():
			vp.remove_child(c)
			c.free()
	n.queue_free()


func _screen_size() -> Vector2:
	if game != null and game.hud != null:
		return game.hud.ui_rect().size
	return get_viewport_rect().size


## Entry point for structure outcomes: positive rewards fly to their destinations, losses show crimson beats,
## and caravan choices play the 3D voxel chest opening animation first.
func play_rewards(rewards: Array, opts := {}) -> void:
	if game == null or game.hud == null or rewards.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		return
	var sz := _screen_size()
	size = sz
	var origin: Vector2 = opts.get("origin", sz * 0.5)
	var chest_kind: String = str(opts.get("chest_kind", ""))
	var bag_target: Vector2 = opts.get("bag_target", Vector2.ZERO)

	var changes: Array[Dictionary] = _changed_slots(opts.before) if opts.has("before") else []
	var positives: Array = []
	var negatives: Array = []
	for r in rewards:
		if not (r is Dictionary):
			continue
		var k := str(r.get("kind", ""))
		if k in ["trap", "collapse", "seraph_loss"]:
			negatives.append(r)
		else:
			positives.append(_assign_delivery(r, changes) if bag_target == Vector2.ZERO or k == "curse" else r)

	var reward_delay := 0.0
	if chest_kind != "" and not Motion.reduced_motion and _chest_meta.has(chest_kind):
		var is_trap := negatives.size() > 0 and positives.is_empty()
		_spawn_3d_chest(chest_kind, origin, is_trap)
		reward_delay = 0.44

	# Spawn positive rewards flying to destinations
	var n_pos := positives.size()
	for i in n_pos:
		var spread := (float(i) - float(n_pos - 1) * 0.5) * 140.0
		var start := origin + Vector2(spread, -24.0 if chest_kind != "" else -16.0)
		var to_bag: bool = bag_target != Vector2.ZERO and positives[i].kind != "curse"
		var dest := bag_target if to_bag else _destination_for(positives[i])
		# final polish 2026-11-27: several rewards leave one after another (0.24 s apart), never on top of each other
		var rr: Dictionary = positives[i]
		if to_bag and bool(opts.get("compact", false)):
			rr = rr.duplicate()
			rr["_compact"] = true
		_spawn_reward_fly(rr, start, dest, reward_delay + 0.24 * float(i))

	# Spawn loss beats below any open modal.
	var neg_base := origin
	var sd = game.hud.structure_decision if game != null and game.hud != null else null
	if sd != null and sd.visible and sd.panel != null and sd.panel.visible:
		neg_base = Vector2(sz.x * 0.5, minf(sz.y - 52.0, sd.panel.position.y + sd.panel.size.y + 44.0))
	elif not positives.is_empty():
		neg_base = origin + Vector2(0.0, 96.0)
	for j in negatives.size():
		_spawn_loss_beat(negatives[j], neg_base + Vector2(0.0, 62.0 * float(j)), reward_delay + 0.08 * float(j))
	if not _deliveries.is_empty():
		game.hud.refresh()


## Relic grants and replacements both animate to the slot changed by the transaction.
func play_relic_changes(before: Dictionary, origin: Vector2) -> void:
	if game == null or game.hud == null or DisplayServer.get_name() == "headless":
		return
	var catalog: Dictionary = preload("res://scripts/artifacts.gd").data().artifacts
	var rewards: Array = []
	for change in _changed_slots(before):
		if change.kind != "relic":
			continue
		# An existing relic can shift when the player removes an item from the belt.
		if change.item in before.get("relic", []):
			continue
		if game.structures.is_curse(str(change.item)):
			rewards.append({"kind": "curse", "curse": change.item, "name": game.structures.curse_title(str(change.item))})
			continue
		if not catalog.has(change.item):
			continue
		var item: Dictionary = catalog[change.item]
		rewards.append({"kind": "relic", "rarity": item.rarity, "icon": item.icon, "artifact": change.item,
			"name": preload("res://scripts/artifacts.gd").text(change.item, "name")})
	play_rewards(rewards, {"before": before, "origin": origin})


# ------------------------------------------------------------------ 3D voxel chest opening

func _spawn_3d_chest(chest_kind: String, at: Vector2, is_trap: bool) -> void:
	var info: Dictionary = _chest_meta.get(chest_kind, {})
	if info.is_empty():
		return
	var base_rel: String = str(info.parts.base.file)
	var lid_rel: String = str(info.parts.lid.file)
	if not Assets.exists("res://assets/" + base_rel) or not Assets.exists("res://assets/" + lid_rel):
		return

	var wrap := Control.new()
	wrap.name = "ChestOpen3D_" + chest_kind
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box_sz := Vector2(300, 300)
	wrap.size = box_sz
	wrap.position = (at - box_sz * 0.5 + Vector2(0, 12)).round()
	wrap.pivot_offset = box_sz * 0.5
	add_child(wrap)
	_active.append(wrap)

	# Soft floor shadow halo behind the 3D chest
	var glow_col: Color = RU.BAD if is_trap else RU.GOLD
	var bg_halo := Fx.halo(wrap, box_sz * 0.5 + Vector2(0, 16), Vector2(260, 220), Color(glow_col, 0.0))

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size = box_sz
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(svc)

	var vp := SubViewport.new()
	vp.size = Vector2i(360, 360)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)

	# Cozy voxel lighting rig matching tools/render_structure_icons.gd
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#94A0B8")
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.94
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var key := DirectionalLight3D.new()
	key.light_color = Color("#FFF0D6")
	key.light_energy = 0.96
	key.rotation_degrees = Vector3(-48, -34, 0)
	vp.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#9EC0FF")
	fill.light_energy = 0.38
	fill.rotation_degrees = Vector3(-16, 112, 0)
	vp.add_child(fill)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#E4F2FF")
	rim.light_energy = 0.68
	rim.rotation_degrees = Vector3(-22, 162, 0)
	vp.add_child(rim)

	# Interior treasure point light (ramps up as lid swings open!)
	var inner_light := OmniLight3D.new()
	inner_light.light_color = Color("#FF6A6A") if is_trap else Color("#FFE28A")
	inner_light.light_energy = 0.0
	inner_light.omni_range = 2.8
	inner_light.position = Vector3(0.0, 0.36, 0.0)
	vp.add_child(inner_light)

	# Root chest rig: base + back-top hinge holding the lid
	var rig := Node3D.new()
	vp.add_child(rig)

	var base_node := GLB.instance(base_rel)
	var b_off: Array = info.parts.base.offset
	base_node.position = Vector3(float(b_off[0]), float(b_off[1]), float(b_off[2]))
	rig.add_child(base_node)

	var hinge := Node3D.new()
	hinge.name = "LidHinge"
	var h_arr: Array = info.hinge
	hinge.position = Vector3(float(h_arr[0]), float(h_arr[1]), float(h_arr[2]))
	rig.add_child(hinge)

	var lid_node := GLB.instance(lid_rel)
	var l_rel: Array = info.lid_rel_hinge
	lid_node.position = Vector3(float(l_rel[0]), float(l_rel[1]), float(l_rel[2]))
	hinge.add_child(lid_node)

	# Exact game camera: 45 deg pitch, 45 deg diagonal yaw, orthographic (add to tree BEFORE look_at!)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.95
	var ctr := Vector3(0.0, 0.40, -0.04)
	var dir := Vector3(0.70710678, 1.0, 0.70710678).normalized()
	cam.near = 0.1
	cam.far = 20.0
	vp.add_child(cam)
	cam.look_at_from_position(ctr + dir * 5.0, ctr, Vector3.UP)

	# Animation timeline (purely visual, 1.45s total):
	# 0.00-0.22s: chest pops in with anticipation bounce
	# 0.24-0.58s: lid swings open (-1.62 rad) + warm interior light + soft landing bloom
	# 1.05-1.42s: fade out & free
	wrap.scale = Vector2(0.55, 0.55)
	wrap.modulate.a = 0.0
	var tw := wrap.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(wrap, "modulate:a", 1.0, 0.16)
	tw.tween_property(wrap, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(bg_halo, "modulate:a", 0.38, 0.28).set_delay(0.20)
	# Anticipation squash right before lid pops
	tw.tween_property(rig, "scale", Vector3(1.06, 0.92, 1.06), 0.10).set_delay(0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(rig, "scale", Vector3.ONE, 0.18).set_delay(0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Lid hinge swings open upward & backward!
	tw.tween_property(hinge, "rotation:x", -1.62, 0.34).set_delay(0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(inner_light, "light_energy", 2.8, 0.24).set_delay(0.28)
	tw.tween_callback(func():
		if is_instance_valid(wrap) and wrap.is_inside_tree():
			Fx.land(wrap, box_sz * 0.5 - Vector2(0, 12), glow_col, 118.0)
	).set_delay(0.32)
	tw.tween_property(bg_halo, "modulate:a", 0.0, 0.34).set_delay(1.08)
	tw.tween_property(wrap, "modulate:a", 0.0, 0.34).set_delay(1.10)
	tw.set_parallel(false)
	tw.tween_callback(func():
		_active.erase(wrap)
		_free_node_clean(wrap)
	)


# ------------------------------------------------------------------ center pop & fly-to-destination

func _spawn_reward_fly(r: Dictionary, start: Vector2, dest: Vector2, delay: float) -> void:
	var kind := str(r.get("kind", ""))
	if kind == "empty":
		_spawn_muted_beat(str(r.get("name", T.t("structure_reward_empty"))), start, delay)
		return

	var badge := _build_reward_token(r)
	badge.name = "FlyReward_" + kind
	if r.has("_delivery"):
		badge.tree_exiting.connect(func(): _finish_delivery.call_deferred(r), CONNECT_ONE_SHOT)
	add_child(badge)
	_active.append(badge)
	badge.reset_size()
	var bsz := badge.get_combined_minimum_size()
	badge.size = bsz
	badge.pivot_offset = bsz * 0.5
	badge.position = (start - bsz * 0.5).round()
	badge.modulate.a = 0.0
	var accent := _accent_for(r)

	if Motion.reduced_motion:
		var rtw := badge.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		if delay > 0.0:
			rtw.tween_interval(delay)
		rtw.tween_property(badge, "modulate:a", 1.0, 0.14)
		rtw.tween_interval(0.95)
		rtw.tween_property(badge, "modulate:a", 0.0, 0.22)
		rtw.tween_callback(func():
			_finish_delivery(r)
			_active.erase(badge)
			badge.queue_free()
		)
		return

	if kind != "curse": badge.scale = Vector2(0.45, 0.45)
	var p0 := start

	var tw := badge.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if delay > 0.0:
		tw.tween_interval(delay)
	# 1) Pop in at center (rising gently above chest)
	tw.tween_callback(func():
		if is_instance_valid(badge) and badge.is_inside_tree():
			Fx.land(self, p0, accent, 84.0)
	)
	tw.set_parallel(true)
	tw.tween_property(badge, "modulate:a", 1.0, 0.16)
	if kind != "curse": tw.tween_property(badge, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(badge, "position:y", (p0.y - 36.0) - bsz.y * 0.5, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Switch back to sequential for hold -> fly -> landing burst!
	tw.set_parallel(false)
	# 2) Brief hold so the player clearly reads the icon & amount
	tw.tween_interval(0.56)
	# 3) Fly along curved arc straight to destination HUD slot / plaque
	var fly_start := Vector2(p0.x, p0.y - 36.0)
	tw.tween_method(func(t: float):
		if not is_instance_valid(badge):
			return
		var end := _live_destination(r, dest)
		var delta := end - p0
		var perp := Vector2(-delta.y, delta.x).normalized() * clampf(delta.length() * 0.18, 36.0, 120.0)
		if perp.y > 0.0:
			perp = -perp
		var arch := (p0 + end) * 0.5 + perp
		var pos := fly_start.lerp(arch, t).lerp(arch.lerp(end, t), t)
		badge.position = (pos - bsz * 0.5).round()
		var sc := lerpf(1.0, 0.44, t * t)
		if kind != "curse": badge.scale = Vector2(sc, sc)
		badge.modulate.a = 1.0 if t < 0.82 else lerpf(1.0, 0.0, (t - 0.82) / 0.18),
		0.0, 1.0, 0.48
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	# 4) Landing burst on destination
	tw.tween_callback(func():
		if is_inside_tree():
			Fx.land(self, _live_destination(r, dest), accent, 58.0)
		var delivered_slot := _delivery_slot(r)
		_finish_delivery(r)
		_pulse_destination(r, delivered_slot)
		_active.erase(badge)
		if is_instance_valid(badge):
			badge.queue_free()
	)


func _spawn_loss_beat(r: Dictionary, at: Vector2, delay: float) -> void:
	var kind := str(r.get("kind", ""))
	var pill := PanelContainer.new()
	pill.name = "LossBeat_" + kind
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", RU.flat_box(Color("#3C1219", 0.99), Color("#E05263"), 10, Vector4(18, 12, 20, 12), 2))

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(hb)

	if kind == "trap":
		hb.add_child(RU.tex_rect("rune/resource__icon__mana", Vector2(34, 34), true))
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", -1)
		v.add_child(S.label("-%s" % RU.fmt_int(roundi(float(r.get("amount", 0)))), 24, Color("#FF9EA8"), "head"))
		v.add_child(S.label(RU.upper_tr(T.t("reward_kind_mana")), 11, Color("#E0A0A8"), "bold"))
		hb.add_child(v)
	else:
		hb.add_child(RU.sigil_icon("disruptor", 30.0, Color("#FF9EA8"), RU.GROOVE, 2.8))
		var txt := str(r.get("name", ""))
		if txt == "":
			txt = T.t("structure_cave_collapse") if kind == "collapse" else T.t("structure_seraph_loss")
		var lbl := S.label(txt, 16, Color("#FFD6DC"), "head")
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(minf(340.0, maxf(180.0, float(txt.length()) * 9.5)), 0)
		hb.add_child(lbl)

	add_child(pill)
	_active.append(pill)
	pill.reset_size()
	var psz := pill.get_combined_minimum_size()
	pill.size = psz
	pill.pivot_offset = psz * 0.5
	pill.position = (at - psz * 0.5).round()
	pill.modulate.a = 0.0

	var tw := pill.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func():
		if is_inside_tree():
			Fx.land(self, at, RU.BAD, 92.0)
	)
	if Motion.reduced_motion:
		tw.tween_property(pill, "modulate:a", 1.0, 0.14)
		tw.tween_interval(1.25)
		tw.tween_property(pill, "modulate:a", 0.0, 0.28)
	else:
		pill.scale = Vector2(0.75, 0.75)
		tw.set_parallel(true)
		tw.tween_property(pill, "modulate:a", 1.0, 0.16)
		tw.tween_property(pill, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.set_parallel(false)
		tw.tween_interval(1.25)
		tw.set_parallel(true)
		tw.tween_property(pill, "position:y", pill.position.y - 24.0, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(pill, "modulate:a", 0.0, 0.34)
		tw.set_parallel(false)
	tw.tween_callback(func():
		_active.erase(pill)
		if is_instance_valid(pill):
			pill.queue_free()
	)


func _spawn_muted_beat(text: String, at: Vector2, delay: float) -> void:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", RU.flat_box(Color("#25283A", 0.94), Color("#636A82"), 10, Vector4(16, 10, 18, 10), 1))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.add_child(RU.sigil_icon("gate", 22.0, RU.TEXT_DIM))
	hb.add_child(S.label(text, 15, RU.INK, "head"))
	pill.add_child(hb)
	add_child(pill)
	_active.append(pill)
	pill.reset_size()
	var psz := pill.get_combined_minimum_size()
	pill.size = psz
	pill.position = (at - psz * 0.5).round()
	pill.modulate.a = 0.0
	var tw := pill.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(pill, "modulate:a", 1.0, 0.16)
	tw.tween_interval(0.85)
	tw.tween_property(pill, "modulate:a", 0.0, 0.28)
	tw.tween_callback(func():
		_active.erase(pill)
		if is_instance_valid(pill):
			pill.queue_free()
	)


# ------------------------------------------------------------------ reward token visuals (4-kind identity)

func _build_reward_token(r: Dictionary) -> Control:
	var kind := str(r.get("kind", ""))
	var item = r.get("item", {})
	var accent := _accent_for(r)

	var wrap := VBoxContainer.new()
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	wrap.add_theme_constant_override("separation", 6)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var icon_box := Control.new()
	icon_box.custom_minimum_size = Vector2(76, 76)
	icon_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(icon_box)

	# Soft additive halo behind the floating token (no rays)
	Fx.halo(icon_box, Vector2(38, 38), Vector2(128, 128), Color(accent, 0.42))

	var caption := ""
	var cap_col := RU.GOLD_HI
	match kind:
		"mana":
			var ic := RU.tex_rect("rune/resource__icon__mana", Vector2(56, 56), true)
			ic.position = Vector2(10, 10)
			icon_box.add_child(ic)
			caption = "+%s" % RU.fmt_int(roundi(float(r.get("amount", 0))))
			cap_col = V8.MANA_INK.lightened(0.25)
		"stones", "stones_quote", "passive":
			var ic := RU.tex_rect("rune/resource__icon__mana-stone", Vector2(56, 56), true)
			ic.position = Vector2(10, 10)
			icon_box.add_child(ic)
			caption = "+%s" % RU.fmt_int(roundi(float(r.get("amount", 0))))
			cap_col = V8.STONE_INK.lightened(0.25)
		"hrp":
			var sl := RaritySlot.new()
			sl.setup("legendary")
			sl.size = Vector2(68, 68)
			sl.position = Vector2(4, 4)
			icon_box.add_child(sl)
			var ic := RU.tex_rect("rune/resource__icon__krp-64", Vector2(44, 44), true)
			ic.position = Vector2(16, 16)
			icon_box.add_child(ic)
			caption = "+%d %s" % [int(r.get("amount", 0)), RU.upper_tr(T.t("acc_hrp_short")) if T.has("acc_hrp_short") else "KRP"]
			cap_col = RU.GOLD_HI
		"rune", "blessed_rune":
			var rv := _FlyRuneSocket.new()
			rv.rune = item if item is Dictionary else {}
			rv.game = game
			rv.size = Vector2(72, 72)
			rv.position = Vector2(2, 2)
			icon_box.add_child(rv)
			caption = str(r.get("name", ""))
			if kind == "blessed_rune":
				caption += " ×1,5"
			cap_col = RU.GOLD_HI if kind == "blessed_rune" else RU.INK
		"body":
			var tv := _FlyTowerSocket.new()
			tv.body_item = item if item is Dictionary else {}
			tv.game = game
			tv.size = Vector2(72, 72)
			tv.position = Vector2(2, 2)
			icon_box.add_child(tv)
			caption = str(r.get("name", ""))
			cap_col = RU.INK
		"relic", "artifact_token", "cursed_cache", "curse":
			var rs := RelicSocket.new()
			var rar := str(r.get("rarity", "epic"))
			var ikey := str(r.get("icon", "rune/resource__icon__relic"))
			if not ikey.is_empty() and not Assets.exists("res://assets/ui/%s.png" % ikey):
				ikey = "icon_" + ikey
			rs.cursed = kind == "curse"
			if not rs.cursed:
				rs.setup(rar, UISkin.tex(ikey if Assets.exists("res://assets/ui/%s.png" % ikey) else "rune/resource__icon__relic"))
			rs.size = Vector2(74, 74)
			rs.position = Vector2(1, 1)
			icon_box.add_child(rs)
			caption = game.structures.curse_title(str(r.curse)) if rs.cursed else str(r.get("name", RU.upper_tr(T.t("structure_reward_artifact_token"))))
			cap_col = RU.BAD if rs.cursed else RU.GOLD_HI
		_:
			var ic := RU.tex_rect("rune/meta__emblem", Vector2(54, 54), true)
			ic.position = Vector2(11, 11)
			icon_box.add_child(ic)
			caption = str(r.get("name", ""))

	if bool(r.get("_compact", false)):
		caption = ""             # cave bag drops: icon only, no name caption over the panel
	if caption != "":
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_theme_stylebox_override("panel", RU.flat_box(Color("#1A1C2A", 0.92), Color(accent, 0.72), 6, Vector4(12, 4, 12, 4), 1))
		var lbl := S.label(RU.upper_tr(caption), 15, cap_col, "head")
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pill.add_child(lbl)
		wrap.add_child(pill)

	return wrap


func _accent_for(r: Dictionary) -> Color:
	var kind := str(r.get("kind", ""))
	match kind:
		"mana": return V8.MANA_INK
		"stones", "stones_quote", "passive": return V8.STONE_INK
		"rune":
			var it = r.get("item", {})
			return Fx.grade_light(int(it.get("grade", 1)) if it is Dictionary else 1)
		"blessed_rune", "hrp": return RU.GOLD_HI
		"relic":
			return V8.RARITY.get(str(r.get("rarity", "rare")), RU.GOLD)
		"artifact_token", "cursed_cache": return RU.GOLD
		"trap", "collapse", "seraph_loss", "curse": return RU.BAD
	return RU.GOLD


func _live_destination(reward: Dictionary, fallback: Vector2) -> Vector2:
	var slot := _delivery_slot(reward)
	return slot.get_global_rect().get_center() if is_instance_valid(slot) and slot.is_visible_in_tree() else fallback


func _destination_for(r: Dictionary) -> Vector2:
	var hud = game.hud
	var sz := _screen_size()
	var kind := str(r.get("kind", ""))
	var incoming := _delivery_slot(r)
	if is_instance_valid(incoming) and incoming.is_visible_in_tree():
		return incoming.get_global_rect().get_center()
	match kind:
		"mana":
			if hud.counters.has("mana") and is_instance_valid(hud.counters.mana[0]):
				return hud.counters.mana[0].get_global_rect().get_center()
			return Vector2(96, 36)
		"stones", "stones_quote", "passive":
			if hud.counters.has("stone") and is_instance_valid(hud.counters.stone[0]):
				return hud.counters.stone[0].get_global_rect().get_center()
			return Vector2(248, 36)
		"hrp":
			if hud.run_meta != null and is_instance_valid(hud.run_meta.hrp_lbl) and hud.run_meta.plaque.visible:
				return hud.run_meta.hrp_lbl.get_global_rect().get_center()
			return Vector2(180, 76)
		"rune", "blessed_rune":
			if not hud.panel_collapsed and hud.current_tab == "craft":
				for i in range(hud.inv_slots.size() - 1, -1, -1):
					if i < game.inventory.size() and game.inventory[i] != null and hud.inv_slots[i].is_visible_in_tree():
						return hud.inv_slots[i].get_global_rect().get_center()
				if not hud.inv_slots.is_empty() and hud.inv_slots[0].is_visible_in_tree():
					return hud.inv_slots[0].get_global_rect().get_center()
			if hud.tabs.has("craft") and is_instance_valid(hud.tabs.craft):
				return hud.tabs.craft.get_global_rect().get_center()
			return Vector2(sz.x - 160.0, 36.0)
		"body":
			if not hud.panel_collapsed and hud.current_tab == "craft":
				for i in range(hud.armory_slots.size() - 1, -1, -1):
					if i < game.armory.size() and game.armory[i] != null and hud.armory_slots[i].is_visible_in_tree():
						return hud.armory_slots[i].get_global_rect().get_center()
			if hud.tabs.has("craft") and is_instance_valid(hud.tabs.craft):
				return hud.tabs.craft.get_global_rect().get_center()
			return Vector2(sz.x - 160.0, 36.0)
		"relic", "artifact_token", "cursed_cache", "curse":
			if not hud.panel_collapsed and hud.current_tab == "craft" and hud.has_meta("artifact_slots"):
				var slots: Array = hud.get_meta("artifact_slots")
				var cnt: int = game.artifacts.belt_size() if game.artifacts != null else 0
				var idx := clampi(maxi(0, cnt - 1), 0, maxi(0, slots.size() - 1))
				if idx < slots.size() and slots[idx].is_visible_in_tree():
					return slots[idx].get_global_rect().get_center()
			if hud.tabs.has("craft") and is_instance_valid(hud.tabs.craft):
				return hud.tabs.craft.get_global_rect().get_center()
			return Vector2(sz.x - 160.0, 36.0)
	return Vector2(sz.x * 0.5, 48.0)


static var _last_cue_ms := -1000

func _pulse_destination(r: Dictionary, delivered_slot: Control) -> void:
	var hud = game.hud
	if hud == null:
		return
	var kind := str(r.get("kind", ""))
	# final polish 2026-11-27: a short landing cue (the existing v8 PCM tones, quality by rarity / grade), at most one
	# per 90 ms so a batch of rewards does not stack into noise
	var now := Time.get_ticks_msec()
	if kind != "curse" and now - _last_cue_ms > 90 and is_inside_tree():
		_last_cue_ms = now
		var q := "common"
		if kind in ["relic", "artifact_token"]: q = str(r.get("rarity", "epic"))
		elif kind in ["rune", "blessed_rune", "body", "tower"] and r.get("item") is Dictionary:
			q = ["common", "common", "uncommon", "rare", "epic", "legendary"][clampi(int(r.item.get("grade", 1)), 1, 5)]
		elif kind == "hrp": q = "rare"
		preload("res://ui/ritual_audio_v8.gd").play(self, q)
	if is_instance_valid(delivered_slot) and delivered_slot.is_visible_in_tree():
		Motion.pulse(delivered_slot, _accent_for(r))
	if kind == "mana" and hud.counters.has("mana") and is_instance_valid(hud.counters.mana[0]):
		Motion.pulse(hud.counters.mana[0], RU.RUNE)
	elif kind in ["stones", "stones_quote", "passive"] and hud.counters.has("stone") and is_instance_valid(hud.counters.stone[0]):
		Motion.pulse(hud.counters.stone[0], RU.GOLD)
	elif kind in ["rune", "blessed_rune"] and hud.tabs.has("craft") and is_instance_valid(hud.tabs.craft):
		Motion.pop(hud.tabs.craft, 0.08)


class _FlyRuneSocket extends Control:
	var rune: Dictionary = {}
	var game

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if rune.is_empty() or not rune.has("rune"):
			RuneIcon.draw_outer_frame(self, r, Color("#B6BCCB"), 1, false, false)
			return
		RuneIcon.draw(self, r, rune, game, false, 0.0, Callable(), r)


class _FlyTowerSocket extends Control:
	var body_item: Dictionary = {}
	var game

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if body_item.is_empty() or not body_item.has("tower"):
			return
		RuneIcon.draw(self, r, body_item, game, false, 0.0, Callable(), r)
