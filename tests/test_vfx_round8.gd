extends RefCounted
## R8: real-model status envelopes and simulation-driven native pack lifecycle.
const VFX := preload("res://scripts/vfx.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Probe := preload("res://tools/vfx_size_probe.gd")
const Monitor := preload("res://scripts/vfx/vfx_monitor.gd")

func run(g, t) -> void:
	t.context = "vfx_r8/status"
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	var rows := []
	for kind in ["normal", "fast", "brute", "shielded", "support", "boss"]:
		g._spawn(kind, g.camps.camps[0].s)
		var e = g.enemies.back()
		e.scale = Vector3.ONE
		e.visible = true
		var bounds := Monitor.status_model_bounds(e)
		var h: float = bounds.y - bounds.x
		t.check(h > .1 and e._batch_group != null, kind + ": real model height measured", str(h))
		for status in ["burn", "poison", "blind", "bleed", "charge", "cold", "slow", "wet", "lit", "shred", "mana_mark", "imprint", "prime", "trailing", "support_buff", "haste"]:
			e.st.clear()
			e.st[status + "|r8"] = {"left":1.4, "stacks":1, "op":{"params":{}}}
			v.monitor._statuses(e, g.now, .12)
			var key := "%d|%s" % [e.eid, status]
			var root = v.monitor._loops.get(key)
			t.check(root != null, kind + "/" + status + ": active status owns a body loop")
			if root == null: continue
			var height := Probe.status_height(root)
			var ratio: float = height / h
			t.check(ratio >= 1.5 and ratio <= 2.5, kind + "/" + status + ": actual loop height 1.5..2.5 model heights", str(ratio))
			rows.append({"enemy":kind, "status":status, "model_height":h, "loop_height":height, "ratio":ratio})
			var phases := {}
			for card in root.get_children():
				if not card is MeshInstance3D: continue
				phases[card.get_instance_shader_parameter("loop_phase")] = true
				t.check(float(card.get_instance_shader_parameter("loop_last")) >= float(card.get_instance_shader_parameter("loop_first")), "active atlas window: " + status)
			t.check(phases.size() > 1 or root.get_child_count() == 2, "body/crown phases present: " + status)
			for age in [.3, 1.2, 1.39]:
				e.st[status + "|r8"].left = 1.4 - age
				v.kit.step(.01)
				v.monitor._statuses(e, g.now, .12)
				t.check(v.monitor._loops.get(key) == root and root.get_parent() == e, "loop persists at %.2fs: %s/%s" % [age, kind, status])
			e.st.clear()
			v.monitor._statuses(e, g.now, .12)
			t.check(not v.monitor._loops.has(key) and v.kit.packfx.loops_live == 0, "expiry releases body cards and native loop: " + status)
		g.enemies.erase(e); g.remove_child(e); e.free()
	var receipt := FileAccess.open("res://tests/artifacts/vfx-status-sizes.json", FileAccess.WRITE)
	receipt.store_string(JSON.stringify(rows, "  ")); receipt.close()
	t.context = "vfx_r8/stun"
	# Stun is driven by stun_until rather than e.st; its loop must obey the same
	# height contract on the whole active window and release on expiry.
	for kind in ["normal", "brute"]:
		g._spawn(kind, g.camps.camps[0].s)
		var es = g.enemies.back()
		es.scale = Vector3.ONE
		es.visible = true
		var hs: float = Monitor.status_model_bounds(es).y - Monitor.status_model_bounds(es).x
		es.stun_until = g.now + 1.4
		v.monitor._statuses(es, g.now, .12)
		var skey := "%d|stun" % es.eid
		var sroot = v.monitor._loops.get(skey)
		t.check(sroot != null, kind + ": active stun owns a body loop")
		if sroot != null:
			var sratio: float = Probe.status_height(sroot) / hs
			t.check(sratio >= 1.5 and sratio <= 2.5, kind + ": stun loop height 1.5..2.5 model heights", str(sratio))
			for age in [.3, 1.2]:
				es.stun_until = g.now + 1.4 - age
				v.kit.step(.01)
				v.monitor._statuses(es, g.now, .12)
				t.check(v.monitor._loops.get(skey) == sroot and sroot.get_parent() == es, "stun loop persists at %.2fs: %s" % [age, kind])
			es.stun_until = -1.0
			v.monitor._statuses(es, g.now, .12)
			t.check(not v.monitor._loops.has(skey), "stun expiry releases its body loop: " + kind)
		g.enemies.erase(es); g.remove_child(es); es.free()
	t.context = "vfx_r8/reward_ladder"
	# The camp reward is a staged ceremony on the simulation clock, not one blob.
	v.kit.clear_all()
	v.kit.play(Styles.event("camp_cleared"), Vector3.ZERO, "poison", {"mode": "world"})
	t.check(v.kit._pending_packs.size() == 12, "camp reward stages its twelve loot pops", str(v.kit._pending_packs.size()))
	var ladder_live := []
	for step_i in 12:
		v.kit.step(.12)
		ladder_live.append(v.kit.packfx._live.size())
	t.check(ladder_live[0] >= 2, "first staged loot pop actually spawns", str(ladder_live[0]))
	t.check(ladder_live[2] > ladder_live[0], "mid ladder adds further staged pops", str(ladder_live))
	v.kit.step(2.6)
	t.check(v.kit.packfx._live.is_empty() and v.kit._pending_packs.is_empty(), "reward ceremony returns every staged pack to the pool")
	t.context = "vfx_r8/clock"
	var speed: float = g.speed
	var paused: bool = g.paused
	var state: String = g.wave_state
	g.paused = false; g.wave_state = "combat"; g.speed = 1.
	var p = v.kit.packfx
	for fx in ["bb_basic_fire_01", "bb_big_impact_02", "bb_zap_lightning_01"]:
		var node: Node3D = p.spawn(fx, Vector3.ZERO, "fire", 1., {"life":.8})
		t.check(node != null, "native scene starts: " + fx)
		if node == null: continue
		var clock: Dictionary = p._clocks[node.get_instance_id()]
		v.kit.step(.1)
		t.check(is_equal_approx(clock.time, .1), "1x native shader clock: " + fx)
		var positions := []
		for player in clock.players:
			t.check(player.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL, "native animation has no automatic wall clock")
			positions.append(player.current_animation_position)
		g.paused = true
		v.kit.step(0.)
		t.check(is_equal_approx(clock.time, .1) and node.visible, "pause keeps native lifetime and shader phase")
		for i in clock.players.size(): t.check(is_equal_approx(clock.players[i].current_animation_position, positions[i]), "pause keeps animation position")
		for particle in clock.particles: t.check(is_zero_approx(particle.speed_scale), "pause freezes native particles exactly")
		for material in clock.materials:
			t.check(not RegEx.create_from_string("\\bTIME\\b").search(material.shader.code), "native shader uses simulation time")
			t.check(is_equal_approx(float(material.get_shader_parameter("pack_time")), .1), "pause keeps actual shader uniform")
		g.paused = false; g.speed = 3.
		v.kit.step(.3)
		t.check(is_equal_approx(clock.time, .4), "3x resumes from saved native phase")
		for particle in clock.particles: t.check(is_equal_approx(particle.speed_scale, 3. * float(particle.get_meta("pack_base_speed"))), "3x native particle speed")
		v.kit.step(.41)
		t.check(not node.visible and not clock.active, "kit and native instance return to pool together")
		g.speed = 1.
		var reused: Node3D = p.spawn(fx, Vector3.ZERO, "fire", 1., {"life":.8})
		t.check(reused == node and is_zero_approx(clock.time), "pooled reuse resets native phase: " + fx)
		v.kit.clear_all()
	g.speed = speed; g.paused = paused; g.wave_state = state
	g.remove_child(v); v.free()
	t.finish()
