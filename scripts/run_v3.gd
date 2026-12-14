extends RefCounted
## Run v3 rules (Claude, 2026-12-07; docs/design/RUN_V3_MASTER_PLAN.md): six small maps, tiers, seals, the v3 economy.
## Pure helpers over data/run_v3.json; game.gd asks `active(game)` before using any of it, so runs without the
## `run_v3` modifier (and every old save) keep the old rules.

const PATH := "res://data/run_v3.json"
const BIOMES_PATH := "res://data/biomes_v3.json"
static var _cfg: Dictionary = {}
static var _biomes_cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		_cfg = parsed if parsed is Dictionary else {}
	return _cfg


static func active(game) -> bool:
	return game != null and game.get("campaign") != null and enabled(game.campaign.run)


static func enabled(run) -> bool:
	if not run is Dictionary:
		return false
	var mods = run.get("modifiers")
	return mods is Dictionary and bool(mods.get("run_v3", false))


static func map_count() -> int:
	return (cfg().run.maps as Array).size()


## Map entry for a 1-based map index (clamped to the last map).
static func map_info(index: int) -> Dictionary:
	var maps: Array = cfg().run.maps
	return maps[clampi(index - 1, 0, maps.size() - 1)]


static func is_boss_map(index: int) -> bool:
	return str(map_info(index).kind) == "boss"


## Tier of a map: biome base + boss step + the seal's tier step + the run's chosen start tier.
static func tier(index: int, seal_add: int = 0, start_tier: int = 0) -> int:
	var t: Dictionary = cfg().tier
	var info := map_info(index)
	var base: int = int((t.biome_base as Array)[clampi(int(info.biome) - 1, 0, 2)])
	return base + (int(t.boss_add) if str(info.kind) == "boss" else 0) + seal_add + start_tier


## Enemy HP multiplier for a wave (1-based in the map) on a map of tier `k`.
static func hp_mult(k: int, wave_in_map: int) -> float:
	var t: Dictionary = cfg().tier
	var w: Dictionary = cfg().wave
	return pow(float(t.hp_growth), k - 1) * pow(float(w.hp_growth_in_map), maxi(0, wave_in_map - 1)) * float(w.enemy_hp_scale)


static func armor_add(k: int) -> float:
	var t: Dictionary = cfg().tier
	return minf(float(t.armor_add) * (k - 1), float(t.armor_cap))


static func count_mult(k: int) -> float:
	return pow(float(cfg().tier.count_growth), k - 1)


## Mana (and wave-clear / champion money) multiplier of a tier: harder content pays more.
static func money_mult(k: int) -> float:
	return 1.0 + float(cfg().tier.money_growth) * (k - 1)


static func faith_mult(k: int) -> float:
	return 1.0 + float(cfg().tier.faith_growth) * (k - 1)


static func schedule(index: int) -> Array:
	return cfg().wave.schedule["boss" if is_boss_map(index) else "normal"]


static func waves_in_map(index: int) -> int:
	return schedule(index).size()


## Normal-equivalent threat budget of a wave (1-based in the map), before the tier count multiplier.
static func budget(index: int, wave_in_map: int) -> float:
	var b: Array = cfg().wave.budgets["boss" if is_boss_map(index) else "normal"]
	return float(b[clampi(wave_in_map - 1, 0, b.size() - 1)])


static func wave_clear_mana(wave_in_map: int, k: int) -> float:
	var e: Dictionary = cfg().economy.wave_clear
	return (float(e.base) + float(e.per_wave) * wave_in_map) * money_mult(k)


static func kill_mana(k: int) -> float:
	return float(cfg().economy.kill_mana) * money_mult(k)


const CASTLE_BOOTH_LIMIT := 4
const ELITE_ESCORT := "elite_brute_escort"


static func troop_kind(troop: String) -> String:
	return "brute" if troop == ELITE_ESCORT else troop


static func champion(camp_type: String) -> Dictionary:
	return cfg().champions.get(camp_type, cfg().champions.camp)


