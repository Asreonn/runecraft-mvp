extends "res://tools/persona_bot.gd"
## Deterministic research policies, not a blind-player evaluation. No grants or immunity.
const Session = preload("res://tools/player_session.gd")
class ProfileSession extends "res://tools/player_session.gd":
	var simulation_step: float=1.0/60.0
	func tick() -> void:
		var real_dt: float=simulation_step/game.speed
		game._process(real_dt)
		game.vfx._process(real_dt)
		for tween in tree.get_processed_tweens():
			if tween.is_valid():
				tween.pause()
				tween.custom_step(real_dt)
		elapsed+=simulation_step
		ticks+=1
var session
var rebuilt_maps: Dictionary = {}
var body_pack_waves: Dictionary = {}
const BodyPacks = preload("res://scripts/packs.gd")
var intent_data: Dictionary = {}
var profile := "average"
var attempt_limit := 120
var map_limit := 3
var wall_seconds := 1740.0
var simulation_step := 1.0/60.0
var ledger: Array = []
var sinks: Dictionary = {}
var discovered: Dictionary = {}
var discovery_rows: Array = []
var initial_wallet: Dictionary
var total_income := {"mana":0.0,"stones":0.0}
var total_outflow := {"mana":0.0,"stones":0.0}
var active_reason := "profile policy"
var checkpoints: Array = []
var forecast_cache: Dictionary = {}

func _logical_wave() -> int:
	return game.wave+1 if game.wave_state=="build" else maxi(1,game.wave)

func _forecast() -> Dictionary:
	var n: int=_logical_wave()
	var key := "%d:%d"%[game.campaign.run.map_index,n]
	if not forecast_cache.has(key):
		var mix := {"normal":0,"fast":0,"brute":0,"boss":0}
		for kind in game.wave_plan(n): mix[kind]=int(mix.get(kind,0))+1
		forecast_cache[key]={"map":int(game.campaign.run.map_index),"wave":n,"boss":game.campaign.boss_wave(n),"composition":mix,"base_hp":game.wave_hp(n)*game.campaign.multiplier(n,"hp")}
	return forecast_cache[key]

func _defence_need() -> Dictionary:
	var forecast: Dictionary=_forecast().duplicate(true)
	var previous_leaks := 0
	if not ledger.is_empty() and int(ledger.back().map)==int(game.campaign.run.map_index): previous_leaks=int(ledger.back().leaks)
	var live_leaks := 0
	if not ledger.is_empty():
		live_leaks=maxi(0,int(game.combat.stats.get("leak",0))-int(ledger.back().get("cumulative_leaks",0)))
	var urgency: int=(2 if game.castle_hp<15 else 0)+(2 if previous_leaks+live_leaks>0 else 0)+(1 if forecast.boss else 0)
	# A rolling defence plan, not a fixed cap. Camp/map pressure asks for more
	# firing positions; a large bank can finance another complete intent tree.
	var planned: int=3+2*int((int(forecast.wave)-1)/5)+2*(int(forecast.map)-1)+urgency
	var reserve := 0.0
	var unfinished := 0
	for j in game.towers.size():
		if not game.towers[j].has_meta("deep_done"):
			unfinished+=1
			if reserve==0.0: reserve=_recipe_quote(game.rl.parse(_creative(j)))
	if unfinished<=1 and game.mana>maxf(1200.0,reserve)+800.0 and game.stones>=game.tower_cost(): planned=maxi(planned,game.towers.size()+1)
	forecast["previous_leaks"]=previous_leaks
	forecast["live_leaks"]=live_leaks
	forecast["castle_hp"]=game.castle_hp
	forecast["urgency"]=urgency
	forecast["desired_towers"]=planned
	forecast["intent_reserve_mana"]=reserve
	forecast["unfinished_intents"]=unfinished
	return forecast

func _goal() -> int:
	return int(_defence_need().desired_towers) if profile=="expert" else super._goal()

