extends Node
## The coach consumes committed game events. Its allow list is enforced by the same action APIs
## used by buttons, hotkeys, map clicks and drag/drop.
const World := preload("res://scripts/tutorial_world.gd")
const Account := preload("res://scripts/meta/account.gd")
const T := preload("res://ui/i18n.gd")
const Coach := preload("res://ui/tutorial/coach_overlay.gd")

var game
var config: Dictionary
var targets: Dictionary
var index := 0
var observed := {}
var opening_cleared := false
var coach: Control

func setup(g) -> void:
	game = g
	config = World.config()
	targets = World.targets(game.map, config)
	game.runlog.event_added.connect(_event)
	coach = Coach.new()
	game.hud.add_child(coach)
	coach.setup(self)
	_present()

func current() -> Dictionary:
	return config.steps[index] if index < config.steps.size() else {}

func scripted() -> bool:
	return index < config.steps.size()

func step_id() -> String:
	return str(current().get("id", ""))

func allowed(action: String, details: Dictionary) -> bool:
	if not scripted() or action in ["menu", "structure_reward", "clear_selection"]:
		return true
	if action not in current().allow:
		return false
	if details.is_empty():
		return true
	match action:
		"buy_body":
			return details.get("body") == "sentinel" and int(details.get("grade", 0)) == 1
		"buy_rune":
			return details.get("rune") == "fire" and int(details.get("grade", 0)) == 1
		"shop":
			return details.get("id") == "castle"
		"scout":
			# The marker floats above the fog (fog top 1.35): a click on its centre lands one diagonal cell off at the
			# 45° camera, so any cell next to the target counts (review 2026-12-02).
			var c = details.get("cell")
			var goal = targets.get("scout")
			return c is Vector2i and goal is Vector2i and maxi(absi(c.x - goal.x), absi(c.y - goal.y)) <= 1
		"inspect_camp":
			return details.get("id") == 0
		"structure":
			return details.get("id") == targets.get("runestone_id")
		"build_cell":
			return details.get("cell") == targets.get("build_0" if step_id() == "place" else "build_1")
		"socket":
			return details.get("tower") == "first" and details.get("recipe") == "fire1"
		"combine":
			return details.get("inputs") == ["fire1", "fire1"]
		"craft_set_base":
			return details.get("recipe") == "fire2"
		"craft_add":
			return details.get("recipe") == "ice1" and details.get("ability") == "burn"
	return true

func next() -> void:
	if current().get("advance") is String:
		_advance()

func skip() -> void:
	if not scripted():
		return
	index = config.steps.size()
	_present()
	mark_finished()

static func mark_finished() -> void:
	var account = Account.shared()
	if account.once("tutorial_v1_finished"):
		account.save()

static func fresh_badge(account) -> bool:
	return not bool(account.data.get("once", {}).get("tutorial_v1_finished", false)) and (
		account.data.get("progress", {}).get("runs", {}) as Dictionary).is_empty()

func _event(event: String, data: Dictionary) -> void:
	if event == "wave_end" and data.wave == 1 and data.result == "cleared":
		opening_cleared = true
	if not scripted():
		return
	if step_id() == "second_front" and event == "buy_body":
		_present.call_deferred()
	var advance = current().advance
	if advance is Array and event in advance:
		observed[event] = true
		if observed.size() == advance.size():
			_advance()
	elif advance is Dictionary and event == advance.event:
		for key in advance.get("match", {}):
			if data.get(key) != advance.match[key]:
				return
		_advance()

func _advance() -> void:
	index += 1
	observed.clear()
	if step_id() == "wave_done" and opening_cleared:
		index += 1
	if not scripted():
		mark_finished()
	_present.call_deferred()

func _present() -> void:
	if not is_instance_valid(coach):
		return
	coach.present()
	if game.intros.holding(): return
	match step_id():
		"buy_body", "buy_rune":
			game.hud.open_merchant("castle", true)
		"place", "socket", "combine", "graft":
			game.hud.select_tab("craft", false, true)
			if step_id() == "combine" or step_id() == "graft":
				game.select_tower(null)
		"scout", "structure", "start_wave":
			game.hud.set_panel_collapsed(true, false, false)
			if step_id() == "scout":
				game.selected_body = -1
				game.select_tower(null)
		"second_front":
			if game.armory.any(func(item): return item is Dictionary and item.get("tower") == "sentinel"):
				game.hud.select_tab("craft", false, true)
			else:
				game.hud.open_merchant("castle", true)
	var dest := str(current().get("target", ""))
	if dest.begins_with("world:"):
		var cell = world_cell(dest.trim_prefix("world:"))
		if cell is Vector2i:
			game.cam_rig.focus(game.cell_world(cell))

func reveal_scheduled_camp(next_wave: int) -> void:
	var reveal: Dictionary = config.late_camp_reveal
	if next_wave != int(reveal.preview_wave):
		return
	var camp: Dictionary = game.camps.camps[int(reveal.id)]
	var cells: Array[Vector2i] = game.world_rt.vis.reveal_disk(Vector2(camp.cell), float(reveal.radius))
	game.world_rt._on_revealed(cells, false)

func world_cell(id: String) -> Variant:
	if targets.has(id):
		return targets[id]
	var key := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"castle":
			return game.map.castle
		"camp":
			var camp := int(key)
			if key.is_valid_int() and camp >= 0 and camp < game.camps.camps.size():
				return game.camps.camps[camp].cell
		"road":
			var road := int(key)
			var roads: Array = game.map.road_net.roads
			if key.is_valid_int() and road >= 0 and road < roads.size():
				return roads[road].gate
		"cell":
			var x := key.get_slice(",", 0)
			var y := key.get_slice(",", 1)
			if x.is_valid_int() and y.is_valid_int():
				return Vector2i(int(x), int(y))
		"structure":
			for poi: Dictionary in game.map.pois:
				if poi.id == key: return poi.cell
	return null

func _input(event: InputEvent) -> void:
	if not scripted() or game.hud.menu_open or game.structures.is_open() or game.intros.holding():
		return
	if event is InputEventKey and event.pressed and not event.echo and current().advance is String:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			next()
			get_viewport().set_input_as_handled()
