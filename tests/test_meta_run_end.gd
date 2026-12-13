extends RefCounted
## F5 (user 2026-11-20): run end → summary panel (map/wave, hrp this run by source, camp bosses) → Main menu / New
## Run / Play again (same seed, new run id). EN/TR parity of every meta key. No screen dimming.

const Account := preload("res://scripts/meta/account.gd")
const RaritySlot := preload("res://ui/rarity_slot.gd")
const KEYS := ["mm_continue", "mm_new_run", "mm_account", "mm_grace", "mm_quit", "mm_main_menu", "hrp_short", "hrp_gained",
	"hrp_card", "structure_reward_hrp", "acc_balance", "acc_earned", "acc_spent", "acc_spec", "acc_buy_spec", "acc_grace",
	"acc_profiles", "acc_new_profile", "acc_select", "acc_selected", "acc_delete", "acc_stats", "acc_ledger",
	"grace_unlock", "grace_eff_family", "grace_eff_body", "grace_eff_rune_grade", "grace_eff_body_grade",
	"grace_eff_graft_depth", "grace_eff_body_rarity", "grace_eff_artifacts", "grace_eff_artifact_slots",
	"grace_eff_artifact_rarity", "grace_eff_rune_research", "grace_eff_merchant_relic_dealer", "grade_locked",
	"run_end_structures", "run_end_replay", "stat_new_families_used_in_combat", "stat_families_used_in_combat",
	"stat_bodies_used_in_combat", "stat_cross_family_crafts", "stat_maps_completed", "castle_fell", "campaign_plaque", "ledger_camp_boss", "stat_camp_bosses_defeated"]


func run(g, t) -> void:
	t.context = "meta_run_end"
	for lang in ["tr", "en"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/%s.json" % lang))
		var ui: Dictionary = d.get("ui", d)
		var missing: Array = KEYS.filter(func(k): return not ui.has(k) and not _has(d, k))
		t.check(missing.is_empty(), "%s locale has every meta key %s" % [lang, str(missing)])
	Account._shared = Account.memory()
	t.fresh_meta_rewards = true
	var game = await t.fresh_game()
	var first_run: String = str(game.campaign.run.run_id)
	game.meta.on_camp_boss(0)                 # first boss: guaranteed hrp
	var sum: Dictionary = game.meta.run_summary()
	t.check(int(sum.hrp) == 1 and int(sum.hrp_boss) == 1 and int(sum.bosses) == 1, "the run summary reads this run's claims (%s)" % str(sum))
	game.castle_hp = 1
	game.wave_state = "fighting"
	game.hud._last_wave_state = "fighting"
	game.wave_state = "lost"
	game.hud._update_live(0.016)
	await t.process_frame
	await t.process_frame
	var re = game.hud.run_end
	t.check(re != null and re.visible and re.shown, "the run-end panel opens when the castle falls")
	var clean_rarity_slots: Array = re.find_children("*", "Control", true, false).filter(func(n): return n.get_script() == RaritySlot)
	t.check(clean_rarity_slots.size() >= 2, "run-end KRP and defeated-camp icons use clean rarity slots")
	var badge_frames: Array = re.find_children("CampBadgeFrame", "Control", true, false)
	t.check(badge_frames.size() >= 3 and badge_frames.all(func(n): return n.size == Vector2(72, 72)), "defeated and unbeaten camp badges use the correctly sized clean frame")
	t.check(badge_frames.any(func(n): return n.dim), "unbeaten camp badge frames are visibly dimmed without a baked lock glyph")
	var camp_inspector := FileAccess.get_file_as_string("res://ui/camp_inspector.gd")
	t.check(camp_inspector.contains('bg = RaritySlot.new()') and not camp_inspector.contains('"rune/slot__enemy-portrait__boss"'), "camp boss portrait uses a clean rarity frame behind its model")
	var end_source := FileAccess.get_file_as_string("res://ui/run_end.gd")
	t.check(end_source.contains('mbg.size = Vector2(112, 112)') and end_source.contains('mbg.position = Vector2.ZERO'), "run-end KRP frame matches its 112px logical face")
	var r: Rect2 = Rect2(re.panel.position, re.panel.size)
	t.check(Rect2(Vector2.ZERO, re.size).encloses(r) and r.size.x >= 400, "the run-end panel sits inside the screen (%s in %s)" % [str(r), str(re.size)])
	# Decision 13 (B): run-end uses the common in-frame title geometry (12 px inside the panel top).
	var run_end_banner = re._banner_holder.get_child(0) if re._banner_holder.get_child_count() > 0 else null
	t.check(run_end_banner != null and run_end_banner.get_global_rect().position.y - re.panel.get_global_rect().position.y >= 11.5, "run-end title sits in-frame with 12px clearance")
	t.check(re.mouse_filter == Control.MOUSE_FILTER_IGNORE and not re.get_children().any(func(c): return c is ColorRect), "no dimming layer behind the run-end panel")
	var buttons: Array = []
	_collect(re.panel, buttons)
	t.check(buttons.size() == 3, "Main menu / New Run / Play again")
	# Play again = same seed, new run id (fresh claims)
	var seed: int = int(game.campaign.run.seed)
	game.replay_seed = seed
	game.menu_new_run = true
	var again = await t.fresh_game()
	t.check(int(again.seed_value) == seed and str(again.campaign.run.run_id) != first_run, "Play again keeps the seed and starts a new run id")
	t.check(again.replay_seed == -1, "the replay seed is used once")
	t.fresh_meta_rewards = false
	Account.reset_shared()
	t.finish()


func _has(d: Dictionary, k: String) -> bool:
	for v in d.values():
		if v is Dictionary and v.has(k): return true
	return false


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button: out.append(c)
		_collect(c, out)
