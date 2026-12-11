extends "res://tools/persona_bot.gd"
## Deterministic research policies, not a blind-player evaluation. No grants or immunity.
const Session = preload("res://tools/player_session.gd")
class ProfileSession extends "res://tools/player_session.gd":
	var simulation_step: float=1.0/60.0
	func tick() -> void:
		if game.structures.is_open(): return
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
var opening_recipe_waits: Dictionary = {}
const BodyPacks = preload("res://scripts/packs.gd")
var intent_data: Dictionary = {}
var profile := "average"
var attempt_limit := 120
var map_limit := 3
## Early stop (BA8+): stop before the first wave of this map-1 camp; the novice target is decided by then.
var stop_camp := 0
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
var attempt_serial: int=0
var emergency_attempt: int=-1
var scout_orders: int=0
var scout_mana_at_start: float=0.0
var scout_sequence: int=0
var next_world_action: float=0.0
var novice_scout_trial: bool=false
var structure_trials: Dictionary={}
var merchant_trials: Dictionary={}
var pending_scout: Dictionary={}
var exploration_rows: Array=[]
const SCOUT_ORDER_CAP: int=4
const SCOUT_MANA_CAP: float=60.0
const WORLD_ACTION_INTERVAL: float=2.0
const EMERGENCY_GRADE: int=3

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
		if not _intent_done(game.towers[j],j):
			unfinished+=1
			if reserve==0.0: reserve=float(_recipe_operation(game.towers[j],_opening_node(game.towers[j]) if j<4 else game.rl.parse(_creative(j))).mana_quote)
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
	var recipe_operation: Dictionary={}
	var requirements := {"free_inventory_slots":game.store.free_slots(),"free_armory_slots":game.armory_free_slots(),"mana_quote":0.0,"stone_quote":0,"inventory_slots_required":0}
	match str(c.kind):
		"build":
			requirements.mana_quote=0.0 if owned>=0 else _quote(str(c.rune),1)
			requirements.stone_quote=game.tower_cost()
			requirements.inventory_slots_required=0 if owned>=0 else 1
		"recipe":
			var node: Dictionary=game.rl.parse(str(c.recipe))
			recipe_operation=_recipe_operation(_tower(int(c.tower)),node) if profile=="expert" else {"reuse_root":false,"mana_quote":_recipe_quote(node),"inventory_slots_required":_recipe_space(node),"table_ready":true}
			requirements.merge(recipe_operation,true)
		"upgrade":
			var tower = _tower(int(c.tower))
			if tower!=null:
				requirements.mana_quote=(0.0 if owned_upgrade>=0 else _quote(str(tower.rune.rune),int(tower.rune.grade)))+game.combine_fee(int(tower.rune.grade))
				requirements.inventory_slots_required=1 if owned_upgrade>=0 else int(tower.rune.grade)+2
		"graft":
			var tower = _tower(int(c.tower))
			if tower!=null:
				var donor: Dictionary=game.rl.parse(str(c.donor))
				var native_fee: int=roundi(game.rl.graft_fee(game.rl.node_size(tower.rune)+game.rl.node_size(donor))*game.structures.modifier("graft"))
				requirements.mana_quote=_recipe_quote(donor)+native_fee
				requirements.inventory_slots_required=maxi(2,_recipe_space(donor))
	var success := false
	var ready: bool=game.store.free_slots()>=int(requirements.inventory_slots_required) and _can_pay(float(requirements.mana_quote)) and game.stones>=int(requirements.stone_quote) and bool(requirements.get("table_ready",true))
	if not ready:
		pass # Reject before any recursive purchase/craft mutates the native game.
	elif bool(recipe_operation.get("reuse_root",false)):
		context="recipe"
		graft_depth=0
		var tower = _tower(int(c.tower))
		c["reused_root_recipe"]=game.rl.canonical(tower.rune)
		c["reused_root_grade"]=int(tower.rune.grade)
		c["reused_root_blessed"]=bool(tower.rune.get("blessed",false))
		active_reason+="; graft donors onto existing paid compatible root"
		success=_graft_recipe_root(tower,game.rl.parse(str(c.recipe)))
	elif owned_upgrade>=0:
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
		if not bool(requirements.get("table_ready",true)): rejection="craft table occupied"
		elif int(requirements.free_inventory_slots)<int(requirements.inventory_slots_required): rejection="inventory capacity"
		elif float(before.mana)<float(requirements.mana_quote)+0.000001: rejection="insufficient mana for complete operation"
		elif int(before.stones)<int(requirements.stone_quote): rejection="insufficient stones"
		else: rejection="native eligibility, grade cap, stock or legal explored placement"
	decision_log.append({"map":int(game.campaign.run.map_index),"wave":_logical_wave(),"frame":frame,"time":game.now,"command":c.duplicate(true),"reason":active_reason,"success":success,"rejection":rejection,"requirements":requirements,"wallet_before":before,"wallet_after":{"mana":game.mana,"stones":game.stones},"purchase_range":[first,actions.size()],"defence":_defence_need() if profile=="expert" else {"desired_towers":_goal(),"castle_hp":game.castle_hp}})
	return success

func _emergency_upgrade() -> bool:
	if emergency_attempt==attempt_serial or _opening_reserve()<=0.0: return false
	var need: Dictionary=_defence_need()
	var first_complete: bool=not game.towers.is_empty() and _intent_done(game.towers[0],0)
	var observed_danger: bool=int(need.previous_leaks)+int(need.live_leaks)>0 or game.castle_hp<15
	if not observed_danger and (not bool(need.boss) or not first_complete): return false
	var target: Variant=null
	var best: float=-INF
	for j in mini(4,game.towers.size()):
		var tower: Variant=game.towers[j]
		if tower.rune==null or int(tower.rune.grade)>=EMERGENCY_GRADE: continue
		var score: float=(10000.0 if _intent_done(tower,j) else 0.0)+_coverage(tower.cell,tower.range_tiles())
		if score>best: best=score; target=tower
	if target==null: return false
	var before: Dictionary=target.rune.duplicate(true)
	var command: Dictionary={"kind":"upgrade","tower":target.tid,"frame":frame,"reason":"one emergency root upgrade per attempt, at most G3, on boss forecast or observed leaks before further complete trees","trigger":{"boss":need.boss,"previous_leaks":need.previous_leaks,"live_leaks":need.live_leaks},"grade_ceiling":EMERGENCY_GRADE}
	if not _execute(command): return false
	_require(_recipe_contains(target.rune,before),"emergency combine preserves the existing paid graft tree")
	emergency_attempt=attempt_serial
	commands.append(command)
	return true

