extends RefCounted
## Seal looks (TODO_DUET 18 Dec 2026, "mühür görünümleri"): the difficulty seals of the current map (`v3.seal_mods`)
## show on the map. Display only: no cell is taken, no path or stat changes, and every piece falls back to the plain
## look when its model binding is missing. Models: production/duet/structures/seals/ (seallib.py and three builders).
##   hp30             camp rack/supplies/banner -> armor rack, shield pile, war banner; gate overlay; trampled ring
##   shield_escort    camp barricades -> pavise row; gate overlay (shields on the doors)
##   double_champion  camp totem -> champion totem, command tent -> grand tent; gate overlay (skull standards)
##   night            camp gate braziers/lanterns overlay; castle lit windows + braziers; fireflies (meadow)
##   castle15         damaged castle5 (holes, scaffold, torn banners); thin smoke from the roof
##   two_entries      broken second gate in the castle court; broken barricade where the two roads merge
##   bazaar_expensive coins, price board and a guard on every stall/booth; locked chest at the castle stall
##   every seal       one standing stone with the seal's glyph in front of the castle gate
## Still pending (other thread is redoing tiles): fast_swarm stone roads, no_terrain dry plain, moon-glint water.
const RunV3 := preload("res://scripts/run_v3.gd")
const Duet := preload("res://scripts/duet_models.gd")
const GLB := preload("res://scripts/glb.gd")

const KNOWN := ["hp30", "fast_swarm", "shield_escort", "double_champion", "two_entries", "castle15", "night",
	"no_terrain", "bazaar_expensive"]

const CAMP_SWAPS := {
	"hp30": {
		"props/v2/camp4_rack.glb": "props/v2/camp4_armor_rack.glb",
		"props/v2/camp4_supplies.glb": "props/v2/camp4_shield_pile.glb",
		"props/v2/camp4_banner.glb": "props/v2/camp4_war_banner.glb",
	},
	"shield_escort": {
		"props/v2/camp4_barricade.glb": "props/v2/camp4_pavise_row.glb",
		"props/v2/camp4_barricade_b.glb": "props/v2/camp4_pavise_row.glb",
	},
	"double_champion": {
		"props/v2/camp4_totem.glb": "props/v2/camp4_champion_totem.glb",
		"props/v2/camp4_command_tent.glb": "props/v2/camp4_command_tent_grand.glb",
	},
}
## One overlay per gate (they share the same free cells); the heavier seal wins.
const GATE_ORDER := [["double_champion", "champion"], ["shield_escort", "shield"], ["hp30", "hp30"], ["night", "night"]]
const GATE_LETTER := {"props/v2/camp4_gate.glb": "a", "props/v2/camp4_gate_b.glb": "b", "props/v2/camp4_gate_c.glb": "c"}
const BOOTH_KINDS := ["smith", "keeper", "packer", "runesmith"]


## Active seal ids of the map being shown ("bazaar_closed" from old saves reads as bazaar_expensive).
static func mods(game) -> Array:
	if game == null or not is_instance_valid(game) or game.get("campaign") == null:
		return []
	var run = game.campaign.get("run")
	if not (run is Dictionary):
		return []
	var sm = run.get("v3", {}).get("seal_mods", []) if run.get("v3") is Dictionary else []
	if not (sm is Array) or sm.is_empty():
		var vm = run.get("modifiers", {}).get("v3_map", {})
		sm = vm.get("seal_mods", []) if vm is Dictionary else []
	var out: Array = []
	for id in (sm if sm is Array else []):
		var s := "bazaar_expensive" if str(id) == "bazaar_closed" else str(id)
		if s in KNOWN and s not in out:
			out.append(s)
	return out


static func has(game, id: String) -> bool:
	return id in mods(game)


static func _bound(rel: String) -> bool:
	return not Duet.binding(rel).is_empty()


## The camp piece to show for logical key `rel` (callers keep `rel` itself as the piece's meta, so ruins still work).
static func camp_rel(game, rel: String) -> String:
	for id in mods(game):
		var to: String = CAMP_SWAPS.get(id, {}).get(rel, "")
		if to != "" and _bound(to):
			return to
	return rel


