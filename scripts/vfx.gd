extends Node3D
const PerfS := preload("res://scripts/perf_sections.gd")
const RuneModes := preload("res://scripts/rune_modes.gd")
const Lanes := preload("res://scripts/enemy_lanes.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Monitor := preload("res://scripts/vfx/vfx_monitor.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const EnemyFX := preload("res://scripts/vfx/enemy_fx.gd")
const CONTACT_SCALE := Lanes.MODEL_SCALE
const SUMMON_VIEW_SCALE := 1.6
const GOLEM_VIEW_SCALE := 1.8
const METEOR_VIEW_SCALE := 4.5
const MAX_LINKS := 96
const MAX_FLOATERS := 64
static func hit_height(e) -> float:
	var b := EnemyScript.bounds_of(e)
	return lerpf(b.x, b.y, 0.52)


static func hit_point(e) -> Vector3:
	return e.global_position + Vector3(0, hit_height(e), 0)

const GLB := preload("res://scripts/glb.gd")
const CrowdBatch := preload("res://scripts/vfx/crowd_batch.gd")
const EnemyBatch := preload("res://scripts/vfx/enemy_batch.gd")

var game
var cam: Camera3D
var movers: Array = []          # projectiles / blobs / shards / meteors
var links: Array = []           # bolts & beams drawn as solid prisms
var fx: Array = []              # timed nodes {node, age, life, kind}
var numbers: Dictionary = {}    # enemy id -> {amount, el, t}
var floaters: Array = []
var field_nodes: Dictionary = {}
var rng := RandomNumberGenerator.new()
const Palette := preload("res://scripts/vfx/graft_palette.gd")
var palette: Palette
var _carrier_mask := 0
var kit: Kit
var monitor: Monitor
var enemy_fx: EnemyFX
var _crowd: CrowdBatch
var _enemy_batch: EnemyBatch
var enemy_batch_enabled := true
var _accents: Dictionary = {}   # "eid|element" -> sim time of the last hit accent (merge window)
var _quality_seen := ""
var last_area: Dictionary = {}
var last_family: Dictionary = {}
var last_link: Dictionary = {}
var last_arrival: Dictionary = {}
var last_death: Dictionary = {}
const TRAIL_LENGTH := 1.0
const BODY_VIEW := 1.6
const ARC_JAG_MAX := 0.18
var _placement_kit: Kit
var _arrivals: Array = []


var _bar_materials: Array[StandardMaterial3D] = []


func _prepare_bars() -> void:
	for back in [false,true]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.1, 0.07, 0.06, 0.85) if back else Color(0.92, 0.36, 0.33)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.no_depth_test = true
		mat.render_priority = 1 if back else 2
		if back: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		preload("res://scripts/material_keep.gd").keep(mat)
		_bar_materials.append(mat)


func setup(g, camera: Camera3D) -> void:
	game = g
	cam = camera
	rng.seed = 7
	Styles.data()
	palette = Palette.new(g)
	preload("res://scripts/vfx/voxel_build.gd").prepare()
	_prepare_bars()
	kit = Kit.new()
	add_child(kit)
	kit.setup(self,g)
	_placement_kit = Kit.new()
	_placement_kit.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_placement_kit)
	_placement_kit.setup(self,g,kit)
	get_tree().process_frame.connect(_advance_placement_effects)
	enemy_fx = EnemyFX.new()
	enemy_fx.setup(self,kit,g)
	monitor = Monitor.new(self,kit,g)
	_sync_quality()


## Submit the actual vertex formats under the loading cover. The game owns
## the temporary nodes until a draw has completed. Materials stay on the kit.
func prewarm(focus: Vector3, shown: Array) -> void:
	if not kit.cosmetics: return
	for shape in Kit.SHAPES:
		kit.stroke(shape,focus,Color.WHITE,0.08,0.45,Kit.HOLD)
	for el in kit.field_mats:
		shown.append(kit.attach(self,"rim",el,focus,Vector3.ONE*0.1))
	for mat in [monitor.skin.mat,monitor.skin.icon_mat,_bar_materials[0],_bar_materials[1]]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new() if mat==monitor.skin.mat else QuadMesh.new()
		mi.material_override = mat
		mi.position = focus
		add_child(mi)
		shown.append(mi)
	const Build := preload("res://scripts/vfx/voxel_build.gd")
	var node := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Build._cube
	mm.instance_count = 1
	mm.set_instance_transform(0,Transform3D.IDENTITY)
	mm.set_instance_custom_data(0,Color(0,0,0,1))
	node.multimesh = mm
	node.material_override = Build._mat
	node.position = focus
	add_child(node)
	node.set_instance_shader_parameter("build_t",0.1)
	shown.append(node)


func set_quality(level: String) -> void:
	# Only an actual change to the user settings supersedes an explicit preset.
	if kit == null: return
	kit.set_quality(level)
	_placement_kit.set_quality(level)
	set_cosmetics(level!="off" and DisplayServer.get_name()!="headless")


func set_cosmetics(on: bool) -> void:
	if kit == null: return
	kit.cosmetics = on
	_placement_kit.cosmetics = on
	if not on:
		enemy_fx.clear()
		monitor.cosmetics_off()
		kit.clear_all()
		_placement_kit.clear_all()
		links.clear()
		_update_fx(INF)
	for id in field_nodes: field_nodes[id].node.visible = on


func clear_display() -> void:
	monitor.clear()
	enemy_fx.clear()
	_update_fx(INF)
	kit.clear_all()
	_placement_kit.clear_all()
	_accents.clear()
	links.clear()
	numbers.clear()
	for f in floaters: f.node.queue_free()
	floaters.clear()


func _sync_quality() -> void:
	if kit==null or game==null: return
	var settings = game.get("settings")
	var args = game.get("args")
	var want := "high"
	if args is Dictionary and args.has("gfx"): want = str(args.gfx)
	elif settings is Dictionary: want = str(settings.get("graphics","high"))
	if _quality_seen!=want:
		_quality_seen = want
		kit.set_quality(want)
		_placement_kit.set_quality(want)


