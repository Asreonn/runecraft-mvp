extends SceneTree
## Storefront die-card geometry probe (round 3): builds the same gambler fixture as vn3_ui_shot.gd,
## opens the merchant page and dumps the die offer card's global rect plus its DieFace layer rect —
## so the GPU frame can be pixel-checked at exactly those coordinates (die16 stone face on the card).
##   tools/godot_sim_slot.sh godot --headless --path . --script res://tools/vn3/die_card_probe.gd

var out := "tests/artifacts/vn3_polish/die_card_probe.json"


func _frames(n: int) -> void:
	for _f in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(5)
	var g = scene
	g.stones = 4000
	g.mana = 4000
	var castle: Vector2i = g.map.castle
	var ms = g.merchants
	var id := "vn3shot_gambler"
	var m: Dictionary = ms._v2_merchant(id, castle)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	m.v2 = preload("res://scripts/merchant_offers.gd").identity(rng, "gambler", 2)
	m.archetype = ms.V2_ARCHETYPE["gambler"]
	m.offers = ms._v2_offers(id, m.v2, rng, 0)
	ms.traveling[id] = m
	ms._join(id)
	g.hud.set_panel_collapsed(false, false, false)
	g.hud.select_tab("shop", false)
	g.hud.merchant_panel.show_merchant(id)
	g.hud.merchant_panel.refresh()
	await _frames(8)
	var record: Dictionary = {"cards": []}
	for card in g.hud.merchant_panel.pack_cards():
		var die: bool = str(card.pack.get("size", "")) == "die"
		var face = card.card_face
		var die_face: Control = face.find_child("DieFace", true, false)
		record.cards.append({
			"die": die, "name": preload("res://ui/merchant_skin.gd").pack_name(card.pack),
			"plaque": face.title_label.text,
			"pick_line": face.find_child("PickLine", true, false) != null,
			"card_rect": [face.get_global_rect().position.x, face.get_global_rect().position.y,
				face.get_global_rect().size.x, face.get_global_rect().size.y],
			"die_face_rect": ([die_face.get_global_rect().position.x, die_face.get_global_rect().position.y,
				die_face.get_global_rect().size.x, die_face.get_global_rect().size.y] if die_face != null else null),
			"die_face_texture": (str(die_face.texture.resource_path) if die_face != null else null)})
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(record, "\t"))
	f.close()
	print("DIE_CARD_PROBE %s" % str(record))
	quit(0)