## V10: a blocked opening (tree or next position unaffordable) no longer idles the bank: at most
## BLOCKED_UPGRADES per logical wave raise the lowest opening host toward G4. The recipe reuses the
## host at its grade, so this is progress toward the tree, not a detour.
func _blocked_upgrade(opening_count: int) -> bool:
	var key: String="%d:%d"%[game.campaign.run.map_index,_logical_wave()]
	if int(blocked_upgrades.get(key,0))>=BLOCKED_UPGRADES: return false
	var target: Variant=null
	for j in opening_count:
		var t: Variant=game.towers[j]
		if t.rune==null or int(t.rune.grade)>=BLOCKED_GRADE: continue
		if target==null or int(t.rune.grade)<int(target.rune.grade): target=t
	if target==null: return false
	var before: Dictionary=target.rune.duplicate(true)
	var command: Dictionary={"kind":"upgrade","tower":target.tid,"frame":frame,"reason":"V10 blocked opening: raise the lowest opening host instead of idling the bank","grade_ceiling":BLOCKED_GRADE}
	if not _execute(command): return false
	_require(_recipe_contains(target.rune,before),"blocked upgrade preserves the existing paid graft tree")
	blocked_upgrades[key]=int(blocked_upgrades.get(key,0))+1
	commands.append(command)
	return true

func _expert_shop() -> void:
	next_think=game.now+1.0
	# Two G2 backbones supply the opening. Try the first complete deep tree
	# before paying for positions three/four; keep buying those positions if
	# that tree is not affordable yet. No free runes or partial recipe mutation.
	var opening_count: int=mini(4,game.towers.size())
	for j in opening_count:
		var target: Variant=game.towers[j]
		if int(target.rune.grade)>=OPENING_GRADE: continue
		var backbone: Dictionary={"kind":"upgrade","tower":target.tid,"frame":frame,"reason":"opening defender reaches G2; first complete deep tree is attempted after two backbones"}
		if _execute(backbone): commands.append(backbone); return
		# An unavailable upgrade must not veto every other legal purchase.
		break
	var unfinished_opening: bool=false
	# V9: three G2 backbones before the first deep tree (V7 started at two and starved early).
	if opening_count>=3:
		for j in opening_count:
			var target: Variant=game.towers[j]
			if _intent_done(target,j): continue
			unfinished_opening=true
			var opening_recipe: Dictionary={"kind":"recipe","tower":target.tid,"recipe":game.rl.canonical(_opening_node(target)),"frame":frame,"reason":"first deep tree after two G2 backbones, then finish the four measured synergy positions"}
			if _execute(opening_recipe): commands.append(opening_recipe); return
			# Give the first deep purchase a bounded saving window at two bodies.
			# Public danger or insufficient crafting space bypasses the wait.
			if opening_count==2 and j==0 and int(game.towers[0].rune.grade)>=OPENING_GRADE and int(game.towers[1].rune.grade)>=OPENING_GRADE:
				var wait_key: String="%d:%d"%[game.campaign.run.map_index,target.tid]
				if not opening_recipe_waits.has(wait_key): opening_recipe_waits[wait_key]=_logical_wave()
				var wait_need: Dictionary=_defence_need()
				var quiet: bool=int(wait_need.previous_leaks)+int(wait_need.live_leaks)==0 and game.castle_hp>=15
				var has_space: bool=game.store.free_slots()>=int(_recipe_operation(target,_opening_node(target)).inventory_slots_required)
				if quiet and has_space and _logical_wave()-int(opening_recipe_waits[wait_key])<1:
					var reserve_row: Dictionary=decision_log.back().duplicate(true)
					reserve_row.command={"kind":"reserve","tower":target.tid,"frame":frame,"reason":"save for first complete deep tree until next logical wave; boss forecast alone does not cancel saving","release_wave":int(opening_recipe_waits[wait_key])+1,"recipe":opening_recipe.recipe}
					reserve_row.reason=reserve_row.command.reason
					reserve_row.success=true
					reserve_row.rejection=""
					reserve_row.requirements={"free_inventory_slots":game.store.free_slots(),"free_armory_slots":game.armory_free_slots(),"mana_quote":0.0,"stone_quote":0,"inventory_slots_required":0,"target_recipe_mana_quote":float(_recipe_operation(target,_opening_node(target)).mana_quote)}
					decision_log.append(reserve_row)
					return
			break
	if opening_count<4:
		var opening: Dictionary={"kind":"build","rune":"electric","class":"sharpshooter","mana_position":-1,"frame":frame,"reason":"expand toward four measured sharpshooter synergy positions when the next complete tree cannot yet be bought"}
		if _execute(opening): commands.append(opening); return
	# Affordable planned trees precede emergency grade spending. Failed recipe
	# purchases can still buy bounded emergency defence instead of freezing shop.
	if _emergency_upgrade(): return
	if unfinished_opening or opening_count<4:
		var pressure: Dictionary=_defence_need()
		if int(pressure.urgency)>0 and game.towers.size()<int(pressure.desired_towers):
			var relief: Dictionary={"kind":"build","rune":"electric","class":"volley","mana_position":-1,"frame":frame,"reason":"observed leaks, low castle HP or boss forecast permit a fallback firing position while a complete opening tree is blocked"}
			if _execute(relief): commands.append(relief); return
		_blocked_upgrade(opening_count)
		return
	var need: Dictionary=_defence_need()
	var n: int=game.towers.size()
	# Emergency firing positions precede expensive planned crafting. There is
	# no five-tower (or other fixed tower-count) ceiling.
	if n<int(need.desired_towers) and (n<3 or int(need.urgency)>0 or game.mana>float(need.intent_reserve_mana)+120.0):
		var rid := "electric"
		var cls := "volley"
		var why := "defence growth: camp/map pressure, leaks/HP/boss, or bank beyond intent reserve"
		if n >= 4:
			var pick: Array=_counter_pick()
			rid=str(pick[0]); cls=str(pick[1]); why="V9 counter tower for the next five waves: "+str(pick[2])
		var build := {"kind":"build","rune":rid,"class":cls,"mana_position":-1,"frame":frame,"reason":why}
		if _execute(build):
			commands.append(build)
			if n >= 4: game.towers.back().set_meta("counter",rid)
			return
	# Every new position eventually receives a behaviour tree, rather than
	# copying the average bot's twelve shallow upgrades. Failed expensive
	# purchases fall through to affordable defensive improvements.
	for j in range(4,n):
		var t = game.towers[j]
		if _intent_done(t,j): continue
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
			"--stop-camp": stop_camp=int(args[i+1])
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
	for sink in ["towers","runes","grafts","combine","packs","merchant_join","merchant_single","scouting/light","structures"]: sinks[sink]={"mana":0.0,"stones":0.0}
	_run.call_deferred()

