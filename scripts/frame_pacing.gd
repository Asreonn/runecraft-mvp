extends Node
## Frame pacing (Claude 2026-11-26, user: "ekran kartım fanları bağırıyor oyun açıldığında"). A tower defence never
## needs more than 60 fps, and an uncapped renderer runs the GPU at 100 % (measured 2560×1440 ultra: 5.7 ms GPU per
## frame → ~175 fps uncapped vs ~34 % load at 60; tools/gpu_cost_probe.gd). The "Unlimited" choice is gone (an old
## "0" setting reads as the default cap), and while the window has no focus the game drops to BACKGROUND_FPS.
## One node of this script lives under the game root and under the main menu; the cap itself is engine-global.

const LIMITS := ["vsync", "30", "60", "90", "120", "144"]
const DEFAULT := "60"
const BACKGROUND_FPS := 12

static var _current := DEFAULT


static func normalized(mf) -> String:
	var s := str(mf)
	return s if s in LIMITS else DEFAULT


## "vsync" = the monitor's rate; a number = that cap with vsync off (lower input delay).
static func apply(mf) -> void:
	_current = normalized(mf)
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if _current == "vsync" else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0 if _current == "vsync" else int(_current)


func _notification(what: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Engine.max_fps = BACKGROUND_FPS
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		apply(_current)
