extends "res://tools/sandbox.gd"
## AP12: isolated real runtime waves. No balance overrides, GPU or automatic game processing.
## 50 ms simulation at both speeds; VFX callbacks and HUD are explicitly stepped.
const WAVES := [1, 5, 10, 15, 20, 25]
var rows := []
var sources := {}
func _initialize() -> void:
	_run.call_deferred()

func _disable(n: Node) -> void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children(): _disable(child)

func _stats(a: Array) -> Dictionary:
	var v := a.duplicate()
	v.sort()
	return {"p50": v[v.size()/2] / 1000.0, "p95": v[mini(v.size()-1, int(v.size()*0.95))] / 1000.0,
		"p99": v[mini(v.size()-1, int(v.size()*0.99))] / 1000.0, "max": v.back()/1000.0}

func _save() -> void:
	var f := FileAccess.open(OS.get_environment("RUNE_CROWD_OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"seed":3, "world":"large", "dt":0.05, "rows": rows,
		"sources":sources,"note":"headless inclusive process wall time, HUD and VFX included; no GPU; fresh map per row"}, "  "))

func _run() -> void:
	for path in ["scripts/game.gd","scripts/enemy_lanes.gd","scripts/combat.gd","scripts/tower.gd","data/rune_mechanics_v1.json"]:
		sources[path] = FileAccess.get_sha256("res://"+path)
	if OS.get_environment("RUNE_CROWD_RESUME") == "1" and FileAccess.file_exists(OS.get_environment("RUNE_CROWD_OUT")):
		rows = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("RUNE_CROWD_OUT"))).rows
	var builds: Array = [{"id":"single"}, {"id":"area"}, {"id":"field"}, {"id":"mixed"}]
	builds.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://docs/sandbox/intent_combos/intent_combos.json")).builds)
	for build in builds:
		if OS.get_environment("RUNE_CROWD_BUILD") != "" and build.id != OS.get_environment("RUNE_CROWD_BUILD"): continue
		for speed in [1.0, 3.0]:
			for wave in WAVES:
				if OS.get_environment("RUNE_CROWD_WAVE") != "" and wave != int(OS.get_environment("RUNE_CROWD_WAVE")): continue
				var done := false
				for existing in rows:
					if existing.build == build.id and existing.wave == wave and existing.speed == speed: done = true
				if done: continue
				seed(3)
				game = load("res://tools/crowd_cpu_game.gd").new()
				root.add_child(game)
				_disable(game)
				game.sandbox = true; game.paused = false; game.speed = speed
				game.mana = 1e9; game.stones = 1000000
				game.lanes = load("res://tools/crowd_cpu_scan.gd" if OS.get_environment("RUNE_CROWD_SCAN") == "1" else "res://tools/army_cpu_lanes.gd").new(game)
				game.combat.minis.combat = null
				game.combat = load("res://tools/crowd_cpu_combat.gd").new(game, game.spec)
				game.combat.membership = load("res://tools/crowd_cpu_membership.gd").new(game.combat)
				game.combat.field_event_counts = game.combat.membership.counts
				for y in range(game.world_rt.vis.rect.position.y, game.world_rt.vis.rect.end.y):
					for x in range(game.world_rt.vis.rect.position.x, game.world_rt.vis.rect.end.x): game.world_rt.vis.explore(Vector2i(x,y))
				var length: float = game.wb.curve.get_baked_length() * 0.5
				var specs := []
				var grade: int = mini(5, 1 + (wave - 1) / 5)
				var recipes: Array = build.get("towers", [])
				if recipes.is_empty():
					for i in 8:
						var rid: String = "light" if build.id == "single" else ("meteor" if build.id == "area" else "fire")
						if build.id == "mixed": rid = ["light", "meteor", "fire", "electric"][i%4]
						recipes.append(rid + str(grade))
				for i in recipes.size(): specs.append({"recipe":recipes[i], "class":"sharpshooter", "rarity":"common", "at":maxf(3.0,length-20.0)+i*2.0})
				var placed := _place_towers(specs)
				if placed.size() != recipes.size(): quit(2); return
				_disable(game)
				game.wave = wave-1; game.wave_state = "build"; game.countdown = 0.0
				game.start_wave()
				game.cpu.clear(); game.lanes.timings.clear()
				var total_us := []; var core_us := []; var vfx_us := []; var hud_us := []
				var field_kind_peak := {}; var fields_peak := 0; var alive_peak := 0; var statuses_peak := 0
				var field_steps := 0; var steps := 0; var spike := {}
				var trace := HashingContext.new(); trace.start(HashingContext.HASH_SHA256)
				while steps < 16000:
					var profile0: Dictionary = game.cpu.duplicate()
					var tick := Time.get_ticks_usec()
					game._process(0.05/speed)
					var core_end := Time.get_ticks_usec()
					game.vfx._process(0.05/speed)
					var vfx_end := Time.get_ticks_usec()
					game.hud._process(0.05/speed)
					var hud_end := Time.get_ticks_usec()
					core_us.append(core_end-tick); vfx_us.append(vfx_end-core_end); hud_us.append(hud_end-vfx_end)
					total_us.append(hud_end-tick)
					if spike.is_empty() or hud_end-tick > int(spike.us): spike = {"step":steps,"us":hud_end-tick,"core_us":core_end-tick,"vfx_us":vfx_end-core_end,"hud_us":hud_end-vfx_end,"alive":game.enemies.size(),"fields":game.combat.fields.size()}
					if spike.step == steps:
						spike["game_us"] = {}
						for key in game.cpu: spike.game_us[key] = int(game.cpu[key])-int(profile0.get(key,0))
					var kinds := {}
					for field in game.combat.fields: kinds[field.kind] = int(kinds.get(field.kind,0))+1
					for kind in kinds: field_kind_peak[kind] = maxi(int(field_kind_peak.get(kind,0)),int(kinds[kind]))
					fields_peak = maxi(fields_peak,game.combat.fields.size()); field_steps += game.combat.fields.size()
					alive_peak = maxi(alive_peak,game.enemies.size())
					var state := []; var statuses := 0
					for e in game.enemies:
						state.append([e.eid,e.s,e.hp,e.alive,e.leaked,e.frozen_until,e.st.keys()]); statuses += e.st.size()
					statuses_peak = maxi(statuses_peak,statuses)
					trace.update(JSON.stringify([state,game.combat.stats,game.combat.damage_real,game.combat.field_event_counts]).to_utf8_buffer())
					steps += 1
					if game.to_spawn.is_empty() and game.enemies.is_empty(): break
					# Drain queue_free each step; never let async game/HUD callbacks alter the replay.
					_disable(game)
					await process_frame
				var tower_cpu := {}
				for t in placed:
					for key in t.cpu: tower_cpu[key] = int(tower_cpu.get(key,0)) + int(t.cpu[key])
				var row := {"build":build.id,"wave":wave,"speed":speed,"steps":steps,"recipes":recipes,"total":game.wave_plan_count(wave),
					"complete":game.to_spawn.is_empty() and game.enemies.is_empty(), "stats":game.combat.stats.duplicate(),"damage":game.combat.damage_real,
					"membership":game.combat.field_event_counts.duplicate(),"trace_sha256":trace.finish().hex_encode(),
					"cpu_ms":_stats(total_us),"cpu_after_first_ms":_stats(total_us.slice(1)),"core_ms":_stats(core_us),"vfx_ms":_stats(vfx_us),"hud_ms":_stats(hud_us),
					"tower_us":tower_cpu,"lanes_us":game.lanes.timings.duplicate(),"combat_us":game.combat.cpu.duplicate(),"membership_us":game.combat.membership.cpu.duplicate(),"game_us":game.cpu.duplicate(),
					"field_counts":game.combat.field_counts.duplicate(),"field_kind_peak":field_kind_peak,"fields_peak":fields_peak,"fields_mean":float(field_steps)/steps,"alive_peak":alive_peak,"statuses_peak":statuses_peak,"spike":spike,"first_step_ms":total_us[0]/1000.0}
				rows.append(row); _save()
				print("CROWD_CPU ", build.id," W",wave," x",speed," ",row.cpu_ms," kills=",row.stats.get("kill",0)," leaks=",row.stats.get("leak",0))
				game.combat.minis.combat = null
				root.remove_child(game); game.free(); await process_frame
				if not row.complete: quit(3); return
	quit()