func stats() -> Dictionary:
	var out := {"movers": movers.size(), "links": links.size(), "fx": fx.size(), "fields": field_nodes.size()}
	if kit != null:
		out.merge(kit.stats())
	if monitor != null:
		out["status_emits"] = monitor.status_emits
	if enemy_fx != null:
		out["enemy_fx"] = enemy_fx.stats()
	return out


## Enemy V3 display-only cues. These wrappers keep mechanics independent from VFXKit internals.
func enemy_aura(e: Node3D, status: String, radius_tiles: float = -1.0) -> bool:
	return enemy_fx.enemy_aura(e, status, radius_tiles)


func enemy_aura_stop(e: Node3D) -> void:
	enemy_fx.enemy_aura_stop(e)


func aura_mark(e: Node3D, status: String, on: bool) -> bool:
	return enemy_fx.aura_mark(e, status, on)


func zone(at: Vector3, zone_type: String, radius_tiles: float, dur: float) -> bool:
	return enemy_fx.zone(at, zone_type, radius_tiles, dur)


func portal_pair(a: Vector3, b: Vector3, dur: float) -> int:
	return enemy_fx.portal_pair(a, b, dur)


func portal_jump(e: Node3D, a: Vector3, b: Vector3) -> void:
	enemy_fx.portal_jump(e, a, b)


func tower_stop(tower: Node3D, dur: float) -> bool:
	return enemy_fx.tower_stop(tower, dur)


func tower_slow(tower: Node3D, on: bool) -> bool:
	return enemy_fx.tower_slow(tower, on)


func cast_pose(e: Node3D, dur: float) -> bool:
	return enemy_fx.cast_pose(e, dur)


func raise(at: Vector3) -> void:
	enemy_fx.raise_at(at)


func split_burst(at: Vector3, size: float) -> void:
	enemy_fx.split_burst(at, size)


func first_hit_curl(e: Node3D) -> void:
	enemy_fx.first_hit_curl(e)


func col(el: String, which := "mid") -> Color:
	return game.element_color(el, which)


func _el(el: String) -> String:
	return el if Styles.has_element(el) else "arcane"


func particles(at: Vector3, c1: Color, c2: Color, amount := 16, vel := 2.2, size := 0.08, life := 0.5, gravity := -5.0, spread := 180.0, dir := Vector3.UP, real_time := false) -> void:
	if kit==null: return
	var clock := _placement_kit if real_time else kit
	clock.stroke("chips",at,c1.lerp(c2,0.26),clampf(size*sqrt(float(amount))*2.1,0.24,1.45),life,Kit.FOUNTAIN,0,vel*life*0.4)

func enemy_particles(at: Vector3, c1: Color, c2: Color, amount := 16, vel := 2.2, size := 0.08, life := 0.5, gravity := -5.0, spread := 180.0, dir := Vector3.UP) -> void:
	particles(at,c1,c2,amount,vel,size,life,gravity,spread,dir)


static func arc_amplitude(a: Vector3, b: Vector3, jag: float) -> float:
	return minf(jag * a.distance_to(b), ARC_JAG_MAX)

func event(name: String, at: Vector3, el := "arcane", o := {}) -> bool:
	if name == "castle_leak" and monitor != null:
		monitor.observe_castle()
	var cue: String = {"tower_build": "tower.build", "tower_sell": "tower.sell", "rune_socket": "tower.rune_socket", "rune_unsocket": "tower.rune_unsocket", "camp_collapse": "world.camp_collapse", "camp_cleared": "world.camp_cleared"}.get(name, "")
	if cue != "":
		game.audio.play(cue, at)
	if kit == null or not kit.cosmetics:
		return false
	if name in ["route_gather", "route_stream"] and monitor != null:
		monitor.route_event(name, at, el)
		return true
	var oo := {"mode": "world"}
	oo.merge(o, true)
	if name in ["rune_socket", "rune_unsocket", "rune_combine"] and not oo.has("socket_y"):
		# Presentation context only. Existing gameplay calls identify the tower by
		# its local origin; tools may supply the tower or an explicit socket height.
		var tower = oo.get("tower")
		if tower == null and game != null:
			for candidate in game.towers:
				if is_instance_valid(candidate) and candidate.position.is_equal_approx(at):
					tower = candidate
					break
		oo["socket_y"] = tower.orbit.position.y if is_instance_valid(tower) and is_instance_valid(tower.orbit) else Monitor.TowerScript.RUNE_Y
	var clock := _placement_kit if name in Kit.TERMS else kit
	clock.play(name,at,_el(el),oo)
	return true


func ring(at: Vector3, c: Color, radius: float, life := 0.45, real_time := false) -> void:
	if kit!=null:
		var clock := _placement_kit if real_time else kit
		clock.stroke("rim",at+Vector3.UP*0.05,c,radius,life,Kit.EXPAND)


func flash(at: Vector3, c: Color, size := 0.5, life := 0.14) -> void:
	randf() # replay contract
	if kit!=null: kit.stroke("cut",at,c,size,life)


## Compatibility for external callers. Every stamp now has solid geometry.
func sprite(at: Vector3, _tex_name: String, c: Color, size: float, life: float, rot := 0.0, flat := false, real_time := false) -> void:
	if kit==null: return
	var clock := _placement_kit if real_time else kit
	clock.stroke("rim" if flat else "gem",at,c,size,life,Kit.POP,0,0,rot)


func _target_opts(e, extra := {}) -> Dictionary:
	var kind: String = str(e.kind) if e != null and is_instance_valid(e) else "fast"
	var o := {"mode": "target", "b": Kit.body(kind), "limit": Kit.limit(kind)}
	o.merge(extra, true)
	return o


## Option set for a point contact: the shared zoom-24 contact envelope.
func _point_opts(extra := {}) -> Dictionary:
	var o := {"mode": "target", "b": Kit.min_body(), "limit": Kit.limit("fast")}
	o.merge(extra, true)
	return o


## The tower (if any) that fires from `from` (its muzzle); used for grade / class / ramp presentation only.
func _tower_at(from: Vector3):
	var ts = game.get("towers") if game != null else null
	if not (ts is Array):
		return null
	for t in ts:
		if is_instance_valid(t) and Vector2(t.global_position.x - from.x, t.global_position.z - from.z).length() < 0.05:
			return t
	return null



