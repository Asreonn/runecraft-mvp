extends Control

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
## Paid packs remain backend escrow until an explicit selection or confirmed keep-nothing.
const Motion := preload("res://ui/ui_motion.gd")
const Assets := preload("res://scripts/runtime_assets.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UI := preload("res://ui/skin.gd")
const HW := preload("res://ui/hud_widgets.gd")
const M := preload("res://ui/merchant_skin.gd")
const T := preload("res://ui/i18n.gd")
const Towers := preload("res://scripts/towers.gd")
const Packs := preload("res://scripts/packs.gd")
const CardV8 := preload("res://ui/card_v8.gd")
const Fx := preload("res://ui/ui_fx.gd")
## The ritual plays inside one centred framed panel, like the structure decisions (user 2026-11-19: "the pack UI must
## not cover the whole screen; open it as a panel in the middle"; then "bigger, drop needless art like the pack
## picture, no grey screen — open like any panel"). Positions below are fractions of FRAME.
const FRAME := Vector2(1100, 820)
const CARD_H := 134.0            # HUD v3 (user 29 Nov: never scale UI art up): the native 98×134 tile
## card row centre (fraction of the frame height); the opened-pack picture is gone, the cards own the panel
const RISE_Y := 0.5              # legacy name kept; the card row centre is CARD_TOP + CARD_H / 2 (absolute)
const CARD_TOP := 108.0
const PAD := 48.0
const ART_Y := 0.17
## Loot feel v1: idle time before held rare+ cards turn by themselves, and the charge before each flip per rank.
const AUTO_REVEAL_S := 3.2
const CHARGE_S := [0.0, 0.0, 0.22, 0.40, 0.65]

var hud
var cards: Array = []
var selected: Array = []
var confirm: Button
var keep_button: Button
var blank_continue: Button
var title_label: Label
var counter: Label
var discard_question: PanelContainer
var revealed: int = 0
var _revealed_indices: Dictionary = {}
var _signature: String = ""
var _blank_signature: String = ""
var _animations: Array[Tween] = []
var _card_row: Control
var _pack_art: Control
var _viewport: Vector2 = FRAME
var _frame: Panel
var _card_h := CARD_H
var _charging: Dictionary = {}
var _preselected := false

func setup(h) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud = h
	name = "PackStage"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim: ColorRect = ColorRect.new()
	dim.name = "RitualScrim"
	dim.color = Color(V8.SCRIM, 0.0)          # no screen darkening; still blocks clicks into the world
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_frame = Panel.new()
	_frame.name = "PackFrame"
	_frame.add_theme_stylebox_override("panel", preload("res://ui/hudv3_parts.gd").body_like(V8.box("hud8_tower")))
	_frame.anchor_left = 0.5; _frame.anchor_right = 0.5; _frame.anchor_top = 0.5; _frame.anchor_bottom = 0.5
	_frame.offset_left = -FRAME.x * 0.5; _frame.offset_right = FRAME.x * 0.5
	_frame.offset_top = -FRAME.y * 0.5; _frame.offset_bottom = FRAME.y * 0.5
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_frame)
	var V3 := preload("res://ui/hudv3_parts.gd")
	V3.dress(_frame)   # HUD v3 modal: rune channel, corner keystones, side pips
	V3.place_close(_frame, request_close, T.t("close"))
	_card_row = Control.new()
	_card_row.name = "RitualCards"
	_card_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_card_row)
	title_label = S.label("", 26, V8.INK, "head")
	title_label.add_theme_font_override("font", preload("res://ui/tokens.gd").font("panel_title"))   # HUD v3 title type
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.anchor_left = 0.1; title_label.anchor_right = 0.9
	title_label.anchor_top = 0.0; title_label.anchor_bottom = 0.0
	title_label.offset_top = 18; title_label.offset_bottom = 60
	_frame.add_child(title_label)
	counter = S.label("", 18, V8.DIM, "bold")
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	counter.anchor_left = 0.1; counter.anchor_right = 0.9
	counter.anchor_top = 0.0; counter.anchor_bottom = 0.0
	counter.offset_top = 64; counter.offset_bottom = 92
	_frame.add_child(counter)
	keep_button = HW.btn("", "btn_gold", Vector2(250, 48), "", _resolve_selected)
	V8.skin_button(keep_button, "gold")
	keep_button.anchor_left = 0.5; keep_button.anchor_right = 0.5
	keep_button.anchor_top = 1.0; keep_button.anchor_bottom = 1.0
	keep_button.offset_left = -260; keep_button.offset_right = -10   # equal pair, centred (user 2026-11-19)
	keep_button.offset_top = -76; keep_button.offset_bottom = -28
	_frame.add_child(keep_button)
	confirm = HW.btn(T.t("pack_discard"), "btn", Vector2(250, 48), "", _confirm)
	V8.skin_button(confirm)
	confirm.anchor_left = 0.5; confirm.anchor_right = 0.5
	confirm.anchor_top = 1.0; confirm.anchor_bottom = 1.0
	confirm.offset_left = 10; confirm.offset_right = 260; confirm.offset_top = -76; confirm.offset_bottom = -28
	_frame.add_child(confirm)
	discard_question = PanelContainer.new()
	discard_question.add_theme_stylebox_override("panel", M.panel_box())
	discard_question.anchor_left = 0.5; discard_question.anchor_right = 0.5
	discard_question.anchor_top = 0.4; discard_question.anchor_bottom = 0.4
	discard_question.offset_left = -230; discard_question.offset_right = 230
	var question: VBoxContainer = VBoxContainer.new()
	question.add_theme_constant_override("separation", 12)
	var text: Label = S.label(T.t("pack_discard_question"), 17, V8.INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(390, 60)
	question.add_child(text)
	var discard_button: Button = HW.btn(T.t("pack_discard"), "btn_bad", Vector2(0, 44), "", _discard)
	V8.skin_button(discard_button, "danger")
	question.add_child(discard_button)
	var continue_button: Button = HW.btn(T.t("pack_continue"), "btn", Vector2(0, 44), "", func() -> void: discard_question.hide())
	V8.skin_button(continue_button)
	question.add_child(continue_button)
	discard_question.add_child(question)
	_frame.add_child(discard_question)
	discard_question.hide()
	# QoL (user 2026-11-19, gambler): a blank bet is also shown as an opening ritual — one gold Continue closes
	# it. The transaction completed at purchase time (payment kept, nothing delivered); this is presentation only.
	blank_continue = HW.btn(T.t("structure_continue"), "btn_gold", Vector2(300, 48), "", _close_blank)
	V8.skin_button(blank_continue, "gold")
	blank_continue.anchor_left = 0.5; blank_continue.anchor_right = 0.5
	blank_continue.anchor_top = 1.0; blank_continue.anchor_bottom = 1.0
	blank_continue.offset_left = -150; blank_continue.offset_right = 150
	blank_continue.offset_top = -76; blank_continue.offset_bottom = -28
	blank_continue.hide()
	_frame.add_child(blank_continue)

## The frame hugs its cards (user 2026-11-19: "smaller, too much empty space") and sits exactly in the screen centre
## ("make sure the centre panels are truly centred and overlap nothing"): when the right panel is open the frame (and
## its cards) shrink until it fits between the centre line and that panel.
static func free_half_width(hud, w: float) -> float:
	var half := w * 0.5 - 48.0
	if is_instance_valid(hud.right_panel) and hud.right_panel.visible and not hud.panel_collapsed:
		half = minf(half, hud.right_panel.position.x - w * 0.5 - 24.0)
	return maxf(240.0, half)


func _place_frame(options: Array) -> void:
	var w: float = size.x if size.x > 0.0 else hud.ui_rect().size.x
	var h: float = size.y if size.y > 0.0 else hud.ui_rect().size.y
	var ratio := 98.0 / 134.0
	var n := maxi(1, options.size())
	var max_w := 2.0 * free_half_width(hud, w)
	_card_h = CARD_H     # one native tile size: no scaling either way (user 29 Nov)
	var fw := clampf(n * ratio * _card_h + (n - 1) * 44.0 + 2.0 * PAD, 640.0, max_w)
	var fh := CARD_TOP + _card_h + 44.0 + 22.0 + 48.0 + 28.0 + 12.0
	_viewport = Vector2(fw, fh)
	_frame.anchor_left = 0.0; _frame.anchor_right = 0.0; _frame.anchor_top = 0.0; _frame.anchor_bottom = 0.0
	_frame.offset_left = (w - fw) * 0.5; _frame.offset_right = (w + fw) * 0.5
	_frame.offset_top = (h - fh) * 0.5; _frame.offset_bottom = (h + fh) * 0.5


func sync() -> void:
	var pending: Dictionary = hud.game.merchants.pending
	if pending.is_empty():
		if not hud.game.merchants.reveal.is_empty():
			_sync_blank(hud.game.merchants.reveal)
			return
		_stop_animations()
		Motion.close(self)
		if has_meta(&"ui_frame_usec"):
			remove_meta(&"ui_frame_usec")
		set_process(false)
		if has_meta("motion_exit"):
			var echo: Control = get_meta("motion_exit").echo
			if not echo.tree_exiting.is_connected(_clear_closed_cards):
				echo.tree_exiting.connect(_clear_closed_cards, CONNECT_ONE_SHOT)
		else:
			_clear_closed_cards()
		_signature = ""
		_blank_signature = ""
		# A structure decision may have waited behind this chest (10 Dec exclusivity).
		if hud != null and hud.game != null and hud.game.structures != null and hud.game.structures.has_method("flush_deferred"):
			hud.game.structures.flush_deferred()
		return
	_blank_signature = ""
	blank_continue.hide()
	var sig: String = var_to_str(pending)
	if sig == _signature:
		return
	Motion.restore(self)
	_stop_animations()
	_signature = sig
	visible = true
	_place_frame(pending.options)
	Motion.open(_frame)
	discard_question.hide()
	selected.clear()
	cards.clear()
	revealed = 0
	_revealed_indices.clear()
	_charging.clear()
	_preselected = false
	for old: Node in _card_row.get_children():
		_card_row.remove_child(old)
		old.queue_free()
	var options: Array = pending.options
	var pack: Dictionary = pending.pack
	# Hidden compatibility face keeps the actual expanded offer counts and broken-seal receipt.
	_pack_art = CardV8.new()
	_pack_art.name = "OpenedPack"
	var shown: Dictionary = pack.duplicate(true)
	shown.shown = options.size()
	shown.kept = int(pending.kept)
	_pack_art.setup(shown, 0, "stones", false)
	_pack_art.visible = false
	_card_row.add_child(_pack_art)
	var crack: Line2D = Line2D.new()
	crack.name = "BrokenSeal"
	crack.width = 2.0
	crack.default_color = V8.WELL
	crack.points = PackedVector2Array([Vector2(61, 92), Vector2(67, 99), Vector2(61, 105), Vector2(68, 112)])
	_pack_art.add_child(crack)
	# A gambler die is its own thing (user 2026-11-19): the ritual is titled "Die", not "<kind> pack" — the
	# stake is the unit on the card, the odds stay hidden, and there is nothing to choose: the flip itself
	# selects the single card and the gold button takes the named result (round 2, review #3).
	var die: bool = bool(pending.get("die", false))
	title_label.text = T.t("v8_die_title") if str(pack.get("size", "")) == "die" else T.t("v8_pack_title", {"kind": T.t("pack_kind_" + str(pack.kind))})
	for i: int in options.size():
		var item: Dictionary = options[i]
		var card: Button = Button.new()
		card.name = "PackOption%d" % i
		var front: Control = CardV8.new()
		front.name = "Front"
		front.setup(item, 0, "stones", false)
		var card_scale: float = _card_h / maxf(1.0, front.base_size.y)
		card.size = front.base_size * card_scale
		card.pivot_offset = card.size * 0.5
		card.position = Vector2(_viewport.x * 0.5, CARD_TOP + _card_h * 0.5) - card.size * 0.5
		card.toggle_mode = true
		card.disabled = true
		card.set_meta("card_scale", card_scale)
		card.set_meta("card_type", front.kind)
		card.set_meta("card_item", item)
		card.z_index = 2
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_card_row.add_child(card)
		cards.append(card)
		card.add_child(front)
		front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		front.hide()
		var back: TextureRect = TextureRect.new()
		back.name = "Back"
		back.texture = Kit.tex("hudv3.card_back")       # native 98×134 rune-carved back (1:1, HUD v3)
		back.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(back)
		var fits: Label = S.label(_fits(item), 12, V8.DIM, "bold")
		fits.name = "Fits"
		fits.position = Vector2(-12, card.size.y + 12)
		fits.size = Vector2(card.size.x + 24, 44)
		fits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fits.hide()
		card.add_child(fits)
		# A won die is a single-result ritual: a click takes it directly (a toggle would read as un-choosing
		# something that was never a choice); with the discard question open the click only restores the state.
		if die:
			card.pressed.connect(func() -> void:
				if discard_question.visible:
					_update_selection()
				elif not _revealed_indices.has(i):
					_charge_flip(i)
				else:
					_resolve_selected())
		else:
			card.pressed.connect(func() -> void:
				if _revealed_indices.has(i):
					_select(i)
				else:
					_charge_flip(i))
		card.mouse_entered.connect(func() -> void: hud.show_tip(hud.tip_for(item), card))
		card.mouse_exited.connect(func() -> void: hud.hide_tip(card))
		card.set_meta("dest", _destination(i))
		preload("res://ui/rune_ui.gd").attach_button_fx(card, false)
		if Motion.reduced_motion:
			_revealed_indices[i] = true
			revealed += 1
			card.position = card.get_meta("dest")
			back.hide()
			front.show()
	if not Motion.reduced_motion:
		_run_ritual(pending)
	_update_selection()


## A gambler blank (user 2026-11-19): the bet opens like every pack — the seal cracks — but the inside is empty.
## One dust beat, the result line, a single gold Continue. Nothing is delivered: the transaction already
## completed at purchase time (payment kept), so closing only clears the presentation state.
func _sync_blank(reveal: Dictionary) -> void:
	var sig: String = var_to_str(reveal)
	if sig == _blank_signature:
		return
	Motion.restore(self)
	_stop_animations()
	_blank_signature = sig
	_signature = ""
	visible = true
	selected.clear()
	cards.clear()
	keep_button.hide()
	confirm.hide()
	discard_question.hide()
	for old: Node in _card_row.get_children():
		_card_row.remove_child(old)
		old.queue_free()
	var pack: Dictionary = reveal.get("pack", {})
	var counts: Dictionary = preload("res://scripts/merchants.gd").pack_counts(pack)
	var w: float = size.x if size.x > 0.0 else hud.ui_rect().size.x
	var h: float = size.y if size.y > 0.0 else hud.ui_rect().size.y
	var die_blank: bool = bool(reveal.get("die", false)) and Assets.exists("res://assets/ui/die16.png")
	var art_height := 134.0 if die_blank else 196.0
	var fh := CARD_TOP + art_height + 44.0 + 22.0 + 48.0 + 28.0 + 12.0
	var fw := minf(560.0, 2.0 * free_half_width(hud, w))
	_viewport = Vector2(fw, fh)
	_frame.anchor_left = 0.0; _frame.anchor_right = 0.0; _frame.anchor_top = 0.0; _frame.anchor_bottom = 0.0
	_frame.offset_left = (w - fw) * 0.5; _frame.offset_right = (w + fw) * 0.5
	_frame.offset_top = (h - fh) * 0.5; _frame.offset_bottom = (h + fh) * 0.5
	title_label.text = T.t("v8_die_title") if str(pack.get("size", "")) == "die" else T.t("v8_pack_title", {"kind": T.t("pack_kind_" + str(pack.kind))})
	counter.text = ""
	blank_continue.text = T.t("structure_continue")
	blank_continue.show()
	blank_continue.disabled = false
	var art_extent: Vector2
	if die_blank:
		# a blank die cracks its own stone face, not a pack body
		var die_face := TextureRect.new()
		die_face.name = "BlankDie"
		die_face.texture = V8.tex("die16")
		die_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		die_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		die_face.size = Vector2(129.0, art_height)
		die_face.position = Vector2(_viewport.x * 0.5 - 64.5, CARD_TOP)
		die_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pack_art = die_face
		art_extent = die_face.size
	else:
		_pack_art = CardV8.new()
		_pack_art.name = "BlankPack"
		var shown: Dictionary = pack.duplicate(true)
		shown.shown = int(counts.shown)
		shown.kept = int(counts.kept)
		_pack_art.setup(shown, 0, "stones", false)
		_pack_art.position = Vector2(_viewport.x * 0.5 - 64.5, CARD_TOP)
		art_extent = Vector2(129.0, art_height)
	_card_row.add_child(_pack_art)
	var crack_mid: Vector2 = art_extent * Vector2(0.5, 0.5)
	var crack: Line2D = Line2D.new()
	crack.name = "BrokenSeal"
	crack.width = 2.0
	crack.default_color = V8.WELL
	crack.points = PackedVector2Array([crack_mid + Vector2(-3, -6), crack_mid + Vector2(3, 1), crack_mid + Vector2(-3, 7), crack_mid + Vector2(4, 14)])
	crack.modulate.a = 0.0
	_pack_art.add_child(crack)
	crack.modulate.a = 1.0
	counter.text = T.t("merchant_v2_blank_die") if bool(reveal.get("die", false)) else T.t("merchant_v2_blank")
	Motion.open(_frame)
	Fx.land(_card_row, _pack_art.position + crack_mid, V8.MUTED, 100.0)



func _close_blank() -> void:
	hud.game.merchants.reveal = {}
	sync()

# ------------------------------------------------------------------ the loot ritual (user 29 Nov: "packs should feel
# like a gamble, like loot games"). Claude's design, 1:1 art only (no scale tweens: position, alpha and light):
#   1. the sealed chest rises on the stage; its underglow already tells the BEST rarity inside;
#   2. it shakes — longer and harder the rarer the best card — light leaks, then it bursts in that colour;
#   3. the cards deal out face down from the chest, each with a soft glow in ITS rarity behind it (the tell);
#   4. they turn over in ascending rarity, best last: a light sweep wipes the back away; the burst, the chime and
#      the panel shake grow with rarity; a legendary holds a beat, then a gold beam and a flash.
# A click on the chest opens it at once; a click on a face-down card turns it now. Selection needs a visible face.
const RANKS := ["common", "uncommon", "rare", "epic", "legendary"]
const Kit := preload("res://ui/f2d.gd")
var _chest: TextureRect
var _chest3d: Control                 # ui/chest3d.gd — the live 3D chest of the ritual (GPU only)
var _ritual: Tween


static func _rank(item: Dictionary) -> int:
	return maxi(0, RANKS.find(CardV8.quality_of(item)))


func _run_ritual(pending: Dictionary) -> void:
	AudioDirector.emit_at(self, "pack.anticipation")
	var options: Array = pending.options
	var best := 0
	for item in options:
		best = maxi(best, _rank(item))
	var centre := Vector2(_viewport.x * 0.5, CARD_TOP + _card_h * 0.5)
	var best_col: Color = CardV8.colour(RANKS[best])
	# 1. the chest (published at exactly 128 px — drawn 1:1) with the best-rarity underglow
	var kind := "mystery" if bool(pending.get("die", false)) else ("tower" if str(pending.pack.get("kind", "")).begins_with("tower") else str(CardV8.CHEST_BY_QUALITY.get(str(pending.pack.quality), "satchel")))
	var pk := str(pending.pack.get("kind", ""))
	var fam := "tower" if pk.begins_with("tower") else ("artifact" if pk.begins_with("artifact") else ("rune" if pk.begins_with("rune") else ""))
	if fam != "" and not bool(pending.get("die", false)):
		kind = "%s_%s" % [fam, {"small": "s", "large": "l", "mega": "m"}.get(str(pending.pack.get("size", "small")), "s")]   # chests v4
	_chest = TextureRect.new()
	_chest.name = "RitualChest"
	_chest.texture = Kit.tex("render.chest128", kind)
	_chest.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_chest.size = Vector2(128, 128)
	_chest.position = centre - Vector2(64, 64) + Vector2(0, 14)
	_chest.modulate.a = 0.0
	_chest.mouse_filter = Control.MOUSE_FILTER_STOP
	_chest.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_chest.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and _ritual != null and _ritual.is_valid(): _ritual.set_speed_scale(4.0))
	_card_row.add_child(_chest)
	if _chest3d != null and is_instance_valid(_chest3d): _chest3d.dispose()
	_chest3d = null
	var Chest3D := preload("res://ui/chest3d.gd")
	if Chest3D.available(kind) and not Motion.reduced_motion:
		_chest3d = Chest3D.new()
		if _chest3d.build(kind, Vector2(220, 220), best_col.lerp(Color("#FFE28A"), 0.5), 1.6):
			_chest3d.position = centre - Vector2(110, 74)        # the open lid stays below the subtitle
			_card_row.add_child(_chest3d)
			_chest.self_modulate.a = 0.0                  # the picture only keeps its click (speed-up) area
		else:
			_chest3d.queue_free()
			_chest3d = null
	# round 7 (asrin 11 Dec): the tell is the factory rarity glow, drawn 1:1; no rays anywhere in the ritual
	var glow: TextureRect = _loot_glow(_card_row, centre + Vector2(0, 14), RANKS[best])
	glow.name = "ChestTell"
	glow.modulate.a = 0.55
	_card_row.move_child(glow, 0)
	for card: Control in cards:
		card.position = centre - card.size * 0.5
		card.modulate.a = 0.0
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seq := _animation()
	_ritual = seq
	seq.tween_property(_chest, "modulate:a", 1.0, 0.12)
	if _chest3d != null:
		_chest3d.modulate.a = 0.0
		seq.parallel().tween_property(_chest3d, "modulate:a", 1.0, 0.14)
		seq.parallel().tween_property(_chest3d, "position:y", _chest3d.position.y - 10.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	seq.parallel().tween_property(_chest, "position:y", _chest.position.y - 14.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 2. the shake: 2 beats for a common pack, up to 7 for a legendary, amplitude rising
	var home := _chest.position
	var beats := 2 + best + (1 if best >= 4 else 0)
	for k in beats:
		var amp := 2.0 + 1.2 * k + 1.5 * best
		seq.tween_property(_chest, "position:x", home.x + (amp if k % 2 == 0 else -amp), 0.05)
		seq.parallel().tween_property(glow, "modulate:a", minf(1.0, 0.5 + 0.12 * k), 0.05)
		if _chest3d != null:
			seq.parallel().tween_property(_chest3d.rig, "rotation:z", deg_to_rad(amp * 0.9) * (1.0 if k % 2 == 0 else -1.0), 0.05)
		seq.tween_property(_chest, "position:x", home.x, 0.04)
		if _chest3d != null:
			seq.parallel().tween_property(_chest3d.rig, "rotation:z", 0.0, 0.04)
	if best >= 3:
		seq.tween_interval(0.12 * (best - 2))      # the held breath before an epic / legendary burst
	if _chest3d != null:
		if _chest3d.player != null:
			# Use the authored anticipation and bounce. The existing speed-up
			# gesture advances the same tween as the cards and the light.
			seq.tween_method(_chest3d.seek_open, 0.0, 1.0, 0.43)
		else:
			# 3D opening (user 9 Dec 2026): squash, the lid swings open on its hinge, treasure light, then the deal
			seq.tween_property(_chest3d.rig, "scale", Vector3(1.07, 0.9, 1.07), 0.09).set_trans(Tween.TRANS_SINE)
			seq.tween_property(_chest3d.rig, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			seq.parallel().tween_property(_chest3d.hinge, "rotation:x", -1.75, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		seq.parallel().tween_property(_chest3d.inner, "light_energy", 2.4 + 0.5 * best, 0.26)
		seq.tween_callback(func() -> void: _burst(centre, best))
		seq.tween_callback(func() -> void:
			for i: int in cards.size():
				_deal(i, i * 0.08))
		seq.tween_interval(0.25 + 0.08 * cards.size())
		seq.tween_property(_chest3d, "modulate:a", 0.0, 0.3)
	else:
		seq.tween_callback(func() -> void: _burst(centre, best))
		seq.tween_property(_chest, "modulate:a", 0.0, 0.1)
		# 3. the deal, face down, each with its own rarity tell behind it
		seq.tween_callback(func() -> void:
			for i: int in cards.size():
				_deal(i, i * 0.08))
		seq.tween_interval(0.25)
	# 4. the turn, ascending rarity, best last
	var order: Array = range(options.size())
	order.sort_custom(func(a, b): return _rank(options[a]) < _rank(options[b]) or (_rank(options[a]) == _rank(options[b]) and a < b))
	# Loot feel v1 (docs/design/LOOT_FEEL_V1.md): commons turn by themselves; rare and better wait for the player's
	# click (charge, then flip) and only turn by themselves after AUTO_REVEAL_S of idling.
	# user 9 Dec 2026: every card lands face down — the player turns each one (click), Space turns them all.
	# Nothing turns by itself.


## A factory rarity glow (hudv3.loot_glow) centred on `at`, drawn at its native size.
func _loot_glow(parent: Control, at: Vector2, state: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = Kit.tex("hudv3.loot_glow", state)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_meta("decor_overflow", true)
	if tr.texture != null:
		tr.size = tr.texture.get_size()
		tr.position = (at - tr.size * 0.5).round()
	parent.add_child(tr)
	return tr


func _burst(at: Vector2, best: int) -> void:
	AudioDirector.emit_at(self, "pack.burst")
	var col: Color = CardV8.colour(RANKS[best])
	Fx.land(_card_row, at, col.lightened(0.25), 120.0 + 30.0 * best)
	if best >= 3:
		_panel_shake(3.0 + 2.0 * (best - 3))


func _deal(i: int, delay: float) -> void:
	var card: Control = cards[i]
	var dest: Vector2 = card.get_meta("dest")
	var item: Dictionary = hud.game.merchants.pending.options[i] if i < hud.game.merchants.pending.get("options", []).size() else {}
	var r := _rank(item)
	if r >= 1:
		var tell: TextureRect = _loot_glow(card, card.size * 0.5, "card_" + RANKS[r])
		tell.name = "RarityTell"
		tell.modulate.a = 0.45 + 0.1 * r
		card.move_child(tell, 0)
	# round 7: the face-down card's own edge already glows in its rarity (hudv3.card_tell, 98x134, 1:1)
	var edge := TextureRect.new()
	edge.name = "RarityEdge"
	edge.texture = Kit.tex("hudv3.card_tell", RANKS[clampi(r, 0, 4)])
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_meta("decor_overflow", true)
	if edge.texture != null:
		edge.size = edge.texture.get_size()
		edge.position = ((card.size - edge.size) * 0.5).round()
	card.add_child(edge)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	# Pack polish (user 9 Dec 2026, "like Balatro"): each card spins out of the chest along a short arc and settles
	# into a gentle fan with a small overshoot; afterwards _process keeps it alive (float, hover lift + tilt).
	var fan := _fan(i)
	var rest: Vector2 = dest + Vector2(0.0, fan.y)
	card.rotation = (0.55 if i % 2 == 0 else -0.55) * (0.6 + 0.4 * float(i) / maxf(1.0, float(cards.size() - 1)))
	var tw := _animation().set_parallel(true)
	tw.tween_property(card, "position", rest, 0.34).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "rotation", fan.x, 0.34).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.12).set_delay(delay)
	tw.chain().tween_callback(func() -> void:
		card.set_meta("settled", true)
		set_process(true))


## Turn one card face up (real reveal gate: only this sets _revealed_indices). Light sweep, then the face.
func _flip(i: int) -> void:
	if i < 0 or i >= cards.size() or _revealed_indices.has(i) or hud.game.merchants.pending.is_empty():
		return
	var card: Control = cards[i]
	var item: Dictionary = hud.game.merchants.pending.options[i]
	var quality: String = CardV8.quality_of(item)
	var cue := "pack.flip_common"
	match quality:
		"rare": cue = "pack.flip_rare"
		"epic": cue = "pack.flip_epic"
		"legendary": cue = "pack.flip_legendary"
	AudioDirector.emit_at(self, cue)
	card.position = card.get_meta("dest") + Vector2(0.0, _fan(i).y)
	card.rotation = _fan(i).x
	card.modulate.a = 1.0
	var back: Control = card.get_node("Back")
	var front: Control = card.get_node("Front")
	back.hide()
	front.show()
	card.get_node("Fits").hide()          # user 9 Dec: no "fits every rune" line under the cards
	var edge: Node = card.get_node_or_null("RarityEdge")
	if edge != null:
		edge.queue_free()
	var tell: Control = card.get_node_or_null("RarityTell")
	if tell != null:
		tell.modulate.a = 0.6
	var sweep := TextureRect.new()
	sweep.name = "RevealSweep"
	sweep.texture = Kit.tex("hudv3.sweep")
	sweep.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	sweep.size = Vector2(98, 36)
	sweep.position = Vector2(0, -18)
	sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sweep.material = Fx.additive()
	sweep.set_meta("decor_overflow", true)
	card.add_child(sweep)
	var tw := _animation()
	tw.tween_property(sweep, "position:y", card.size.y - 18.0, 0.16)
	tw.tween_callback(sweep.queue_free)
	_revealed_indices[i] = true
	revealed += 1
	_update_selection()
	_reveal(card, item)
	if not Motion.reduced_motion:                      # the face turns in from edge-on (never above 1:1)
		card.scale = Vector2(0.0, 1.0)
		var turn := _animation()
		turn.tween_property(card, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Loot feel v1: a face-down card the player clicks first charges (trembles, its tell brightens), then turns.
func _charge_flip(i: int) -> void:
	if i < 0 or i >= cards.size() or _revealed_indices.has(i) or _charging.has(i) or hud.game.merchants.pending.is_empty():
		return
	var r := _rank(hud.game.merchants.pending.options[i])
	var dur: float = 0.0 if Motion.reduced_motion else float(CHARGE_S[clampi(r, 0, 4)])
	if dur <= 0.0:
		_flip(i)
		return
	_charging[i] = true
	if r >= 3:
		AudioDirector.emit_at(self, "pack.anticipation")
	var card: Control = cards[i]
	var home: Vector2 = card.get_meta("dest")
	var tell: Control = card.get_node_or_null("RarityTell")
	var tw := _animation()
	var steps := maxi(4, int(dur / 0.035))
	for k in steps:
		var amp := 0.8 + (1.5 + 1.5 * r) * float(k) / float(steps)
		var off := Vector2(amp if k % 2 == 0 else -amp, (-amp if k % 3 == 0 else amp) * 0.4)
		tw.tween_property(card, "position", home + off, dur / float(steps))
		if tell != null:
			tw.parallel().tween_property(tell, "modulate:a", minf(1.0, 0.45 + 0.6 * float(k) / float(steps)), dur / float(steps))
	tw.tween_property(card, "position", home, 0.02)
	tw.tween_callback(func() -> void:
		_charging.erase(i)
		_flip(i))


## Open every card still face down, ascending rarity, each with its charge (Space / Enter, or the idle fallback).
func _open_all() -> void:
	if hud.game.merchants.pending.is_empty():
		return
	var options: Array = hud.game.merchants.pending.options
	var order: Array = []
	for i in cards.size():
		if not _revealed_indices.has(i) and not _charging.has(i):
			order.append(i)
	order.sort_custom(func(a, b): return _rank(options[a]) < _rank(options[b]) or (_rank(options[a]) == _rank(options[b]) and a < b))
	if Motion.reduced_motion:                     # reduced motion: Space turns every card at once, no tweens
		for idx in order:
			_flip(idx)
		return
	var tw := _animation()
	for idx in order:
		tw.tween_callback(func() -> void: _charge_flip(idx))
		tw.tween_interval(float(CHARGE_S[clampi(_rank(options[idx]), 0, 4)]) + 0.22)


func _input(event: InputEvent) -> void:
	if not visible or cards.is_empty() or revealed >= cards.size() or hud.game.merchants.pending.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_open_all()
		get_viewport().set_input_as_handled()


func _panel_shake(amp: float) -> void:
	var home := _frame.position
	var tw := _animation()
	for k in 5:
		var a := amp * (1.0 - k / 5.0)
		tw.tween_property(_frame, "position", home + Vector2(a if k % 2 == 0 else -a, -a * 0.5 if k % 2 == 0 else a * 0.5), 0.035)
	tw.tween_property(_frame, "position", home, 0.035)


## Tests and "skip": run every remaining ritual step through its real callbacks, at once, and turn the cards still
## face down (the player's Space press, fast-forwarded). Nothing is chosen or delivered here.
func finish_ritual() -> void:
	for _round in 4:
		for tw: Tween in _animations.duplicate():
			if tw.is_valid():
				tw.custom_step(60.0)
	if revealed < cards.size() and not hud.game.merchants.pending.is_empty():
		_open_all()
		for _round in 4:
			for tw: Tween in _animations.duplicate():
				if tw.is_valid():
					tw.custom_step(60.0)


func _destination(index: int) -> Vector2:
	var extent: float = 0.0
	for card: Control in cards:
		extent += card.size.x
	# All options in a pack have one silhouette; avoid depending on construction order.
	var width: float = cards[index].size.x
	var count: int = hud.game.merchants.pending.options.size()
	var gap: float = 44.0
	if count > 1 and count * width + (count - 1) * gap > _viewport.x - 64.0:
		gap = maxf(4.0, (_viewport.x - 64.0 - count * width) / float(count - 1))   # many options stay inside the frame
	extent = count * width + (count - 1) * gap
	return Vector2((_viewport.x - extent) * 0.5 + index * (width + gap), CARD_TOP + _card_h * 0.5 - cards[index].size.y * 0.5)

## Resting fan of card i: (rotation, y offset) — the outer cards lean out and sit a little lower.
func _fan(i: int) -> Vector2:
	var n := cards.size()
	if n <= 1:
		return Vector2.ZERO
	var c := float(i) - float(n - 1) * 0.5
	return Vector2(c * 0.045, c * c * 3.0)


func _fits(item: Dictionary) -> String:
	# VN3-2b: pack options are bodies; the old per-tower passive effect matching went with the passive system.
	# VN3-4: a V2 rune pack's options are runes — no tower-fit line under them.
	if item.has("rune"):
		return "%s G%d" % [hud.game.rl.rune_name(str(item.rune)), int(item.grade)]
	if item.has("artifact"):
		return T.t("rarity_" + CardV8.quality_of(item))
	return T.t("v8_fits_tower")

func _reveal(card: Control, item: Dictionary) -> void:
	if Motion.reduced_motion: return
	var quality: String = CardV8.quality_of(item)
	var rank: int = maxi(0, ["common", "uncommon", "rare", "epic", "legendary"].find(quality))
	Fx.land(card, card.size * 0.5, CardV8.colour(quality).lightened(0.2), 90.0 + 26.0 * rank)
	if rank >= 2:
		Fx.sparks(card, card.size * 0.5, CardV8.colour(quality).lightened(0.15), 8 + 8 * rank, 70.0 + 30.0 * rank)
	if rank >= 3:
		_panel_shake(2.0 + 2.5 * (rank - 2))
	if rank >= 4:
		Fx.wash(self, CardV8.colour(quality))
	if quality == "legendary":     # round 7 (asrin 11 Dec): the beam is gone; a clean glow carries the moment
		var halo: TextureRect = _loot_glow(card, card.size * 0.5, "card_legendary")
		halo.name = "LegendaryHalo"
		card.move_child(halo, 0)
		set_process(true)


func _process(_dt: float) -> void:
	var dt := preload("res://ui/ui_motion.gd").real_delta(self)
	if not visible or Motion.reduced_motion: return
	var t := Time.get_ticks_msec() * 0.001
	var mouse := _card_row.get_local_mouse_position()
	for i in cards.size():
		var card: Control = cards[i]
		var halo: TextureRect = card.get_node_or_null("LegendaryHalo")
		if halo != null: halo.modulate.a = 0.36 + 0.14 * sin(Time.get_ticks_msec() * 0.0025)
		if not card.has_meta("settled") or _charging.has(i) or not is_instance_valid(card):
			continue
		# alive cards (pack polish): a slow float, a lift + tilt toward the cursor on hover, the chosen card held up
		var fan := _fan(i)
		var hovered := Rect2(card.position, card.size).has_point(mouse)
		var lift := (-9.0 if hovered else 0.0) + (-14.0 if selected.has(i) else 0.0)
		var target: Vector2 = card.get_meta("dest") + Vector2(0.0, fan.y + lift + sin(t * 1.7 + i * 1.3) * 2.0)
		var tilt := fan.x
		if hovered:
			tilt += clampf((mouse.x - (card.position.x + card.size.x * 0.5)) / card.size.x, -1.0, 1.0) * 0.06
		var k := clampf(dt * 12.0, 0.0, 1.0)
		card.position = card.position.lerp(target, k)
		card.rotation = lerpf(card.rotation, tilt, k)


func _clear_closed_cards() -> void:
	if visible: return
	for old: Node in _card_row.get_children():
		_card_row.remove_child(old)
		old.queue_free()
	cards.clear()
	_pack_art = null


func _select(index: int) -> void:
	if hud.game.merchants.pending.is_empty() or index < 0 or index >= cards.size() or not _revealed_indices.has(index):
		return
	if discard_question.visible:
		cards[index].button_pressed = selected.has(index)
		return
	# user 9 Dec 2026: a click only chooses (or un-chooses) the card; the gold Keep button takes it
	if int(hud.game.merchants.pending.kept) == 1:
		selected = [] if selected.has(index) else [index]
		_update_selection()
		return
	if selected.has(index):
		selected.erase(index)
	elif selected.size() < int(hud.game.merchants.pending.kept):
		selected.append(index)
	_update_selection()
	pass                                          # multi-keep packs confirm with the Keep button too

func _update_selection() -> void:
	if hud.game.merchants.pending.is_empty():
		return
	var pending: Dictionary = hud.game.merchants.pending
	var maximum: int = int(pending.kept)
	var die: bool = bool(pending.get("die", false))
	# A won die has no selection (round 2, review #3): once its single flip lands, the card reads as taken
	# automatically so the gold button names the result — but the delivery itself stays a deliberate click,
	# never an auto-resolve.
	if die and revealed == cards.size() and cards.size() == 1 and selected.is_empty():
		selected.append(0)
	# user 9 Dec 2026: nothing is chosen for the player — Keep stays disabled until a card is picked
	for i: int in cards.size():
		cards[i].button_pressed = selected.has(i)
		cards[i].get_node("Front").set_selected(selected.has(i))
		# a face-down card stays clickable (the click turns it over); a face-up one obeys the keep limit
		# keep-one packs never lock the other cards: a click swaps the (pre)selection to that card (loot feel v1)
		cards[i].disabled = _revealed_indices.has(i) and maximum > 1 and selected.size() >= maximum and not selected.has(i)
	# "choose N of M" is real information for a pack; for the single-result die it would be a helper line
	# about a choice that does not exist, so the summary stays empty there.
	counter.text = "" if die else T.t("v8_pack_summary", {"quality": T.t("rarity_" + str(pending.pack.quality)), "size": T.t("pack_size_" + str(pending.pack.size)), "n": maximum, "m": cards.size()})
	if die:
		keep_button.visible = not selected.is_empty()
		keep_button.text = T.t("v8_take_name", {"name": _selection_name()})
	else:
		keep_button.visible = true
		keep_button.text = T.t("v8_keep_plain") if selected.is_empty() else T.t("v8_keep_name", {"name": _selection_name()})
	keep_button.disabled = selected.is_empty() or revealed < cards.size()
	# the ritual owns the stage until every card is face up; the actions appear after (loot ritual v4)
	keep_button.visible = keep_button.visible and revealed >= cards.size()
	confirm.visible = revealed >= cards.size()
	confirm.disabled = revealed < cards.size()

func _selection_name() -> String:
	var names: Array[String] = []
	for index: int in selected:
		var item: Dictionary = hud.game.merchants.pending.options[index]
		if item.has("tower"):
			names.append(preload("res://ui/hud_towers.gd").body_name(str(item.tower)))
		elif item.has("rune"):
			# round 2: a rune option never shows its raw dictionary on the gold button (the auto-selected
			# die made this visible; rune packs get the same readable name)
			names.append("%s G%d" % [hud.game.rl.rune_name(str(item.rune)), int(item.grade)])
		elif item.has("artifact"):
			var key := "artifact_%s_name" % str(item.artifact)
			names.append(T.t(key) if T.has(key) else str(item.artifact))
		else:
			names.append(str(item))
	return ", ".join(names)

func _confirm() -> void:
	request_close()

func _resolve_selected() -> void:
	var pending: Dictionary = hud.game.merchants.pending
	if pending.is_empty() or selected.is_empty():
		return
	var kept: Array = selected.duplicate()
	var items: Array = []
	for i: int in kept:
		items.append(pending.options[i].duplicate(true))
	if hud.game.merchants.confirm_pack(kept):
		hud.hide_tip(hud.tip_owner)
		for i: int in kept.size():
			hud.animate_purchase(items[i], cards[kept[i]])
		sync()
	else:
		# Capacity errors do not consume or reroll the backend's paid escrow.
		selected.clear()
		_update_selection()

func _discard() -> void:
	if hud.game.merchants.confirm_pack([]):
		hud.hide_tip(hud.tip_owner)
		sync()

func request_close() -> void:
	discard_question.show()
	discard_question.move_to_front()

func _animation() -> Tween:
	var tw: Tween = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_animations.append(tw)
	return tw

func _stop_animations() -> void:
	for child: Node in get_children():
		if child is AudioStreamPlayer and str(child.name).begins_with("RitualCue_"):
			child.stop()
			child.queue_free()
	for tw: Tween in _animations:
		if tw.is_valid(): tw.kill()
	_animations.clear()
