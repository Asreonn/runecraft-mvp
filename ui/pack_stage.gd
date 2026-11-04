extends Control
## Paid packs remain backend escrow until an explicit selection or confirmed keep-nothing.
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
## card row centre (fraction of the viewport height): clears the opened pack above (0.24 h + 196) by ~30 px at 1080p
const RISE_Y := 0.57

var hud
var cards: Array = []
var selected: Array = []
var confirm: Button
var keep_button: Button
var title_label: Label
var counter: Label
var discard_question: PanelContainer
var revealed: int = 0
var _revealed_indices: Dictionary = {}
var _signature: String = ""
var _animations: Array[Tween] = []
var _card_row: Control
var _pack_art: Control
var _rays: Array[Control] = []
var _viewport: Vector2 = Vector2.ZERO

func setup(h) -> void:
	hud = h
	name = "PackStage"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim: ColorRect = ColorRect.new()
	dim.name = "RitualScrim"
	dim.color = Color(V8.SCRIM, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_card_row = Control.new()
	_card_row.name = "RitualCards"
	_card_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card_row)
	title_label = S.label("", 30, V8.INK, "head")
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.anchor_left = 0.1; title_label.anchor_right = 0.9
	title_label.anchor_top = 0.12; title_label.anchor_bottom = 0.12
	title_label.offset_bottom = 44
	add_child(title_label)
	counter = S.label("", 16, V8.DIM, "bold")
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter.anchor_left = 0.1; counter.anchor_right = 0.9
	counter.anchor_top = 0.18; counter.anchor_bottom = 0.18
	counter.offset_bottom = 30
	add_child(counter)
	keep_button = HW.btn("", "btn_gold", Vector2(300, 48), "", _resolve_selected)
	V8.skin_button(keep_button, "gold")
	keep_button.anchor_left = 0.5; keep_button.anchor_right = 0.5
	keep_button.anchor_top = 0.83; keep_button.anchor_bottom = 0.83
	keep_button.offset_left = -310; keep_button.offset_right = -10; keep_button.offset_bottom = 48
	add_child(keep_button)
	confirm = HW.btn(T.t("pack_discard"), "btn", Vector2(220, 48), "", _confirm)
	V8.skin_button(confirm)
	confirm.anchor_left = 0.5; confirm.anchor_right = 0.5
	confirm.anchor_top = 0.83; confirm.anchor_bottom = 0.83
	confirm.offset_left = 10; confirm.offset_right = 230; confirm.offset_bottom = 48
	add_child(confirm)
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
	add_child(discard_question)
	discard_question.hide()

