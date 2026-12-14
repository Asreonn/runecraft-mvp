extends RefCounted
## Measure radial reach from every vertex of the submitted solid. Angular
## motion about Y preserves this radius. Expansion and close only reduce it.
const VFX := preload("res://scripts/vfx.gd")
const EL := preload("res://scripts/vfx/vfx_styles.gd").HUES
const BODIES := ["normal","fast","brute","boss","shielded"]


static func measure(g, source = VFX) -> Array:
	var v = source.new()
	g.add_child(v)
	v.setup(g,g.cam)
	v.set_process(false)
	v.set_cosmetics(true)
	var rows := []
	for body in BODIES:
		for el in EL:
			for effect in ["contact","burst","area"]:
				v.kit.clear_all()
				var lower := 0.55
				var upper := 0.9
				match effect:
					"contact": v.hit(Vector3.ZERO,el,false,v._point_opts({"b":v.kit.body(body)}))
					"burst":
						v.burst(Vector3.ZERO,el)
						lower = 1.0
						upper = 1.8
					"area":
						v.area(Vector3.ZERO,1.25,el)
						lower = 2.499
						upper = 2.5
				var reach := 0.0
				for a in v.kit.anims:
					var verts: PackedVector3Array = v.kit.meshes[a.shape].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
					for point in verts: reach = maxf(reach,Vector2(point.x,point.z).length()*a.size)
				rows.append({"effect":effect,"el":el,"enemy":body,"radius":reach,"limit":upper,"minimum":lower})
	g.remove_child(v)
	v.free()
	return rows
