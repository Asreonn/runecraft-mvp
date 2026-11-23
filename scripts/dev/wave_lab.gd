extends RefCounted
## Developer Lab → Wave Lab. Resolves a REAL campaign wave ("Map 3 / Camp 2 / Wave 8") from the same generator the
## campaign uses (game.wave_schedule / wave_hp / campaign multipliers, camp_threat on the map's own seed) and spawns
## it on the Developer Test Map through the real enemy setup, lanes, AI and combat. Overrides only change the lab
## copy; campaign data is never written. Logical enemy counts are exact (500 requested = 500 spawned).

const Rules := preload("res://scripts/world/world_rules.gd")
const Enemy := preload("res://scripts/enemy.gd")

var game
var run_id := 0
var state := "idle"            # idle | running | paused | done
var queue: Array = []          # [{kind, gap}] still to spawn
var spawn_timer := 0.0
var current: Dictionary = {}   # resolved source wave (+ overrides) of the running lab wave
var overrides: Dictionary = {}
var progress := {"spawned": 0, "killed": 0, "leaked": 0, "bosses": 0}
var started_at := 0.0
var outcome := ""
var subwaves_left := 0

const DEFAULTS := {"count_mult": 1.0, "count": 0, "groups": 1, "interval": 0.0, "duration": 0.0, "subwaves": 1,
	"hp_mult": 1.0, "damage_mult": 1.0, "armor": -1.0, "speed_mult": 1.0, "heal_mult": 1.0, "control_resist": -1.0,
	"boss": "auto", "level_mult": 1.0, "seed": -1, "weights": {}, "invulnerable": false, "stand_still": false}


func _init(g) -> void:
	game = g


static func camps_per_map() -> int:
	return int(Rules.config().entry.stages.size())


## Source wave of the campaign, resolved with the campaign's own generator and seed context.
func resolve(map_index: int, camp: int, wave_in_camp: int, run_seed: int) -> Dictionary:
	var n: int = (maxi(1, camp) - 1) * 5 + clampi(wave_in_camp, 1, 5)
	var saved: Dictionary = game.campaign.run.duplicate(true)
	game.campaign.run.seed = run_seed
	game.campaign.run.map_index = maxi(1, map_index)
	var sched: Array = game.wave_schedule(n)
	var counts: Dictionary = {}
	for k in sched[0]:
		counts[k] = int(counts.get(k, 0)) + 1
	var hp_base: float = game.wave_hp(n) * game.campaign.multiplier(n, "hp")
	var kinds: Dictionary = {}
	var types: Dictionary = Enemy.get_types(game.spec)
	for k in counts:
		var st: Dictionary = Enemy.scaled_stats(types[k], hp_base * game.campaign.multiplier(n, "hp", k == "boss") / maxf(1e-9, game.campaign.multiplier(n, "hp")), game.spec, n, maxi(1, map_index))
		kinds[k] = {"count": counts[k], "hp": float(st.get("hp", 0.0)), "speed": float(st.get("speed", types[k].get("speed", 1.0))), "armor": float(st.get("armor", types[k].get("armor", 0.0)))}
	var map_seed: int = game.campaign.map_seed(maxi(1, map_index))
	var stages: Array = Rules.config().entry.stages
	game.campaign.run = saved
	return {"label": "Map %d / Camp %d / Wave %d" % [map_index, camp, n], "map": map_index, "camp": camp, "wave": n,
		"wave_in_camp": wave_in_camp, "run_seed": run_seed, "map_seed": map_seed, "kinds_order": sched[0].duplicate(),
		"gaps": sched[1].duplicate(), "counts": counts, "kinds": kinds, "total": sched[0].size(),
		"boss": game.campaign.boss_wave(n), "hp_base": hp_base, "count_mult": game.campaign.multiplier(n, "count"),
		"entry": "camp %d gate, route stage %d of %d (camp 1 is nearest the castle)" % [camp, camp, stages.size()]}


func describe(src: Dictionary) -> String:
	var parts: Array = []
	for k in src.counts:
		var row: Dictionary = src.kinds[k]
		parts.append("%d× %s (HP %d, speed %.2f, armor %d%%)" % [int(src.counts[k]), k, roundi(row.hp), row.speed, roundi(row.armor * 100.0)])
	return "%s — %d enemies%s\n%s\nMap seed %d · count ×%.2f · %s" % [src.label, int(src.total), " · BOSS WAVE" if src.boss else "",
		", ".join(parts), int(src.map_seed), float(src.count_mult), src.entry]


