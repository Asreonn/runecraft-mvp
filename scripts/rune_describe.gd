extends RefCounted
## Stateless player-facing rune, op, graft-tree and preview text formatter extracted from scripts/rune_lib.gd.
## Takes the RuneLib instance (`rl`) explicitly so there are zero script cycles and zero RefCounted cycles.

const _INLINE_SLOTS := ["attack", "impact", "then"]
const SUMMONS := ["SummonVolcano", "SummonGolem", "SummonHive", "MeteorCall"]
const RuneModes := preload("res://scripts/rune_modes.gd")

## Carriers whose sub-event has no payload of its own: it carries the host effect (a DoT tick its status, a status
## application / threshold / bleed step its status, a push the push — combat.gd host_ctx), so a spreader grafted
## there spreads that effect rather than hitting.
const SPREAD_CARRIERS := ["dot_tick", "status_apply", "threshold", "forced_move", "movement"]
const SPREADERS := ["ChainTransfer", "Pierce", "AreaImpact", "SpawnFragments", "MultiImpact", "Fork", "Line", "Wave",
	"Ring", "Replay", "Volley", "Relay"]


static func op_text(rl, o: Dictionary) -> String:
	var t := _op_text(rl, o)
	var p: Dictionary = o.get("params", {})
	var every := int(p.get("every", 0))
	if every > 1:
		t += rl._t("op_every_target" if str(p.get("every_scope", "node")) == "target" else "op_every", {"n": every})
	if p.get("ally_only", false):
		t += rl._t("op_ally_only")
	if p.get("dedupe_by_uid", false):
		t += rl._t("op_dedupe_by_uid")
	var pr: Dictionary = p.get("pressure", {})
	if int(o.get("depth", 0)) > 0 and not pr.is_empty() and float(pr.get("n0", 0.0)) > 0.0 and _pressure_shown(rl, o):
		var total := _contact_damage(o) * float(pr.n)
		t += rl._t("op_pressure", {"n": rl._f(float(pr.n)), "n0": rl._f(float(pr.n0)), "m": rl._fixed(float(pr.m), 2).replace(".", rl._locale.decimal),
			"total": rl._t("op_pressure_total", {"total": rl._f(total)}) if total > 0.0 else ""})
	if int(o.get("depth", 0)) > 0 and not o.get("abilities", []).is_empty() and not p.has("adapter"):
		var nm := effect_name(rl, o)
		if not nm.is_empty() and nm != rl.ability_name(str(o.rune), str(o.abilities[0])):
			t = rl._t("op_effect_name", {"name": nm}) + t
	return t


## The pressure note only where the multiplier changes something: damage, economy or a carried fraction.
## Pure control (slow, wet, stun, push...) is never normalized, so it gets no note.
static func _pressure_shown(rl, o: Dictionary) -> bool:
	var p: Dictionary = o.get("params", {})
	if p.has("scale") or _contact_damage(o) > 0.0:
		return true
	for k in rl.spec.coefficients.get("economy_params", []) + ["mana"]:
		if p.has(k):
			return true
	return false


## Per-contact damage of one compiled op (spec units, before the runtime pace): its own amount / dps, inline
## payload (unit attack, meteor impact) or native list.
static func _contact_damage(o: Dictionary) -> float:
	var p: Dictionary = o.get("params", {})
	var d := float(p.get("amount", p.get("dps", p.get("per_tile", 0.0))))
	for slot in _INLINE_SLOTS:
		for x in o.get("slots", {}).get(slot, []):
			if str(x.get("node", "")) == str(o.get("node", "")):
				d += float(x.params.get("amount", 0.0)) * float(p.get("frac", 1.0)) if slot == "impact" else float(x.params.get("amount", 0.0))
	for x in p.get("native", []):
		d += float(x.get("amount", 0.0))
	return d


## Player-facing name of what a graft produced: the donor ability's effect template with the HOST element / status
## ("Contagious Burn", "Electric Shrapnel", "Fiery Meteor Rain").
static func effect_name(rl, o: Dictionary) -> String:
	var rid := str(o.get("rune", ""))
	var aid := str(o.abilities[0]) if not o.get("abilities", []).is_empty() else ""
	if rid.is_empty() or aid.is_empty() or not rl._locale.runes.has(rid) or not rl._locale.runes[rid].abilities.has(aid):
		return ""
	var entry: Dictionary = rl._locale.runes[rid].abilities[aid]
	if not entry.has("effect"):
		return ""
	var p: Dictionary = o.get("params", {})
	var el := str(o.get("host_element", p.get("element", "")))
	if el.is_empty():
		for slot in _INLINE_SLOTS:
			for x in o.get("slots", {}).get(slot, []):
				el = str(x.params.get("element", el))
		for x in p.get("native", []):
			el = str(x.get("element", el))
	if el.is_empty():
		el = str(p.get("host", {}).get("element", rl.spec.runes[rid].element))
	var status := str(p.get("target", p.get("status", "")))
	var sname: String = rl.status_name(status) if rl._locale.statuses.has(status) else status
	var eln: String = rl.element_name(el) if rl._locale.elements.has(el) else el
	return rl._format_template(str(entry.effect), {"el": eln.left(1).to_upper() + eln.substr(1), "status": sname.left(1).to_upper() + sname.substr(1)})


