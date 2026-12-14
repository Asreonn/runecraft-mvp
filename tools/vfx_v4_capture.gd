extends "res://tests/run_all.gd"
## A single subject over an orthographic road stage. The W25 capture comes from
## vfx_bench separately. Frames are actual rendered 1920x1080 viewport reads.
const GLB := preload("res://scripts/glb.gd")
const World := preload("res://tests/fixtures/visual_world.gd")
const Build := preload("res://scripts/vfx/voxel_build.gd")
const OUT := "res://tests/artifacts/vfx_astra/"
const CASES := {"projectile":0.57,"pierce":0.56,"beam":0.21,"chain":0.28,"impact":0.30,
	"burst":0.49,"area":0.52,"field":1.4,"status":0.66,"freeze":0.92,"shield":0.81,"summon":0.67,
	"meteor":1.02,"lava":0.73,"shard":0.55,"spawn":0.41,"death":0.48,"boss_spawn":0.81,"boss_death":1.12,
	"castle_leak":0.61,"camp_cleared":0.96,"tower_build":1.52,"tower_sell":0.86,"rune_socket":0.61,
	"rune_unsocket":0.61,"rune_combine":0.82,"loot":0.97,"wave_start":0.83,"wave_clear":1.13,
	"support":0.54,"portal":0.97,"aura":1.43,"tower_stop":0.93,"trap":0.88,"oil":0.86,
	"push":0.41,"stun":0.86,"mark":0.88,"victory":1.15,"defeat":0.65,
	"route":1.4,"strip":1.4,"relay":0.42,"unsummon":0.42,"punch":0.4,"cast":0.78,
	"raise":0.42,"split":0.4,"curl":0.4,"tower_slow":0.91,"heal":0.54,"suppressed":0.41,
	"tick":0.32,"critical":0.32,"charge":0.25,"focus":0.62,"camp_collapse":0.62,
	"poison":0.39,"wind":0.45,"crystal":0.43,"shatter":0.55,"ash":0.54,"melt":0.54,"graft_trail":1.4,"graft_projectile":0.57,"graft_beam":0.21,"graft_area":0.52,"graft_chain":0.28}
