extends RefCounted
const Towers := preload("res://scripts/towers.gd")
const RuneModes := preload("res://scripts/rune_modes.gd")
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
	if game.has_method("guide_gate") and not game.guide_gate("swap_inventory"): return
	var inv := _inv()
	if a == b or a < 0 or a >= inv.size() or b < 0 or b >= inv.size() or not game.inv_open(a):
		return
	var old = inv[a]
	var return_to := b
	if old != null and not game.inv_open(b):
		return_to = game.first_free_inv()
		if return_to < 0:
			_full()
			return
	inv[a] = inv[b]
	inv[b] = null
	inv[return_to] = old
	invalidate(true, false)


func _init(g) -> void:
	game = g


func _inv() -> Array:
	return game.inventory


func _vacancies(source := -1) -> Array[int]:
	var slots: Array[int] = []
	var inv := _inv()
	for i in mini(game.inventory_limit(), inv.size()):
		if inv[i] == null and i != source:
			slots.append(i)
	if source >= 0 and source < inv.size() and inv[source] != null and game.inv_open(source):
		slots.append(source)
	return slots


func free_slots(source := -1) -> int:
	return _vacancies(source).size()


func _is_rune(node) -> bool:
	return node is Dictionary and node.has("rune") and not node.has("tower") and not node.has("passive")


func _can_return(items: Array, slots: Array[int]) -> bool:
	return items.size() <= slots.size() and items.all(_is_rune)


func _return_runes(items: Array, slots: Array[int]) -> void:
	for i in items.size():
		_inv()[slots[i]] = _plain_return(items[i])


func put(node) -> bool:
	if not _is_rune(node):
		return false
	var i: int = game.first_free_inv()
	if i < 0:
		return false
	_inv()[i] = node
	return _moved(true, false)


## Free usable armory cells (bodies only, VN3-2b: the per-kind split lost its second kind with the passive
## system; `kind` stays for call compatibility and counts body items).
func free_armory_slots(_kind: String = "") -> int:
	var used := 0
	for x in game.armory:
		if x != null and x.has("tower"):
			used += 1
	var reserved: int = game.merchants.reserved_slots() if game.merchants != null else 0
	var room: int = game.armory_limit("tower") - used
	return maxi(0, mini(room, game.armory.count(null)) - reserved)   # never more than the physically empty cells


func put_armory(item) -> bool:
	# VN3-2b: the armory holds body items only; pre-v12 passives are refunded by the save migration, never stored.
	if not Towers.body_ok(item) or free_armory_slots() < 1:
		return false
	for i in game.armory.size():
		if game.armory[i] == null:
			game.armory[i] = item
			invalidate_armory()
			return true
	return false


func swap_armory(a: int, b: int) -> bool:
	if game.has_method("guide_gate") and not game.guide_gate("swap_armory"): return false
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


func armory_combine_match(target, donor) -> bool:
	if not Towers.is_v2_body(target) or not Towers.is_v2_body(donor):
		return false
	return int(target.grade) == int(donor.grade) and (
		str(target.tower) == str(donor.tower) or (game.artifacts != null and game.artifacts.has("N15")))


func body_combine_fee(grade: int) -> int:
	if not preload("res://scripts/run_v3.gd").active(game):
		return 0
	var base := float(int(game.spec.economy.combine.fee_mana_per_target_grade_minus_1) * grade)
	return roundi(base * preload("res://scripts/v3_artifacts.gd").body_combine_fee_mult(game))


func combine_armory(a: int, b: int) -> bool:
	if game.has_method("gate") and not game.gate("combine_armory"):
		return false
	var inv: Array = game.armory
	if a == b or a < 0 or b < 0 or a >= inv.size() or b >= inv.size():
		return false
	var ra = inv[a]
	var rb = inv[b]
	# Ancient Foundation also accepts different body types. Slot `a` always survives.
	if not Towers.v2_body_ok(ra) or not Towers.v2_body_ok(rb) or not armory_combine_match(ra, rb) or int(ra.grade) >= 5:
		return false
	if game.unlocks != null and int(ra.grade) >= game.unlocks.body_grade_cap():
		game.notify_key("grade_locked", T.t("grade_locked", {"g": int(ra.grade) + 1}))      # F4: Grace DT10/DT11
		return false
	var bfee := body_combine_fee(int(ra.grade))
	if bfee > 0:
		if game.mana < bfee:
			game.notify_key("msg_combine_cost", T.t("msg_combine_cost", {"n": bfee}))
			return false
		game.mana -= bfee
	inv[a] = {"tower": ra.tower, "grade": int(ra.grade) + 1}
	if ra.has("support_mode"):
		inv[a]["support_mode"] = ra.support_mode
	if ra.has("paid") or rb.has("paid"):
		inv[a]["paid"] = int(ra.get("paid", 0)) + int(rb.get("paid", 0))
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
	if c.get("root_replacement") != null:
		out.append(c.root_replacement)
	for ab in c.pending:
		out.append_array(c.pending[ab])
	if c.output != null:
		out.append(c.output)
	for t in game.towers:
		if t.rune != null:
			out.append(t.rune)
	return out


