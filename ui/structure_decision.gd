extends Control

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
## Structure, reveal, Seraph, and artifact decisions — Rune Language (Rün Dili) v3.
## Binding visual identities (CONTRACT.md §5 + structure_ui_v3):
##   - Title: V3.title inside the panel (RU.BANNER_H tall, never resized); a structure's diorama sits above it, inside.
##   - Runes: real 3D in-game renders in octagonal RuneIcon sockets with real grade beads.
##   - Towers: octagonal tower plates + carved tower glyphs + rarity collar + grade beads.
##   - Artifacts (Relics): crafted pointy-top hexagonal reliquary sockets (ui/relic_socket.gd)
##     with embossed artifact-specific emblems, rarity keystones, and 4-tier beads.
##   - Structures (Tribe / Boss Reveal / Seraph): real in-game 3D renders (assets/ui/structure_*.png)
##     inside an architectural beveled stone diorama frame (StructureFrameView) — NEVER a hexagon,
##     NEVER fake tier keystones.
##   - Chests (Abandoned Caravan): real 3D voxel chest renders (assets/ui/chest_{supply,merchant,sealed}.png)
##     with ZERO fake tier keystones, plus a live 3D hinged chest opening animation on selection.
##   - No redundant section headers (no "KEŞFET" / "ESERLER" repeating the title).
##   - No receipt panels during gameplay: committing a choice synchronously resolves the receipt and
##     triggers ui/reward_fly.gd (3D chest open + center pop + arc fly-to-destination, or crimson loss beat).
##     Direct legacy receipt views (`c._open({"mode":"receipt",...})`) stay cleanly supported for old saves & tests.
##   - Mysterious Cave: lighter slate surfaces, unmistakable "DAHA DERİNE İN" primary CTA carrying exact
##     mana + mana-stone cost pills (red + deficit tooltip when unaffordable) and "ÇIK" / "ÇIK VE AL" secondary.
## Transactions and rules remain owned exclusively by scripts/structures.gd.

const Motion := preload("res://ui/ui_motion.gd")
const Assets := preload("res://scripts/runtime_assets.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const UISkin := preload("res://ui/skin.gd")
const HW := preload("res://ui/hud_widgets.gd")
const T := preload("res://ui/i18n.gd")
const Fx := preload("res://ui/ui_fx.gd")
const CardV8 := preload("res://ui/card_v8.gd")
const RuneIcon := preload("res://ui/rune_icon.gd")
const RelicSocket := preload("res://ui/relic_socket.gd")
const RaritySlot := preload("res://ui/rarity_slot.gd")
const Keywords := preload("res://ui/keyword_text.gd")
const RelicReward := preload("res://ui/relic_reward.gd")
const Kit := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/f2d_controls.gd")
const V3 := preload("res://ui/hudv3_parts.gd")
const Tokens := preload("res://ui/tokens.gd")

const RELIC_TIERS := ["common", "rare", "epic", "legendary"]
const BANNER_H := 36.0   # the in-panel title height (= RU.BANNER_H)

var game
var panel: PanelContainer
var blocker: Control
var options: Array[Button] = []
var confirm_button: Button
var reroll_button: Button
var _reroll_index := -1
var story_label: Label
var cancel_button: Button
var _cave_leave_btn: Button
var title_label: Label
var line_label: Label
var _silence_label: Label
var reward_row: HBoxContainer
var option_grid: GridContainer
var option_scroll: ScrollContainer
var body: VBoxContainer
var _card_room: Control   # headroom above top-row cards (keystone + lift), else OptionsScroll clips them
var feature: Control
var actions: HBoxContainer
var story_rule: ColorRect
var selected := -1
var archetype := "story"
var _signature := ""
var _focus_before: Control
var relic                       # ui/relic_reward.gd (camp-warlord boss relics)
var _banner_holder: Control
var _view: Dictionary = {}
var _card_size := Vector2(184, 218)
var _altar_preview_socket: Control
var _altar_preview_name: Label
var _cave_bag_panel: Control
var _confirm_cost_row: HBoxContainer
var _deal_tweens: Array[Tween] = []
var _keyboard_nav := false
var _direct_cave := false       # true when Cave has 1 descend action (no HRP card) -> CTA directly descends
var _suppress_receipt := false  # prevents flashing the legacy receipt UI during synchronous confirm auto-advance


## The shared structure picker can leave the inventory side panel interactive.
class StructureBlocker extends Control:
	var screen: Control

	func _has_point(point: Vector2) -> bool:
		var hud = screen.game.hud
		if is_instance_valid(hud.right_panel) and hud.right_panel.is_visible_in_tree() and not hud.panel_collapsed:
			return not hud.right_panel.get_global_rect().has_point(get_global_transform() * point)
		return true


func setup(g) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = g
	name = "StructureDecision"
	theme = game.hud.root.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	blocker = StructureBlocker.new()
	blocker.screen = self
	blocker.name = "Blocker"
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.visible = false
	add_child(blocker)

	panel = PanelContainer.new()
	panel.name = "DecisionPanel"
	# Generous top content margin (48 px) so the native 88 px RU.title_banner overlaps cleanly without crowding body
	var v3_body: StyleBox = Kit.box("hudv3.band").duplicate()   # HUD v3 granite body (30 Nov: softer, less dense speckle)
	_body_box = v3_body
	v3_body.set_content_margin(SIDE_LEFT, 28); v3_body.set_content_margin(SIDE_RIGHT, 28); v3_body.set_content_margin(SIDE_TOP, 48); v3_body.set_content_margin(SIDE_BOTTOM, 28)
	panel.add_theme_stylebox_override("panel", v3_body)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.clip_contents = true
	panel.set_meta("tip_anchor", true)
	add_child(panel)
	V3.dress(panel)   # rune channel on top (split around the title / stage), corner studs, side pips
	cancel_button = V3.place_close(panel, _cancel, T.t("close"))
	cancel_button.name = "DecisionCancel"

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	panel.add_child(stack)

	# Synced title label kept hidden — the overlapping 88 px RU.title_banner carries the title visually.
	title_label = S.label("", 20, RU.INK, "head")
	title_label.visible = false
	stack.add_child(title_label)

	option_scroll = ScrollContainer.new()
	option_scroll.name = "OptionsScroll"
	option_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	option_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	option_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	stack.add_child(option_scroll)

	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	option_scroll.add_child(body)

	# 10 Dec 2026 (user: "hover edilince üstten eksik oluyor"): ScrollContainer clips; when the cards are the first
	# row their rarity keystone (5 px above the card) and the hover/selected lift were cut at its top edge.
	_card_room = Control.new()
	_card_room.name = "CardRoom"
	_card_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_card_room)

	story_label = S.label("", 17, Color("#E6E0CF"), "medium")     # 30 Nov (user: "hard to read"): body font, larger, bone
	story_label.add_theme_constant_override("outline_size", 2)
	story_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.55))
	story_label.name = "DecisionStory"
	story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(story_label)

	story_rule = ColorRect.new()
	story_rule.name = "StoryRule"
	story_rule.color = Color(RU.RULE_HI, 0.55)
	story_rule.custom_minimum_size = Vector2(0, 1)
	body.add_child(story_rule)

	line_label = S.label("", 15, RU.INK)
	line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(line_label)

	reward_row = HBoxContainer.new()
	reward_row.name = "RewardRow"
	reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_row.add_theme_constant_override("separation", 14)
	body.add_child(reward_row)

	option_grid = GridContainer.new()
	option_grid.name = "DecisionOptions"
	option_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	option_grid.add_theme_constant_override("h_separation", 14)
	option_grid.add_theme_constant_override("v_separation", 14)
	body.add_child(option_grid)
	var foot := Control.new()            # the card frames hang 4 px below their rect: keep them inside the scroll clip
	foot.name = "CardFootPad"
	foot.custom_minimum_size = Vector2(0, 2)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(foot)

	_silence_label = S.label("", 14, Tokens.color("color.amber.400"), "bold")
	_silence_label.name = "EventSilenceFooter"
	_silence_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_silence_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_silence_label.visible = false
	body.add_child(_silence_label)

	# Binding contract #5: secondary stone LEFT, primary gold RIGHT, 40 px high, Cinzel caps, no mouse focus halo.
	actions = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	stack.add_child(actions)

	_cave_leave_btn = HW.btn(RU.upper_tr(T.t("structure_leave")), "btn", Vector2(148, 44.0), "", _cancel)
	V3.set_button_kind(_cave_leave_btn, "secondary")
	_cave_leave_btn.name = "CaveLeave"
	_cave_leave_btn.add_theme_font_override("font", Tokens.font("button"))
	_cave_leave_btn.add_theme_font_size_override("font_size", Tokens.font_size("button"))
	_cave_leave_btn.visible = false
	actions.add_child(_cave_leave_btn)

	# Start-relic reroll (user, 10 Dec): its own secondary button beside the gold
	# confirm, never a card among the options. Shown only when the view carries one.
	reroll_button = HW.btn("", "btn", Vector2(148, 44.0), "", _reroll_start)
	V3.set_button_kind(reroll_button, "secondary")
	reroll_button.name = "DecisionReroll"
	reroll_button.visible = false
	actions.add_child(reroll_button)

	confirm_button = HW.btn(RU.upper_tr(T.t("structure_confirm")), "btn_gold", Vector2(168, 44.0), "", _confirm)
	V3.set_button_kind(confirm_button, "primary")
	confirm_button.name = "DecisionConfirm"
	confirm_button.add_theme_font_override("font", Tokens.font("button"))
	confirm_button.add_theme_font_size_override("font_size", Tokens.font_size("button"))
	confirm_button.mouse_entered.connect(_show_confirm_tip)
	confirm_button.mouse_exited.connect(func(): if game != null and game.hud != null and game.hud.tips != null: game.hud.tips.hide_tip(confirm_button))
	actions.add_child(confirm_button)

	# HUD v3 (user chose option A): the framed diorama — the structure's 3D render breaks out of a granite window
	# above the modal, the name lintel overlaps its bottom edge. Shown when the decision belongs to a structure and
	# there is room above the panel; otherwise only the lintel.
	_stage_holder = Control.new()
	_stage_holder.name = "DecisionStage"
	_stage_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_holder.visible = false
	add_child(_stage_holder)
	_stage_holder.add_child(preload("res://ui/f2d_controls.gd").picture(Kit.tex("hudv3.stage"), STAGE_SIZE))
	_stage_render = preload("res://ui/f2d_controls.gd").picture(null, Vector2(210, 210))
	_stage_render.position = Vector2(45, -30)   # the render rises just out of its window
	_stage_holder.add_child(_stage_render)
	_banner_holder = Control.new()
	_banner_holder.name = "DecisionBanner"
	_banner_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner_holder)

	relic = RelicReward.new()
	relic.setup(game, self)
	add_child(relic)

	game.hud.root.resized.connect(_layout_visible)
	game.hud.right_panel.visibility_changed.connect(_layout_visible, CONNECT_DEFERRED)
	visible = false
	_layout()
	refresh()


func _layout_visible() -> void:
	if relic.visible:
		_layout_canvas()
		relic._layout()
	elif visible:
		_layout()


func _layout_canvas() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = game.hud.ui_rect().size


func _card_dims(count: int, max_width: float) -> Dictionary:
	var pad := 56.0
	if bool(_view.get("is_seal", false)):
		var cs := Vector2(304, 316)
		var cols := clampi(count, 1, 2)
		while cols > 1 and cols * (cs.x + 18.0) - 18.0 + pad > max_width:
			cols -= 1
		return {"size": cs, "cols": cols, "width": maxf(cols * (cs.x + 18.0) - 18.0 + pad, 660.0), "hsep": 18, "vsep": 14}
	if bool(_view.get("is_event", false)):
		var cs := Vector2(252 if count <= 3 else 224, 304)
		var cols := clampi(count, 1, 3)
		while cols > 1 and cols * (cs.x + 16.0) - 16.0 + pad > max_width:
			cols -= 1
		return {"size": cs, "cols": cols, "width": maxf(cols * (cs.x + 16.0) - 16.0 + pad, 560.0), "hsep": 16, "vsep": 14}
	match archetype:
		"sacrifice":
			var cs := Vector2(90, 104) if count <= 12 else Vector2(76, 88)
			var want := 6 if count <= 12 else 8
			var cols := clampi(count, 1, want)
			while cols > 1 and cols * (cs.x + 12.0) - 12.0 + pad > max_width:
				cols -= 1
			var w := maxf(cols * (cs.x + 12.0) - 12.0 + pad, 540.0)
			return {"size": cs, "cols": cols, "width": w, "hsep": 12, "vsep": 12}
		"chance":
			if bool(_view.get("is_seraph", false)):
				# final polish: single-choice event = compact modal, the card is the render (no second "accept" text)
				return {"size": Vector2(220, 220), "cols": 1, "width": 360.0, "hsep": 14, "vsep": 12}
			var cs := Vector2(182, 214)
			var cols := clampi(count, 1, 3)
			while cols > 1 and cols * (cs.x + 14.0) - 14.0 + pad > max_width:
				cols -= 1
			return {"size": cs, "cols": cols, "width": minf(maxf(cols * (cs.x + 14.0) - 14.0 + pad, 480.0), 638.0), "hsep": 14, "vsep": 12}
		"pick":
			var cs := Vector2(176, 198)          # final polish: shorter cards, bigger currency icons
			var cols := clampi(count, 1, 4)
			while cols > 1 and cols * (cs.x + 14.0) - 14.0 + pad > max_width:
				cols -= 1
			return {"size": cs, "cols": cols, "width": maxf(cols * (cs.x + 14.0) - 14.0 + pad, 480.0), "hsep": 14, "vsep": 12}
		"story":
			var cs := Vector2(196, 246)          # final polish: room for a ~30 % bigger structure render
			var cols := clampi(count, 1, 4)
			while cols > 1 and cols * (cs.x + 14.0) - 14.0 + pad > max_width:
				cols -= 1
			# final polish: one card = a compact modal (no wide empty panel around a single small card)
			var min_w := 400.0 if count <= 1 else 500.0
			return {"size": cs, "cols": cols, "width": maxf(cols * (cs.x + 14.0) - 14.0 + pad, min_w), "hsep": 14, "vsep": 12}
		"relic", "shop":
			var cs := Vector2(204, 308)
			var cols := clampi(count, 1, 3)
			while cols > 1 and cols * (cs.x + 16.0) - 16.0 + pad > max_width:
				cols -= 1
			return {"size": cs, "cols": cols, "width": maxf(cols * (cs.x + 16.0) - 16.0 + pad, 500.0), "hsep": 16, "vsep": 14}
		"replace":
			var cs := Vector2(150, 200)
			var cols := clampi(count, 1, 4)
			while cols > 1 and cols * (cs.x + 12.0) - 12.0 + pad > max_width:
				cols -= 1
			return {"size": cs, "cols": cols, "width": maxf(cols * (cs.x + 12.0) - 12.0 + pad, 520.0), "hsep": 12, "vsep": 12}
		"depth":
			var w := minf(558.0, max_width)
			if _direct_cave:
				return {"size": Vector2.ZERO, "cols": 1, "width": w, "hsep": 12, "vsep": 10}
			return {"size": Vector2(w - pad, 58.0), "cols": 1, "width": w, "hsep": 12, "vsep": 10}
		"receipt":
			var rcount: int = reward_row.get_child_count()
			var w := 440.0 if rcount <= 1 else clampf(float(rcount) * 190.0 + 70.0, 480.0, 680.0)
			return {"size": Vector2.ZERO, "cols": 1, "width": w, "hsep": 12, "vsep": 12}
	return {"size": Vector2(180, 214), "cols": clampi(count, 1, 3), "width": 500.0, "hsep": 14, "vsep": 12}


