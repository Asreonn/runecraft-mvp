extends RefCounted
## Deterministic, data-driven port of the supplied Python rune resolver.
## Dictionaries and arrays intentionally retain insertion order and shared op references.

var locale_id: String = "tr"
var _locale: Dictionary = {}
var _locale_reference: Dictionary = {}
var locale_keys_used: Dictionary = {}
var _verb_keys: Dictionary = {"": "default"}

var spec: Dictionary
var blessing: Dictionary
## Summon families: the host runtime at depth 0, mini summons when grafted (decision 16).
const SUMMONS := ["SummonVolcano", "SummonGolem", "SummonHive", "MeteorCall"]
var _token := RegEx.new()
var _node_token := RegEx.new()
var _whitespace := RegEx.new()
var _nonprintable := RegEx.new()

func _init(spec_path: String = "") -> void:
	set_locale(get_script().resource_path.get_base_dir().path_join("locale/tr.json"))
	if spec_path.is_empty():
		spec_path = get_script().resource_path.get_base_dir().path_join("data/rune_mechanics_v1.json")
	var data = preload("res://scripts/data_override.gd").load_json(spec_path)
	assert(data is Dictionary, _t("spec_load", {"path": spec_path}))
	spec = data
	blessing = preload("res://scripts/data_override.gd").load_json("res://data/structures_v1.json").get("blessing", {})
	for rid in spec.runes:
		var r: Dictionary = spec.runes[rid]
		r.id = rid
		r.ability_by_id = {}
		for a in r.abilities:
			r.ability_by_id[a.id] = a
	for cid in spec.carriers:
		_verb_keys[spec.carriers[cid].chain_verb] = "carrier." + cid
	for rid in spec.runes:
		for ability in spec.runes[rid].abilities:
			if not ability.get("chain_verb", "").is_empty():
				_verb_keys[ability.chain_verb] = "ability." + rid + "." + ability.id
	_token.compile("[a-z_]+\\p{Nd}|[a-z_]+|[{}\\[\\]:,!]")
	_node_token.compile("^([a-z_]+)(\\p{Nd})$")
	# Python's Unicode str whitespace includes U+001C..001F, unlike PCRE's \\s.
	_whitespace.compile("[\\x{0009}-\\x{000d}\\x{001c}-\\x{0020}\\x{0085}\\x{00a0}\\x{1680}\\x{2000}-\\x{200a}\\x{2028}\\x{2029}\\x{202f}\\x{205f}\\x{3000}]+")
	_nonprintable.compile("[\\p{C}\\p{Z}]")

func _error(code: String, message: String) -> Dictionary:
	return {"error": {"code": code, "message": _t("error", {"code": code, "message": message})}}

func _repr(value: Variant) -> String:
	if value == null:
		return "None"
	var s: String = str(value)
	var quote := '"' if s.contains("'") and not s.contains('"') else "'"
	var out := quote
	for ch in s:
		match ch:
			"\\": out += "\\\\"
			"\n": out += "\\n"
			"\r": out += "\\r"
			"\t": out += "\\t"
			_:
				if ch == quote:
					out += "\\" + ch
				elif ch != " " and _nonprintable.search(ch) != null:
					var cp := ch.unicode_at(0)
					if cp <= 0xff:
						out += "\\x%02x" % cp
					elif cp <= 0xffff:
						out += "\\u%04x" % cp
					else:
						out += "\\U%08x" % cp
				else:
					out += ch
	return out + quote

func parse(text: String) -> Dictionary:
	var toks: Array = []
	for m in _token.search_all(text):
		toks.append(m.get_string())
	if "".join(toks) != _whitespace.sub(text, "", true):
		return _error("syntax", _t("parse_unparsable", {"text": _repr(text)}))
	# Parser state belongs to this call, never to the reusable library instance.
	var ctx := {"toks": toks, "pos": 0, "text": text, "error": {}}
	var root := _parse_node(ctx)
	if not ctx.error.is_empty():
		return ctx.error
	if ctx.pos != toks.size():
		return _error("syntax", _t("parse_trailing", {"text": _repr(text)}))
	var checked := validate(root)
	return checked if checked.has("error") else root

func _peek(ctx: Dictionary) -> Variant:
	return ctx.toks[ctx.pos] if ctx.pos < ctx.toks.size() else null

func _take(ctx: Dictionary, expect: Variant = null) -> Variant:
	var t = _peek(ctx)
	if t == null or (expect != null and t != expect):
		if ctx.error.is_empty():
			ctx.error = _error("syntax", _t("parse_expected", {"expect": _repr(expect), "pos": ctx.pos, "text": _repr(ctx.text)}))
		return null
	ctx.pos += 1
	return t

func _decimal_digit(ch: String) -> int:
	# Every Unicode Nd block is a run of ten. Mathematical styled digits
	# comprise five adjacent blocks. This handles Python's Unicode \\d/int.
	var cp := ch.unicode_at(0)
	var first := cp
	var digit_re := RegEx.new()
	digit_re.compile("^\\p{Nd}$")
	while first > 0 and digit_re.search(String.chr(first - 1)) != null:
		first -= 1
	return (cp - first) % 10

func _parse_node(ctx: Dictionary) -> Dictionary:
	var t = _take(ctx)
	if not ctx.error.is_empty():
		return {}
	var m := _node_token.search(t)
	if m == null:
		ctx.error = _error("syntax", _t("parse_node", {"token": _repr(t)}))
		return {}
	var rid := m.get_string(1)
	var g := _decimal_digit(m.get_string(2))
	if not spec.runes.has(rid):
		ctx.error = _error("unknown_rune", rid)
		return {}
	if g < 1 or g > 5:
		ctx.error = _error("bad_grade", t)
		return {}
	var n := {"rune": rid, "grade": g, "grafts": {}}
	if _peek(ctx) == ":":
		_take(ctx, ":")
		n["pick"] = _take(ctx)
	if _peek(ctx) == "!":
		_take(ctx, "!")
		n["blessed"] = true
	if _peek(ctx) == "{":
		_take(ctx, "{")
		while _peek(ctx) != "}":
			var ab = _take(ctx)
			_take(ctx, ":")
			_take(ctx, "[")
			if not ctx.error.is_empty():
				return {}
			var kids: Array = []
			while _peek(ctx) != "]":
				var child := _parse_node(ctx)
				if not ctx.error.is_empty():
					return {}
				kids.append(child)
				if _peek(ctx) == ",":
					_take(ctx, ",")
			_take(ctx, "]")
			if not n.grafts.has(ab):
				n.grafts[ab] = []
			n.grafts[ab].append_array(kids)
			if _peek(ctx) == ",":
				_take(ctx, ",")
		_take(ctx, "}")
	return n

