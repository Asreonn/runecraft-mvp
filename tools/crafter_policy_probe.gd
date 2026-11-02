extends "res://tools/persona_crafter_v2.gd"
## Regression through paid acquisition and public save/actions, without test resource grants.
var checkpoint_path: String = ""
var checks: Array = []

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i in range(0,args.size(),2):
		match args[i]:
			"--checkpoint": checkpoint_path = args[i+1]
			"--out": out = args[i+1]
			"--seed": bot_seed = int(args[i+1])
			"--world": pass
	persona = "crafter_v2"
	_probe.call_deferred()

func _check(ok: bool,label: String) -> void:
	checks.append({"ok":ok,"label":label})
	_require(ok,label)

func _probe() -> void:
	seed(bot_seed)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.vfx.set_process(false)
	game.set_process_unhandled_input(false)
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(checkpoint_path))
	_check(game.restore(source.save),"real earned checkpoint restore")
	if failed: return
	spent = float(source.spent)
	stone_spent = int(source.stones_spent)
	while game.store.free_slots() > 0:
		var before: float = game.mana
		_require(game.buy_rune("water"),"paid full inventory fixture")
		_record("rune",before,game.stones,"water1")
	_check(game.store.free_slots() == 0,"inventory really full")
	var donor_slot: int = 0
	var graft_target = game.towers[1]
	_check(_execute({"kind":"graft_owned","tower":graft_target.tid,"index":donor_slot}),"owned donor graft while completely full")
	_check(game.store.free_slots() == 1,"graft consumes donor and frees a slot")
	var refill_before: float = game.mana
	_require(game.buy_rune("water"),"paid refill")
	_record("rune",refill_before,game.stones,"water1")
	_check(game.store.free_slots() == 0,"full again before maintenance")
	_compact()
	var compact_free: int = game.store.free_slots()
	_check(compact_free > 0,"equal items compact through real combine")
	var water_grade: int = 0
	for n in game.inventory:
		if n != null and n.get("rune","") == "water": water_grade = maxi(water_grade,int(n.grade))
	var reused_before: int = reuse_count
	var target = game.towers[0]
	_check(_execute({"kind":"recipe","tower":target.tid,"recipe":"electric3{chain:[water%d]}" % water_grade}),"owned root and donor recipe")
	_check(reuse_count >= reused_before+2,"both old root and old donor reused")
	if failed: return
	var result: Dictionary = {"schema":1,"kind":"crafter_policy_probe","seed":bot_seed,"persona":persona,"passed":checks.size(),"starting_spent":source.spent,"spent":spent,"checks":checks,"checkpoint_sha256":FileAccess.get_sha256(checkpoint_path),
		"reuse_count":reuse_count,"compact_count":compact_count,"pack_skips":pack_skips,"peak_inventory":peak_inventory,
		"remaining_mana":game.mana,"purchases":actions,
		"policy_sha256":FileAccess.get_sha256("res://tools/persona_crafter_v2.gd")}
	var f: FileAccess = FileAccess.open(out,FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"  "))
	f.close()
	root.remove_child(game)
	game.combat.minis.combat = null
	game.free()
	await process_frame
	quit()