## Every modal (decisions, castle letters, camp relics) is centred on the screen. User 13 Dec 2026: "not in the exact
## centre, slightly left — fix it at the root": the old rule (design decision 21) centred it in the space left of an
## open Craft / merchant panel. That panel stays clickable during a structure pick (StructureBlocker), so the modal must
## not cover it either: the area stays centred on the screen and only narrows symmetrically to keep 24 px clear of it.
const CENTRED_MIN_W := 700.0


func _free_area() -> Rect2:
	var sz: Vector2 = game.hud.ui_rect().size
	var avail := Rect2(20.0, HUD_TOP, maxf(64.0, sz.x - 40.0), maxf(64.0, sz.y - HUD_TOP - 8.0))
	var hud = game.hud
	if hud != null and is_instance_valid(hud.right_panel) and hud.right_panel.is_visible_in_tree() and not hud.panel_collapsed:
		var craft: Rect2 = get_global_transform().affine_inverse() * hud.right_panel.get_global_rect()
		var mid := sz.x * 0.5
		var half := minf(avail.size.x * 0.5, craft.position.x - 24.0 - mid)
		if half * 2.0 >= CENTRED_MIN_W:
			avail.position.x = mid - half
			avail.size.x = half * 2.0
		else:                                          # narrow screens: no centred room beside Craft, use the free side
			avail.size.x = minf(avail.size.x, maxf(0.0, craft.position.x - 24.0 - avail.position.x))
	return avail


func _layout() -> void:
	if panel == null or game == null or game.hud == null:
		return
	_layout_canvas()
	var count := options.size()
	var free_area := _free_area()
	var max_width: float = free_area.size.x
	var spec := _card_dims(count, max_width)
	# Reserve the close key and its clearance beside the centred native stage. Decision 25: when the
	# free area is narrower than stage + close-key clearance, the stage takes the existing height
	# fallback's title-only treatment instead of the panel expanding into the Craft panel.
	var min_stage_width := STAGE_SIZE.x + 2.0 * (V3.CLOSE_SIZE + V3.CLOSE_RIGHT_INSET + V3.TITLE_INSET)
	var stage_fits: bool = _stage_wanted and max_width >= min_stage_width
	var width: float = minf(maxf(float(spec.width), min_stage_width if stage_fits else 0.0), max_width)
	_stage_on = stage_fits
	var columns: int = int(spec.cols)
	var inner := maxf(240.0, width - 56.0)
	var content_width := inner
	if _cave_leave_btn.visible:
		var leave_room := inner - confirm_button.get_combined_minimum_size().x - float(actions.get_theme_constant("separation"))
		_cave_leave_btn.custom_minimum_size.x = clampf(leave_room, 120.0, 148.0)
	var action_height: float = maxf(confirm_button.get_combined_minimum_size().y, _cave_leave_btn.get_combined_minimum_size().y if (_cave_leave_btn != null and _cave_leave_btn.visible) else 0.0)
	_body_box.set_content_margin(SIDE_TOP, _top_margin(_stage_on))
	var chrome: float = _top_margin(_stage_on) + 28.0 + 14.0 + action_height
	var max_panel_h := free_area.size.y

	line_label.add_theme_font_size_override("font_size", 15)
	# Decision 28: a long receipt scrolls at the normal 15 px inside the hidden-scrollbar scroll
	# (the scroll viewport is capped below, Continue stays outside it) — text is never shrunk to fit.
	var line_h := RU.text_height(line_label, content_width) + 2.0
	var story_h := RU.text_height(story_label, content_width) + 2.0
	line_label.custom_minimum_size = Vector2(content_width, line_h if line_label.visible else 0.0)
	story_label.custom_minimum_size = Vector2(content_width, story_h if story_label.visible else 0.0)
	if _silence_label != null:
		var sil_h := RU.text_height(_silence_label, content_width) + 4.0
		_silence_label.custom_minimum_size = Vector2(content_width, sil_h if _silence_label.visible else 0.0)

	option_grid.add_theme_constant_override("h_separation", int(spec.hsep))
	option_grid.add_theme_constant_override("v_separation", int(spec.vsep))
	if count > 0:
		var csz: Vector2 = spec.size
		if archetype == "depth":
			csz = Vector2(inner, 58.0)
		else:
			var max_card_w := floorf((inner - float(maxi(0, columns - 1)) * float(spec.hsep)) / float(maxi(1, columns)))
			if csz.x > max_card_w and max_card_w >= 64.0:
				csz.x = max_card_w
		_card_size = csz
		for o in options:
			o.custom_minimum_size = csz
			o.size = csz
			var face: Control = o.get_node_or_null("Face")
			if face != null and face.size != csz:
				face.size = csz
				face.pivot_offset = csz * 0.5
				var fr: Control = face.get_node_or_null("CardFrame")
				if fr != null:
					fr.size = csz + Vector2(8, 8)
				if o.has_meta("depth_row"):
					var dr: Control = o.get_meta("depth_row")
					if is_instance_valid(dr):
						dr.size = csz - Vector2(24, 12)
	option_grid.columns = maxi(1, columns)
	option_grid.visible = count > 0
	story_rule.visible = story_label.visible and (line_label.visible or reward_row.visible or count > 0)

	_card_room.visible = count > 0 and not story_label.visible
	var body_min: float = body.get_combined_minimum_size().y
	if _stage_on and body_min + chrome + 4.0 > max_panel_h:
		# no room for the diorama: title only (the structure render never squeezes the content)
		_stage_on = false
		_body_box.set_content_margin(SIDE_TOP, _top_margin(false))
		chrome = _top_margin(false) + 28.0 + 14.0 + action_height
	option_scroll.custom_minimum_size.y = clampf(body_min + 1.0, 0.0, maxf(0.0, max_panel_h - chrome - 4.0))
	panel.size = Vector2(width, minf(max_panel_h, body_min + chrome + 4.0)).ceil()
	panel.position = ((size - panel.size) * 0.5).round()
	panel.position.x = floorf(free_area.position.x + (free_area.size.x - panel.size.x) * 0.5)   # centred in the free area (decision 21)
	panel.position.y = maxf(panel.position.y, HUD_TOP)      # never over the top HUD bands
	_layout_banner()
	# 30 Nov (user: "no needless empty space; efficient panels, truly centred"): a column / card-size change is only
	# measured on the next frame — the first pass could pin the scroll to the stale (taller) grid. Re-check once.
	_measured_body = body_min
	if not _settle_queued:
		_settle_queued = true
		_settle_layout.call_deferred()


var _measured_body := -1.0
var _settle_queued := false

func _settle_layout() -> void:
	_settle_queued = false
	if not visible or body == null:
		return
	var keep := option_scroll.custom_minimum_size.y
	option_scroll.custom_minimum_size.y = 0.0
	if absf(body.get_combined_minimum_size().y - _measured_body) > 0.5:
		_layout()
	else:
		option_scroll.custom_minimum_size.y = keep


## HUD v3 (30 Nov): the title sits inside the panel; with a structure, its diorama sits inside the panel's top,
## centred, the title under it, and the top channel splits around the stage (it belongs to the panel, it is not
## pinned on). Everything is drawn 1:1.
const HUD_TOP := 116.0
const STAGE_INSET := 14.0
const STAGE_SIZE := Vector2(300, 172)

func _top_margin(stage_on: bool) -> float:
	return (STAGE_INSET + STAGE_SIZE.y + 2.0 + V3.TITLE_H + V3.TITLE_INSET) if stage_on else V3.TITLE_CONTENT_TOP


func _layout_banner() -> void:
	if _banner_holder == null or _banner_holder.get_child_count() == 0:
		return
	var b: Control = _banner_holder.get_child(_banner_holder.get_child_count() - 1)
	var bw := minf(b.custom_minimum_size.x, panel.size.x - 48.0)
	b.size = Vector2(bw, RU.BANNER_H)
	b.pivot_offset = b.size * 0.5
	_stage_holder.visible = _stage_on
	if _stage_on:
		_stage_holder.position = Vector2(floorf(panel.position.x + (panel.size.x - STAGE_SIZE.x) * 0.5), panel.position.y + STAGE_INSET)
		_banner_holder.position = Vector2(floorf(panel.position.x + (panel.size.x - bw) * 0.5), panel.position.y + STAGE_INSET + STAGE_SIZE.y + 2.0)
		V3.set_title_gap(panel, STAGE_SIZE.x + 20.0)
	else:
		_banner_holder.position = Vector2(floorf(panel.position.x + (panel.size.x - bw) * 0.5), panel.position.y + V3.TITLE_INSET)
		V3.set_title_gap(panel, bw + 16.0)


var _body_box: StyleBox
var _stage_on := false
var _stage_holder: Control
var _stage_render: TextureRect
var _stage_wanted := false


func _structure_kind() -> String:
	var d: Dictionary = game.structures.meta().get("decision", {}) if game != null and game.structures != null else {}
	var id := str(d.get("poi", ""))
	if id == "":
		return ""
	return str(game.structures.poi(id).get("kind", ""))


func refresh() -> void:
	if game == null or game.structures == null:
		return
	var view: Dictionary = game.structures.decision_view()
	if _suppress_receipt and str(view.get("archetype", "")) == "receipt":
		return
	if not game.structures.is_open() or view.is_empty():
		_kill_deal_tweens()
		if relic != null:
			relic.hide_view()
		# only when the screen really closes: every HUD refresh lands here while no structure is open, and closing
		# the tooltips then killed every ordinary tooltip in the game (tips-v2, perf_v2; quality pass 2026-11-27)
		if (visible or archetype != "") and game.hud != null and game.hud.tips != null:
			game.hud.tips.close_all()
		if visible and is_instance_valid(_focus_before):
			_focus_before.grab_focus()
		if archetype != "":
			AudioDirector.emit_at(self, "ui.close")
		blocker.visible = false
		_banner_holder.visible = false
		Motion.close(self)
		archetype = ""
		_signature = ""
		_view = {}
		return

	if archetype == "":
		open()
	Motion.restore(self)
	if str(view.get("archetype", "")) in ["boss_relic", "boss_replace"]:
		if not visible:
			_focus_before = get_viewport().gui_get_focus_owner()
			game.hud.tips.close_all()
		archetype = str(view.archetype)
		_signature = ""
		_view = view
		blocker.visible = false
		panel.visible = false
		_banner_holder.visible = false
		visible = true
		move_to_front()
		relic.show_view(view)
		return

	if relic != null:
		relic.hide_view()
	blocker.visible = true
	panel.visible = true
	_banner_holder.visible = true

	var was_open: bool = visible
	var signature := var_to_str(view)
	if signature == _signature:
		return
	if not visible:
		_focus_before = get_viewport().gui_get_focus_owner()
		game.hud.tips.close_all()
	_signature = signature
	_view = view
	_keyboard_nav = false
	selected = -1
	_kill_deal_tweens()
	option_scroll.scroll_vertical = 0

	for old: Node in option_grid.get_children():
		option_grid.remove_child(old)
		old.queue_free()
	options.clear()
	if feature != null:
		body.remove_child(feature)
		feature.queue_free()
		feature = null
	_altar_preview_socket = null
	_altar_preview_name = null
	_cave_bag_panel = null

	archetype = str(view.get("archetype", "story"))
	title_label.text = str(view.get("title", ""))

	# Binding contract #8: open right Craft/Relic panel beside structures acting on inventory/relics.
	if archetype in ["sacrifice", "relic", "shop", "replace"]:
		_open_belt()

	# Native 88 px RU.title_banner (NEVER pass a reduced height!).
	# Crimson for Ancient Altar (user-approved), Seraph risk, and negative outcomes; Gold for gains/discovery.
	for old_b in _banner_holder.get_children():
		_banner_holder.remove_child(old_b)
		old_b.queue_free()
	var is_crimson: bool = (archetype == "sacrifice") or bool(view.get("is_seraph", false)) or (archetype == "receipt" and bool(view.get("negative", false)))
	var banner := V3.title(str(view.get("title", "")), "red" if is_crimson else "stone")
	_banner_holder.add_child(banner)
	var skind := _structure_kind()
	var render_path := "res://assets/ui/structure_%s.png" % skind
	_stage_wanted = skind != "" and preload("res://scripts/runtime_assets.gd").exists(render_path)
	_stage_on = _stage_wanted
	if _stage_wanted:
		_stage_render.texture = UISkin.tex("structure_" + skind)

	# Legacy receipt fallback (for direct c._open({"mode":"receipt",...}) tests & old saves; real gameplay uses reward_fly!)
	line_label.text = str(view.get("line", "")) if archetype == "receipt" else ""
	line_label.add_theme_color_override("font_color", RU.INK)
	for c in reward_row.get_children():
		reward_row.remove_child(c)
		c.queue_free()
	var rewards: Array = view.get("rewards", []) if archetype == "receipt" else []
	for r in rewards:
		reward_row.add_child(_reward_chip(r))
	if not rewards.is_empty():
		line_label.text = ""
	reward_row.visible = not rewards.is_empty()
	line_label.visible = not line_label.text.is_empty()

	story_label.text = str(view.get("story", ""))
	story_label.visible = not story_label.text.is_empty()
	if bool(view.get("is_event", false)):
		story_label.add_theme_font_override("font", Tokens.font("card_title"))
		story_label.add_theme_font_size_override("font_size", 16)
		line_label.visible = false
	else:
		story_label.add_theme_font_override("font", S.font("medium"))
		story_label.add_theme_font_size_override("font_size", 17)
	if _silence_label != null:
		var sil_txt := str(view.get("silence", ""))
		_silence_label.text = sil_txt
		_silence_label.visible = not sil_txt.is_empty()

	var rows: Array = view.get("options", [])
	_direct_cave = (archetype == "depth" and rows.size() == 1 and not bool(rows[0].get("hrp", false)))

	var can_close := bool(view.get("cancel", false))
	cancel_button.tooltip_text = str(view.get("cancel_text", T.t("close")))
	V3.set_close_visible(panel, can_close)
	if _cave_leave_btn != null:
		_cave_leave_btn.text = str(view.get("cancel_text", T.t("structure_leave")))
		_cave_leave_btn.visible = _direct_cave and can_close

	_configure_confirm_button(view, rows)
	if reroll_button != null:
		var has_reroll: bool = view.has("reroll_label")
		reroll_button.visible = has_reroll
		if has_reroll:
			reroll_button.text = str(view.reroll_label)
			reroll_button.disabled = bool(view.get("reroll_disabled", true))
			_reroll_index = int(view.get("reroll_index", -1))
		else:
			_reroll_index = -1

	var max_w: float = _free_area().size.x
	var is_caravan_chests: bool = (archetype == "chance" and not bool(view.get("is_seraph", false)) and not rows.is_empty() and str(rows[0].get("icon", "")) != "seal8")
	var pre_count := (3 + maxi(0, rows.size() - 1)) if is_caravan_chests else (0 if _direct_cave else rows.size())
	_card_size = _card_dims(pre_count, max_w).size

	match archetype:
		"depth": _depth_feature(view)
		"sacrifice": _altar_feature(view)
		"replace": _incoming_relic_feature(view)

	if _direct_cave:
		# Single-action Cave: the gold primary CTA directly says "DAHA DERİNE İN" with its mana + stone cost pills!
		selected = 0
		confirm_button.disabled = bool(rows[0].get("disabled", false))
	elif is_caravan_chests:
		for i: int in 3:
			var look: String = ["supply", "merchant", "sealed"][i]
			_add(_chest_card(rows[0], look, 0, i))
		for extra_i in range(1, rows.size()):
			_add(_option(rows[extra_i], extra_i))
	else:
		for i: int in rows.size():
			_add(_option(rows[i], i))

	if options.is_empty() and not _direct_cave and archetype != "receipt":
		line_label.text = T.t("structure_no_targets")
		line_label.visible = true

	if not _direct_cave:
		confirm_button.disabled = archetype != "receipt"
		if options.size() == 1 and not options[0].disabled:
			_select(0)

	visible = true
	move_to_front()
	_layout()

	if not was_open:
		Motion.open(panel)
		_banner_in(banner, RU.BAD if is_crimson else RU.GOLD)
	else:
		_banner_in(banner, RU.BAD if is_crimson else RU.GOLD)
	_deal_cards()