## {} means valid; errors use the same envelope as parse().
func validate(n: Dictionary) -> Dictionary:
	if not spec.runes.has(n.get("rune", "")):
		return _error("unknown_rune", str(n.get("rune", "")))
	var r: Dictionary = spec.runes[n.rune]
	if n.has("blessed") and not n.blessed is bool:
		return _error("syntax", "invalid blessing marker")
	if n.has("pick"):
		var chosen: Variant = r.ability_by_id.get(n.pick)
		if chosen == null:
			return _error("unknown_ability", str(n.pick))
		if chosen.grade > n.grade:
			return _error("locked_on_donor", _t("locked_receiver", {"rune": rune_name(n.rune), "grade": n.grade, "ability": ability_name(n.rune, chosen.id), "unlock": gde(chosen.grade)}))
		# Picked field recipes may name the authored sub-event slot (e.g. trail).
		if chosen.slot != chosen.id and not r.ability_by_id.has(chosen.slot) and n.grafts.has(chosen.slot):
			if not n.grafts.has(chosen.id):
				n.grafts[chosen.id] = []
			n.grafts[chosen.id].append_array(n.grafts[chosen.slot])
			n.grafts.erase(chosen.slot)
	for ab in n.grafts:
		var a = r.ability_by_id.get(ab)
		if a == null:
			return _error("unknown_ability", _t("unknown_ability", {"rune": n.rune, "ability": _repr(ab)}))
		if a.grade > n.grade:
			return _error("locked_on_receiver", _t("locked_receiver", {"rune": rune_name(n.rune), "grade": n.grade, "ability": ability_name(n.rune, a.id), "unlock": gde(a.grade)}))
		for k in n.grafts[ab]:
			var checked := validate(k)
			if checked.has("error"):
				return checked
	return {}

func canonical(n: Dictionary) -> String:
	var parts: Array[String] = []
	for a in spec.runes[n.rune].abilities:
		var kids: Array = n.grafts.get(a.id, [])
		if not kids.is_empty():
			var names: Array[String] = []
			for k in sorted_kids(kids):
				names.append(canonical(k))
			parts.append("%s:[%s]" % [a.id, ",".join(names)])
	var base := "%s%d" % [n.rune, n.grade]
	if n.has("pick"):
		base += ":" + str(n.pick)
	if n.get("blessed", false):
		base += "!"
	return base + ("{" + ",".join(parts) + "}" if not parts.is_empty() else "")

func sorted_kids(kids: Array) -> Array:
	# Python's sorted is stable. Godot sort_custom is not, so decorate with
	# the original index after the exact (order, -grade, canonical) key.
	var decorated: Array = []
	for i in range(kids.size()):
		var k: Dictionary = kids[i]
		decorated.append([spec.runes[k.rune].order, -k.grade, canonical(k), i, k])
	decorated.sort_custom(func(a: Array, b: Array) -> bool:
		for i in range(4):
			if a[i] != b[i]:
				return a[i] < b[i]
		return false
	)
	var out: Array = []
	for entry in decorated:
		out.append(entry[4])
	return out

func node_size(n: Dictionary) -> int:
	var size := 1
	for kids in n.grafts.values():
		for child in kids:
			size += node_size(child)
	return size

func node_depth(n: Dictionary) -> int:
	var deepest := 0
	for kids in n.grafts.values():
		for child in kids:
			deepest = maxi(deepest, node_depth(child))
	return deepest + 1

func grade_stats(rune_id: Variant, g: int) -> Dictionary:
	var rune: Dictionary = spec.runes[rune_id] if rune_id is String else rune_id
	var out: Dictionary = {}
	for k in range(1, g + 1):
		out.merge(rune.grades.get(str(k), {}), true)
	return out

func _resolve(v: Variant, stats: Dictionary) -> Variant:
	if v is String and v.begins_with("$"):
		return stats.get(v.substr(1), 0)
	if v is Dictionary:
		var out: Dictionary = {}
		for k in v:
			out[k] = _resolve(v[k], stats)
		return out
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_resolve(x, stats))
		return out
	return v

## "v2" (current) or "v1" (old graft model, kept selectable for measurements).
func model() -> String:
	return str(spec.coefficients.get("model", "v1"))

func _scale(params: Dictionary, depth: int) -> Dictionary:
	var c: Dictionary = spec.coefficients
	var dd: float = c.v1.depth_damage if model() == "v1" and c.has("v1") else c.depth_damage
	var kd := pow(dd, depth)
	var kc := pow(c.depth_control, depth)
	var out: Dictionary = {}
	for k in params:
		var v = params[k]
		if v is int or v is float:
			if k in c.get("economy_params", []) and model() != "v1":
				v = v * pow(float(c.depth_economy), depth)
			elif k in c.damage_params:
				v = v * kd
			elif k in c.control_params:
				v = v * kc
		elif k == "native" and v is Array:
			var native_ops: Array = []
			for o in v:
				native_ops.append(_scale(o, depth))
			v = native_ops
		out[k] = v
	return out

## Damage- and control-class numbers × k (off-carrier power), natives included (twin of resolver._mul).
func _mul(params: Dictionary, k: float) -> Dictionary:
	var c: Dictionary = spec.coefficients
	var out: Dictionary = {}
	for n in params:
		var v = params[n]
		if (v is int or v is float) and (n in c.damage_params or n in c.control_params):
			v = v * k
		elif n == "native" and v is Array:
			var nat: Array = []
			for o in v:
				nat.append(_mul(o, k))
			v = nat
		out[n] = v
	return out

## Decision 16: a grafted summon becomes a mini summon (twin of resolver._make_mini).
func _make_mini(op: Dictionary, built: Dictionary, order: Array) -> void:
	var ms: Dictionary = spec.graft_everywhere.mini_summon
	var p: Dictionary = op.params
	p["mini"] = 1
	var nat: Array = []
	for d in order:                         # Python iterates built.values(): insertion order = `order`
		if d.family != "Damage":
			continue
		var shared := false
		for a in d.abilities:
			if a in op.abilities:
				shared = true
		if shared:
			nat.append({"family": "Damage", "element": d.params.element, "amount": d.params.amount * float(ms.power)})
	p["native"] = nat
	var fixed: Dictionary = ms.set.get(op.family, {})
	for k in fixed:
		p[k] = fixed[k]
	if op.family == "MeteorCall":
		p["icd"] = p.period * float(ms.meteor_icd_periods)
	else:
		p["life"] = p.life * float(ms.life)
		p["icd"] = p.life + float(ms.icd_after_s)

func compile_recipe(text_or_node: Variant) -> Dictionary:
	var root: Dictionary = parse(text_or_node) if text_or_node is String else text_or_node
	if root.has("error"):
		return root
	var checked: Dictionary = validate(root)
	if checked.has("error"):
		return checked
	var rejected: Array = []
	var notes: Array = []
	var ops := _compile_node(root, 0, 1.0, "", "", "r", rejected, notes)
	if model() == "v2":
		_widen(ops)
	_host_grade_scale(ops, int(root.grade))
	_area_balance(ops)
	_apply_blessings(ops, root)
	_plan_event(ops)
	if ops.is_empty():
		return _error("empty", canonical(root))
	return {"canonical": canonical(root), "ops": ops, "rejected": rejected, "notes": notes, "root": root}

## A permanent identity marker, never a multiplier stack. Caller pays the Altar curse separately.
func bless(node: Dictionary) -> bool:
	if node.get("blessed", false) or validate(node).has("error"):
		return false
	node["blessed"] = true
	return true


func _blessed_paths(node: Dictionary, path: String, paths: Array) -> void:
	if node.get("blessed", false):
		paths.append(path)
	for ability in node.grafts:
		var kids := sorted_kids(node.grafts[ability])
		for i in kids.size():
			_blessed_paths(kids[i], "%s.%s%d" % [path, ability, i], paths)


