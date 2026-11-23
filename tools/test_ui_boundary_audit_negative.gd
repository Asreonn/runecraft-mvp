extends SceneTree
## Negative verification suite for tools/ui_boundary_audit.gd.
## Intentionally introduces 5 structural UI defects and proves the auditor catches every single one:
##   1. Button pushed past its enclosing framed panel's bottom stone rim (PANEL_RIM_OVERFLOW)
##   2. Cramped / overlapping interactive sibling buttons (SIBLING_OVERLAP & CRAMPED_SPACING_X)
##   3. Child overflowing a non-scroll clip_contents container (CLIPPED_CHILD_OVERFLOW)
##   4. Button text wider than its allocated button rect (BTN_TEXT_OVERFLOW)
##   5. Top-bar left/center region collision (TOPBAR_OVERLAP)
## Usage: godot --headless --path . --script res://tools/test_ui_boundary_audit_negative.gd

const Audit := preload("res://tools/ui_boundary_audit.gd")
const V8 := preload("res://ui/style_v8.gd")
const S := preload("res://ui/style.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vp := Vector2(1920, 1080)
	var holder := Control.new()
	holder.size = vp
	root.add_child(holder)

	# Case 1: Button extends into the panel's bottom 24px stone rim
	var panel := Panel.new()
	panel.name = "DamagePanel"
	panel.position = Vector2(24, 680)
	panel.size = Vector2(440, 320)
	panel.add_theme_stylebox_override("panel", V8.box("hud8_tower"))
	holder.add_child(panel)
	var bad_btn := Button.new()
	bad_btn.name = "RimBreachingBtn"
	bad_btn.text = "SELL"
	V8.skin_button(bad_btn, "danger")
	bad_btn.position = Vector2(24, 268)   # 268 + 40 + 5(depth) = 313 > 320 - 24 = 296!
	bad_btn.size = Vector2(168, 40)
	panel.add_child(bad_btn)

	# Case 2: Overlapping + cramped interactive siblings
	var box := Control.new()
	box.name = "CrampedBox"
	box.position = Vector2(600, 300)
	box.size = Vector2(400, 100)
	holder.add_child(box)
	var b1 := Button.new(); b1.name = "BtnA"; b1.text = "A"; b1.position = Vector2(0, 0); b1.size = Vector2(100, 40)
	var b2 := Button.new(); b2.name = "BtnB"; b2.text = "B"; b2.position = Vector2(90, 0); b2.size = Vector2(100, 40)
	var b3 := Button.new(); b3.name = "BtnC"; b3.text = "C"; b3.position = Vector2(191, 0); b3.size = Vector2(100, 40)
	box.add_child(b1); box.add_child(b2); box.add_child(b3)

	# Case 3: Child clipped silently by non-scroll clip_contents container
	var clipper := Control.new()
	clipper.name = "SilentClipper"
	clipper.clip_contents = true
	clipper.position = Vector2(600, 500)
	clipper.size = Vector2(120, 40)
	holder.add_child(clipper)
	var hidden_slot := Button.new()
	hidden_slot.name = "ClippedButton"
	hidden_slot.text = "OK"
	hidden_slot.position = Vector2(10, 10)
	hidden_slot.size = Vector2(180, 40)
	clipper.add_child(hidden_slot)

	# Case 4: Button text wider than allocated button rect (clipped/forced narrow)
	var tight := Button.new()
	tight.name = "TooNarrowBtn"
	tight.text = "VERY LONG LOCALIZED ACTION LABEL"
	tight.clip_text = true
	tight.add_theme_font_override("font", S.font("head"))
	tight.add_theme_font_size_override("font_size", 16)
	tight.position = Vector2(600, 620)
	tight.size = Vector2(90, 40)
	holder.add_child(tight)

	# Case 5: Top-bar region collision
	var p_res := PanelContainer.new(); p_res.name = "ResourcesPlaqueV8"; p_res.position = Vector2(24, 16); p_res.size = Vector2(360, 44)
	var p_wav := PanelContainer.new(); p_wav.name = "WavePlaque"; p_wav.position = Vector2(370, 16); p_wav.size = Vector2(520, 44)
	holder.add_child(p_res); holder.add_child(p_wav)

	# Case 6: ScrollContainer with unreachable vertical inventory slot (content extends past scroll range)
	var bad_scroll := ScrollContainer.new()
	bad_scroll.name = "BlockedInventoryScroll"
	bad_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	bad_scroll.position = Vector2(1100, 300)
	bad_scroll.size = Vector2(300, 120)
	var scroll_canvas := Control.new()
	scroll_canvas.custom_minimum_size = Vector2(280, 120)
	var hidden_item := Button.new()
	hidden_item.name = "UnreachableBottomSlot"
	hidden_item.text = "SLOT"
	hidden_item.position = Vector2(10, 260)
	hidden_item.size = Vector2(60, 48)
	scroll_canvas.add_child(hidden_item)
	bad_scroll.add_child(scroll_canvas)
	holder.add_child(bad_scroll)

	await process_frame
	await process_frame

	var res: Dictionary = Audit.audit(holder, vp, "negative_test")
	var joined := "\n".join(res.issues)
	var required := ["PANEL_RIM_OVERFLOW", "SIBLING_OVERLAP", "CRAMPED_SPACING_X", "CLIPPED_CHILD_OVERFLOW", "BTN_TEXT_OVERFLOW", "TOPBAR_OVERLAP", "SCROLL_UNREACHABLE_Y"]
	var missing: Array[String] = []
	for code in required:
		if not joined.contains(code):
			missing.append(code)
	print("AUDIT_NEG_TOTAL issues=%d missing=%s" % [int(res.issue_count), str(missing)])
	for iss in res.issues:
		print("  DETECTED: %s" % iss)
	if not missing.is_empty():
		print("AUDIT_NEG_FAIL missing=%s" % str(missing))
		quit(1)
		return
	print("AUDIT_NEG_PASS all %d violation classes caught" % required.size())
	quit(0)