## Configures primary confirm button: standard Cinzel verb, or for Cave direct descent, embeds
## exact mana + mana-stone cost pills right inside the gold CTA (red when unaffordable).
func _configure_confirm_button(view: Dictionary, rows: Array) -> void:
	if _confirm_cost_row != null and is_instance_valid(_confirm_cost_row):
		confirm_button.remove_child(_confirm_cost_row)
		_confirm_cost_row.queue_free()
		_confirm_cost_row = null
	var verb := str(view.get("confirm_text", T.t("structure_confirm")))
	if _direct_cave and not rows.is_empty():
		var row: Dictionary = rows[0]
		verb = str(row.get("label", verb))     # final polish: "DESCEND TO DEPTH n" + its price, in one place
		var cm := int(row.get("cost_mana", 0))
		var cs := int(row.get("cost_stones", 0))
		var dm := int(row.get("deficit_mana", 0))
		var ds := int(row.get("deficit_stones", 0))
		var unavail := bool(row.get("disabled", false))
		confirm_button.text = ""
		var hb := HBoxContainer.new()
		hb.name = "CaveCostCTA"
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 14
		hb.offset_right = -12
		hb.offset_top = 4
		hb.offset_bottom = -4
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 8)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		confirm_button.add_child(hb)
		_confirm_cost_row = hb

		var lbl := _cta_label(verb)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		hb.add_child(lbl)

		if cm > 0:
			var mp := _cta_cost_pill("mana", cm, dm > 0)
			hb.add_child(mp)
		if cs > 0:
			var sp := _cta_cost_pill("stones", cs, ds > 0)
			hb.add_child(sp)
		var row_width := hb.get_combined_minimum_size().x + hb.offset_left - hb.offset_right
		confirm_button.custom_minimum_size = Vector2(maxf(248.0, ceilf(row_width)), 44.0)
	elif int(view.get("cost_stones", 0)) > 0:
		# final polish 2026-11-27 (Nomad Tribe): the reveal price sits in the action button, not on every card
		var cs2 := int(view.cost_stones)
		var short := int(view.get("owned_stones", 0)) < cs2
		confirm_button.text = ""
		var vw := Tokens.font("button").get_string_size(verb, HORIZONTAL_ALIGNMENT_LEFT, -1, Tokens.font_size("button")).x
		confirm_button.custom_minimum_size = Vector2(maxf(220.0, vw + 140.0), 44.0)
		var hb2 := HBoxContainer.new()
		hb2.name = "CostCTA"
		hb2.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb2.offset_left = 14
		hb2.offset_right = -12
		hb2.offset_top = 4
		hb2.offset_bottom = -4
		hb2.alignment = BoxContainer.ALIGNMENT_CENTER
		hb2.add_theme_constant_override("separation", 8)
		hb2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		confirm_button.add_child(hb2)
		_confirm_cost_row = hb2
		var lbl2 := _cta_label(verb)
		lbl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl2.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		hb2.add_child(lbl2)
		hb2.add_child(_cta_cost_pill("stones", cs2, short))
	else:
		confirm_button.text = verb
		var need_w := maxf(168.0, Tokens.font("button").get_string_size(verb, HORIZONTAL_ALIGNMENT_LEFT, -1, Tokens.font_size("button")).x + 48.0)
		confirm_button.custom_minimum_size = Vector2(need_w, 44.0)


func _cta_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Tokens.font("button"))
	l.add_theme_font_size_override("font_size", Tokens.font_size("button"))
	l.add_theme_color_override("font_color", Tokens.color("color.ink.800"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _cta_cost_pill(currency: String, amount: int, unaffordable: bool) -> PanelContainer:
	var bg := Color("#5A1C24") if unaffordable else Color("#5A3A10")
	var border := Color("#C94A58") if unaffordable else Color(0, 0, 0, 0.48)
	var ink := Color("#FFB0B8") if unaffordable else Color("#FFF0B8")
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size = Vector2(58, 26)
	p.add_theme_stylebox_override("panel", RU.flat_box(bg, border, 6, Vector4(7, 2, 8, 2), 1))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_cost_glyph("rune/resource__icon__mana-stone" if currency == "stones" else "rune/resource__icon__mana", 15))
	var l := S.label(RU.fmt_int(amount), 13, ink, "bold")
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	h.add_child(l)
	p.add_child(h)
	return p


func _show_confirm_tip() -> void:
	if not _direct_cave or game == null or game.hud == null or game.hud.tips == null:
		return
	var rows: Array = _view.get("options", [])
	if rows.is_empty():
		return
	var row: Dictionary = rows[0]
	var parts: Array[String] = []
	var dm := int(row.get("deficit_mana", 0))
	var ds := int(row.get("deficit_stones", 0))
	if dm > 0:
		parts.append("[color=#FF9EA8]%s[/color]" % T.t("structure_deficit_mana", {"n": RU.fmt_int(dm)}))
	if ds > 0:
		parts.append("[color=#FF9EA8]%s[/color]" % T.t("structure_deficit_stones", {"n": RU.fmt_int(ds)}))
	if not parts.is_empty():
		game.hud.tips.show_tip("\n".join(parts), confirm_button)


# ------------------------------------------------------------------ keyboard & animations

func _input(event: InputEvent) -> void:
	if not visible or not panel.visible:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = (event as InputEventKey).keycode
	if k >= KEY_1 and k <= KEY_9:
		var idx := k - KEY_1
		if _direct_cave and idx == 0:
			if not confirm_button.disabled:
				_confirm()
			else:
				RU.nudge_invalid(confirm_button)
			get_viewport().set_input_as_handled()
		elif idx < options.size():
			_skip_deal_animations()
			if not options[idx].disabled:
				_select(idx)
			else:
				RU.nudge_invalid(options[idx])
			get_viewport().set_input_as_handled()
		elif idx == options.size() and reroll_button != null and reroll_button.visible:
			# "4" keeps working for the reroll now that it is a button, not a card.
			if not reroll_button.disabled:
				_reroll_start()
			else:
				RU.nudge_invalid(reroll_button)
			get_viewport().set_input_as_handled()
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		_skip_deal_animations()
		if archetype == "receipt" or (_direct_cave and not confirm_button.disabled) or (selected >= 0 and not confirm_button.disabled):
			_confirm()
		elif _direct_cave and confirm_button.disabled:
			RU.nudge_invalid(confirm_button)
		get_viewport().set_input_as_handled()
	elif k == KEY_SPACE:
		if not _deal_tweens.is_empty():
			_skip_deal_animations()
		elif archetype == "receipt":
			_confirm()
		elif game != null and game.hud != null and game.hud.reward_fly != null and game.hud.reward_fly.is_playing():
			game.hud.reward_fly.skip_all()
		get_viewport().set_input_as_handled()
	elif k == KEY_ESCAPE:
		_skip_deal_animations()
		if cancel_button.visible:
			_cancel()
		get_viewport().set_input_as_handled()
	elif k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		if not options.is_empty():
			_keyboard_nav = true
			_step_selection(1 if k in [KEY_RIGHT, KEY_DOWN] else -1)
			get_viewport().set_input_as_handled()


func _step_selection(dir: int) -> void:
	var n := options.size()
	if n == 0:
		return
	var start := selected if selected >= 0 else (0 if dir > 0 else n - 1)
	for step in n:
		var idx := posmod(start + dir * (step + (0 if selected < 0 else 1)), n)
		if not options[idx].disabled:
			_select(idx)
			return


func _banner_in(banner: Control, flash_col: Color) -> void:
	if Motion.reduced_motion:
		return
	banner.modulate.a = 0.0
	var tw := banner.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(banner, "modulate:a", 1.0, 0.16).set_delay(0.04)
	_flash_deferred.call_deferred(_banner_holder, Vector2(banner.size.x * 0.5, BANNER_H * 0.5), flash_col, 145.0)


func _flash_deferred(parent: Control, at: Vector2, col: Color, extent: float) -> void:
	if is_instance_valid(parent) and parent.is_inside_tree():
		Fx.land(parent, at, col, extent)


func _deal_cards() -> void:
	_kill_deal_tweens()
	if Motion.reduced_motion or options.is_empty():
		return
	for i in options.size():
		var face: Control = options[i].get_node_or_null("Face")
		if face == null:
			continue
		face.modulate.a = 0.0
		var delay := 0.04 + 0.045 * minf(float(i), 8.0)
		var tw := face.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(face, "modulate:a", 1.0, 0.14).set_delay(delay)
		tw.tween_callback(func(): _deal_tweens.erase(tw))
		_deal_tweens.append(tw)


func _kill_deal_tweens() -> void:
	for tw in _deal_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_deal_tweens.clear()


func _skip_deal_animations() -> void:
	if _deal_tweens.is_empty():
		return
	_kill_deal_tweens()
	for o in options:
		var face: Control = o.get_node_or_null("Face")
		if face != null:
			face.modulate.a = 1.0
		_update_ink(o)


func _open_belt() -> void:
	var hud = game.hud
	if hud == null:
		return
	hud.set_panel_collapsed(false, false, false)
	hud.select_tab("craft", false)


# ------------------------------------------------------------------ option wiring

func _add(button: Button) -> void:
	var index := options.size()
	button.name = "DecisionOption%d" % index
	button.pressed.connect(func() -> void:
		_skip_deal_animations()
		_select(index))
	button.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and ev.double_click:
			if not button.disabled:
				_skip_deal_animations()
				_select(index)
				_confirm()
			else:
				RU.nudge_invalid(button))
	button.toggled.connect(func(_on: bool) -> void: _update_ink(button))
	button.mouse_entered.connect(func() -> void:
		_update_ink(button)
		_show_option_tip(button))
	button.mouse_exited.connect(func() -> void:
		_update_ink(button)
		game.hud.tips.hide_tip(button))
	option_grid.add_child(button)
	options.append(button)
	_update_ink(button)


func _base_button(row: Dictionary, choice: int) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = bool(row.get("disabled", false))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not button.disabled else Control.CURSOR_ARROW
	button.set_meta("choice", choice)
	button.set_meta("row", row)
	button.set_meta("text_labels", [])
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return button


## Where the card content must end (user 27 Nov: "alt frame'ler gözükmüyor, çakışma var"): above the tile's rim.
static func _rim_top(sz: Vector2) -> float:
	return sz.y - 8.0     # HUD v3 tile: content ends above its 3 px rim + shadow


func _make_face(b: Button, sz: Vector2, halo_col := Color(0, 0, 0, 0), halo_alpha := 0.0, nine_slice := false) -> Control:
	var face := Control.new()
	face.name = "Face"
	face.size = sz
	face.pivot_offset = sz * 0.5
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(face)
	if halo_alpha > 0.005:
		var halo := Fx.halo(face, sz * 0.5, sz * Vector2(1.45, 1.32), Color(halo_col, halo_alpha))
		halo.name = "CardHalo"
		halo.set_meta("light_effect", true)
	# HUD v3 tile frame (factory hudv3.tile, flat night fill + hairline: nine-sliced without visible stretching)
	var fr_p := Panel.new()
	fr_p.name = "CardFrame"
	fr_p.size = sz
	fr_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr_p.add_theme_stylebox_override("panel", Kit.box("hudv3.tile", "sold" if b.disabled else "default"))
	face.add_child(fr_p)
	b.set_meta("card_frame", fr_p)
	return face


func _option(row: Dictionary, index: int) -> Button:
	if bool(row.get("hrp", false)):
		return _hrp_card(row, index)
	if bool(_view.get("is_event", false)):
		return _event_card(row, index)
	if bool(_view.get("is_seal", false)):
		return _seal_card(row, index)
	match archetype:
		"pick": return _pick_card(row, index)
		"relic", "shop": return _relic_card(row, index)
		"replace": return _relic_replace_card(row, index)
		"sacrifice": return _rune_card(row, index)
		"chance": return _seraph_card(row, index)
		"depth": return _depth_action_card(row, index)
	return _structure_card(row, index)


const _TONE_COLOR := {
	"cost": Color("#FF9EA8"),
	"gain": Color("#8ED45E"),
	"loss": Color("#F06A5A"),
	"delayed": Color("#F0A040"),
	"chance": Color("#C39BE8"),
	"neutral": Color("#ECE6D6"),
	"mod": Color("#E6E0CF"),
}


