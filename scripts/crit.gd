extends RefCounted
## Critical hits (ST3, 2026-11-23; rules data/meta/progression_v1.json "crit", per-body bases data/tower_bodies_v2.json
## crit_chance / crit_mult). Python twin: rules/python/crit.py (same contract, tests/python/test_crit.py).
##
## Contract:
## - The roll happens ONCE when a tower creates an attack (Tower._begin_attack → `roll`). The snapshot
##   {aid, crit, mult, chance} rides in the attack context (`ctx.crit`, copied by child contexts) to every hit that
##   attack causes: bounce / pierce / split targets, chain hops, area hits, DoT applications. Nothing re-rolls on hit,
##   bounce, pierce, tick or field entry. An independent new attack (a later echo, a summon swing) rolls its own.
## - Default eligibility = the tower rune's NATIVE ops (op.depth == 0, not a grafted mini summon). Graft ops (depth ≥ 1)
##   never use the snapshot unless the build has `graft_crit` (Specialization "Total Crit"); they still never roll.
## - DoT: the application stores its multiplier on the stack it creates (`stack_mult`), so two towers' records
##   (separate keys per tower) and crit / normal stacks of one tower never mix; ticks multiply by the mean stored
##   multiplier of the stacks that tick and never roll.
## - A critical native status (slow / cold / wet …) lasts a little longer (status_bonus.dur_inc); buildup thresholds,
##   control resistance and lineage are untouched (no extra stacks, no automatic freeze).
## - Chance is clamped to 0..1 after the modifier order (base + flat) × inc × more; multiplier ≥ 1.
## - New runs only (campaign modifier crit_v1): older saves and frozen test fixtures play exactly as before.

const Progression := preload("res://scripts/meta/progression.gd")
const Bodies := preload("res://scripts/bodies.gd")


static func cfg() -> Dictionary:
	return Progression.rules().crit


static func enabled(game) -> bool:
	return game != null and game.get("crit_on") == true


## Base chance / multiplier of a tower from its body (legacy class towers: the default).
static func base(body_id: String) -> Dictionary:
	var d: Dictionary = cfg().default
	if body_id != "" and Bodies.has(body_id):
		var b: Dictionary = Bodies.def(body_id)
		return {"chance": float(b.get("crit_chance", d.chance)), "mult": float(b.get("crit_mult", d.mult))}
	return {"chance": float(d.chance), "mult": float(d.mult)}


## Live values of a tower after the build modifiers (the tooltip shows exactly these).
static func values(game, t) -> Dictionary:
	var b := base(str(t.body_id) if "body_id" in t else "")
	var mods = game.get("mods") if game != null else null
	var ctx := {"body": str(t.body_id) if "body_id" in t else "", "mechanic": Bodies.mechanic(str(t.body_id)) if "body_id" in t and str(t.body_id) != "" else ""}
	var chance: float = b.chance
	var mult: float = b.mult
	if mods != null:
		chance = mods.value("crit_chance", chance, ctx)
		mult = mods.value("crit_mult", mult, ctx)
	return {"chance": clampf(chance, 0.0, 1.0), "mult": maxf(1.0, mult), "base_chance": b.chance, "base_mult": b.mult}


## One roll per attack, deterministic per (run seed, tower, attack number) and independent of every other RNG stream
## (adding crits never shifts loot, spawns or crafting rolls).
static func roll(game, t) -> Dictionary:
	if not enabled(game):
		return {}
	var v := values(game, t)
	t.crit_serial = int(t.crit_serial) + 1
	var run_seed := int(game.campaign.run.seed) if game.campaign != null else 0
	var h: int = hash([run_seed, int(t.tid), int(t.crit_serial), "crit"])
	var r := float(absi(h) % 1000003) / 1000003.0
	var snap := {"aid": "%d:%d" % [int(t.tid), int(t.crit_serial)], "crit": r < float(v.chance), "mult": float(v.mult),
		"chance": float(v.chance), "t": float(game.now)}
	if game.combat != null:
		game.combat.count("crit.roll")
		if snap.crit: game.combat.count("crit.hit")
	return snap


## Is `op` allowed to use the attack's snapshot? (native always; graft only with graft_crit)
static func eligible(game, op: Dictionary, ctx: Dictionary) -> bool:
	var native: bool = int(op.get("depth", 0)) == 0 and not bool(ctx.get("mini_attack", false))
	if native:
		return true
	var mods = game.get("mods")
	return mods != null and mods.has_flag("graft_crit")


## Damage multiplier of a hit by `op` in `ctx` (1.0 = no crit).
static func hit_mult(game, op: Dictionary, ctx: Dictionary) -> float:
	var snap = ctx.get("crit")
	if not snap is Dictionary or not bool(snap.get("crit", false)):
		return 1.0
	if not eligible(game, op, ctx):
		if game.combat != null: game.combat.count("crit.graft_excluded")
		return 1.0
	if game.combat != null: game.combat.count("crit.applied")
	return float(snap.mult)


## Multiplier a new DoT stack stores (crit DoT bonus from the build added on top).
static func stack_mult(game, op: Dictionary, ctx: Dictionary) -> float:
	var m := hit_mult(game, op, ctx)
	if m <= 1.0:
		return 1.0
	var mods = game.get("mods")
	var extra: float = mods.flat("crit_dot") if mods != null else 0.0
	if game.combat != null: game.combat.count("crit.dot_stack")
	return 1.0 + (m - 1.0) * float(cfg().get("dot_mult_share", 1.0)) + extra


## Duration multiplier of a critical native status (small, bounded; never a threshold change).
static func status_dur_mult(game, op: Dictionary, ctx: Dictionary, status: String) -> float:
	var sb: Dictionary = cfg().status_bonus
	if not status in sb.statuses or hit_mult(game, op, ctx) <= 1.0:
		return 1.0
	var mods = game.get("mods")
	var inc: float = mods.value("crit_status", 1.0) if mods != null else 1.0
	if game.combat != null: game.combat.count("crit.status")
	return 1.0 + float(sb.dur_inc) * inc
