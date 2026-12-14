extends Node3D
## Dense reusable records and a fixed set of opaque MultiMesh streams.
signal cleared
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Facets := preload("res://scripts/vfx/facets.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const Lanes := preload("res://scripts/enemy_lanes.gd")
const Assets := preload("res://scripts/runtime_assets.gd")
const SHADER := preload("res://shaders/vfx/facets.gdshader")
const MARGIN := 0.03
const CONTACT_LIMIT := 0.9
const SHAPES := ["meteor","comet","cut","shatter","chips","spray","crown","rim","swirl","frame","ray","bolt","tail","gem","needle","beads","stone","flame"]
const FLIGHTS := {"fire":"flame","lava":"flame","ice":"needle","electric":"needle","light":"needle","poison":"beads","water":"beads","physical":"stone","impact":"stone"}
const TERMS := ["tower_build","tower_sell","rune_socket","rune_unsocket","rune_combine","wave_clear","wave_start","victory","defeat"]
enum { POP, EXPAND, FOLD, UP, DOWN, FOUNTAIN, SWEEP, HOLD, FALL, PINCH, ROTATE, LIFT }

class Stroke:
	var shape: String
	var origin: Vector3
	var size: float
	var hue: Color
	var life: float
	var age: float
	var motion: int
	var spin: float
	var height: float
	var anchor: Node3D
	var attached: bool

class Stream:
	var mm: MultiMesh
	var used := 0
	var shown := 0

var game
var vfx
var cosmetics := true
var quality := "high"
var q: Dictionary = Styles.quality("high")
var time := 0.0
var lod := 1.0
var rng := RandomNumberGenerator.new()
var meshes := {}
var streams := {}
var material: ShaderMaterial
var anims: Array[Stroke] = []
var _free: Array[Stroke] = []
var extent := 0.0
var last_play := {}
var element_plays := {}
var emitted := 0
var dropped := 0
var missing: Array = []
var field_mats := {}
var _pool: Array[MeshInstance3D] = []


static func _shell(hue := Color.TRANSPARENT) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/vfx/radiance.gdshader")
	mat.set_shader_parameter("fixed_hue",hue)
	return mat


func setup(owner_vfx, g, shared = null) -> void:
	game = g
	vfx = owner_vfx
	rng.seed = 137
	cosmetics = DisplayServer.get_name() != "headless"
	var factory := Facets.new()
	if shared == null:
		material = ShaderMaterial.new()
		material.shader = SHADER
		material.next_pass = _shell()
		for el in Styles.HUES:
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/vfx/inlay.gdshader")
			mat.set_shader_parameter("hot_color",Styles.duo(el,true))
			mat.set_shader_parameter("body_color",Styles.duo(el))
			mat.next_pass = _shell(Styles.duo(el))
			field_mats[el] = mat
	else:
		material = shared.material
		field_mats = shared.field_mats
	for shape in SHAPES:
		if shared != null and not shape in ["frame","rim","swirl","crown","chips","gem","spray","cut","shatter"]: continue
		meshes[shape] = factory.make(shape) if shared == null else shared.meshes[shape]
		var s := Stream.new()
		var n := MultiMeshInstance3D.new()
		s.mm = MultiMesh.new()
		s.mm.transform_format = MultiMesh.TRANSFORM_3D
		s.mm.use_custom_data = true
		s.mm.mesh = meshes[shape]
		s.mm.instance_count = 512 if shared == null else 64
		s.mm.visible_instance_count = 0
		n.multimesh = s.mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.material_override = material
		n.name = shape
		add_child(n)
		streams[shape] = s
	for i in 512 if shared == null else 64: _free.append(Stroke.new())


func set_quality(level: String) -> void:
	quality = level
	q = Styles.quality(level)


func _load_texture(path: String) -> Texture2D:
	var img := Image.new()
	if img.load_png_from_buffer(Assets.bytes(path)) != OK: missing.append(path)
	return ImageTexture.create_from_image(img)


func busy() -> bool:
	return not anims.is_empty() or not flows.is_empty() or _dirty


func total_emits() -> int:
	return emitted


func stats() -> Dictionary:
	return {"quality":quality,"live":anims.size(),"emits":emitted,"dropped":dropped,"lod":lod}


func reset_extent() -> void:
	extent = 0


static func body(kind: String) -> float:
	var m := EnemyScript.metrics_for(kind)
	return float(m.radius_3d) if not m.is_empty() else Lanes.radius(kind)*2.0*EnemyScript.VIEW_SCALE


static func limit(_kind: String) -> float:
	return CONTACT_LIMIT


static func aura_limit(kind: String) -> float:
	return body(kind)+MARGIN


static func min_body() -> float:
	return body("fast")


func ground_y(at: Vector3) -> float:
	if game != null and game.has_method("cell_height"):
		return float(game.cell_height(Vector2i(roundi(at.x*0.5),roundi(-at.z*0.5))))+0.045
	return at.y


func attach(parent: Node3D, shape: String, el: String, offset: Vector3, dimensions: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = _pool.pop_back() if not _pool.is_empty() else MeshInstance3D.new()
	node.mesh = meshes[shape]
	node.material_override = field_mats.get(el,field_mats.arcane)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = Transform3D(Basis.from_scale(dimensions),offset)
	node.visible = cosmetics
	parent.add_child(node)
	return node


func release(node) -> void:
	if not is_instance_valid(node): return
	node.get_parent().remove_child(node)
	if _pool.size()<128: _pool.append(node)
	else: node.free()


func _exit_tree() -> void:
	for n in _pool: n.free()
	_pool.clear()


func clear_all() -> void:
	flows.clear()
	for a in anims:
		a.anchor = null
		_free.append(a)
	anims.clear()
	for key in streams:
		var s: Stream = streams[key]
		s.used = 0
		s.shown = 0
		s.mm.visible_instance_count = 0
	_dirty = false
	cleared.emit()


var _dirty := false
var flows: Array = []


func stamp(shape: String, p: Vector3, b: Basis, hue: Color, thickness := 1.0) -> void:
	if not cosmetics: return
	var s: Stream = streams[shape]
	if s.used >= s.mm.instance_count:
		dropped += 1
		return
	hue.a = thickness
	s.mm.set_instance_transform(s.used,Transform3D(b,p))
	s.mm.set_instance_custom_data(s.used,hue)
	s.used += 1
	_dirty = true


func flush() -> void:
	_dirty = false
	for key in streams:
		var s: Stream = streams[key]
		if s.used != s.shown:
			s.mm.visible_instance_count = s.used
			s.shown = s.used
		if s.used>0: _dirty = true
		s.used = 0


func segment(shape: String, a: Vector3, b: Vector3, width: float, hue: Color) -> void:
	var d := b-a
	var length := d.length()
	if length < 0.0001: return
	var z := d/length
	var x := z.cross(Vector3.UP if absf(z.y)<0.99 else Vector3.RIGHT).normalized()
	stamp(shape,a,Basis(x*width,z.cross(x)*width,d),hue)


func stroke(shape: String, at: Vector3, hue: Color, size: float, life: float, motion := POP, delay := 0.0, height := 0.0, spin := 0.0, actor: Node3D = null) -> void:
	if not cosmetics or life<=0 or size<=0: return
	if _free.is_empty() or anims.size()>=int(q.capacity):
		dropped += 1
		return
	var a: Stroke = _free.pop_back()
	a.origin = at
	a.shape = shape
	a.hue = hue
	a.size = size
	a.motion = motion
	a.spin = spin
	a.life = life
	a.age = -delay
	a.height = height
	a.anchor = actor
	a.attached = actor != null
	anims.append(a)
	emitted += 1


func _draw(a: Stroke) -> void:
	var t := a.age/a.life
	var open := 1.0-pow(1.0-t,3)
	var close := 1.0-smoothstep(0.39,1.0,t)
	var r := a.size
	var p := a.origin
	if a.attached: p += a.anchor.global_position
	var angle := a.spin
	var thick := 1.0
	var sy := 1.0
	match a.motion:
		POP:
			r *= (0.3+0.7*smoothstep(0,0.19,t))*close
			angle += 0.35*open
		EXPAND,FOLD:
			r *= (0.18+0.82*open) if a.motion==EXPAND else (1.0-t*t)
			thick = close
			angle += 0.66*open
		UP,DOWN:
			p.y += a.height*(open if a.motion==UP else 1.0-smoothstep(0.0,0.72,t))
			r *= close
			angle += 2.8*t
		FOUNTAIN,FALL:
			p.y += a.height*(4*t*(1-t) if a.motion==FOUNTAIN else -t*t)
			r *= (0.15+0.85*open)*(1-smoothstep(0.64,1,t))
			angle += t
		SWEEP,LIFT:
			p.y += t*a.height
			angle += (4.7 if a.motion==SWEEP else -4.7)*open
			thick = close
			r *= 0.32+0.68*open
		PINCH:
			r *= 1.0-0.93*t*t
			angle -= t*2.2
		ROTATE: angle += t*TAU
		HOLD: thick = 0.85+0.15*cos(t*TAU)
	if a.shape=="frame":
		sy = (0.22+0.78*open)*close
		if a.motion==FOLD: sy = 1.0-t
		elif a.motion==POP:
			angle = a.spin
			r = a.size*(0.8+0.2*open)
	elif a.shape=="rim": sy = minf(r,1.0)
	else: sy = r
	if r<0.001 or thick<0.005 or sy<0.001: return
	stamp(a.shape,p,Basis(Vector3.UP,angle).scaled(Vector3(r,sy,r)),a.hue,thick)


func step(dt: float) -> void:
	time += dt
	_advance_flows(dt)
	if vfx.cam != null: lod = lerpf(1.0,float(Styles.BUDGET.far_lod),smoothstep(28,52,vfx.cam.size))
	var keep := 0
	for a in anims:
		a.age += dt
		if a.age>=a.life or (a.attached and (not is_instance_valid(a.anchor) or not a.anchor.is_inside_tree())):
			a.anchor = null
			_free.append(a)
			continue
		if a.age>=0 and (not a.attached or a.anchor.visible): _draw(a)
		anims[keep] = a
		keep += 1
	if keep != anims.size(): anims.resize(keep)


func note(kind: String, el: String) -> void:
	last_play["kind"] = kind
	last_play["el"] = el
	element_plays[el] = int(element_plays.get(el,0))+1


func play(kind: String, at: Vector3, el: String, opts: Dictionary = {}) -> void:
	if not cosmetics: return
	note(kind,el)
	var c := Styles.color(el,"core")
	var seam: Color = opts.get("seam",Color.TRANSPARENT)
	var hot := seam if seam.a>0 else Styles.color(el,"glow")
	var r := float(opts.get("R",1.0))
	var level := clampi(int(opts.get("grade",1)),1,5)
	var phase := rng.randf()*TAU
	match kind:
		"tower_build","tower_sell":
			var build := kind=="tower_build"
			stroke("frame",at,c,0.94,0.83,POP if build else FOLD)
			stroke("swirl",at+Vector3.UP*(0.04 if build else 1.7),hot,1.33,0.74,SWEEP,0.05,1.48 if build else -1.64)
			stroke("chips",at,c,1.24,0.57,FOUNTAIN,0.06,0.41)
		"rune_socket","rune_combine","rune_unsocket":
			var hub := at + Vector3.UP*float(opts.get("socket_y",1.8))
			var out := kind=="rune_unsocket"
			stroke("swirl",hub,c,1.13,0.44,SWEEP if out else PINCH)
			if kind=="rune_combine": stroke("swirl",hub,hot,1.29,0.53,LIFT,0.09,0.18,PI/2)
			stroke("cut",hub,hot,0.74,0.27,POP,0.0 if out else 0.32)
			stroke("gem",hub,c,0.29,0.5,UP if out else DOWN,0,0.74)
		"wave_start","boss_spawn","spawn","summon","raise":
			var big := kind in ["boss_spawn","wave_start"]
			r = 1.94 if big else (0.92 if kind!="spawn" else 0.55)
			stroke("rim",at,c,r,0.54 if big else 0.32,FOLD)
			stroke("swirl",at,hot if seam.a>0 else c,r*0.84,0.59 if big else 0.34,SWEEP,0.02,r*0.34,phase)
			if big: stroke("frame",at,hot,1.14,0.74,POP)
		"death_boss","victory","wave_clear","camp_cleared":
			var boss := kind=="death_boss"
			r = 2.48 if boss or kind=="victory" else 1.82
			stroke("frame",at,c,r*0.62,0.27,FOLD)
			stroke("crown",at,c,r*0.72,0.73,POP,0.16)
			stroke("swirl",at,hot,r*0.95,0.72,LIFT,0.13,0.64)
			stroke("rim",at,c,r,0.79,EXPAND,0.24)
			stroke("chips",at,hot,r,0.92,FOUNTAIN,0.16,1.17)
			if boss: stroke("shatter",at+Vector3.UP*0.73,Color.WHITE,1.71,0.32,POP,0.19)
		"castle_leak","castle_hit","camp_collapse","defeat":
			r = 2.1 if kind=="defeat" else 1.42
			stroke("chips",at,c,r,0.58,FOUNTAIN,0,0.72)
			stroke("frame" if kind=="defeat" else "shatter",at,c,r,0.56,FOLD if kind=="defeat" else POP)
		"loot":
			stroke("rim",at,c,0.84,0.44,EXPAND)
			if not opts.get("reduced",false):
				for i in 7:
					var a := TAU*i/7.0
					stroke("gem",at+Vector3(cos(a),0,sin(a))*0.53,hot if i%2 else c,0.172,0.69,FOUNTAIN,i*0.034,1.06+0.23*(i%3),a)
		"area","cast_ring","support_cast","death_wave","trap_fire":
			stroke("rim",at,c,r,0.5,HOLD)
			stroke("rim",at,hot,r,0.37,EXPAND)
			if kind=="area":
				var shape := "spray" if el in ["fire","ice","lava","poison","impact"] else "swirl"
				stroke(shape,at,seam if seam.a>0 else c,minf(r*0.84,1.85),0.45,SWEEP if shape=="swirl" else POP,0.04,0,phase)
		"charge","unsummon","trap_set","support_suppressed":
			stroke("frame" if kind=="trap_set" else "swirl",at,c,0.36 if kind=="charge" else 0.77,0.21 if kind=="charge" else 0.38,PINCH,0,0,phase)
		"support_heal","harvest","mana_siphon","death_crystal":
			stroke("gem",at,hot,0.19,0.51,UP,0,0.66)
			stroke("rim",at,c,0.47,0.29,EXPAND)
		"death_poof","death_ash","death_melt","death_blood","death_spark","death_shatter":
			var falling := kind in ["death_melt","death_blood"]
			stroke("shatter" if kind in ["death_spark","death_shatter"] else "chips",at,c,1.46,0.48,FALL if falling else FOUNTAIN,0,0.58 if kind=="death_ash" else 0.32,phase)
			stroke("rim",at-Vector3.UP*0.11,c,1.19,0.43,EXPAND)
			stroke("swirl" if falling else "cut",at,hot,1.16,0.31,PINCH if falling else POP,0,0,phase)
		"burst","eruption","rupture","overload","concussion","ground_slam","wide_eruption","aftershock":
			stroke("spray" if kind=="eruption" else "shatter",at,c,1.65,0.39,POP,0,0,phase)
			stroke("rim",at,c,1.72,0.48,EXPAND)
		"onset","tick","burn","bleed","poison_tick":
			var size := minf(float(opts.get("limit",0.34)),0.34)
			var shape := "beads" if el=="poison" else ("needle" if el=="blood" else "flame")
			stroke(shape,at,c,size*0.55,0.29,DOWN if el=="blood" else UP,0,size*0.48,phase)
			extent = maxf(extent,size)
		"muzzle":
			stroke("frame" if el in ["physical","impact"] else "swirl",at,c,0.39,0.17,PINCH,0,0,phase)
		"mana_mark","illuminate","crystallize","prism","dazzle","swarm_focus":
			stroke("gem",at,c,0.21,0.37,UP,0,0.31,phase)
			stroke("cut",at,hot,0.63,0.23,POP,0.04,0,phase)
		"toxic_stack","corrosion","contagion","resistant_toxin","beetle_bite","brood","mother_hive":
			stroke("beads",at,c,0.36,0.26,UP,0,0.19,phase)
			stroke("chips",at,c,0.62,0.32,FALL,0.03,0.37,phase)
		"golem_punch","punch","stone_skin","intercept","armor_shred","break","fracture_line","fragments","meteor_fragments":
			stroke("chips",at,c,0.82,0.35,FOUNTAIN,0,0.25,phase)
			stroke("cut",at,hot,0.58,0.17,POP,0,0,phase)
		"confluence","countercurrent","vortex","wind_tunnel","mana_echo","swarm_relay","arterial_link":
			stroke("swirl",at,c,0.72,0.32,PINCH,0,0,phase)
			stroke("swirl",at,hot,0.61,0.29,LIFT,0.09,0.19,phase)
		"open_wound","intensity","shatter","ice_shards","fork_arc","electric_hit","chain","conductive":
			stroke("shatter",at,c,0.84,0.23,POP,0,0,phase)
			stroke("needle",at,hot,0.35,0.27,DOWN,0,0.28,phase)
		"fire_trail","lava_pool","heating_crater","heat_wave","frost_nova","pressure_wave","quake_step","meteor_area","meteor_shower","decompression":
			stroke("rim",at,c,0.76,0.34,EXPAND)
			stroke("spray" if el in ["fire","ice","lava"] else "cut",at,c,0.58,0.23,POP,0,0,phase)
		"crit":
			stroke("cut",at,hot,0.89,0.23,POP,0.028,0,PI/4)
		_:
			var size := minf(float(opts.get("limit",CONTACT_LIMIT)),0.82+0.016*level)
			var shape := "cut"
			match el:
				"water","wind","arcane": shape = "swirl"
				"ice","electric","light": shape = "shatter"
				"lava","fire","poison": shape = "spray"
				"physical","impact": shape = "chips"
			stroke(shape,at,c,size,0.24,SWEEP if shape=="swirl" else POP,0,0,phase)
			if lod>0.7 and kind!="muzzle": stroke("cut",at,hot,size*0.61,0.144,POP,0,0,phase+0.59)
			extent = maxf(extent,size)


func follow(points: Array, el: String, seam := Color.TRANSPARENT) -> void:
	if not cosmetics or flows.size()>=64: return
	flows.append({"points":points,"position":points[0],"age":0.0,"seam":seam,"c":Styles.color(el,"core")})
	note("flow",el)
	emitted += 1


func _advance_flows(dt: float) -> void:
	for i in range(flows.size()-1,-1,-1):
		var rec: Dictionary = flows[i]
		rec.age += dt
		var u := float(rec.age)/0.36
		if u>=1:
			flows.remove_at(i)
			continue
		var pts: Array = rec.points
		var step_f := u*(pts.size()-1)
		var j := mini(int(step_f),pts.size()-2)
		rec.position = pts[j].lerp(pts[j+1],step_f-j)
		var p: Vector3 = rec.position+Vector3.UP*0.19
		var tangent: Vector3 = (pts[j+1]-pts[j]).normalized()
		segment("tail",p-tangent*0.57,p,0.13,rec.c)
		stamp("gem",p,Basis.from_scale(Vector3.ONE*0.18),rec.seam if rec.seam.a>0 else rec.c)
