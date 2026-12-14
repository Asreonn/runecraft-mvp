extends RefCounted
## Status skin (Claude 2026-11-23, user: "durum için hem VFX hem mesh, düşmanlar için materyal tarzı shader; tick için
## de shader; görünür olsun"). Two view-only layers the VFX monitor drives for every visible enemy with a status:
##  1. ONE shared overlay ShaderMaterial (shaders/vfx/status_skin.gdshader) on the enemy's meshes; the pattern, element
##     colours, body height and DoT-tick pulse are instance uniforms — no per-enemy material.
##  2. Overhead status badges (Claude 26 Kas, user: "aynı anda birden fazla ikon gözükebilsin, daha iyi dursun,
##     görünürlük"): one screen-constant quad per enemy (shaders/vfx/status_icons.gdshader) draws up to MAX_ICONS
##     round badges in priority order — Penpot icon on a dark element plate, element ring that drains with the
##     remaining duration, pop on onset, bounce + flash on that status's own DoT tick. Readable at the opening zoom.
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
	"shred", "prime", "imprint", "mana_mark", "blessed", "marching"]
const PULSE_LIFE := 0.28
const ICON_SHADER := preload("res://shaders/vfx/status_icons.gdshader")
const MAX_ICONS := 4
## atlas order (cell index = position); prime/imprint share mana_mark
const ICON_KEYS := ["bleed", "blind", "burn", "charge", "cold", "lit", "mana_mark", "poison", "shred", "slow", "stun", "wet",
	"blessed", "marching"]
## Every status badge comes from the 2D Factory (`icon.ui.st_<key>`, 45-degree badge set, Duet icon redesign 2026-12-11);
## the Penpot icon_st_* PNGs are only a fallback when a factory sigil is missing.
const FACTORY_ICONS := {"bleed": "st_bleed", "blind": "st_blind", "burn": "st_burn", "charge": "st_charge", "cold": "st_cold",
	"lit": "st_lit", "mana_mark": "st_mana_mark", "poison": "st_poison", "shred": "st_shred", "slow": "st_slow", "stun": "st_stun",
	"wet": "st_wet", "blessed": "st_blessed", "marching": "st_marching"}
const ATLAS_CELL := 64

var mat: ShaderMaterial
var icon_mat: ShaderMaterial
var time := 0.0                   # kit clock (badge onset / tick / ring timing)
var _icon_carriers := {}          # eid → enemy currently showing badges
var badge_updates := 0
var far_lod := 0.0                # badge zoom LOD 0 (near) … 1 (far), continuous in the camera size (set_zoom)
var focus_eid := -1               # the selected / inspected enemy: always the full badge row
const LOD_NEAR := 28.0            # camera size up to which the full row shows (opening zoom is 24)
const LOD_FAR := 48.0             # camera size of the simplest row (max zoom-out is 52)
const TICK_STATUS := {"fire": "burn", "poison": "poison", "blood": "bleed", "electric": "charge"}
var _pulse := {}                  # eid → [enemy, kit time of the tick, tick element]
var applied := 0                  # counters for tests / bench
var pulses := 0


func _init() -> void:
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = 1
	icon_mat = ShaderMaterial.new()
	icon_mat.shader = ICON_SHADER
	icon_mat.render_priority = 10
	icon_mat.set_shader_parameter("atlas", _atlas())


static func top_status(kinds: Array) -> String:
	if kinds.has("frozen"):
		return ""
	for s in ORDER:
		if kinds.has(s):
			return s
	return ""


