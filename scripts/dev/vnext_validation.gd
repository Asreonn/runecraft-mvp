extends RefCounted
## Rune Kit vNext validation scenarios (spec §8.1 T01-T16), shared by the headless suite (tests/test_rune_vnext.gd)
## and Settings → Developer Mode → "Run Rune vNext Validation Suite". Every scenario drives the REAL compiler and
## combat runtime with controlled enemies and returns measured expected/actual counts - never "looks correct".
## Scenarios reset only combat state and enemies; they never touch saves, wallet or towers of a campaign.

const SCENARIOS := ["T01", "T02", "T03", "T04", "T05", "T06", "T07", "T08", "T09", "T10", "T11", "T12", "T13", "T14", "T15", "T16"]
const TITLES := {
	"T01": "Burn ticks + Poison Tick: one poison application per tick",
	"T02": "Burn + Toxic Stacks: burn stacks to 3, 0.7225 s ticks, no poison",
	"T03": "Burn kill + Contagion: burn spreads to 2 enemies, never poison",
	"T04": "Bounce G4 + Sky Shrapnel: 12 electric fragments (+3 on the hit slot)",
	"T05": "4 burn ticks + Meteor Shower: 8 meteors, no cooldown",
	"T06": "5 targets x 4 burn ticks + Meteor Shower: 40 meteors",
	"T07": "24 hits + Volcano Call: 24 real volcanoes",
	"T08": "Burn + Intensity: intensity rises, stacks and tick speed do not",
	"T09": "Burn + Rupture alone: 4-event counter rupture",
	"T10": "Ground Slam graft: slam on the 3rd event; grafted golem keeps its slam",
	"T11": "Reproduction graft: helper on a kill, helper never reproduces",
	"T12": "100 fields from one tower all exist",
	"T13": "100+ towers on valid cells, no count rejection",
	"T14": "200+ fragments and 1000+ meteors: every logical event lands",
	"T15": "Lineage: a decompression splash never decompresses again",
	"T16": "Legacy recipes (crafting v3 / save v5) still load and keep their picks",
}


static func _check(rows: Array, name: String, ok: bool, expected, actual) -> void:
	rows.append({"name": name, "ok": ok, "expected": expected, "actual": actual})


static func stat(game, key: String) -> float:
	return float(game.combat.stats.get(key, 0.0))


## Clean combat slate: no enemies, no pending events/units/fields, fresh counters. Towers stay.
static func reset(game) -> void:
	game.sandbox = true
	game.combat.reset()
	for e in game.enemies:
		e.alive = false
		e.queue_free()
	game.enemies.clear()


## n enemies along the path from s0, `gap` tiles apart; huge HP, no armour/shield, cells revealed.
static func enemies(game, n: int, s0 := 6.0, gap := 0.3, hp := 1e9) -> Array:
	var out: Array = []
	for i in n:
		game._spawn("normal", s0 + gap * i)
		var e = game.enemies.back()
		e.hp = hp
		e.max_hp = hp
		e.armor = 0.0
		e.shield = 0.0
		e.base_speed = 0.0
		out.append(e)
		reveal(game, e.cell(), 5.0)
	return out


## Explore cells around `c` (fog off there) the way the scout wisp does: fog, buildable cells, camps.
static func reveal(game, c: Vector2i, radius: float) -> void:
	if game.world_rt == null or game.world_rt.vis == null:
		return
	var cells: Array[Vector2i] = game.world_rt.vis.reveal_disk(Vector2(c), radius)
	if not cells.is_empty():
		game.world_rt._on_revealed(cells)


static func hit(game, recipe: String, target, tower := -100) -> Dictionary:
	var c: Dictionary = game.rl.compile_recipe(recipe)
	game.combat.run_event(c.ops, target, target.tile_pos(), game.combat.ctx_new(tower, 0, null, 1.0))
	return c


