extends SceneTree
## Controlled input fixtures, production tower/combat/VFX methods and unchanged spec.
var g: Variant
var base_dir: String
var rows: Array = []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	base_dir = get_script().resource_path.get_base_dir()
	g = load(base_dir.path_join("observed_game.gd")).new()
	root.add_child(g)
	current_scene = g
	g.set_speed(3.0)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	var candidates: Array = []
	for c: Vector2i in g.map.buildable:
		var idx: int = 0
		var d: float = 1e9
		for i: int in g.map.path.size():
			var next_d: float = Vector2(c - g.map.path[i]).length()
			if next_d < d:
				d = next_d
				idx = i
		if d <= 1.01 and idx > 3 and idx < g.map.path.size() - 8:
			candidates.append({"cell": c, "idx": idx})
	var anchor: Dictionary = candidates[candidates.size() / 2]
	var available: Array = g.wb.buildable.keys()
	available.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = Vector2(a - anchor.cell).length_squared()
		var db: float = Vector2(b - anchor.cell).length_squared()
		return da < db if da != db else (a.x < b.x if a.x != b.x else a.y < b.y))
	# Samples travel slowly through the real curve close to all six towers.
	var path_cell: Vector2i = g.map.path[anchor.idx]
	var nearest_s: float = 0.0
	var dist: float = 1e9
	for i: int in int(g.wb.curve.get_baked_length() * 10):
		var s: float = i * 0.05
		var p: Vector3 = g.path_point(s)
		var d: float = Vector2(p.x / 2.0 - path_cell.x, -p.z / 2.0 - path_cell.y).length()
		if d < dist:
			dist = d
			nearest_s = s
	var recipes: Dictionary = {"mana3": "mana3", "two_donors": "fire3{fire_hit:[mana3,mana3]}",
		"nested_chain": "fire3{fire_hit:[electric3{chain:[mana3]}]}",
		"fire_trail": "fire4{fire_trail:[mana3]}", "volcano": "volcano3{lava_blob:[mana3]}", "hive": "hive3{beetle_bite:[mana3]}"}
	for label: String in recipes:
		for count: int in [1, 2, 4, 6]:
			for enemy_count: int in [1, 4, 16, 64]:
				for t: Variant in g.towers:
					t.cleanup()
					t.queue_free()
				g.towers.clear()
				for e: Variant in g.enemies:
					e.queue_free()
				g.enemies.clear()
				# Projectiles from the preceding fixture are gone before the new fixture starts.
				for mover: Dictionary in g.vfx.movers:
					if is_instance_valid(mover.node):
						mover.node.queue_free()
				g.vfx.movers.clear()
				await process_frame
				g.now = 0.0
				g.wave = 1
				g.wave_state = "fighting"
				g.combat = load("res://scripts/combat.gd").new(g, g.spec)
				g.economy = load(base_dir.path_join("observed_economy.gd")).new(g)
				g.observed_damage = {}
				g.dmg_log = {}
				for i: int in count:
					var t: Variant = g.place_tower(available[i], 0)
					t.set_rune(g.rl.parse(recipes[label]))
				for i: int in enemy_count:
					g._spawn("normal")
					var e: Variant = g.enemies[-1]
					e.hp = 1000000.0
					e.max_hp = e.hp
					e.base_speed = 0.06
					e.s = nearest_s + float(i % 4) * 0.15
					e.sync_position()
				var windows: Array = []
				var last: float = 0.0
				for frame: int in 400:
					g._process(1.0 / 60.0)
					g.vfx._process(1.0 / 60.0)
					if (frame + 1) % 100 == 0:
						windows.append({"t": g.now, "rune_mana": g.economy.total_rune_income - last})
						last = g.economy.total_rune_income
						await process_frame
				var placements: Array = []
				for t: Variant in g.towers:
					placements.append({"tid": t.tid, "cell": [t.cell.x, t.cell.y], "range": t.range_tiles()})
				rows.append({"label": label, "recipe": recipes[label], "count": count, "enemy_count": enemy_count,
					"rune_mana": g.economy.total_rune_income, "damage_real": g.combat.damage_real,
					"income_by_tower": g.economy.observed_by_tower.duplicate(), "income_by_source": g.economy.observed_by_source.duplicate(),
					"placements": placements, "windows": windows})
				print("DENSITY ", label, " N=", count, " E=", enemy_count, " mana=", g.economy.total_rune_income)
	var f: FileAccess = FileAccess.open(base_dir.path_join("../results/density.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"seed": g.seed_value, "rows": rows, "seconds": 20,
		"dt": 0.05, "enemy_hp": 1000000, "enemy_base_speed": 0.06, "enemy_start_s": nearest_s,
		"description": "Controlled density fixtures; real game/tower/combat/VFX manually stepped in production order at 3x and 60 fps; no shop spending or support towers.",
		"engine": Engine.get_version_info().string}, "\t"))
	print("DENSITY_DONE rows=", rows.size())
	g.queue_free()
	await process_frame
	quit()
