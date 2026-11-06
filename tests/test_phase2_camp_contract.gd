extends RefCounted
const Threat := preload("res://scripts/camp_threat.gd")
const Enemy := preload("res://scripts/enemy.gd")
func run(g, t) -> void:
	t.context = "phase2_camp_contract"
	var spec0: Dictionary = g.spec.duplicate(true)
	var original_wave: int = g.wave
	var rows: Array = []
	for seed_val in [3,7,11,19,23]:
		for camp in 6:
			for wi in range(1,6):
				var result: Dictionary = Threat.generate_wave(camp,wi,camp*5+wi,seed_val,g.spec,1.3)
				var inside: bool = result.threat>=result.min_budget-1e-9 and result.threat<=result.max_budget+1e-9
				# A +/-10 % window narrower than one normal soldier (tiny W1 budgets) cannot be hit with whole
				# units; there the draw must land within one unit of the target (BA18 W1 budget 1.9 x 1.3 = 2.47).
				var unit: float = float(Threat.get_threat_values(g.spec).get("normal", 1.0))
				var coarse: bool = result.max_budget-result.min_budget < unit and absf(result.threat-(result.min_budget+result.max_budget)/2.0) <= unit+1e-9
				t.check(inside or coarse,"scaled draw budget","camp %d wave %d threat %s budget %s..%s" % [camp, wi, result.threat, result.min_budget, result.max_budget])
				rows.append({"seed":seed_val,"camp":camp,"wi":wi,"result":result})
	var f := FileAccess.open("res://tests/artifacts/phase2-camp-native.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(rows)); f.close()
	g.spec.waves["per_type_scaling"] = true
	g.spec.waves["use_camp_templates"] = true
	g.wave = 9
	t.check(g.campaign.multiplier(30,"hp",true)==1.0,"per-type mode replaces shared HP ramp")
	var first: Dictionary=Threat.generate_wave(1,4,9,g.campaign.map_seed(),g.spec,g.campaign.multiplier(9,"count"))
	t.check(g.wave_schedule(9)[0].size()==first.troops.size(),"no second count expansion after threat draw")
	t.check(g.special_spawn_room("mage")==1,"initial special room")
	var mage:=Enemy.new();mage.kind="mage";g.enemies.append(mage)
	t.check(g.special_spawn_room("mage")==0,"active mage stops further admission")
	mage.leaked=true
	t.check(g.special_spawn_room("mage")==1,"leaked mage releases admission cap")
	g.enemies.erase(mage);mage.free()
	g.spec=spec0;g.wave=original_wave
	t.finish()
