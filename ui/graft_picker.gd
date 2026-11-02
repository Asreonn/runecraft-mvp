extends ConfirmationDialog
## Modal ability selection. All skin pieces are existing Penpot exports.
const UISkin := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")
const S := preload("res://ui/style.gd")
var game
var ability := ""
var inventory_index := -1
var donor: Dictionary
var host: Dictionary
var selected_pick := ""
var rows: Array = []
var details: Label
var choices: VBoxContainer

func _init(g) -> void:
	game = g
	title = T.t("pick_title")
	ok_button_text = T.t("pick_confirm")
	cancel_button_text = T.t("pick_cancel")
	add_theme_stylebox_override("panel", UISkin.box("card_tower"))
	confirmed.connect(_confirm_pick)
	canceled.connect(func(): selected_pick = "")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(380, 260)
	add_child(scroll)
	choices = VBoxContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(choices)
	UISkin.button(get_ok_button(), "btn_gold")
	UISkin.button(get_cancel_button())

func open_for(slot: String, idx: int) -> bool:
	if game.craft.base == null or idx < 0 or idx >= game.inventory.size():
		return false
	if game.inventory[idx] == null or game.inventory[idx].has("passive"):
		return false
	var host_open := false
	for a in game.spec.runes[game.craft.base.rune].abilities:
		if a.id == slot and int(a.grade) <= int(game.craft.base.grade):
			host_open = true
	if not host_open:
		return false
	ability = slot
	inventory_index = idx
	donor = game.inventory[idx]
	host = game.craft.base
	selected_pick = ""
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	rows.clear()
	for a in game.spec.runes[donor.rune].abilities:
		var button := Button.new()
		UISkin.button(button)
		button.text = game.rl.ability_name(donor.rune, a.id)
		button.disabled = int(a.grade) > int(donor.grade)
		if button.disabled:
			button.text += " · " + T.t("pick_locked", {"g": a.grade})
		button.pressed.connect(select_pick.bind(str(a.id)))
		var row := HBoxContainer.new()
		var grade_slot = preload("res://ui/slot.gd").new(game, "picker", -1, Vector2(36, 36))
		grade_slot.set_node(donor)
		grade_slot.locked = button.disabled
		grade_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(grade_slot)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
		choices.add_child(row)
		if not button.disabled:
			button.tooltip_text = _preview_text(str(a.id))
		rows.append({"ability": a.id, "button": button})
	details = S.label("", 13, S.TEXT_DIM)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.custom_minimum_size.x = 360
	choices.add_child(details)
	get_ok_button().disabled = true
	popup_centered(Vector2i(420, 440))
	for row in rows:
		if not row.button.disabled:
			row.button.grab_focus()
			break
	return true

func select_pick(pick: String) -> void:
	if not game.store.pick_valid(donor, pick):
		return
	selected_pick = pick
	for row in rows:
		row.button.modulate = Color(1.0, 0.9, 0.65) if row.ability == pick else Color.WHITE
	details.text = _preview_text(pick)
	var back: Array = game.store.pick_returns(donor, pick)
	var full: bool = back.size() > game.store.free_slots() + 1
	if full:
		details.text += "\n" + T.t("msg_inv_full")
	get_ok_button().disabled = full
	if not full:
		get_ok_button().grab_focus()

func _preview_text(pick: String) -> String:
	var picked: Dictionary = donor.duplicate(true)
	picked["pick"] = pick
	for ab in picked.grafts.keys():
		if ab != pick:
			picked.grafts.erase(ab)
	var carrier := ""
	for a in game.spec.runes[host.rune].abilities:
		if a.id == ability:
			carrier = str(a.carrier)
	var lines := [game.rl.slot_trigger(host.rune, ability), game.rl.picked_export_preview(donor, pick, carrier)]
	var back: Array = game.store.pick_returns(donor, pick)
	if not back.is_empty():
		var names := []
		for n in back:
			names.append(game.rl.node_label(n))
		lines.append(T.t("pick_returns", {"list": ", ".join(names)}))
	var n: int = game.rl.node_size(game.store.merged()) if not game.craft.pending.is_empty() else game.rl.node_size(host)
	lines.append(T.t("pick_fee", {"n": roundi(game.rl.graft_fee(n + game.rl.node_size(picked)))}))
	return "\n".join(lines)

func _confirm_pick() -> void:
	# Reject stale dialogs (inventory/base may have changed through another input path).
	if selected_pick == "" or inventory_index < 0 or inventory_index >= game.inventory.size() or not is_same(game.craft.base, host) or not is_same(game.inventory[inventory_index], donor):
		return
	game.craft_add(ability, inventory_index, selected_pick)
