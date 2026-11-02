extends RefCounted
const Towers := preload("res://scripts/towers.gd")
const T := preload("res://ui/i18n.gd")
## Every operation that moves runes between the inventory, the craft table and towers.
## Rule: an operation either completes or changes nothing — runes are never lost or duplicated
## (a full inventory makes the operation fail with a message instead of dropping a rune).
## Items are rune node Dictionaries {rune, grade, grafts: {ability_id: [node...]}}.

var game
# Monotonic UI revisions. Only successful mutations invalidate their consumers.
var inventory_version := 0
var craft_version := 0


func invalidate(inventory_changed := true, craft_changed := true) -> void:
	if inventory_changed:
		inventory_version += 1
	if craft_changed:
		craft_version += 1


func _moved(inventory_changed := true, craft_changed := true) -> bool:
	invalidate(inventory_changed, craft_changed)
	return true


func swap_inventory(a: int, b: int) -> void:
	var old = _inv()[a]
	_inv()[a] = _inv()[b]
	_inv()[b] = old
	invalidate(true, false)


func _init(g) -> void:
	game = g


func _inv() -> Array:
	return game.inventory


func free_slots() -> int:
	var n := 0
	for x in _inv():
		if x == null:
			n += 1
	return n


func put(node) -> bool:
	var inv := _inv()
	for i in inv.size():
		if inv[i] == null:
			inv[i] = node
			return _moved(true, false)
	return false


## Every top-level rune the player owns (inventory, craft table, outputs, towers).
func all_items() -> Array:
	var out: Array = game.unplaced_runes.duplicate()
	for x in _inv():
		if x != null:
			out.append(x)
	var c: Dictionary = game.craft
	if c.base != null:
		out.append(c.base)
	for ab in c.pending:
		out.append_array(c.pending[ab])
	if c.output != null:
		out.append(c.output)
	for t in game.towers:
		for p in t.passives:
			if p != null:
				out.append(p)
		if t.rune != null:
			out.append(t.rune)
	return out


func _full() -> bool:
	game.notify(T.t("msg_inv_full"))
	return false


# ------------------------------------------------------------------ towers

## Put inventory rune `idx` into tower `t`; the tower's old rune takes the freed slot (always safe).
func socket(t, idx: int) -> bool:
	var inv := _inv()
	if t == null or idx < 0 or idx >= inv.size() or inv[idx] == null:
		return false
	var r = inv[idx]
	if Towers.is_passive(r):
		return false
	inv[idx] = t.rune
	t.set_rune(r)
	return _moved(true, false)


## Put the craft output into tower `t`. The old tower rune needs a free inventory slot, otherwise nothing changes.
func socket_output(t) -> bool:
	if t == null or game.craft.output == null:
		return false
	var old = t.rune
	if old != null and free_slots() == 0:
		return _full()
	t.set_rune(game.craft.output)
	game.craft.output = null
	if old != null:
		put(old)
	return _moved(false, true) # put() already revisions the inventory if a rune came back


func unsocket(t) -> bool:
	if t == null or t.rune == null:
		return false
	if free_slots() == 0:
		return _full()
	put(t.rune)
	t.set_rune(null)
	return true # put() revisions the inventory; set_rune() revisions the tower


# ------------------------------------------------------------------ combine

func combine(a: int, b: int) -> bool:
	var inv := _inv()
	if a == b or a < 0 or b < 0 or a >= inv.size() or b >= inv.size():
		return false
	var ra = inv[a]
	var rb = inv[b]
	if ra == null or rb == null:
		return false
	if not Towers.same_item(ra, rb):
		game.notify(T.t("msg_combine_same"))
		return false
	if Towers.is_passive(ra):
		var tier := int(ra.tier)
		if tier >= 5:
			return false
		var cost := int(Towers.data().passive_combine_mana[tier - 1])
		if game.mana < cost:
			game.notify(T.t("msg_combine_cost", {"n": cost}))
			return false
		game.mana -= cost
		inv[a] = {"passive": ra.passive, "tier": tier + 1}
		inv[b] = null
		return _moved(true, false)
	if int(ra.grade) >= 5:
		game.notify(T.t("drop_max_grade"))
		return false
	var fee: int = game.combine_fee(int(ra.grade))
	if game.mana < fee:
		game.notify(T.t("msg_combine_cost", {"n": fee}))
		return false
	game.mana -= fee
	var out := {"rune": ra.rune, "grade": int(ra.grade) + 1, "grafts": {}}
	for src in [ra, rb]:
		for ab in src.grafts:
			if not out.grafts.has(ab):
				out.grafts[ab] = []
			out.grafts[ab] += src.grafts[ab]
	inv[a] = out
	inv[b] = null
	game.notify(T.t("msg_forged", {"rune": game.rl.rune_name(out.rune), "g": out.grade}))
	return _moved(true, false)


# ------------------------------------------------------------------ craft table

func _table_items() -> Array:
	var out := []
	var c: Dictionary = game.craft
	if c.base != null:
		out.append(c.base)
	for ab in c.pending:
		out.append_array(c.pending[ab])
	return out