## Nested synchronous propagators restore their enclosing mask on return.
## Movers, waves and fields retain their own colour after the dispatch ends.
func enter_carrier(op: Dictionary, carry: Array, subs: Array) -> int:
	var previous := _carrier_mask
	_carrier_mask = palette.branch(op) | palette.ops(carry) | palette.ops(subs) if kit.cosmetics else 0
	return previous


func leave_carrier(previous: int) -> void:
	_carrier_mask = previous


## A scheduled effect outlives its parent dispatch. Retain only the colour.
func carrier_hue(el: String) -> Color:
	return _seam(el)


func _owner_mask(id: int) -> int:
	if id>=0 and kit!=null and kit.cosmetics:
		for t in game.towers:
			if is_instance_valid(t) and t.tid==id: return palette.tower(t)
	return 0


func _seam(el: String, mask := 0) -> Color:
	if palette==null: return Color.TRANSPARENT
	return palette.accent(el,mask | _carrier_mask)


func _flight(kind: String, a: Vector3, b: Vector3, target, dur: float, lob: float, el: String, cb: Callable, grade := 1, mask := 0) -> void:
	var style := _el(el)
	var tail := "fire" if kind=="meteor" and style=="impact" else style
	movers.append({"kind":kind,"from":a,"to":b,"target":target,"dur":dur,"lob":lob,"t":0.0,"cb":cb,
		"el":style,"style":style,"trail_style":tail,"grade":grade,"position":a,
		"seam":_seam(style,mask),"shape":Kit.FLIGHTS.get(style,"gem"),"length":1.6 if kind=="pierce_bolt" else TRAIL_LENGTH})


func projectile(from: Vector3, target, el: String, rune_id: String, cb: Callable, timing_from := Vector3.INF) -> void:
	var tower = _tower_at(from)
	var grade := int(RuneModes.effective_root(tower.rune).grade) if tower!=null and tower.get("rune")!=null else 1
	var lob := 1.2 if rune_id in ["stone","poison","blood"] else 0.0
	var origin := from if timing_from==Vector3.INF else timing_from
	_flight("projectile",from,hit_point(target),target,maxf(0.18,origin.distance_to(target.global_position)/15.0),lob,el,cb,grade,palette.tower(tower) if palette!=null else 0)
	if kit!=null: kit.play("muzzle",from,_el(el),{"grade":grade})


func pierce_bolt(from: Vector3, to: Vector3, dur: float, el: String, grade := 1) -> void:
	_flight("pierce_bolt",from,to,null,maxf(0.12,dur),0.0,el,Callable(),grade,palette.tower(_tower_at(from)) if palette!=null else 0)
	if kit!=null: kit.play("muzzle",from,_el(el))


func lava_blob(from: Vector3, target, flight: float, cb: Callable, el := "lava", owner := -1) -> void:
	_flight("blob",from,hit_point(target),target,flight,1.6,el,cb,1,_owner_mask(owner))


func shard(from: Vector3, target, i: int, el := "ice", to := Vector3.ZERO) -> void:
	var dest: Vector3 = hit_point(target) if target!=null else (to if to!=Vector3.ZERO else from+Vector3(cos(i*2.1),0,sin(i*2.1)))
	_flight("shard",from+Vector3.UP*0.4*CONTACT_SCALE,dest,null,0.3,0.6,el,Callable())


func meteor(at: Vector3, delay: float, cb: Callable, el := "impact", radius := 0.45, owner := -1) -> void:
	_flight("meteor",at+Vector3(-3,9,2),at+Vector3.UP*0.2,null,delay,0,el,cb,1,_owner_mask(owner))
	movers.back()["radius"] = radius*2.0
	movers.back()["shape"] = "meteor"
	movers.back()["ground"] = kit.ground_y(at) if kit!=null else at.y


func mini_meteor(at: Vector3, el := "impact", radius := 0.45, seam := Color.TRANSPARENT) -> void:
	if kit!=null and kit.cosmetics:
		at.y = kit.ground_y(at)
		kit.play("area",at,_el(el),{"R":radius*2.0,"seam":seam if seam.a>0 else _seam(el)})


func drop_movers() -> void:
	movers.clear()


func _draw_flight(m: Dictionary, p: Vector3, u: float) -> void:
	var d: Vector3 = m.to-m.from
	d.y += PI*m.lob*cos(PI*u)
	var forward := d.normalized()
	if forward.is_zero_approx(): forward = Vector3.DOWN
	var basis := Basis.looking_at(-forward,Vector3.RIGHT if absf(forward.y)>0.98 else Vector3.UP)
	var size := 0.41+0.018*int(m.grade)
	var c := Styles.color(m.el,"core")
	if m.kind=="meteor":
		size = 0.8*CONTACT_SCALE*0.5*SUMMON_VIEW_SCALE*METEOR_VIEW_SCALE
		var mark_pos: Vector3 = m.to
		mark_pos.y = m.ground
		kit.stamp("rim",mark_pos,Basis.from_scale(Vector3(m.radius,1,m.radius)),c)
		kit.stamp("frame",mark_pos,Basis.from_scale(Vector3.ONE*float(m.radius)*0.66*(1-u*0.8)),c)
	elif m.kind=="shard": size = 0.27
	var length := minf(float(m.length),p.distance_to(m.from))
	var tail: Color = m.seam if m.seam.a>0 else Styles.color(m.trail_style,"core")
	if m.kind=="meteor":
		length = minf(p.distance_to(m.from),3.64)
		if length>size*0.64:
			kit.segment("comet",p-forward*length,p-forward*size*0.52,size*0.68,Styles.duo("fire"))
			kit.segment("tail",p-forward*length*0.85,p-forward*size*0.54,size*0.36,Styles.duo("light"))
		basis = basis.rotated(basis.x,4.7*u)
		c = tail
	else:
		kit.segment("tail",p-forward*length,p,size*0.64,tail)
	kit.stamp(m.shape,p,basis.rotated(forward,u*5.6).scaled(Vector3.ONE*size),c)
	if Styles.swirls(m.el) or m.kind=="meteor":
		kit.stamp("swirl",p,basis.rotated(basis.x,PI/2).rotated(forward,u*7).scaled(Vector3.ONE*size*1.14),tail)
	kit.emitted += 1


