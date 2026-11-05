extends "res://tools/craft_value_ab.gd"
## Phase 1.5 observer. Native real purchase/craft/combat, no balance overrides.
const DT15: float = 1.0 / 60.0
const Packs15 = preload("res://scripts/packs.gd")
class CampGame extends "res://scripts/game.gd":
	var case15: Dictionary = {}
	func _parse_args(_args: PackedStringArray) -> Dictionary:
		return {"seed":str(case15.seed),"world":"large","lang":"en"}
	func _build_world(prepared: Dictionary = {}) -> void:
		campaign.run.map_index = int(case15.map_index)
		seed_value = campaign.map_seed()
		super._build_world(prepared)
	func _next_map() -> void:
		pass
	func wave_schedule(n: int) -> Array:
		var native: Array = super.wave_schedule(n)
		var mix: String = str(case15.get("mix","native"))
		if mix != "native":
			for i in native[0].size():
				# Keep native army size, cadence and each native champion.
				if native[0][i] != "boss": native[0][i] = {"crowd":"normal","fast":"fast","armored":"brute"}.get(mix,"normal")
		return native
var spend15: Dictionary = {}
var receipt15: Array = []
var coverage15: Dictionary = {}
var overlap15: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _write15(result: Dictionary) -> void:
	var f := FileAccess.open(out,FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"  ")); f.close()

func _run() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("RUNE_BALANCE_MANIFEST")))
	out = OS.get_environment("RUNE_BALANCE_OUT")
	var result := {"metadata":plan.metadata.duplicate(true),"rows":[]}
	result.metadata.complete = false
	result.metadata["probe_sha256"] = FileAccess.get_sha256("res://tools/craft_value_v2.gd")
	result.metadata["spec_sha256"] = FileAccess.get_sha256("res://data/rune_mechanics_v1.json")
	var seq := 0
	for c in plan.cases:
		seq += 1
		var row: Dictionary = c.duplicate(true)
		row["affordable"] = false
		row["waves"] = []
		row["purchases"] = []
		if bool(c.available):row.merge({"spent_mana":0.0,"spent_stones":0,"unspent_mana":c.mana_budget,"unspent_stones":c.stone_budget})
		if not bool(c.available):
			row["not_measured_reason"] = c.unavailable_reason
		elif float(c.quote_mana)>float(c.mana_budget) or int(c.quote_stones)>int(c.stone_budget):
			row["not_measured_reason"] = "complete twelve-graft layout exceeds checkpoint wallet; no partial layout substituted"
		else:
			seed(int(c.seed))
			game = CampGame.new()
			game.case15 = c
			game.process_mode = Node.PROCESS_MODE_DISABLED
			root.add_child(game)
			game.set_process(false); game.hud.set_process(false); game.vfx.set_process(false)
			game.speed=1.0; game.sandbox=false; game.countdown=0.0
			game.combat.minis.combat=null
			game.combat=load("res://tools/balance_trace_combat.gd").new(game,game.spec)
			game.combat.intent_measure=true
			game.mana=float(c.mana_budget); game.stones=int(c.stone_budget)
			game.wave=int(c.start_wave)-1; game.wave_state="build"
			# Controlled common known corridor; no secret visibility advantage for any layout.
			var revealed: Array[Vector2i] = []
			var entry15: int=floori(float(game.camps.camps[game.camps.owner(int(c.start_wave))].s))
			for path_index in range(maxi(0,entry15),game.map.path.size()):
				var p: Vector2i=game.map.path[path_index]
				for dy in range(-8,9):
					for dx in range(-8,9):
						var cell := Vector2i(p)+Vector2i(dx,dy)
						if game.world_rt.vis.explore(cell): revealed.append(cell)
			game.world_rt._on_revealed(revealed)
			game.merchants.refresh_castle()
			game.merchants.discover()
			game.camps.preview(int(c.start_wave))
			spend15={"runes":0.0,"combine":0.0,"grafts":0.0,"towers":0,"rarity_packs":0}
			receipt15=[]
			coverage15={}
			overlap15={}
			row=await _case15(c)
			game.combat.minis.combat=null
			root.remove_child(game); game.free()
			await process_frame
		result.rows.append(row)
		_write15(result)
		print("CRAFT15_CASE ",seq,"/",plan.cases.size()," ",c.id," affordable=",row.affordable)
		if failed: quit(3);return
	result.metadata.complete=true
	_write15(result)
	quit()

