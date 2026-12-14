extends RefCounted
const Probe := preload("res://tools/vfx_size_probe.gd")
const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")

func run(g, t) -> void:
	t.context = "vfx_sizes"
	var rows: Array = Probe.measure(g)
	t.check(rows.size()==Probe.BODIES.size()*Probe.EL.size()*3,"full size matrix")
	for row in rows:
		t.check(row.radius>0.0 and row.radius<=row.limit+0.001 and row.radius>=row.minimum,"measured "+row.effect+" "+row.el,str(row))
	var v := VFX.new(); g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	var e := preload("res://scripts/enemy.gd").new()
	g.add_child(e)
	var calls := [0]
	v.lava_blob(Vector3.ZERO, e, 0.6, func(): calls[0] += 1)
	v._update_movers(0.59)
	t.check(calls[0] == 0 and v.movers.size() == 1 and v.movers[0].to == v.hit_point(e), "resized summon projectile preserves flight and aims at body")
	v._update_movers(0.01); v._update_movers(1.0)
	t.check(calls[0] == 1, "resized projectile delivers gameplay exactly once")
	g.remove_child(e); e.free(); g.remove_child(v); v.free()
	t.finish()