func _update_movers(dt: float) -> void:
	if movers.is_empty(): return
	var keep := 0
	var start := _arrivals.size()
	for m in movers:
		m.t += dt
		if is_instance_valid(m.target) and m.target.alive: m.to = hit_point(m.target)
		var u := clampf(m.t/m.dur,0,1) if m.dur>0 else 1.0
		if u>=1.0:
			_arrivals.append(m)
			continue
		if kit!=null and kit.cosmetics:
			var p: Vector3 = m.from.lerp(m.to,u)
			p.y += sin(u*PI)*m.lob
			m.position = p
			_draw_flight(m,p,u)
		movers[keep] = m
		keep += 1
	if keep==movers.size(): return
	movers.resize(keep)
	# Finish compaction before dispatch. A callback may launch another flight.
	for i in range(start,_arrivals.size()):
		var m: Dictionary = _arrivals[i]
		last_arrival = {"kind":m.kind,"el":m.el}
		if kit!=null and kit.cosmetics:
			last_family = {"kind":"link_impact","el":m.el}
			kit.play("impact",m.to,m.el,{"grade":m.grade,"seam":m.seam})
			if m.kind=="meteor":
				var landing: Vector3 = m.to
				landing.y = m.ground
				kit.play("area",landing,m.el,{"R":m.radius,"seam":m.seam})
		if m.cb.is_valid(): m.cb.call()
	_arrivals.resize(start)


func beam(a: Vector3, b: Vector3, el: String) -> void:
	var tower = _tower_at(a)
	var ramp := 1.0
	if tower!=null and tower.has_method("class_def") and str(tower.class_def().get("shape",""))=="beam_ramp":
		ramp = lerpf(0.55,1.35,clampf(float(tower.lock_time)/float(tower.class_def().get("ramp_s",3.0)),0,1))
	add_bolt(a,b,el,0.18,0,0.121*ramp,palette.tower(tower) if palette!=null else 0)
	if kit!=null: kit.play("muzzle",a,_el(el))


func link(a: Vector3, b: Vector3, el: String, verb: String) -> void:
	var style := _el(el)
	last_link = {"el":style,"verb":verb}
	a.y += 0.45*CONTACT_SCALE*BODY_VIEW
	b.y += 0.45*CONTACT_SCALE*BODY_VIEW
	if "lav" in verb: _flight("blob",a,b,null,0.32,1,style,Callable())
	elif "mermi" in verb or "vuruş" in verb or "ısırık" in verb: _flight("bullet",a,b,null,0.16,0.25,style,Callable())
	elif "parça" in verb: shard(a,null,0,style,b)
	elif "ışın" in verb: add_bolt(a,b,style,0.16,0,0.087)
	elif verb in ["durum","alev","atla","bulaşma","aktarım","yankı","bağ"]: add_bolt(a,b,style,0.38,-1,0.075)
	else: add_bolt(a,b,style,0.24,1,0.094)


func add_bolt(a: Vector3, b: Vector3, el: String, life: float, jag: float, w: float, mask := 0) -> void:
	var style := _el(el)
	last_family = {"kind":"link_impact","el":style}
	if kit==null or not kit.cosmetics: return
	var seam := _seam(style,mask)
	kit.play("link_impact",b,style,{"seam":seam})
	if links.size()<MAX_LINKS:
		links.append({"a":a,"b":b,"age":0.0,"life":life,"w":w,"seam":seam,"c":Styles.color(style,"core"),"kind":"bolt" if jag>0 else ("tail" if jag<0 else "ray")})


func _draw_links(dt: float) -> void:
	for i in range(links.size()-1,-1,-1):
		var l: Dictionary = links[i]
		l.age += dt
		if l.age>=l.life:
			links.remove_at(i)
			continue
		var u := float(l.age)/float(l.life)
		kit.segment(l.kind,l.a,l.b,l.w*(1.0-u*u),l.c)
		if l.seam.a>0: kit.segment("tail",l.a,l.b,l.w*1.24*(1.0-u*u),l.seam)
		if l.kind=="tail": kit.stamp("gem",l.a.lerp(l.b,u),Basis.from_scale(Vector3.ONE*0.14),l.c)


func area(at: Vector3, r: float, el: String, grade := 1, ability := "", seam := Color.TRANSPARENT) -> void:
	if r>=1.5 and game.get("cam_rig")!=null: game.cam_rig.impact(0.25)
	last_area = {"R":2*r,"el":_el(el),"decal_diameter":4*r,"grade":clampi(grade,1,5),"ability":ability,"seam":seam if seam.a>0 else _seam(el)}
	if kit!=null: kit.play("area",Vector3(at.x,kit.ground_y(at),at.z),_el(el),last_area)


func hit(at: Vector3, el: String, is_crit := false, o := {}) -> void:
	if kit==null: return
	kit.play(str(o.get("ability","impact")),at,_el(el),o)
	if is_crit: kit.play("crit",at,_el(el))


func ability_fx(ability_id: String, at: Vector3, el: String, grade := 1, is_crit := false, o := {}) -> bool:
	if kit==null or not kit.cosmetics or not Styles.has_ability(ability_id): return false
	var opts := o.duplicate()
	opts["grade"] = grade
	if _carrier_mask and not opts.has("seam"): opts["seam"] = _seam(el)
	if opts.has("R"): kit.play("area",at,_el(el),opts)
	kit.play(ability_id,at,_el(el),opts)
	if is_crit: kit.play("crit",at,_el(el))
	return true


func spawn_appear(at: Vector3, el := "arcane", is_boss := false, _kind := "normal") -> void:
	if kit!=null: kit.play("boss_spawn" if is_boss else "spawn",at+Vector3.UP*0.07,_el(el))


func burst(at: Vector3, el: String, scale := 1.0, height := -1.0) -> void:
	if kit!=null: kit.play("burst",at+Vector3.UP*(height if height>=0 else 0.45*CONTACT_SCALE*BODY_VIEW),_el(el),{"intensity":scale})


