extends Node3D
## Front markers (user 2026-12-03: "where the enemies come from must not show in the top bar; put a mark on the road in
## the 3D world with a UI element"; then: "no marker painted on the road — one polished, quality UI element; its look
## follows the size of the wave coming from there: simple ones less menacing, evolving like military ranks — one camp,
## two camps at once, a boss, two bosses at once…").
## For every road the director sends the next wave on, ONE billboard rank badge (2D Factory `hudv3.threat`, states
## default/r1–r4) floats over the road where it leaves the explored area (the fog edge, or the road's far end):
##   R0 raid (one camp, an early attack)        bright red shield, one gold chevron
##   R1 warband (one camp, its 3rd+ attack)      deeper red, two chevrons
##   R2 converging (two or more camps)           crimson, three chevrons, gold rim
##   R3 champion (one camp's final attack)       dark crimson, gold side spikes, a skull
##   R4 champions (two or more final attacks)    black, gold crown and rim, two skulls
## (user 3 Dec: the chevron counts stay; the colours run from red to black as the threat grows)
## R2+ breathe a soft rank-coloured halo; the badge grows a little with the rank. View only: derived from the public
## schedule (`camps.plan`, attack numbers), never read by gameplay.

const Kit := preload("res://ui/f2d.gd")
const Tokens := preload("res://ui/tokens.gd")
const UISkin := preload("res://ui/skin.gd")
const BADGE_PX := 0.02            # world units per badge pixel at the reference zoom (68×90 px ≈ 1.4×1.8 u)
const REF_ZOOM := 24.0
const HOVER := 1.7                # badge centre height over the road
const RANK_SCALE := [0.86, 0.93, 1.0, 1.1, 1.2]
const RANK_STATE := ["default", "r1", "r2", "r3", "r4"]
const RANK_GLOW := [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color("#E04040"), Color("#B0202A"), Color("#FF3B2E")]

var game
var _marks: Array = []            # {road, rank, root, badge, halo, skulls}
var _sig := ""


func setup(g) -> void:
	game = g
	name = "FrontMarkers"


## Show marks for `roads` (road ids) of wave `wave`. Cheap when nothing changed.
func show_roads(roads: Array, wave := -1) -> void:
	var parts: PackedStringArray = []
	var cells := {}
	for road: int in roads:
		var ats := _mark_cells(road, wave)
		cells[road] = ats
		for at in ats:
			parts.append("%d:%s:%d" % [road, str(at.get("cell", "-")), rank_for(road, wave)])
	var sig := ",".join(parts)
	if sig == _sig:
		return
	_sig = sig
	for m in _marks:
		(m.root as Node3D).queue_free()
	_marks.clear()
	if game == null or not game.map.has("road_net"):
		return
	for road: int in roads:
		for at: Dictionary in cells[road]:
			if at.is_empty():
				continue
			_marks.append(_build(road, at.cell, rank_for(road, wave), bool(at.get("camp", false))))
	set_process(not _marks.is_empty())


## Threat rank of `road` in wave `wave` from the director's public schedule.
func rank_for(road: int, wave: int) -> int:
	if game == null or game.camps == null or wave < 0 or not game.camps.roads_v1:
		return 0
	var on_road := 0
	var finals := 0
	var latest := 1
	for id: int in game.camps.plan(wave):
		var c: Dictionary = game.camps.camps[id]
		if int(c.road) != road:
			continue
		on_road += 1
		var waves: Array = game.camps.camp_waves[id]
		var number := int(c.attacks_total) - int(c.attacks_left) + waves.find(wave) + 1
		latest = maxi(latest, number)
		if number >= int(c.attacks_total):
			finals += 1
	if finals >= 2: return 4
	if finals == 1: return 3
	if on_road >= 2: return 2
	if latest >= 3: return 1
	return 0


## One badge per distinct route the wave takes on this road (user 6 Dec notes: "the indicator shows the side right but
## not the branching — show the real path"): every attacking camp walks its own route (road_net.routes[camp.route],
## camp → castle); its badge sits over the camp when revealed, else on the outermost explored cell of THAT route, so
## a wave that turns off at a fork is marked on its own branch. Camps whose marks land on the same cell share one.
func _mark_cells(road: int, wave := -1) -> Array:
	var out: Array = []
	var seen := {}
	if wave >= 0 and game.camps != null and game.camps.roads_v1 and game.map.has("road_net"):
		var net: Dictionary = game.map.road_net
		for id: int in game.camps.plan(wave):
			var c: Dictionary = game.camps.camps[id]
			if int(c.road) != road:
				continue
			var at := {}
			if c.has("cell"):
				var cc = c.cell
				var cell: Vector2i = cc if cc is Vector2i else Vector2i(int(cc[0]), int(cc[1]))
				if game.cell_visible(cell):
					at = {"cell": cell, "camp": true}
			if at.is_empty() and c.has("route") and int(c.route) >= 0 and int(c.route) < net.routes.size():
				var route: Array = net.routes[int(c.route)]
				for i in range(route.size() - 1, -1, -1):          # castle end first, walking out to the camp
					if game.cell_visible(route[i]):
						at = {"cell": route[i]}
					else:
						break
			if not at.is_empty() and not seen.has(at.cell):
				seen[at.cell] = true
				out.append(at)
	if out.is_empty():
		var at := _mark_cell(road, wave)
		if not at.is_empty():
			out.append(at)
	return out