func _execute(c: Dictionary) -> bool:
	var descriptions := {"build":"add a firing position for profile tower plan","upgrade":"improve an existing defender to the next grade","recipe":"save for and install authored multi-layer intent recipe","graft":"add a tooltip-readable shallow donor","passive":"buy or combine usable passive support","waste":"novice impulse purchase"}
	active_reason=str(c.get("reason",descriptions.get(str(c.kind),"profile action")))
	var before := {"mana":game.mana,"stones":game.stones}
	var first: int=actions.size()
	var owned := -1
	var owned_upgrade := -1
	if profile=="expert" and str(c.kind)=="build":
		for i in game.inventory.size():
			var node = game.inventory[i]
			if node==null: continue
			if owned<0 or int(node.grade)>int(game.inventory[owned].grade): owned=i
	if profile=="expert" and str(c.kind)=="upgrade":
		var tower = _tower(int(c.tower))
		if tower!=null and int(tower.rune.grade)<5:
			for i in game.inventory.size():
				if game.inventory[i]!=null and Towers.same_item(tower.rune,game.inventory[i]): owned_upgrade=i; break
	var requirements := {"free_inventory_slots":game.store.free_slots(),"free_armory_slots":game.armory_free_slots(),"mana_quote":0.0,"stone_quote":0,"inventory_slots_required":0}
	match str(c.kind):
		"build":
			requirements.mana_quote=0.0 if owned>=0 else _quote(str(c.rune),1)
			requirements.stone_quote=game.tower_cost()
		"recipe":
			var node: Dictionary=game.rl.parse(str(c.recipe))
			requirements.mana_quote=_recipe_quote(node)
			requirements.inventory_slots_required=_recipe_space(node)
		"upgrade":
			var tower = _tower(int(c.tower))
			if tower!=null:
				requirements.mana_quote=(0.0 if owned_upgrade>=0 else _quote(str(tower.rune.rune),int(tower.rune.grade)))+game.combine_fee(int(tower.rune.grade))
				requirements.inventory_slots_required=1 if owned_upgrade>=0 else int(tower.rune.grade)+2
	var success := false
	if owned_upgrade>=0:
		var tower = _tower(int(c.tower))
		if _can_pay(float(requirements.mana_quote)) and game.store.free_slots()>=1:
			var host_i: int=game.inventory.find(null)
			c["owned_donor_recipe"]=game.rl.canonical(game.inventory[owned_upgrade])
			active_reason+="; combine reuses an already-paid matching loose donor"
			var mb: float=game.mana
			_require(game.unsocket(tower) and game.combine(host_i,owned_upgrade) and game.socket(tower,host_i),"combine retained paid donor natively")
			_record("combine",mb,game.stones,str(tower.tid)+":"+str(tower.rune.grade))
			success=not failed
	elif owned>=0:
		# Crafting swaps a paid rune into inventory. Use that investment at the
		# next position instead of buying another G1 and filling the bag forever.
		game.chosen_class=str(c["class"])
		var cell = _role_spot(-1) if game.stones>=game.tower_cost() else null
		if cell!=null and game.stones>=game.tower_cost():
			c["cell"]=[cell.x,cell.y]
			c["owned_recipe"]=game.rl.canonical(game.inventory[owned])
			var sb: int=game.stones
			success=game.try_build(cell)
			if success:
				_record("tower",game.mana,sb,str(game.towers.back().tid)+":"+game.chosen_class)
				_require(game.socket(game.towers.back(),owned),"reuse paid rune at new defensive position")
				_record("resocket_owned",game.mana,game.stones,str(c.owned_recipe))
				success=not failed
	else:
		success=super._execute(c)
	var rejection := ""
	if not success:
		if int(requirements.free_inventory_slots)<int(requirements.inventory_slots_required): rejection="inventory capacity"
		elif float(before.mana)<float(requirements.mana_quote)+0.000001: rejection="insufficient mana for complete operation"
		elif int(before.stones)<int(requirements.stone_quote): rejection="insufficient stones"
		else: rejection="native eligibility, grade cap, stock or legal explored placement"
	decision_log.append({"map":int(game.campaign.run.map_index),"wave":_logical_wave(),"frame":frame,"time":game.now,"command":c.duplicate(true),"reason":active_reason,"success":success,"rejection":rejection,"requirements":requirements,"wallet_before":before,"wallet_after":{"mana":game.mana,"stones":game.stones},"purchase_range":[first,actions.size()],"defence":_defence_need() if profile=="expert" else {"desired_towers":_goal(),"castle_hp":game.castle_hp}})
	return success

