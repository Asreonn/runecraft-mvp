extends SceneTree
## Real shop, combine, graft, socket and seeded tower rolls; no resource grants or castle immunity.
## Run with --world classic --seed 3 --investments 0..3 --out /absolute/file.json.
## Fixed 50 ms game steps, speed=1. Headless acceleration changes wall time only.
const Towers = preload("res://scripts/towers.gd")
## Explicit controlled comparison retains the historical classic horizon, outside runtime rules.
class EconomyCamps extends "res://scripts/enemy_camps.gd":
	func last_wave() -> int: return 1000
	func reserve_start(id: int, n: int) -> int:
		return ((maxi(1, n) - 1) / WAVES_PER_CAMP) * WAVES_PER_CAMP + 1

var game
var economy_reference: bool = false
var explore: bool = false
var overrides: Dictionary = {}
var bot_seed := 3
var mana_mode := "root"
var root_indices := [0,4,8]
var passive_income := 0.0
var early_income := 0.0
var income_start := {"passive":0.0,"early":0.0,"kill":0.0,"clear":0.0,"rune":0.0,"residual":0.0}
var runtime_hashes: Dictionary = {}
var spec_hash := ""
var towers_hash := ""
var buy_passives := false
var failed := false
var investments := 0
var bought: Array = []
var actions: Array = []
var rows: Array = []
var out := ""
var spent := 0.0
var stone_spent := 0
var damage_start := 0.0
var opening_wallet: Dictionary = {}
var mana_start := 0.0
var rune_start := 0.0
var spending_start := 0.0
var stones_start := 0
var stone_spending_start := 0
var time_start := 0.0
var kills_start := 0.0
var leaks_start := 0.0
var waiting := false
var max_waves := 25
var class_order := ["volley", "sharpshooter", "volley", "volley", "sharpshooter", "volley", "sharpshooter", "sharpshooter", "volley", "volley", "sharpshooter", "sharpshooter"]
var build_order := ["electric", "fire", "ice", "poison", "electric", "water", "light", "hive", "electric", "ice", "fire", "volcano"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var values := ["--investments", "--out", "--waves", "--seed", "--world", "--passive-price", "--g1-price", "--graft-base", "--graft-growth", "--mana-mode"]
	var i := 0
	while i < args.size():
		var key: String = args[i]
		if key == "--economy-reference": economy_reference = true
		elif key == "--explore": explore = true
		elif key == "--wait": waiting = true
		elif key == "--early": waiting = false
		elif key == "--passives": buy_passives = true
		elif key in values:
			if i+1 >= args.size():
				_require(false,"missing value: "+key)
				return
			var value: String = args[i+1]
			if key not in ["--out", "--world", "--mana-mode"] and not value.is_valid_float():
				_require(false,"invalid number: "+key)
				return
			match key:
				"--mana-mode": mana_mode = value
				"--investments": investments = int(value)
				"--out": out = value
				"--waves": max_waves = int(value)
				"--seed": bot_seed = int(value)
				"--passive-price": overrides["passive_pack_stones"] = int(value)
				"--g1-price": overrides["g1_price"] = int(value)
				"--graft-base": overrides["graft_base"] = float(value)
				"--graft-growth": overrides["graft_growth"] = float(value)
			i += 1
		else:
			_require(false,"unknown option: "+key)
			return
		i += 1
	if buy_passives or overrides.has("passive_pack_stones"):
		_require(false, "passive packs were retired by VN3-2b")
		return
	if investments < 0 or investments > 3 or max_waves < 1 or max_waves > 25:
		_require(false,"invalid arguments")
		return
	if mana_mode not in ["graft", "root", "hybrid"]:
		_require(false,"invalid mana mode")
		return
	if mana_mode in ["root", "hybrid"]:
		for n in (investments if mana_mode == "root" else mini(1,investments)):
			build_order[root_indices[n]] = "mana"
			class_order[root_indices[n]] = "volley"
	for value in overrides.values():
		if float(value) <= 0:
			_require(false,"override must be positive")
			return
	_run.call_deferred()

func _run() -> void:
	for path in ["res://scripts/game.gd", "res://scripts/economy.gd", "res://scripts/combat.gd", "res://scripts/tower.gd", "res://scripts/rune_lib.gd", "res://scripts/enemy.gd", "res://scripts/rune_store.gd", "res://scripts/towers.gd", "res://tools/econ_bot.gd", "res://tools/econ_bot_game.gd"]:
		runtime_hashes[path] = FileAccess.get_sha256(path)
	spec_hash = FileAccess.get_sha256("res://data/rune_mechanics_v1.json")
	towers_hash = FileAccess.get_sha256("res://data/towers_v1.json")
	seed(bot_seed)
	game = _create_game()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.vfx.set_process(false)
	game.set_process_unhandled_input(false)
	game.speed = 1.0
	if overrides.has("g1_price"): game.spec.economy.rune_buy_g1_mana.default = overrides.g1_price
	if overrides.has("graft_base"): game.spec.economy.graft_fee["base_mana"] = overrides.graft_base
	if overrides.has("graft_growth"): game.spec.economy.graft_fee["growth"] = overrides.graft_growth
	game.rl.spec.economy = game.spec.economy.duplicate(true)
	if economy_reference:
		for section in ["per_wave", "per_camp", "per_map"]:
			for axis in game.campaign.cfg.ramp[section]: game.campaign.cfg.ramp[section][axis] = 1.0
		game.campaign.cfg.ramp.boss = {"hp": 1.0, "escort": 1.0}
		for node in game.camps.nodes: node.free()
		game.camps = EconomyCamps.new(game)
	_require(not explore or game.world_rt != null, "exploration requires large world")
	if failed or not _capture_opening_wallet(): return
	var frames := 0
	while game.wave_state not in ["lost", "travel"]:
		if not _resolve_camp_decisions(): return
		if game.wave_state == "travel": break
		if frames % 10 == 0:
			_shop()
			if failed: return
			for tower in game.towers:
				if tower.rune == null:
					push_error("BOT_INVALID_PURCHASE")
					quit(2)
					return
		if game.wave_state == "build":
			if game.wave > rows.size():
				_snapshot(false)
				if game.wave >= max_waves: break
			if not waiting:
				var wallet_before: float = game.mana
				_explore_order()
				game.start_wave()
				early_income += game.mana-wallet_before
		var dt: float = 0.05 * game.time_mult()
		passive_income += (0.0 if not game.passive_mana() else 1.0) * game.effective_mana_regen() * (minf(dt,maxf(0.0,game.countdown)) if game.wave_state == "build" else dt)
		game._process(0.05)
		game.vfx._process(0.05)
		frames += 1
		if frames % 100 == 0:
			await process_frame # allow real deferred frees/tweens, never feeds simulation time
		if game.now > 12000.0:
			push_error("BOT_TIMEOUT")
			quit(2)
			return
	if failed: return
	if game.wave_state == "lost" or (game.wave_state == "travel" and game.wave > rows.size()):
		_snapshot(game.wave_state == "lost")
	var result := {"seed":game.seed_value,"world":game.world_kind,"dt":0.05,"investments":investments,"wait":waiting,
		"runtime_script_sha256":runtime_hashes,"mana_mode":mana_mode,"root_indices":root_indices,"effective_spec_sha256":JSON.stringify(game.spec).sha256_text(),"overrides":overrides,"effective_economy":game.spec.economy,"effective_towers":Towers.data(),"scale":game.spec.get("scale",{}),"build_order":build_order,"class_order":class_order,"passive_purchases_enabled":buy_passives,
		"economy_reference":economy_reference,"exploring":explore,"exploration_spent":_exploration_spent(),"map_index":game.campaign.run.map_index,
		"start_mana":opening_wallet.mana,"start_stones":opening_wallet.stones,"start_hp":opening_wallet.hp,"lost_wave":game.wave if game.wave_state == "lost" else null,
		"purchases":actions,"mana_investments":bought,"waves":rows,"snapshots":rows.filter(func(r): return int(r.wave) in [5,10,15,20,25]),"towers_sha256":towers_hash,"spec_sha256":spec_hash}
	if out != "":
		var f := FileAccess.open(out,FileAccess.WRITE)
		if f == null:
			_require(false,"cannot write result: "+out)
			return
		f.store_string(JSON.stringify(result,"  "))
	print("BOT_RESULT investments=%d completed=%d lost=%s gross=%.2f spending=%.2f hp=%d" % [investments,rows.size() - (1 if game.wave_state == "lost" else 0),str(result.lost_wave),game.mana+spent+_exploration_spent()-float(opening_wallet.mana),spent,game.castle_hp])
	root.remove_child(game)
	game.combat.minis.combat = null
	game.free()
	await process_frame
	quit()

## Research subclasses can select a historical scheduler without changing purchase policy.
func _create_game() -> Node:
	return preload("res://tools/econ_bot_game.gd").new()

func _capture_opening_wallet() -> bool:
	var expected: Dictionary = game.spec.economy.start
	_require(not game.sandbox and game.wave == 0 and game.wave_state == "build" and
		game.mana == float(expected.mana) and game.stones == int(expected.mana_stone) and
		game.castle_hp == int(expected.castle_hp), "expected a fresh run with the spec wallet")
	if failed: return false
	opening_wallet = {"mana": game.mana, "stones": game.stones, "hp": game.castle_hp}
	mana_start = game.mana
	stones_start = game.stones
	return true

## Historically these policies measured defence without relic buffs. Use the native
## Leave action, and answer the required territory reveal so camp progression can continue.
func _resolve_camp_decisions() -> bool:
	for step in 8:
		if not game.structures.is_open(): return true
		var view: Dictionary = game.structures.decision_view()
		var resolved: bool = game.structures.cancel() if view.get("cancel", false) else game.structures.choose(int(view.get("default_option", 0)))
		if not resolved: break
	_require(not game.structures.is_open(), "could not resolve the current camp decision")
	return not failed

func _idx(rid: String, grade: int) -> int:
	for i in game.inventory.size():
		var n = game.inventory[i]
		if n != null and n.get("rune", "") == rid and int(n.grade) == grade and n.grafts.is_empty(): return i
	return -1

func _quote(rid: String, grade: int) -> float:
	var k := float(game.economy.rune_buys.get(rid,0.0))
	var price := 0.0
	var shop: Dictionary = game.spec.economy.shop
	var base := float(game.spec.economy.rune_buy_g1_mana[game.spec.runes[rid].buy])
	for i in int(pow(2,grade-1)):
		price += roundi(base * minf(pow(float(shop.rune_price_growth),k+i),float(shop.rune_price_max_mult)))
	for g in range(1,grade):
		price += game.combine_fee(g) * int(pow(2,grade-g-1))
	return price

func _make(rid: String, grade: int) -> int:
	if grade == 1:
		_require(game.buy_rune(rid))
		return _idx(rid,1)
	var a := _make(rid,grade-1)
	var b := _make(rid,grade-1)
	# _idx would find a again; recursive result uses newly allocated slot below.
	if a == b:
		for i in game.inventory.size():
			if i != a and game.inventory[i] != null and game.inventory[i].get("rune","") == rid and int(game.inventory[i].grade) == grade-1:
				b=i
				break
	_require(a != b and game.combine(a,b))
	return a

func _record(kind: String, before: float, stones_before: int, detail: String) -> void:
	spent += before - game.mana
	stone_spent += stones_before - game.stones
	actions.append({"wave":game.wave,"time":game.now,"kind":kind,"detail":detail,"mana":before-game.mana,"stones":stones_before-game.stones})

func _spot(mana_position := -1) -> Variant:
	var best = null
	var score_best := -1e9
	var cells: Array = game.wb.buildable.keys()
	cells.sort_custom(func(a,b): return a.y < b.y if a.y != b.y else a.x < b.x)
	for c in cells:
		if not game.can_place(c): continue
		var score := 0.0
		var reach: float = game.build_range(c)
		for i in game.map.path.size():
			var d: float = Vector2(c).distance_to(Vector2(game.map.path[i]))
			if d <= reach:
				var weight: float = 1.0 + 0.5 * (1.0-float(i)/game.map.path.size())
				if mana_position >= 0:
					var target := 0.15
					weight *= 4.0 if absf(float(i)/game.map.path.size()-target) < 0.15 else 0.1
				score += weight
		# Spread a little without sacrificing shared control/chain coverage.
		for t in game.towers:
			if Vector2(c).distance_to(Vector2(t.cell)) < 2.0: score -= 1.0
			if mana_position >= 0 and t.rune != null and t.rune.rune == "mana" and Vector2(c).distance_to(Vector2(t.cell)) < 4.0: score -= 15.0
		if score > score_best:
			score_best=score
			best=c
	return best

func _shop() -> void:
	if game.has_method("can_act") and not game.can_act("shop"): return      # Gameplay V2 D3: combat is read-only
	# Six affordable defenders first. Upgrade every defender before adding more.
	for step in 30:
		var n: int = game.towers.size()
		var goal := 6 if game.wave < 8 else (9 if game.wave < 13 else 12)
		if n < goal:
			var rid: String = build_order[n]
			var cost := _quote(rid,1)
			if game.mana < cost or game.stones < game.tower_cost(): return
			game.chosen_class = class_order[n]
			var c = _spot(root_indices.find(n) if mana_mode in ["root", "hybrid"] and rid == "mana" else -1)
			if c == null: return
			var before: float = game.mana
			var stones_before: int = game.stones
			_require(game.try_build(c))
			var i := _make(rid,1)
			_require(game.socket(game.towers.back(),i))
			_record("tower",before,stones_before,rid+"1")
			if mana_mode in ["root", "hybrid"] and rid == "mana": _root_investment(game.towers.back(),before-game.mana)
			continue
		# Install real G5 Mana grafts after six G2 defenders, one per distinct tower.
		var min_grade := 5
		for t in game.towers: min_grade=mini(min_grade,int(t.rune.grade))
		if mana_mode in ["graft", "hybrid"] and bought.size() < investments and min_grade >= (3 if mana_mode == "hybrid" and bought.size() >= 2 else 2):
			var host_index: int = ([0,4,3][bought.size()] if mana_mode == "hybrid" else bought.size())
			var price := _quote("mana",5) + roundi(game.rl.graft_fee(game.rl.node_size(game.towers[host_index].rune)+1))
			if game.mana >= price:
				var host = game.towers[host_index]
				var host_rid: String = host.rune.rune
				var before: float = game.mana
				var donor := _make("mana",5)
				_require(game.unsocket(host))
				var host_i := -1
				# unsocket clears host.rune; locate by root id (no same-id loose runes remain).
				if host_i < 0:
					for i in game.inventory.size():
						if i != donor and game.inventory[i] != null and game.inventory[i].get("rune","") == host_rid: host_i=i; break
				_require(host_i>=0 and game.craft_set_base(host_i))
				var ability: String = game.spec.runes[game.craft.base.rune].abilities[0].id
				_require(game.craft_add(ability,donor))
				_require(game.do_craft() and game.socket_output(host))
				var src: String = game.combat.mana_node_key(host.tid,"root."+ability+".0.siphon")
				bought.append({"wave":game.wave,"time":game.now,"cost":before-game.mana,"tower":host.tid,"grade":5,"source":src,"source_income_at_purchase":game.economy.source_income.duplicate(true),"income_at_purchase":game.economy.total_rune_income,"payback_wave":null,"src":src})
				_record("mana_graft",before,game.stones,"mana5 on tower "+str(host.tid))
				continue
			# Save for the investment while maintaining a combat reserve at low HP.
			if game.castle_hp >= 12: return
		if min_grade >= 3 and _buy_chain(): continue
		var weakest = null
		for t in game.towers:
			if int(t.rune.grade) < 5 and (weakest == null or int(t.rune.grade) < int(weakest.rune.grade)): weakest=t
		if weakest == null: return
		var g: int = weakest.rune.grade
		var rid: String = weakest.rune.rune
		var price: float = _quote(rid,g)+game.combine_fee(g)
		if game.mana < price: return
		var before: float = game.mana
		var donor := _make(rid,g)
		_require(game.unsocket(weakest))
		var host_i := -1
		for i in game.inventory.size():
			if i != donor and game.inventory[i] != null and game.inventory[i].get("rune","") == rid and int(game.inventory[i].grade) == g: host_i=i; break
		_require(host_i>=0 and game.combine(host_i,donor) and game.socket(weakest,host_i))
		_record("upgrade",before,game.stones,rid+str(g+1))
		if mana_mode in ["root", "hybrid"] and rid == "mana": _root_investment(weakest,before-game.mana)

func _snapshot(lost: bool) -> void:
	var gross: float = game.mana-mana_start+spent-spending_start
	var setup: Array = []
	for t in game.towers:
		setup.append({"id":t.tid,"cell":[t.cell.x,t.cell.y],"class":t.tower_class,"rarity":t.rarity,"recipe":game.rl.canonical(t.rune),"real_dps_recent":game.tower_dps(t)})
	for inv in bought:
		# Attribution by tower is exact: one Mana node per investing tower, no harvest purchases.
		var income := 0.0
		var by_source: Dictionary = {}
		for src in game.economy.source_income:
			if str(src).begins_with(str(inv.tower)+"|"):
				var earned: float = float(game.economy.source_income[src])-float(inv.source_income_at_purchase.get(src,0.0))
				by_source[src] = earned
				income += earned
		inv["earned_by_source"]=by_source
		inv["earned"]=income
		inv["unrecovered_cost"]=maxf(0.0,float(inv.cost)-income)
		if inv.payback_wave == null and income >= float(inv.cost): inv.payback_wave=game.wave
		if inv.has("payments"):
			for payment in inv.payments:
				if payment.payback_wave == null and income >= float(payment.cumulative_cost): payment.payback_wave=game.wave
			if inv.first_break_even_wave == null and income >= float(inv.payments[0].cumulative_cost): inv.first_break_even_wave=game.wave
			inv.final_upgrade_payback_wave = inv.payback_wave
	var sources := {"passive":passive_income,"early":early_income,"kill":game.kill_income,"clear":game.wave_clear_income,"rune":game.economy.total_rune_income}
	sources["residual"] = game.mana+spent+_exploration_spent()-float(opening_wallet.mana)-passive_income-early_income-float(sources.kill)-float(sources.clear)-game.economy.total_rune_income
	var delta_sources: Dictionary = {}
	for source in sources: delta_sources[source] = float(sources[source])-float(income_start[source])
	var row := {"cumulative_elapsed":game.now,"income_sources":delta_sources,"cumulative_income_sources":sources,"wave":game.wave,"lost":lost,"gross_mana":gross,"cumulative_gross":game.mana+spent+_exploration_spent()-float(opening_wallet.mana),"net_mana":game.mana-mana_start,
		"exploration_spent":_exploration_spent(),"wallet":game.mana,"spending":spent-spending_start,"cumulative_spending":spent,"rune_income":game.economy.total_rune_income-rune_start,
		"cumulative_rune_income":game.economy.total_rune_income,"stones":game.stones,"stones_gained":game.stones-stones_start+stone_spent-stone_spending_start,
		"stone_spending":stone_spent-stone_spending_start,"hp":game.castle_hp,"kills":float(game.combat.stats.get("kill",0))-kills_start,
		"leaks":float(game.combat.stats.get("leak",0))-leaks_start,"real_damage":game.combat.damage_real-damage_start,
		"real_dps":(game.combat.damage_real-damage_start)/maxf(0.05,game.now-time_start),"duration":game.now-time_start,"setup":setup}
	income_start = sources.duplicate(true)
	rows.append(row)
	print("BOT_WAVE "+JSON.stringify(row))
	mana_start=game.mana; spending_start=spent; damage_start=game.combat.damage_real; rune_start=game.economy.total_rune_income
	stones_start=game.stones; stone_spending_start=stone_spent;time_start=game.now
	kills_start=float(game.combat.stats.get("kill",0));leaks_start=float(game.combat.stats.get("leak",0))

func _buy_chain() -> bool:
	# After all G5 bodies, add paid Electric G3 chain grafts to root attack abilities.
	var target = null
	for t in game.towers:
		if not t.has_meta("chain_bought"):
			target=t
			break
	if target == null: return false
	var count: int = game.rl.node_size(target.rune)
	var fee: int = roundi(game.rl.graft_fee(count+1))
	if game.mana < _quote("electric",3)+fee: return false
	var before: float = game.mana
	var host_node = target.rune
	var donor := _make("electric",3)
	var host_i: int = game.inventory.find(null)
	_require(game.unsocket(target))
	_require(host_i>=0 and game.craft_set_base(host_i))
	var ability: String = game.spec.runes[host_node.rune].abilities[0].id
	_require(game.craft_add(ability,donor) and game.do_craft() and game.socket_output(target))
	target.set_meta("chain_bought",true)
	_record("chain_graft",before,game.stones,"electric3 on "+str(target.tid))
	return true


func _require(ok: bool, detail := "purchase failed") -> void:
	# A real call, never an assert: release builds must execute all transactions.
	if ok: return
	failed = true
	push_error("BOT_INVALID_PURCHASE: " + detail)
	quit(2)


func _root_investment(t, cost: float) -> void:
	var inv = null
	for record in bought:
		if int(record.tower) == int(t.tid): inv = record
	if inv == null:
		inv = {"wave":game.wave,"time":game.now,"cost":0.0,"tower":t.tid,"grade":int(t.rune.grade),"income_at_purchase":game.economy.total_rune_income,"source_income_at_purchase":game.economy.source_income.duplicate(true),"source":"tower:"+str(t.tid),"payback_wave":null,"first_break_even_wave":null,"final_upgrade_payback_wave":null,"tower_stone_cost":int(t.get_meta("paid",0)),"payments":[]}
		bought.append(inv)
	inv.cost += cost
	inv.grade = int(t.rune.grade)
	var earned := 0.0
	for src in game.economy.source_income:
		if str(src).begins_with(str(t.tid)+"|"):
			earned += float(game.economy.source_income[src])-float(inv.source_income_at_purchase.get(src,0.0))
	inv.payments.append({"wave":game.wave,"time":game.now,"cost":cost,"cumulative_cost":inv.cost,"earned_at_payment":earned,"payback_wave":game.wave if earned >= float(inv.cost) else null,"grade":int(t.rune.grade)})
	inv.payback_wave = game.wave if earned >= float(inv.cost) else null
	inv.final_upgrade_payback_wave = inv.payback_wave
	inv["total_mana_cost"] = inv.cost


func _exploration_spent() -> float:
	return float(game.world_rt.probe.mana_spent) if game.world_rt != null else 0.0

## Reference exploring policy: at most twelve tiles toward a not-yet-reached camp/POI per wave.
func _explore_order() -> void:
	if explore: preload("res://tools/exploration_policy.gd").order(game)
