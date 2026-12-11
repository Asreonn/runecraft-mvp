extends RefCounted
## Replayable tree purchases and the same spender for earned campaign points.
const Account := preload("res://scripts/meta/account.gd")
const Trees := preload("res://scripts/meta/tree_engine.gd")
const Progression := preload("res://scripts/meta/progression.gd")
const Unlocks := preload("res://scripts/unlocks.gd")
const STATES := "res://tools/progression/account_states.json"
const DIRECTIONS := {
	"families": {"grace": ["GR_poison", "GR_wind", "GR_light", "GR_blood", "GR_mana", "GR_G4", "runes"], "spec": ["dot", "chain"]},
	"grades": {"grace": ["GR_poison", "GR_G4", "GR_G5", "GT_piercer", "GT_B4", "GT_B5", "GR_D2", "GR_D3"], "spec": ["towers", "graft"]},
	"bodies": {"grace": ["GT_piercer", "GT_rhythm", "GT_trapper", "GT_current", "GT_LEG", "GT_B4", "GT_B5", "towers"], "spec": ["ST1", "ST2", "ST3", "ST6", "ST7", "crit"]},
	"supporters": {"grace": ["GT_support_core", "GT_support_pulse", "GT_support_horizon", "GT_support_weaver", "GT_support_", "towers"], "spec": ["ST1", "ST2", "ST3", "ST11", "ST12", "control"]},
	"artifacts": {"grace": ["GA_rare", "GA_combat", "GA_epic", "GA_legendary", "GM_relic_dealer", "GA_slot7", "GA_slot8", "artifacts"], "spec": ["artifacts", "crit"]},
	"economy": {"grace": ["GR_mana", "GT_harvest", "GM_tower_architect", "GM_host1", "GM_host2", "GF_reroll", "merchants"], "spec": ["mana", "merchant"]},
	"balanced": {"grace": ["GR_poison", "GT_piercer", "GR_D2", "GA_rare", "GT_support_core", "GR_G4", "GA_combat", "GR_mana"], "spec": ["ST1", "SD1", "SN1", "SC1", "SE1", "ST2", "SZ1", "SG1"]},
	"mechanics": {"grace": ["GR_D2", "GR_D3", "GR_poison", "GR_blood", "GF_targeting", "GR_G4", "GR_G5", "GA_graft"], "spec": ["graft", "chain", "control"]},
}
const LEVELS := {
	"fresh": [0, 0],
	"early": [4, 3],
	"developing": [12, 9],
	"intermediate": [25, 20],
	"advanced": [46, 38],
	"fully_developed": [84, 60],
}


static func spend(account, direction: String, reserve_grace := true) -> Dictionary:
	var plan: Dictionary = DIRECTIONS[direction]
	var save_for_grades: Array = ["GR_G4", "GR_G5", "GT_B4", "GT_B5"] if direction == "grades" and reserve_grace else []
	return {"grace": _buy(account, "grace", plan.grace, save_for_grades), "spec": _buy(account, "spec", plan.spec)}


static func _buy(account, tree: String, priority: Array, save_for: Array = []) -> Array:
	var nodes := Trees.nodes(tree).duplicate()
	nodes.sort_custom(func(a, b): return _rank(a, priority) < _rank(b, priority))
	var bought: Array = []
	while true:
		var changed := false
		for n in nodes:
			var id := str(n.id)
			var result := Trees.grace_purchase(account, id) if tree == "grace" else Trees.allocate(account, "", id)
			if id in save_for and result.reason == "st3_err_points":
				return bought
			if result.ok:
				bought.append(id)
				changed = true
				# Revisit high-priority nodes immediately after their prerequisite opens.
				break
		if not changed:
			return bought
	return bought


static func _rank(n: Dictionary, priority: Array) -> int:
	for i in priority.size():
		var key := str(priority[i])
		if key == str(n.id) or key == str(n.branch) or (key.ends_with("_") and str(n.id).begins_with(key)):
			return i
	return priority.size()


static func fixtures() -> Dictionary:
	var out := {}
	for level in LEVELS:
		var budget: Array = LEVELS[level]
		var xp := 0
		for lv in range(1, int(budget[0]) + 1):
			xp += Progression.xp_to_next(lv)
		for direction in DIRECTIONS:
			var entry := {"level": level, "direction": direction, "xp": xp, "hrp": budget[1], "stats": {}}
			# Explicit fixture history for achievement gates. Campaign mode never uses this history.
			if level in ["developing", "intermediate", "advanced", "fully_developed"]:
				entry.stats = {
					"families_used_in_combat": ["fire", "ice", "electric", "poison"],
					"bodies_used_in_combat": ["hunter", "ricochet", "prism", "sentinel", "piercer"],
					"cross_family_crafts": 1,
					"camp_bosses_defeated": 3 if level == "developing" else 8,
				}
			var account = Account.memory()
			_credit_fixture(account, entry)
			entry["purchases"] = spend(account, direction, false)
			out[level + "/" + direction] = entry
	return {"schema": 1, "states": out}


static func _credit_fixture(account, entry: Dictionary) -> void:
	if int(entry.xp) > 0:
		Progression.settle(account, "fixture-history", int(entry.xp), "abandoned")
	if int(entry.hrp) > 0:
		account.earn("fixture-history", int(entry.hrp), "controlled_account_fixture")
	for id in entry.stats:
		if entry.stats[id] is Array:
			account.stat_add(id, entry.stats[id])
		else:
			account.stat_count(id, int(entry.stats[id]))


static func replay(account, entry: Dictionary) -> bool:
	if Progression.total_kills(account) != 0 or account.earned() != 0 or Trees.grace_spent(account) != 0:
		return false
	_credit_fixture(account, entry)
	for id in entry.purchases.grace:
		if not Trees.grace_purchase(account, str(id)).ok:
			return false
	for id in entry.purchases.spec:
		if not Trees.allocate(account, "", str(id)).ok:
			return false
	return Trees.spec_errors(account, Trees.spec_ids(account.selected_profile())).is_empty()


static func snapshot(account) -> Dictionary:
	var unlocks = Unlocks.from_account(account)
	var families: Array = unlocks.filter("rune", Trees.all_runes())
	families.sort()
	var ids := Trees.spec_ids(account.selected_profile())
	return {
		"xp": Progression.total_kills(account), "level": Progression.level(account),
		"grace_earned": Progression.points_earned(account), "grace_spent": Trees.grace_spent(account),
		"hrp_earned": account.earned(), "spec_budget": Trees.spec_budget(account),
		"spec_allocated": Trees.spec_used(ids), "spec_nodes": ids,
		"grace_nodes": Trees.grace_owned(account).keys(), "rune_families": families,
		"rune_grade_cap": unlocks.rune_grade_cap(), "body_grade_cap": unlocks.body_grade_cap(),
		"graft_depth_cap": unlocks.graft_depth_limit(),
	}