func _plain(rid: String, grade: int) -> int:
	if grade==1:
		var idx: int=_empty()
		var before: float=game.mana
		if not _ok(idx>=0 and game.buy_rune(rid),"v15 G1 "+rid): return -1
		spend15.runes+=before-game.mana
		receipt15.append({"action":"buy_g1","rune":rid,"mana":before-game.mana})
		return idx
	var a: int=_plain(rid,grade-1)
	var b: int=_plain(rid,grade-1)
	var before: float=game.mana
	if not _ok(a>=0 and b>=0 and game.combine(a,b),"v15 combine"): return -1
	spend15.combine+=before-game.mana
	receipt15.append({"action":"combine","rune":rid,"to_grade":grade,"mana":before-game.mana})
	return a

func _best_cell15(c: Dictionary):
	var path: Array=game.map.path
	var entry: float=float(game.camps.camps[game.camps.owner(int(c.start_wave))].s)
	if coverage15.is_empty():
		# Cache path membership once: identical placement policy, bounded CPU cost.
		for cell in game.wb.buildable:
			if not game.can_place(cell):continue
			var reach: float=game.build_range(cell)
			var indices: Array=[]
			for i in range(maxi(0,floori(entry)),path.size()):
				if Vector2(cell).distance_squared_to(Vector2(path[i]))<=reach*reach:indices.append(i)
			if not indices.is_empty():coverage15[cell]=indices
	var best = null
	var value := -INF
	for cell in coverage15:
		if not game.can_place(cell):continue
		var score := 0.0
		for i in coverage15[cell]:
			var overlap: int=int(overlap15.get(i,0))
			score+=(1.0/(1.0+overlap))*(1.0+0.25*float(path.size()-i)/maxf(1.0,path.size()-entry))
		if score>value or (is_equal_approx(score,value) and (best==null or cell.y<best.y or (cell.y==best.y and cell.x<best.x))):best=cell;value=score
	if best!=null:
		for i in coverage15[best]:overlap15[i]=int(overlap15.get(i,0))+1
	return best

func _rarity15(c: Dictionary, target_stones: float) -> void:
	if str(c.rarity_policy)!="realistic":return
	var merchant_ids: Array=["castle"]
	for id in game.merchants.traveling:
		if game.merchants.active(id):merchant_ids.append(str(id))
	merchant_ids.sort()
	for id in merchant_ids:
		for offer in game.merchants.offers_for(id):
			if str(offer.type)!="pack" or str(Packs15.data().kinds[offer.pack.kind].type)!="tower":continue
			if game.merchants.offer_reason(id,str(offer.id))!="":continue
			var weights: Array=Packs15.data().quality_weights[offer.pack.quality].tower
			var min_rank := 5
			for tower in game.towers:min_rank=mini(min_rank,int(Towers.data().rarities[tower.rarity].grade))
			var possible_gain := false
			for rank in weights.size():
				if rank+1>min_rank and float(weights[rank])>0.0:possible_gain=true
			if not possible_gain:continue
			var price: int=game.merchants.price_for(id,str(offer.id))
			if float(c.stone_budget)-game.stones+price>target_stones:continue
			var before: int=game.stones
			if not game.merchants.buy_offer(id,str(offer.id)):continue
			spend15.rarity_packs+=before-game.stones
			var pending: Dictionary=game.merchants.pending
			var options: Array=[]
			for i in pending.options.size():
				var item: Dictionary=pending.options[i]
				options.append({"index":i,"rank":int(Towers.data().rarities[item.rarity].grade)})
			options.sort_custom(func(a,b):return int(a.rank)>int(b.rank) if a.rank!=b.rank else int(a.index)<int(b.index))
			var picks: Array=[]
			for i in mini(int(pending.kept),options.size()):picks.append(int(options[i].index))
			if not _ok(game.merchants.confirm_pack(picks),"paid rarity pack"):return
			receipt15.append({"action":"tower_pack","merchant":id,"offer":offer.id,"stones":before-game.stones,"picks":picks})
			for idx in game.armory.size():
				var item = game.armory[idx]
				if not Towers.is_body(item):continue
				var chosen = null
				for tower in game.towers:
					if int(Towers.data().rarities[tower.rarity].grade)>=int(Towers.data().rarities[item.rarity].grade):continue
					if chosen==null or int(Towers.data().rarities[tower.rarity].grade)<int(Towers.data().rarities[chosen.rarity].grade):chosen=tower
				if chosen!=null and game.can_use_tower_body(idx,chosen.cell):
					receipt15.append({"action":"paid_body_install","tower":chosen.tid,"body":item.duplicate(true)})
					_ok(game.use_tower_body(idx,chosen.cell),"paid body install")