## Queue a resolved wave (with overrides) and start spawning.
func start(src: Dictionary, ov: Dictionary = {}) -> void:
	stop()
	run_id += 1
	current = src.duplicate(true)
	overrides = DEFAULTS.duplicate(true)
	overrides.merge(ov, true)
	queue = _build_queue(current, overrides)
	subwaves_left = maxi(1, int(overrides.subwaves)) - 1
	progress = {"spawned": 0, "killed": 0, "leaked": 0, "bosses": 0, "requested": queue.size() * (subwaves_left + 1)}
	spawn_timer = 0.0
	started_at = game.now
	outcome = ""
	state = "running"
	game.paused = false
	game.wave = int(current.wave)
	game.campaign.run.map_index = int(current.map)
	game.campaign.run.seed = int(current.run_seed)


func _build_queue(src: Dictionary, ov: Dictionary) -> Array:
	var kinds: Array = src.kinds_order.duplicate()
	var weights: Dictionary = ov.get("weights", {})
	var total := int(ov.count) if int(ov.count) > 0 else roundi(float(kinds.size()) * float(ov.count_mult))
	if not weights.is_empty():
		# Composition override: proportions per kind, deterministic largest-remainder split of `total`.
		var sum := 0.0
		for k in weights: sum += maxf(0.0, float(weights[k]))
		kinds.clear()
		if sum > 0.0:
			var alloc: Dictionary = {}
			var rem: Array = []
			var used := 0
			for k in weights:
				var exact: float = float(total) * maxf(0.0, float(weights[k])) / sum
				alloc[k] = int(floor(exact))
				used += int(alloc[k])
				rem.append([exact - floor(exact), k])
			rem.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and str(a[1]) < str(b[1])))
			for i in total - used:
				alloc[rem[i % rem.size()][1]] = int(alloc[rem[i % rem.size()][1]]) + 1
			for k in alloc:
				for i in int(alloc[k]): kinds.append(k)
	elif total != kinds.size() and not kinds.is_empty():
		var src_kinds := kinds.duplicate()
		kinds.clear()
		for i in total:
			kinds.append(src_kinds[i % src_kinds.size()])
	var boss := str(ov.get("boss", "auto"))
	if boss == "off":
		kinds = kinds.filter(func(k): return k != "boss")
	elif boss == "on" and not kinds.has("boss"):
		kinds.append("boss")
	var gap := float(ov.interval)
	if gap <= 0.0 and float(ov.duration) > 0.0 and kinds.size() > 0:
		gap = float(ov.duration) / float(kinds.size())
	var out: Array = []
	var groups := maxi(1, int(ov.groups))
	for i in kinds.size():
		var g: float = gap if gap > 0.0 else float(src.gaps[i % maxi(1, src.gaps.size())]) if not src.gaps.is_empty() else 0.24
		out.append({"kind": kinds[i], "gap": g if (i + 1) % groups == 0 else 0.0})
	return out


func stop() -> void:
	queue.clear()
	if state in ["running", "paused"]:
		state = "done"
		outcome = "stopped"


func clear_enemies() -> void:
	for e in game.enemies.duplicate():
		game.combat.remove_field_enemy(e, "despawned")
		e.alive = false
		e.queue_free()
	game.enemies.clear()


## Enemy spawn on the dev map path through the real setup (wave/map scaling), then the lab overrides.
func spawn_enemy(kind: String, s: float, ov: Dictionary) -> void:
	game._spawn(kind, s)
	var e = game.enemies.back()
	e.set_meta("lab_run", run_id)
	var hp_m: float = float(ov.get("hp_mult", 1.0)) * float(ov.get("level_mult", 1.0))
	e.max_hp *= hp_m
	e.hp = e.max_hp
	e.contact_dps *= float(ov.get("damage_mult", 1.0)) * float(ov.get("level_mult", 1.0))
	if float(ov.get("armor", -1.0)) >= 0.0:
		e.armor = clampf(float(ov.armor), 0.0, 0.95)
	if float(ov.get("control_resist", -1.0)) >= 0.0:
		e.control_resist = clampf(float(ov.control_resist), 0.0, 0.95)
	e.base_speed *= 0.0 if ov.get("stand_still", false) else float(ov.get("speed_mult", 1.0))
	if not e.support.is_empty() and float(ov.get("heal_mult", 1.0)) != 1.0:
		for key in ["heal_fraction", "heal_flat"]:
			if e.support.has(key):
				e.support[key] = float(e.support[key]) * float(ov.heal_mult)
	if ov.get("invulnerable", false):
		e.set_meta("dev_invulnerable", true)
	if kind == "boss":
		progress.bosses = int(progress.bosses) + 1
	progress.spawned = int(progress.spawned) + 1


