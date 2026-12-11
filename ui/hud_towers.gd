extends RefCounted
## Castle tower shelf and body descriptions; all surfaces reuse the existing Penpot skin.
## VN3-2b: the shelf sells the OPEN v2 bodies at G1 through game.buy_body (price game.body_price); the
## passive description surface went with the passive system.
const Bodies := preload("res://scripts/bodies.gd")
const T := preload("res://ui/i18n.gd")


## Body display name: EN/TR straight from data/tower_bodies_v2.json.
static func body_name(body_id: String) -> String:
	var d: Dictionary = Bodies.def(body_id)
	return str(d.get(T.lang, d.get("en", body_id))) if not d.is_empty() else body_id


## The castle shelf (user 2026-11-24): a few random COMMON bodies of this run, at least two Attackers
## (scripts/bodies.gd castle_shelf, data tower_bodies_v2.json castle_shelf).
static func open_bodies(game) -> Array:
	return Bodies.castle_shelf(game)