func _semantic_icon_control(icon_id: String, tint: Color, sz: float = 18.0) -> Control:
	if icon_id.begins_with("f2d:"):
		icon_id = icon_id.trim_prefix("f2d:")
	if icon_id == "clock":
		return RU.sigil_icon("hourglass", sz, tint)
	if icon_id == "rune":
		return RU.sigil_icon("prism", sz, tint)
	if icon_id == "stones":
		var tr := TextureRect.new()
		tr.texture = UISkin.tex("rune/resource__icon__mana-stone")
		tr.custom_minimum_size = Vector2(sz, sz)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	if icon_id == "chest":
		var tr := TextureRect.new()
		tr.texture = Kit.tex("merchant.chest", "tower_small_rare")
		tr.custom_minimum_size = Vector2(sz, sz)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	if icon_id == "dice":
		var tr := TextureRect.new()
		tr.texture = UISkin.tex("rune/pack__die__idle") if RU.has_rune_tex("pack__die__idle") else Kit.icon_tight("ui", "refresh", tint, 1)
		tr.custom_minimum_size = Vector2(sz, sz)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var tex: Texture2D = null
	match icon_id:
		"mana": tex = Kit.icon_tight("ui", "mana", tint, 1)
		"castle", "castle15", "plain": tex = Kit.icon_tight("ui", "castle", tint, 1)
		"rune": tex = Kit.icon_tight("artifact", "r01", tint, 1)
		"body": tex = Kit.icon_tight("artifact", "_tower", tint, 1)
		"artifact": tex = Kit.icon_tight("artifact", "e01", tint, 1)
		"curse", "hp30": tex = Kit.icon_tight("ui", "skull", tint, 1)
		"faith", "shield_escort": tex = Kit.icon_tight("ui", "st_blessed", tint, 1)
		"shop", "bazaar_closed": tex = Kit.icon_tight("ui", "scales", tint, 1)
		"eye": tex = Kit.icon_tight("ui", "eye_on", tint, 1)
		"night": tex = Kit.icon_tight("ui", "eye_off", tint, 1)
		"coupon": tex = Kit.icon_tight("ui", "hammer", tint, 1)
		"map": tex = Kit.icon_tight("ui", "home", tint, 1)
		"fast_swarm": tex = Kit.icon_tight("ui", "st_marching", tint, 1)
		"no_terrain": tex = Kit.icon_tight("ui", "blocked", tint, 1)
		"two_entries": tex = Kit.icon_tight("ui", "arrow", tint, 1)
		"double_champion", "tier1", "tier2": tex = Kit.icon_tight("ui", "skull_badge", tint, 1)
		_: tex = Kit.icon_tight("artifact", "s01", tint, 1)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.custom_minimum_size = Vector2(sz, sz)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


func _rich_card_line(text: String, col: Color, font_size: int = 13, bind_kw: bool = true) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.meta_underlined = true
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.mouse_filter = Control.MOUSE_FILTER_PASS if bind_kw else Control.MOUSE_FILTER_IGNORE
	rtl.add_theme_font_override("normal_font", Tokens.font("tooltip.body"))
	rtl.add_theme_font_override("bold_font", Tokens.font("body_strong"))
	rtl.add_theme_font_size_override("normal_font_size", font_size)
	rtl.add_theme_font_size_override("bold_font_size", font_size)
	rtl.add_theme_color_override("default_color", col)
	rtl.add_theme_constant_override("line_separation", 2)
	rtl.text = preload("res://ui/keyword_text.gd").format(text) if bind_kw else text
	if bind_kw and game != null and game.hud != null and game.hud.tips != null:
		game.hud.tips.bind_keywords(rtl, -1)
	return rtl


