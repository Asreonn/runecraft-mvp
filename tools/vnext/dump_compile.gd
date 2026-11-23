extends SceneTree
## Rune Kit vNext: print what recipes compile to (ops, host binding, pressure) and their player text.
##   godot --headless --path . --script res://tools/vnext/dump_compile.gd -- "fire2{burn:[poison2:toxic_stack]}" ...
##   ... -- --json OUT.json RECIPE...   (machine-readable, used by tests/python/compiler_parity.py style checks)

func _init() -> void:
	var rl = preload("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	rl.set_locale("res://scripts/locale/en.json")
	var args := OS.get_cmdline_user_args()
	var json_out := ""
	var recipes: Array = []
	var i := 0
	while i < args.size():
		if args[i] == "--json":
			json_out = args[i + 1]
			i += 2
			continue
		recipes.append(args[i])
		i += 1
	var dump: Dictionary = {}
	for recipe in recipes:
		var c: Dictionary = rl.compile_recipe(recipe)
		if c.has("error"):
			print("ERROR ", recipe, ": ", c.error.message)
			dump[recipe] = {"error": c.error.code}
			continue
		dump[recipe] = rl.to_json(c)
		if json_out.is_empty():
			print("== ", c.canonical)
			for op in rl.walk(c.ops):
				var pr: Dictionary = op.params.get("pressure", {})
				print("  ", "  ".repeat(int(op.depth)), op.uid, " ", op.family, " ", _short(op.params),
					("  R=%.2f m=%.3f N=%.1f N0=%.1f" % [pr.r, pr.m, pr.n, pr.n0]) if not pr.is_empty() else "")
			if OS.get_environment("VNEXT_TEXT") == "1": print("  TEXT: ", rl.describe(c).replace("\n", "\n        "))
	if not json_out.is_empty():
		var f := FileAccess.open(json_out, FileAccess.WRITE)
		f.store_string(JSON.stringify(dump))
	quit(0)

func _short(p: Dictionary) -> String:
	var parts: Array = []
	for k in p:
		if k in ["pressure", "event_phase", "event_order", "birth_delivery"]:
			continue
		var v = p[k]
		if v is float:
			parts.append("%s=%.3f" % [k, v])
		elif v is Array or v is Dictionary:
			parts.append("%s=%s" % [k, JSON.stringify(v).left(60)])
		else:
			parts.append("%s=%s" % [k, str(v)])
	return "{" + ", ".join(parts) + "}"
