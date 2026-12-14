extends RefCounted
## Targeted checks for enemy_feel (2026-11-26):
##  1. VFX / status anchors fit every remade enemy model's real AABB (incl. boss scale 1.15)
##  2. Procedural display-only animations (per-kind character, phase diversity, hit flinch, death sink/fade)
##  3. Natural walking variance (+-4% speed, varied lateral offset, narrowed kind speed spread)
##  4. Opt-in compact 52x52 large world for new runs (old saves and frozen fixtures stay 64x64)

const Enemy := preload("res://scripts/enemy.gd")
const VFX := preload("res://scripts/vfx.gd")
const Lanes := preload("res://scripts/enemy_lanes.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Probe := preload("res://tools/enemy_lane_probe.gd")
const ALL_KINDS := ["fast", "normal", "shielded", "support", "brute", "mage", "boss"]


func _check_metrics(g, t) -> void:
	var spec: Dictionary = g.spec.duplicate(true)
	var normal: Dictionary = Enemy.get_types(spec).normal
	var boss: Dictionary = Enemy.get_types(spec).boss
	var original := Enemy.metrics_for("normal", spec)
	var boss_metrics := Enemy.metrics_for("boss", spec)
	var radius := Lanes.radius("normal")
	# Vary asset alone, then scale alone, so either omitted key component fails.
	var variants := [
		[{"glb": boss.glb, "scale": normal.scale}, float(normal.scale) / float(boss.scale), boss_metrics],
		[{"glb": normal.glb, "scale": float(normal.scale) * 1.7}, 1.7, original],
		[{"glb": boss.glb, "scale": float(boss.scale) * 1.4}, 1.4, boss_metrics],
	]
	for query_first in [true, false]:
		Enemy._metrics_cache.clear()
		for variant in variants:
			spec.enemies.normal.merge(variant[0], true)
			var ratio: float = variant[1]
			var reference: Dictionary = variant[2]
			var queried := Enemy.metrics_for("normal", spec) if query_first else {}
			var actor := Enemy.new()
			actor.setup(100, "normal", 100.0, g.wb.curve, spec)
			if not query_first:
				queried = Enemy.metrics_for("normal", spec)
			t.check(not queried.is_empty() and queried.size.is_equal_approx(reference.size * ratio)
				and queried.bounds.is_equal_approx(reference.bounds * ratio)
				and is_equal_approx(queried.radius_xz, reference.radius_xz * ratio)
				and actor.model_size.is_equal_approx(queried.size)
				and actor.model_bounds.is_equal_approx(queried.bounds)
				and is_equal_approx(actor.model_radius, queried.radius_3d),
				"enemy metrics agree on independent asset/scale overrides (query first=%s)" % query_first, str(variant[0]))
			t.check(actor.bar_home > actor.model_bounds.y + 0.05 and is_equal_approx(Lanes.radius(actor.kind), radius),
				"overridden model moves its HP bar and keeps its lane footprint")
			actor.free()
			spec.enemies.normal.merge({"glb": normal.glb, "scale": normal.scale}, true)
			var restored := Enemy.new()
			restored.setup(101, "normal", 100.0, g.wb.curve, spec)
			t.check(Enemy.metrics_for("normal", spec) == original and restored.model_size.is_equal_approx(original.size)
				and restored.model_bounds.is_equal_approx(original.bounds), "restoring the default model restores its metrics")
			restored.free()


func run(g, t) -> void:
	t.context = "enemy_feel"
	_check_metrics(g, t)
	# ------------------------------------------------------------------ 1. VFX & model AABB fit
	var v := VFX.new()
	g.add_child(v)
	v.setup(g, g.cam)
	v.set_process(false)
	v.set_cosmetics(true)
	var heights := {}
	for kind in ALL_KINDS:
		g._spawn(kind, g.camps.camps[0].s, 0)
		var e = g.enemies.back()
		e.visible = true
		e.scale = Vector3.ONE
		e.refresh_visual(g.now, 0.0)
		var h: float = e.model_bounds.y - e.model_bounds.x
		heights[kind] = h
		t.check(h > 0.2 and e.model_size.x > 0.1 and e.model_size.z > 0.08, "%s: real AABB measured (H=%.3f)" % [kind, h])
		t.check(e.bar_home > e.model_bounds.y + 0.05 and e.bar_home < e.model_bounds.y + 0.16,
			"%s: HP bar sits cleanly above head (bar=%.3f, top=%.3f)" % [kind, e.bar_home, e.model_bounds.y])
		var hp_y: float = v.hit_point(e).y - e.global_position.y
		t.check(hp_y > e.model_bounds.x + h * 0.35 and hp_y < e.model_bounds.x + h * 0.70,
			"%s: hit_point centered on body (y=%.3f, H=%.3f)" % [kind, hp_y, h])
		# Status skin + glyph
		e.st["burn|ef"] = {"left": 2.0, "stacks": 1, "element": "fire"}
		v.monitor._statuses(e, g.now, 0.12)
		var badges = e.get_node_or_null("StatusIcons")
		t.check(badges != null and badges.position.y > e.bar_home, "%s: status badges sit above HP bar and head" % kind)
		var mesh0: MeshInstance3D = e.model.find_children("*", "MeshInstance3D", true, false)[0]
		t.check(is_equal_approx(float(mesh0.get_instance_shader_parameter("st_h")), h), "%s: status_skin st_h matches model height" % kind)
		# Step walk animation and re-apply skin: st_y0 must stay at rest pose (not drift with bob)
		var y0_rest: float = float(mesh0.get_instance_shader_parameter("st_y0"))
		e.refresh_visual(g.now + 0.1, 0.1)
		v.monitor._statuses(e, g.now + 0.1, 0.12)
		t.check(is_equal_approx(float(mesh0.get_instance_shader_parameter("st_y0")), y0_rest), "%s: status_skin st_y0 immune to walk bob" % kind)
		# Freeze shell proportionally sized to model (not buried tiny cube)
		e.frozen_until = g.now + 2.0
		v.freeze(e, 2.0)
		var shell_rec = e.get_meta("ice_shell")
		var bm: AABB = shell_rec.node.transform * shell_rec.node.mesh.get_aabb()
		t.check(bm.size.y >= h * 0.75, "%s: freeze shell covers model height (shell_y=%.3f vs H=%.3f)" % [kind, bm.size.y, h])
		# Mark & Focus sit above head (even on boss scale 1.15)
		v.mark(e, 1.0, 1.0, "arcane")
		v.focus(e)
		var found_focus := false
		for ch in e.get_children():
			if ch is MeshInstance3D and ch.mesh == v.kit.meshes.gem and ch != shell_rec.node:
				if ch.position.y > e.model_bounds.y + 0.05:
					found_focus = true
		t.check(found_focus, "%s: mark/focus overhead cues sit above model head" % kind)
		# Shield bubble wraps shielded enemy cleanly
		if kind == "shielded":
			e.shield = maxf(e.shield, 10.0)
			v.monitor._shield(e)
			var sh_rec = v.monitor._shields.get(e.eid)
			t.check(sh_rec != null and sh_rec.node.scale.x >= e.model_radius * 0.975, "shielded: shield bubble wraps real body radius")
		e.st.clear()
		e.frozen_until = -1.0
		v.monitor._statuses(e, g.now, 0.12)
	t.check(float(heights.boss) > float(heights.mage) and float(heights.mage) > float(heights.fast),
		"model height ordering matches GLBs (boss > mage > fast)")
	Probe.clear(g)
	v.kit.clear_all()
	g.remove_child(v)
	v.free()

	# ------------------------------------------------------------------ 2. Procedural enemy animations
	var phases := []
	var actors := {}
	for i in ALL_KINDS.size():
		var kind: String = ALL_KINDS[i]
		g._spawn(kind, g.camps.camps[0].s + i * 0.6, 0)
		var e = g.enemies.back()
		e.visible = true
		e.scale = Vector3.ONE
		phases.append(e.bob)
		actors[kind] = e
	# No synchronized phases among consecutive spawns
	var min_phase_diff := TAU
	for i in phases.size():
		for j in range(i + 1, phases.size()):
			var d := absf(wrapf(float(phases[i]) - float(phases[j]), -PI, PI))
			min_phase_diff = minf(min_phase_diff, d)
	t.check(min_phase_diff > 0.2, "enemy animation phases are well-spread (min diff=%.3f)" % min_phase_diff)

	# Walk animation moves the body pose, keeps root `e.position` grounded on world_pos()
	var fast_e = actors["fast"]
	var brute_e = actors["brute"]
	var mage_e = actors["mage"]
	for actor in [fast_e, brute_e, mage_e]:
		actor.refresh_visual(g.now, 0.8)
		var first: Transform3D = actor._body_slot.pose
		var moved := false
		for step in 20:
			actor.refresh_visual(g.now, 0.03)
			moved = moved or not first.is_equal_approx(actor._body_slot.pose)
		t.check(moved and actor._clip == &"walk", actor.kind + " authored gait moves hips")
		t.check(is_equal_approx(actor.position.y, actor.world_pos().y), actor.kind + " stays grounded during walk")
	# Gaits (user 3 Dec): the drummer (mage id) marches on the ground now; every kind maps to a known gait and death
	mage_e.base_speed = 0.0
	mage_e.refresh_visual(g.now, 0.1)
	t.check(mage_e._model_pose.origin.y < 0.02, "drummer stands on the ground when idle (no mage hover)")
	var Enemy := preload("res://scripts/enemy.gd")
	var gaits := ["step", "run", "march", "sway", "hop", "crawl", "trot", "heavy"]
	var deaths := ["tip", "tumble", "crumple", "topple", "melt", "scatter", "roll_over"]
	var bad := []
	for k: String in Enemy.ANIM:
		if not gaits.has(str(Enemy.ANIM[k].gait)) or not deaths.has(str(Enemy.ANIM[k].death)):
			bad.append(k)
	t.check(bad.is_empty(), "every ANIM profile has a known gait and death: %s" % str(bad))
	t.check(Enemy.ANIM.boss.gait == "heavy" and Enemy.ANIM.splitter.gait == "crawl", "bosses walk heavy, mud crawls")
	# crawl keeps the belly on the ground and stretches along the walking direction; hop leaves the ground
	var probe := Enemy.new()
	g.add_child(probe)
	# Use a real static asset to exercise custom-path fallback.
	probe.setup(1, "normal", 100.0, g.wb.curve, g.spec, 1, 1, null, {"glb":"units/tower.glb"})
	t.check(probe._asset == "units/tower.glb" and probe._rig.player == null, "static custom model uses procedural motion")
	probe._anim_cfg = Enemy.ANIM.mudling
	var max_y := 0.0
	var max_fwd := 0.0
	for _s in 40:
		probe.refresh_visual(g.now, 0.03)
		max_y = maxf(max_y, probe._model_pose.origin.y)
		max_fwd = maxf(max_fwd, probe._model_pose.basis.x.length() / probe._model_base_scale.x - 1.0)
	t.check(max_y < 0.005 and max_fwd > 0.08, "crawl: no lift, forward stretch (y=%.3f stretch=%.3f)" % [max_y, max_fwd])
	probe._anim_cfg = Enemy.ANIM.rattle
	max_y = 0.0
	for _s in 40:
		probe.refresh_visual(g.now, 0.03)
		max_y = maxf(max_y, probe._model_pose.origin.y)
	t.check(max_y > 0.04, "hop: airborne (y=%.3f)" % max_y)
	probe.free()
	# Hit flinch reacts to flash and decays
	fast_e.flash = 0.12
	fast_e.refresh_visual(g.now, 0.01)
	t.check(fast_e._flinch > 0.8, "hit flash triggers display-only hit flinch")
	for _f in 15:
		fast_e.refresh_visual(g.now, 0.02)
	t.check(fast_e._flinch <= 0.001, "hit flinch decays cleanly to zero")
	# Death sink/fade hides bars immediately
	fast_e.hp = 1.0
	fast_e.refresh_visual(g.now, 0.01)
	fast_e.play_death()
	t.check(fast_e._dying and not fast_e.hp_bar.visible and not fast_e.hp_back.visible, "play_death hides bars immediately")
	Probe.clear(g)

	# ------------------------------------------------------------------ 3. Natural walking + speed spread
	var vars := []
	var lats := []
	for id in range(1, 25):
		var sv: float = Enemy.speed_variance_for(id, "normal")
		var lj: float = Enemy.lateral_jitter_for(id, "normal")
		vars.append(sv)
		lats.append(lj)
		t.check(sv >= 0.96 - 1e-5 and sv <= 1.04 + 1e-5, "id %d: speed variance inside +-4%%" % id)
		t.check(absf(lj) <= Enemy.LATERAL_JITTER_MAX + 1e-5, "id %d: lateral jitter bounded" % id)
	t.check(vars.max() - vars.min() > 0.04, "speed variance spans across enemies (%.4f..%.4f)" % [vars.min(), vars.max()])
	t.check(lats.max() - lats.min() > 0.04, "lateral jitter spans across enemies (%.4f..%.4f)" % [lats.min(), lats.max()])
	t.check(is_equal_approx(Enemy.speed_variance_for(7, "boss"), 1.0), "boss keeps exact speed variance 1.0")
	# Speed spread narrowed at both camp 1 and camp 6
	var types: Dictionary = Enemy.get_types(g.spec)
	var fast_c1: float = float(Enemy.scaled_stats(types.fast, 100.0, g.spec, 1, 1).speed)
	var boss_c1: float = float(Enemy.scaled_stats(types.boss, 100.0, g.spec, 1, 1).speed)
	var fast_c6: float = float(Enemy.scaled_stats(types.fast, 100.0, g.spec, 26, 1).speed)
	var boss_c6: float = float(Enemy.scaled_stats(types.boss, 100.0, g.spec, 26, 1).speed)
	t.check(fast_c1 / boss_c1 < 2.1 and fast_c1 > 1.3, "camp 1 fast/boss ratio narrowed moderately (%.2f/%.2f=%.2f)" % [fast_c1, boss_c1, fast_c1 / boss_c1])
	t.check(fast_c6 / boss_c6 < 2.4 and fast_c6 > fast_c1, "camp 6 fast/boss ratio stays bounded (%.2f/%.2f=%.2f)" % [fast_c6, boss_c6, fast_c6 / boss_c6])

	# ------------------------------------------------------------------ 4. Compact 52x52 world (opt-in)
	t.check(g.world_size == 64 and not bool(g.campaign.run.modifiers.get("compact_world_v1", false)),
		"frozen test fixture keeps 64x64 world without compact_world_v1")
	t.fresh_layout_v2 = true
	t.fresh_compact_world = true
	var compact = await t.fresh_game()
	t.fresh_layout_v2 = false
	t.fresh_compact_world = false
	if compact != null:
		t.check(bool(compact.campaign.run.modifiers.get("compact_world_v1", false)), "new run sets compact_world_v1 modifier")
		t.check(compact.world_size == 52 and compact.map.size == Vector2i(52, 52), "new run builds a 52x52 large world")
		t.check(compact.camps.camps.size() == 6, "52x52 world retains all 6 permanent camps")
		var saved: Dictionary = compact.serialize()
		t.check(int(saved.world.size) == 52 and bool(saved.run.modifiers.get("compact_world_v1", false)) and compact.saves.check(saved) == "",
			"52x52 save serializes size 52 + compact_world_v1 and validates")
		t.check(compact.restore(saved) and compact.world_size == 52, "52x52 save restores cleanly at 52x52")
	t.finish()