## Leak damage of a champion: ceil(base x remaining HP share), at least 1 while it is alive.
static func champion_leak(camp_type: String, hp_left_frac: float, base_add := 0) -> int:
	return maxi(1, ceili((float(champion(camp_type).leak_base) + base_add) * clampf(hp_left_frac, 0.0, 1.0)))


## Mana/stones returned when the map ends (towers and their runes dissolve; only mana and stones carry, K13).
static func salvage(paid_mana: float, paid_stones: float) -> Dictionary:
	var s := float(cfg().economy.salvage)
	return {"mana": floorf(paid_mana * s), "stones": floori(paid_stones * s)}


## Total faith needed to reach level n: a·n + b·n·(n−1) (BALANCE.md §7).
static func faith_threshold(n: int) -> float:
	return float(cfg().faith.level_threshold.a) * n + float(cfg().faith.level_threshold.b) * n * (n - 1)


static func faith_level(total: float) -> int:
	var a := float(cfg().faith.level_threshold.a)
	var b := float(cfg().faith.level_threshold.b)
	var n := 0
	while a * (n + 1) + b * (n + 1) * n <= total:
		n += 1
	return n


## Every rune node of a rune tree (root, root replacement, grafts), like merchants.gd `_collect_rune_nodes`.
static func rune_nodes(node, out: Array) -> void:
	if not (node is Dictionary) or not node.has("rune"):
		return
	out.append(node)
	if node.get("root_replacement") is Dictionary:
		rune_nodes(node.root_replacement, out)
	var grafts = node.get("grafts", {})
	if grafts is Dictionary:
		for k in grafts:
			var lst = grafts[k]
			if lst is Array:
				for child in lst: rune_nodes(child, out)
			else:
				rune_nodes(lst, out)


## Legacy saves lack a receipt and keep the assembly-price valuation per rune.
static func rune_node_value(node: Dictionary, economy) -> int:
	if node.has("paid_mana"):
		return int(node.paid_mana)
	return economy.rune_grade_cost(str(node.rune), int(node.get("grade", 1)))


## Mana paid for a whole rune tree. Graft fees are excluded.
static func rune_value(node, economy) -> float:
	var nodes: Array = []
	rune_nodes(node, nodes)
	var total := 0.0
	for n in nodes:
		total += rune_node_value(n, economy)
	return total


# ------------------------------------------------------------------ director v3 (İP 3)

## Wave plan of a map as camp ids per wave: A -> 0, B -> 1, K -> 1 on two-camp boss maps (camp + fortress) or 0 on
## legacy 1-camp boss saves (`camp_count == 1`). "*" (final champion attack) is implied by each camp's last wave.
static func plan_ids(index: int, camp_count: int = -1) -> Array:
	var sched: Array = schedule(index)
	if is_boss_map(index) and camp_count == 1:
		var legacy: Array = []
		for _row in sched:
			legacy.append([0])
		return legacy
	var two_camp_boss := is_boss_map(index) and (camp_count >= 2 or (camp_count < 0 and (map_info(index).get("camps", []) as Array).size() >= 2))
	var out: Array = []
	for row: Array in sched:
		var ids: Array = []
		for letter in row:
			var s := str(letter)
			var id := 1 if (s.begins_with("B") or (two_camp_boss and s.begins_with("K"))) else 0
			if id not in ids: ids.append(id)
		out.append(ids)
	return out


## How many times each camp attacks on this map (its attacks_total).
static func attacks_of(index: int, camp_id: int, camp_count: int = -1) -> int:
	var n := 0
	for ids: Array in plan_ids(index, camp_count):
		if camp_id in ids: n += 1
	return n


## Account bestiary (K6): {kind: {"seen": bool, "kills": int}} kept in account.data.v3.bestiary.
static func bestiary(account) -> Dictionary:
	if account == null: return {}
	var d: Dictionary = account.data
	if not d.get("v3") is Dictionary: d["v3"] = {}
	if not d.v3.get("bestiary") is Dictionary: d.v3["bestiary"] = {}
	return d.v3.bestiary


