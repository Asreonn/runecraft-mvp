extends SceneTree
## Structure / reward UI capture for structure_ui_v3:
## Captures every structure decision screen + the new v3 live flows at 1080p in TR or EN:
##   - Ancient Altar (crimson 88px banner) + blessing fly-in & queued relic offer
##   - Mysterious Cave depth 1 -> depth 2 (reward fly into bag) -> depth 3 -> leave (bag fly to HUD) + unaffordable red cost
##   - Abandoned Caravan (3 voxel chests, no fake keystones) + live 3D chest opening + reward fly-in
##   - Nomad Tribe (real 3D structure renders, no "KEŞFET" section head)
##   - Sacred Rune Stone + reward fly-in
##   - Seraph Trial (3D Seraph Standard render, crimson 88px banner)
##   - Boss Reveal (3D structure renders) + Camp-Warlord Relic Reward (upgraded hexagonal reliquary sockets)
## Usage:
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/structure_ui_shots.gd -- DIR [--lang tr|en]

const T := preload("res://ui/i18n.gd")

var game
var dir := ""
var lang := "tr"
var index := {}


func _initialize() -> void:
	_run.call_deferred()


func _wait(ms: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < ms:
		await process_frame


func _shot(shot_name: String, what: String, wait_ms := 620) -> void:
	if wait_ms > 0:
		await _wait(wait_ms)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, shot_name])
	index[shot_name] = what


func _close() -> void:
	var c = game.structures
	var guard := 0
	while c.is_open() and guard < 6:
		guard += 1
		if not c.cancel():
			c.choose(0)
		game.hud.structure_decision.refresh()
	if game.hud != null and game.hud.reward_fly != null:
		game.hud.reward_fly.skip_all()
	await _wait(180)


func _ensure_poi(kind: String) -> Dictionary:
	var c = game.structures
	for p in game.map.get("pois", []):
		if str(p.get("kind", "")) == kind and not bool(c.state(str(p.id)).get("used", false)):
			return p
	var extra_id := "shot_v3_" + kind
	var cell: Vector2i = game.map.castle + Vector2i(2, 2)
	var rec := {"id": extra_id, "kind": kind, "cell": cell, "seraph": false}
	game.map.pois.append(rec)
	return rec


