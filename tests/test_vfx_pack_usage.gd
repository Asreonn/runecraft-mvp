extends RefCounted
## Count assets referenced by real layer recipes, rather than registry availability.
## These are rollout acceptance targets: r7 may report a shortfall until r10 authors the remaining families.
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const PACK_TARGET := 30
const FLIP_TARGET := 45

func run(_g, t) -> void:
	t.context = "vfx_pack_usage"
	var packs := {}
	var flips := {}
	_collect(Styles.data(), packs, flips)
	# R10 (REVIEW_9-1): the beam/chain body spines are runtime-called pack scenes
	# (vfx._beam_body / _chain_body read elements.X.beam / .chain.body), not kit.play
	# layers; count them so "actually played" includes every Binbun scene really on screen.
	for el in Styles.data().elements.values():
		var beam: Dictionary = el.get("beam", {})
		if not beam.is_empty() and str(beam.get("fx", "")) != "":
			packs[str(beam.fx)] = true
		var body: Dictionary = el.get("chain", {}).get("body", {})
		if not body.is_empty() and str(body.get("fx", "")) != "":
			packs[str(body.fx)] = true
	var registry: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx_packfx_v1.json"))
	var known: Dictionary = registry.get("fx", {})
	var registered_packs := 0
	var registered_flips := 0
	for id in packs:
		var entry: Dictionary = known.get(id, {})
		var valid: bool = str(id).begins_with("bb_") and not entry.is_empty()
		t.check(valid, "referenced Binbun scene is registered: " + str(id))
		if not valid: continue
		var scene: String = str(entry.get("scene", ""))
		var exists: bool = not scene.is_empty() and FileAccess.file_exists(scene)
		t.check(exists, "referenced Binbun scene exists: " + str(id), scene)
		if exists: registered_packs += 1
	for id in flips:
		var valid: bool = not Styles.flipbook(str(id)).is_empty()
		t.check(valid, "referenced flipbook is registered: " + str(id))
		if not valid: continue
		var path := "res://assets/vfx/flipbooks/%s.png" % id
		var exists: bool = FileAccess.file_exists(path)
		t.check(exists, "referenced flipbook texture exists: " + str(id), path)
		if exists: registered_flips += 1
	var counts := {"binbun_used": registered_packs, "binbun_required": PACK_TARGET,
		"flipbooks_used": registered_flips, "flipbooks_required": FLIP_TARGET,
		"binbun_ids": packs.keys(), "flipbook_ids": flips.keys()}
	print("VFX_PACK_USAGE " + JSON.stringify(counts))
	t.check(registered_packs >= PACK_TARGET, "at least 30 distinct Binbun scenes are called by styles", "%d/%d" % [registered_packs, PACK_TARGET])
	t.check(registered_flips >= FLIP_TARGET, "at least 45 distinct flipbooks are called by styles", "%d/%d" % [registered_flips, FLIP_TARGET])
	t.finish()

func _collect(value: Variant, packs: Dictionary, flips: Dictionary) -> void:
	if value is Dictionary:
		if str(value.get("layer", "")) == "pack":
			packs[str(value.get("fx", ""))] = true
		elif str(value.get("layer", "")) in ["flip", "flow", "area_surface"]:
			# R11 (GLM-10-3): flow and area_surface layers also call a flipbook atlas;
			# the reported unique count must match what the styles actually play (61, not 58).
			flips[str(value.get("tex", ""))] = true
		for child in value.values(): _collect(child, packs, flips)
	elif value is Array:
		for child in value: _collect(child, packs, flips)
