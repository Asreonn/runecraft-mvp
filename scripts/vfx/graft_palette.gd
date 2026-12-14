extends RefCounted
## Read-only view of compiled carrier branches. A bit per element makes the
## mixture independent of the number of ops emitted by a single donor.
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
var _runes := {}
var _bits := {}
var _colours: Array[Color] = []
var _mixed := {0: Color.TRANSPARENT}
var _tower_masks := {}


func _init(g) -> void:
	for element in Styles.HUES:
		_bits[element] = 1 << _colours.size()
		_colours.append(Styles.HUES[element])
	if g != null and g.get("spec") is Dictionary:
		for rid in g.spec.runes:
			_runes[rid] = _bits.get(g.spec.runes[rid].element,0)


func ops(list: Array) -> int:
	var mask := 0
	for op in list:
		if op is Dictionary: mask |= branch(op)
	return mask


func branch(op: Dictionary) -> int:
	# Some adapters bind params.element to the host. The compiled rune id
	# still identifies the donor, including transforms folded into an op.
	var mask := int(_runes.get(op.get("rune",""),0))
	if mask==0 and op.has("params"):
		mask = int(_bits.get(op.params.get("element",""),0))
	if op.has("slots"):
		for slot in op.slots: mask |= ops(op.slots[slot])
	if op.has("transformed_by"): mask |= ops(op.transformed_by)
	if op.has("patched_by"): mask |= ops(op.patched_by)
	return mask


func carrier(record: Dictionary) -> int:
	var mask := 0
	if record.get("op") is Dictionary: mask |= branch(record.op)
	if record.get("carry") is Array: mask |= ops(record.carry)
	if record.get("subs") is Array: mask |= ops(record.subs)
	if record.has("event_ops"):
		for event in record.event_ops: mask |= ops(record.event_ops[event])
	return mask


func tower(t) -> int:
	if not is_instance_valid(t) or not t.get("compiled") is Dictionary: return 0
	var id: int = t.get_instance_id()
	var cached = _tower_masks.get(id)
	if cached != null and cached.gen==t.rune_gen: return cached.mask
	var mask := ops(t.compiled.ops) if t.compiled.has("ops") else 0
	if _tower_masks.size()>=256: _tower_masks.clear()
	_tower_masks[id] = {"gen":t.rune_gen,"mask":mask}
	return mask


func accent(primary: String, mask: int) -> Color:
	mask &= ~int(_bits.get(primary,0))
	if _mixed.has(mask): return _mixed[mask]
	var sum := Color(0,0,0,0)
	var count := 0
	for i in _colours.size():
		if mask & (1<<i):
			sum += _colours[i]
			count += 1
	var result := sum/float(count)
	_mixed[mask] = result
	return result
