extends Control
## Camp-warlord relic reward — Rune Language (Rün Dili) screen (user 2026-11-27: "camp final bossu kesince güzel bir UI
## animasyonuyla ekran gelsin, 3 tane içinden seç ya da seçmeme tuşu"; then "eski UI kullanmışsın, yeni UI'a uygun
## yap, güzel animasyonlar/VFX'ler; artefaktların tier/rarity'lerini ön plana çıkar").
## Built like the Run-End screen (summary_r8_7): centred hud8_meta_panel over the undimmed world, gold victory title
## banner on its top edge, then three relic cards in the merchant card language (summary_r8_2: panel__card frame,
## top-rim rarity keystone, hexagonal relic socket ui/relic_socket.gd — towers keep the octagon). User 2026-11-27: no
## Map · Camp pill or section title; rarity is read from colour (keystone, socket ring, name, aura) plus the grade
## beads on the socket's bottom edge like every other card — no rarity word. While the screen is open the Craft panel
## opens beside it (the relic belt is there: hover to read, click to discard — ui/hud_armory.gd) and only that
## panel stays clickable. On reveal a soft light bloom is sized by rarity; rare and above keep a soft breathing aura
## behind the card — never rays (user: "ray'ler çok çirkin"). The effect text is the short card
## text with keywords and numbers coloured exactly like rune descriptions (ui/keyword_text.gd). Cards arrive face down (meta__emblem back, keystone already showing the
## rarity) and flip one by one. Visual only: the controller (scripts/structures.gd) commits Take / Skip synchronously.
## Keys: 1-3 pick, Enter take, Esc skip (back in the replace step).

const Motion := preload("res://ui/ui_motion.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const Parts := preload("res://ui/hudv3_parts.gd")
const HW := preload("res://ui/hud_widgets.gd")
const T := preload("res://ui/i18n.gd")
const Fx := preload("res://ui/ui_fx.gd")
const CardV8 := preload("res://ui/card_v8.gd")
const RelicSocket := preload("res://ui/relic_socket.gd")
const Keywords := preload("res://ui/keyword_text.gd")
const Artifacts := preload("res://scripts/artifacts.gd")

const CARD := Vector2(212, 330)
const MINI := Vector2(150, 236)          # owned-relic cards in the replace step
const TIERS := ["common", "rare", "epic", "legendary"]
const DEAL := 0.36
## meta__title-banner__* is 176 px tall @2x = 88 design px; the banner now scales its borders with its height
## (tex_box fit_height), so it is drawn a little taller than before and never squashes its end emblems (user 2026-11-27: "başlık sıkıştırılmış gözüküyor").
const BANNER_H := RU.BANNER_H

var game
var decision                             # ui/structure_decision.gd (owner; routes take / skip to the controller)
var panel: PanelContainer
var body: VBoxContainer
var card_scroll: ScrollContainer
var row: GridContainer
var take_btn: Button
var skip_btn: Button
var cards: Array = []
var selected := -1
var phase := "pick"
var _banner_holder: Control
var _incoming: Control
var _sig := ""


## Mirror of StructureDecision's blocker: the open Craft panel beside the reward stays clickable.
class RelicBlocker extends Control:
	var screen: Control

	func _has_point(point: Vector2) -> bool:
		var hud = screen.game.hud
		if is_instance_valid(hud.right_panel) and hud.right_panel.is_visible_in_tree() and not hud.panel_collapsed:
			return not hud.right_panel.get_global_rect().has_point(get_global_transform() * point)
		return true


static func rank(rarity: String) -> int:
	return maxi(0, TIERS.find(rarity)) + 1


static func colour(rarity: String) -> Color:
	return V8.RARITY.get(rarity, V8.RARITY.common)


func setup(g, owner_decision) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = g
	decision = owner_decision
	name = "RelicReward"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	panel = PanelContainer.new()
	panel.name = "RelicPanel"
	panel.add_theme_stylebox_override("panel", Parts.body_like(UISkin.box("hud8_meta_panel", Vector4(30, 30, 30, 38), Vector4(28, Parts.TITLE_CONTENT_TOP, 28, 34))))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.clip_contents = true                # rarity halos stay inside the panel, never over the world
	add_child(panel)
	var V3 := preload("res://ui/hudv3_parts.gd")
	V3.dress(panel)   # HUD v3 modal: rune channel, corner keystones, side pips
	skip_btn = V3.place_close(panel, _skip, T.t("artifact_skip"))
	skip_btn.name = "RelicSkip"
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	panel.add_child(body)
	# Consume clicks anywhere outside the reward panel (the open Craft panel stays clickable).
	var blocker := RelicBlocker.new()
	blocker.screen = self
	blocker.name = "Blocker"
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(blocker)
	move_child(blocker, 0)
	_incoming = Control.new()
	_incoming.name = "Incoming"
	body.add_child(_incoming)
	# Decision 27: cards wrap into rows that fit the free area (native card sizes stay 1:1).
	card_scroll = ScrollContainer.new()
	card_scroll.name = "RelicScroll"
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	body.add_child(card_scroll)
	var card_margin := MarginContainer.new()
	card_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		card_margin.add_theme_constant_override("margin_" + side, 10)
	card_scroll.add_child(card_margin)
	row = GridContainer.new()
	row.name = "RelicCards"
	row.columns = 3
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_theme_constant_override("h_separation", 22)
	row.add_theme_constant_override("v_separation", 22)
	card_margin.add_child(row)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	take_btn = HW.btn("", "btn_gold", Vector2(168, 40), "", _take)
	take_btn.name = "RelicTake"
	take_btn.add_theme_font_override("font", S.font("head"))
	take_btn.add_theme_font_size_override("font_size", 14)
	take_btn.focus_mode = Control.FOCUS_NONE
	buttons.add_child(take_btn)
	body.add_child(buttons)
	_banner_holder = Control.new()
	_banner_holder.name = "RelicBanner"
	_banner_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner_holder)