## Collect direct donor rune ids from a grafted rune node for the compact Rune Badge (D7.5).
func _collect_graft_donors(node: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var grafts: Variant = node.get("grafts", {})
	if grafts is Dictionary:
		for slot_k in grafts:
			var arr: Variant = grafts[slot_k]
			if arr is Array:
				for child in arr:
					if child is Dictionary and child.has("rune"):
						out.append(str(child.rune))
	return out


## D7 — Castle letter (event) choice card: icon (or rune badge with grafts), bold verb title,
## reddish cost lines, tone-colored outcome lines (gain/loss/delayed+clock/chance+dice/neutral).
func _event_card(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var sz := _card_size
	var rarity := str(row.get("rarity", "common"))
	var col: Color = V8.RARITY.get(rarity, V8.RARITY.common)
	var face := _make_face(b, sz, col, 0.14 if rarity != "common" else 0.06)
	_keycap(face, index + 1)

	var vbox := VBoxContainer.new()
	vbox.name = "EventCardBody"
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 14.0
	vbox.offset_right = -14.0
	vbox.offset_top = 14.0
	vbox.offset_bottom = -10.0
	vbox.add_theme_constant_override("separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	face.add_child(vbox)

	var rune_item: Dictionary = row.get("rune", {}) if row.get("rune") is Dictionary else {}
	var has_rune := not rune_item.is_empty() and rune_item.has("rune")

	# 1) Top icon well OR Rune Badge (host rune + grafted donor icons)
	var icon_row := HBoxContainer.new()
	icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	icon_row.add_theme_constant_override("separation", 6)
	icon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(icon_row)
	if has_rune:
		var rv := RuneSocketView.new()
		rv.rune = rune_item
		rv.game = game
		rv.dim = b.disabled
		rv.custom_minimum_size = Vector2(56, 56)
		rv.size = Vector2(56, 56)
		rv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_row.add_child(rv)
		var donors := _collect_graft_donors(rune_item)
		if not donors.is_empty():
			var dcol := VBoxContainer.new()
			dcol.alignment = BoxContainer.ALIGNMENT_CENTER
			dcol.add_theme_constant_override("separation", 3)
			dcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_row.add_child(dcol)
			for di in mini(donors.size(), 3):
				var dr := TextureRect.new()
				dr.texture = UISkin.tex("rune_%s_g1" % donors[di])
				dr.custom_minimum_size = Vector2(22, 22)
				dr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				dr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				dr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				dcol.add_child(dr)
	else:
		var well := PanelContainer.new()
		well.custom_minimum_size = Vector2(52, 52)
		well.add_theme_stylebox_override("panel", Kit.box("hudv3.well"))
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic_id := str(row.get("icon", "seal"))
		var ic_tint := Tokens.color("color.gold.200")
		match ic_id:
			"mana": ic_tint = Tokens.color("color.text.mana")
			"stones": ic_tint = Tokens.color("color.text.manastone")
			"curse": ic_tint = Tokens.color("color.red.300")
			"chance", "dice": ic_tint = Color("#C39BE8")
			"clock": ic_tint = Tokens.color("color.amber.400")
		var ic_wrap := CenterContainer.new()
		ic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic_wrap.add_child(_semantic_icon_control(ic_id, ic_tint, 28.0))
		well.add_child(ic_wrap)
		icon_row.add_child(well)

	# 2) Bold verb choice label
	var lbl := S.label(str(row.get("label", "")), 16, Tokens.color("color.bone.50"), "head")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(lbl)

	var sep := ColorRect.new()
	sep.color = Color(RU.RULE_HI, 0.45)
	sep.custom_minimum_size = Vector2(0, 1)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(sep)

	# 3) Cost lines (reddish + currency icon)
	var cost_lines: Array = row.get("cost_lines", []) if row.get("cost_lines") is Array else []
	for cl in cost_lines:
		if not (cl is Dictionary):
			continue
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 6)
		ch.alignment = BoxContainer.ALIGNMENT_CENTER
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cost_icon := _semantic_icon_control(str(cl.get("icon", "stones")), _TONE_COLOR.cost, 16.0)
		cost_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ch.add_child(cost_icon)
		var clbl := S.label(str(cl.get("text", "")), 14, _TONE_COLOR.cost, "bold")
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(clbl)
		vbox.add_child(ch)

	# 4) Outcome lines (or recipe name + non-rune bonus lines when rune badge is shown)
	var lines: Array = row.get("lines", []) if row.get("lines") is Array else []
	var shown_lines := 0
	for ln in lines:
		if not (ln is Dictionary):
			continue
		var txt := str(ln.get("text", ""))
		if txt.is_empty():
			continue
		var tone := str(ln.get("tone", "neutral"))
		var ic := str(ln.get("icon", ""))
		var tcol: Color = _TONE_COLOR.get(tone, _TONE_COLOR.neutral)
		var lh := HBoxContainer.new()
		lh.add_theme_constant_override("separation", 6)
		lh.mouse_filter = Control.MOUSE_FILTER_PASS
		if tone == "delayed" or ic == "clock":
			var ic_n := _semantic_icon_control("clock", tcol, 16.0)
			ic_n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			lh.add_child(ic_n)
		elif tone == "chance" or ic == "dice":
			var ic_n := _semantic_icon_control("dice", tcol, 16.0)
			ic_n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			lh.add_child(ic_n)
		elif ic != "" and ic != "seal":
			var ic_n := _semantic_icon_control(ic, tcol, 15.0)
			ic_n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			lh.add_child(ic_n)
		var rtl := _rich_card_line(txt, tcol, 13, true)
		lh.add_child(rtl)
		vbox.add_child(lh)
		shown_lines += 1

	if shown_lines == 0 and has_rune and game != null and game.get("rl") != null:
		var rname := S.label(game.rl.node_label(rune_item), 13, Tokens.color("color.rune.cyan"), "bold")
		rname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rname.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(rname)

	if b.disabled and str(row.get("reason", "")) != "":
		var rlbl := S.label(str(row.reason), 12, Tokens.color("color.red.300"), "bold")
		rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(rlbl)

	b.set_meta("text_labels", [lbl])
	return b


## D8 — Next Map (Seal) choice card: factory seal icon (never empty octagon), seal title,
## map kind + camp count with icon, full-sentence lines with Alt-inspectable keywords.
func _seal_card(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var sz := _card_size
	var rarity := str(row.get("rarity", "common"))
	var col: Color = V8.RARITY.get(rarity, V8.RARITY.common)
	var is_plain := bool(row.get("is_plain", false))
	var face := _make_face(b, sz, col, 0.08 if is_plain else 0.20)
	if not is_plain:
		_keystone(face, col, sz.x)
	_keycap(face, index + 1)

	var vbox := VBoxContainer.new()
	vbox.name = "SealCardBody"
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 16.0
	vbox.offset_right = -16.0
	vbox.offset_top = 16.0
	vbox.offset_bottom = -10.0
	vbox.add_theme_constant_override("separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	face.add_child(vbox)

	# 1) Seal factory icon in stone well
	var ic_row := HBoxContainer.new()
	ic_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ic_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(ic_row)
	var well := PanelContainer.new()
	well.custom_minimum_size = Vector2(56, 56)
	well.add_theme_stylebox_override("panel", Kit.box("hudv3.well"))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic_wrap := CenterContainer.new()
	ic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic_wrap.add_child(_semantic_icon_control(str(row.get("icon", "plain")), Tokens.color("color.stone.200") if is_plain else col.lightened(0.15), 30.0))
	well.add_child(ic_wrap)
	ic_row.add_child(well)

	# 2) Seal name
	var lbl := S.label(str(row.get("label", "")), 18, Tokens.color("color.bone.50") if is_plain else col.lerp(Tokens.color("color.bone.50"), 0.45), "head")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(lbl)

	# 3) Map kind + camp count row with icon
	var map_line := str(row.get("map_line", ""))
	if not map_line.is_empty():
		var mh := HBoxContainer.new()
		mh.alignment = BoxContainer.ALIGNMENT_CENTER
		mh.add_theme_constant_override("separation", 6)
		mh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var is_boss := str(row.get("map_kind", "normal")) == "boss"
		mh.add_child(_semantic_icon_control("double_champion" if is_boss else "castle", Tokens.color("color.red.300") if is_boss else Tokens.color("color.stone.200"), 15.0))
		var mlbl := S.label(map_line, 13, Tokens.color("color.red.300") if is_boss else Tokens.color("color.text.secondary"), "bold")
		mlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mh.add_child(mlbl)
		vbox.add_child(mh)

	var sep := ColorRect.new()
	sep.color = Color(RU.RULE_HI, 0.45)
	sep.custom_minimum_size = Vector2(0, 1)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(sep)

	# 4) Keyworded full sentences (tier, modifiers, reward)
	var lines: Array = row.get("lines", []) if row.get("lines") is Array else []
	for ln in lines:
		if not (ln is Dictionary):
			continue
		var txt := str(ln.get("text", ""))
		if txt.is_empty():
			continue
		var tone := str(ln.get("tone", "neutral"))
		var tcol: Color = _TONE_COLOR.get(tone, _TONE_COLOR.neutral)
		var rtl := _rich_card_line(txt, tcol, 13, true)
		vbox.add_child(rtl)

	b.set_meta("text_labels", [lbl])
	return b


# ------------------------------------------------------------------ option card faces (4 distinct object identities)

## Sacred Rune Stone: neutral resource cards for Mana / Mana Stones (NO fake rarity keystone!),
## and real grade-styled octagonal MysteryRuneSocket with grade beads ONLY for the Rune card.
func _pick_card(row: Dictionary, index: int) -> Button:
	# final polish 2026-11-27 (user: "daha güzel choice kartları, sıkıcı ve boşlar"): a large lit well carries the icon,
	# the amount is the big number under it, the name a small caption — no thin pill at the foot, no number tab
	var b := _base_button(row, index)
	var sz := _card_size
	var pk := str(row.get("pick_kind", ""))
	var grade := clampi(int(row.get("grade", 1)), 1, 5)
	var is_rune := (pk == "rune" or pk == "curated_rune")
	var accent: Color = Fx.grade_light(grade) if is_rune else (V8.MANA_INK if pk == "mana" else V8.STONE_INK)
	var face := _make_face(b, sz, accent, 0.14 if is_rune else 0.10)
	if is_rune and grade >= 2:
		_keystone(face, accent, sz.x)
	var rim := _rim_top(sz)
	var well_r := Rect2(12, 12, sz.x - 24.0, rim - 76.0)
	var well := _GlowWell.new()
	well.accent = accent
	well.position = well_r.position
	well.size = well_r.size
	face.add_child(well)
	var isz := minf(well_r.size.x, well_r.size.y) - 18.0
	if pk == "curated_rune" and row.get("rune") is Dictionary and not (row.rune as Dictionary).is_empty():
		# Stage E curated crafted rune: a KNOWN recipe, so the real in-game rune render + grade beads (not a mystery socket)
		var rv := RuneSocketView.new()
		rv.rune = row.rune
		rv.game = game
		rv.dim = b.disabled
		rv.size = Vector2(isz, isz)
		rv.position = well_r.position + (well_r.size - rv.size) * 0.5
		face.add_child(rv)
	elif is_rune:
		var rs := MysteryRuneSocket.new()
		rs.grade = grade
		rs.size = Vector2(isz, isz)
		rs.position = well_r.position + (well_r.size - rs.size) * 0.5
		face.add_child(rs)
	else:
		var ik := minf(isz, 84.0)
		_pic(face, "rune/resource__icon__mana" if pk == "mana" else "rune/resource__icon__mana-stone",
			well_r.position + (well_r.size - Vector2(ik, ik)) * 0.5, Vector2(ik, ik), true)
	if pk == "curated_rune":
		# a named crafted rune has no amount: its name takes the amount line (grade is on the socket beads)
		var cn := _label(face, str(row.get("label", "")), 15, RU.INK, Rect2(10, rim - 52.0, sz.x - 20.0, 36), "head")
		b.set_meta("text_labels", [cn])
		return b
	var nm := _label(face, (str(row.get("label", ""))), 12, RU.TEXT_DIM, Rect2(10, rim - 62.0, sz.x - 20.0, 22), "head")
	var amt := _label(face, str(row.get("cost", "")), 26, accent.lightened(0.25), Rect2(10, rim - 42.0, sz.x - 20.0, 36), "head")
	amt.add_theme_constant_override("outline_size", 4)
	amt.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.07, 0.85))
	b.set_meta("text_labels", [nm])
	return b


## Lit recessed well behind a choice icon (Rune Stone cards): a rounded slate well with the item's own colour glowing
## from its centre — fills the card instead of a small plaque.
class _GlowWell extends Control:
	var accent := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(RU.flat_box(Color("#232739"), Color("#4C5470"), 12, Vector4.ZERO, 1), r)
		RU.draw_soft_glow(self, r.get_center(), r.size * 0.95, accent, 0.30)
		RU.draw_soft_glow(self, r.get_center() - Vector2(0, r.size.y * 0.12), r.size * 0.50, accent.lightened(0.4), 0.18)
		draw_line(Vector2(12, 1.5), Vector2(size.x - 12, 1.5), Color(1, 1, 1, 0.10), 1.0)


## Artifact offers & Artifact Keeper: hexagonal RelicSocket + embossed emblem + rarity keystone + 4-tier grade beads.
func _relic_card(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var sz := _card_size
	var rarity := str(row.get("rarity", "common"))
	var tier := maxi(0, RELIC_TIERS.find(rarity)) + 1
	var col: Color = V8.RARITY.get(rarity, V8.RARITY.common)
	var halo_a: float = [0.0, 0.0, 0.18, 0.28, 0.38][tier]
	var face := _make_face(b, sz, col, halo_a)
	_keystone(face, col, sz.x)
	_keycap(face, index + 1)

	var sock := 92.0
	var sock_at := Vector2((sz.x - sock) * 0.5, 14.0)
	var rs := RelicSocket.new()
	rs.name = "RelicSocket"
	rs.position = sock_at
	rs.size = Vector2(sock, sock)
	if row.has("item"):
		var item: Dictionary = row.item
		var slot := CardV8.TowerOfferSlot.new()
		slot.offer = item
		slot.position = sock_at + Vector2(5.0, 5.0)
		slot.size = Vector2(82.0, 82.0)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(slot)
		rs.free()
	else:
		rs.setup(rarity, UISkin.tex(_icon_key(str(row.get("icon", "")))))
		face.add_child(rs)

	# User 13 Dec 2026: no bead row under artifacts until Duet redraws the artifact choice (production/duet/TODO_DUET.md).

	var title_col := RU.INK if rarity == "common" else col.lerp(RU.INK, 0.45)
	var y := sock_at.y + sock + 10.0
	var nm := _label(face, (str(row.get("label", ""))), 14, title_col, Rect2(10, y, sz.x - 20.0, 36), "head")
	nm.add_theme_constant_override("outline_size", 3)
	nm.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.07, 0.9))
	y += 38.0

	var has_price := archetype == "shop" and int(row.get("cost_stones", 0)) > 0
	var rim := _rim_top(sz)
	var bottom_reserve := (sz.y - rim) + (38.0 if has_price else 5.0)
	var well_h := maxf(54.0, sz.y - y - bottom_reserve)
	var well := _desc_well(str(row.get("desc", "")), Rect2(12, y, sz.x - 24.0, well_h), 13)
	face.add_child(well)

	if has_price:
		var deficit := int(row.get("deficit_stones", 0))
		var pp := _price_pill("stones", int(row.get("cost_stones", 0)), deficit > 0)
		pp.position = Vector2(18, rim - 33.0)
		pp.size = Vector2(sz.x - 36.0, 28.0)
		face.add_child(pp)

	b.set_meta("text_labels", [nm])
	return b


## Owned-relic card in non-boss Replace phase: hexagonal RelicSocket, grade beads, name & short effect.
func _relic_replace_card(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var sz := _card_size
	var rarity := str(row.get("rarity", "common"))
	var tier := maxi(0, RELIC_TIERS.find(rarity)) + 1
	var cursed := row.has("curse")
	var col: Color = RU.BAD if cursed else V8.RARITY.get(rarity, V8.RARITY.common)
	var face := _make_face(b, sz, col, 0.14 if tier >= 2 else 0.0)
	if not cursed: _keystone(face, col, sz.x)
	_keycap(face, index + 1)

	var sock := 66.0
	var sock_at := Vector2((sz.x - sock) * 0.5, 12.0)
	var rs := RelicSocket.new()
	rs.position = sock_at
	rs.size = Vector2(sock, sock)
	rs.cursed = cursed
	if not cursed: rs.setup(rarity, UISkin.tex(_icon_key(str(row.get("icon", "")))))
	face.add_child(rs)


	var title_col := RU.BAD if cursed else (RU.INK if rarity == "common" else col.lerp(RU.INK, 0.45))
	var nm := _label(face, (str(row.get("label", ""))), 12, title_col, Rect2(8, 80, sz.x - 16.0, 34), "head")
	var well := _desc_well(str(row.get("desc", "")), Rect2(8, 116, sz.x - 16.0, sz.y - 124.0), 11)
	face.add_child(well)
	b.set_meta("text_labels", [nm])
	return b


## Ancient Altar rune target: 5-layer octagonal RuneIcon socket with real 3D voxel rune + grade beads + tower badge.
func _rune_card(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var sz := _card_size
	var rune_dict: Dictionary = row.get("rune", {})
	var grade := clampi(int(rune_dict.get("grade", 1)), 1, 5)
	var face := _make_face(b, sz, Fx.grade_light(grade), 0.14 if grade >= 3 else 0.0)
	if index < 9:
		_keycap(face, index + 1)

	var compact := sz.y <= 94.0
	var sock := minf(sz.x - 24.0, 48.0 if compact else 58.0)
	var sock_at := Vector2((sz.x - sock) * 0.5, 10.0 if compact else 14.0)
	if row.get("action") in ["cleanse", "melt_menu"]:
		_pic(face, str(row.icon), sock_at, Vector2(sock, sock), true)
	elif row.get("body") is Dictionary and not (row.body as Dictionary).is_empty():
		var ts := preload("res://ui/card_v8.gd").TowerOfferSlot.new()
		ts.offer = row.body
		ts.position = sock_at
		ts.size = Vector2(sock, sock)
		ts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(ts)
	else:
		var rv := RuneSocketView.new()
		rv.rune = rune_dict
		rv.game = game
		rv.dim = b.disabled
		rv.position = sock_at
		rv.size = Vector2(sock, sock)
		face.add_child(rv)

	if str(row.get("source_kind", "")) == "tower":
		var badge := PanelContainer.new()
		badge.position = Vector2(sz.x - 24.0, 6.0)
		badge.size = Vector2(18, 18)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", RU.flat_box(Color("#2D2518"), RU.GOLD, 4, Vector4(2, 2, 2, 2), 1))
		badge.add_child(RU.sigil_icon("sentinel", 12.0, RU.GOLD, RU.GROOVE, 2.2))
		face.add_child(badge)

	var rname: String = str(game.rl.rune_name(str(rune_dict.get("rune", "fire")))) if not rune_dict.is_empty() else str(row.get("label", ""))
	var lbl_y := sock_at.y + sock + 4.0
	var nm := _label(face, (rname), 10 if compact else 11, RU.INK, Rect2(4, lbl_y, sz.x - 8.0, maxf(18.0, sz.y - lbl_y - 4.0)), "head")
	b.set_meta("text_labels", [nm])
	return b


## Abandoned Caravan chest: real 3D voxel chest render (chest_{supply,merchant,sealed}.png),
## NO colored tier keystone gems (chests are equal mystery picks, not tiered loot!), generous render & clear title.
func _chest_card(row: Dictionary, look: String, choice: int, slot_index: int) -> Button:
	var b := _base_button(row, choice)
	b.set_meta("chest_look", look)
	var sz := _card_size
	var face := _make_face(b, sz)
	_keycap(face, slot_index + 1)

	# Clean warm-lit slate diorama well framing the 3D voxel chest (NO tier border colors!)
	var well_w := sz.x - 24.0
	var well_h := 134.0
	var frame := StructureFrameView.new()
	frame.name = "ChestDiorama"
	frame.texture_key = "chest_" + look
	frame.dim = b.disabled
	frame.crimson = false
	frame.position = Vector2(12, 18)
	frame.size = Vector2(well_w, well_h)
	face.add_child(frame)

	var nm := _label(face, (T.t("structure_chest_" + look)), 14, RU.INK, Rect2(10, 158, sz.x - 20.0, 42), "head")
	nm.add_theme_constant_override("outline_size", 3)
	nm.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.07, 0.9))
	b.set_meta("text_labels", [nm])
	return b


## Seraph Trial: real 3D Seraph Standard render inside a crimson-trimmed structure diorama frame (no fake keystone, no odds).
func _seraph_card(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var sz := _card_size
	var face := _make_face(b, sz, RU.BAD, 0.18)
	_keycap(face, index + 1)

	var frame := StructureFrameView.new()
	frame.name = "SeraphDiorama"
	frame.texture_key = "structure_seraph"
	frame.dim = b.disabled
	frame.crimson = true
	frame.rimless = true         # user 27 Nov: the seraph card was stretched with two stacked frames — one frame now
	var has_cost := int(row.get("cost_stones", 0)) > 0
	frame.position = Vector2(6, 9)
	frame.size = Vector2(sz.x - 12.0, _rim_top(sz) - 12.0 - (42.0 if has_cost else 0.0))
	face.add_child(frame)
	# final polish: no "accept the risk" line on the card — the gold button says it once
	b.tooltip_text = str(row.get("label", ""))
	if has_cost:
		var pp := _price_pill("stones", int(row.get("cost_stones", 0)), int(row.get("deficit_stones", 0)) > 0)
		pp.position = Vector2(36, sz.y - 38.0)
		pp.size = Vector2(sz.x - 72.0, 28.0)
		face.add_child(pp)
	b.set_meta("text_labels", [])
	return b


## Nomad Tribe & Boss Reveal: real 3D structure renders (assets/ui/structure_<kind>.png) inside the
## architectural StructureFrameView (NEVER the relic hexagon, NEVER fake tier keystones!), clear name & price/free pill.
func _structure_card(row: Dictionary, index: int) -> Button:
	# final polish 2026-11-27 (user: "sıkıcı ve boşlar"): the whole card is the diorama — the building stands on a
	# grass plinth under a soft spotlight, its name on a carved plate at the foot; FREE / price is a small chip kept
	# >= 10 px inside the frame (UI rule: badges never touch a border)
	var b := _base_button(row, index)
	var sz := _card_size
	var kind := str(row.get("kind", "altar"))
	var face := _make_face(b, sz)

	var frame := StructureFrameView.new()
	frame.name = "StructureDiorama"
	frame.texture_key = "structure_" + kind
	frame.dim = b.disabled
	frame.crimson = false            # one neutral frame for every structure (red = risk only: altar/seraph banners)
	frame.rimless = true             # user 27 Nov: one frame per card (no carved frame inside the card frame)
	var fend := _rim_top(sz) - 3.0       # stop above the frame's bottom rim (it must stay visible)
	frame.position = Vector2(6, 9)
	frame.size = Vector2(sz.x - 12.0, fend - 9.0)
	face.add_child(frame)

	var name_rect := Rect2(16, fend - 38.0, sz.x - 32.0, 34)
	var cost_stones := int(row.get("cost_stones", 0)) if int(_view.get("cost_stones", 0)) <= 0 else 0
	var chip: Control = null
	if cost_stones > 0:
		chip = _price_pill("stones", cost_stones, int(row.get("deficit_stones", 0)) > 0)
	elif int(_view.get("cost_stones", 0)) <= 0 and (bool(_view.get("is_reveal", false)) or str(_view.get("poi_kind", "")) == "tribe"):
		chip = _value_pill(RU.upper_tr(T.t("structure_free")), Color("#9CE08A"), Color("#1E3326"), Color("#4E8D58"))
	if chip != null:
		# Decision 24 (B): the name keeps a full-width row on the plate; the badge sits on its own
		# row below it (never beside / shrinking the name, never over the render art).
		frame.plate_h = 72.0
		chip.name = "CostBadge"   # named so tests/audits can measure the free/price badge against the render
		var cw := maxf(64.0, chip.get_combined_minimum_size().x + 12.0)
		chip.size = Vector2(cw, 24.0)
		chip.position = Vector2(sz.x - cw - 16.0, fend - 34.0)
		face.add_child(chip)
		name_rect = Rect2(16, fend - 66.0, sz.x - 32.0, 28)
	else:
		frame.plate_h = 40.0
	var nm := _label(face, str(row.get("label", "")), 14, RU.INK, name_rect, "head")
	nm.add_theme_constant_override("outline_size", 3)
	nm.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.07, 0.9))
	b.set_meta("text_labels", [nm])
	return b


