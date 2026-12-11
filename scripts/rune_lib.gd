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
const RuneDescribe := preload("res://scripts/rune_describe.gd")
const SlotMigrations := preload("res://scripts/rune_slot_migrations.gd")
const RuneModes := preload("res://scripts/rune_modes.gd")
const Combat := preload("res://scripts/combat.gd")
const SupportData := preload("res://scripts/support/support_data.gd")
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
	var problems := validate_spec()
	if not problems.is_empty():
		push_error("Invalid rune catalog %s: %s" % [spec_path, "; ".join(problems)])
	for rid in spec.runes:
		_index_rune(rid, spec.runes[rid])
	for cid in spec.carriers:
		_verb_keys[spec.carriers[cid].chain_verb] = "carrier." + cid
	_token.compile("[a-z_]+\\p{Nd}|[a-z_]+|[{}\\[\\]:,!()=]")
	_node_token.compile("^([a-z_]+)(\\p{Nd})$")
	# Python's Unicode str whitespace includes U+001C..001F, unlike PCRE's \\s.
	_whitespace.compile("[\\x{0009}-\\x{000d}\\x{001c}-\\x{0020}\\x{0085}\\x{00a0}\\x{1680}\\x{2000}-\\x{200a}\\x{2028}\\x{2029}\\x{202f}\\x{205f}\\x{3000}]+")
	_nonprintable.compile("[\\p{C}\\p{Z}]")


func _index_rune(rid: String, r: Dictionary) -> void:
	r["id"] = rid
	r["ability_by_id"] = {}
	for a in r.abilities:
		r.ability_by_id[a.id] = a
		if not str(a.get("chain_verb", "")).is_empty():
			_verb_keys[str(a.chain_verb)] = "ability." + rid + "." + str(a.id)


## Runtime extension hook (Phase D): register a data-driven rune definition + optional locale block
## without touching central compiler tables. Returns empty array on success, or schema error strings.
func register_rune(rune_id: String, rune_def: Dictionary, locale_entry: Dictionary = {}) -> Array[String]:
	var errs := validate_rune_def(rune_id, rune_def)
	if not errs.is_empty():
		return errs
	var r: Dictionary = rune_def.duplicate(true)
	if not r.has("order"):
		r["order"] = spec.runes.size() + 1
	spec.runes[rune_id] = r
	_index_rune(rune_id, r)
	if not _locale.is_empty() and _locale.has("runes"):
		var loc := locale_entry.duplicate(true) if not locale_entry.is_empty() else _default_rune_locale(rune_id, r)
		_locale.runes[rune_id] = loc
	return []


func unregister_rune(rune_id: String) -> void:
	if spec.runes.has(rune_id):
		for a in spec.runes[rune_id].get("abilities", []):
			var cv := str(a.get("chain_verb", ""))
			if not cv.is_empty() and _verb_keys.get(cv, "") == "ability." + rune_id + "." + str(a.id):
				_verb_keys.erase(cv)
		spec.runes.erase(rune_id)
	if not _locale.is_empty() and _locale.has("runes"):
		_locale.runes.erase(rune_id)


func _default_rune_locale(rune_id: String, r: Dictionary) -> Dictionary:
	var abs_loc: Dictionary = {}
	for a in r.abilities:
		var aid := str(a.id)
		abs_loc[aid] = {"name": aid.capitalize(), "desc": aid.capitalize(), "short": aid.capitalize()}
	return {"name": rune_id.capitalize(), "identity": str(r.get("element", "arcane")).capitalize(), "abilities": abs_loc}


