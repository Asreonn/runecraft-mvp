extends RefCounted
## Targeting policies (F7, 2026-11-20; Grace DT15 "Hedefleme Seçicisi", Specialization U06/U09/U11).
## A tower keeps its current target while it stays in range (sticky, unchanged); only the choice of a NEW target follows
## the tower's policy. Without DT15 every tower is "first" (the historical rule: furthest along the road).
## Python twin: rules/python/sim.py Tower.pick (same orderings, same tie-break by enemy id).
##   first     furthest along the road (largest s)
##   last      least far along the road (smallest s)
##   strongest most current HP
##   weakest   least current HP

const RoadRoute := preload("res://scripts/world/road_route.gd")
const POLICIES := ["first", "last", "strongest", "weakest"]
## Specialization UP01 (poison modes): offered to a tower whose rune applies poison.
##   near_threshold  most poison stacks still below the cap (closest to the threshold); ties: road order
##   fresh           an enemy with no poison first; then road order
const POISON_POLICIES := ["near_threshold", "fresh"]
const DEFAULT := "first"
## "Elite" for Specialization UT13: the camp boss and the rare special kinds (each 1–2 % of a wave, docs/research/vn3_waves).
const ELITE_KINDS := ["boss", "shielded", "mage", "support"]


static func valid(policy: String) -> bool:
	return policy in POLICIES or policy in POISON_POLICIES


## [stacks, cap] of the strongest poison record on an enemy ([0, 0] = not poisoned).
static func poison_state(e) -> Array:
	var best := [0, 0]
	for k in e.st:
		if str(k).begins_with("poison|") and float(e.st[k].get("left", 0.0)) > 0.0:
			var v: Dictionary = e.st[k]
			if int(v.stacks) > int(best[0]):
				best = [int(v.stacks), maxi(1, int(v.op.params.get("max_stacks", 1)) + int(v.op.params.get("extra_max_stacks", 0)))]
	return best


## `es` is in_range() order (first). Returns the chosen enemy or null.
static func choose(es: Array, policy: String):
	if es.is_empty():
		return null
	match policy:
		"last":
			var best = es[0]
			for e in es:
				var at := RoadRoute.progress(e)
				var best_at := RoadRoute.progress(best)
				if at < best_at or (at == best_at and e.eid < best.eid): best = e
			return best
		"strongest":
			var best = es[0]
			for e in es:
				if e.hp > best.hp or (e.hp == best.hp and e.eid < best.eid): best = e
			return best
		"weakest":
			var best = es[0]
			for e in es:
				if e.hp < best.hp or (e.hp == best.hp and e.eid < best.eid): best = e
			return best
		"near_threshold":
			var best = null
			var bs := 0
			for e in es:                                 # road order already breaks ties
				var ps := poison_state(e)
				if int(ps[0]) > bs and int(ps[0]) < int(ps[1]):
					best = e
					bs = int(ps[0])
			return best if best != null else es[0]
		"fresh":
			for e in es:
				if int(poison_state(e)[0]) == 0: return e
			return es[0]
	return es[0]


## The first enemy (in road order) whose kind is in `kinds`, or null.
static func first_of(es: Array, kinds: Array):
	for e in es:
		if str(e.kind) in kinds:
			return e
	return null
