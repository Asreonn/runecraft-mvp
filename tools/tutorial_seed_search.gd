extends SceneTree
## Search the real generator for a revealed opening camp, two build cells and a single scout order
## whose radius covers both initially hidden POIs on tutorial road A. -- --start 1 --count 100
const Tutorial := preload("res://scripts/tutorial_world.gd")
const World := preload("res://scripts/world/world_gen.gd")
const Rules := preload("res://scripts/world/world_rules.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var start := _arg(args, "--start", 1)
	var count := _arg(args, "--count", 100)
	var cfg := Tutorial.config()
	var world := Rules.config()
	for seed in range(start, start + count):
		var map := World.generate(seed, int(world.size), int(world.size), int(world.apron), true, Tutorial.modifiers())
		var targets := Tutorial.targets(map, cfg)
		if not targets.is_empty():
			print("TUTORIAL_SEED ", seed, " ", targets)
			quit()
			return
	push_error("No tutorial seed in the requested range")
	quit(1)

func _arg(args: PackedStringArray, key: String, fallback: int) -> int:
	var i := args.find(key)
	return int(args[i + 1]) if i >= 0 and i + 1 < args.size() else fallback
