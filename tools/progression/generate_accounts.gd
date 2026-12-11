extends SceneTree

const Plans := preload("res://tools/progression/account_plan.gd")


func _initialize() -> void:
	var file := FileAccess.open(Plans.STATES, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write account state fixtures")
		quit(1)
		return
	file.store_string(JSON.stringify(Plans.fixtures(), "\t") + "\n")
	file.close()
	quit()
