# Trail: RuneCraft run flow v3 audit
session `ses_d9fd37f99ffeKtWSSKHE5yE1ZP`, about 36.3 M tokens read; no report was written.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303
- READ `game/docs/CODEMAP.md` lines 304-503
- READ `game/scripts/run_v3.gd` lines 1-422
- READ `game/data/run_v3.json` lines 1-378
- READ `game/TODO.md` lines 1-152
- GREP `{"pattern": "Koşu v3|Koşu V3|KOŞU V3", "path": "game/docs/DECISIONS.md"}`

```
Found 5 matches
game/docs/DECISIONS.md:
  Line 3002: ## Koşu v3 (kullanıcı, 6–7 Ara 2026; Claude tasarımı)

  Line 3019: ### Koşu v3 — çift dalga kuralı (Claude, 8 Ara 2026)

  Line 3025: ### Koşu v3 — İnanç ağacı v2 ve HUD (Claude, 8 Ara 2026)

  Line 3034: ### Koşu v3 — 9 Ara oyun testi kararları (Claude, 9 Ara 2026)

  Line 3050: ### Koşu v3 — 9 Ara oyun testi 2. tur kararları (Claude, 9 Ara 2026)
```
- GREP `{"pattern": "^## |^# ", "path": "game/docs/DECISIONS.md", "limit": 200}`

```
Found 50 matches
game/docs/DECISIONS.md:
  Line 1: # RuneCraft — current decisions (authoritative)

  Line 20: ## Decisions

  Line 64: ## Mechanics v3 — event timing and mini payload delivery (2026-11-02)

  Line 75: ## Implemented economy v2 (2026-11-02)

  Line 160: ## Measurements after the UI revision (Codex c1, commit 5065a12, before rule 10)

  Line 167: ## Known open design questions

  Line 187: ## Crafting v3 — tek seçilmiş donör yeteneği (2026-11-02)

  Line 221: ## Tüccarlar, paketler ve kule gövdeleri — 2026-11-02 kararı, 2026-11-03 uygulaması

  Line 253: ## Ayrı kule/pasif cephaneliği, UI inşa modu yok — 2026-11-03

  Line 289: ## Oyun testi QoL — AF1, AF3–AF10 (2026-11-03, görev kopyası)

  Line 344: ## UI v8 — onaylı Penpot HUD uygulaması (2026-11-03)

  Line 364: ## UI v8 — son kullanıcı düzeltmesi: eski yuvarlak tezgâh (2026-11-03)

  Line 394: ## Oyun testi düzeltmesi — Yayılım yayılmaları da artırır (2026-11-03)

  Line 522: ## AM8 — Kaleye katılan tüccarlar ve ayrı havuzlar (2026-11-04, c2 görev kopyası)

… (71 more lines)
```
- READ `game/docs/DECISIONS.md` lines 3002-3116
- GREP `{"pattern": "RunV3|run_v3|new_runs_v3|_run_v3|run3", "path": "game/scripts", "limit": 300}`

```
Found 194 matches
game/scripts/world_builder.gd:
  Line 11: const RunV3 := preload("res://scripts/run_v3.gd")

  Line 279: 	if bid != RunV3.default_biome():

  Line 360: 		return RunV3.normalize_biome(str(v3.biome))

  Line 361: 	return RunV3.default_biome()

  Line 368: 	var prefix := str(RunV3.biome_def(biome_id).get("tiles_prefix", "tiles/"))

  Line 378: 	var prefix := str(RunV3.biome_def(biome_id).get("props_prefix", "props/"))

  Line 397: 		var hex := str(RunV3.biome_def(biome_id).get("shader", {}).get("skirt_color", "#8A5E36"))


game/scripts/v3_terrain.gd:
  Line 2: ## Run v3 terrain and map elements in combat (İP 4; docs/design/run_v3/MAPS.md §2-3). Pure bonuses, never locks.

  Line 81: 		night = preload("res://scripts/run_v3.gd").seal_value(game.campaign.run.v3.get("seal_mods", []), "range_add", 0.0)   # "Gece" seal


game/scripts/combat.gd:
  Line 636: 				if V3Artifacts.RunV3.active(game):            # run v3 artifacts keyed on target state / tower position


game/scripts/castle_court.gd:
  Line 21: const RunV3 := preload("res://scripts/run_v3.gd")

… (409 more lines)
```
- READ `game/scripts/game.gd` lines 1-560
- READ `game/scripts/game.gd` lines 1080-1699
- READ `game/scripts/game.gd` lines 1700-2259
- READ `game/scripts/enemy_camps.gd` lines 1-651
- READ `game/scripts/world/strip_net.gd` lines 1-89
- READ `game/scripts/world/campaign.gd` lines 1-90
- GREP `{"path": "game/scripts/game.gd", "pattern": "manual_start|countdown|v3_double|can_double|start_double"}`

```
Found 34 matches
game/scripts/game.gd:
  Line 105: var countdown := 20.0

  Line 895: ## D2: waves start only on the player's command (no countdown, no early-call bonus).

  Line 896: func manual_start() -> bool:

  Line 897: 	return is_tutorial() or bool(spec.waves.get("manual_start", false))

  Line 981: 	# Passive income (old loop only, D6): preparation income ends with the countdown, early calls pay its unused part.

  Line 983: 		mana += effective_mana_regen() * (minf(dt, maxf(0.0, countdown)) if wave_state == "build" else dt)

  Line 1135: 			if manual_start():

  Line 1137: 			countdown -= dt

  Line 1138: 			if countdown > 0.0 and countdown <= 3.0 and ceili(countdown) != ceili(countdown + dt):

  Line 1139: 				audio.play("wave.countdown_tick")

  Line 1140: 			if countdown <= 0.0:

  Line 1162: 				countdown = 15.0 * structures.modifier("countdown")

  Line 1272: 	var waves_done: Array = [wave - 1, wave] if v3_double else [wave]

  Line 1280: 	reward *= v3_double_mult()

… (39 more lines)
```
- GREP `{"path": "game/docs/design", "pattern": "çift dalga|Çift dalga|double wave|W1\\+W2|countdown|geri sayım"}`

```
Found 17 matches
game/docs/design/MERCHANTS_V2.md:
  Line 93: | dry_spring | short_fuse | mana_regen ×0.8 → countdown ×0.75 |

  Line 94: | short_fuse | dry_spring | countdown ×0.75 → mana_regen ×0.8 |


game/docs/design/TUTORIAL_V1.md:
  Line 108: hint "Not yet — follow the marked step" as a toast and does nothing). The wave countdown does not run during


game/docs/design/CURSES_V1.md:
  Line 26: | short_fuse (new) | Short Fuse / Kısa Fitil | Build countdown ×0.75 | countdown ×0.75 |

  Line 32: `merchant_stock`), applied at the one place each quantity is computed (mana regen, countdown start, camp boss reward,


game/docs/design/RUN_V3_MASTER_PLAN.md:
  Line 181: - **Çift dalga:** + % 25 ödül; boss W6'da kapalı.

  Line 361: | "Yeni düşman" mührü + çift dalga düğmesi | Dalga plaketi yanında |

  Line 406: | 3 | Yönetmen v3: takvim, kademe, tanıtım, açılış, elit, çift dalga, kaçış | Claude | `wave_director.gd`, `enemy_camps.gd`, `data/bestiary_v1.json` | Takvim ve tanıtım testleri + Python |


game/docs/design/REWORK_PLAN_2026-12-06.md:
  Line 332: **Çift dalga:** hazırlıkta "sonraki iki dalgayı birlikte gönder, ödül +%X". Bugünkü erken çağrı Model A'da hep 0

  Line 343: 3. **Harita ve koşu yapısı** (§8 kararına göre): Kademe, Mühür, düşman tanıtımı, tohumlu açılış, çift dalga.

… (19 more lines)
```
- READ `game/docs/design/RUN_V3_MASTER_PLAN.md` lines 1-471
- READ `game/docs/design/run_v3/BALANCE.md` lines 1-267
- GREP `{"path": "game/scripts/save_system.gd", "pattern": "v3|carry|map_index|run_v3|autosave|save_between|serialize|restore"}`

```
Found 63 matches
game/scripts/save_system.gd:
  Line 10: ## point — no wave can be skipped or replayed for extra resources. `serialize()` itself works at any time: during

  Line 17: ## Format version 8 adds run seed, map index and the empty artifact carry hook.

  Line 36: func serialize() -> Dictionary:

  Line 40: 		# migrate_bodies_v12 and live towers hold none (VN3-2b; the loader also restores the field for old blobs).

  Line 51: 		"run": _run_blob(), "artifacts": game.artifacts.serialize(), "structure_run": game.structure_run.duplicate(true),

  Line 57: 		"economy": game.economy.serialize(), "next_tid": game.next_tid, "chosen_class": game.chosen_class,

  Line 59: 		"merchants": game.merchants.serialize(),

  Line 60: 		"unlocks": game.unlocks.serialize() if game.unlocks != null else {},

  Line 61: 		"damage": game.damage_ledger.serialize(),

  Line 62: 		"camps": game.camps.serialize(game.wave - 1 if mid_wave else game.wave),

  Line 63: 		"world": game.world_rt.serialize() if game.world_rt != null else {"kind": "classic"}}

  Line 103: 	var index := int(d.run.map_index) if int(d.version) >= 8 else 1

  Line 104: 	return int(d.seed) == game.seed_value and index == int(game.campaign.run.map_index) \

  Line 109: static func restore_run(d: Dictionary, previous_mana: float, previous_stones: int) -> Dictionary:

… (97 more lines)
```
- READ `game/scripts/save_system.gd` lines 1-200
- READ `game/scripts/save_system.gd` lines 590-709
- READ `game/scripts/save_system.gd` lines 200-379
- READ `game/scripts/save_codec.gd` lines 60-239
- READ `game/scripts/world/world_gen.gd` lines 1-120
- GREP `{"path": "game/scripts/world/strip_gen.gd", "pattern": "two_entries|boss|kind|camps|arches|K2|seal_mods|elements_open|no_terrain"}`

