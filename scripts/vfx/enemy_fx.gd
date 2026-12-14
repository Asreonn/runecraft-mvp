extends RefCounted
## Display lifetimes only. Persistent rings are parented to their owners.
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
var kit: Kit
var _auras := {}
var _marks := {}
var _portals := {}
var _stops := {}
var _slows := {}
var _casts := {}
var _id := 0
var _expired: Array = []


func setup(_owner, renderer: Kit, _game) -> void:
	kit = renderer


func _valid(actor) -> bool:
	return is_instance_valid(actor) and actor.is_inside_tree() and not actor.is_queued_for_deletion()


func _release(table: Dictionary, id) -> void:
	if not table.has(id): return
	var rec: Dictionary = table[id]
	for n in rec.nodes: kit.release(n)
	table.erase(id)


func enemy_aura(e: Node3D, status: String, tiles := -1.0) -> bool:
	if not _valid(e) or not kit.cosmetics or status not in ["blessed","marching"]: return false
	if tiles<=0:
		var def = e.get("aura")
		tiles = float(def.get("radius",2.0)) if def is Dictionary else 2.0
	var id := e.get_instance_id()
	var r := tiles*2.0
	var gold := status=="blessed"
	if _auras.has(id) and _auras[id].gold==gold and is_equal_approx(r,_auras[id].r): return true
	_release(_auras,id)
	var el := "light" if gold else "fire"
	var outer := kit.attach(e,"rim",el,Vector3.UP*0.055,Vector3(r,0.5,r))
	var inner := kit.attach(e,"frame",el,Vector3.UP*0.06,Vector3.ONE*0.48)
	_auras[id] = {"actor":e,"nodes":[outer,inner],"r":r,"gold":gold,"next":kit.time+(2.4 if gold else 0.6),"end":INF}
	return true


func enemy_aura_stop(e: Node3D) -> void:
	if is_instance_valid(e): _release(_auras,e.get_instance_id())


func aura_mark(e: Node3D, status: String, on: bool) -> bool:
	if not _valid(e) or status not in ["blessed","marching"]: return false
	var key := str(e.get_instance_id())+status
	if not on:
		_marks.erase(key)
		return true
	if not kit.cosmetics: return false
	_marks[key] = {"actor":e,"c":Styles.HUES.light if status=="blessed" else Styles.HUES.fire,"nodes":[],"end":INF}
	return true


func zone(at: Vector3, kind: String, tiles: float, dur: float) -> bool:
	if not kit.cosmetics or dur<=0 or tiles<=0: return false
	var c := Color("#483261") if kind=="oil" else Styles.HUES.poison
	at.y = kit.ground_y(at)
	kit.stroke("rim",at,c,tiles*2,dur,Kit.HOLD)
	kit.stroke("rim",at,c,tiles*1.45,dur,Kit.ROTATE)
	return true


func portal_pair(a: Vector3, b: Vector3, dur: float) -> int:
	if not kit.cosmetics or dur<=0: return -1
	_id += 1
	_portals[_id] = kit.time+dur
	kit.stroke("swirl",a,Styles.HUES.electric,0.83,dur,Kit.ROTATE)
	kit.stroke("swirl",b,Styles.HUES.arcane,0.83,dur,Kit.ROTATE)
	return _id


func portal_jump(_e: Node3D, a: Vector3, b: Vector3) -> void:
	kit.play("unsummon",a,"electric")
	kit.play("summon",b,"arcane")


func _anchor(table: Dictionary, actor: Node3D, shape: String, el: String, y: float, duration: float) -> bool:
	if not _valid(actor) or duration<=0 or not kit.cosmetics: return false
	var id := actor.get_instance_id()
	if not table.has(id):
		var n := kit.attach(actor,shape,el,Vector3.UP*y,Vector3.ONE*0.9)
		table[id] = {"nodes":[n],"actor":actor}
	table[id].end = kit.time+duration
	return true


func tower_stop(t: Node3D, dur: float) -> bool:
	if not _anchor(_stops,t,"rim","light",1.78,dur): return false
	var nodes: Array = _stops[t.get_instance_id()].nodes
	if nodes.size()==1:
		nodes.append(kit.attach(t,"ray","light",Vector3.UP*1.78,Vector3(0.055,0.055,0.71)))
		var hand := kit.attach(t,"ray","light",Vector3.UP*1.78,Vector3(0.062,0.062,0.49))
		hand.rotation.y = 2.14
		nodes.append(hand)
	return true


func tower_slow(t: Node3D, on: bool) -> bool:
	if not _valid(t): return false
	if on: return _anchor(_slows,t,"swirl","electric",0.83,INF)
	_release(_slows,t.get_instance_id())
	return true


func cast_pose(e: Node3D, dur: float) -> bool:
	if not _anchor(_casts,e,"frame","electric",0.06,dur): return false
	kit.stroke("chips",Vector3.ZERO,Styles.HUES.electric,0.81,dur,Kit.UP,0,0.9,0,e)
	return true


func raise_at(at: Vector3) -> void:
	kit.play("raise",at,"electric")


func split_burst(at: Vector3, size: float) -> void:
	kit.stroke("chips",at,Styles.HUES.physical,clampf(size,0.24,1.2),0.36,Kit.FOUNTAIN,0,0.32)


func first_hit_curl(e: Node3D) -> void:
	if _valid(e): kit.stroke("swirl",Vector3.ZERO,Styles.HUES.physical,0.69,0.32,Kit.PINCH,0,0,0,e)


func busy() -> bool:
	return not (_portals.is_empty() and _auras.is_empty() and _marks.is_empty() and _stops.is_empty() and _slows.is_empty() and _casts.is_empty())


func step(_dt: float) -> void:
	if not busy(): return
	for id in _portals:
		if kit.time>=_portals[id]: _expired.append(id)
	for id in _expired: _portals.erase(id)
	_expired.clear()
	_prune(_auras)
	_prune(_marks)
	_prune(_stops,true)
	_prune(_slows)
	_prune(_casts)
	for key in _marks:
		var m: Dictionary = _marks[key]
		if m.actor.visible: kit.stamp("frame",m.actor.global_position+Vector3.UP*0.04,Basis.from_scale(Vector3.ONE*0.24),m.c)
	for id in _auras:
		var rec: Dictionary = _auras[id]
		if kit.time+0.00001<rec.next: continue
		rec.next = kit.time+(2.4 if rec.gold else 0.6)
		if not rec.actor.visible: continue
		var at: Vector3 = rec.actor.global_position
		kit.stroke("rim",at+Vector3.UP*0.07,Styles.HUES.light if rec.gold else Styles.HUES.fire,rec.r,0.39,Kit.EXPAND)
		if rec.gold:
			for i in 3:
				kit.stroke("gem",at+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3)*0.56,Styles.HUES.light,0.135,0.47,Kit.UP,0,0.84)


func _prune(table: Dictionary, release_flash := false) -> void:
	for id in table:
		var rec: Dictionary = table[id]
		if not _valid(rec.actor) or kit.time>=rec.end:
			_expired.append(id)
			if release_flash and _valid(rec.actor): kit.play("impact",rec.actor.global_position+Vector3.UP*1.78,"light")
	for id in _expired: _release(table,id)
	_expired.clear()


func stats() -> Dictionary:
	return {"auras":_auras.size(),"marks":_marks.size(),"tower_stops":_stops.size(),"tower_slows":_slows.size(),"portals":_portals.size(),"casts":_casts.size()}


func clear() -> void:
	for table in [_auras,_marks,_stops,_slows,_casts]:
		for id in table.keys(): _release(table,id)
	_portals.clear()
