extends "res://tools/persona_bot.gd"
## Versioned policy. Plans mutate copies; execution uses public game actions.
var reuse_count: int = 0
var compact_count: int = 0
var pack_skips: int = 0
var peak_inventory: int = 0

func _shop() -> void:
	if not replay_enabled and game.now >= next_think:
		_compact()
		_equip_passives()
		# After authored goals are complete, obsolete roots become paid donors.
		var finished: bool = game.towers.size() >= 3
		for j in mini(3,game.towers.size()):
			if not game.towers[j].has_meta("deep_done"): finished = false
		if finished:
			for i in game.inventory.size():
				var n = game.inventory[i]
				if n == null or Towers.is_passive(n): continue
				var c: Dictionary = {"kind":"graft_owned","index":i,"tower":game.towers[0].tid,"frame":frame}
				if _execute(c):
					commands.append(c)
					next_think = game.now + policy.randf_range(1.0,3.5)
					return
		peak_inventory = maxi(peak_inventory,game.inventory.size()-game.store.free_slots())
	super._shop()

func _snapshot(lost: bool) -> void:
	super._snapshot(lost)
	rows.back()["policy_v2"] = {"reused":reuse_count,"compacted":compact_count,"pack_skips":pack_skips,
		"inventory_used":game.inventory.size()-game.store.free_slots(),"peak_inventory":peak_inventory,
		"policy_sha256":FileAccess.get_sha256("res://tools/persona_crafter_v2.gd")}

func _state() -> Dictionary:
	return {"inv":game.inventory.duplicate(true),"held":{},"buys":game.economy.rune_buys.duplicate(true),
		"ops":[],"cost":0.0,"peak":game.inventory.size()-game.store.free_slots(),"ok":true}

func _note_peak(s: Dictionary) -> void:
	var used: int = 0
	for item in s.inv:
		if item != null: used += 1
	s.peak = maxi(int(s.peak),used)

func _find_plain(s: Dictionary,rid: String,grade: int) -> int:
	for i in s.inv.size():
		var n = s.inv[i]
		if not s.held.has(i) and n != null and n.get("rune","") == rid and int(n.grade) == grade and n.grafts.is_empty(): return i
	return -1

func _plan_grade(s: Dictionary,rid: String,grade: int,depth: int) -> int:
	var owned: int = _find_plain(s,rid,grade)
	if owned >= 0:
		s.held[owned] = true
		s.ops.append({"kind":"reuse","a":owned,"depth":depth,"recipe":game.rl.canonical(s.inv[owned])})
		return owned
	if grade == 1:
		var idx: int = s.inv.find(null)
		if idx < 0:
			s.ok = false
			return -1
		var shop: Dictionary = game.spec.economy.shop
		var k: int = int(s.buys.get(rid,0))
		var base: float = float(game.spec.economy.rune_buy_g1_mana[game.spec.runes[rid].buy])
		var price: int = roundi(base*minf(pow(float(shop.rune_price_growth),k),float(shop.rune_price_max_mult)))
		s.buys[rid] = k+1
		s.cost += price
		s.inv[idx] = {"rune":rid,"grade":1,"grafts":{}}
		s.held[idx] = true
		s.ops.append({"kind":"rune","a":idx,"rune":rid,"depth":depth,"cost":price})
		_note_peak(s)
		return idx
	var a: int = _plan_grade(s,rid,grade-1,depth)
	if a < 0: return -1
	var b: int = _plan_grade(s,rid,grade-1,depth)
	if b < 0: return -1
	var fee: int = game.combine_fee(grade-1)
	s.cost += fee
	s.inv[a] = {"rune":rid,"grade":grade,"grafts":{}}
	s.inv[b] = null
	s.held.erase(b)
	s.ops.append({"kind":"combine","a":a,"b":b,"depth":depth,"cost":fee})
	return a

