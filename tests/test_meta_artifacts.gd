extends RefCounted
## F7 (2026-11-20): Specialization artifact nodes (scripts/meta/spec_artifacts.gd; UA05's parameter rule has a Python twin
## in rules/python/artifacts.py focus_scale). UA01 lexicon (tooltip event count) · UA03 acquisition order · UA05 focus
## (head ×1.2, others ×0.95 on bonus-like params) · UA07 the player's priority order.

const SpecEffects := preload("res://scripts/meta/spec_effects.gd")
const AE := preload("res://scripts/artifact_effects.gd")


func run(_g, t) -> void:
	t.context = "meta_artifacts"
	var g = await t.fresh_game()
	g.spec_fx = SpecEffects.new()
	t.check(g.artifacts.add("C03") and g.artifacts.add("R07"), "two artifacts")
	var asm := float(AE.param(g, "C03", "attack_speed_mult", 1.0))
	var stb := float(AE.param(g, "R07", "shared_target_bonus", 0.0))
	g.spec_fx = SpecEffects.with({"artifact.focus": {}})
	t.check(absf(float(AE.param(g, "C03", "attack_speed_mult", 1.0)) - (1.0 + (asm - 1.0) * 1.2)) < 1e-6, "UA05: the head (first acquired) bonus ×1.2 (attack speed ×%.3f)" % float(AE.param(g, "C03", "attack_speed_mult", 1.0)))
	t.check(absf(float(AE.param(g, "R07", "shared_target_bonus", 0.0)) - stb * 0.95) < 1e-6, "UA05: the other artifacts ×0.95")
	t.check(float(AE.param(g, "R07", "shared_target_window_s", 0.0)) == float(preload("res://scripts/artifacts.gd").data().artifacts.R07.params.shared_target_window_s), "UA05: windows / counts never scale")
	g.campaign.run["ua05_head"] = "R07"
	t.check(absf(float(AE.param(g, "R07", "shared_target_bonus", 0.0)) - stb * 1.2) < 1e-6, "UA05: a chosen head")
	t.check(absf(float(g.artifacts.param("R07", "shared_target_bonus", 0.0)) - stb * 1.2) < 1e-6, "UA05: the UI reads the same value")
	g.spec_fx = SpecEffects.new()
	t.check(g.artifacts.replace(0, "E05") if g.artifacts.is_full() else (g.artifacts.remove("C03") and g.artifacts.add("E05")), "the first slot gets a new artifact")
	var plain: Array = AE.owned(g)
	g.spec_fx = SpecEffects.with({"artifact.first_order": {}})
	t.check(AE.owned(g) == ["R07", "E05"], "UA03: artifacts act in acquisition order", str([plain, AE.owned(g)]))
	g.spec_fx = SpecEffects.with({"artifact.slot_flex": {}})
	g.campaign.run["ua07_order"] = ["E05", "R07"]
	t.check(AE.owned(g) == ["E05", "R07"], "UA07: the player's priority order")
	g.spec_fx = SpecEffects.new()
	t.check(g.artifacts.tooltip("R07").find(preload("res://ui/i18n.gd").t("artifact_lexicon", {"n": 0}).split(":")[0]) < 0, "no UA01: no count line")
	g.combat.count("artifact.shared_target", 4)
	g.spec_fx = SpecEffects.with({"artifact.lexicon": {}})
	t.check(g.artifacts.tooltip("R07").find(preload("res://ui/i18n.gd").t("artifact_lexicon", {"n": 4})) >= 0, "UA01: the tooltip shows this run's count")
	for eff in ["artifact.lexicon", "artifact.first_order", "artifact.focus", "artifact.slot_flex"]:
		t.check(eff in preload("res://scripts/meta/account.gd").rules().spec.ready_effects, "%s is marked ready" % eff)
	t.finish()
