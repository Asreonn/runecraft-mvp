extends "res://tools/profile_bot.gd"
## Funded deterministic native policy fixture; no campaign-success claim.
func _initialize() -> void:
 _test.call_deferred()
func _test() -> void:
 profile="expert"; persona="crafter_v2"
 for sink in ["towers","runes","grafts","combine","packs","merchant_join","merchant_single","scouting/light","structures"]: sinks[sink]={"mana":0.0,"stones":0.0}
 session=ProfileSession.new(self);session.start(3);game=session.game
 intent_data=JSON.parse_string(FileAccess.get_file_as_string("res://docs/sandbox/intent_combos/intent_combos.json"))
 game.mana=1000000.0;game.stones=100000
 var checks: Array=[]
 for attempt in range(40):
  _expert_shop()
  if failed: break
  if game.towers.size()>=4 and range(4).all(func(i):return _intent_done(game.towers[i],i)):break
 checks.append({"pass":not failed,"reason":"all native purchases accepted"})
 checks.append({"pass":game.towers.size()==4,"reason":"exactly four core bodies before later growth"})
 var cores: Array=[]
 for i in mini(4,game.towers.size()):
  var tower=game.towers[i]
  cores.append({"class":tower.tower_class,"recipe":game.rl.canonical(tower.rune),"cell":[tower.cell.x,tower.cell.y]})
  checks.append({"pass":str(tower.tower_class)=="sharpshooter","reason":"core matches measured sharpshooter delivery %d"%i})
  checks.append({"pass":_recipe_contains(tower.rune,game.rl.parse(SYNERGY_4X3)),"reason":"actual three-layer measured recipe %d"%i})
 var result: Dictionary={"passed":checks.filter(func(c):return c["pass"]).size(),"total":checks.size(),"checks":checks,"cores":cores,"paid_mana":total_outflow.mana,"paid_stones":total_outflow.stones,"limit":"funded policy/transaction fixture, not campaign balance"}
 var args: PackedStringArray=OS.get_cmdline_user_args()
 var output: String=args[args.find("--out")+1]
 var f=FileAccess.open(output,FileAccess.WRITE);f.store_string(JSON.stringify(result,"  "));f.close()
 print("POLICY_V7_NATIVE ",result.passed,"/",result.total)
 game.combat.minis.combat=null
 session.close()
 await process_frame
 quit(0 if result.passed==result.total else 1)
