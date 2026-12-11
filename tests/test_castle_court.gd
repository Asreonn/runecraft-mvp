extends RefCounted
## Run v3 castle court (user 9 Dec 2026): only letter-event groups build castle wings (temple letters -> temple, mine /
## blood letters -> mine); other tree unlocks add nothing to the castle; wings and merchant booths are castle5 pieces.

const Court := preload("res://scripts/castle_court.gd")
const FT := preload("res://scripts/meta/faith_tree.gd")


func run(_g, t) -> void:
	var acc = preload("res://scripts/meta/account.gd").memory()
	t.check(Court.earned(acc).is_empty(), "a fresh account has no castle wings")
	FT.state(acc).ranks["EV_M2"] = 1
	var e: Array = Court.earned(acc)
	t.check(e.size() == 1 and str(e[0].id) == "temple", "the temple letters unlock the temple wing", str(e))
	FT.state(acc).ranks["TW_MARK_M1"] = 1
	FT.state(acc).ranks["MERCH_M1"] = 1
	t.check(Court.earned(acc).size() == 1, "tower and merchant unlocks build no castle wing")
	FT.state(acc).ranks["EV_M4"] = 1
	t.check(Court.earned(acc).size() == 2, "the mine / blood letters add the mine wing")
	for a: Dictionary in Court.ANNEXES:
		t.check(str(a.model).begins_with("castle5_") and FileAccess.file_exists("res://assets/props/v2/%s.glb" % a.model), "wing %s is a castle5 piece" % a.id)
	for k in ["smith", "runesmith", "packer", "keeper"]:
		t.check(FileAccess.file_exists("res://assets/props/v2/castle5_booth_%s.glb" % k), "castle booth for the %s" % k)
	for k in ["castle5_house_a", "castle5_house_b", "castle5_path", "castle5_lamp"]:
		t.check(FileAccess.file_exists("res://assets/props/v2/%s.glb" % k), "village piece " + k)
	t.finish()
