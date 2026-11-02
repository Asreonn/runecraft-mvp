extends Control
## Paid pack reveal. The backend owns unresolved packs; closing the stage requires an explicit keep-none answer.
const S := preload("res://ui/style.gd")
const UI := preload("res://ui/skin.gd")
const HW := preload("res://ui/hud_widgets.gd")
const M := preload("res://ui/merchant_skin.gd")
const T := preload("res://ui/i18n.gd")
const Towers := preload("res://scripts/towers.gd")
var hud
var cards: Array = []
var selected: Array = []
var confirm: Button
var counter: Label
var discard_question: PanelContainer
var revealed := 0
var _revealed_indices := {}
var _signature := ""
var _animations: Array[Tween] = []
var _card_row: Control
var _pack_art: Control

func setup(h) -> void:
	hud = h
	name = "PackStage"
	# already inside the HUD root here: plain set_anchors_preset would keep the zero rect
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.015, 0.03, 0.83)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_card_row = Control.new()
	_card_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card_row)
	counter = S.label("", 20, S.TEXT, "head")
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter.anchor_left = 0.1; counter.anchor_right = 0.9
	counter.anchor_top = 0.13; counter.anchor_bottom = 0.13
	counter.offset_bottom = 40
	add_child(counter)
	confirm = HW.btn(T.t("pack_discard"), "btn_bad", Vector2(200, 48), "", _confirm)
	confirm.anchor_left = 0.5; confirm.anchor_right = 0.5
	confirm.anchor_top = 0.83; confirm.anchor_bottom = 0.83
	confirm.offset_left = -100; confirm.offset_right = 100; confirm.offset_bottom = 48
	add_child(confirm)
	discard_question = PanelContainer.new()
	discard_question.add_theme_stylebox_override("panel", M.panel_box())
	discard_question.anchor_left = 0.5; discard_question.anchor_right = 0.5
	discard_question.anchor_top = 0.4; discard_question.anchor_bottom = 0.4
	discard_question.offset_left = -210; discard_question.offset_right = 210
	var question := VBoxContainer.new()
	question.add_theme_constant_override("separation", 12)
	var text := S.label(T.t("pack_discard_question"), 17)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(360, 60)
	question.add_child(text)
	question.add_child(HW.btn(T.t("pack_discard"), "btn_bad", Vector2(0, 44), "", _discard))
	question.add_child(HW.btn(T.t("pack_continue"), "btn", Vector2(0, 44), "", func(): discard_question.hide()))
	discard_question.add_child(question)
	add_child(discard_question)
	discard_question.hide()