## One terminal-strength pass after compilation. Fractions and propagator power carry an already
## blessed payload: scaling those too would compound once per chain/area/graft layer.
func _blessing_params(params: Dictionary, main: bool) -> void:
	var factor := float(blessing.multiplier)
	for key in params:
		var v = params[key]
		if (v is int or v is float) and (key in blessing.damage_params or (main and key in blessing.main_effect_params)):
			params[key] = minf(float(v) * factor, 1.0) if key == "pct" else float(v) * factor
		elif key == "native" and v is Array:
			for native in v:
				_blessing_params(native, false)


func _apply_blessings(ops: Array, root: Dictionary) -> void:
	var paths: Array = []
	_blessed_paths(root, "r", paths)
	if paths.is_empty():
		return
	for op in walk(ops):
		var source: String = op.uid.get_slice(".", 0)
		var uid_parts: PackedStringArray = op.uid.split(".")
		uid_parts.resize(uid_parts.size() - 2)
		source = ".".join(uid_parts)
		for path in paths:
			if source == path or source.begins_with(path + "."):
				_blessing_params(op.params, op.depth == 0 and root.get("blessed", false))
				break                         # union of marked subtrees, never factor^depth


## BA18 B: grafted damage-class numbers x (1 + k·max(0, host grade − donor grade)); twin of resolver._host_grade_scale.
func _host_grade_scale(ops: Array, host_grade: int) -> void:
	var k := float(spec.coefficients.get("host_grade_scale", 0.0))
	if k == 0.0:
		return
	for op in ops:
		if int(op.depth) > 0:
			var m := 1.0 + k * maxi(0, host_grade - int(op.grade))
			if m != 1.0:
				_mul_damage(op.params, m)
		for children in op.slots.values(): _host_grade_scale(children, host_grade)

func _mul_damage(params: Dictionary, m: float) -> void:
	var dmg: Array = spec.coefficients.damage_params
	for n in params:
		var v = params[n]
		if (v is int or v is float) and n in dmg:
			params[n] = v * m
		elif n == "native" and v is Array:
			for o in v: _mul_damage(o, m)

## AO6: applied exactly once after graft depth/width; twin of resolver._area_balance.
func _area_balance(ops: Array) -> void:
	var factor := float(spec.coefficients.get("area_secondary_damage", 1.0))
	for op in ops:
		var p: Dictionary = op.params
		if op.family == "AreaImpact":
			p.frac *= factor
		elif op.family == "CreateGroundField":
			for native in p.get("native", []):
				if native.family == "Damage": native.amount *= factor
		elif op.family == "ApplyStatus" and p.has("trail_dps"):
			p.trail_dps *= factor
		for children in op.slots.values(): _area_balance(children)

func _compile_node(n: Dictionary, depth: int, coef: float, carrier: String,
		verb: String, path: String, rejected: Array, notes: Array) -> Array:
	var r: Dictionary = spec.runes[n.rune]
	var stats := grade_stats(r, n.grade)
	var mode: String = spec.get("graft_pick_mode", "picked")
	var expanded: bool = n.has("pick") and depth > 0 and mode == "all_open"
	var open_abs: Array = []
	var locked: Array = []
	for a in r.abilities:
		if a.grade <= n.grade:
			if not n.has("pick") or expanded or a.id == n.pick:
				open_abs.append(a)
		else:
			locked.append(a)
	if depth > 0 and not n.has("pick") and not locked.is_empty():
		var nxt: Dictionary = locked[0]
		notes.append({"path": path, "text": _t("compile_locked", {"rune": rune_name(n.rune), "grade": n.grade, "ability": ability_name(n.rune, nxt.id), "unlock": gde(nxt.grade)})})
	var built: Dictionary = {}
	var order: Array = []
	for a in open_abs:
		var selected_export: bool = n.has("pick") and (not expanded or a.id == n.pick)
		var definitions: Dictionary = a.graft_export.duplicate() if selected_export else r.ops
		if n.has("pick") and depth > 0 and mode == "picked_plus_hit":
			for base in r.abilities:
				if base.grade == 1:
					for key in base.ops:
						if r.ops[key].family == "Damage" and not definitions.has(key):
							definitions[key] = r.ops[key]
		var keys: Array = definitions.keys() if selected_export else a.ops
		for key in keys:
			if not built.has(key):
				var d: Dictionary = definitions[key]
				var raw := d.duplicate()
				raw.erase("family")
				var params := _scale(_resolve(raw, stats), depth)
				if n.has("pick") and d.family == "CreateGroundField":
					params["tick_slot"] = a.slot
				if depth > 0 and d.family == "Damage":
					params.amount = params.amount * coef
				var op := {"uid": "%s.%s%d.%s" % [path, n.rune, n.grade, key],
					"family": d.family, "params": params, "rune": n.rune,
					"grade": n.grade, "depth": depth, "abilities": [], "slots": {},
					"slot_meta": {}, "carrier": carrier, "verb": verb}
				built[key] = op
				order.append(op)
			built[key].abilities.append(a.id)
	var out: Array = []
	var kept: Dictionary = {}
	# grafted contributions are never rejected (decision 16): summons become mini summons, families the carrier
	# does not allow run off-carrier (reduced power, rate-limited)
	for op in order:
		if depth > 0:
			if op.family in SUMMONS:
				_make_mini(op, built, order)
				if n.has("pick"):
					op.params["picked"] = 1
					var chosen: Dictionary = r.ability_by_id[n.pick if n.pick in op.abilities else op.abilities[0]]
					var overrides: Dictionary = _resolve(chosen.get("graft_mini_set", {}), stats)
					for key in overrides:
						op.params[key] = overrides[key]
			elif op.family not in spec.carriers[carrier].allows:
				var oc: Dictionary = spec.graft_everywhere.off_carrier
				op.params = _mul(op.params, float(oc.power))
				op.params["off_carrier"] = maxf(float(oc.get("family_icd_s", {}).get(op.family, oc.icd_s)), float(spec.carriers[carrier].get("off_carrier_min_icd_s", 0.0)))
		out.append(op)
		# UID membership is equivalent to Python's id(o) membership: one dict
		# per op key is built, and both arrays retain that very same dictionary.
		kept[op.uid] = true
	for a in open_abs:
		var kids: Array = n.grafts.get(a.id, [])
		if kids.is_empty():
			continue
		var car: String = a.carrier
		var ccoef: float = spec.carriers[car].coef
		var cverb: String = a.get("chain_verb", "")
		if cverb.is_empty():
			cverb = spec.carriers[car].chain_verb
		var children: Array = []
		var ordered := sorted_kids(kids)
		for i in range(ordered.size()):
			children.append_array(_compile_node(ordered[i], depth + 1,
				ccoef if a.slot != "event" or depth == 0 else coef,
				car, cverb, "%s.%s%d" % [path, a.id, i], rejected, notes))
		if model() == "v1":
			_diminish(children, depth + 1)
		if a.slot == "event":
			out.append_array(children)
		else:
			var host_ops: Array = []
			# Preserve the authored slot owner; extra native Damage on a selected mini
			# is its attack payload, not the owner of birth/slam/mark/extra_blobs.
			for key in a.ops:
				if built.has(key) and kept.has(built[key].uid):
					host_ops.append(built[key])
			# A selected export may replace its authored delivery (burn -> field).
			if host_ops.is_empty() and n.has("pick"):
				for key in a.graft_export:
					if kept.has(built[key].uid):
						host_ops.append(built[key])
			if host_ops.is_empty():
				continue
			# The reference selects the LAST kept op (despite its earlier comment).
			var tgt: Dictionary = host_ops[-1]
			if not tgt.slots.has(a.slot):
				tgt.slots[a.slot] = []
			tgt.slots[a.slot].append_array(children)
			tgt.slot_meta[a.slot] = {"carrier": car, "ability": a.id, "verb": cverb}
			for option in ["exit_reasons", "allow_dead"]:
				if a.has(option):
					tgt.slot_meta[a.slot][option] = a[option]
	for op in order:
		if op.params.get("mini", 0):
			op.slots["attack"] = _mini_attack(out)
			if op.family == "SummonGolem":
				op.slots["incoming"] = out.filter(func(o): return o.family == "ModifyIncomingDamage").duplicate(true)
			op.slot_meta["attack"] = {"carrier": "entity_attack"}
			var delivery: Dictionary = spec.event_delivery.get("spawn", {})
			if op.slots.has("birth"):
				op.params["birth_delivery"] = delivery.duplicate(true)
	return out