func tick(e, el: String, ability := "", grade := 1) -> void:
	if not e.visible or kit == null or not kit.cosmetics: return
	var pulse_key := "status_pulse_" + _el(el)
	if float(e.get_meta(pulse_key, -1.0)) > game.now: return
	e.set_meta(pulse_key, game.now + 0.22)
	if monitor != null and kit != null:
		monitor.skin.pulse(e,kit.time,_el(el))
	kit.play("tick",hit_point(e),_el(el),{"grade":grade,"ability":ability})


func death(e) -> void:
	if not e.visible: return
	var cause := "poof"
	var el := str(e.get_meta("vfx_last_element", "physical"))
	if game.now < e.frozen_until:
		cause = "shatter"
		el = str(e.frozen_by.params.get("element", "ice")) if e.frozen_by is Dictionary else "ice"
	elif e.has("burn"): cause = "ash"; el = Monitor.status_element(e, "burn")
	elif e.has("poison"): cause = "melt"; el = Monitor.status_element(e, "poison")
	elif e.has("bleed"): cause = "blood"; el = Monitor.status_element(e, "bleed")
	elif e.has("charge"): cause = "spark"; el = Monitor.status_element(e, "charge")
	last_death = {"kind": cause, "el": el}
	var at := hit_point(e)
	if e.kind == "boss":
		game.audio.play("boss.death", at)
	else:
		game.audio.death(at)
	if kit != null and kit.cosmetics:
		kit.play("death_"+cause,at,el)
		for v in e.get_all("mana_mark"):
			if v is Dictionary and float(v.get("op",{}).get("params",{}).get("crystal",0))>0:
				kit.play("death_crystal",at,str(v.get("element","arcane")))
				break
		if e.kind=="boss":
			kit.play("death_boss",e.global_position+Vector3.UP*0.09,el)
			if game.get("cam_rig")!=null: game.cam_rig.impact(0.5)


func puff(at: Vector3, c: Color, height := -1.0) -> void:
	if kit!=null: kit.stroke("chips",at,c,0.71,0.32,Kit.FOUNTAIN,0,maxf(height,0.32))


func freeze(e, _dur: float) -> void:
	# Combat can extend the existing freeze by less than its remaining time.
	# Keep one record even headless, and draw only while cosmetics are on.
	var rec: Dictionary
	if e.has_meta("ice_shell"):
		rec = e.get_meta("ice_shell")
	else:
		rec = {"node":null,"kind":"shell","e":e}
		e.set_meta("ice_shell",rec)
		fx.append(rec)
	if kit==null or not kit.cosmetics or not e.visible or is_instance_valid(rec.node): return
	var bounds := Monitor.status_model_bounds(e)
	var radius := Kit.aura_limit(e.kind)
	rec.node = kit.attach(e,"spray","ice",Vector3.UP*bounds.x,Vector3(radius,(bounds.y-bounds.x)*0.84,radius))
	kit.play("onset",hit_point(e),"ice")


func stun(e) -> void:
	if kit==null or not kit.cosmetics: return
	var dur := maxf(0.32,float(e.stun_until)-float(game.now))
	kit.stroke("chips",Vector3.UP*EnemyScript.bounds_of(e).y,Styles.HUES.light,0.35,dur,Kit.ROTATE,0,0,0,e)


func mark(e, r: float, dur: float, el := "arcane") -> void:
	if kit!=null: kit.stroke("rim",Vector3.UP*0.08,Styles.color(el,"core"),r*2,dur,Kit.HOLD,0,0,0,e)


func focus(e) -> void:
	if kit==null or not kit.cosmetics: return
	var n := kit.attach(e,"gem","blood",Vector3.UP*(EnemyScript.bounds_of(e).y+0.21),Vector3(0.12,0.2,0.12))
	fx.append({"node":n,"left":0.55,"kind":"focus","actor":e})


func _update_fx(dt: float) -> void:
	for i in range(fx.size()-1,-1,-1):
		var rec: Dictionary = fx[i]
		if rec.kind=="shell":
			var e = rec.e
			if is_instance_valid(e) and e.has_meta("ice_shell") and is_same(e.get_meta("ice_shell"),rec):
				if dt!=INF and e.frozen_until>game.now: continue
				e.remove_meta("ice_shell")
				if dt!=INF and is_instance_valid(rec.node) and e.visible:
					kit.play("shatter",hit_point(e),"ice")
		else:
			rec.left -= dt
			if rec.left>0 and is_instance_valid(rec.node): continue
		if is_instance_valid(rec.node): kit.release(rec.node)
		fx.remove_at(i)


func push(e) -> void:
	if monitor!=null and kit.cosmetics: monitor.watch_push(e)


func _summon_el(rel: String, element := "") -> String:
	if element != "": return _el(element)
	if rel.contains("volcano"): return "lava"
	if rel.contains("golem"): return "physical"
	if rel.contains("hive") or rel.contains("bug"): return "physical"
	return "arcane"


const SUMMON_VARIANT_ELEMENTS := {"fire": "fire", "lava": "fire", "ice": "ice", "electric": "electric",
	"poison": "poison", "water": "water"}

static func summon_variant(rel: String, element: String) -> String:
	const Assets := preload("res://scripts/runtime_assets.gd")
	var v := str(SUMMON_VARIANT_ELEMENTS.get(element, ""))
	if v == "" or (rel.contains("volcano") and element == "lava"):
		return rel
	var alt := rel.trim_suffix(".glb") + "_" + v + ".glb"
	return alt if Assets.exists("res://assets/" + alt) else rel


static func _summon_scale(rel: String, sc: float) -> Vector3:
	return Vector3.ONE * sc * CONTACT_SCALE * SUMMON_VIEW_SCALE * (GOLEM_VIEW_SCALE if rel.contains("golem") else 1.0)


func enemy_batch() -> EnemyBatch:
	if not enemy_batch_enabled:
		return null
	if _enemy_batch == null:
		_enemy_batch = EnemyBatch.new()
		_enemy_batch.name = "EnemyBatch"
		add_child(_enemy_batch)
	return _enemy_batch


func crowd_add(rel: String, pos: Vector3, scale: float, yaw: float, element: String) -> int:
	if _crowd == null:
		_crowd = CrowdBatch.new()
		_crowd.name = "SummonCrowd"
		add_child(_crowd)
	var model := summon_variant(rel, element)
	return _crowd.add(model, pos, _summon_scale(model, scale).x, yaw)


