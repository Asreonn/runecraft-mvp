extends RefCounted

const Enemy := preload("res://scripts/enemy.gd")
const Art := preload("res://scripts/enemy_art.gd")


func run(g, t) -> void:
	t.context = "duet_rigs"
	var assets := {}
	for id in Art.VARIANTS.keys() + Art.BOSSES.keys():
		var boss := Art.BOSSES.has(id)
		for i in 3:
			var e := Enemy.new()
			g.add_child(e)
			var src := "units/enemy_%s.glb" % id
			e.setup(100 + i, "boss" if boss else id, 100.0, g.wb.curve, g.spec, 1, 1,
				g.vfx.enemy_batch(), {"glb":src, "variant":i})
			e.refresh_visual(1.0, 0.85)
			if boss and i > 0:
				var hp: float = e.max_hp * [1.0, 0.66, 0.33][i]
				e.hp = hp
				var original := e._batch_group
				e.refresh_visual(1.1, 0.05)
				t.check(e.art_phase == i + 1 and e._clip == &"roar" and e.hp == hp and original.body.slots.is_empty(), id + " switches phase without a stale body")
				e.hp = e.max_hp
				e.refresh_visual(1.2, 0.05)
				t.check(e.art_phase == i + 1, id + " healing does not reverse phase")
			var rel := e._asset
			assets[rel] = true
			t.check(e.portrait_id() == id and preload("res://ui/f2d.gd").tex("render.enemy44", id) != null
				and preload("res://ui/f2d.gd").tex("render.enemy72", id) != null, rel + " correct HUD and intro identity")
			t.check(rel == Art.resolve(src, i, i + 1), rel + " roster mapping")
			var clips := ["idle", "walk", "hit", "spawn", "death"]
			if boss: clips.append("roar")
			if id in ["portal", "necromancer", "clockwright"]: clips.append("cast")
			if id == "armadillo": clips.append_array(["curl", "roll", "uncurl"])
			for clip in clips:
				t.check(e._rig.duration(clip) > 0.0, rel + " " + clip)
			t.check(e.model_bounds.y > 0.25 and e.model_bounds.y < 2.0 and absf(e.model_bounds.x) < 0.10, rel + " grounded and correctly scaled", str(e.model_bounds))
			t.check(e._limb_slots.size() > 1 and e._limb_slots.all(func(slot): return slot.index >= 0 and slot.pose.basis.x.length() > 0.1),
				rel + " all rigid parts visible after spawn")
			e.frozen_until = 3.0
			var before := e._clip_time
			e.refresh_visual(2.0, 0.2)
			t.check(e._clip_time == before, rel + " freezes on current pose")
			e.free()
	t.check(assets.size() == 63, "48 variant and 15 phase GLBs used")
	g._spawn("armadillo")
	var roll = g.enemies.back()
	roll.visible = true
	roll.st["haste|first_hit"] = {"left":3.0, "speed_up":0.8}
	roll.refresh_visual(1.0, 0.01)
	t.check(roll._clip == &"curl", "first hit starts curl")
	roll.refresh_visual(1.4, 0.4)
	t.check(roll._clip == &"roll", "haste loops roll")
	roll.st.clear()
	roll.refresh_visual(1.5, 0.01)
	t.check(roll._clip == &"uncurl", "haste ending plays uncurl")
	g._spawn("normal")
	var walker = g.enemies.back()
	walker.visible = true
	walker.flash = 0.12
	walker.refresh_visual(1.0, 0.1)
	t.check(walker._clip == &"spawn", "early damage does not interrupt spawn")
	walker.refresh_visual(2.0, 0.8)
	walker.flash = 0.12
	walker.refresh_visual(2.05, 0.05)
	t.check(walker._clip == &"hit", "hit clip interrupts a walk")
	var stride: float = walker._stride_phase
	walker.refresh_visual(2.45, 0.4)
	t.check(walker._clip == &"walk" and walker._stride_phase != stride, "stride continues through flinch")
	t.finish()