## Cave multi-option row (used ONLY when F3 HRP alternative card appears alongside Cave descent).
func _depth_action_card(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var sz := _card_size
	var face := _make_face(b, sz, RU.GOLD if not b.disabled else RU.BAD, 0.10, true)

	var hb := HBoxContainer.new()
	hb.position = Vector2(14, 6)
	hb.size = sz - Vector2(28, 12)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(hb)
	b.set_meta("depth_row", hb)

	hb.add_child(RU.sigil_icon("gate", 20.0, RU.GOLD if not b.disabled else RU.TEXT_MUTED))

	var lbl := S.label(RU.upper_tr(str(row.get("label", ""))), 14, RU.INK if not b.disabled else RU.TEXT_DIM, "head")
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hb.add_child(lbl)

	var cm := int(row.get("cost_mana", 0))
	var cs := int(row.get("cost_stones", 0))
	if cm > 0:
		var mp := _price_pill("mana", cm, int(row.get("deficit_mana", 0)) > 0)
		mp.custom_minimum_size = Vector2(82, 26)
		mp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(mp)
	if cs > 0:
		var sp := _price_pill("stones", cs, int(row.get("deficit_stones", 0)) > 0)
		sp.custom_minimum_size = Vector2(74, 26)
		sp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(sp)
	b.set_meta("text_labels", [lbl])
	return b


## F3 Holy Rune Piece alternative card (official rune/resource__icon__krp-64 medallion).
func _hrp_card(row: Dictionary, index: int) -> Button:
	var b := _base_button(row, index)
	var sz := _card_size
	var face := _make_face(b, sz, RU.GOLD, 0.20, archetype == "depth")
	if archetype == "depth":
		var hb := HBoxContainer.new()
		hb.position = Vector2(14, 6)
		hb.size = sz - Vector2(28, 12)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 10)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(hb)
		b.set_meta("depth_row", hb)
		hb.add_child(RU.tex_rect("rune/resource__icon__krp-24", Vector2(24, 24)))
		var lbl := S.label(RU.upper_tr(str(row.get("label", ""))), 14, RU.GOLD_HI, "head")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hb.add_child(lbl)
		b.set_meta("text_labels", [lbl])
		return b

	if archetype == "pick":
		var well := _GlowWell.new()
		well.accent = RU.GOLD
		well.position = Vector2(12, 12)
		well.size = Vector2(sz.x - 24.0, _rim_top(sz) - 76.0)
		face.add_child(well)
	var sock := minf(sz.x - 24.0, 74.0) if archetype != "pick" else minf(sz.x - 48.0, _rim_top(sz) - 94.0)
	var sock_at := Vector2((sz.x - sock) * 0.5, 18.0) if archetype != "pick" else Vector2((sz.x - sock) * 0.5, 12.0 + (_rim_top(sz) - 76.0 - sock) * 0.5)
	var slot := RaritySlot.new()
	slot.setup("legendary", b.disabled)
	slot.position = sock_at
	slot.size = Vector2(sock, sock)
	face.add_child(slot)
	_pic(face, "rune/resource__icon__krp-64", sock_at + Vector2(sock * 0.16, sock * 0.16), Vector2(sock * 0.68, sock * 0.68), true)
	var label_text := str(row.get("label", ""))
	var amount := ""
	var m := RegExMatch.new()
	var rx := RegEx.create_from_string("\\s*([+×x]\\s*\\d+)\\s*$")
	m = rx.search(label_text)
	if m != null:
		amount = m.get_string(1).replace(" ", "").replace("×", "+").replace("x", "+")
		label_text = label_text.substr(0, m.get_start())
	if archetype == "pick":
		var nm2 := _label(face, (label_text), 12, RU.TEXT_DIM, Rect2(10, _rim_top(sz) - 62.0, sz.x - 20.0, 22), "head")
		var amt2 := _label(face, amount if amount != "" else "+1", 26, RU.GOLD_HI, Rect2(10, _rim_top(sz) - 42.0, sz.x - 20.0, 36), "head")
		amt2.add_theme_constant_override("outline_size", 4)
		amt2.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.07, 0.85))
		b.set_meta("text_labels", [nm2])
		return b
	var nm := _label(face, (label_text), 13, RU.GOLD_HI, Rect2(8, sock_at.y + sock + 10.0, sz.x - 16.0, 40), "head")
	var cs := int(row.get("cost_stones", 0))
	if cs > 0 and sz.y >= 150.0:
		var pp := _price_pill("stones", cs, int(row.get("deficit_stones", 0)) > 0)
		pp.position = Vector2(18, sz.y - 40.0)
		pp.size = Vector2(sz.x - 36.0, 28.0)
		face.add_child(pp)
	elif sz.y >= 150.0:
		# final polish: the same bottom value pill as the cards beside it (no empty foot under the Holy Rune Piece)
		var vp := _value_pill(amount if amount != "" else "+1", RU.GOLD_HI, Color("#2A2214"), Color(RU.GOLD, 0.6))
		vp.position = Vector2(18, sz.y - 42.0)
		vp.size = Vector2(sz.x - 36.0, 30.0)
		face.add_child(vp)
	b.set_meta("text_labels", [nm])
	return b


# ------------------------------------------------------------------ archetype headers

## Mysterious Cave: lighter, breathable depth plaque + Carried Loot Bag (zero odds, zero dark hole, zero overflow).
func _depth_feature(view: Dictionary) -> void:
	feature = HBoxContainer.new()
	feature.name = "DepthFeature"
	(feature as HBoxContainer).add_theme_constant_override("separation", 14)
	body.add_child(feature)
	body.move_child(feature, 0)

	var b: Dictionary = view.get("bag", {})
	var items: Array = b.get("items", [])
	var two_rows := items.size() > 5
	var box_h := 184.0 if two_rows else 136.0

	var depth_box := RU.number_box("%d" % int(view.get("depth", 1)), RU.upper_tr(T.t("structure_depth_label")), "accent", Vector2(124, box_h))
	feature.add_child(depth_box)

	# Lighter illuminated stone-slate bag card (replaces the overly dark #1B1D2A well from v2)
	var bag_panel := PanelContainer.new()
	bag_panel.name = "CaveBagPanel"
	bag_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_panel.add_theme_stylebox_override("panel", RU.flat_box(Color("#2D3146"), Color("#5D6480"), 10, Vector4(14, 12, 14, 12), 1))
	feature.add_child(bag_panel)
	_cave_bag_panel = bag_panel

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	bag_panel.add_child(col)

	# Crisp bag title + count + currency pills on one clean top strip
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	col.add_child(top_bar)

	var bag_lbl := S.label(RU.upper_tr(T.t("structure_bag_title")), 14, RU.INK, "head")
	bag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(bag_lbl)

	var b_mana := int(b.get("mana", 0))
	var b_stones := int(b.get("stones", 0))
	top_bar.add_child(_bag_counter("rune/resource__icon__mana", "+%s" % RU.fmt_int(b_mana), V8.MANA_INK.lightened(0.18) if b_mana > 0 else RU.TEXT_DIM))
	top_bar.add_child(_bag_counter("rune/resource__icon__mana-stone", "+%s" % RU.fmt_int(b_stones), V8.STONE_INK.lightened(0.18) if b_stones > 0 else RU.TEXT_DIM))

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)

	var slots_n := 10 if two_rows else 5
	for i in slots_n:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(48, 48)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP if i < items.size() else Control.MOUSE_FILTER_IGNORE
		if i < items.size():
			var r: Dictionary = items[i]
			var rkind := str(r.get("kind", ""))
			if rkind == "rune" and r.get("item") is Dictionary:
				var rv := RuneSocketView.new()
				rv.rune = r.item
				rv.game = game
				rv.size = Vector2(48, 48)
				slot.add_child(rv)
				_bind_rich_tip(slot, game.hud.tips.tip_for(r.item))
			elif rkind == "body" and r.get("item") is Dictionary:
				var tv := TowerSocketView.new()
				tv.body_item = r.item
				tv.game = game
				tv.size = Vector2(48, 48)
				slot.add_child(tv)
				_bind_rich_tip(slot, game.hud.tips.tip_for(r.item))
			elif rkind in ["artifact_token", "cursed_cache"]:
				var rs := RelicSocket.new()
				rs.setup("epic", UISkin.tex("rune/resource__icon__relic"))
				rs.size = Vector2(48, 48)
				slot.add_child(rs)
				_bind_rich_tip(slot, T.t("structure_reward_" + rkind))
			else:
				slot.add_child(Parts.picture(Kit.tex("hudv3.tower_slot"), Vector2(48, 48)))
				_pic(slot, _reward_icon(r), Vector2(8, 8), Vector2(32, 32), true)
		else:
			var empty_slot := Parts.picture(Kit.tex("hudv3.tower_slot"), Vector2(48, 48))
			slot.add_child(empty_slot)
			empty_slot.modulate = Color("#B5BCD0")
		grid.add_child(slot)


## Ancient Altar: live rune preview, blessing multiplier and curse cost.
func _altar_feature(view: Dictionary) -> void:
	feature = PanelContainer.new()
	feature.name = "AltarFeature"
	feature.add_theme_stylebox_override("panel", RU.flat_box(Color("#262436"), Color("#6E3642"), 8, Vector4(14, 10, 14, 10), 1))
	body.add_child(feature)
	body.move_child(feature, 0)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	feature.add_child(hb)

	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(left)

	var preview_wrap := Control.new()
	preview_wrap.custom_minimum_size = Vector2(68, 68)
	var rv := RuneSocketView.new()
	rv.name = "AltarPreviewSocket"
	rv.game = game
	rv.size = Vector2(68, 68)
	preview_wrap.add_child(rv)
	_altar_preview_socket = rv
	left.add_child(preview_wrap)

	var mult_col := VBoxContainer.new()
	mult_col.alignment = BoxContainer.ALIGNMENT_CENTER
	mult_col.add_theme_constant_override("separation", 2)
	var mult_str := "×%s" % RU.fmt_dec(float(view.get("blessing_mult", game.structures.data().blessing.multiplier)), 2).trim_suffix("0").trim_suffix(".").trim_suffix(",")
	mult_col.add_child(S.label(mult_str, 26, RU.GOLD_HI, "head"))
	_altar_preview_name = S.label(RU.upper_tr(T.t("structure_altar_targets")), 12, RU.TEXT_DIM, "bold")
	mult_col.add_child(_altar_preview_name)
	left.add_child(mult_col)

	var sep := ColorRect.new()
	sep.color = Color(RU.RULE_HI, 0.5)
	sep.custom_minimum_size = Vector2(1, 56)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(sep)

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 6)
	hb.add_child(right)

	var curse_pill := PanelContainer.new()
	curse_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	curse_pill.add_theme_stylebox_override("panel", RU.flat_box(RU.POOR_BG, Color("#8E353F"), 6, Vector4(10, 4, 10, 4), 1))
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 8)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.add_child(RU.sigil_icon("disruptor", 16.0, Color("#FF9EA8"), RU.GROOVE, 2.4))
	ch.add_child(S.label(RU.upper_tr(T.t("structure_altar_curse_chip")), 12, Color("#FFAEB6"), "bold"))
	curse_pill.add_child(ch)
	var pool: Array = view.get("curse_pool", [])
	if not pool.is_empty():
		var tip_str := "[b][color=#FF9EA8]%s[/color][/b]\n" % T.t("structure_curse_pool_title") + "\n".join(pool.map(func(x): return "• " + str(x)))
		_bind_rich_tip(curse_pill, tip_str)
	right.add_child(curse_pill)
	curse_pill.visible = not pool.is_empty()

## Incoming relic strip for non-boss Relic Replace: hexagonal RelicSocket + name + full Keywords effect.
func _incoming_relic_feature(view: Dictionary) -> void:
	if not view.has("incoming"):
		return
	var inc: Dictionary = view.incoming
	var cursed := inc.has("curse")
	var rarity := str(inc.get("rarity", "common"))
	var col: Color = RU.BAD if cursed else V8.RARITY.get(rarity, V8.RARITY.common)
	feature = PanelContainer.new()
	feature.name = "IncomingRelic"
	feature.add_theme_stylebox_override("panel", RU.flat_box(Color("#2A2D40"), Color(col, 0.58), 8, Vector4(12, 8, 12, 8), 1))
	body.add_child(feature)
	body.move_child(feature, 0)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	feature.add_child(h)

	var slot := Control.new()
	slot.custom_minimum_size = Vector2(56, 56)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rs := RelicSocket.new()
	rs.cursed = cursed
	if not cursed: rs.setup(rarity, UISkin.tex(_icon_key(str(inc.get("icon", "")))))
	rs.size = Vector2(56, 56)
	slot.add_child(rs)
	h.add_child(slot)

	var col_v := VBoxContainer.new()
	col_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_v.alignment = BoxContainer.ALIGNMENT_CENTER
	col_v.add_theme_constant_override("separation", 2)
	var title_col := RU.BAD if cursed else (RU.INK if rarity == "common" else col.lerp(RU.INK, 0.45))
	col_v.add_child(S.label(RU.upper_tr(str(inc.get("label", ""))), 14, title_col, "head"))
	var desc := RichTextLabel.new()
	desc.bbcode_enabled = true
	desc.fit_content = true
	desc.scroll_active = false
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc.add_theme_font_override("normal_font", S.font("medium"))
	desc.add_theme_font_size_override("normal_font_size", 13)
	desc.add_theme_color_override("default_color", RU.INK)
	desc.text = Keywords.format(str(inc.get("desc", "")))
	col_v.add_child(desc)
	h.add_child(col_v)
	if str(inc.get("reason", "")) != "":
		feature.mouse_filter = Control.MOUSE_FILTER_STOP
		_bind_rich_tip(feature, str(inc.reason))


# ------------------------------------------------------------------ legacy receipt chips (direct tests / old saves)

func _reward_chip(r: Dictionary) -> Control:
	var kind := str(r.get("kind", ""))
	var is_neg := kind in ["trap", "collapse", "seraph_loss", "curse"]
	var is_muted := kind == "empty"
	var bg := RU.POOR_BG if is_neg else Color("#2B2F44")
	var border: Color = Color("#8E353F") if is_neg else (RU.GROOVE if is_muted else Color("#5D6480"))

	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", RU.flat_box(bg, border, 8, Vector4(14, 10, 16, 10), 1))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	chip.add_child(hb)

	var item = r.get("item", {})
	match kind:
		"mana":
			hb.add_child(RU.tex_rect("rune/resource__icon__mana", Vector2(36, 36), true))
			hb.add_child(_chip_stack("+%s" % RU.fmt_int(roundi(float(r.get("amount", 0)))), RU.GOOD, T.t("reward_kind_mana"), RU.TEXT_DIM))
		"stones", "stones_quote":
			hb.add_child(RU.tex_rect("rune/resource__icon__mana-stone", Vector2(36, 36), true))
			hb.add_child(_chip_stack("+%s" % RU.fmt_int(roundi(float(r.get("amount", 0)))), RU.GOOD, T.t("reward_kind_stones"), RU.TEXT_DIM))
		"rune", "blessed_rune":
			if item is Dictionary and item.has("rune"):
				var rv := RuneSocketView.new()
				rv.rune = item
				rv.game = game
				rv.custom_minimum_size = Vector2(52, 52)
				rv.size = Vector2(52, 52)
				hb.add_child(rv)
				chip.mouse_filter = Control.MOUSE_FILTER_STOP
				_bind_rich_tip(chip, game.hud.tips.tip_for(item))
			var sub := T.t("structure_blessed_tag") + " ×" + RU.fmt_dec(float(game.structures.data().blessing.multiplier), 2).rstrip("0").rstrip(".,") if kind == "blessed_rune" else ""
			hb.add_child(_chip_stack(str(r.get("name", "")), RU.GOLD_HI if kind == "blessed_rune" else RU.GOOD, sub, RU.TEXT_DIM, 16))
		"body":
			if item is Dictionary and item.has("tower"):
				var tv := TowerSocketView.new()
				tv.body_item = item
				tv.game = game
				tv.custom_minimum_size = Vector2(52, 52)
				tv.size = Vector2(52, 52)
				hb.add_child(tv)
				chip.mouse_filter = Control.MOUSE_FILTER_STOP
				_bind_rich_tip(chip, game.hud.tips.tip_for(item))
			hb.add_child(_chip_stack(str(r.get("name", "")), RU.GOOD, "", RU.TEXT_DIM, 15))
		"artifact_token", "cursed_cache":
			var rs := RelicSocket.new()
			rs.setup("rare", UISkin.tex("rune/resource__icon__relic"))
			rs.custom_minimum_size = Vector2(48, 48)
			rs.size = Vector2(48, 48)
			hb.add_child(rs)
			hb.add_child(_chip_stack(RU.upper_tr(T.t("structure_reward_" + kind)), RU.GOLD_HI, "", RU.TEXT_DIM, 15))
		"hrp":
			var med := Control.new()
			med.custom_minimum_size = Vector2(48, 48)
			var slot := RaritySlot.new()
			slot.setup("legendary")
			slot.size = Vector2(48, 48)
			med.add_child(slot)
			_pic(med, "rune/resource__icon__krp-64", Vector2(8, 8), Vector2(32, 32), true)
			hb.add_child(med)
			hb.add_child(_chip_stack("+%d" % int(r.get("amount", 0)), RU.GOLD_HI, T.t("acc_hrp_title"), RU.TEXT_DIM))
		"curse":
			hb.add_child(RU.sigil_icon("disruptor", 28.0, Color("#FF9EA8"), RU.GROOVE, 2.8))
			var cl := S.label(str(r.get("name", "")), 14, Color("#FFAEB6"), "bold")
			cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cl.custom_minimum_size = Vector2(180, 0)
			hb.add_child(cl)
		"trap":
			hb.add_child(RU.tex_rect("rune/resource__icon__mana", Vector2(32, 32), true))
			hb.add_child(_chip_stack("-%s" % RU.fmt_int(roundi(float(r.get("amount", 0)))), Color("#FF9EA8"), T.t("reward_kind_mana"), Color("#D99AA0")))
		"collapse", "seraph_loss":
			hb.add_child(RU.sigil_icon("disruptor", 28.0, Color("#FF9EA8"), RU.GROOVE, 2.8))
			hb.add_child(S.label(str(r.get("name", "")), 15, Color("#FFAEB6"), "bold"))
		"empty":
			hb.add_child(RU.sigil_icon("gate", 24.0, RU.TEXT_MUTED))
			hb.add_child(S.label(str(r.get("name", T.t("structure_reward_empty"))), 15, RU.TEXT_DIM, "bold"))
		_:
			hb.add_child(RU.tex_rect(_reward_icon(r), Vector2(36, 36), true))
			hb.add_child(_chip_stack(str(r.get("name", "")), RU.GOLD, "", RU.TEXT_DIM, 16))
	return chip