func _shop() -> void:
	if game.now < next_think: return
	if game.has_method("can_act") and not game.can_act("shop"): return      # Gameplay V2 D3: combat is read-only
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
	if profile=="novice" and policy.randf()<0.35:
		# V9 hesitation: a novice often leaves the bank untouched (blind test: lost at M1 W15 holding 8 394 mana).
		decision_log.append({"map":int(game.campaign.run.map_index),"wave":_logical_wave(),"time":game.now,"reason":"novice hesitates and keeps the bank","success":false,"command":{"kind":"hesitate"},"wallet_before":{"mana":game.mana,"stones":game.stones},"wallet_after":{"mana":game.mana,"stones":game.stones},"purchase_range":[actions.size(),actions.size()]})
		next_think=game.now+policy.randf_range(2.0,5.0)
		return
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
	if Towers.is_v2_body(item):
		# VN3: a v2 body upgrades a tower of the SAME body: equal grade merges one up, higher grade swaps in.
		var best_v2 = null
		for tower in game.towers:
			if profile == "expert" and tower.body_id != str(item.tower): continue     # the average profile keeps its historical cross-body swaps
			if tower.body_id == str(item.tower) and (int(item.grade) < tower.body_grade or (int(item.grade) == tower.body_grade and tower.body_grade >= 5)): continue
			if best_v2 == null or tower.body_grade < best_v2.body_grade: best_v2 = tower
		return best_v2
	var rarity: Dictionary=Towers.data().rarities[item.rarity]
	var best = null
	var best_score := -INF
	for tower in game.towers:
		# Public class identity preserves the authored firing role. Rarity and
		# socket count alone do not estimate cross-class combat utility.
		if profile=="expert" and str(item.tower)!=tower.tower_class: continue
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
			if str(BodyPacks.data().kinds.get(offer.pack.kind, {}).get("type", ""))!="passive": continue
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
		var v2: Dictionary = offer.get("v2", {})
		if v2.is_empty():
			if str(BodyPacks.data().kinds.get(pack.kind, {}).get("type", "")) != "tower": continue
			var weights: Array=BodyPacks.data().quality_weights[pack.quality].tower
			var possible := false
			var rarities: Array=Towers.data().rarities.keys()
			for rank in weights.size():
				if float(weights[rank])>0.0 and int(Towers.data().rarities[rarities[rank]].slots)>0: possible=true
			if not possible: continue
		elif v2.unit != "tower" or v2.type != "pack":
			continue
		if game.merchants.offer_reason(merchant_id,str(offer.id))!="": continue
		var price: int=game.merchants.price_for(merchant_id,str(offer.id))
		if game.stones<price+reserve: continue
		var before: float=game.mana
		var stones_before: int=game.stones
		if not game.merchants.buy_offer(merchant_id,str(offer.id)): continue
		body_pack_waves[key]=true
		_account("packs",before-game.mana,stones_before-game.stones)
		var pending: Dictionary=game.merchants.pending
		var choices: Array=[]
		for idx in pending.get("options", []).size():
			var item: Dictionary=pending.options[idx]
			var target = _body_upgrade_target(item)
			if target==null: continue
			var score: int
			if Towers.is_v2_body(item):
				score = maxi(1, int(item.grade) - int(target.body_grade))
			else:
				var r: Dictionary=Towers.data().rarities[item.rarity]
				score = int(r.slots)*100+int(r.grade)+(20 if str(item.tower)==target.tower_class else 0)
			choices.append({"index":idx,"score":score})
		choices.sort_custom(func(a,b):return int(a.score)>int(b.score) if a.score!=b.score else int(a.index)<int(b.index))
		var picks: Array=[]
		# offer_reason reserved enough native slots of the pack's actual kind.
		for i in mini(int(pending.get("kept", 0)),choices.size()): picks.append(int(choices[i].index))
		if not pending.is_empty():
			_require(game.merchants.confirm_pack(picks),"confirm paid tower pack")
		actions.append({"kind":"tower_pack","map":game.campaign.run.map_index,"wave":logical_wave,"logical_wave":logical_wave,"time":game.now,"mana":before-game.mana,"stones":stones_before-game.stones,"offer":str(offer.id),"picks":picks,"reason":"advertised body pack can add sockets; reserve one tower cost; keep only paid improving rolls","note":"Paid random outcomes can contain no improving body; those options are declined natively."})
		_use_owned_bodies()
		return true
	return false

const BLOCKED_UPGRADES := 2
const BLOCKED_GRADE := 4
var blocked_upgrades: Dictionary = {}
const SYNERGY_4X3 := "electric2{chain:[fire3:fire_trail{fire_trail:[ice3:freeze{freeze:[water3:hydrostatic_head]}]}]}"  # Water push → hydrostatic_head (2026-12-02 migration)
const OPENING_GRADE: int=2

func _recipe_contains(actual: Variant, planned: Dictionary) -> bool:
	# Grade increases and blessings keep a plan complete; a stale metadata flag
	# never substitutes for the real socketed tree.
	if not actual is Dictionary or str(actual.rune)!=str(planned.rune) or int(actual.grade)<int(planned.grade): return false
	if str(actual.get("pick",""))!=str(planned.get("pick","")): return false
	for ability in planned.grafts:
		var available: Array=actual.grafts.get(ability,[]).duplicate()
		for expected in planned.grafts[ability]:
			var matched: int=-1
			for idx in available.size():
				if _recipe_contains(available[idx],expected): matched=idx; break
			if matched<0: return false
			available.remove_at(matched)
	return true

func _intent_done(tower: Variant, index: int) -> bool:
	if index<4:
		var complete: bool=_recipe_contains(tower.rune,game.rl.parse(SYNERGY_4X3))
		if complete: tower.set_meta("deep_done",true)
		return complete
	return tower.has_meta("deep_done") or tower.has_meta("counter")

## V9: public wave forecasts for the next five waves -> the counter the expert still lacks.
func _counter_pick() -> Array:
	var mix := {}
	var n0: int=_logical_wave()
	for n in range(n0, n0+5):
		for kind in game.wave_plan(n): mix[kind]=int(mix.get(kind,0))+1
	var total: int=0
	for k in mix: total+=int(mix[k])
	var have := {}
	for t in game.towers:
		if t.has_meta("counter"): have[str(t.get_meta("counter"))]=true
	var wants: Array=[]
	if int(mix.get("shielded",0))>0 or int(mix.get("brute",0))*5>=maxi(1,total): wants.append(["stone","focus","shielded/armoured: shred and heavy hits"])
	if int(mix.get("support",0))>0: wants.append(["poison","volley","support healing: poison suppresses heals"])
	if int(mix.get("mage",0))>0 or int(mix.get("fast",0))*3>=maxi(1,total): wants.append(["ice","trapper","fast / hasted army: slow and freeze"])
	if int(mix.get("boss",0))>0: wants.append(["stone","focus","boss: single-target heavy hits"])
	for w in wants:
		if not have.has(str(w[0])): return w
	return ["electric","volley","no missing counter: general crowd damage"] if wants.is_empty() else wants[0]

