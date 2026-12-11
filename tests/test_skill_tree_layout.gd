extends RefCounted
## Skill trees V4 hard checks (docs/design/SKILL_TREE_V4.md §3; user 3 Dec: "nodes must never overlap, texts did not fit,
## numbers were wrong"). Data-level: generated orbit layout, every node text in EN and TR, number formats.
const STree := preload("res://scripts/meta/tree_engine.gd")
const TT := preload("res://scripts/meta/tree_text.gd")
const T := preload("res://ui/i18n.gd")
const S := preload("res://ui/style.gd")
const XS := 1.35
const R := {"small": 17.0, "notable": 25.0, "keystone": 40.0}
const CARD_TEXT_W := 350.0       # ui/meta_trees_view.gd CARD_W 380 minus padding


func run(_g, t) -> void:
	t.context = "skill_tree_layout"
	var old := T.lang
	for tree in ["spec", "grace"]:
		var nodes: Array = STree.nodes(tree)
		t.check(str(STree.data(tree).get("layout", "v3")) != "v3", "%s uses a generated (post-v3) layout" % tree)
		var bad: Array = []
		for i in nodes.size():
			for j in range(i + 1, nodes.size()):
				var a: Dictionary = nodes[i]
				var b: Dictionary = nodes[j]
				var pa := Vector2(float(a.ui.pos[0]) * XS, float(a.ui.pos[1]))
				var pb := Vector2(float(b.ui.pos[0]) * XS, float(b.ui.pos[1]))
				var need: float = float(R.get(str(a.tier), 19.0)) + float(R.get(str(b.tier), 19.0)) + 10.0
				if pa.distance_to(pb) < need:
					bad.append("%s×%s" % [a.id, b.id])
		t.check(bad.is_empty(), "%s: no two stones closer than their radii + 10" % tree, ", ".join(bad.slice(0, 8)))
	var font: Font = S.font("medium")
	var number_bad := RegEx.create_from_string("%[,.]?\\d*f|\\{[a-z_]+\\}|%[+-]|[+-]%\\D|\\bnan\\b|\\binf\\b")
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		var broken: Array = []
		var wide: Array = []
		var long_names: Array = []
		for tree in ["spec", "grace"]:
			for n in STree.nodes(tree):
				var id := str(n.id)
				var name := TT.name_of(id)
				if name.begins_with("st3_") or name.strip_edges() == "":
					broken.append("%s name" % id)
				if font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > 190.0:
					long_names.append(id)
				for line in TT.lines(tree, id):
					var l := str(line)
					if number_bad.search(l) != null or l.begins_with("st3_"):
						broken.append("%s: %s" % [id, l])
					if font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > CARD_TEXT_W * 3.0:
						wide.append(id)      # the card wraps; more than three lines is a wall of text
		t.check(broken.is_empty(), "%s: every node text is translated and its numbers are well formed" % lang, " | ".join(broken.slice(0, 6)))
		t.check(wide.is_empty(), "%s: no node effect line needs more than three card lines" % lang, ", ".join(wide))
		t.check(long_names.is_empty(), "%s: every node name fits its label pill (≤ 190 px at 14 px)" % lang, ", ".join(long_names))
	T.load_lang(old)
	# the number formatter itself
	T.load_lang("tr")
	t.check(TT._pct(0.25) == "+%25" and TT._pct(-0.2) == "-%20" and TT._dec(1.5, 2) == "1,50", "TR numbers: +%%25, -%%20, 1,50 (got %s %s %s)" % [TT._pct(0.25), TT._pct(-0.2), TT._dec(1.5, 2)])
	T.load_lang("en")
	t.check(TT._pct(0.25) == "+25%" and TT._dec(1.5, 2) == "1.50", "EN numbers: +25%, 1.50")
	T.load_lang(old)
	t.finish()
