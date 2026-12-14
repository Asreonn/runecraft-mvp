extends RefCounted
## Semantic routes. Coverage is authoritative for the list of abilities.
const Assets := preload("res://scripts/runtime_assets.gd")
const HUES := {"fire":Color("#ff531b"),"ice":Color("#64dafa"),"electric":Color("#9656ff"),
	"poison":Color("#74d92a"),"water":Color("#2387fc"),"physical":Color("#bd8952"),
	"light":Color("#ffcb38"),"blood":Color("#ef173b"),"impact":Color("#8564af"),
	"lava":Color("#ff3813"),"arcane":Color("#12d2bc"),"wind":Color("#65eba2"),"shield":Color("#54adff")}
const ORDER := ["frozen","stun","burn","poison","charge","bleed","cold","wet","slow","shred","mana_mark","prime","blind","lit","haste","ramp","trailing","support_buff","static","conductive","focus","harvest","imprint","guard","held","death_watch","heal_suppression","blessed","marching"]
const ELEMENTS := ["ice","light","fire","poison","electric","blood","ice","water","ice","physical","arcane","arcane","light","light","wind","fire","fire","arcane","electric","electric","blood","arcane","arcane","shield","physical","blood","poison","light","fire"]
const QUALITY := {"low":{"capacity":144,"status_kinds":1,"status_period":0.19,"charge":false},
	"medium":{"capacity":256,"status_kinds":2,"status_period":0.15},
	"high":{"capacity":384,"status_kinds":3,"status_period":0.12},
	"ultra":{"capacity":512,"status_kinds":4,"status_period":0.1}}
const SWIRL := {"water":true,"wind":true,"arcane":true}   # elements whose movers carry a turning ring (style data, not rune logic)
const BUDGET := {"merge_window_s":0.09,"far_lod":0.55}
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var cov: Dictionary = JSON.parse_string(Assets.text("res://data/vfx_coverage_v1.json"))
		var statuses := {}
		for i in ORDER.size():
			statuses[ORDER[i]] = {"priority":ORDER.size()-i,"element":ELEMENTS[i]}
		_data = {"elements":HUES,"statuses":statuses,"abilities":cov.abilities}
	return _data


static func status(kind: String) -> Dictionary:
	return data().statuses.get(kind,{})


static func swirls(el: String) -> bool:
	return SWIRL.has(el)


static func has_element(el: String) -> bool:
	return HUES.has(el)


static func color(el: String, key: String) -> Color:
	var c: Color = HUES.get(el,HUES.arcane)
	match key:
		"hot": return c.lerp(Color.WHITE,0.78)
		"glow": return c.lerp(Color.WHITE,0.44)
		"dark","smoke": return c*Color(0.42,0.42,0.42)
	return c


static func duo(el: String, crest := false) -> Color:
	return color(el,"hot" if crest else "core")


static func quality(key: String) -> Dictionary:
	return QUALITY.get(key,QUALITY.high)


static func budget() -> Dictionary:
	return BUDGET


static func has_ability(id: String) -> bool:
	return data().abilities.has(id)
