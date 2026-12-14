extends RefCounted
## Presentation timing comes solely from combat.active_waves. Each record is a
## live annulus, including an empty one while the centre is excluded.
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const MAX_FRONTS := 24
var kit
var game
var records: Array = []
var _storage: Array = []


func _init(renderer, owner) -> void:
	kit = renderer
	game = owner
	kit.cleared.connect(clear)
	for i in MAX_FRONTS: _storage.append({"inner":0.0,"outer":0.0,"at":Vector3.ZERO,"visible":false,"source":null,"inner_hue":Color.WHITE})


func clear() -> void:
	for rec in records: rec.source = null
	records.clear()


func busy() -> bool:
	return not records.is_empty() or (kit.cosmetics and game.combat!=null and not game.combat.active_waves.is_empty())


func step() -> void:
	if not kit.cosmetics or game.combat==null:
		clear()
		return
	var previous := records.size()
	records.clear()
	for w in game.combat.active_waves:
		if w.kind!="ring": continue
		var rec: Dictionary = _storage[records.size()]
		if not is_same(rec.source,w):
			rec.source = w
			var tint: Color = kit.vfx.palette.accent(w.el,kit.vfx.palette.carrier(w))
			rec.inner_hue = tint if tint.a>0 else Styles.color(w.el,"glow")
		records.append(rec)
		var lower := maxf(w.center_exclude*2,w.cur_r*2-w.front_width)
		var upper := float(w.cur_r*2+w.front_width)
		var at := Vector3(w.pos.x*2,0,w.pos.y*2)
		at.y = kit.ground_y(at)+0.04
		rec.inner = lower
		rec.outer = upper
		rec.at = at
		rec.visible = upper>lower
		if rec.visible:
			var width := minf(0.047*upper,(upper-lower)*0.24)
			var outside := (upper-width)/0.953
			var inside := (lower+width)/0.953
			kit.stamp("rim",at,Basis.from_scale(Vector3(outside,0.8,outside)),Styles.color(w.el,"core"),width/(0.047*outside))
			kit.stamp("rim",at,Basis(Vector3.UP,PI/4).scaled(Vector3(inside,0.46,inside)),rec.inner_hue,width/(0.047*inside))
		if records.size()==MAX_FRONTS: break
	for i in range(records.size(),previous): _storage[i].source = null
