extends Control
## "Extra Details" for one tower (VN3-5d, 2026-11-19): a wide stone panel in the middle of the screen, opened from the
## tower card. Header: the body (rarity colour, grade, rune-power multiplier, attacks/s — the tower's own hit is gone,
## 2026-11-19) and its rune. One scope at a time ("This Wave" / "Run Total" toggle): four big number tiles (damage
## dealt, real HP damage, kills, overkill), a source breakdown as bars (rune strike — the direct, rune-powered hit;
## rune-internal, over time, echoes, chains/bounces/areas), damage per rune family and per graft
## branch, and support given to other towers (Marker / Resonance) listed apart, never added to the tower's own damage.
## The ledger's `body` field still carries the direct hit (combat.gd is the damage-audit session's area), so it is
## labelled as what it now is — a rune strike — never a "body strike" row (user decision, TASK).
## Per-rune attribution (round 4): the damage audit landed on the main project as C1–C4/A1 — the live ledger
## carries `cc` {kind: {count, seconds}}, `cc_by_rune` {family: {kind: count}} and always-filled `by_rune`/
## `by_node`; a per-op `by_ability` never landed. This UI reads every field defensively: a missing field hides
## its section, never crashes; the `by_ability` rendering stays as a dormant hook should a per-op split arrive.
## Opens like any HUD panel (user 2026-11-19: no screen darkening); a click outside or Esc closes it and returns to
## the previous inspect / HUD state. Penpot skin only (hud8_tower frame, well boxes, Penpot bar fills).

const Motion := preload("res://ui/ui_motion.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const UISkin := preload("res://ui/skin.gd")
const HW := preload("res://ui/hud_widgets.gd")
const Bar := preload("res://ui/bar.gd")
const T := preload("res://ui/i18n.gd")
const Bodies := preload("res://scripts/bodies.gd")
const V3 := preload("res://ui/hudv3_parts.gd")
const W := 880.0                 # width; the height hugs the content (user 2026-11-19: "smaller, less empty space")
const ROWS := 4                  # at most this many rows per breakdown list

var hud
var tower
var scope := "wave"
var title: Label
var subtitle: Label
var rune_line: Label
var _mech_line: RichTextLabel
var icon: TextureRect
var _card_slot: Control
var scope_btn: Button               # unused since the tab pair (kept so older callers still resolve)
var tab_buttons: Dictionary = {}
var tiles: HBoxContainer
var body: HBoxContainer
var _sig := ""
var card: PanelContainer


func setup(h) -> void:
	hud = h
	name = "TowerDetails"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var catcher := Control.new()             # transparent: a click outside closes; the world stays fully visible
	catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: close())
	add_child(catcher)
	card = PanelContainer.new()
	card.name = "DetailsCard"
	card.add_theme_stylebox_override("panel", preload("res://ui/f2d.gd").box("hudv3.band"))   # HUD v3 granite body (30 Nov: softer, less dense speckle)
	card.custom_minimum_size = Vector2(W, 0)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(card)
	V3.dress(card, true, 42.0)
	V3.place_close(card, close, T.t("details_close"))
	var m := MarginContainer.new()
	for k in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(k, 36)
	m.add_theme_constant_override("margin_top", 28)
	m.add_theme_constant_override("margin_bottom", 30)
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	m.add_child(v)
	# header (D9): D6 tower purchase card (CardV8 1:1) on left · name, stats, socketed rune & concrete mechanic beside it
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	v.add_child(head)
	_card_slot = Control.new()
	_card_slot.name = "DetailsTowerCard"
	_card_slot.custom_minimum_size = Vector2(98, 134)
	_card_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_card_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_card_slot)
	icon = TextureRect.new()
	icon.visible = false
	icon.custom_minimum_size = Vector2(56, 56)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(icon)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 4)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(names)
	title = S.label("", 24, S.TRIM_LIGHT, "head")    # 30 Nov: smaller name
	names.add_child(title)
	subtitle = S.label("", 15, S.TEXT_DIM, "bold")
	names.add_child(subtitle)
	rune_line = S.label("", 15, S.TEXT, "bold")
	names.add_child(rune_line)
	_mech_line = RichTextLabel.new()
	_mech_line.name = "BodyMechanicLine"
	_mech_line.bbcode_enabled = true
	_mech_line.fit_content = true
	_mech_line.scroll_active = false
	_mech_line.meta_underlined = true
	_mech_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mech_line.add_theme_font_override("normal_font", preload("res://ui/tokens.gd").font("tooltip.body"))
	_mech_line.add_theme_font_override("bold_font", preload("res://ui/tokens.gd").font("body_strong"))
	_mech_line.add_theme_font_size_override("normal_font_size", 14)
	_mech_line.add_theme_font_size_override("bold_font_size", 14)
	_mech_line.add_theme_color_override("default_color", preload("res://ui/tokens.gd").color("color.text.primary"))
	if hud != null and hud.tips != null:
		hud.tips.bind_keywords(_mech_line, -1)
	names.add_child(_mech_line)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	v.add_child(tabs)
	for sc in ["wave", "run"]:
		var b := Button.new()
		b.text = T.t("details_tab_" + sc)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(170, 40)
		V3.set_active(b, false)
		b.add_theme_font_override("font", preload("res://ui/tokens.gd").font("panel_title"))
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func(): set_scope(sc))
		tabs.add_child(b)
		tab_buttons[sc] = b
	tiles = HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 14)
	v.add_child(tiles)
	body = HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 36)
	v.add_child(body)