```
Found 53 matches
game/scripts/world/strip_gen.gd:
  Line 43: 	var kind := str(v3_req.get("kind", "normal")).to_lower()

  Line 44: 	if kind != "boss":

  Line 45: 		kind = "normal"

  Line 52: 	var strip_cfg: Dictionary = cfg.strips[kind]

  Line 60: 	rng.seed = hash([seed_value, idx, kind, template, "run_v3_strip"])

  Line 62: 	var seal_mods: Array = v3_req.get("seal_mods", []) if v3_req.get("seal_mods") is Array else []

  Line 63: 	var two_entries: bool = kind == "boss" and _has_seal(seal_mods, "two_entries")

  Line 64: 	var req_camps: Array = v3_req.get("camps", []) if v3_req.get("camps") is Array else []

  Line 65: 	var boss_two_camps: bool = kind == "boss" and req_camps.size() >= 2

  Line 66: 	var no_terrain: bool = _has_seal(seal_mods, "no_terrain")

  Line 73: 	# B2 save compatibility: legacy boss saves without `v3_map.camps` keep the 1-camp boss topology (`_build_boss_topology`);

  Line 74: 	# new v3 boss runs pass `camps: ["camp", "fortress"]` and get the two-camp boss layout.

  Line 76: 	if kind == "boss":

  Line 77: 		if two_entries:

… (77 more lines)
```
- GREP `{"path": "game/scripts/save_codec.gd", "pattern": "_director_camps|func _check_map|v3|run_v3|boss_two|twelve"}`

```
Found 8 matches
game/scripts/save_codec.gd:
  Line 98: 		# run v3 strip maps run the roads director too, so their camp boss keys look like roads_v1 ones

  Line 99: 		var roads_v1: bool = modifiers is Dictionary and (modifiers.get("roads_v1", false) == true or modifiers.get("run_v3", false) == true)

  Line 142: 		var v3_save: bool = d.get("run", {}).get("modifiers", {}).get("run_v3", false) == true

  Line 143: 		if roads_save and (director_save or d.camps.has("states")) and not _director_camps(d.camps, v3_save): return "damaged director camps"

  Line 582: ## Run v3 strip maps (docs/design/RUN_V3_MASTER_PLAN.md) hold 1-2 camps and a boss camp attacks 6 times.

  Line 583: static func _director_camps(blob: Dictionary, v3 := false) -> bool:

  Line 586: 	var camp_range := range(1, 3) if v3 else range(7, 11)

  Line 587: 	var max_attacks := 6 if v3 else 5
```
- READ `game/scripts/save_codec.gd` lines 570-649
- READ `game/scripts/structures.gd` lines 190-409
- READ `game/ui/run_end.gd` lines 1-353
- GREP `{"path": "game", "pattern": "run_end\\.show_end|show_end\\(", "include": "*.gd"}`

```
Found 5 matches
game/tools/ui_baseline/capture.gd:
  Line 829: 	hud.run_end.show_end(true)


game/scripts/game.gd:
  Line 1312: 		if hud != null: hud.run_end.show_end(true)

  Line 1319: 		if hud != null and hud.get("run_end") != null: hud.run_end.show_end(true)


game/ui/run_end.gd:
  Line 57: func show_end(victory := false) -> void:


game/ui/hud.gd:
  Line 872: 			if run_end != null: run_end.show_end()
```
- READ `game/ui/hud.gd` lines 830-909
- GREP `{"include": "*.gd", "path": "game", "pattern": "settle_run|end_run\\(|run_record|write_run_record"}`

```
Found 23 matches
game/scripts/save_system.gd:
  Line 240: func write_run_record(path := "") -> bool:

  Line 251: 	blob["record"] = {"kind": "run_record", "lost_wave": game.wave, "map_index": int(game.campaign.run.map_index),


game/scripts/map_gen.gd:
  Line 732: 		_append_run(path, Vector2i.RIGHT, steps)

  Line 746: 		_append_run(path, Vector2i(0, signi(delta)), absi(delta))

  Line 761: 					_append_run(path, Vector2i.RIGHT, steps)

  Line 772: 					_append_run(path, Vector2i(0, direction), vertical_steps)

  Line 778: static func _append_run(path: Array[Vector2i], step: Vector2i, count: int) -> void:


game/tools/strategy_telemetry.gd:
  Line 571: 		settlement = g.settle_run("abandoned")


game/scripts/game.gd:
  Line 1123: 		saves.write_run_record()        # user 2026-11-19: a lost run stays inspectable (user://runecraft_last_run.json)

  Line 1126: 		settle_run("lost")

  Line 2129: func settle_run(reason: String) -> Dictionary:

… (35 more lines)
```
- READ `game/scripts/game.gd` lines 2980-3099
- READ `game/scripts/meta/progression.gd` lines 1-168
- READ `game/scripts/meta/meta_rewards.gd` lines 40-159
- GREP `{"path": "game/ui/meta_menu.gd", "pattern": "settle|active_run|begin_run|pending_load|start_new_run"}`

```
Found 9 matches
game/ui/meta_menu.gd:
  Line 104: ## Set by the tutorial's run-end "New run": go through _start(false) so a saved normal run is settled as replaced.

  Line 105: static var start_new_run_on_ready := false

  Line 112: 	if start_new_run_on_ready:

  Line 113: 		start_new_run_on_ready = false

  Line 436: ## Without a playable one it returns the manual save, so "New run" still settles it.

  Line 544: ## continued — its kills were settled for good (progression runs[run_id].final) or the save itself says it is over.

  Line 564: 		game_script.pending_load = preload("res://scripts/save_system.gd").ints(d)

  Line 568: 			preload("res://scripts/meta/progression.gd").settle_saved_blob(account, old, "replaced")

  Line 1401: 		if GameScript.pending_load != null and saved is Dictionary:
```
- READ `game/ui/meta_menu.gd` lines 420-599
- READ `game/scripts/meta/meta_rewards.gd` lines 159-256
- GREP `{"path": "game/scripts/game.gd", "pattern": "carry|map_index|start_tier_chosen|seal_pick|seal_offers"}`

```
Found 47 matches
game/scripts/game.gd:
  Line 378: 		campaign.run.modifiers["v3_map"] = v3_map_modifier(int(campaign.run.map_index))

  Line 412: 	if RunV3.active(self) and loaded == null: merchants.v3_on_map_start(int(campaign.run.map_index))   # run v3 bazaar (İP 5)

  Line 446: 		else: events.schedule(str(RunV3.map_info(int(campaign.run.map_index)).kind), int(campaign.run.map_index), campaign.map_seed())

  Line 493: 		var m_idx := int(campaign.run.map_index) if campaign != null else 1

  Line 1184: 					notify_key("campaign_won", T.t("campaign_won", {"n": campaign.run.map_index}))

  Line 1185: 					runlog.add("map_end", {"result": "won", "map": int(campaign.run.map_index)})

  Line 1199: 	# Hand-authored tool queues carry no release plan.

  Line 1301: 		runlog.add("map_end", {"result": "won", "map": int(campaign.run.map_index)})

  Line 1315: 	if RunV3.active(self) and int(campaign.run.map_index) >= RunV3.map_count():

  Line 1317: 		runlog.add("run_end", {"result": "won", "map": int(campaign.run.map_index)})

  Line 1322: 	if RunV3.active(self) and str(v3_state().get("seal_chosen_for", "")) != str(int(campaign.run.map_index) + 1):

  Line 1326: 	notify_key("campaign_won", T.t("campaign_won", {"n": campaign.run.map_index}))

  Line 1339: 		if int(campaign.run.map_index) == 2 and account != null:

  Line 1345: 	campaign.run.carry = {"mana": mana, "stones": stones, "artifacts": artifacts.ids()}

… (65 more lines)
```
- GREP `{"include": "*.gd", "path": "game/scripts", "pattern": "\\.carry|carry\\[|carry\\.get"}`

```
Found 17 matches
game/scripts/tower.gd:
  Line 621: 	return SummonRuntime.carry(t, dt)


game/scripts/minis.gd:
  Line 192: 	return SummonRuntime.carry(t, dt)


game/scripts/game.gd:
  Line 1345: 	campaign.run.carry = {"mana": mana, "stones": stones, "artifacts": artifacts.ids()}


game/scripts/combat_routes.gd:
  Line 328: 			c["route_carry_base_power"] = float(s.carry_base_power) * pm

  Line 330: 			deliver(cb, s.op, s.carry, s.op.slots.get("pass", []), e, c)

  Line 379: 			c.route_payload = f.carry

  Line 387: 			var carry: Array = f.carry


game/scripts/save_codec.gd:
  Line 101: 		if not d.get("run") is Dictionary or not d.run.get("carry") is Dictionary or d.run.carry.get("artifacts") != d.artifacts.ids: return "artifact carry mismatch"

  Line 109: 		if v < 10 and not d.run.carry.artifacts.is_empty(): return "legacy artifact carry"


game/scripts/combat_geometry.gd:
… (21 more lines)
```
- GREP `{"include": "*.gd", "path": "game", "pattern": "seal_chosen_for|seal_pick"}`

