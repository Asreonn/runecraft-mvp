extends RefCounted
## Supporter system data + SupportProgram compiler (2026-11-24, docs/design/supporter/…Uygulama_Plani.md §3, §6).
## - `data/supporter_bodies_v1.json`: the 14 supporter bodies (merged into the body registry by scripts/bodies.gd).
## - `data/support_projections_v1.json`: roles, modes, stacking contract, Jolt, and ONE generic projection table keyed by
##   the ability's v4 operator (`operators`). The rune catalogue stays data/rune_mechanics_v1.json; a new rune whose
##   abilities use known operators works on every supporter body without new code. An operator missing from the table is
##   reported as UNRESOLVED_SUPPORT_PROJECTION by validate() (never a silent no-op).
## A supporter's rune recipe compiles to a damage-free program: depth 0 = main rune (buff/debuff of its tags, no
## condition), depth 1 = first grafts (gated by the parent's eligibility), depth ≥ 2 = deep grafts working on the
## parent's own event. No rune-pair or body-id special cases anywhere: only operator kinds and coverage providers.

const RuneModes := preload("res://scripts/rune_modes.gd")
const BODIES_PATH := "res://data/supporter_bodies_v1.json"
const PROJ_PATH := "res://data/support_projections_v1.json"
const ALLY_KINDS := ["amp", "extend", "status_patch", "speed", "range"]
const ENEMY_KINDS := ["vuln", "slow", "armor_down", "heal_cut", "control_taken", "hop_refund", "jolt"]
const ENEMY_EVENT_KINDS := ["hop_refund", "jolt"]

static var _bodies: Dictionary = {}
static var _proj: Dictionary = {}


static func bodies() -> Dictionary:
	if _bodies.is_empty():
		_bodies = JSON.parse_string(FileAccess.get_file_as_string(BODIES_PATH)).bodies
	return _bodies


static func proj() -> Dictionary:
	if _proj.is_empty():
		_proj = JSON.parse_string(FileAccess.get_file_as_string(PROJ_PATH))
	return _proj


static func modes() -> Array:
	return proj().modes


static func valid_mode(m: String) -> bool:
	return m in proj().modes


## How far a supporter body reaches, in tiles (the range overlay / build preview shows this instead of an attack
## range): circle / annulus radius, cone length, link / partner reach.
static func reach(body_id: String) -> float:
	var cv: Dictionary = bodies().get(body_id, {}).get("coverage", {})
	for k in ["r", "link_r", "partner_r"]:
		if cv.has(k):
			return float(cv[k])
	return 0.0


static func grade_potency(g: int) -> float:
	return float(proj().grade_potency[clampi(g, 1, 5) - 1])


# ------------------------------------------------------------------ tags

## The tags a rune's own damage carries: its element, its G1 status (poison / bleed) and "summon" for summon runes.
static func rune_tags(spec: Dictionary, rune_id: String) -> Array:
	var r: Dictionary = spec.runes.get(rune_id, {})
	if r.is_empty():
		return []
	var out: Array = [str(r.get("element", "physical"))]
	for a in r.abilities:
		if int(a.grade) == 1:
			for k in a.get("graft", {}).get("ops", {}):
				var o: Dictionary = a.graft.ops[k]
				if str(o.get("family", "")) == "ApplyStatus" and not str(o.get("status", "")) in out:
					out.append(str(o.status))
	if str(r.get("kind", "")) in ["volcano", "golem", "hive"]:
		out.append("summon")
	return out


## The status an ability works on: its own ApplyStatus status, else (transform abilities) the nearest lower-grade
## ApplyStatus of the same rune (toxic_stack → poison, mana_echo → mana_mark).
static func _status_of(r: Dictionary, a: Dictionary) -> String:
	for k in a.get("graft", {}).get("ops", {}):
		var o: Dictionary = a.graft.ops[k]
		if str(o.get("family", "")) == "ApplyStatus":
			return str(o.status)
	return ""


static func host_status(r: Dictionary, a: Dictionary) -> String:
	var best := ""
	var best_g := -1
	for b in r.abilities:
		if int(b.grade) < int(a.grade) and int(b.grade) > best_g:
			var s := _status_of(r, b)
			if s != "":
				best = s
				best_g = int(b.grade)
	return best


static func _family_of(a: Dictionary) -> String:
	for k in a.get("graft", {}).get("ops", {}):
		return str(a.graft.ops[k].get("family", ""))
	return ""