func _plan_tree(s: Dictionary,node: Dictionary,depth: int) -> int:
	for i in s.inv.size():
		var n = s.inv[i]
		if not s.held.has(i) and n != null and not Towers.is_passive(n) and game.rl.canonical(n) == game.rl.canonical(node):
			s.held[i] = true
			s.ops.append({"kind":"reuse","a":i,"depth":depth,"recipe":game.rl.canonical(n)})
			return i
	var host: int = _plan_grade(s,str(node.rune),int(node.grade),depth)
	if host < 0: return -1
	for ab in node.grafts:
		for donor in node.grafts[ab]:
			var di: int = _plan_tree(s,donor,depth+1)
			if di < 0: return -1
			var fee: int = roundi(game.rl.graft_fee(game.rl.node_size(s.inv[host])+game.rl.node_size(s.inv[di])))
			s.cost += fee
			if not s.inv[host].grafts.has(ab): s.inv[host].grafts[ab] = []
			s.inv[host].grafts[ab].append(s.inv[di])
			s.inv[di] = null
			s.held.erase(di)
			s.ops.append({"kind":"graft","a":host,"b":di,"ability":ab,"depth":depth+1,"cost":fee})
	return host

func _apply(s: Dictionary) -> void:
	var before_all: float = game.mana
	for op in s.ops:
		var before: float = game.mana
		graft_depth = int(op.depth)
		match op.kind:
			"reuse":
				_require(game.inventory[int(op.a)] != null and game.rl.canonical(game.inventory[int(op.a)]) == str(op.recipe),"reuse provenance")
				reuse_count += 1
				_record("reuse",before,game.stones,str(op.recipe))
			"rune":
				_require(game.inventory.find(null) == int(op.a) and game.buy_rune(str(op.rune)),"planned purchase")
				_record("rune",before,game.stones,str(op.rune)+"1")
			"combine":
				_require(game.combine(int(op.a),int(op.b)),"planned combine")
				_record("combine",before,game.stones,game.recipe(game.inventory[int(op.a)]))
			"graft":
				_require(game.craft_set_base(int(op.a)) and game.craft_add(str(op.ability),int(op.b)) and game.do_craft() and game.output_to_slot(int(op.a)),"planned graft")
				_record("graft",before,game.stones,str(op.ability))
		peak_inventory = maxi(peak_inventory,game.inventory.size()-game.store.free_slots())
		if failed: return
		if op.has("cost"): _require(absf(before-game.mana-float(op.cost)) < 0.00001,"plan cost parity")
	_require(absf(before_all-game.mana-float(s.cost)) < 0.00001,"total plan cost parity")
	graft_depth = 0