func _unhandled_input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func open(t) -> void:
	Motion.restore(self)
	var was_open := visible
	tower = t
	visible = true
	_sig = ""
	refresh()
	if not was_open and card != null:
		Motion.open(card)



## Exactly in the screen centre; narrower when the right panel is open so it never overlaps it.
## The project's proven centring (structure_decision, menu): position the sized card on the ui design rect —
## an anchor-point + grow trick would leave the card growing right/down from the centre instead.
func _place() -> void:
	var vp: Vector2 = hud.ui_rect().size
	var avail_w := vp.x - 32.0
	var right_limit := vp.x - 16.0
	if is_instance_valid(hud.right_panel) and hud.right_panel.visible and not hud.panel_collapsed:
		right_limit = hud.right_panel.position.x - 12.0
		avail_w = maxf(480.0, right_limit - 16.0)
	card.custom_minimum_size.x = minf(W, avail_w)
	card.reset_size()
	var cs: Vector2 = card.get_combined_minimum_size()
	card.size = Vector2(maxf(cs.x, card.custom_minimum_size.x), cs.y)
	var px := (vp.x - card.size.x) * 0.5
	if px + card.size.x > right_limit:
		px = maxf(16.0, right_limit - card.size.x)
	var py := clampf((vp.y - card.size.y) * 0.5, 116.0, maxf(116.0, vp.y - card.size.y - 16.0))
	card.position = Vector2(px, py).round()


func close() -> void:
	Motion.close(self)
	tower = null


func set_scope(s: String) -> void:
	scope = s
	_sig = ""
	refresh()


static func _n(x) -> String:
	var f := float(x)
	if f >= 100000.0: return RU.fmt_dec(f / 1000.0, 0) + "k"
	if f >= 10000.0: return RU.fmt_dec(f / 1000.0, 1) + "k"
	return str(roundi(f))


func _tile(value: String, key: String, colour: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD, Color("#2E3245"), 6, Vector4(16, 10, 16, 10), 1))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	p.add_child(col)
	var n := S.label(value, 32, colour, "head")
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(n)
	var k := S.label(key, 14, RU.TEXT_DIM, "bold")
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(k)
	tiles.add_child(p)