var p := Vector3(-220,0,220)
var v
var unit
var tower
var camera: Camera3D
var models := {}
var start_pos: Vector3


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	if DisplayServer.get_name()=="headless":
		quit(77)
		return
	var g = await fresh_game(true)
	g.sandbox = true
	g.paused = false
	g.speed = 1
	v = g.vfx
	v.set_cosmetics(true)
	# A frozen spawn clip is fully collapsed at time zero. Use the same
	# posed node model as a skinned enemy, including its authored scale.
	v.enemy_batch_enabled = false
	g._spawn("normal",g.camps.camps[0].s)
	unit = g.enemies.back()
	unit.play_clip(&"idle")
	unit._pose_node()
	unit.rotation.y = -0.34
	unit.scale = Vector3.ONE
	unit.visible = true
	unit.position = p
	tower = build(g)
	tower.configure_body("current",3)
	tower.position = p
	tower._build_t0 = -1.0
	if is_instance_valid(tower._build_fx):
		Build.finish(tower.model,tower._build_fx)
		tower._build_fx = null
	for layer in g.find_children("*","CanvasLayer",true,false): layer.visible = false
	for control in g.find_children("*","Control",true,false): control.visible = false
	for tw in get_processed_tweens(): tw.kill()
	World.freeze_tree(g)
	process_frame.disconnect(v._advance_placement_effects)
	camera = Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = p+Vector3(16,23.23,16)
	camera.look_at(p+Vector3.UP*0.603)
	var centre := camera.position
	camera.make_current()
	v.cam = camera
	for x in range(-13,14):
		for z in range(-13,14):
			var ground := GLB.instance("tiles/grass.glb" if z!=0 else "tiles/path_straight.glb")
			root.add_child(ground)
			ground.position = p+Vector3(x*2,0,z*2)
	for key in ["units/enemies/gruk_p3","props/v2/castle4_gate","props/v2/camp4_gate","summons/golem"]:
		var n := GLB.instance(key+".glb")
		root.add_child(n)
		n.position = p
		n.visible = false
		models[key.get_file()] = n
	start_pos = p-camera.basis.x*2.9+Vector3.UP*1.32
	var selected := OS.get_cmdline_user_args()
	for family in CASES:
		if not selected.is_empty() and not selected.has(family): continue
		camera.position = centre+camera.basis.y*1.52 if family=="meteor" else centre
		var sheet := Image.create(6*336,2*300,false,Image.FORMAT_RGB8)
		var dir: String = OUT+family+"/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		for zoom in [24,8]:
			camera.size = zoom
			_stage(family)
			var last := 0.0
			for i in 6:
				var phase: float = [0.045,0.18,0.36,0.57,0.78,1.015][i]
				if family=="meteor": phase = [0.32,0.40,0.48,0.56,0.71,1.015][i]
				var age: float = CASES[family]*phase
				# An arrival queues its impact for the next visual tick. Simulate
				# the intervening frames, including that first tick of contact.
				while age-last>1.0/60.0:
					_step(family,last+1.0/60.0,last)
					last += 1.0/60.0
				_step(family,age,last)
				last = age
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				img.save_png(dir+"z%d_%02d.png"%[zoom,i])
				var span := 406 if zoom==24 else 1024
				if family=="meteor": span = 450 if zoom==24 else 1208
				var h := roundi(span*300.0/336)
				var detail := img.get_region(Rect2(960-span/2,540-h/2,span,h))
				detail.resize(336,300,Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(detail,Rect2(0,0,336,300),Vector2i(i*336,0 if zoom==24 else 300))
		sheet.save_png(dir+"sheet.png")
		print("CAPTURE ",family," 12")
	g.queue_free()
	await process_frame
	GLB.clear_cache()
	quit()


func _stage(key: String) -> void:
	v.monitor.clear()
	v.enemy_fx.clear()
	v._update_fx(INF)
	v.kit.clear_all()
	v._placement_kit.clear_all()
	v.drop_movers()
	v.links.clear()
	v.field_end({"fid":91})
	for n in models.values(): n.visible = false
	unit.visible = key in ["projectile","pierce","beam","chain","impact","status","freeze","shield","lava","shard","spawn","death","support","aura","stun","mark",
		"graft_projectile","graft_beam","graft_chain","relay","cast","split","curl","heal","suppressed","tick","critical","focus","poison","wind","crystal","shatter","ash","melt"]
	unit.position = p
	unit.scale = Vector3.ONE
	unit.st.clear()
	unit.frozen_until = -1
	unit.stun_until = -1
	unit.shield = 0.0
	# The capture freezes the tree, so the game's own per-frame expiry never runs: clear floating text from the
	# previous case and redraw the batched enemy body (13 Dec 2026, Claude review: a stale "Shield broken" label
	# and an invisible target showed up in every later case).
	for f in v.floaters:
		f.node.visible = false
		f.node.queue_free()
	v.floaters.clear()
	unit._sync_batch()
	tower.visible = key=="charge" or key.begins_with("tower_") or key.begins_with("rune_")
	var hit: Vector3 = v.hit_point(unit)
	match key:
		"projectile": v.projectile(start_pos,unit,"fire","fire",Callable(),p+Vector3.RIGHT*5.1)
		"pierce": v.pierce_bolt(start_pos,hit,0.31,"ice",4)
		"beam": v.beam(start_pos,hit,"light")
		"chain": v.link(start_pos,p,"electric","seker")
		"impact": v.hit(hit,"blood",true)
		"burst": v.burst(p,"electric")
		"area": v.area(p,1.23,"ice")
		"field": v.field_start({"fid":91,"pos":Vector2(p.x,p.z)*0.5,"kind":"lava_pool","r":0.97,"dur":1.34,"left":1.34})
		"route":
			var curve := Curve3D.new()
			for off in [Vector3(-2,0,1),Vector3.ZERO,Vector3(1,0,-2)]:
				curve.add_point(p+off)
			v.field_start({"fid":91,"kind":"route_vortex","route_curve":curve,"route_flow":{"mode":"converge"},"anchor_s":1.12,"route_radius":1.12,"element":"wind"})
		"strip","graft_trail":
			var recipe := "fire3{fire_trail:[water2:wet]}" if key=="graft_trail" else "fire3"
			var op: Dictionary = game.rl.compile_recipe(recipe).ops[1]
			var pts := []
			for i in 7: pts.append({"pos":Vector2(p.x+i*0.59-1.77,p.z+cos(i*0.87)*0.62)*0.5})
			v.field_start({"fid":91,"kind":"fire_trail","strip":true,"points":pts,"r":0.36,"subs":op.slots.get("trail",[])})
		"graft_projectile","graft_beam","graft_chain","graft_area":
			var op: Dictionary = game.rl.compile_recipe("fire3{fire_trail:[water2:wet]}").ops[1]
			var old: int = v.enter_carrier(op,[],[])
			match key:
				"graft_projectile": v.projectile(start_pos,unit,"fire","fire",Callable(),p+Vector3.RIGHT*5.1)
				"graft_beam": v.beam(start_pos,hit,"fire")
				"graft_chain": v.link(start_pos,p,"fire","seker")
				"graft_area": v.area(p,1.23,"fire")
			v.leave_carrier(old)
		"relay": v.link(start_pos,p,"arcane","aktarım")
		"cast": v.cast_pose(unit,0.72)
		"raise": v.raise(p)
		"split": v.split_burst(p,1.1)
		"curl": v.first_hit_curl(unit)
		"tower_slow": v.tower_slow(tower,true)
		"heal","suppressed": v.event("support_"+key,hit,"poison" if key=="suppressed" else "arcane")
		"tick": v.tick(unit,"blood")
		"critical": v.hit(hit,"ice",true)
		"focus": v.focus(unit)
		"poison": v.ability_fx("contagion",hit,"poison",4)
		"wind": v.ability_fx("vortex",hit,"wind",4)
		"crystal": v.ability_fx("crystallize",hit,"arcane",4)
		"shatter","ash","melt": v.event("death_"+key,hit,{"shatter":"ice","ash":"fire","melt":"poison"}[key])
		"charge": v.event("charge",p+Vector3.UP*tower.orbit.position.y,"fire")
		"camp_collapse":
			models.camp4_gate.visible = true
			v.event(key,p,"physical")
		"unsummon","punch":
			models.golem.visible = true
			models.golem.scale = Vector3.ONE*v.CONTACT_SCALE*v.SUMMON_VIEW_SCALE*v.GOLEM_VIEW_SCALE
			if key=="punch": v.punch_at(p,0)
			else: v.event("unsummon",p,"physical")
		"status":
			unit.st["burn|capture"] = {"left":0.6,"element":"fire"}
			v.monitor._statuses(unit,game.now,0.1)
		"freeze":
			unit.frozen_until = game.now+0.58
			v.freeze(unit,0.58)
		"shield":
			unit.shield = 20.0
			v.monitor._shield(unit)
		"summon":
			models.golem.visible = true
			v.event("summon",p,"physical")
		"meteor": v.meteor(p,0.62,Callable(),"impact",1.0)
		"lava": v.lava_blob(start_pos,unit,0.46,Callable())
		"shard": v.shard(start_pos,unit,0)
		"spawn": v.spawn_appear(p)
		"death": v.death(unit)
		"boss_spawn","boss_death":
			models.gruk_p3.visible = true
			v.event("death_boss" if key=="boss_death" else key,p+Vector3.UP*0.09,"electric")
		"castle_leak":
			models.castle4_gate.visible = true
			v.event(key,p+Vector3.UP*0.64,"blood")
		"camp_cleared":
			models.camp4_gate.visible = true
			v.event("camp_collapse",p,"physical")
			v.event(key,p,"poison")
		"tower_build":
			tower.pop_in()
			v.event(key,p,"light")
		"tower_sell": v.event(key,p,"physical")
		"rune_socket","rune_unsocket","rune_combine": v.event(key,p,"water",{"tower":tower})
		"support": v.event("support_cast",p+Vector3.UP*0.06,"arcane",{"R":2.0})
		"portal": v.portal_pair(p-camera.basis.x,p+camera.basis.x,0.94)
		"aura": v.enemy_aura(unit,"marching",1.0)
		"tower_stop": v.tower_stop(tower,0.68)
		"trap": v.event("trap_set",p,"fire")
		"oil": v.zone(p,"oil",1.2,0.83)
		"push": v.kit.follow([p-camera.basis.x,p,p+camera.basis.x],"water")
		"stun":
			unit.stun_until = game.now+0.84
			v.stun(unit)
		"mark": v.mark(unit,0.72,0.82)
		_: v.event(key,p,"blood" if key=="defeat" else "light")


func _step(key: String, age: float, last: float) -> void:
	var dt := age-last
	game.now += dt
	if key=="tower_build" and is_instance_valid(tower._build_fx):
		tower._build_t0 = Time.get_ticks_msec()*0.001-age
		tower._build_step()
	if key=="tower_sell": tower.visible = age<0.19
	if key in ["death","ash","shatter","melt"]: unit.visible = age<0.085
	if key=="boss_death": models.gruk_p3.visible = age<0.21
	if key in ["camp_cleared","camp_collapse"]: models.camp4_gate.visible = age<0.19
	if key=="summon": models.golem.scale = Vector3.ONE*v.CONTACT_SCALE*v.SUMMON_VIEW_SCALE*v.GOLEM_VIEW_SCALE*smoothstep(0,0.35,age)
	if key=="spawn": unit.scale = Vector3.ONE*smoothstep(0,0.24,age)
	if key=="boss_spawn": models.gruk_p3.scale = Vector3.ONE*smoothstep(0,0.42,age)
	if key=="tower_slow" and age>0.83: v.tower_slow(tower,false)
	if key=="unsummon": models.golem.scale = Vector3.ONE*v.CONTACT_SCALE*v.SUMMON_VIEW_SCALE*v.GOLEM_VIEW_SCALE*maxf(0.001,1.0-age/0.25)
	if key in ["field","route","strip","graft_trail"] and age>=1.34: v.field_end({"fid":91})
	if key=="shield" and last<0.4 and age>=0.4:
		unit.shield = 0.0
		v.monitor._shield(unit)
	if key=="trap" and last<0.39 and age>=0.39: v.event("trap_fire",p,"fire",{"R":1.08})
	if key=="status":
		if last<0.23 and age>=0.23: v.tick(unit,"fire")
		if age>0.60:
			unit.st.clear()
			v.monitor._statuses(unit,game.now,0.1)
	v.kit.step(dt)
	v.monitor.skin.step(v.kit.time)
	v.enemy_fx.step(dt)
	v._update_movers(dt)
	v._draw_links(dt)
	v._update_fx(dt)
	v._fields()
	v.kit.flush()
	v._placement_kit.step(dt)
	v._placement_kit.flush()