## Called by structure_decision.refresh() with the controller's view ("boss_relic" pick or "boss_replace").
func show_view(view: Dictionary) -> void:
	var stable_view := view.duplicate()
	stable_view.erase("revealed_ids")
	var sig := var_to_str(stable_view)
	if sig == _sig and visible:
		return
	var first := not visible
	_sig = sig
	visible = true
	phase = "replace" if str(view.get("archetype", "")) == "boss_replace" else "pick"
	selected = -1
	card_scroll.scroll_vertical = 0
	if first:
		_open_belt()
	skip_btn.tooltip_text = str(view.get("cancel_text", T.t("artifact_skip")))
	take_btn.text = RU.upper_tr(str(view.get("confirm_text", T.t("artifact_take"))))
	take_btn.disabled = true
	for c in _banner_holder.get_children():
		c.queue_free()
	var banner := RU.title_banner(str(view.get("title", "")), "victory", 560.0, BANNER_H)
	_banner_holder.add_child(banner)
	_build_incoming(view)
	for c in cards:
		row.remove_child(c)
		c.queue_free()
	cards.clear()
	var rows: Array = view.get("options", [])
	for i in rows.size():
		var card := RelicCard.new()
		# run v3 (master plan §8): champion offers are dealt face up — the player sees what they choose between
		var v3_open: bool = preload("res://scripts/run_v3.gd").active(game)
		card.setup(rows[i], MINI if phase == "replace" else CARD, phase == "pick" and not v3_open)
		card.name = "RelicCard%d" % i
		card.pressed.connect(_select.bind(i))
		card.activated.connect(_activate.bind(i))
		card.reveal_finished.connect(_reveal_finished.bind(card))
		row.add_child(card)
		cards.append(card)
	_layout()
	_layout.call_deferred()
	if first:
		Motion.open(panel)
		_banner_in(banner)
	if phase == "pick":
		var revealed: Array = view.get("revealed_ids", [])
		for card: RelicCard in cards:
			if card.row.get("id") in revealed:
				card.reveal_now()
		_deal(first)
	else:
		for c in cards:
			c.reveal_now()


func hide_view() -> void:
	if not visible:
		return
	visible = false
	_sig = ""
	for c in cards:
		row.remove_child(c)
		c.queue_free()
	cards.clear()


func _build_incoming(view: Dictionary) -> void:
	for c in _incoming.get_children():
		c.queue_free()
	_incoming.custom_minimum_size = Vector2.ZERO
	_incoming.visible = phase == "replace" and view.has("incoming")
	if not _incoming.visible:
		return
	var inc: Dictionary = view.incoming
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(56, 56)
	var rs := RelicSocket.new()
	rs.setup(str(inc.get("rarity", "common")), UISkin.tex(_icon(str(inc.get("icon", "")))))
	rs.size = Vector2(56, 56)
	slot.add_child(rs)
	h.add_child(slot)
	var name_l := S.label(RU.upper_tr(str(inc.get("label", ""))), 17, colour(str(inc.get("rarity", ""))).lightened(0.25), "head")
	h.add_child(name_l)
	h.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_incoming.add_child(h)
	_incoming.custom_minimum_size = Vector2(0, 56)


