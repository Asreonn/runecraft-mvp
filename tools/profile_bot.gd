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
	if profile!="novice":
		if _use_owned_bodies() or _buy_socket_body_pack():
			next_think=game.now+1.0
			return
		_equip_passives()
	if profile=="expert" and _rebuild_idle_tower(): return
	var previous: int=actions.size()
	super._shop()
	if failed or profile=="novice" or actions.size()!=previous: return
	# The historical persona saves forever for an unaffordable body. A reader
	# instead upgrades an existing defender while waiting for tower stones.
	var choices: Array=game.towers.duplicate()
	choices.sort_custom(func(a,b): return int(a.rune.grade)<int(b.rune.grade))
	for t in choices:
		if int(t.rune.grade)>=5: continue
		var c := {"kind":"upgrade","tower":t.tid,"frame":frame}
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
		actions.append({"kind":"body_install","map":game.campaign.run.map_index,"wave":game.wave,"time":game.now,"mana":0.0,"stones":0,"detail":detail})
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
		actions.append({"kind":"tower_pack","map":game.campaign.run.map_index,"wave":logical_wave,"time":game.now,"mana":before-game.mana,"stones":stones_before-game.stones,"offer":str(offer.id),"picks":picks,"note":"Paid random outcomes can contain no improving body; those options are declined natively."})
		_use_owned_bodies()
		return true
	return false

func _creative(j: int) -> String:
	# Exact authored intent trees retain their selected donor abilities.
	return str(intent_data.builds[[0,5,0][j%3]].towers[0 if j%3!=2 else 1])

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

func _coverage(cell: Vector2i) -> float:
	var value := 0.0
	var reach: float=game.build_range(cell)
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
		if t.rune==null or _coverage(t.cell)*2.0>=best: continue
		if float(game.combat.stats.get("tower.%d"%t.tid,0.0))>0.0: continue
		if game.store.free_slots()==0 or game.armory_free_slots()<t.passives.filter(func(p):return p!=null).size(): continue
		if game.stones+game.economy.tower_refund(t)<game.tower_cost(): continue
		var idx: int=game.inventory.find(null)
		var cls: String=t.tower_class
		var mb: float=game.mana
		var sb: int=game.stones
		if not game.sell_tower(t): return false
		total_income.mana+=game.mana-mb
		total_income.stones+=game.stones-sb
		actions.append({"kind":"sell","map":map_id,"wave":game.wave,"time":game.now,"refund_mana":game.mana-mb,"refund_stones":game.stones-sb,"reason":"zero damage and less than half replacement coverage"})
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
					if Vector2(c).distance_to(Vector2(p)) <= reach: score+=1.0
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
		for offer in game.merchants.offers_for(id):
			if str(offer.type)=="pack" or game.merchants.offer_reason(id,str(offer.id))!="": continue
			mb=game.mana; sb=game.stones
			if game.merchants.buy_offer(id,str(offer.id)):
				_account("merchant_single",mb-game.mana,sb-game.stones)
				break
	# Scout toward the first unexplored route cell, never reveal/grant directly.
	if profile=="novice" and (game.wave%5!=3 or policy.randf()>0.25): return
	if game.mana < (100.0 if profile=="novice" else 40.0): return
	var frontier: Array=[]
	for p in game.map.path:
		if not game.cell_visible(p): frontier.append(p)
	frontier.sort_custom(func(a,b): return Vector2(a).distance_squared_to(game.world_rt.probe.pos)<Vector2(b).distance_squared_to(game.world_rt.probe.pos))
	if not frontier.is_empty(): game.world_rt.send_probe(frontier[0])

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
		ledger.append({"map":map_index,"camp":game.camps.owner(wave_number)+1,"wave":wave_number,"phase":game.wave_state,"kills":int(game.combat.stats.get("kill",0))-int(stats_before.get("kill",0)),"leaks":int(game.combat.stats.get("leak",0))-int(stats_before.get("leak",0)),"castle_hp":game.castle_hp,"duration":game.now-start_time,"wallet_start":{"mana":start_mana,"stones":start_stones},"wallet_end":{"mana":game.mana,"stones":game.stones},"earned":{"mana":total_income.mana-income_before.mana,"stones":total_income.stones-income_before.stones},"spent":{"mana":total_outflow.mana-spending_before.mana,"stones":total_outflow.stones-spending_before.stones},"sinks":per_sink,"towers":game.towers.size()})
		print("PROFILE_WAVE ",profile," seed=",bot_seed," map=",map_index," wave=",wave_number," hp=",game.castle_hp," state=",game.wave_state)
		var partial := FileAccess.open(out,FileAccess.WRITE)
		partial.store_string(JSON.stringify({"schema":1,"complete":false,"profile":profile,"seed":bot_seed,"waves":ledger}))
		partial.close()
		if reason in ["wave_timeout","simulation_stalled","wall_time_cap"]: break
		if game.wave_state=="lost": reason="castle_lost"; break
	var result := {"schema":1,"profile":profile,"policy_persona":persona,"seed":bot_seed,"dt":simulation_step,"stop":reason,"death":ledger.back() if game.wave_state=="lost" else null,"waves":ledger,"purchases":actions,"merchant_discoveries":discovery_rows,"initial_wallet":initial_wallet,"final_wallet":{"mana":game.mana,"stones":game.stones},"combat_stats":game.combat.stats,"earned":total_income,"spent":total_outflow,"sinks":sinks,"effective_spec_sha256":JSON.stringify(game.spec).sha256_text(),"effective_towers_sha256":JSON.stringify(Towers.data()).sha256_text(),"effective_campaign_sha256":JSON.stringify(game.campaign.cfg).sha256_text(),"limits":["Research policy has map/path knowledge; not blind player.","Paid bodies replace eligible towers natively; at most one castle tower pack per logical wave, with one tower-cost stone reserve. Random packs may yield no upgrade; unused runes may remain in inventory.","Full run ends on death, three cleared maps, or 120 wave attempts."]}
	result["complete"] = true
	var f := FileAccess.open(out,FileAccess.WRITE)
	if f==null: quit(2); return
	f.store_string(JSON.stringify(result,"  ")); f.close()
	print("PROFILE_RESULT ",profile," seed=",bot_seed," stop=",reason," attempts=",ledger.size())
	game.combat.minis.combat=null
	session.close()
	await process_frame
	quit()