## "known" (free use), "introduced" (small groups) or "unseen" (only through its single introduction).
static func kind_state(best: Dictionary, kind: String) -> String:
	if kind == "normal": return "known"
	var row: Dictionary = best.get(kind, {})
	if int(row.get("kills", 0)) >= int(cfg().wave.known_after_kills): return "known"
	return "introduced" if bool(row.get("seen", false)) else "unseen"


## Kinds a map may draw freely: seen before and allowed on this map index.
static func allowed_kinds(best: Dictionary, index: int) -> Array:
	var out: Array = []
	var earliest: Dictionary = cfg().bestiary.earliest_map
	for kind: String in cfg().bestiary.order:
		if int(earliest.get(kind, 1)) <= index and kind_state(best, kind) != "unseen":
			out.append(kind)
	return out


## The kind this map introduces (one single specimen in the intro wave), or "" (none left / run limit reached).
static func intro_kind(best: Dictionary, index: int, introduced_this_run: int) -> String:
	var wave: Dictionary = cfg().wave
	if int(wave.max_new_per_map) <= 0 or introduced_this_run >= int(wave.max_new_per_run): return ""
	var earliest: Dictionary = cfg().bestiary.earliest_map
	for kind: String in cfg().bestiary.order:
		if kind_state(best, kind) == "unseen" and int(earliest.get(kind, 1)) <= index:
			return kind
	return ""


static func note_seen(best: Dictionary, kind: String) -> void:
	if kind == "" or kind == "boss": return
	if not best.get(kind) is Dictionary: best[kind] = {"seen": false, "kills": 0}
	best[kind].seen = true


static func note_kill(best: Dictionary, kind: String) -> void:
	note_seen(best, kind)
	if best.get(kind) is Dictionary: best[kind].kills = int(best[kind].kills) + 1


## Opening weights for waves 1-2 of a normal map (K7): a seeded template from the known kinds; an account that never
## finished a v3 map always gets "soft".
static func opening_weights(best: Dictionary, index: int, seed: int, wave_in_map: int, first_run: bool) -> Dictionary:
	if is_boss_map(index) or wave_in_map > 2: return {}
	var templates: Dictionary = cfg().wave.opening_templates
	var name := "soft"
	if not first_run:
		var names: Array = templates.keys()
		names.erase("soft")
		names.sort()
		name = str(names[posmod(hash([seed, index, "opening"]), names.size())])
	var allowed := allowed_kinds(best, index)
	var out: Dictionary = {}
	for kind in templates[name]:
		if kind in allowed: out[kind] = float(templates[name][kind])
	if out.is_empty(): out["normal"] = 1.0
	return out


# ------------------------------------------------------------------ faith (İP 8 core; K4)

## Account faith store: {"faith": spendable, "total": earned ever, "rights_used": mechanics bought}.
static func faith_store(account) -> Dictionary:
	if account == null: return {}
	var d: Dictionary = account.data
	if not d.get("v3") is Dictionary: d["v3"] = {}
	if not d.v3.get("faith") is Dictionary: d.v3["faith"] = {"faith": 0.0, "total": 0.0, "rights_used": 0}
	return d.v3.faith


## Faith of one kill: kind weight x tier growth x seal reward (BALANCE.md §7).
static func faith_of(kind: String, k: int, seal_mult: float = 1.0) -> float:
	return float(cfg().bestiary.faith.get(kind, 1.0)) * faith_mult(k) * seal_mult


static func earn_faith(account, amount: float) -> void:
	var f := faith_store(account)
	if f.is_empty() or amount <= 0.0: return
	f.faith = float(f.faith) + amount
	f.total = float(f.total) + amount
	account.faith_dirty = true