```
Found 7 matches
game/scripts/structures.gd:
  Line 915: 		game.v3_state()["seal_pick"] = index

  Line 916: 		game.v3_state()["seal_chosen_for"] = str(int(game.campaign.run.map_index) + 1)


game/scripts/game.gd:
  Line 1322: 	if RunV3.active(self) and str(v3_state().get("seal_chosen_for", "")) != str(int(campaign.run.map_index) + 1):

  Line 1543: ## player's pick in v3_state().seal_pick; without a pick the plain seal is used.

  Line 1554: 	var i := clampi(int(v3_state().get("seal_pick", 0)), 0, offers.size() - 1)

  Line 1555: 	v3_state().erase("seal_pick")


game/tests/test_run_v3_flow.gd:
  Line 77: 	t.check(game.structures.choose(1) and int(game.v3_state().get("seal_pick", -1)) == 1, "choice stored for the transition", "")
```
- READ `game/scripts/structures.gd` lines 850-969
- READ `game/tests/test_run_v3_flow.gd` lines 1-103
- READ `game/scripts/world/wave_director.gd` lines 1-355
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "manual_start|countdown|wave_clear_mana|passive_mana"}`

```
Found 6 matches
game/data/rune_mechanics_v1.json:
  Line 595:   "passive_mana": false,

  Line 596:   "passive_mana_note": "Gameplay V2 D6 (2026-12-01): no mana from waiting; regen_per_s stays only for old tools that set passive_mana true.",

  Line 618:    "mana_note": "Gameplay V2 D6/D17 (2026-12-01): 80 + the 40 mana the first 20 s countdown used to pay (passive mana is off).",

  Line 639:   "wave_clear_mana": {

  Line 643:    "regen_note": "Gameplay V2 D6 provisional: with passive_mana off, each cleared wave also pays mana_regen_per_s x regen_equivalent_s (the regen a prep + fight used to earn). Re-tuned from the baseline measurement (docs/gameplay_v2/SIMULATION_RESULTS.md)."

  Line 5370:   "manual_start": true,
```
- READ `game/scripts/game.gd` lines 880-959
- GREP `{"include": "*.gd", "path": "game", "pattern": "seal_mult|bazaar_closed|seal_mods|seal_value|seal_has"}`

```
Found 47 matches
game/scripts/v3_terrain.gd:
  Line 81: 		night = preload("res://scripts/run_v3.gd").seal_value(game.campaign.run.v3.get("seal_mods", []), "range_add", 0.0)   # "Gece" seal


game/scripts/v3_artifacts.gd:
  Line 162: 		base = RunV3.seal_value(game.campaign.run.v3.get("seal_mods", []), "castle_hp", base)


game/ui/structure_decision.gd:
  Line 1056: 		"shop", "bazaar_closed": tex = Kit.icon_tight("ui", "scales", tint, 1)


game/scripts/run_v3.gd:
  Line 265: static func faith_of(kind: String, k: int, seal_mult: float = 1.0) -> float:

  Line 266: 	return float(cfg().bestiary.faith.get(kind, 1.0)) * faith_mult(k) * seal_mult

  Line 323: static func seal_value(mods: Array, key: String, fallback: float) -> float:

  Line 330: static func seal_has(mods: Array, id: String) -> bool:

  Line 358: 		if kind in allowed or (seal_has(mods, "fast_swarm") and str(kind) == "fast"):


game/ui/meta_backdrop.gd:
  Line 132: 			"seal_mods": [],


game/ui/keyword_text.gd:
… (89 more lines)
```
- GREP `{"path": "game", "pattern": "bazaar_closed", "limit": 100}`

```
Found 9 matches
game/ui/structure_decision.gd:
  Line 1056: 		"shop", "bazaar_closed": tex = Kit.icon_tight("ui", "scales", tint, 1)


game/ui/keyword_text.gd:
  Line 151: 	"seal_bazaar_closed": {


game/tests/test_playtest_1209_ui.gd:
  Line 63: 	for kid in ["tier", "seal_fast_swarm", "seal_shield_escort", "seal_double_champion", "seal_no_terrain", "seal_night", "seal_bazaar_closed", "seal_castle15", "faith"]:


game/scripts/locale/tr.json:
  Line 3180:     "v3_seal_bazaar_closed": "Kapalı Çarşı",

  Line 3731:     "v3_seal_desc_bazaar_closed": "Kapalı Çarşı: kale tezgâhı ve gezgin tüccar kapalı.",


game/scripts/locale/en.json:
  Line 3180:     "v3_seal_bazaar_closed": "Closed Bazaar",

  Line 3731:     "v3_seal_desc_bazaar_closed": "Closed Bazaar: castle stall and travelling merchants are closed.",


game/data/run_v3.json:
  Line 365:       "bazaar_closed": {

  Line 367:         "flag": "bazaar_closed"
```
- READ `game/scripts/v3_terrain.gd` lines 1-137
- GREP `{"include": "*.gd", "path": "game", "pattern": "V3Terrain\\.range_add|V3Terrain\\.speed_mult|V3Terrain\\.power_mult|V3Terrain\\.stone_mult"}`

```
Found 10 matches
game/scripts/tower.gd:
  Line 295: 	r += V3Terrain.range_add(game, self)           # run v3: rock ridge

  Line 460: 	ramp *= V3Terrain.speed_mult(game, self)       # run v3: forest edge

  Line 477: 	var spec := SpecTowers.power(game, self) * _mod("rune_power") * V3Terrain.power_mult(game, self)   # F7 UT15/22/23; ST3; v3 rune spring


game/scripts/game.gd:
  Line 2441: 	var cost := roundi(float(tower_cost()) * V3Terrain.stone_mult(self, c))   # run v3: old foundation

  Line 3532: 				var fmult := V3Terrain.stone_mult(self, c)   # run v3: an old foundation returns half the body's stones


game/tests/test_v3_terrain.gd:
  Line 18: 	t.check(V3Terrain.data(game).is_empty() and V3Terrain.power_mult(game, tower) == 1.0, "no v3 data: neutral", "")

  Line 28: 	t.check(V3Terrain.stone_mult(game, c + Vector2i(5, 5)) == 0.5 and V3Terrain.stone_mult(game, c) == 1.0, "old foundation halves stones", "")


game/tests/test_v3_stats.gd:
  Line 210: 	var hr0: float = V3Terrain.range_add(g, tw)

  Line 212: 	var hr1: float = V3Terrain.range_add(g, tw)

  Line 919: 	var h_rng: float = V3Terrain.range_add(g, tw)
```
- READ `game/scripts/game.gd` lines 3079-3228
- GREP `{"include": "*.gd", "path": "game", "pattern": "\\.armies\\(|armies\\("}`

```
Found 30 matches
game/scripts/game.gd:
  Line 1888: 		var armies: Dictionary = camps.armies(n)


game/scripts/enemy_camps.gd:
  Line 158: func armies(n: int) -> Dictionary:

  Line 166: 		wave_armies[n] = _v3_armies(n, ids, virtual)

  Line 199: 		var row: Dictionary = armies(wn)[id]

  Line 224: func _v3_armies(n: int, ids: Array, virtual: Array) -> Dictionary:

  Line 592: 		armies(completed + 1)


game/tests/test_enemies_v3_director.gd:
  Line 85: 		var reserve: Dictionary = g.camps.armies(next_wave).duplicate(true)

  Line 91: 		t.check(JSON.parse_string(JSON.stringify(g.camps.armies(next_wave))) == JSON.parse_string(JSON.stringify(reserve)), "cached army survives JSON save roundtrip unchanged after composition changes")


game/tests/test_run_v3_live.gd:
  Line 36: 		var army: Dictionary = live.camps.armies(1)

  Line 79: 			var a1: Dictionary = live.camps.armies(1)

  Line 80: 			var a2: Dictionary = live.camps.armies(2)

… (39 more lines)
```
- GREP `{"include": "*.gd", "path": "game/scripts", "pattern": "retries"}`

```
Found 19 matches
game/scripts/world/wave_director.gd:
  Line 78: 	var retries: Array[Dictionary] = []

  Line 100: 			"score": urgency, "repeat": repeat, "tie": hash([seed, w, c.id]), "retry": int(c.retries) > 0}

  Line 101: 		(retries if row.retry else candidates).append(row)

  Line 106: 	var open_retries := retries.filter(func(row): return not _blocked_by_front(camps, int(row.id)))

  Line 107: 	if not open_cands.is_empty() or not open_retries.is_empty():

  Line 109: 		retries.assign(open_retries)

  Line 112: 	for retry: Dictionary in retries: normal_demand[retry.road] -= 1

  Line 118: 	var slots := _slot_target(seed, w, horizon, remaining - retries.size(), rules)

  Line 120: 	# Construct the wave that would have run after a champion death, then let retries displace it.

  Line 135: 	for retry: Dictionary in retries:


game/scripts/save_codec.gd:
  Line 508: 		"states": {"*": {"attacks_left": "int", "retries": "int"}}, "recent": {"*": {"*": "int"}},

  Line 590: 		if not state is Dictionary or not _integer(state.get("attacks_left"), 0) or not _integer(state.get("retries"), 0): return false

  Line 591: 		if state.attacks_left > max_attacks or state.retries > 1 or not state.get("seen_kinds") is Array: return false

… (17 more lines)
```
- GREP `{"path": "game/scripts/keybinds.gd", "pattern": "save|quick"}`

```
No matches found
```
- GREP `{"include": "*.gd", "path": "game/ui", "pattern": "save_game\\(|Save"}`

```
Found 5 matches
game/ui/hud_pages.gd:
  Line 18: const SaveSystem := preload("res://scripts/save_system.gd")

  Line 98: 	# 6 Dec overhaul: resume first, paired actions on one line (Save · Load, Main menu · Quit), the two exits ask once

  Line 111: 	hud.save_btn = _key(T.t("save_game"), "secondary", 44, func(): hud.game.save_game())

  Line 179: 	var entries: Array[Dictionary] = SaveSystem.autosave_entries()


game/ui/dev_lab.gd:
  Line 321: 	dg.add_child(_row([_btn(TXT.export_json, func(): _notify("Saved " + telemetry.export_json(game))), _btn(TXT.export_csv, func(): _notify("Saved " + telemetry.export_csv(game)))]))
```
- GREP `{"include": "*.gd", "path": "game/scripts", "pattern": "record|furthest|best_map|rekor|max_map"}`

```
Found 100 matches
game/scripts/enemy_camps.gd:
  Line 341: func record_spawn(id: int, kind: String) -> void:

  Line 363: func record_outcome(id: int, kind: String, leaked: bool, elite := false) -> void:

  Line 628: ## Stage B saves recorded only the number of cleared round-robin attacks.


game/scripts/enemy_auras.gd:
  Line 26: 				for record in buckets.get(Vector2i(x, z), []):

  Line 27: 					var ally = record.enemy

  Line 28: 					if ally != source and pos.distance_squared_to(record.pos) <= radius * radius + 1e-9:


game/scripts/vfx.gd:
  Line 117: func _release_fx(record: Dictionary) -> void:

  Line 118: 	var n = record.node

  Line 125: 	elif record.kind in ["sprite", "pop"] and n.get_parent() == self:

  Line 127: 		if _mesh_pool.sprite.size() + _mesh_pool.pop.size() < MAX_POOL: _mesh_pool[record.kind].append(n)

  Line 1854: 	# No timers or callbacks exist without records; retain the last ribbon clear.


game/scripts/unlocks.gd:
… (208 more lines)
```
- GREP `{"path": "game/scripts/enemy.gd", "pattern": "scaled_stats|map_index|map_value|map_mult"}`

```
Found 6 matches
game/scripts/enemy.gd:
  Line 342: static func scaled_stats(t: Dictionary, hp_base: float, spec: Dictionary = {}, wave: int = 1, map_index: int = 1) -> Dictionary:

  Line 349: 	var map_idx: int = maxi(0, map_index - 1)

  Line 373: func setup(id: int, type: String, hp_base: float, curve: Curve3D, spec: Dictionary = {}, wave: int = 1, map_index: int = 1, batch: EnemyBatch = null, appearance: Dictionary = {}) -> void:

  Line 378: 	var stats := scaled_stats(t, hp_base, spec, wave, map_index)

  Line 385: 		var current := scaled_stats(normal, hp_base, spec, wave, map_index)

  Line 388: 			_normal_first_hp_val = float(scaled_stats(normal, first_base, spec, 1, 1).hp)
```
- READ `game/scripts/enemy.gd` lines 330-409
- READ `game/scripts/world/strip_gen.gd` lines 1-140
- GREP `{"path": "game/scripts/world/strip_gen.gd", "pattern": "_resolve_template"}`

```
Found 2 matches
game/scripts/world/strip_gen.gd:
  Line 51: 	var template := _resolve_template(seed_value, idx, str(v3_req.get("template", "")), cfg)

  Line 395: static func _resolve_template(seed_value: int, map_index: int, requested: String, cfg: Dictionary) -> String:
```
- READ `game/scripts/world/strip_gen.gd` lines 388-437
- GREP `{"include": "*.gd", "path": "game", "pattern": "castle_max"}`

```
Found 87 matches
game/scripts/v3_artifacts.gd:
  Line 158: ## Run v3 castle max HP: Blood Oath (12) or seal override or run_v3 base (20) + v3_castle_max_hp.

  Line 159: static func castle_max_hp(game) -> int:

  Line 166: 	var bonus := int(bm.flat("v3_castle_max_hp")) if bm != null and bm.any("v3_castle_max_hp") else 0

  Line 240: 	game.castle_max = castle_max_hp(game)

  Line 241: 	game.castle_hp = game.castle_max

  Line 274: 				game.castle_max = castle_max_hp(game)

  Line 275: 				game.castle_hp = mini(game.castle_hp, game.castle_max)


game/scripts/save_system.gd:
  Line 562: 	game.castle_max = maxi(1, roundi(float(game.spec.economy.start.castle_hp) * game.structures.modifier("castle")) + (int(preload("res://scripts/artifacts.gd").data().artifacts.S04.params.castle_hp_add) if "S04" in decoded.artifacts.get("ids", []) else 0))

  Line 563: 	game.castle_hp = mini(game.castle_hp, game.castle_max)


game/tools/build_bench.gd:
  Line 188: 	g.castle_max = 99999


game/scripts/run_log.gd:
  Line 107: 		"castle_max": int(game.castle_max), "towers": towers,

… (191 more lines)
```
- READ `game/scripts/save_system.gd` lines 500-579
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"castle_hp\""}`

```
Found 1 matches
game/data/rune_mechanics_v1.json:
  Line 620:    "castle_hp": 20
```
- READ `game/scripts/v3_artifacts.gd` lines 150-219
- GREP `{"path": "game/scripts/events.gd", "pattern": "func from_blob|func to_blob|ledger|func on_map_end|func on_run_start"}`

```
Found 41 matches
game/scripts/events.gd:
  Line 4: ## Effects whose target systems do not exist yet are written to the run ledger at

  Line 5: ## `game.campaign.run["v3"]["ledger"]` for later systems to query via `ledger_mult` / `ledger_take`.

  Line 256: ## Save state: pending letters, seen/resolved events in this run, schedule state, RNG serials, and run ledger.

  Line 257: func to_blob() -> Dictionary:

  Line 271: 		"ledger": ledger().duplicate(true),

  Line 277: func from_blob(d: Dictionary) -> void:

  Line 301: 	var restored_ledger: Array = []

  Line 302: 	for raw in d.get("ledger", []):

  Line 311: 		restored_ledger.append(entry)

  Line 312: 	v3["ledger"] = restored_ledger

  Line 323: # ------------------------------------------------------------------ ledger API

  Line 325: func ledger() -> Array:

  Line 327: 	if not v3.get("ledger") is Array:

  Line 328: 		v3["ledger"] = []

… (53 more lines)
```
- READ `game/scripts/events.gd` lines 256-405
- GREP `{"include": "*.gd", "path": "game", "pattern": "run_won|tutorial_won|wave_state == \"lost\"|wave_state in \\["}`

```
Found 99 matches
game/scripts/save_system.gd:
  Line 49: 	var mid_wave: bool = game.wave_state in ["spawning", "fighting"]

  Line 265: 	if game.wave_state in ["spawning", "fighting", "resolve", "travel"]:

  Line 268: 	if game.wave_state == "lost":


game/tools/vn3/early_craft_probe.gd:
  Line 133: 	r["lost"] = game.wave_state == "lost"


game/tools/econ_bot.gd:
  Line 160: 	if game.wave_state == "lost" or (game.wave_state == "travel" and game.wave > rows.size()):

  Line 161: 		_snapshot(game.wave_state == "lost")

  Line 165: 		"start_mana":opening_wallet.mana,"start_stones":opening_wallet.stones,"start_hp":opening_wallet.hp,"lost_wave":game.wave if game.wave_state == "lost" else null,

  Line 173: 	print("BOT_RESULT investments=%d completed=%d lost=%s gross=%.2f spending=%.2f hp=%d" % [investments,rows.size() - (1 if game.wave_state == "lost" else 0),str(result.lost_wave),game.mana+spent+_exploration_spent()-float(opening_wallet.mana),spent,game.castle_hp])


game/tools/hitch_probe.gd:
  Line 79: 		if g.wave_state in ["build", "countdown"]:

  Line 81: 		if g.wave_state == "lost":


game/tools/craft_value_v2.gd:
… (235 more lines)
```
- GREP `{"path": "game/scripts/save_codec.gd", "pattern": "static func check_map"}`

```
Found 1 matches
game/scripts/save_codec.gd:
  Line 436: static func check_map(d: Dictionary, generated: Dictionary, structure_kinds: Dictionary) -> String:
```
- READ `game/scripts/save_codec.gd` lines 430-539
- GREP `{"path": "game/scripts/merchants.gd", "pattern": "traveling|serialize|restore|check_blob"}`

```
Found 63 matches
game/scripts/merchants.gd:
  Line 22: var traveling: Dictionary = {}

  Line 72: ## when present, uniform otherwise (traveling stock keeps its own table).

  Line 87: 	var cfg: Dictionary = Packs.data().traveling if travel else Packs.data().castle

  Line 118: 	var m: Dictionary = traveling.get(id, {}) if id != "castle" else {}

  Line 124: 	return Pools.definition("castle" if id == "castle" else str(traveling.get(id, {}).get("archetype", "castle")))

  Line 127: 	return str(traveling.get(id, {}).get("archetype", "")) == "artifact_keeper"

  Line 130: 	if not is_keeper(id) or bool(traveling[id].get("departed", false)): return false

  Line 131: 	traveling[id]["departed"] = true

  Line 135: 	var c: Array = traveling[id].cell

  Line 142: 	return bool(traveling.get(id, {}).get("joined", false))

  Line 151: 	if not traveling.has(id) or not active(id):

  Line 155: 	if traveling[id].get("v2") is Dictionary:           # V2: at most two merchants in the castle, one per kind

  Line 157: 		for k in traveling:

  Line 160: 				if str(traveling[k].get("v2", {}).get("type", "")) == str(traveling[id].v2.type):

… (97 more lines)
```
- GREP `{"path": "game/scripts/bazaar_v3.gd", "pattern": "traveling|merchants\\.|cell"}`

```
Found 1 matches
game/scripts/bazaar_v3.gd:
  Line 455: 	return maxf(0.1, _ledger_mult("traveling_merchant_price"))
```
- GREP `{"include": "*.gd", "path": "game/scripts", "pattern": "\\.traveling|traveling\\[|traveling\\."}`

```
Found 57 matches
game/scripts/merchants.gd:
  Line 87: 	var cfg: Dictionary = Packs.data().traveling if travel else Packs.data().castle

  Line 118: 	var m: Dictionary = traveling.get(id, {}) if id != "castle" else {}

  Line 124: 	return Pools.definition("castle" if id == "castle" else str(traveling.get(id, {}).get("archetype", "castle")))

  Line 127: 	return str(traveling.get(id, {}).get("archetype", "")) == "artifact_keeper"

  Line 130: 	if not is_keeper(id) or bool(traveling[id].get("departed", false)): return false

  Line 131: 	traveling[id]["departed"] = true

  Line 135: 	var c: Array = traveling[id].cell

  Line 142: 	return bool(traveling.get(id, {}).get("joined", false))

  Line 151: 	if not traveling.has(id) or not active(id):

  Line 155: 	if traveling[id].get("v2") is Dictionary:           # V2: at most two merchants in the castle, one per kind

  Line 160: 				if str(traveling[k].get("v2", {}).get("type", "")) == str(traveling[id].v2.type):

  Line 185: 	var m: Dictionary = traveling[id]

  Line 197: 	return maxi(0, int(traveling.get(id, {}).get("restock_wave", completed_wave())) - completed_wave())

  Line 200: 	var m: Dictionary = traveling[id]

… (93 more lines)
```
- READ `game/scripts/v3_artifacts.gd` lines 225-344
- GREP `{"path": "game/scripts/meta/account.gd", "pattern": "func save|_notification|NOTIFICATION|dirty|autosave"}`

```
Found 3 matches
game/scripts/meta/account.gd:
  Line 57: ## profiles, claims, stats), the run save, abandoned saves, autosaves and the last-run record. Settings, game logs and

  Line 73: 	var auto := DirAccess.open(root.path_join("autosave"))

  Line 261: func save() -> bool:
```
- READ `game/scripts/meta/account.gd` lines 220-309
- READ `game/tests/test_run_v3_live.gd` lines 1-96
- READ `game/scripts/events.gd` lines 675-724
- GREP `{"path": "game/data/events_v1.json", "pattern": "castle_max_hp_run|castle_hp"}`

```
Found 21 matches
game/data/events_v1.json:
  Line 205:               "type": "castle_hp",

  Line 319:               "type": "castle_hp",

  Line 348:               "type": "castle_max_hp_run",

  Line 361:               "type": "castle_hp",

  Line 884:               "type": "castle_hp",

  Line 898:               "type": "castle_hp",

  Line 907:           "type": "castle_hp",

  Line 1001:           "type": "castle_hp",

  Line 1149:             "castle_hp": 2

  Line 1193:               "type": "castle_hp",

  Line 1245:                   "type": "castle_hp",

  Line 1279:                   "type": "castle_hp",

  Line 1317:                   "type": "castle_hp",

  Line 1566:             "castle_hp": 3

… (13 more lines)
```
- GREP `{"path": "game/scripts/locale/en.json", "pattern": "v3_seal_reward|v3_seal_desc_|v3_seal_name"}`

```
Found 14 matches
game/scripts/locale/en.json:
  Line 3177:     "v3_seal_reward": "Reward +{n}%",

  Line 3718:     "v3_seal_name_t0": "Trial Seal",

  Line 3719:     "v3_seal_name_t1": "Hardened Seal",

  Line 3720:     "v3_seal_name_t2": "Doom Seal",

  Line 3724:     "v3_seal_reward_full": "Reward: +{n}% mana, stones and Faith",

  Line 3725:     "v3_seal_desc_hp30": "Enemies have 30% more HP.",

  Line 3726:     "v3_seal_desc_fast_swarm": "Fast Swarm: runners appear at 2× weight in opening waves.",

  Line 3727:     "v3_seal_desc_shield_escort": "Shielded Escort: 2 shielded soldiers beside each champion.",

  Line 3728:     "v3_seal_desc_double_champion": "Double Champion: 2 champions march from every camp.",

  Line 3729:     "v3_seal_desc_two_entries": "Two Entries: enemies attack along two separate roads.",

  Line 3730:     "v3_seal_desc_castle15": "Fragile Castle: the castle starts this map with 15 HP.",

  Line 3731:     "v3_seal_desc_bazaar_closed": "Closed Bazaar: castle stall and travelling merchants are closed.",

  Line 3732:     "v3_seal_desc_night": "Night: every tower loses 0.5 tile of range.",

  Line 3733:     "v3_seal_desc_no_terrain": "Barren Ground: the map has no high ground or water.",
```
- GREP `{"path": "game/scripts/v3_artifacts.gd", "pattern": "seal|reward"}`

```
Found 2 matches
game/scripts/v3_artifacts.gd:
  Line 158: ## Run v3 castle max HP: Blood Oath (12) or seal override or run_v3 base (20) + v3_castle_max_hp.

  Line 162: 		base = RunV3.seal_value(game.campaign.run.v3.get("seal_mods", []), "castle_hp", base)
```
- GREP `{"path": "game/ui/hud.gd", "pattern": "menu_button|open_menu|menu_open"}`

```
Found 32 matches
game/ui/hud.gd:
  Line 96: var menu_button: Button

  Line 102: var menu_open := false

  Line 488: 		open_menu()

  Line 949: 	if game == null or menu_open or root.get_viewport().gui_get_hovered_control() != null:

  Line 1025: 	if menu_open:

  Line 1065: 			open_menu()

  Line 1096: 	menu_button = Button.new()

  Line 1097: 	menu_button.tooltip_text = T.t("menu_open")

  Line 1098: 	menu_button.focus_mode = Control.FOCUS_NONE

  Line 1099: 	menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

  Line 1100: 	RU.attach_button_fx(menu_button)

  Line 1101: 	menu_button.pressed.connect(open_menu)

  Line 1103: 	preload("res://ui/hudv3_parts.gd").set_active(menu_button, false)

  Line 1104: 	menu_button.icon = Kit.icon_tight("ui", "menu", Tokens.color("color.bone.50"))

… (35 more lines)
```
- READ `game/ui/hud.gd` lines 1195-1256
- GREP `{"path": "game/docs/DECISIONS.md", "pattern": "Koşu sonu|koşu sonu|run end|Run-End|Run End"}`

```
Found 4 matches
game/docs/DECISIONS.md:
  Line 1462: - **Koşu sonu akışı (F5, 20 Kas):** kale düşünce ekranı karartmayan koşu sonu paneli açılır (harita/dalga, bu koşunun

  Line 2325:   emblem ezilmez); büyük ekranlar (koşu sonu, boss eser ödülü) 88 px.

  Line 2485:     (pack, artifact reward, run end, menu, damage report, craft graph, tower card, meta menu) is the v3 granite via

  Line 2859:   that died or leaked is skipped and stays unseen; any intro ends at once on run end / map travel / save load (queue
```
- GREP `{"path": "game/docs/design/run_v3", "pattern": "Koşu sonu|koşu sonu|run end|Run End|rekor"}`

```
Found 1 matches
game/docs/design/run_v3/BALANCE.md:
  Line 209: - Yeni rekor dalga + % 20. Kaybedilen koşu kazandığını korur.
```
- GREP `{"include": "*.gd", "path": "game", "pattern": "record_bonus|best_wave|best_map|new_record|record"}`

```
Found 100 matches
game/ui/camp_inspector.gd:
  Line 280: 		# F7 UP03: poison stacks per source tower (records are already per tower)


game/scripts/vfx.gd:
  Line 117: func _release_fx(record: Dictionary) -> void:

  Line 118: 	var n = record.node

  Line 125: 	elif record.kind in ["sprite", "pop"] and n.get_parent() == self:

  Line 127: 		if _mesh_pool.sprite.size() + _mesh_pool.pop.size() < MAX_POOL: _mesh_pool[record.kind].append(n)

  Line 1854: 	# No timers or callbacks exist without records; retain the last ribbon clear.


game/scripts/unlocks.gd:
  Line 35: ## Grace nodes behind this snapshot (for the run record / UI); empty for start / legacy snapshots.


game/scripts/tower.gd:
  Line 267: ## Supporter mode switch (the player's only targeting choice). Old support records clear on the next refresh.


game/tools/army_hits_probe.gd:
  Line 217: 		"blood_cap_note": "Rupture consumes intensity immediately; threshold counters also record caps that sampling cannot see.",


game/tools/crafter_policy_probe.gd:
… (222 more lines)
```
- GREP `{"include": "*.gd", "path": "game", "pattern": "record_bonus"}`

```
No matches found
```
- GREP `{"path": "game/ui/hud_status.gd", "pattern": "update_director_fronts|front"}`

```
Found 19 matches
game/ui/hud_status.gd:
  Line 39: var front_chips: Control

  Line 42: var _front_map := -1

  Line 193: 	front_chips = Control.new()

  Line 194: 	front_chips.name = "WaveFrontChips"

  Line 195: 	front_chips.position = Vector2(414, 24)

  Line 196: 	front_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 197: 	wave_plaque.add_child(front_chips)

  Line 476: func update_director_fronts(building: bool) -> void:

  Line 479: 	# User 3 Dec: the next wave's roads are marked on the road in the 3D world (scripts/world/front_markers.gd), no

  Line 481: 	front_chips.visible = false

  Line 484: 		markers = preload("res://scripts/world/front_markers.gd").new()

  Line 494: 	var roads: Array = game.camps.front_roads(game.wave + int(building)) if building or combat else []

  Line 496: 	if roads != _roads_shown or _front_map != game.seed_value:

  Line 497: 		_front_map = game.seed_value

… (9 more lines)
```
- GREP `{"include": "*.gd", "path": "game", "pattern": "max_new_per_map|max_new_per_run|intro_budget_keep|intro_wave"}`

```
Found 3 matches
game/scripts/run_v3.gd:
  Line 215: 	if introduced_this_run >= int(cfg().wave.max_new_per_run): return ""


game/scripts/enemy_camps.gd:
  Line 243: 	var intro_now := intro != "" and n == int(w.intro_wave)

  Line 244: 	var total := RunV3.budget(index, n) * RunV3.count_mult(k) * (float(w.intro_budget_keep) if intro_now else 1.0)
```
- GREP `{"include": "*.gd", "path": "game", "pattern": "kind_state|allowed_kinds|intro_kind|note_seen|note_kill"}`

```
Found 32 matches
game/scripts/run_v3.gd:
  Line 196: static func kind_state(best: Dictionary, kind: String) -> String:

  Line 204: static func allowed_kinds(best: Dictionary, index: int) -> Array:

  Line 208: 		if int(earliest.get(kind, 1)) <= index and kind_state(best, kind) != "unseen":

  Line 214: static func intro_kind(best: Dictionary, index: int, introduced_this_run: int) -> String:

  Line 218: 		if kind_state(best, kind) == "unseen" and int(earliest.get(kind, 1)) <= index:

  Line 223: static func note_seen(best: Dictionary, kind: String) -> void:

  Line 229: static func note_kill(best: Dictionary, kind: String) -> void:

  Line 230: 	note_seen(best, kind)

  Line 245: 	var allowed := allowed_kinds(best, index)

  Line 355: 	var allowed := allowed_kinds(best, index)


game/scripts/intro_director.gd:
  Line 250: 			RunV3.note_seen(RunV3.bestiary(game.account), str(row.id))


game/scripts/enemy_camps.gd:
  Line 239: 		intro = RunV3.intro_kind(best, index, int(v3.introduced))

… (45 more lines)
```
- READ `game/scripts/game.gd` lines 1040-1089
- GREP `{"path": "game/scripts/meta/faith_tree.gd", "pattern": "run_locked|active_run|locked"}`

```
Found 5 matches
game/scripts/meta/faith_tree.gd:
  Line 79: 	if run_locked(account): return "ft_run_active"           # user 9 Dec: no tree edits in the middle of a run

  Line 94: ## A run is in progress (account.active_run, set at run start, cleared when the run is settled / abandoned).

  Line 95: static func run_locked(account) -> bool:

  Line 96: 	return account != null and account.get("data") is Dictionary and preload("res://scripts/meta/progression.gd").active_run(account) != ""

  Line 116: 	if run_locked(account): return 0.0
```
- READ `game/scripts/v3_artifacts.gd` lines 330-429
- GREP `{"path": "game/scripts/artifacts.gd", "pattern": "func restore|func on_new_map|func sync_effects|func serialize|map_state"}`

```
Found 49 matches
game/scripts/artifacts.gd:
  Line 20: var map_state: Dictionary = {"supply_used": false, "first_placed": false, "bonus_tid": -1, "pack_merchants": []}

  Line 114: func sync_effects() -> void:

  Line 159: 		map_state.erase("roadside_discoveries")

  Line 160: 		map_state.erase("trade_favours")

  Line 180: 		map_state.erase("roadside_discoveries")

  Line 181: 		map_state.erase("trade_favours")

  Line 334: 	return int(map_state.get("mint_used_wave", 0)) if int(map_state.get("mint_last_wave", -1)) == int(game.wave) else 0

  Line 345: 	map_state["mint_last_wave"] = int(game.wave) if game != null else 0

  Line 346: 	map_state["mint_used_wave"] = used

  Line 353: 	if not map_state.has("roadside_discoveries") or not map_state.roadside_discoveries is Array:

  Line 354: 		map_state["roadside_discoveries"] = []

  Line 355: 	var arr: Array = map_state.roadside_discoveries

  Line 359: 		map_state["trade_favours"] = mini(cap, trade_favours() + 1)

  Line 363: 	return (map_state.get("roadside_discoveries", []) as Array).size()

… (69 more lines)
```
- READ `game/scripts/artifacts.gd` lines 480-519
- GREP `{"path": "game/scripts/bazaar_v3.gd", "pattern": "closed|seal|flag"}`

```
Found 1 matches
game/scripts/bazaar_v3.gd:
  Line 607: 		if bool(game.unlocks.flag("old_friend", false)) or bool(game.unlocks.flag("extra_merchant", false)):
```
- READ `game/scripts/game.gd` lines 959-1018
- READ `game/scripts/locale/tr.json` lines 3712-3741
- READ `game/scripts/locale/en.json` lines 3712-3741
- GREP `{"include": "*.gd", "path": "game", "pattern": "wave_clear_mana|kill_mana\\(|money_mult"}`

```
Found 23 matches
game/tools/balance_dump.gd:
  Line 40: 			result.waves.append({"map": m, "wave": n, "camp": g.camps.owner(n) + 1, "boss_wave": g.campaign.boss_wave(n), "count": schedule[0].size(), "counts": counts, "hp": hp, "speed": speed, "kill_income": reward, "wave_clear_mana": g.wave_clear_reward(n), "spawn_spacing": schedule[1]})


game/scripts/structures.gd:
  Line 348: 		var mm := preload("res://scripts/run_v3.gd").money_mult(game.v3_tier()) if game.has_method("v3_tier") else 1.0


game/scripts/run_v3.gd:
  Line 63: static func money_mult(k: int) -> float:

  Line 85: static func wave_clear_mana(wave_in_map: int, k: int) -> float:

  Line 87: 	return (float(e.base) + float(e.per_wave) * wave_in_map) * money_mult(k)

  Line 90: static func kill_mana(k: int) -> float:

  Line 91: 	return float(cfg().economy.kill_mana) * money_mult(k)


game/scripts/events.gd:
  Line 1453: 		var mm := RunV3.money_mult(game.v3_tier()) if game.has_method("v3_tier") else 1.0


game/scripts/game.gd:
  Line 1610: 	mana += back.mana + float(bonus.mana) * RunV3.money_mult(k)

  Line 1611: 	stones += int(back.stones) + roundi(float(bonus.stones) * RunV3.money_mult(k))

… (37 more lines)
```
- READ `game/scripts/economy.gd` lines 40-159
- READ `game/scripts/economy.gd` lines 158-227
- GREP `{"path": "game/scripts/economy.gd", "pattern": "func _shop|tower_cost_base|merchants_v|Packs"}`

```
Found 4 matches
game/scripts/economy.gd:
  Line 28: func _shop() -> Dictionary:

  Line 34: 			for k in ["tower_cost_base", "tower_cost_growth", "tower_price_max_mult", "tower_body_price_mult", "rune_price_growth", "rune_price_max_mult", "rune_price_decay_keep", "tower_price"]:

  Line 115: ## Without the block the legacy flat keys apply (tower_cost_base, tower_cost_growth, tower_price_max_mult).

  Line 118: 	var m: Dictionary = {"model": "exp", "base": float(s.get("tower_cost_base", 4)), "growth": float(s.get("tower_cost_growth", 1.0)),
```
- READ `game/scripts/economy.gd` lines 20-39
- GREP `{"path": "game/data/merchants_v4.json", "pattern": "tower_cost_base|tower_cost_growth|tower_price|rune_price"}`

```
Found 1 matches
game/data/merchants_v4.json:
  Line 4:   "rune_price_decay_keep": 1.0,
```
- GREP `{"path": "game/data/camps_v2.json", "pattern": "tower_cost_base|tower_cost_growth|tower_price|rune_price|economy"}`

```
Found 6 matches
game/data/camps_v2.json:
  Line 297:   "economy": {

  Line 300:     "tower_cost_base": 7,

  Line 301:     "tower_cost_growth": 1.26,

  Line 302:     "tower_price_max_mult": 12.0,

  Line 303:     "tower_price": {

  Line 310:     "note": "Gameplay V2 multi-front economy (Stage D2): allows covering 3 hostile roads cleanly in Waves 1-4 while preserving mid/late stone scarcity."
```
- READ `game/scripts/bazaar_v3.gd` lines 840-899
- GREP `{"path": "game/scripts/game.gd", "pattern": "func tower_cost|tower_cost\\(|economy\\.tower_cost|note_body_bought|tower_buys"}`

```
Found 9 matches
game/scripts/game.gd:
  Line 1358: 		economy.tower_buys = 0                         # tower prices start from the base on every map

  Line 2269: func tower_cost() -> int:

  Line 2271: 		return maxi(1, roundi(float(economy.tower_cost()) * mods.value("tower_cost", 1.0)))

  Line 2272: 	return economy.tower_cost()

  Line 2364: 	return wb.buildable.has(c) and cell_visible(c) and merchants.at_cell(c) == "" and stones >= tower_cost()

  Line 2373: 	var undiscounted: int = economy.tower_cost(-1, true, false, Bodies.role(body_id))

  Line 2407: 	economy.note_body_bought(Bodies.role(body_id))

  Line 2441: 	var cost := roundi(float(tower_cost()) * V3Terrain.stone_mult(self, c))   # run v3: old foundation

  Line 2446: 	economy.note_body_bought("attacker")
```
- GREP `{"path": "game/scripts/enemy.gd", "pattern": "leaked|alive"}`

```
Found 2 matches
game/scripts/enemy.gd:
  Line 170: var alive := true

  Line 171: var leaked := false
```
- GREP `{"include": "*.gd", "path": "game", "pattern": "func cycle_speed|speed =|SPEEDS|speed_options|\\[\\s*1\\.0,\\s*2\\.0"}`

```
Found 97 matches
game/scripts/enemy.gd:
  Line 394: 	base_speed = minf(stats.speed * speed_variance, speed_cap) if speed_cap > 0.0 else stats.speed * speed_variance


game/scripts/vfx.gd:
  Line 377: 	speed = minf(speed, maxf(0.0, envelope - grain * sqrt(3.0) * 0.5) / life)


game/tools/vnext/balance_sims.gd:
  Line 110: 	game.speed = 1.0


game/tools/vn3/recovered_build_probe.gd:
  Line 33: 	game.sandbox = true; game.mana = 1e9; game.stones = 1000000; game.speed = 1.0


game/tools/vn3/early_craft_probe.gd:
  Line 45: 	g.speed = 1.0


game/scripts/game.gd:
  Line 2118: 		child.base_speed = minf(child.speed_cap, float(parent.base_speed) * float(spawn_stats.speed_mult))

  Line 2924: 	speed = x

  Line 2984: 		cam_rig.pan_speed = 1.15 * float(settings.get("cam_speed", 1.0))


game/tools/vfx/vfx_v2_shot.gd:
… (289 more lines)
```
- GREP `{"path": "game/scripts/enemy_camps.gd", "pattern": "launched"}`

```
Found 8 matches
game/scripts/enemy_camps.gd:
  Line 23: var launched: Array = []

  Line 190: 	launched = plan(n).duplicate()

  Line 192: 	launched.append_array(second)

  Line 197: 	for id: int in launched:

  Line 213: 	for id: int in launched:

  Line 390: 	for id: int in launched:

  Line 423: 	recent.push_front(launched.duplicate())

  Line 605: 		launched.clear()
```
- READ `game/data/rune_mechanics_v1.json` lines 630-659
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "mana_per_kill|\"mana\": [0-9]"}`

```
Found 2 matches
game/data/rune_mechanics_v1.json:
  Line 597:   "mana_per_kill": 6,

  Line 617:    "mana": 120,
```
- GREP `{"include": "*.gd", "path": "game", "pattern": "armor_add|count_mult|faith_mult"}`

```
Found 15 matches
game/scripts/run_v3.gd:
  Line 53: static func armor_add(k: int) -> float:

  Line 55: 	return minf(float(t.armor_add) * (k - 1), float(t.armor_cap))

  Line 58: static func count_mult(k: int) -> float:

  Line 67: static func faith_mult(k: int) -> float:

  Line 266: 	return float(cfg().bestiary.faith.get(kind, 1.0)) * faith_mult(k) * seal_mult


game/scripts/enemy_camps.gd:
  Line 244: 	var total := RunV3.budget(index, n) * RunV3.count_mult(k) * (float(w.intro_budget_keep) if intro_now else 1.0)

  Line 367: 		if elite: fa = float(RunV3.cfg().wave.elite.faith) * RunV3.faith_mult(game.v3_tier()) * float(game.v3_state().get("seal_mult", 1.0))


game/scripts/dev/wave_lab.gd:
  Line 22: const DEFAULTS := {"count_mult": 1.0, "count": 0, "groups": 1, "interval": 0.0, "duration": 0.0, "subwaves": 1,

  Line 57: 		"boss": game.campaign.boss_wave(n), "hp_base": hp_base, "count_mult": game.campaign.multiplier(n, "count"),

  Line 67: 		", ".join(parts), int(src.map_seed), float(src.count_mult), src.entry]

  Line 93: 	var total := int(ov.count) if int(ov.count) > 0 else roundi(float(kinds.size()) * float(ov.count_mult))


game/tests/test_run_v3_flow.gd:
… (9 more lines)
```
- GREP `{"include": "*.gd", "path": "game", "pattern": "hp_override|known_after_kills|stones_per_kill_scale|sell_refund|map_bonus|elite\\.stones_mult|elite\\.hp"}`

```
Found 7 matches
game/ui/hud_tower_card.gd:
  Line 216: 	sell_btn = _button(func(t): hud.game.sell_tower(t), func(t): return T.t("sell_refund", {"n": hud.game.economy.tower_refund(t)}))


game/tools/player_session.gd:
  Line 377: 		placed.append({"id": tower.tid, "cell": [tower.cell.x, tower.cell.y], "body": tower.body_id, "grade": tower.body_grade, "class": tower.tower_class, "rarity": tower.rarity, "rune": item_view(tower.rune), "stats": MerchantSkin.body_stats({"tower": tower.body_id, "grade": tower.body_grade}) if tower.body_id != "" else MerchantSkin.body_stats({"rolls": tower.rolls}), "range": tower.range_tiles(), "dps": game.tower_dps(tower), "sell_refund": game.economy.tower_refund(tower)})


game/scripts/run_v3.gd:
  Line 199: 	if int(row.get("kills", 0)) >= int(cfg().wave.known_after_kills): return "known"


game/scripts/game.gd:
  Line 1609: 	var bonus: Dictionary = RunV3.cfg().economy.map_bonus


game/scripts/economy.gd:
  Line 174: 	return int(floor(mini(paid, rebuild) * game.artifacts.refund_rate(float(_shop().get("tower_sell_refund", 0.5)))))


game/scripts/artifacts.gd:
  Line 456: 	return clampf(maxf(base, float(param("R05", "tower_sell_refund", base))), 0.0, 1.0)


game/tests/test_run_v3_flow.gd:
  Line 57: 		var bonus: Dictionary = RunV3.cfg().economy.map_bonus
```
- GREP `{"path": "game/data/camps_v2.json", "pattern": "tower_sell_refund"}`

```
No matches found
```
- READ `game/data/camps_v2.json` lines 295-314
- GREP `{"include": "*.gd", "path": "game", "pattern": "RunV3\\.champion|champion\\(str\\(|\\.champion\\("}`

```
Found 7 matches
game/scripts/game.gd:
  Line 1106: 		cost = float(RunV3.champion_leak(arch, float(e.hp) / maxf(1.0, float(e.max_hp))))


game/scripts/enemy_camps.gd:
  Line 404: 				var ch := RunV3.champion(str(c.archetype))


game/scripts/bazaar_v3.gd:
  Line 1095: 	var size := str(cfg().showcase.champion_pack.get(archetype, RunV3.champion(archetype).get("pack", "small")))


game/tests/test_v3_seals.gd:
  Line 248: 	var ch := RunV3.champion(str(live.camps.camps[0].archetype))

  Line 285: 	var ch := RunV3.champion("fortress")


game/tests/test_run_v3_flow.gd:
  Line 20: 	t.check(RunV3.champion_leak("fortress", 1.0) == 5 and RunV3.champion_leak("fortress", 0.1) == 1 and RunV3.champion_leak("outpost", 0.5) == 1,

  Line 21: 		"champion leak scales with HP left", "%d %d %d" % [RunV3.champion_leak("fortress", 1.0), RunV3.champion_leak("fortress", 0.1), RunV3.champion_leak("outpost", 0.5)])
```
- GREP `{"path": "game/data/camps_v2.json", "pattern": "\"champions\"|\"factor\"|\"castle_damage\"|\"archetypes\""}`

```
Found 10 matches
game/data/camps_v2.json:
  Line 2:   "archetypes": {

  Line 260:   "champions": {

  Line 262:       "factor": 0.6,

  Line 263:       "castle_damage": 4,

  Line 270:       "factor": 0.8,

  Line 271:       "castle_damage": 6,

  Line 278:       "factor": 1.0,

  Line 279:       "castle_damage": 8,

  Line 290:       "factor": 1.25,

  Line 291:       "castle_damage": 10,
```
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"boss\":"}`

```
Found 2 matches
game/data/rune_mechanics_v1.json:
  Line 602:    "boss": 10,

  Line 5815:   "boss": {
```
- READ `game/data/rune_mechanics_v1.json` lines 5810-5834
- READ `game/data/camps_v2.json` lines 258-297
- GREP `{"path": "game/scripts/game.gd", "pattern": "func _build_world"}`

```
Found 1 matches
game/scripts/game.gd:
  Line 624: func _build_world(prepared: Dictionary = {}) -> void:
```
- READ `game/scripts/game.gd` lines 624-753
- READ `game/scripts/world/world_runtime.gd` lines 1-120
- READ `game/tests/v3_run_smoke.gd` lines 1-143
- READ `game/tests/test_v3_stats.gd` lines 940-979
- READ `game/tests/test_v3_seals.gd` lines 1-140
- READ `game/tests/test_v3_seals.gd` lines 140-319
- GREP `{"include": "*.gd", "path": "game/tests", "pattern": "run_end|run_won|_v3_faith_section"}`

```
Found 8 matches
game/tests/ui/run_ui.gd:
  Line 75: 	var re = g.hud.run_end

  Line 79: 	await _shot("run_end")


game/tests/test_meta_run_end.gd:
  Line 13: 	"run_end_structures", "run_end_replay", "stat_new_families_used_in_combat", "stat_families_used_in_combat",

  Line 18: 	t.context = "meta_run_end"

  Line 38: 	var re = game.hud.run_end

  Line 47: 	var end_source := FileAccess.get_file_as_string("res://ui/run_end.gd")


game/tests/v3_run_smoke.gd:
  Line 109: 		if g.wave_state in ["lost", "run_won"]: break

  Line 130: 			if s.game.wave_state in ["build", "lost", "run_won", "travel"]: break
```
- READ `game/tests/test_meta_run_end.gd` lines 1-76
- READ `game/scripts/artifacts.gd` lines 290-329
- READ `game/scripts/artifacts.gd` lines 100-159
- READ `game/scripts/artifacts.gd` lines 670-692
- GREP `{"path": "game/scripts/v3_artifacts.gd", "pattern": "start_offers|start_pool"}`

```
Found 3 matches
game/scripts/v3_artifacts.gd:
  Line 35: static func start_pool() -> Array:

  Line 725: static func start_offers(game, reroll: int = 0) -> Array:

  Line 726: 	var pool := start_pool()
```
- READ `game/scripts/v3_artifacts.gd` lines 1-80
- READ `game/scripts/v3_artifacts.gd` lines 715-764
- GREP `{"path": "game/scripts/enemy.gd", "pattern": "mana_reward|stones"}`

```
Found 24 matches
game/scripts/enemy.gd:
  Line 16: 	"normal":   {"glb": "units/enemy_normal.glb", "hp": 1.0, "speed": 1.0, "armor": 0.10, "stones": 1, "scale": 1.0,

  Line 18: 	"fast":     {"glb": "units/enemy_fast.glb", "hp": 0.55, "speed": 1.45, "armor": 0.0, "stones": 1, "scale": 1.0,

  Line 20: 	"brute":    {"glb": "units/enemy_brute.glb", "hp": 2.6, "speed": 0.84, "armor": 0.25, "stones": 3, "scale": 1.0,

  Line 22: 	"boss":     {"glb": "units/enemy_boss.glb", "hp": 12.0, "speed": 0.72, "armor": 0.2, "stones": 10, "scale": 1.15,

  Line 24: 	"mage":     {"glb": "units/enemy_mage.glb", "hp": 1.1, "speed": 0.95, "armor": 0.05, "control_resist": 0.10, "stones": 2, "scale": 1.0,

  Line 27: 	"shielded": {"glb": "units/enemy_shielded.glb", "hp": 1.2, "speed": 0.88, "armor": 0.15, "control_resist": 0.10, "stones": 1, "scale": 1.05,

  Line 30: 	"support":  {"glb": "units/enemy_support.glb", "hp": 1.1, "speed": 0.90, "armor": 0.05, "control_resist": 0.05, "stones": 2, "scale": 1.0,

  Line 33: 	"splitter": {"glb": "units/enemy_splitter.glb", "hp": 1.6, "speed": 0.90, "armor": 0.05, "stones": 2, "scale": 1.0,

  Line 36: 	"mudling": {"glb": "units/enemy_mudling.glb", "hp": 0.45, "speed": 1.15, "armor": 0.05, "stones": 0, "scale": 1.0,

  Line 39: 	"mudlet": {"glb": "units/enemy_mudlet.glb", "hp": 0.20, "speed": 1.30, "armor": 0.05, "stones": 0, "scale": 1.0,

  Line 41: 	"necromancer": {"glb": "units/enemy_necromancer.glb", "hp": 1.4, "speed": 0.80, "armor": 0.10, "stones": 3, "scale": 1.0,

  Line 44: 	"rattle": {"glb": "units/enemy_rattle.glb", "hp": 0.25, "speed": 1.30, "armor": 0.0, "stones": 0, "scale": 1.0,

  Line 46: 	"portal": {"glb": "units/enemy_portal.glb", "hp": 1.2, "speed": 0.95, "armor": 0.05, "stones": 2, "scale": 1.0,

  Line 49: 	"clockwright": {"glb": "units/enemy_clockwright.glb", "hp": 1.5, "speed": 0.80, "armor": 0.15, "stones": 3, "scale": 1.0,

… (19 more lines)
```
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "stones_per_kill"}`

```
Found 1 matches
game/data/rune_mechanics_v1.json:
  Line 598:   "stones_per_kill": {
```
- READ `game/data/rune_mechanics_v1.json` lines 596-615
- READ `game/scripts/world/campaign.gd` lines 84-90
- GREP `{"path": "game/scripts/events.gd", "pattern": "func schedule|_map_index =|_map_seed =|func _ensure_v3_state|func _current_map_index"}`

```
Found 7 matches
game/scripts/events.gd:
  Line 70: func schedule(map_kind: String, map_index: int, seed_val: int) -> Array:

  Line 88: 	_map_index = map_index

  Line 89: 	_map_seed = seed_val

  Line 285: 	_map_index = int(d.get("map_index", 1))

  Line 286: 	_map_seed = int(d.get("map_seed", 0))

  Line 982: func _ensure_v3_state() -> Dictionary:

  Line 1008: func _current_map_index() -> int:
```
- READ `game/scripts/events.gd` lines 60-119
- GREP `{"path": "game/tests", "pattern": "v3_run_smoke"}`

```
Found 1 matches
game/tests/v3_run_smoke.gd:
  Line 5: ##   godot --headless --path . --audio-driver Dummy --script res://tests/v3_run_smoke.gd -- --seed 3 --waves 40
```
- GREP `{"path": "game/tools", "pattern": "v3_run_smoke"}`

```
No matches found
```
- GREP `{"path": "game/scripts/locale/en.json", "pattern": "v3_end_faith|\"ft_level\"|\"ft_rights\""}`

```
Found 3 matches
game/scripts/locale/en.json:
  Line 3161:     "ft_level": "Level {n}",

  Line 3162:     "ft_rights": "Mechanics {n}",

  Line 3202:     "v3_end_faith": "Faith",
```
- GREP `{"path": "game/scripts/locale/tr.json", "pattern": "v3_end_faith|\"ft_level\"|\"ft_rights\""}`

```
Found 3 matches
game/scripts/locale/tr.json:
  Line 3161:     "ft_level": "Seviye {n}",

  Line 3162:     "ft_rights": "Mekanik hakkı {n}",

  Line 3202:     "v3_end_faith": "İnanç",
```
- GREP `{"limit": 200, "path": "game/scripts/locale/en.json", "pattern": "\"v3_[a-z0-9_]+\":"}`

```
Found 49 matches
game/scripts/locale/en.json:
  Line 3173:     "v3_seal_title": "Next Map",

  Line 3174:     "v3_seal_line": "Pick a seal for map {n}.",

  Line 3175:     "v3_seal_plain": "Plain Seal",

  Line 3176:     "v3_seal_tier": "Tier +{n}",

  Line 3177:     "v3_seal_reward": "Reward +{n}%",

  Line 3178:     "v3_seal_hp30": "Enemy HP +30%",

  Line 3179:     "v3_seal_castle15": "Fragile Castle",

  Line 3180:     "v3_seal_bazaar_closed": "Closed Bazaar",

  Line 3181:     "v3_seal_night": "Night",

  Line 3182:     "v3_seal_fast_swarm": "Fast Swarm",

  Line 3183:     "v3_seal_shield_escort": "Shielded Escort",

  Line 3184:     "v3_seal_double_champion": "Double Champion",

  Line 3185:     "v3_seal_two_entries": "Two Entries",

  Line 3186:     "v3_seal_no_terrain": "Barren Ground",

… (69 more lines)
```
- GREP `{"limit": 200, "path": "game/scripts/locale/tr.json", "pattern": "\"v3_[a-z0-9_]+\":"}`

```
Found 49 matches
game/scripts/locale/tr.json:
  Line 3173:     "v3_seal_title": "Sonraki Harita",

  Line 3174:     "v3_seal_line": "Harita {n} için bir Mühür seç.",

  Line 3175:     "v3_seal_plain": "Sade Mühür",

  Line 3176:     "v3_seal_tier": "Kademe +{n}",

  Line 3177:     "v3_seal_reward": "Ödül +%{n}",

  Line 3178:     "v3_seal_hp30": "Düşman canı +%30",

  Line 3179:     "v3_seal_castle15": "Kırılgan Kale",

  Line 3180:     "v3_seal_bazaar_closed": "Kapalı Çarşı",

  Line 3181:     "v3_seal_night": "Gece",

  Line 3182:     "v3_seal_fast_swarm": "Hızlı Sürü",

  Line 3183:     "v3_seal_shield_escort": "Kalkanlı Muhafız",

  Line 3184:     "v3_seal_double_champion": "Çifte Şampiyon",

  Line 3185:     "v3_seal_two_entries": "İki Giriş",

  Line 3186:     "v3_seal_no_terrain": "Arazisiz",

… (69 more lines)
```
- GREP `{"path": "game/scripts/merchants.gd", "pattern": "func v3_|v3_on_map|v3_to_blob|v3_from_blob"}`

```
Found 27 matches
game/scripts/merchants.gd:
  Line 654: func v3_reroll() -> bool:

  Line 1110: 		out["bazaar_v3"] = v3_to_blob()

  Line 1124: 		v3_from_blob(blob.bazaar_v3)

  Line 1381: func v3_catalogue() -> Array:

  Line 1385: func v3_capacity() -> int:

  Line 1393: func v3_buy_line(id: String) -> bool:

  Line 1397: func v3_remove_line(id: String) -> bool:

  Line 1401: func v3_exchange() -> bool:

  Line 1410: func v3_merchants() -> Array:

  Line 1414: func v3_buy_once(merchant_id: String, product_id: String) -> bool:

  Line 1418: func v3_add_to_stall(merchant_id: String, product_id: String, replace_line_id: String = "") -> Dictionary:

  Line 1422: func v3_open_trade(merchant_id: String, product_id: String) -> Dictionary:

  Line 1426: func v3_showcase() -> Array:

  Line 1430: func v3_buy_showcase(i: int) -> Dictionary:

… (25 more lines)
```
- GREP `{"path": "game/scripts/castle_court.gd", "pattern": "traveling|merchants|booth"}`

```
Found 10 matches
game/scripts/castle_court.gd:
  Line 3: ## the castle; merchants are added to the castle nicely too — never the structures found in the world" and "not stuck

  Line 11: ##   bazaar     the map's travelling merchants set up booths facing each other on both sides of the road just outside

  Line 34: ## merchants v4 profession -> the castle-style booth model it sets up (castle5_court.py has four booths; the old type

  Line 39: var caravans: Dictionary = {}       # merchant id -> booth Node3D

  Line 40: var lot: Array[Vector2i] = []       # booth cells (bazaar street), in BOOTH_SLOTS order, valid ones only

  Line 165: ## The map's travelling merchants set up their booths; `animate` raises them out of the ground (a new map).

  Line 171: 	var ms: Array = game.merchants.v3_merchants() if game.merchants != null else []

  Line 180: 		var n := _piece("castle5_booth_%s" % str(BOOTH.get(str(m.get("type", "")), "smith")), cell, _wpos(a, b), _yaw_front(-_s * signi(b)))

  Line 183: 		names.append(T.t(str(m.get("name_key", "merchant_traveling"))))

  Line 237: 		n.position = p.to - Vector3(0, 1.9 * pow(1.0 - k, 2.0), 0)        # the booth is raised out of the ground
```
- GREP `{"include": "*.gd", "path": "game", "pattern": "start_double_wave|can_double_wave|v3_double_wave|double_btn"}`

```
Found 34 matches
game/scripts/game.gd:
  Line 1508: func can_double_wave() -> bool:

  Line 1522: func start_double_wave() -> void:

  Line 1523: 	if not can_double_wave(): return


game/scripts/enemy_camps.gd:
  Line 188: 	# with_next (run v3 double wave): waves n and n+1 march together; their camps are disjoint (game.can_double_wave)


game/ui/hud_status.gd:
  Line 34: var double_btn: Button              # run v3 double wave: next two waves together, +25 % rewards

  Line 145: 	var dbl_on: bool = double_btn != null and is_instance_valid(double_btn) and double_btn.visible

  Line 146: 	var dbl_w: float = maxf(DOUBLE_SIDE, double_btn.size.x) if dbl_on else 0.0

  Line 149: 	if double_btn != null and is_instance_valid(double_btn):

  Line 150: 		double_btn.position = Vector2(hud.next_row.position.x + row_w + DOUBLE_GAP, row_y)

  Line 251: 	double_btn = Button.new()

  Line 252: 	double_btn.name = "DoubleWave"

  Line 253: 	double_btn.text = "»"

… (49 more lines)
```
- READ `game/tests/test_playtest_1209_gameplay.gd` lines 220-291
- GREP `{"path": "game/scripts/game.gd", "pattern": "func set_speed|func speed5_open|speed5"}`

```
Found 5 matches
game/scripts/game.gd:
  Line 2912: 			"speed5":

  Line 2920: func set_speed(x: float) -> void:

  Line 2922: 	if x > 3.0 and not speed5_open():

  Line 2930: func speed5_open() -> bool:

  Line 2931: 	return unlocks != null and unlocks.feature("speed5")
```
- READ `game/scripts/game.gd` lines 2905-2934
- GREP `{"path": "game/data/meta/faith_tree_v1.json", "pattern": "speed5"}`

```
No matches found
```
- GREP `{"path": "game/scripts/meta/faith_tree.gd", "pattern": "feature|flags|build_unlocks"}`

```
Found 2 matches
game/scripts/meta/faith_tree.gd:
  Line 135: ## Owned effects as build_mods entries: numeric kinds scale with the rank, flags carry their params.

  Line 164: static func build_unlocks(account) -> RefCounted:
```
- READ `game/scripts/meta/faith_tree.gd` lines 130-189
- GREP `{"path": "game/scripts/unlocks.gd", "pattern": "func starting|features|speed5"}`

```
Found 10 matches
game/scripts/unlocks.gd:
  Line 44: var features: Dictionary = {}        # optional play features: targeting, shop_reroll, speed5

  Line 58: static func starting() -> RefCounted:

  Line 89: 	features = (d.get("features", {}) as Dictionary).duplicate(true)

  Line 104: 	u.features = {}

  Line 145: 			features[str(v)] = true

  Line 200: ## ST3: optional play features (targeting orders, market reroll, 5x speed). Older snapshots: targeting as before

  Line 203: 	if all_open or features.has(id):

  Line 333: 		"v3": v3, "merchants": merchants.duplicate(), "features": features.duplicate(true), "artifact_groups": artifact_groups.duplicate(),

  Line 364: 	if blob.has("features") and not blob.features is Dictionary:

  Line 365: 		return "unlocks.features is not an object"
```