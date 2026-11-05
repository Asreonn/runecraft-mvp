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
var armory_version := 0
# Compatibility cursor: only the exact last delivered object can satisfy old output callers.
var last_crafted = null


func _last_crafted_index() -> int:
	if last_crafted == null:
		return -1
	for i in _inv().size():
		if is_same(_inv()[i], last_crafted):
			return i
	last_crafted = null
	return -1


func invalidate_armory() -> void:
	armory_version += 1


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
	var inv := _inv()
	for i in mini(game.inventory_limit(), inv.size()):        # locked cells never count (AV11)
		if inv[i] == null:
			n += 1
	return n


func put(node) -> bool:
	if not node is Dictionary or not node.has("rune") or Towers.is_passive(node) or Towers.is_body(node):
		return false
	if free_slots() <= 0:
		return false
	var inv := _inv()
	for i in mini(game.inventory_limit(), inv.size()):
		if inv[i] == null:
			inv[i] = node
			return _moved(true, false)
	return false


## Free usable armory cells. kind "tower" | "passive" counts that kind's own unlocked cells (AV2 / AV11: 16 + 16
## cells, the last 8 of each locked); "" keeps the old shared answer (the smaller of the two kinds' room).
func free_armory_slots(kind: String = "") -> int:
	if kind == "":
		return mini(free_armory_slots("tower"), free_armory_slots("passive"))
	var used := 0
	for x in game.armory:
		if x != null and (x.has("tower") if kind == "tower" else x.has("passive")):
			used += 1
	var reserved: int = game.merchants.reserved_slots() if game.merchants != null else 0
	var room: int = mini(int(game.armory_unlocked.get(kind, 0)), game.ARMORY_PER_KIND) - used
	return maxi(0, mini(room, game.armory.count(null)) - reserved)   # never more than the physically empty cells


static func armory_kind(item) -> String:
	return "tower" if item is Dictionary and item.has("tower") else "passive"


func put_armory(item) -> bool:
	if not (Towers.body_ok(item) or Towers.passive_ok(item)) or free_armory_slots(armory_kind(item)) < 1:
		return false
	for i in game.armory.size():
		if game.armory[i] == null:
			game.armory[i] = item
			invalidate_armory()
			return true
	return false


