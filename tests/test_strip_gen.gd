extends RefCounted
## Run v3 strip map generator unit, contract, determinism, non-regression and world_builder tests.

const WorldGen := preload("res://scripts/world/world_gen.gd")
const StripGen := preload("res://scripts/world/strip_gen.gd")
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]


func run(_g, t) -> void:
	t.context = "strip_gen"
	var cfg := StripGen.config()
	t.check(not cfg.is_empty() and int(cfg.canvas_size) == 48, "data/map_v3.json loads with 48x48 canvas")

	# 1. Flagless / run_v3=false outputs remain byte-identical to before.
	for flags in [{}, {"layout_v2": true}, {"layout_v2": true, "layout_v4": true, "structure_spread_v1": true}]:
		var base := WorldGen.generate(3, 64, 64, 6, true, flags)
		var off := WorldGen.generate(3, 64, 64, 6, true, flags.merged({"run_v3": false}))
		t.check(not base.is_empty() and var_to_bytes(base) == var_to_bytes(off), "run_v3=false preserves legacy layout %s" % str(flags))

	# 2. Defaults when v3_map is omitted or partial.
	var def_map := WorldGen.generate(7, 64, 64, 6, true, {"run_v3": true}, 1)
	t.check(not def_map.is_empty() and def_map.has("v3"), "run_v3=true routes through StripGen")
	t.check(def_map.size == Vector2i(48, 48) and def_map.pois.is_empty(), "square 48x48 canvas and empty pois")
	t.check(str(def_map.v3.kind) == "normal" and (def_map.v3.camps as Array).size() == 2, "missing v3_map defaults to normal with 2 camps")
	# Claude (İP 3): the WorldGen branch adds the road_net adapter (scripts/world/strip_net.gd), which also takes the camp
	# dressing footprints out of `buildable`; everything else is the generator's output byte for byte.
	var direct := StripGen.generate(7, {"run_v3": true}, 1)
	var branch := def_map.duplicate(true)
	t.check(branch.has("road_net") and branch.road_net.get("strip_v3", false), "WorldGen branch adds the strip road_net adapter")
	branch.erase("road_net")
	branch.erase("buildable")
	direct.erase("buildable")
	t.check(var_to_bytes(branch) == var_to_bytes(direct), "WorldGen branch matches direct StripGen.generate byte-for-byte (minus adapter)")

	# 3. All 4 templates + alias work for both normal and boss; determinism holds.
	var templates := ["snake", "spiral", "straight_bend", "fork", "proc"]
	for tmpl: String in templates:
		for kind: String in ["normal", "boss"]:
			var mods := {"run_v3": true, "v3_map": {"kind": kind, "index": 1, "template": tmpl}}
			var m1 := StripGen.generate(42, mods, 1)
			var m2 := StripGen.generate(42, mods, 1)
			t.check(not m1.is_empty() and str(m1.v3.template) == tmpl and str(m1.v3.kind) == kind, "%s/%s generates requested template" % [kind, tmpl])
			t.check(var_to_bytes(m1) == var_to_bytes(m2), "%s/%s is deterministic" % [kind, tmpl])
			t.check(m1.buildable.size() >= 120, "%s/%s has >= 120 buildable cells (%d)" % [kind, tmpl, m1.buildable.size()])
			t.check(m1.bridges.size() == 1 and m1.bridge == m1.bridges[0], "%s/%s has single bridge crossing" % [kind, tmpl])
			t.check(not (m1.v3.terrain.water as Array).is_empty(), "%s/%s lists buildable water cells" % [kind, tmpl])
			t.check(not (m1.v3.terrain.forest_edge as Array).is_empty(), "%s/%s lists forest_edge cells" % [kind, tmpl])
			t.check(m1.plateaus.size() >= 2 and m1.plateaus.size() <= 4, "%s/%s has 2..4 plateaus (%d)" % [kind, tmpl, m1.plateaus.size()])

	var alias_map := StripGen.generate(11, {"run_v3": true, "v3_map": {"kind": "normal", "template": "long-straight-plus-sharp-bend"}}, 1)
	t.check(str(alias_map.v3.template) == "straight_bend", "long-straight-plus-sharp-bend alias maps to straight_bend")

	# 4. Consecutive map_index never repeats a template back-to-back (fixed seed and campaign.map_seed).
	var seq_ok := true
	for s in range(1, 25):
		var prev_a := ""
		var prev_b := ""
		for mi in range(1, 7):
			var ta := str(StripGen.generate(s, {"run_v3": true, "v3_map": {"kind": "normal", "index": mi}}, mi).v3.template)
			var cs := posmod(s + (mi - 1) * 104729, 2147483647)
			var tb := str(StripGen.generate(cs, {"run_v3": true, "v3_map": {"kind": "normal", "index": mi}}, mi).v3.template)
			if mi > 1 and (ta == prev_a or tb == prev_b):
				seq_ok = false
			prev_a = ta
			prev_b = tb
	t.check(seq_ok, "consecutive map_index 1..6 never repeats a template back-to-back")

	# 5. elements_open filtering and uniqueness.
	var empty_el := StripGen.generate(5, {"run_v3": true, "v3_map": {"kind": "normal", "elements_open": []}}, 1)
	t.check((empty_el.v3.elements as Array).is_empty(), "empty elements_open produces 0 elements")

	var gate_only := StripGen.generate(5, {"run_v3": true, "v3_map": {"kind": "normal", "elements_open": ["gate"]}}, 1)
	t.check((gate_only.v3.elements as Array).size() == 1 and str(gate_only.v3.elements[0].type) == "gate", "single elements_open=['gate'] places exactly 1 gate")

	var found_only := StripGen.generate(9, {"run_v3": true, "v3_map": {"kind": "normal", "elements_open": ["old_foundation"]}}, 1)
	if t.check((found_only.v3.elements as Array).size() == 1 and str(found_only.v3.elements[0].type) == "old_foundation", "old_foundation places 1 element"):
		var fcells: Array = found_only.v3.elements[0].cells
		var bset := {}
		for bc: Vector2i in found_only.buildable:
			bset[bc] = true
		t.check(fcells.size() == 3 and fcells.all(func(c: Vector2i) -> bool: return bset.has(c)), "old_foundation occupies 3 buildable cells")

	var subset_ok := true
	var allowed := ["rune_spring", "current_stone"]
	for s in range(1, 21):
		var sm := StripGen.generate(s, {"run_v3": true, "v3_map": {"kind": "normal", "elements_open": allowed}}, 1)
		var seen := {}
		for e: Dictionary in sm.v3.elements:
			if str(e.type) not in allowed or seen.has(e.type):
				subset_ok = false
			seen[e.type] = true
	t.check(subset_ok, "elements_open subset strictly respected with no duplicate types")

	# 5b. Generator 3 (user, 10 Dec evening): only strip + 2 cells is tiled, decor only in strip + 1, every U in a camp
	# route has a barrier (large decor) on its mouth line; gen 1/2 maps are untouched (they carry no `gen: 3`).
	var g3_tiles_ok := true
	var g3_props_ok := true
	var g3_barrier_ok := true
	var g3_build_ok := true
	var g3_bends := 0
	for seed in range(1, 25):
		for kind in ["normal", "boss"]:
			var mods := {"run_v3": true, "v3_map": {"kind": kind, "index": 2 if kind == "boss" else 1, "gen": 3,
				"camps": ["camp", "fortress"] if kind == "boss" else []}}
			var g3 := StripGen.generate(seed, mods, 1)
			var sr: Rect2i = g3.v3.strip_rect
			for tile: Dictionary in g3.tiles + g3.apron_tiles:
				if not sr.grow(2).has_point(tile.cell): g3_tiles_ok = false
			var big := {}
			for p: Dictionary in g3.props + g3.apron_props:
				if not sr.grow(1).has_point(p.cell): g3_props_ok = false
				if p.large: big[p.cell] = true
			if (g3.buildable as Array).size() < int(cfg.strips[kind].min_buildable): g3_build_ok = false
			for camp: Dictionary in g3.v3.camps:
				var pts := StripGen._corners(camp.route)
				for i in range(pts.size() - 3):
					var d1: Vector2i = (pts[i + 1] - pts[i]).sign()
					var d2: Vector2i = (pts[i + 2] - pts[i + 1]).sign()
					var d3: Vector2i = (pts[i + 3] - pts[i + 2]).sign()
					if d1 != -d3 or d1.x * d2.x + d1.y * d2.y != 0: continue
					var vertical := d1.x == 0
					var a: Vector2i = pts[i]
					var c: Vector2i = pts[i + 2]
					if absi((c - a).x if vertical else (c - a).y) < 4: continue
					g3_bends += 1
					# large decor within 2 cells of the shorter leg's open end line, between the legs
					var la := absi((pts[i + 1] - a).y if vertical else (pts[i + 1] - a).x)
					var ld := absi((pts[i + 3] - c).y if vertical else (pts[i + 3] - c).x)
					var mouth: int = (a.y if vertical else a.x) if la <= ld else (pts[i + 3].y if vertical else pts[i + 3].x)
					var lo := mini(a.x, c.x) if vertical else mini(a.y, c.y)
					var hi := maxi(a.x, c.x) if vertical else maxi(a.y, c.y)
					var n := 0
					for tt in range(lo + 1, hi):
						for dk in range(-2, 3):
							if big.has(Vector2i(tt, mouth + dk) if vertical else Vector2i(mouth + dk, tt)): n += 1
					if n < 3: g3_barrier_ok = false
	t.check(g3_tiles_ok, "gen 3: tiles only within strip + 2")
	t.check(g3_props_ok, "gen 3: decor only within strip + 1")
	t.check(g3_bends > 20 and g3_barrier_ok, "gen 3: every road U has a barrier across its mouth", str(g3_bends))
	t.check(g3_build_ok, "gen 3: buildable cells stay above the strip minimum")
	var g2m := StripGen.generate(5, {"run_v3": true, "v3_map": {"kind": "normal", "index": 1, "gen": 2}}, 1)
	t.check((g2m.tiles as Array).size() == 48 * 48, "gen 2 keeps the full canvas", str((g2m.tiles as Array).size()))

	# 6. Fresh game with modifiers.run_v3 = true builds cleanly through world_builder (normal + boss).
	var live = await t.fresh_game(true)
	if live == null:
		t.finish()
		return
	live.campaign.run.modifiers["run_v3"] = true
	live.campaign.run.modifiers.erase("roads_v1")
	live.campaign.run.modifiers.erase("layout_v5")
	live.campaign.run.modifiers["v3_map"] = {"kind": "normal", "index": 1}
	live.rebuild_map()
	live.paused = true
	await t.process_frame
	t.check(live.map.has("v3") and str(live.map.v3.kind) == "normal", "live game generates v3 normal strip map")
	t.check(live.wb != null and live.wb.root != null and live.wb.castle_node != null, "world_builder builds v3 normal map root and castle")
	t.check(live.wb.terrain != null and live.wb.terrain.ready_for_play, "terrain_view finishes setup on v3 normal map")
	t.check(live.wb.buildable_all.size() >= 120 and live.world_size == 48, "world_builder registers >= 120 buildable cells on 48x48 v3 normal map")
	# Check water cells are present in world_builder.buildable_all
	var water_in_wb := true
	for wc: Vector2i in live.map.v3.terrain.water:
		if not live.wb.buildable_all.has(wc):
			water_in_wb = false
			break
	t.check(water_in_wb and not (live.map.v3.terrain.water as Array).is_empty(), "world_builder accepts v3 river cells as buildable")

	# Rebuild with boss map too
	live.campaign.run.modifiers["v3_map"] = {"kind": "boss", "index": 2}
	live.rebuild_map()
	live.paused = true
	await t.process_frame
	t.check(live.map.has("v3") and str(live.map.v3.kind) == "boss", "live game rebuilds v3 boss strip map")
	t.check(live.wb != null and live.wb.castle_node != null and live.wb.terrain != null and live.wb.terrain.ready_for_play, "world_builder builds v3 boss map cleanly")

	t.finish()
