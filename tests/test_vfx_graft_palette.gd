extends RefCounted
## Observe the actual compiled trail and owner, including transform-only donors.
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const V := preload("res://scripts/dev/vnext_validation.gd")


func run(g,t) -> void:
	t.context = "vfx_v4/grafts"
	V.reset(g)
	var v = g.vfx
	v.set_process(false)
	v.set_cosmetics(true)
	var e = V.enemies(g,1)[0]
	var tower = t.build(g)
	var plain := "fire3"
	var wet := "fire3{fire_trail:[water2:wet]}"
	var mixed := "fire3{fire_trail:[water2:wet,ice2:chill]}"
	for recipe in [plain,wet,mixed,plain]:
		g.combat.reset()
		tower.set_rune(g.rl.parse(recipe))
		var compiled: Dictionary = tower.compiled
		var op: Dictionary = compiled.ops[1]
		var before := JSON.stringify(op)
		var status := {"op":op,"tower":tower.tid,"gen":0,"element":"fire"}
		g.combat._burn_drop_trail(e,status,op.params)
		var field: Dictionary = g.combat.fields.back()
		var view: Dictionary = v.field_nodes[field.fid]
		var seam := Color.TRANSPARENT
		if recipe==wet: seam = Styles.HUES.water
		if recipe==mixed: seam = Styles.HUES.water.lerp(Styles.HUES.ice,0.5)
		t.check(field.element=="fire" and view.c==Styles.HUES.fire,"strip keeps the source "+recipe)
		t.check(view.seam.is_equal_approx(seam),"strip shows the donor "+recipe,str(view.seam))
		v._fields()
		v.kit.flush()
		v.projectile(tower._muzzle(),e,"fire","fire",Callable())
		t.check(v.movers.back().seam.is_equal_approx(seam),"tower launch and re-socket "+recipe)
		v.beam(tower._muzzle(),v.hit_point(e),"fire")
		t.check(v.links.back().seam.is_equal_approx(seam),"beam carries graft "+recipe)
		var old: int = v.enter_carrier(op,[],[])
		v.area(e.global_position,1.1,"fire")
		t.check(v.last_area.seam.is_equal_approx(seam),"area carrier "+recipe)
		var nested: int = v.enter_carrier({},[],[])
		v.link(Vector3.ZERO,e.global_position,"fire","seker")
		t.check(v.links.back().seam.a==0,"independent nested carrier")
		v.leave_carrier(nested)
		v.meteor(e.global_position,0.7,Callable(),"fire")
		t.check(v.movers.back().seam.is_equal_approx(seam),"restored parent scope "+recipe)
		var delayed: Color = v.carrier_hue("fire")
		v.leave_carrier(old)
		v.area(e.global_position,1.1,"fire",1,"",delayed)
		t.check(v.last_area.seam.is_equal_approx(seam),"scheduled impact retains colour "+recipe)
		t.check(v._carrier_mask==0 and JSON.stringify(op)==before,"presentation leaves compiled input unchanged")
		v.drop_movers()
		v.links.clear()
	var donor := {"rune":"water","params":{"element":"fire"}}
	for carrier in [{"event_ops":{"field_enter":[donor]}},{"event_ops":{"field_exit":[donor]}},
			{"carry":[donor,donor]},{"op":{"transformed_by":[donor]}},{"op":{"patched_by":[donor]}}]:
		var mask: int = v.palette.carrier(carrier)
		t.check(v.palette.accent("fire",mask)==Styles.HUES.water,"slot and adapter donor "+str(carrier))
	t.check(v.kit.material.next_pass!=null and v.kit.material.next_pass.shader.code.contains("blend_add"),"shared depth-tested shell")
	t.check(v.kit.material.next_pass.shader.code.find("depth_test_disabled")==-1,"solid body occludes far shell")
	g.combat.reset()
	t.finish()