func _chip_stack(top: String, top_col: Color, sub: String, sub_col: Color, top_fs := 24) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -1)
	v.add_child(S.label(top, top_fs, top_col, "head"))
	if sub != "":
		v.add_child(S.label(sub, 12, sub_col, "bold"))
	return v


# ------------------------------------------------------------------ reusable Rune Language widgets

func _cost_glyph(icon_key: String, side: int) -> TextureRect:
	var icon := RU.tex_rect(icon_key, Vector2(side, side))
	icon.name = "CostIcon"
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


func _bag_counter(icon_key: String, value: String, ink: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", RU.flat_box(Color("#1F2334"), Color("#4D536C"), 6, Vector4(8, 3, 10, 3), 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.add_child(_cost_glyph(icon_key, 16))
	h.add_child(S.label(value, 13, ink, "bold"))
	p.add_child(h)
	return p


func _price_pill(currency: String, amount: int, unaffordable: bool) -> PanelContainer:
	var bg := Color("#4E1E25") if unaffordable else Color("#F2C14E")
	var border := Color("#A83B48") if unaffordable else Color("#6E4810")
	var ink := Color("#FFA6B0") if unaffordable else Color("#261B08")
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", RU.flat_box(bg, border, 5, Vector4(6, 2, 6, 2), 1))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_cost_glyph("rune/resource__icon__mana-stone" if currency == "stones" else "rune/resource__icon__mana", 15))
	var l := S.label(RU.fmt_int(amount), 13, ink, "bold")
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	h.add_child(l)
	p.add_child(h)
	return p


func _value_pill(text: String, ink: Color, bg: Color, border: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", RU.flat_box(bg, border, 5, Vector4(6, 2, 6, 2), 1))
	var l := S.label(text, 14, ink, "bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	p.add_child(l)
	return p


func _desc_well(plain: String, r: Rect2, base_fs := 13) -> Panel:
	var well := Panel.new()
	well.position = r.position
	well.size = r.size
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_theme_stylebox_override("panel", RU.flat_box(RU.WELL, RU.GROOVE, 6, Vector4(6, 4, 6, 4), 1))
	var desc := RichTextLabel.new()
	desc.bbcode_enabled = true
	desc.scroll_active = false
	desc.fit_content = false
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc.position = Vector2(6, 4)
	var avail_h := maxf(24.0, r.size.y - 8.0)
	desc.size = Vector2(r.size.x - 12.0, avail_h)
	desc.add_theme_font_override("normal_font", S.font("medium"))
	desc.add_theme_color_override("default_color", RU.INK)
	desc.text = "[center]%s[/center]" % Keywords.format(plain)
	var probe := S.label(plain, base_fs, RU.INK, "medium")
	probe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var fs := base_fs
	probe.add_theme_font_size_override("font_size", fs)
	while fs > 9 and RU.text_height(probe, desc.size.x - 4.0) + 4.0 > avail_h:
		fs -= 1
		probe.add_theme_font_size_override("font_size", fs)
	desc.add_theme_font_size_override("normal_font_size", fs)
	var h := minf(RU.text_height(probe, desc.size.x - 4.0) + 4.0, avail_h)
	probe.free()
	desc.position.y += floorf(maxf(0.0, (avail_h - h) * 0.5))
	desc.size.y = minf(avail_h, h + 4.0)
	well.add_child(desc)
	return well


func _keystone(parent: Control, col: Color, w: float) -> void:
	var ks := CardV8.RarityKeystone.new(col)
	ks.name = "RarityKeystone"
	ks.position = Vector2(w * 0.5 - 12.0, -5.0)
	ks.size = Vector2(24.0, 18.0)
	parent.add_child(ks)


func _keycap(parent: Control, num: int) -> void:
	return       # final polish 2026-11-27 (user: "1 2 3 4 yazılarını kaldır"): no number tabs; keys 1-9 still pick
	if num < 1 or num > 9:
		return
	# final polish 2026-11-27: the shortcut number sits in the card's corner as a small tab, not a floating chip
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#10121B", 0.78)
	sb.corner_radius_top_left = 7
	sb.corner_radius_bottom_right = 9
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(RU.RULE_HI, 0.35)
	p.add_theme_stylebox_override("panel", sb)
	var l := S.label(str(num), 11, Color(RU.TEXT_DIM, 0.95), "bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.position = Vector2(0, 0)
	p.custom_minimum_size = Vector2(22, 20)
	p.size = Vector2(22, 20)
	parent.add_child(p)


func _keycap_inline(num: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(18, 18)
	p.size = Vector2(18, 18)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", RU.flat_box(Color("#151722", 0.92), Color(RU.RULE_HI, 0.8), 4, Vector4(2, 0, 2, 0), 1))
	var l := S.label(str(num), 10, RU.TEXT_DIM, "bold")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


func _pic(parent: Control, key: String, at: Vector2, sz: Vector2, keep := false) -> TextureRect:
	var t := HW.tex_rect(key, sz)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep else TextureRect.STRETCH_SCALE
	t.position = at
	parent.add_child(t)
	return t


func _label(parent: Control, text: String, fs: int, ink: Color, r: Rect2, kind := "bold") -> Label:
	var l := S.label(text, fs, ink, kind)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.position = r.position
	l.size = r.size
	var fitted := fs
	var font: Font = l.get_theme_font("font")
	var single_word := not text.contains(" ")
	while fitted > 8 and (RU.text_height(l, maxf(8.0, r.size.x - 2.0)) > r.size.y or (single_word and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > r.size.x - 2.0)):
		fitted -= 1
		l.add_theme_font_size_override("font_size", fitted)
	parent.add_child(l)
	return l


func _icon_key(key: String) -> String:
	if key.is_empty():
		return "icon_lock"
	if Assets.exists("res://assets/ui/%s.png" % key):
		return key
	return "icon_" + key


func _reward_icon(r: Dictionary) -> String:
	var item: Dictionary = r.get("item", {}) if r.get("item") is Dictionary else {}
	match str(r.get("kind", "")):
		"mana": return "rune/resource__icon__mana"
		"stones", "stones_quote", "passive": return "rune/resource__icon__mana-stone"
		"rune", "blessed_rune": return "rune_%s_g%d" % [str(item.get("rune", "fire")), clampi(int(item.get("grade", 1)), 1, 5)]
		"body":
			var Bodies := preload("res://scripts/bodies.gd")
			return str(Bodies.def(str(item.get("tower", ""))).get("icon", "icon_cl_" + str(item.get("tower", "volley"))))
		"hrp": return "rune/resource__icon__krp-64"
		"artifact_token", "cursed_cache": return "rune/resource__icon__relic"
	return "icon_lock"


# ------------------------------------------------------------------ rich hover tooltips (hud.tips)

func _bind_rich_tip(ctrl: Control, tip_text: String) -> void:
	if tip_text == "":
		return
	ctrl.mouse_entered.connect(func():
		if game != null and game.hud != null and game.hud.tips != null:
			game.hud.tips.show_tip(tip_text, ctrl))
	ctrl.mouse_exited.connect(func():
		if game != null and game.hud != null and game.hud.tips != null:
			game.hud.tips.hide_tip(ctrl))


func _show_option_tip(button: Button) -> void:
	if game == null or game.hud == null or game.hud.tips == null:
		return
	var row: Dictionary = button.get_meta("row", {})
	if bool(_view.get("is_seal", false)):
		return   # seal cards render full keyword-bound sentences directly (Alt opens nested keyword definitions)
	var parts: Array[String] = []
	if row.has("rune") and row.rune is Dictionary and not (row.rune as Dictionary).is_empty():
		if bool(_view.get("is_event", false)):
			parts.append(game.hud.tips.tip_for(row.rune))
		else:
			var src_tag := T.t("structure_tower_badge") if str(row.get("source_kind", "")) == "tower" else T.t("structure_bag_badge")
			parts.append("[color=#F2C14E]%s[/color]\n%s" % [src_tag, game.hud.tips.tip_for(row.rune)])
			parts.append("[color=#FF9EA8]%s[/color]" % str(row.get("cost", "")))
	elif str(row.get("reason", "")) != "" and not bool(_view.get("is_event", false)):
		parts.append(str(row.reason))
	var dm := int(row.get("deficit_mana", 0))
	var ds := int(row.get("deficit_stones", 0))
	if dm > 0:
		parts.append("[color=#FF9EA8]%s[/color]" % T.t("structure_deficit_mana", {"n": RU.fmt_int(dm)}))
	if ds > 0:
		parts.append("[color=#FF9EA8]%s[/color]" % T.t("structure_deficit_stones", {"n": RU.fmt_int(ds)}))
	elif button.disabled and str(row.get("offer_reason", "")) != "":
		parts.append("[color=#FF9EA8]%s[/color]" % str(row.offer_reason))
	if not parts.is_empty():
		game.hud.tips.show_tip("\n\n".join(parts), button)


# ------------------------------------------------------------------ selection & transactions (no gameplay receipt panels!)

func _update_ink(button: Button) -> void:
	var fr = button.get_meta("card_frame") if button.has_meta("card_frame") else null
	var is_sel: bool = button.button_pressed
	var is_hov: bool = button.is_hovered() and not button.disabled
	if fr is Panel:
		var st := "sold" if button.disabled else ("selected" if is_sel else ("hover" if is_hov else "default"))
		fr.add_theme_stylebox_override("panel", Kit.box("hudv3.tile", st))
	var face: Control = button.get_node_or_null("Face")
	if face == null:
		return
	var lift_y := 0.0 if button.disabled else (-6.0 if is_sel else (-3.0 if is_hov else 0.0))
	var dim_other: bool = selected >= 0 and not is_sel and not is_hov
	var shade: float = 0.72 if button.disabled else (0.76 if dim_other else 1.0)
	if Motion.reduced_motion or not _deal_tweens.is_empty():
		face.position.y = lift_y
		face.modulate = Color(shade, shade, shade, face.modulate.a)
		return
	var tw := face.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tw.tween_property(face, "position:y", lift_y, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(face, "modulate", Color(shade, shade, shade, 1.0), 0.14)


func _select(index: int) -> void:
	if index < 0 or index >= options.size() or options[index].disabled:
		return
	selected = index
	for i: int in options.size():
		options[i].button_pressed = (i == selected)
		_update_ink(options[i])
	confirm_button.disabled = false
	if archetype == "sacrifice" and _altar_preview_socket != null:
		var row: Dictionary = options[index].get_meta("row", {})
		var selected_view := _view.duplicate()
		if row.get("action") == "cleanse":
			selected_view.confirm_text = T.t("structure_cleanse")
			selected_view.cost_stones = row.cost_stones
		_configure_confirm_button(selected_view, [])
		var rune_dict: Dictionary = row.get("rune", {})
		_altar_preview_socket.rune = rune_dict
		_altar_preview_socket.queue_redraw()
		if _altar_preview_name != null:
			_altar_preview_name.text = str(row.get("label", "")) if rune_dict.is_empty() else "%s G%d" % [RU.upper_tr(game.rl.rune_name(str(rune_dict.get("rune", "")))), int(rune_dict.get("grade", 1))]
		Fx.land(_altar_preview_socket, _altar_preview_socket.size * 0.5, Fx.grade_light(int(rune_dict.get("grade", 1))), 58.0)


## Start-relic reroll: draws fresh offers through the same backend index the old
## fourth card used; the panel stays open and refresh() rebuilds (selection cleared).
func _reroll_start() -> void:
	if _reroll_index < 0 or reroll_button == null or reroll_button.disabled:
		return
	_suppress_receipt = true
	var ok: bool = game.structures.choose(_reroll_index)
	_suppress_receipt = false
	if ok:
		refresh()


func _confirm() -> void:
	if archetype == "receipt":
		game.structures.choose(0)
		refresh()
		return

	var choice_idx := -1
	var chest_look := ""
	var origin := size * 0.5
	var bag_target := Vector2.ZERO
	var prev_arch := archetype
	var prev_poi_kind := str(_view.get("poi_kind", ""))
	var fly = game.hud.reward_fly if game.hud != null else null
	var before: Dictionary = fly.snapshot_slots() if fly != null else {}

	if _direct_cave:
		choice_idx = 0
		if _cave_bag_panel != null and is_instance_valid(_cave_bag_panel):
			bag_target = _cave_bag_panel.get_global_rect().get_center()
	elif selected >= 0 and selected < options.size():
		var opt := options[selected]
		choice_idx = int(opt.get_meta("choice", selected))
		chest_look = str(opt.get_meta("chest_look", ""))
		origin = opt.get_global_rect().get_center()
		if archetype == "depth" and _cave_bag_panel != null and is_instance_valid(_cave_bag_panel):
			bag_target = _cave_bag_panel.get_global_rect().get_center()

	if choice_idx < 0:
		return
	_suppress_receipt = true
	var ok: bool = game.structures.choose(choice_idx)
	_suppress_receipt = false
	if not ok:
		return

	# Binding rule #4: NEVER show an extra receipt panel during gameplay!
	# Immediately harvest the committed rewards, advance past the receipt synchronously, refresh the real next screen
	# (closed / Cave depth+1 / queued relic offer), and launch the center-screen 3D chest + reward fly-in animation!
	var next_view: Dictionary = game.structures.decision_view()
	if fly != null and prev_arch in ["relic", "shop", "replace"] and str(next_view.get("archetype", "")) != "receipt":
		fly.play_relic_changes(before, origin)
	if str(next_view.get("archetype", "")) == "receipt":
		var rewards: Array = (next_view.get("rewards", []) as Array).duplicate(true)
		if fly != null:
			rewards = rewards.filter(func(r): return r.kind != "curse" or r.curse not in before.get("relic", []))
		var is_neg := bool(next_view.get("negative", false))
		var outcome := str(next_view.get("line", ""))
		if rewards.is_empty() and not outcome.is_empty():
			game.notify(outcome)
		game.structures.choose(0)
		if rewards.any(func(r): return r.kind == "curse"): _open_belt()
		refresh()
		# If a Relic Offer opened immediately, drop its redundant reward badge.
		if archetype in ["relic", "boss_relic"]:
			rewards = rewards.filter(func(r): return r.kind not in ["artifact_token", "cursed_cache"])
		if game.hud != null and game.hud.reward_fly != null and not rewards.is_empty():
			var fly_origin := size * 0.5
			# Keep fly-in clear of an immediately opened follow-up modal (like Altar -> Relic Offer)
			if visible and panel.visible and prev_poi_kind != "cave":
				fly_origin = Vector2(size.x * 0.5, maxf(96.0, panel.position.y - 68.0))
			var fly_opts := {"origin": fly_origin, "before": before}
			if chest_look != "":
				fly_opts["chest_kind"] = chest_look
			# Cave descend (non-collapse, still in cave): reward pops at center and flies into the Cave bag!
			if prev_poi_kind == "cave" and not is_neg and archetype == "depth" and _cave_bag_panel != null and is_instance_valid(_cave_bag_panel):
				fly_opts["bag_target"] = _cave_bag_panel.get_global_rect().get_center()
				# final polish 2026-11-27 (review: cave loot flew over the depth plaque / bag / texts): the loot pops ABOVE
				# the panel and drops into the bag as a small captionless token — carried, not yet in the inventory
				fly_opts["origin"] = Vector2(size.x * 0.5, maxf(84.0, panel.position.y - BANNER_H - 44.0))
				fly_opts["compact"] = true
			game.hud.reward_fly.play_rewards(rewards, fly_opts)
		return

	refresh()


func _cancel() -> void:
	# When leaving a Cave with carried loot in the bag, fly the claimed loot straight to HUD/inventories!
	var carried: Array = []
	var bag_origin := size * 0.5
	if archetype == "depth" and _view.has("bag"):
		var b: Dictionary = _view.bag
		if int(b.get("mana", 0)) > 0:
			carried.append({"kind": "mana", "amount": int(b.mana)})
		if int(b.get("stones", 0)) > 0:
			carried.append({"kind": "stones", "amount": int(b.stones)})
		for it in b.get("items", []):
			if it is Dictionary:
				carried.append(it.duplicate(true))
		if _cave_bag_panel != null and is_instance_valid(_cave_bag_panel):
			bag_origin = _cave_bag_panel.get_global_rect().get_center()

	var fly = game.hud.reward_fly if game.hud != null else null
	var before: Dictionary = fly.snapshot_slots() if fly != null and not carried.is_empty() else {}
	game.structures.cancel()
	refresh()
	if not carried.is_empty() and fly != null:
		fly.play_rewards(carried, {"origin": bag_origin, "before": before})


## Camp-warlord relic screen actions (ui/relic_reward.gd): the controller commits synchronously.
func relic_choose(index: int) -> void:
	game.structures.choose(index)
	refresh()


func relic_cancel() -> void:
	game.structures.cancel()
	refresh()


# ------------------------------------------------------------------ Distinct object-identity painters

## 1. Runes: 5-layer octagonal RuneIcon socket with real 3D voxel rune + grade beads.
class RuneSocketView extends Control:
	var rune: Dictionary = {}
	var game
	var dim := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if rune.is_empty() or not rune.has("rune"):
			RuneIcon.draw_outer_frame(self, r, Color("#B6BCCB"), 1, false, false)
			RuneIcon.draw_grade_well(self, RuneIcon.slot_well_rect(r), 1, false, 0.0, false)
			var s := minf(size.x, size.y) * 0.42
			RU.draw_sigil(self, "prism", (size - Vector2(s, s)) * 0.5, s, Color(RU.RUNE, 0.65), RU.GROOVE, 2.4)
			return
		RuneIcon.draw(self, r, rune, game, dim, 0.0, Callable(), r)


## 2. Towers: octagonal tower plate + carved tower glyph + rarity collar + grade beads.
class TowerSocketView extends Control:
	var body_item: Dictionary = {}
	var game
	var dim := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		RuneIcon.draw(self, r, body_item, game, dim, 0.0, Callable(), r)


## Mystery Rune socket (Sacred Rune Stone): grade-colored octagonal socket + grade beads (never a fake Fire rune).
class MysteryRuneSocket extends Control:
	var grade := 1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var g := clampi(grade, 1, 5)
		var cfg := RuneIcon.grade_cfg(g)
		RuneIcon.draw_outer_frame(self, r, cfg.frame_mod, g, false, true)
		var well := RuneIcon.slot_well_rect(r)
		RuneIcon.draw_grade_well(self, well, g, false, 0.15, false)
		var side := minf(well.size.x, well.size.y) * 0.66
		var ic := well.get_center() - Vector2(side, side) * 0.5 - Vector2(0, well.size.y * 0.04)
		draw_texture_rect(UISkin.tex("rune/meta__emblem"), Rect2(ic, Vector2(side, side)), false, Fx.grade_light(g).lerp(Color.WHITE, 0.45))
		RuneIcon.draw_grade_beads(self, r, g)


## 4. Structures & 3D Voxel Chests: architectural beveled stone diorama window — rectangular with chamfered corners,
## warm stone sill, subtle slate-to-shadow pedestal backdrop, and the real 3D voxel render filling the window.
## Completely distinct from hexagonal Relic sockets and octagonal Rune/Tower sockets; carries ZERO tier colors.
class StructureFrameView extends Control:
	static var _alpha_bounds: Dictionary[String, Rect2] = {}
	var texture_key := "structure_altar"
	var dim := false
	var crimson := false
	var plinth := false           # (unused: a drawn plinth could not match each render's own iso angle — user 27 Nov)
	var rimless := false          # inside a card frame: backdrop only, no second carved frame
	var plate_h := 0.0            # carved name plate band at the foot (the card draws the name on it)

	static func _alpha_rect(key: String, tex: Texture2D) -> Rect2:
		if not _alpha_bounds.has(key):
			var r := Rect2(Vector2.ZERO, tex.get_size())
			var img := tex.get_image()
			if img != null:
				if img.is_compressed(): img.decompress()
				r = Rect2(img.get_used_rect())
			_alpha_bounds[key] = r
		return _alpha_bounds[key]

	func _used_rect(tex: Texture2D) -> Rect2:
		var full := Rect2(Vector2.ZERO, tex.get_size())
		var alpha := _alpha_rect(texture_key, tex)
		return alpha.grow(6.0).intersection(full) if alpha.size.x > 8.0 and alpha.size.y > 8.0 else full

	func _render_inner_rect() -> Rect2:
		var inner := Rect2(Vector2.ZERO, size).grow(-4.0) if not rimless else Rect2(Vector2.ZERO, size)
		inner.size.y -= maxf(0.0, plate_h)
		return inner

	func _render_dst(src: Rect2) -> Rect2:
		var inner := _render_inner_rect()
		var ctr := inner.get_center()
		var pad := 6.0
		var avail := inner.size - Vector2(pad * 2.0, pad * 2.0)
		if avail.x <= 0.0 or avail.y <= 0.0:
			return Rect2()
		var k := minf(avail.x / maxf(1.0, src.size.x), avail.y / maxf(1.0, src.size.y))
		var dsz := src.size * k
		var dst := Rect2(ctr - dsz * 0.5 + Vector2(0, 1.0), dsz)
		if plinth:
			dsz = src.size * minf(avail.x * 0.86 / maxf(1.0, src.size.x), avail.y * 0.92 / maxf(1.0, src.size.y))
			dst = Rect2(Vector2(ctr.x - dsz.x * 0.5, inner.end.y - inner.size.y * 0.10 - dsz.y), dsz)
		return dst

	## Local draw bounds, including the transparent padding around the source crop.
	func render_dst_rect() -> Rect2:
		var tex := UISkin.tex(texture_key)
		return _render_dst(_used_rect(tex)) if tex != null else Rect2()

	## Local bounds of the nontransparent pixels for the badge clearance check.
	func render_visible_rect() -> Rect2:
		var tex := UISkin.tex(texture_key)
		if tex == null:
			return Rect2()
		var src := _used_rect(tex)
		var alpha := _alpha_rect(texture_key, tex).intersection(src)
		if not alpha.has_area():
			return Rect2()
		var dst := _render_dst(src)
		var ratio := dst.size / src.size
		return Rect2(dst.position + (alpha.position - src.position) * ratio, alpha.size * ratio)

	## The scale audit reports the ratio of the draw size to the sampled texture region.
	func manual_draw_scale() -> Vector2:
		var tex := UISkin.tex(texture_key)
		if tex == null:
			return Vector2.ZERO
		var src := _used_rect(tex)
		return _render_dst(src).size / src.size

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var ch := 10.0
		var rim_col := Color("#8B4D58") if crimson else Color("#7B8299")
		var rim_hi := Color("#B86E7B") if crimson else Color("#A7AEBF")
		var bg_top := Color("#2B1F2A") if crimson else Color("#2B3046")
		var bg_bot := Color("#1D1620") if crimson else Color("#202436")
		if dim:
			rim_col = rim_col.darkened(0.4)
			bg_top = bg_top.darkened(0.35)
			bg_bot = bg_bot.darkened(0.35)

		# Carved outer stone frame (not when the card frame already frames it — one frame per card)
		if not rimless:
			RU.draw_oct_poly(self, r, ch, Color("#12131C"))
			RU.draw_oct_poly(self, r.grow(-1.5), ch - 1.0, rim_col)
		# Recessed diorama backdrop (lighter upper sky-slate + grounded lower plinth)
		var inner := r.grow(-4.0) if not rimless else r
		RU.draw_oct_poly(self, inner, ch - 2.5, bg_top)
		var floor_h := inner.size.y * 0.30
		var floor_r := Rect2(inner.position.x + 2.0, inner.end.y - floor_h, inner.size.x - 4.0, floor_h - 2.0)
		draw_rect(floor_r, bg_bot)
		# Soft studio light glow behind the 3D voxel model + contact shadow on the stone sill
		var ctr := inner.get_center()
		var light_col := Color("#E87A84") if crimson else Color("#B8C8E8")
		RU.draw_soft_glow(self, ctr - Vector2(0, inner.size.y * 0.10), Vector2(inner.size.x * 0.72, inner.size.y * 0.62), light_col, 0.16 if not dim else 0.06)
		RU.draw_soft_glow(self, Vector2(ctr.x, inner.end.y - floor_h * 0.55), Vector2(inner.size.x * 0.68, floor_h * 0.85), Color("#0A0B12"), 0.42)
		# Top bevel catchlight & architectural stone sill line
		if not rimless:
			draw_line(Vector2(r.position.x + ch, r.position.y + 2.0), Vector2(r.end.x - ch, r.position.y + 2.0), Color(rim_hi, 0.72), 1.5)
			draw_line(Vector2(inner.position.x + 6.0, inner.end.y - 1.0), Vector2(inner.end.x - 6.0, inner.end.y - 1.0), Color(rim_hi, 0.38), 1.5)

		# Real 3D in-game model render filling the diorama cleanly (aspect-preserved)
		var tex := UISkin.tex(texture_key)
		if plinth:
			inner = _render_inner_rect()
			ctr = inner.get_center()
			var pc := Vector2(ctr.x, inner.end.y - inner.size.y * 0.16)
			var pw := inner.size.x * 0.40
			var ph := pw * 0.42
			var top := PackedVector2Array([pc + Vector2(0, -ph), pc + Vector2(pw, 0), pc + Vector2(0, ph), pc + Vector2(-pw, 0)])
			var drop := 7.0
			var side_l := PackedVector2Array([pc + Vector2(-pw, 0), pc + Vector2(0, ph), pc + Vector2(0, ph + drop), pc + Vector2(-pw, drop)])
			var side_r := PackedVector2Array([pc + Vector2(0, ph), pc + Vector2(pw, 0), pc + Vector2(pw, drop), pc + Vector2(0, ph + drop)])
			var g := Color("#6FB548") if not dim else Color("#3E5534")
			draw_colored_polygon(side_l, Color("#7A5A3A").darkened(0.15 if not dim else 0.5))
			draw_colored_polygon(side_r, Color("#7A5A3A").darkened(0.35 if not dim else 0.6))
			draw_colored_polygon(top, g)
			draw_polyline(PackedVector2Array([top[3], top[0], top[1]]), g.lightened(0.25), 1.0, true)
		if tex != null:
			# final polish 2026-11-27: draw only the model's used area (the 256 px renders carry wide empty margins),
			# aspect kept, so the building reads ~30 % larger in the same frame
			var src := _used_rect(tex)
			var dst := _render_dst(src)
			if dst.has_area():
				var mod := Color(0.55, 0.55, 0.60, 0.85) if dim else Color.WHITE
				draw_texture_rect_region(tex, dst, src, mod)
		if plate_h > 0.0:
			var pr := Rect2(r.position.x + 4.0, r.end.y - plate_h - 4.0, r.size.x - 8.0, plate_h)
			draw_rect(pr, Color("#151724", 0.92))
			draw_line(Vector2(pr.position.x + 6.0, pr.position.y), Vector2(pr.end.x - 6.0, pr.position.y), Color(rim_hi, 0.55), 1.5)


func open() -> void:
	var kind := _structure_kind()
	if kind in ["runestone", "altar", "cave", "caravan", "tribe"]:
		AudioDirector.emit_at(self, "world.structure_" + kind)
	AudioDirector.emit_at(self, "ui.open")