## Copy allowed attack effects only. Summons are excluded at EVERY level, including future nested donors.
func _mini_attack(ops: Array) -> Array:
	var out: Array = []
	var ms: Dictionary = spec.graft_everywhere.mini_summon
	for op in ops:
		if op.family not in ms.attack_families:
			continue
		var copy: Dictionary = op.duplicate(true)
		copy.params = _mul(copy.params, float(ms.power))
		for slot in op.slots:
			copy.slots[slot] = _mini_attack(op.slots[slot])
		out.append(copy)
	return out

## Compile the stable execution order once; combat never makes family/status scheduling decisions.
func _plan_event(ops: Array, carrier := "") -> void:
	var phases: Dictionary = spec.event_phases
	var consumers: Array = []
	for op in ops:
		consumers.append(op.family + ":" + str(op.params.get("element", op.params.get("status", ""))))
	for op in ops:
		var key: String = op.family + (":" + str(op.params.status) if op.params.has("status") else "")
		var phase: String = phases.families.get(op.family, "after_effect")
		if op.family == "ApplyStatus":
			var rule = phases.statuses.get(op.params.status, phase)
			if rule is Dictionary:
				if rule.before.any(func(key): return key in consumers):
					phase = rule.phase
			else:
				phase = rule
		phase = phases.carriers.get(carrier, {}).get(key, phase)
		op.params["event_phase"] = phase
		op.params["event_order"] = int(phases.order[phase]) * 100 + (int(phases.status_priority.get(op.params.get("status", ""), 50)) if phase in ["pre_damage", "pre_tick_damage"] else 50)
		for slot in op.slots:
			_plan_event(op.slots[slot], str(op.slot_meta.get(slot, {}).get("carrier", "")))
		if op.slots.has("birth"):
			op.params["birth_delivery"] = spec.event_delivery.spawn.duplicate(true)
	# Insertion sort is stable, including equal-family siblings. No rune-pair logic.
	for i in range(1, ops.size()):
		var j := i
		while j > 0 and int(ops[j].params.event_order) < int(ops[j - 1].params.event_order):
			var prev = ops[j - 1]
			ops[j - 1] = ops[j]
			ops[j] = prev
			j -= 1

func _diminish(ops: Array, depth: int) -> void:
	var mult: Array = spec.coefficients.sibling_same_damage
	var by_el: Dictionary = {}
	for o in ops:
		if o.family == "Damage" and o.depth == depth:
			var el: String = o.params.element
			if not by_el.has(el):
				by_el[el] = []
			by_el[el].append(o)
	for lst in by_el.values():
		lst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a.params.amount != b.params.amount:
				return a.params.amount > b.params.amount
			return a.uid < b.uid
		)
		for i in range(lst.size()):
			lst[i].params.amount *= mult[mini(i, mult.size() - 1)]

## (family key, scaled param names) of a grafted op; an empty key = width never scales it.
func _width_family(o: Dictionary) -> Array:
	var wp: Dictionary = spec.coefficients.width_params
	var f: String = o.family
	var p: Dictionary = o.params
	if f == "Damage":
		return ["Damage|" + str(p.element), wp.Damage]
	if f == "ApplyStatus":
		var k := "ApplyStatus:" + str(p.status)
		return [k, wp[k]] if wp.has(k) else ["", []]
	if f == "CreateGroundField":
		return [f + "|" + str(p.kind), wp[f]]
	if wp.has(f):
		return [f, wp[f]]
	return ["", []]

func _width_value(o: Dictionary, names: Array) -> float:
	var n: String = names[0]
	if n.begins_with("native."):
		var t := 0.0
		for x in o.params.get("native", []):
			t += float(x.get(n.substr(7), 0))
		return t
	return float(o.params.get(n, 0))

## Rune Mechanics v2 width rule (twin of resolver._widen): in every op list (one event or one sub-event slot),
## grafted ops of one effect family are ranked strongest first and rank r is scaled by width_decay^r.
func _widen(ops: Array) -> void:
	var decay: float = spec.coefficients.width_decay
	var groups: Dictionary = {}
	var order: Array = []
	for o in ops:
		if int(o.depth) == 0:
			continue
		var wf := _width_family(o)
		if wf[0] == "":
			continue
		if not groups.has(wf[0]):
			groups[wf[0]] = [wf[1], []]
			order.append(wf[0])
		groups[wf[0]][1].append(o)
	for key in order:
		var names: Array = groups[key][0]
		var lst: Array = groups[key][1]
		lst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var va := _width_value(a, names)
			var vb := _width_value(b, names)
			if va != vb:
				return va > vb
			return a.uid < b.uid
		)
		for r in range(lst.size()):
			var m := pow(decay, r)
			if m == 1.0:
				continue
			var o: Dictionary = lst[r]
			for n in names:
				if n.begins_with("native."):
					var nk: String = n.substr(7)
					var nat: Array = []
					for x in o.params.get("native", []):
						var y: Dictionary = x.duplicate()
						if y.has(nk):
							y[nk] = y[nk] * m
						nat.append(y)
					o.params.native = nat
				elif o.params.has(n):
					o.params[n] = o.params[n] * m
	for o in ops:
		for slot in o.slots.values():
			_widen(slot)

## Preorder traversal, following slot INSERTION order (serialization sorts slots).
func walk(ops: Array) -> Array:
	var out: Array = []
	for o in ops:
		out.append(o)
		for kids in o.slots.values():
			out.append_array(walk(kids))
	return out

