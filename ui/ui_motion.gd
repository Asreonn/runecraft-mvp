extends RefCounted

## UI animation time, independent of the SceneTree pause and Engine time scale.
static func real_delta(node: Node) -> float:
	var now := Time.get_ticks_usec()
	var prev := int(node.get_meta(&"ui_frame_usec", now))
	node.set_meta(&"ui_frame_usec", now)
	return (now - prev) * 0.000001

## Shared visual-only motion. Controls retain their authored layout/scale; state commits synchronously.
## Exit echoes borrow the existing children for 120ms while the real surface is already hidden/noninteractive.
## Reopening restores them synchronously; no gameplay callback ever waits for a tween.
const OPEN := 0.18
const CLOSE := 0.12
const HOVER := 0.14
const PRESS := 0.12
const POP := 0.22
const LIGHT := 0.22
## UI art is drawn 1:1 (user 29 Nov: "scale is always 1:1"): motion never scales a control. Opening is a fade,
## a pop is a short brightness flash, hover is a tint. START_SCALE stays for old callers (now 1.0).
const SCALE_MOTION := false
const START_SCALE := 0.96 if SCALE_MOTION else 1.0
static var reduced_motion := false

static func duration(seconds: float) -> float:
	return 0.0 if reduced_motion else seconds

static func stop(c: Control, channel := "motion_tw") -> void:
	if c.has_meta(channel):
		var previous = c.get_meta(channel)
		if previous is Tween and previous.is_valid(): previous.kill()
		c.remove_meta(channel)

static func rest_scale(c: Control) -> Vector2:
	if not c.has_meta("motion_rest_scale"): c.set_meta("motion_rest_scale", c.scale)
	return c.get_meta("motion_rest_scale")

static func _pivot(c: Control, base: Vector2) -> void:
	if not base.is_equal_approx(Vector2.ONE): return
	c.pivot_offset = c.size * 0.5
	if not c.has_meta("motion_centered"):
		c.set_meta("motion_centered", true)
		c.resized.connect(func(): c.pivot_offset = c.size * 0.5)

static func open(c: Control, animate := true) -> Tween:
	restore(c)
	stop(c)
	c.show()
	var base: Vector2 = rest_scale(c)
	c.scale = base
	c.modulate.a = 1.0
	if reduced_motion or not animate: return null
	_pivot(c, base)
	c.scale = base * START_SCALE
	c.modulate.a = 0.0
	var tw: Tween = c.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true).set_ease(Tween.EASE_OUT)
	c.set_meta("motion_tw", tw)
	tw.tween_property(c, "scale", base, OPEN).set_trans(Tween.TRANS_BACK)
	tw.tween_property(c, "modulate:a", 1.0, OPEN).set_trans(Tween.TRANS_CUBIC)
	return tw

## Closing preserves the immediate visible=false API used by controllers and tools. The echo has no input,
## scripts or timers of its own; borrowed children are restored on finish, interruption or owner teardown.
static func close(c: Control, animate := true) -> void:
	if not c.visible:
		if not animate or reduced_motion: restore(c)
		_settle_branch(c)
		return
	restore(c)
	_settle_branch(c)
	c.hide()
	if reduced_motion or not animate or c.get_parent() == null: return
	var echo: Control = Panel.new() if c is Panel or c is PanelContainer else Control.new()
	if echo is Panel: echo.add_theme_stylebox_override("panel", c.get_theme_stylebox("panel"))
	echo.theme = c.theme
	echo.self_modulate = c.self_modulate
	echo.clip_contents = c.clip_contents
	echo.name = "MotionExit"
	echo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	echo.process_mode = Node.PROCESS_MODE_DISABLED
	echo.position = c.position
	echo.size = c.size
	echo.scale = c.scale
	echo.pivot_offset = c.pivot_offset
	echo.rotation = c.rotation
	echo.modulate = c.modulate
	echo.z_index = c.z_index
	c.get_parent().add_child(echo)
	echo.add_to_group("ui_motion_exit")
	c.get_parent().move_child(echo, c.get_index() + 1)
	var filters: Array = []
	for child in c.get_children():
		_mute_input(child, filters)
		child.reparent(echo, false)
	c.set_meta("motion_exit", {"echo": echo, "filters": filters})
	var owner_ref: WeakRef = weakref(c)
	var on_exit: Callable = func():
		if is_instance_valid(echo): echo.queue_free()
	c.tree_exiting.connect(on_exit, CONNECT_ONE_SHOT)
	c.get_meta("motion_exit")["on_exit"] = on_exit
	var tw: Tween = echo.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	c.get_meta("motion_exit")["tween"] = tw
	tw.tween_property(echo, "modulate:a", 0.0, CLOSE)
	tw.tween_callback(func():
		var owner = owner_ref.get_ref()
		if is_instance_valid(owner): restore(owner)
		elif is_instance_valid(echo): echo.queue_free())

static func _mute_input(n: Node, filters: Array) -> void:
	if n is Control:
		filters.append([weakref(n), n.mouse_filter])
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in n.get_children(): _mute_input(child, filters)

## Panels animate an inner frame but close their outer input catcher. Settle that entire entrance branch
## before borrowing it; the disabled exit echo must never freeze a partially transparent inner frame.
static func _settle_branch(n: Node) -> void:
	if n is Control and n.has_meta("motion_tw"):
		stop(n)
		n.scale = rest_scale(n)
		n.modulate.a = 1.0
	for child: Node in n.get_children(): _settle_branch(child)

static func restore(c: Control) -> void:
	if not c.has_meta("motion_exit"): return
	var exit: Dictionary = c.get_meta("motion_exit")
	c.remove_meta("motion_exit")
	if exit.tween.is_valid(): exit.tween.kill()
	if c.tree_exiting.is_connected(exit.on_exit):
		c.tree_exiting.disconnect(exit.on_exit)
	var echo = exit.echo
	if not is_instance_valid(echo): return
	for child in echo.get_children(): child.reparent(c, false)
	for entry in exit.filters:
		var ctrl = entry[0].get_ref()
		if is_instance_valid(ctrl): ctrl.mouse_filter = entry[1]
	echo.hide()
	echo.queue_free()
	c.scale = rest_scale(c)
	c.modulate.a = 1.0

static func pop(c: Control, amount := 0.08) -> void:
	if not is_instance_valid(c): return
	stop(c, "motion_pop")
	stop(c, "btn_fx_tween")
	var base: Vector2 = rest_scale(c)
	c.scale = base
	if reduced_motion: return
	_pivot(c, base)
	if not SCALE_MOTION:
		# 1:1 pop: a short light flash instead of a scale bump
		var flash := 1.0 + 2.5 * amount
		c.modulate = Color(flash, flash, flash, c.modulate.a)
		var ft: Tween = c.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		c.set_meta("motion_pop", ft)
		ft.tween_property(c, "modulate", Color(1, 1, 1, c.modulate.a), POP)
		return
	c.scale = base * (1.0 + amount)
	var tw: Tween = c.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	c.set_meta("motion_pop", tw)
	tw.tween_property(c, "scale", base, POP)

static func pulse(c: Control, col: Color) -> void:
	pop(c, 0.06)
	stop(c, "motion_pulse")
	c.modulate = Color.WHITE if reduced_motion else col
	if reduced_motion: return
	var tw: Tween = c.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	c.set_meta("motion_pulse", tw)
	tw.tween_property(c, "modulate", Color.WHITE, POP)