func _expert_shop() -> void:
	next_think=game.now+1.0
	var need: Dictionary=_defence_need()
	var n: int=game.towers.size()
	# Emergency firing positions precede expensive planned crafting. There is
	# no five-tower (or other fixed tower-count) ceiling.
	if n<int(need.desired_towers) and (n<3 or int(need.urgency)>0 or game.mana>float(need.intent_reserve_mana)+120.0):
		var rid := "electric"
		var cls := "volley"
		if int(need.composition.boss)>0 and n%3==1: rid="stone"; cls="focus"
		elif n%3==1: rid="ice"; cls="trapper"
		elif n%3==2: rid="fire"; cls="nova"
		var build := {"kind":"build","rune":rid,"class":cls,"mana_position":-1,"frame":frame,"reason":"defence growth: camp/map pressure, leaks/HP/boss, or bank beyond intent reserve"}
		if _execute(build): commands.append(build); return
	# Every new position eventually receives a behaviour tree, rather than
	# copying the average bot's twelve shallow upgrades. Failed expensive
	# purchases fall through to affordable defensive improvements.
	for j in n:
		var t = game.towers[j]
		if t.has_meta("deep_done"): continue
		var recipe := {"kind":"recipe","tower":t.tid,"recipe":_creative(j),"frame":frame,"reason":"complete authored intent tree: control, propagation, then payload"}
		if _execute(recipe): commands.append(recipe); return
		break
	var choices: Array=game.towers.filter(func(t): return int(t.rune.grade)<5)
	choices.sort_custom(func(a,b): return int(a.rune.grade)<int(b.rune.grade))
	for t in choices:
		var upgrade := {"kind":"upgrade","tower":t.tid,"frame":frame,"reason":"affordable grade defence while complete intent tree is not yet affordable"}
		if _execute(upgrade): commands.append(upgrade); return
	if n<int(need.desired_towers):
		var build := {"kind":"build","rune":"stone" if need.boss else "electric","class":"focus" if need.boss else "volley","mana_position":-1,"frame":frame,"reason":"use remaining bank for required defence after intent/grade checks"}
		if _execute(build): commands.append(build); return
	if game.wave>=4:
		var passive := {"kind":"passive","frame":frame,"reason":"buy/combine eligible passives after current defence and intent spending"}
		if _execute(passive): commands.append(passive)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(0,args.size(),2):
		if i+1 >= args.size(): quit(2); return
		match args[i]:
			"--profile": profile=args[i+1]
			"--seed": bot_seed=int(args[i+1])
			"--out": out=args[i+1]
			"--attempts": attempt_limit=int(args[i+1])
			"--maps": map_limit=int(args[i+1])
			"--wall-seconds": wall_seconds=float(args[i+1])
			"--dt": simulation_step=float(args[i+1])
			_: quit(2); return
	if profile not in ["novice","average","expert"] or out == "" or attempt_limit < 1: quit(2); return
	# String float parsing may round the CLI's 1/60 representation. Normalize
	# allowed integration steps to the exact constants before recording/replaying.
	if is_equal_approx(simulation_step,1.0/60.0): simulation_step=1.0/60.0
	elif is_equal_approx(simulation_step,0.05): simulation_step=0.05
	elif is_equal_approx(simulation_step,1.0/30.0): simulation_step=1.0/30.0
	elif is_equal_approx(simulation_step,1.0/20.0): simulation_step=1.0/20.0
	else: quit(2); return
	persona={"novice":"novice","average":"builder","expert":"crafter_v2"}[profile]
	policy.seed=bot_seed*1009+20261102
	elements=["electric","ice","water","poison","fire","hive","volcano","light"]
	if profile == "novice": elements=["fire","stone","electric","ice","water","poison"]
	intent_data=JSON.parse_string(FileAccess.get_file_as_string("res://docs/sandbox/intent_combos/intent_combos.json"))
	for sink in ["towers","runes","grafts","combine","packs","merchant_join","merchant_single","scouting/light"]: sinks[sink]={"mana":0.0,"stones":0.0}
	_run.call_deferred()

func _shop() -> void:
	if game.now < next_think: return
	active_reason="install paid usable support body/passive while preserving its rune"
	if profile!="novice":
		if _use_owned_bodies() or _buy_socket_body_pack():
			next_think=game.now+1.0
			return
		_equip_passives()
	if profile=="expert" and _rebuild_idle_tower(): return
	if profile=="expert":
		_expert_shop()
		return
	var previous: int=actions.size()
	var decisions_before: int=decision_log.size()
	super._shop()
	for idx in range(decisions_before,decision_log.size()):
		if decision_log[idx].has("reason"): continue
		# The historical novice emits a bare late_reaction entry, rather than
		# executing a command. Attribute that actual policy decision as well.
		decision_log[idx].merge({"map":int(game.campaign.run.map_index),"wave":_logical_wave(),"time":game.now,"reason":"seeded novice delays the next purchase reaction","success":false,"command":{"kind":"late_reaction"},"wallet_before":{"mana":game.mana,"stones":game.stones},"wallet_after":{"mana":game.mana,"stones":game.stones},"purchase_range":[actions.size(),actions.size()]})
	if failed or profile=="novice" or actions.size()!=previous: return
	# The historical persona saves forever for an unaffordable body. A reader
	# instead upgrades an existing defender while waiting for tower stones.
	var choices: Array=game.towers.duplicate()
	choices.sort_custom(func(a,b): return int(a.rune.grade)<int(b.rune.grade))
	for t in choices:
		if int(t.rune.grade)>=5: continue
		var c := {"kind":"upgrade","tower":t.tid,"frame":frame,"reason":"reader improves affordable existing defence while body plan is blocked"}
		if _execute(c):
			commands.append(c)
			return