static func _summon_features(rl, o: Dictionary) -> String:
	var p: Dictionary = o.params
	var text := ""
	if o.family == "SummonGolem" and p.get("mini", 0) and p.has("hp"):
		text += rl._t("op_summon_health", {"hp": rl._f(p.hp)})
	if o.family == "SummonGolem" and float(p.get("slam_r", 0)) > 0:
		text += rl._t("op_golem_slam", {"n": rl._f(p.get("slam_every", 3)), "r": rl._f(p.slam_r)})
	if o.family == "SummonGolem" and float(p.get("intercept", 0)) > 0:
		text += rl._t("op_intercept", {"dur": rl._f(p.intercept)})
	if o.family == "SummonGolem" and float(p.get("quake", 0)) > 0:
		text += rl._t("op_quake", {"length": rl._f(p.quake)})
	if o.family == "SummonVolcano" and float(p.get("ramp", 0)) > 0:
		text += rl._t("op_ramp", {"pct": rl._pct(p.ramp), "every": rl._f(p.get("ramp_every", 2.0))})
	if o.family == "SummonHive":
		if float(p.get("brood", 0)) > 0:
			text += rl._t("op_hive_brood")
		if float(p.get("focus", 0)) > 0:
			text += rl._t("op_hive_focus")
		if float(p.get("relay", 0)) > 0:
			text += rl._t("op_relay_unit")
		if float(p.get("mother", 0)) > 0:
			text += rl._t("op_mother", {"pct": rl._pct(1.0 - float(p.mother))})
	return text


static func _inline_text(rl, o: Dictionary, slot: String) -> String:
	var parts: Array[String] = []
	for x in o.get("slots", {}).get(slot, []):
		if str(x.get("node", "")) == str(o.get("node", "")):
			parts.append(_op_text(rl, x))
	for x in o.get("params", {}).get("native", []):
		parts.append(_op_text(rl, {"family": x.family, "params": x, "rune": o.get("rune", ""), "grade": o.get("grade", 1), "depth": o.get("depth", 0), "verb": ""}))
	return " ".join(parts)


static func _native_effects(rl, o: Dictionary) -> String:
	var lines: Array[String] = []
	var attack: Array = o.get("slots", {}).get("attack", [])
	for op in _presentation_ops(attack):
		if op.get("node", "") == o.get("node", ""):
			lines.append(_op_text(rl, op))
	return " ".join(lines)


static func _transform_text(rl, o: Dictionary) -> String:
	var p: Dictionary = o.params
	var patch: Dictionary = p.get("patch", {})
	var host: Dictionary = p.get("host", {})
	var target := str(p.get("target", ""))
	var changes: Array[String] = []
	if target in SUMMONS:
		var feats := _summon_features(rl, {"family": target, "params": patch})
		if not p.get("incoming", {}).is_empty():
			feats += " " + rl._t("op_armor", {"pct": rl._pct(float(p.incoming.get("pct", 0.0)))})
		return rl._t("op_tf_summon", {"kind": rl._text("mini_kind", target)}) + ":" + feats
	if patch.has("extra_max_stacks"):
		var mx := maxi(1, int(host.get("max_stacks", 1)) + int(host.get("extra_max_stacks", patch.extra_max_stacks)))
		var acc := float(host.get("accel", patch.get("accel", 1.0)))
		changes.append(rl._t("op_tf_stacks", {"stacks": mx, "interval": rl._seconds(pow(acc if acc > 0.0 else 1.0, mx - 1))}))
	if patch.has("max_int"):
		changes.append(rl._t("op_tf_intensity", {"step": rl._pct(float(host.get("int_step", patch.get("int_step", 0.25)))), "max": rl._f(float(host.get("max_int", patch.max_int)))}))
	if patch.has("contagion_n"):
		changes.append(rl._t("op_tf_contagion", {"n": rl._f(float(patch.contagion_n)), "range": rl._f(float(patch.get("contagion_range", 1.5))), "pct": rl._pct(float(patch.get("contagion_frac", 0.5)))}))
	if patch.has("echo_n"):
		changes.append(rl._t("op_tf_echo", {"n": rl._f(patch.echo_n), "range": rl._f(patch.get("echo_range", 1.2))}))
	if patch.has("cadence_ramp"):
		changes.append(rl._t("op_tf_cadence", {"pct": rl._pct(patch.cadence_ramp),
			"step": rl._f(patch.get("cadence_step_s", 2.0)), "cap": rl._pct(patch.get("cadence_cap", 0.6))}))
	if patch.has("persist"):
		changes.append(rl._t("op_tf_persist", {"pct": rl._pct(float(patch.persist))}))
	if patch.has("heal_supp"):
		changes.append(rl._t("op_tf_heal", {"pct": rl._pct(float(patch.heal_supp))}))
	if patch.has("wound_ext"):
		changes.append(rl._t("op_tf_wound", {"ext": rl._f(float(patch.wound_ext))}))
	if patch.has("rupture"):
		changes.append(rl._t("op_tf_rupture", {"damage": rl._f(float(host.get("rupture", patch.rupture))), "element": rl.element_name(str(host.get("element", "blood"))), "n": rl._f(float(patch.get("rupture_every", 4)))}))
	if patch.has("crystal_chance"):
		changes.append(rl._t("op_tf_crystal", {"pct": rl._pct(float(patch.crystal_chance))}))
	var status: String = rl.status_name(target) if rl._locale.statuses.has(target) else target
	# An adapter status made for this transform is described by its own op line just before this one.
	return rl._t("op_transform", {"status": status, "changes": "; ".join(changes)})