## Account progress outlives a run save. Credit only new kill ordinals when an earlier snapshot is replayed.
static func claim_faith_kill(account, run: Dictionary) -> bool:
	var run_id := str(run.get("run_id", ""))
	if run_id.is_empty(): return true
	faith_store(account)
	var claims: Dictionary = account.data.v3.get_or_add("faith_kills", {})
	var killed := int(run.get("kills", 0)) + 1
	if killed <= int(claims.get(run_id, 0)): return false
	claims[run_id] = killed
	return true


## Record progress is keyed by the chosen start tier on this profile.
static func note_map_reached(account, run: Dictionary) -> void:
	if account == null: return
	faith_store(account)
	var v: Dictionary = run.v3
	var tier_key := str(int(v.start_tier))
	var index := int(run.map_index)
	var records: Dictionary = account.data.v3.get_or_add("map_records", {})
	var frontier := 1
	for key in records:
		if int(key) >= int(tier_key): frontier = maxi(frontier, int(records[key]))
	if index > int(records.get(tier_key, 0)):
		records[tier_key] = index
		account.faith_dirty = true
	if index > frontier:
		v["record_map"] = index
		v["record_wave_faith"] = 0.0


## A record map pays the configured bonus on its first cleared wave's credited kills.
static func pay_record_wave(account, run: Dictionary) -> float:
	if account == null: return 0.0
	var v: Dictionary = run.v3
	var index := int(run.map_index)
	if int(v.get("record_map", 0)) != index: return 0.0
	var eligible := float(v.get("record_wave_faith", 0.0))
	v.erase("record_map")
	v.erase("record_wave_faith")
	faith_store(account)
	var paid: Dictionary = account.data.v3.get_or_add("record_bonus_paid", {})
	var tier_key := str(int(v.start_tier))
	if index <= int(paid.get(tier_key, 0)): return 0.0
	paid[tier_key] = index
	account.faith_dirty = true
	var bonus := eligible * float(cfg().faith.record_bonus)
	earn_faith(account, bonus)
	v["faith_run"] = float(v.get("faith_run", 0.0)) + bonus
	return bonus


## Mechanic rights: one per faith level, minus the ones spent.
static func mechanic_rights(account) -> int:
	var f := faith_store(account)
	return 0 if f.is_empty() else maxi(0, faith_level(float(f.total)) - int(f.rights_used))


# ------------------------------------------------------------------ seals (K2, master plan §10)

## Seals v2 (docs/design/run_v3/SEALS_V2.md, user 13 Dec 2026: "more risk, more reward"): one seal per path in
## `seals.paths` — calm (no step), trial (+1 tier, one light / medium modifier, +50 %), doom (+2 tiers, two modifiers
## with one heavy, +120 %, one more card on every champion relic pick of that map). Seeded per run and map; a modifier
## never repeats inside one seal. A seal = {"path", "tier_add", "mods": [ids], "reward": multiplier - 1, "relic_choices"}.
static func roll_seals(seed: int, next_index: int) -> Array:
	var s: Dictionary = cfg().seals
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, next_index, "seals"])
	var out: Array = []
	for path: Dictionary in s.get("paths", []):
		var groups: Array = path.get("groups", [])
		var want := int(path.get("mods", 0))
		var heavy := int(path.get("heavy", 0))
		var mods: Array = []
		for pass_heavy in [true, false]:
			var pool: Array = []
			for id: String in s.modifiers:
				var m: Dictionary = s.modifiers[id]
				if str(m.get("status", "")) == "pending" or id in mods: continue
				if bool(m.get("boss_only", false)) and not is_boss_map(next_index): continue
				var g := str(m.get("group", "medium"))
				if pass_heavy and g != "heavy": continue
				if not pass_heavy and not groups.has(g): continue
				pool.append(id)
			pool.sort()
			var take := mini(heavy, pool.size()) if pass_heavy else mini(want - mods.size(), pool.size())
			for i in take:
				mods.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		out.append({"path": str(path.get("id", "")), "tier_add": int(path.get("tier_add", 0)), "mods": mods,
			"reward": float(path.get("reward", 0.0)), "relic_choices": int(path.get("relic_choices", 0))})
	return out


