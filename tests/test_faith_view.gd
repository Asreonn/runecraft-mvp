extends RefCounted
## Run v3 faith tree view (ui/faith_tree_view.gd): builds, draws, buys a rank on click, refunds on reset.

const FT = preload("res://scripts/meta/faith_tree.gd")
const RunV3 = preload("res://scripts/run_v3.gd")


func run(game, t) -> void:
	var acc = preload("res://scripts/meta/account.gd").memory()
	RunV3.earn_faith(acc, 100.0)
	var v = preload("res://ui/faith_tree_view.gd").new()
	v.size = Vector2(1920, 1080)
	game.add_child(v)
	v.setup(acc)
	v.refresh()
	var n := FT.node("FIRE_K1")
	var sp: Vector2 = v._to_screen(Vector2(n.pos[0], n.pos[1]))
	t.check(v._hit(sp) == "FIRE_K1", "hit test finds the node under the cursor", v._hit(sp))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = sp
	v._gui_input(click)
	var up := InputEventMouseButton.new()             # v2: a rank is bought on release (a drag pans instead)
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = sp
	v._gui_input(up)
	t.check(FT.rank(acc, "FIRE_K1") == 1, "click buys a rank", str(FT.rank(acc, "FIRE_K1")))
	v._show_tip("FIRE_K1", sp)
	var tip: String = v._tip.get_parsed_text()
	# user 14 Dec: no "Grade 1/5 · now · next" line; the description says what each grade adds
	t.check(tip.contains("%") and not tip.contains("1/5"), "v3 tooltip: full sentence with the per-grade value, no rank line", tip)
	t.check(not tip.contains("{") and not tip.contains("ft_"), "v3 tooltip has no raw data or keys", tip)
	v._show_tip("ROOT", v._to_screen(Vector2.ZERO))
	t.check(not v._tip.get_parsed_text().contains("max_rune_grade"), "unlock text is a sentence, not JSON", v._tip.get_parsed_text())
	# v3 (user 9 Dec): the tree is read-only while a run is in progress
	acc.data["active_run"] = {"run_id": "test-run", "t": 0}
	t.check(FT.can_buy(acc, "FIRE_K1") == "ft_run_active" and not FT.buy(acc, "FIRE_K1"), "no purchase during a run")
	t.check(FT.respec(acc) == 0.0 and FT.rank(acc, "FIRE_K1") == 1, "no reset during a run")
	acc.data["active_run"] = {}
	FT.respec(acc)
	t.check(FT.rank(acc, "FIRE_K1") == 0, "reset refunds", "")
	v.queue_free()
	t.finish()
