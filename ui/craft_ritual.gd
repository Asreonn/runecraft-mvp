extends Control

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
const RitualAudio := preload("res://ui/ritual_audio_v8.gd")
## The craft ritual: a finite, purely visual sequence over an already committed craft (it never owns items or
## charges mana). It plays IN the real rune table, like the earlier craft animation (the disc itself spins up and
## its glyphs light), only staged and layered:
##   charge  0.00–0.95  the disc spins up, its glyphs and the core light up, motes spiral inward, sockets step back
##   pull    0.30–1.15  every donor lifts, then falls into the core along a curved channel with a light trail
##   implode 1.10–1.30  the light contracts into the core, the host squashes (a short held beat)
##   burst   1.30       flash, shock ring, shards; the disc punches; one sound cue by result grade
##   reveal  1.30–2.00  the real crafted rune pops in on its grade (loot) light, soft halo from G3
##   deliver 2.00–2.42  it flies to its inventory slot, which pops and catches the light
## Light layers use additive blending and only the Penpot VFX textures. Time is real time (UI, not the simulation).
const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const Fx := preload("res://ui/ui_fx.gd")

const CHARGE_END := 0.95
const PULL_START := 0.30
const PULL_TIME := 0.62
const IMPLODE := 1.10
const BURST := 1.30
const DELIVER := 2.00
const DELIVER_TIME := 0.42
const DURATION := 2.46
const SOCKET_FADE := 0.28

var table: Control                 # the craft table (charge / punch / spin / base_slot), may be null in tests
var on_land: Callable              # called once when the result reaches its slot
var arrival_slot: Control          # inventory slot that already holds the result; concealed until it lands
var t := 0.0
var centre := Vector2.ZERO
var target := Vector2.ZERO
var host: Dictionary = {}
var result: Dictionary = {}
var donors: Array = []             # [{node, at, start, bend}]
var ghosts: Array = []             # sockets that step back: [{at, rune_key, glyph, tint}]
var col := S.RUNE                  # family light of the host
var gcol := S.RUNE                 # grade light of the result
var grade := 1
var motes: Array = []
var shards: Array = []
var _burst_done := false
var _landed := false
var _back: Control                 # additive light under the runes
var _solid: Control                # runes and sockets, normal blending
var _front: Control                # additive light over the runes


func play(host_node: Dictionary, donor_list: Array, result_node: Dictionary, origin: Vector2, to: Vector2, socket_list: Array = []) -> void:
	AudioDirector.emit_at(self, "craft.ritual", Vector3.INF, {"donors": donor_list.size(), "fallback": func(): return RitualAudio.cue("common")})
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "CraftRitual"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	host = host_node
	result = result_node
	centre = origin
	target = to
	grade = clampi(int(result.get("grade", 1)), 1, 5)
	col = S.FAMILY_TINT.get(str(host.get("rune", "")), S.RUNE)
	gcol = Fx.grade_light(grade)
	ghosts = socket_list
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in donor_list.size():
		var at: Vector2 = donor_list[i].at
		var side := 1.0 if i % 2 == 0 else -1.0
		donors.append({"node": donor_list[i].node, "at": at, "start": PULL_START + minf(float(i), 5.0) * 0.09,
			"bend": (at + centre) * 0.5 + (at - centre).orthogonal().normalized() * 42.0 * side})
	for i in 18:
		motes.append({"a": TAU * float(i) / 18.0 + rng.randf_range(-0.15, 0.15), "start": 0.04 + float(i) * 0.05,
			"r": rng.randf_range(104.0, 124.0), "size": rng.randf_range(7.0, 12.0)})
	for i in 16:
		shards.append({"dir": Vector2.from_angle(TAU * float(i) / 16.0 + rng.randf_range(-0.12, 0.12)),
			"reach": rng.randf_range(70.0, 128.0), "size": rng.randf_range(0.7, 1.15), "spin": rng.randf_range(-3.0, 3.0)})
	_back = _layer("RitualLightBack", true)
	_solid = _layer("RitualRunes", false)
	_front = _layer("RitualLightFront", true)
	_back.draw.connect(_draw_back)
	_solid.draw.connect(_draw_solid)
	_front.draw.connect(_draw_front)
	if is_instance_valid(table) and table.base_slot != null:
		table.base_slot.modulate.a = 0.0        # the host is drawn here until the burst; no "+" under it
	if is_instance_valid(arrival_slot):
		arrival_slot.conceal = true
	_step(0.0)