static func _subst(v: Variant, env: Dictionary) -> Variant:
	if v is String and v.begins_with("$"):
		return env.get(v, v)
	if v is Array:
		var out: Array = []
		for x in v:
			var s = _subst(x, env)
			if s is Array:
				for y in s:
					if not y in out and str(y) != "":
						out.append(y)
			elif not s in out and str(s) != "":
				out.append(s)
		return out
	if v is Dictionary:
		var d: Dictionary = {}
		for k in v:
			d[k] = _subst(v[k], env)
		return d
	return v


static func operator_error(path: String, ability: Dictionary) -> String:
	var operator := str(ability.get("v4", {}).get("operator", ""))
	if not proj().operators.get(operator, {}).is_empty():
		return ""
	return "UNRESOLVED_SUPPORT_PROJECTION %s (operator %s)" % [path, operator if not operator.is_empty() else "?"]


## One ability's ally / enemy support op, bound to the ability ($rune tags, $family, $status, $host_status).
## Returns {} when the operator has no projection (validate() reports it).
static func project(spec: Dictionary, rune_id: String, a: Dictionary) -> Dictionary:
	var op := str(a.get("v4", {}).get("operator", ""))
	var row: Dictionary = proj().operators.get(op, {})
	if row.is_empty():
		return {}
	var r: Dictionary = spec.runes[rune_id]
	var env := {"$rune": rune_tags(spec, rune_id), "$family": _family_of(a), "$status": _status_of(r, a), "$host_status": host_status(r, a)}
	return {"operator": op, "tags": _subst(row.get("tags", []), env), "ally": _subst(row.ally, env), "enemy": _subst(row.enemy, env)}


## Plan §3.4 / §9.11: every ability of every rune must resolve to a usable ally AND enemy projection.
static func validate(spec: Dictionary) -> Array:
	var errs: Array = []
	for rid in spec.runes:
		for a in spec.runes[rid].abilities:
			var problem := operator_error("%s.%s" % [rid, a.id], a)
			if not problem.is_empty():
				errs.append(problem)
				continue
			var p := project(spec, rid, a)
			if not str(p.ally.get("kind", "")) in ALLY_KINDS:
				errs.append("BAD_ALLY_KIND %s.%s %s" % [rid, a.id, str(p.ally.get("kind", ""))])
			if not str(p.enemy.get("kind", "")) in ENEMY_KINDS:
				errs.append("BAD_ENEMY_KIND %s.%s %s" % [rid, a.id, str(p.enemy.get("kind", ""))])
			if str(p.ally.kind) == "extend" and str(p.ally.get("family", "")) == "":
				errs.append("EXTEND_WITHOUT_FAMILY %s.%s" % [rid, a.id])
			if str(p.ally.kind) == "status_patch" and str(p.ally.get("status", "")) == "":
				errs.append("PATCH_WITHOUT_STATUS %s.%s" % [rid, a.id])
	for bid in bodies():
		var b: Dictionary = bodies()[bid]
		if not str(b.get("coverage", {}).get("provider", "")) in ["circle", "annulus", "cone", "attacker_area", "overlap", "graph", "triangle"]:
			errs.append("BAD_COVERAGE %s" % bid)
		if not str(b.get("clock", {}).get("kind", "")) in ["always", "pulse", "dwell", "threshold"]:
			errs.append("BAD_CLOCK %s" % bid)
	return errs


# ------------------------------------------------------------------ compiler

