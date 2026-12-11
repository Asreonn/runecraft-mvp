extends RefCounted
## State revisions route notifications to the affected HUD surface. No recipe serialization on money/wave ticks.
const S := preload("res://ui/style.gd")
const RV := preload("res://ui/rune_view.gd")
const T := preload("res://ui/i18n.gd")
var hud
var inventory_version := -1
var armory_version := -1
var selected_body := -2
var craft_version := -1
var money_version := -1
var settings_version := -1
var tower_version := -1
var tower = null
var tower_count := -1
var wave := -1
var wave_state := ""
var sel_inv := -2
var ability := ""
var craft_affordable := false
var craft_fee := 0
var prices := {}
var shop_grade := 1
var affordable := {}
# Diagnostics count actual work, not received notifications.
var counts := {"inventory": 0, "craft": 0, "tower": 0, "shop_styles": 0}

func _init(h) -> void:
	hud = h

func needed() -> bool:
	var g = hud.game
	var t = g.selected_tower
	return (g.store.armory_version != armory_version or g.selected_body != selected_body or g.ui_money_version != money_version or g.ui_settings_version != settings_version
		or g.store.inventory_version != inventory_version or g.store.craft_version != craft_version
		or g.towers.size() != tower_count or g.wave != wave or g.wave_state != wave_state
		or hud.table.selected_ability != ability or hud.sel_inv != sel_inv or hud.shop_grade != shop_grade
		or not is_same(t, tower) or (is_instance_valid(t) and t.ui_version != tower_version))

func refresh(force := false) -> void:
	var g = hud.game
	var settings_changed: bool = force or settings_version != g.ui_settings_version
	var inv_changed: bool = force or inventory_version != g.store.inventory_version
	var craft_changed: bool = force or craft_version != g.store.craft_version
	var selection_changed: bool = force or sel_inv != hud.sel_inv
	var owned_changed: bool = force or tower_count != g.towers.size()
	var wave_changed: bool = force or wave != g.wave or wave_state != g.wave_state
	var money_changed: bool = force or money_version != g.ui_money_version
	var grade_changed: bool = force or shop_grade != hud.shop_grade
	shop_grade = hud.shop_grade
	var t = g.selected_tower
	var tv: int = t.ui_version if is_instance_valid(t) else -1
	var tower_changed: bool = force or not is_same(t, tower) or tv != tower_version
	armory_version = g.store.armory_version
	selected_body = g.selected_body
	inventory_version = g.store.inventory_version
	craft_version = g.store.craft_version
	money_version = g.ui_money_version
	settings_version = g.ui_settings_version
	tower_count = g.towers.size()
	wave = g.wave
	wave_state = g.wave_state
	sel_inv = hud.sel_inv
	tower = t
	tower_version = tv
	if craft_changed or settings_changed or ability != hud.table.selected_ability:
		counts.craft += 1
		hud.table.rebuild()
		craft_fee = g.craft_fee()
		ability = hud.table.selected_ability
		craft_affordable = g.mana >= craft_fee
	elif money_changed and craft_affordable != (g.mana >= craft_fee):
		craft_affordable = g.mana >= craft_fee
		hud.table.update_cost()
	if inv_changed and not craft_changed:
		hud.table.update_cost()
	if craft_changed or inv_changed or selection_changed or settings_changed:
		hud.craft_ui._struct_update()
	if craft_changed or inv_changed or tower_changed or owned_changed or settings_changed:
		hud.inspector.revalidate()
	if inv_changed or selection_changed or settings_changed:
		counts.inventory += 1
		var used := 0
		for i in g.INV_SIZE:
			hud.inv_slots[i].locked = not g.inv_open(i)        # AV11: the last cells stay sealed until unlocked
			var item = hud.reward_fly.displayed_item("rune", g.inventory[i], i) if hud.reward_fly != null else g.inventory[i]
			hud.inv_slots[i].set_meta("reward_pending", not is_same(item, g.inventory[i]))
			hud.inv_slots[i].set_node(item, i == hud.sel_inv)
			if item != null:
				used += 1
		hud.inv_count.text = "%d / %d" % [used, g.inventory_limit()]
		if hud.craft_ui != null and hud.craft_ui.rune_head != null:
			hud.craft_ui.rune_head.set_values(T.t("runes"), "%d / %d" % [used, g.inventory_limit()])
		var fill := float(used) / float(maxi(1, g.inventory_limit()))
		if hud.inv_bar.value != fill:
			hud.inv_bar.value = fill
			hud.inv_bar.queue_redraw()
		hud.inv_count.add_theme_color_override("font_color", S.BAD if used >= g.inventory_limit() else (S.GOLD if used >= g.inventory_limit() - 2 else S.TEXT_DIM))
		hud.shop_count.text = T.t("inventory_count", {"n": used, "max": g.inventory_limit()})
	if inv_changed or wave_changed or settings_changed or grade_changed:
		for rid in hud.shop_prices:
			var cost: int = g.castle_rune_price(rid, hud.shop_grade)
			if prices.get(rid, -1) != cost:
				prices[rid] = cost
				var price_lbl: Label = hud.shop_prices[rid]
				if price_lbl.has_meta("card"): price_lbl.get_meta("card").set_price(cost)
				else: price_lbl.text = str(cost)
				affordable.erase(rid)
	if money_changed or inv_changed or wave_changed or settings_changed:
		for rid in prices:
			var cost: int = prices[rid]
			var can_buy: bool = g.mana >= cost and g.inv_free_slots() > 0
			if settings_changed or affordable.get(rid) != can_buy:
				affordable[rid] = can_buy
				if hud.shop_slots.has(rid):
					hud.shop_slots[rid].dim = not can_buy
					hud.shop_slots[rid].locked = not can_buy
				counts.shop_styles += 1
	if tower_changed or owned_changed or settings_changed:
		counts.tower += 1
		# VN3-2b: the world strip under a selected tower (tower_ring.gd) was passive slots only — removed.
		hud.card_ui.content.visible = t != null
		hud.tower_card.visible = t != null or g.selected_camp >= 0 or is_instance_valid(g.selected_enemy)
		if t != null:
			hud.sock_slot.set_node(t.rune)
			if t.rune != null:
				hud.tower_name.text = "%s G%d" % [g.rl.rune_name(t.rune.rune), int(t.rune.grade)]
				hud.tower_name.add_theme_color_override("font_color", RV.grade_color(int(t.rune.grade)).lerp(S.TRIM_LIGHT, 0.45))
			else:
				hud.tower_name.text = T.t("empty_tower")
				hud.tower_name.add_theme_color_override("font_color", S.TRIM_LIGHT)
			hud.card_ui.refresh(t)
	preload("res://ui/hud_armory.gd").refresh(hud)