func check_graft(host_recipe: String, ability: String, donor_recipe: String) -> Array:
	var host := parse(host_recipe)
	var donor := parse(donor_recipe)
	if host.has("error"):
		return [false, [host.error.message]]
	if donor.has("error"):
		return [false, [donor.error.message]]
	var r: Dictionary = spec.runes[host.rune]
	var a = r.ability_by_id.get(ability)
	if a == null:
		return [false, [_t("graft_unknown", {"ability": ability})]]
	if a.grade > host.grade:
		return [false, [_t("graft_locked", {"ability": ability_name(host.rune, a.id), "rune": rune_name(host.rune), "unlock": gde(a.grade)})]]
	var c := compile_recipe({"rune": host.rune, "grade": host.grade, "grafts": {ability: [donor]}})
	var donor_ops: Array = []
	for o in walk(c.ops):
		if o.depth == 1:
			donor_ops.append(o)
	var reasons: Array[String] = []
	for x in c.rejected:
		reasons.append(_t("graft_reason", {"prefix": _t("incompatible_prefix") if donor_ops.is_empty() else "", "reason": x.reason}))
	if donor_ops.is_empty() and reasons.is_empty():
		reasons.append(_t("incompatible_word"))
	return [not donor_ops.is_empty(), reasons]

# Godot's printf-style fixed precision uses binary64 -> decimal rounding,
# ties to even, just like Python format/round. Do NOT multiply then round:
# multiplication can erase which side of a decimal halfway point x was on.
func _fixed(x: float, digits: int) -> String:
	return ("%%.%df" % digits) % x

func _round(x: Variant) -> Variant:
	if x is float:
		return float(_fixed(x, 3))
	if x is Dictionary:
		var out: Dictionary = {}
		for k in x:
			out[k] = _round(x[k])
		return out
	if x is Array:
		var out: Array = []
		for v in x:
			out.append(_round(v))
		return out
	return x

func _op_json(o: Dictionary) -> Dictionary:
	var slots: Dictionary = {}
	var keys: Array = o.slots.keys()
	keys.sort()
	for k in keys:
		var children: Array = []
		for child in o.slots[k]:
			children.append(_op_json(child))
		slots[k] = children
	return {"uid": o.uid, "family": o.family, "params": _round(o.params),
		"src": "%s%d" % [o.rune, o.grade], "depth": o.depth,
		"abilities": o.abilities.duplicate(), "carrier": o.carrier, "slots": slots}

func to_json(compiled: Dictionary) -> Dictionary:
	if compiled.has("error"):
		return compiled.duplicate(true)
	var ops: Array = []
	for o in compiled.ops:
		ops.append(_op_json(o))
	return {"canonical": compiled.canonical, "ops": ops,
		"rejected": compiled.rejected.duplicate(true), "notes": compiled.notes.duplicate(true)}

func gde(g: int) -> String:
	return _t("grade_early" if g <= 2 else "grade_late", {"grade": g})

func _f(x: float) -> String:
	var nearest := float(_fixed(x, 0))
	var s := _fixed(x, 1) if absf(x - nearest) > 1e-6 else str(int(nearest))
	return s.replace(".", _locale.decimal)

func _pct(x: float) -> String:
	return _f(x * 100)

## Keep fractional cooldowns such as 0.25 s exact in player-facing text.
func _seconds(x: float) -> String:
	return _fixed(x, 2).trim_suffix("0").trim_suffix("0").trim_suffix(".").replace(".", _locale.decimal)

func op_text(o: Dictionary) -> String:
	var t := _op_text(o)
	if o.params.get("off_carrier", 0) and o.family != "CreateGroundField":
		t += _t("op_off_carrier", {"icd": _f(o.params.off_carrier)})
	return t

func _summon_features(o: Dictionary) -> String:
	var p: Dictionary = o.params
	var text := ""
	if o.family == "SummonGolem" and p.get("mini", 0):
		text += _t("op_summon_health", {"hp": _f(p.hp)})
	if o.family == "SummonGolem" and p.get("slam_r", 0) > 0:
		text += _t("op_golem_slam", {"n": _f(p.slam_every), "r": _f(p.slam_r)})
	if o.family == "SummonHive":
		if p.get("brood", 0):
			text += _t("op_hive_brood")
		if p.get("focus", 0):
			text += _t("op_hive_focus")
	return text

func _op_text(o: Dictionary) -> String:
	var p: Dictionary = o.params
	if p.get("mini", 0):
		var nat: Array[String] = []
		for x in p.get("native", []):
			nat.append(_op_text({"family": x.family, "params": x, "rune": o.rune, "grade": o.grade, "depth": o.depth, "verb": ""}))
		if o.family == "MeteorCall":
			return _t("op_mini_meteor", {"kind": _text("mini_kind", o.family), "effects": ", ".join(nat), "delay": _f(p.delay), "icd": _f(p.icd)})
		return _t("op_mini", {"kind": _text("mini_kind", o.family), "life": _t("op_mini_life", {"life": _f(p.life)}) if p.has("life") else "",
			"effects": ", ".join(nat), "icd": _f(p.icd)}) + _summon_features(o)
	match o.family:
		"SummonVolcano":
			return _t("op_summon_volcano", {"life": _f(p.life), "count": _f(p.blobs), "period": _f(p.period)})
		"SummonGolem":
			return _t("op_summon_golem", {"life": _f(p.life), "hp": _f(p.hp), "period": _f(p.attack_s)}) + _summon_features(o)
		"SummonHive":
			return _t("op_summon_hive", {"life": _f(p.life), "count": _f(p.beetles), "period": _f(p.spawn_s)}) + _summon_features(o)
		"MeteorCall":
			return _t("op_meteor_call", {"period": _f(p.period), "delay": _f(p.delay)})
		"Damage":
			return _t("op_damage", {"amount": _f(p.amount), "element": element_name(p.element)})
		"ApplyStatus":
			match p.status:
				"burn":
					var t := _t("op_burn", {"dps": _f(p.dps), "dur": _f(p.dur)})
					if p.get("trail_dps", 0):
						t += _t("op_trail", {"dps": _f(p.trail_dps), "dur": _f(p.trail_dur)})
					return t
				"slow":
					return _t("op_slow", {"pct": _pct(p.pct), "dur": _f(p.dur)})
				"cold":
					var t := _t("op_cold", {"threshold": _f(p.threshold), "freeze": _f(p.freeze), "immunity": _f(float(spec.statuses.cold.get("reapply_immunity_s", 0.0)))})
					if p.get("shards", 0):
						t += _t("op_shards", {"shards": _f(p.shards), "damage": _f(p.shard_dmg)})
					if p.get("nova_r", 0):
						t += _t("op_nova", {"radius": _f(p.nova_r)})
					return t
				"charge":
					return _t("op_charge", {"max": _f(p.max), "burst": _f(p.burst), "stun": _f(p.stun)})
				"poison":
					var t := _t("op_poison", {"dps": _f(p.dps), "dur": _f(p.dur)})
					if p.get("max_stacks", 1) > 1:
						t += _t("op_stacks", {"stacks": _f(p.max_stacks)})
					if p.get("heal_supp", 0):
						t += _t("op_heal_supp", {"pct": _pct(p.heal_supp)})
					if p.get("contagion", 0):
						t += _t("op_contagion", {"pct": _pct(p.contagion)})
					return t
				"wet":
					return _t("op_wet", {"dur": _f(p.dur)})
				"shred":
					return _t("op_shred", {"pct": _pct(p.pct), "dur": _f(p.dur)})
				"blind":
					return _t("op_blind", {"dur": _f(p.dur)})
				"lit":
					return _t("op_lit", {"pct": _pct(p.pct), "dur": _f(p.dur)})
				"mana_mark":
					var t := _t("op_mana_mark", {"dur": _f(p.dur), "radius": _f(p.r), "pct": _pct(p.mark_pct)})
					if p.get("crystal", 0):
						t += _t("op_crystal", {"count": _f(p.crystal)})
					return t
				"stun":
					return _t("op_stun", {"dur": _f(p.dur)}) + (_t("op_target_icd", {"icd": _f(p.icd)}) if p.get("icd", 0) else "")
				"bleed":
					var t := _t("op_bleed", {"damage": _f(p.per_tile), "dur": _f(p.dur)})
					if p.get("max_int", 1) > 1:
						t += _t("op_intensity", {"max": _f(p.max_int)})
					if p.get("rupture", 0):
						t += _t("op_rupture", {"damage": _f(p.rupture)})
					return t
			return _text("status_ops", p.status) if _locale.status_ops.has(p.status) else p.status
		"ForceMove":
			return _t("op_push", {"distance": _f(p.dist)})
		"ManaSiphon":
			return _t("op_siphon", {"pct": _pct(p.siphon)})
		"ChainTransfer":
			return _t("op_chain_one" if int(p.hops) == 1 else "op_chain", {"verb": _verb_text(o.verb), "hops": _f(p.hops), "power": _f(p.power)})
		"Pierce":
			return _t("op_pierce", {"count": _f(p.n), "power": _f(p.power)})
		"AreaImpact":
			return _t("op_area", {"radius": _f(p.r), "pct": _pct(p.frac)})
		"SpawnFragments":
			return _t("op_fragments", {"count": _f(p.n), "pct": _pct(p.frac)})
		"MultiImpact":
			return _t("op_meteors", {"count": _f(p.n), "pct": _pct(p.frac)})
		"CreateGroundField":
			var native_texts: Array[String] = []
			for x in p.get("native", []):
				native_texts.append(_op_text({"family": x.family, "params": x, "rune": o.rune, "grade": o.grade, "depth": o.depth, "verb": ""}))
			var kind: String = _t("lava_pool") if p.kind == "lava_pool" else (ability_name("fire", "fire_trail") if p.kind == "fire_field" else p.kind)
			return _t("op_trailing" if p.get("tick_slot", "") == "trail" else "op_field", {"kind": kind, "dur": _f(p.dur), "effects": ", ".join(native_texts)}) + _t("op_field_limits", {"cap": int(spec.budgets.fields_per_tower), "cadence": _t("op_field_icd", {"icd": _seconds(p.off_carrier)}) if p.get("off_carrier", 0) else _t("op_field_event")})
		"ModifyIncomingDamage":
			return _t("op_armor", {"pct": _pct(p.pct)})
	return _text("family_ops", o.family) if _locale.family_ops.has(o.family) else o.family

