extends RefCounted
## Enemy V3 effects are display-only, pooled, and expire independently of game mechanics.

const VFX := preload("res://scripts/vfx.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")


func run(g, t) -> void:
	t.context = "enemy_fx/api"
	var v: VFX = g.vfx
	v.set_cosmetics(true)
	if g.enemies.is_empty():
		g._spawn("normal", 0.0)
	var enemy: Node3D = g.enemies.back() as Node3D
	enemy.visible = true
	var tower := Node3D.new()
	tower.name = "EnemyFxTowerFixture"
	g.add_child(tower)
	tower.global_position = enemy.global_position + Vector3(3.0, 0.0, 0.0)
	var pos: Vector3 = enemy.global_position

	t.check(t.require_api(v, ["enemy_aura", "enemy_aura_stop", "aura_mark", "zone", "portal_pair",
		"portal_close", "portal_jump", "tower_stop", "tower_slow", "cast_pose", "raise",
		"split_burst", "first_hit_curl"], "enemy VFX facade"), "all Enemy V3 facade methods exist")
	t.check(Styles.data().get("enemy_fx", {}).size() >= 14, "enemy effects have a dedicated data style block")
	t.check(v.enemy_aura(enemy, "blessed", 2.0), "blessed aura starts")
	t.check(int(v.enemy_fx.stats().auras) == 1 and enemy.get_child_count() >= 2, "blessed aura uses attached pooled visuals")
	var blessed_motes_before: int = v.kit.add.emitted
	_advance(v, 2.4)
	t.check(v.kit.add.emitted >= blessed_motes_before + 3, "blessed breath sends up three shared-batch gold motes")
	t.check(v.aura_mark(enemy, "blessed", true), "blessed ally cue turns on")
	t.check(int(v.enemy_fx.stats().marks) == 1, "blessed cue is tracked without an effect node")
	t.check(v.aura_mark(enemy, "blessed", false), "blessed ally cue turns off")
	v.enemy_aura_stop(enemy)
	t.check(int(v.enemy_fx.stats().auras) == 0, "blessed aura stops and releases its meshes")

	t.check(v.enemy_aura(enemy, "marching"), "marching aura starts with its default radius")
	var pulse_before: int = v.kit.total_emits()
	_advance(v, 0.61)
	t.check(v.kit.total_emits() > pulse_before, "marching beat emits its expanding ring")
	t.check(v.aura_mark(enemy, "marching", true), "marching ally cue turns on")
	t.check(v.aura_mark(enemy, "marching", false), "marching ally cue turns off")
	v.enemy_aura_stop(enemy)
	t.check(int(v.enemy_fx.stats().auras) == 0, "marching aura stops")

	var emit_before: int = v.kit.total_emits()
	t.check(v.zone(pos, "oil", 1.5, 0.55), "oil zone starts with the requested radius and lifetime")
	t.check(v.kit.total_emits() > emit_before, "oil zone uses pooled 3D style layers")
	_advance(v, 0.7)

	var portal_id := v.portal_pair(pos, pos + Vector3(2.0, 0.0, 0.0), 0.8)
	t.check(portal_id > 0 and int(v.enemy_fx.stats().portals) == 1, "portal pair returns an active id")
	v.portal_jump(enemy, pos, pos + Vector3(2.0, 0.0, 0.0))
	v.portal_close(portal_id)
	t.check(int(v.enemy_fx.stats().portals) == 0, "portal close releases both doorway rings")
	var expiring_portal := v.portal_pair(pos, pos + Vector3(2.0, 0.0, 0.0), 0.2)
	t.check(expiring_portal > 0, "portal duration is accepted")
	_advance(v, 0.25)
	t.check(int(v.enemy_fx.stats().portals) == 0, "portal pair expires on the VFX clock")

	t.check(v.tower_stop(tower, 0.3), "tower stop snaps on a clock face")
	t.check(int(v.enemy_fx.stats().tower_stops) == 1, "clock visuals stay active for the stop duration")
	_advance(v, 0.35)
	t.check(int(v.enemy_fx.stats().tower_stops) == 0, "clock release flash ends the stopped cue")
	t.check(v.tower_slow(tower, true), "tower slow starts violet wisps")
	t.check(int(v.enemy_fx.stats().tower_slows) == 1, "tower slow is idempotent while in range")
	t.check(v.tower_slow(tower, false), "tower slow stops and returns its wisps")
	t.check(int(v.enemy_fx.stats().tower_slows) == 0, "tower slow leaves no active record")

	t.check(v.cast_pose(enemy, 0.5), "cast pose starts its ground sigil and grave dust")
	t.check(int(v.enemy_fx.stats().casts) == 1, "cast cue remains during the authored pause")
	_advance(v, 0.6)
	t.check(int(v.enemy_fx.stats().casts) == 0, "cast pose ends after its duration")

	var special_before: int = v.kit.total_emits()
	v.raise(pos)
	v.split_burst(pos, 1.0)
	v.split_burst(pos, 0.6)
	v.split_burst(pos, 0.35)
	v.first_hit_curl(enemy)
	t.check(v.kit.total_emits() > special_before, "raise, all split sizes, and first-hit curl create effects")

	t.context = "enemy_fx/cleanup"
	_advance(v, 2.0)
	var warm_nodes := v.get_child_count() + v.kit.get_child_count()
	for i in 200:
		var split_size: float = [1.0, 0.6, 0.35][i % 3]
		v.enemy_aura(enemy, "blessed", 2.0)
		v.aura_mark(enemy, "blessed", true)
		v.aura_mark(enemy, "blessed", false)
		v.enemy_aura_stop(enemy)
		v.zone(pos, "oil", 1.5, 0.4)
		var id := v.portal_pair(pos, pos + Vector3(1.5, 0.0, 0.0), 0.3)
		v.portal_jump(enemy, pos, pos + Vector3(1.5, 0.0, 0.0))
		v.portal_close(id)
		v.tower_stop(tower, 0.2)
		v.tower_slow(tower, true)
		v.tower_slow(tower, false)
		v.cast_pose(enemy, 0.2)
		v.raise(pos)
		v.split_burst(pos, split_size)
		v.first_hit_curl(enemy)
		_advance(v, 1.0)
	_advance(v, 1.0)
	var final_nodes := v.get_child_count() + v.kit.get_child_count()
	var live: Dictionary = v.enemy_fx.stats()
	t.check(live.auras == 0 and live.marks == 0 and live.portals == 0 and live.tower_stops == 0
		and live.tower_slows == 0 and live.casts == 0 and v.kit.anims.is_empty(),
		"200 effect cycles leave no active records or pooled animations", str(live))
	t.check(final_nodes <= warm_nodes + 16, "200 cycles keep pooled node count bounded", "%d -> %d" % [warm_nodes, final_nodes])
	var gone: Node3D = Node3D.new()
	gone.free()
	t.check(not v.enemy_fx._valid(gone), "freed display anchor is ignored without typed-argument errors")
	g.remove_child(tower)
	tower.free()
	t.finish()


func _advance(v: VFX, seconds: float) -> void:
	v.kit.step(seconds)
	v.enemy_fx.step(seconds)
	v._update_fx(seconds)