func _full() -> bool:
	game.notify_key("msg_inv_full", T.t("msg_inv_full"))
	return false


# ------------------------------------------------------------------ towers

## Put inventory rune `idx` into tower `t`. A sealed source cannot receive the old rune.
func socket(t, idx: int) -> bool:
	if game.has_method("gate") and not game.gate("socket"):
		return false
	var inv := _inv()
	if t == null or idx < 0 or idx >= inv.size() or not _is_rune(inv[idx]):
		return false
	var old = t.inventory_rune()
	var target := idx
	if old != null and not game.inv_open(idx):
		target = game.first_free_inv()
		if target < 0:
			return _full()
	var r = inv[idx]
	inv[idx] = null
	inv[target] = old
	t.set_rune(r)
	return _moved(true, false)


## Put the craft output into tower `t`. The old tower rune needs a free inventory slot, otherwise nothing changes.
func socket_output(t) -> bool:
	if game.has_method("gate") and not game.gate("socket_output"):
		return false
	if t == null:
		return false
	if game.craft.output == null:
		var idx := _last_crafted_index()
		if idx < 0 or not socket(t, idx):
			return false
		last_crafted = null
		return true
	var old = t.inventory_rune()
	if not _is_rune(game.craft.output):
		return false
	if old != null and not put(old):
		return _full()
	t.set_rune(game.craft.output)
	game.craft.output = null
	return _moved(false, true) # put() already revisions the inventory if a rune came back


func unsocket(t) -> bool:
	if game.has_method("gate") and not game.gate("unsocket"):
		return false
	if t == null or t.rune == null:
		return false
	if not put(t.inventory_rune()):
		return _full()
	t.set_rune(null)
	return true # put() revisions the inventory; set_rune() revisions the tower


# ------------------------------------------------------------------ combine

func combine(a: int, b: int) -> bool:
	if game.has_method("gate") and not game.gate("combine"):
		return false
	var inv := _inv()
	if a == b or a < 0 or b < 0 or a >= inv.size() or b >= inv.size():
		return false
	var ra = inv[a]
	var rb = inv[b]
	if ra == null or rb == null:
		return false
	if not Towers.same_item(ra, rb):
		game.notify_key("msg_combine_same", T.t("msg_combine_same"))
		return false
	if Towers.is_body(ra) or Towers.is_body(rb):
		return false
	if int(ra.grade) >= 5:
		game.notify_key("drop_max_grade", T.t("drop_max_grade"))
		return false
	if game.unlocks != null and int(ra.grade) >= game.unlocks.rune_grade_cap():
		game.notify_key("grade_locked", T.t("grade_locked", {"g": int(ra.grade) + 1}))      # F4: Grace DR13/DR14
		return false
	if ra.get("root_replacement") != null and rb.get("root_replacement") != null:
		game.notify_key("msg_combine_same", T.t("msg_combine_same"))
		return false
	var out := _merged(ra, rb)
	if not graft_slots_open(out, out.grafts):
		return _inactive_graft()
	var fee: int = game.combine_fee(int(ra.grade))
	if game.mana < fee:
		game.notify_key("msg_combine_cost", T.t("msg_combine_cost", {"n": fee}))
		return false
	game.mana -= fee
	out["paid_mana"] = _combined_mana(ra, rb, fee)
	inv[a] = out
	inv[b] = null
	game.audio.play("craft.combine")
	game.notify_key("msg_forged", T.t("msg_forged", {"rune": game.rl.rune_name(out.rune), "g": out.grade}))
	return _moved(true, false)