func _opening_node(tower: Variant) -> Dictionary:
	var planned: Dictionary=game.rl.parse(SYNERGY_4X3)
	if tower.rune!=null: planned.grade=maxi(int(planned.grade),int(tower.rune.grade))
	return planned

func _opening_reserve() -> float:
	if profile!="expert": return 0.0
	for j in mini(4,game.towers.size()):
		if not _intent_done(game.towers[j],j): return float(_recipe_operation(game.towers[j],_opening_node(game.towers[j])).mana_quote)
	return _quote("electric",1) if game.towers.size()<4 else 0.0

func _creative(j: int) -> String:
	# Build the measured good deep synergy chain (4 towers x 3 layers) from craft_target.py
	if j < 4:
		return SYNERGY_4X3
	return str(intent_data.builds[[0,5,1,2,3,4][j%6]].towers[0])

## Quote exactly the transactions that will execute, using one purchase-counter snapshot.
## Reuse only a plain compatible host: replacement remains the path for an existing graft tree.
func _recipe_operation(tower: Variant, planned: Dictionary) -> Dictionary:
	var reuse: bool=_reusable_recipe_root(tower,planned)
	var out := {"reuse_root":reuse,"mana_quote":0.0,"inventory_slots_required":0,"table_ready":true}
	if not reuse:
		out.mana_quote=_recipe_quote(planned)
		out.inventory_slots_required=_recipe_space(planned)
		return out
	out.table_ready=game.craft.base==null and game.craft.pending.is_empty() and game.craft.output==null
	var counters: Dictionary=game.economy.rune_buys.duplicate(true)
	var size: int=game.rl.node_size(tower.rune)
	var slots: int=0
	var total: float=0.0
	for ability in planned.grafts:
		for donor in planned.grafts[ability]:
			total+=_quote_tree(donor,counters)
			size+=game.rl.node_size(donor)
			total+=roundi(game.rl.graft_fee(size)*game.structures.modifier("graft"))
			# Keep host socketed while making a donor; one free cell must remain to unsocket it.
			slots=maxi(slots,maxi(2,_recipe_space(donor)))
	out.mana_quote=total
	out.inventory_slots_required=slots
	return out

func _reusable_recipe_root(tower: Variant, planned: Dictionary) -> bool:
	if tower==null or not tower.rune is Dictionary or planned.has("error"): return false
	var actual: Dictionary=tower.rune
	if str(actual.rune)!=str(planned.rune) or int(actual.grade)<int(planned.grade) or str(actual.get("pick",""))!=str(planned.get("pick","")): return false
	for donors in actual.grafts.values():
		if not donors.is_empty(): return false
	for ability in planned.grafts:
		if not game.open_abilities(actual).any(func(a): return str(a.id)==str(ability)): return false
		for donor in planned.grafts[ability]:
			if not _recipe_selection_preserved(donor): return false
	return true

func _recipe_selection_preserved(node: Dictionary) -> bool:
	var pick: String=str(node.get("pick",""))
	if pick=="": pick=game.store.default_pick(node)
	# Avoid native v3 branch returns: a different/legacy recipe uses the historical replacement path.
	if not game.store.pick_valid(node,pick) or not game.store.pick_returns(node,pick).is_empty(): return false
	for donors in node.grafts.values():
		for child in donors:
			if not _recipe_selection_preserved(child): return false
	return true

func _graft_recipe_root(tower: Variant, planned: Dictionary) -> bool:
	# _execute preflights the COMPLETE quote and peak capacity before the first purchase.
	for ability in planned.grafts:
		for donor in planned.grafts[ability]:
			var donor_i: int=_make_recipe(donor,1)
			if failed: return false
			var host_i: int=game.inventory.find(null)
			_require(host_i>=0 and game.unsocket(tower) and game.craft_set_base(host_i) and game.craft_add(str(ability),donor_i,str(donor.get("pick",""))),"reuse paid recipe root through native craft")
			if failed: return false
			var before: float=game.mana
			_require(game.do_craft() and game.socket_output(tower),"resocket grafted paid root")
			graft_depth=1
			_record("graft",before,game.stones,str(ability)+":"+str(donor.get("pick",""))+":reused_root")
			graft_depth=0
			if failed: return false
	tower.set_meta("deep_done",true)
	return true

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

## Match native economy and structure curses, including rounding each G1 purchase and
## each separate graft transaction. The historical persona quote predates structures.
func _quote(rid: String, grade: int) -> float:
	return _quote_tree({"rune":rid,"grade":grade,"grafts":{}},game.economy.rune_buys.duplicate(true))

func _quote_tree(node: Dictionary, counters: Dictionary) -> float:
	var rid: String=str(node.rune)
	var grade: int=int(node.grade)
	var shop: Dictionary=game.spec.economy.shop
	var base: float=float(game.spec.economy.rune_buy_g1_mana[game.spec.runes[rid].buy])
	var bought: int=int(counters.get(rid,0))
	var count: int=int(pow(2,grade-1))
	var merchant_mult: float=game.structures.modifier("merchant")
	var graft_mult: float=game.structures.modifier("graft")
	var total: float=0.0
	for i in count:
		total+=roundi(base*minf(pow(float(shop.rune_price_growth),bought+i),float(shop.rune_price_max_mult))*merchant_mult)
	counters[rid]=bought+count
	for g in range(1,grade): total+=game.combine_fee(g)*int(pow(2,grade-g-1))
	var size: int=1
	for ability in node.grafts:
		for donor in node.grafts[ability]:
			total+=_quote_tree(donor,counters)
			size+=game.rl.node_size(donor)
			total+=roundi(game.rl.graft_fee(size)*graft_mult)
	return total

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
				# A novice chooses randomly among useful legal cells. A completely
				# disconnected tower is an invalid defence policy, not low skill.
				if _coverage(c)<=0.0: continue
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

## Decisions the game opens by itself (boss artifact offer, boss reveal) pause the run until answered.
## Take the first enabled option, else leave; bounded like the structure loop.
func _close_native_decisions() -> void:
	var steps: int=0
	while game.structures.is_open() and steps<8:
		steps+=1
		var view: Dictionary=game.structures.decision_view()
		var options: Array=view.get("options",[])
		var mode: String=str(game.structures.meta().decision.get("mode",""))
		var choice: int=int(view.get("default_option",-1))
		if choice < 0:
			choice=0 if mode == "receipt" else -1
			for idx in options.size():
				if not bool(options[idx].get("disabled",false)): choice=idx; break
		var result: Dictionary=session.apply({"type":"choose","index":choice} if choice>=0 else {"type":"cancel"})
		decision_log.append({"map":int(game.campaign.run.map_index),"wave":_logical_wave(),"frame":frame,"time":game.now,"command":{"kind":"native_decision","mode":mode,"choice":choice},"reason":"answer a game-opened decision so the run can continue","ok":bool(result.get("ok",false))})
		if not bool(result.get("ok",false)):
			if bool(view.get("cancel",false)): session.apply({"type":"cancel"})
			else: break