func describe(text_or_compiled: Variant) -> String:
	var c: Dictionary
	if text_or_compiled is Dictionary and text_or_compiled.has("ops"):
		c = text_or_compiled
	else:
		c = compile_recipe(text_or_compiled)
	if c.has("error"):
		return c.error.message
	var n: Dictionary = c.root
	var r: Dictionary = spec.runes[n.rune]
	var by_path := presentation_index(c.ops)
	var rej: Dictionary = {}
	for x in c.rejected:
		if not rej.has(x.path):
			rej[x.path] = []
		rej[x.path].append(x)
	var notes: Dictionary = {}
	for x in c.notes:
		notes[x.path] = x.text
	var title := node_label(n)
	if node_size(n) > 1:
		title += _t("title_grafts", {"count": node_size(n) - 1, "depth": node_depth(n) - 1})
	var lines: Array[String] = [title]
	if n.has("pick"):
		return title + "\n" + node_story(n, "r", by_path)
	for a in r.abilities:
		if n.has("pick") and a.id != n.pick:
			continue
		if a.grade > n.grade:
			lines.append(_t("ability_locked", {"ability": ability_name(n.rune, a.id), "unlock": gde(a.grade)}))
			continue
		lines.append(_t("ability_line", {"ability": ability_name(n.rune, a.id), "desc": ability_result(a.id, "r", by_path) if n.get("blessed", false) else ability_desc(n.rune, a.id, n.grade)}))
		lines.append(slot_trigger(n.rune, a.id))
		lines.append_array(_kid_lines(n, a, "r", 0, by_path, rej, notes))
	return "\n".join(lines)

func _tmpl(r: Dictionary, g: int) -> Dictionary:
	var t: Dictionary = {"freeze_immunity": _f(float(spec.statuses.cold.get("reapply_immunity_s", 0.0)))}
	var stats := grade_stats(r, g)
	for k in stats:
		var v = stats[k]
		var numeric: bool = v is int or v is float or v is bool
		if numeric and k in ["trail_dps", "pool_dps"]:
			v = float(v) * float(spec.coefficients.get("area_secondary_damage", 1.0))
		t[k] = _f(float(v)) if numeric else v
		if numeric:
			t[k + "_pct"] = _pct(float(v))
	for key in r.ops:
		var op: Dictionary = r.ops[key]
		if op.family == "AreaImpact" and (op.frac is float or op.frac is int):
			t[key + "_frac_pct"] = _pct(float(op.frac) * float(spec.coefficients.get("area_secondary_damage", 1.0)))
	return t

func _format_template(template: String, values: Dictionary) -> String:
	# Missing fields are '?' in the reference's _Default.format_map.
	var re := RegEx.new()
	re.compile("\\{([^{}]+)\\}")
	var out := ""
	var pos := 0
	for m in re.search_all(template):
		out += template.substr(pos, m.get_start() - pos)
		out += str(values.get(m.get_string(1), "?"))
		pos = m.get_end()
	return out + template.substr(pos)