func _section(parent: Control, key: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	col.add_child(RU.section_head(key, "", "prism", 16))
	parent.add_child(col)
	return col


func refresh() -> void:
	if tower == null or not is_instance_valid(tower):
		close()
		return
	var g = hud.game
	var t = tower
	var r: Dictionary = g.damage_ledger.row(t.tid, scope) if g.damage_ledger != null else {}
	var sig := "%s|%d|%d|%s|%s" % [scope, t.tid, t.body_grade, str(t.rune), str(r)]
	if sig == _sig:
		return
	_sig = sig
	for sc in tab_buttons:
		tab_buttons[sc].set_pressed_no_signal(sc == scope)
		V3.set_active(tab_buttons[sc], sc == scope)      # the selected scope reads at once (gold active key)
	var M := preload("res://ui/merchant_skin.gd")
	var CardV8 := preload("res://ui/card_v8.gd")
	for old_c in _card_slot.get_children():
		_card_slot.remove_child(old_c)
		old_c.queue_free()
	if t.body_id != "" and Bodies.has(t.body_id):
		var d := Bodies.def(t.body_id)
		var rarity := Bodies.rarity(t.body_id)
		var rc: Color = V8.RARITY.get(rarity, S.TEXT)
		var bname := str(d.get("tr" if T.lang == "tr" else "en", t.body_id))
		title.text = t.display_name()
		title.add_theme_color_override("font_color", rc.lerp(S.TRIM_LIGHT, 0.35))
		var range_txt := T.t("body_stat_range") + " " + T.t("body_stat_tiles", {"n": M.exact_number(t.range_tiles())})
		if Bodies.role(t.body_id) == "supporter":
			var potency: float = g.combat.support.potency(t) if g.combat != null and g.combat.get("support") != null else float(d.get("potency", 1.0)) * preload("res://scripts/support/support_data.gd").grade_potency(t.body_grade)
			subtitle.text = "%s · G%d · %s · %s" % [bname, t.body_grade, T.t("details_body_support", {"rarity": T.t("rarity_" + rarity), "p": M.exact_number(potency)}), range_txt]
		else:
			subtitle.text = "%s · G%d · %s · %s" % [bname, t.body_grade, T.t("details_body_line", {"rarity": T.t("rarity_" + rarity), "dmg": M.number(Bodies.rune_mult(t.body_id, t.body_grade)),
				"aps": M.number(Bodies.aps(t.body_id, t.body_grade))}), range_txt]
		var face := CardV8.new()
		face.setup({"tower": t.body_id, "grade": t.body_grade}, 0, "stones", false)
		_card_slot.add_child(face)
		_card_slot.visible = true
		icon.visible = false
		_mech_line.text = preload("res://ui/keyword_text.gd").format(M.body_mechanic_line(t.body_id, t.body_grade))
		_mech_line.visible = true
	else:
		title.text = t.display_name()
		title.add_theme_color_override("font_color", S.TRIM_LIGHT)
		subtitle.text = T.t("class_" + str(t.tower_class))
		icon.texture = UISkin.tex("icon_tower")
		icon.modulate = Color.WHITE
		icon.visible = true
		_card_slot.visible = false
		_mech_line.visible = false
	rune_line.text = "%s G%d" % [g.rl.rune_name(t.rune.rune), int(t.rune.grade)] if t.rune != null else T.t("empty_tower")
	for c in tiles.get_children():
		tiles.remove_child(c); c.queue_free()
	for c in body.get_children():
		body.remove_child(c); c.queue_free()
	_place.call_deferred()                          # the card re-hugs its new content
	# QoL (user 2026-11-19): per-rune damage and crowd control. The audit landed on the main project as
	# C1–C4/A1: the live ledger carries `cc` {kind: {count, seconds}}, `cc_by_rune` {family: {kind: count}}
	# and always-filled `by_rune`/`by_node`; the planned per-op `by_ability` never arrived. Every field is
	# read defensively — a missing field hides its section, never crashes; `by_ability` stays a dormant hook.
	var by_ability: Dictionary = r.get("by_ability", {}) if r.has("by_ability") else {}
	var cc: Dictionary = r.get("cc", {}) if r.has("cc") else {}
	var cc_by_rune: Dictionary = r.get("cc_by_rune", {}) if r.has("cc_by_rune") else {}
	var by_rune: Dictionary = r.get("by_rune", {})
	var by_node: Dictionary = r.get("by_node", {})
	var total := float(r.get("total", 0.0))
	var support := float(r.get("support", 0.0))
	# A pure support or control tower (a Marker, an ice rune that only slowed) has no damage of its own: its
	# contribution sections still show instead of the old blanket "no damage" line.
	if r.is_empty() or (total <= 0.0 and by_rune.is_empty() and by_node.size() <= 1 and by_ability.is_empty() \
			and cc.is_empty() and cc_by_rune.is_empty() and support <= 0.0):
		tiles.add_child(S.label(T.t("dmg_none"), 20, S.TEXT_DIM, "bold"))
		return
	if total > 0.0:
		_tile(_n(total), T.t("details_total"), S.GOLD)
		_tile(_n(r.real), T.t("details_real"), S.TEXT)
		_tile(str(int(r.kills)), T.t("details_kills"), S.TEXT)
		_tile(_n(r.overkill), T.t("details_overkill"), S.TEXT_DIM)
	# user 2026-11-19: the damage comes from the rune, so the breakdown is per rune ability: which mechanic, as what
	# element, and how much crowd control it applied — light control (slow, chill) and heavy control (freeze,
	# stun, push) named apart. One table, readable headers.
	var abilities: Dictionary = {}
	for uid in by_ability:
		abilities[str(uid)] = true
	var cc_by_ability: Dictionary = r.get("cc_by_ability", {}) if r.has("cc_by_ability") else {}
	for uid in cc_by_ability:
		var kinds: Dictionary = cc_by_ability[uid]
		if kinds.keys().any(func(k): return str(k) in LIGHT_CC or str(k) in HEAVY_CC):
			abilities[str(uid)] = true
	if not abilities.is_empty():
		var sec := _section(body, T.t("details_by_ability"))
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 10)
		sec.add_child(grid)
		for key in ["details_col_ability", "details_col_damage", "details_col_element", "details_col_light_cc", "details_col_heavy_cc"]:
			var hl := S.label(T.t(key), 15, S.TRIM_LIGHT, "bold")
			hl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
			grid.add_child(hl)
		# D9: group artifact-born children (e.g. .v3_trail) one level directly under their parent ability
		var roots: Array[String] = []
		var children_by_parent: Dictionary = {}
		for uid_raw in abilities.keys():
			var uid := str(uid_raw)
			var info := _ability_info(g, uid)
			var puid := str(info.get("parent_uid", ""))
			if puid != "" and abilities.has(puid):
				var arr: Array = children_by_parent.get(puid, [])
				arr.append(uid)
				children_by_parent[puid] = arr
			else:
				roots.append(uid)
		roots.sort_custom(func(x, y): return float(by_ability.get(x, 0.0)) > float(by_ability.get(y, 0.0)) if float(by_ability.get(x, 0.0)) != float(by_ability.get(y, 0.0)) else x < y)
		var ordered: Array[String] = []
		for r_uid in roots:
			ordered.append(r_uid)
			var kids: Array = children_by_parent.get(r_uid, [])
			kids.sort_custom(func(x, y): return float(by_ability.get(x, 0.0)) > float(by_ability.get(y, 0.0)) if float(by_ability.get(x, 0.0)) != float(by_ability.get(y, 0.0)) else x < y)
			for k_uid in kids:
				ordered.append(str(k_uid))
		for uid in ordered.slice(0, 10):
			_ability_row(grid, g, uid, float(by_ability.get(uid, 0.0)), total, r.get("ability_element", {}).get(uid, {}), cc_by_ability.get(uid, {}))
	var spec = g.get("spec_fx") if g != null else null
	if spec != null and spec.has("poison.split_rows") and (float(r.get("poison_tick", 0.0)) > 0.0 or float(r.get("poison_hit", 0.0)) > 0.0):
		# F7 UP08: poison damage as tick vs application rows
		var ps := _section(body, T.t("details_poison_split"))
		for pair in [["details_poison_tick", "poison_tick"], ["details_poison_hit", "poison_hit"]]:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			row.add_child(S.label(T.t(pair[0]), 16, S.TEXT, "bold"))
			row.add_child(S.label(_n(float(r.get(pair[1], 0.0))), 16, S.GOLD, "bold"))
			ps.add_child(row)
	if support > 0.0:
		var sb := _section(body, T.t("details_support"))
		sb.add_child(S.label(_n(support), 26, S.GOLD, "head"))