func sync() -> void:
	var pending: Dictionary = hud.game.merchants.pending
	if pending.is_empty():
		_stop_animations()
		visible = false
		_signature = ""
		return
	var sig: String = var_to_str(pending)
	if sig == _signature:
		return
	_stop_animations()
	_signature = sig
	visible = true
	discard_question.hide()
	selected.clear()
	cards.clear()
	_rays.clear()
	revealed = 0
	_revealed_indices.clear()
	for old: Node in _card_row.get_children():
		_card_row.remove_child(old)
		old.queue_free()
	var options: Array = pending.options
	_viewport = hud.ui_rect().size
	var pack: Dictionary = pending.pack
	title_label.text = T.t("v8_pack_title", {"kind": T.t("pack_kind_" + str(pack.kind))})
	_pack_art = CardV8.new()
	_pack_art.name = "OpenedPack"
	var opened_pack: Dictionary = pack.duplicate(true)
	var counts: Dictionary = Packs.data().sizes[pack.size]
	opened_pack.shown = int(counts.shown)
	opened_pack.kept = int(counts.kept)
	_pack_art.setup(opened_pack, 0, "stones", false)
	_pack_art.position = Vector2(_viewport.x * 0.5 - 64.5, _viewport.y * 0.25)
	_card_row.add_child(_pack_art)
	# A crack is the single permitted procedural seal detail; the tablet itself is Penpot art.
	var crack: Line2D = Line2D.new()
	crack.name = "BrokenSeal"
	crack.width = 2.0
	crack.default_color = V8.WELL
	crack.points = PackedVector2Array([Vector2(61, 92), Vector2(67, 99), Vector2(61, 105), Vector2(68, 112)])
	crack.modulate.a = 0.0
	_pack_art.add_child(crack)
	_animation().tween_property(crack, "modulate:a", 1.0, 0.3)
	var pack_motion: Tween = _animation().set_parallel(true)
	pack_motion.tween_property(_pack_art, "position:y", _viewport.y * 0.24, 0.3)
	pack_motion.tween_property(_pack_art, "modulate:a", 0.5, 0.3).set_delay(0.3)
	for i: int in options.size():
		var item: Dictionary = options[i]
		var card: Button = Button.new()
		card.name = "PackOption%d" % i
		var front: Control = CardV8.new()
		front.name = "Front"
		front.setup(item, 0, "stones", false)
		card.size = front.base_size * 1.3
		card.pivot_offset = card.size * 0.5
		card.position = _viewport * Vector2(0.5, RISE_Y) - card.size * 0.5
		card.toggle_mode = true
		card.disabled = true
		card.set_meta("card_scale", 1.3)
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
		back.texture = V8.tex("pack13_" + str(pack.quality))
		back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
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
		card.pressed.connect(func() -> void: _select(i))
		card.mouse_entered.connect(func() -> void: hud.show_tip(hud.tip_for(item), card))
		card.mouse_exited.connect(func() -> void: hud.hide_tip(card))
		var dest: Vector2 = _destination(i)
		var rise: Tween = _animation().set_parallel(true)
		rise.tween_property(card, "position", dest, 0.35).set_delay(0.3 + i * 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var flip: Tween = _animation()
		flip.tween_interval(0.65 + i * 0.12)
		flip.tween_property(card, "scale:x", 0.0, 0.09)
		flip.tween_callback(func() -> void:
			back.hide()
			front.show()
			fits.show()
			_reveal(card, item)
			revealed += 1
			_revealed_indices[i] = true
			_update_selection())
		flip.tween_property(card, "scale:x", 1.0, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_update_selection()

func _destination(index: int) -> Vector2:
	var extent: float = 0.0
	for card: Control in cards:
		extent += card.size.x
	# All options in a pack have one silhouette; avoid depending on construction order.
	var width: float = cards[index].size.x
	var count: int = hud.game.merchants.pending.options.size()
	extent = count * width + (count - 1) * 44.0
	return Vector2((_viewport.x - extent) * 0.5 + index * (width + 44.0), _viewport.y * RISE_Y - cards[index].size.y * 0.5)

func _fits(item: Dictionary) -> String:
	if item.has("tower"):
		return T.t("v8_fits_tower")
	var names: Array[String] = []
	for tower: Variant in hud.game.towers:
		if is_instance_valid(tower) and Towers.has_effect(tower.compiled, item):
			var tower_name: String = T.t("class_" + str(tower.tower_class))
			if tower.rune != null:
				tower_name = hud.game.rl.rune_name(tower.rune.rune) + " G%d" % int(tower.rune.grade)
			if not names.has(tower_name): names.append(tower_name)
	return T.t("v8_fits", {"names": ", ".join(names)}) if not names.is_empty() else T.t("v8_fits_none")

func _reveal(card: Control, item: Dictionary) -> void:
	var quality: String = CardV8.quality_of(item)
	preload("res://ui/ritual_audio_v8.gd").play(self, quality)
	# Every flip lands with a short light in its quality colour; stronger qualities add more, never a lasting glow
	# (only the legendary rays stay, slowly turning, while the ritual is open).
	var rank: int = maxi(0, ["common", "uncommon", "rare", "epic", "legendary"].find(quality))
	var col: Color = CardV8.colour(quality)
	var mid: Vector2 = card.size * 0.5
	Fx.land(card, mid, col.lightened(0.2), 110.0 + 26.0 * rank)
	if rank >= 3:
		var aura := Fx.sprite(card, "vfx_glow", mid, card.size * 1.9, Color(col, 0.0))
		aura.z_index = -1
		var swell: Tween = _animation()
		swell.tween_property(aura, "modulate:a", 0.55, 0.18)
		swell.tween_property(aura, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		swell.tween_callback(aura.queue_free)
	if rank >= 1:
		for n: int in 4 + rank * 3:
			var dir := Vector2.from_angle(TAU * n / float(4 + rank * 3) + randf_range(-0.2, 0.2))
			var start: Vector2 = mid + dir * 30.0
			var spark := Fx.sprite(card, "vfx8_spark", start, Vector2.ONE * randf_range(9.0, 15.0), col.lightened(0.35))
			var dust: Tween = _animation().set_parallel(true)
			dust.tween_property(spark, "position", start + dir * randf_range(60.0, 70.0 + 18.0 * rank) - spark.size * 0.5, 0.55).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			dust.tween_property(spark, "rotation", randf_range(-2.0, 2.0), 0.55)
			dust.tween_property(spark, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			dust.chain().tween_callback(spark.queue_free)
	if quality != "legendary":
		return
	var rays := Fx.sprite(card, "vfx8_rays", mid, Vector2(512, 512), Color(col.lightened(0.25), 0.0))
	rays.name = "LegendaryRays"
	rays.z_index = -1
	_rays.append(rays)
	_animation().tween_property(rays, "modulate:a", 0.8, 0.35)
	var beam := Fx.sprite(card, "vfx_loot_beam", mid + Vector2(0, -60), Vector2(90, 360), Color(col, 0.0))
	beam.z_index = -1
	var rise: Tween = _animation()
	rise.tween_property(beam, "modulate:a", 0.5, 0.15)
	rise.tween_property(beam, "modulate:a", 0.0, 0.8)
	rise.tween_callback(beam.queue_free)
	var tremble: Tween = _animation()
	for x: float in [2.0, -2.0, 1.0, -1.0, 0.0]:
		tremble.tween_property(card, "rotation", deg_to_rad(x), 0.04)

func _process(dt: float) -> void:
	if not visible:
		return
	for rays: Control in _rays:
		if is_instance_valid(rays): rays.rotation += TAU * dt / 120.0
	var vp: Vector2 = hud.ui_rect().size
	if vp != _viewport and not hud.game.merchants.pending.is_empty():
		_viewport = vp
		for i: int in cards.size():
			cards[i].position = _destination(i)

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
	for i: int in cards.size():
		cards[i].button_pressed = selected.has(i)
		cards[i].get_node("Front").set_selected(selected.has(i))
		cards[i].disabled = not _revealed_indices.has(i) or (selected.size() >= maximum and not selected.has(i))
	counter.text = T.t("v8_pack_summary", {"quality": T.t("rarity_" + str(pending.pack.quality)), "size": T.t("pack_size_" + str(pending.pack.size)), "n": maximum, "m": cards.size()})
	keep_button.text = T.t("v8_keep_name", {"name": _selection_name()})
	keep_button.disabled = selected.is_empty() or revealed < cards.size()
	confirm.visible = true
	confirm.disabled = revealed < cards.size()

func _selection_name() -> String:
	var names: Array[String] = []
	for index: int in selected:
		var item: Dictionary = hud.game.merchants.pending.options[index]
		names.append(T.t("class_" + str(item.tower)) if item.has("tower") else T.t("passive_" + str(item.passive)))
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
