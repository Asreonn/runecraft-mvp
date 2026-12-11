extends RefCounted
## Holy Rune Piece rewards inside a run (F3, 2026-11-20) + the account experience stats the G4/G5 gates read.
## Tables: data/meta/meta_rules_v1.json "rewards". Every outcome is resolved ONCE per claim key and written to the
## account at the moment it is won (account.gd: atomic, idempotent), so death, quitting, crashes, loading an older run
## save or replaying a wave can never erase or repeat it.
##
## - Camp boss: claim `run_id:m<map>:c<camp>:boss`. First boss of the account = guaranteed; otherwise the map table
##   (map 1 / 2 / >=3); after `pity_failures` empty bosses in a row the next one gives at least 1. The roll is seeded
##   from run_id + claim key + table version. A future Charge (Hücum Et) passes multiplier 2 (quantity only).
## - POI: one seeded roll per POI instance (`run_id:m<map>:poi:<id>`) decides whether an hrp card is offered; the card
##   is an extra alternative next to the structure's own options (nothing is removed, no hidden extra currency) and
##   taking it consumes what that structure's choice consumes. A completed POI without an offered card counts a pity
##   miss; after `pity_misses` the next POI offers one. An offered card that is declined is not a miss.
## - Old run saves without a run id get a deterministic `legacy-<seed>` id, so re-loading them cannot re-roll.

const Account := preload("res://scripts/meta/account.gd")
const T := preload("res://ui/i18n.gd")

var game
var account
var _run_start_stats: Dictionary = {}


func _init(g, acc) -> void:
	game = g
	account = acc
	if account != null:
		for k in ["families_used_in_combat", "bodies_used_in_combat", "cross_family_crafts", "camp_bosses_defeated", "maps_completed"]:
			_run_start_stats[k] = account.stat(k)


static func cfg() -> Dictionary:
	return Account.rules().rewards


func run_id() -> String:
	return str(game.campaign.run.get("run_id", "legacy-%d" % int(game.campaign.run.seed)))


func map_index() -> int:
	return int(game.campaign.run.map_index)