const LIGHT_CC := ["slow", "cold"]
const HEAVY_CC := ["freeze", "stun", "push"]


## One ability row: icon + "Rune · Ability" (a graft row is marked ↳ and names its own rune) · damage bar with
## amount and share · its main element · light and heavy control (count × and seconds).
func _ability_row(grid: GridContainer, g, uid: String, amount: float, total: float, els: Dictionary, ccs: Dictionary) -> void:
	var info := _ability_info(g, uid)
	var name_box := HBoxContainer.new()
	name_box.add_theme_constant_override("separation", 8)
	var ic := TextureRect.new()
	ic.texture = UISkin.tex(str(info.icon))
	ic.custom_minimum_size = Vector2(26, 26)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.modulate = info.colour
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_box.add_child(ic)
	var nl := S.label(str(info.name), 16, S.TEXT if not info.graft else S.TEXT_DIM, "bold")
	nl.custom_minimum_size.x = 210
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_box.add_child(nl)
	grid.add_child(name_box)
	var bar := Bar.new("mana", Vector2(220, 28))
	bar.value = amount / maxf(1.0, total)
	bar.text = ("%s · %d%%" % [_n(amount), roundi(100.0 * amount / maxf(1.0, total))]) if amount > 0.0 else "—"
	bar.font_size = 15
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(bar)
	var main_el := ""
	var best := -1.0
	for el in els:
		if float(els[el]) > best:
			best = float(els[el]); main_el = str(el)
	var el_label := S.label(str(g.rl.element_name(main_el)).capitalize() if main_el != "" else "—", 15, g.element_color(main_el) if main_el != "" else S.TEXT_DIM, "bold")
	el_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grid.add_child(el_label)
	grid.add_child(_cc_cell(ccs, LIGHT_CC))
	grid.add_child(_cc_cell(ccs, HEAVY_CC))


## Count × and total seconds of the given control kinds (push has no duration); "—" when none.
func _cc_cell(ccs: Dictionary, kinds: Array) -> Label:
	var n := 0
	var secs := 0.0
	for k in kinds:
		if ccs.has(k):
			n += int(ccs[k].get("count", 0))
			secs += float(ccs[k].get("seconds", 0.0))
	var txt := "—"
	if n > 0:
		var s := preload("res://ui/merchant_skin.gd").number(secs)
		txt = ("%d× · %s sn" % [n, s] if T.lang == "tr" else "%d× · %s s" % [n, s]) if secs > 0.0 else "%d×" % n
	var l := S.label(txt, 15, S.TEXT if n > 0 else S.TEXT_MUTED, "bold")
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 96
	return l


## Name, icon and tint of an op uid via DamageLedger.ability_label (D9: zero raw IDs, artifact children one level deep).
static func _ability_info(g, uid: String) -> Dictionary:
	return preload("res://scripts/damage_ledger.gd").ability_label(g, uid)