func _body_upgrade_target(item: Dictionary):
	if not Towers.body_ok(item): return null
	var rarity: Dictionary=Towers.data().rarities[item.rarity]
	var best = null
	var best_score := -INF
	for tower in game.towers:
		var old: Dictionary=Towers.data().rarities[tower.rarity]
		if int(rarity.grade)<int(old.grade): continue
		var gain: int=int(rarity.slots)-tower.passives.size()
		if gain<0 or (gain==0 and (str(item.tower)!=tower.tower_class or int(rarity.grade)<=int(old.grade))): continue
		var score: float=gain*100.0+int(rarity.grade)-int(old.grade)
		if str(item.tower)==tower.tower_class: score+=20.0
		if score>best_score: best=tower; best_score=score
	return best

func _use_owned_bodies() -> bool:
	var installed := false
	for idx in game.armory.size():
		var item = game.armory[idx]
		if not Towers.is_body(item): continue
		var target = _body_upgrade_target(item)
		if target==null or not game.can_use_tower_body(idx,target.cell): continue
		var rune_before: String=game.rl.canonical(target.rune) if target.rune!=null else ""
		var detail := {"tower":target.tid,"body":item.duplicate(true),"previous_class":target.tower_class,"previous_rarity":target.rarity}
		if not game.use_tower_body(idx,target.cell): continue
		_require((game.rl.canonical(target.rune) if target.rune!=null else "")==rune_before,"body replacement preserves paid rune")
		actions.append({"kind":"body_install","map":game.campaign.run.map_index,"wave":game.wave,"logical_wave":_logical_wave(),"time":game.now,"mana":0.0,"stones":0,"detail":detail,"reason":"paid body improves eligible sockets/rarity while preserving canonical rune"})
		installed=true
	if installed: _equip_passives()
	return installed

func _legacy_castle_packs() -> bool:
	# Preserve this snapshot's policy; newer snapshots sell packs at travelers only.
	return game.merchants.offers_for("castle").any(func(o): return str(o.type)=="pack")

func _pack_merchants() -> Array:
	if _legacy_castle_packs(): return ["castle"]
	var ids: Array=[]
	for id in game.merchants.traveling:
		if game.merchants.active(id): ids.append(str(id))
	ids.sort()
	return ids

func _passive_action(c: Dictionary) -> bool:
	if _legacy_castle_packs(): return super._passive_action(c)
	# Use advertised stock and native capacity checks, including per-kind armories.
	# No synthetic pack API when the castle no longer sells packs.
	if not game.merchants.pending.is_empty(): return false
	if not game.towers.any(func(t): return not t.passives.is_empty()): return false
	for id in _pack_merchants():
		for offer in game.merchants.offers_for(id):
			if str(offer.type)!="pack": continue
			if str(BodyPacks.data().kinds[offer.pack.kind].type)!="passive": continue
			if game.merchants.offer_reason(id,str(offer.id))!="": continue
			var mb: float=game.mana
			var sb: int=game.stones
			if not game.merchants.buy_offer(id,str(offer.id)): continue
			var pending: Dictionary=game.merchants.pending
			var picks: Array=[]
			for i in mini(int(pending.kept),pending.options.size()): picks.append(i)
			_require(game.merchants.confirm_pack(picks),"confirm paid traveler passive pack")
			_record("passive_pack",mb,sb,str(id)+":"+str(offer.id))
			_equip_passives()
			return true
	return false

func _buy_socket_body_pack() -> bool:
	for id in _pack_merchants():
		if _buy_socket_body_pack_from(str(id)): return true
	return false