func _kid_lines(n: Dictionary, a: Dictionary, path: String, depth: int,
		by_path: Dictionary, rej: Dictionary, notes: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var kids: Array = sorted_kids(n.grafts.get(a.id, []))
	var car: String = carrier_name(a.carrier)
	var ind := "    ".repeat(depth + 1)
	for i in range(kids.size()):
		var k: Dictionary = kids[i]
		var kp := "%s.%s%d" % [path, a.id, i]
		var kr: Dictionary = spec.runes[k.rune]
		var own: Array[String] = []
		for o in by_path.get(kp, []):
			if o.depth == depth + 1:
				own.append(op_text(o))
		var body := " ".join(own) if not own.is_empty() else _t("no_contribution")
		var limits := _story_limits(k, by_path.get(kp, []))
		if not limits.is_empty():
			body += " " + limits
		out.append(_t("kid_line", {"indent": ind, "rune": rune_name(k.rune) + (" · " + ability_name(k.rune, k.pick) if k.has("pick") else ""), "grade": int(k.grade), "carrier": car, "body": body}))
		for x in rej.get(kp, []):
			out.append(_t("rejected_line", {"indent": ind, "family": family_name(x.family), "reason": x.reason}))
		if notes.has(kp):
			out.append(ind + "    " + notes[kp])
		for ka in kr.abilities:
			if ka.grade <= k.grade and (not k.has("pick") or ka.id == k.pick) and not k.grafts.get(ka.id, []).is_empty():
				out.append(_t("nested_heading", {"indent": ind, "rune": rune_name(k.rune), "ability": ability_name(k.rune, ka.id)}))
				out.append(ind + "    " + story_trigger(ka, by_path.get(kp, [])))
				out.append_array(_kid_lines(k, ka, kp, depth + 1, by_path, rej, notes))
	return out

func rune_value(rune_id: String, grade: int) -> float:
	var e: Dictionary = spec.economy
	var v: float = e.rune_buy_g1_mana[spec.runes[rune_id].buy]
	for k in range(2, grade + 1):
		v = 2 * v + e.combine.fee_mana_per_target_grade_minus_1 * (k - 1)
	return v

func graft_fee(n: int) -> float:
	var fee: Dictionary = spec.economy.graft_fee
	return float(fee.get("base_mana", 20)) * pow(float(fee.get("growth", 1.3)), n - 2)

func _build_cost(n: Dictionary) -> Array:
	var runes := rune_value(n.rune, n.grade)
	var fees := 0.0
	var size := 1
	var steps := 0
	for a in spec.runes[n.rune].abilities:
		for k in sorted_kids(n.grafts.get(a.id, [])):
			var child := _build_cost(k)
			runes += child[0]
			fees += child[1]
			size += child[2]
			steps += child[3] + 1
			fees += graft_fee(size)
	return [runes, fees, size, steps]

func cost(text_or_node: Variant) -> Dictionary:
	var root: Dictionary = parse(text_or_node) if text_or_node is String else text_or_node
	if root.has("error"):
		return root
	var values := _build_cost(root)
	return {"runes_mana": int(_fixed(values[0], 0)),
		"graft_fees_mana": int(_fixed(values[1], 0)),
		"total_mana": int(_fixed(values[0] + values[1], 0)), "mana_stone": 0,
		"nodes": values[2], "graft_steps": values[3],
		"note": _t("cost_note")}

## Locale files use named {field} placeholders; literal percent signs need no escaping.
## Failure preserves the active locale. The packaged Turkish table defines the schema.
func set_locale(path: String) -> Error:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		if not _locale.is_empty():
			push_error(_t("locale_load", {"path": path}))
		return ERR_PARSE_ERROR
	if not _locale_reference.is_empty() and not _same_locale_schema(_locale_reference, data):
		push_error(_t("locale_invalid", {"path": path}))
		return ERR_INVALID_DATA
	if not data.has("locale_id") or not data.has("decimal"):
		return ERR_INVALID_DATA
	_locale = data
	locale_id = data.locale_id
	locale_keys_used["locale_id"] = true
	locale_keys_used["decimal"] = true
	if _locale_reference.is_empty():
		_locale_reference = data.duplicate(true)
	return OK

func _fields(text: String) -> Array[String]:
	var fields: Array[String] = []
	var re: RegEx = RegEx.new()
	re.compile("\\{([^{}]+)\\}")
	for m in re.search_all(text):
		fields.append(m.get_string(1))
	fields.sort()
	return fields

func _same_locale_schema(reference: Variant, candidate: Variant) -> bool:
	if reference is Dictionary:
		if not candidate is Dictionary or reference.size() != candidate.size():
			return false
		for key in reference:
			if not candidate.has(key) or not _same_locale_schema(reference[key], candidate[key]):
				return false
		return true
	return candidate is String and _fields(reference) == _fields(candidate)

func _lookup(parts: Array) -> String:
	var value: Variant = _locale
	for part in parts:
		assert(value is Dictionary and value.has(part))
		value = value[part]
	assert(value is String)
	locale_keys_used[".".join(parts)] = true
	return value

func _text(section: String, key: String) -> String:
	return _lookup([section, key])

func _t(key: String, values: Dictionary = {}) -> String:
	if values.has("grade"):
		values = values.duplicate()
		values.grade = int(values.grade)
	return _format_template(_text("templates", key), values)

func rune_name(rune_id: String) -> String:
	return _lookup(["runes", rune_id, "name"])

func rune_identity(rune_id: String) -> String:
	return _lookup(["runes", rune_id, "identity"])

func ability_name(rune_id: String, ability_id: String) -> String:
	return _lookup(["runes", rune_id, "abilities", ability_id, "name"])

func ability_desc(rune_id: String, ability_id: String, grade: int) -> String:
	return _format_template(_lookup(["runes", rune_id, "abilities", ability_id, "desc"]), _tmpl(spec.runes[rune_id], grade))

## The full reference remains in ability_desc/describe; ordinary UI uses the concise result.
func ability_short(rune_id: String, ability_id: String, grade: int) -> String:
	return _format_template(_lookup(["runes", rune_id, "abilities", ability_id, "short"]), _tmpl(spec.runes[rune_id], grade))

func ability_text(rune_id: String, ability_id: String, grade: int) -> String:
	return ability_short(rune_id, ability_id, grade) + "\n" + slot_trigger(rune_id, ability_id)

## Index authored ops once: mini attack copies retain the original UID.
func presentation_index(ops: Array) -> Dictionary:
	var by_path: Dictionary = {}
	var seen: Dictionary = {}
	for op in _presentation_ops(ops):
		if seen.has(op.uid):
			continue
		seen[op.uid] = true
		var path: String = op.uid.rsplit(".", true, 2)[0]
		if not by_path.has(path):
			by_path[path] = []
		by_path[path].append(op)
	return by_path

func _presentation_ops(ops: Array) -> Array:
	var out: Array = []
	for op in ops:
		out.append(op)
		for slot in op.slots:
			if slot in ["attack", "incoming"] and op.params.get("mini", 0):
				continue # derived half-power attack copies are explained by the summon
			out.append_array(_presentation_ops(op.slots[slot]))
	return out

func _own_story(ops: Array) -> String:
	var lines: Array[String] = []
	var has_mini: bool = ops.any(func(o): return bool(o.params.get("mini", 0)))
	for op in ops:
		var effect := op_text(op)
		if has_mini and op.family not in SUMMONS:
			effect = _t("story_immediate", {"effect": effect})
		lines.append(effect)
		if op.params.get("mini", 0):
			var extra: Array[String] = []
			for attack in op.slots.get("attack", []):
				if attack.family != "Damage":
					extra.append(op_text(attack))
			if not extra.is_empty():
				lines.append(_t("story_attack", {"effect": " ".join(extra)}))
	return " ".join(lines) if not lines.is_empty() else _t("no_contribution")

## Trigger text is resolved from the compiled slot owner, including transformed thresholds.
func story_trigger(a: Dictionary, ops: Array) -> String:
	for op in ops:
		if a.id not in op.abilities:
			continue
		var p: Dictionary = op.params
		if a.carrier == "threshold" and op.family == "ApplyStatus":
			match p.status:
				"charge":
					var electric_hit: bool = int(op.depth) == 0 and ops.any(func(o): return o.family == "Damage" and o.params.element == "electric")
					return _t("story_charge" if electric_hit else "story_charge_stacks", {"n": _f(p.max)})
				"cold": return _t("story_cold", {"n": _f(p.threshold)})
				"poison": return _t("story_poison", {"n": _f(p.get("stack_threshold", p.max_stacks))})
				"bleed": return _t("story_bleed", {"n": _f(p.max_int)})
		if a.has("trigger_key") and a.carrier != "threshold":
			return slot_trigger(op.rune, a.id)
		if a.carrier == "retarget":
			return _t("story_target_" + op.family) if op.family in ["SpawnFragments", "ChainTransfer", "Pierce"] else _t("story_target")
	return slot_trigger(str(ops[0].rune), a.id) if not ops.is_empty() else ""

## Explain omitted effects using the donor's authored operations, never rune-pair exceptions.
func _story_limits(n: Dictionary, ops: Array) -> String:
	var lines: Array[String] = []
	var r: Dictionary = spec.runes[n.rune]
	if n.has("pick"):
		for definition in r.ops.values():
			if definition.family in SUMMONS and not ops.any(func(o): return o.family == definition.family):
				lines.append(_t("story_no_call" if definition.family == "MeteorCall" else "story_no_summon", {"ability": ability_name(n.rune, n.pick), "rune": rune_name(n.rune)}))
				break
	# A status donor can look like it carries the later status too (slow vs cold).
	# Compare authored status identities, rather than naming a specific rune or pair.
	var statuses: Array = []
	for op in ops:
		if op.family == "ApplyStatus":
			statuses.append(op.params.status)
	if not statuses.is_empty():
		for a in r.abilities:
			for key in a.ops:
				var definition: Dictionary = r.ops[key]
				if definition.family == "ApplyStatus" and definition.status not in statuses:
					if int(a.grade) > int(n.grade):
						lines.append(_t("story_locked", {"ability": ability_name(n.rune, a.id), "rune": rune_name(n.rune), "grade": int(a.grade)}))
					elif n.has("pick"):
						lines.append(_t("story_unpicked", {"ability": ability_name(n.rune, n.pick), "excluded": ability_name(n.rune, a.id)}))
					return " ".join(lines)
	return " ".join(lines)

## One paragraph per branch. Nested sentences retain their event's target and actual graft power.
func node_story(n: Dictionary, path: String, by_path: Dictionary) -> String:
	var own: Array = by_path.get(path, [])
	var text := _own_story(own)
	for a in spec.runes[n.rune].abilities:
		if int(a.grade) <= int(n.grade) and (not n.has("pick") or n.pick == a.id):
			var branch := _branch_story(n, a, path, by_path)
			if not branch.is_empty():
				text += " " + branch
	var limits := _story_limits(n, own)
	return text + (" " + limits if not limits.is_empty() else "")

func _branch_story(n: Dictionary, a: Dictionary, path: String, by_path: Dictionary) -> String:
	var kids := sorted_kids(n.grafts.get(a.id, []))
	if kids.is_empty():
		return ""
	var lines: Array[String] = [story_trigger(a, by_path.get(path, []))]
	for i in kids.size():
		lines.append(_t("story_effect", {"source": ability_name(kids[i].rune, kids[i].pick) if kids[i].has("pick") else rune_name(kids[i].rune), "effect": node_story(kids[i], "%s.%s%d" % [path, a.id, i], by_path)}))
	return " ".join(lines)

## Ability detail uses the same compiled owner as its node, not the donor's native numbers.
func ability_result(ability_id: String, path: String, by_path: Dictionary) -> String:
	var own: Array = by_path.get(path, []).filter(func(o): return ability_id in o.abilities)
	return _own_story(own)

## Real branch result for an existing socket; pending donors are never compiled as a preview.
func ability_story(text_or_compiled: Variant, ability_id: String) -> String:
	var c: Dictionary = text_or_compiled if text_or_compiled is Dictionary and text_or_compiled.has("ops") else compile_recipe(text_or_compiled)
	if c.has("error"):
		return c.error.message
	var a: Dictionary = spec.runes[c.root.rune].ability_by_id[ability_id]
	return _branch_story(c.root, a, "r", presentation_index(c.ops))

## Hover text is capped at four paragraphs; the inspector retains the entire tree.
func rune_summary(text_or_compiled: Variant, max_lines: int = 4) -> String:
	var c: Dictionary = text_or_compiled if text_or_compiled is Dictionary and text_or_compiled.has("ops") else compile_recipe(text_or_compiled)
	if c.has("error"):
		return c.error.message
	var by_path := presentation_index(c.ops)
	var lines: Array[String] = [_own_story(by_path.get("r", []))]
	for a in spec.runes[c.root.rune].abilities:
		if c.root.has("pick") and c.root.pick != a.id:
			continue
		var branch := _branch_story(c.root, a, "r", by_path)
		if not branch.is_empty():
			lines.append(branch)
	var limits := _story_limits(c.root, by_path.get("r", []))
	if not limits.is_empty():
		lines[0] += " " + limits
	var limit := clampi(max_lines, 2, 4)
	if lines.size() > limit:
		var extra := lines.size() - limit + 1
		lines.resize(limit - 1)
		lines.append(_t("summary_more", {"n": extra}))
	return "\n".join(lines)

## Presentation only: the event carrier defines when this graft socket fires.
## Authored trigger_key metadata may override a carrier's default without rune-pair rules.
func slot_trigger(rune_id: String, ability_id: String) -> String:
	var ability: Dictionary = spec.runes[rune_id].ability_by_id[ability_id]
	var key: String = ability.get("trigger_key", "slot_trigger_" + str(ability.carrier))
	var text := _t(key, {"ability": ability_name(rune_id, ability_id)})
	if rune_id == "mana" and ability_id == "mana_siphon":
		text += _t("mana_graft_note")
	return text

func carrier_name(carrier_id: String) -> String:
	return _text("carriers", carrier_id)

func element_name(element: String) -> String:
	return _text("elements", element)

func status_name(status: String) -> String:
	return _text("statuses", status)

func family_name(family: String) -> String:
	return _text("families", family)

func grade_unlock_text(grade: int) -> String:
	return gde(grade)

func _verb_text(verb_key: String) -> String:
	# Raw Turkish verb values are opaque compiler keys, never display text.
	assert(_verb_keys.has(verb_key))
	return _text("verbs", _verb_keys[verb_key])

## Selected donors retain only the chosen authored slot. UI returns other branches before crafting.
func picked_slot(rune_id: String, pick: String) -> String:
	return str(spec.runes[rune_id].ability_by_id[pick].slot)

func node_label(n: Dictionary) -> String:
	var label: String = _t("rune_grade", {"rune": rune_name(n.rune), "grade": int(n.grade)})
	if n.has("pick"):
		label += " · " + ability_name(n.rune, n.pick)
	return label

## Preview uses the real compiler at the receiver carrier and ordinary graft depth.
func picked_export_preview(n: Dictionary, pick: String, carrier: String) -> String:
	var selected: Dictionary = n.duplicate(true)
	selected["pick"] = pick
	var checked: Dictionary = validate(selected)
	if checked.has("error"):
		return checked.error.message
	var rejected: Array = []
	var notes: Array = []
	var ops: Array = _compile_node(selected, 1, float(spec.carriers[carrier].coef), carrier,
		str(spec.carriers[carrier].chain_verb), "r.preview0", rejected, notes)
	var lines: Array[String] = []
	for op in ops:
		lines.append(op_text(op))
		if op.family == "ModifyIncomingDamage":
			lines.append(_text("ui", "pick_defense_note"))
	return "; ".join(lines)