func crowd_move(id: int, pos: Vector3, yaw: float) -> void:
	if _crowd != null:
		_crowd.move(id, pos, yaw)


func crowd_remove(id: int) -> void:
	if _crowd != null:
		_crowd.remove(id)


func crowd_count() -> int:
	return _crowd.count() if _crowd != null else 0


func summon(rel: String, pos: Vector3, sc: float, owner := -1, element := "") -> Node3D:
	rel = summon_variant(rel, element)
	var n := GLB.instance(rel)
	n.add_to_group("summons")
	n.set_meta("summon_owner", owner)
	var base := _summon_scale(rel, sc)
	n.set_meta("base_scale", base)          # punch() bu tabana döner; ara ölçek asla taban olmaz
	n.set_meta("vfx_rel", rel)
	n.set_meta("vfx_element", _summon_el(rel, element))
	n.position = pos
	n.scale = Vector3.ONE * 0.01
	add_child(n)
	var tw := create_tween()
	n.set_meta("grow_tween", tw)
	tw.tween_property(n, "scale", base, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if kit != null and kit.cosmetics:
		# Every summon (bug included) opens through the authored portal birth event.
		kit.play("summon", pos, _summon_el(rel, element), {"seam":_seam(_summon_el(rel,element),_owner_mask(owner))})
	elif kit == null:
		enemy_particles(pos + Vector3(0, 0.3 * CONTACT_SCALE, 0), Color(1, 0.95, 0.8), Color(0.7, 0.6, 0.45), 16, 2.0, 0.1, 0.5, -4.0, 70.0)
	return n

## Same small billboard bars as enemy.gd; presentation only, no new UI artwork.
func summon_health(n: Node3D, fraction: float, hit: bool) -> void:
	if not is_instance_valid(n): return
	var bar: Node3D = n.get_node_or_null("SummonHealth")
	if bar == null:
		bar = Node3D.new()
		bar.name = "SummonHealth"
		bar.position.y = 1.28
		n.add_child(bar)
		for back in [true, false]:
			var mi := MeshInstance3D.new()
			mi.name = "Back" if back else "Fill"
			var q := QuadMesh.new()
			q.size = Vector2(0.42, 0.065) if back else Vector2(0.36, 0.04)
			mi.mesh = q
			mi.material_override = _bar_materials[int(back)]
			bar.add_child(mi)
	bar.visible = fraction < 0.999 and fraction > 0.0
	var mesh: QuadMesh = bar.get_node("Fill").mesh
	mesh.size.x = maxf(0.001, 0.36 * clampf(fraction, 0.0, 1.0))
	mesh.center_offset.x = -(0.36 - mesh.size.x) * 0.5
	if hit and game.now >= float(n.get_meta("damage_flash_until", -1.0)):
		n.set_meta("damage_flash_until", game.now + 0.12)
		if kit != null and kit.cosmetics:
			kit.play("golem_hurt", n.global_position + Vector3(0, 0.45, 0), "physical", {"mode": "world"})


func unsummon(n: Node3D) -> void:
	if not is_instance_valid(n):
		return
	n.remove_from_group("summons")       # gone for gameplay at once; the shrink tween is only visual
	n.set_meta("unsummoning", true)      # punch() bu küçülmeyi geri almamalı
	var bar := n.get_node_or_null("SummonHealth")
	if bar != null: bar.visible = false
	_kill_tween(n, "grow_tween")
	_kill_tween(n, "punch_tween")
	if kit != null and kit.cosmetics and n.is_inside_tree():
		var rel := str(n.get_meta("vfx_rel", ""))
		if not rel.contains("bug"):
			kit.play("unsummon", n.global_position + Vector3(0, 0.2, 0), str(n.get_meta("vfx_element", _summon_el(rel))), {"mode": "world", "glow": col(str(n.get_meta("vfx_element", _summon_el(rel))), "hot")})
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(n.queue_free)


func eruption(at: Vector3, el := "lava") -> void:
	if kit != null and kit.cosmetics:
		kit.play("eruption", at + Vector3(0, 0.75, 0), _el(el), {"mode": "world"})
	elif kit == null:
		enemy_particles(at + Vector3(0, 1.0, 0), col("lava", "hot"), Color(0.3, 0.25, 0.25), 12, 2.4, 0.12, 0.7, -3.0, 25.0)

func _kill_tween(n: Node3D, key: String) -> void:
	if not n.has_meta(key):
		return
	var tw: Variant = n.get_meta(key, null)
	if is_instance_valid(tw) and (tw as Tween).is_valid():
		(tw as Tween).kill()


func punch(n: Node3D) -> void:
	if not is_instance_valid(n):
		return
	if n.has_meta("unsummoning") and bool(n.get_meta("unsummoning", false)):
		return
	# Taban hep summon()'un yazdığı base_scale'dir; ara ölçek (büyüme/punch ortası) taban olmaz.
	var base: Vector3 = n.get_meta("base_scale", n.scale) if n.has_meta("base_scale") else n.scale
	_kill_tween(n, "punch_tween")
	_kill_tween(n, "grow_tween")         # büyüme bitmeden punch gelirse: tabana otur, sonra punch
	n.scale = base
	var tw := create_tween()
	n.set_meta("punch_tween", tw)
	tw.tween_property(n, "scale", base * Vector3(1.15, 0.85, 1.15), 0.08)
	tw.tween_property(n, "scale", base, 0.12)
	if kit != null and kit.cosmetics and n.is_inside_tree():
		punch_at(n.global_position, n.rotation.y)


func punch_at(at: Vector3, yaw: float) -> void:
	if kit != null and kit.cosmetics:
		var fwd := Vector3(cos(yaw), 0, -sin(yaw))
		kit.play("punch", at + fwd * 0.35 + Vector3(0, 0.3, 0), "physical", {"mode": "world"})



func field_tick_fx(f: Dictionary) -> void:
	var rec: Dictionary = field_nodes.get(int(f.fid),{})
	if not rec.is_empty() and kit.cosmetics:
		kit.play("tick",rec.node.position+Vector3.UP*0.08,rec.el)


func field_start(f: Dictionary) -> void:
	field_end(f)
	var el := _el(str(f.get("element",_el_of(f.kind))))
	var base := maxf(0.1,float(f.get("vis_base_r",f.get("base_r",f.get("r",0.5)))))
	var p: Vector2 = f.get("pos",Vector2.ZERO)
	var at := Vector3(roundf(p.x)*2,0,roundf(p.y)*2)
	if f.has("route_flow"): at = game.path_point(f.anchor_s,f.get("route_curve",game.wb.curve))
	at.y = kit.ground_y(at)
	var path := f.has("route_flow") or bool(f.get("strip",false))
	var n := kit.attach(self,"rim",el,at,Vector3.ONE)
	n.mesh = null
	if not path:
		var rim := kit.attach(n,"rim",el,Vector3.ZERO,Vector3(base*2,0.44,base*2))
		rim.visible = true
	var seam := palette.accent(el,palette.carrier(f))
	var rec := {"node":n,"seam":seam,"events":_field_event_count(f),"mat":n.material_override,"el":el,"base":base,"f":f,"c":Styles.color(el,"core")}
	field_nodes[int(f.fid)] = rec
	field_tick_fx(f)


static func _field_event_count(field: Dictionary) -> int:
	var count := 0
	if field.has("event_ops"):
		for event in field.event_ops: count += field.event_ops[event].size()
	return count


func _field_segment(a: Vector3, b: Vector3, half: float, c: Color, seam: Color) -> void:
	var d := b-a
	if d.length_squared()<0.00001: return
	var side := Vector3(-d.z,0,d.x).normalized()*half
	kit.segment("ray",a+side,b+side,0.076,c)
	kit.segment("ray",a-side,b-side,0.076,seam)


func _fields() -> void:
	for id in field_nodes:
		var rec: Dictionary = field_nodes[id]
		var f: Dictionary = rec.f
		var n: Node3D = rec.node
		var radius := float(f.get("r",rec.base))
		var grow := clampf(radius/float(rec.base),0.25,4.0)
		n.scale = Vector3(grow,1,grow)
		if not kit.cosmetics: continue
		# Same-cell merges can add lifecycle branches to an existing field.
		var events := _field_event_count(f)
		if events!=rec.events:
			rec.events = events
			rec.seam = palette.accent(rec.el,palette.carrier(f))
		var c: Color = rec.c
		var seam: Color = rec.seam if rec.seam.a>0 else c
		var phase := fposmod(kit.time*1.35,1.0)
		if f.has("route_flow"):
			var curve: Curve3D = f.get("route_curve")
			if curve==null: curve = game.wb.curve
			var lo := maxf(0.0,f.anchor_s-f.route_radius)
			var hi := minf(curve.get_baked_length()*0.5,f.anchor_s+f.route_radius)
			var steps := maxi(1,ceili((hi-lo)*2.0))
			var a: Vector3 = game.path_point(lo,curve)+Vector3.UP*0.07
			for i in steps:
				var end := lerpf(lo,hi,(i+1.0)/steps)
				var b: Vector3 = game.path_point(end,curve)+Vector3.UP*0.07
				var forward: bool = f.route_flow.mode=="converge" and end<=f.anchor_s
				_field_segment(a if forward else b,b if forward else a,0.66,c,seam)
				kit.stamp("gem",a.lerp(b,phase if forward else 1-phase),Basis.from_scale(Vector3.ONE*0.115),seam)
				a = b
			if f.route_flow.mode=="converge": kit.stamp("swirl",n.position,Basis(Vector3.UP,kit.time*5).scaled(Vector3.ONE*0.61),c)
		elif f.get("strip",false):
			var pts: Array = f.points
			var prev := Vector3.INF
			for pt in pts:
				var at := Vector3(pt.pos.x*2,0,pt.pos.y*2)
				at.y = kit.ground_y(at)
				if prev!=Vector3.INF:
					_field_segment(prev,at,radius*2,c,seam)
					kit.stamp("gem",prev.lerp(at,phase)+Vector3.UP*0.08,Basis.from_scale(Vector3.ONE*0.112),seam)
				if pts.size()==1:
					kit.stamp("rim",at,Basis.from_scale(Vector3(2*radius,0.4,2*radius)),c)
					if rec.seam.a>0: kit.stamp("swirl",at,Basis(Vector3.UP,phase*TAU).scaled(Vector3(1.6*radius,0.15,1.6*radius)),seam)
				prev = at
			if prev!=Vector3.INF: n.position = prev
		else:
			var r := radius*2.0
			kit.stamp("swirl",n.position,Basis(Vector3.UP,kit.time*2).scaled(Vector3(r*0.83,0.19,r*0.83)),seam)
			kit.stamp("chips",n.position,Basis(Vector3.UP,-kit.time).scaled(Vector3(r,0.14+0.15*sin(phase*PI),r)),c)


func _el_of(kind: String) -> String:
	return {"fire_trail": "fire", "fire_field": "fire", "ash": "fire", "ash_crown": "fire", "lava_pool": "lava",
		"crater": "impact", "poison_trail": "poison", "v3_wet_ground": "water", "conductive_trail": "water"}.get(kind, "arcane")

func field_end(f: Dictionary) -> void:
	var id := int(f.get("fid",-1))
	if not field_nodes.has(id): return
	var n: Node3D = field_nodes[id].node
	for child in n.get_children(): kit.release(child)
	kit.release(n)
	field_nodes.erase(id)


var _next_ability := ""
var _next_grade := 1


## Optional read-only display context for the immediately following damage_number() call
## (keeps combat.deal() and mock FixtureVFX.damage_number() signatures unchanged).
func set_next_ability(ab: String, grade := 1) -> void:
	_next_ability = ab
	_next_grade = grade


func damage_number(e, amount: float, el: String, is_crit := false, ability := "", grade := 1) -> void:
	if ability.is_empty() and not _next_ability.is_empty():
		ability = _next_ability
		grade = _next_grade
	_next_ability = ""
	_next_grade = 1
	if el == "shield" and is_instance_valid(e) and e.visible:
		game.audio.play("enemy.shield_hit", hit_point(e))
	if kit != null and kit.cosmetics and is_instance_valid(e) and e.visible:
		_accent(e, amount, el, is_crit, ability, grade)
	if not game.settings.get("numbers", true):
		return
	var k: int = e.eid
	if not numbers.has(k):
		numbers[k] = {"amount": 0.0, "el": el, "t": 0.0, "e": e}
	numbers[k].amount += amount
	numbers[k].el = el


func enemy_arrived(e) -> void:
	if e.kind == "boss":
		game.audio.play("boss.arrive")
	elif e.visible:
		game.audio.play("enemy.spawn", e.global_position)


func shield_break(e) -> void:
	if not is_instance_valid(e) or not e.visible:
		return
	if kit != null and kit.cosmetics:
		kit.play("break", hit_point(e), "shield", {"mode": "target", "b": Kit.body(e.kind), "limit": Kit.aura_limit(e.kind)})
	game.audio.play("enemy.shield_break", hit_point(e))
	var tr := preload("res://ui/i18n.gd")
	float_text(e.global_position, tr.t("enemy_shield_broken"), Color.WHITE, 30)


func _accent(e, amount: float, el: String, is_crit := false, ability := "", grade := 1) -> void:
	var e2 := _el(el)
	var key := "%d|%s" % [e.eid, e2]
	var window: float = float(Styles.budget().get("merge_window_s", 0.09))
	if kit.time - float(_accents.get(key, -INF)) >= window:
		_accents[key] = kit.time
		if _accents.size() > 4096:
			for k2 in _accents.keys():
				if kit.time - float(_accents[k2]) > 1.0: _accents.erase(k2)
		if el == "shield":
			monitor.shield_hit(e)
		else:
			var share := clampf(amount / maxf(float(e.max_hp), 1.0) * 5.0, 0.2, 1.0)
			var ab := ability if Styles.has_ability(ability) else ""
			kit.play(ab if ab!="" else "impact",hit_point(e),e2,_target_opts(e,{"intensity":0.45+0.5*share,"grade":grade}))
	if is_crit:
		var crit_key := "%d|crit" % e.eid
		if kit.time - float(_accents.get(crit_key, -INF)) >= window:
			_accents[crit_key] = kit.time
			kit.play("crit", hit_point(e), e2, _target_opts(e, {"intensity": 1.15, "grade": clampi(grade, 1, 5)}))



var _floater_pool: Array[Label3D] = []

func float_text(at: Vector3, text: String, c: Color, size := 34) -> void:
	if floaters.size() >= MAX_FLOATERS: return
	var l: Label3D
	if not _floater_pool.is_empty():
		l = _floater_pool.pop_back()
		l.visible = true
	else:
		l = Label3D.new()
		l.outline_modulate = Color(0.10, 0.07, 0.06, 0.92)
		l.outline_size = 8
		l.pixel_size = 0.012
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 3
		l.font = game.font_bold
		add_child(l)
	l.text = text
	l.modulate = c
	l.font_size = size
	l.position = at + Vector3(rng.randf_range(-0.24, 0.24), 1.12, 0)
	l.scale = Vector3.ONE * 1.24
	floaters.append({"node": l, "age": 0.0, "life": 0.92})


# ------------------------------------------------------------------ update


func _advance_placement_effects() -> void:
	if _placement_kit!=null and _placement_kit.busy():
		_placement_kit.step(preload("res://ui/ui_motion.gd").real_delta(self))
		_placement_kit.flush()


func _process(dt: float) -> void:
	PerfS.begin("vfx")
	_process_inner(dt)
	PerfS.end("vfx")


func _process_inner(dt: float) -> void:
	if _crowd!=null: _crowd.step(dt)
	if kit!=null: _sync_quality()
	var active: bool = kit!=null and (kit.busy() or monitor.waves.busy() or enemy_fx.busy() or (kit.cosmetics and not game.enemies.is_empty()))
	if not active and movers.is_empty() and links.is_empty() and fx.is_empty() and numbers.is_empty() and floaters.is_empty() and field_nodes.is_empty(): return
	var sdt: float = dt*game.time_mult()
	if kit!=null:
		kit.step(sdt)
		enemy_fx.step(sdt)
		if sdt>0: monitor.step(sdt)
		else: monitor.waves.step()
	_update_movers(sdt)
	_update_fx(sdt)
	_draw_links(sdt)
	_fields()
	if kit!=null: kit.flush()
	# flush accumulated damage numbers ~4x per second per enemy
	if not numbers.is_empty():
		for k in numbers.keys():
			var n: Dictionary = numbers[k]
			n.t += sdt
			if n.t >= 0.25:
				if n.amount >= 0.5 and is_instance_valid(n.e):
					var fsz := 38 if n.amount >= 250.0 else (34 if n.amount >= 80.0 else 30)
					float_text(n.e.global_position, str(roundi(n.amount)), col(n.el, "hot").lerp(Color.WHITE, 0.25), fsz)
				numbers.erase(k)
	for i in range(floaters.size() - 1, -1, -1):
		var f: Dictionary = floaters[i]
		f.age += sdt
		var l: Label3D = f.node
		var u: float = clampf(f.age / f.life, 0.0, 1.0)
		l.position.y += sdt * (1.35 * (1.0 - 0.62 * u))
		var sc := lerpf(1.24, 1.0, clampf(f.age / 0.14, 0.0, 1.0))
		l.scale = Vector3.ONE * sc
		l.modulate.a = 1.0 - smoothstep(0.55, 1.0, u)
		if f.age >= f.life:
			floaters.remove_at(i)
			if is_instance_valid(l):
				if _floater_pool.size() < MAX_FLOATERS:
					l.visible = false
					_floater_pool.append(l)
				else:
					l.queue_free()

func ability_sound(op: Dictionary, target, pos: Vector2, ctx: Dictionary, slot := "") -> void:
	if game.audio == null or op.get("abilities", []).is_empty():
		return
	if is_instance_valid(target) and not target.visible:
		return
	var at: Vector3
	var target_id := -1
	if is_instance_valid(target):
		at = hit_point(target)
		target_id = target.eid
	else:
		var cell := Vector2i(pos.round())
		at = Vector3(pos.x * 2.0, game.cell_height(cell), pos.y * 2.0)
	game.audio.ability(op, at, int(ctx.get("tower", -1)), target_id,
		str(ctx.get("valid_hit_uid", ctx.get("delivery", ""))), slot)
