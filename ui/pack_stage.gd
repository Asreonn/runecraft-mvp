extends Control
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
const CARD_H := 220.0            # every option card is drawn this tall (rune and body cards alike)
## card row centre (fraction of the frame height); the opened-pack picture is gone, the cards own the panel
const RISE_Y := 0.5              # legacy name kept; the card row centre is CARD_TOP + CARD_H / 2 (absolute)
const CARD_TOP := 108.0
const PAD := 48.0
const ART_Y := 0.17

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

func setup(h) -> void:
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
	_frame.add_theme_stylebox_override("panel", V8.box("hud8_tower"))
	_frame.anchor_left = 0.5; _frame.anchor_right = 0.5; _frame.anchor_top = 0.5; _frame.anchor_bottom = 0.5
	_frame.offset_left = -FRAME.x * 0.5; _frame.offset_right = FRAME.x * 0.5
	_frame.offset_top = -FRAME.y * 0.5; _frame.offset_bottom = FRAME.y * 0.5
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_frame)
	_card_row = Control.new()
	_card_row.name = "RitualCards"
	_card_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_card_row)
	title_label = S.label("", 36, V8.INK, "head")
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.anchor_left = 0.1; title_label.anchor_right = 0.9
	title_label.anchor_top = 0.0; title_label.anchor_bottom = 0.0
	title_label.offset_top = 22; title_label.offset_bottom = 66
	_frame.add_child(title_label)
	counter = S.label("", 19, V8.DIM, "bold")
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter.anchor_left = 0.1; counter.anchor_right = 0.9
	counter.anchor_top = 0.0; counter.anchor_bottom = 0.0
	counter.offset_top = 66; counter.offset_bottom = 94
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
	var ratio := 100.0 / 146.0
	var n := maxi(1, options.size())
	var max_w := 2.0 * free_half_width(hud, w)
	_card_h = clampf((max_w - 2.0 * PAD - (n - 1) * 32.0) / maxf(0.1, n * ratio), 140.0, CARD_H)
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
		set_process(false)
		if has_meta("motion_exit"):
			var echo: Control = get_meta("motion_exit").echo
			if not echo.tree_exiting.is_connected(_clear_closed_cards):
				echo.tree_exiting.connect(_clear_closed_cards, CONNECT_ONE_SHOT)
		else:
			_clear_closed_cards()
		_signature = ""
		_blank_signature = ""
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
		var back_key: String = "rune/pack__pouch__" + str(pack.quality)
		if bool(pending.get("die", false)):
			back_key = "rune/pack__die__idle"
		back.texture = V8.tex(back_key)
		back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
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
				else:
					_resolve_selected())
		else:
			card.pressed.connect(func() -> void: _select(i))
		card.mouse_entered.connect(func() -> void: hud.show_tip(hud.tip_for(item), card))
		card.mouse_exited.connect(func() -> void: hud.hide_tip(card))
		var dest: Vector2 = _destination(i)
		# Paid escrow already exists. Only a visible face is selectable; no tween delivers an item.
		preload("res://ui/rune_ui.gd").attach_button_fx(card, false)
		if Motion.reduced_motion:
			_revealed_indices[i] = true
			revealed += 1
			card.position = dest
			back.hide()
			front.show()
			fits.show()
		else:
			var rise: Tween = _animation().set_parallel(true)
			rise.tween_property(card, "position", dest, Motion.OPEN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			var flip: Tween = _animation()
			flip.tween_property(card, "scale:x", 0.0, Motion.POP * 0.5)
			flip.tween_callback(func() -> void:
				back.hide()
				front.show()
				fits.show()
				_revealed_indices[i] = true
				revealed += 1
				_update_selection()
				_reveal(card, item))
			flip.tween_property(card, "scale:x", 1.0, Motion.POP * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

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

func _fits(item: Dictionary) -> String:
	# VN3-2b: pack options are bodies; the old per-tower passive effect matching went with the passive system.
	# VN3-4: a V2 rune pack's options are runes — no tower-fit line under them.
	if item.has("rune"):
		return "%s G%d" % [hud.game.rl.rune_name(str(item.rune)), int(item.grade)]
	return T.t("v8_fits_tower")

func _reveal(card: Control, item: Dictionary) -> void:
	if Motion.reduced_motion: return
	var quality: String = CardV8.quality_of(item)
	preload("res://ui/ritual_audio_v8.gd").play(self, quality)
	var rank: int = maxi(0, ["common", "uncommon", "rare", "epic", "legendary"].find(quality))
	Fx.land(card, card.size * 0.5, CardV8.colour(quality).lightened(0.2), 90.0 + 18.0 * rank)
	if quality == "legendary":
		var rays: TextureRect = Fx.sprite(card, "vfx8_rays", card.size * 0.5, card.size * 1.8, Color(CardV8.colour(quality), 0.35))
		rays.name = "LegendaryRays"
		card.move_child(rays, 0)
		set_process(true)


func _process(dt: float) -> void:
	if not visible or Motion.reduced_motion: return
	for card: Control in cards:
		var rays: TextureRect = card.get_node_or_null("LegendaryRays")
		if rays != null: rays.rotation += dt * 0.08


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
	if selected.has(index):
		selected.erase(index)
	elif selected.size() < int(hud.game.merchants.pending.kept):
		selected.append(index)
	_update_selection()
	if selected.size() == int(hud.game.merchants.pending.kept):
		_resolve_selected()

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
	for i: int in cards.size():
		cards[i].button_pressed = selected.has(i)
		cards[i].get_node("Front").set_selected(selected.has(i))
		cards[i].disabled = not _revealed_indices.has(i) or (selected.size() >= maximum and not selected.has(i))
	# "choose N of M" is real information for a pack; for the single-result die it would be a helper line
	# about a choice that does not exist, so the summary stays empty there.
	counter.text = "" if die else T.t("v8_pack_summary", {"quality": T.t("rarity_" + str(pending.pack.quality)), "size": T.t("pack_size_" + str(pending.pack.size)), "n": maximum, "m": cards.size()})
	if die:
		keep_button.visible = not selected.is_empty()
		keep_button.text = T.t("v8_take_name", {"name": _selection_name()})
	else:
		keep_button.visible = true
		keep_button.text = T.t("v8_keep_name", {"name": _selection_name()})
	keep_button.disabled = selected.is_empty() or revealed < cards.size()
	confirm.visible = true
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
	var tw: Tween = create_tween()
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