static func _status_op_text(rl, p: Dictionary) -> String:
	match p.status:
		"burn":
			var t: String = rl._t("op_burn", {"dps": rl._f(p.dps), "dur": rl._f(p.dur), "element": rl.element_name(str(p.get("element", "fire")))})
			if int(p.get("max_stacks", 1)) + int(p.get("extra_max_stacks", 0)) > 1:
				t += rl._t("op_stacks", {"stacks": rl._f(int(p.get("max_stacks", 1)) + int(p.get("extra_max_stacks", 0)))})
			if p.get("trail_dps", 0):
				t += rl._t("op_trail", {"dps": rl._f(p.trail_dps), "dur": rl._f(p.trail_dur)})
			return t
		"slow":
			return rl._t("op_slow", {"pct": rl._pct(p.pct), "dur": rl._f(p.dur)})
		"cold":
			var t: String = rl._t("op_cold", {"threshold": rl._f(p.threshold), "freeze": rl._f(p.freeze), "immunity": rl._f(float(rl.spec.statuses.cold.get("reapply_immunity_s", 0.0)))})
			if p.get("shards", 0):
				t += rl._t("op_shards", {"shards": rl._f(p.shards), "damage": rl._f(p.shard_dmg)})
			if p.get("nova_r", 0):
				t += rl._t("op_nova", {"radius": rl._f(p.nova_r)})
			return t
		"charge":
			return rl._t("op_charge", {"max": rl._f(p.max), "burst": rl._f(p.burst), "stun": rl._f(p.stun), "element": rl.element_name(str(p.get("element", "electric")))})
		"poison":
			var t: String = rl._t("op_poison", {"dps": rl._f(p.dps), "dur": rl._f(p.dur)})
			if int(p.get("max_stacks", 1)) + int(p.get("extra_max_stacks", 0)) > 1:
				t += rl._t("op_stacks", {"stacks": rl._f(int(p.get("max_stacks", 1)) + int(p.get("extra_max_stacks", 0)))})
			if p.get("heal_supp", 0):
				t += rl._t("op_heal_supp", {"pct": rl._pct(p.heal_supp)})
			if int(p.get("contagion_n", 0)) > 0:
				t += rl._t("op_contagion", {"pct": rl._f(p.contagion_n)})
			return t
		"wet":
			return rl._t("op_wet", {"dur": rl._f(p.dur)})
		"prime":
			return rl._t("op_prime", {"dur": rl._f(p.get("dur", 0.0)), "pct": rl._pct(p.get("prime_bonus", 0.0))})
		"shred":
			return rl._t("op_shred", {"pct": rl._pct(p.pct), "dur": rl._f(p.dur)})
		"blind":
			return rl._t("op_blind", {"dur": rl._f(p.dur)})
		"lit":
			return rl._t("op_lit", {"pct": rl._pct(p.pct), "dur": rl._f(p.dur)})
		"conductive":
			return rl._t("op_conductive", {"dur": rl._f(p.dur)})
		"focus":
			return rl._t("op_focus", {"dur": rl._f(p.dur)})
		"harvest":
			return rl._t("op_harvest", {"dur": rl._f(p.dur), "mana": rl._f(p.get("mana", 0.0))})
		"imprint":
			return rl._t("op_imprint", {"dur": rl._f(p.dur), "element": rl.element_name(str(p.get("element", "arcane")))})
		"mana_mark":
			var t: String = rl._t("op_mana_mark", {"dur": rl._f(p.dur), "radius": rl._f(p.r), "pct": rl._pct(p.mark_pct)})
			if float(p.get("crystal_chance", 0)) > 0:
				t += rl._t("op_crystal", {"count": rl._pct(p.crystal_chance)})
			return t
		"stun":
			return rl._t("op_stun", {"dur": rl._f(p.dur)})
		"bleed":
			var t: String = rl._t("op_bleed", {"damage": rl._f(p.per_tile), "dur": rl._f(p.dur), "element": rl.element_name(str(p.get("element", "blood")))})
			if p.get("max_int", 1) > 1:
				t += rl._t("op_intensity", {"max": rl._f(p.max_int)})
			if p.get("rupture", 0):
				t += rl._t("op_rupture", {"damage": rl._f(p.rupture)})
			return t
	return rl._text("status_ops", p.status) if rl._locale.status_ops.has(p.status) else p.status