func _world_actions() -> void:
	_close_native_decisions()
	if game.now<next_world_action: return
	next_world_action=game.now+WORLD_ACTION_INTERVAL
	_finish_scout()
	for id in game.merchants.traveling:
		if not game.merchants.active(id): continue
		var key := "%d:%s" % [game.campaign.run.map_index,id]
		if not discovered.has(key):
			discovered[key]=true
			discovery_rows.append({"map":game.campaign.run.map_index,"wave":game.wave,"merchant":id,"exploration_mana":sinks.get("scouting/light",{}).get("mana",0.0)})
		if profile == "novice": continue
		var visit: String="%d:%s"%[attempt_serial,id]
		if merchant_trials.has(visit): continue
		merchant_trials[visit]=true
		var mb: float=game.mana
		var sb: int=game.stones
		if game.merchants.recruit_reason(id)=="":
			game.merchants.recruit(id)
			_account("merchant_join",mb-game.mana,sb-game.stones)
			actions.append({"kind":"merchant_join","map":int(game.campaign.run.map_index),"wave":game.wave,"logical_wave":_logical_wave(),"time":game.now,"mana":mb-game.mana,"stones":sb-game.stones,"merchant":id,"reason":"recruit visible affordable merchant to access its stock"})
		for offer in game.merchants.offers_for(id):
			if str(offer.type)=="pack" or game.merchants.offer_reason(id,str(offer.id))!="": continue
			if profile=="expert" and str(offer.currency)=="mana" and game.mana-game.merchants.price_for(id,str(offer.id))<_opening_reserve(): continue
			mb=game.mana; sb=game.stones
			if game.merchants.buy_offer(id,str(offer.id)):
				_account("merchant_single",mb-game.mana,sb-game.stones)
				actions.append({"kind":"merchant_single","map":int(game.campaign.run.map_index),"wave":game.wave,"logical_wave":_logical_wave(),"time":game.now,"mana":mb-game.mana,"stones":sb-game.stones,"merchant":id,"offer":str(offer.id),"reason":"buy affordable advertised non-pack stock for native inventory"})
				break
	_handle_structures()
	_scout()

func _known_pois() -> Dictionary:
	var counts: Dictionary={}
	for poi in game.map.get("pois",[]):
		if not game.cell_visible(poi.cell): continue
		var kind: String=str(poi.kind)
		counts[kind]=int(counts.get(kind,0))+1
	return counts

func _finish_scout() -> void:
	if pending_scout.is_empty(): return
	var same_map: bool=int(pending_scout.map)==int(game.campaign.run.map_index)
	if same_map and game.world_rt.probe.moving(): return
	pending_scout["completion"]="arrived" if same_map else "map_transition"
	pending_scout["actual_mana"]=float(sinks["scouting/light"].mana)-float(pending_scout.scout_mana_before)
	pending_scout["revealed_delta"]=maxi(0,game.world_rt.revealed_total-int(pending_scout.revealed_before)) if same_map else null
	pending_scout["known_pois_after"]=_known_pois() if same_map else {}
	exploration_rows.append(pending_scout.duplicate(true))
	pending_scout={}

func _frontier_gain(cell: Vector2i) -> int:
	var radius: float=game.world_rt.probe.sight_radius
	var extent: int=ceili(radius)
	var gain: int=0
	for y in range(cell.y-extent,cell.y+extent+1):
		for x in range(cell.x-extent,cell.x+extent+1):
			var candidate: Vector2i=Vector2i(x,y)
			if game.in_map(candidate) and Vector2(candidate-cell).length()<=radius and not game.cell_visible(candidate): gain+=1
	return gain

func _scout() -> void:
	# Only revealed terrain informs destinations. Candidate cells border known
	# terrain; no hidden POI coordinate or hidden route branch is inspected.
	if game.world_rt.probe.moving(): return
	if profile=="novice":
		if novice_scout_trial: return
		novice_scout_trial=true
		if game.wave%5!=3 or policy.randf()>0.25 or game.mana<100.0: return
	if scout_orders>=(1 if profile=="novice" else SCOUT_ORDER_CAP): return
	var remaining: float=SCOUT_MANA_CAP-(float(sinks["scouting/light"].mana)-scout_mana_at_start)
	var reserve: float=40.0+(_opening_reserve() if profile=="expert" else 0.0)
	var available: float=minf(remaining,maxf(0.0,game.mana-reserve))
	if available<=0.0: return
	var visible_route: Dictionary={}
	for p in game.map.path:
		if game.cell_visible(p): visible_route[p]=true
	var frontier: Dictionary={}
	for y in game.map.size.y:
		for x in game.map.size.x:
			var known: Vector2i=Vector2i(x,y)
			if not game.cell_visible(known): continue
			for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var unknown: Vector2i=known+offset
				if not game.in_map(unknown) or game.cell_visible(unknown): continue
				frontier[unknown]=bool(frontier.get(unknown,false)) or visible_route.has(known)
	var mode: String="route" if scout_sequence%3==0 else "side"
	var candidates: Array=[]
	var route_available: bool=false
	for cell in frontier:
		var trip: float=Vector2(cell).distance_to(game.world_rt.probe.pos)*game.world_rt.probe.mana_per_tile
		if trip>available: continue
		var distance: float=INF
		for known_path in visible_route:
			distance=minf(distance,Vector2(cell-known_path).length())
		var gain: int=_frontier_gain(cell)
		candidates.append({"cell":cell,"trip":trip,"gain":gain,"route":bool(frontier[cell]),"route_distance":minf(12.0,distance)})
		if bool(frontier[cell]): route_available=true
	if mode=="route" and not route_available: mode="side"
	var selected: Dictionary={}
	var best: float=-INF
	for candidate in candidates:
		if mode=="route" and not bool(candidate.route): continue
		var score: float=-float(candidate.trip) if mode=="route" else float(candidate.gain)/(1.0+float(candidate.trip))+1.5*float(candidate.route_distance)
		if score>best: best=score; selected=candidate
	if selected.is_empty(): return
	var cell: Vector2i=selected.cell
	var command: Dictionary={"type":"scout","cell":[cell.x,cell.y]}
	var result: Dictionary=session.apply(command)
	var order: Dictionary={"kind":"scout_order","map":int(game.campaign.run.map_index),"wave":game.wave,"logical_wave":_logical_wave(),"attempt":attempt_serial,"time":game.now,"mana":0.0,"stones":0,"target":command.cell,"success":result.ok,"reason":"bounded public fog-frontier exploration; one route leg then two side-area legs; actual flight mana is charged per tick","mode":mode,"trip_quote":selected.trip,"expected_new_cells":selected.gain,"intent_and_wallet_reserve":reserve,"remaining_wave_mana_budget":remaining,"order_cap":SCOUT_ORDER_CAP,"mana_cap":SCOUT_MANA_CAP,"revealed_before":game.world_rt.revealed_total,"known_pois_before":_known_pois(),"scout_mana_before":float(sinks["scouting/light"].mana)}
	actions.append(order)
	if bool(result.ok):
		scout_orders+=1
		scout_sequence+=1
		pending_scout=order

