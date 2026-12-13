extends RefCounted
## Regression checks for tools/ui_scale_audit.gd: scaled controls are identified by name at precision that
## separates a near-unit transform (1.0040) from 1.0000, manual _draw resampling is recorded as MANUAL_DRAW,
## and tagged or additive light is exempt from the scale audit.

const Audit := preload("res://tools/ui_scale_audit.gd")
const Fx := preload("res://ui/ui_fx.gd")


class FakeManual:
	extends Control

	func manual_draw_scale() -> Vector2:
		return Vector2(1.004, 1.004)

	func render_dst_rect() -> Rect2:
		return Rect2(Vector2.ZERO, Vector2(100.4, 100.4))


func run(_game, t) -> void:
	t.context = "ui_scale_audit"
	var rootc := Control.new()
	rootc.name = "AuditRoot"
	t.root.add_child(rootc)
	var scaler := Control.new()
	scaler.name = "NearUnitScaler"
	scaler.size = Vector2(100, 100)
	scaler.scale = Vector2(1.004, 0.996)
	rootc.add_child(scaler)
	var lines: Array[String] = Audit.audit(rootc)
	t.check(lines.any(func(l): return l.contains("NODE_SCALE") and l.contains("NearUnitScaler") and l.contains("1.0040")), "near-unit node scale is named with distinguishing precision", str(lines))
	scaler.free()
	var manual := FakeManual.new()
	manual.name = "ManualDrawer"
	manual.size = Vector2(100, 100)
	rootc.add_child(manual)
	lines = Audit.audit(rootc)
	t.check(lines.any(func(l): return l.contains("MANUAL_DRAW") and l.contains("ManualDrawer") and l.contains("1.0040")), "near-unit manual draw resampling is recorded with its control name", str(lines))
	manual.free()
	var tex := ImageTexture.create_from_image(Image.create(10, 10, false, Image.FORMAT_RGBA8))
	var holder := Control.new()
	holder.name = "GraftSparkTest"
	rootc.add_child(holder)
	var spr := TextureRect.new()
	spr.name = "PlainArt"
	spr.texture = tex
	spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spr.size = Vector2(40, 40)
	holder.add_child(spr)
	lines = Audit.audit(rootc)
	t.check(lines.any(func(l): return l.begins_with("SCALED_TEX") and l.contains("PlainArt")), "a GraftSpark ancestor name does not exempt scaled artwork", str(lines))
	spr.free()
	holder.free()
	var plain := Control.new()
	plain.name = "PlainHolder"
	rootc.add_child(plain)
	var glow := TextureRect.new()
	glow.name = "GlowSprite"
	glow.texture = tex
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.size = Vector2(40, 40)
	glow.scale = Vector2(1.25, 1.25)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add_mat
	plain.add_child(glow)
	lines = Audit.audit(rootc)
	t.check(not lines.any(func(l): return l.contains("GlowSprite")), "additive-blended texture is recognised as light", str(lines))
	glow.free()
	plain.free()
	var host := Control.new()
	rootc.add_child(host)
	var fx_spr: TextureRect = Fx.sprite(host, "vfx8_spark", Vector2(10, 10), Vector2(44, 44), Color.WHITE, false)
	t.check(fx_spr.texture != null and fx_spr.has_meta("light_effect") and Audit.audit(rootc).is_empty(), "Fx.sprite tags light without an additive material")
	rootc.free()
	t.finish()