## Move inventory rune `idx` to the centre of the table. A previous base and its pending donors go back to the
## inventory; if they do not fit (counting the slot freed by the new base), nothing changes.
func set_base(idx: int) -> bool:
	var inv := _inv()
	if idx < 0 or idx >= inv.size() or inv[idx] == null:
		return false
	if Towers.is_passive(inv[idx]):
		return false
	var back := _table_items()
	if back.size() > free_slots() + 1:
		return _full()
	var r = inv[idx]
	game.craft.base = null
	game.craft.pending = {}
	if back.size() <= free_slots():
		for x in back:               # returned runes take other free slots; the source slot just empties
			put(x)
		inv[idx] = null
	else:
		inv[idx] = null
		for x in back:
			put(x)
	game.craft.base = r
	return _moved()


## Return the base and every pending donor to the inventory (all or nothing).
func clear_table() -> bool:
	var back := _table_items()
	if back.is_empty():
		return false
	if back.size() > free_slots():
		return _full()
	game.craft.base = null
	game.craft.pending = {}
	for x in back:
		put(x)
	return _moved()


func add_pending(ability: String, idx: int) -> bool:
	var inv := _inv()
	if game.craft.base == null or idx < 0 or idx >= inv.size() or inv[idx] == null:
		return false
	var d = inv[idx]
	var res: Array = game.graft_check(ability, d)
	if not res[0]:
		game.notify(T.t("msg_graft_rejected", {"why": str(res[1][0]) if res[1].size() > 0 else T.t("incompatible")}))
		return false
	if not game.craft.pending.has(ability):
		game.craft.pending[ability] = []
	game.craft.pending[ability].append(d)
	inv[idx] = null
	return _moved()


func remove_pending(ability: String, i: int) -> bool:
	var lst: Array = game.craft.pending.get(ability, [])
	if i < 0 or i >= lst.size():
		return false
	if free_slots() == 0:
		return _full()
	put(lst[i])
	lst.remove_at(i)
	if lst.is_empty():
		game.craft.pending.erase(ability)
	return _moved(false, true) # put() already revisions the inventory


## Ungraft: the donor (with its own sub-grafts) returns to the inventory; the fee paid for it is lost.
func ungraft(ability: String, i: int) -> bool:
	var b = game.craft.base
	if b == null:
		return false
	var lst: Array = b.grafts.get(ability, [])
	if i < 0 or i >= lst.size():
		return false
	if free_slots() == 0:
		return _full()
	put(lst[i])
	lst.remove_at(i)
	if lst.is_empty():
		b.grafts.erase(ability)
	game.notify(T.t("msg_ungrafted"))
	return _moved(false, true) # put() already revisions the inventory


func merged() -> Dictionary:
	var out: Dictionary = game.craft.base.duplicate(true)
	for ab in game.craft.pending:
		if not out.grafts.has(ab):
			out.grafts[ab] = []
		for d in game.craft.pending[ab]:
			out.grafts[ab].append(d.duplicate(true))
	return out


func craft() -> bool:
	var c: Dictionary = game.craft
	if c.base == null or c.pending.is_empty():
		game.notify(T.t("status_need_graft"))
		return false
	if c.output != null:
		game.notify(T.t("status_take_output"))
		return false
	var fee: int = game.craft_fee()
	if game.mana < fee:
		game.notify(T.t("status_need_mana", {"n": fee}))
		return false
	game.mana -= fee
	c.output = merged()
	c.base = null
	c.pending = {}
	game.notify(T.t("msg_crafted"))
	return _moved(false, true)


func take_output() -> bool:
	if game.craft.output == null:
		return false
	if free_slots() == 0:
		return _full()
	put(game.craft.output)
	game.craft.output = null
	return _moved(false, true) # put() already revisions the inventory


## Drop the output into a specific empty inventory slot (drag & drop).
func output_to_slot(i: int) -> bool:
	var inv := _inv()
	if game.craft.output == null or i < 0 or i >= inv.size():
		return false
	if inv[i] != null:
		return take_output()
	inv[i] = game.craft.output
	game.craft.output = null
	return _moved()


## Swap with the source slot, so equipping works even when the inventory is full.
func equip_passive(t, slot: int, idx: int) -> bool:
	if t == null or not t in game.towers or slot < 0 or slot >= t.passives.size() or idx < 0 or idx >= _inv().size():
		return false
	if not Towers.passive_ok(_inv()[idx]):
		return false
	var item = _inv()[idx]
	_inv()[idx] = t.passives[slot]
	t.passives[slot] = item
	t.refresh_program()
	return _moved(true, false)


func remove_passive(t, slot: int, idx := -1) -> bool:
	if t == null or not t in game.towers or slot < 0 or slot >= t.passives.size() or t.passives[slot] == null:
		return false
	if free_slots() == 0:
		return _full()
	if idx >= 0 and idx < _inv().size() and _inv()[idx] == null:
		_inv()[idx] = t.passives[slot]
	else:
		put(t.passives[slot])
	t.passives[slot] = null
	t.refresh_program()
	return _moved(true, false)