func validate_rune_def(rune_id: String, r: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	if rune_id.is_empty():
		errs.append("rune_id is empty")
	for req in ["element", "kind", "grades", "ops", "abilities"]:
		if not r.has(req):
			errs.append("%s: missing required field '%s'" % [rune_id, req])
	if not errs.is_empty():
		return errs
	for a in r.abilities:
		if not a.has("id") or not a.has("grade") or not a.has("carrier") or not a.has("slot"):
			errs.append("%s: ability missing id/grade/carrier/slot" % rune_id)
			continue
		if not spec.carriers.has(str(a.carrier)):
			errs.append("%s.%s: unknown carrier '%s'" % [rune_id, str(a.id), str(a.carrier)])
		for op_key in a.get("ops", []):
			if not r.ops.has(op_key):
				errs.append("%s.%s: unknown op '%s'" % [rune_id, str(a.id), str(op_key)])
	errs.append_array(_catalog_errors(rune_id, r))
	return errs


static func _check_families(value: Variant, path: String, errors: Array[String]) -> void:
	if value is Dictionary:
		if value.has("family"):
			var family := str(value.family)
			if family not in SUMMONS and not Combat.has_family(family):
				errors.append("%s: unknown family '%s'" % [path, family])
		for key in value:
			var child = value[key]
			if child is Dictionary or child is Array:
				_check_families(child, "%s.%s" % [path, key], errors)
	elif value is Array:
		for i in value.size():
			_check_families(value[i], "%s[%d]" % [path, i], errors)


static func _catalog_errors(rid: String, r: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for key in r.ops:
		_check_families(r.ops[key], "%s.ops.%s" % [rid, key], errors)
	for a in r.abilities:
		var path := "%s.%s" % [rid, a.get("id", "?")]
		var graft: Dictionary = a.get("graft", {})
		for key in graft.get("ops", {}):
			_check_families(graft.ops[key], "%s.graft.ops.%s" % [path, key], errors)
		for key in graft:
			if key != "ops":
				_check_families(graft[key], "%s.graft.%s" % [path, key], errors)
		# Extensions without V4 projections can still be used as attack runes.
		if a.has("v4"):
			var error := SupportData.operator_error(path, a)
			if not error.is_empty():
				errors.append(error)
	return errors


func validate_spec() -> Array[String]:
	var errs: Array[String] = []
	for rid in spec.runes:
		errs.append_array(validate_rune_def(str(rid), spec.runes[rid]))
	return errs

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
	# Canonical Mode C order: rune<g>=(<prepared_a>):<pick>!{...}; also accept :<pick> before =(...)
	for _pass in 2:
		if _peek(ctx) == "=" and not n.has("root_replacement"):
			_take(ctx, "=")
			_take(ctx, "(")
			var rr := _parse_node(ctx)
			if not ctx.error.is_empty():
				return {}
			_take(ctx, ")")
			if not ctx.error.is_empty():
				return {}
			n["root_replacement"] = rr
		elif _peek(ctx) == ":" and not n.has("pick"):
			_take(ctx, ":")
			n["pick"] = _take(ctx)
		else:
			break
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
	SlotMigrations.node(n, spec.get("ability_migrations", {}))
	var r: Dictionary = spec.runes[n.rune]
	var catalog_errors := _catalog_errors(n.rune, r)
	if not catalog_errors.is_empty():
		return _error("catalog", "; ".join(catalog_errors))
	if n.has("blessed") and not n.blessed is bool:
		return _error("syntax", "invalid blessing marker")
	if n.has("root_replacement") and n.root_replacement != null:
		if not n.root_replacement is Dictionary:
			return _error("root_invalid", "invalid root_replacement")
		var rr_err := RuneModes.validate_root_replacement(spec, n, n.root_replacement)
		if not rr_err.is_empty():
			return _error(str(rr_err.code), str(rr_err.get("reason", rr_err.code)))
		var rr_checked := validate(n.root_replacement)
		if rr_checked.has("error"):
			return rr_checked
	if n.has("pick") and not str(n.pick).is_empty():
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
			return _error("unknown_ability", _t("unknown_ability", {"rune": rune_name(n.rune), "ability": _repr(ab)}))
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
	if n.has("root_replacement") and n.root_replacement is Dictionary and not n.root_replacement.is_empty():
		base += "=(" + canonical(n.root_replacement) + ")"
	if n.has("pick") and not str(n.pick).is_empty():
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
	if n.has("root_replacement") and n.root_replacement is Dictionary and not n.root_replacement.is_empty():
		size += node_size(n.root_replacement)
	for kids in n.grafts.values():
		for child in kids:
			size += node_size(child)
	return size

func node_depth(n: Dictionary) -> int:
	var deepest := 0
	if n.has("root_replacement") and n.root_replacement is Dictionary and not n.root_replacement.is_empty():
		deepest = maxi(deepest, node_depth(n.root_replacement))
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

## The graft model in use. vNext (2026-11-09) is the only compiled model; the name stays for tools/tests.
func model() -> String:
	return str(spec.coefficients.get("model", "vnext"))

## Rune Kit vNext compiler (twin of resolver.compile_recipe). Natives run every open ability; a graft node runs only
## its picked ability (an unpicked legacy donor runs each open ability as its own pick). Graft ops inherit the host
## context (element, status, summon, carrier, trigger pressure) and are power-normalized ONCE by R = N / N0.
func compile_recipe(text_or_node: Variant) -> Dictionary:
	var root: Dictionary = parse(text_or_node) if text_or_node is String else text_or_node
	if root.has("error"):
		return root
	var checked: Dictionary = validate(root)
	if checked.has("error"):
		return checked
	var rejected: Array = []
	var notes: Array = []
	var ops := _compile_node(root, 0, {}, "r", rejected, notes, int(root.grade))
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
	if RuneModes.any_blessed_in_chain(node):
		paths.append(path)
	var gmap: Dictionary = RuneModes.collect_replacement_grafts(node) if (node.has("root_replacement") and node.root_replacement is Dictionary and not node.root_replacement.is_empty()) else node.get("grafts", {})
	for ability in gmap:
		var kids := sorted_kids(gmap[ability])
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
	var root_blessed: bool = RuneModes.any_blessed_in_chain(root)
	for op in walk(ops):
		var source: String = str(op.get("node", ""))
		for path in paths:
			if source == path or source.begins_with(path + "."):
				_blessing_params(op.params, op.depth == 0 and root_blessed)
				break                         # union of marked subtrees, never factor^depth


# ------------------------------------------------------------------ vNext pressure model

func _pv() -> Dictionary:
	return spec.vnext.pressure

func _window() -> float:
	return float(_pv().window_s)

## Expected distinct targets inside radius r (tiles) around one event.
func area_targets(r: float) -> float:
	return 1.0 + float(_pv().crowd_density) * PI * r * r

## Root event cadence of a rune at a grade: {rate: events per window, targets: distinct targets per event}.
func root_ctx(rune_id: String, grade: int) -> Dictionary:
	var r: Dictionary = spec.runes[rune_id]
	var s := grade_stats(r, grade)
	var w := _window()
	var rate := 0.0
	match str(r.kind):
		"meteor":
			rate = w / float(s.get("period", 3.0))
		"volcano":
			var life := float(s.get("life", 6.0))
			rate = w / float(s.get("period", 2.5)) * float(s.get("blobs", 1)) * life / (life + 1.0)
		"golem":
			rate = w / 1.0 * 0.8
		"hive":
			rate = float(s.get("beetles", 2)) * w / 1.0 * 0.75
		_:
			rate = w / float(r.get("attack_s", spec.reference.attack_period_s))
	return {"rate": rate, "targets": 1.0, "element": str(r.element), "rune": rune_id, "grade": grade}

## Slot cadence below an ability whose sub-event fires through `carrier`; `p` = params of the op owning the slot.
func slot_ctx(h: Dictionary, carrier: String, p: Dictionary) -> Dictionary:
	var pv := _pv()
	var w := _window()
	var rate := float(h.get("rate", 0.0))
	var tg := maxf(1.0, float(h.get("targets", 1.0)))
	var out := h.duplicate()
	out["carrier"] = carrier
	match carrier:
		"dot_tick", "movement":
			var dur := float(p.get("dur", 4.0))
			var cov := minf(1.0, rate * dur / (w * tg)) if w > 0.0 else 1.0
			var per := w / maxf(0.05, float(p.get("interval", 1.0))) if carrier == "dot_tick" else w * float(pv.move_tiles_s)
			out.rate = tg * cov * per
			out.targets = tg
		"retarget":
			var n := float(p.get("hops", p.get("n", p.get("k", 1.0))))
			if p.has("length"):
				n = 1.3
				if p.has("direction"):
					var contacts := contacts_per_trigger("PathStream", p)
					out.rate = rate * contacts
					out.targets = contacts
					return out
			out.rate = rate * maxf(1.0, n) * float(pv.success)
			out.targets = maxf(1.0, n * float(pv.success))
		"impact_area", "decompression_splash":
			var t := area_targets(float(p.get("r", p.get("nova_r", p.get("slam_r", 0.5)))))
			out.rate = rate * t
			out.targets = t
		"field":
			var fd := float(p.get("trail_dur", p.get("dur", 4.0)))
			if p.has("route_flow"):
				var targets := maxf(1.0, 2.0 * float(p.get("route_radius", p.get("r", 0.0))) * float(pv.get("route_density", 1.0)))
				out.rate = rate * floorf((fd + 0.000000001) / maxf(0.05, float(p.get("tick_interval", 1.0)))) * targets
				out.targets = targets
			else:
				out.rate = rate * minf(fd, w) * float(pv.field_targets)
				out.targets = float(pv.field_targets)
		"threshold":
			var n2 := float(p.get("threshold", p.get("max", p.get("max_stacks", p.get("max_int", pv.default_threshold)))))
			out.rate = rate / maxf(1.0, n2)
			out.targets = 1.0
		"death":
			out.rate = rate * float(pv.kill_share)
			out.targets = 1.0
		"heal":
			out.rate = rate * float(pv.heal_share)
		_:
			pass
	return out

## Effective contacts one trigger of op `o` produces (o.params resolved, element-free).
func contacts_per_trigger(family: String, p: Dictionary) -> float:
	var pv := _pv()
	var c := 1.0
	match family:
		"PathGather":
			c = maxf(1.0, 2.0 * float(p.get("route_radius", 0.0)) * float(pv.get("route_density", 1.0)))
		"PathStream":
			c = maxf(1.0, float(p.get("length", 0.0)) * float(pv.get("route_density", 1.0)) * float(pv.success))
		"AreaImpact", "Ring", "ExpandingRing", "Decompression":
			c = area_targets(float(p.get("r", 0.5)))
		"SpawnFragments":
			c = float(p.get("n", 1)) * float(pv.success)
		"Fork", "Volley":
			c = float(p.get("k", p.get("n", 1))) * float(pv.success)
		"ChainTransfer":
			c = float(p.get("hops", 1)) * float(pv.success)
		"Pierce":
			c = float(p.get("n", 1)) * float(pv.success)
		"Line", "Wave":
			c = 1.3
		"TravelingWave":
			c = 1.6
		"MultiImpact", "ScatteredImpacts":
			c = float(p.get("n", 1)) * area_targets(float(p.get("r", 0.3)))
		"MeteorFall":
			c = float(p.get("n", 1)) * area_targets(float(p.get("r", 0.45)))
		"SummonVolcano":
			c = float(p.get("life", 6)) / maxf(0.1, float(p.get("period", 2.5))) * float(p.get("blobs", 1)) * 0.9
		"SummonGolem":
			c = float(p.get("life", 10)) / maxf(0.1, float(p.get("attack_s", 1.0))) * 0.8
		"SummonHive":
			c = float(p.get("beetles", 2)) * float(p.get("life", 10)) / maxf(0.1, float(p.get("bite_s", 1.0))) * 0.75
		"OnKill":
			if bool(p.get("child_event", false)):
				c = float(pv.kill_share)
			else:
				c = float(pv.kill_share) * float(p.get("life", 4)) / maxf(0.1, float(p.get("bite_s", 1.0))) * 0.75
		"CreateGroundField":
			if p.has("route_flow"):
				c = floorf((float(p.get("dur", 1.0)) + 0.000000001) / maxf(0.05, float(p.get("tick_interval", 1.0)))) * maxf(1.0, 2.0 * float(p.get("route_radius", p.get("r", 0.0))) * float(pv.get("route_density", 1.0)))
			else:
				c = float(p.get("dur", 1.0)) * float(pv.field_targets)
		"OnDeath":
			c = float(pv.kill_share) * 3.0
		"ThresholdCounter":
			c = 1.0 / maxf(1.0, float(p.get("threshold", 3)))
		"InvokeNativeAttack", "Intercept", "CadenceRamp":
			c = 1.0
	var every := float(p.get("every", 0))
	if every > 1.0:
		c /= every
	return c

## Projected contacts in the window for op family/params delivered at host cadence h.
func pressure_contacts(family: String, p: Dictionary, h: Dictionary) -> float:
	if family == "ApplyStatus" and str(p.get("status", "")) in spec.vnext.statuses_dot:
		var dot := slot_ctx(h, "dot_tick" if str(p.status) != "bleed" else "movement", p)
		return float(dot.rate) * maxf(1.0, float(p.get("max_stacks", 1)) * 0.5 + 0.5)
	return float(h.get("rate", 0.0)) * contacts_per_trigger(family, p)

## Native cadence of an ability inside its own rune: the root event, or the slot of the ability whose sub-event
## natively fires it (spec runes.<id>.abilities[].vnext.native_trigger, or an op's "under").
func native_ctx(rune_id: String, grade: int, ability: Dictionary) -> Dictionary:
	var r: Dictionary = spec.runes[rune_id]
	var stats := grade_stats(r, grade)
	var h := root_ctx(rune_id, grade)
	for key in ability.ops:
		var d: Dictionary = r.ops[key]
		if d.has("under"):
			var parent: Dictionary = r.ops[d.under[0]]
			for a in r.abilities:
				if str(a.slot) == str(d.under[1]) and d.under[0] in a.ops:
					return slot_ctx(h, str(a.carrier), _resolve(parent, stats))
	var trig := str(ability.get("vnext", {}).get("native_trigger", ""))
	if not trig.is_empty() and r.ability_by_id.has(trig):
		var a2: Dictionary = r.ability_by_id[trig]
		var owner: Dictionary = r.ops[a2.ops[-1]]
		return slot_ctx(h, str(a2.carrier), _resolve(owner, stats))
	return h

## Per-contact multiplier of one graft node (vNext §2.1). Returns {m, econ, n, n0, r}.
func pressure_mult(ops_defs: Array, h: Dictionary, native: Dictionary, depth: int, donor_grade: int, host_grade: int) -> Dictionary:
	var n := 0.0
	var n0 := 0.0
	for d in ops_defs:
		n += pressure_contacts(str(d.family), d, h)
		n0 += pressure_contacts(str(d.family), d, native) if not str(d.family) in SUMMONS else float(native.get("rate", 0.0))
	var pv := _pv()
	var r := maxf(1.0, n / n0) if n0 > 0.0 else 1.0
	var depth_k := pow(float(pv.depth_base), maxi(0, depth - 1))
	var q := 1.0 + float(pv.quality_host_grade) * maxi(0, host_grade - donor_grade)
	var econ_k := pow(float(pv.get("economy_depth_base", pv.depth_base)), maxi(0, depth - 1))   # VN2-B: deep mana grafts do not snowball
	return {"m": pow(r, -float(pv.alpha)) * depth_k * q, "econ": pow(r, -float(pv.economy_alpha)) * econ_k,
		"n": n, "n0": n0, "r": r}


# ------------------------------------------------------------------ compile

const _INLINE_SLOTS := ["attack", "impact", "then"]

## Resolve one op definition: $stats, @element; nested inline slot lists stay definitions (compiled by _make_op).
func _bind(v: Variant, stats: Dictionary, element: String) -> Variant:
	if v is String:
		if v == "@element":
			return element
		if v.begins_with("$"):
			return stats.get(v.substr(1), 0)
		return v
	if v is Dictionary:
		var out: Dictionary = {}
		for k in v:
			out[k] = _bind(v[k], stats, element)
		return out
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_bind(x, stats, element))
		return out
	return v

func _make_op(d: Dictionary, uid: String, n: Dictionary, depth: int, carrier: String, verb: String, node_path: String) -> Dictionary:
	var params: Dictionary = d.duplicate(true)
	params.erase("family")
	params.erase("under")
	var op := {"uid": uid, "family": d.family, "params": params, "rune": n.rune, "grade": int(n.grade), "depth": depth,
		"abilities": [], "slots": {}, "slot_meta": {}, "carrier": carrier, "verb": verb, "node": node_path}
	for slot in _INLINE_SLOTS:
		if params.has(slot) and params[slot] is Array:
			var kids: Array = []
			var i := 0
			for kd in params[slot]:
				kids.append(_make_op(kd, "%s.%s%d" % [uid, slot, i], n, depth, carrier, verb, node_path))
				i += 1
			params.erase(slot)
			op.slots[slot] = kids
			op.slot_meta[slot] = {"carrier": "entity_attack" if slot == "attack" else ("impact_hit" if slot == "impact" else "threshold")}
	return op

## Multiply damage-class numbers (and natives / inline slots) by m; economy numbers by econ.
func _scale_op(op: Dictionary, m: float, econ: float) -> void:
	_scale_params(op.params, m, econ)
	for slot in _INLINE_SLOTS:
		for kid in op.slots.get(slot, []):
			_scale_op(kid, m, econ)


func _scale_same_depth(op: Dictionary, target_depth: int, m: float, econ: float) -> void:
	_scale_params(op.params, m, econ)
	for slot in op.slots:
		for kid in op.slots[slot]:
			if int(kid.depth) == target_depth:
				_scale_same_depth(kid, target_depth, m, econ)


func _carry_pressure_same_depth(op: Dictionary, target_depth: int, info: Dictionary) -> void:
	op.params["pressure"] = info
	for slot in op.slots:
		for kid in op.slots[slot]:
			if int(kid.depth) == target_depth:
				_carry_pressure_same_depth(kid, target_depth, info)

func _scale_params(p: Dictionary, m: float, econ: float) -> void:
	var c: Dictionary = spec.coefficients
	# Route control can lose force under pressure, but grade/depth bonuses never amplify it.
	var route_control: bool = p.has("route_flow") or p.has("route_radius") and p.has("dist")
	for k in p:
		var v = p[k]
		if (v is int or v is float) and not v is bool:
			if k == "dist" and route_control:
				p[k] = float(v) * minf(1.0, m)
			elif k in c.get("economy_params", []):
				p[k] = float(v) * econ
			elif k in c.damage_params and k not in ["power", "frac"]:
				p[k] = float(v) * m
		elif k == "native" and v is Array:
			for x in v:
				_scale_params(x, m, econ)
		elif k == "route_flow" and v is Dictionary and v.has("dist"):
			v["dist"] = float(v.dist) * minf(1.0, m)
	# Propagators keep their own shape (falloff, fraction); the node multiplier rides on top once.
	if p.has("frac") or p.has("power") or p.has("pct") and p.has("range"):
		p["scale"] = float(p.get("scale", 1.0)) * m

## The ability that produced an op also owns its inline payload (unit attack, meteor impact, death fragments).
func _own(op: Dictionary, ability_id: String) -> void:
	op.abilities.append(ability_id)
	for slot in _INLINE_SLOTS:
		for kid in op.slots.get(slot, []):
			_own(kid, ability_id)

func _carry_pressure(op: Dictionary, info: Dictionary) -> void:
	op.params["pressure"] = info
	for slot in _INLINE_SLOTS:
		for kid in op.slots.get(slot, []):
			_carry_pressure(kid, info)

## Status / DoT ops of one event list at a given depth (vNext transforms target the host's existing status).
func _host_status(ops: Array, depth: int) -> Variant:
	for o in ops:
		if int(o.depth) == depth and o.family == "ApplyStatus" and _transformable(o):
			return o
	return null

## Transforms change a damage-over-time status, an imprint or a mana mark; other statuses get an imprint.
func _transformable(o: Variant) -> bool:
	return o != null and o.family == "ApplyStatus" and (str(o.params.get("status", "")) in spec.vnext.statuses_dot or str(o.params.get("status", "")) == "mana_mark")

func _host_summon(ops: Array, depth: int, family: String = "") -> Variant:
	for o in ops:
		if int(o.depth) == depth and o.family in SUMMONS and (family.is_empty() or o.family == family):
			return o
	return null

## Apply a transform patch to a host status op (vnext.transform_keys merge rules). Returns the stacking factor F.
func _patch_status(op: Dictionary, patch: Dictionary) -> float:
	var p: Dictionary = op.params
	var rules: Dictionary = spec.vnext.transform_keys
	var old_max := maxf(1.0, float(p.get("max_stacks", 1)))
	var old_acc := float(p.get("accel", 1.0)) if float(p.get("accel", 1.0)) > 0.0 else 1.0
	for k in patch:
		var v = patch[k]
		if k == "extra_max_stacks":
			var cur := int(p.get("extra_max_stacks", 0))
			p["extra_max_stacks"] = maxi(cur, int(v))      # strongest source per operation key
			continue
		var rule := str(rules.get(k, "max"))
		if not p.has(k) or float(p.get(k, 0)) == 0.0:
			p[k] = v
		elif rule == "min":
			p[k] = minf(float(p[k]), float(v))
		elif rule == "add":
			p[k] = float(p[k]) + float(v)
		else:
			p[k] = maxf(float(p[k]), float(v))
	var new_max := old_max + float(p.get("extra_max_stacks", 0))
	var new_acc := float(p.get("accel", 1.0)) if float(p.get("accel", 1.0)) > 0.0 else 1.0
	var before := old_max / pow(old_acc, old_max - 1.0)
	var after := new_max / pow(new_acc, new_max - 1.0)
	return maxf(1.0, after / before)

func _imprint_op(path: String, n: Dictionary, depth: int, element: String, carrier: String, adapter: String) -> Dictionary:
	var a: Dictionary = spec.vnext.adapters.get(adapter, spec.vnext.adapters.imprint)
	var d: Dictionary
	if adapter == "micro_mark":
		d = {"family": "ApplyStatus", "status": "mana_mark", "mark_pct": float(a.mark_pct), "r": 1.0, "dur": float(a.dur), "adapter": adapter}
	else:
		d = {"family": "ApplyStatus", "status": "imprint", "element": element, "dur": float(a.dur), "max_stacks": 1,
			"amp": float(a.amp_per_level), "adapter": "imprint"}
	return _make_op(d, "%s.%s%d.imprint" % [path, n.rune, n.grade], n, depth, carrier, "", path)

## Host context of one ability slot of node `n` (whose compiled ops are `node_ops`, top level of its event).
func _slot_host(h: Dictionary, a: Dictionary, owner: Variant, node_ops: Array, depth: int) -> Dictionary:
	var carrier := str(a.carrier)
	var p: Dictionary = owner.params if owner != null else {}
	var out := slot_ctx(h, carrier, p)
	if owner != null and owner.family != "ApplyStatus" and str(owner.family) not in ["ChainTransfer", "Pierce", "AreaImpact", "SpawnFragments", "Fork"]:
		# Units, meteors, counters, replays...: their sub-event fires once per produced contact.
		var c := contacts_per_trigger(str(owner.family), owner.params)
		out.rate = float(h.get("rate", 0.0)) * c
		out.targets = maxf(1.0, c)
	out["depth"] = depth
	out["status"] = null
	out["summon"] = null
	if _transformable(owner):
		out.status = owner
	elif str(a.slot) == "event":
		out.status = _host_status(node_ops, depth)
	if owner != null and owner.family in SUMMONS:
		out.summon = owner
	elif str(a.slot) == "event":
		out.summon = _host_summon(node_ops, depth)
	return out

func _compile_node(n: Dictionary, depth: int, host: Dictionary, path: String, rejected: Array, notes: Array, host_grade: int) -> Array:
	var craft_mode := RuneModes.resolve_craft_mode(spec, n, depth)
	if depth == 0:
		if craft_mode == RuneModes.MODE_ROOT_REPLACEMENT:
			var src := RuneModes.effective_root(n)
			var sr: Dictionary = spec.runes[src.rune]
			var sstats := grade_stats(sr, int(src.grade))
			var sopen: Array = []
			for a in sr.abilities:
				if a.grade <= int(src.grade):
					sopen.append(a)
			# Strictly replace B's root with A (never A+B); gather active grafts across every replacement layer.
			var merged_grafts: Dictionary = RuneModes.collect_replacement_grafts(n)
			return _compile_native(src, sr, sstats, sopen, path, rejected, notes, int(src.grade), merged_grafts, true)
		var r0: Dictionary = spec.runes[n.rune]
		var stats0 := grade_stats(r0, n.grade)
		var open0: Array = []
		for a in r0.abilities:
			if a.grade <= n.grade and (not n.has("pick") or str(n.pick).is_empty() or a.id == n.pick):
				open0.append(a)
		return _compile_native(n, r0, stats0, open0, path, rejected, notes, host_grade)
	if craft_mode == RuneModes.MODE_NATIVE_ATTACK:
		return _compile_native_attack(n, depth, host, path, rejected, notes, host_grade)
	var r: Dictionary = spec.runes[n.rune]
	var stats := grade_stats(r, n.grade)
	var open_abs: Array = []
	var locked: Array = []
	for a in r.abilities:
		if a.grade <= n.grade:
			if not n.has("pick") or str(n.pick).is_empty() or a.id == n.pick:
				open_abs.append(a)
		else:
			locked.append(a)
	if depth > 0 and (not n.has("pick") or str(n.pick).is_empty()) and not locked.is_empty():
		var nxt: Dictionary = locked[0]
		notes.append({"path": path, "text": _t("compile_locked", {"rune": rune_name(n.rune), "grade": n.grade, "ability": ability_name(n.rune, nxt.id), "unlock": gde(nxt.grade)})})
	var out: Array = []
	for a in open_abs:
		out.append_array(_compile_graft(n, r, stats, a, depth, host, path, rejected, notes, host_grade))
	return out

## Native rune (depth 0): every open ability's ops, "under" ops nested in their parent's slot, then grafts per slot.
func _compile_native(n: Dictionary, r: Dictionary, stats: Dictionary, open_abs: Array, path: String, rejected: Array, notes: Array, host_grade: int, extra_grafts: Dictionary = {}, replace_grafts := false) -> Array:
	var built: Dictionary = {}
	var out: Array = []
	var element := str(r.element)
	for a in open_abs:
		for key in a.ops:
			if not built.has(key):
				var d: Dictionary = _bind(r.ops[key], stats, element)
				var op := _make_op(d, "%s.%s%d.%s" % [path, n.rune, n.grade, key], n, 0, "", "", path)
				built[key] = op
				if r.ops[key].has("under") and built.has(r.ops[key].under[0]):
					var parent: Dictionary = built[r.ops[key].under[0]]
					var slot := str(r.ops[key].under[1])
					if not parent.slots.has(slot):
						parent.slots[slot] = []
					parent.slots[slot].append(op)
					for ab2 in r.abilities:
						if str(ab2.slot) == slot and r.ops[key].under[0] in ab2.ops and not parent.slot_meta.has(slot):
							parent.slot_meta[slot] = {"carrier": ab2.carrier, "ability": ab2.id, "verb": _chain_verb(ab2)}
				else:
					out.append(op)
			built[key].abilities.append(a.id)
	var h := root_ctx(n.rune, int(n.grade))
	h["depth"] = 0
	for a in open_abs:
		var kids: Array = extra_grafts.get(a.id, []).duplicate() if replace_grafts else n.grafts.get(a.id, []).duplicate()
		if not replace_grafts and extra_grafts.has(a.id):
			kids.append_array(extra_grafts[a.id])
		if kids.is_empty():
			continue
		var owner = null
		for key in a.ops:
			if built.has(key):
				owner = built[key]
		if str(a.slot) == "event":
			owner = null
		var sh := _slot_host(h, a, owner, out, 0)
		var children := _compile_kids(n, a, kids, 1, sh, path, rejected, notes, host_grade)
		_attach(out, owner, str(a.slot), a, children)
	return out


## V4 Mode B (NATIVE_ATTACK, G1 pick at depth >= 1): invokes the donor's full native attack at its actual
## item grade (with its natural element and open natural G1..Gn abilities). Plain Mode B carries ONLY G1
## slot grafts; a Mode C carrier (n.root_replacement) carries effective_root(n) with ALL its prepared grafts.
func _compile_native_attack(n: Dictionary, depth: int, host: Dictionary, path: String, rejected: Array, notes: Array, host_grade: int) -> Array:
	var has_rr: bool = n.has("root_replacement") and n.root_replacement is Dictionary and not n.root_replacement.is_empty()
	var src: Dictionary = RuneModes.effective_root(n)
	var r: Dictionary = spec.runes[src.rune]
	var stats := grade_stats(r, int(src.grade))
	var element := str(r.element)
	var carrier := str(host.get("carrier", "event"))
	var verb := str(host.get("verb", ""))
	var g1_ab: Dictionary = r.abilities[0]
	var open_abs: Array = []
	for a in r.abilities:
		if int(a.grade) <= int(src.grade):
			open_abs.append(a)
	var built: Dictionary = {}
	var native_ops: Array = []
	for a in open_abs:
		for key in a.ops:
			if not built.has(key):
				var d: Dictionary = _bind(r.ops[key], stats, element)
				var op := _make_op(d, "%s.%s%d.%s" % [path, src.rune, int(src.grade), key], src, depth, carrier, verb, path)
				built[key] = op
				if r.ops[key].has("under") and built.has(r.ops[key].under[0]):
					var parent: Dictionary = built[r.ops[key].under[0]]
					var slot := str(r.ops[key].under[1])
					if not parent.slots.has(slot):
						parent.slots[slot] = []
					parent.slots[slot].append(op)
					for ab2 in r.abilities:
						if str(ab2.slot) == slot and r.ops[key].under[0] in ab2.ops and not parent.slot_meta.has(slot):
							parent.slot_meta[slot] = {"carrier": ab2.carrier, "ability": ab2.id, "verb": _chain_verb(ab2)}
				else:
					native_ops.append(op)
			built[key].abilities.append(a.id)
	var summon_op = null
	for op in native_ops:
		if str(op.family) in SUMMONS:
			summon_op = op
			break
	var wrapper: Dictionary
	var payload_slot := "attack"
	if summon_op != null and str(summon_op.family) == "MeteorCall":
		payload_slot = "impact"
		var fall_def := {
			"family": "MeteorFall",
			"n": 1,
			"delay": float(stats.get("delay", 0.8)),
			"spread": 0.0,
			"r": 0.45,
			"element": element,
			"native_attack": 1,
			"donor_rune": str(src.rune),
			"donor_grade": int(src.grade),
		}
		wrapper = _make_op(fall_def, "%s.%s%d.meteor" % [path, src.rune, int(src.grade)], src, depth, carrier, verb, path)
		wrapper.abilities.append(g1_ab.id)
		var impact_ops: Array = []
		for op in native_ops:
			if not is_same(op, summon_op):
				impact_ops.append(op)
		wrapper.slots["impact"] = impact_ops
		wrapper.slot_meta["impact"] = {"carrier": "impact_hit", "ability": g1_ab.id, "verb": _chain_verb(g1_ab)}
	elif summon_op != null:
		payload_slot = "attack"
		wrapper = summon_op
		wrapper.params["mini"] = 1
		wrapper.params["picked"] = 1
		wrapper.params["element"] = element
		wrapper.params["native_attack"] = 1
		wrapper.params["donor_rune"] = str(src.rune)
		wrapper.params["donor_grade"] = int(src.grade)
		var atk_ops: Array = []
		var inc_ops: Array = []
		for op in native_ops:
			if is_same(op, summon_op):
				continue
			if str(op.family) == "ModifyIncomingDamage":
				inc_ops.append(op)
			else:
				atk_ops.append(op)
		if not atk_ops.is_empty():
			wrapper.slots["attack"] = atk_ops
			wrapper.slot_meta["attack"] = {"carrier": "entity_attack", "ability": g1_ab.id, "verb": _chain_verb(g1_ab)}
		if not inc_ops.is_empty():
			wrapper.slots["incoming"] = inc_ops
			wrapper.slot_meta["incoming"] = {"carrier": "defense"}
	else:
		payload_slot = "attack"
		var inv_def := {
			"family": "InvokeNativeAttack",
			"kind": str(r.kind),
			"element": element,
			"donor_rune": str(src.rune),
			"donor_grade": int(src.grade),
			"native_attack": 1,
		}
		wrapper = _make_op(inv_def, "%s.%s%d.native_attack" % [path, src.rune, int(src.grade)], src, depth, carrier, verb, path)
		wrapper.abilities.append(g1_ab.id)
		wrapper.slots["attack"] = native_ops
		wrapper.slot_meta["attack"] = {"carrier": str(g1_ab.carrier), "ability": g1_ab.id, "verb": _chain_verb(g1_ab)}
	var native_r := root_ctx(str(src.rune), int(src.grade))
	var scale_def: Dictionary = wrapper.params.duplicate(false)
	scale_def["family"] = wrapper.family
	var info := pressure_mult([scale_def], host, native_r, depth, int(src.grade), host_grade)
	info["node"] = path
	_scale_same_depth(wrapper, depth, float(info.m), float(info.econ))
	_carry_pressure_same_depth(wrapper, depth, info)
	if not wrapper.slots.has(payload_slot):
		wrapper.slots[payload_slot] = []
	var payload_list: Array = wrapper.slots[payload_slot]
	var sub_h := root_ctx(str(src.rune), int(src.grade))
	var c_trig := contacts_per_trigger(str(wrapper.family), wrapper.params)
	sub_h["rate"] = float(host.get("rate", 0.0)) * c_trig
	sub_h["targets"] = maxf(1.0, c_trig)
	sub_h["depth"] = depth
	var merged_b_grafts: Dictionary = RuneModes.collect_replacement_grafts(n, g1_ab.id) if has_rr else {g1_ab.id: n.grafts.get(g1_ab.id, [])}
	for a in open_abs:
		var kids: Array = merged_b_grafts.get(a.id, [])
		if kids.is_empty():
			continue
		var owner = null
		for key in a.ops:
			if built.has(key) and (summon_op == null or not is_same(built[key], summon_op)):
				owner = built[key]
		if owner == null and summon_op != null and str(summon_op.family) != "MeteorCall" and a.id != g1_ab.id and str(a.slot) != "event":
			for key in a.ops:
				if built.has(key) and is_same(built[key], summon_op):
					owner = wrapper
					break
		if str(a.slot) == "event":
			owner = null
		var sh := _slot_host(sub_h, a, owner, payload_list, depth)
		sh["element"] = element
		if owner == null:
			sh["rate"] = float(sub_h.rate)
		var children := _compile_kids(src, a, kids, depth + 1, sh, path, rejected, notes, host_grade)
		_attach(payload_list, owner, str(a.slot), a, children)
	return [wrapper]

func _chain_verb(a: Dictionary) -> String:
	var v := str(a.get("chain_verb", ""))
	return v if not v.is_empty() else str(spec.carriers[a.carrier].chain_verb)

func _compile_kids(n: Dictionary, a: Dictionary, kids: Array, depth: int, sh: Dictionary, path: String, rejected: Array, notes: Array, host_grade: int) -> Array:
	var children: Array = []
	var ordered := sorted_kids(kids)
	sh["verb"] = _chain_verb(a)
	for i in range(ordered.size()):
		children.append_array(_compile_node(ordered[i], depth, sh, "%s.%s%d" % [path, a.id, i], rejected, notes, host_grade))
	return children

## Children of slot `slot` go below `owner` (or into the event list `out` when there is no owner).
func _attach(out: Array, owner: Variant, slot: String, a: Dictionary, children: Array) -> void:
	if children.is_empty():
		return
	if owner == null:
		out.append_array(children)
		return
	if not owner.slots.has(slot):
		owner.slots[slot] = []
	owner.slots[slot].append_array(children)
	owner.slot_meta[slot] = {"carrier": a.carrier, "ability": a.id, "verb": _chain_verb(a)}
	for option in ["exit_reasons", "allow_dead"]:
		if a.has(option):
			owner.slot_meta[slot][option] = a[option]

## One picked ability of a donor node at depth >= 1, bound to the receiving host context.
func _compile_graft(n: Dictionary, r: Dictionary, stats: Dictionary, a: Dictionary, depth: int, host: Dictionary, path: String, rejected: Array, notes: Array, host_grade: int) -> Array:
	if not a.has("graft"):
		return []                                # a native-only (test) ability has no donor form
	var ad := RuneModes.resolve_adapter(spec, a, host)
	if not bool(ad.ok):
		rejected.append({"path": path, "donor": "%s%d" % [n.rune, n.grade],
			"family": str(a.get("v4", {}).get("operator", a.id)), "reason": str(ad.reason)})
		return []
	var g: Dictionary = a.graft
	var element := str(host.get("element", r.element))
	var carrier := str(host.get("carrier", "event"))
	var verb := str(host.get("verb", ""))
	var out: Array = []
	var owner = null
	var owner_slot := str(g.get("owner_slot", a.slot))
	var native := native_ctx(n.rune, int(n.grade), a)
	var hs = host.get("summon")
	var sp: Dictionary = g.get("summon_patch", {})
	if not sp.is_empty() and hs != null and (str(sp.get("family", "")).is_empty() or hs.family == sp.family):
		# The host already owns a summon of the right kind: the mechanic changes that summon.
		var bound: Dictionary = _bind(sp, stats, element)
		for k in bound.get("params", {}):
			hs.params[k] = bound.params[k]
		if bound.has("incoming"):
			var inc := _make_op(bound.incoming, "%s.%s%d.incoming" % [path, n.rune, n.grade], n, depth, carrier, verb, path)
			inc.abilities.append(a.id)
			if not hs.slots.has("incoming"):
				hs.slots["incoming"] = []
			hs.slots.incoming.append(inc)
			owner = inc                                # the subtree reacts when the guarded unit is hit
			owner_slot = str(a.slot)
		if not hs.has("patched_by"):
			hs["patched_by"] = []
		hs.patched_by.append({"node": path, "rune": n.rune, "grade": int(n.grade), "ability": a.id, "depth": depth,
			"patch": bound.get("params", {}), "incoming": bound.get("incoming", {}), "target": hs.family})
	elif str(ad.adapter) == "threshold_counter" and g.has("counter_fallback"):
		var cf_def: Dictionary = _bind(g.counter_fallback, stats, element)
		var info_cf := pressure_mult([cf_def], host, native, depth, int(n.grade), host_grade)
		info_cf["node"] = path
		var op_cf := _make_op(cf_def, "%s.%s%d.counter" % [path, n.rune, n.grade], n, depth, carrier, verb, path)
		_own(op_cf, a.id)
		op_cf["host_element"] = element
		op_cf.params["adapter"] = "threshold_counter"
		_scale_op(op_cf, float(info_cf.m), float(info_cf.econ))
		_carry_pressure(op_cf, info_cf)
		out.append(op_cf)
		owner = op_cf
		owner_slot = str(a.slot)
	elif str(ad.adapter) == "cadence_ramp" and g.has("cadence_fallback"):
		var cr_def: Dictionary = _bind(g.cadence_fallback, stats, element)
		var op_cr := _make_op(cr_def, "%s.%s%d.cadence" % [path, n.rune, n.grade], n, depth, carrier, verb, path)
		_own(op_cr, a.id)
		op_cr["host_element"] = element
		op_cr.params["adapter"] = "cadence_ramp"
		op_cr.params["pressure"] = {"m": 1.0, "econ": 1.0, "n": 0.0, "n0": 0.0, "r": 1.0, "node": path}
		out.append(op_cr)
		owner = op_cr
		owner_slot = str(a.slot)
	elif str(g.mode) == "transform":
		var st = host.get("status")
		var made := false
		if st == null:
			st = _imprint_op(path, n, depth, element, carrier, str(g.get("adapter", "imprint")))
			st.abilities.append(a.id)
			out.append(st)
			host["status"] = st                    # later sibling transforms change the same carrier
			made = true
		var patch: Dictionary = _bind(g.patch, stats, element)
		var f := RuneModes.apply_transform_normalized(spec, st, patch, depth)
		if not st.has("transformed_by"):
			st["transformed_by"] = []
		st.transformed_by.append({"node": path, "rune": n.rune, "grade": int(n.grade), "ability": a.id, "depth": depth,
			"patch": patch, "f": f, "target": str(st.params.get("status", "")), "imprint": made})
		owner = st
		owner_slot = str(a.slot)
		if made:
			st.params["pressure"] = {"m": 1.0, "econ": 1.0, "n": 0.0, "n0": 0.0, "r": 1.0, "node": path}
	else:
		var defs: Array = []
		for key in g.ops:
			# User 2026-11-24: a grafted STATUS keeps its own element (burn stays fire, wet stays water) — it is not
			# re-coloured by the host; other payloads (hits, fields, forks) still inherit the host element.
			var el_k: String = str(r.element) if str(g.ops[key].get("family", "")) == "ApplyStatus" else element
			defs.append(_bind(g.ops[key], stats, el_k))
		var info := pressure_mult(defs, host, native, depth, int(n.grade), host_grade)
		info["node"] = path
		var i := 0
		for key in g.ops:
			var op := _make_op(defs[i], "%s.%s%d.%s" % [path, n.rune, n.grade, key], n, depth, carrier, verb, path)
			_own(op, a.id)
			op["host_element"] = element              # presentation only (effect names); never serialized
			if op.family == "CreateGroundField":
				op.params["tick_slot"] = a.slot           # a picked trail-slot field follows its target (fire_trail)
			if not str(ad.anchor_fallback).is_empty():
				op.params["anchor_fallback"] = str(ad.anchor_fallback)
			_scale_op(op, float(info.m), float(info.econ))
			_carry_pressure(op, info)
			if op.family in SUMMONS:
				op.params["mini"] = 1                 # grafted unit: spawned per event, full lifetime, no cooldown
				op.params["picked"] = 1
			out.append(op)
			i += 1
		var own := str(g.get("owner", ""))
		if own.is_empty():
			owner = out[-1] if not out.is_empty() else null
		else:
			var parts := own.split(".")
			for op in out:
				if op.uid.ends_with("." + parts[0]):
					owner = op
			if owner != null and parts.size() == 3:
				owner = owner.slots.get(parts[1], [])[int(parts[2])]
	# The donor's own subtree hangs on the picked ability's slot of the produced owner.
	var kids: Array = n.grafts.get(a.id, [])
	if not kids.is_empty():
		var nested_owner = owner
		if bool(g.get("inline_grafts", false)) or (owner != null and owner.family == "ApplyStatus" and str(g.mode) != "transform" and str(a.slot) == "event"):
			nested_owner = null
		var sh := _slot_host(host, a, nested_owner, out, depth)
		sh["element"] = element
		if nested_owner == null:
			# Event-slot donors re-use the receiving cadence; their own grafts run at the same events.
			sh.rate = host.get("rate", 0.0)
		var children := _compile_kids(n, a, kids, depth + 1, sh, path, rejected, notes, host_grade)
		_attach(out, nested_owner, owner_slot, a, children)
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
	var eff: Dictionary = RuneModes.effective_root(host)
	var r: Dictionary = spec.runes[eff.rune]
	var a = r.ability_by_id.get(ability)
	if a == null:
		return [false, [_t("graft_unknown", {"ability": ability})]]
	if int(a.grade) > int(eff.grade):
		return [false, [_t("graft_locked", {"ability": ability_name(eff.rune, a.id), "rune": rune_name(eff.rune), "unlock": gde(a.grade)})]]
	var probe: Dictionary = {"rune": host.rune, "grade": host.grade, "grafts": {ability: [donor]}}
	if host.has("root_replacement") and host.root_replacement is Dictionary and not host.root_replacement.is_empty():
		probe["root_replacement"] = host.root_replacement.duplicate(true)
	var c := compile_recipe(probe)
	if c.has("error"):
		return [false, [c.error.message]]
	var donor_found := false
	for o in walk(c.ops):
		if int(o.depth) == 1:
			donor_found = true
			break
		for entry in o.get("transformed_by", []) + o.get("patched_by", []):
			if int(entry.get("depth", 0)) == 1:
				donor_found = true
				break
		if donor_found:
			break
	var reasons: Array[String] = []
	for x in c.rejected:
		reasons.append(_t("graft_reason", {"prefix": _t("incompatible_prefix") if not donor_found else "", "reason": x.reason}))
	if not donor_found and reasons.is_empty():
		reasons.append(_t("incompatible_word"))
	return [donor_found, reasons]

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
	var s := _fixed(x, 3).rstrip("0").rstrip(".")
	if s == "-0": s = "0"
	return s.replace(".", _locale.decimal)

func _pct(x: float) -> String:
	return _f(x * 100)

## Keep fractional cooldowns such as 0.25 s exact in player-facing text.
func _seconds(x: float) -> String:
	return _fixed(x, 2).trim_suffix("0").trim_suffix("0").trim_suffix(".").replace(".", _locale.decimal)

func op_text(o: Dictionary) -> String:
	return RuneDescribe.op_text(self, o)

func effect_name(o: Dictionary) -> String:
	return RuneDescribe.effect_name(self, o)

func describe(text_or_compiled: Variant) -> String:
	return RuneDescribe.describe(self, text_or_compiled)

func _tmpl(r: Dictionary, g: int) -> Dictionary:
	var t: Dictionary = {"freeze_immunity": _f(float(spec.statuses.cold.get("reapply_immunity_s", 0.0)))}
	var wet_head: Dictionary = spec.statuses.get("wet", {}).get("head", {})
	t["wet_head_step_s"] = _f(float(wet_head.get("step_s", 0.5)))
	t["wet_head_cap"] = int(wet_head.get("cap", 5))
	var stats := grade_stats(r, g)
	if stats.has("life"):
		t["decay_s"] = _f(float(stats.life) * float(spec.summon_decay.stretch))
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
		for parameter in op:
			var value = op[parameter]
			# grade references ("$bite_s") resolve from this grade's stats (4 Dec: hive's bite interval read "?")
			if value is String and str(value).begins_with("$") and stats.has(str(value).substr(1)):
				var ref = stats[str(value).substr(1)]
				if ref is int or ref is float:
					value = ref
			if value is int or value is float:
				var field := "op_%s_%s" % [key, parameter]
				t[field] = _f(value)
				t[field + "_pct"] = _pct(value)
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

func _status_word(st: String) -> String:
	return RuneDescribe.status_word(self, st)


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
	if n.has("root_replacement") and n.root_replacement is Dictionary and not n.root_replacement.is_empty():
		var rr_child := _build_cost(n.root_replacement)
		runes += rr_child[0]
		fees += rr_child[1]
		size += rr_child[2]
		steps += rr_child[3] + 1
		fees += graft_fee(size)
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
	if reference is Array:
		if not candidate is Array or reference.size() != candidate.size():
			return false
		for i in reference.size():
			if not _same_locale_schema(reference[i], candidate[i]):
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

func presentation_index(ops: Array) -> Dictionary:
	return RuneDescribe.presentation_index(ops)

func story_trigger(a: Dictionary, ops: Array) -> String:
	return RuneDescribe.story_trigger(self, a, ops)

func node_story(n: Dictionary, path: String, by_path: Dictionary, host_rune := "", host_ability: Dictionary = {}) -> String:
	return RuneDescribe.node_story(self, n, path, by_path, host_rune, host_ability)

func _branch_story(n: Dictionary, a: Dictionary, path: String, by_path: Dictionary) -> String:
	return RuneDescribe.branch_story(self, n, a, path, by_path)

func ability_result(ability_id: String, path: String, by_path: Dictionary,
		host_rune := "", host_ability: Dictionary = {}) -> String:
	return RuneDescribe.ability_result(self, ability_id, path, by_path, host_rune, host_ability)

func ability_story(text_or_compiled: Variant, ability_id: String) -> String:
	return RuneDescribe.ability_story(self, text_or_compiled, ability_id)

func rune_summary(text_or_compiled: Variant, max_lines: int = 4) -> String:
	return RuneDescribe.rune_summary(self, text_or_compiled, max_lines)

func slot_trigger(rune_id: String, ability_id: String) -> String:
	return RuneDescribe.slot_trigger(self, rune_id, ability_id)

func carrier_name(carrier_id: String) -> String:
	return _text("carriers", carrier_id)

func element_name(element: String) -> String:
	return _text("elements", element)

func status_name(status: String) -> String:
	return _text("statuses", status)

func family_name(family: String) -> String:
	return _text("families", family)

func _verb_text(verb_key: String) -> String:
	# Raw Turkish verb values are opaque compiler keys, never display text.
	assert(_verb_keys.has(verb_key))
	return _text("verbs", _verb_keys[verb_key])

func node_label(n: Dictionary) -> String:
	return RuneDescribe.node_label(self, n)

func picked_export_preview(n: Dictionary, pick: String, carrier: String, host: Dictionary = {}, ability := "") -> String:
	return RuneDescribe.picked_export_preview(self, n, pick, carrier, host, ability)