func step(dt: float) -> void:
	# Invulnerable training dummies keep their health (damage is still dealt, counted and attributed).
	for e in game.enemies:
		if e.has_meta("dev_invulnerable") and e.alive:
			e.hp = e.max_hp
	if state != "running" or dt <= 0.0:
		return
	spawn_timer -= dt
	var guard := 0
	while spawn_timer <= 0.0 and not queue.is_empty() and guard < 4096:
		guard += 1
		var q: Dictionary = queue.pop_front()
		spawn_enemy(str(q.kind), float(overrides.get("entry_s", 0.0)), overrides)
		spawn_timer += float(q.gap)
	if queue.is_empty() and subwaves_left > 0:
		subwaves_left -= 1
		queue = _build_queue(current, overrides)
		spawn_timer = 2.0
	if queue.is_empty() and subwaves_left == 0 and _alive() == 0:
		state = "done"
		outcome = "cleared" if int(progress.leaked) == 0 else "%d leaked" % int(progress.leaked)


func _alive() -> int:
	var n := 0
	for e in game.enemies:
		if e.alive and not e.leaked and int(e.get_meta("lab_run", -1)) == run_id:
			n += 1
	return n


## Kill/leak accounting for lab enemies (called by the game on death / leak).
func on_enemy_removed(e, leaked: bool) -> void:
	if int(e.get_meta("lab_run", -1)) != run_id:
		return
	if leaked:
		progress.leaked = int(progress.leaked) + 1
	else:
		progress.killed = int(progress.killed) + 1


func status_text() -> String:
	var alive := _alive()
	return "%s · spawned %d / %d · alive %d · killed %d · leaked %d · remaining %d · bosses %d%s" % [state.to_upper(),
		int(progress.spawned), int(progress.get("requested", 0)), alive, int(progress.killed), int(progress.leaked),
		queue.size() + subwaves_left * maxi(1, queue.size()), int(progress.bosses), ("  → " + outcome) if outcome != "" else ""]


## Direct unit spawner and benchmark scenarios (training dummies use the real enemy kinds and AI).
func spawn_units(kind: String, n: int, s: float, ov: Dictionary) -> void:
	run_id += 1
	progress = {"spawned": 0, "killed": 0, "leaked": 0, "bosses": 0, "requested": n}
	overrides = DEFAULTS.duplicate(true)
	overrides.merge(ov, true)
	state = "running"
	queue.clear()
	subwaves_left = 0
	for i in n:
		spawn_enemy(kind, s + 0.18 * (i % 40), overrides)


const BENCHMARKS := {
	"single_boss": {"label": "Single boss", "units": [["boss", 1]]},
	"three": {"label": "3 targets", "units": [["normal", 3]]},
	"ten": {"label": "10 targets", "units": [["normal", 10]]},
	"crowd25": {"label": "25 crowded", "units": [["normal", 18], ["brute", 4], ["fast", 3]]},
	"healing": {"label": "Healing test", "units": [["support", 2], ["brute", 6]]},
	"freeze_bleed": {"label": "Freeze / bleed conflict", "units": [["normal", 8]], "ov": {"speed_mult": 1.0}},
	"load500": {"label": "Large load (500)", "units": [["normal", 400], ["fast", 60], ["brute", 40]]},
}


func benchmark(id: String) -> void:
	var b: Dictionary = BENCHMARKS[id]
	run_id += 1
	var total := 0
	for u in b.units: total += int(u[1])
	progress = {"spawned": 0, "killed": 0, "leaked": 0, "bosses": 0, "requested": total}
	overrides = DEFAULTS.duplicate(true)
	overrides.merge(b.get("ov", {}), true)
	queue.clear()
	subwaves_left = 0
	for u in b.units:
		for i in int(u[1]):
			queue.append({"kind": str(u[0]), "gap": 0.05 if total > 60 else 0.25})
	current = {"label": b.label, "wave": maxi(1, game.wave), "map": int(game.campaign.run.map_index), "run_seed": int(game.campaign.run.seed), "gaps": [], "kinds_order": []}
	state = "running"
	game.paused = false