## Overlay on a camp gate root (identity child: same turn/scale as the gate, so it lines up voxel for voxel).
static func dress_gate(game, gate: Node3D, gate_rel: String) -> void:
	var letter: String = GATE_LETTER.get(gate_rel, "")
	if letter == "":
		return
	var active := mods(game)
	for pair in GATE_ORDER:
		if pair[0] in active:
			var rel := "props/v2/camp4_gate_ov_%s_%s.glb" % [pair[1], letter]
			if _bound(rel):
				_child(gate, rel, "SealGate")
			return


## Camp ground: trampled, darker earth ring around the gate (hp30), fireflies at night in the meadow.
static func dress_camp(game, n: Node3D, gate_local: Vector3) -> void:
	var active := mods(game)
	if "hp30" in active and _bound("props/v2/seal_trampled_ring.glb"):
		var ring := _child(n, "props/v2/seal_trampled_ring.glb", "SealRing")
		ring.position = gate_local
	if "night" in active and _biome(game) == "meadow":
		var f := fireflies(10, 2.4)
		f.position = gate_local + Vector3(0, 0.6, 0)
		n.add_child(f)


## Castle5 model key for the seals (castle15 -> damaged keep), or "" to keep the caller's choice.
static func castle_rel(game, biome: String) -> String:
	if not has(game, "castle15"):
		return ""
	var b := "props/v2/castle5_damaged_%s.glb" % biome
	if _bound(b):
		return b
	return "props/v2/castle5_damaged.glb" if _bound("props/v2/castle5_damaged.glb") else ""


## Lights, smoke and fireflies on the castle node (children, so they turn with it). `damaged` = castle15 keep shown.
static func dress_castle(game, castle: Node3D, damaged: bool) -> void:
	var active := mods(game)
	if "night" in active:
		var rel := "props/v2/castle5_damaged_night_lights.glb" if damaged else "props/v2/castle5_night_lights.glb"
		if _bound(rel):
			_child(castle, rel, "SealNightLights")
		if _biome(game) == "meadow":
			var f := fireflies(16, 5.0)
			f.position = Vector3(0, 1.0, 0)
			castle.add_child(f)
	if damaged:
		# the two roof holes of castle5_damaged (castle_seals.py: voxels x 17-21 / 35-39, y 15-20, z 34 of 56x56;
		# turn -1, scale 0.91429 -> model -X is the gate side)
		for z in [-1.03, 1.03]:
			var s := smoke()
			s.position = Vector3(-1.2, 3.9, z)
			castle.add_child(s)


## Seal standing stones: one per active seal, flanking the road in front of the castle gate.
## `cells` are free court cells (caller checks); returns the nodes added under `parent`.
static func castle_stones(game, parent: Node3D, spots: Array, face_yaw: float) -> Array:
	var out: Array = []
	var i := 0
	for id in mods(game):
		var rel := "props/v2/seal_stone_%s.glb" % id
		if i >= spots.size() or not _bound(rel):
			continue
		var n := GLB.instance(rel)
		n.name = "SealStone_" + id
		n.set_meta("seal", id)
		n.position = spots[i]
		n.rotation.y = face_yaw
		parent.add_child(n)
		out.append(n)
		i += 1
	return out


## Display-only firefly swarm: tiny warm emissive cubes drifting slowly (VFX V4 style: solid facets, no sprites).
static func fireflies(count: int, radius: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "SealFireflies"
	p.amount = count
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.2
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(0.75, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	p.mesh = _cube(0.05, Color(1.0, 0.86, 0.45), 2.5)
	return p


## Thin grey smoke column of small cubes rising from a roof hole.
static func smoke() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "SealSmoke"
	p.amount = 14
	p.lifetime = 3.6
	p.preprocess = 3.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3(0.05, 0.0, 0.0)
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.5
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.5))
	curve.add_point(Vector2(0.6, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	p.mesh = _cube(0.2, Color(0.58, 0.56, 0.54), 0.0)
	return p


static func _cube(size: float, col: Color, glow: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 1.0
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = glow
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	return m


static func _child(parent: Node3D, rel: String, name: String) -> Node3D:
	var n := GLB.instance(rel)
	n.name = name
	n.set_meta("seal_look", rel)
	parent.add_child(n)
	return n


static func _biome(game) -> String:
	if game == null or game.get("map") == null:
		return ""
	var v3 = game.map.get("v3")
	return RunV3.normalize_biome(str(v3.biome)) if v3 is Dictionary and v3.has("biome") else ""
