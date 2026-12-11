extends Node
## Camera and HUD presentation. Simulation speed is multiplied by Game independently of real-time playback.
## 4 Dec (user: "the intros pass far too fast, I cannot read them — wait for a key and pause the game"): an enemy /
## tower intro pauses the simulation (HOLD 0) and stays until Space / Esc / a click; structures get no cinematic —
## a world-anchored panel over the structure (ui/structure_tag.gd) that the X closes (tutorial keeps its cards).
const Card := preload("res://ui/intro_card.gd")
const Tag := preload("res://ui/structure_tag.gd")
const T := preload("res://ui/i18n.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const HOLD := 0.0
const DURATION := 3.4
const OUTRO := 0.3
const GAP := 0.6

var game
var card: Control
var queue: Array[Dictionary] = []
var active: Dictionary = {}
var seen: Dictionary
var observed_pois := {}
var camera: Dictionary
var timer := 0.0
var gap := 0.0
var leaving := false
var tags: Dictionary = {}            # structure kind -> open ui/structure_tag.gd
var _tag_layer: CanvasLayer
var normal_enabled := not "--script" in OS.get_cmdline_args()
var _v3_enemies_synced := false

func setup(g) -> void:
	game = g
	_v3_enemies_synced = false
	seen = {"enemies": {}, "structures": {}, "bodies": {}}
	if not game.is_tutorial():
		var stored = game.account.data.get("seen_intros", {})
		if stored is Dictionary:
			for kind in seen:
				if stored.get(kind) is Dictionary:
					seen[kind] = stored[kind].duplicate()
		if RunV3.active(game):
			_sync_v3_enemies()


func _sync_v3_enemies() -> void:
	_v3_enemies_synced = true
	seen["enemies"] = {}
	if game == null or game.account == null:
		return
	var best: Dictionary = RunV3.bestiary(game.account)
	if bool(game.account.data.get("seen_intros", {}).get("enemies", {}).get("boss", false)):
		seen.enemies["boss"] = true
	for kind in best:
		var row = best[kind]
		if row is Dictionary and bool(row.get("seen", false)):
			seen.enemies[str(kind)] = true

func _setup_card() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	card = Card.new()
	layer.add_child(card)
	card.setup(game.hud)

func enabled() -> bool:
	return game.is_tutorial() or (normal_enabled and not game.dev_map and not game.sandbox
		and bool(game.settings.get("introductions", true)))

func holding() -> bool:
	return not active.is_empty()

func enemy(e) -> void:
	if RunV3.active(game) and str(e.kind) in ["mudling", "mudlet", "rattle"]: return
	if e.visible:
		_offer("enemies", str(e.kind), e.global_position, e)

func tower(t) -> void:
	_offer("bodies", str(t.body_id), t.global_position, t)

func discover(positions: Variant = null) -> void:
	if game.world_rt == null:
		return
	for poi: Dictionary in game.map.get("pois", []):
		if observed_pois.has(poi.id) or (positions != null and poi.cell not in positions):
			continue
		if not game.cell_visible(poi.cell):
			continue
		observed_pois[poi.id] = true
		var kind := str(poi.kind)
		game.runlog.add("structure_discovered", {"poi": str(poi.id), "kind": kind})
		if kind == "merchant":
			if not game.merchants.traveling.has(poi.id):
				game.merchants.discover()
			var merchant: Dictionary = game.merchants.traveling.get(poi.id, {})
			if merchant.is_empty():
				continue
			kind = "merchant_" + str(merchant.get("v2", {}).get("type", merchant.archetype))
		elif game.structures.poi(str(poi.id)).is_empty():
			continue
		var center: Vector3 = game.cell_world(poi.cell)
		if poi.has("footprint"):
			center += Vector3(float(poi.footprint[0]) - 1.0, 0.0, 1.0 - float(poi.footprint[1]))
		if game.is_tutorial():
			_offer("structures", kind, center)
		else:
			_tag(kind, center)

## A structure kind seen for the first time: its world panel (once per kind; closing it marks it seen).
func _tag(kind: String, pos: Vector3) -> void:
	if kind.is_empty() or not enabled() or seen.structures.has(kind) or tags.has(kind):
		return
	if _tag_layer == null:
		_tag_layer = CanvasLayer.new()
		_tag_layer.layer = 2
		add_child(_tag_layer)
	var merchant := kind.begins_with("merchant_")
	var title := T.t("intro_name_" + kind.trim_prefix("merchant_")) if merchant else T.t("structure_" + kind)
	var tag := Tag.new()
	tag.name = "StructureTag_" + kind
	_tag_layer.add_child(tag)
	tag.setup(game.hud, kind, title, T.t("intro_" + kind + "_line"), pos)
	tag.closed.connect(func(id: String):
		tags.erase(id)
		seen.structures[id] = true
		if not game.is_tutorial():
			_save_seen("structures")
		game.runlog.add("intro_finished", {"group": "structures", "id": id}))
	tags[kind] = tag
	game.runlog.add("intro_started", {"group": "structures", "id": kind})


func _offer(group: String, id: String, pos: Vector3, subject: Node3D = null) -> void:
	if group == "enemies" and not _v3_enemies_synced and not game.is_tutorial() and RunV3.active(game):
		_sync_v3_enemies()
	if id.is_empty() or not enabled() or seen[group].has(id):
		return
	if (active.get("group") == group and active.get("id") == id) or queue.any(func(row): return row.group == group and row.id == id):
		return
	queue.append({"group": group, "id": id, "position": pos, "subject": weakref(subject) if subject != null else null,
		"wait": 0.8 if group == "bodies" else 0.0,      # let a new tower finish popping in before the camera arrives
		"grade": int(subject.body_grade) if group == "bodies" and subject != null else 1})

## Structure panels never overlap (UI_RULES): each frame, in screen order, a panel that would cover an earlier one is
## lifted just above it (the panels already follow their structures in ui/structure_tag.gd).
func _layout_tags() -> void:
	for tag in tags.values():
		if is_instance_valid(tag): tag.place()
	var placed: Array[Rect2] = []
	var list: Array = tags.values().filter(func(t): return is_instance_valid(t) and t.visible)
	list.sort_custom(func(a, b): return a.position.y > b.position.y)
	for tag: Control in list:
		var r := Rect2(tag.position, tag.size)
		for _i in 8:
			var hit := false
			for p in placed:
				if r.grow(4.0).intersects(p):
					r.position.y = p.position.y - r.size.y - 6.0
					hit = true
			if not hit:
				break
		tag.position = r.position
		placed.append(r)


func advance(dt: float) -> void:
	if not tags.is_empty():
		_layout_tags()
	if not holding():
		if not enabled():
			queue.clear()
			return
		gap = maxf(0.0, gap - dt)
		if gap > 0.0 or queue.is_empty() or game.hud.menu_open or game.wave_state in ["lost", "travel", "tutorial_won", "resolve"] \
				or _reward_modal_open():
			return
		if float(queue[0].get("wait", 0.0)) > 0.0:
			queue[0].wait = float(queue[0].wait) - dt
			return
		var row: Dictionary = queue.pop_front()
		if not _subject_ready(row):
			return
		_begin(row)
	if game.wave_state in ["lost", "travel", "tutorial_won"]:
		_abort()                  # review 2026-12-02: never hold over run end or map travel
		return
	if not enabled() and not leaving:
		dismiss()
	timer += dt
	if not leaving:
		var ref: WeakRef = active.subject
		var subject = ref.get_ref() if ref != null else null
		if is_instance_valid(subject) and (active.group != "enemies" or subject.alive and subject.visible):
			active.position = subject.global_position
		game.cam_rig.follow_intro(active.position, 14.0)
		card.subject = active.position + Vector3.UP
		card.update_intro(timer)
		# no timeout: the card waits for the player (Space / Esc / click → dismiss)
	elif timer >= OUTRO:
		_finish()

## A reward / reveal modal (camp resolution, boss relic, receipt) is never closed by an intro: the intro waits.
func _reward_modal_open() -> bool:
	if game.structures == null or not game.structures.is_open():
		return false
	return not str(game.structures.meta().decision.get("mode", "")) in ["structure", "seraph"]


## An enemy that died or leaked while queued is not introduced (and its kind stays unseen).
func _subject_ready(row: Dictionary) -> bool:
	if row.group != "enemies":
		return true
	var ref: WeakRef = row.subject
	if ref == null:
		return true                      # position-only offer (no live subject to lose)
	var subject = ref.get_ref()
	return is_instance_valid(subject) and subject.alive and subject.visible and not subject.leaked


## Drop the queue and end any running intro at once (map travel, save load, run end).
func cancel_all() -> void:
	for tag in tags.values():
		if is_instance_valid(tag): tag.queue_free()
	tags.clear()
	queue.clear()
	_abort()


func _abort() -> void:
	if not holding():
		return
	var row := active
	active = {}
	leaving = false
	gap = GAP
	game.runlog.add("intro_finished", {"group": row.group, "id": row.id})
	if is_instance_valid(game.cam_rig): game.cam_rig.end_intro()
	if card != null: card.finish()
	if game.structures != null: game.structures.resume_intro()


## Mark already visible structures as observed without an intro (a loaded run).
func observe_silently() -> void:
	if game.world_rt == null:
		return
	for poi: Dictionary in game.map.get("pois", []):
		if game.cell_visible(poi.cell):
			observed_pois[poi.id] = true


func _begin(row: Dictionary) -> void:
	if card == null: _setup_card()
	active = row
	timer = 0.0
	leaving = false
	seen[row.group][row.id] = true
	if not game.is_tutorial():
		if RunV3.active(game) and row.group == "enemies" and row.id != "boss":
			RunV3.note_seen(RunV3.bestiary(game.account), str(row.id))
			game.account.save()
		else:
			_save_seen(str(row.group))
	camera = game.cam_rig.begin_intro()
	game.get_viewport().gui_cancel_drag() # slots retain ownership until a successful drop
	game.selected_body = -1
	game.drop_tower = null
	game.selected_camp = -1
	game.structures.suspend_intro()
	game.hud.close_intro_panels()
	card.subject = Vector3(row.position) + Vector3.UP
	card.begin(row)
	game.runlog.add("intro_started", {"group": row.group, "id": row.id})

func _save_seen(group: String) -> void:
	if RunV3.active(game):
		var saved: Dictionary = game.account.data.get("seen_intros", {}).duplicate(true) if game.account.data.get("seen_intros") is Dictionary else {}
		saved[group] = seen[group].duplicate(true)
		game.account.data["seen_intros"] = saved
	else:
		game.account.data["seen_intros"] = seen.duplicate(true)
	game.account.save()


func dismiss() -> void:
	if not holding() or leaving:
		return
	leaving = true
	timer = 0.0
	game.cam_rig.restore_intro(camera)
	card.leave()

func _finish() -> void:
	var row := active
	active = {}
	leaving = false
	gap = GAP
	game.cam_rig.end_intro()
	card.finish()
	game.structures.resume_intro()
	if game.tutorial != null and game.tutorial.scripted(): game.tutorial._present()
	game.runlog.add("intro_finished", {"group": row.group, "id": row.id})

func _input(event: InputEvent) -> void:
	if not holding():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		dismiss()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ESCAPE]:
		dismiss()
	get_viewport().set_input_as_handled()