func _layout() -> void:
	if game == null or game.hud == null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = game.hud.ui_rect().size
	# Decision 21: centre in the free area beside an open Craft panel (24 px clearance), else full width.
	var free_area: Rect2 = decision._free_area()
	var free_w := free_area.size.x
	# Decision 27: wrap the cards into as many columns as the free area holds (cards stay 1:1).
	var card_w := MINI.x if phase == "replace" else CARD.x
	var style := panel.get_theme_stylebox("panel")
	var card_margin := card_scroll.get_child(0) as MarginContainer
	var columns_width := free_w - style.get_minimum_size().x - 20.0
	row.columns = clampi(int((columns_width + 22.0) / (card_w + 22.0)), 1, maxi(1, cards.size()))
	var grid_min := card_margin.get_combined_minimum_size()
	card_scroll.custom_minimum_size.y = 0.0
	var chrome_height := panel.get_combined_minimum_size().y
	card_scroll.custom_minimum_size.y = minf(grid_min.y, maxf(0.0, free_area.size.y - chrome_height))
	var w := minf(maxf(grid_min.x + style.get_minimum_size().x, 700.0), free_w)
	panel.size = Vector2(w, chrome_height + card_scroll.custom_minimum_size.y)
	var h := panel.size.y
	panel.position = Vector2(floorf(free_area.position.x + (free_w - w) * 0.5), floorf((size.y - h) * 0.5 + 26.0))
	panel.position.y = maxf(panel.position.y, free_area.position.y)
	if _banner_holder.get_child_count() > 0:
		var b: Control = _banner_holder.get_child(_banner_holder.get_child_count() - 1)
		var bw := minf(b.custom_minimum_size.x, w - 30.0)   # the title hugs its text, inside the top channel's gap
		b.size = Vector2(bw, BANNER_H)
		b.pivot_offset = b.size * 0.5
		_banner_holder.position = Vector2(floorf(panel.position.x + (w - bw) * 0.5), panel.position.y + Parts.TITLE_INSET)
		preload("res://ui/hudv3_parts.gd").set_title_gap(panel, bw + 16.0)


## The banner lands with a punch and a gold flash behind it.
func _banner_in(banner: Control) -> void:
	if Motion.reduced_motion:
		return
	banner.modulate.a = 0.0
	banner.scale = Vector2(1.35, 1.35)
	var tw := banner.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.42).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "modulate:a", 1.0, 0.18).set_delay(0.08)
	_flash_at.call_deferred(_banner_holder, Vector2(280, BANNER_H * 0.5), RU.GOLD, 170.0, 0.2)


func _flash_at(parent: Control, at: Vector2, col: Color, extent: float, delay := 0.0) -> void:
	if delay > 0.0 and is_inside_tree():
		await get_tree().create_timer(delay, true, false, true).timeout
	if is_instance_valid(parent) and parent.is_inside_tree():
		Fx.land(parent, at, col, extent)


## Boss offers stay face down until the player selects each one.
func _deal(first: bool) -> void:
	if Motion.reduced_motion:
		return
	var t := 0.22 if first else 0.0
	for i in cards.size():
		if not cards[i].revealed:
			cards[i].deal_in(t + 0.08 * i)


func _refresh_selection() -> void:
	for i in cards.size():
		var c: RelicCard = cards[i]
		if c.revealed and not c.flipping():
			c.set_state(i == selected, selected >= 0 and i != selected)
	take_btn.disabled = selected < 0 or not cards[selected].revealed or cards[selected].flipping()


func _reveal_finished(card: RelicCard) -> void:
	if phase == "pick" and card in cards:
		game.structures.reveal_boss_relic(str(card.row.get("id", "")))
		_refresh_selection()


func _select(index: int) -> void:
	if index < 0 or index >= cards.size():
		return
	selected = index
	var card: RelicCard = cards[index]
	card_scroll.ensure_control_visible(card)
	if not card.revealed and not card.flipping():
		if Motion.reduced_motion:
			card.reveal_now()
			_reveal_finished(card)
		else:
			card.flip_in(self)
	_refresh_selection()


func _activate(index: int) -> void:
	_select(index)
	if phase == "replace":
		_take()