func _fill15(c: Dictionary, purchased: Array) -> void:
	if str(c.budget_model)!="matched":return
	for attempt in 100:
		var chosen = null
		var best_quote := INF
		for tower in game.towers:
			if int(tower.rune.grade)>=5:continue
			var plain := {"rune":str(tower.rune.rune),"grade":int(tower.rune.grade),"grafts":{}}
			var q: float=_quote(plain,game.economy.rune_buys.duplicate(true))+game.combine_fee(int(tower.rune.grade))
			if q<best_quote and float(c.mana_budget)-game.mana+q<=float(c.target_mana)+0.000001 and q<=game.mana:
				chosen=tower;best_quote=q
		if chosen==null:break
		var before: float=game.mana
		var donor: int=_plain(str(chosen.rune.rune),int(chosen.rune.grade))
		var host: int=_empty()
		var combine_before: float=game.mana
		if not _ok(donor>=0 and host>=0 and game.unsocket(chosen) and game.combine(host,donor) and game.socket(chosen,host),"shape preserving host upgrade"):return
		spend15.combine+=combine_before-game.mana
		receipt15.append({"action":"fill_host_upgrade","tower":chosen.tid,"mana":before-game.mana,"reason":"highest affordable low-grade host while preserving twelve graft nodes and exact tower count"})
		for p in purchased:
			if int(p.tower)==chosen.tid:p.recipe=game.rl.canonical(chosen.rune);p.mana+=before-game.mana

