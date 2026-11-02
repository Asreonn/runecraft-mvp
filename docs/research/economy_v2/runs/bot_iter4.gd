extends SceneTree
## Real shop, combine, graft, socket and seeded tower rolls; no resource grants or castle immunity.
## Run with --world classic --seed 3 --investments 0..3 --out /absolute/file.json.
## Fixed 50 ms game steps, speed=1. Headless acceleration changes wall time only.
var game
var investments := 0
var bought: Array = []
var actions: Array = []
var rows: Array = []
var out := ""
var spent := 0.0
var stone_spent := 0
var damage_start := 0.0
var mana_start := 80.0
var rune_start := 0.0
var spending_start := 0.0
var stones_start := 6
var stone_spending_start := 0
var time_start := 0.0
var kills_start := 0.0
var leaks_start := 0.0
var waiting := false
var max_waves := 25
var build_order := ["electric", "fire", "ice", "poison", "electric", "water", "light", "hive", "electric", "ice", "fire", "volcano"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--investments": investments = int(args[i+1])
		if args[i] == "--out": out = args[i+1]
		if args[i] == "--wait": waiting = true
		if args[i] == "--waves": max_waves = int(args[i+1])
	_run.call_deferred()

func _run() -> void:
	seed(3)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.vfx.set_process(false)
	game.set_process_unhandled_input(false)
	game.speed = 1.0
	assert(game.world_kind == "classic", "Bot requires --world classic")
	assert(game.mana == 80.0 and game.stones == 6 and game.castle_hp == 20 and not game.sandbox)
	var frames := 0
	while game.wave_state != "lost":
		if frames % 10 == 0:
			_shop()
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
				game.start_wave()
		game._process(0.05)
		game.vfx._process(0.05)
		frames += 1
		if frames % 100 == 0:
			await process_frame # allow real deferred frees/tweens, never feeds simulation time
		if game.now > 12000.0:
			push_error("BOT_TIMEOUT")
			quit(2)
			return
	if game.wave_state == "lost": _snapshot(true)
	var result := {"seed":game.seed_value,"world":game.world_kind,"dt":0.05,"investments":investments,"wait":waiting,
		"start_mana":80,"start_stones":6,"start_hp":20,"lost_wave":game.wave if game.wave_state == "lost" else null,
		"purchases":actions,"mana_investments":bought,"waves":rows,"spec_sha256":FileAccess.get_sha256("res://data/rune_mechanics_v1.json")}
	if out != "":
		var f := FileAccess.open(out,FileAccess.WRITE)
		f.store_string(JSON.stringify(result,"  "))
	print("BOT_RESULT investments=%d completed=%d lost=%s gross=%.2f spending=%.2f hp=%d" % [investments,rows.size() - (1 if game.wave_state == "lost" else 0),str(result.lost_wave),80.0+game.mana+spent-80.0,spent,game.castle_hp])
	root.remove_child(game)
	game.combat.minis.combat = null
	game.free()
	await process_frame
	quit()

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
		assert(game.buy_rune(rid))
		return _idx(rid,1)
	var a := _make(rid,grade-1)
	var b := _make(rid,grade-1)
	# _idx would find a again; recursive result uses newly allocated slot below.
	if a == b:
		for i in game.inventory.size():
			if i != a and game.inventory[i] != null and game.inventory[i].get("rune","") == rid and int(game.inventory[i].grade) == grade-1:
				b=i
				break
	assert(a != b and game.combine(a,b))
	return a

func _record(kind: String, before: float, stones_before: int, detail: String) -> void:
	spent += before - game.mana
	stone_spent += stones_before - game.stones
	actions.append({"wave":game.wave,"time":game.now,"kind":kind,"detail":detail,"mana":before-game.mana,"stones":stones_before-game.stones})

func _spot() -> Variant:
	var best = null
	var score_best := -1e9
	var cells: Array = game.wb.buildable.keys()
	cells.sort_custom(func(a,b): return a.y < b.y if a.y != b.y else a.x < b.x)
	for c in cells:
		var score := 0.0
		var reach: float = game.build_range(c)
		for i in game.map.path.size():
			var d: float = Vector2(c).distance_to(Vector2(game.map.path[i]))
			if d <= reach:
				score += 1.0 + 0.5 * (1.0-float(i)/game.map.path.size())
		# Spread a little without sacrificing shared control/chain coverage.
		for t in game.towers:
			if Vector2(c).distance_to(Vector2(t.cell)) < 2.0: score -= 1.0
		if score > score_best:
			score_best=score
			best=c
	return best

func _shop() -> void:
	# Six affordable defenders first. Upgrade every defender before adding more.
	for step in 30:
		var n: int = game.towers.size()
		var goal := 6 if game.wave < 8 else (9 if game.wave < 13 else 12)
		if n < goal:
			var rid: String = build_order[n]
			var cost := _quote(rid,1)
			if game.mana < cost or game.stones < game.tower_cost(): return
			var c = _spot()
			if c == null: return
			var before: float = game.mana
			var stones_before: int = game.stones
			game.chosen_class = "sharpshooter"
			assert(game.try_build(c))
			var i := _make(rid,1)
			assert(game.socket(game.towers.back(),i))
			_record("tower",before,stones_before,rid+"1")
			continue
		# Install real G5 Mana grafts after six G2 defenders, one per distinct tower.
		var min_grade := 5
		for t in game.towers: min_grade=mini(min_grade,int(t.rune.grade))
		if bought.size() < investments and min_grade >= 2:
			var price := _quote("mana",5) + 20.0
			if game.mana >= price:
				var host = game.towers[bought.size()]
				var before: float = game.mana
				var donor := _make("mana",5)
				assert(game.unsocket(host))
				var host_i := -1
				# unsocket clears host.rune; locate by root id (no same-id loose runes remain).
				if host_i < 0:
					for i in game.inventory.size():
						if i != donor and game.inventory[i] != null and game.inventory[i].get("rune","") == build_order[bought.size()]: host_i=i; break
				assert(host_i>=0 and game.craft_set_base(host_i))
				var ability: String = game.spec.runes[game.craft.base.rune].abilities[0].id
				assert(game.craft_add(ability,donor))
				assert(game.do_craft() and game.socket_output(host))
				var src: String = game.combat.mana_node_key(host.tid,"root."+ability+".0.siphon")
				bought.append({"wave":game.wave,"time":game.now,"cost":before-game.mana,"tower":host.tid,"income_at_purchase":game.economy.total_rune_income,"payback_wave":null,"src":src})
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
		assert(game.unsocket(weakest))
		var host_i := -1
		for i in game.inventory.size():
			if i != donor and game.inventory[i] != null and game.inventory[i].get("rune","") == rid and int(game.inventory[i].grade) == g: host_i=i; break
		assert(host_i>=0 and game.combine(host_i,donor) and game.socket(weakest,host_i))
		_record("upgrade",before,game.stones,rid+str(g+1))

func _snapshot(lost: bool) -> void:
	var gross: float = game.mana-mana_start+spent-spending_start
	var setup: Array = []
	for t in game.towers:
		setup.append({"id":t.tid,"cell":[t.cell.x,t.cell.y],"class":t.tower_class,"rarity":t.rarity,"recipe":game.rl.canonical(t.rune),"real_dps_recent":game.tower_dps(t)})
	for inv in bought:
		# Attribution by tower is exact: one Mana node per investing tower, no harvest purchases.
		var income := 0.0
		for src in game.economy.source_income:
			if str(src).begins_with(str(inv.tower)+"|"): income+=float(game.economy.source_income[src])
		inv["earned"]=income
		if inv.payback_wave == null and income >= float(inv.cost): inv.payback_wave=game.wave
	var row := {"wave":game.wave,"lost":lost,"gross_mana":gross,"cumulative_gross":game.mana+spent,"net_mana":game.mana-mana_start,
		"wallet":game.mana,"spending":spent-spending_start,"cumulative_spending":spent,"rune_income":game.economy.total_rune_income-rune_start,
		"cumulative_rune_income":game.economy.total_rune_income,"stones":game.stones,"stones_gained":game.stones-stones_start+stone_spent-stone_spending_start,
		"stone_spending":stone_spent-stone_spending_start,"hp":game.castle_hp,"kills":float(game.combat.stats.get("kill",0))-kills_start,
		"leaks":float(game.combat.stats.get("leak",0))-leaks_start,"real_damage":game.combat.damage_real-damage_start,
		"real_dps":(game.combat.damage_real-damage_start)/maxf(0.05,game.now-time_start),"duration":game.now-time_start,"setup":setup}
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
	var fee: int = roundi(20.0*pow(1.3,count-1))
	if game.mana < _quote("electric",3)+fee: return false
	var before: float = game.mana
	var host_node = target.rune
	var donor := _make("electric",3)
	var host_i: int = game.inventory.find(null)
	assert(game.unsocket(target))
	assert(host_i>=0 and game.craft_set_base(host_i))
	var ability: String = game.spec.runes[host_node.rune].abilities[0].id
	assert(game.craft_add(ability,donor) and game.do_craft() and game.socket_output(target))
	target.set_meta("chain_bought",true)
	_record("chain_graft",before,game.stones,"electric3 on "+str(target.tid))
	return true