func swap_armory(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= game.armory.size() or b >= game.armory.size() or a == b:
		return false
	var old = game.armory[a]
	game.armory[a] = game.armory[b]
	game.armory[b] = old
	if game.selected_body == a:
		game.selected_body = b
	elif game.selected_body == b:
		game.selected_body = a
	invalidate_armory()
	return true


func combine_armory(a: int, b: int) -> bool:
	var inv: Array = game.armory
	if a == b or a < 0 or b < 0 or a >= inv.size() or b >= inv.size():
		return false
	var ra = inv[a]
	var rb = inv[b]
	if not Towers.passive_ok(ra) or not Towers.passive_ok(rb) or not Towers.same_item(ra, rb) or int(ra.tier) >= 5:
		return false
	var cost := int(Towers.data().passive_combine_mana[int(ra.tier) - 1])
	if game.mana < cost:
		game.notify(T.t("msg_combine_cost", {"n": cost}))
		return false
	game.mana -= cost
	inv[a] = {"passive": ra.passive, "tier": int(ra.tier) + 1}
	inv[b] = null
	invalidate_armory()
	return true


## Every top-level rune the player owns (inventory, craft table, outputs, towers).
func all_items() -> Array:
	var out: Array = game.unplaced_runes.duplicate()
	for x in _inv() + game.armory:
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
	if Towers.is_passive(r) or Towers.is_body(r):
		return false
	inv[idx] = t.rune
	t.set_rune(r)
	return _moved(true, false)


## Put the craft output into tower `t`. The old tower rune needs a free inventory slot, otherwise nothing changes.
func socket_output(t) -> bool:
	if t == null:
		return false
	if game.craft.output == null:
		var idx := _last_crafted_index()
		if idx < 0 or not socket(t, idx):
			return false
		last_crafted = null
		return true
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
	if Towers.is_passive(ra) or Towers.is_passive(rb) or Towers.is_body(ra) or Towers.is_body(rb):
		return false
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
		if src.get("blessed", false):
			out["blessed"] = true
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
	if Towers.is_passive(inv[idx]) or Towers.is_body(inv[idx]):
		return false
	var back := _table_items()
	if back.size() > free_slots() + 1:
		return _full()
	var r = inv[idx]
	game.craft.base = null
	game.craft.pending = {}
	if back.size() <= free_slots():
		for x in back:               # returned runes take other free slots; the source slot just empties
			put(_plain_return(x))
		inv[idx] = null
	else:
		inv[idx] = null
		for x in back:
			put(_plain_return(x))
	game.craft.base = r
	return _moved()


func can_clear_table() -> bool:
	var back := _table_items()
	return not back.is_empty() and back.size() <= free_slots()


func can_remove_pending(ability: String, i: int) -> bool:
	var lst: Array = game.craft.pending.get(ability, [])
	return i >= 0 and i < lst.size() and free_slots() > 0


## Returning a donor removes its outer selection marker; selections inside its subtree remain intact.
func _plain_return(node: Dictionary) -> Dictionary:
	var out := node.duplicate(true)
	out.erase("pick")
	return out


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
		put(_plain_return(x))
	return _moved()


## Crafting v3 (user, 2026-11-02): a new graft ALWAYS carries a pick. Legacy (pickless) nodes keep working where
## they already are (old saves), but never travel into a new graft with their all-ability export: the donor keeps
## only the picked ability's branch, and inside it every pickless graft node returns to the inventory with its
## subtree, exactly like a branch of an unpicked ability. Returns [kept donor copy, returned runes].
func pick_split(donor: Dictionary, pick: String) -> Array:
	var back := []
	var kept: Dictionary = donor.duplicate(true)
	kept["pick"] = pick
	for ab in kept.get("grafts", {}).keys():
		if ab != pick:
			back.append_array(kept.grafts[ab])
			kept.grafts.erase(ab)
	_strip_legacy(kept, back)
	return [kept, back]


func _strip_legacy(n: Dictionary, back: Array) -> void:
	for ab in n.get("grafts", {}).keys():
		var keep := []
		for c in n.grafts[ab]:
			if c is Dictionary and str(c.get("pick", "")) != "":
				_strip_legacy(c, back)
				keep.append(c)
			else:
				back.append(c)
		if keep.is_empty():
			n.grafts.erase(ab)
		else:
			n.grafts[ab] = keep


## The runes that return to the inventory when `donor` is grafted with `pick` (listed by the picker before confirm).
func pick_returns(donor: Dictionary, pick: String) -> Array:
	return pick_split(donor, pick)[1]


func pick_valid(donor: Dictionary, pick: String) -> bool:
	for a in game.spec.runes.get(str(donor.get("rune", "")), {}).get("abilities", []):
		if a.id == pick:
			return int(a.grade) <= int(donor.get("grade", 0))
	return false


## Callers without a picker (bots, dev sessions, tests): the donor's highest open ability. Players always choose.
func default_pick(donor: Dictionary) -> String:
	var best := ""
	var best_g := 0
	for a in game.spec.runes.get(str(donor.get("rune", "")), {}).get("abilities", []):
		if int(a.grade) <= int(donor.get("grade", 0)) and int(a.grade) >= best_g:
			best = str(a.id)
			best_g = int(a.grade)
	return best


func add_pending(ability: String, idx: int, pick := "") -> bool:
	var inv := _inv()
	if game.craft.base == null or idx < 0 or idx >= inv.size() or inv[idx] == null:
		return false
	var d = inv[idx]
	if Towers.is_passive(d) or Towers.is_body(d):
		game.notify(T.t("msg_graft_rejected", {"why": T.t("passive_only")}))
		return false
	if pick == "":
		pick = default_pick(d)
	if not pick_valid(d, pick):
		return false
	var split := pick_split(d, pick)
	d = split[0]
	var back: Array = split[1]
	if back.size() > free_slots() + 1:
		return _full()
	var res: Array = game.graft_check(ability, d)
	if not res[0]:
		game.notify(T.t("msg_graft_rejected", {"why": str(res[1][0]) if res[1].size() > 0 else T.t("incompatible")}))
		return false
	if not game.craft.pending.has(ability):
		game.craft.pending[ability] = []
	game.craft.pending[ability].append(d)
	inv[idx] = null
	for item in back:
		item.erase("pick")                 # back in the inventory it is a plain rune again
		put(item)
	return _moved()


func remove_pending(ability: String, i: int) -> bool:
	var lst: Array = game.craft.pending.get(ability, [])
	if i < 0 or i >= lst.size():
		return false
	if free_slots() == 0:
		return _full()
	put(_plain_return(lst[i]))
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
	put(_plain_return(lst[i]))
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
	if free_slots() == 0:
		return _full()
	var result := merged()
	game.mana -= fee
	put(result)
	last_crafted = result
	c.base = null
	c.pending = {}
	game.notify(T.t("msg_crafted"))
	return _moved(false, true) # put() revisions the inventory


func take_output() -> bool:
	if game.craft.output == null:
		return _last_crafted_index() >= 0
	if free_slots() == 0:
		return _full()
	put(game.craft.output)
	game.craft.output = null
	return _moved(false, true) # put() already revisions the inventory


## Drop the output into a specific empty inventory slot (drag & drop).
func output_to_slot(i: int) -> bool:
	var inv := _inv()
	if i < 0 or i >= inv.size():
		return false
	if game.craft.output == null:
		var idx := _last_crafted_index()
		if idx < 0:
			return false
		if inv[i] != null:
			return true
		inv[i] = inv[idx]
		inv[idx] = null
		return _moved(true, false)
	if inv[i] != null:
		return take_output()
	inv[i] = game.craft.output
	game.craft.output = null
	return _moved()


## Swap with the source slot, so equipping works even when the inventory is full.
func equip_passive(t, slot: int, idx: int) -> bool:
	if t == null or not t in game.towers or slot < 0 or slot >= t.passives.size() or idx < 0 or idx >= game.armory.size():
		return false
	if not Towers.passive_ok(game.armory[idx]):
		return false
	var item = game.armory[idx]
	game.armory[idx] = t.passives[slot]
	t.passives[slot] = item
	t.refresh_program()
	invalidate_armory()
	return true


func remove_passive(t, slot: int, idx := -1) -> bool:
	if t == null or not t in game.towers or slot < 0 or slot >= t.passives.size() or t.passives[slot] == null:
		return false
	if free_armory_slots("passive") == 0:
		game.notify(T.t("merchant_full"))
		return false
	if idx >= 0 and idx < game.armory.size() and game.armory[idx] == null:
		game.armory[idx] = t.passives[slot]
	else:
		put_armory(t.passives[slot])
	t.passives[slot] = null
	t.refresh_program()
	invalidate_armory()
	return true
