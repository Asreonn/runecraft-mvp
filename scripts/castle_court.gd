extends Node3D
## Run v3 castle court (Claude, 9 Dec 2026). User: "opening the temple letters adds a temple-shaped structure that fits
## the castle; merchants are added to the castle nicely too — never the structures found in the world" and "not stuck
## flat onto the castle, not random buildings thrown around: connected — a small path to the castle, small houses".
## So the court is ONE fixed composition in the castle's own frame (f = toward the road / gate, s = across it), built
## from castle5 pieces (production/units/pipeline/castle5_court.py):
##   wings      beside the castle on its flanks (0, ±3), front turned to the road like the gate — temple on one flank
##              (temple letters, EV_M2), mine on the other (mine / blood letters, EV_M4)
##   street     a flagstone street across the forecourt (2, ±1..±3) from the gate to each wing, a lamp pair at its door
##   houses     one small house behind each wing (−2, ±3)
##   bazaar     the map's travelling merchants set up booths facing each other on both sides of the road just outside
##              the gate (3, ±1), (4, ±1) — rising out of the ground as the map starts; clicking one opens it
## A slot on a cliff, water or another level stays empty (never a random substitute). View + click only.

const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const Dressing := preload("res://scripts/structure_dressing.gd")
const WB := preload("res://scripts/world_builder.gd")
const FT := preload("res://scripts/meta/faith_tree.gd")
const T := preload("res://ui/i18n.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const SealLooks := preload("res://scripts/seal_looks.gd")
const Duet := preload("res://scripts/duet_models.gd")

## Letter groups that build a castle wing (faith tree node -> castle5 model, model front = −X); index = flank (+s, −s).
const ANNEXES := [
	{"id": "temple", "nodes": ["EV_M2"], "model": "castle5_temple"},
	{"id": "mine", "nodes": ["EV_M4"], "model": "castle5_mine"},
]
const BOOTH_SLOTS := [Vector2i(3, 1), Vector2i(3, -1), Vector2i(4, 1), Vector2i(4, -1)]
const ARRIVE_S := 0.9
const STAGGER_S := 0.45

var game
var annexes: Dictionary = {}        # annex id -> Node3D
## merchants v4 profession -> the castle-style booth model it sets up (castle5_court.py has four booths; the old type
## names stay valid for saves from before v4)
const BOOTH := {"tower_merchant": "smith", "blacksmith": "smith", "rune_merchant": "runesmith", "packer": "packer",
	"gambler": "keeper", "money_changer": "keeper", "priest": "keeper",
	"smith": "smith", "runesmith": "runesmith", "keeper": "keeper"}
var caravans: Dictionary = {}       # merchant id -> booth Node3D
var lot: Array[Vector2i] = []       # booth cells (bazaar street), in BOOTH_SLOTS order, valid ones only
var _f := Vector2i(-1, 0)           # castle -> road
var _s := Vector2i(0, 1)            # across the road
var _road := {}
var _pending_arrival: Array = []
var _arrival_note := ""
var _rising: Array = []


func setup(g) -> void:
	game = g
	name = "CastleCourt"
	var m: Dictionary = game.map
	_f = WB.castle5_gate_dir(m)
	_s = Vector2i(-_f.y, _f.x)
	for p in m.get("path", []):
		_road[Vector2i(p)] = true
	for b: Vector2i in BOOTH_SLOTS:
		var cell := _at(b.x, b.y)
		if _ok(cell): lot.append(cell)
	_place_annexes()


## Castle-frame cell: `a` cells toward the road, `b` cells across it.
func _at(a: int, b: int) -> Vector2i:
	return Vector2i(game.map.castle) + _f * a + _s * b


func _wpos(a: float, b: float) -> Vector3:
	var c: Vector3 = game.cell_world(Vector2i(game.map.castle))
	var fw := Vector3(_f.x, 0.0, -_f.y) * 2.0
	var sw := Vector3(_s.x, 0.0, -_s.y) * 2.0
	return c + fw * a + sw * b


## A slot is usable when it is on the map, on the castle's level and not the road (trees and decor are cleared).
func _ok(cell: Vector2i) -> bool:
	if not game.in_map(cell) or _road.has(cell): return false
	if game.cell_level(cell) != game.cell_level(Vector2i(game.map.castle)): return false
	if cell in game.map.get("river", []): return false
	return true


## Yaw that turns a castle5 piece's −X front along `dir` (a castle-frame cell direction).
static func _yaw_front(dir: Vector2i) -> float:
	var d := Vector3(dir.x, 0.0, -dir.y).normalized()
	return atan2(d.z, -d.x)


static func annex_owned(account, a: Dictionary) -> bool:
	if account == null: return false
	for id in a.get("nodes", []):
		if FT.owned(account, str(id)): return true
	return false


## The wings this account has earned.
static func earned(account) -> Array:
	var out: Array = []
	for a: Dictionary in ANNEXES:
		if annex_owned(account, a): out.append(a)
	return out


func _seen() -> Array:
	var acc = game.account
	if acc == null or not acc.data.get("v3") is Dictionary: return []
	if not acc.data.v3.get("annex_seen") is Array: acc.data.v3["annex_seen"] = []
	return acc.data.v3.annex_seen


func _place_annexes() -> void:
	var seen := _seen()
	var fresh: Array = []
	for i in ANNEXES.size():
		var a: Dictionary = ANNEXES[i]
		if not annex_owned(game.account, a): continue
		var side := 1 if i == 0 else -1
		var cell := _at(0, 3 * side)
		if not _ok(cell): continue
		var n := _piece(str(a.model), cell, _wpos(0, 3 * side), _yaw_front(_f))
		n.name = "Annex_" + str(a.id)
		annexes[str(a.id)] = n
		# the street from the gate forecourt to the wing's door, lamps at the door, a house behind the wing
		for b in range(1, 4):
			var sc := _at(2, b * side)
			if _ok(sc) and sc != WB.castle5_market_cell(game.map):
				_piece("castle5_path", sc, _wpos(2, b * side), _yaw_front(_s))
		for k in [-1, 1]:
			var lamp_cell := _at(1, 3 * side)
			_piece("castle5_lamp", lamp_cell, _wpos(1.0, 3.0 * side + 0.42 * k), 0.0, false)
		var hc := _at(-2, 3 * side)
		if _ok(hc):
			_piece("castle5_house_a" if side > 0 else "castle5_house_b", hc, _wpos(-2, 3 * side), _yaw_front(_s * side))
		if not seen.has(str(a.id)):
			fresh.append(str(a.id))
	if not fresh.is_empty() and not game.dev_map and not game.is_tutorial():
		for id in fresh:
			seen.append(id)
			_rising.append({"id": id, "t": -0.6 - 0.5 * _rising.size()})
			annexes[id].visible = false
		if game.account.persistent(): game.account.save()


## One castle5 piece at world point `at` on `cell` (claimed: never a tower spot; its decor cleared).
func _piece(model: String, cell: Vector2i, at: Vector3, yaw: float, claim := true) -> Node3D:
	var n := GLB.instance("props/v2/%s.glb" % model)
	n.set_meta("cell", cell)
	n.position = at
	# Court streets lie on flat grass. The top-pivoted paving would otherwise
	# share the ground plane and flicker at every camera angle.
	if model == "castle5_path" and n.has_meta("duet_file"):
		n.position.y += VoxelSnap.VOX
	n.rotation.y = yaw
	add_child(n)
	Dressing.attach_idle(n, "v2/" + model)
	VoxelSnap.node(n)
	n.set_meta("home", n.position)
	if claim and game.wb != null:
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				if game.wb.has_method("clear_decor"): game.wb.clear_decor(cell + Vector2i(ox, oy))
		game.wb.take_cell(cell)
		game.wb.buildable_all.erase(cell)
	return n


# ------------------------------------------------------------------ bazaar street

## The map's travelling merchants set up their booths; `animate` raises them out of the ground (a new map).
func arrive(animate: bool) -> void:
	for id in caravans.keys():
		caravans[id].queue_free()
	caravans.clear()
	_pending_arrival.clear()
	var ms: Array = game.merchants.v3_merchants() if game.merchants != null else []
	var names: Array = []
	for i in mini(ms.size(), lot.size()):
		var m: Dictionary = ms[i]
		var cell: Vector2i = lot[i]
		var rel := cell - Vector2i(game.map.castle)
		var b := rel.x * _s.x + rel.y * _s.y
		var a := rel.x * _f.x + rel.y * _f.y
		# counter (−X front) faces the road
		var n := _piece("castle5_booth_%s" % str(BOOTH.get(str(m.get("type", "")), "smith")), cell, _wpos(a, b), _yaw_front(-_s * signi(b)))
		n.name = "Booth_" + str(m.id)
		var rich_rel := "props/v2/castle5_booth_rich_ov_%s.glb" % str(BOOTH.get(str(m.get("type", "")), "smith"))
		if SealLooks.has(game, "bazaar_expensive") and not Duet.binding(rich_rel).is_empty():
			var ov := GLB.instance(rich_rel)                # display only: coins, price board, guard
			ov.name = "SealRich"
			n.add_child(ov)
		caravans[str(m.id)] = n
		names.append(T.t(str(m.get("name_key", "merchant_traveling"))))
		if animate:
			n.visible = false
			_pending_arrival.append({"id": str(m.id), "to": n.position, "t": -STAGGER_S * i})
	_arrival_note = T.t("court_caravan", {"names": ", ".join(names)}) if animate and not names.is_empty() and not game.is_tutorial() else ""


## The merchant whose wagon is under the screen point ("" if none).
func caravan_at_screen(screen_pos: Vector2) -> String:
	var cam: Camera3D = game.get_viewport().get_camera_3d()
	if cam == null: return ""
	var from: Vector3 = cam.project_ray_origin(screen_pos)
	var dir: Vector3 = cam.project_ray_normal(screen_pos)
	var best := ""
	var best_d := INF
	for id in caravans:
		var n: Node3D = caravans[id] if is_instance_valid(caravans[id]) else null
		if n == null or not n.visible: continue
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		if first: continue
		var hit: Variant = box.intersects_ray(from, dir)
		if hit != null and from.distance_to(hit as Vector3) < best_d:
			best_d = from.distance_to(hit as Vector3)
			best = str(id)
	return best


func _holding() -> bool:
	if game.wave_state == "travel": return true
	return game.intros != null and game.intros.has_method("holding") and game.intros.holding()


func _process(dt: float) -> void:
	if _pending_arrival.is_empty() and _rising.is_empty(): return
	if _holding(): return
	if _arrival_note != "" and not _pending_arrival.is_empty():
		game.notify_key("court_caravan", _arrival_note)       # once, as the first wagon rolls in
		_arrival_note = ""
	for p: Dictionary in _pending_arrival.duplicate():
		p.t = float(p.t) + dt
		var n: Node3D = caravans.get(p.id)
		if n == null or not is_instance_valid(n):
			_pending_arrival.erase(p)
			continue
		if float(p.t) < 0.0: continue
		var k := clampf(float(p.t) / ARRIVE_S, 0.0, 1.0)
		if not n.visible:
			n.visible = true
			if game.vfx != null: game.vfx.ring(p.to, Color("#E8C46A"), 1.4, 0.4)
		n.position = p.to - Vector3(0, 1.9 * pow(1.0 - k, 2.0), 0)        # the booth is raised out of the ground
		if k >= 1.0:
			n.position = p.to
			_pending_arrival.erase(p)
			if game.get("audio") != null and game.audio.has_method("play"): game.audio.play("world.merchant_hello")
	for r: Dictionary in _rising.duplicate():
		r.t = float(r.t) + dt
		var a: Node3D = annexes.get(r.id)
		if a == null or not is_instance_valid(a):
			_rising.erase(r)
			continue
		if float(r.t) < 0.0: continue
		var to: Vector3 = a.get_meta("home")
		var k2 := clampf(float(r.t) / 1.2, 0.0, 1.0)
		if not a.visible:
			a.visible = true
			if game.vfx != null: game.vfx.ring(to, Color("#E8C46A"), 2.2, 0.6, true)
			game.notify_key("court_annex", T.t("court_annex", {"name": T.t("court_annex_" + str(r.id))}))
		a.position = to - Vector3(0, 2.2 * pow(1.0 - k2, 2.0), 0)
		if k2 >= 1.0:
			a.position = to
			VoxelSnap.node(a)
			_rising.erase(r)
