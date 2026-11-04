extends RefCounted
## Short-lived UI light shared by the craft table, purchases and slot feedback. Only Penpot VFX textures
## (vfx_glow / vfx_ring / vfx8_spark / vfx8_trail); light layers use additive blending so they read as light,
## not as flat coloured shapes. Nothing here owns game state, and every node frees itself.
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


## A bright head with a short tail travelling along a soft arc, e.g. graft energy running down a conduit.
static func bolt(parent: Control, from: Vector2, to: Vector2, col: Color, duration := 0.42, delay := 0.0, bend := 18.0, node_name := "Bolt") -> void:
	var holder := Control.new()
	holder.name = node_name
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var halo := sprite(holder, "vfx_glow", from, Vector2(30, 30), Color(col, 0.0))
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
	var flash := sprite(parent, "vfx_glow", at, Vector2.ONE * extent * 1.4, Color(col, 0.75))
	var ring := sprite(parent, "vfx_ring", at, Vector2.ONE * extent, Color(col, 0.6))
	ring.scale = Vector2.ONE * 0.45
	var tween := parent.create_tween().set_parallel(true)
	tween.tween_property(flash, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(flash, "scale", Vector2.ONE * 0.7, 0.32)
	tween.tween_property(ring, "scale", Vector2.ONE * 1.25, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(func():
		flash.queue_free(); ring.queue_free())


## Squash-and-settle on a control (slot, socket) when something lands in it.
static func pop(control: Control, amount := 0.14) -> void:
	if not is_instance_valid(control):
		return
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * (1.0 + amount)
	var tween := control.create_tween()
	tween.tween_property(control, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