func _execute(c: Dictionary) -> bool:
	context = str(c.kind)
	graft_depth = 0
	if c.kind == "graft_owned":
		var t = _tower(int(c.tower))
		var idx: int = int(c.index)
		var donor = game.inventory[idx]
		if t == null or donor == null or Towers.is_passive(donor): return false
		var ability: String = str(game.spec.runes[t.rune.rune].abilities[0].id)
		var fee: int = roundi(game.rl.graft_fee(game.rl.node_size(t.rune)+game.rl.node_size(donor)))
		if not _can_pay(fee): return false
		# Socket swap frees the old host even in a completely full inventory.
		# Moving that host to the table then makes room to unsocket the donor.
		var recipe_before: String = game.rl.canonical(donor)
		_require(game.socket(t,idx) and game.craft_set_base(idx),"owned donor full-inventory host")
		var donor_i: int = game.inventory.find(null)
		_require(game.unsocket(t) and game.craft_add(ability,donor_i),"owned donor pending")
		var before: float = game.mana
		_require(game.do_craft() and game.socket_output(t),"owned donor output")
		graft_depth = 1
		_record("graft",before,game.stones,ability)
		reuse_count += 1
		_record("reuse",game.mana,game.stones,recipe_before)
		return not failed
	if c.kind == "recipe":
		var t = _tower(int(c.tower))
		if t == null or game.store.free_slots() == 0: return false
		var node: Dictionary = game.rl.parse(str(c.recipe))
		_require(not node.has("error"),"v2 recipe parse")
		if failed: return false
		var s: Dictionary = _state()
		var old_slot: int = s.inv.find(null)
		s.inv[old_slot] = t.rune.duplicate(true)
		_note_peak(s)
		var idx: int = _plan_tree(s,node,0)
		if idx < 0 or not s.ok or not _can_pay(float(s.cost)): return false
		_require(game.unsocket(t),"reuse old tower root")
		_apply(s)
		if failed: return false
		_require(game.socket(t,idx),"v2 recipe socket")
		t.set_meta("deep_done",true)
		return not failed
	if c.kind == "upgrade":
		var t = _tower(int(c.tower))
		if t == null or int(t.rune.grade) >= 5: return false
		var grade: int = int(t.rune.grade)
		var s: Dictionary = _state()
		var idx: int = _plan_grade(s,str(t.rune.rune),grade,0)
		if idx < 0 or not s.ok or s.inv.find(null) < 0 or not _can_pay(float(s.cost)+game.combine_fee(grade)): return false
		_apply(s)
		var host_i: int = game.inventory.find(null)
		_require(game.unsocket(t),"v2 upgrade unsocket")
		var before: float = game.mana
		_require(game.combine(host_i,idx) and game.socket(t,host_i),"v2 upgrade")
		_record("combine",before,game.stones,str(t.tid)+":"+str(grade+1))
		return not failed
	if c.kind == "build":
		var rid: String = str(c.rune)
		var s: Dictionary = _state()
		var idx: int = _plan_grade(s,rid,1,0)
		if idx < 0 or not _can_pay(float(s.cost)) or game.stones < game.tower_cost(): return false
		game.chosen_class = str(c["class"])
		var cell = Vector2i(int(c.cell[0]),int(c.cell[1])) if c.has("cell") else _role_spot(-1)
		if cell == null: return false
		c["cell"] = [cell.x,cell.y]
		var before_stones: int = game.stones
		_require(game.try_build(cell),"v2 build")
		_record("tower",game.mana,before_stones,str(game.towers.back().tid)+":"+game.chosen_class)
		_apply(s)
		_require(game.socket(game.towers.back(),idx),"v2 build socket")
		return not failed
	return super._execute(c)

func _compact() -> void:
	for a in game.inventory.size():
		var p = game.inventory[a]
		if p == null: continue
		for b in range(a+1,game.inventory.size()):
			var q = game.inventory[b]
			if q == null or not Towers.same_item(p,q): continue
			var passive: bool = Towers.is_passive(p)
			var grade: int = int(p.tier) if passive else int(p.grade)
			if grade >= 5: continue
			if not passive and (not p.grafts.is_empty() or not q.grafts.is_empty()): continue
			var cost: int = int(Towers.data().passive_combine_mana[grade-1]) if passive else game.combine_fee(grade)
			if not _can_pay(cost): continue
			context = "inventory"
			var before: float = game.mana
			_require(game.combine(a,b),"inventory equal combine")
			_record("passive_combine" if passive else "combine",before,game.stones,game.recipe(game.inventory[a]))
			compact_count += 1
			p = game.inventory[a]

func _passive_action(c: Dictionary) -> bool:
	_compact()
	_equip_passives()
	var open_slots: int = 0
	var loose: int = 0
	for t in game.towers:
		for p in t.passives:
			if p == null: open_slots += 1
	for p in game.inventory:
		if Towers.is_passive(p): loose += 1
	# No discard/sell-item API exists. Bound unused stock and reserve workspace.
	if open_slots == 0 or loose >= 2 or game.store.free_slots() < 8:
		pack_skips += 1
		return false
	return super._passive_action(c)
