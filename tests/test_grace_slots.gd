extends RefCounted
## Regression checks for clean rarity / glyph slots (ST3: the Grace Tree view was replaced by ui/meta_trees_view.gd,
## which draws Penpot icons inside vector stones with no baked slot textures).


func run(_game, t) -> void:
	t.context = "grace_slots"
	var source := FileAccess.get_file_as_string("res://ui/meta_trees_view.gd")
	t.check(not source.contains('rune/slot__tower__r-') and not source.contains('"rune/slot__rune__empty"'), "the tree view draws no baked tower-slot / cube texture under node icons")
	var slot_source := FileAccess.get_file_as_string("res://ui/slot.gd")
	var arena_source := FileAccess.get_file_as_string("res://ui/arena_slot_v8.gd")
	t.check(slot_source.contains('draw_texture_rect(UISkin.tex("rune/slot__armory__empty"), tex_r, false)') and not arena_source.contains('"rune/slot__locked" if locked') and FileAccess.get_file_as_string("res://ui/craft_graph_draw.gd").contains('if locked:\n\t\tci.draw_texture_rect(UISkin.tex("rune/slot__armory__empty"), tex_r, false)'), "glyph sockets use a clean frame even when locked")
	t.finish()