func _case15(c: Dictionary) -> Dictionary:
	var row: Dictionary=c.duplicate(true)
	row["affordable"]=false;row["purchases"]=[];row["waves"]=[]
	var q := 0.0
	var buys: Dictionary=game.economy.rune_buys.duplicate(true)
	for node in c.recipes:q+=_quote(node,buys)
	if not _ok(absf(q-float(c.quote_mana))<0.001,"Python/native purchase quote parity"):return row
	for node in c.recipes:
		var mana_before: float=game.mana
		var index: int=_make(node)
		if index<0:return row
		game.chosen_class="sharpshooter"
		var cell = _best_cell15(c)
		var stones_before: int=game.stones
		if not _ok(cell!=null and game.try_build(cell),"legal paid map placement"):return row
		var tower = game.towers.back()
		if not _ok(game.socket(tower,index),"native socket"):return row
		spend15.towers+=stones_before-game.stones
		row.purchases.append({"tower":tower.tid,"recipe":game.rl.canonical(tower.rune),"mana":mana_before-game.mana,"stones":stones_before-game.stones,"cell":[cell.x,cell.y]})
	spend15.grafts=float(c.mana_budget)-game.mana-spend15.runes-spend15.combine
	_fill15(c,row.purchases)
	# Wallet model keeps a fixed reserve for a bounded realistic stock sample.
	_rarity15(c,float(c.target_stones) if str(c.budget_model)=="matched" else float(c.stone_budget))
	var authored := 0
	var node_keys: Dictionary={}
	for tower in game.towers:
		authored+=game.rl.node_size(tower.rune)-1
		for op in game.rl.walk(tower.compiled.ops):
			if int(op.depth)>0:node_keys[str(tower.tid)+"|"+str(op.uid).rsplit(".",true,1)[0]]=true
		for p in row.purchases:
			if int(p.tower)==tower.tid:
				p["class"]=tower.tower_class;p["rarity"]=tower.rarity;p["rolls"]=tower.rolls;p["range_tiles"]=tower.range_tiles()
				var covered := 0
				for path_cell in game.map.path:
					if Vector2(tower.cell).distance_squared_to(Vector2(path_cell))<=pow(tower.range_tiles(),2):covered+=1
				p["covered_path_cells"]=covered
	if not _ok(authored==12 and game.towers.size()==int(c.towers),"exact layout shape after all paid transactions"):return row
	row.merge({"affordable":true,"spent_mana":float(c.mana_budget)-game.mana,"spent_stones":int(c.stone_budget)-game.stones,"unspent_mana":game.mana,"unspent_stones":game.stones,"receipts":receipt15.duplicate(true),"sinks":spend15.duplicate(true),"graft_node_instances":authored,"geometry_seed":game.seed_value,"path_tiles":game.map.path.size(),"castle_hp_start":game.castle_hp})
	row["matched_mana_residual"]=float(c.target_mana)-float(row.spent_mana)
	row["matched_stones_residual"]=float(c.target_stones)-float(row.spent_stones)
	var enemy_seconds := 0.0
	var frozen_seconds := 0.0
	var slowed_seconds := 0.0
	var either_seconds := 0.0
	var frames := 0
	for n in 5:
		game.countdown=0.0
		var stats0: Dictionary=game.combat.stats.duplicate(true)
		var damage0: float=game.combat.damage_real
		var hp0: int=game.castle_hp
		var t0: float=game.now
		game.start_wave()
		var composition := {}
		for kind in game.wave_plan(game.wave):composition[kind]=int(composition.get(kind,0))+1
		while game.wave_state in ["spawning","fighting"] and game.now-t0<float(c.wave_seconds):
			game._process(DT15);game.vfx._process(DT15)
			for tween in get_processed_tweens():
				if tween.is_valid():tween.pause();tween.custom_step(DT15)
			for enemy in game.enemies:
				if not enemy.alive or enemy.leaked:continue
				enemy_seconds+=DT15
				var frozen: bool=game.now<enemy.frozen_until
				var slowed: bool=not frozen and enemy.get_all("slow").any(func(status):return float(status.pct)>0.0)
				if frozen:frozen_seconds+=DT15
				if slowed:slowed_seconds+=DT15
				if frozen or slowed:either_seconds+=DT15
			frames+=1
			if frames%120==0:await process_frame
		var cleared: bool=game.wave_state in ["build","travel"]
		row.waves.append({"wave":game.wave,"cleared":cleared,"duration_s":game.now-t0,"castle_hp_start":hp0,"castle_hp_end":game.castle_hp,"leaks":int(game.combat.stats.get("leak",0))-int(stats0.get("leak",0)),"kills":int(game.combat.stats.get("kill",0))-int(stats0.get("kill",0)),"damage_real":game.combat.damage_real-damage0,"composition":composition})
		if not cleared:break
		if game.wave_state=="travel" and n<4:game.wave_state="build"
	var firing: Dictionary=game.combat.fired_node_instances
	var never: Array=[]
	for key in node_keys:
		if not firing.has(key):never.append(key)
	never.sort()
	var completed: bool=row.waves.size()==5 and bool(row.waves.back().cleared)
	row.merge({"waves_cleared":row.waves.filter(func(w):return w.cleared).size(),"complete_band":completed,"stop_reason":"time_limit" if game.wave_state in ["spawning","fighting"] else game.wave_state,"castle_hp":game.castle_hp,"leaked":game.combat.stats.get("leak",0),"kills":game.combat.stats.get("kill",0),"damage_real":game.combat.damage_real,"duration_s":game.now,"enemy_seconds":enemy_seconds,"frozen_enemy_seconds":frozen_seconds,"slowed_enemy_seconds":slowed_seconds,"controlled_enemy_seconds":either_seconds,"frozen_share":frozen_seconds/maxf(enemy_seconds,DT15),"slowed_share":slowed_seconds/maxf(enemy_seconds,DT15),"controlled_share":either_seconds/maxf(enemy_seconds,DT15),"fired_graft_node_instances":firing.size(),"never_fired_graft_node_instances":authored-firing.size(),"never_fired_compiled_nodes":never,"fired_node_keys":firing.keys(),"graft_firing_share":float(firing.size())/authored,"damage_per_100_mana":100.0*game.combat.damage_real/maxf(1.0,float(row.spent_mana)),"damage_per_stone":game.combat.damage_real/maxf(1.0,float(row.spent_stones)),"bank_after_combat":{"mana":game.mana,"stones":game.stones},"stats":game.combat.stats})
	return row
