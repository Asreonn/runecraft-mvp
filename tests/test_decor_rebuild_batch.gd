extends RefCounted
## Decor removal bursts rebuild each terrain chunk once per frame (audit 2026-11-26, hy4 P5-P7): camps, structures
## and stalls clear 3×3 rings cell by cell; before, every cell re-scanned and re-uploaded its whole 16×16 chunk.


func run(g, t) -> void:
	t.context = "decor_rebuild_batch"
	t.fresh_layout_v2 = true
	g = await t.fresh_game()
	t.fresh_layout_v2 = false
	for _f in 3:
		await t.process_frame
	var tv = g.wb.terrain
	t.check(tv != null and tv.ready_for_play, "large-world terrain ready")
	var req0: int = tv.rebuild_requests
	var n0: int = tv.rebuild_count
	# a burst like one camp piece's ring, twice over the same chunk
	var c: Vector2i = g.wb.world_to_cell(g.wb.castle_pos) + Vector2i(6, 6)
	var cells: Array = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			cells.append(c + Vector2i(dx, dy))
	for cc in cells:
		tv._removed_large.erase(cc)
		tv._removed_small.erase(cc)
	var chunks := {}
	for cc in cells:
		g.wb.clear_decor(cc)
		chunks[Vector2i(floori(cc.x / float(tv.CHUNK)), floori(cc.y / float(tv.CHUNK)))] = true
	t.check(tv.rebuild_requests - req0 == 9, "nine removals requested", str(tv.rebuild_requests - req0))
	t.check(tv.rebuild_count == n0, "no synchronous rebuild inside the burst")
	tv.flush_rebuilds()
	t.check(tv.rebuild_count - n0 == chunks.size(), "each touched chunk rebuilt exactly once (%d)" % chunks.size(),
		str(tv.rebuild_count - n0))
	t.check(tv._removed_large.has(c) and tv._removed_small.has(c), "cells cleared")
	await t.process_frame
	t.check(tv.rebuild_count - n0 == chunks.size(), "the deferred flush finds nothing left")
	print("DECOR_REBUILD boot: requests=%d rebuilds=%d" % [req0, n0])
	t.finish()
