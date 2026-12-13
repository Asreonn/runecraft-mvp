extends RefCounted
## Map the existing roster IDs to Duet's rigid rigs. Keep custom/modded paths intact.
const VARIANTS := {
	"normal": "bob", "fast": "pip", "brute": "gorm", "shielded": "hilda",
	"support": "agnes", "mage": "tobias", "splitter": "mudlark", "mudling": "mudling",
	"mudlet": "mudlet", "necromancer": "mortimer", "rattle": "rattle", "portal": "wanda",
	"clockwright": "otto", "piper": "fergus", "armadillo": "rollo", "oiler": "ollie",
}
const BOSSES := {
	"boss_light": "fenwick", "boss_normal": "morwen", "boss_escorted": "grimbald",
	"boss_warlord": "gruk", "boss": "baron",
}


static func resolve(path: String, variant := 0, phase := 1) -> String:
	var id := path.trim_prefix("units/enemy_").trim_suffix(".glb")
	if path != "units/enemy_%s.glb" % id:
		return path
	if BOSSES.has(id):
		return "units/enemies/%s_p%d.glb" % [BOSSES[id], phase]
	if VARIANTS.has(id):
		return "units/enemies/%s_%s.glb" % [VARIANTS[id], "abc"[posmod(variant, 3)]]
	return path


## Every model a legacy key can resolve to (all variants, all boss phases), for load-time warm-up.
static func all_paths(path: String) -> Array[String]:
	var out: Array[String] = []
	for variant in 3:
		for phase in [1, 2, 3]:
			var rel := resolve(path, variant, phase)
			if rel not in out:
				out.append(rel)
	return out


static func portrait(kind: String, source_path: String) -> String:
	var id := source_path.get_file().get_basename().trim_prefix("enemy_")
	return id if kind == "boss" and BOSSES.has(id) else kind
