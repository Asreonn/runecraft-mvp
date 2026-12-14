extends RefCounted
## Gameplay clocks and rendering are independent, even across a quality change.
const VFX := preload("res://scripts/vfx.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")


func run(g,t) -> void:
	t.context = "vfx_v4"
	var v := VFX.new()
	g.add_child(v)
	v.setup(g,g.cam)
	v.set_process(false)
	g._spawn("normal",g.camps.camps[0].s)
	var e = g.enemies.back()
	var p: Vector3 = e.global_position
	for level in ["off","low","ultra"]:
		v.set_quality(level)
		v.set_cosmetics(level!="off")
		var calls := [0,0,0]
		v.meteor(p,0.6,func(): calls[0]+=1)
		v.lava_blob(p,e,0.6,func(): calls[1]+=1)
		v.projectile(p+Vector3.RIGHT*9,e,"fire","fire",func(): calls[2]+=1)
		for i in 700: v.hit(p,"fire")
		v._update_movers(0.599)
		t.check(calls==[0,0,0] and v.movers.size()==3,level+" no early delivery")
		v.set_cosmetics(false)
		v._update_movers(0.002)
		v._update_movers(2.0)
		t.check(calls==[1,1,1] and v.movers.is_empty(),level+" one delivery per clock")
	v.set_cosmetics(true)
	e.visible = true
	e.frozen_until = g.now+1.0
	v.freeze(e,1.0)
	var shell = e.get_meta("ice_shell").node
	e.frozen_until = g.now+1.5
	v.freeze(e,0.5)
	g.now += 1.2
	v._update_fx(1.2)
	t.check(v.fx.size()==1 and v.fx[0].node==shell and shell.get_parent()==e,"shorter reapplication keeps the attached shell")
	g.now += 0.4
	v._update_fx(0.4)
	t.check(v.fx.is_empty() and not e.has_meta("ice_shell") and shell.get_parent()==null,"thaw returns the shell to the pool")
	v.kit.clear_all()
	v.mini_meteor(p,"impact",0.53)
	t.check(is_equal_approx(v.kit.anims[0].size,1.06),"mini meteor keeps the actual tile-to-world radius")
	var state := v.kit.rng.state
	for el in Styles.HUES:
		for grade in [1,5]:
			v.kit.clear_all()
			v.projectile(p+Vector3.RIGHT*6,e,el,el,Callable())
			v._update_movers(0.2)
			t.check(v.kit.streams.tail.used==1 and v.movers[0].position.distance_to(p)>2,"mid-flight solid wake "+el)
			v._update_movers(0.25)
			t.check(v.movers.is_empty() and v.last_arrival.el==el,"arrival palette "+el)
			v.kit.flush()
	t.check(state!=v.kit.rng.state,"visual variation uses private RNG")
	for rid in g.spec.runes:
		for ab in g.spec.runes[rid].abilities:
			v.kit.clear_all()
			t.check(v.ability_fx(ab.id,p,g.spec.runes[rid].element,5,true) and not v.kit.anims.is_empty(),"real geometry "+ab.id)
	for ev in ["tower_build","tower_sell","rune_socket","rune_unsocket","rune_combine","wave_start","wave_clear","victory","defeat","death_boss","camp_cleared","camp_collapse","castle_leak","loot","boss_spawn","support_jolt","trap_set","trap_fire"]:
		var clock = v._placement_kit if ev in v.Kit.TERMS else v.kit
		clock.clear_all()
		v.event(ev,p,"light")
		t.check(not clock.anims.is_empty(),ev+" visible")
		clock.step(0.12)
		clock.flush()
		t.check(clock.busy(),ev+" active")
		clock.step(2.0)
		clock.flush()
		t.check(not clock.busy(),ev+" released")
	g.remove_child(v)
	v.free()
	t.finish()
