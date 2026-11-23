extends RefCounted
## Status skin (Claude 2026-11-23, user: "durum için hem VFX hem mesh, düşmanlar için materyal tarzı shader; tick için
## de shader; görünür olsun"). Two view-only layers the VFX monitor drives for every visible enemy with a status:
##  1. ONE shared overlay ShaderMaterial (shaders/vfx/status_skin.gdshader) on the enemy's meshes; the pattern, element
##     colours, body height and DoT-tick pulse are instance uniforms — no per-enemy material.
##  2. A screen-constant status glyph above the head (Penpot status icon, element tint, Sprite3D fixed_size) so the
##     status reads at the opening zoom (24), where the body itself is only a few pixels.
## Gameplay never reads any of it.

const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const SHADER := preload("res://shaders/vfx/status_skin.gdshader")
const Assets := preload("res://scripts/runtime_assets.gd")
## status → shader mode (0 = no skin: frozen keeps its ice shell, haste/support/trailing are not afflictions)
const MODE := {"burn": 1, "poison": 2, "wet": 3, "charge": 4, "bleed": 5, "cold": 6, "slow": 6, "lit": 7, "blind": 7,
	"imprint": 8, "mana_mark": 8, "prime": 8, "shred": 8, "stun": 9}
## which status wears the skin when several are active (highest first).
## R12 (REVIEW_11-7): the binding order is frozen > stun > burn > charge(shock) > poison > bleed >
## wet > cold/slow > lit/blind > the mark family (shred/prime/imprint/mana_mark) — blind now outranks
## every mark, so blind+mana_mark reads as blindness, not as a sigil.
const ORDER := ["stun", "burn", "charge", "poison", "bleed", "wet", "cold", "slow", "lit", "blind",
	"shred", "prime", "imprint", "mana_mark"]
const PULSE_LIFE := 0.28
const GLYPH_PX := 0.0016          # Sprite3D.pixel_size with fixed_size (≈ 30 px tall at 1080p for a 48 px icon)

var mat: ShaderMaterial
var _icons := {}
const TICK_STATUS := {"fire": "burn", "poison": "poison", "blood": "bleed", "electric": "charge"}
var _pulse := {}                  # eid → [enemy, kit time of the tick, tick element]
var applied := 0                  # counters for tests / bench
var pulses := 0


func _init() -> void:
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = 1


static func top_status(kinds: Array) -> String:
	if kinds.has("frozen"):
		return ""
	for s in ORDER:
		if kinds.has(s):
			return s
	return ""


func _meshes(e) -> Array:
	if e.has_meta("st_skin_meshes"):
		return e.get_meta("st_skin_meshes")
	var out: Array = []
	if e.get("model") != null and is_instance_valid(e.model):
		out = e.model.find_children("*", "MeshInstance3D", true, false)
	e.set_meta("st_skin_meshes", out)
	return out


## Apply (or clear) the skin + glyph for this enemy's current statuses. `el_of` maps a status to its live element.
func apply(e, kinds: Array, el_of: Callable, bounds: Vector2) -> void:
	var s := top_status(kinds)
	var mode: int = int(MODE.get(s, 0))
	var meshes := _meshes(e)
	var el: String = str(el_of.call(s)) if s != "" else ""
	var a: Color = Styles.color(el, "core") if el != "" else Color.WHITE
	var b: Color = Styles.color(el, "hot") if el != "" else Color.WHITE
	if s == "stun":
		a = Color(1.0, 0.85, 0.3); b = Color(1.0, 0.95, 0.6)
	elif s in ["cold", "slow"]:
		a = Color(0.55, 0.75, 0.95); b = Color(0.85, 0.97, 1.0)
	var height: float = maxf(bounds.y - bounds.x, 0.1)
	for m in meshes:
		if not is_instance_valid(m):
			continue
		var mi := m as MeshInstance3D
		if mode == 0:
			mi.set_instance_shader_parameter("st_pulse", 0.0)
			if mi.material_overlay == mat:
				mi.material_overlay = null
			continue
		if mi.material_overlay != mat:
			mi.material_overlay = mat
		var xf: Transform3D = e.global_transform.affine_inverse() * mi.global_transform
		mi.set_instance_shader_parameter("st_mode", float(mode))
		mi.set_instance_shader_parameter("st_a", a)
		mi.set_instance_shader_parameter("st_b", b)
		mi.set_instance_shader_parameter("st_h", height)
		mi.set_instance_shader_parameter("st_y0", xf.origin.y - bounds.x)
		mi.set_instance_shader_parameter("st_seed", float(int(e.eid) % 17) * 0.13)
	if mode != 0:
		applied += 1
		_carriers[e.eid] = e
	else:
		_carriers.erase(e.eid)
		_pulse.erase(e.eid)
	# R11 (Claude r10 art note): dark-core elements (violet charge, deep teal) get the
	# HOT tone for the glyph so it keeps contrast on the dark ground.
	var disp: Color = a if a.get_luminance() >= 0.42 else b
	_glyph(e, s, disp, bounds)


