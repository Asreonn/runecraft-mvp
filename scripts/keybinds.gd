extends RefCounted
## Rebindable keyboard shortcuts (user 6 Dec: menu/settings overhaul with QoL features → Settings › Controls).
## One table of actions with their default physical key; the player's overrides live in settings["keys"]
## ({action: physical keycode}). Every shortcut check in the game goes through `is_action(event, id)` /
## `held(id)`, so a rebinding works everywhere at once. The arrow keys stay fixed camera alternates and Esc / Enter /
## Alt are not rebindable (menus, confirm and the inspect overlay rely on them).

## [id, default physical keycode, locale key of the label, group]
const ACTIONS := [
	["cam_up", KEY_W, "key_cam_up", "camera"],
	["cam_down", KEY_S, "key_cam_down", "camera"],
	["cam_left", KEY_A, "key_cam_left", "camera"],
	["cam_right", KEY_D, "key_cam_right", "camera"],
	["rot_left", KEY_Q, "key_rot_left", "camera"],
	["rot_right", KEY_E, "key_rot_right", "camera"],
	["castle", KEY_HOME, "key_castle", "camera"],
	["start_wave", KEY_N, "key_start_wave", "game"],
	["speed1", KEY_1, "key_speed1", "game"],
	["speed2", KEY_2, "key_speed2", "game"],
	["speed3", KEY_3, "key_speed3", "game"],
	["speed5", KEY_5, "key_speed5", "game"],
	["craft", KEY_C, "key_craft", "panels"],
	["shop", KEY_B, "key_shop", "panels"],
	["panel", KEY_TAB, "key_panel", "panels"],
]
const RESERVED := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_ALT, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]

static var _map: Dictionary = {}


static func defaults() -> Dictionary:
	var d := {}
	for a in ACTIONS:
		d[a[0]] = int(a[1])
	return d


## Load the player's overrides (settings["keys"]); unknown actions and reserved keys are ignored.
static func load_from(settings: Dictionary) -> void:
	_map = defaults()
	var over = settings.get("keys", {})
	if over is Dictionary:
		for id in over:
			if _map.has(id) and int(over[id]) > 0 and int(over[id]) not in RESERVED:
				_map[id] = int(over[id])


static func code(id: String) -> int:
	if _map.is_empty():
		_map = defaults()
	return int(_map.get(id, 0))


static func current() -> Dictionary:
	if _map.is_empty():
		_map = defaults()
	return _map.duplicate()


static func _event_code(event: InputEventKey) -> int:
	return event.physical_keycode if event.physical_keycode != 0 else event.keycode


## True when `event` is a key event for action `id` (physical key, so it holds on any keyboard layout).
static func is_action(event: InputEvent, id: String) -> bool:
	if not event is InputEventKey:
		return false
	var c := code(id)
	var k := event as InputEventKey
	return c != 0 and (_event_code(k) == c or (k.physical_keycode == 0 and k.keycode == c))


## The action id an event triggers ("" when none).
static func action_of(event: InputEvent) -> String:
	if not event is InputEventKey:
		return ""
	for a in ACTIONS:
		if is_action(event, a[0]):
			return a[0]
	return ""


static func held(id: String) -> bool:
	var c := code(id)
	return c != 0 and Input.is_physical_key_pressed(c)


## Assign `keycode` to `id`; an action that held that key swaps to the old key (no two actions share one key).
## Returns the new override table for settings["keys"] (only the entries that differ from the defaults).
static func assign(id: String, keycode: int) -> Dictionary:
	if _map.is_empty():
		_map = defaults()
	if keycode in RESERVED or not _map.has(id):
		return overrides()
	var old := int(_map[id])
	for other in _map:
		if other != id and int(_map[other]) == keycode:
			_map[other] = old
	_map[id] = keycode
	return overrides()


static func reset() -> Dictionary:
	_map = defaults()
	return {}


static func overrides() -> Dictionary:
	var d := {}
	var base := defaults()
	for id in _map:
		if int(_map[id]) != int(base[id]):
			d[id] = int(_map[id])
	return d


## Key cap text for a physical keycode, in the player's layout ("W", "Home", "Tab", "1").
static func label(keycode: int) -> String:
	if keycode == 0:
		return "—"
	var logical := DisplayServer.keyboard_get_keycode_from_physical(keycode) if DisplayServer.get_name() != "headless" else keycode
	var s := OS.get_keycode_string(logical if logical != 0 else keycode)
	return s if s != "" else "?"
