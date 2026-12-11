extends RefCounted

const Worker = preload("res://tools/asset_factory_2d/godot/render_worker.gd")


func run(_game: Node, t: SceneTree) -> void:
	t.context = "f2d_render_worker"
	var scene_path: String = t.write_fixture("f2d-render.tscn", "[gd_scene format=3]\n\n[node name=\"Test\" type=\"Label\"]\ntext = \"RuneCraft\"\n")
	var out: String = "res://tests/artifacts/fixtures/f2d-dry-worker.png"
	var spec: Dictionary = {"type": "VBoxContainer", "children": [
		{"type": "Label", "text": "İşçi", "role": "body", "color": "material.lightstone.text"},
		{"type": "Button", "text": "Start"},
	]}
	var control_job: Dictionary = {"id": "control", "control_spec": spec, "size": [160, 80], "scale": 1.5, "out": out}
	var scene_job: Dictionary = {"id": "scene", "scene": scene_path, "size": [160, 80], "scale": 1, "out": out}
	var control_reply: Dictionary = await Worker.render_job(t, control_job, true)
	t.check(control_reply.get("ok") == true and control_reply.get("size") == [240, 120], "dry-run builds and scales a Control tree")
	t.check(control_reply.get("dry_run") == true and control_reply.has("elapsed_ms") and control_reply.get("id") == "control", "job reply has timing and id")
	var invalid: Dictionary = control_job.duplicate()
	invalid["out"] = "../escaped.png"
	var rejected: Dictionary = await Worker.render_job(t, invalid, true)
	t.check(rejected.get("ok") == false and rejected.has("error"), "rejects output traversal")
	var scene_reply: Dictionary = await Worker.render_job(t, scene_job, true)
	t.check(scene_reply.get("ok") == true and scene_reply.get("size") == [160, 80], "next job loads a PackedScene")
	t.check(not FileAccess.file_exists(out), "dry-run skips PNG write")
	await t.process_frame
	for node: Node in t.root.get_children():
		t.check(not node is SubViewport, "capture viewport freed: " + node.name)
	t.finish()