func _glyph(e, s: String, tint: Color, bounds: Vector2) -> void:
	var g: Sprite3D = e.get_node_or_null("StatusGlyph")
	e.set_meta("st_glyph_status", s)
	e.set_meta("st_glyph_tint", tint)
	if _pulse.has(e.eid):
		var rec: Array = _pulse[e.eid]
		s = str(TICK_STATUS.get(str(rec[2]), s))
		tint = Styles.color(str(rec[2]), "hot")
	var tex: Texture2D = _icon(s) if s != "" else null
	if tex == null:
		if g != null:
			g.visible = false
		var old: Sprite3D = e.get_node_or_null("StatusGlyphHalo")
		if old != null:
			old.visible = false
		return
	if g == null:
		g = Sprite3D.new()
		g.name = "StatusGlyph"
		g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		g.fixed_size = true
		g.no_depth_test = true
		g.shaded = false
		g.pixel_size = GLYPH_PX
		g.render_priority = 10
		g.offset = Vector2(0, 30)       # icon pixels: sits above the head at every zoom (fixed_size scales it too)
		g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		e.add_child(g)
	g.texture = tex
	g.modulate = tint.lightened(0.15)
	g.position = Vector3(0, bounds.y + 0.12, 0)
	g.visible = true
	# R11: a light halo plate behind the crisp icon — dark grounds no longer swallow the
	# glyph (thin, light, no ink border).
	var halo: Sprite3D = e.get_node_or_null("StatusGlyphHalo")
	if halo == null:
		halo = Sprite3D.new()
		halo.name = "StatusGlyphHalo"
		halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		halo.fixed_size = true
		halo.no_depth_test = true
		halo.shaded = false
		halo.pixel_size = GLYPH_PX * 2.3
		halo.render_priority = 9
		# Sprite3D defaults to alpha scissor (0.5) — a 0.32-alpha plate would be
		# discarded outright; force plain alpha blending for the soft backdrop.
		halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo.alpha_scissor_threshold = 0.0
		halo.offset = Vector2(0, 30)       # same texel anchor as the glyph; the plate is simply larger
		halo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		e.add_child(halo)
	halo.texture = tex
	halo.modulate = Color(tint.lightened(0.55).r, tint.lightened(0.55).g, tint.lightened(0.55).b, 0.32)
	halo.position = g.position
	halo.visible = true


func _icon(s: String) -> Texture2D:
	var key := s
	if s in ["prime", "imprint"]:
		key = "mana_mark"
	if not _icons.has(key):
		# assets/ carries .gdignore: Penpot exports are read at runtime (scripts/runtime_assets.gd), never imported
		var img: Image = Assets.png("res://assets/ui/icon_st_%s.png" % key)
		if img != null:
			img.generate_mipmaps()
		_icons[key] = ImageTexture.create_from_image(img) if img != null else null
	return _icons[key]


## A DoT tick on this enemy: the skin flares in the TICKING element's hot tone for PULSE_LIFE
## (decayed by step()). R12 (REVIEW_11-4): the element travels into the shared material's
## instance data — a poison tick on a burning enemy flares GREEN while the burn overlay stays
## the persistent status; the tick identity never repaints the worn skin.
func pulse(e, now: float, el: String = "") -> void:
	_pulse[e.eid] = [e, now, el]
	pulses += 1


func step(now: float) -> void:
	# R12 (REVIEW_11-5): every pattern runs on the kit's simulation clock, never the engine
	# clock — a paused enemy's flames/veins/arcs freeze with the front, and 3x speed keeps
	# the skin in phase with the pack and glyph clocks.
	mat.set_shader_parameter("st_time", now)
	for id in _carriers.keys():
		if not is_instance_valid(_carriers[id]): _carriers.erase(id)
	for id in _pulse.keys():
		var rec: Array = _pulse[id]
		var e = rec[0]
		if not is_instance_valid(e):
			_pulse.erase(id)
			continue
		var k: float = clampf(1.0 - (now - float(rec[1])) / PULSE_LIFE, 0.0, 1.0)
		var tick: Color = Styles.color(str(rec[2]), "hot") if Styles.has_element(str(rec[2])) else Color(1.0, 0.85, 0.35)
		for m in _meshes(e):
			if is_instance_valid(m):
				(m as MeshInstance3D).set_instance_shader_parameter("st_pulse", k)
				(m as MeshInstance3D).set_instance_shader_parameter("st_tick", tick)
				(m as MeshInstance3D).set_instance_shader_parameter("st_tick_mode", float(MODE.get(TICK_STATUS.get(str(rec[2]), ""), 0)))
		var g: Sprite3D = e.get_node_or_null("StatusGlyph")
		if g != null:
			g.texture = _icon(str(TICK_STATUS.get(str(rec[2]), e.get_meta("st_glyph_status", ""))))
			g.modulate = tick
			g.scale = Vector3.ONE * (1.0 + 0.35 * k)    # the glyph pops on every DoT tick (readable at the opening zoom)
		if k <= 0.0:
			_pulse.erase(id)
			if g != null:
				g.texture = _icon(str(e.get_meta("st_glyph_status", "")))
				g.modulate = (e.get_meta("st_glyph_tint", Color.WHITE) as Color).lightened(0.15)


## R12 (REVIEW_11-6): cosmetics off strips EVERY current carrier at once — overlay off the
## meshes, glyph and halo hidden, pulse records cleared — so no stale body paint or icon can
## outlive a status that ended while the front was closed.
func clear_carriers() -> void:
	_pulse.clear()
	for e in _carriers.values():
		if not is_instance_valid(e):
			continue
		for m in _meshes(e):
			if is_instance_valid(m) and (m as MeshInstance3D).material_overlay == mat:
				(m as MeshInstance3D).material_overlay = null
				(m as MeshInstance3D).set_instance_shader_parameter("st_pulse", 0.0)
		var g: Sprite3D = e.get_node_or_null("StatusGlyph")
		if g != null:
			g.visible = false
			g.scale = Vector3.ONE
		var halo: Sprite3D = e.get_node_or_null("StatusGlyphHalo")
		if halo != null:
			halo.visible = false
	_carriers.clear()


var _carriers := {}               # eid → enemy currently wearing the overlay