static func _op_text(rl, o: Dictionary) -> String:
	var p: Dictionary = o.params
	if o.family == "Transform":
		return _transform_text(rl, o)
	if p.get("mini", 0) and o.family in SUMMONS:
		var effects := _inline_text(rl, o, "attack")
		return rl._t("op_mini", {"kind": rl._text("mini_kind", o.family), "life": rl._t("op_mini_life", {"life": rl._f(p.life)}) if p.has("life") else "",
			"effects": effects}) + _summon_features(rl, o)
	match o.family:
		"SummonVolcano":
			return rl._t("op_summon_volcano", {"life": rl._f(p.life), "count": rl._f(p.blobs), "period": rl._f(p.period)}) + _summon_features(rl, o)
		"SummonGolem":
			return rl._t("op_summon_golem", {"life": rl._f(p.life), "hp": rl._f(p.hp), "period": rl._f(p.attack_s)}) + _summon_features(rl, o)
		"SummonHive":
			return rl._t("op_summon_hive", {"life": rl._f(p.life), "count": rl._f(p.beetles), "period": rl._f(p.spawn_s)}) + _summon_features(rl, o)
		"MeteorCall":
			return rl._t("op_meteor_call", {"period": rl._f(p.period), "delay": rl._f(p.delay)})
		"MeteorFall":
			return rl._t("op_meteor_fall", {"count": rl._f(p.n), "delay": rl._f(p.delay), "effects": _inline_text(rl, o, "impact")})
		"Damage":
			return rl._t("op_damage", {"amount": rl._f(p.amount), "element": rl.element_name(p.element)})
		"ApplyStatus":
			return _status_op_text(rl, p)
		"ForceMove":
			return rl._t("op_push", {"distance": rl._f(p.dist)})
		"PathGather":
			return rl._t("op_path_gather", {"radius": rl._f(p.route_radius), "distance": rl._f(p.dist)})
		"PathStream":
			return rl._t("op_path_stream", {"length": rl._f(p.length), "pct": rl._pct(float(p.frac) * float(p.get("scale", 1.0)))})
		"ManaSiphon":
			return rl._t("op_siphon", {"pct": rl._pct(p.siphon)})
		"ChainTransfer":
			return rl._t("op_chain_one" if int(p.hops) == 1 else "op_chain", {"verb": rl._verb_text(o.get("verb", "")) if rl._verb_keys.has(o.get("verb", "")) else "", "hops": rl._f(p.hops), "power": rl._f(float(p.power) * float(p.get("scale", 1.0)))})
		"Pierce":
			return rl._t("op_pierce", {"count": rl._f(p.n), "power": rl._f(float(p.power) * float(p.get("scale", 1.0)))})
		"AreaImpact":
			var t: String = rl._t("op_area", {"radius": rl._f(p.r), "pct": rl._pct(float(p.frac) * float(p.get("scale", 1.0)))})
			var nat := _inline_text(rl, o, "")
			return t + (" " + nat if not nat.is_empty() else "")
		"SpawnFragments":
			var t: String = rl._t("op_fragments", {"count": rl._f(p.n), "pct": rl._pct(float(p.frac) * float(p.get("scale", 1.0)))})
			var nat := _inline_text(rl, o, "")
			return t + (" " + nat if not nat.is_empty() else "")
		"MultiImpact":
			return rl._t("op_meteors", {"count": rl._f(p.n), "pct": rl._pct(float(p.frac) * float(p.get("scale", 1.0)))})
		"Fork":
			var t: String = rl._t("op_fork", {"count": rl._f(p.k), "pct": rl._pct(float(p.frac) * float(p.get("scale", 1.0))), "every": ""})
			var nat := _inline_text(rl, o, "")
			return t + (" " + nat if not nat.is_empty() else "")
		"Line":
			return rl._t("op_line", {"length": rl._f(p.length), "pct": rl._pct(float(p.frac) * float(p.get("scale", 1.0)))})
		"Wave":
			return rl._t("op_wave", {"length": rl._f(p.length), "pct": rl._pct(float(p.frac) * float(p.get("scale", 1.0))), "stun": rl._f(p.get("stun", 0.0))})
		"Ring":
			return rl._t("op_ring", {"delay": rl._f(p.delay), "radius": rl._f(p.r), "pct": rl._pct(float(p.frac) * float(p.get("scale", 1.0)))})
		"ExpandingRing":
			return rl._t("op_expanding_ring", {"radius": rl._f(p.get("r", 0.0)), "pct": _power_pct(rl, p)})
		"TravelingWave":
			return rl._t("op_traveling_wave", {"length": rl._f(p.get("length", 0.0)), "pct": _power_pct(rl, p)})
		"ScatteredImpacts":
			return rl._t("op_scattered_impacts", {"count": rl._f(p.get("n", 1)), "spread": rl._f(p.get("spread", 0.0)), "pct": _power_pct(rl, p)})
		"ThresholdCounter":
			return rl._t("op_threshold_counter", {"n": rl._f(p.get("threshold", 1)), "damage": rl._f(p.get("burst", 0.0)),
				"element": rl.element_name(str(p.get("element", o.get("host_element", "arcane"))))})
		"InvokeNativeAttack":
			var source := _grade_label(rl, {"rune": p.get("donor_rune", o.rune), "grade": p.get("donor_grade", o.grade)})
			return rl._t("op_invoke_native", {"src": source, "effects": _native_effects(rl, o)})
		"Intercept":
			return rl._t("op_intercept_ward", {"radius": rl._f(p.get("r", 0.0)), "dur": rl._f(p.get("dur", 0.0))})
		"CadenceRamp":
			return rl._t("op_cadence_ramp", {"pct": rl._pct(p.get("ramp", 0.0)), "step": rl._f(p.get("step_s", 2.0)), "cap": rl._pct(p.get("cap", 0.6))})
		"Replay":
			return rl._t("op_replay", {"delay": rl._f(p.delay), "pct": rl._pct(float(p.frac) * float(p.get("scale", 1.0)))})
		"Volley":
			return rl._t("op_volley", {"count": rl._f(p.n)}) + " " + _inline_text(rl, o, "")
		"Relay":
			return rl._t("op_relay") + " " + _inline_text(rl, o, "")
		"Aura":
			return rl._t("op_aura", {"radius": rl._f(p.r), "dur": rl._f(p.dur), "pct": rl._pct(1.0 - float(p.mult))})
		"Link":
			return rl._t("op_link", {"pct": rl._pct(float(p.pct) * float(p.get("scale", 1.0)))})
		"Guard":
			return rl._t("op_guard", {"pct": rl._pct(p.pct), "dur": rl._f(p.dur)})
		"OnDeath":
			var effs: Array[String] = []
			for x in o.slots.get("then", []):
				effs.append(_op_text(rl, x))
			return rl._t("op_on_death", {"dur": rl._f(p.get("dur", 3.0)), "effects": " ".join(effs)})
		"OnKill":
			if p.get("child_event", false):
				return rl._t("op_on_kill_child", {"pct": _power_pct(rl, p)})
			return rl._t("op_on_kill", {"life": rl._f(p.get("life", 4.0)), "effects": _inline_text(rl, o, "attack")})
		"CreateGroundField":
			if p.has("route_flow"):
				return rl._t("op_route_" + str(p.route_flow.mode), {"radius": rl._f(p.route_radius), "distance": rl._f(p.route_flow.dist), "dur": rl._f(p.dur), "interval": rl._f(p.tick_interval), "pct": rl._pct(float(p.get("frac", 0.0)) * float(p.get("scale", 1.0)))})
			var native_texts: Array[String] = []
			for x in p.get("native", []):
				native_texts.append(_op_text(rl, {"family": x.family, "params": x, "rune": o.rune, "grade": o.grade, "depth": o.depth, "verb": ""}))
			var kind: String = rl._t("lava_pool") if p.kind == "lava_pool" else (rl.ability_name("fire", "fire_trail") if p.kind == "fire_field" else rl.ability_name("golem", "intercept") if p.kind == "barrier" else p.kind)
			return rl._t("op_trailing" if p.get("tick_slot", "") == "trail" else "op_field", {"kind": kind, "dur": rl._f(p.dur), "effects": ", ".join(native_texts)}) + rl._t("op_field_limits", {"cadence": rl._t("op_field_event")})
		"ModifyIncomingDamage":
			return rl._t("op_armor", {"pct": rl._pct(p.pct)})
	return rl._text("family_ops", o.family) if rl._locale.family_ops.has(o.family) else (rl._text("families", o.family) if rl._locale.families.has(o.family) else o.family)