func _stone_value() -> float:
	# Public opportunity cost: stones are worth more while a body is missing.
	var demand: float=1.0 if game.towers.size()<_goal() else 0.25
	return demand * float(game.spec.economy.mana_per_stone)

func _reward_value(expected: Dictionary, depth: int=0) -> float:
	var rune_value: float=0.0
	var grade: int=int(game.structures.reward_config("rune",depth).get("grade",1))
	for rid in game.spec.runes: rune_value+=_quote(str(rid),grade)
	rune_value/=maxi(1,game.spec.runes.size())
	var support_value: float=float(game.tower_cost())*_stone_value()
	var has_socket: bool=game.towers.any(func(t): return t.passives.any(func(p): return p==null))
	return float(expected.get("mana",0.0))+float(expected.get("stones",0.0))*_stone_value()+float(expected.get("rune",0.0))*rune_value+float(expected.get("body",0.0))*support_value+float(expected.get("passive",0.0))*support_value*(0.5 if has_socket else 0.0)

func _structure_evaluation(kind: String, depth: int=0, rights: int=1) -> Dictionary:
	var cost: Dictionary=game.structures.costs(kind,depth)
	var expected: Dictionary=game.structures.expected_rewards(kind,depth)
	var value: float=_reward_value(expected,depth)*rights
	return {"cost":cost,"expected_rewards":expected,"expected_value_mana":value,"net_value_mana":value-float(cost.mana)-float(cost.stones)*_stone_value(),"intent_reserve_mana":_opening_reserve()}

func _structure_action(command: Dictionary, id: String, kind: String, why: String, evidence: Dictionary={}) -> Dictionary:
	# Record each native transaction separately. One cave payment plus a mana
	# reward can have a positive wallet delta while still spending real mana.
	var before: Dictionary={"mana":game.mana,"stones":game.stones}
	var state_before: Dictionary=game.structures.state(id).duplicate(true)
	var curses_before: int=game.structure_run.curses.size()
	var first: int=actions.size()
	var result: Dictionary=session.apply(command)
	var after: Dictionary={"mana":game.mana,"stones":game.stones}
	var state_after: Dictionary=game.structures.state(id)
	var gross: Dictionary={"mana":0.0,"stones":0.0}
	var earned: Dictionary={"mana":0.0,"stones":0.0}
	var outcomes: Array=[]
	var running_mana: float=float(before.mana)
	var history: Array=state_after.get("history",[])
	for idx in range(state_before.get("history",[]).size(),history.size()):
		var transaction: Dictionary=history[idx].duplicate(true)
		gross.mana+=float(transaction.get("cost",0.0))
		gross.stones+=float(transaction.get("stone_cost",0))
		running_mana-=float(transaction.get("cost",0.0))
		for reward in transaction.get("rewards",[]):
			match str(reward.kind):
				"mana": earned.mana+=float(reward.amount); running_mana+=float(reward.amount)
				"stones": earned.stones+=float(reward.amount)
				"trap":
					if kind=="cave": continue   # a cave trap burns the bag, not the wallet
					var loss: float=minf(running_mana,float(reward.amount))
					gross.mana+=loss; running_mana-=loss
					reward["actual_mana_loss"]=loss
		outcomes.append(transaction)
	if kind=="cave" and not outcomes.is_empty():
		# Cave loot waits in the bag and reaches the wallet only when carried out (leave / floor);
		# a trap burns it. Income is therefore exactly what this action moved into the wallet.
		for currency in ["mana","stones"]:
			earned[currency]=maxf(0.0,float(after[currency])-float(before[currency])+float(gross[currency]))
	if outcomes.is_empty():
		# Tribe payments and Seraph admission have no reward-history entry.
		for currency in ["mana","stones"]:
			gross[currency]=maxf(0.0,float(before[currency])-float(after[currency]))
			earned[currency]=maxf(0.0,float(after[currency])-float(before[currency]))
	_account("structures",float(gross.mana),float(gross.stones))
	total_income.mana+=float(earned.mana)
	total_income.stones+=float(earned.stones)
	var residual: Dictionary={}
	for currency in ["mana","stones"]:
		residual[currency]=float(after[currency])-float(before[currency])+float(gross[currency])-float(earned[currency])
		_require(absf(float(residual[currency]))<0.00001,"structure gross currency conservation: "+currency)
	var outcome: Dictionary={"transactions":outcomes,"depth_before":state_before.get("depth",0),"depth_after":state_after.get("depth",0),"used":state_after.get("used",false),"vanished":state_after.get("vanished",false),"new_curses":game.structure_run.curses.slice(curses_before),"message":game.message}
	actions.append({"kind":str(command.type),"map":int(game.campaign.run.map_index),"wave":game.wave,"logical_wave":_logical_wave(),"time":game.now,"poi":id,"structure_kind":kind,"command":command.duplicate(true),"reason":why,"success":result.ok,"rejection":result.get("reason",""),"mana":gross.mana,"stones":gross.stones,"earned":earned,"outcome":outcome,"wallet_before":before,"wallet_after":after})
	decision_log.append({"map":int(game.campaign.run.map_index),"wave":_logical_wave(),"frame":frame,"time":game.now,"command":command.duplicate(true),"poi":id,"structure_kind":kind,"reason":why,"success":result.ok,"rejection":result.get("reason",""),"evidence":evidence.duplicate(true),"gross_spent":gross,"gross_earned":earned,"wallet_residual":residual,"outcome":outcome,"wallet_before":before,"wallet_after":after,"purchase_range":[first,actions.size()]})
	return result

