extends RefCounted
## Section CPU timer for performance research (3 Dec, user: "the biggest FPS drop is a big wave moving at 3× speed").
## Off by default: every begin/end is one static bool check. tools/wave_cpu_probe.gd switches it on and reads `take()`.

static var enabled := false
static var acc: Dictionary = {}          # section -> µs accumulated since the last take()
static var _t: Dictionary = {}


static func begin(section: String) -> void:
	if enabled:
		_t[section] = Time.get_ticks_usec()


static func end(section: String) -> void:
	if enabled:
		acc[section] = int(acc.get(section, 0)) + Time.get_ticks_usec() - int(_t.get(section, Time.get_ticks_usec()))


static func take() -> Dictionary:
	var r := acc
	acc = {}
	return r