static func _power_pct(rl, p: Dictionary) -> String:
	return rl._pct(float(p.get("frac", 1.0)) * float(p.get("scale", 1.0)))


static func describe(rl, text_or_compiled: Variant) -> String:
	var c: Dictionary
	if text_or_compiled is Dictionary and text_or_compiled.has("ops"):
		c = text_or_compiled
	else:
		c = rl.compile_recipe(text_or_compiled)
	if c.has("error"):
		return c.error.message
	var n := _display_root(c.root)
	var r: Dictionary = rl.spec.runes[n.rune]
	var by_path := presentation_index(c.ops)
	var rej: Dictionary = {}
	for x in c.rejected:
		if not rej.has(x.path):
			rej[x.path] = []
		rej[x.path].append(x)
	var notes: Dictionary = {}
	for x in c.notes:
		notes[x.path] = x.text
	var title := node_label(rl, c.root)
	if rl.node_size(c.root) > 1:
		title += rl._t("title_grafts", {"count": rl.node_size(c.root) - 1, "depth": rl.node_depth(c.root) - 1})
	var lines: Array[String] = [title]
	if n.has("pick"):
		return title + "\n" + node_story(rl, n, "r", by_path)
	for a in r.abilities:
		if a.grade > n.grade:
			lines.append(rl._t("ability_locked", {"ability": rl.ability_name(n.rune, a.id), "unlock": rl.gde(a.grade)}))
			continue
		var compiled_desc: bool = n.get("blessed", false) or c.root.get("root_replacement") != null
		lines.append(rl._t("ability_line", {"ability": rl.ability_name(n.rune, a.id), "desc": ability_result(rl, a.id, "r", by_path) if compiled_desc else rl.ability_desc(n.rune, a.id, n.grade)}))
		lines.append(slot_trigger(rl, n.rune, a.id))
		lines.append_array(_kid_lines(rl, n, a, "r", 0, by_path, rej, notes))
	return "\n".join(lines)


