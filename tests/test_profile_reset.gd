extends RefCounted
## Profile reset (user 4 Dec): Account.wipe_profile removes the account, run saves and autosaves, keeps settings/logs.

func run(_g, t) -> void:
	var root := "res://tests/artifacts/profile_reset"
	var abs := ProjectSettings.globalize_path(root)
	DirAccess.make_dir_recursive_absolute(abs + "/autosave")
	DirAccess.make_dir_recursive_absolute(abs + "/logs")
	for f in ["runecraft_account.json", "runecraft_account.json.bak", "runecraft_save.json", "runecraft_last_run.json",
			"runecraft_settings.json", "autosave/map1_wave003.json", "logs/run_x.jsonl"]:
		var h := FileAccess.open(root.path_join(f), FileAccess.WRITE)
		h.store_string("{}")
		h.close()
	var n: int = preload("res://scripts/meta/account.gd").wipe_profile(root + "/")
	t.check(n == 5, "five profile files removed (%d)" % n)
	t.check(not FileAccess.file_exists(root + "/runecraft_account.json") and not FileAccess.file_exists(root + "/autosave/map1_wave003.json"),
		"account and autosaves are gone")
	t.check(FileAccess.file_exists(root + "/runecraft_settings.json") and FileAccess.file_exists(root + "/logs/run_x.jsonl"),
		"settings and game logs stay")
	t.check(preload("res://scripts/meta/account.gd").wipe_profile() == 0, "script runs never touch the real profile")
	t.finish()