func _buy_socket_body_pack_from(merchant_id: String) -> bool:
	var logical_wave: int=game.wave+1 if game.wave_state=="build" else game.wave
	var key := "%d:%d"%[game.campaign.run.map_index,logical_wave]
	if body_pack_waves.has(key) or not game.merchants.pending.is_empty(): return false
	if not game.towers.any(func(t):return t.passives.is_empty()): return false
	var reserve: int=game.tower_cost()
	# Public stock and advertised quality only; never generate or inspect unpaid options.
	for offer in game.merchants.offers_for(merchant_id):
		if str(offer.type)!="pack": continue
		var pack: Dictionary=offer.pack
		if str(BodyPacks.data().kinds[pack.kind].type)!="tower": continue
		if game.merchants.offer_reason(merchant_id,str(offer.id))!="": continue
		var price: int=game.merchants.price_for(merchant_id,str(offer.id))
		if game.stones<price+reserve: continue
		var weights: Array=BodyPacks.data().quality_weights[pack.quality].tower
		var possible := false
		var rarities: Array=Towers.data().rarities.keys()
		for rank in weights.size():
			if float(weights[rank])>0.0 and int(Towers.data().rarities[rarities[rank]].slots)>0: possible=true
		if not possible: continue
		var before: float=game.mana
		var stones_before: int=game.stones
		if not game.merchants.buy_offer(merchant_id,str(offer.id)): continue
		body_pack_waves[key]=true
		_account("packs",before-game.mana,stones_before-game.stones)
		var pending: Dictionary=game.merchants.pending
		var choices: Array=[]
		for idx in pending.options.size():
			var item: Dictionary=pending.options[idx]
			var target = _body_upgrade_target(item)
			if target==null: continue
			var r: Dictionary=Towers.data().rarities[item.rarity]
			choices.append({"index":idx,"score":int(r.slots)*100+int(r.grade)+(20 if str(item.tower)==target.tower_class else 0)})
		choices.sort_custom(func(a,b):return int(a.score)>int(b.score) if a.score!=b.score else int(a.index)<int(b.index))
		var picks: Array=[]
		# offer_reason reserved enough native slots of the pack's actual kind.
		for i in mini(int(pending.kept),choices.size()): picks.append(int(choices[i].index))
		_require(game.merchants.confirm_pack(picks),"confirm paid tower pack")
		actions.append({"kind":"tower_pack","map":game.campaign.run.map_index,"wave":logical_wave,"logical_wave":logical_wave,"time":game.now,"mana":before-game.mana,"stones":stones_before-game.stones,"offer":str(offer.id),"picks":picks,"reason":"advertised body pack can add sockets; reserve one tower cost; keep only paid improving rolls","note":"Paid random outcomes can contain no improving body; those options are declined natively."})
		_use_owned_bodies()
		return true
	return false

func _creative(j: int) -> String:
	# Exact authored intent trees retain their selected donor abilities.
	return str(intent_data.builds[[0,5,1,2,3,4][j%6]].towers[0])

func _make_recipe(node: Dictionary, depth: int) -> int:
	var host_i: int=_make(str(node.rune),int(node.grade))
	for ability in node.grafts:
		for child in node.grafts[ability]:
			var child_i: int=_make_recipe(child,depth+1)
			var pick: String=str(child.get("pick",""))
			_require(game.craft_set_base(host_i) and game.craft_add(str(ability),child_i,pick),"profile selected recipe pending")
			var before: float=game.mana
			_require(game.do_craft(),"profile selected recipe craft")
			graft_depth=depth+1
			_record("graft",before,game.stones,str(ability)+":"+pick)
			graft_depth=0
			host_i=game.inventory.find(null)
			_require(game.output_to_slot(host_i),"profile selected recipe output")
	return host_i

func _coverage(cell: Vector2i, actual_reach: float=-1.0) -> float:
	var value := 0.0
	var reach: float=game.build_range(cell) if actual_reach<0.0 else actual_reach
	for p in game.map.path:
		if game.cell_visible(p) and Vector2(cell).distance_to(Vector2(p))<=reach: value+=1.0
	return value