func _local_to_model(node: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != root and cur is Node3D:
		xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


func _meshes(e) -> Array:
	if e.has_meta("st_skin_meshes"):
		return e.get_meta("st_skin_meshes")
	var out: Array = []
	if e.get("model") != null and is_instance_valid(e.model):
		out = e.model.find_children("*", "MeshInstance3D", true, false)
		e.set_meta("st_skin_meshes", out)
	return out


## Apply (or clear) the skin + badges for this enemy's current statuses. `el_of` maps a status to its live element.
## `now` is the game clock (status durations for the badge rings); `time` must hold the kit clock.
func apply(e, kinds: Array, el_of: Callable, bounds: Vector2, now: float = NAN, seam := Color.TRANSPARENT) -> void:
	var s := top_status(kinds)
	var mode: int = int(MODE.get(s, 0))
	if mode != 0 and e.has_method("set_skin_visual"):
		e.set_skin_visual(true)
	var meshes := _meshes(e)
	var el: String = str(el_of.call(s)) if s != "" else ""
	var ab: Array = colors(s, el)
	var a: Color = ab[0]
	var b: Color = seam if seam.a>0 else ab[1]
	var height: float = maxf(bounds.y - bounds.x, 0.1)
	for m in meshes:
		if not is_instance_valid(m):
			continue
		var mi := m as MeshInstance3D
		if mode == 0:
			mi.remove_meta("st_skin_values")
			mi.set_instance_shader_parameter("st_pulse", 0.0)
			if mi.material_overlay == mat:
				mi.material_overlay = null
			continue
		if mi.material_overlay != mat:
			mi.remove_meta("st_skin_values")
			mi.material_overlay = mat
			mi.set_instance_shader_parameter("st_pulse", 0.0)
		var rest_y: float = 0.0
		if e.get("model") != null and is_instance_valid(e.model):
			var local_xf: Transform3D = _local_to_model(mi, e.model)
			var base_sc: Vector3 = e.get("_model_base_scale") if e.get("_model_base_scale") is Vector3 else e.model.scale
			rest_y = float(mi.get_meta("rest_y", local_xf.origin.y)) * base_sc.y
		# The exact payload is often unchanged for the entire status lifetime.
		# Keep evaluating rest transforms; only redundant RenderingServer writes are skipped.
		var values: Array = [mat, mode, a, b, height, rest_y - bounds.x, float(int(e.eid) % 17) * 0.13]
		if mi.get_meta("st_skin_values", []) == values:
			continue
		mi.set_meta("st_skin_values", values)
		mi.set_instance_shader_parameter("st_mode", float(mode))
		mi.set_instance_shader_parameter("st_a", a)
		mi.set_instance_shader_parameter("st_b", b)
		mi.set_instance_shader_parameter("st_h", height)
		mi.set_instance_shader_parameter("st_y0", rest_y - bounds.x)
		mi.set_instance_shader_parameter("st_seed", float(int(e.eid) % 17) * 0.13)
	if mode != 0:
		applied += 1
		_carriers[e.eid] = e
	else:
		_carriers.erase(e.eid)
		_pulse.erase(e.eid)
		if e.has_method("set_skin_visual"):
			e.set_skin_visual(false)
	_badges(e, kinds, el_of, bounds, now)


## Element colours a status paints with: [core, hot]. Stun and chill keep their own fixed tones.
static func colors(s: String, el: String) -> Array:
	var a: Color = Styles.color(el, "core") if el != "" else Color.WHITE
	var b: Color = Styles.color(el, "hot") if el != "" else Color.WHITE
	if s == "stun":
		a = Color(1.0, 0.85, 0.3); b = Color(1.0, 0.95, 0.6)
	elif s in ["cold", "slow"]:
		a = Color(0.55, 0.75, 0.95); b = Color(0.85, 0.97, 1.0)
	elif s == "blessed":
		a = Color("#F2C14E"); b = Color("#FFE69A")       # warm gold (Sister Agnes)
	elif s == "marching":
		a = Color("#F07A3A"); b = Color("#FFB070")       # red-orange (Drummer Tobias)
	return [a, b]


## Badge tone: R11 — dark-core elements (violet charge, deep teal) use the HOT tone so the badge keeps contrast.
static func badge_tint(s: String, el: String) -> Color:
	var c: Array = colors(s, el)
	return c[0] if (c[0] as Color).get_luminance() >= 0.42 else c[1]


static func icon_key(s: String) -> String:
	return "mana_mark" if s in ["prime", "imprint"] else s


## Statuses that get an overhead badge, priority order, one badge per icon (the mark family shares one), capped.
static func icon_statuses(kinds: Array, cap: int = MAX_ICONS) -> Array:
	var out: Array = []
	var keys := {}
	for s in ORDER:
		if out.size() >= cap:
			break
		if kinds.has(s) and not keys.has(icon_key(s)) and ICON_KEYS.has(icon_key(s)):
			keys[icon_key(s)] = true
			out.append(s)
	return out


## Seconds this status has left on the enemy (game clock); 0 when untimed / unknown.
static func status_left(e, s: String, now: float) -> float:
	if is_nan(now):
		return 0.0
	if s == "stun":
		return maxf(0.0, float(e.stun_until) - now)
	var left := 0.0
	for key in e.st:
		if str(key).get_slice("|", 0) == s and e.st[key] is Dictionary:
			left = maxf(left, float(e.st[key].get("left", 0.0)))
	return left


## The badges currently drawn above this enemy (tests / showcase).
func badges_of(e) -> Array:
	var node: MeshInstance3D = e.get_node_or_null("StatusIcons")
	return e.get_meta("st_icons", []) if node != null and node.visible else []


func _badges(e, kinds: Array, el_of: Callable, bounds: Vector2, now: float) -> void:
	var list := icon_statuses(kinds)
	var node: MeshInstance3D = e.get_node_or_null("StatusIcons")
	e.set_meta("st_icons", list)
	if list.is_empty():
		if node != null:
			node.visible = false
		e.set_meta("st_icon_seen", {})
		_icon_carriers.erase(e.eid)
		return
	if node == null:
		node = MeshInstance3D.new()
		node.name = "StatusIcons"
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		node.mesh = q
		node.material_override = icon_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 6.0      # the row is drawn in screen pixels around the anchor
		e.add_child(node)
	node.position = Vector3(0, bounds.y + 0.12, 0)
	var seen: Dictionary = e.get_meta("st_icon_seen", {})
	var next := {}
	var uniforms: Dictionary = {}
	var icon := Vector4.ZERO
	var onset := Vector4(-100, -100, -100, -100)
	var tick := Vector4(-100, -100, -100, -100)
	var end := Vector4.ZERO
	var total := Vector4.ZERO
	for i in list.size():
		var s: String = list[i]
		var rec: Array = (seen[s] as Array).duplicate() if seen.has(s) else [time, 0.0, 0.0, -100.0]
		var left := status_left(e, s, now)
		if left > 0.0 and (left > float(rec[2]) + 0.05 or float(rec[1]) <= 0.0):
			rec[1] = left                 # applied or refreshed: the ring fills again
		rec[1] = maxf(float(rec[1]), left)
		rec[2] = left
		next[s] = rec
		icon[i] = float(ICON_KEYS.find(icon_key(s)))
		onset[i] = float(rec[0])
		tick[i] = float(rec[3])
		end[i] = time + left
		total[i] = float(rec[1]) if left > 0.0 else 0.0
		uniforms["ic_tint%d" % i] = badge_tint(s, str(el_of.call(s)))
	e.set_meta("st_icon_seen", next)
	uniforms["ic_count"] = float(list.size())
	uniforms["ic_focus"] = 1.0 if _focused(e) else 0.0
	uniforms["ic_icon"] = icon
	uniforms["ic_onset"] = onset
	uniforms["ic_tick"] = tick
	uniforms["ic_end"] = end
	uniforms["ic_total"] = total
	_icon_parameters(node, uniforms)
	node.visible = true
	_icon_carriers[e.eid] = e
	badge_updates += 1


## Exact-value cache only. No duration, onset, tick, colour or sampling cadence is quantised.
func _icon_parameter(node: MeshInstance3D, key: String, value: Variant) -> void:
	var cache: Dictionary = node.get_meta("st_icon_values", {})
	if cache.has(key) and cache[key] == value:
		return
	cache[key] = value
	node.set_meta("st_icon_values", cache)
	node.set_instance_shader_parameter(key, value)


## Read metadata once for the whole row. The equality check and every individual field remain exact.
func _icon_parameters(node: MeshInstance3D, values: Dictionary) -> void:
	var cache: Dictionary = node.get_meta("st_icon_values", {})
	if cache == values:
		return
	for key in values:
		if not cache.has(key) or cache[key] != values[key]:
			node.set_instance_shader_parameter(key, values[key])
			cache[key] = values[key]
	node.set_meta("st_icon_values", cache)


func _focused(e) -> bool:
	return str(e.get("kind")) == "boss" or int(e.get("eid")) == focus_eid


## Contract §7 (quality pass 2026-11-27): badges simplify gradually at far zoom (smaller, fewer slots; the top
## priority statuses always stay). `size` = camera size; smoothstep, so camera moves never flicker a threshold.
## `focus` = the selected enemy (or null): its row and the boss's stay complete. Statuses and durations untouched.
func set_zoom(size: float, focus = null) -> void:
	var f := smoothstep(LOD_NEAR, LOD_FAR, size)
	if absf(f - far_lod) > 0.002 or (f == 0.0) != (far_lod == 0.0):
		far_lod = f
		icon_mat.set_shader_parameter("far_lod", f)
	var fid: int = int(focus.get("eid")) if focus != null and is_instance_valid(focus) else -1
	if fid != focus_eid:
		var old := focus_eid
		focus_eid = fid
		for id in [old, fid]:
			var e = _icon_carriers.get(id)
			if e != null and is_instance_valid(e):
				var node: MeshInstance3D = e.get_node_or_null("StatusIcons")
				if node != null: _icon_parameter(node, "ic_focus", 1.0 if _focused(e) else 0.0)


## One atlas of the Penpot status icons (assets/ carries .gdignore: read at runtime, never imported).
func _atlas() -> ImageTexture:
	var cols := 4
	var rows := int(ceil(float(ICON_KEYS.size()) / float(cols)))
	var img := Image.create_empty(cols * ATLAS_CELL, rows * ATLAS_CELL, false, Image.FORMAT_RGBA8)
	var pad := (ATLAS_CELL - 48) / 2
	for i in ICON_KEYS.size():
		var src: Image = null
		if FACTORY_ICONS.has(ICON_KEYS[i]):
			var tex: Texture2D = preload("res://ui/f2d.gd").icon_tight("ui", FACTORY_ICONS[ICON_KEYS[i]], Color.WHITE, 3)
			if tex != null:
				src = tex.get_image()
		if src == null:
			src = Assets.png("res://assets/ui/icon_st_%s.png" % ICON_KEYS[i])
		if src == null:
			continue
		src.convert(Image.FORMAT_RGBA8)
		if src.get_width() != 48:
			src.resize(48, 48, Image.INTERPOLATE_LANCZOS)
		img.blit_rect(src, Rect2i(0, 0, 48, 48), Vector2i((i % cols) * ATLAS_CELL + pad, (i / cols) * ATLAS_CELL + pad))
	img.generate_mipmaps()
	icon_mat.set_shader_parameter("atlas_cols", float(cols))
	icon_mat.set_shader_parameter("atlas_rows", float(rows))
	icon_mat.set_shader_parameter("cell_fill", 48.0 / float(ATLAS_CELL))
	return ImageTexture.create_from_image(img)


## A DoT tick on this enemy: the skin flares in the TICKING element's hot tone for PULSE_LIFE
## (decayed by step()). R12 (REVIEW_11-4): the element travels into the shared material's
## instance data — a poison tick on a burning enemy flares GREEN while the burn overlay stays
## the persistent status; the tick identity never repaints the worn skin.
func pulse(e, now: float, el: String = "") -> void:
	_pulse[e.eid] = [e, now, el]
	pulses += 1
	# the badge of THAT status bounces and flashes (a capped-out status only flares the body)
	var s: String = str(TICK_STATUS.get(el, ""))
	var i: int = (e.get_meta("st_icons", []) as Array).find(s)
	var node: MeshInstance3D = e.get_node_or_null("StatusIcons")
	if i < 0 or node == null:
		return
	var tick = node.get_instance_shader_parameter("ic_tick")
	var v: Vector4 = tick if tick is Vector4 else Vector4(-100, -100, -100, -100)
	v[i] = now
	_icon_parameter(node, "ic_tick", v)
	var seen: Dictionary = e.get_meta("st_icon_seen", {})
	if seen.has(s):
		seen[s][3] = now


var _expired: Array = []


func _prune(table: Dictionary) -> void:
	for id in table:
		if not is_instance_valid(table[id]): _expired.append(id)
	for id in _expired: table.erase(id)
	_expired.clear()


func step(now: float) -> void:
	# Body and badge animation both follow the simulation clock.
	time = now
	if _icon_carriers.is_empty() and _carriers.is_empty() and _pulse.is_empty(): return
	mat.set_shader_parameter("st_time", now)
	icon_mat.set_shader_parameter("ic_time", now)
	_prune(_icon_carriers)
	_prune(_carriers)
	for id in _pulse:
		var rec: Array = _pulse[id]
		var e = rec[0]
		if not is_instance_valid(e):
			_expired.append(id)
			continue
		var k: float = clampf(1.0 - (now - float(rec[1])) / PULSE_LIFE, 0.0, 1.0)
		var tick: Color = Styles.color(str(rec[2]), "hot") if Styles.has_element(str(rec[2])) else Color(1.0, 0.85, 0.35)
		for m in _meshes(e):
			if is_instance_valid(m):
				(m as MeshInstance3D).set_instance_shader_parameter("st_pulse", k)
				(m as MeshInstance3D).set_instance_shader_parameter("st_tick", tick)
				(m as MeshInstance3D).set_instance_shader_parameter("st_tick_mode", float(MODE.get(TICK_STATUS.get(str(rec[2]), ""), 0)))
		if k <= 0.0:
			_expired.append(id)

	for id in _expired: _pulse.erase(id)
	_expired.clear()


## R12 (REVIEW_11-6): cosmetics off strips EVERY current carrier at once — overlay off the
## meshes, badges hidden, pulse records cleared — so no stale body paint or icon can
## outlive a status that ended while the front was closed.
func clear_carriers() -> void:
	_pulse.clear()
	for e in _carriers.values():
		if not is_instance_valid(e):
			continue
		for m in _meshes(e):
			if is_instance_valid(m) and (m as MeshInstance3D).material_overlay == mat:
				m.remove_meta("st_skin_values")
				(m as MeshInstance3D).material_overlay = null
				(m as MeshInstance3D).set_instance_shader_parameter("st_pulse", 0.0)
		if e.has_method("set_skin_visual"):
			e.set_skin_visual(false)
	_carriers.clear()
	for e in _icon_carriers.values():
		if not is_instance_valid(e):
			continue
		var node: MeshInstance3D = e.get_node_or_null("StatusIcons")
		if node != null:
			node.visible = false
		e.set_meta("st_icons", [])
		e.set_meta("st_icon_seen", {})
	_icon_carriers.clear()


var _carriers := {}               # eid → enemy currently wearing the overlay
