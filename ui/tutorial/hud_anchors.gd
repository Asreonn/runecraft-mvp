extends RefCounted
## Stable teaching locations backed by the HUD's actual controls, including stateful targets.
static func rect(h, id: String) -> Rect2:
	var item: Control
	match id:
		"castle_hp": item = h.castle_bar.bar if is_instance_valid(h.castle_bar) and h.castle_bar.get("bar") != null else h.castle_bar
		"resources": item = h.status.resources_plaque
		"mana": item = h.counters.mana[0].get_parent()
		"stones": item = h.status.stone_well
		"wave_start": item = h.start_btn
		"wave_band": item = h.status.wave_plaque
		"next_wave_preview", "champion":
			# roads_v1: the next-wave direction chips (children placed by hand; the parent has no size). The legacy
			# mix / boss pip are used only when they are visible (review 2026-12-02).
			var legacy: Control = h.next_mix if id == "next_wave_preview" else h.status.boss_pip
			if is_instance_valid(legacy) and legacy.is_visible_in_tree() and legacy.get_global_rect().has_area():
				return legacy.get_global_rect()
			return _children_rect(h.status.get("front_chips"))
		"shop_body": item = h.tower_shop_slots.get("sentinel")
		"shop_rune": item = h.shop_slots.get("fire")
		"tower_socket": item = h.sock_slot
		"craft_host": item = h.table.base_slot
		"craft_donor":
			for row: Dictionary in h.table.ab_slots:
				if not row.locked and str(row.ability.id) == "burn":
					item = row.slot
					break
		"craft_confirm": item = h.table.craft_btn
		"camp_inspector": item = h.camp_inspector
		"bottom_left": item = h.tower_card if h.tower_card.visible else h.damage_panel
		"right_panel": item = h.right_panel
		"narrator":
			if h.game.tutorial != null and is_instance_valid(h.game.tutorial.coach):
				item = h.game.tutorial.coach.narrator
		"combine":
			var slots := Rect2()
			for i in h.inv_slots.size():
				if h.game.runlog.recipe(h.game.inventory[i]) == "fire1":
					var cell := rect(h, "inventory_slot:" + str(i))
					if cell.has_area(): slots = slots.merge(cell) if slots.has_area() else cell
			return slots
		"graft":
			if h.game.craft.base == null: return rect(h, "craft_host")
			if h.game.craft.pending.is_empty(): return rect(h, "craft_donor")
			return rect(h, "craft_confirm")
		_:
			if id.begins_with("inventory_slot:"):
				var i := int(id.get_slice(":", 1))
				if i >= 0 and i < h.inv_slots.size(): item = h.inv_slots[i]
	return item.get_global_rect() if is_instance_valid(item) and item.is_visible_in_tree() else Rect2()


static func _children_rect(parent) -> Rect2:
	var out := Rect2()
	if not is_instance_valid(parent) or not parent.is_visible_in_tree():
		return out
	for c in parent.get_children():
		if c is Control and c.is_visible_in_tree() and c.get_global_rect().has_area():
			out = out.merge(c.get_global_rect()) if out.has_area() else c.get_global_rect()
	return out
