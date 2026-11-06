extends "res://tools/profile_bot.gd"
## Controlled native accounting fixture: seeded setup wallet is explicit test funding.
## Policy under test obtains every root/donor through native paid buy/combine/craft APIs.
var checks: Array=[]
var receipts: Array=[]
func _initialize() -> void:
	_tests.call_deferred()
func check(value: bool, reason: String) -> void:
	checks.append({"pass":value,"reason":reason})
	print("V6_CHECK ",value," ",reason)
func snapshot() -> String:
	return JSON.stringify({"game":game.serialize(),"inventory":game.inventory,"craft":game.craft,"counters":game.economy.rune_buys,"spent":spent,"actions":actions.size(),"outflow":total_outflow,"sinks":sinks})
func _tests() -> void:
	profile="expert"; persona="crafter_v2"
	for sink in ["towers","runes","grafts","combine","packs","merchant_join","merchant_single","scouting/light","structures"]: sinks[sink]={"mana":0.0,"stones":0.0}
	session=ProfileSession.new(self); session.start(3); game=session.game
	intent_data=JSON.parse_string(FileAccess.get_file_as_string("res://docs/sandbox/intent_combos/intent_combos.json"))
	game.mana=1000000.0; game.stones=100000
	for i in 4:
		check(_execute({"kind":"build","rune":"electric","class":"volley"}),"paid opening body %d"%i)
		check(_execute({"kind":"upgrade","tower":game.towers.back().tid}),"paid G2 opening root %d"%i)
		if i>=2: check(_execute({"kind":"upgrade","tower":game.towers.back().tid}),"paid G3 opening root %d"%i)
	for i in 4:
		var tower=game.towers[i]
		if i==1 or i==3:
			check(game.rl.bless(tower.rune),"native fixture blessing marker %d"%i)
		if i==2:
			game.structures.apply_curse("greed")
			game.structures.apply_curse("heavy_magic")
		var receipt: Dictionary={"source":"native paid opening root","electric_buys":int(game.economy.rune_buys.get("electric",0)),"before_deep_spent":spent}
		tower.rune["fixture_paid_receipt"]=receipt.duplicate(true)
		var grade: int=int(tower.rune.grade)
		var blessed: bool=bool(tower.rune.get("blessed",false))
		var body_paid: int=int(tower.get_meta("paid"))
		var planned: Dictionary=_opening_node(tower)
		var operation: Dictionary=_recipe_operation(tower,planned)
		var quote: float=float(operation.mana_quote)
		var command: Dictionary={"kind":"recipe","tower":tower.tid,"recipe":game.rl.canonical(planned)}
		check(bool(operation.reuse_root),"compatible paid root is reused %d"%i)
		check(quote<_recipe_quote(planned),"incremental quote excludes root purchase %d"%i)
		check(is_equal_approx(_opening_reserve(),quote) and is_equal_approx(float(_defence_need().intent_reserve_mana),quote),"opening and defence reserve use same incremental quote %d"%i)
		var wallet: float=game.mana
		game.mana=quote-1.0
		var before: String=snapshot()
		check(not _execute(command.duplicate(true)) and snapshot()==before,"insufficient full-operation mana rejects atomically %d"%i)
		game.mana=wallet
		budget=spent+quote-1.0
		before=snapshot()
		check(not _execute(command.duplicate(true)) and snapshot()==before,"insufficient policy budget rejects atomically %d"%i)
		budget=-1.0
		var unlocked: int=game.inv_unlocked
		game.inv_unlocked=int(operation.inventory_slots_required)-1+game.structures.locked_slots()
		before=snapshot()
		check(not _execute(command.duplicate(true)) and snapshot()==before,"insufficient peak capacity rejects atomically %d"%i)
		game.inv_unlocked=unlocked
		var electric_buys: int=int(game.economy.rune_buys.get("electric",0))
		var mana_before: float=game.mana
		var first_action: int=actions.size()
		check(_execute(command.duplicate(true)),"native incremental deep operation %d"%i)
		var paid: float=mana_before-game.mana
		check(is_equal_approx(paid,quote),"exact native quoted vs paid %d cursed=%s"%[i,str(i>=2)])
		check(int(game.economy.rune_buys.get("electric",0))==electric_buys,"no replacement root was purchased %d"%i)
		check(int(tower.rune.grade)==grade and bool(tower.rune.get("blessed",false))==blessed,"root grade and blessing preserved %d"%i)
		check(tower.rune.get("fixture_paid_receipt",{})==receipt and int(tower.get_meta("paid"))==body_paid,"root receipt and paid body metadata preserved %d"%i)
		check(_recipe_contains(tower.rune,planned) and game.rl.node_size(tower.rune)==4 and _intent_done(tower,i),"actual measured four-node three-layer synergy %d"%i)
		check(int(decision_log.back().command.get("reused_root_grade",0))==grade and bool(decision_log.back().requirements.reuse_root),"decision logs root reuse and incremental quote %d"%i)
		check(game.store.free_slots()==game.inventory_limit() and game.craft.base==null and game.craft.pending.is_empty() and game.craft.output==null,"no paid root displaced or table residue %d"%i)
		receipts.append({"index":i,"grade":grade,"blessed":blessed,"curses":game.structure_run.curses.duplicate(),"quoted":quote,"paid":paid,"slots":operation.inventory_slots_required,"purchase_range":[first_action,actions.size()],"actual_recipe":game.rl.canonical(tower.rune)})
	check(game.towers.all(func(t):return _recipe_contains(t.rune,game.rl.parse(SYNERGY_4X3))),"all four V5 synergy positions retain exact authored family plan")
	# Existing graft tree must take the old replacement route; old paid item survives the swap.
	var target=game.towers[0]
	var old: Dictionary=target.rune.duplicate(true)
	var fallback: Dictionary=_recipe_operation(target,_opening_node(target))
	check(not fallback.reuse_root and is_equal_approx(float(fallback.mana_quote),_recipe_quote(_opening_node(target))),"incompatible existing graft tree keeps full replacement quote")
	check(_execute({"kind":"recipe","tower":target.tid,"recipe":game.rl.canonical(_opening_node(target))}),"existing tree takes native replacement path")
	check(game.inventory.any(func(n):return n is Dictionary and n==old),"replacement retains old paid tree in inventory")
	# _execute(build) deliberately sockets already-paid loose items first. Park the
	# retained full tree in a paid new body before requesting a genuinely plain root.
	check(_execute({"kind":"build","rune":"electric","class":"volley"}),"park retained paid full tree through owned-item reuse")
	check(game.towers.back().rune==old and game.inventory.all(func(n):return n==null),"old paid tree remains owned in parked body")
	# Generic caller without an authored pick uses the same native default selection as _make_recipe.
	check(_execute({"kind":"build","rune":"electric","class":"volley"}),"paid generic unpicked-root body")
	check(_execute({"kind":"upgrade","tower":game.towers.back().tid}),"paid generic unpicked G2 root")
	var generic=game.towers.back()
	var generic_plan: Dictionary=game.rl.parse("electric2{chain:[water1]}")
	var generic_quote: Dictionary=_recipe_operation(generic,generic_plan)
	check(bool(generic_quote.reuse_root),"plain same-rune root accepts unpicked simple donor via native default")
	var generic_before: float=game.mana
	check(_execute({"kind":"recipe","tower":generic.tid,"recipe":game.rl.canonical(generic_plan)}),"generic unpicked donor uses native graft APIs")
	check(is_equal_approx(generic_before-game.mana,float(generic_quote.mana_quote)),"generic default-pick quote equals native payment")
	check(str(generic.rune.grafts.chain[0].pick)==game.store.default_pick(game.rl.parse("water1")),"generic unpicked donor receives native selected ability")
	check(not failed,"no partial native purchase failure")
	var result: Dictionary={"passed":checks.filter(func(c):return c["pass"]).size(),"total":checks.size(),"checks":checks,"receipts":receipts,"policy_sha256":FileAccess.get_sha256("res://tools/profile_bot.gd"),"limit":"Controlled native quote/transaction fixture, not campaign balance evidence"}
	var output_path: String="res://tests/artifacts/balance_p2/policy-v6-integrated-native.json"
	var args: PackedStringArray=OS.get_cmdline_user_args()
	if args.has("--out"): output_path=args[args.find("--out")+1]
	var f=FileAccess.open(output_path,FileAccess.WRITE); f.store_string(JSON.stringify(result,"  "));f.close()
	quit(0 if result.passed==result.total else 1)
