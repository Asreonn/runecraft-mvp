extends RefCounted
## VFX overhaul system checks (headless, real Godot runtime): assets and recipes load, every shipped mechanic has a
## VFX route, emission happens on the right events, statuses attach and clean up, pooling and node counts stay
## bounded, quality presets / cosmetics-off never change combat, and a save/load leaves no stale visual state.
const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Monitor := preload("res://scripts/vfx/vfx_monitor.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Towers := preload("res://scripts/towers.gd")
const RECIPES := ["fire5{fire_hit:[electric3, ice3], burn:[poison3]}", "electric5{electric_hit:[water2], chain:[ice3, fire3]}",
	"ice5{freeze:[mana3], ice_shards:[electric3{chain:[ice3]}]}", "poison5{poison_tick:[fire2]}", "stone5{stone_hit:[blood2]}",
	"meteor5{meteor_strike:[fire3]}", "volcano5", "golem5", "hive5", "mana5{mana_siphon:[ice2]}", "light5", "water5{water_hit:[electric2]}"]


func run(g, t) -> void:
	t.context = "vfx_system/assets"
	var v: VFX = g.vfx
	t.check(v.kit != null and v.kit.missing.is_empty(), "noise texture and every Blender VFX mesh load", str(v.kit.missing if v.kit != null else "no kit"))
	for m in Kit.MESH_FILES:
		var mesh: Mesh = v.kit.meshes.get(m)
		t.check(mesh != null and not (mesh is BoxMesh) and mesh.get_surface_count() == 1, "mesh %s is the generated GLB" % m)
	for sh in [Kit.P_ADD, Kit.P_SOFT, Kit.G_ADD, Kit.G_SOFT, Kit.ENERGY, Kit.RIBBON, Kit.GLOW, Kit.AURA]:
		t.check(sh is Shader and sh.code.length() > 100, "shader loads: " + str(sh.resource_path))
	var data: Dictionary = Styles.data()
	t.check(data.get("schema") == "runecraft.vfx_styles" and data.elements.size() >= 12, "style table parses")
	# Every shape / layer / mesh name used by any recipe is known to the kit (no silent fallbacks).
	var bad: Array = []
	_scan_layers(data, bad)
	t.check(bad.is_empty(), "every recipe layer uses a known layer type, shape and mesh", str(bad))

	t.context = "vfx_system/coverage"
	var cov: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx_coverage_v1.json"))
	var missing := []
	for rid in g.spec.runes:
		var r: Dictionary = g.spec.runes[rid]
		if not Styles.has_element(str(r.element)): missing.append("element " + str(r.element))
		for a in r.abilities:
			if not cov.abilities.has(a.id): missing.append("ability " + str(a.id))
			elif str(cov.abilities[a.id].status) != "implemented": missing.append("not implemented " + str(a.id))
	for s in g.spec.statuses:
		if not cov.statuses.has(s): missing.append("status " + s)
	for k in preload("res://scripts/enemy.gd").get_types(g.spec):
		if not cov.enemies.has(k): missing.append("enemy " + k)
	for c in Towers.data().classes:
		if not cov.tower_classes.has(c): missing.append("tower class " + c)
	t.check(missing.is_empty(), "every rune ability, status, enemy kind and tower class has a VFX route", str(missing))
	var n_ab := 0
	for rid in g.spec.runes: n_ab += g.spec.runes[rid].abilities.size()
	t.check(n_ab >= 47 and cov.abilities.size() == n_ab, "coverage rows match the shipped ability count", "%d / %d" % [cov.abilities.size(), n_ab])
	for s in g.spec.statuses:
		if not str(cov.statuses.get(s, "")).begins_with("NOT ACTIVE"):
			t.check(not Styles.status(s).is_empty() or s in ["frozen"], "status %s has a monitor row" % s)

	t.context = "vfx_system/events"
	var x := VFX.new()
	g.add_child(x); x.setup(g, g.cam); x.set_process(false); x.set_cosmetics(true)
	g._spawn("normal", g.camps.camps[0].s)
	var e = g.enemies.back()
	e.visible = true
	var before: int = x.kit.total_emits()
	var calls := [0]
	x.projectile(e.global_position + Vector3(4, 1.5, 0), e, "fire", "fire", func(): calls[0] += 1)
	var head: Node3D = x.movers[0].node
	t.check(head.has_meta("kit_pool") and head.get_child_count() >= 2, "projectile head is a pooled element head (core + halo)")
	t.check(x.kit.total_emits() > before, "muzzle flash emits at launch")
	var dur: float = x.movers[0].dur
	var mid_emitted: int = x.kit.add.emitted
	x._update_movers(dur * 0.5)
	t.check(calls[0] == 0 and x.kit.add.emitted > mid_emitted, "wake particles follow the flight before the hit")
	var at_hit: int = x.kit.add.emitted
	x._update_movers(dur * 0.5 + 0.001)
	t.check(calls[0] == 1 and x.movers.is_empty(), "gameplay callback exactly once at the authored time")
	t.check(x.kit.add.emitted > at_hit, "impact layers play on arrival")
	t.check(not head.visible and head.get_parent() == x.kit, "head returned to the pool after arrival")
	var p0: int = int(x.kit.counts.get("pooled_take", 0))
	x.projectile(e.global_position + Vector3(4, 1.5, 0), e, "fire", "fire", Callable())
	t.check(x.movers[0].node == head, "next projectile reuses the pooled head", str(int(x.kit.counts.get("pooled_take", 0)) - p0))
	x._update_movers(10.0)
	# area: true radius, pooled mesh anims return to the pool
	x.area(e.global_position, 1.0, "ice")
	t.check(not x.kit.anims.is_empty(), "frost nova raises pooled crystal spikes")
	x.kit.step(2.0)
	t.check(x.kit.anims.is_empty(), "area mesh effects are removed after their life")
	# damage accents merge per enemy + element inside the window
	var acc0: int = x.kit.total_emits()
	for i in 30: x.damage_number(e, 3.0, "poison")
	var acc1: int = x.kit.total_emits()
	t.check(acc1 > acc0 and acc1 - acc0 <= 8, "30 simultaneous poison hits on one enemy merge into one accent", str(acc1 - acc0))
	x.kit.step(0.2)
	x.damage_number(e, 3.0, "poison")
	t.check(x.kit.total_emits() > acc1, "a later hit outside the merge window shows again")

	t.context = "vfx_system/status"
	var mon: Monitor = x.monitor
	g.cam_rig.focus(e.global_position, 16.0)
	g.cam_rig.snap_now()
	mon.step(0.01)                      # the spawn puff (a hit-sized event) plays on the first observation
	x.kit.reset_extent()
	e.st["burn|vfxtest"] = {"left": 5.0, "dps": 1.0}
	e.st["poison|vfxtest"] = {"left": 5.0, "stacks": 6}
	e.st["wet|vfxtest"] = {"left": 5.0, "pct": 0.1}
	g.now += 0.01
	var em0: int = mon.status_emits
	for i in 12: mon.step(0.13)
	var drawn: Array = mon.status_last.get(e.eid, [])
	t.check(mon.status_emits > em0 and drawn.size() == int(x.kit.q.status_kinds), "status motes emitted, capped by quality", str(drawn))
	t.check(drawn.size() >= 1 and drawn[0] == "burn", "highest-priority status drawn first", str(drawn))
	e.st.clear()
	for i in 3: mon.step(0.13)
	t.check(mon.status_last.get(e.eid, ["x"]).is_empty(), "status visuals stop the tick the statuses end")
	t.check(x.kit.extent <= Kit.aura_limit(e.kind) + 1e-4, "status motes stay inside the drawn body + margin", "%.3f > %.3f" % [x.kit.extent, Kit.aura_limit(e.kind)])
	# shield bubble
	g._spawn("shielded", g.camps.camps[0].s)
	var sh = g.enemies.back()
	sh.visible = true
	mon.step(0.01)
	t.check(mon._shields.has(sh.eid) and mon._shields[sh.eid].node.get_parent() == sh, "shield bubble attaches to the shielded enemy")
	sh.shield = 0.0
	mon.step(0.01)
	t.check(not mon._shields.has(sh.eid), "shield bubble removed the frame the shield is gone")
	g.settings["numbers"] = false
	var floaters0: int = g.vfx.floaters.size()
	g.vfx.shield_break(sh)
	t.check(g.vfx.floaters.size() == floaters0 + 1, "shield-break text shows even with damage numbers off")
	g.settings["numbers"] = true
	# mage aura
	g._spawn("mage", g.camps.camps[0].s)
	var mage = g.enemies.back()
	mage.aura = {"type": "haste", "radius": 3, "haste": 0.1}     # legacy haste aura (old saves); live drummers use enemy_fx
	mage.visible = true
	mon.step(0.01)
	t.check(mon._auras.has(mage.eid), "mage haste aura drawn at its true radius")
	mage.alive = false
	mon.step(0.01)
	t.check(not mon._auras.has(mage.eid), "aura released with its mage")

	t.context = "vfx_system/bounded"
	var nodes0: int = x.get_child_count() + x.kit.get_child_count()
	for i in 400:
		var el: String = ["fire", "ice", "electric", "poison", "water", "physical", "blood", "arcane"][i % 8]
		x.projectile(e.global_position + Vector3(3, 1.2, i % 5), e, el, el, Callable())
		if i % 9 == 0: x.area(e.global_position, 0.8, el)
		if i % 7 == 0: x.link(e.global_position, e.global_position + Vector3(2, 0, 0), el, "seker")
		x._update_movers(0.05)
		x.kit.step(0.05)
		x._update_fx(0.05)
		x._draw_links(0.05)
	x._update_movers(10.0); x.kit.step(5.0); x._update_fx(5.0); x._draw_links(5.0)
	var nodes1: int = x.get_child_count() + x.kit.get_child_count()
	t.check(x.movers.is_empty() and x.links.is_empty() and x.kit.anims.is_empty(), "every transient record expires")
	t.check(nodes1 - nodes0 <= 260, "400 attacks leave a bounded node pool (no unbounded growth)", "%d -> %d" % [nodes0, nodes1])
	for name in ["low", "medium", "high", "ultra"]:
		x.set_quality(name)
		t.check(x.kit.quality == name and x.kit.add.capacity == int(Styles.quality(name).capacity), "quality %s sets its batch capacity" % name)
	g.remove_child(x); x.free()

	t.context = "vfx_system/mechanics"
	var traces := {}
	for mode in ["off", "low", "ultra"]:
		traces[mode] = await _fight(t, mode)
	t.check(traces.off != "" and traces.off == traces.low and traces.low == traces.ultra, "combat trace identical with cosmetics off / low / ultra", str(traces))

	t.context = "vfx_system/save_load"
	g = await t.fresh_game()
	g.vfx.set_cosmetics(true)
	var saved: Dictionary = g.serialize()
	g._spawn("shielded", g.camps.camps[0].s)
	g.enemies.back().visible = true
	g.vfx.monitor.step(0.01)
	t.check(g.vfx.monitor._shields.size() == 1, "fixture enemy carries a shield bubble")
	g._clear_run()                      # load_game's same-world path: clear the run, then restore
	t.check(g.restore(saved), "restore the between-waves save")
	g.vfx.monitor.step(0.01)
	t.check(g.vfx.monitor._shields.is_empty() and g.enemies.is_empty(), "no stale enemy visuals survive a load", "shields=%d enemies=%d" % [g.vfx.monitor._shields.size(), g.enemies.size()])
	t.finish()


static func _scan_layers(node, bad: Array) -> void:
	if node is Dictionary:
		if node.has("layer"):
			var L: Dictionary = node
			match str(L.layer):
				"flash", "burst":
					if not Kit.ADD_SHAPES.has(str(L.get("shape", "glow"))): bad.append("add shape " + str(L.get("shape")))
				"soft":
					if not Kit.SOFT_SHAPES.has(str(L.get("shape", "smoke"))): bad.append("soft shape " + str(L.get("shape")))
				"decal":
					if not Kit.GROUND_ADD.has(str(L.get("shape", "shock"))): bad.append("ground shape " + str(L.get("shape")))
				"soft_decal":
					if not Kit.GROUND_SOFT.has(str(L.get("shape", "scorch"))): bad.append("soft ground shape " + str(L.get("shape")))
				"mesh":
					if not str(L.get("mesh", "")) in ["dome", "band", "swirl", "spikes", "rocks", "slash", "impact", "crown", "funnel", "stones"]: bad.append("mesh " + str(L.get("mesh")))
				"arcs":
					pass
				"pack":
					# the user's BinbunVFX scenes (PackFX registry + scene file)
					var fx := str(L.get("fx", ""))
					var preg = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx_packfx_v1.json"))
					if not (preg is Dictionary and preg.get("fx", {}).has(fx) and ResourceLoader.exists(str(preg.fx[fx].scene))):
						bad.append("packfx " + fx)
				"flip", "area_surface", "flow":
					# toon flipbook cards: the book must exist in the registry and its sheet on disk
					var book := str(L.get("tex", ""))
					if preload("res://scripts/vfx/vfx_styles.gd").flipbook(book).is_empty() or not FileAccess.file_exists("res://assets/vfx/flipbooks/%s.png" % book):
						bad.append("flipbook " + book)
				"uber_mesh":
					var mk := str(L.get("mesh", "shock_ring_band"))
					var gk_ok := mk.begins_with("gk:") and mk.trim_prefix("gk:") in Kit.GATEKEEPER_MESHES
					if not (mk in Kit.MESH_KIT_FILES or mk in Kit.MESH_FILES or mk in ["quad", "plane", "sphere"] or gk_ok):
						bad.append("uber_mesh " + mk)
					var msk := str(L.get("mask", "mask_ring_soft"))
					var ns := str(L.get("noise", "noise_cellular"))
					if not ((msk in Kit.UBER_TEXTURES or msk.begins_with("gk:")) and FileAccess.file_exists(Styles.texture_path(msk))):
						bad.append("uber_mask " + msk)
					if not ((ns in Kit.UBER_TEXTURES or ns.begins_with("gk:")) and FileAccess.file_exists(Styles.texture_path(ns))):
						bad.append("uber_noise " + ns)
					for extra_tex in ["mv_vel", "secondary_mask", "offset_noise"]:
						if L.has(extra_tex):
							var et := str(L[extra_tex])
							if not FileAccess.file_exists(Styles.texture_path(et)):
								bad.append("uber_" + extra_tex + " " + et)
					if L.has("ramp"):
						var rname := str(L.ramp)
						var rpath := Styles.ramp_path(rname) if rname.begins_with("gk:") else ("res://assets/vfx/textures/ramps/ramp_%s.png" % rname)
						if not FileAccess.file_exists(rpath):
							bad.append("uber_ramp " + rname)
				"uber_embers", "distort_ring":
					pass
				_:
					bad.append("layer " + str(L.layer))
		for k in node:
			_scan_layers(node[k], bad)
	elif node is Array:
		for x in node:
			_scan_layers(x, bad)


## A deterministic 5 s sandbox fight (W25 army, twelve recipe towers) with fixed steps; returns its trace hash.
static func _fight(t, mode: String) -> String:
	seed(3)
	var g = await t.fresh_game(true)
	g.sandbox = true
	g.vfx.set_quality(mode)
	g.vfx.set_cosmetics(mode != "off")
	g.wave = 24
	g.start_wave()
	var center: Vector3 = g.path_point(maxf(0.0, float(g.camps.camps[g.camps.active].s) - 6.0))
	g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 18.0))
	var cells: Array = g.wb.buildable.keys()
	cells.sort_custom(func(a, b): return g.cell_world(a).distance_squared_to(center) < g.cell_world(b).distance_squared_to(center))
	var built := 0
	for c in cells:
		if built >= RECIPES.size(): break
		if not g.try_build(c): continue
		g.towers.back().set_rune(g.rl.parse(RECIPES[built]))
		built += 1
	g.paused = false
	g.vfx.set_process(false)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	for i in 300:
		g._process(1.0 / 60.0)
		g.vfx._process(1.0 / 60.0)
		var st := []
		for e in g.enemies: st.append([e.eid, snappedf(e.s, 0.0001), snappedf(e.hp, 0.0001), e.alive])
		h.update(JSON.stringify([st, snappedf(g.combat.damage_real, 0.001), g.combat.stats.get("kill", 0)]).to_utf8_buffer())
	t.check(built == RECIPES.size() and g.combat.damage_real > 0.0, "fight fixture (%s) builds every tower and deals damage" % mode, "%d towers, %.1f dmg" % [built, g.combat.damage_real])
	return h.finish().hex_encode()
