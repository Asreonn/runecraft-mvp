extends RefCounted

const Kit := preload("res://ui/f2d.gd")
const Assets := preload("res://scripts/runtime_assets.gd")


func run(_game, t) -> void:
	var manifest: Dictionary = JSON.parse_string(Assets.text(Kit.MANIFEST))
	var entries: Dictionary = manifest.entries
	t.check(manifest.version == 1 and not entries.is_empty(), "runtime manifest version and entries")
	for id: String in entries:
		for state: String in entries[id]:
			var scales: Dictionary = entries[id][state]
			var one: Dictionary = scales["1"]
			var two: Dictionary = scales["2"]
			var expected := Vector2i(one.size[0], one.size[1])
			var texture := Kit.tex(id, state)
			t.check(texture != null and Kit.size(id, state) == Vector2(expected) and texture.get_size() == Vector2(expected),
				id + "/" + state + " loads and matches its 1× dimensions")
			var high := Assets.png(Kit.ROOT + str(two.path))
			t.check(high != null and high.get_size() == expected * 2
				and FileAccess.get_sha256(Kit.ROOT + str(one.path)) == one.sha256
				and FileAccess.get_sha256(Kit.ROOT + str(two.path)) == two.sha256,
				id + "/" + state + " 2× dimensions and both digests")
			if one.has("margins"):
				var style := Kit.box(id, state) as StyleBoxTexture
				var valid := style != null and style.texture == texture
				for i in 4:
					valid = valid and style.get_texture_margin(i) == float(one.margins[i])
				t.check(valid and style == Kit.box(id, state), id + "/" + state + " cached nine-slice")
	var tint := Color("#DC924AFF")
	for pair in [["ability", "burn"], ["artifact", "C01"], ["ui", "menu"]]:
		var icon := Kit.icon(pair[0], pair[1], tint)
		var image := icon.get_image()
		var sampled := Color.TRANSPARENT
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).a > sampled.a:
					sampled = image.get_pixel(x, y)
		t.check(sampled.a > 0.0 and sampled.to_html(false) == tint.to_html(false)
			and icon == Kit.icon(pair[0], pair[1], tint), pair[0] + " runtime tint is cached")
	t.finish()