## Compile a supporter's rune node into a SupportProgram:
## {main, grade, tags, branches: [{id, depth, parent, rune, grade, ability, operator, slot, tags, ally, enemy, native}]}.
## branches[0] is the main rune; every graft keeps its parent index (scope), siblings stay independent.
static func compile(spec: Dictionary, rl, node) -> Dictionary:
	if node == null or not node is Dictionary or not spec.runes.has(str(node.get("rune", ""))):
		return {}
	var root: Dictionary = RuneModes.effective_root(node)
	var g := clampi(int(root.grade), 1, 5)
	var tags := rune_tags(spec, str(root.rune))
	var P: Dictionary = proj()
	var prog := {"main": str(root.rune), "grade": g, "tags": tags, "branches": []}
	prog.branches.append({"id": "%s%d" % [root.rune, g], "depth": 0, "parent": -1, "rune": str(root.rune), "grade": g,
		"ability": "", "operator": "base", "slot": "", "tags": tags, "native": false,
		"ally": {"kind": "amp", "tags": tags, "pct": float(P.base.ally_pct[g - 1])},
		"enemy": {"kind": "vuln", "tags": tags, "pct": float(P.base.enemy_pct[g - 1])}})
	var grafts: Dictionary = RuneModes.collect_replacement_grafts(node) if RuneModes.resolve_craft_mode(spec, node, 0) == RuneModes.MODE_ROOT_REPLACEMENT else node.get("grafts", {})
	_walk(spec, rl, grafts, 0, 1, prog, str(root.rune), g)
	for a in spec.runes[root.rune].abilities:
		if int(a.grade) > g:
			continue
		var projection := project(spec, str(root.rune), a)
		if not bool(projection.get("ally", {}).get("native_grant", false)):
			continue
		prog.branches.append({"id": "%s%d:%s" % [root.rune, g, a.id], "depth": 0, "parent": -1,
			"rune": str(root.rune), "grade": g, "ability": str(a.id), "operator": projection.operator,
			"slot": "", "own_slot": str(a.slot), "tags": projection.tags, "native": false,
			"ally": projection.ally, "enemy": projection.enemy, "def": a})
	return prog


static func _walk(spec: Dictionary, rl, grafts: Dictionary, parent: int, depth: int, prog: Dictionary, host_rune: String, host_grade: int) -> void:
	var keys := grafts.keys()
	keys.sort()
	for host_ab in keys:
		var slot := ""
		for a in spec.runes.get(host_rune, {}).get("abilities", []):
			if str(a.id) == str(host_ab):
				slot = str(a.get("slot", ""))
		var kids: Array = rl.sorted_kids(grafts[host_ab]) if rl != null else grafts[host_ab]
		for d in kids:
			if not d is Dictionary or not spec.runes.has(str(d.get("rune", ""))):
				continue
			var r: Dictionary = spec.runes[d.rune]
			var dg := clampi(int(d.get("grade", 1)), 1, 5)
			var picks: Array = []
			for a in r.abilities:
				if int(a.grade) <= dg and (str(d.get("pick", "")) == "" or str(a.id) == str(d.pick)):
					picks.append(a)
			for a in picks:
				var p := project(spec, str(d.rune), a)
				if p.is_empty():
					prog.get_or_add("unresolved", []).append("%s.%s" % [d.rune, a.id])
					continue
				var native: bool = str(p.operator) == "InvokeNativeAttack"
				var ally: Dictionary = p.ally.duplicate(true)
				var enemy: Dictionary = p.enemy.duplicate(true)
				if bool(ally.get("of_base", false)):
					ally.pct = float(ally.pct) * float(proj().base.ally_pct[dg - 1])
				if bool(enemy.get("of_base", false)):
					enemy.pct = float(enemy.pct) * float(proj().base.enemy_pct[dg - 1])
				var idx: int = prog.branches.size()
				prog.branches.append({"id": "%s%d:%s" % [d.rune, dg, a.id], "depth": depth, "parent": parent, "rune": str(d.rune),
					"grade": dg, "ability": str(a.id), "operator": p.operator, "slot": slot, "own_slot": str(a.get("slot", "")),
					"tags": p.tags, "native": native, "ally": ally, "enemy": enemy, "def": a})
				_walk(spec, rl, d.get("grafts", {}), idx, depth + 1, prog, str(d.rune), dg)


## Branch text for the tower card / craft preview (plain data → ui/i18n keys; no UI drawing here).
static func branch_scale(branch: Dictionary) -> float:
	return 1.0 if int(branch.depth) == 0 else float(proj().donor_grade_scale[clampi(int(branch.grade), 1, 5) - 1])


static func describe(prog: Dictionary, mode: String, potency := 1.0) -> Array:
	var out: Array = []
	for b in prog.get("branches", []):
		var o: Dictionary = b.ally if mode == "ally" else b.enemy
		out.append({"depth": int(b.depth), "id": str(b.id), "kind": str(o.get("kind", "")), "tags": o.get("tags", []),
			"status": str(o.get("status", "")), "pct": float(o.get("pct", 0.0)),
			"add": o.get("add", {}), "mult": o.get("mult", {}), "patch": o.get("patch", {}),
			"grant": bool(o.get("grant", false)) and (int(b.depth) > 0 or bool(o.get("native_grant", false))),
			"scale": potency * branch_scale(b), "ability": str(b.ability), "rune": str(b.rune),
			"conditional": int(b.depth) == 1, "event_scoped": int(b.depth) >= 2})
	return out