func _layer(layer_name: String, light: bool) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if light:
		layer.material = Fx.additive()
	add_child(layer)
	return layer


func _process(_dt: float) -> void:
	var dt := preload("res://ui/ui_motion.gd").real_delta(self)
	_step(dt)


func _exit_tree() -> void:
	_release_table()


func _release_table() -> void:
	if is_instance_valid(arrival_slot):
		arrival_slot.conceal = false
	if is_instance_valid(table):
		table.charge = 0.0
		if table.base_slot != null:
			table.base_slot.modulate.a = 1.0


func _step(dt: float) -> void:
	t += dt
	if is_instance_valid(table):
		table.charge = charge()
		if table.base_slot != null and table.base_slot.node != null:
			table.base_slot.modulate.a = 1.0    # a new base placed during the ritual shows at once
	if not _burst_done and t >= BURST:
		_burst_done = true
		if is_instance_valid(table):
			table.punch = 1.0
	if not _landed and t >= DELIVER + DELIVER_TIME:
		_landed = true
		if is_instance_valid(arrival_slot):
			arrival_slot.conceal = false
		if on_land.is_valid():
			on_land.call()
	if t >= DURATION:
		_release_table()
		queue_free()
		return
	_back.queue_redraw()
	_solid.queue_redraw()
	_front.queue_redraw()


# ------------------------------------------------------------------ curves

## 0..1 build-up of the table (spin speed and glyph light); falls away after the burst.
func charge() -> float:
	if t < BURST:
		return smoothstep(0.0, CHARGE_END, t) * (1.0 + 0.25 * smoothstep(IMPLODE, BURST, t))
	return 1.25 * exp(-(t - BURST) * 5.0)


static func _back_out(x: float) -> float:
	var c1 := 1.70158
	return 1.0 + (c1 + 1.0) * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


static func _bezier(a: Vector2, b: Vector2, c: Vector2, u: float) -> Vector2:
	return a.lerp(b, u).lerp(b.lerp(c, u), u)


func _donor_u(d: Dictionary) -> float:
	# slow lift, then an accelerating fall into the core
	var u := clampf((t - float(d.start) - 0.12) / PULL_TIME, 0.0, 1.0)
	return u * u * u * (u * (6.0 * u - 15.0) + 10.0) * 0.35 + pow(u, 2.4) * 0.65


func _arrival(d: Dictionary) -> float:
	return float(d.start) + 0.12 + PULL_TIME


