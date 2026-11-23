extends RefCounted
## F6 (2026-11-20) Specialization engine + build profiles, on tree v2 (23 Kas: hub + four straight branches,
## docs/design/skill_tree_v2.md): readiness, physical edges, capacity, free respec/repair, v1 → v2 migration, run snapshot.

const Account := preload("res://scripts/meta/account.gd")
const Spec := preload("res://scripts/meta/spec_web.gd")
const Unlocks := preload("res://scripts/unlocks.gd")


func _acc(capacity: int) -> Object:
	var a = Account.memory()
	a.data.spec_capacity = capacity
	return a


func run(g, t) -> void:
	t.context = "meta_spec"
	var ready: Array = Spec.rules().ready_effects
	var saved_ready: Array = ready.duplicate()
	# Tree v2 (23 Kas, docs/design/skill_tree_v2.md): 23 nodes = hub U00 + four straight branches, no hybrids / exclusives
	var a = _acc(0)
	var p: Dictionary = a.selected_profile()
	t.check(str(p.oath_id) == "oath_rune" and p.active_node_ids == ["U00"] and Spec.validate(a, p).valid and Spec.used_points(p) == 0, "a new profile: free hub origin U00, valid, 0 points")
	t.check(Spec.data().nodes.size() == 23 and Spec.cap() == 48 and Spec.data().exclusive_groups.is_empty(), "23 nodes, cap 48, no exclusive groups")
	var chains_ok := true
	var keystones := 0
	for n in Spec.data().nodes:
		if str(n.id) == "U00": continue
		if (n.neighbors_any as Array).size() != 1 or not (n.requires_active_all as Array).is_empty(): chains_ok = false
		if str(n.type) == "keystone": keystones += 1
	t.check(chains_ok and keystones == 4, "every branch is one straight chain (one parent each) ending in a keystone")
	var total := 0
	for n in Spec.data().nodes: total += int(n.cost)
	t.check(total <= Spec.cap(), "the whole tree fits under the cap (%d ≤ %d): it can be completed" % [total, Spec.cap()])
	var origins := {}
	for o in Spec.oaths(): origins[Spec.origin_of(str(o))] = true
	t.check(origins.keys() == ["U00"], "every oath leads to the hub (old profiles stay valid)")
	t.check(Spec.frontier(a, p).is_empty() and Spec.can_allocate(a, p, "U06").reason == "points", "no capacity → nothing to take")
	a.data.spec_capacity = 3
	t.check(Spec.can_allocate(a, p, "U11").reason == "disconnected", "edges are physical: no skipping U06")
	t.check(Spec.allocate(a, str(p.id), "U06").ok and Spec.allocate(a, str(p.id), "U11").ok and Spec.used_points(p) == 2, "a branch opens step by step (1 + 1 points)")
	ready.erase(Spec.effect_id("UM02"))          # stands in for "a node whose effect is not built yet"
	Spec.allocate(a, str(p.id), "UM01")
	t.check(Spec.can_allocate(a, p, "UM02").reason == "not_ready" and Spec.plan_add(a, str(p.id), "UM02"), "a node without its effect can only be planned")
	t.check(Spec.can_allocate(a, p, "UT06").reason == "points", "capacity is the limit (3 of 3)")
	t.check(not Spec.deallocate(a, str(p.id), "U06").ok and Spec.dependents(p, "U06") == ["U11"], "removing a node others hang on is refused")
	var r: Dictionary = Spec.deallocate(a, str(p.id), "U06", true)
	t.check(r.ok and r.removed == ["U06", "U11"] and p.active_node_ids == ["U00", "UM01"], "…or removes its subtree on request")
	t.check(not Spec.deallocate(a, str(p.id), "U00").ok, "the hub cannot be removed")
	var hrp: int = a.balance()
	p.active_node_ids = ["U00", "U06", "U11", "UT06", "UT10"]       # over budget (hand-edited / data changed)
	Spec.refresh(a, p)
	t.check(p.validation_state == "needs_review" and Spec.run_build(a, p) == p.last_valid_active, "an over-budget profile is needs_review; runs use the last valid build")
	var dropped: Array = Spec.repair(a, str(p.id))
	t.check(p.validation_state == "valid" and a.balance() == hrp and not dropped.is_empty(), "repair keeps the valid part in allocation order, free")
	t.check(Spec.set_oath(a, str(p.id), "oath_tower") and Spec.validate(a, p).valid, "changing the (legacy) oath keeps the build: same hub")
	Spec.reset(a, str(p.id))
	t.check(p.active_node_ids == ["U00"] and Spec.used_points(p) == 0, "reset (respec) is free")
	# v1 → v2 migration: v1 ids leave the profile, their points return, the hub is the origin
	var old = Account.memory()
	old.data.spec_capacity = 10
	old.data.profiles = [{"id": "profile_1", "name": "Old", "oath_id": "oath_rune", "active_node_ids": ["U01", "UE01", "UE02", "U06"], "planned_node_ids": ["UX12"], "validation_state": "valid"}]
	old._ensure_profile()
	var op: Dictionary = old.profiles()[0]
	t.check(op.active_node_ids == ["U00", "U06"] and op.planned_node_ids.is_empty() and old.data.get("spec_v2_migrated", false) and Spec.validate(old, op).valid and Spec.used_points(op) == 1, "a v1 profile migrates: kept v2 nodes stay, the rest is refunded, notice flag set")
	# profiles + run snapshot
	var c: Dictionary = a.copy_profile(str(p.id))
	t.check(not c.is_empty() and c.id != p.id, "profiles can be copied")
	t.check(a.set_favorite(str(c.id), true) and a.profile(str(c.id)).favorite, "favourite flag")
	a.select_profile(str(p.id))
	Spec.allocate(a, str(p.id), "U06")
	var u = Unlocks.from_account(a)
	t.check(u.spec_build.profile_id == p.id and u.spec_build.active_node_ids == ["U00", "U06"], "a new run snapshots the selected profile's build")
	var blob: Dictionary = JSON.parse_string(JSON.stringify(u.serialize()))
	t.check(Unlocks.check_blob(blob) == "" and Unlocks.restore(blob).spec_build.active_node_ids == ["U00", "U06"], "the build is fixed in the run save")
	var p_old = Account.memory()
	p_old.data.profiles = [{"id": "profile_1", "name": "Old", "oath_id": "", "active_node_ids": [], "planned_node_ids": [], "validation_state": "valid"}]
	p_old._ensure_profile()
	t.check(p_old.profiles()[0].oath_id == "oath_rune" and p_old.profiles()[0].active_node_ids == ["U00"], "F2 profiles get an oath and the hub on load")
	ready.clear()
	ready.append_array(saved_ready)
	# menu page
	Account._shared = a
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	t.root.add_child(menu)
	menu._show("spec")
	t.check(menu.account_body.get_child_count() >= 4 and menu.spec_name("U00") != "", "the Specialization page builds")
	menu.queue_free()
	Menu.autostart = true
	Account.reset_shared()
	t.finish()
