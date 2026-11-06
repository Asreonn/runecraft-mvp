extends "res://tools/profile_bot.gd"
var checks: Array=[]
func _initialize() -> void:
	_test_quotes.call_deferred()
func _test_quotes() -> void:
	persona="builder"
	profile="average"
	session=ProfileSession.new(self)
	session.start(3)
	game=session.game
	game.mana=1000000.0
	game.stones=100000
	for cursed in [false,true]:
		if cursed:
			game.structures.apply_curse("greed")
			game.structures.apply_curse("heavy_magic")
		for rid in ["fire","electric","volcano"]:
			for grade in range(1,6):
				game.inventory.fill(null)
				var quoted: float=_quote(rid,grade)
				var before: float=game.mana
				var idx: int=_make(rid,grade)
				checks.append({"cursed":cursed,"rune":rid,"grade":grade,"quoted":quoted,"actual":before-game.mana,"created":idx>=0,"pass":is_equal_approx(quoted,before-game.mana)})
		for recipe in [SYNERGY_4X3,"fire3{fire_hit:[stone2:stone_hit]}"]:
			game.inventory.fill(null)
			var node: Dictionary=game.rl.parse(recipe)
			var quoted: float=_recipe_quote(node)
			var before: float=game.mana
			var idx: int=_make_recipe(node,0)
			checks.append({"cursed":cursed,"recipe":recipe,"quoted":quoted,"actual":before-game.mana,"created":idx>=0,"pass":is_equal_approx(quoted,before-game.mana)})
	# Rejected operations must leave the paid game state untouched.
	game.inventory.fill(null)
	game.mana=1000000.0
	for cell in game.wb.buildable:
		if game.can_place(cell):
			game.chosen_class="volley"
			game.try_build(cell)
			break
	var tower=game.towers.back()
	game.inventory[0]={"rune":"fire","grade":1,"grafts":{}}
	game.socket(tower,0)
	for kind in ["graft","recipe"]:
		var node: Dictionary=game.rl.parse(SYNERGY_4X3 if kind=="recipe" else "stone1")
		var required: float=_recipe_quote(node)
		if kind=="graft": required+=roundi(game.rl.graft_fee(2)*game.structures.modifier("graft"))
		game.mana=required-0.25
		var before: String=JSON.stringify(game.serialize())
		var command: Dictionary={"kind":kind,"tower":tower.tid,"recipe":SYNERGY_4X3,"donor":"stone1"}
		var ok: bool=_execute(command)
		checks.append({"kind":kind,"pass":not ok and not failed and before==JSON.stringify(game.serialize()),"reason":"insufficient full native cost rejected without partial purchases"})
	game.mana=1000000.0
	for i in game.inventory_limit(): game.inventory[i]={"rune":"stone","grade":1,"grafts":{}}
	var before: String=JSON.stringify(game.serialize())
	var ok: bool=_execute({"kind":"graft","tower":tower.tid,"donor":"stone1"})
	checks.append({"kind":"graft_full_bag","pass":not ok and not failed and before==JSON.stringify(game.serialize())})
	var output: String=OS.get_environment("P2_QUOTE_OUT")
	var args: PackedStringArray=OS.get_cmdline_user_args()
	for i in args.size()-1:
		if args[i]=="--out": output=args[i+1]
	var result: Dictionary={"checks":checks,"passed":checks.filter(func(c):return c["pass"]).size(),"total":checks.size(),"source_sha256":FileAccess.get_sha256("res://tools/profile_bot.gd")}
	var file=FileAccess.open(output,FileAccess.WRITE)
	file.store_string(JSON.stringify(result,"  "))
	file.close()
	print("NATIVE_CURSED_QUOTES ",result.passed,"/",result.total)
	quit(0 if result.passed==result.total else 1)
