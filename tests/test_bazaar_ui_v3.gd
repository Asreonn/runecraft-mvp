extends RefCounted
## Run v3 bazaar UI (ui/merchant_panel.gd _v3_rebuild): lines, showcase and merchant rows render and act.

func run(game, t) -> void:
	game.campaign.run.modifiers["run_v3"] = true
	game.merchants.v3_on_map_start(2)
	var panel = game.hud.merchant_panel if game.hud != null else null
	if not t.check(panel != null and panel.get("_v3_box") != null, "castle panel has the v3 bazaar box", ""):
		game.campaign.run.modifiers.erase("run_v3")
		t.finish()
		return
	panel._v3_sig = ""
	panel._v3_rebuild()
	var lines: Array = game.merchants.v3_catalogue()
	t.check(lines.size() == 5, "map 2: 4 start towers + 1 new (MERCHANTS_V4 §1)", str(lines.size()))
	t.check(panel._v3_box.get_child_count() >= 2, "bazaar section rendered", str(panel._v3_box.get_child_count()))
	t.check(not game.merchants.v3_merchants().is_empty(), "a travelling merchant visits from map 2", "")
	t.check(panel._v3_name({"kind": "exchange"}, "exchange") != "exchange", "line names resolve", "")
	game.campaign.run.modifiers.erase("run_v3")
	t.finish()
