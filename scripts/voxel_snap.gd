extends RefCounted
## Everything in the world sits on the one voxel lattice (user 2026-11-09: "bu voxel bir oyun, her şey world voxel
## grid'e uygun olmalı; dekorlar rotate atmasın" → "küçülme olabilir, rotate olmasın"). 50 voxels = one 2-unit tile,
## so world voxel edges are the multiples of VOX on x and z. Models turn only in quarter steps (their voxel faces stay
## parallel to the world's); scale stays free. Bounds start on a lattice line; odd-sized models have their pivot half a
## voxel off the lattice, so the snap uses the real mesh bounds, not the pivot.
const VOX := 0.04


static func quarter(yaw: float) -> float:
	return roundf(yaw / (PI * 0.5)) * (PI * 0.5)


static func snap_scalar(v: float) -> float:
	return roundf(v / VOX) * VOX


## Shift `origin` so `bounds` (world-space mesh AABB placed at origin) starts on lattice lines in x and z.
static func lattice_shift(bounds: AABB) -> Vector3:
	return Vector3(snap_scalar(bounds.position.x) - bounds.position.x, 0.0, snap_scalar(bounds.position.z) - bounds.position.z)


## Transform for a prop whose model-space mesh bounds are `local`: quarter yaw, same scale, lattice-aligned bounds.
static func xform(local: AABB, xf: Transform3D) -> Transform3D:
	var yaw := quarter(-atan2(xf.basis.x.z, xf.basis.x.x))
	var out := Transform3D(Basis(Vector3.UP, yaw).scaled(xf.basis.get_scale()), xf.origin)
	return out.translated(lattice_shift(out * local))


## Snap a placed node (already in the tree): quarter yaw, bounds on the lattice; scale untouched.
static func node(n: Node3D) -> void:
	n.rotation = Vector3(0.0, quarter(n.rotation.y), 0.0)
	var box := world_bounds(n)
	if box.size == Vector3.ZERO: return
	var shift := lattice_shift(box)
	if n.is_inside_tree(): n.global_position += shift
	else:
		# detached build: bounds were taken in the detached root's space; bring the shift into the parent's space
		var parent := n.get_parent() as Node3D
		n.position += (_chain(parent).basis.inverse() * shift) if parent != null else shift


static func world_bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var inside := n.is_inside_tree()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		var xf: Transform3D = mi.global_transform if inside else _chain(mi)
		var b: AABB = xf * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Transform of `node` up to the top of its (detached) tree.
static func _chain(node: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null:
		if cur is Node3D: xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