func _rebuild_idle_tower() -> bool:
	var map_id: int=game.campaign.run.map_index
	if game.wave_state!="build" or game.wave<2 or rebuilt_maps.has(map_id) or game.towers.size()<2: return false
	var target = null
	var best := 0.0
	for cell in game.wb.buildable:
		if game.cell_visible(cell) and game.merchants.at_cell(cell)=="":
			var score: float=_coverage(cell)
			if score>best: target=cell; best=score
	if target==null: return false
	for t in game.towers:
		if t.rune==null or _coverage(t.cell,t.range_tiles())*2.0>=best: continue
		if float(game.combat.stats.get("tower.%d"%t.tid,0.0))>0.0: continue
		if game.store.free_slots()==0 or game.armory_free_slots()<t.passives.filter(func(p):return p!=null).size(): continue
		if game.stones+game.economy.tower_refund(t)<game.tower_cost(): continue
		var idx: int=game.inventory.find(null)
		var cls: String=t.tower_class
		var mb: float=game.mana
		var sb: int=game.stones
		active_reason="relocate idle paid rune to more than double explored path coverage"
		if not game.sell_tower(t): return false
		total_income.mana+=game.mana-mb
		total_income.stones+=game.stones-sb
		actions.append({"kind":"sell","map":map_id,"wave":game.wave,"logical_wave":_logical_wave(),"time":game.now,"refund_mana":game.mana-mb,"refund_stones":game.stones-sb,"reason":"zero damage and less than half replacement coverage"})
		game.chosen_class=cls
		sb=game.stones
		_require(game.try_build(target),"profile rebuild body")
		_record("tower",game.mana,sb,"relocate:"+cls)
		_require(game.socket(game.towers.back(),idx),"profile rebuild preserves rune")
		rebuilt_maps[map_id]=true
		return true
	return false

func _can_pay(price: float) -> bool:
	# Native purchase checks are exact; a tiny reserve avoids predicting success
	# at 19.9999999999999 mana for a 20-mana operation.
	return game.mana >= price + 0.000001 and (budget<0.0 or spent+price<=budget)

func _record(kind: String, before: float, stones_before: int, detail: String) -> void:
	super._record(kind,before,stones_before,detail)
	var sink: String={"tower":"towers","rune":"runes","graft":"grafts","passive_pack":"packs","passive_combine":"combine"}.get(kind,kind)
	_account(sink,before-game.mana,stones_before-game.stones)
	actions.back()["map"]=int(game.campaign.run.map_index)
	actions.back()["logical_wave"]=_logical_wave()
	actions.back()["reason"]=active_reason
	actions.back()["bank_after"]={"mana":game.mana,"stones":game.stones}
	if kind=="tower":
		var tower = game.towers.back()
		actions.back()["placement"]={"cell":[tower.cell.x,tower.cell.y],"visible_path_coverage":_coverage(tower.cell,tower.range_tiles()),"class":tower.tower_class,"rarity":tower.rarity}

func _account(kind: String, mana: float, stones: float) -> void:
	if not sinks.has(kind): sinks[kind]={"mana":0.0,"stones":0.0}
	sinks[kind].mana+=mana
	sinks[kind].stones+=stones
	total_outflow.mana+=mana
	total_outflow.stones+=stones

func _role_spot(_mana_position: int):
	# Reuse persona's path-coverage policy, with only legal explored construction cells.
	var best = null
	var score_best := -INF
	for y in game.map.size.y:
		for x in game.map.size.x:
			var c := Vector2i(x,y)
			if not game.can_place(c): continue
			var score := 0.0
			if profile == "novice":
				# The historical path score was overwritten. Preserve the same one RNG draw.
				score=policy.randf()
			else:
				var reach: float=game.build_range(c)
				for p in game.map.path:
					if not game.cell_visible(p): continue
					if Vector2(c).distance_to(Vector2(p)) <= reach:
						var weight := 1.0
						if profile=="expert":
							# New coverage is useful; shared coverage still supports
							# control/propagation synergies. Do not cluster all bodies.
							var covered := 0
							for old in game.towers:
								if Vector2(old.cell).distance_to(Vector2(p))<=old.range_tiles(): covered+=1
							weight=1.0/(1.0+0.25*covered)
						score+=weight
			if score>score_best: best=c; score_best=score
	return best

func _tick() -> void:
	var mana: float=game.mana
	var stones: int=game.stones
	var exploration: float=game.world_rt.probe.mana_spent
	session.tick()
	var cost: float=game.world_rt.probe.mana_spent-exploration
	_account("scouting/light",cost,0.0)
	total_income.mana+=game.mana-mana+cost
	total_income.stones+=game.stones-stones
	frame+=1