## Two equal runes -> one rune of the next grade carrying both sets of grafts (the combine rule, shared by every path).
func _merged(ra, rb) -> Dictionary:
	var out := {"rune": ra.rune, "grade": int(ra.grade) + 1, "grafts": {}}
	for src in [ra, rb]:
		if src.get("blessed", false):
			out["blessed"] = true
		if src.get("root_replacement") != null and not out.has("root_replacement"):
			out["root_replacement"] = src.root_replacement.duplicate(true)
		for ab in src.grafts:
			if not out.grafts.has(ab):
				out.grafts[ab] = []
			out.grafts[ab] += src.grafts[ab]
	return out


func _combined_mana(a: Dictionary, b: Dictionary, fee: int) -> int:
	var run := preload("res://scripts/run_v3.gd")
	return run.rune_node_value(a, game.economy) + run.rune_node_value(b, game.economy) + fee


## User 9 Dec 2026 ("drag a G2 fire onto the G2 fire tower and they combine there"): a rune dropped on a tower whose
## rune is the same item combines in the socket instead of swapping. Same rule, caps and fee as the inventory combine.
func tower_combine_ok(t, node) -> bool:
	if t == null or not is_instance_valid(t) or t.rune == null or not _is_rune(node) or Towers.is_body(node):
		return false
	var socketed = t.inventory_rune()
	if not Towers.same_item(socketed, node) or int(socketed.grade) >= 5:
		return false
	# only the very same rune (same grafts too): a different tree on the same root is a replacement, not a combine
	if game.rl.canonical(socketed) != game.rl.canonical(node):
		return false
	if game.unlocks != null and int(socketed.grade) >= game.unlocks.rune_grade_cap():
		return false
	if socketed.get("root_replacement") != null and node.get("root_replacement") != null:
		return false
	return true


## Combines the dropped rune (inventory slot `idx`, or the craft output when idx < 0) into tower `t`'s rune.
func combine_on_tower(t, idx: int) -> bool:
	if game.has_method("gate") and not game.gate("combine"):
		return false
	var inv := _inv()
	var from_output := idx < 0
	var node = game.craft.output if from_output else (inv[idx] if idx < inv.size() else null)
	if not tower_combine_ok(t, node):
		return false
	var socketed = t.inventory_rune()
	var out := _merged(socketed, node)
	if not graft_slots_open(out, out.grafts):
		return _inactive_graft()
	var fee: int = game.combine_fee(int(socketed.grade))
	if game.mana < fee:
		game.notify_key("msg_combine_cost", T.t("msg_combine_cost", {"n": fee}))
		return false
	game.mana -= fee
	out["paid_mana"] = _combined_mana(socketed, node, fee)
	if from_output:
		game.craft.output = null
	else:
		inv[idx] = null
	t.set_rune(out)
	game.audio.play("craft.combine")
	game.notify_key("msg_forged", T.t("msg_forged", {"rune": game.rl.rune_name(out.rune), "g": out.grade}))
	return _moved(not from_output, from_output)


# ------------------------------------------------------------------ craft table

func _table_items() -> Array:
	var out := []
	var c: Dictionary = game.craft
	if c.base != null:
		out.append(c.base)
	if c.get("root_replacement") != null:
		out.append(c.root_replacement)
	for ab in c.pending:
		out.append_array(c.pending[ab])
	return out


## Move inventory rune `idx` to the centre of the table. A previous base and its pending donors go back to the
## inventory; if they do not fit (counting the slot freed by the new base), nothing changes.
func set_base(idx: int) -> bool:
	var inv := _inv()
	if idx < 0 or idx >= inv.size() or inv[idx] == null:
		return false
	if not _is_rune(inv[idx]):
		return false
	var back := _table_items()
	var slots := _vacancies(idx)
	if not _can_return(back, slots):
		return _full()
	game.craft.base = inv[idx]
	game.craft.pending = {}
	game.craft["root_replacement"] = null
	inv[idx] = null
	_return_runes(back, slots)
	return _moved()


func can_clear_table() -> bool:
	var back := _table_items()
	return not back.is_empty() and _can_return(back, _vacancies())


func can_remove_pending(ability: String, i: int) -> bool:
	var lst: Array = game.craft.pending.get(ability, [])
	return i >= 0 and i < lst.size() and _is_rune(lst[i]) and free_slots() > 0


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
	var slots := _vacancies()
	if not _can_return(back, slots):
		return _full()
	game.craft.base = null
	game.craft.pending = {}
	game.craft["root_replacement"] = null
	_return_runes(back, slots)
	return _moved()


