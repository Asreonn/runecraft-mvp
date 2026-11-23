extends RefCounted
const T := preload("res://ui/i18n.gd")

func run(g, t) -> void:
	g.set_process(false)
	var c = g.structures
	var modal = g.hud.structure_decision
	for kind: String in ["runestone", "altar", "cave", "caravan", "tribe"]:
		var id := "feedback-" + kind
		g.map.pois.append({"id": id, "kind": kind, "cell": g.map.castle, "seraph": false})
		c.state(id).used = true
		c._receipt(id, ["Reward"])
		await _settle(t)
		# QoL (user 2026-11-19): a receipt carries exactly ONE action — the gold Continue button; the
		# duplicate option row is gone, so the panel shows no option cards at all.
		t.check(modal.options.is_empty() and not modal.confirm_button.disabled, kind + " receipt ready")
		await _click(modal.confirm_button, t)
		t.check(not c.is_open(), kind + " Continue mouse click closes receipt")
		if c.is_open(): c._close()
	# the gold Continue button under a receipt works the same way
	c._receipt("feedback-runestone", ["Reward"])
	await _settle(t)
	await _click(modal.confirm_button, t)
	t.check(not c.is_open(), "receipt Continue button click closes it")
	if c.is_open(): c._close()
	# M03: story lines before a sacred offer and a varying reaction after it, from the structure's own voice
	var Artifacts := preload("res://scripts/artifacts.gd")
	var ids: Array = Artifacts.known_ids().slice(0, 3)
	var lines := {}
	for outcome in ["take", "decline"]:
		if game_artifacts_full(g): break
		t.check(c._open_artifact(ids, "altar", {"poi": "feedback-altar"}), "artifact offer opens (" + outcome + ")")
		await _settle(t)
		var before: Dictionary = c.decision_view()
		t.check(str(before.get("story", "")) != "" and not str(before.story).contains("{"), "offer has a story line before the choice")
		t.check(modal.story_label.visible and modal.story_label.text == str(before.story), "the panel shows the story line")
		g.message = ""
		if outcome == "take": c.choose(0)
		else: c.cancel()
		t.check(not c.is_open(), outcome + ": the choice closes the offer at once (no extra panel)")
		var said: String = str(g.message)
		t.check(said != "" and not said.contains("{"), outcome + ": the voice reacts in a short line", said)
		lines[outcome] = said
		t.check(g.saves.check(g.serialize()) == "", outcome + ": state saves cleanly")
	t.check(lines.size() < 2 or lines.take != lines.decline, "the reaction depends on the choice")
	# M05: an early call pays the skipped countdown's mana up front, and the start button shows it before the click
	g.wave_state = "build"
	g.countdown = 12.0
	var expect: float = 12.0 * g.effective_mana_regen()
	t.check(is_equal_approx(g.early_call_bonus(), expect) and expect > 0.0, "early-call bonus = skipped seconds × effective regen")
	g.hud.refresh()
	t.check(g.hud.start_btn.text.contains("+%d" % roundi(expect)) and g.hud.start_btn.icon != null, "start button shows +%d before the click" % roundi(expect))
	var before_mana: float = g.mana
	g.start_wave()
	t.check(is_equal_approx(g.mana - before_mana, expect) and g.countdown == 0.0, "the click pays exactly that amount", "paid %s expect %s state %s open %s" % [g.mana - before_mana, expect, g.wave_state, g.structures.is_open()])
	t.check(g.early_call_bonus() == 0.0, "no bonus once the wave runs")
	t.finish()


func game_artifacts_full(g) -> bool:
	return g.artifacts != null and g.artifacts.is_full()

func _settle(t) -> void:
	for _i in 4: await t.process_frame

func _click(control: Control, t) -> void:
	var at := control.get_global_transform_with_canvas() * (control.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = at; motion.global_position = at
	t.root.push_input(motion, true)
	await t.process_frame
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at; event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		t.root.push_input(event, true)
		await t.process_frame
	await _settle(t)
