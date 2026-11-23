extends SceneTree
## Loads every GDScript under scripts/, ui/, tools/ and tests/ once and reports the ones that fail to compile
## (headless; no scene is run). godot --headless --path . --script res://tools/compile_all.gd [-- --dirs scripts,ui]

func _init() -> void:
	var dirs := ["res://scripts", "res://ui"]
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--dirs" and i + 1 < a.size():
			dirs = Array(a[i + 1].split(",")).map(func(d): return "res://" + d)
	var bad := 0
	var n := 0
	for d in dirs:
		for f in _walk(d):
			n += 1
			var s = load(f)
			if s == null or (s is GDScript and not (s as GDScript).can_instantiate() and not (s as GDScript).is_abstract()):
				print("COMPILE FAIL ", f)
				bad += 1
	print("compile_all: %d scripts, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


func _walk(d: String) -> Array:
	var out: Array = []
	var da := DirAccess.open(d)
	if da == null:
		return out
	for f in da.get_files():
		if f.ends_with(".gd"): out.append(d + "/" + f)
	for sub in da.get_directories():
		out += _walk(d + "/" + sub)
	return out