func _world_actions() -> void:
	for id in game.merchants.traveling:
		if not game.merchants.active(id): continue
		var key := "%d:%s" % [game.campaign.run.map_index,id]
		if not discovered.has(key):
			discovered[key]=true
			discovery_rows.append({"map":game.campaign.run.map_index,"wave":game.wave,"merchant":id,"exploration_mana":sinks.get("scouting/light",{}).get("mana",0.0)})
		if profile == "novice": continue
		var mb: float=game.mana
		var sb: int=game.stones
		if game.merchants.recruit_reason(id)=="":
			game.merchants.recruit(id)
			_account("merchant_join",mb-game.mana,sb-game.stones)
			actions.append({"kind":"merchant_join","map":int(game.campaign.run.map_index),"wave":game.wave,"logical_wave":_logical_wave(),"time":game.now,"mana":mb-game.mana,"stones":sb-game.stones,"merchant":id,"reason":"recruit visible affordable merchant to access its stock"})
		for offer in game.merchants.offers_for(id):
			if str(offer.type)=="pack" or game.merchants.offer_reason(id,str(offer.id))!="": continue
			mb=game.mana; sb=game.stones
			if game.merchants.buy_offer(id,str(offer.id)):
				_account("merchant_single",mb-game.mana,sb-game.stones)
				actions.append({"kind":"merchant_single","map":int(game.campaign.run.map_index),"wave":game.wave,"logical_wave":_logical_wave(),"time":game.now,"mana":mb-game.mana,"stones":sb-game.stones,"merchant":id,"offer":str(offer.id),"reason":"buy affordable advertised non-pack stock for native inventory"})
				break
	# Scout toward the first unexplored route cell, never reveal/grant directly.
	if profile=="novice" and (game.wave%5!=3 or policy.randf()>0.25): return
	if game.mana < (100.0 if profile=="novice" else 40.0): return
	var frontier: Array=[]
	for p in game.map.path:
		if not game.cell_visible(p): frontier.append(p)
	frontier.sort_custom(func(a,b): return Vector2(a).distance_squared_to(game.world_rt.probe.pos)<Vector2(b).distance_squared_to(game.world_rt.probe.pos))
	if not frontier.is_empty():
		game.world_rt.send_probe(frontier[0])
		actions.append({"kind":"scout_order","map":int(game.campaign.run.map_index),"wave":game.wave,"logical_wave":_logical_wave(),"time":game.now,"mana":0.0,"stones":0,"target":[frontier[0].x,frontier[0].y],"reason":"reveal nearest unseen route cell; actual flight mana is charged per tick to scouting/light"})

func _setup() -> Array:
	var setup: Array=[]
	for tower in game.towers:
		setup.append({"tid":tower.tid,"class":tower.tower_class,"rarity":tower.rarity,"cell":[tower.cell.x,tower.cell.y],"recipe":game.rl.canonical(tower.rune),"depth":_depth(tower.rune),"graft_nodes":game.rl.node_size(tower.rune)-1,"intent_done":tower.has_meta("deep_done"),"passives":tower.passives.duplicate(true),"path_coverage":_coverage(tower.cell,tower.range_tiles())})
	return setup