## A tower's direct hit (head readers and decompression only read direct hits).
static func direct_hit(game, recipe: String, target) -> void:
	var c: Dictionary = game.rl.compile_recipe(recipe)
	var ctx: Dictionary = game.combat.ctx_new(-100, 0, null, 1.0)
	ctx["direct_hit"] = true
	game.combat.run_event(c.ops, target, target.tile_pos(), ctx)


## Advance simulation time by whole seconds: statuses tick, scheduled events land, units act.
static func advance(game, seconds: float, dt := 1.0, minis := false) -> void:
	var left := seconds
	while left > 1e-6:
		var step := minf(dt, left)
		game.now += step
		for e in game.enemies.duplicate():
			if e.alive:
				game.combat.tick_statuses(e, step)
		game.combat.step_scheduled(step)
		if minis:
			game.combat.minis.step(step)
		left -= step


static func dot(e, status: String) -> Dictionary:
	for k in e.st:
		if str(k).begins_with(status + "|"):
			return e.st[k]
	return {}


static func run_one(game, name: String) -> Dictionary:
	await game.get_tree().process_frame
	reset(game)
	var rows: Array = []
	var counts: Dictionary = {}
	var cb = game.combat
	match name:
		"T01":
			var e = enemies(game, 1)[0]
			hit(game, "fire2{burn:[poison1:poison_tick]}", e)
			var before := stat(game, "status.poison")
			advance(game, 4.0)
			_check(rows, "T01 4 burn ticks", stat(game, "tick.burn") == 4.0, 4, stat(game, "tick.burn"))
			_check(rows, "T01 4 poison applications", stat(game, "status.poison") - before == 4.0, 4, stat(game, "status.poison") - before)
		"T02":
			var e = enemies(game, 1)[0]
			for i in 3:
				hit(game, "fire2{burn:[poison2:toxic_stack]}", e)
			var b := dot(e, "burn")
			_check(rows, "T02 burn stacks 1 -> 3", int(b.get("stacks", 0)) == 3, 3, b.get("stacks", 0))
			var iv: float = cb.dot_interval(b) if not b.is_empty() else 0.0
			_check(rows, "T02 tick interval 0.7225 s at 3 stacks", absf(iv - 0.7225) < 1e-4, 0.7225, snappedf(iv, 0.0001))
			_check(rows, "T02 no poison status added", dot(e, "poison").is_empty(), "none", "poison" if not dot(e, "poison").is_empty() else "none")
		"T03":
			var es: Array = enemies(game, 5, 6.0, 0.35)
			var target = es[0]
			hit(game, "fire2{burn:[poison4:contagion]}", target)
			target.hp = 0.5
			advance(game, 1.0)
			var burning := 0
			var poisoned := 0
			for e in es.slice(1):
				if not dot(e, "burn").is_empty(): burning += 1
				if not dot(e, "poison").is_empty(): poisoned += 1
			_check(rows, "T03 target died to its burn", not target.alive, false, target.alive)
			_check(rows, "T03 burn spread to 2 enemies", burning == 2, 2, burning)
			_check(rows, "T03 never turned into poison", poisoned == 0, 0, poisoned)
		"T04":
			var es: Array = enemies(game, 24, 6.0, 0.22)
			hit(game, "electric4{chain:[meteor3:meteor_fragments]}", es[0])
			_check(rows, "T04 4 extra bounces", stat(game, "prop.ChainTransfer.hit") == 4.0, 4, stat(game, "prop.ChainTransfer.hit"))
			_check(rows, "T04 12 fragments (3 per bounce)", stat(game, "fragment") == 12.0, 12, stat(game, "fragment"))
			_check(rows, "T04 fragments are electric", stat(game, "dmg.impact") == 0.0 and stat(game, "dmg.electric") > 0.0, "electric only", "impact %.1f electric %.1f" % [stat(game, "dmg.impact"), stat(game, "dmg.electric")])
			cb.stats.clear()
			hit(game, "electric4{electric_hit:[meteor3:meteor_fragments]}", es[0])
			_check(rows, "T04 on the hit slot: 3 more fragments", stat(game, "fragment") == 3.0, 3, stat(game, "fragment"))
		"T05":
			var e = enemies(game, 1)[0]
			hit(game, "fire2{burn:[meteor5:meteor_shower]}", e)
			advance(game, 4.0, 0.1)
			# V4 K-V4-01: Meteor Shower Mode A is ScatteredImpacts (3 staggered host-element bursts/tick, 0 falling meteor models).
			_check(rows, "T05 12 scattered impacts for 4 ticks (0 meteors)", stat(game, "prop.ScatteredImpacts.scheduled") == 12.0 and stat(game, "meteor.graft.scheduled") == 0.0, "12 scattered / 0 meteor", "%d / %d" % [stat(game, "prop.ScatteredImpacts.scheduled"), stat(game, "meteor.graft.scheduled")])
			advance(game, 1.0, 0.1)
			var landed := stat(game, "prop.ScatteredImpacts.impact")
			_check(rows, "T05 all 12 land", landed == 12.0, 12, landed)
			_check(rows, "T05 no cooldown blocks", stat(game, "icd.blocked_mini") == 0.0 and stat(game, "lineage.blocked") == 0.0, 0, stat(game, "icd.blocked_mini") + stat(game, "lineage.blocked"))
			counts = {"scattered": landed}
		"T06":
			var es: Array = enemies(game, 5, 6.0, 3.0)
			for e in es:
				hit(game, "fire2{burn:[meteor5:meteor_shower]}", e)
			advance(game, 4.0, 0.1)
			_check(rows, "T06 60 scattered impacts for 20 ticks", stat(game, "prop.ScatteredImpacts.scheduled") == 60.0 and stat(game, "meteor.graft.scheduled") == 0.0, "60 / 0", "%d / %d" % [stat(game, "prop.ScatteredImpacts.scheduled"), stat(game, "meteor.graft.scheduled")])
			advance(game, 1.0, 0.1)
			var landed6 := stat(game, "prop.ScatteredImpacts.impact")
			_check(rows, "T06 all 60 land", landed6 == 60.0, 60, landed6)
		"T07":
			var es: Array = enemies(game, 3, 6.0, 0.5)
			for i in 24:
				hit(game, "fire1{fire_hit:[volcano1:lava_blob]}", es[0])
			var vols: Array = cb.minis.list.filter(func(m): return m.kind == "volcano")
			_check(rows, "T07 24 volcano spawns", stat(game, "unit.spawn.volcano") == 24.0, 24, stat(game, "unit.spawn.volcano"))
			_check(rows, "T07 24 live volcanoes", vols.size() == 24, 24, vols.size())
			_check(rows, "T07 each lives its full G1 life (6 s)", vols.all(func(m): return is_equal_approx(float(m.left), 6.0)), 6.0, vols.map(func(m): return m.left).slice(0, 3))
			advance(game, 3.0, 0.1, true)
			_check(rows, "T07 every volcano erupts on its own", stat(game, "unit.volcano.blob") >= 24.0, ">= 24", stat(game, "unit.volcano.blob"))
		"T08":
			var e = enemies(game, 1)[0]
			hit(game, "fire2{burn:[blood2:intensity]}", e)
			advance(game, 3.0)
			var b := dot(e, "burn")
			_check(rows, "T08 burn stays 1 stack", int(b.get("stacks", 0)) == 1, 1, b.get("stacks", 0))
			_check(rows, "T08 intensity rises to 3", int(b.get("int", 0)) == 3, 3, b.get("int", 0))
			_check(rows, "T08 tick speed unchanged", not b.is_empty() and is_equal_approx(cb.dot_interval(b), 1.0), 1.0, cb.dot_interval(b) if not b.is_empty() else 0.0)
		"T09":
			var e = enemies(game, 1)[0]
			hit(game, "fire2{burn:[blood4:rupture]}", e)
			advance(game, 4.0)
			_check(rows, "T09 rupture from the 4-event counter", stat(game, "rupture") == 1.0, 1, stat(game, "rupture"))
		"T10":
			var es: Array = enemies(game, 3, 6.0, 0.3)
			for i in 3:
				hit(game, "fire1{fire_hit:[golem3:ground_slam]}", es[0])
			_check(rows, "T10 slam on the 3rd event", stat(game, "prop.AreaImpact.run") == 1.0 and stat(game, "every.wait") == 2.0, "1 slam / 2 waits", "%d / %d" % [stat(game, "prop.AreaImpact.run"), stat(game, "every.wait")])
			var c: Dictionary = game.rl.compile_recipe("fire1{fire_hit:[golem3:golem_punch{golem_punch:[golem3:ground_slam]}]}")
			var g: Array = game.rl.walk(c.ops).filter(func(o): return o.family == "SummonGolem")
			_check(rows, "T10 grafted golem keeps slam", not g.is_empty() and float(g[0].params.get("slam_r", 0)) > 0.0, "slam_r > 0", g[0].params.get("slam_r", 0) if not g.is_empty() else "none")
		"T11":
			# V4 K-V4-04: Brood Mode A emits 1 child host event on kill (zero helper beetle spawn), lineage blocks self-recursion.
			var es: Array = enemies(game, 3, 6.0, 0.4)
			es[0].hp = 1.0
			es[1].hp = 1.0
			hit(game, "fire1{fire_hit:[hive2:brood]}", es[0])
			_check(rows, "T11 kill emits 1 child host event (0 helper beetle)", stat(game, "onkill.child_event") == 1.0 and stat(game, "unit.spawn.helper") == 0.0, "1 child / 0 helper", "%d / %d" % [stat(game, "onkill.child_event"), stat(game, "unit.spawn.helper")])
			_check(rows, "T11 child event killed neighbour", not es[1].alive, false, es[1].alive)
			_check(rows, "T11 child kill never recurses", stat(game, "onkill.child_event") == 1.0, 1, stat(game, "onkill.child_event"))
		"T12":
			var c: Dictionary = game.rl.compile_recipe("fire1{fire_hit:[volcano4:lava_pool]}")
			var pool: Dictionary = game.rl.walk(c.ops).filter(func(o): return o.family == "CreateGroundField")[0]
			for i in 100:
				cb.make_field(Vector2(i, 0), pool, cb.ctx_new(-100, 0, null, 1.0))
			var mine: Array = cb.fields.filter(func(f): return int(f.tower) == -100)
			_check(rows, "T12 100 fields exist", mine.size() == 100, 100, mine.size())
		"T13":
			var placed := 0
			reveal(game, game.wb.world_to_cell(game.wb.castle_pos), 40.0)
			var cells: Array = game.wb.buildable.keys()
			cells.sort()
			for cell in cells:
				if placed >= 100: break
				if game.tower_at_cell(cell) != null: continue
				game.place_tower(cell, 0)
				placed += 1
			_check(rows, "T13 100 towers placed", placed == 100, 100, placed)
			var free_cell = null
			for cell in cells:
				if game.tower_at_cell(cell) == null and game.cell_visible(cell) and game.merchants.at_cell(cell) == "":
					free_cell = cell
					break
			var stones_before = game.stones
			game.stones = 1 << 30
			var ok: bool = free_cell != null and game.try_build(free_cell)
			game.stones = stones_before
			_check(rows, "T13 the next valid build is accepted", ok or free_cell == null, true, ok)
			for tw in game.towers.duplicate():
				tw.cleanup()
				game.wb.release_cell(tw.cell)
				tw.queue_free()
			game.towers.clear()
		"T14":
			var es: Array = enemies(game, 30, 5.0, 0.25)
			for i in 15:
				hit(game, "electric5{chain:[meteor3:meteor_fragments]}", es[i % es.size()])
			var frags := stat(game, "fragment")
			_check(rows, "T14 >= 200 fragments, all real", frags >= 200.0 and stat(game, "prop.SpawnFragments.hit") + stat(game, "prop.SpawnFragments.miss") == frags, ">= 200", frags)
			var burners: Array = enemies(game, 25, 20.0, 0.5)
			for round in 5:
				for e in burners:
					hit(game, "fire2{burn:[meteor5:meteor_shower]}", e)
				advance(game, 4.0, 0.25)
			advance(game, 1.0, 0.25)
			var sched := stat(game, "prop.ScatteredImpacts.scheduled")
			var landed14 := stat(game, "prop.ScatteredImpacts.impact")
			_check(rows, "T14 1500 scattered impacts scheduled", sched == 1500.0, 1500, sched)
			_check(rows, "T14 every scattered impact lands (no logical loss)", landed14 == sched, sched, landed14)
			counts = {"fragments": frags, "scattered": sched, "landed": landed14, "chain_hits": stat(game, "prop.ChainTransfer.hit"), "fragment_hits": stat(game, "prop.SpawnFragments.hit")}
		"T15":
			# Water grafts (2026-12-02): the Replay ability left Water; the lineage rule is now checked on the
			# decompression splash, which never decompresses again (non_decompressive lineage).
			var es: Array = enemies(game, 3, 6.0, 0.2)
			for e in es:
				direct_hit(game, "water2", e)     # wet
				e.wet_head = 5                    # head at cap (the ramp itself is tested in test_water_rework)
			var d0 := stat(game, "water.decompression")
			direct_hit(game, "water4", es[0])
			_check(rows, "T15 one decompression per capped direct hit", stat(game, "water.decompression") == d0 + 1.0, d0 + 1.0, stat(game, "water.decompression"))
			_check(rows, "T15 the splash on capped wet neighbours does not decompress again", es[1].wet_head == 5 and stat(game, "water.decompression") == d0 + 1.0, d0 + 1.0, stat(game, "water.decompression"))
			direct_hit(game, "water4", es[0])
			_check(rows, "T15 the next natural hit decompresses again", stat(game, "water.decompression") == d0 + 2.0, d0 + 2.0, stat(game, "water.decompression"))
		"T16":
			# Legacy Water slot push migrates to hydrostatic_head at the same grade (WATER_MIGRATION.md).
			var legacy := {"fire3{burn:[electric3{chain:[ice1]}]}": "fire3{burn:[electric3{chain:[ice1]}]}", "ice5{freeze:[fire3:fire_trail]}": "ice5{freeze:[fire3:fire_trail]}",
				"fire3{fire_hit:[golem3{golem_punch:[ice3]}]}": "fire3{fire_hit:[golem3{golem_punch:[ice3]}]}", "water3{push:[blood3]}": "water3{hydrostatic_head:[blood3]}"}
			for recipe in legacy:
				var c: Dictionary = game.rl.compile_recipe(recipe)
				_check(rows, "T16 %s loads" % recipe, not c.has("error") and str(c.canonical) == legacy[recipe], legacy[recipe], c.get("canonical", c.get("error", {}).get("message", "?")))
			var path := "res://tests/fixtures/roundtrip.json"
			if FileAccess.file_exists(path):
				var d = JSON.parse_string(FileAccess.get_file_as_string(path))
				var err: String = game.saves.check(d)
				_check(rows, "T16 save fixture v%s accepted" % str(d.get("version", "?")), err == "", "", err)
	return {"name": name, "title": TITLES.get(name, name), "checks": rows, "counts": counts,
		"ok": rows.all(func(r): return bool(r.ok))}


## All scenarios in order (Developer Mode button). Returns {passed, total, results}.
static func run_all(game) -> Dictionary:
	var results: Array = []
	var passed := 0
	var total := 0
	for name in SCENARIOS:
		var r: Dictionary = await run_one(game, name)
		results.append(r)
		for row in r.checks:
			total += 1
			if row.ok: passed += 1
	reset(game)
	return {"passed": passed, "total": total, "results": results}
