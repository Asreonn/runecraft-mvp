extends RefCounted
## Profile save slots (user 9 Dec 2026: "a new profile must start empty; the stats above must follow the selected
## profile"). A profile is a whole save: its own account (faith, faith tree, level, stats), run save, autosaves and
## last-run record. The index lives in `user://runecraft_slots.json` = {"selected": id, "slots": [{"id", "name"}]}.
## The first slot keeps the legacy root files (`user://runecraft_account.json`, `user://runecraft_save.json`,
## `user://autosave/`), so old installs need no file move; every other slot lives in `user://slots/<id>/`.
## Script/test processes never read the index (they always resolve to the root files, like before).

const INDEX_PATH := "user://runecraft_slots.json"
const FIRST_ID := "slot_1"
const MAX := 6

static var _index: Dictionary = {}
## Tests (project-local user dir, tests/run.sh) turn slots on inside a script process.
static var allow_in_script := false
## Project-local fault injection for index I/O tests; empty uses INDEX_PATH.
static var index_path_override := ""


static func _path() -> String:
	return index_path_override if index_path_override != "" else INDEX_PATH


## Account owns the compile-time Slots edge. Load only at runtime in the reverse direction.
static func _account():
	return load("res://scripts/meta/account.gd")


static func set_allow_in_script(on: bool) -> void:
	allow_in_script = on
	_index = {}


static func _scripted() -> bool:
	return "--script" in OS.get_cmdline_args() and not allow_in_script


static func index() -> Dictionary:
	if not _index.is_empty():
		return _index
	var d = null
	if not _scripted() and FileAccess.file_exists(_path()):
		d = JSON.parse_string(FileAccess.get_file_as_string(_path()))
	if not d is Dictionary or not d.get("slots") is Array or (d.slots as Array).is_empty():
		d = {"selected": FIRST_ID, "slots": [{"id": FIRST_ID, "name": _default_name(1)}]}
	_index = d
	if find(str(_index.get("selected", ""))).is_empty():
		_index.selected = str(_index.slots[0].id)
	return _index


static func reload_index() -> void:
	_index = {}


static func _save() -> bool:
	if _scripted():
		return true
	var p := _path()
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(_index, " "))
	f.flush()
	var error := f.get_error()
	f.close()
	if error != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(p + ".tmp"), ProjectSettings.globalize_path(p)) == OK


static func _default_name(n: int) -> String:
	return "%s %d" % ["Profil" if preload("res://ui/i18n.gd").lang == "tr" else "Profile", n]


static func list() -> Array:
	return index().slots


static func find(id: String) -> Dictionary:
	for s in index().slots:
		if str(s.id) == id:
			return s
	return {}


static func selected() -> String:
	return str(index().selected)


## The folder that holds slot `id`'s files ("user://" for the first slot).
static func root_of(id: String) -> String:
	if id == FIRST_ID or _scripted():
		return "user://"
	return "user://slots/%s/" % id


static func root() -> String:
	return root_of(selected()) if not _scripted() else "user://"


## A `user://<file>` path of the selected slot. Legacy constants (game.SAVE_PATH, Account.DEFAULT_PATH, …) go through
## this at runtime; the first slot maps them to themselves.
static func at(legacy_path: String) -> String:
	var r := root()
	if r == "user://" or not legacy_path.begins_with("user://"):
		return legacy_path
	DirAccess.make_dir_recursive_absolute(r)
	return r + legacy_path.trim_prefix("user://")


static func select(id: String) -> bool:
	if find(id).is_empty():
		return false
	var previous := selected()
	index().selected = id
	if not _save():
		index().selected = previous
		return false
	_account().reset_shared()
	return true


## A new, empty slot (selected at once); {} when all six are taken.
static func create() -> Dictionary:
	var idx := index()
	if (idx.slots as Array).size() >= MAX:
		return {}
	var n := 1
	while not find("slot_%d" % n).is_empty():
		n += 1
	var s := {"id": "slot_%d" % n, "name": _default_name(n)}
	var previous := selected()
	idx.slots.append(s)
	idx.selected = str(s.id)
	if not _save():
		idx.slots.erase(s)
		idx.selected = previous
		return {}
	_account().reset_shared()
	return s


static func rename(id: String, name: String) -> bool:
	var s := find(id)
	var clean := name.strip_edges().left(24)
	if s.is_empty() or clean == "":
		return false
	var previous := str(s.name)
	s.name = clean
	if not _save():
		s.name = previous
		return false
	return true


## Deletes a slot and all of its files (the last slot cannot go). The first slot's root files are wiped, the slot
## entry stays only if it is the last one.
static func delete(id: String) -> bool:
	var idx := index()
	if (idx.slots as Array).size() <= 1 or find(id).is_empty():
		return false
	var r := root_of(id)
	var previous := idx.duplicate(true)
	idx.slots = (idx.slots as Array).filter(func(s): return str(s.id) != id)
	if find(str(idx.selected)).is_empty():
		idx.selected = str(idx.slots[0].id)
	if not _save():
		_index = previous
		return false
	_account().wipe_profile(r)
	if r != "user://":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(r.path_join("autosave")))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(r))
	_account().reset_shared()
	return true


## The selected slot's account, or a read-only copy of another slot's account (for the profile cards).
static func account_of(id: String):
	var Account = _account()
	if id == selected():
		return Account.shared()
	var p := root_of(id) + "runecraft_account.json"
	if not FileAccess.file_exists(p):
		return Account.memory()
	return Account.open(p).sandbox_copy()