func _take() -> void:
	if take_btn.disabled or decision == null:
		return
	var origin: Vector2 = cards[selected].get_global_rect().get_center()
	var fly = game.hud.reward_fly
	var before: Dictionary = fly.snapshot_slots() if fly != null else {}
	decision.relic_choose(selected)
	if fly != null:
		fly.play_relic_changes(before, origin)


func _skip() -> void:
	if decision != null:
		decision.relic_cancel()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = (event as InputEventKey).keycode
	var last_choice := KEY_9
	if k >= KEY_1 and k <= last_choice and k - KEY_1 < cards.size():
		_select(k - KEY_1)
	elif k in [KEY_ENTER, KEY_KP_ENTER] and selected >= 0:
		_take()
	elif k == KEY_ESCAPE:
		_skip()
	else:
		return
	get_viewport().set_input_as_handled()


## Opens the Craft panel beside the reward (the relic belt lives there).
func _open_belt() -> void:
	var hud = game.hud
	if hud == null:
		return
	hud.set_panel_collapsed(false, false, false)
	hud.select_tab("craft", false)


static func _icon(key: String) -> String:
	if key.is_empty():
		return "icon_lock"
	return key


# ------------------------------------------------------------------ one relic card

class RelicCard extends Control:
	signal pressed
	signal activated
	signal reveal_finished
	var _deal_tw: Tween
	const TIERS := ["common", "rare", "epic", "legendary"]
	const DEAL := 0.36
	var row: Dictionary = {}
	var card_size := Vector2(212, 330)
	var rarity := "common"
	var tier := 1
	var revealed := false
	var face: Control
	var front: Control
	var back: Control
	var frame: TextureRect
	var aura: TextureRect
	var bloom: TextureRect
	var _picked := false
	var _flip_tw: Tween
	var _dim := false
	var _hover := false

	func setup(r: Dictionary, sz: Vector2, face_down: bool) -> void:
		row = r
		card_size = sz
		rarity = str(r.get("rarity", "common"))
		tier = maxi(0, TIERS.find(rarity)) + 1
		custom_minimum_size = sz
		size = sz
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "" if face_down else str(r.get("reason", ""))
		var col := _col()
		face = Control.new()
		face.name = "Face"
		face.size = sz
		face.pivot_offset = sz * 0.5
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(face)
		# rarity light behind the card: one wide soft aura + a bloom behind the socket (rare+ breathe), no rays
		aura = Fx.halo(face, sz * 0.5, sz * Vector2(1.95, 1.55), Color(col, 0.0))
		aura.name = "RarityAura"
		bloom = Fx.halo(face, Vector2(sz.x * 0.5, 66.0), Vector2.ONE * sz.x * 1.05, Color(col, 0.0))
		bloom.name = "SocketBloom"
		front = _build_front(sz, col)
		back = _build_back(sz, col)
		front.visible = not face_down
		back.visible = face_down
		revealed = not face_down
		if revealed:
			_settle_light()
		mouse_entered.connect(func(): _hover = true; _refresh())
		mouse_exited.connect(func(): _hover = false; _refresh())

	func _col() -> Color:
		return V8.RARITY.get(rarity, V8.RARITY.common)

	func _pic(parent: Control, key: String, at: Vector2, sz: Vector2, keep := false) -> TextureRect:
		var t := TextureRect.new()
		t.texture = UISkin.tex(key)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep else TextureRect.STRETCH_SCALE
		t.position = at
		t.size = sz
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(t)
		return t

	func _label(parent: Control, text: String, fs: int, col: Color, r: Rect2, font := "head") -> Label:
		var l := S.label(text, fs, col, font)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = r.position
		l.size = r.size
		l.clip_text = true
		parent.add_child(l)
		return l

	func _keystone(parent: Control, col: Color, w: float) -> void:
		var ks := CardV8.RarityKeystone.new(col)
		ks.name = "RarityKeystone"
		ks.position = Vector2(w * 0.5 - 14.0, -7.0)
		ks.size = Vector2(28.0, 20.0)
		parent.add_child(ks)

	func _build_front(sz: Vector2, col: Color) -> Control:
		var f := Control.new()
		f.name = "Front"
		f.size = sz
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(f)
		frame = _pic(f, "rune/panel__card__normal", Vector2(-4, -4), sz + Vector2(8, 8))
		var big := sz.x >= 180.0
		var sock := 104.0 if big else 84.0
		var sock_at := Vector2((sz.x - sock) * 0.5, 14.0)
		var socket := RelicSocket.new()
		socket.name = "RelicSocket"
		socket.position = sock_at
		socket.size = Vector2(sock, sock)
		socket.setup(rarity, UISkin.tex(str(row.get("icon", "")) if str(row.get("icon", "")) != "" else "icon_lock"))
		f.add_child(socket)
		# grade beads on the socket's bottom edge, exactly like rune / tower slots (rune_icon.draw_grade_beads)
		var bw := sock * 0.86
		var bh := bw * (42.0 / 88.0)
		var beads := _pic(f, "rune/card__grade-beads__g%d" % tier, Vector2(sock_at.x + (sock - bw) * 0.5, sock_at.y + sock - bh * 0.64), Vector2(bw, bh))
		beads.name = "GradeBeads"
		_keystone(f, col, sz.x)
		var y := sock_at.y + sock + 6.0           # final polish 2026-11-27 (review): tighter icon → name gap
		var title_col := RU.INK if rarity == "common" else col.lerp(RU.INK, 0.45)
		var nm := _label(f, RU.upper_tr(str(row.get("label", ""))), 15 if big else 13, title_col, Rect2(10, y, sz.x - 20.0, 40))
		nm.name = "RelicName"
		nm.add_theme_constant_override("outline_size", 4)
		nm.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.07, 0.9))
		# Wrapped two-line relic names can exceed 40 px in EN and TR.
		nm.size.y = maxf(nm.size.y, RU.text_height(nm, nm.size.x))
		y += nm.size.y
		# the frame's stone bottom rim starts at 557/614 of the texture (drawn sz+8 tall from -4): end the dark
		# effect well 5 px above it so the rim and its corner diamonds read as one closed frame
		var inner_bottom := (557.0 / 614.0) * (sz.y + 8.0) - 4.0
		var well_h := inner_bottom - 5.0 - y
		var well := Panel.new()
		well.position = Vector2(12, y)
		well.size = Vector2(sz.x - 24.0, well_h)
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		well.add_theme_stylebox_override("panel", RU.flat_box(RU.WELL, RU.GROOVE, 6, Vector4(8, 6, 8, 6), 1))
		f.add_child(well)
		# keywords and numbers coloured like rune descriptions; shrink to fit, never spill
		var desc := RichTextLabel.new()
		desc.name = "RelicText"
		desc.bbcode_enabled = true
		desc.scroll_active = false
		desc.fit_content = false
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc.position = Vector2(8, 6)
		desc.size = Vector2(well.size.x - 16.0, well_h - 12.0)
		desc.add_theme_font_override("normal_font", S.font("medium"))
		desc.add_theme_color_override("default_color", RU.INK)
		var plain := str(row.get("desc", ""))
		desc.text = "[center]%s[/center]" % Keywords.format(plain)
		# measure with a plain Label in the same font (a RichTextLabel has no height until it is laid out)
		var probe := S.label(plain, 13, RU.INK, "medium")
		probe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var fs := 15 if big else 13              # final polish: descriptions one size larger (still shrink to fit)
		probe.add_theme_font_size_override("font_size", fs)
		while fs > 10 and RU.text_height(probe, desc.size.x) > desc.size.y:
			fs -= 1
			probe.add_theme_font_size_override("font_size", fs)
		desc.add_theme_font_size_override("normal_font_size", fs)
		var h := minf(RU.text_height(probe, desc.size.x), desc.size.y)
		probe.free()
		desc.position.y += floorf((desc.size.y - h) * 0.5)      # vertically centred in the well
		desc.size.y = h + 4.0
		well.add_child(desc)
		return f

	func _build_back(sz: Vector2, col: Color) -> Control:
		var b := Control.new()
		b.name = "Back"
		b.size = sz
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(b)
		_pic(b, "rune/panel__card__disabled", Vector2(-4, -4), sz + Vector2(8, 8))
		_keystone(b, col, sz.x)                  # the rarity already glints on the back: anticipation
		return b

	## Rise from below, face down.
	func deal_in(delay: float) -> void:
		face.position = Vector2(0, 70)
		face.scale = Vector2(0.86, 0.86)
		face.modulate.a = 0.0
		var tw := face.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
		_deal_tw = tw
		tw.tween_property(face, "position", Vector2.ZERO, DEAL).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(face, "scale", Vector2.ONE, DEAL).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(face, "modulate:a", 1.0, 0.14).set_delay(delay)

	func flipping() -> bool:
		return _flip_tw != null and _flip_tw.is_valid()

	## Turn over on selection using the existing squash and opening timing.
	func flip_in(owner_screen: Control) -> void:
		if _deal_tw != null and _deal_tw.is_valid():
			_deal_tw.kill()
			face.position = Vector2.ZERO
			face.scale = Vector2.ONE
			face.modulate.a = 1.0
		var tw := face.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_flip_tw = tw
		# Loot feel v1 (docs/design/LOOT_FEEL_V1.md): rare and better charge first — the card trembles, rising
		var charge: float = [0.0, 0.0, 0.22, 0.40, 0.65][clampi(tier, 0, 4)]
		if charge > 0.0:
			var steps := maxi(4, int(charge / 0.035))
			for k in steps:
				var amp := 0.8 + (1.5 + 1.5 * tier) * float(k) / float(steps)
				tw.tween_property(face, "position", Vector2(amp if k % 2 == 0 else -amp, (-amp if k % 3 == 0 else amp) * 0.4), charge / float(steps))
			tw.tween_property(face, "position", Vector2.ZERO, 0.02)
		tw.tween_property(face, "scale:x", 0.0, 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			if not revealed:
				_show_front()
				var rk := tier
				var mid := card_size * 0.5 - Vector2(0, card_size.y * 0.12)
				Fx.land(face, mid, _col().lightened(0.25), 90.0 + 34.0 * rk)
				if rk >= 2:
					Fx.sparks(face, mid, _col().lightened(0.15), 8 + 8 * rk, 70.0 + 30.0 * rk)
				if rk >= 4:
					Fx.wash(owner_screen, _col()))
		tw.tween_property(face, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			_flip_tw = null
			reveal_finished.emit())

	func reveal_now() -> void:
		if revealed:
			return
		if _flip_tw != null and _flip_tw.is_valid():
			_flip_tw.kill()                       # picked before its turn: open at once, no half-flip later
		_show_front()
		face.scale = Vector2.ONE
		face.position = Vector2.ZERO
		face.modulate.a = 1.0

	func _show_front() -> void:
		revealed = true
		back.visible = false
		front.visible = true
		tooltip_text = str(row.get("reason", ""))
		_settle_light()

	## Standing rarity light: a soft aura by rank (common none) and a bloom behind the socket; rare+ breathe slowly,
	## legendary a little faster and brighter. No rays.
	func _settle_light() -> void:
		var col := _col()
		var a_a: float = [0.0, 0.14, 0.38, 0.52, 0.66][tier]
		var b_a: float = [0.0, 0.18, 0.32, 0.42, 0.54][tier]
		if Motion.reduced_motion:
			aura.modulate = Color(col, a_a)
			bloom.modulate = Color(col, b_a)
			return
		var tw := create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
		tw.tween_property(aura, "modulate", Color(col, a_a), 0.45)
		tw.tween_property(bloom, "modulate", Color(col, b_a), 0.35)
		set_process(tier >= 1)

	func _process(_dt: float) -> void:
		if not is_visible_in_tree() or Motion.reduced_motion:
			return
		var t := Time.get_ticks_msec() * 0.001
		var a_a: float = [0.0, 0.14, 0.38, 0.52, 0.66][tier]
		var speed := 2.4 if tier >= 4 else 1.5
		aura.modulate.a = a_a * (0.8 + 0.2 * sin(t * speed))
		var s := 1.0 + 0.025 * sin(t * speed)
		aura.scale = Vector2(s, s)

	func set_state(picked: bool, dim: bool) -> void:
		_picked = picked
		_dim = dim
		_refresh()

	func _refresh() -> void:
		if frame == null or not revealed or flipping():
			return
		# the selected frame is the card frame itself (its texture is opaque inside, so never an overlay)
		frame.texture = UISkin.tex("rune/panel__card__selected" if _picked else ("rune/panel__card__hover" if _hover else "rune/panel__card__normal"))
		var lift := Vector2(0, -12) if _picked else (Vector2(0, -5) if _hover else Vector2.ZERO)
		var sc := Vector2.ONE * (1.05 if _picked else 1.0)
		var shade := 0.6 if _dim and not _hover else 1.0
		if Motion.reduced_motion:
			face.position = lift
			face.scale = sc
			front.modulate = Color(shade, shade, shade)
			return
		var tw := face.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
		tw.tween_property(face, "position", lift, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(face, "scale", sc, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(front, "modulate", Color(shade, shade, shade), 0.16)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if event.double_click:
				activated.emit()
			else:
				pressed.emit()
			accept_event()
