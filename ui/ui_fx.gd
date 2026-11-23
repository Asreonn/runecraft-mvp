extends RefCounted
## Short-lived UI light shared by the craft table, purchases and slot feedback. Only Penpot VFX textures
## (rune/vfx__* and vfx8_*); light layers use additive blending so they read as light,
## not as flat coloured shapes. Nothing here owns game state, and every node frees itself.
const Motion := preload("res://ui/ui_motion.gd")
const MAX_EFFECTS := 48

const UISkin := preload("res://ui/skin.gd")

## Grade (loot) light, same order as the slot wells: G1 grey, G2 green, G3 blue, G4 violet, G5 gold.
const GRADE_LIGHT := [Color("#C9C4B8"), Color("#86E06C"), Color("#62B4FF"), Color("#C08CFF"), Color("#FFCF5A")]

static var _add: CanvasItemMaterial


static func additive() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add


static func grade_light(grade: int) -> Color:
	return GRADE_LIGHT[clampi(grade, 1, 5) - 1]


static func sprite(parent: Node, key: String, at: Vector2, extent: Vector2, tint := Color.WHITE, glow := true) -> TextureRect:
	var image := TextureRect.new()
	image.texture = UISkin.tex(key)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.size = extent
	image.position = at - extent * 0.5
	image.pivot_offset = extent * 0.5
	image.modulate = tint
	if glow:
		image.material = additive()
	parent.add_child(image)
	return image


## Bounded, short-lived effect roots; cap drops presentation only, never a transaction.
static func _holder(parent: Control, effect_name: String) -> Control:
	if Motion.reduced_motion or not is_instance_valid(parent) or not parent.is_inside_tree(): return null
	if parent.get_tree().get_nodes_in_group("ui_transient_fx").size() >= MAX_EFFECTS: return null
	var holder := Control.new()
	holder.name = effect_name
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Containers must not sort this overlay into their content margins.
	if parent is Container: holder.set_as_top_level(true)
	parent.add_child(holder)
	if parent is Container:
		var transform: Transform2D = parent.get_global_transform()
		holder.global_position = transform.origin
		holder.rotation = transform.get_rotation()
		holder.scale = transform.get_scale()
	holder.add_to_group("ui_transient_fx")
	return holder


## A bright head with a short tail travelling along a soft arc, e.g. graft energy running down a conduit.
static func bolt(parent: Control, from: Vector2, to: Vector2, col: Color, duration := 0.42, delay := 0.0, bend := 18.0, node_name := "Bolt") -> void:
	var holder := _holder(parent, node_name)
	if holder == null: return
	var halo := sprite(holder, "rune/vfx__core-flash", from, Vector2(30, 30), Color(col, 0.0))
	var tail := sprite(holder, "vfx8_trail", from, Vector2(46, 9), Color(col, 0.0))
	var head := sprite(holder, "vfx8_spark", from, Vector2(14, 14), Color(col, 0.0))
	tail.pivot_offset = Vector2(46, 4.5)
	var mid := (from + to) * 0.5 + (to - from).orthogonal().normalized() * bend
	var tween := holder.create_tween()
	tween.tween_interval(delay)
	tween.tween_method(func(t: float):
		var p: Vector2 = from.lerp(mid, t).lerp(mid.lerp(to, t), t)
		var ahead: Vector2 = from.lerp(mid, minf(t + 0.05, 1.0)).lerp(mid.lerp(to, minf(t + 0.05, 1.0)), minf(t + 0.05, 1.0))
		var a := clampf(minf(t * 6.0, (1.0 - t) * 4.0), 0.0, 1.0)
		head.position = p - head.size * 0.5
		halo.position = p - halo.size * 0.5
		tail.position = p - tail.pivot_offset
		tail.rotation = (ahead - p).angle() if ahead != p else tail.rotation
		head.modulate.a = a
		halo.modulate.a = a * 0.45
		tail.modulate.a = a * 0.7,
		0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(holder.queue_free)


## Landing light: a quick soft flash and one thin expanding ring. Small by design; used where an item arrives.
static func land(parent: Control, at: Vector2, col: Color, extent := 64.0) -> void:
	var holder := _holder(parent, "LandingLight")
	if holder == null: return
	var flash := sprite(holder, "rune/vfx__core-flash", at, Vector2.ONE * extent * 1.4, Color(col, 0.75))
	var ring := sprite(holder, "rune/vfx__ring-glow", at, Vector2.ONE * extent, Color(col, 0.7))
	var rays := sprite(holder, "rune/vfx__reveal-rays__4", at, Vector2.ONE * extent * 1.8, Color(col, 0.35))
	ring.scale = Vector2.ONE * 0.65
	var tween := holder.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for image in [flash, ring, rays]:
		tween.tween_property(image, "modulate:a", 0.0, Motion.LIGHT)
	tween.tween_property(flash, "scale", Vector2.ONE * 0.7, Motion.LIGHT)
	tween.tween_property(ring, "scale", Vector2.ONE * 1.25, Motion.LIGHT)
	tween.tween_property(rays, "rotation", 0.16, Motion.LIGHT)
	tween.chain().tween_callback(holder.queue_free)


static func pop(control: Control, amount := 0.14) -> void:
	Motion.pop(control, amount)