## Where the badge floats (user 4 Dec: "if the camp is revealed, over the camp, independent of the road"): over the
## first revealed camp that attacks on this road in `wave`; otherwise the outermost explored cell of the road's
## principal line (walking out from the castle gate).
func _mark_cell(road: int, wave := -1) -> Dictionary:
	if wave >= 0 and game.camps != null and game.camps.roads_v1:
		for id: int in game.camps.plan(wave):
			var c: Dictionary = game.camps.camps[id]
			if int(c.road) != road or not c.has("cell"):
				continue
			var cc = c.cell
			var cell: Vector2i = cc if cc is Vector2i else Vector2i(int(cc[0]), int(cc[1]))
			if game.cell_visible(cell):
				return {"cell": cell, "camp": true}
	var net: Dictionary = game.map.road_net
	if road < 0 or road >= net.roads.size():
		return {}
	var line: Array = net.roads[road].get("principal", [])
	var last := -1
	for i in line.size():
		if game.cell_visible(line[i]):
			last = i
		else:
			break
	if last < 0:
		return {}
	return {"cell": line[last]}


func _sprite(tex: Texture2D, px: float, priority: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.render_priority = priority
	s.shaded = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF     # a UI badge never casts a sun shadow
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.pixel_size = px
	return s


func _build(road: int, cell: Vector2i, rank: int, over_camp := false) -> Dictionary:
	var root := Node3D.new()
	root.name = "Front%d" % road
	add_child(root)
	root.global_position = game.cell_world(cell) + Vector3(0.0, 1.3 if over_camp else 0.0, 0.0)   # above the camp's tents
	var px: float = BADGE_PX * float(RANK_SCALE[rank])
	var badge := _sprite(Kit.tex("hudv3.threat", RANK_STATE[rank]), px, 11)
	badge.position.y = HOVER
	root.add_child(badge)
	var halo: Sprite3D = null
	if rank >= 2:
		halo = _sprite(UISkin.tex("vfx_glow"), px * 1.25, 10)
		halo.modulate = Color(RANK_GLOW[rank], 0.0)
		badge.add_child(halo)
	var skulls: Array = []
	var n := 2 if rank == 4 else (1 if rank == 3 else 0)
	if n > 0:
		# 4 Dec (user: "the middle icon has a scale problem"): the skull is drawn large in the factory
		# (`icon.ui.skull_badge`, native pixels) and shown 1:1 — never a stretched small glyph (UI_RULES 1:1)
		var skull_tex: Texture2D = Kit.icon_tight("ui", "skull_badge" if n == 1 else "skull", Color("#FFE9A8"))
		for k in n:
			var sk := _sprite(skull_tex, px, 12)
			# the shield face centre sits 2 badge px above the texture centre (68×90 badge); two skulls side by side
			sk.position = Vector3((float(k) - 0.5 * float(n - 1)) * 17.0 * px, 2.0 * px, 0.0)
			badge.add_child(sk)
			skulls.append(sk)
	return {"road": road, "rank": rank, "root": root, "badge": badge, "halo": halo, "skulls": skulls}


func _process(_dt: float) -> void:
	if _marks.is_empty() or game == null:
		set_process(false)
		return
	var t := Time.get_ticks_msec() * 0.001
	var zoom: float = game.cam.size if game.cam != null else REF_ZOOM
	var s := clampf(zoom / REF_ZOOM, 0.85, 2.2)          # a UI element: about the same size on screen at every zoom
	for m in _marks:
		var badge: Sprite3D = m.badge
		var rank: int = m.rank
		badge.position.y = HOVER * s + 0.06 * sin(t * (2.0 + 0.4 * rank))
		badge.scale = Vector3.ONE * s
		var halo: Sprite3D = m.halo
		if halo != null:
			halo.modulate.a = 0.28 + 0.18 * sin(t * (2.2 + 1.2 * float(rank - 2)))
