extends RefCounted
## Settings → Developer Mode: entering / leaving the isolated Developer Test Map.
## Entering parks the running campaign as an in-memory save blob (and a crash-safe copy in user://, never the
## player's save slot); the dev map is a fresh game scene with `dev_map = true`. Leaving restores exactly that blob.
## Nothing done on the dev map can reach saves, the campaign, progression or settings other than the dev toggle.

const PARK_PATH := "user://runecraft_dev_parked_run.json"
const PRESETS := {
	"arena": {"world": "large", "seed": 7, "reveal": true, "label": "Arena (64×64, fully revealed)"},
	"lane": {"world": "classic", "seed": 3, "reveal": true, "label": "Short lane (22×14)"},
}

static var pending: Variant = null      # preset id requested for the next scene (consumed by game._ready)
static var parked: Variant = null       # campaign save blob parked while the dev map runs
static var active_preset := ""
static var parked_director: Dictionary = {}


## True when the running campaign can be parked right now (saves are only valid between waves).
static func can_park(game) -> bool:
	return game.wave_state == "build" and (game.structures == null or not game.structures.is_open())


static func enter(game, preset := "arena") -> bool:
	if bool(game.get("dev_map")):
		return false
	if game.wave_state in ["spawning", "fighting", "resolve"]:
		return false
	parked_director = {}
	if can_park(game):
		parked = game.serialize()
		if game.camps.roads_v1:
			parked_director = {"completed": game.camps.completed_wave, "schedule": game.camps.schedule.duplicate(true)}
		var f := FileAccess.open(PARK_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(parked))
			f.close()
	else:
		parked = null                      # a lost / travelling run has nothing to park
	pending = preset if PRESETS.has(preset) else "arena"
	if game.get_tree().reload_current_scene() != OK:
		pending = null
		return false
	return true


## Leave the dev map: the parked run comes back exactly as it was; with none, a new run starts.
static func leave(game) -> bool:
	pending = null
	active_preset = ""
	var blob = parked
	parked = null
	parked_director = {}
	if blob == null and FileAccess.file_exists(PARK_PATH):
		blob = JSON.parse_string(FileAccess.get_file_as_string(PARK_PATH))
	if FileAccess.file_exists(PARK_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PARK_PATH))
	game.pending_load = blob if blob is Dictionary else null
	if game.get_tree().reload_current_scene() != OK:
		game.pending_load = null
		return false
	return true


## A run parked before the app was closed on the dev map is offered back on the next normal start.
static func recover_parked() -> Variant:
	if pending != null or not FileAccess.file_exists(PARK_PATH):
		return null
	var blob = JSON.parse_string(FileAccess.get_file_as_string(PARK_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PARK_PATH))
	return blob if blob is Dictionary else null