func _run() -> void:
	print("PROFILE_START ",profile," seed=",bot_seed)
	session=ProfileSession.new(self)
	session.simulation_step=simulation_step
	session.start(bot_seed)
	game=session.game
	print("PROFILE_READY ",profile," seed=",bot_seed)
	var wall_started: int=Time.get_ticks_msec()
	initial_wallet={"mana":game.mana,"stones":game.stones}
	var reason := "attempt_limit"
	for attempt in attempt_limit:
		if game.wave_state=="travel":
			if int(game.campaign.run.map_index)>=map_limit: reason="map_limit"; break
			await session.turn([],1.0,false)
			next_think=0.0
		if game.wave_state=="lost": reason="castle_lost"; break
		var stats_before: Dictionary=game.combat.stats.duplicate(true)
		var map_index: int=game.campaign.run.map_index
		var start_mana: float=game.mana
		var start_stones: int=game.stones
		var income_before: Dictionary=total_income.duplicate(true)
		var spending_before: Dictionary=total_outflow.duplicate(true)
		var sink_before: Dictionary=sinks.duplicate(true)
		var purchase_start: int=actions.size()
		var decision_start: int=decision_log.size()
		var defence_start: Dictionary=_defence_need() if profile=="expert" else {"desired_towers":_goal(),"castle_hp":game.castle_hp}
		# Several thinking opportunities in build phase; no invented passive-income wait.
		for decision in 12:
			next_think=game.now
			_shop()
			if failed: return
		_world_actions()
		var mb: float=game.mana
		game.start_wave()
		total_income.mana+=game.mana-mb
		var wave_number: int=game.wave
		var start_time: float=game.now
		var wave_ticks := 0
		var stalled_ticks := 0
		while game.wave_state in ["spawning","fighting"]:
			_shop()
			if failed: return
			var previous_now: float=game.now
			_tick()
			wave_ticks+=1
			stalled_ticks=stalled_ticks+1 if game.now<=previous_now else 0
			if frame%600==0:
				print("PROFILE_PROGRESS ",profile," seed=",bot_seed," map=",map_index," wave=",wave_number," now=",game.now," paused=",game.paused," speed=",game.speed," enemies=",game.enemies.size()," phase=",game.wave_state)
			if frame%100==0: await process_frame
			if game.wave_state not in ["spawning","fighting"]: break
			if stalled_ticks>=120: reason="simulation_stalled"; break
			if wave_ticks>=ceili(1200.0/simulation_step) or game.now-start_time>1200.0: reason="wave_timeout"; break
			if Time.get_ticks_msec()-wall_started>=wall_seconds*1000.0: reason="wall_time_cap"; break
		var per_sink := {}
		for key in sinks:
			var old: Dictionary=sink_before.get(key,{"mana":0.0,"stones":0.0})
			per_sink[key]={"mana":sinks[key].mana-old.mana,"stones":sinks[key].stones-old.stones}
		var real_damage := 0.0
		for key in game.combat.stats:
			if str(key).begins_with("real."): real_damage+=float(game.combat.stats[key])-float(stats_before.get(key,0.0))
		ledger.append({"map":map_index,"camp":game.camps.owner(wave_number)+1,"wave":wave_number,"phase":game.wave_state,"kills":int(game.combat.stats.get("kill",0))-int(stats_before.get("kill",0)),"leaks":int(game.combat.stats.get("leak",0))-int(stats_before.get("leak",0)),"cumulative_leaks":int(game.combat.stats.get("leak",0)),"castle_hp":game.castle_hp,"duration":game.now-start_time,"real_damage":real_damage,"wallet_start":{"mana":start_mana,"stones":start_stones},"wallet_end":{"mana":game.mana,"stones":game.stones},"earned":{"mana":total_income.mana-income_before.mana,"stones":total_income.stones-income_before.stones},"spent":{"mana":total_outflow.mana-spending_before.mana,"stones":total_outflow.stones-spending_before.stones},"cumulative_spent":total_outflow.duplicate(true),"sinks":per_sink,"towers":game.towers.size(),"purchase_range":[purchase_start,actions.size()],"decision_range":[decision_start,decision_log.size()],"defence_start":defence_start,"setup":_setup()})
		if wave_number in [5,10,15,20,25]:
			checkpoints.append({"map":map_index,"wave":wave_number,"phase":game.wave_state,"wallet_start":{"mana":start_mana,"stones":start_stones},"wallet_end":{"mana":game.mana,"stones":game.stones},"spent_to_date":total_outflow.duplicate(true),"earned_to_date":total_income.duplicate(true),"purchase_index":actions.size(),"setup":_setup()})
		print("PROFILE_WAVE ",profile," seed=",bot_seed," map=",map_index," wave=",wave_number," hp=",game.castle_hp," state=",game.wave_state)
		var partial := FileAccess.open(out,FileAccess.WRITE)
		partial.store_string(JSON.stringify({"schema":1,"complete":false,"profile":profile,"seed":bot_seed,"waves":ledger}))
		partial.close()
		if reason in ["wave_timeout","simulation_stalled","wall_time_cap"]: break
		if game.wave_state=="lost": reason="castle_lost"; break
	var result := {"schema":2,"policy_version":"phase15-defence-intent-v1","profile":profile,"policy_persona":persona,"seed":bot_seed,"dt":simulation_step,"stop":reason,"death":ledger.back() if game.wave_state=="lost" else null,"waves":ledger,"purchases":actions,"decisions":decision_log,"checkpoints":checkpoints,"merchant_discoveries":discovery_rows,"initial_wallet":initial_wallet,"final_wallet":{"mana":game.mana,"stones":game.stones},"combat_stats":game.combat.stats,"earned":total_income,"spent":total_outflow,"sinks":sinks,"effective_spec_sha256":JSON.stringify(game.spec).sha256_text(),"effective_towers_sha256":JSON.stringify(Towers.data()).sha256_text(),"effective_campaign_sha256":JSON.stringify(game.campaign.cfg).sha256_text(),"limits":["Research policy has map/path knowledge; not blind player.","Paid bodies replace eligible towers natively; at most one castle tower pack per logical wave, with one tower-cost stone reserve. Random packs may yield no upgrade; unused runes may remain in inventory.","Full run ends on death, three cleared maps, or 120 wave attempts."]}
	result["complete"] = true
	var f := FileAccess.open(out,FileAccess.WRITE)
	if f==null: quit(2); return
	f.store_string(JSON.stringify(result,"  ")); f.close()
	print("PROFILE_RESULT ",profile," seed=",bot_seed," stop=",reason," attempts=",ledger.size())
	game.combat.minis.combat=null
	session.close()
	await process_frame
	quit()
