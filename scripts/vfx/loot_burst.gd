extends RefCounted
## Loot feel v1 (docs/design/LOOT_FEEL_V1.md §5): a boss / warlord drops its loot in the world before the reward screen —
## a light pillar, a ring shockwave and a fountain of small voxel shards in the five loot colours that arc up, fall back
## and sparkle out. Display only: it never delays or gates the controller (scripts/structures.gd commits synchronously).

const SHARDS := 14
const LIFE := 1.6
const COLOURS := [Color("#86E06C"), Color("#62B4FF"), Color("#C08CFF"), Color("#FFCF5A"), Color("#FFE9A8")]

static var _mats: Dictionary = {}


static func _mat(col: Color, alpha: float) -> StandardMaterial3D:
	var key := "%s|%.2f" % [col.to_html(), alpha]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(col, alpha)
		m.no_depth_test = false
		_mats[key] = m
	return _mats[key]


static func _solid(col: Color) -> StandardMaterial3D:
	var key := "solid|" + col.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = col
		_mats[key] = m
	return _mats[key]


## `at` is the boss position in world space (y is ground level or the actor height; the burst sits on the ground).
static func play(parent: Node3D, at: Vector3, reduced := false) -> Node3D:
	if parent == null or not parent.is_inside_tree():
		return null
	var root := Node3D.new()
	root.name = "LootBurst"
	parent.add_child(root)
	root.global_position = Vector3(at.x, 0.18, at.z)       # on top of the 4-voxel ground
	var gold: Color = COLOURS[3]
	# light pillar: an open additive cylinder that shoots up, holds, thins out
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.42
	cyl.height = 4.6
	cyl.cap_top = false
	cyl.cap_bottom = false
	beam.mesh = cyl
	beam.material_override = _mat(gold, 0.32)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = 2.3
	beam.scale = Vector3(1, 0.05, 1)
	root.add_child(beam)
	var core := MeshInstance3D.new()
	var cyl2 := cyl.duplicate() as CylinderMesh
	cyl2.top_radius = 0.03
	cyl2.bottom_radius = 0.12
	core.mesh = cyl2
	core.material_override = _mat(Color(1, 0.97, 0.85), 0.55)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.position.y = 2.3
	core.scale = Vector3(1, 0.05, 1)
	root.add_child(core)
	# ground ring shockwave
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.7
	tor.outer_radius = 1.0
	ring.mesh = tor
	ring.material_override = _mat(gold, 0.85)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(0.3, 0.12, 0.3)
	ring.position.y = 0.06
	root.add_child(ring)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(beam, "scale", Vector3(1, 1, 1), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "scale", Vector3(1, 1, 1), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(beam, "scale", Vector3(0.15, 1.1, 0.15), 0.6).set_delay(LIFE - 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(core, "scale", Vector3(0.05, 1.15, 0.05), 0.5).set_delay(LIFE - 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ring, "scale", Vector3(3.2, 0.12, 3.2), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "transparency", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	if not reduced:
		# voxel shards: one 0.12 cube each (3 voxels), arcing out and falling back, then winking out
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2i(roundi(at.x * 25.0), roundi(at.z * 25.0)))
		for k in SHARDS:
			var shard := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3.ONE * (0.2 if k % 3 else 0.28)      # 5–7 voxels: reads as a gem at zoom 24
			shard.mesh = box
			var col: Color = COLOURS[k % COLOURS.size()]
			shard.material_override = _solid(col.lightened(0.15))
			shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(shard)
			var glow := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.22
			sph.height = 0.44
			glow.mesh = sph
			glow.material_override = _mat(col, 0.14)
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shard.add_child(glow)
			var ang := TAU * (float(k) + rng.randf() * 0.7) / float(SHARDS)
			var dist := rng.randf_range(0.8, 1.9)
			var peak := rng.randf_range(1.0, 1.8)
			var land := Vector3(cos(ang) * dist, 0.08, sin(ang) * dist)
			var dur := rng.randf_range(0.75, 1.0)
			var spin := Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9))
			tw.tween_method(func(t: float):
				if not is_instance_valid(shard): return
				shard.position = Vector3(land.x * t, land.y + 4.0 * peak * t * (1.0 - t), land.z * t)
				shard.rotation = spin * t,
				0.0, 1.0, dur).set_delay(0.05 + 0.02 * k)
			tw.tween_property(glow, "scale", Vector3.ONE * 1.8, 0.25).set_delay(0.05 + 0.02 * k + dur)
			tw.tween_property(shard, "scale", Vector3.ZERO, 0.25).set_delay(LIFE - 0.25 + 0.01 * k)
	tw.chain().tween_callback(root.queue_free)
	return root