func _handle_structures() -> void:
	if game.world_rt==null: return
	for p in game.map.get("pois",[]):
		# Filter visibility before reading this POI's identity, kind or state.
		if not game.cell_visible(p.cell): continue
		var id: String=str(p.id)
		var kind: String=str(p.kind)
		if not game.structures.data().kinds.has(kind): continue
		var state: Dictionary=game.structures.state(id)
		if bool(state.get("used",false)) or bool(state.get("vanished",false)): continue
		var trial: String="%d:%s"%[attempt_serial,id]
		if structure_trials.has(trial): continue
		structure_trials[trial]=true
		var evaluation: Dictionary=_structure_evaluation(kind,int(state.depth),int(state.rights))
		var cost: Dictionary=evaluation.cost
		var willing: bool=false
		var why: String=""
		if profile=="novice":
			willing=policy.randf()<0.25
			why="rare seeded novice curiosity; enabled choices are random"
		elif profile=="average":
			willing=kind in ["caravan","runestone"] or (kind=="tribe" and game.stones>=game.tower_cost()+int(cost.stones)) or (kind=="cave" and game.mana>=300.0+float(cost.mana)) or (kind=="altar" and game.castle_hp>=15 and game.structure_run.curses.is_empty() and not game.towers.is_empty())
			why="simple reader rule: claim finds, retain one tower, two cave floors, one safe-health blessing"
		else:
			willing=kind in ["caravan","runestone"] or (kind=="tribe" and game.stones>=game.tower_cost()+int(cost.stones)) or (kind=="cave" and float(evaluation.net_value_mana)>0.0 and game.mana>=float(cost.mana)+float(evaluation.intent_reserve_mana)+40.0 and game.stones>=int(cost.stones)+game.tower_cost()) or (kind=="altar" and game.castle_hp>=12 and game.structure_run.curses.size()<2 and game.inv_free_slots()>=6 and game.towers.any(func(t): return _depth(t.rune)>=2))
			why="value-aware public reward pool, marginal depth price, defence/crafting reserve and curse exposure"
		decision_log.append({"map":int(game.campaign.run.map_index),"wave":_logical_wave(),"frame":frame,"time":game.now,"command":{"kind":"structure_consider","poi":id,"structure_kind":kind},"reason":why,"will_interact":willing,"evidence":evaluation,"wallet_before":{"mana":game.mana,"stones":game.stones},"purchase_range":[actions.size(),actions.size()]})
		if not willing: continue
		var opened: Dictionary=_structure_action({"type":"interact_poi","poi":id},id,kind,why,evaluation)
		if not bool(opened.ok): continue
		var steps: int=0
		while game.structures.is_open() and steps<24:
			steps+=1
			var view: Dictionary=game.structures.decision_view()
			var options: Array=view.get("options",[])
			var mode: String=str(game.structures.meta().decision.get("mode",""))
			var enabled: Array=[]
			for idx in options.size():
				if not bool(options[idx].get("disabled",false)): enabled.append(idx)
			var choice: int=int(view.get("default_option",0 if mode == "receipt" else -1))
			state=game.structures.state(id)
			evaluation=_structure_evaluation(kind,int(state.depth),int(state.rights))
			if choice < 0 and not enabled.is_empty():
				if mode in ["receipt","reveal","seraph","artifact"]: choice=int(enabled[0])
				elif profile=="novice":
					if kind!="cave" or int(state.depth)<1: choice=int(enabled[policy.randi_range(0,enabled.size()-1)])
				elif kind=="cave":
					if profile=="average" and int(state.depth)<2: choice=int(enabled[0])
					elif profile=="expert" and float(evaluation.net_value_mana)>0.0 and game.mana>=float(evaluation.cost.mana)+float(evaluation.intent_reserve_mana)+40.0 and game.stones>=int(evaluation.cost.stones)+game.tower_cost(): choice=int(enabled[0])
				elif kind=="runestone":
					if not state.pending.is_empty(): choice=int(enabled[0])
					elif profile=="average": choice=1 if game.stones<game.tower_cost()*2 else 0
					else:
						var best_value: float=-INF
						var rewards: Array=game.structures.reward_pool("runestone",int(state.depth))
						for idx in enabled:
							var value: float=_reward_value(game.structures.expected_rewards(str(rewards[int(idx)]),int(state.depth)),int(state.depth))
							if value>best_value: best_value=value; choice=int(idx)
				elif kind=="altar":
					var targets: Array=game.structures.meta().decision.get("targets",[])
					var best_value: float=-INF
					for idx in enabled:
						# the altar's last row can be a plain leave/continue row with no rune target
						if int(idx)>=targets.size(): continue
						var target: Dictionary=targets[int(idx)]
						var rune: Variant=game.inventory[int(target.inventory)] if target.has("inventory") else _tower(int(target.tower)).rune
						var value: float=_recipe_quote(rune) if profile=="expert" else -float(idx)
						if profile=="expert" and (int(rune.grade)<2 or _depth(rune)<2): continue
						if value>best_value: best_value=value; choice=int(idx)
				else: choice=int(enabled[0])
			var command: Dictionary={"type":"choose","index":choice} if choice>=0 else {"type":"cancel"}
			evaluation["options"]=options.duplicate(true)
			evaluation["mode"]=mode
			var result: Dictionary=_structure_action(command,id,kind,why+"; "+mode,evaluation)
			if not bool(result.ok):
				if bool(view.get("cancel",false)): _structure_action({"type":"cancel"},id,kind,"leave after native rejection")
				break
		if game.structures.is_open():
			_require(false,"structure decision exceeded bounded choice steps")
			return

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
		if game.wave_state=="lost": reason="castle_lost"; break
		if game.wave_state=="travel" and int(game.campaign.run.map_index)>=map_limit: reason="map_limit"; break
		if stop_camp > 0 and game.wave_state=="build" and int(game.campaign.run.map_index)==1 and game.camps.owner(game.wave+1)+1 >= stop_camp: reason="decided_stop"; break
		var start_mana: float=game.mana
		var start_stones: int=game.stones
		var income_before: Dictionary=total_income.duplicate(true)
		var spending_before: Dictionary=total_outflow.duplicate(true)
		var sink_before: Dictionary=sinks.duplicate(true)
		var purchase_start: int=actions.size()
		var decision_start: int=decision_log.size()
		if game.wave_state=="travel":
			# Resume the native transition without unaccounted simulation ticks.
			await session.turn([],session.elapsed,false)
			var transition_cost: Dictionary={"mana":maxf(0.0,start_mana-game.mana),"stones":maxi(0,start_stones-game.stones)}
			_account("map_transition",float(transition_cost.mana),float(transition_cost.stones))
			total_income.mana+=maxf(0.0,game.mana-start_mana)
			total_income.stones+=maxi(0,game.stones-start_stones)
			actions.append({"kind":"map_transition","map":int(game.campaign.run.map_index),"wave":game.wave,"logical_wave":_logical_wave(),"time":game.now,"mana":transition_cost.mana,"stones":transition_cost.stones,"reason":"native map carry and transition; included in next wave ledger"})
			next_think=0.0
		var stats_before: Dictionary=game.combat.stats.duplicate(true)
		var map_index: int=game.campaign.run.map_index
		attempt_serial=attempt+1
		scout_orders=0
		scout_mana_at_start=float(sinks["scouting/light"].mana)
		novice_scout_trial=false
		next_world_action=game.now
		structure_trials.clear()
		merchant_trials.clear()
		var defence_start: Dictionary=_defence_need() if profile=="expert" else {"desired_towers":_goal(),"castle_hp":game.castle_hp}
		# Several thinking opportunities in build phase; no invented passive-income wait.
		# V9: a novice thinks only 1-3 times per build phase (its own delays and hesitation apply);
		# the other profiles keep 12 opportunities.
		var decisions: int=policy.randi_range(1,3) if profile=="novice" else 12
		for decision in decisions:
			next_think=game.now
			_shop()
			if failed: return
		_world_actions()
		if failed: return
		_close_native_decisions()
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
			if game.structures.is_open(): _close_native_decisions()
			_tick()
			if game.wave_state in ["spawning","fighting"] and not game.world_rt.probe.moving():
				_world_actions()
				if failed: return
			wave_ticks+=1
			stalled_ticks=stalled_ticks+1 if game.now<=previous_now else 0
			if frame%600==0:
				print("PROFILE_PROGRESS ",profile," seed=",bot_seed," map=",map_index," wave=",wave_number," now=",game.now," paused=",game.paused," speed=",game.speed," enemies=",game.enemies.size()," phase=",game.wave_state)
			if frame%100==0: await process_frame
			if game.wave_state not in ["spawning","fighting"]: break
			if stalled_ticks>=120: reason="simulation_stalled"; break
			if wave_ticks>=ceili(1200.0/simulation_step) or game.now-start_time>1200.0: reason="wave_timeout"; break
			if Time.get_ticks_msec()-wall_started>=wall_seconds*1000.0: reason="wall_time_cap"; break
		_finish_scout()
		var per_sink := {}
		for key in sinks:
			var old: Dictionary=sink_before.get(key,{"mana":0.0,"stones":0.0})
			per_sink[key]={"mana":sinks[key].mana-old.mana,"stones":sinks[key].stones-old.stones}
		var real_damage := 0.0
		for key in game.combat.stats:
			if str(key).begins_with("real."): real_damage+=float(game.combat.stats[key])-float(stats_before.get(key,0.0))
		ledger.append({"map":map_index,"camp":game.camps.owner(wave_number)+1,"wave":wave_number,"phase":game.wave_state,"kills":int(game.combat.stats.get("kill",0))-int(stats_before.get("kill",0)),"leaks":int(game.combat.stats.get("leak",0))-int(stats_before.get("leak",0)),"cumulative_leaks":int(game.combat.stats.get("leak",0)),"castle_hp":game.castle_hp,"duration":game.now-start_time,"real_damage":real_damage,"wallet_start":{"mana":start_mana,"stones":start_stones},"wallet_end":{"mana":game.mana,"stones":game.stones},"earned":{"mana":total_income.mana-income_before.mana,"stones":total_income.stones-income_before.stones},"spent":{"mana":total_outflow.mana-spending_before.mana,"stones":total_outflow.stones-spending_before.stones},"cumulative_spent":total_outflow.duplicate(true),"sinks":per_sink,"towers":game.towers.size(),"purchase_range":[purchase_start,actions.size()],"decision_range":[decision_start,decision_log.size()],"defence_start":defence_start,"setup":_setup()})
		var row: Dictionary=ledger.back()
		row["wallet_residual"]={}
		for currency in ["mana","stones"]:
			var residual: float=float(row.wallet_start[currency])+float(row.earned[currency])-float(row.spent[currency])-float(row.wallet_end[currency])
			row.wallet_residual[currency]=residual
			_require(absf(residual)<0.00001,"wave currency conservation: "+currency)
		if failed: return
		if wave_number in [5,10,15,20,25]:
			checkpoints.append({"map":map_index,"wave":wave_number,"phase":game.wave_state,"wallet_start":{"mana":start_mana,"stones":start_stones},"wallet_end":{"mana":game.mana,"stones":game.stones},"spent_to_date":total_outflow.duplicate(true),"earned_to_date":total_income.duplicate(true),"purchase_index":actions.size(),"setup":_setup()})
		print("PROFILE_WAVE ",profile," seed=",bot_seed," map=",map_index," wave=",wave_number," hp=",game.castle_hp," state=",game.wave_state)
		var partial := FileAccess.open(out,FileAccess.WRITE)
		partial.store_string(JSON.stringify({"schema":1,"complete":false,"profile":profile,"seed":bot_seed,"waves":ledger}))
		partial.close()
		if reason in ["wave_timeout","simulation_stalled","wall_time_cap"]: break
		if game.wave_state=="lost": reason="castle_lost"; break
	var result := {"schema":2,"policy_version":"phase20-v11-current-stone-value","profile":profile,"policy_persona":persona,"seed":bot_seed,"dt":simulation_step,"stop":reason,"death":ledger.back() if game.wave_state=="lost" else null,"waves":ledger,"purchases":actions,"decisions":decision_log,"checkpoints":checkpoints,"merchant_discoveries":discovery_rows,"exploration_results":exploration_rows,"initial_wallet":initial_wallet,"mana_per_stone":game.spec.economy.mana_per_stone,"final_wallet":{"mana":game.mana,"stones":game.stones},"combat_stats":game.combat.stats,"earned":total_income,"spent":total_outflow,"sinks":sinks,"effective_spec_sha256":JSON.stringify(game.spec).sha256_text(),"effective_towers_sha256":JSON.stringify(Towers.data()).sha256_text(),"effective_campaign_sha256":JSON.stringify(game.campaign.cfg).sha256_text(),"effective_structures_sha256":JSON.stringify(game.structures.data()).sha256_text(),"limits":["Research policy knows public mechanics and wave forecasts; scouting uses revealed terrain and its fog frontier, never hidden POI coordinates. Not a blind-player evaluation.","Paid bodies replace eligible towers natively; at most one castle tower pack per logical wave, with one tower-cost stone reserve. Random packs may yield no upgrade; unused runes may remain in inventory.","Full run ends on death, three cleared maps, or 120 wave attempts."]}
	result["complete"] = true
	var f := FileAccess.open(out,FileAccess.WRITE)
	if f==null: quit(2); return
	f.store_string(JSON.stringify(result,"  ")); f.close()
	if not _write_probe_result():
		quit(2)
		return
	print("PROFILE_RESULT ",profile," seed=",bot_seed," stop=",reason," attempts=",ledger.size())
	game.combat.minis.combat=null
	session.close()
	await process_frame
	quit()

func _write_probe_result() -> bool:
	return true