func _focus_poi(p: Dictionary) -> void:
	var cells: Array[Vector2i] = game.world_rt.vis.reveal_disk(Vector2(p.cell), 2.5)
	game.world_rt._on_revealed(cells)
	game.cam_rig.focus(game.cell_world(p.cell), 9.0)
	game.cam_rig.snap_now()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	for i in a.size():
		if a[i] == "--lang" and i + 1 < a.size():
			lang = a[i + 1]
	DirAccess.make_dir_recursive_absolute(dir)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for _f in 40:
		await process_frame
	game.settings["lang"] = lang
	T.load_lang(lang)
	if game.unlocks != null:
		game.unlocks.all_open = true
	game.mana = 99999.0
	game.stones = 999
	for i in 6:
		game.store.put({"rune": ["fire", "ice", "electric", "poison", "water", "stone"][i], "grade": 2 + i % 3, "grafts": {}})
	game.changed.emit()
	game.hud.refresh()
	await _wait(120)

	var c = game.structures
	var modal = game.hud.structure_decision

	# 1. Ancient Altar + blessing fly-in (zero receipt panel!)
	var p_altar := _ensure_poi("altar")
	_focus_poi(p_altar)
	if c.interact(str(p_altar.id)):
		modal.refresh()
		await _shot("poi_altar", "Ancient Altar: full 88px crimson banner, live preview, 5-layer rune sockets, Craft panel open")
		if not modal.options.is_empty():
			modal._select(0)
			modal._confirm()
			await _shot("poi_altar_fly", "After Altar blessing: no receipt panel — blessed rune & curse beat + queued relic offer", 320)
	await _close()

	# 2. Mysterious Cave depth 1 -> 2 -> 3 + unaffordable red cost + leave bag fly-in
	var p_cave := _ensure_poi("cave")
	_focus_poi(p_cave)
	var cid := str(p_cave.id)
	# Seed deterministic non-trap cave drops for depth 1 & 2 so depth 1->3 flow always showcases rich bag contents
	c.state(cid).pending = [{"kind": "rune", "item": {"rune": "electric", "grade": 2, "grafts": {}}}, {"kind": "mana", "amount": 120}]
	if c.interact(cid):
		modal.refresh()
		await _shot("poi_cave", "Mysterious Cave depth 1: lighter bag card, full 88px banner, DESCEND DEEPER with exact mana+stone cost pills, EXIT")
		# Descend 1 -> 2 (no receipt panel! reward pops & flies into bag)
		modal._confirm()
		await _shot("poi_cave_d2", "Mysterious Cave depth 2: reward flies into bag, updated depth 2 + EXIT & CLAIM", 380)
		# Descend 2 -> 3 with a second item
		c.state(cid).pending = [{"kind": "stones", "amount": 14}, {"kind": "body", "item": {"tower": "volley", "grade": 2}}]
		modal._confirm()
		await _shot("poi_cave_d3", "Mysterious Cave depth 3: accumulated rune + tower + mana + stones in bag, higher depth-3 cost", 680)
		# Show unaffordable red cost pills cleanly
		var saved_m: float = game.mana
		var saved_s: int = game.stones
		game.mana = 5.0
		game.stones = 1
		modal._signature = ""
		modal.refresh()
		await _shot("poi_cave_unaffordable", "Mysterious Cave unaffordable state: red cost pills on disabled DESCEND DEEPER button", 280)
		game.mana = saved_m
		game.stones = saved_s
		modal._signature = ""
		modal.refresh()
		# Leave cave with bag -> bag loot flies out to HUD/inventories!
		modal._cancel()
		await _shot("poi_cave_leave_fly", "After leaving Cave: no receipt panel — carried loot flies to HUD plaques & inventory", 420)
	await _close()

	# 3. Abandoned Caravan (3 new voxel chests, NO tier keystones) + live 3D chest opening + reward fly-in!
	var p_caravan := _ensure_poi("caravan")
	_focus_poi(p_caravan)
	var car_id := str(p_caravan.id)
	c.state(car_id).pending = [{"kind": "rune", "item": {"rune": "fire", "grade": 3, "grafts": {}}}]
	if c.interact(car_id):
		modal.refresh()
		await _shot("poi_caravan", "Abandoned Caravan: 3 distinct 3D voxel chests (supply/merchant/sealed), zero fake tier keystones, full 88px banner")
		# Pick Merchant Coffer (index 1) and open -> captures live 3D hinged chest opening + reward popping out!
		if modal.options.size() >= 2:
			modal._select(1)
			modal._confirm()
			await _shot("poi_caravan_open_3d", "Caravan 3D chest opening: hinged voxel Merchant Coffer opens with warm light & Fire G3 pops out", 640)
			await _shot("poi_caravan_fly", "Caravan reward fly-in: Fire G3 rune flies mid-arc toward inventory, zero receipt panel", 580)
	await _close()

	# 4. Nomad Tribe (real 3D structure renders in StructureFrameView, NO 'KEŞFET' section head, NO keystones)
	var p_tribe := _ensure_poi("tribe")
	_focus_poi(p_tribe)
	if c.interact(str(p_tribe.id)):
		modal.refresh()
		await _shot("poi_tribe", "Nomad Tribe: real 3D structure renders in architectural frames, no KEŞFET header, no fake keystones")
	await _close()

	# 5. Sacred Rune Stone + reward fly-in
	var p_rs := _ensure_poi("runestone")
	_focus_poi(p_rs)
	if c.interact(str(p_rs.id)):
		modal.refresh()
		await _shot("poi_runestone", "Sacred Rune Stone: neutral Mana/Stone cards + grade-beaded Mystery Rune socket, TAKE verb")
		if not modal.options.is_empty():
			modal._select(0)
			modal._confirm()
			await _shot("poi_runestone_fly", "After Rune Stone pick: no receipt panel — Mana reward pops & flies mid-arc toward top-left plaque", 980)
	await _close()

	# 6. Seraph Trial (real 3D Seraph Standard render, crimson 88px banner — fresh caravan Seraph so it is bright & enabled!)
	game.campaign.run.modifiers["seraph"] = true
	var seraph_poi := {"id": "shot_v3_seraph_caravan", "kind": "caravan", "cell": game.map.castle + Vector2i(2, -2), "seraph": true}
	game.map.pois.append(seraph_poi)
	c.state(str(seraph_poi.id))["seraph"] = true
	_focus_poi(seraph_poi)
	if c.interact(str(seraph_poi.id)):
		modal.refresh()
		await _shot("seraph", "Seraph Trial: full 88px crimson banner, real 3D Seraph Standard render, ACCEPT RISK verb")
		await _close()

	# 7. Boss Reveal (real 3D structure renders) + Camp-Warlord Relic Reward (upgraded hexagonal reliquary sockets)
	game.campaign.run.modifiers["boss_reveal"] = true
	if c.hidden_candidates().size() < 3:
		var kinds := ["altar", "cave", "caravan"]
		var idx := 0
		var mw: int = int(game.map.get("width", game.map.get("w", 64)))
		var mh: int = int(game.map.get("height", game.map.get("h", 64)))
		for y in range(mh - 2, 1, -3):
			for x in range(mw - 2, 1, -3):
				var cell := Vector2i(x, y)
				if game.in_map(cell) and not game.cell_visible(cell) and idx < kinds.size():
					game.map.pois.append({"id": "shot_hidden_%d" % idx, "kind": kinds[idx], "cell": cell, "seraph": false})
					idx += 1
			if idx >= kinds.size():
				break
	if c.after_camp(5):
		modal.refresh()
		await _shot("boss_reveal", "Boss Reveal: real 3D structure renders in architectural diorama frames, FREE pills")
		if not modal.options.is_empty():
			modal._select(0)
			modal._confirm()
			await _wait(2500)
			await _shot("boss_relic", "Camp-Warlord Relic Reward: upgraded crafted hexagonal reliquary sockets + Craft panel open", 150)
	await _close()

	var f := FileAccess.open(dir + "/shots.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, "  ") + "\n")
	f.close()
	print("STRUCTURE_UI_SHOTS_OK %d (%s)" % [index.size(), lang])
	quit(0)