static func seal_reward(tier_add: int, mods: Array) -> float:
	var s: Dictionary = cfg().seals
	var r := float(s.tier_add_reward.get(str(tier_add), 0.0))
	for id in mods: r += float(s.modifiers.get(str(id), {}).get("reward", 0.0))
	return r


static func seal_value(mods: Array, key: String, fallback: float) -> float:
	for id in mods:                                 # "bazaar_closed" (old saves) carries bazaar_expensive's numbers
		var m: Dictionary = cfg().seals.modifiers.get(str(id), {})
		if m.has(key): return float(m[key])
	return fallback


static func seal_has(mods: Array, id: String) -> bool:
	for item in mods:
		if str(item) == id:
			return true
	return false


static func seal_string(mods: Array, key: String, fallback: String = "") -> String:
	for id in mods:
		var m: Dictionary = cfg().seals.modifiers.get(str(id), {})
		if m.has(key):
			return str(m[key])
	return fallback


## Forced opening weights from a seal (e.g. fast_swarm: waves 1-2 use the `fast` opening template).
static func seal_opening_weights(mods: Array, best: Dictionary, index: int, wave_in_map: int) -> Dictionary:
	if wave_in_map > 2:
		return {}
	var name := seal_string(mods, "opening", "")
	if name == "":
		return {}
	var templates: Dictionary = cfg().wave.opening_templates
	if not templates.has(name):
		return {}
	var allowed := allowed_kinds(best, index)
	var out: Dictionary = {}
	for kind in templates[name]:
		if kind in allowed or (seal_has(mods, "fast_swarm") and str(kind) == "fast"):
			out[kind] = float(templates[name][kind])
	if out.is_empty():
		out["normal"] = 1.0
	return out


# ------------------------------------------------------------------ biomes (data/biomes_v3.json)

static func biomes_data() -> Dictionary:
	if _biomes_cfg.is_empty():
		var f := FileAccess.open(BIOMES_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		_biomes_cfg = parsed if parsed is Dictionary else {}
	return _biomes_cfg


static func default_biome() -> String:
	return str(biomes_data().get("default", "meadow"))


static func biome_ids() -> Array[String]:
	var out: Array[String] = []
	for id in biomes_data().get("order", ["meadow"]):
		out.append(str(id))
	return out


static func has_biome(biome_id: String) -> bool:
	var biomes: Dictionary = biomes_data().get("biomes", {})
	return biomes.has(biome_id)


static func normalize_biome(biome_id: String) -> String:
	var clean := biome_id.strip_edges().to_lower()
	return clean if has_biome(clean) else default_biome()


static func biome_def(biome_id: String) -> Dictionary:
	var biomes: Dictionary = biomes_data().get("biomes", {})
	var id := normalize_biome(biome_id)
	return biomes.get(id, biomes.get(default_biome(), {}))


## Seeded draw of 3 distinct biomes for a 6-map Run v3 campaign (maps 1-2 = [0], 3-4 = [1], 5-6 = [2]).
static func pick_run_biomes(seed: int, count: int = 3) -> Array[String]:
	var pool := biome_ids()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "run_v3_biomes"])
	var out: Array[String] = []
	var want := mini(count, pool.size())
	for _i in range(want):
		var pick := rng.randi_range(0, pool.size() - 1)
		out.append(pool.pop_at(pick))
	return out


## Biome id for a 1-based map index given the run's stored 3-biome list.
## Missing/empty lists (legacy runs and pre-biome v3 saves) stay on the default green meadow set.
static func biome_for_map(run_biomes: Variant, map_index: int) -> String:
	if not (run_biomes is Array) or (run_biomes as Array).is_empty():
		return default_biome()
	var arr: Array = run_biomes
	var slot := clampi(int(map_info(map_index).get("biome", 1)) - 1, 0, arr.size() - 1)
	return normalize_biome(str(arr[slot]))