func _deliver_u() -> float:
	var u := clampf((t - DELIVER) / DELIVER_TIME, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _result_pos() -> Vector2:
	var arc := centre.lerp(target, 0.5) + Vector2(0, -70)
	return _bezier(centre, arc, target, _deliver_u())


static func _blit(ci: CanvasItem, key: String, at: Vector2, extent: Vector2, tint: Color, rot := 0.0) -> void:
	if tint.a <= 0.003 or extent.x < 0.5:
		return
	ci.draw_set_transform(at, rot)
	ci.draw_texture_rect(UISkin.tex(key), Rect2(-extent * 0.5, extent), false, tint)
	ci.draw_set_transform(Vector2.ZERO)


static func _rune_key(node: Dictionary) -> String:
	return "rune_%s_g%d" % [node.get("rune", "fire"), clampi(int(node.get("grade", 1)), 1, 5)]


# ------------------------------------------------------------------ drawing

func _draw_back() -> void:
	var c := charge()
	var spin: float = table.spin if is_instance_valid(table) else t
	var punch: float = table.punch if is_instance_valid(table) else 0.0
	# the table's own glyph ring lights up in the host's colour, turning with the disc
	var disc := Vector2.ONE * 250.0 * (1.0 + punch * 0.05)
	_blit(_back, "craft_circle", centre, disc, Color(col, minf(c, 1.0) * 0.6), spin * 0.35)
	_blit(_back, "craft_circle", centre, disc, Color(Color.WHITE, maxf(c - 1.0, 0.0) * 1.6), spin * 0.35)
	# inner ring: steady while charging, contracts into the core during the held beat
	if t < BURST:
		var k := smoothstep(IMPLODE, BURST, t)
		var ring := Vector2.ONE * lerpf(196.0, 46.0, k * k)
		_blit(_back, "vfx_ring", centre, ring, Color(col, c * 0.32 + k * 0.5), -spin * 0.8)
	# core light, with a short impulse for every donor that arrives
	var impulse := 0.0
	for d in donors:
		var since := t - _arrival(d)
		if since >= 0.0:
			impulse += exp(-since * 9.0)
	if t < BURST:
		_blit(_back, "vfx_glow", centre, Vector2.ONE * (96.0 + 64.0 * c + 30.0 * impulse), Color(col, 0.18 + 0.42 * c + 0.4 * impulse))
	# reveal: grade light behind the real result; G3+ adds a wide soft breathing halo (no rays, user 2026-11-27)
	if t >= BURST:
		var r := t - BURST
		var show := smoothstep(0.0, 0.18, r) * (1.0 - smoothstep(DELIVER - BURST, DELIVER - BURST + 0.22, r))
		var at := _result_pos()
		_blit(_back, "vfx_glow", at, Vector2.ONE * (130.0 + 8.0 * sin(r * 5.0)), Color(gcol, 0.55 * show))
		if grade >= 3:
			var halo: float = [0.0, 0.0, 0.26, 0.36, 0.48][grade - 1]
			var breath := 0.85 + 0.15 * sin(r * 3.2)
			_blit(_back, "vfx_glow", at, Vector2.ONE * (250.0 + 26.0 * grade) * breath, Color(gcol, halo * show))
			_blit(_back, "vfx_glow", at, Vector2.ONE * (170.0 + 16.0 * grade), Color(gcol.lightened(0.3), halo * 0.55 * show))
		if grade >= 5:
			_blit(_back, "vfx_loot_beam", at + Vector2(0, -70), Vector2(54, 210), Color(gcol, 0.35 * show))


func _draw_solid() -> void:
	# sockets that were on the ring step back instead of vanishing on the commit frame
	var f := clampf(t / SOCKET_FADE, 0.0, 1.0)
	if f < 1.0:
		for g in ghosts:
			var size := Vector2.ONE * 50.0 * lerpf(1.0, 0.72, f)
			var a := 1.0 - f * f
			_blit(_solid, "slot5_normal", g.at, size, Color(1, 1, 1, a))
			if str(g.get("rune_key", "")) != "":
				_blit(_solid, g.rune_key, g.at, size * 0.66, Color(1, 1, 1, a))
			elif g.get("glyph") != null:
				_solid.draw_texture_rect(g.glyph, Rect2(g.at - Vector2(12, 12) * (size.x / 50.0), Vector2(24, 24) * (size.x / 50.0)), false, Color(g.tint, a * 0.9))
	# the host stays in the centre until the burst, breathing with the charge, squashed in the held beat
	if t < BURST:
		var squash := smoothstep(IMPLODE, BURST, t)
		var breathe := 1.0 + 0.05 * sin(t * 9.0) * charge()
		_blit(_solid, _rune_key(host), centre + Vector2(0, -2.0 * charge()), Vector2.ONE * 64.0 * breathe * lerpf(1.0, 0.8, squash), Color.WHITE)
	# donors lift on their sockets, then fall into the core
	for d in donors:
		var lift := smoothstep(float(d.start), float(d.start) + 0.12, t)
		var u := _donor_u(d)
		if u >= 1.0:
			continue
		var p := _bezier(d.at, d.bend, centre, u) + Vector2(0, -6.0 * lift * (1.0 - u))
		var size := 34.0 * (1.0 + 0.14 * lift) * lerpf(1.0, 0.5, u)
		_blit(_solid, _rune_key(d.node), p, Vector2.ONE * size, Color(1, 1, 1, 1.0 - smoothstep(0.85, 1.0, u)))
	# the real crafted rune: pops in, floats, then flies to its slot
	if t >= BURST:
		var r := t - BURST
		var pop := lerpf(0.35, 1.0, _back_out(clampf(r / 0.3, 0.0, 1.0)))
		var deliver := _deliver_u()
		var size := 72.0 * pop * lerpf(1.0, 0.58, deliver)
		var bob := Vector2(0, sin(r * 4.0) * 2.0 * (1.0 - deliver))
		var a := 1.0 - smoothstep(0.86, 1.0, deliver)
		_blit(_solid, _rune_key(result), _result_pos() + bob, Vector2.ONE * size, Color(1, 1, 1, a))


func _draw_front() -> void:
	# motes spiral inward during the charge; each has its own short life
	for m in motes:
		var u := (t - float(m.start)) / 0.62
		if u <= 0.0 or u >= 1.0 or t > BURST:
			continue
		var ang: float = m.a + 2.4 * u
		var p := centre + Vector2.from_angle(ang) * lerpf(m.r, 16.0, u * u)
		var a := sin(u * PI)
		_blit(_front, "vfx_glow", p, Vector2.ONE * m.size * 2.4, Color(col, a * 0.28))
		_blit(_front, "vfx8_spark", p, Vector2.ONE * m.size, Color(col.lightened(0.35), a * 0.9), ang)
	# donor trails: a fading light ribbon behind every falling rune
	for d in donors:
		var u := _donor_u(d)
		if u <= 0.0 or u >= 1.0:
			continue
		for k in range(7, 0, -1):
			var back_u := maxf(0.0, u - float(k) * 0.035)
			var p := _bezier(d.at, d.bend, centre, back_u)
			var fade := (1.0 - float(k) / 8.0)
			_blit(_front, "vfx_glow", p, Vector2.ONE * (8.0 + 16.0 * fade), Color(_family(d.node), 0.32 * fade))
		var head := _bezier(d.at, d.bend, centre, u)
		var ahead := _bezier(d.at, d.bend, centre, minf(u + 0.04, 1.0))
		_blit(_front, "vfx8_trail", head - (ahead - head).normalized() * 22.0, Vector2(56, 10), Color(_family(d.node), 0.8), (ahead - head).angle())
	# arrival sparks: each donor that lands throws a small ring off the core
	for d in donors:
		var since := t - _arrival(d)
		if since >= 0.0 and since < 0.35:
			var k := since / 0.35
			_blit(_front, "vfx_ring", centre, Vector2.ONE * lerpf(40.0, 120.0, sqrt(k)), Color(_family(d.node), 0.55 * (1.0 - k)))
	# burst: flash, rotating star, shock ring and shards
	if t >= BURST:
		var b := t - BURST
		var flash := pow(maxf(0.0, 1.0 - b / 0.32), 2.0)
		_blit(_front, "vfx_glow", centre, Vector2.ONE * 280.0, Color(col.lerp(Color.WHITE, 0.45), 0.85 * flash))
		_blit(_front, "vfx_burst", centre, Vector2.ONE * 190.0 * (0.75 + b), Color(gcol.lerp(Color.WHITE, 0.3), 0.9 * maxf(0.0, 1.0 - b / 0.4)), b * 1.6)
		var w := clampf(b / 0.55, 0.0, 1.0)
		_blit(_front, "vfx_ring", centre, Vector2.ONE * lerpf(70.0, 340.0, 1.0 - pow(1.0 - w, 3.0)), Color(gcol, 0.5 * (1.0 - w)))
		for s in shards:
			var life := clampf(b / 0.6, 0.0, 1.0)
			if life >= 1.0:
				continue
			var p: Vector2 = centre + s.dir * (26.0 + s.reach * (1.0 - exp(-b * 6.5)))
			var ext := Vector2(9, 18) * float(s.size) * (1.0 - life * 0.5)
			_blit(_front, "vfx_shard", p, ext, Color(col.lerp(gcol, 0.5), 0.9 * (1.0 - life)), s.dir.angle() + PI * 0.5 + float(s.spin) * b)
		# small twinkles around rarer results while they are shown
		if grade >= 3 and t < DELIVER:
			for i in grade + 1:
				var start := 0.14 + float(i) * 0.09
				var u := (b - start) / 0.4
				if u > 0.0 and u < 1.0:
					var p := centre + Vector2.from_angle(TAU * float(i) / float(grade + 1) + 0.6) * (46.0 + 9.0 * float(i % 2))
					_blit(_front, "vfx8_spark", p, Vector2.ONE * 16.0 * sin(u * PI), Color(gcol.lightened(0.3), sin(u * PI)), u * 2.0)
	# delivery trail in the grade light
	var dv := _deliver_u()
	if dv > 0.0 and dv < 1.0:
		var arc := centre.lerp(target, 0.5) + Vector2(0, -70)
		for k in range(8, 0, -1):
			var p := _bezier(centre, arc, target, maxf(0.0, dv - float(k) * 0.03))
			var fade := 1.0 - float(k) / 9.0
			_blit(_front, "vfx_glow", p, Vector2.ONE * (10.0 + 22.0 * fade), Color(gcol, 0.35 * fade))


func _family(node: Dictionary) -> Color:
	return S.FAMILY_TINT.get(str(node.get("rune", "")), S.RUNE)