## Crafting v3/V4: a new graft ALWAYS carries a pick.
## Mode B (G1 pick): preserves any Mode C root_replacement carrier intact (M-ROOT-001), keeps ONLY G1 slot grafts,
## and returns G2-G5 grafts to inventory atomically.
## Mode A (G2-G5 pick): keeps ONLY the picked ability's branch; returns unpicked branches (and any Mode C
## root_replacement) to inventory atomically.
func pick_split(donor: Dictionary, pick: String) -> Array:
	var back := []
	var kept: Dictionary = donor.duplicate(true)
	kept["pick"] = pick
	if kept.has("root_replacement") and kept.root_replacement != null:
		if not RuneModes.is_g1_pick(game.spec, str(kept.get("rune", "")), pick):
			back.append(kept.root_replacement)
			kept.erase("root_replacement")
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
	if not _is_rune(d):
		game.notify_key("msg_graft_rejected", T.t("msg_graft_rejected", {"why": T.t("armory_item_only")}))
		return false
	if pick == "":
		pick = default_pick(d)
	if not pick_valid(d, pick):
		return false
	var split := pick_split(d, pick)
	d = split[0]
	var back: Array = split[1]
	var slots := _vacancies(idx)
	if not _can_return(back, slots):
		return _full()
	var res: Array = game.graft_check(ability, d)
	if not res[0]:
		game.notify_key("msg_graft_rejected", T.t("msg_graft_rejected", {"why": str(res[1][0]) if res[1].size() > 0 else T.t("incompatible")}))
		return false
	var projected := merged()
	if not graft_slots_open(projected, projected.grafts):
		return _inactive_graft()
	if not game.craft.pending.has(ability):
		game.craft.pending[ability] = []
	game.craft.pending[ability].append(d)
	inv[idx] = null
	_return_runes(back, slots)
	return _moved()


func remove_pending(ability: String, i: int) -> bool:
	var lst: Array = game.craft.pending.get(ability, [])
	if i < 0 or i >= lst.size():
		return false
	if not _is_rune(lst[i]) or not put(_plain_return(lst[i])):
		return _full()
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
	if not _is_rune(lst[i]) or not put(_plain_return(lst[i])):
		return _full()
	lst.remove_at(i)
	if lst.is_empty():
		b.grafts.erase(ability)
	game.notify_key("msg_ungrafted", T.t("msg_ungrafted"))
	return _moved(false, true) # put() already revisions the inventory


## V4 Mode C (ROOT_REPLACEMENT): check whether prepared rune `prepared_a` can replace same-family `carrier_b`'s root.
func can_root_replace(carrier_b, prepared_a) -> Dictionary:
	if carrier_b == null or prepared_a == null or not carrier_b is Dictionary or not prepared_a is Dictionary:
		return {"ok": false, "code": "root_invalid", "reason": "no_rune"}
	if not _is_rune(carrier_b) or not _is_rune(prepared_a):
		return {"ok": false, "code": "root_invalid", "reason": T.t("armory_item_only")}
	var err := RuneModes.validate_root_replacement(game.spec, carrier_b, prepared_a)
	if not err.is_empty():
		err["ok"] = false
		return err
	return {"ok": true}


func set_root_replacement(idx: int) -> bool:
	var inv := _inv()
	if game.craft.base == null or idx < 0 or idx >= inv.size() or inv[idx] == null:
		return false
	var prepared_a = inv[idx]
	var check := can_root_replace(game.craft.base, prepared_a)
	if not bool(check.get("ok", false)):
		game.notify_key("msg_graft_rejected", T.t("msg_graft_rejected", {"why": str(check.get("reason", T.t("incompatible")))}))
		return false
	var back := _staged_root_returns()
	var slots := _vacancies(idx)
	if not _can_return(back, slots):
		return _full()
	game.craft.pending = {}
	game.craft["root_replacement"] = _plain_return(prepared_a)
	inv[idx] = null
	_return_runes(back, slots)
	return _moved()


func _staged_root_returns() -> Array:
	var back := []
	if game.craft.get("root_replacement") != null:
		back.append(game.craft.root_replacement)
	for pending in game.craft.pending.values():
		back.append_array(pending)
	return back


func root_replacement_returns_fit(idx: int) -> bool:
	return _can_return(_staged_root_returns(), _vacancies(idx))


func replaced_base_items() -> Array:
	var base = game.craft.base
	var back := []
	if base != null:
		if base.get("root_replacement") != null:
			back.append(base.root_replacement)
		for kids in base.grafts.values():
			back.append_array(kids)
	return back


