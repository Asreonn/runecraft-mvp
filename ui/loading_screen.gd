extends CanvasLayer
## Loading screen (user 4 Dec: "put a loading screen at the start"). Opened by the main menu one frame before the game
## scene loads (it lives under the tree root, so it survives the scene change and covers the world build), closed by
## the game after its warm-up (scripts/game.gd `_loading_warmup`: enemy models and every ability's VFX are drawn
## once under the cover, so their first appearance in play no longer stalls a frame). Script runs never show it.
## Factory parts only: the intro card's granite body and a factory sigil; text through i18n.

const F := preload("res://ui/f2d.gd")
const T := preload("res://ui/i18n.gd")
const S := preload("res://ui/style.gd")
const Tokens := preload("res://ui/tokens.gd")
const NAME := "LoadingScreen"

var _root: Control
var _spinner: TextureRect
var _status: Label
var _closing := false


static func open(tree: SceneTree):
	if "--script" in OS.get_cmdline_args() and OS.get_environment("RC_FORCE_LOADING") != "1":
		return null
	var existing = tree.root.get_node_or_null(NAME)
	if existing != null:
		return existing
	var ls = load("res://ui/loading_screen.gd").new()
	ls.name = NAME
	tree.root.add_child(ls)
	return ls


static func current(tree: SceneTree):
	return tree.root.get_node_or_null(NAME)


func _ready() -> void:
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Tokens.color("color.ink.900")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", F.box("intro.body"))
	panel.custom_minimum_size = Vector2(360, 0)
	center.add_child(panel)
	var m := MarginContainer.new()
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]: m.add_theme_constant_override(k, 24)
	panel.add_child(m)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	var title := S.label("RuneCraft", 36, Color.WHITE, "head")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 40)
	v.add_child(holder)
	_spinner = TextureRect.new()
	_spinner.texture = F.icon_tight("ui", "refresh", Tokens.color("color.gold.200"), 2)
	_spinner.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_spinner.size = Vector2(32, 32)
	_spinner.pivot_offset = Vector2(16, 16)
	holder.add_child(_spinner)
	holder.resized.connect(func(): _spinner.position = Vector2((holder.size.x - 32.0) * 0.5, 4.0))
	_status = S.label(T.t("loading"), 16, Tokens.color("color.bone.50"), "medium")
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_status)


func _process(dt: float) -> void:
	if _spinner != null:
		_spinner.rotation += dt * 3.0


## Fade out and free (called by the game when its warm-up is done).
func finish() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)
