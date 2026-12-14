extends RefCounted
## Run v3 İP 7 (docs/design/run_v3/ARTIFACTS.md, data/artifacts_v3.json): catalogue merge, pools, overrides, mods, hooks.

const V3A = preload("res://scripts/v3_artifacts.gd")
const Artifacts = preload("res://scripts/artifacts.gd")


func run(game, t) -> void:
	var cat: Dictionary = Artifacts.data().artifacts
	t.check(V3A.pool().size() == 82, "82 run artifacts in the v3 pool (45 + 37 rune artifacts, user 13 Dec 2026)", str(V3A.pool().size()))
	t.check(V3A.start_pool().size() == 16, "16 start artifacts", str(V3A.start_pool().size()))
	t.check(cat.has("V3_FAST_TICK") and bool(cat.V3_FAST_TICK.get("v3_only", false)), "v3 ids merged into the catalogue as v3-only", "")
	var bad := V3A.pool().filter(func(id): return not cat.has(id))
	t.check(bad.is_empty(), "every pool id exists in the catalogue", str(bad))
	# old runs never draw v3-only ids
	var old_offer: Array = game.artifacts.roll("boss", 3)
	t.check(old_offer.all(func(id): return not str(id).begins_with("V3")), "old runs: no v3 ids offered", str(old_offer))
	game.artifacts._ids.append("R02")
	t.check(is_equal_approx(float(game.artifacts.param("R02", "status_duration_mult")), float(cat.R02.params.status_duration_mult)), "legacy R02 uses the base multiplier")
	game.campaign.run.modifiers["run_v3"] = true
	# kept artifact with v3 numbers
	t.check(is_equal_approx(float(game.artifacts.param("R02", "status_duration_mult", 1.0)), 1.5), "v3: R02 lasts x1.5", str(game.artifacts.param("R02", "status_duration_mult", 1.0)))
	game.artifacts._ids.erase("R02")
	# v3 offers: 3 distinct pool ids
	var offer: Array = V3A.roll(game, "camp", 3)
	t.check(offer.size() == 3 and offer.all(func(id): return id in V3A.pool()), "champion offer: 3 pool ids", str(offer))
	var uniq := {}
	for id in offer: uniq[id] = true
	t.check(uniq.size() == 3, "offers are distinct", str(offer))
	var boss_offer: Array = V3A.roll(game, "fortress", 3)
	t.check(boss_offer.all(func(id): return V3A.rarity(str(id), str(cat[id].rarity)) != "common"), "warlord offers never common", str(boss_offer))
	# mods from owned artifacts
	t.check(game.artifacts.add("V3_BOUNCE_MASTER"), "add a v3 artifact", "")
	t.check(game.mods != null and game.mods.any("chain_bounces"), "owned artifact feeds build mods", "")
	t.check(game.artifacts.add("V3_MASTER_GRAFTER") and is_equal_approx(V3A.fee_mult(game), 0.7), "Usta Aşıcı: fees x0.7", str(V3A.fee_mult(game)))
	# target-state hook
	t.check(game.artifacts.add("V3_BLIND_AIM"), "add Kör Nişan", "")
	game._spawn("normal")
	var e = game.enemies.back()
	e.navigation = null
	var plain: float = V3A.hit_mult(game.combat, e, {"tower": -1}, "fire")
	e.st["blind|test"] = {"left": 2.0}
	var blinded: float = V3A.hit_mult(game.combat, e, {"tower": -1}, "fire")
	t.check(is_equal_approx(blinded, plain * 1.25), "Kör Nişan: blinded x1.25", "%f %f" % [plain, blinded])
	for id in ["V3_BOUNCE_MASTER", "V3_MASTER_GRAFTER", "V3_BLIND_AIM"]: game.artifacts.remove(id)
	game.campaign.run.modifiers.erase("run_v3")
	t.finish()
