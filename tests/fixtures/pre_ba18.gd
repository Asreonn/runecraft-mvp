extends RefCounted
## Pre-BA18 wave/enemy/pace data (tests/fixtures/pre_ba18/, the data before the 2026-11-06 balance lock).
## Regression tests of the camp-wave, lane and rank code paths were written against that historical army;
## they swap it in, run, then restore the live (locked) spec. The locked numbers have their own contracts.
const KEYS := ["waves", "enemies", "scale", "economy"]
const Enemy := preload("res://scripts/enemy.gd")

static func use(g) -> Dictionary:
	var saved := {"spec": {}, "ramp": g.campaign.cfg.ramp.duplicate(true)}
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/pre_ba18/mechanics_pre_ba18.json"))
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/pre_ba18/world_v1.json"))
	for k in KEYS:
		if g.spec.has(k): saved.spec[k] = g.spec[k].duplicate(true)
		# Pre-BA18 data had no "enemies" block (code defaults); a missing key stays missing.
		if old.has(k): g.spec[k] = old[k].duplicate(true)
		else: g.spec.erase(k)
	g.campaign.cfg.ramp = world.campaign.ramp.duplicate(true)
	saved["types"] = Enemy.TYPES
	Enemy.TYPES = Enemy.get_types(old)
	return saved

static func restore(g, saved: Dictionary) -> void:
	for k in KEYS:
		if saved.spec.has(k): g.spec[k] = saved.spec[k]
		else: g.spec.erase(k)
	g.campaign.cfg.ramp = saved.ramp
	Enemy.TYPES = saved.types