func _rng(key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%s/%s" % [run_id(), key, cfg().table_version])
	return rng


static func _pick_quantity(rng: RandomNumberGenerator, rows: Array) -> int:
	var x := rng.randf()
	var acc := 0.0
	for r in rows:
		acc += float(r[1])
		if x < acc:
			return int(r[0])
	return int(rows.back()[0])


func _grant_notice(n: int) -> void:
	if n > 0 and game.has_method("notify"):
		game.notify_key("hrp_gained", T.t("hrp_gained", {"n": n, "total": account.balance()}))


# ------------------------------------------------------------------ camp boss

func boss_key(camp_id: int, map := -1) -> String:
	return "%s:m%d:c%d:boss" % [run_id(), map_index() if map < 0 else map, camp_id + 1]


## Resolves this camp's boss once. Returns the hrp granted now (0 also when already claimed).
func on_camp_boss(camp_id: int, multiplier := 1) -> int:
	var key := boss_key(camp_id)
	if account.claim(key) != null:
		return 0
	if game != null and preload("res://scripts/run_v3.gd").active(game):
		# run v3 has no Holy Rune Pieces (user 9 Dec: "fix every KRP"): the boss counts for the stats only
		account.data.claims[key] = {"hrp": 0, "why": "v3", "map": map_index(), "multiplier": 1}
		if account.once("stat:" + key):
			account.stat_count("camp_bosses_defeated")
		account.save()
		return 0
	var b: Dictionary = cfg().boss
	var row: Dictionary = b.by_map[str(clampi(map_index(), 1, b.by_map.size()))]
	var rw: Dictionary = account.data.rewards
	var rng := _rng(key)
	var roll := rng.randf()
	var qty := 0
	var why := "roll"
	if not bool(rw.first_boss_granted):
		qty = int(b.first_account_boss_guarantee)
		why = "first_boss"
	elif roll < float(row.chance):
		qty = _pick_quantity(rng, row.quantity)
	elif int(rw.boss_pity_failures) >= int(b.pity_failures):
		qty = 1
		why = "pity"
	rw.first_boss_granted = true
	rw.boss_pity_failures = 0 if qty > 0 else int(rw.boss_pity_failures) + 1
	var mult := maxi(1, multiplier) if bool(b.multiplier_eligible) else 1
	qty *= mult
	account.data.claims[key] = {"hrp": qty, "why": why, "map": map_index(), "multiplier": mult}
	if account.once("stat:" + key):
		account.stat_count("camp_bosses_defeated")
	if qty > 0:
		account.earn("boss:" + key, qty, "camp_boss", false)
	account.save()
	_grant_notice(qty)
	return qty


# ------------------------------------------------------------------ POI cards

func poi_key(id: String) -> String:
	return "%s:m%d:poi:%s" % [run_id(), map_index(), id]


func _kind_cfg(id: String) -> Dictionary:
	var p: Dictionary = game.structures.poi(id)
	return cfg().poi.kinds.get(str(p.get("kind", "")), {})


## Rolls the POI's card once (first entry). Stored in the account so a reload never re-rolls it.
func poi_roll(id: String) -> Dictionary:
	var key := poi_key(id)
	if account.data.poi_rolls.has(key):
		return account.data.poi_rolls[key]
	var c := _kind_cfg(id)
	if c.is_empty():
		return {}
	var guaranteed: bool = int(account.data.rewards.poi_pity_misses) >= int(cfg().poi.pity_misses)
	var offered: bool = guaranteed or _rng(key).randf() < float(c.chance)
	account.data.poi_rolls[key] = {"offered": offered, "guaranteed": guaranteed, "kind": str(game.structures.poi(id).kind)}
	account.save()
	return account.data.poi_rolls[key]


func poi_claimed(id: String) -> bool:
	return account.claim(poi_key(id)) != null


## True while the card can be taken now (cave: from `min_depth` floors down).
func poi_card_visible(id: String) -> bool:
	var roll: Dictionary = account.data.poi_rolls.get(poi_key(id), {})
	if not bool(roll.get("offered", false)) or poi_claimed(id):
		return false
	var s: Dictionary = game.structures.state(id)
	if s.is_empty() or bool(s.get("used", false)) or bool(s.get("vanished", false)):
		return false
	return int(s.get("depth", 0)) >= int(_kind_cfg(id).get("min_depth", 0))


## The card was taken: one claim, one transaction, written now.
func claim_poi(id: String) -> int:
	var key := poi_key(id)
	if account.claim(key) != null or not bool(account.data.poi_rolls.get(key, {}).get("offered", false)):
		return 0
	var qty := int(cfg().poi.quantity)
	account.data.claims[key] = {"hrp": qty, "why": "poi_card", "map": map_index(), "kind": str(game.structures.poi(id).kind)}
	account.earn("poi:" + key, qty, "poi_" + str(game.structures.poi(id).kind), false)
	account.data.rewards.poi_pity_misses = 0
	account.once("settle:" + key)
	account.save()
	_grant_notice(qty)
	return qty


## Pity bookkeeping for completed (used / vanished) POIs, once each. A card that was offered and seen but declined
## is not a miss (the counter resets: the drop happened); a POI that never showed a card counts one miss.
func settle_pois() -> void:
	if game.world_rt == null or game.structures == null:
		return
	var changed := false
	for p in game.map.get("pois", []):
		var id := str(p.id)
		var s: Dictionary = game.world_rt.content.get(id, {})
		if s.is_empty() or not (bool(s.get("used", false)) or bool(s.get("vanished", false))):
			continue
		var key := poi_key(id)
		if not account.data.poi_rolls.has(key) or not account.once("settle:" + key):
			continue
		var roll: Dictionary = account.data.poi_rolls[key]
		var seen: bool = bool(roll.offered) and int(s.get("depth", 0)) >= int(_kind_cfg(id).get("min_depth", 0))
		account.data.rewards.poi_pity_misses = 0 if seen else int(account.data.rewards.poi_pity_misses) + 1
		changed = true
	if changed:
		account.save()


# ------------------------------------------------------------------ experience stats

## Wave cleared: families and bodies of the towers that dealt damage this wave.
func on_wave_cleared() -> void:
	var fams: Array = []
	var bodies: Array = []
	for t in game.towers:
		var row: Dictionary = game.damage_ledger.wave.get(int(t.tid), {})
		if float(row.get("total", 0.0)) <= 0.0:
			continue
		if t.rune != null:
			fams.append(str(t.rune.rune))
		if str(t.body_id) != "":
			bodies.append(str(t.body_id))
	var a: bool = account.stat_add("families_used_in_combat", fams)
	var b: bool = account.stat_add("bodies_used_in_combat", bodies)
	if a or b:
		account.save()


## A craft whose base family differs from at least one grafted donor family.
func on_craft(base: Dictionary, pending: Dictionary) -> void:
	for ab in pending:
		for d in pending[ab]:
			if str(d.get("rune", "")) != str(base.get("rune", "")):
				account.stat_count("cross_family_crafts")
				account.save()
				return


func on_map_completed() -> void:
	if account.once("map:%s:m%d" % [run_id(), map_index()]):
		account.stat_count("maps_completed")
		account.save()


# ------------------------------------------------------------------ run summary (F5 run-end screen)

## What this run gave the account: hrp by source, camp bosses resolved, POI cards taken. Read from the account's
## claims (keyed by run id), so it is exact after loads and never counts another run.
func run_summary() -> Dictionary:
	var prefix := run_id() + ":"
	var out := {"hrp": 0, "hrp_boss": 0, "hrp_poi": 0, "bosses": 0, "boss_camps": [], "poi_cards": 0, "maps": map_index(), "wave": int(game.wave), "exp_deltas": []}
	for key in account.data.claims:
		if not str(key).begins_with(prefix):
			continue
		var c: Dictionary = account.data.claims[key]
		var n := int(c.get("hrp", 0))
		out.hrp += n
		if str(key).ends_with(":boss"):
			out.bosses += 1
			out.hrp_boss += n
			var parts := str(key).split(":")
			for part in parts:
				if part.begins_with("c") and part.substr(1).is_valid_int():
					var camp_n := int(part.substr(1))
					if not camp_n in out.boss_camps:
						out.boss_camps.append(camp_n)
		else:
			out.poi_cards += 1
			out.hrp_poi += n
	out.boss_camps.sort()
	for k in ["families_used_in_combat", "bodies_used_in_combat", "camp_bosses_defeated", "cross_family_crafts", "maps_completed"]:
		var after: int = account.stat(k)
		var before: int = int(_run_start_stats.get(k, after))
		out.exp_deltas.append({"stat": k, "before": before, "after": after})
	return out
