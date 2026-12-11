extends RefCounted
func run(g, t) -> void:
	t.context = "phase2_spawn"
	var saved: Dictionary=g.spec.duplicate(true)
	g.spec["enemies"]={"support":{"hp":1.1,"tint":"#82b8ae","support":{"period":1.0,"radius":3.0,"heal_fraction":0.1,"buff_duration":2.0,"armor_up":0.1}}}
	g.spec.waves["army"]={"sequence":["normal","support","brute"],"formation":"sequence","base_count":3,"per_wave_count":0,"max_count":3}
	g.spec.waves["use_camp_templates"]=false; g.spec.waves["enemy_system_v2"]=false # authored-army path (BA18 data enables templates)
	var plan: Array=g.wave_plan(11)
	t.check(plan.has("support"),"new data kind enters native schedule")
	t.check(plan[0]=="normal" and plan[1]=="support" and plan[2]=="brute", "authored formation interleaves support between ordinary ranks")
	g.camps.preview(11)
	var info: Dictionary=g.camps.inspect(g.camps.owner(11))
	t.check(info.counts.has("support"),"camp reserve inspection counts new kind")
	g._spawn("support",6.0,0)
	var source=g.enemies.back()
	g._spawn("normal",6.5,1)
	var ally=g.enemies.back()
	ally.hp=ally.max_hp*0.5
	# ENEMIES_V3 §8 (4 Dec): a kind's built-in default supplies stones the data leaves out (Agnes: 2)
	t.check(source.support.period==1 and source.stones==int(preload("res://scripts/enemy.gd").DEFAULT_TYPES.support.get("stones", 1)),"spawn copies support behavior and the kind's stone default")
	g.paused=false; g.countdown=1000
	source.support_next_at=g.now
	var before: float=ally.hp
	g._process(0.05)
	t.check(ally.hp>before and g.combat.stats.get("support.healed",0)>0,"real game process drives support heal")
	t.check(ally.effective_armor()>ally.armor,"real support pulse grants temporary armour")
	g.paused=true
	for e in [source,ally]:
		g.enemies.erase(e);e.free()
	g.spec=saved
	t.finish()