func sync() -> void:
	var pending: Dictionary = hud.game.merchants.pending
	if pending.is_empty():
		_stop_animations()
		visible = false
		_signature = ""
		return
	var sig := var_to_str(pending)
	if sig == _signature:
		return
	_stop_animations()
	_signature = sig
	visible = true
	discard_question.hide()
	selected.clear()
	cards.clear()
	revealed = 0
	_revealed_indices.clear()
	for old in _card_row.get_children():
		old.queue_free()
	var options: Array = pending.options
	var vp := get_viewport_rect().size
	var width := minf(190.0, (vp.x - 100.0) / options.size() - 16.0)
	var height := minf(290.0, vp.y * 0.45)
	var spacing := width + 14.0
	_pack_art = TextureRect.new()
	_pack_art.texture = UI.tex("pack_back_" + str(pending.pack.quality))
	_pack_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pack_art.size = Vector2(118, 166)
	_pack_art.position = Vector2(vp.x * 0.5 - 59, vp.y * 0.52 - 83)
	_pack_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_row.add_child(_pack_art)
	var pt := _animation().set_parallel(true)
	pt.tween_property(_pack_art, "modulate:a", 0.0, 0.4).set_delay(0.2)
	pt.tween_property(_pack_art, "scale", Vector2(1.2, 1.2), 0.4)
	for i in options.size():
		var item: Dictionary = options[i]
		var card := Button.new()
		card.name = "PackOption%d" % i
		card.size = Vector2(width, height)
		card.pivot_offset = card.size * 0.5
		card.position = vp * Vector2(0.5, 0.52) - card.size * 0.5
		card.rotation = deg_to_rad((i - (options.size() - 1) * 0.5) * 8.0)
		card.toggle_mode = true
		card.disabled = true
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			card.add_theme_stylebox_override(state, UI.box("card_tower", Vector4(30, 30, 30, 30)))
		_card_row.add_child(card)
		cards.append(card)
		var front := _front(item, card.size)
		front.name = "Front"
		front.hide()
		card.add_child(front)
		var back := TextureRect.new()
		back.name = "Back"
		back.texture = UI.tex("pack_back_" + str(pending.pack.quality))
		back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		back.set_anchors_preset(Control.PRESET_FULL_RECT)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(back)
		card.pressed.connect(func(): _select(i))
		card.mouse_entered.connect(func(): hud.show_tip(hud.tip_for(item), card))
		card.mouse_exited.connect(func(): hud.hide_tip(card))
		var dest := Vector2(vp.x * 0.5 + (i - (options.size() - 1) * 0.5) * spacing - width * 0.5, vp.y * 0.49 - height * 0.5)
		var fan := _animation().set_parallel(true)
		fan.tween_property(card, "position", dest, 0.45).set_delay(i * 0.055).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fan.tween_property(card, "rotation", 0.0, 0.45).set_delay(i * 0.055)
		var flip := _animation()
		flip.tween_interval(0.5 + i * 0.22)
		flip.tween_property(card, "scale:x", 0.0, 0.11)
		flip.tween_callback(func():
			back.hide()
			front.show()
			_reveal(card, item)
			revealed += 1
			_revealed_indices[i] = true
			_update_selection())
		flip.tween_property(card, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_update_selection()

func _front(item: Dictionary, card_size: Vector2) -> Control:
	var front := Control.new()
	front.size = card_size
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var quality: String = str(item.rarity) if item.has("tower") else M.QUALITIES[clampi(int(item.tier) - 1, 0, 4)]
	var glow := HW.tex_rect("grade_g%d" % (M.QUALITIES.find(quality) + 1), card_size - Vector2(20, 20))
	glow.position = Vector2(10, 10)
	front.add_child(glow)
	var icon := HW.tex_rect("icon_cl_" + str(item.tower) if item.has("tower") else "icon_pa_" + str(item.passive), Vector2.ONE * card_size.x * 0.55)
	icon.position = Vector2(card_size.x * 0.225, card_size.y * 0.16)
	icon.modulate = M.colour(quality)
	front.add_child(icon)
	var type_label := S.label(T.t("offer_type_body" if item.has("tower") else "offer_type_passive"), 12, M.type_colour("body" if item.has("tower") else "passive"), "bold")
	type_label.name = "TypeLabel"
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.position = Vector2(10, card_size.y * 0.50)
	type_label.size = Vector2(card_size.x - 20, 20)
	front.add_child(type_label)
	var title := S.label(M.body_name(item) if item.has("tower") else T.t("passive_" + str(item.passive)), 15, S.TEXT, "head")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(12, card_size.y * 0.57)
	title.size = Vector2(card_size.x - 24, card_size.y * 0.17)
	front.add_child(title)
	var detail := S.label(M.body_stats(item) if item.has("tower") else ["I", "II", "III", "IV", "V"][clampi(int(item.tier) - 1, 0, 4)], 13, S.TEXT_DIM)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.position = Vector2(12, card_size.y * 0.73)
	detail.size = Vector2(card_size.x - 24, card_size.y * 0.25)
	front.add_child(detail)
	return front

func _reveal(card: Control, item: Dictionary) -> void:
	var quality: String = str(item.rarity) if item.has("tower") else M.QUALITIES[clampi(int(item.tier) - 1, 0, 4)]
	var burst := HW.tex_rect("vfx_burst", card.size * 1.6)
	burst.position = -card.size * 0.3
	burst.modulate = M.colour(quality)
	burst.z_index = -1
	card.add_child(burst)
	var tw := _animation()
	tw.tween_property(burst, "modulate:a", 0.0, 0.7)
	tw.tween_callback(burst.queue_free)
	if quality in ["epic", "legendary"]:
		var glow := HW.tex_rect("vfx_glow", Vector2(card.size.x * 1.2, card.size.y * 2.0))
		glow.position = Vector2(-card.size.x * 0.1, -card.size.y * 0.5)
		glow.modulate = Color(M.colour(quality), 0.65)
		glow.z_index = -1
		card.add_child(glow)
		var shake := _animation()
		for x in [5.0, -5.0, 3.0, -3.0, 0.0]:
			shake.tween_property(card, "rotation", deg_to_rad(x), 0.045)

func _select(index: int) -> void:
	if hud.game.merchants.pending.is_empty() or not _revealed_indices.has(index):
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
	var maximum := int(hud.game.merchants.pending.kept)
	for i in cards.size():
		cards[i].button_pressed = selected.has(i)
		cards[i].modulate = Color.WHITE if selected.is_empty() or selected.has(i) else Color(0.7, 0.7, 0.75)
		cards[i].disabled = not _revealed_indices.has(i) or (selected.size() >= maximum and not selected.has(i))
	counter.text = T.t("pack_choose", {"n": maximum, "selected": selected.size()})
	confirm.visible = selected.is_empty()
	confirm.disabled = revealed < cards.size()

func _confirm() -> void:
	request_close()

func _resolve_selected() -> void:
	var pending: Dictionary = hud.game.merchants.pending
	if pending.is_empty():
		return
	var kept := selected.duplicate()
	var items := []
	for i in kept:
		items.append(pending.options[i].duplicate(true))
	if hud.game.merchants.confirm_pack(kept):
		hud.hide_tip(hud.tip_owner)
		for i in kept.size():
			hud.animate_purchase(items[i], cards[kept[i]])
		sync()
	else:
		# Escrow remains owned by merchants, including on capacity failures and save/load.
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
	var tw := create_tween()
	_animations.append(tw)
	return tw

func _stop_animations() -> void:
	for tw in _animations:
		if tw.is_valid():
			tw.kill()
	_animations.clear()
