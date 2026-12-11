extends "res://tools/profile_bot.gd"
var checks: Array=[]
func _initialize() -> void:
	_tests.call_deferred()
func check(value: bool, reason: String) -> void:
	checks.append({"pass":value,"reason":reason})
	print("V5_CHECK ",value," ",reason)
func _tests() -> void:
	profile="expert"; persona="crafter_v2"
	for sink in ["towers","runes","grafts","combine","packs","merchant_join","merchant_single","scouting/light","structures"]: sinks[sink]={"mana":0.0,"stones":0.0}
	session=ProfileSession.new(self); session.start(3); game=session.game
	intent_data=JSON.parse_string(FileAccess.get_file_as_string("res://docs/sandbox/intent_combos/intent_combos.json"))
	game.mana=100000.0; game.stones=100000
	for i in 2:
		check(_execute({"kind":"build","rune":"electric","class":"volley"}),"native opening body")
		check(_execute({"kind":"upgrade","tower":game.towers.back().tid}),"native G2 backbone")
	var tower=game.towers[0]
	# VN3: towers are v2 bodies; the expert upgrades only the same body (merge at equal grade / swap to higher)
	var other_body: String = "trapper" if tower.body_id != "trapper" else "hunter"
	var wrong: Dictionary={"tower":other_body,"grade":5}
	var right: Dictionary={"tower":tower.body_id,"grade":tower.body_grade}
	check(_body_upgrade_target(wrong)==null,"expert rejects cross-class rarity replacement")
	check(_body_upgrade_target(right)!=null,"expert accepts same-class socket/rarity upgrade")
	profile="average"
	check(_body_upgrade_target(wrong)!=null,"average keeps historical body policy")
	profile="expert"; game.mana=300.0
	var before: String=JSON.stringify(game.serialize())
	_expert_shop()
	# V9: no two-body saving window — the expert buys its third backbone before any deep tree.
	check(decision_log.back().command.kind!="reserve","V9 expert does not reserve at two bodies")
	check(decision_log.back().has_all(["map","wave","frame","time","wallet_before","wallet_after","purchase_range","defence","requirements"]),"decision keeps full auditable decision schema")
	game.wave=1
	_expert_shop()
	check(game.towers.size()>=3,"third native body is bought before the first deep tree")
	game.mana=100000.0
	check(_execute({"kind":"upgrade","tower":game.towers.back().tid}),"third native G2 backbone")
	var count: int=game.towers.size()
	_expert_shop()
	check(game.towers.size()==count and _intent_done(game.towers[0],0),"affordable first measured deep recipe precedes fourth body")
	check(not failed,"no partial native purchase failure")
	var next_boss := 1
	while next_boss <= game.camps.last_wave() and not game.campaign.boss_wave(next_boss):
		next_boss += 1
	check(next_boss <= game.camps.last_wave(), "the active scheduler has a champion wave")
	game.wave = next_boss - 1
	var first_tree: Dictionary=game.towers[0].rune.duplicate(true)
	check(_emergency_upgrade(),"boss allows one emergency upgrade after first complete tree")
	check(not _emergency_upgrade(),"same attempt cannot repeat emergency upgrade")
	check(game.towers.all(func(t): return int(t.rune.grade)<=EMERGENCY_GRADE),"emergency host grade is capped at G3")
	check(_recipe_contains(game.towers[0].rune,first_tree),"emergency upgrade preserves paid deep tree")
	var result: Dictionary={"passed":checks.filter(func(c):return c["pass"]).size(),"total":checks.size(),"checks":checks,"policy_sha256":FileAccess.get_sha256("res://tools/profile_bot.gd")}
	var output_path: String="res://tests/artifacts/balance_p2/policy-v5-integrated-native.json"
	var args: PackedStringArray=OS.get_cmdline_user_args()
	if args.has("--out"): output_path=args[args.find("--out")+1]
	var f=FileAccess.open(output_path,FileAccess.WRITE); f.store_string(JSON.stringify(result,"  "));f.close()
	quit(0 if result.passed==result.total else 1)
