extends SceneTree
func _initialize() -> void:
    for path: String in ["res://assets/ui/rune/resource__icon__krp.png", "res://assets/units/bodies/hunter_g1.glb", "res://fonts/NotoSans-Regular.ttf"]:
        print("FILTER_ONLY ", path, " exists=", FileAccess.file_exists(path))
    quit()
