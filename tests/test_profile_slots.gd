extends RefCounted
## Profile save slots (user 9 Dec 2026: "a new profile must start empty; the stats must follow the selected profile").
## scripts/meta/slots.gd on the project-local user dir: the first slot keeps the root files, a new slot gets its own
## folder, its own (empty) account and save paths; selecting swaps them; deleting removes the folder. Also the run-v3
## meta keeper reads the selected account. Runs only with tests/run.sh's project-local XDG user dir.

const Slots := preload("res://scripts/meta/slots.gd")
const Account := preload("res://scripts/meta/account.gd")
const RunV3 := preload("res://scripts/run_v3.gd")


func run(_g, t) -> void:
	if not ProjectSettings.globalize_path("user://").contains("tests/artifacts"):
		t.check(true, "skipped: user dir is not project-local")
		t.finish()
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Slots.INDEX_PATH))
	Slots.set_allow_in_script(true)
	t.check(Slots.selected() == Slots.FIRST_ID and Slots.root() == "user://", "fresh install: one slot on the legacy root files")
	t.check(Slots.at("user://runecraft_save.json") == "user://runecraft_save.json", "the first slot maps legacy paths to themselves")
	var s2 := Slots.create()
	t.check(str(s2.get("id", "")) == "slot_2" and Slots.selected() == "slot_2", "a new profile is created and selected", str(s2))
	var save2 := Slots.at("user://runecraft_save.json")
	t.check(save2 == "user://slots/slot_2/runecraft_save.json", "the new profile has its own run save", save2)
	t.check(Slots.at("user://autosave").begins_with("user://slots/slot_2/"), "…and its own autosaves")
	# its account is a separate, empty file
	var acc2 = Account.open(Slots.at(Account.DEFAULT_PATH))
	t.check(float(RunV3.faith_store(acc2).get("total", -1.0)) == 0.0, "a new profile starts with no faith")
	RunV3.earn_faith(acc2, 500.0)
	acc2.save()
	t.check(FileAccess.file_exists("user://slots/slot_2/runecraft_account.json"), "the profile's account is written in its folder")
	t.check(Slots.select(Slots.FIRST_ID) and Slots.root() == "user://", "selecting the first profile swaps back")
	var copy2 = Slots.account_of("slot_2")
	t.check(float(RunV3.faith_store(copy2).get("total", 0.0)) == 500.0, "a profile card reads that profile's own numbers")
	t.check(copy2.sandbox, "reading another profile never writes it")
	t.check(Slots.rename("slot_2", "  Deneme  ") and str(Slots.find("slot_2").name) == "Deneme", "rename trims")
	# index survives a reload
	Slots.reload_index()
	t.check(Slots.list().size() == 2 and Slots.selected() == Slots.FIRST_ID, "the slot index is saved", "%s %s %s" % [str(Slots.list()), Slots.selected(), FileAccess.get_file_as_string(Slots.INDEX_PATH)])
	t.check(Slots.delete("slot_2") and Slots.find("slot_2").is_empty(), "delete removes the profile")
	t.check(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://slots/slot_2")), "…and its folder")
	t.check(not Slots.delete(Slots.FIRST_ID), "the last profile cannot be deleted")
	# the v3 keeper shows the account's faith level and faith
	var acc = Account.memory()
	RunV3.earn_faith(acc, 2600.0)
	var k = preload("res://ui/meta_keeper.gd").new()
	t.root.add_child(k)
	k.setup(acc)
	t.check(k.level_lbl.text == str(RunV3.faith_level(2600.0)), "keeper medallion shows the faith level", k.level_lbl.text)
	t.check(k.faith_lbl.text.replace(" ", "").replace(" ", "") == "2600", "keeper shows spendable faith", k.faith_lbl.text)
	t.check(k.medal.tooltip_text != "" and not k.medal.tooltip_text.contains("KRP"), "keeper tooltip, no KRP")
	k.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Slots.INDEX_PATH))
	Slots.set_allow_in_script(false)
	t.finish()