## Check the slot map against the native root that will actually run.
func graft_slots_open(node: Dictionary, grafts: Dictionary) -> bool:
	var root := RuneModes.effective_root(node)
	var abilities: Dictionary = game.rl.spec.runes[root.rune].ability_by_id
	for slot in grafts:
		if not abilities.has(slot) or int(abilities[slot].grade) > int(root.grade):
			return false
		if is_same(root, node) and not str(root.get("pick", "")).is_empty() and str(root.pick) != slot:
			return false
	return true


func _inactive_graft() -> bool:
	game.notify_key("msg_graft_rejected", T.t("msg_graft_rejected", {"why": T.t("incompatible")}))
	return false


func can_remove_root_replacement() -> bool:
	return game.craft.get("root_replacement") != null and free_slots() > 0 \
		and graft_slots_open(game.craft.base, game.craft.pending)


func remove_root_replacement() -> bool:
	if game.craft.get("root_replacement") == null:
		return false
	if free_slots() == 0:
		return _full()
	if not graft_slots_open(game.craft.base, game.craft.pending):
		return _inactive_graft()
	if not put(_plain_return(game.craft.root_replacement)):
		return false
	game.craft["root_replacement"] = null
	return _moved(false, true)


func merged() -> Dictionary:
	var base: Dictionary = game.craft.base
	var rr = game.craft.get("root_replacement")
	if rr != null:
		var out_rr: Dictionary = {"rune": base.rune, "grade": base.grade, "grafts": {}, "root_replacement": rr.duplicate(true)}
		if base.has("paid_mana"):
			out_rr["paid_mana"] = base.paid_mana
		if base.get("blessed", false):
			out_rr["blessed"] = true
		for ab in game.craft.pending:
			if not out_rr.grafts.has(ab):
				out_rr.grafts[ab] = []
			for d in game.craft.pending[ab]:
				out_rr.grafts[ab].append(d.duplicate(true))
		return out_rr
	var out: Dictionary = base.duplicate(true)
	for ab in game.craft.pending:
		if not out.grafts.has(ab):
			out.grafts[ab] = []
		for d in game.craft.pending[ab]:
			out.grafts[ab].append(d.duplicate(true))
	return out


func craft() -> bool:
	if game.has_method("gate") and not game.gate("craft"):
		return false
	var c: Dictionary = game.craft
	var has_rr: bool = c.get("root_replacement") != null
	if c.base == null or (c.pending.is_empty() and not has_rr):
		game.notify_key("status_need_graft", T.t("status_need_graft"))
		return false
	if c.output != null:
		game.notify_key("status_take_output", T.t("status_take_output"))
		return false
	var result := merged()
	if (has_rr and not can_root_replace(c.base, c.root_replacement).ok) or not graft_slots_open(result, result.grafts):
		return _inactive_graft()
	var back := replaced_base_items() if has_rr else []
	var slots := _vacancies()
	if slots.is_empty() or not _can_return(back, slots.slice(1)):
		return _full()
	var fee: int = game.craft_fee()
	if game.mana < fee:
		game.notify_key("status_need_mana", T.t("status_need_mana", {"n": fee}))
		return false
	if game.meta != null: game.meta.on_craft(c.base, c.pending)    # F3 stat: cross-family craft (G5 gate)
	game.mana -= fee
	if game.has_method("v3_use_coupon") and game.v3_coupon_mult() < 1.0: game.v3_use_coupon()
	_inv()[slots[0]] = result
	_return_runes(back, slots.slice(1))
	last_crafted = result
	c.base = null
	c.pending = {}
	c["root_replacement"] = null
	game.notify_key("msg_crafted", T.t("msg_crafted"))
	return _moved()


func take_output() -> bool:
	if game.craft.output == null:
		return _last_crafted_index() >= 0
	if not put(game.craft.output):
		return _full()
	game.craft.output = null
	return _moved(false, true) # put() already revisions the inventory


## Drop the output into a specific empty inventory slot (drag & drop).
func output_to_slot(i: int) -> bool:
	var inv := _inv()
	if i < 0 or i >= inv.size() or not game.inv_open(i):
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


## VN3-2b: `equip_passive` / `remove_passive` were removed with the passive system; the only socketable
## equipment is the rune (`socket` / `unsocket`), bodies are applied through game.use_tower_body.
