extends RefCounted
## Regression checks for clean tower and pack offer slots.

const Card := preload("res://ui/card_v8.gd")
const RaritySlot := preload("res://ui/rarity_slot.gd")


func run(_game, t) -> void:
	t.context = "card_slots"
	var legacy := Card.new()
	legacy.setup({"tower": "volley", "rarity": "epic", "rolls": {"attack": 1.0, "power": 1.0, "range_add": 0.0}}, 10)
	var legacy_slot: Control = legacy.get_node("Layers/TowerSlot")
	t.check(legacy_slot.offer.tower == "volley" and legacy.get_node_or_null("Layers/ClassEmblem") == null, "tower offer slot draws the item inside its clean frame")
	t.check(legacy_slot.position == Vector2(17, 10) and legacy_slot.size == Vector2(64, 64), "tower slot uses the logical 64px face without double expansion")
	t.check(legacy.get_node_or_null("Layers/GradeBeads") == null, "tower offer card has only the renderer-owned bead row")
	legacy.free()

	var body := Card.new()
	body.setup({"tower": "executioner", "grade": 5}, 10)
	t.check(int(body.get_node("Layers/TowerSlot").offer.grade) == 5, "tower body grade is passed to the unified slot renderer")
	body.free()

	var pack := Card.new()
	pack.setup({"kind": "tower_any", "size": "die", "quality": "legendary", "kept": 1, "shown": 1}, 10)
	# HUD v3 tile: the die is an ordinary item — its face sits centred on the tile, rarity on the keystone
	var die_face: Control = pack.get_node("Layers/DieFace")
	t.check(pack.get_node_or_null("Layers/PackSlot") == null and pack.get_node("Layers/RarityKeystone") != null, "die tile: no slot frame, rarity on the keystone")
	t.check(die_face.position == Vector2(19, 12) and die_face.size == Vector2(60, 60), "die face uses the logical 60px area without double expansion")
	pack.free()
	t.finish()