static func _kid_lines(rl, n: Dictionary, a: Dictionary, path: String, depth: int,
		by_path: Dictionary, rej: Dictionary, notes: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var kids: Array = rl.sorted_kids(n.grafts.get(a.id, []))
	var car: String = rl.carrier_name(a.carrier)
	var ind := "    ".repeat(depth + 1)
	for i in range(kids.size()):
		var k: Dictionary = kids[i]
		var shown := _display_graft(rl, k)
		var kp := "%s.%s%d" % [path, a.id, i]
		var kr: Dictionary = rl.spec.runes[k.rune]
		var own: Array[String] = []
		for o in by_path.get(kp, []):
			if o.depth == depth + 1:
				own.append(_graft_op_text(rl, o, a, str(n.rune), by_path.get(kp, []).filter(func(x): return x.depth == depth + 1)))
		var body: String = " ".join(own) if not own.is_empty() else rl._t("no_contribution")
		var limits := _story_limits(rl, k, by_path.get(kp, []))
		if not limits.is_empty():
			body += " " + limits
		out.append(rl._t("kid_line", {"indent": ind, "rune": rl.rune_name(k.rune) + (" · " + rl.ability_name(k.rune, k.pick) if k.has("pick") else ""), "grade": int(k.grade), "carrier": car, "body": body}))
		for x in rej.get(kp, []):
			out.append(rl._t("rejected_line", {"indent": ind, "family": rl.family_name(x.family), "reason": x.reason}))
		if notes.has(kp):
			out.append(ind + "    " + notes[kp])
		for ka in kr.abilities:
			if ka.grade <= shown.grade and (not shown.has("pick") or ka.id == shown.pick) and not shown.grafts.get(ka.id, []).is_empty():
				out.append(rl._t("nested_heading", {"indent": ind, "rune": rl.rune_name(k.rune), "ability": rl.ability_name(k.rune, ka.id)}))
				out.append(ind + "    " + story_trigger(rl, ka, by_path.get(kp, [])))
				out.append_array(_kid_lines(rl, shown, ka, kp, depth + 1, by_path, rej, notes))
	return out


static func _graft_op_text(rl, o: Dictionary, host_ability: Dictionary, host_rune := "", siblings: Array = []) -> String:
	var p: Dictionary = o.params
	var host_status := ""
	var host_push := false
	if rl.spec.runes.has(host_rune):
		for key in host_ability.get("ops", []):
			var hop: Dictionary = rl.spec.runes[host_rune].ops.get(key, {})
			if str(hop.get("family", "")) == "ApplyStatus":
				host_status = str(hop.get("status", ""))
			elif str(hop.get("family", "")) == "ForceMove":
				host_push = true
	var carrier := str(host_ability.get("carrier", ""))
	var own_payload: bool = siblings.any(func(x): return str(x.get("family", "")) in ["Damage", "ApplyStatus", "ForceMove"])
	var spreads: bool = carrier in SPREAD_CARRIERS and str(o.family) in SPREADERS and not own_payload and (host_status != "" or host_push)
	var word: String = status_word(rl, host_status) if host_status != "" else rl._t("effect_push", {})
	var dot: bool = host_status in ["burn", "poison", "bleed"]
	if o.family == "AreaImpact" and float(p.get("frac", 0.0)) <= 0.0 and str(p.get("fallback_status", "")) != "" and _inline_text(rl, o, "").is_empty():
		var area: String = rl._t("op_area_status", {"radius": rl._f(p.r), "status": status_word(rl, str(p.fallback_status))})
		if spreads and host_status != "" and host_status != str(p.fallback_status) and not host_push:
			area += " " + rl._t("op_spread_status_dot" if dot else "op_spread_status", {"status": word})
		return area
	if carrier in ["status_apply", "threshold", "forced_move", "movement"]:
		if str(o.family) == "ManaSiphon":
			var mg: Dictionary = rl.spec.runes.get("mana", {}).get("grades", {}).get(str(clampi(int(o.get("grade", 1)), 1, 5)), {})
			return rl._t("op_siphon_base", {"mana": rl._f(float(p.get("siphon", 0.0)) * float(mg.get("hit", 0.0)))})
		if str(o.family) == "Link":
			return rl._t("op_link_effect", {"status": word if (host_status != "" or host_push) else "?"})
	if spreads:
		if o.family == "ChainTransfer" and p.has("hops"):
			return rl._t("op_chain_status" if dot else "op_chain_spread", {"hops": rl._f(p.hops), "status": word})
		return rl._t("op_spread_status_dot" if dot else "op_spread_status", {"status": word})
	return op_text(rl, o)


static func status_word(rl, st: String) -> String:
	return rl._text("statuses", st) if rl._locale.has("statuses") and rl._locale.statuses.has(st) else st


static func presentation_index(ops: Array) -> Dictionary:
	var by_path: Dictionary = {}
	var inline_ops: Array = []
	var visible := _presentation_ops(ops, inline_ops)
	var seen: Dictionary = {}
	for op in visible:
		if seen.has(op.uid):
			continue
		seen[op.uid] = true
		var path := str(op.get("node", op.uid.rsplit(".", true, 2)[0]))
		if not by_path.has(path):
			by_path[path] = []
		by_path[path].append(op)
	seen.clear()
	for op in visible + inline_ops:
		if seen.has(op.uid):
			continue
		seen[op.uid] = true
		for entry in op.get("transformed_by", []) + op.get("patched_by", []):
			var pseudo := {"uid": "%s.%s%d.transform:%s" % [entry.node, entry.rune, entry.grade, op.uid], "family": "Transform",
				"params": {"patch": entry.patch, "target": entry.target, "host": op.params, "f": entry.get("f", 1.0),
				"imprint": entry.get("imprint", false), "incoming": entry.get("incoming", {})},
				"rune": entry.rune, "grade": entry.grade, "depth": entry.depth, "abilities": [entry.ability],
				"slots": {}, "slot_meta": {}, "carrier": op.get("carrier", ""), "verb": "", "node": entry.node}
			if not by_path.has(entry.node):
				by_path[entry.node] = []
			by_path[entry.node].append(pseudo)
	return by_path


static func _presentation_ops(ops: Array, inline_ops: Array = [], parent_path = null) -> Array:
	var out: Array = []
	for op in ops:
		var path: String = str(op.get("node", ""))
		if path == parent_path:
			inline_ops.append(op)
		else:
			out.append(op)
		for slot in op.slots:
			if slot != "incoming":
				out.append_array(_presentation_ops(op.slots[slot], inline_ops, path if slot in _INLINE_SLOTS else null))
	return out


static func _own_story(rl, ops: Array) -> String:
	var lines: Array[String] = []
	var has_mini: bool = ops.any(func(o): return bool(o.params.get("mini", 0)))
	for op in ops:
		var effect := op_text(rl, op)
		if has_mini and op.family not in SUMMONS:
			effect = rl._t("story_immediate", {"effect": effect})
		lines.append(effect)
		if op.params.get("mini", 0):
			var extra: Array[String] = []
			for attack in op.slots.get("attack", []):
				if attack.family != "Damage":
					extra.append(op_text(rl, attack))
			if not extra.is_empty():
				lines.append(rl._t("story_attack", {"effect": " ".join(extra)}))
	return " ".join(lines) if not lines.is_empty() else rl._t("no_contribution")


static func story_trigger(rl, a: Dictionary, ops: Array) -> String:
	for op in ops:
		if a.id not in op.abilities:
			continue
		var p: Dictionary = op.params
		if a.carrier == "threshold" and op.family == "ApplyStatus":
			match p.status:
				"charge":
					var electric_hit: bool = int(op.depth) == 0 and ops.any(func(o): return o.family == "Damage" and o.params.element == "electric")
					return rl._t("story_charge" if electric_hit else "story_charge_stacks", {"n": rl._f(p.max)})
				"cold": return rl._t("story_cold", {"n": rl._f(p.threshold)})
				"poison": return rl._t("story_poison", {"n": rl._f(p.get("stack_threshold", p.max_stacks))})
				"bleed": return rl._t("story_bleed", {"n": rl._f(p.max_int)})
		if a.has("trigger_key") and a.carrier != "threshold":
			return slot_trigger(rl, op.rune, a.id)
		if a.carrier == "retarget":
			return rl._t("story_target_" + op.family) if op.family in ["SpawnFragments", "ChainTransfer", "Pierce"] else rl._t("story_target")
	return slot_trigger(rl, str(ops[0].rune), a.id) if not ops.is_empty() else ""


static func _story_limits(rl, n: Dictionary, ops: Array) -> String:
	var lines: Array[String] = []
	var r: Dictionary = rl.spec.runes[n.rune]
	if n.has("pick") and not RuneModes.is_g1_pick(rl.spec, n.rune, n.pick):
		for definition in r.ops.values():
			if definition.family in SUMMONS and not ops.any(func(o): return o.family == definition.family):
				lines.append(rl._t("story_no_call" if definition.family == "MeteorCall" else "story_no_summon", {"ability": rl.ability_name(n.rune, n.pick), "rune": rl.rune_name(n.rune)}))
				break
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
						lines.append(rl._t("story_locked", {"ability": rl.ability_name(n.rune, a.id), "rune": rl.rune_name(n.rune), "grade": int(a.grade)}))
					elif n.has("pick") and str(n.pick) != str(a.id):
						lines.append(rl._t("story_unpicked", {"ability": rl.ability_name(n.rune, n.pick), "excluded": rl.ability_name(n.rune, a.id)}))
					else:
						continue
					return " ".join(lines)
	return " ".join(lines)


static func node_story(rl, n: Dictionary, path: String, by_path: Dictionary) -> String:
	var own: Array = by_path.get(path, [])
	var text := _own_story(rl, own)
	var shown := _display_graft(rl, n)
	for a in rl.spec.runes[shown.rune].abilities:
		if int(a.grade) <= int(shown.grade) and (not shown.has("pick") or shown.pick == a.id):
			var branch := branch_story(rl, shown, a, path, by_path)
			if not branch.is_empty():
				text += " " + branch
	var limits := _story_limits(rl, n, own)
	return text + (" " + limits if not limits.is_empty() else "")


static func branch_story(rl, n: Dictionary, a: Dictionary, path: String, by_path: Dictionary) -> String:
	var kids: Array = rl.sorted_kids(n.grafts.get(a.id, []))
	if kids.is_empty():
		return ""
	var lines: Array[String] = [story_trigger(rl, a, by_path.get(path, []))]
	for i in kids.size():
		lines.append(rl._t("story_effect", {"source": rl.ability_name(kids[i].rune, kids[i].pick) if kids[i].has("pick") else rl.rune_name(kids[i].rune), "effect": node_story(rl, kids[i], "%s.%s%d" % [path, a.id, i], by_path)}))
	return " ".join(lines)


static func ability_result(rl, ability_id: String, path: String, by_path: Dictionary) -> String:
	var own: Array = by_path.get(path, []).filter(func(o): return ability_id in o.abilities)
	return _own_story(rl, own)


static func ability_story(rl, text_or_compiled: Variant, ability_id: String) -> String:
	var c: Dictionary = text_or_compiled if text_or_compiled is Dictionary and text_or_compiled.has("ops") else rl.compile_recipe(text_or_compiled)
	if c.has("error"):
		return c.error.message
	var a: Dictionary = rl.spec.runes[c.root.rune].ability_by_id[ability_id]
	return branch_story(rl, _display_root(c.root), a, "r", presentation_index(c.ops))


static func rune_summary(rl, text_or_compiled: Variant, max_lines: int = 4) -> String:
	var c: Dictionary = text_or_compiled if text_or_compiled is Dictionary and text_or_compiled.has("ops") else rl.compile_recipe(text_or_compiled)
	if c.has("error"):
		return c.error.message
	var n := _display_root(c.root)
	var by_path := presentation_index(c.ops)
	var lines: Array[String] = [_own_story(rl, by_path.get("r", []))]
	if c.root.get("root_replacement") != null:
		lines[0] = node_label(rl, c.root) + " · " + lines[0]
	for a in rl.spec.runes[n.rune].abilities:
		if n.has("pick") and n.pick != a.id:
			continue
		var branch := branch_story(rl, n, a, "r", by_path)
		if not branch.is_empty():
			lines.append(branch)
	var limits := _story_limits(rl, n, by_path.get("r", []))
	if not limits.is_empty():
		lines[0] += " " + limits
	var limit := clampi(max_lines, 2, 4)
	if lines.size() > limit:
		var extra := lines.size() - limit + 1
		lines.resize(limit - 1)
		lines.append(rl._t("summary_more", {"n": extra}))
	return "\n".join(lines)


static func slot_trigger(rl, rune_id: String, ability_id: String) -> String:
	var ability: Dictionary = rl.spec.runes[rune_id].ability_by_id[ability_id]
	var key: String = ability.get("trigger_key", "slot_trigger_" + str(ability.carrier))
	var text: String = rl._t(key, {"ability": rl.ability_name(rune_id, ability_id)})
	if rune_id == "mana" and ability_id == "mana_siphon":
		text += rl._t("mana_graft_note")
	return text


static func node_label(rl, n: Dictionary) -> String:
	var label := _grade_label(rl, n)
	var root := RuneModes.effective_root(n)
	if not is_same(root, n):
		label = rl._t("op_root_replacement", {"dst": label, "src": _grade_label(rl, root)})
	if n.has("pick"):
		label += " · " + rl.ability_name(n.rune, n.pick)
	return label


static func _grade_label(rl, n: Dictionary) -> String:
	return rl._t("rune_grade", {"rune": rl.rune_name(n.rune), "grade": int(n.grade)})


## Use the same prepared branches and carrier additions as the native compiler.
static func _display_root(n: Dictionary) -> Dictionary:
	var root := RuneModes.effective_root(n)
	if is_same(root, n):
		return root
	var shown := root.duplicate()
	shown.grafts = RuneModes.collect_replacement_grafts(n)
	return shown


static func _display_graft(rl, n: Dictionary) -> Dictionary:
	var pick := str(n.get("pick", ""))
	if not RuneModes.is_g1_pick(rl.spec, n.rune, pick):
		return n
	var root := RuneModes.effective_root(n)
	if is_same(root, n):
		return n
	var shown := root.duplicate()
	shown.erase("pick")
	shown.grafts = RuneModes.collect_replacement_grafts(n, pick)
	return shown


static func craft_mode_summary(rl, host: Dictionary, ability_id: String, donor: Dictionary, pick: String) -> Dictionary:
	var mode := RuneModes.MODE_NATIVE_ATTACK if RuneModes.is_g1_pick(rl.spec, donor.rune, pick) else RuneModes.MODE_MECHANIC_FUSION
	var native := mode == RuneModes.MODE_NATIVE_ATTACK
	var badge: String = rl._t("v4_mode_native" if native else "v4_mode_mechanic")
	var root := RuneModes.effective_root(host)
	var ability: Dictionary = rl.spec.runes[root.rune].ability_by_id.get(ability_id, {})
	if ability.is_empty():
		return {"mode": mode, "badge": badge, "summary": "", "ok": false,
			"reason": rl._t("graft_unknown", {"ability": ability_id})}
	if int(ability.grade) > int(root.grade):
		return {"mode": mode, "badge": badge, "summary": "", "ok": false,
			"reason": rl._t("graft_locked", {"ability": rl.ability_name(root.rune, ability.id),
				"rune": rl.rune_name(root.rune), "unlock": rl.gde(ability.grade)})}
	var preview := _picked_preview(rl, donor, pick, ability.carrier, host, ability_id)
	var reason := str(preview.reason)
	if not reason.is_empty():
		return {"mode": mode, "badge": badge, "summary": "", "ok": false, "reason": reason}
	var source := RuneModes.effective_root(donor) if native else host
	var element: String = rl.element_name(rl.spec.runes[source.rune].element)
	var summary: String
	if native:
		summary = rl._t("v4_native_summary", {"src": _grade_label(rl, source), "element": element})
	else:
		var ally_only: bool = preview.ops.any(func(op): return op.params.get("ally_only", false) or op.family == "ModifyIncomingDamage")
		summary = rl._t("v4_ally_summary" if ally_only else "v4_fusion_summary",
			{"ability": rl.ability_name(donor.rune, pick), "element": element})
	for op in preview.ops:
		var fallback := str(op.params.get("anchor_fallback", op.params.get("adapter", "")))
		var key: String = {"valid_event_counter": "v4_fallback_counter", "threshold_counter": "v4_fallback_counter",
			"host_cadence_ramp": "v4_fallback_cadence", "cadence_ramp": "v4_fallback_cadence",
			"tower_or_castle": "v4_fallback_ally", "imprint": "v4_fallback_status", "micro_mark": "v4_fallback_status"}.get(fallback, "")
		if not key.is_empty():
			summary += " " + rl._t(key)
			break
	return {"mode": mode, "badge": badge, "summary": summary, "ok": true, "reason": ""}


static func picked_export_preview(rl, n: Dictionary, pick: String, carrier: String, host: Dictionary = {}, ability := "") -> String:
	var preview := _picked_preview(rl, n, pick, carrier, host, ability)
	if not preview.reason.is_empty():
		return preview.reason
	var lines: Array[String] = []
	for op in preview.ops:
		lines.append(op_text(rl, op))
		if op.family == "ModifyIncomingDamage":
			lines.append(rl._text("ui", "pick_defense_note"))
	return " ".join(lines)


static func _picked_preview(rl, n: Dictionary, pick: String, carrier: String, host: Dictionary, ability: String) -> Dictionary:
	var selected: Dictionary = n.duplicate(true)
	selected["pick"] = pick
	var checked: Dictionary = rl.validate(selected)
	if checked.has("error"):
		return {"ops": [], "reason": checked.error.message}
	var rejected: Array = []
	var notes: Array = []
	var ops: Array
	var path := "r.preview0"
	if not host.is_empty() and not ability.is_empty():
		var receiver: Dictionary = host.duplicate(true)
		if not receiver.grafts.has(ability): receiver.grafts[ability] = []
		receiver.grafts[ability].append(selected)
		var kids: Array = rl.sorted_kids(RuneModes.collect_replacement_grafts(receiver)[ability])
		var index := -1
		for i in kids.size():
			if is_same(kids[i], selected):
				index = i
				break
		var compiled: Dictionary = rl.compile_recipe(receiver)
		if compiled.has("error"):
			return {"ops": [], "reason": compiled.error.message}
		path = "r.%s%d" % [ability, index]
		rejected = compiled.rejected
		ops = presentation_index(compiled.ops).get(path, [])
	else:
		var a: Dictionary = rl.spec.runes[n.rune].ability_by_id[pick]
		var h: Dictionary = rl.native_ctx(n.rune, int(n.grade), a)
		h["carrier"] = carrier
		h["status"] = null
		h["summon"] = null
		h["verb"] = str(rl.spec.carriers[carrier].chain_verb)
		var raw: Array = rl._compile_node(selected, 1, h, "r.preview0", rejected, notes, int(n.grade))
		ops = presentation_index(raw).get("r.preview0", [])
	for entry in rejected:
		if entry.path == path or str(entry.path).begins_with(path + "."):
			var code := str(entry.reason)
			var key := "v4_" + code
			var reason: String = rl._t(key) if rl._locale.templates.has(key) else rl._t("graft_reason", {"prefix": "", "reason": code})
			return {"ops": [], "reason": reason}
	return {"ops": ops, "reason": rl._t("incompatible_word") if ops.is_empty() else ""}
