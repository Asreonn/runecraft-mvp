# Trail: RuneCraft castle letters and court
session `ses_d9fd37fb4ffeorw1H6pWXa623C`, about 78.4 M tokens read; no report was written.


**REASONING:**

Let me start by reading the required files: game/CLAUDE.md, game/docs/CODEMAP.md, game/TODO.md. Let me explore the repo.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303

**REASONING:**

Let me read the rest of CODEMAP (UI section, maybe castle court UI files) and TODO.md, DECISIONS.md relevant sections, and the core files.

Let me be efficient. I'll read TODO.md, DECISIONS.md (search for castle/letter/Koşu v3 sections), and the scripts: castle_court.gd, bazaar_v3.gd, events.gd, structures.gd letter parts, run_v3.gd.

Let me start.

- READ `game/TODO.md` lines 1-152
- READ `game/docs/CODEMAP.md` lines 304-617

**REASONING:**

Now let me read DECISIONS.md relevant sections. Search for castle, letter, mektup, "Koşu v3", "castle court", "merchants v4".

- GREP `{"pattern": "mektup|Mektup|letter|Letter|castle_court|avlu|Avlu|castle court|Castle Court", "path": "game/docs/DECISIONS.md", "limit": 80}`

```
Found 6 matches
game/docs/DECISIONS.md:
  Line 1109: 85 (maksimum görünüm için gereken 80'in üstü, önceki 90'ın altı), normal bias 1,6 (08 Kasım: 0,6 düz voksel yüzlerde çizgili gölge lekesi — "tırtık" — yapıyordu, 1,0 da yetmedi; 2,2 avlu gölgelerini silikleştirdi).

  Line 2757:   doğruladı; kale alanı çevresi (yarıçap 7 sınır duvar/avlu/kapı görselleri) açık görsel tasarım kalemidir.

  Line 3010:   - Kale olayları (mektup) ve çarşı (8 → 16 satır) + gezgin tüccar ("bir kez al / ticarete aç") + vitrin paketi.

  Line 3039: - **Kale mektupları v2** (`docs/design/run_v3/EVENTS_V2.md`): kısa hikâye, "Yok say" kartı yok (X erteler), her olayda en az

  Line 3060: - **Kale avlusu** (`scripts/castle_court.gd`): kaleye yalnız kale mektubu grupları kanat ekler (EV_M2 tapınak → `castle5_temple`,

  Line 3086:   - 8 kale rünü satar. 8'den fazla rün açıksa mektupla kategori seçilir: element ya da çağrı.
```
- GREP `{"pattern": "Koşu v3|Koşu V3|KOSU|Run v3", "path": "game/docs/DECISIONS.md", "limit": 80}`

```
Found 6 matches
game/docs/DECISIONS.md:
  Line 3002: ## Koşu v3 (kullanıcı, 6–7 Ara 2026; Claude tasarımı)

  Line 3019: ### Koşu v3 — çift dalga kuralı (Claude, 8 Ara 2026)

  Line 3025: ### Koşu v3 — İnanç ağacı v2 ve HUD (Claude, 8 Ara 2026)

  Line 3034: ### Koşu v3 — 9 Ara oyun testi kararları (Claude, 9 Ara 2026)

  Line 3050: ### Koşu v3 — 9 Ara oyun testi 2. tur kararları (Claude, 9 Ara 2026)

  Line 3106: ## Run v3 düşman canı: tek ölçek (10 Aralık 2026)
```

**REASONING:**

Let me read DECISIONS around 2990-3130 and search for "mektup" elsewhere, plus "seal" letters. Also there may be a section on castle court / merchants v4. Let me read the relevant chunk.

- READ `game/docs/DECISIONS.md` lines 2980-3116

**REASONING:**

Now let me look at the design docs: RUN_V3_MASTER_PLAN.md §6, EVENTS.md, BALANCE.md §6, MERCHANTS_V4.md. And the code: castle_court.gd, bazaar_v3.gd, events.gd, structures.gd (letter parts), run_v3.gd, data/run_v3.json, data/events_v1.json, data/merchants_v4.json.

Let me read castle_court.gd fully first.

- READ `game/scripts/castle_court.gd` lines 1-259

**REASONING:**

Now events.gd (1604 lines). Let me read it. Also data/events_v1.json. Let me first read events.gd.

- READ `game/scripts/events.gd` lines 1-1456

**REASONING:**

Continue reading events.gd from 1457.

- READ `game/scripts/events.gd` lines 1457-1645

**REASONING:**

Now let's look at data/events_v1.json structure, and run_v3.json (for seal letters?), and the design docs EVENTS.md / RUN_V3_MASTER_PLAN §6.

Also "seal letters" - the run v3 letter groups / seal letters. Let me grep for "mektup" and "letter" in code and data. Also "seal" and "letter".

- GREP `{"pattern": "letter|mektup|Mektup|seal_letter|letter_group|EV_M", "path": "game", "include": "*.gd", "limit": 100}`

```
Found 67 matches
game/scripts/bazaar_v3.gd:
  Line 695: 	for entry in _ledger():                             # castle letters (guild_offer) can lodge more merchants


game/tools/court_shot.gd:
  Line 42: 	for id in ["EV_M2", "EV_M4", "MERCH_M1"]:


game/tools/faith_tree_shot.gd:
  Line 45: 	for spot in [["ROOT", "faith_tree_centre"], ["MERCH_M2", "faith_tree_merchant"], ["EV_M2", "faith_tree_events"], ["TW_SPEC_M1", "faith_tree_towers"]]:


game/scripts/structures.gd:
  Line 305: ## Run v3 castle letter (K19, docs/design/run_v3/EVENTS.md): shown in this same decision panel ("event" mode).

  Line 1253: 	if d.mode == "event":                             # closing keeps the letter pending until map end


game/tools/v3_ui_shot.gd:
  Line 2: ## Run v3 UI captures (Claude 2026-12-07): start relic panel, HUD (relic belt, letter, gate), castle bazaar, seal


game/scripts/events.gd:
  Line 115: ## Queues a specific event as a sealed letter now (the run-start castle-rune category pick, MERCHANTS_V4 §1).

  Line 125: ## Pending event IDs waiting as sealed letters on the HUD.

  Line 185: ## Map end: an unanswered letter is closed. v2 events (user 9 Dec: no "ignore" card) apply their `silence` effects;

… (133 more lines)
```
- GREP `{"pattern": "EV_M|letter|mektup", "path": "game/data", "limit": 100}`

```
Found 17 matches
game/data/events_v1.json:
  Line 3:   "doc": "Run v3 castle letters v2 (Claude, 2026-12-09). Written by tools/events_v2_build.py — edit there. docs/design/run_v3/EVENTS_V2.md",


game/data/meta/faith_tree_v1.json:
  Line 4347:    "id": "EV_M1",

  Line 4367:    "name_key": "ft_EV_M1",

  Line 4403:    "id": "EV_M2",

  Line 4420:    "name_key": "ft_EV_M2",

  Line 4434:     "EV_M2"

  Line 4455:    "id": "EV_M3",

  Line 4460:     "EV_M1"

  Line 4475:    "name_key": "ft_EV_M3",

  Line 4510:    "id": "EV_M4",

  Line 4530:    "name_key": "ft_EV_M4",

  Line 4542:     "EV_M4"

  Line 4563:    "id": "EV_M5",

… (9 more lines)
```

**REASONING:**

Now let's read run_v3.gd fully, and the seal letter code. Also data/run_v3.json. Let me read run_v3.gd.

- READ `game/scripts/run_v3.gd` lines 1-422
- READ `game/data/run_v3.json` lines 1-378
- READ `game/data/events_v1.json` lines 1-120
- GLOB `{"pattern": "docs/design/run_v3/*.md", "path": "game"}`

```
game/docs/design/run_v3/TREE.md
game/docs/design/run_v3/PLAYTEST_2026-12-09.md
game/docs/design/run_v3/MAPS.md
game/docs/design/run_v3/EVENTS_V2.md
game/docs/design/run_v3/EVENTS.md
game/docs/design/run_v3/BALANCE.md
game/docs/design/run_v3/ARTIFACTS.md
```
- GLOB `{"pattern": "docs/design/MERCHANTS_V4.md", "path": "game"}`

```
game/docs/design/MERCHANTS_V4.md
```
- READ `game/docs/design/run_v3/EVENTS.md` lines 1-134
- READ `game/docs/design/run_v3/EVENTS_V2.md` lines 1-40
- READ `game/docs/design/MERCHANTS_V4.md` lines 1-167
- GREP `{"pattern": "^## |^### ", "path": "game/docs/design/RUN_V3_MASTER_PLAN.md", "limit": 100}`

```
Found 26 matches
game/docs/design/RUN_V3_MASTER_PLAN.md:
  Line 25: ## 0. Kullanıcı kararları

  Line 27: ### 6 Aralık

  Line 42: ### 7 Aralık

  Line 88: ## 1. Tasarım ilkeleri

  Line 103: ## 2. Koşu iskeleti

  Line 136: ## 3. Harita sistemi (özet; ayrıntı `MAPS.md`)

  Line 157: ## 4. Kamp üreteci ve dalgalar (özet; sayılar `BALANCE.md` § 3–4)

  Line 187: ## 5. Ekonomi (özet; sayılar `BALANCE.md` § 5)

  Line 201: ## 6. Tüccar sistemi (K20, K21, K35)

  Line 203: ### 6.1 Kale dükkânı iki tezgâh

  Line 233: ### 6.2 Gezgin tüccar

  Line 251: ### 6.3 Paketler: vitrin kuralı (K21)

  Line 261: ### 6.4 Kod

  Line 270: ## 7. Kale olayları (özet; ayrıntı `EVENTS.md`)

… (23 more lines)
```
- READ `game/docs/design/RUN_V3_MASTER_PLAN.md` lines 201-340
- GREP `{"pattern": "^func |^static func |^## ", "path": "game/scripts/bazaar_v3.gd", "limit": 200}`

```
Found 101 matches
game/scripts/bazaar_v3.gd:
  Line 2: ## Run v3 shops and merchant instances, as specified in docs/design/MERCHANTS_V4.md.

  Line 37: static func cfg() -> Dictionary:

  Line 44: static func reset_cfg() -> void:

  Line 48: func _init(g, m) -> void:

  Line 53: func _m():

  Line 57: func showcase() -> Array:

  Line 67: func buy_showcase(i: int) -> Dictionary:

  Line 103: func apply_pack_curse(curse_data: Dictionary) -> void:

  Line 133: func _open_v3_pack(item: Dictionary, source_merchant: String, source_offer: String, paid_price: int) -> Dictionary:

  Line 181: ## The price/roll table of a pack kind ("body" | "rune" | "artifact").

  Line 184: func _pack_table(kind: String) -> Dictionary:

  Line 193: ## Artifact packs (user 9 Dec 2026): N unowned artifacts from one narrow rarity band, keep one.

  Line 196: func _roll_artifact_pack_options(pdef: Dictionary, shown: int, rng: RandomNumberGenerator) -> Array:

  Line 219: ## Unowned run-v3 artifacts of one rarity.

… (173 more lines)
```
- GREP `{"pattern": "v3_merchants|v3_apply_event|v3_choose_category|v3_has_resident|v3_add_to_stall|v3_apply", "path": "game", "include": "*.gd", "limit": 80}`

```
Found 30 matches
game/ui/merchant_panel.gd:
  Line 583: 		for m: Dictionary in hud.game.merchants.v3_merchants():

  Line 600: 	for m: Dictionary in hud.game.merchants.v3_merchants():

  Line 698: 	var sig := JSON.stringify([merchant_id, g.merchants.v3_catalogue(), g.merchants.v3_showcase(), g.merchants.v3_merchants(),

  Line 1405: 	for r: Dictionary in g.merchants.v3_merchants():

  Line 1588: 			if g.merchants.has_method("v3_add_to_stall"):

  Line 1589: 				res = g.merchants.v3_add_to_stall(mid, pid)

  Line 1606: 	if g.merchants.has_method("v3_add_to_stall"):

  Line 1607: 		g.merchants.v3_add_to_stall(mid, pid, replace_line_id)


game/scripts/merchants.gd:
  Line 1410: func v3_merchants() -> Array:

  Line 1418: func v3_add_to_stall(merchant_id: String, product_id: String, replace_line_id: String = "") -> Dictionary:

  Line 1472: func v3_choose_category(category: String) -> bool:

  Line 1484: func v3_apply_event(effect: Dictionary, source: String) -> bool:

  Line 1488: func v3_has_resident(type: String) -> bool:

… (49 more lines)
```
- READ `game/scripts/merchants.gd` lines 1300-1489
- READ `game/scripts/bazaar_v3.gd` lines 1-200
- READ `game/scripts/bazaar_v3.gd` lines 514-763
- READ `game/scripts/bazaar_v3.gd` lines 764-1003
- READ `game/scripts/bazaar_v3.gd` lines 1004-1253
- READ `game/data/meta/faith_tree_v1.json` lines 4340-4669
- GREP `{"pattern": "event_group|apply_unlock|faith_tree", "path": "game/scripts/unlocks.gd", "limit": 60}`

```
Found 2 matches
game/scripts/unlocks.gd:
  Line 108: 		u.apply_unlock(str(x.category), x.value)

  Line 122: func apply_unlock(cat: String, v: Variant) -> bool:
```
- GREP `{"pattern": "event_group|unlock", "path": "game/scripts/meta/faith_tree.gd", "limit": 60}`

```
Found 19 matches
game/scripts/meta/faith_tree.gd:
  Line 5: ## entries (game.sync_build), owned unlocks become the run's content unlocks (game.gd, run v3 only).

  Line 155: ## Owned unlocks {type, value} (roots included).

  Line 156: static func unlocks(account) -> Array:

  Line 159: 		if n.get("unlock") is Dictionary and owned(account, str(n.id)): out.append(n.unlock)

  Line 163: ## Run v3 content unlocks: Sentinel + Hunter and the four start families, then every owned tree unlock.

  Line 164: static func build_unlocks(account) -> RefCounted:

  Line 165: 	var u = load("res://scripts/unlocks.gd").starting()

  Line 168: 	for x in unlocks(account):

  Line 171: 			"rune_family": u.apply_unlock("rune_family", v)

  Line 172: 			"body": u.apply_unlock("body", v)

  Line 174: 				for b in (v if v is Array else [v]): u.apply_unlock("body", b)

  Line 176: 				for k in v: u.apply_unlock(str(k), v[k])

  Line 177: 			"merchant": u.apply_unlock("merchant", v)

  Line 178: 			"map_element", "event_group":

… (9 more lines)
```
- READ `game/scripts/unlocks.gd` lines 100-219
- READ `game/scripts/meta/faith_tree.gd` lines 150-221
- GREP `{"pattern": "unlocked_event_groups|event_groups|open_list\\(.*event_group|event_group", "path": "game", "include": "*.gd", "limit": 60}`

```
Found 6 matches
game/scripts/game.gd:
  Line 400: 		v3_state()["unlocked_event_groups"] = preload("res://scripts/meta/faith_tree.gd").open_list(account, "event_group")


game/scripts/events.gd:
  Line 1042: 	if group in v3.get("unlocked_event_groups", []):

  Line 1049: 	if bool(u.flag("event_group_" + group, false)) or bool(u.feature("event_group_" + group)):

  Line 1051: 	var flag_groups: Variant = u.flag("event_groups", [])


game/scripts/meta/faith_tree.gd:
  Line 178: 			"map_element", "event_group":

  Line 183: ## Open map elements / event groups / merchants from the tree (type = "map_element" | "event_group" | "merchant").
```
- READ `game/scripts/game.gd` lines 340-459
- GREP `{"pattern": "events\\.|events != null|events == null", "path": "game/scripts/game.gd", "limit": 80}`

```
Found 11 matches
game/scripts/game.gd:
  Line 228: var events = null                         # run v3 castle events (scripts/events.gd); null on other runs

  Line 443: 		events = preload("res://scripts/events.gd").new(self)

  Line 445: 		if eb is Dictionary and not eb.is_empty(): events.from_blob(eb)

  Line 446: 		else: events.schedule(str(RunV3.map_info(int(campaign.run.map_index)).kind), int(campaign.run.map_index), campaign.map_seed())

  Line 1170: 				if events != null: events.on_wave_cleared(wave)      # run v3: castle letters (K19)

  Line 1276: 		if events != null: events.on_wave_cleared(w)

  Line 1333: 	if events != null:                                 # run v3: unanswered letters take their ignore card

  Line 1334: 		events.expire_all()

  Line 1335: 		events.on_map_end()

  Line 1359: 		if events != null: events.schedule(str(info.kind), int(campaign.run.map_index), campaign.map_seed())

  Line 1439: ## Run v3 run state (campaign.run["v3"]): seal / start tier, introduced kinds, pending events. Created on demand.
```
- READ `game/scripts/game.gd` lines 1120-1259
- READ `game/scripts/game.gd` lines 1260-1389
- GREP `{"pattern": "castle_rune_category|rune_category", "path": "game", "limit": 60}`

```
Found 29 matches
game/tools/meta/registry_src.py:
  Line 53:     "DR22": ("planned", "meta:ancient_rune_inventory", "feature:ancient_rune_category", ""),


game/scripts/bazaar_v3.gd:
  Line 634: 	if category not in rune_categories() or _state().has("castle_rune_category"):

  Line 636: 	_state()["castle_rune_category"] = category

  Line 678: 	_pick_castle_runes(str(_state().get("castle_rune_category", "")))

  Line 1071: 	if _map_index == 1 and not rune_categories().is_empty() and not _state().has("castle_rune_category") \

  Line 1073: 		game.events.offer("castle_rune_category")


game/scripts/locale/tr.json:
  Line 3798:     "ev3_fx_rune_category": "Kale tüccarı {what} ağırlıklı rün satar",

  Line 3855:     "ev3_ev_castle_rune_category_title": "Kale Tüccarının Rafı",

  Line 3856:     "ev3_ev_castle_rune_category_story": "Kale tüccarı bu sefer hangi rünleri getireceğini soruyor.",

  Line 3857:     "ev3_ev_castle_rune_category_c0": "Element rünleri",

  Line 3858:     "ev3_ev_castle_rune_category_c1": "Çağrı rünleri"


game/scripts/locale/en.json:
… (41 more lines)
```
- READ `game/data/events_v1.json` lines 2540-2588
- READ `game/ui/hud_status.gd` lines 205-264
- READ `game/ui/hud_status.gd` lines 410-469
- READ `game/scripts/structures.gd` lines 270-369
- GREP `{"pattern": "event", "path": "game/scripts/structures.gd", "limit": 100}`

```
Found 22 matches
game/scripts/structures.gd:
  Line 305: ## Run v3 castle letter (K19, docs/design/run_v3/EVENTS.md): shown in this same decision panel ("event" mode).

  Line 306: func open_event(event_id: String) -> bool:

  Line 307: 	if is_open() or game.get("events") == null or not game.events.can_open(): return false

  Line 308: 	if not event_id in game.events.pending(): return false

  Line 309: 	_open({"mode": "event", "event": event_id})

  Line 313: func _event_view(d: Dictionary) -> Dictionary:

  Line 314: 	var eid := str(d.event)

  Line 315: 	if game.get("events") != null and game.events.has_method("panel_view"):

  Line 316: 		var pv: Dictionary = game.events.panel_view(eid)

  Line 319: 	var v: Dictionary = game.events.view(eid)

  Line 321: 		"options": [], "cancel": true, "archetype": "relic", "is_event": true,

  Line 346: 	var extra_c := int(game.mods.flat("v3_event_extra_choice")) if game.get("mods") != null and game.mods.any("v3_event_extra_choice") else 0

  Line 919: 	if d.mode == "event":

  Line 920: 		var ev_view := _event_view(d)

… (15 more lines)
```
- READ `game/scripts/structures.gd` lines 900-979
- READ `game/scripts/structures.gd` lines 1235-1294
- READ `game/ui/structure_decision.gd` lines 1090-1249
- GREP `{"pattern": "court_annex|court_caravan|ft_EV_M|court_temple|court_mine", "path": "game/scripts/locale/tr.json", "limit": 60}`

```
Found 14 matches
game/scripts/locale/tr.json:
  Line 3102:     "ft_EV_M1": "Eski Temel ve Kaya Sırtı",

  Line 3104:     "ft_EV_M2": "Tapınak Olayları",

  Line 3106:     "ft_EV_M3": "Geçit ve Akım Taşı",

  Line 3108:     "ft_EV_M4": "Maden ve Kan Olayları",

  Line 3110:     "ft_EV_M5": "Elemental Araziler",

  Line 3672:     "ft_EV_M1_desc": "Haritalarda çıkabilir: eski temel, kaya sırtı.",

  Line 3674:     "ft_EV_M2_desc": "Tapınak mektupları gelmeye başlar.",

  Line 3676:     "ft_EV_M3_desc": "Haritalarda çıkabilir: geçit, akım taşı.",

  Line 3678:     "ft_EV_M4_desc": "Maden ve Kan mektupları gelmeye başlar.",

  Line 3680:     "ft_EV_M5_desc": "Haritalarda çıkabilir: kül toprağı, elemental araziler.",

  Line 3755:     "court_caravan": "Tüccarlar geldi: {names}",

  Line 3756:     "court_annex": "Kaleye eklendi: {name}",

  Line 3757:     "court_annex_temple": "Tapınak",

  Line 3758:     "court_annex_mine": "Maden Girişi",
```
- GREP `{"pattern": "court_annex|court_caravan|ft_EV_M2|ft_EV_M4|ev3_letter", "path": "game/scripts/locale/en.json", "limit": 60}`

```
Found 9 matches
game/scripts/locale/en.json:
  Line 3104:     "ft_EV_M2": "Temple Events",

  Line 3108:     "ft_EV_M4": "Mine & Blood Events",

  Line 3205:     "ev3_letter": "Castle letter",

  Line 3674:     "ft_EV_M2_desc": "Temple letters start to arrive.",

  Line 3678:     "ft_EV_M4_desc": "Mine and Blood letters start to arrive.",

  Line 3755:     "court_caravan": "Merchants arrived: {names}",

  Line 3756:     "court_annex": "Added to the castle: {name}",

  Line 3757:     "court_annex_temple": "Temple",

  Line 3758:     "court_annex_mine": "Mine Entrance",
```
- GREP `{"pattern": "ev3_letter|ev3_group_|ev3_silence|ev3_reason_", "path": "game/scripts/locale/tr.json", "limit": 60}`

```
Found 22 matches
game/scripts/locale/tr.json:
  Line 3205:     "ev3_letter": "Kale mektubu",

  Line 3207:     "ev3_group_city": "Şehir",

  Line 3208:     "ev3_group_trade": "Ticaret",

  Line 3209:     "ev3_group_military": "Askerî",

  Line 3210:     "ev3_group_rune": "Rün",

  Line 3211:     "ev3_group_temple": "Tapınak",

  Line 3212:     "ev3_group_mine": "Maden",

  Line 3213:     "ev3_group_blood": "Kan",

  Line 3214:     "ev3_reason_not_build": "Yalnız hazırlıkta açılır",

  Line 3215:     "ev3_reason_mana": "{n} mana gerekli",

  Line 3216:     "ev3_reason_stones": "{n} taş gerekli",

  Line 3217:     "ev3_reason_castle_hp": "Yeterli kale canı yok",

  Line 3218:     "ev3_reason_castle_max": "Kale azami canı çok düşük",

  Line 3219:     "ev3_reason_no_artifact": "Feda edilecek eser yok",

… (15 more lines)
```
- EXECUTE `{"code": "const r = search({ query: \"shell bash terminal command\", limit: 10 });\nreturn r;"}`

```
{"items":[{"path":"tools.automation.create","description":"Create an automation that runs a prompt, a Code Mode script, or a shell command once at a set time, on an interval, on a cron, or when an MCP server sends an event.","signature":"tools.automation.create({\n  /** A short label shown in lists. @minLength 1 */\n  name: string,\n  /**\n   * When it runs: { type: \"at\", at: \"in 20 minutes\" | \"2026-10-27T09:00\" }, { type: \"every\", every: \"1 hour\" } or { type: \"cron\", cron: \"0 9 * * 1-5\" }, each with an optional tz. Or { type: \"event\", server, event, args? } for a connected MCP server advertising push delivery.\n   */\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  /**\n   * What it does: { type: \"prompt\", prompt, to? } sends a prompt; { type: \"code\", code, args? } runs Code Mode; { type: \"shell\", command } runs a fixed shell command.\n   */\n  action: {\n      type: \"prompt\",\n      /**\n       * The message the target Session receives, with enough context to act on it without this conversation.\n       * @minLength 1\n       */\n      prompt: string,\n      to?: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      /**\n       * Code Mode JavaScript run on each trigger with no model (32 KB output cap). Call tools statically as tools.<ns>.<tool>(...) or tools[\"ns-name\"].tool(...); each is authorized once at creation to run unattended. Receives input = { state, now, runs, args } (also globals): state starts null, now is epoch ms, runs counts earlier runs. Event triggers also receive input.event = { id, timestamp, data }; data follows the event type's payloadSchema. Return nothing, or { state?, done?, send? }. JSON state is kept for the next run; done: true stops. lastOutput shows the delivery target and any logs. Return at most one send per run. { send: { prompt } } steers the creating session; { send: { prompt, to: { subagent } } } starts a permitted child that does not report back. No session IDs. Omit send to stay quiet. A rejected send commits neither state nor done. Example code string: if (runs < 2) return; return { done: true, send: { prompt: \"Three checks elapsed. Review the build.\" } }\n       * @minLength 1\n       */\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** The fixed shell command to run on each trigger without a model. @minLength 1 */\n      command: string,\n    },\n  expires?: string,\n}): Promise<{\n  /** @pattern ^aut_ */\n  id: string,\n  name: string,\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  tz: string,\n  status: \"active\" | \"paused\" | \"done\",\n  nextDueAt?: string,\n  expires?: string,\n  runCount: number,\n  lastRunAt?: string,\n  lastOutcome?: \"fired\" | \"late\" | \"skipped\" | \"disabled\" | \"failed\" | \"expired\",\n  action: {\n      type: \"prompt\",\n      prompt: string,\n      to: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** @minLength 1 */\n      command: string,\n    },\n  lastOutput?: string,\n  state?: unknown,\n}>"}],"remaining":0,"next":null}
```
- GREP `{"pattern": "\"group\":", "path": "game/data/events_v1.json", "limit": 120}`

```
Found 50 matches
game/data/events_v1.json:
  Line 119:       "group": "city",

  Line 185:       "group": "city",

  Line 235:       "group": "city",

  Line 284:       "group": "city",

  Line 328:       "group": "city",

  Line 370:       "group": "city",

  Line 416:       "group": "trade",

  Line 482:       "group": "trade",

  Line 532:       "group": "trade",

  Line 614:       "group": "trade",

  Line 662:       "group": "trade",

  Line 718:       "group": "trade",

  Line 776:       "group": "military",

  Line 819:       "group": "military",

… (71 more lines)
```
- GREP `{"pattern": "resident", "path": "game/data/events_v1.json", "limit": 60}`

```
Found 18 matches
game/data/events_v1.json:
  Line 502:               "type": "resident_capacity",

  Line 513:               "type": "resident_capacity",

  Line 1936:         "resident": "tower_merchant"

  Line 1980:         "resident": "tower_merchant"

  Line 1996:               "type": "resident_restock"

  Line 2021:         "resident": "rune_merchant"

  Line 2064:         "resident": "rune_merchant"

  Line 2108:         "resident": "money_changer"

  Line 2150:         "resident": "money_changer"

  Line 2204:         "resident": "packer"

  Line 2248:         "resident": "packer"

  Line 2264:               "type": "resident_restock"

  Line 2291:         "resident": "gambler"

  Line 2334:         "resident": "gambler"

… (7 more lines)
```
- GREP `{"pattern": "castle_rune_category|offer\\(\"", "path": "game/tests", "limit": 40}`

```
Found 40 matches
game/tests/test_armory.gd:
  Line 51: 	t.check(g.merchants.offer_reason("castle", "body_contract") == "merchant_full" and not g.merchants.buy_offer("castle", "body_contract") and g.serialize() == before, "full armory contract is atomic with rune space")

  Line 71: 		t.check(g.merchants.buy_offer("castle", "escrow") and g.armory_free_slots() == 0, "paid pack reserves last armory slot")


game/tests/test_artifacts_v2b.gd:
  Line 169: 	t.check(g.merchants.buy_offer("m_v2b_runesmith", rs_id), "L06 runesmith: buy Royal Recipe succeeds")

  Line 192: 	t.check(g.merchants.buy_offer("m_v2b_artifact_keeper", ak_id), "L06 artifact_keeper: buy Royal Relic succeeds")

  Line 300: 	t.check(g.merchants.buy_offer("castle", "castle_mint_exchange"), "N18: buy Mint exchange")

  Line 364: 	t.check(g.merchants.buy_offer("castle", "castle_mint_exchange"), "N10: 1st exchange (14 mana)")

  Line 391: 		t.check(g.merchants.buy_offer("castle", "castle_mint_exchange"), "N10: remaining exchange succeeds")

  Line 393: 	t.check(g.artifacts.mint_remaining() == 0 and not g.merchants.buy_offer("castle", "castle_mint_exchange"),


game/tests/test_artifacts_v2.gd:
  Line 215: 	t.check(not g.merchants.buy_offer("keeper-a", o.id) and g.stones == price - 1 and not o.sold, "insufficient stones rejects atomically")

  Line 219: 	t.check(g.merchants.buy_offer("keeper-a", o.id) and g.stones == 1000 - price and g.artifacts.has(str(o.artifact)), "keeper pays exactly once and grants artifact")

  Line 220: 	t.check(not g.merchants.active("keeper-a") and not g.merchants.buy_offer("keeper-a", stock[1].id), "keeper vanishes and rejects second purchase")


game/tests/test_artifacts_transactions.gd:
… (72 more lines)
```
- GREP `{"pattern": "events\\.offer|\\.offer\\(\"", "path": "game", "include": "*.gd", "limit": 40}`

```
Found 4 matches
game/scripts/bazaar_v3.gd:
  Line 1073: 		game.events.offer("castle_rune_category")


game/tests/test_artifacts.gd:
  Line 32: 	a.offer_requested.connect(func(ids, source): events.offers.append([ids, source]))

  Line 41: 	t.check(events.offers == [[["R05", "R06"], "test"]] and a.ids().size() == 8, "offer is signal only")

  Line 160: 	t.check(a.request_extra_reward() and events.offers.back()[1] == "artifact:E04", "E04 dispatches saved extra reward through shared offer signal")
```
- GREP `{"pattern": "v3_on_map_start", "path": "game", "include": "*.gd", "limit": 20}`

```
Found 10 matches
game/tools/v3_ui_shot.gd:
  Line 38: 	game.merchants.v3_on_map_start(2)


game/scripts/game.gd:
  Line 412: 	if RunV3.active(self) and loaded == null: merchants.v3_on_map_start(int(campaign.run.map_index))   # run v3 bazaar (İP 5)

  Line 1653: 		merchants.v3_on_map_start(int(campaign.run.map_index))


game/scripts/merchants.gd:
  Line 1434: func v3_on_map_start(map_index: int) -> void:


game/tests/test_bazaar_v3.gd:
  Line 68: 	m.v3_on_map_start(1)

  Line 87: 	m.v3_on_map_start(1)

  Line 180: 		g.merchants.v3_on_map_start(mi)


game/tests/test_bazaar_ui_v3.gd:
  Line 6: 	game.merchants.v3_on_map_start(2)


game/tests/ui/capture_playtest_1209.gd:
  Line 65: 	game.merchants.v3_on_map_start(2)

… (3 more lines)
```
- READ `game/scripts/game.gd` lines 1590-1709
- GREP `{"pattern": "annex_owned|Court\\.earned|castle_court|Court\\.", "path": "game", "include": "*.gd", "limit": 60}`

```
Found 13 matches
game/scripts/castle_court.gd:
  Line 89: static func annex_owned(account, a: Dictionary) -> bool:

  Line 100: 		if annex_owned(account, a): out.append(a)

  Line 116: 		if not annex_owned(game.account, a): continue


game/scripts/game.gd:
  Line 140: var court                               # scripts/castle_court.gd (run v3): annexes + merchant wagons

  Line 3478: 	court = preload("res://scripts/castle_court.gd").new()


game/tools/court_shot.gd:
  Line 49: 	for a in preload("res://scripts/castle_court.gd").ANNEXES:

  Line 50: 		if preload("res://scripts/castle_court.gd").annex_owned(acc, a): owned.append(a.id)


game/tests/test_castle_court.gd:
  Line 5: const Court := preload("res://scripts/castle_court.gd")

  Line 11: 	t.check(Court.earned(acc).is_empty(), "a fresh account has no castle wings")

  Line 13: 	var e: Array = Court.earned(acc)

  Line 17: 	t.check(Court.earned(acc).size() == 1, "tower and merchant unlocks build no castle wing")

… (3 more lines)
```
- READ `game/scripts/game.gd` lines 3455-3514
- GREP `{"pattern": "caravan_at_screen|court\\.", "path": "game/scripts/game.gd", "limit": 40}`

```
Found 8 matches
game/scripts/game.gd:
  Line 140: var court                               # scripts/castle_court.gd (run v3): annexes + merchant wagons

  Line 425: 		if court != null: court.arrive(false)          # the restored map's wagons stand parked

  Line 2847: 		elif tower_under(screen_pos) == null and court != null and court.caravan_at_screen(screen_pos) != "":

  Line 2848: 			if guide_gate("shop") and hud != null: hud.open_merchant(court.caravan_at_screen(screen_pos))   # a merchant's wagon

  Line 3474: 		court.queue_free()

  Line 3478: 	court = preload("res://scripts/castle_court.gd").new()

  Line 3480: 	court.setup(self)

  Line 3481: 	court.arrive(animate)
```
- GREP `{"pattern": "seen_events|events_seen|event_seen|collection.*event|event.*collection", "path": "game", "include": "*.gd", "limit": 30}`

```
No matches found
```
- GREP `{"pattern": "_seen", "path": "game/scripts/events.gd", "limit": 30}`

```
Found 9 matches
game/scripts/events.gd:
  Line 34: var _seen: Array[String] = []

  Line 226: 		if eid in _seen or eid in _pending or eid in _resolved:

  Line 251: 	if chosen not in _seen:

  Line 252: 		_seen.append(chosen)

  Line 261: 		"seen": _seen.duplicate(),

  Line 279: 	_seen.clear()

  Line 293: 		_seen.append(str(x))

  Line 524: 	if event_id not in _seen:

  Line 525: 		_seen.append(event_id)
```
- GREP `{"pattern": "v3_state|\\\"v3\\\"|unlocked_event_groups", "path": "game/scripts/save_system.gd", "limit": 40}`

```
Found 1 matches
game/scripts/save_system.gd:
  Line 748: 		game.v3_state()["events"] = game.events.to_blob()
```
- GREP `{"pattern": "unlocked_event_groups|v3_state", "path": "game/scripts/game.gd", "limit": 40}`

```
Found 28 matches
game/scripts/game.gd:
  Line 350: 			v3_state()["biomes"] = [forced_biome, forced_biome, forced_biome]

  Line 352: 			v3_state()["biomes"] = RunV3.pick_run_biomes(int(campaign.run.seed))

  Line 400: 		v3_state()["unlocked_event_groups"] = preload("res://scripts/meta/faith_tree.gd").open_list(account, "event_group")

  Line 401: 		v3_state()["open_merchants"] = preload("res://scripts/meta/faith_tree.gd").open_list(account, "merchant")

  Line 444: 		var eb = v3_state().get("events")

  Line 1322: 	if RunV3.active(self) and str(v3_state().get("seal_chosen_for", "")) != str(int(campaign.run.map_index) + 1):

  Line 1340: 			var won_at := int(v3_state().get("start_tier", 0))

  Line 1440: func v3_state() -> Dictionary:

  Line 1450: 	var v := v3_state()

  Line 1475: ## x3 HP, x1.1 size, x3 stones, faith weight 4 (read by enemy_camps record_outcome through e.v3_state.elite).

  Line 1483: 	var v := v3_state()

  Line 1489: 	e.v3_state["elite"] = true

  Line 1531: 	if int(v3_state().get("gate_wave", -1)) == wave + 1: return false

  Line 1536: 	v3_state()["gate_wave"] = wave + 1

… (27 more lines)
```
- READ `game/scripts/save_system.gd` lines 720-749
- READ `game/scripts/game.gd` lines 1435-1464
- GREP `{"pattern": "signal offer|func offer|offer_requested|offer\\.connect|\\.offer\\(", "path": "game", "include": "*.gd", "limit": 60}`

```
Found 21 matches
game/scripts/structures.gd:
  Line 433: 	game.artifacts.offer(kept, source)


game/ui/graft_ring.gd:
  Line 135: static func offers_root_transfer(spec: Dictionary, base: Dictionary, source: Dictionary, slot: String) -> bool:


game/scripts/merchants.gd:
  Line 583: func offers_for(id: String) -> Array:

  Line 848: func offer_reason(id: String, offer_id: String) -> String:


game/scripts/events.gd:
  Line 116: func offer(event_id: String) -> bool:

  Line 859: 	# artifacts.offer(ids, ...) which is the existing public signal hook on scripts/artifacts.gd.

  Line 866: 		game.artifacts.offer(ids, "event:" + source)


game/tests/test_artifacts_rewards.gd:
  Line 30: 	g.artifacts.offer_requested.connect(func(ids, source): emitted.append([ids, source]))

  Line 31: 	g.artifacts.offer(["C01"], "test_source")

  Line 32: 	t.check(emitted.size() == 1 and emitted[0][0] == ["C01"] and emitted[0][1] == "test_source", "offer emits offer_requested(ids, source)")

… (29 more lines)
```
- GREP `{"pattern": "offer_requested", "path": "game", "limit": 40}`

```
Found 9 matches
game/tests/test_artifacts.gd:
  Line 32: 	a.offer_requested.connect(func(ids, source): events.offers.append([ids, source]))


game/tests/test_artifacts_rewards.gd:
  Line 30: 	g.artifacts.offer_requested.connect(func(ids, source): emitted.append([ids, source]))

  Line 32: 	t.check(emitted.size() == 1 and emitted[0][0] == ["C01"] and emitted[0][1] == "test_source", "offer emits offer_requested(ids, source)")


game/tests/test_events_v3.gd:
  Line 189: 	# 7. artifact_offer + offer_requested signal

  Line 192: 	g.artifacts.offer_requested.connect(cb)

  Line 194: 	g.artifacts.offer_requested.disconnect(cb)

  Line 196: 	t.check(art_offers.size() >= 1 and not offered_seen.is_empty(), "artifact_offer wrote to ledger and emitted offer_requested")


game/scripts/artifacts.gd:
  Line 4: signal offer_requested(ids: Array, source: String)

  Line 192: 	offer_requested.emit(offered.duplicate(), source)
```
- GREP `{"pattern": "artifact_offer|artifact_swap", "path": "game/data/events_v1.json", "limit": 40}`

```
Found 10 matches
game/data/events_v1.json:
  Line 253:               "type": "artifact_offer",

  Line 569:                   "type": "artifact_offer",

  Line 973:               "type": "artifact_offer",

  Line 1297:                   "type": "artifact_offer",

  Line 1310:                   "type": "artifact_offer",

  Line 1614:               "type": "artifact_offer",

  Line 1641:                   "type": "artifact_offer",

  Line 1687:               "type": "artifact_offer",

  Line 1703:               "type": "artifact_offer",

  Line 1769:               "type": "artifact_offer",
```
- READ `game/scripts/artifacts.gd` lines 175-214
- READ `game/scripts/structures.gd` lines 420-449
- GREP `{"pattern": "artifact_offer", "path": "game", "include": "*.gd", "limit": 40}`

```
Found 31 matches
game/scripts/structures.gd:
  Line 421: func _queue_artifact_offer(id: String) -> void:

  Line 762: 				_queue_artifact_offer(id)

  Line 1321: 			out.title = T.t("merchant_artifact_keeper" if d.has("merchant") else "artifact_offer_title")

  Line 1324: 			out.line = T.t("artifact_slots_full") if game.artifacts != null and game.artifacts.is_full() else T.t("artifact_single_offer" if d.ids.size() == 1 else "artifact_offer_line")


game/scripts/events.gd:
  Line 714: 		"artifact_offer":

  Line 715: 			return _apply_artifact_offer(eff, source, card_idx)

  Line 853: func _apply_artifact_offer(eff: Dictionary, source: String, card_idx: int) -> bool:

  Line 858: 	# _queue_artifact_offer), so per TASK.md we record the offer in the run ledger and also emit

  Line 860: 	_add_ledger("artifact_offer", {

  Line 867: 	_log("event_effect", {"id": source, "type": "artifact_offer", "ids": ids})

  Line 888: 		_add_ledger("artifact_offer", {"ids": [new_id], "count": 1, "rarities": rarities.duplicate()}, 1, source)

  Line 1482: 		"artifact_offer", "artifact_swap": return "artifact"

  Line 1558: 		"artifact_offer":

… (45 more lines)
```
- GREP `{"pattern": "ledger_take|\"pack\"|graft_coupon|seal_preview|wave_preview|map_element", "path": "game/scripts", "include": "*.gd", "limit": 80}`

```
Found 80 matches
game/scripts/vfx.gd:
  Line 541: 		if str(H.get("layer", "")) == "pack" and kit.packfx != null and kit.packfx.has_fx(str(H.get("fx", ""))):

  Line 1272: 			if H is Dictionary and str(H.get("layer", "")) == "pack" and kit.packfx.has_fx(str(H.get("fx", ""))):

  Line 2165: 								kit.play([{"layer": "pack", "fx": "bb_status_shatter", "size": .45, "life": .3, "world": true,


game/scripts/merchants.gd:
  Line 95: 		out.append({"id": "%s_%d_pack_%d" % [id, salt, i], "type": "pack", "pack": pack, "price": Packs.price(pack, game.economy.tower_cost(0, false)), "currency": "stones", "sold": false})

  Line 221: 		var rank: int = Pools.QUALITIES.find(str(old.pack.quality)) if old.type == "pack" else (Pools.QUALITIES.find(str(old.item.rarity)) if old.type == "body" and old.item.has("rarity") else int(old.item.get("tier", old.item.get("grade", 1))) - 1)

  Line 226: 		if old.type == "pack":

  Line 264: ## are "pack" offers whose `v2` entry keeps the format, unit and the seed the contents open from (never re-rolled).

  Line 282: 		out.append({"id": oid, "type": "pack", "pack": {"kind": "tower_any" if str(o.unit) == "tower" else "rune_any",

  Line 304: 	return o.get("type") == "pack" and o.get("v2") is Dictionary

  Line 497: 		if o is Dictionary and str(o.get("type", "")) == "pack" and o.get("pack") is Dictionary and str(o.pack.get("size", "")) != "die":

  Line 508: 	return {"id": key, "type": "pack", "pack": pack, "price": Packs.price(pack, game.economy.tower_cost(0, false)),

  Line 763: 	if o.type == "pack":

  Line 821: 			"pack":

… (152 more lines)
```
- GREP `{"pattern": "ledger_mult|ledger_take|ledger\\(\\)", "path": "game/scripts", "include": "*.gd", "limit": 80}`

```
Found 21 matches
game/scripts/bazaar_v3.gd:
  Line 123: 	_ledger().append({

  Line 413: 	for e in _ledger():

  Line 448: 	var m := _ledger_mult("shop_price")

  Line 455: 	return maxf(0.1, _ledger_mult("traveling_merchant_price"))

  Line 524: func _ledger() -> Array:

  Line 535: func _ledger_mult(axis: String) -> float:

  Line 537: 	for raw in _ledger():

  Line 595: 	for entry in _ledger():

  Line 695: 	for entry in _ledger():                             # castle letters (guild_offer) can lodge more merchants

  Line 921: 	_ledger()


game/scripts/events.gd:
  Line 5: ## `game.campaign.run["v3"]["ledger"]` for later systems to query via `ledger_mult` / `ledger_take`.

  Line 271: 		"ledger": ledger().duplicate(true),

  Line 325: func ledger() -> Array:

… (15 more lines)
```
- GREP `{"pattern": "\"axis\"|axis\\b|ledger", "path": "game/scripts/game.gd", "limit": 60}`

```
Found 12 matches
game/scripts/game.gd:
  Line 36: const DamageLedger := preload("res://scripts/damage_ledger.gd")

  Line 230: var damage_ledger = DamageLedger.new()   # VN3-5c/5d: per-tower damage for the HUD panel and Extra Details (display)

  Line 734: ## Camera rig: fixed 45° pitch, diagonal view (never along a map axis), WASD/arrows arcade pan, wheel zoom at the

  Line 1364: 	damage_ledger.new_map()

  Line 1567: ## Run v3 graft coupon (bazaar / events ledger): the next graft costs half. Consumed by do_craft when a fee was paid.

  Line 1570: 	for e in campaign.run.v3.get("ledger", []):

  Line 1577: 	var ledger: Array = campaign.run.v3.get("ledger", [])

  Line 1578: 	for i in ledger.size():

  Line 1579: 		if ledger[i] is Dictionary and str(ledger[i].get("type", "")) == "graft_coupon":

  Line 1580: 			var p: Dictionary = ledger[i].get("params", {})

  Line 1582: 			if left <= 0: ledger.remove_at(i)

  Line 1691: 	damage_ledger.start_wave(wave)
```
- GREP `{"pattern": "events\\.ledger|\\.ledger_mult|active_curses|ledger_entry|v3\\.ledger", "path": "game", "include": "*.gd", "limit": 80}`

```
Found 26 matches
game/scripts/events.gd:
  Line 397: func active_curses() -> Array:

  Line 456: 				var has_any := not active_curses().is_empty() or _legacy_curse_count() > 0

  Line 576: 				if active_curses().is_empty() and _legacy_curse_count() == 0:

  Line 1280: 	for e in active_curses():


game/scripts/bazaar_v3.gd:
  Line 532: 	return v3.ledger


game/tests/test_bazaar_v3.gd:
  Line 116: 				var before_len: int = g.campaign.run.v3.ledger.size()

  Line 118: 				t.check(g.campaign.run.v3.ledger.size() == before_len, "picking non-cursed card adds NO curse to ledger")

  Line 121: 				var before_len: int = g.campaign.run.v3.ledger.size()

  Line 123: 				t.check(g.campaign.run.v3.ledger.size() == before_len + 1, "picking cursed card adds curse to run ledger")

  Line 124: 				var added: Dictionary = g.campaign.run.v3.ledger.back()


game/tests/test_events_v3.gd:
  Line 229: 	t.check(is_equal_approx(ev.ledger_mult("upgraded_rune_tower_speed"), 0.85), "unstable_rune recorded tower speed debuff")

… (29 more lines)
```
- GREP `{"pattern": "kill_mana|wave_clear_mana|champion_reward|champion_leak_base|mana_gain|faith_gain|shop_price|tower_range", "path": "game/scripts", "include": "*.gd", "limit": 120}`

```
Found 27 matches
game/scripts/v3_terrain.gd:
  Line 4: ## Plateau range (+1) stays the existing cell-level rule (game.tower_range). Runtime-only (spatial) like plateaus: the

  Line 91: static func kill_mana_mult(game, world_pos: Vector3) -> float:


game/scripts/tower.gd:
  Line 293: 	var r: float = (game.tower_range(game.cell_level(cell)) + float(class_def().get("range_add", 0.0)) + float(rolls.get("range_add", 0.0))) * float(class_def().get("range_mult", 1.0))


game/scripts/merchants.gd:
  Line 794: ## ST3 Wholesaler: unsold offers ×shop_price (sold offers keep the price they were bought at).

  Line 799: 	if p > 0 and not o.get("sold", false) and game.mods != null and game.mods.any("shop_price"):

  Line 800: 		return maxi(1, roundi(float(p) * game.mods.value("shop_price", 1.0)))


game/scripts/run_v3.gd:
  Line 85: static func wave_clear_mana(wave_in_map: int, k: int) -> float:

  Line 90: static func kill_mana(k: int) -> float:

  Line 91: 	return float(cfg().economy.kill_mana) * money_mult(k)


game/scripts/bazaar_v3.gd:
  Line 447: func _shop_price_mult() -> float:

… (41 more lines)
```
- GREP `{"pattern": "graft_fee|faith_gain|next_champion_hp|tower_price_growth|castle_max_hp|catalogue_lines|champion_reward|champion_leak_base|alchemy_exchange", "path": "game/scripts", "include": "*.gd", "limit": 100}`

```
Found 29 matches
game/scripts/v3_artifacts.gd:
  Line 120: ## Graft fee multiplier (Usta Aşıcı x v3_graft_fee).

  Line 124: 	if bm != null and bm.any("v3_graft_fee"):

  Line 125: 		m *= maxf(0.0, bm.value("v3_graft_fee", 1.0))

  Line 158: ## Run v3 castle max HP: Blood Oath (12) or seal override or run_v3 base (20) + v3_castle_max_hp.

  Line 159: static func castle_max_hp(game) -> int:

  Line 166: 	var bonus := int(bm.flat("v3_castle_max_hp")) if bm != null and bm.any("v3_castle_max_hp") else 0

  Line 240: 	game.castle_max = castle_max_hp(game)

  Line 274: 				game.castle_max = castle_max_hp(game)


game/scripts/merchants.gd:
  Line 379: 	var graft_fees: int = int(game.rl.cost(item).get("graft_fees_mana", 0))

  Line 380: 	return maxi(1, total + graft_fees)


game/scripts/artifacts.gd:
  Line 308: 	var base_hp: float = float(preload("res://scripts/v3_artifacts.gd").castle_max_hp(game)) if preload("res://scripts/run_v3.gd").active(game) else float(game.spec.economy.start.castle_hp)


game/scripts/rune_lib.gd:
… (39 more lines)
```
- GREP `{"pattern": "\"axis\"", "path": "game/data/events_v1.json", "limit": 120}`

```
Found 24 matches
game/data/events_v1.json:
  Line 62:       "axis": "shop_price",

  Line 69:       "axis": "graft_fee",

  Line 76:       "axis": "castle_max_hp",

  Line 83:       "axis": "wave_clear_mana",

  Line 90:       "axis": "champion_reward",

  Line 97:       "axis": "catalogue_lines",

  Line 104:       "axis": "tower_range",

  Line 111:       "axis": "champion_leak_base",

  Line 169:               "axis": "mana_gain",

  Line 179:           "axis": "mana_gain",

  Line 268:               "axis": "traveling_merchant_price",

  Line 305:               "axis": "kill_mana",

  Line 391:               "axis": "tower_price_growth",

  Line 681:               "axis": "alchemy_exchange",

… (19 more lines)
```
- READ `game/scripts/v3_artifacts.gd` lines 150-289
- READ `game/scripts/game.gd` lines 1540-1579
- GREP `{"pattern": "^    \"[a-z_0-9]+\": \\{", "path": "game/data/events_v1.json", "limit": 120}`

```
Found 66 matches
game/data/events_v1.json:
  Line 26:     "city": {

  Line 30:     "trade": {

  Line 34:     "military": {

  Line 38:     "rune": {

  Line 42:     "temple": {

  Line 46:     "mine": {

  Line 50:     "blood": {

  Line 54:     "merchants": {

  Line 60:     "greed": {

  Line 67:     "heavy_magic": {

  Line 74:     "fragile_throne": {

  Line 81:     "dry_spring": {

  Line 88:     "hungry_crown": {

  Line 95:     "thin_stock": {

… (103 more lines)
```
- GREP `{"pattern": "silence|is_event|story", "path": "game/ui/structure_decision.gd", "limit": 60}`

```
Found 50 matches
game/ui/structure_decision.gd:
  Line 54: var story_label: Label

  Line 59: var _silence_label: Label

  Line 67: var story_rule: ColorRect

  Line 69: var archetype := "story"

  Line 144: 	story_label = S.label("", 17, Color("#E6E0CF"), "medium")     # 30 Nov (user: "hard to read"): body font, larger, bone

  Line 145: 	story_label.add_theme_constant_override("outline_size", 2)

  Line 146: 	story_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.55))

  Line 147: 	story_label.name = "DecisionStory"

  Line 148: 	story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

  Line 149: 	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

  Line 150: 	body.add_child(story_label)

  Line 152: 	story_rule = ColorRect.new()

  Line 153: 	story_rule.name = "StoryRule"

  Line 154: 	story_rule.color = Color(RU.RULE_HI, 0.55)

… (71 more lines)
```
- READ `game/ui/structure_decision.gd` lines 530-639
- READ `game/ui/structure_decision.gd` lines 960-1019
- GREP `{"pattern": "\"ignore\": true", "path": "game/data/events_v1.json", "limit": 80}`

```
No matches found
```
- GREP `{"pattern": "\"silence\"", "path": "game/data/events_v1.json", "limit": 40}`

```
Found 5 matches
game/data/events_v1.json:
  Line 176:       "silence": [

  Line 905:       "silence": [

  Line 999:       "silence": [

  Line 1415:       "silence": [

  Line 1826:       "silence": [
```
- GREP `{"pattern": "\"stage\"|\"followup\"", "path": "game/data/events_v1.json", "limit": 40}`

```
Found 10 matches
game/data/events_v1.json:
  Line 210:               "type": "followup",

  Line 272:               "type": "followup",

  Line 470:               "type": "followup",

  Line 650:               "type": "followup",

  Line 852:               "type": "followup",

  Line 1750:       "stage": true

  Line 1790:       "stage": true

  Line 1832:       "stage": true

  Line 1871:       "stage": true

  Line 1927:       "stage": true
```
- READ `game/data/events_v1.json` lines 1710-1829
- GREP `{"pattern": "v3_double|start_double_wave|can_double_wave|double_wave", "path": "game/scripts/game.gd", "limit": 60}`

```
Found 13 matches
game/scripts/game.gd:
  Line 1272: 	var waves_done: Array = [wave - 1, wave] if v3_double else [wave]

  Line 1280: 	reward *= v3_double_mult()

  Line 1281: 	v3_double = false

  Line 1497: var v3_double := false

  Line 1500: func v3_double_mult() -> float:

  Line 1501: 	return V3_DOUBLE_BONUS if v3_double else 1.0

  Line 1508: func can_double_wave() -> bool:

  Line 1522: func start_double_wave() -> void:

  Line 1523: 	if not can_double_wave(): return

  Line 1524: 	v3_double = true

  Line 1526: 	if wave_state == "build": v3_double = false      # start refused

  Line 1688: 	var step := 2 if v3_double else 1

  Line 2175: 	reward_mult *= v3_double_mult()
```
- READ `game/scripts/game.gd` lines 1490-1549
- GREP `{"pattern": "earn_faith|faith_store|faith_of", "path": "game/scripts", "include": "*.gd", "limit": 40}`

```
Found 12 matches
game/scripts/enemy_camps.gd:
  Line 366: 		var fa := RunV3.faith_of(kind, game.v3_tier(), float(game.v3_state().get("seal_mult", 1.0)))

  Line 369: 		RunV3.earn_faith(game.account, fa)                 # K4: every kill pays faith, harder content pays more


game/scripts/run_v3.gd:
  Line 256: static func faith_store(account) -> Dictionary:

  Line 265: static func faith_of(kind: String, k: int, seal_mult: float = 1.0) -> float:

  Line 269: static func earn_faith(account, amount: float) -> void:

  Line 270: 	var f := faith_store(account)

  Line 278: 	var f := faith_store(account)


game/scripts/meta/faith_tree.gd:
  Line 83: 	if float(RunV3.faith_store(account).get("faith", 0.0)) < float(next_cost(id, r)): return "ft_need_faith"

  Line 103: 	var f := RunV3.faith_store(account)

  Line 124: 	var f := RunV3.faith_store(account)

  Line 206: 		RunV3.earn_faith(account, a * old_level + b * old_level * (old_level - 1))

  Line 219: 	RunV3.faith_store(account).rights_used = int(RunV3.faith_store(account).rights_used) + granted
```
- GREP `{"pattern": "LEDGER_ONLY_TYPES", "path": "game", "limit": 20}`

```
Found 1 matches
game/scripts/events.gd:
  Line 15: const LEDGER_ONLY_TYPES := [
```
- GREP `{"pattern": "_last_outcome|last_outcome", "path": "game", "include": "*.gd", "limit": 20}`

```
Found 9 matches
game/scripts/events.gd:
  Line 44: var _last_outcome: Dictionary = {}

  Line 289: 	_last_outcome = {}

  Line 405: func last_outcome() -> Dictionary:

  Line 406: 	return _last_outcome.duplicate(true)

  Line 509: 			_last_outcome = {

  Line 517: 		_last_outcome = {


game/tests/test_events_v3.gd:
  Line 475: 	var out_a := ev_a.last_outcome()

  Line 481: 	var out_b := ev_b.last_outcome()

  Line 493: 			distinct[int(ev_s.last_outcome().gamble_index)] = true
```
- GREP `{"pattern": "LETTER_X|LETTER_Y|LETTER_W", "path": "game/ui/hud_status.gd", "limit": 20}`

```
Found 7 matches
game/ui/hud_status.gd:
  Line 29: const LETTER_X := 24.0

  Line 30: const LETTER_Y := 116.0

  Line 31: const LETTER_W := 330.0

  Line 232: 	event_letter.position = Vector2(LETTER_X, LETTER_Y)

  Line 233: 	event_letter.size = Vector2(LETTER_W, Kit.size("toast").y)

  Line 437: 			event_letter.position.x = -LETTER_W

  Line 438: 			event_letter.create_tween().tween_property(event_letter, "position:x", LETTER_X, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
```
- GREP `{"pattern": "\"ft_MERCH_[A-Z0-9]+\"", "path": "game/scripts/locale/tr.json", "limit": 80}`

```
Found 13 matches
game/scripts/locale/tr.json:
  Line 3057:     "ft_MERCH_K1": "Kale Konağı",

  Line 3058:     "ft_MERCH_M1": "Rün Tüccarı",

  Line 3059:     "ft_MERCH_K2": "Kaleye Davet",

  Line 3060:     "ft_MERCH_M2": "Paketçi",

  Line 3061:     "ft_MERCH_K3": "Şampiyon Sandığı",

  Line 3062:     "ft_MERCH_K4": "Kale Konağı",

  Line 3063:     "ft_MERCH_M3": "Dövizci",

  Line 3064:     "ft_MERCH_N1": "Eski Dost",

  Line 3065:     "ft_MERCH_K5": "Fiyatlar",

  Line 3066:     "ft_MERCH_K6": "Kale Konağı",

  Line 3763:     "ft_MERCH_M4": "Kumarbaz",

  Line 3765:     "ft_MERCH_M5": "Rahip",

  Line 3767:     "ft_MERCH_M6": "Demirci",
```
- GREP `{"pattern": "ft_MERCH_M4|ft_MERCH_M5|ft_MERCH_M6|ft_MERCH_K1|ft_MERCH_K4|ft_MERCH_K6", "path": "game/scripts/locale/tr.json", "limit": 40}`

```
Found 12 matches
game/scripts/locale/tr.json:
  Line 3057:     "ft_MERCH_K1": "Kale Konağı",

  Line 3062:     "ft_MERCH_K4": "Kale Konağı",

  Line 3066:     "ft_MERCH_K6": "Kale Konağı",

  Line 3627:     "ft_MERCH_K1_desc": "Kaleye +1 tüccar yerleşebilir.",

  Line 3632:     "ft_MERCH_K4_desc": "Kaleye +1 tüccar yerleşebilir.",

  Line 3636:     "ft_MERCH_K6_desc": "Kaleye +1 tüccar yerleşebilir.",

  Line 3763:     "ft_MERCH_M4": "Kumarbaz",

  Line 3764:     "ft_MERCH_M4_desc": "Kumarbaz haritalarda gelebilir.",

  Line 3765:     "ft_MERCH_M5": "Rahip",

  Line 3766:     "ft_MERCH_M5_desc": "Rahip haritalarda gelebilir.",

  Line 3767:     "ft_MERCH_M6": "Demirci",

  Line 3768:     "ft_MERCH_M6_desc": "Demirci haritalarda gelebilir.",
```
- GREP `{"pattern": "ft_MERCH_M4|ft_MERCH_M5|ft_MERCH_M6|ft_MERCH_K1|ft_MERCH_K4|ft_MERCH_K6", "path": "game/scripts/locale/en.json", "limit": 40}`

```
Found 12 matches
game/scripts/locale/en.json:
  Line 3057:     "ft_MERCH_K1": "Castle Lodging",

  Line 3062:     "ft_MERCH_K4": "Castle Lodging",

  Line 3066:     "ft_MERCH_K6": "Castle Lodging",

  Line 3627:     "ft_MERCH_K1_desc": "+1 merchant can live in the castle.",

  Line 3632:     "ft_MERCH_K4_desc": "+1 merchant can live in the castle.",

  Line 3636:     "ft_MERCH_K6_desc": "+1 merchant can live in the castle.",

  Line 3763:     "ft_MERCH_M4": "Gambler",

  Line 3764:     "ft_MERCH_M4_desc": "The Gambler can visit on maps.",

  Line 3765:     "ft_MERCH_M5": "Priest",

  Line 3766:     "ft_MERCH_M5_desc": "The Priest can visit on maps.",

  Line 3767:     "ft_MERCH_M6": "Blacksmith",

  Line 3768:     "ft_MERCH_M6_desc": "The Blacksmith can visit on maps.",
```
- GREP `{"pattern": "MERCH_M4|MERCH_M5|MERCH_M6|MERCH_K1|MERCH_K4|MERCH_K6", "path": "game/data/meta/faith_tree_v1.json", "limit": 40}`

```
Found 14 matches
game/data/meta/faith_tree_v1.json:
  Line 3021:    "id": "MERCH_K1",

  Line 3043:    "name_key": "ft_MERCH_K1",

  Line 3157:    "id": "MERCH_K4",

  Line 3164:     "MERCH_K1"

  Line 3179:    "name_key": "ft_MERCH_K4",

  Line 3267:    "id": "MERCH_K6",

  Line 3274:     "MERCH_K4"

  Line 3289:    "name_key": "ft_MERCH_K6",

  Line 4673:    "id": "MERCH_M4",

  Line 4690:    "name_key": "ft_MERCH_M4",

  Line 4697:    "id": "MERCH_M5",

  Line 4714:    "name_key": "ft_MERCH_M5",

  Line 4721:    "id": "MERCH_M6",

  Line 4738:    "name_key": "ft_MERCH_M6",
```
- READ `game/data/meta/faith_tree_v1.json` lines 4670-4745
- READ `game/data/meta/faith_tree_v1.json` lines 3010-3099
- READ `game/data/merchants_v4.json` lines 1-111
- GREP `{"pattern": "MERCH_N1|extra_merchant|trade_open_price", "path": "game/data/meta/faith_tree_v1.json", "limit": 40}`

```
Found 5 matches
game/data/meta/faith_tree_v1.json:
  Line 3092:      "stat": "trade_open_price",

  Line 3209:    "id": "MERCH_N1",

  Line 3222:      "stat": "extra_merchant",

  Line 3229:    "name_key": "ft_MERCH_N1",

  Line 4702:     "MERCH_N1"
```
- GREP `{"pattern": "exchange_bought|exchange_used", "path": "game/scripts/bazaar_v3.gd", "limit": 30}`

```
Found 6 matches
game/scripts/bazaar_v3.gd:
  Line 815: 			m["exchange_used"] = int(m.get("exchange_used", 0)) + 1

  Line 842: 			return int(m.get("exchange_used", 0)) < limit and (m in _residents or not bool(m.get("exchange_bought", false)))

  Line 852: 		var base := int(m.rate) + int(config().professions[m.type].step_mana) * int(m.get("exchange_used", 0))

  Line 985: 		m["exchange_used"] = 0

  Line 986: 		m["exchange_bought"] = false

  Line 1089: 		m["exchange_used"] = 0
```
- GREP `{"pattern": "\"showcase\"|price_mult|champion_pack", "path": "game/data/merchants_v3.json", "limit": 30}`

```
Found 3 matches
game/data/merchants_v3.json:
  Line 239:   "showcase": {

  Line 240:     "price_mult": 0.8,

  Line 241:     "champion_pack": {
```
- READ `game/scripts/bazaar_v3.gd` lines 1254-1320
- EXECUTE `{"code": "const r = search({ query: \"read file text contents\", limit: 10 });\nreturn r.items.map(i => i.path);"}`

```
["tools.opencode.read_mcp_resource","tools.opencode.list_mcp_resources","tools.opencode.models","tools.opencode.session.move","tools.opencode.session.rename","tools.opencode.worktree_create","tools.opencode.worktree_list","tools.opencode.worktree_remove","tools.opencode.list_mcp_events"]
```
- READ `game/tests/test_castle_court.gd` lines 1-26
- GLOB `{"pattern": "assets/props/v2/castle5*.glb", "path": "game"}`

```
No files found
```
- GLOB `{"pattern": "assets/props/v2/*.glb", "path": "game", "limit": 200}`

```
No files found
```
- GLOB `{"pattern": "assets/**/*.glb", "path": "game", "limit": 50}`

```
No files found
```
- READ `game` entries 1-13
- READ `game/scripts/glb.gd` lines 1-98
- READ `game/tests/test_events_v3.gd` lines 1-526
- GREP `{"pattern": "castle5_gate_dir|castle5_market_cell", "path": "game/scripts/world_builder.gd", "limit": 20}`

```
Found 5 matches
game/scripts/world_builder.gd:
  Line 252: static func castle5_gate_dir(m: Dictionary) -> Vector2i:

  Line 262: static func castle5_market_cell(m: Dictionary) -> Vector2i:

  Line 264: 	var g := castle5_gate_dir(m)

  Line 275: 	var g := castle5_gate_dir(m)

  Line 292: 	_castle_piece("castle5_plaza", cell_to_world(castle5_market_cell(m)), 0.0)
```
- READ `game/scripts/world_builder.gd` lines 240-309
- READ `game/scripts/economy.gd` lines 1-120
- GREP `{"pattern": "seal_value|seal_has|seal_string|seal_mods", "path": "game/scripts", "include": "*.gd", "limit": 60}`

```
Found 28 matches
game/scripts/v3_terrain.gd:
  Line 81: 		night = preload("res://scripts/run_v3.gd").seal_value(game.campaign.run.v3.get("seal_mods", []), "range_add", 0.0)   # "Gece" seal


game/scripts/enemy_camps.gd:
  Line 229: 	var seal_mods: Array = v3.get("seal_mods", []) if v3.get("seal_mods") is Array else []

  Line 230: 	var has_fast_swarm := RunV3.seal_has(seal_mods, "fast_swarm")

  Line 231: 	var has_shield_escort := RunV3.seal_has(seal_mods, "shield_escort")

  Line 232: 	var has_double_champ := RunV3.seal_has(seal_mods, "double_champion")

  Line 233: 	var fast_mult := RunV3.seal_value(seal_mods, "fast_weight_mult", 2.0) if has_fast_swarm else 1.0

  Line 234: 	var escort_kind := RunV3.seal_string(seal_mods, "escort_kind", "shielded") if has_shield_escort else ""

  Line 235: 	var escort_count := int(RunV3.seal_value(seal_mods, "escort_count", 2.0)) if has_shield_escort else 0

  Line 236: 	var champ_target := maxi(1, int(RunV3.seal_value(seal_mods, "champion_count", 2.0))) if has_double_champ else 1

  Line 256: 	var opening := RunV3.seal_opening_weights(seal_mods, best, index, n)


game/scripts/v3_artifacts.gd:
  Line 162: 		base = RunV3.seal_value(game.campaign.run.v3.get("seal_mods", []), "castle_hp", base)


game/scripts/game.gd:
… (37 more lines)
```
- GREP `{"pattern": "bazaar_closed", "path": "game", "limit": 30}`

```
Found 9 matches
game/ui/structure_decision.gd:
  Line 1056: 		"shop", "bazaar_closed": tex = Kit.icon_tight("ui", "scales", tint, 1)


game/ui/keyword_text.gd:
  Line 151: 	"seal_bazaar_closed": {


game/scripts/locale/tr.json:
  Line 3180:     "v3_seal_bazaar_closed": "Kapalı Çarşı",

  Line 3731:     "v3_seal_desc_bazaar_closed": "Kapalı Çarşı: kale tezgâhı ve gezgin tüccar kapalı.",


game/scripts/locale/en.json:
  Line 3180:     "v3_seal_bazaar_closed": "Closed Bazaar",

  Line 3731:     "v3_seal_desc_bazaar_closed": "Closed Bazaar: castle stall and travelling merchants are closed.",


game/tests/test_playtest_1209_ui.gd:
  Line 63: 	for kid in ["tier", "seal_fast_swarm", "seal_shield_escort", "seal_double_champion", "seal_no_terrain", "seal_night", "seal_bazaar_closed", "seal_castle15", "faith"]:


game/data/run_v3.json:
  Line 365:       "bazaar_closed": {

  Line 367:         "flag": "bazaar_closed"
```
- GREP `{"pattern": "func gate|gate\\(\"merchant\"|\"merchant\"", "path": "game/scripts/game.gd", "limit": 30}`

```
Found 2 matches
game/scripts/game.gd:
  Line 401: 		v3_state()["open_merchants"] = preload("res://scripts/meta/faith_tree.gd").open_list(account, "merchant")

  Line 916: func gate(action: String, details: Dictionary = {}) -> bool:
```
- READ `game/scripts/game.gd` lines 900-959
- READ `game/scripts/v3_terrain.gd` lines 55-114
- GREP `{"pattern": "map_kind", "path": "game/scripts", "include": "*.gd", "limit": 40}`

```
Found 15 matches
game/scripts/structures.gd:
  Line 271: 	var map_kind := str(minfo.get("kind", "normal"))

  Line 284: 		var map_line := T.t("v3_seal_map_boss" if map_kind == "boss" else "v3_seal_map_normal", {"n": camp_count})

  Line 299: 			"icon": icon_id, "map_line": map_line, "map_kind": map_kind, "camp_count": camp_count,


game/scripts/events.gd:
  Line 39: var _map_kind := "normal"

  Line 70: func schedule(map_kind: String, map_index: int, seed_val: int) -> Array:

  Line 72: 	var kind: String = map_kind if sched_table.has(map_kind) else "normal"

  Line 87: 	_map_kind = kind

  Line 266: 		"map_kind": _map_kind,

  Line 284: 	_map_kind = str(d.get("map_kind", "normal"))

  Line 430: 			"map_kind":

  Line 431: 				var cur_kind := _current_map_kind()

  Line 1021: func _current_map_kind() -> String:

  Line 1023: 	if v3.has("map_kind"):

… (3 more lines)
```
- GREP `{"pattern": "category|kategori", "path": "game/ui/merchant_panel.gd", "limit": 30}`

```
No matches found
```
- GREP `{"pattern": "rune_categories|choose_category|castle_rune_category", "path": "game/ui", "limit": 30}`

```
No matches found
```
- READ `game/tests/test_bazaar_v3.gd` lines 140-259
- GREP `{"pattern": "castle_rune_open|castle_rune_price|func buy_rune|rune_shop", "path": "game/scripts/game.gd", "limit": 30}`

```
Found 5 matches
game/scripts/game.gd:
  Line 3209: func buy_rune(rid: String, grade := 1) -> bool:

  Line 3212: 	if not castle_rune_open(rid):

  Line 3216: 	var c := castle_rune_price(rid, grade)

  Line 3233: func castle_rune_open(rid: String) -> bool:

  Line 3276: func castle_rune_price(rid: String, grade := 1) -> int:
```
- READ `game/scripts/game.gd` lines 3200-3309
- GREP `{"pattern": "open_run_start|start_relic|start_tier", "path": "game/scripts/structures.gd", "limit": 40}`

```
Found 13 matches
game/scripts/structures.gd:
  Line 213: func open_run_start() -> bool:

  Line 215: 	if max_tier > 0 and not game.v3_state().has("start_tier_chosen"):

  Line 217: 		_open({"mode": "start_tier", "max": max_tier})

  Line 239: 	_open({"mode": "start_relic"})

  Line 275: 	var start_tier := int(v3s.get("start_tier", 0))

  Line 281: 		var total_tier := RunV3.tier(next_idx, cur_add + t_add, start_tier)

  Line 891: 	if d.mode == "start_tier":

  Line 893: 		game.v3_state()["start_tier"] = index

  Line 894: 		game.v3_state()["start_tier_chosen"] = true

  Line 898: 	if d.mode == "start_relic":

  Line 1252: 	if d.mode in ["reveal", "receipt", "curse_replace", "seal", "start_relic", "start_tier"]: return false

  Line 1281: 	if d.mode == "start_relic": return _start_view()

  Line 1282: 	if d.mode == "start_tier": return _tier_view(d)
```
- READ `game/scripts/structures.gd` lines 205-264
- GREP `{"pattern": "\"ev3_axis_|\"ev3_scope_|\"ev3_word_|\"ev3_cost_line_|\"ev3_fx_", "path": "game/scripts/locale/tr.json", "limit": 120}`

```
Found 56 matches
game/scripts/locale/tr.json:
  Line 3415:     "ev3_word_mana": "mana",

  Line 3416:     "ev3_word_stones": "taş",

  Line 3417:     "ev3_word_role_attacker": "saldırgan",

  Line 3418:     "ev3_word_role_supporter": "destek",

  Line 3419:     "ev3_word_role_any": "",

  Line 3420:     "ev3_word_el_mana_crystal": "mana kristali",

  Line 3421:     "ev3_cost_line_mana": "−{n} mana",

  Line 3422:     "ev3_cost_line_stones": "−{n} taş",

  Line 3423:     "ev3_cost_line_castle_hp": "−{n} kale canı",

  Line 3424:     "ev3_cost_line_artifact_sacrifice": "{n} eserini feda et",

  Line 3425:     "ev3_fx_castle_temp": "Bu harita kale canı +{n}",

  Line 3426:     "ev3_fx_castle": "Kale {n} can",

  Line 3427:     "ev3_fx_castle_max_run": "Kale azami canı {n} (koşu boyunca)",

  Line 3428:     "ev3_fx_rune_upgrade": "Bir rünün +{n} derece",

… (83 more lines)
```
- GREP `{"pattern": "rune_power|burn_damage|stones_gain|upgraded_rune_tower_speed|next_champion_hp", "path": "game/scripts", "include": "*.gd", "limit": 40}`

```
Found 5 matches
game/scripts/tower.gd:
  Line 477: 	var spec := SpecTowers.power(game, self) * _mod("rune_power") * V3Terrain.power_mult(game, self)   # F7 UT15/22/23; ST3; v3 rune spring


game/scripts/bodies.gd:
  Line 5: ## body's damage stat becomes `rune_mult` (data rune_power). Rules:

  Line 166: ## Multiplier on the rune's hit power for this body and grade (data rune_power; provisional, see DECISIONS).

  Line 171: 	var rp: Dictionary = data().get("rune_power", {})


game/scripts/events.gd:
  Line 1400: const _BAD_WHEN_HIGH := ["tower_price_growth", "next_champion_hp", "traveling_merchant_price", "shop_price", "graft_fee"]
```
- READ `game/scripts/structures.gd` lines 369-438
- GREP `{"pattern": "^func _close|^func _open|^func is_open", "path": "game/scripts/structures.gd", "limit": 20}`

```
Found 6 matches
game/scripts/structures.gd:
  Line 162: func is_open() -> bool:

  Line 186: func _open(d: Dictionary) -> void:

  Line 204: func _close() -> void:

  Line 428: func _open_artifact(ids: Array, source: String, extra: Dictionary = {}) -> bool:

  Line 826: func _open_queued_artifact(id: String) -> bool:

  Line 854: func _open_next_boss_artifact(key: String) -> void:
```
- READ `game/scripts/structures.gd` lines 155-209
- GREP `{"pattern": "func is_water", "path": "game/scripts/game.gd", "limit": 10}`

```
No matches found
```
- GREP `{"pattern": "is_water|water", "path": "game/scripts/game.gd", "limit": 40}`

```
Found 3 matches
game/scripts/game.gd:
  Line 39: const COLOR_ID := {"fire": "ates", "ice": "buz", "electric": "elektrik", "poison": "zehir", "water": "su",

  Line 42: const ELEMENT_RUNE := {"fire": "fire", "ice": "ice", "electric": "electric", "poison": "poison", "water": "water",

  Line 826: ## A free grid cell near `want` (world) for a temporary summon: not path / water / tower / blocked.
```
- GREP `{"pattern": "is_water", "path": "game", "include": "*.gd", "limit": 30}`

```
Found 1 matches
game/scripts/castle_court.gd:
  Line 79: 	if game.has_method("is_water") and game.is_water(cell): return false
```
- READ `game/ui/merchant_panel.gd` lines 560-679
- READ `game/ui/merchant_panel.gd` lines 1380-1509
- GREP `{"pattern": "\"type\": \"(merchant_visit|resident_restock|exchange_rate|priest_heal|free_dismantle|merchant_chest|resident_capacity)\"", "path": "game/data/events_v1.json", "limit": 60}`

```
Found 16 matches
game/data/events_v1.json:
  Line 139:               "type": "merchant_visit"

  Line 502:               "type": "resident_capacity",

  Line 513:               "type": "resident_capacity",

  Line 1965:               "type": "merchant_visit",

  Line 1996:               "type": "resident_restock"

  Line 2049:               "type": "merchant_visit",

  Line 2124:               "type": "exchange_rate",

  Line 2185:               "type": "exchange_rate",

  Line 2220:               "type": "merchant_chest",

  Line 2232:               "type": "merchant_chest",

  Line 2264:               "type": "resident_restock"

  Line 2307:               "type": "merchant_chest",

  Line 2350:               "type": "merchant_chest",

  Line 2398:               "type": "priest_heal",

… (3 more lines)
```
- READ `game/data/events_v1.json` lines 130-159
- READ `game/data/events_v1.json` lines 1958-1982
- GREP `{"pattern": "ev3_ev_market_fire_c0|ev3_ev_market_fire_c1|ev3_ev_market_fire_c2", "path": "game/scripts/locale/tr.json", "limit": 20}`

```
Found 3 matches
game/scripts/locale/tr.json:
  Line 3254:     "ev3_ev_market_fire_c0": "Yangını söndür",

  Line 3255:     "ev3_ev_market_fire_c1": "Malları kurtar",

  Line 3256:     "ev3_ev_market_fire_c2": "Yağmacılara göz yum",
```
- GREP `{"pattern": "ev3_ev_market_fire_c0|ev3_ev_market_fire_c1|ev3_ev_market_fire_c2", "path": "game/scripts/locale/en.json", "limit": 20}`

```
Found 3 matches
game/scripts/locale/en.json:
  Line 3254:     "ev3_ev_market_fire_c0": "Put out the fire",

  Line 3255:     "ev3_ev_market_fire_c1": "Save the goods",

  Line 3256:     "ev3_ev_market_fire_c2": "Let the looters be",
```
- READ `game/ui/structure_decision.gd` lines 2220-2289
- READ `game/ui/structure_decision.gd` lines 1249-1293
- GREP `{"pattern": "func _configure_confirm_button|func _confirm|func _select", "path": "game/ui/structure_decision.gd", "limit": 20}`

```
Found 3 matches
game/ui/structure_decision.gd:
  Line 663: func _configure_confirm_button(view: Dictionary, rows: Array) -> void:

  Line 2289: func _select(index: int) -> void:

  Line 2324: func _confirm() -> void:
```
- READ `game/ui/structure_decision.gd` lines 663-722
- READ `game/ui/structure_decision.gd` lines 2289-2358
- GREP `{"pattern": "\"ev3_choose\"|\"ev3_maybe\"|\"ev3_later\"|\"ev3_silence\"|\"ev3_delayed_fired\"|\"ev3_letter\"|\"ev3_extra_choice\"", "path": "game/scripts/locale/tr.json", "limit": 20}`

```
Found 7 matches
game/scripts/locale/tr.json:
  Line 3205:     "ev3_letter": "Kale mektubu",

  Line 3206:     "ev3_choose": "Seç",

  Line 3410:     "ev3_delayed_fired": "{event}: {what}",

  Line 3411:     "ev3_silence": "Cevapsız kalırsa: {what}",

  Line 3412:     "ev3_maybe": "Olası: {what}",

  Line 3413:     "ev3_later": "{n} dalga sonra: {what}",

  Line 3414:     "ev3_extra_choice": "Kaynakları topla",
```
- GREP `{"pattern": "\"ev3_choose\"|\"ev3_maybe\"|\"ev3_later\"|\"ev3_silence\"|\"ev3_delayed_fired\"|\"ev3_letter\"|\"ev3_extra_choice\"", "path": "game/scripts/locale/en.json", "limit": 20}`

```
Found 7 matches
game/scripts/locale/en.json:
  Line 3205:     "ev3_letter": "Castle letter",

  Line 3206:     "ev3_choose": "Choose",

  Line 3410:     "ev3_delayed_fired": "{event}: {what}",

  Line 3411:     "ev3_silence": "If left unanswered: {what}",

  Line 3412:     "ev3_maybe": "Possible: {what}",

  Line 3413:     "ev3_later": "In {n} waves: {what}",

  Line 3414:     "ev3_extra_choice": "Gather resources",
```
- GREP `{"pattern": "\"event\":", "path": "game/data/events_v1.json", "limit": 30}`

```
Found 5 matches
game/data/events_v1.json:
  Line 211:               "event": "refugees_gift",

  Line 273:               "event": "thief_debt",

  Line 471:               "event": "smuggler_raid",

  Line 651:               "event": "tribe_warband",

  Line 853:               "event": "deserter_secret",
```
- READ `game/data/events_v1.json` lines 531-615
- GREP `{"pattern": "\"ev3_out_", "path": "game/scripts/locale/tr.json", "limit": 40}`

```
Found 26 matches
game/scripts/locale/tr.json:
  Line 3242:     "ev3_out_g3_rune": "G3 rün",

  Line 3243:     "ev3_out_rare_artifact": "Nadir eser",

  Line 3244:     "ev3_out_stones_15": "+15 taş",

  Line 3245:     "ev3_out_empty_chest": "Boş sandık",

  Line 3246:     "ev3_out_rift_1_safe": "+10 taş",

  Line 3247:     "ev3_out_rift_1_hurt": "+10 taş · kale −2 can",

  Line 3248:     "ev3_out_rift_2_safe": "G2 rün",

  Line 3249:     "ev3_out_rift_2_hurt": "G2 rün · kale −3 can",

  Line 3250:     "ev3_out_rift_3_safe": "Nadir eser teklifi",

  Line 3251:     "ev3_out_rift_3_hurt": "Nadir eser teklifi · kale −4 can",

  Line 3471:     "ev3_out_caravan_0_0": "G3 rün",

  Line 3472:     "ev3_out_caravan_0_1": "Nadir eser",

  Line 3473:     "ev3_out_caravan_0_2": "+15 taş",

  Line 3474:     "ev3_out_caravan_0_3": "Boş sandık",

… (23 more lines)
```
- GREP `{"pattern": "\"ev3_out_", "path": "game/scripts/locale/en.json", "limit": 40}`

```
Found 26 matches
game/scripts/locale/en.json:
  Line 3242:     "ev3_out_g3_rune": "G3 rune",

  Line 3243:     "ev3_out_rare_artifact": "Rare artifact",

  Line 3244:     "ev3_out_stones_15": "+15 stones",

  Line 3245:     "ev3_out_empty_chest": "Empty chest",

  Line 3246:     "ev3_out_rift_1_safe": "+10 stones",

  Line 3247:     "ev3_out_rift_1_hurt": "+10 stones · castle −2 HP",

  Line 3248:     "ev3_out_rift_2_safe": "G2 rune",

  Line 3249:     "ev3_out_rift_2_hurt": "G2 rune · castle −3 HP",

  Line 3250:     "ev3_out_rift_3_safe": "Rare artifact offer",

  Line 3251:     "ev3_out_rift_3_hurt": "Rare artifact offer · castle −4 HP",

  Line 3471:     "ev3_out_caravan_0_0": "G3 rune",

  Line 3472:     "ev3_out_caravan_0_1": "Rare artifact",

  Line 3473:     "ev3_out_caravan_0_2": "+15 stones",

  Line 3474:     "ev3_out_caravan_0_3": "Empty chest",

… (23 more lines)
```
- GLOB `{"pattern": "tests/test_*v3*.gd", "path": "game"}`

```
game/tests/test_run_v3_director.gd
game/tests/test_mechanics_v3.gd
game/tests/test_layout_v3.gd
game/tests/test_faith_tree_v3.gd
game/tests/test_events_v3.gd
game/tests/test_enemies_v3_director.gd
game/tests/test_enemies_v3.gd
game/tests/test_crit_v3.gd
game/tests/test_crafting_v3_ui.gd
game/tests/test_crafting_v3_runtime.gd
game/tests/test_crafting_v3_minis.gd
game/tests/test_crafting_v3_legacy.gd
game/tests/test_crafting_v3_compiler.gd
game/tests/test_bazaar_v3.gd
game/tests/test_bazaar_ui_v3.gd
game/tests/test_v3_seals.gd
game/tests/test_v3_models.gd
game/tests/test_v3_biomes.gd
game/tests/test_v3_artifacts.gd
game/tests/test_trees_v3.gd
game/tests/test_spec_v3_effects.gd
game/tests/test_run_v3_live.gd
game/tests/test_run_v3_flow.gd
game/tests/test_vfx_v3_batch.gd
game/tests/test_vfx_v3_all.gd
game/tests/test_v3_terrain.gd
game/tests/test_v3_stats.gd
game/tests/test_vfx_v3_fire.gd
```
- GLOB `{"pattern": "tests/test_*court*.gd", "path": "game"}`

```
game/tests/test_castle_court.gd
```
- GREP `{"pattern": "bazaar_closed|seal_preview|prophecy", "path": "game/tests", "limit": 40}`

```
Found 5 matches
game/tests/test_events_v3.gd:
  Line 239: 	# 13. remaining ledger effects: map_buff, seal_preview, faith, graft_coupon, wave_preview, map_element, mana + next_map_mult cost

  Line 245: 	t.check(ev.choose("prophecy", 0), "prophecy seal_preview + faith")

  Line 246: 	var seals := ev.ledger_take("seal_preview")

  Line 247: 	t.check(seals.size() == 1 and int(seals[0].params.extra_choices) == 1, "seal_preview taken from ledger")


game/tests/test_playtest_1209_ui.gd:
  Line 63: 	for kid in ["tier", "seal_fast_swarm", "seal_shield_escort", "seal_double_champion", "seal_no_terrain", "seal_night", "seal_bazaar_closed", "seal_castle15", "faith"]:
```
- READ `game/tests/test_v3_seals.gd` lines 1-513
- READ `game/scripts/game.gd` lines 1405-1449
- GREP `{"pattern": "\"bz4_merchant_", "path": "game/scripts/locale/tr.json", "limit": 30}`

```
Found 7 matches
game/scripts/locale/tr.json:
  Line 3769:     "bz4_merchant_tower_merchant": "Kule Tüccarı",

  Line 3770:     "bz4_merchant_rune_merchant": "Rün Tüccarı",

  Line 3771:     "bz4_merchant_money_changer": "Dövizci",

  Line 3772:     "bz4_merchant_packer": "Paketçi",

  Line 3773:     "bz4_merchant_gambler": "Kumarbaz",

  Line 3774:     "bz4_merchant_priest": "Rahip",

  Line 3775:     "bz4_merchant_blacksmith": "Demirci",
```
- GREP `{"pattern": "\"bz4_merchant_", "path": "game/scripts/locale/en.json", "limit": 30}`

```
Found 7 matches
game/scripts/locale/en.json:
  Line 3769:     "bz4_merchant_tower_merchant": "Tower Merchant",

  Line 3770:     "bz4_merchant_rune_merchant": "Rune Merchant",

  Line 3771:     "bz4_merchant_money_changer": "Money Changer",

  Line 3772:     "bz4_merchant_packer": "Packer",

  Line 3773:     "bz4_merchant_gambler": "Gambler",

  Line 3774:     "bz4_merchant_priest": "Priest",

  Line 3775:     "bz4_merchant_blacksmith": "Blacksmith",
```
- GREP `{"pattern": "v3_castle_runes|castle_rune|rune_categories|v3_merchants", "path": "game/ui", "include": "*.gd", "limit": 60}`

```
Found 9 matches
game/ui/hud_refresh.gd:
  Line 102: 			var cost: int = g.castle_rune_price(rid, hud.shop_grade)


game/ui/hud_pages.gd:
  Line 46: 		if not hud.game.castle_rune_open(rid):

  Line 50: 		button.setup({"rune": rid, "grade": hud.shop_grade, "grafts": {}}, hud.game.castle_rune_price(rid, hud.shop_grade))

  Line 92: 		button.set_grade(g, hud.game.castle_rune_price(rid, g))


game/ui/rune_offer_v8.gd:
  Line 40: 	var cost: int = hud.game.castle_rune_price(str(node.rune), int(node.get("grade", 1)))


game/ui/merchant_panel.gd:
  Line 583: 		for m: Dictionary in hud.game.merchants.v3_merchants():

  Line 600: 	for m: Dictionary in hud.game.merchants.v3_merchants():

  Line 698: 	var sig := JSON.stringify([merchant_id, g.merchants.v3_catalogue(), g.merchants.v3_showcase(), g.merchants.v3_merchants(),

  Line 1405: 	for r: Dictionary in g.merchants.v3_merchants():
```
- READ `game/ui/hud_pages.gd` lines 20-129
- GREP `{"pattern": "v3|events|ledger", "path": "game/scripts/save_codec.gd", "limit": 60}`

```
Found 9 matches
game/scripts/save_codec.gd:
  Line 98: 		# run v3 strip maps run the roads director too, so their camp boss keys look like roads_v1 ones

  Line 99: 		var roads_v1: bool = modifiers is Dictionary and (modifiers.get("roads_v1", false) == true or modifiers.get("run_v3", false) == true)

  Line 117: 		return "damaged damage ledger"

  Line 142: 		var v3_save: bool = d.get("run", {}).get("modifiers", {}).get("run_v3", false) == true

  Line 143: 		if roads_save and (director_save or d.camps.has("states")) and not _director_camps(d.camps, v3_save): return "damaged director camps"

  Line 582: ## Run v3 strip maps (docs/design/RUN_V3_MASTER_PLAN.md) hold 1-2 camps and a boss camp attacks 6 times.

  Line 583: static func _director_camps(blob: Dictionary, v3 := false) -> bool:

  Line 586: 	var camp_range := range(1, 3) if v3 else range(7, 11)

  Line 587: 	var max_attacks := 6 if v3 else 5
```
- GREP `{"pattern": "castle_mint_exchange|mint_exchange|mint_offer|MintOffer", "path": "game/scripts", "include": "*.gd", "limit": 40}`

```
Found 11 matches
game/scripts/merchants.gd:
  Line 578: func _mint_offer() -> Dictionary:

  Line 580: 	return {"id": "castle_mint_exchange", "type": "mint_exchange", "price": game.artifacts.mint_price(),

  Line 595: 		out.append(_mint_offer())

  Line 598: func buy_mint_exchange() -> bool:

  Line 613: 	game.runlog.add("merchant_buy", {"merchant": "castle", "type": "mint_exchange", "currency": "mana", "price": cost, "item": "stone"})

  Line 630: 	if o.is_empty() or o.sold or str(o.get("type", "")) == "mint_exchange":

  Line 797: 	if o.get("type") == "mint_exchange":

  Line 807: 	if o.sold or o.type in ["artifact", "mint_exchange"]:

  Line 858: 	if o.type == "mint_exchange":

  Line 879: 	if o.type == "mint_exchange":

  Line 880: 		return buy_mint_exchange()
```
- READ `game/scripts/merchants.gd` lines 570-619
- GREP `{"pattern": "func open_merchant", "path": "game", "include": "*.gd", "limit": 10}`

```
Found 2 matches
game/scripts/game.gd:
  Line 3484: func open_merchant(id := "castle") -> void:


game/ui/hud.gd:
  Line 987: func open_merchant(id := "castle", guided := false) -> void:
```
- GREP `{"pattern": "court", "path": "game/tests", "include": "*.gd", "limit": 40}`

```
Found 2 matches
game/tests/test_castle_court.gd:
  Line 2: ## Run v3 castle court (user 9 Dec 2026): only letter-event groups build castle wings (temple letters -> temple, mine /

  Line 5: const Court := preload("res://scripts/castle_court.gd")
```
- GREP `{"pattern": "\"path\"|path\\[|\\bpath\\b", "path": "game/scripts/world/strip_gen.gd", "limit": 40}`

```
Found 6 matches
game/scripts/world/strip_gen.gd:
  Line 118: 	var path: Array[Vector2i] = camps[0].route.duplicate()

  Line 344: 	for cell: Vector2i in path:

  Line 370: 		"spawn": path[0],

  Line 372: 		"path": path,

  Line 378: 		"path_len": path.size(),

  Line 853: 			# Prefer positions 2..5 tiles from the road so high-ground towers cover the path.
```
- GREP `{"pattern": "func take_cell|buildable_all|func clear_decor|func release_cell", "path": "game/scripts/world_builder.gd", "limit": 20}`

```
Found 7 matches
game/scripts/world_builder.gd:
  Line 35: var buildable_all: Dictionary = {}    # every buildable cell; `buildable` = the explored ones

  Line 123: 		buildable_all[c] = true

  Line 151: 	return buildable_all.has(c) and (vis == null or vis.is_explored(c))

  Line 160: func release_cell(c: Vector2i) -> void:

  Line 167: 	for c in buildable_all:

  Line 407: func clear_decor(c: Vector2i) -> void:

  Line 416: func take_cell(c: Vector2i) -> void:
```
- READ `game/scripts/world_builder.gd` lines 400-423
- GREP `{"pattern": "\"type\": \"faith\"", "path": "game/data/events_v1.json", "limit": 20}`

```
Found 3 matches
game/data/events_v1.json:
  Line 1031:               "type": "faith",

  Line 1045:               "type": "faith",

  Line 1180:               "type": "faith",
```
- GREP `{"pattern": "\"type\": \"map_element\"|\"type\": \"wave_preview\"|\"type\": \"graft_coupon\"|\"type\": \"seal_preview\"|\"type\": \"pack\"", "path": "game/data/events_v1.json", "limit": 40}`

```
Found 12 matches
game/data/events_v1.json:
  Line 151:               "type": "pack",

  Line 436:               "type": "pack",

  Line 452:               "type": "pack",

  Line 794:               "type": "wave_preview",

  Line 1027:               "type": "seal_preview",

  Line 1076:               "type": "graft_coupon",

  Line 1349:               "type": "map_element",

  Line 1390:               "type": "pack",

  Line 1482:               "type": "graft_coupon",

  Line 2080:               "type": "pack",

  Line 2274:               "type": "pack",

  Line 2495:               "type": "pack",
```
- READ `game/scripts/bazaar_v3.gd` lines 475-519
- GREP `{"pattern": "events|letter", "path": "game/tests/test_run_v3_flow.gd", "limit": 30}`

```
No matches found
```
- GREP `{"pattern": "events|letter", "path": "game/tests/test_run_v3_live.gd", "limit": 30}`

```
No matches found
```
- READ `game/tests/v3_run_smoke.gd` lines 1-143
- GREP `{"pattern": "\"type\": \"catalogue_line\"|\"type\": \"catalogue_capacity\"", "path": "game/data/events_v1.json", "limit": 20}`

```
No matches found
```
- GREP `{"pattern": "catalogue_line|catalogue_capacity", "path": "game/scripts", "include": "*.gd", "limit": 40}`

```
Found 9 matches
game/scripts/merchants.gd:
  Line 1389: func catalogue_capacity() -> int:


game/scripts/events.gd:
  Line 16: 	"catalogue_line",

  Line 17: 	"catalogue_capacity",

  Line 732: 		"catalogue_line", "catalogue_capacity":

  Line 1486: 		"catalogue_line", "catalogue_capacity", "resident_capacity", "merchant_visit", "resident_restock", "exchange_rate", "free_dismantle", "merchant_chest", "rune_category": return "shop"

  Line 1576: 		"catalogue_line":

  Line 1577: 			return [{"text": T.t("ev3_fx_catalogue_line", {"n": int(eff.get("delta", 1))}), "tone": "gain", "icon": icon}]

  Line 1578: 		"catalogue_capacity":

  Line 1579: 			return [{"text": T.t("ev3_fx_catalogue_capacity", {"n": int(eff.get("delta", 1))}), "tone": "gain", "icon": icon}]
```
- READ `game/scripts/meta/faith_tree.gd` lines 1-90
- GREP `{"pattern": "^## |^### ", "path": "game/docs/design/run_v3/BALANCE.md", "limit": 60}`

```
Found 16 matches
game/docs/design/run_v3/BALANCE.md:
  Line 14: ## 1. Referans gerçekler (veriden)

  Line 31: ## 2. Koşu ve harita sayıları

  Line 48: ## 3. Düşmanlar

  Line 50: ### 3.1 Türler

  Line 69: ### 3.2 Elit ve şampiyon

  Line 83: ### 3.3 Kademe ölçeği

  Line 98: ## 4. Dalga bütçeleri (kademe 1)

  Line 121: ## 5. Ekonomi (K13, K18, K25)

  Line 123: ### 5.1 Kurallar

  Line 128: ### 5.2 Gelir

  Line 144: ### 5.3 Giderler

  Line 163: ### 5.4 Ölçek kontrolü (kademe 1, B1-H1, akıl yürütme)

  Line 181: ## 6. Lanetler (K26)

  Line 205: ## 7. İnanç

… (3 more lines)
```
- READ `game/docs/design/run_v3/BALANCE.md` lines 181-250
- GREP `{"pattern": "next_map_mult", "path": "game/data/events_v1.json", "limit": 20}`

```
Found 5 matches
game/data/events_v1.json:
  Line 168:               "type": "next_map_mult",

  Line 178:           "type": "next_map_mult",

  Line 267:               "type": "next_map_mult",

  Line 1407:               "type": "next_map_mult",

  Line 1417:           "type": "next_map_mult",
```
- GREP `{"pattern": "seal_mult", "path": "game/scripts", "include": "*.gd", "limit": 30}`

```
Found 5 matches
game/scripts/run_v3.gd:
  Line 265: static func faith_of(kind: String, k: int, seal_mult: float = 1.0) -> float:

  Line 266: 	return float(cfg().bestiary.faith.get(kind, 1.0)) * faith_mult(k) * seal_mult


game/scripts/game.gd:
  Line 1563: 	v["seal_mult"] = 1.0 + float(seal.get("reward", 0.0))


game/scripts/enemy_camps.gd:
  Line 366: 		var fa := RunV3.faith_of(kind, game.v3_tier(), float(game.v3_state().get("seal_mult", 1.0)))

  Line 367: 		if elite: fa = float(RunV3.cfg().wave.elite.faith) * RunV3.faith_mult(game.v3_tier()) * float(game.v3_state().get("seal_mult", 1.0))
```
- READ `game/scripts/game.gd` lines 1385-1454
- GREP `{"pattern": "castle_max|castle_hp", "path": "game/scripts/save_system.gd", "limit": 20}`

```
Found 5 matches
game/scripts/save_system.gd:
  Line 53: 		"mana": game.mana, "stones": game.stones, "castle_hp": game.castle_hp,

  Line 421: 		"wallet": {"mana": float(d.mana), "stones": int(d.stones), "castle_hp": int(d.castle_hp)}}

  Line 531: 	game.castle_hp = state.wallet.castle_hp

  Line 562: 	game.castle_max = maxi(1, roundi(float(game.spec.economy.start.castle_hp) * game.structures.modifier("castle")) + (int(preload("res://scripts/artifacts.gd").data().artifacts.S04.params.castle_hp_add) if "S04" in decoded.artifacts.get("ids", []) else 0))

  Line 563: 	game.castle_hp = mini(game.castle_hp, game.castle_max)
```
- READ `game/scripts/save_system.gd` lines 510-579
- GREP `{"pattern": "\"castle_hp\"", "path": "game/data/rune_mechanics_v1.json", "limit": 20}`

```
Found 1 matches
game/data/rune_mechanics_v1.json:
  Line 620:    "castle_hp": 20
```
- GREP `{"pattern": "v3_seal_reward_full|v3_seal_enemy_tier|v3_seal_tier", "path": "game/scripts/locale/tr.json", "limit": 20}`

```
Found 3 matches
game/scripts/locale/tr.json:
  Line 3176:     "v3_seal_tier": "Kademe +{n}",

  Line 3721:     "v3_seal_enemy_tier": "Düşman gücü: Kademe {n}",

  Line 3724:     "v3_seal_reward_full": "Ödül: +%{n} mana, taş ve İnanç",
```
- GREP `{"pattern": "v3_seal_reward_full|v3_seal_enemy_tier", "path": "game/scripts/locale/en.json", "limit": 20}`

```
Found 2 matches
game/scripts/locale/en.json:
  Line 3721:     "v3_seal_enemy_tier": "Enemy strength: Tier {n}",

  Line 3724:     "v3_seal_reward_full": "Reward: +{n}% mana, stones and Faith",
```
- GREP `{"pattern": "\\bfree\\b|\"free\"", "path": "game/scripts/bazaar_v3.gd", "limit": 40}`

```
Found 2 matches
game/scripts/bazaar_v3.gd:
  Line 1110: func _add_chest(kind: String, size: String, archetype: String, free := false) -> void:

  Line 1113: 		"kind": kind, "size": size, "sold": false, "free": free})
```
- READ `game/ui/v3_transition.gd` lines 1-232
- GREP `{"pattern": "\"v3_seal_name_t|\"v3_seal_plain|\"v3_seal_desc_", "path": "game/scripts/locale/tr.json", "limit": 40}`

```
Found 13 matches
game/scripts/locale/tr.json:
  Line 3175:     "v3_seal_plain": "Sade Mühür",

  Line 3718:     "v3_seal_name_t0": "Sınama Mührü",

  Line 3719:     "v3_seal_name_t1": "Zorlu Mühür",

  Line 3720:     "v3_seal_name_t2": "Kıyamet Mührü",

  Line 3725:     "v3_seal_desc_hp30": "Düşmanların canı %30 fazla.",

  Line 3726:     "v3_seal_desc_fast_swarm": "Hızlı Sürü: açılış dalgalarında koşucular 2 kat.",

  Line 3727:     "v3_seal_desc_shield_escort": "Kalkanlı Muhafız: şampiyonun yanında 2 kalkanlı asker.",

  Line 3728:     "v3_seal_desc_double_champion": "Çifte Şampiyon: her kamptan 2 şampiyon çıkar.",

  Line 3729:     "v3_seal_desc_two_entries": "İki Giriş: düşmanlar iki ayrı yoldan saldırır.",

  Line 3730:     "v3_seal_desc_castle15": "Kırılgan Kale: kale bu haritada 15 canla başlar.",

  Line 3731:     "v3_seal_desc_bazaar_closed": "Kapalı Çarşı: kale tezgâhı ve gezgin tüccar kapalı.",

  Line 3732:     "v3_seal_desc_night": "Gece: tüm kulelerin menzili 0,5 karo kısalır.",

  Line 3733:     "v3_seal_desc_no_terrain": "Arazisiz: haritada yükselti ve su yok.",
```
- GREP `{"pattern": "func _add\\(|func _base_button|set_meta\\(\"choice\"", "path": "game/ui/structure_decision.gd", "limit": 20}`

```
Found 3 matches
game/ui/structure_decision.gd:
  Line 922: func _add(button: Button) -> void:

  Line 948: func _base_button(row: Dictionary, choice: int) -> Button:

  Line 954: 	button.set_meta("choice", choice)
```
- GREP `{"pattern": "ledger", "path": "game/ui", "include": "*.gd", "limit": 40}`

```
Found 19 matches
game/ui/tower_details.gd:
  Line 8: ## The ledger's `body` field still carries the direct hit (combat.gd is the damage-audit session's area), so it is

  Line 10: ## Per-rune attribution (round 4): the damage audit landed on the main project as C1–C4/A1 — the live ledger

  Line 231: 	var r: Dictionary = g.damage_ledger.row(t.tid, scope) if g.damage_ledger != null else {}

  Line 281: 	# C1–C4/A1: the live ledger carries `cc` {kind: {count, seconds}}, `cc_by_rune` {family: {kind: count}}

  Line 425: 	return preload("res://scripts/damage_ledger.gd").ability_label(g, uid)


game/ui/meta_menu.gd:
  Line 829: 	led_v.add_child(RU.section_head(T.t("acc_ledger"), "", "harvest", 16))

  Line 830: 	var recents: Array = account.recent_ledger(5)

  Line 841: 			var tr_lbl := T.t("ledger_" + src)

  Line 842: 			var disp := tr_lbl if tr_lbl != "ledger_" + src else src


game/ui/damage_report.gd:
  Line 6: ## Reads scripts/damage_ledger.gd only. Art: existing Penpot skin (hud8_tower frame, well boxes, bar textures).

  Line 163: 	if hud == null or hud.game == null or hud.game.damage_ledger == null:

  Line 169: 		rows.append([t, g.damage_ledger.row(t.tid, "wave"), g.damage_ledger.row(t.tid, "run")])

… (19 more lines)
```
- GREP `{"pattern": "ledger", "path": "game/scripts", "include": "*.gd", "limit": 60}`

```
Found 60 matches
game/scripts/run_log.gd:
  Line 8: ##   wave_start (planned enemy kinds) · wave_end (per tower: the damage ledger's wave row — total / real / overkill /

  Line 12: ## Per-hit events are never written (the ledger already aggregates them), so the cost is a few rows per wave.

  Line 130: 		var r: Dictionary = game.damage_ledger.row(int(t.tid), "wave")


game/scripts/minis.gd:
  Line 382: 		combat.ledger.cc(tower, "stun", d, uid)            # VN3 audit C4: the golem's hold is the tower's control

  Line 383: 		combat.ledger.cc(tower, "slow", 1.0, uid)

  Line 407: 					combat.ledger.cc(int(ctx.tower), "stun", qd, quake_uid)


game/scripts/damage_ledger.gd:
  Line 2: ## Live damage ledger for the HUD damage panel and the tower "Extra Details" window (VN3-5c/5d, 2026-11-18).

  Line 182: ## D9 (H10): Resolve any ledger ability uid to a clean, localized player-facing label with zero raw IDs.


game/scripts/v3_artifacts.gd:
  Line 565: 			cb.ledger.cc(int(ctx.tower), "stun", sd, str(o.get("uid", "")))

  Line 699: 				cb.ledger.cc(int(t.tid), "stun", sd, "v3.heavy_hammer")


game/scripts/combat_statuses.gd:
… (118 more lines)
```
- GREP `{"pattern": "kanat|kale|castle|EV_M", "path": "game/docs/design/run_v3/TREE.md", "limit": 40}`

```
Found 2 matches
game/docs/design/run_v3/TREE.md:
  Line 132: | 2 | k kale + 2 can |

  Line 142: | 12 | k kale + 2 can |
```
- GREP `{"pattern": "mektup|Mektup|letter|Letter|avlu|Avlu|court|Court|tapınak|Tapınak|maden|Maden", "path": "game/docs/design/run_v3/PLAYTEST_2026-12-09.md", "limit": 60}`

```
Found 1 matches
game/docs/design/run_v3/PLAYTEST_2026-12-09.md:
  Line 110: "Yok say" kartı ve "Vazgeç" düğmesi **yok**. X/Esc paneli kapatır, mektup sol üstte bekler.
```
- READ `game/docs/design/run_v3/PLAYTEST_2026-12-09.md` lines 90-149
- GREP `{"pattern": "func in_map", "path": "game/scripts/game.gd", "limit": 10}`

```
Found 1 matches
game/scripts/game.gd:
  Line 800: func in_map(c: Vector2i) -> bool:
```
- READ `game/scripts/game.gd` lines 795-814
- GREP `{"pattern": "capacity|resident|yerleş", "path": "game/ui/merchant_panel.gd", "limit": 40}`

```
Found 7 matches
game/ui/merchant_panel.gd:
  Line 699: 		g.merchants.v3_capacity(), g.stones, roundi(g.mana), _v3_replace_pending, T.lang])

  Line 796: 	# Empty stall capacity shown as dim empty card frames (never overflow panel: cap empty cards cleanly)

  Line 1362: ## Merchants v4 (MERCHANTS_V4 §2): the merchant's own trait, and "Add to castle" for the whole merchant (a resident stays,

  Line 1363: ## restocks every map and sells without the visitor premium). A full castle asks which resident leaves.

  Line 1380: 	if bool(m.get("resident", false)):

  Line 1381: 		row.add_child(S.label(T.t("bz4_resident"), 13, Tokens.color("color.bone.50"), "bold"))

  Line 1406: 		if not bool(r.get("resident", false)):
```
- GREP `{"pattern": "\"bz4_", "path": "game/scripts/locale/tr.json", "limit": 120}`

```
Found 19 matches
game/scripts/locale/tr.json:
  Line 3769:     "bz4_merchant_tower_merchant": "Kule Tüccarı",

  Line 3770:     "bz4_merchant_rune_merchant": "Rün Tüccarı",

  Line 3771:     "bz4_merchant_money_changer": "Dövizci",

  Line 3772:     "bz4_merchant_packer": "Paketçi",

  Line 3773:     "bz4_merchant_gambler": "Kumarbaz",

  Line 3774:     "bz4_merchant_priest": "Rahip",

  Line 3775:     "bz4_merchant_blacksmith": "Demirci",

  Line 3776:     "bz4_add_castle": "Kaleye ekle",

  Line 3777:     "bz4_resident": "Kalede",

  Line 3778:     "bz4_replace_pick": "{name} için yer aç: bir tüccarı çıkar",

  Line 3779:     "bz4_exchange_name": "{n} mana → 1 taş",

  Line 3780:     "bz4_heal_name": "Kaleyi onar +{n}",

  Line 3781:     "bz4_dismantle_name": "Kule sök",

  Line 3782:     "bz4_pick_tower": "Önce sökülecek kuleyi seç.",

… (9 more lines)
```
- GREP `{"pattern": "\"bz4_", "path": "game/scripts/locale/en.json", "limit": 40}`

```
Found 19 matches
game/scripts/locale/en.json:
  Line 3769:     "bz4_merchant_tower_merchant": "Tower Merchant",

  Line 3770:     "bz4_merchant_rune_merchant": "Rune Merchant",

  Line 3771:     "bz4_merchant_money_changer": "Money Changer",

  Line 3772:     "bz4_merchant_packer": "Packer",

  Line 3773:     "bz4_merchant_gambler": "Gambler",

  Line 3774:     "bz4_merchant_priest": "Priest",

  Line 3775:     "bz4_merchant_blacksmith": "Blacksmith",

  Line 3776:     "bz4_add_castle": "Add to castle",

  Line 3777:     "bz4_resident": "In the castle",

  Line 3778:     "bz4_replace_pick": "Make room for {name}: send a merchant away",

  Line 3779:     "bz4_exchange_name": "{n} mana → 1 stone",

  Line 3780:     "bz4_heal_name": "Repair castle +{n}",

  Line 3781:     "bz4_dismantle_name": "Dismantle a tower",

  Line 3782:     "bz4_pick_tower": "Select the tower to dismantle first.",

… (9 more lines)
```
- GREP `{"pattern": "v3_catalogue|v3_showcase|v3_castle_runes|v3_castle_towers", "path": "game", "include": "*.gd", "limit": 60}`

```
Found 24 matches
game/scripts/merchants.gd:
  Line 1381: func v3_catalogue() -> Array:

  Line 1426: func v3_showcase() -> Array:

  Line 1460: func v3_castle_runes() -> Array:

  Line 1464: func v3_castle_towers() -> Array:


game/scripts/game.gd:
  Line 3235: 		return rid in merchants.v3_castle_runes()


game/tests/test_bazaar_v3.gd:
  Line 55: 	t.check(g.merchants.v3_catalogue().is_empty(), "v3_catalogue empty when v3 inactive")

  Line 58: 	t.check(g.merchants.v3_showcase().is_empty(), "v3_showcase empty when v3 inactive")

  Line 60: 	t.check(g.merchants.v3_showcase().is_empty(), "on_champion_killed no-op when v3 inactive")

  Line 75: 		var idx: int = m.v3_showcase().size() - 1

  Line 97: 		var idx: int = m.v3_showcase().size() - 1

  Line 151: 	var runes: Array = g.merchants.v3_castle_runes()

  Line 159: 	runes = g.merchants.v3_castle_runes()

… (27 more lines)
```
- READ `game/ui/merchant_panel.gd` lines 690-839
- READ `game/data/events_v1.json` lines 481-540
- READ `game/ui/structure_decision.gd` lines 1016-1095
- READ `game/data/events_v1.json` lines 1549-1618
- GREP `{"pattern": "selectable|rune_family", "path": "game/ui/structure_decision.gd", "limit": 30}`

```
No matches found
```
- GREP `{"pattern": "rune_family", "path": "game/scripts/structures.gd", "limit": 30}`

```
No matches found
```
- READ `game/scripts/bazaar_v3.gd` lines 300-399
- READ `game/scripts/bazaar_v3.gd` lines 396-455
- GREP `{"pattern": "pack_curses", "path": "game/data/merchants_v3.json", "limit": 10}`

```
Found 1 matches
game/data/merchants_v3.json:
  Line 248:   "pack_curses": {
```
- READ `game/data/merchants_v3.json` lines 239-299
- GREP `{"pattern": "curse", "path": "game/ui/pack_stage.gd", "limit": 40}`

```
No matches found
```
- GREP `{"pattern": "apply_pack_curse", "path": "game", "include": "*.gd", "limit": 20}`

```
Found 2 matches
game/scripts/merchants.gd:
  Line 1010: 			_bazaar_v3().apply_pack_curse(curse_data)


game/scripts/bazaar_v3.gd:
  Line 103: func apply_pack_curse(curse_data: Dictionary) -> void:
```
- READ `game/scripts/merchants.gd` lines 960-1029
- GREP `{"pattern": "cursed_upgrade|\\.curse|\"curse\"", "path": "game/ui", "include": "*.gd", "limit": 40}`

```
Found 30 matches
game/ui/hud_armory.gd:
  Line 87: 		return hud.game.structures.curse_tooltip(id) if sl.get_meta("cursed", false) else hud.game.artifacts.tooltip(id)

  Line 102: 	(slot.get_node("ArtifactName") as Label).text = hud.game.structures.curse_title(id) if cursed else (Artifacts.text(id, "name") if not id.is_empty() else "")


game/ui/structure_decision.gd:
  Line 1054: 		"curse", "hp30": tex = Kit.icon_tight("ui", "skull", tint, 1)

  Line 1173: 			"curse": ic_tint = Tokens.color("color.red.300")

  Line 1471: 	var cursed := row.has("curse")

  Line 1482: 	rs.cursed = cursed

  Line 1908: 	var cursed := inc.has("curse")

  Line 1926: 	rs.cursed = cursed

  Line 1958: 	var is_neg := kind in ["trap", "collapse", "seraph_loss", "curse"]

  Line 2018: 		"curse":

  Line 2368: 			rewards = rewards.filter(func(r): return r.kind != "curse" or r.curse not in before.get("relic", []))

  Line 2371: 		if rewards.any(func(r): return r.kind == "curse"): _open_belt()


game/ui/merchant_panel.gd:
… (37 more lines)
```
- GREP `{"pattern": "curs", "path": "game/ui/card_v8.gd", "limit": 20}`

```
No matches found
```
- GREP `{"pattern": "curs", "path": "game/ui/pack_view.gd", "limit": 20}`

```
Found 1 matches
game/ui/pack_view.gd:
  Line 33: 	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
```
- GREP `{"pattern": "curs", "path": "game/ui/pack_stage.gd", "limit": 20}`

```
Found 2 matches
game/ui/pack_stage.gd:
  Line 420: 	_chest.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

  Line 715: 		# alive cards (pack polish): a slow float, a lift + tilt toward the cursor on hover, the chosen card held up
```
- GREP `{"pattern": "decision", "path": "game/scripts/save_system.gd", "limit": 20}`

```
Found 3 matches
game/scripts/save_system.gd:
  Line 16: ## Format version 9 adds map content revision, structure decisions, curses and relic tokens.

  Line 499: ## There are no admission decisions after this point. Attach the prepared state synchronously.

  Line 508: 		game.hud.structure_decision.relic.hide_view()
```
- GREP `{"pattern": "decision", "path": "game/scripts/meta/meta_rewards.gd", "limit": 20}`

```
No matches found
```
- GREP `{"pattern": "decision", "path": "game/scripts/save_codec.gd", "limit": 30}`

```
Found 10 matches
game/scripts/save_codec.gd:
  Line 37: ## world.content.*.{rights,depth,history.*.depth,      | v1–8: no structure decisions, curses or relic tokens.

  Line 40: ## world.content._structures.decision.rewards.*        |

  Line 167: 		var decision: Dictionary = d.world.content._structures.decision if v >= 9 and d.world.kind == "large" else {}

  Line 168: 		if decision.get("mode") == "curse_replace" and (v < 10 or decision.curses.size() > d.artifacts.ids.size()):

  Line 170: 		if decision.get("mode") == "artifact" and decision.has("merchant"):

  Line 171: 			var m: Dictionary = d.merchants.traveling.get(str(decision.merchant), {})

  Line 172: 			if m.get("archetype") != "artifact_keeper" or bool(m.get("departed", false)): return "missing keeper decision merchant"

  Line 173: 			for i in decision.ids.size():

  Line 174: 				if not m.offers.any(func(o): return o.id == decision.offer_ids[i] and o.get("artifact") == decision.ids[i] and not o.sold): return "bad keeper offer reference"

  Line 506: 		"_structures": {"decision": {"rewards": {"*": REWARD}}}, "*": "content"}},
```
- GREP `{"pattern": "decision", "path": "game/scripts/structures.gd", "limit": 50}`

```
Found 50 matches
game/scripts/structures.gd:
  Line 2: ## One data registry, one persistent transaction/decision protocol for optional map content.

  Line 14: var local_meta: Dictionary = {"bosses": {}, "shown": [], "decision": {}}

  Line 15: var _deferred_decision: Dictionary = {}

  Line 46: ## Both wallets are quoted separately, and the transaction and decision view use this quote.

  Line 133: 	local_meta = {"bosses": {}, "shown": [], "decision": {}}

  Line 148: 		game.world_rt.content["_structures"] = {"bosses": {}, "shown": [], "decision": {}}

  Line 163: 	return not meta().decision.is_empty()

  Line 171: 	if game.hud != null and game.hud.structure_decision != null:

  Line 172: 		game.hud.structure_decision.refresh()

  Line 184: ## Structures replace each other (single decision state); while a chest/pack panel

  Line 185: ## is open a structure decision waits — it opens when the chest resolves.

  Line 188: 		_deferred_decision = d.duplicate(true)

  Line 191: 	meta().decision = d

  Line 198: 	if _deferred_decision.is_empty() or _pack_open():

… (74 more lines)
```
- GREP `{"pattern": "func save_game|can_save|is_open\\(\\)", "path": "game/scripts/game.gd", "limit": 40}`

```
Found 8 matches
game/scripts/game.gd:
  Line 1290: 	if structures.is_open(): return

  Line 1309: 	if wave_state != "build" or wave < camps.last_wave() or structures.is_open(): return

  Line 1511: 	if structures != null and structures.is_open(): return false

  Line 1683: 	if structures != null and structures.is_open(): return

  Line 2833: 	if structures != null and structures.is_open(): return

  Line 2887: 	if structures != null and structures.is_open(): return

  Line 3009: func save_game(path := "") -> bool:

  Line 3072: 	if not dev_map and not is_tutorial() and wave_state == "build" and (structures == null or not structures.is_open()):
```
- READ `game/scripts/game.gd` lines 3000-3089
- GREP `{"pattern": "func open_menu|func close_menu|menu_open|structures.is_open", "path": "game/ui/hud.gd", "limit": 40}`

```
Found 15 matches
game/ui/hud.gd:
  Line 102: var menu_open := false

  Line 552: 	if value and merchant_panel != null and not game.structures.is_open() and (game.intros == null or not game.intros.holding()):

  Line 949: 	if game == null or menu_open or root.get_viewport().gui_get_hovered_control() != null:

  Line 1025: 	if menu_open:

  Line 1097: 	menu_button.tooltip_text = T.t("menu_open")

  Line 1182: 	if on and menu_open:

  Line 1184: 	settings_modal.visible = on and menu_open

  Line 1185: 	if menu_open:

  Line 1203: func open_menu() -> void:

  Line 1207: 	if menu_modal == null or menu_open:

  Line 1212: 	menu_open = true

  Line 1226: func close_menu() -> void:

  Line 1227: 	if not menu_open:

  Line 1230: 	menu_open = false

… (1 more lines)
```
- READ `game/ui/hud.gd` lines 1195-1256
- READ `game/scripts/structures.gd` lines 1-80
- READ `game/scripts/enemy_camps.gd` lines 330-409
- READ `game/scripts/game.gd` lines 2155-2194
- GREP `{"pattern": "artifact_axes", "path": "game", "include": "*.gd", "limit": 20}`

```
Found 7 matches
game/scripts/events.gd:
  Line 441: 				if str(val) not in _owned_artifact_axes():

  Line 1082: func _owned_artifact_axes() -> Array[String]:

  Line 1085: 	for ax in v3.get("artifact_axes", []):

  Line 1137: 		var pa := _owned_artifact_axes()


game/tests/test_events_v3.gd:
  Line 352: 	g.campaign.run["v3"]["artifact_axes"] = ["tick"]

  Line 362: 	g.campaign.run["v3"].erase("artifact_axes")

  Line 387: 	g.campaign.run["v3"].erase("artifact_axes")
```
- GREP `{"pattern": "\\bfree\\b|\"free\"", "path": "game/ui/merchant_panel.gd", "limit": 30}`

```
Found 1 matches
game/ui/merchant_panel.gd:
  Line 250: 	# free cells), so the castle panel keeps its height.
```
- GREP `{"pattern": "\\.curses\\b", "path": "game/scripts", "include": "*.gd", "limit": 40}`

```
Found 34 matches
game/scripts/bazaar_v3.gd:
  Line 109: 	var cdef: Dictionary = cfg().pack_curses.curses.get(cid, {})

  Line 409: 	var table: Dictionary = cfg().pack_curses.curses


game/scripts/artifacts.gd:
  Line 47: 	return _ids.size() + game.structure_run.curses.size()

  Line 50: 	return _ids + game.structure_run.curses

  Line 53: 	var curses: Array = game.structure_run.curses


game/scripts/structures.gd:
  Line 600: 	for id in data().curses:

  Line 601: 		var c: Dictionary = data().curses[id]

  Line 602: 		if game.structure_run.curses.count(id) >= int(c.max_stacks): continue

  Line 616: 	for id in game.structure_run.curses:

  Line 617: 		var c: Dictionary = data().curses[id]

  Line 623: 	for id in game.structure_run.curses:

  Line 624: 		var c: Dictionary = data().curses[id]

… (47 more lines)
```
- GREP `{"pattern": "fallback_stall", "path": "game", "include": "*.gd", "limit": 20}`

```
No matches found
```
- GREP `{"pattern": "rune_price_decay_keep", "path": "game", "include": "*.gd", "limit": 20}`

```
Found 2 matches
game/scripts/economy.gd:
  Line 34: 			for k in ["tower_cost_base", "tower_cost_growth", "tower_price_max_mult", "tower_body_price_mult", "rune_price_growth", "rune_price_max_mult", "rune_price_decay_keep", "tower_price"]:

  Line 95: 	var keep := float(_shop().get("rune_price_decay_keep", 1.0))
```
- GREP `{"pattern": "_continue_director_resolve|director_queue", "path": "game/scripts", "include": "*.gd", "limit": 30}`

```
Found 8 matches
game/scripts/game.gd:
  Line 111: var director_queue: Array = []

  Line 1155: 			_continue_director_resolve()

  Line 1271: 	director_queue = camps.resolve_directed()

  Line 1286: 	_continue_director_resolve()

  Line 1289: func _continue_director_resolve() -> void:

  Line 1291: 	while not director_queue.is_empty():

  Line 1292: 		var offer: Dictionary = director_queue.pop_front()

  Line 3100: 	director_queue.clear()
```
- GREP `{"pattern": "func map_seed", "path": "game/scripts/world/campaign.gd", "limit": 10}`

```
Found 1 matches
game/scripts/world/campaign.gd:
  Line 17: func map_seed(index: int = -1) -> int:
```
- READ `game/scripts/world/campaign.gd` lines 1-50
- GREP `{"pattern": "v3_to_blob|v3_from_blob|\"bazaar\"", "path": "game/scripts", "include": "*.gd", "limit": 30}`

```
Found 6 matches
game/scripts/merchants.gd:
  Line 1110: 		out["bazaar_v3"] = v3_to_blob()

  Line 1124: 		v3_from_blob(blob.bazaar_v3)

  Line 1450: func v3_to_blob() -> Dictionary:

  Line 1454: func v3_from_blob(d: Dictionary) -> void:


game/scripts/game.gd:
  Line 1647: 	var bazaar: Dictionary = merchants.v3_to_blob() if RunV3.active(self) else {}   # run v3: bazaar lines persist

  Line 1652: 		if not bazaar.is_empty(): merchants.v3_from_blob(bazaar)
```
- GREP `{"pattern": "merchants\\.", "path": "game/scripts/save_system.gd", "limit": 30}`

```
Found 6 matches
game/scripts/save_system.gd:
  Line 59: 		"merchants": game.merchants.serialize(),

  Line 80: 		"check_merchants": preload("res://scripts/merchants.gd").check_blob,

  Line 122: 	if not merchants is Dictionary or not merchants.get("castle") is Dictionary:

  Line 124: 	var castle = merchants.castle.get("cell")

  Line 526: 	game.merchants.pending = {}

  Line 624: 	game.merchants.restore(decoded.merchants, decoded.legacy_merchant_stock)
```
- GREP `{"pattern": "category|kategori|castle_rune", "path": "game/ui/meta_menu.gd", "limit": 20}`

```
No matches found
```
- GREP `{"pattern": "audio|sound|play\\(", "path": "game/scripts/events.gd", "limit": 20}`

```
No matches found
```
- GREP `{"pattern": "\"ev3_group_merchants\"", "path": "game/scripts/locale/en.json", "limit": 5}`

```
Found 1 matches
game/scripts/locale/en.json:
  Line 3788:     "ev3_group_merchants": "Merchants",
```
- GREP `{"pattern": "ev3_group_|name_key.*group|groups.*name_key", "path": "game/scripts", "include": "*.gd", "limit": 20}`

```
No matches found
```
- GREP `{"pattern": "castle5_market_cell|market_cell", "path": "game/scripts/merchants.gd", "limit": 20}`

```
Found 1 matches
game/scripts/merchants.gd:
  Line 41: 		var market: Vector2i = preload("res://scripts/world_builder.gd").castle5_market_cell(game.map)
```
- READ `game/scripts/merchants.gd` lines 25-74
- GREP `{"pattern": "kale canı|castle HP|castle_hp", "path": "game/docs/design/RUN_V3_MASTER_PLAN.md", "limit": 40}`

```
No matches found
```
- GREP `{"pattern": "kale canı|castle_hp|kale can", "path": "game/docs/design/run_v3", "limit": 60}`

```
Found 7 matches
game/docs/design/run_v3/PLAYTEST_2026-12-09.md:
  Line 120: Alt kenarda, kartların altında tek satır (yalnız veri varsa): "Cevapsız kalırsa: −2 kale canı" (kehribar).


game/docs/design/run_v3/EVENTS_V2.md:
  Line 23: | Kaçakçı → İhbar et | Kaçakçının İntikamı (olası) | 3 dalga sonra | 30 mana haraç · 3 kale canı ile direnip +6 taş (cevapsız: −3 kale) |

  Line 33:   Kan Ayini'ne "sembolik ayin" (3 kale canı → 3 nadir eserden biri).


game/docs/design/run_v3/EVENTS.md:
  Line 44: - `mana`, `stones`, `castle_hp`.

  Line 49: - Para ve kale: `mana`, `stones`, `castle_hp`, `castle_max_hp_run`.

  Line 60: - `castle_hp_below`, `mana_at_least`, `stones_at_least`.

  Line 102: | Dua | Halk zafer için dua ediyor. | + % 20 İnanç bu harita · + 1 kale canı |
```
- GREP `{"pattern": "kategori|Kategori|category", "path": "game/TODO.md", "limit": 30}`

```
Found 12 matches
game/TODO.md:
  Line 56: - [~] **P4 Kullanıcı (tüccar sistemi v4):** tasarım `docs/design/MERCHANTS_V4.md`; Codex hesap 1 sınıra takıldı, hesap 2 modeli desteklemedi → Claude bitirdi ve birleştirdi: kale rünleri (8 + kategori mektubu), kale kuleleri (4 + harita başı 1, en çok 8), 7 meslek (özellikleri: kur, iyileştirme, havuz), kaleye yerleşme/değiştirme, harita içi fiyat düşüşü yok + gelir ölçeği, kumarbaz sandığı, rahip onarımı, demirci sökmesi (seçili kule), meslek olayları (14) + koşul `resident`, ağaç (Kale Konağı, M4–M6), eski kayıt dönüşümü, arayüz (kale kuleleri, tüccar başı "Kaleye ekle", dolu kalede değiştirme). Hedefli testler 2326/2326; tam koşu sürüyor. — kale tüccarı başta 4 kule + 8 rün; kategori seçimi (8'den fazla rün açılınca); kule/rün/dövizci/paketçi/kumarbaz/rahip/demirci meslekleri, kaleye ekleme (azami sayı ağaçtan); fiyat artışı düşmesin, gelire göre; dövizci kuru rastgele aralık; rahip harita başı mana ile kale canı; eser bekçisi kalkar (eser: boss + paketçi); kumarbaz sandığı her şey çıkabilir; meslek havuzları kale mektuplarına; demirci pahalı kule sökme; çelişen ağaç açıklamaları düzeltilecek.

  Line 217:   - [x] Ağaç tur 2: Neon (`work/tree_round2/NEON.md`) ve C2 (`C2.md`; hesap 2'de güçlü modeller kapalı → hesap 1'de ayrı oturum) B'nin silüetini seçti; Claude kararı ve uygulaması V7 ağaç (`docs/design/SKILL_TREE_V4.md` §6): gövde + Uzmanlık tacı yukarı + Lütuf kökleri aşağı, 3 ana kol, kategori başına düzenli radyal ağaç (yol kesişmesi yok), paylaşılan incelen dallar, dışa akan eğri kenarlar, Lütuf'ta Kuleler/Destekçiler ayrı kök, başlıklar dal uçlarında; sığdırma görünümünde taş çakışması 0 (ölçüldü). Testler: yerleşim 17/17, ağaç 116/116, meta 708/708, Python ağaç 1.299/1.299, üretici --check temiz. GPU `tests/artifacts/tree_shot_v7/`.

  Line 232: - [~] **Kullanıcı (3 Ara ~12:20): "VFX motoru 2'de gerçekten her VFX'i kendi başına yaptın mı, her VFX'i yeniden mi yaptın?"** → Hayır: motor v2 (shader + kit) ve kategori başına tek şablon (element rengiyle) eklendi; GPU çekimleri vuruş/kritik oyun zoom'unda neredeyse görünmez, G1≈G5. Claude tasarımı `docs/design/vfx/VFX_PER_ABILITY_V1.md` (70 yetenek × kendi efekti, boyut tabanları, derece büyümesi); uygulama C2 `work/vfx_abilities` (ağaç eleştirisi bitince otomatik; yalnız çekim aracı için GPU izni), Claude levhaları denetler. Motor v2 (Neon + C1 düzeltmeleri) ana ağaca uygulandı.

  Line 239: - [~] **Kullanıcı (3 Ara ~03:00–04:00): "Skill tree daha okunabilir olsun; PoE2 gibi anlamlı beceriler; düğümler asla üst üste binmesin; metinler/rakamlar düzgün değildi. Sen baştan sona yap, düğümleri değiştirebilirsin." / "Hâlâ üst üste binen yollar var, gerçek dallanma yok, kategoriler iç içe; PoE gibi uzaktan heybetli, yakından kategorili ve düzenli."**

  Line 240:   - [x] Claude: V5 yerleşim — her kategori renkli bir bölge diski + taş başlık plakası; bölge içinde alt dallar ayrı açı dilimlerinde (kesişme yok); Lütuf Kuleler → Kuleler + Destekçiler; kökten ortak ana yollar kapılarda dallanıyor; isimler opak hap içinde; ikincil önkoşul/köprü/dışlama çizgileri yalnız seçili düğümde; dışlama rozeti. GPU çekimleri `tests/artifacts/tree_shot_v5/`.

  Line 242:   - [!] Kullanıcı (3 Ara ~05:00): "PoE2'de böyle mi duruyor, çok kötü olmuş." → V5 (bölge diskleri) ve V6 (otomatik çarklar) yetersiz: içerik 10 ince zincir. Karar: Uzmanlık ağacı PoE tarzı ÇARKLARLA yeniden yazılır (başlangıç halkası; kategori başına 2–3 çark: ortada önemli düğüm + yörüngede 4–6 küçük düğüm, yaylar; dış kenarda anahtar taşlar; komşu kategoriler arasında ağ bağlantıları; mevcut istatistikler; 60 KRP sınırı aynı; kayıt göçü + iade). Tasarım `docs/design/SKILL_TREE_V4.md` §5.

  Line 573: - [x] Kullanıcı: "biraz daha anlaşılır olabilir hâlâ; belki biraz daha detay eklenerek, çok az." → `sforge.build` artık voksel düzeyinde boyuyor; "fine" parçalar YARIM hücre (küçük okunur işaretler, ana kütleler yine kalın). Okunmayan 7 yapıya az detay: seraph paranın ortasındaki açık delik (portal gibi okunuyordu) yerine kabartmalı yüz + yere saçılmış paralar, zarlara nokta, gezgin ocakta kısa belli boynuzlu örs (top namlusu gibi okunuyordu) + tekerlek göbekleri + soba kapısı, mağarada kazma + cevher damarları, barikatta sivri kazık uçları, küçük çadır yarım hücre basamaklı düzgün A çatı (önce "taht" sanıldı), kadeh sapı/ayağı + taç dişleri. Kör test 4: gezgin ocak → "demirhane, onar/geliştir" ✓, barikat → "ahşap tahkimat" ✓, mağara → "höyük/zindan girişi" (yakın), kalıntı tüccarı → "büyü dükkânı" (yakın); kumarbaz ve seraph kategori doğru (dükkân/tapınak) ama kumar okunmuyor. Son hal `production/exports/structures/v3/`, oyun içi `work/structure_forge/sheets/ingame_v3_all.png`.

  Line 661: - [ ] Sonraki: kapsama önizlemesi + aura/Sarsıntı VFX, gövde siluetleri, kale rafında Attacker/Supporter kategorileri, kart metinleri, Python referansı, denge ölçümü.

  Line 1231: - [x] AG23 (kullanıcı, 2026-11-03, PC yine çöktü): taşmaları düzelt (epic / legendary köşe braketleri kart dışına taşıyor, döndürülmüş SOLD damgası kırpılıyor); "mana stone · goes to the armory" gibi yardımcı alt yazılar istenmiyor; ritüelde sarı seçim çerçevesi kötü → oyunun kenar vurgusu (border highlight); legendary arka ışık fikri iyi ama uygulaması kötü → yeniden; Penpot düzeni: gereksizler arşive, stil sayfası, token ve bileşenler kategorize, kararlarımıza göre güncelle; silinmiş görünen craft alanı geri kurulsun ve devam — kullanıcı: paket yüksekliği artsın, siyah isim levhası bant / mühürle çakışıyor → paket 129×196 (levha ile bant arası 20 px) — yapıldı: taşmalar (braketler kart içinde, damga kutusuna sığar), ritüelde sarı çerçeve yerine kenar vurgusu + yumuşak legendary ışınları, yardımcı alt yazılar kaldırıldı (S2–S5), craft arenası katmanlı oymalı sürüme geri kuruldu (yuvalar sekizgenin içinde, r = 100), token kategorileri (rc.v8: Surface / Ink / Accent / Currency / Magic / Select / Size; tür renkleri kaldırıldı), bileşenler "Card / …" ve "Overlay / …" altında, eski parçalar "Legacy (game v7)" / "Archive" olarak ayrıldı, "01 Foundations" sayfasında stil sayfası, kit8a–e sayfaları tek SVG ile hafif dışa aktarım — ✔ taşmalar ve alt yazılar kapandı (durum düzeltildi 2026-11-04)

  Line 1328: ## AN — Taş dili ince ayarı, katmanlar, ölçek, kamp sırası, tüccar kategorileri (kullanıcı, 2026-11-04)

  Line 1339: - [x] AN11 Her tüccarda garanti tekil ürünler (kule / rün) olsun; paketler kule paketleri ve rün (pasif) paketleri olarak kategorize; her tüccarda hepsi olmak zorunda değil ama okunabilirlik için içerik kategorili, boş kategori başlığı hiç görünmesin — Codex c2 `work/merchant_cats/` — c2 birleştirildi: her arketipte garanti tekiller (`single_guarantee`), sıra Rünler → Kuleler → Kule paketleri | Rün paketleri, boş kategori başlığı ve boşluğu hiç yok, taş kotası tam eşit; başsız 7619/7619

  Line 1872: - [x] Kullanıcı (22 Kas ~11:05): "Modelleri denetlemesi için opencode GLM 5.3 ayarla; VFX'leri onun eleştirilerine göre düzenle; mükemmel/profesyonel olana kadar döngüye girin". Kurulum: `tools/agents/vfx_critic/critic.sh` (kontak sayfaları `make_sheets.py`; GLM 5.3 sırası opencode-go → opencode zen → openrouter; hepsi kota/kredi engelinde ise Codex c1 gpt-6.1-sol görüntülü yedek; çıktı `work/vfx_critic/r<N>/CRITIQUE.md`, ilk satır VERDICT). 22 Kas 11:00 durumu: GLM'in üç yolu da hesap tarafından engelli (Go haftalık limit doldu / Zen bakiye yok / OpenRouter kredisi 1435 token) → döngü şimdilik Codex eleştirmeniyle; GLM açılınca otomatik GLM'e döner. — **22 Kas akşam:** GLM'in üç yolu da kota/kredi yüzünden kapalı (Go haftalık limit, Zen bakiye 0, OpenRouter kredi ~1.300 token); eleştirmen c1 kotası bitince otomatik Codex c2'ye geçiyor. Turlar: r20 6/7/6/6 → r21 4/5/3/5 (glow düzlemleri gizlendi ama halka zemin mesh'iydi) → r22 6/7/5/7 (paketlerin kendi toon modu `edge_hardness=1` + düşük emisyon tüm paket katmanlarında, içi boş meteor halkası, sivri alan dişleri, damla biçimli bulaşma paketleri). Yeni genel PackFX seçenekleri: `hide` (sahne alt düğümünü çizme), `params` (shader parametresi). → r23 5/6/5/6 → r24 7/7/5/7 → r25 6/7/5/6 → r26 7/7/6/7 (en iyi) → r27 6/6/4/6 (gerileme: ateş alanı boş, dev zehir/kan lekeleri — düzeltildi) → r28 7/6/5/7. Eklenenler: opak kaya/buz yongaları (kit `rocks` katmanı), ateş halkası tamamen kalktı, alan düğümleri `hide`/`params`, sahne kamerası kule/volkan çekimlerini ortalıyor. Puanlar 6–7'de yatay; sıradaki: alan lekelerinde iki ton, lav çatlakları, durum ipuçları (en zayıf kategori, 5). — **23 Kas 00:00 (başsız Claude):** r32 7/6/5/5 sonrası Claude döngüsü durduruldu; kullanıcının 23:55 kararıyla VFX cilası iki Codex'te (`work/vfx_rebuild`: c1 uygular, c2 eleştirir, sıfırdan). Claude birleştirip kabul edecek. — **23 Kas 12:45 (Claude C7):** bu eleştirmen döngüsü kapandı; yerini `vfx_rebuild` aldı (aşağıdaki 23 Kas kayıtları).
```
- GREP `{"pattern": "_seal_view|open_seal|v3_seal_offers|seal_tier|v3_seal_reward_full", "path": "game/tests", "limit": 40}`

```
Found 3 matches
game/tests/ui/capture_playtest_1209.gd:
  Line 136: 	game.structures.open_seal()


game/tests/test_run_v3_flow.gd:
  Line 73: 	t.check(game.structures.open_seal(), "seal panel opens", "")


game/tests/test_playtest_1209_ui.gd:
  Line 134: 	g.structures.open_seal()
```
- READ `game/tests/test_run_v3_flow.gd` lines 55-103
- GREP `{"pattern": "castle_max", "path": "game/tests", "include": "*.gd", "limit": 40}`

```
Found 37 matches
game/tests/test_events_v3.gd:
  Line 135: 	g.castle_max = 20

  Line 169: 	g.castle_max = 20

  Line 171: 	t.check(g.castle_hp == 25 and g.castle_max == 25, "wall_repair raised hp and temp max to 25")

  Line 173: 	t.check(g.castle_max == 20 and g.castle_hp == 20, "temp_max reverted on map end")

  Line 177: 	g.castle_max = 20

  Line 181: 	# 6. castle_max_hp_run (+3 and -4)

  Line 183: 	t.check(g.castle_max == 23 and g.castle_hp == 20, "stonemasons raised max hp and hp by 3")

  Line 185: 	t.check(g.castle_max == 19, "blood_rite lowered max hp by 4")

  Line 186: 	var max_entries := ev.ledger_take("castle_max_hp_run")

  Line 187: 	t.check(max_entries.size() == 2 and int(max_entries[0].maps_left) == -1, "castle_max_hp_run stored permanently in ledger")

  Line 393: 	g.castle_max = 20


game/tests/test_bazaar_v3.gd:
  Line 24: 	g.castle_max = 20

  Line 289: 	g.castle_max = 30

… (61 more lines)
```
- READ `game/tests/test_structures_qa.gd` lines 225-274
- GREP `{"pattern": "fragile_throne", "path": "game/data/structures_v1.json", "limit": 10}`

```
Found 1 matches
game/data/structures_v1.json:
  Line 255:     "fragile_throne": {
```
- GREP `{"pattern": "fragile_throne", "path": "game/scripts/locale/tr.json", "limit": 10}`

```
Found 4 matches
game/scripts/locale/tr.json:
  Line 1457:     "structure_curse_fragile_throne_name": "Kırılgan Taht",

  Line 1458:     "structure_curse_fragile_throne_effect": "Azami kale canı −%{n}",

  Line 3230:     "ev3_curse_fragile_throne_name": "Kırılgan taht",

  Line 3231:     "ev3_curse_fragile_throne_effect": "Kale azami canı −4",
```
- READ `game/scripts/game.gd` lines 2810-2869
- GREP `{"pattern": "func leave\\(", "path": "game/scripts/merchants.gd", "limit": 10}`

```
Found 1 matches
game/scripts/merchants.gd:
  Line 129: func leave(id: String) -> bool:
```
- READ `game/scripts/merchants.gd` lines 125-164
- READ `game/ui/hud.gd` lines 982-1006
- GREP `{"pattern": "keeper", "path": "game/data/meta/faith_tree_v1.json", "limit": 20}`

```
No matches found
```
- GREP `{"pattern": "keeper|Eser Bekçisi|Relic Keeper", "path": "game/scripts/locale/tr.json", "limit": 30}`

```
Found 9 matches
game/scripts/locale/tr.json:
  Line 1307:     "merchant_artifact_keeper": "Eser Bekçisi",

  Line 1609:     "artifact_C02_desc": "Dükkândaki rünler, kule alımları ve tüccar ürünleri %{merchant_discount_pct} daha ucuzlar. Fiyatlar en yakın tam manaya yuvarlanır ve {min_price} mananın altına inmez; Eser Bekçisi bu indirimin dışındadır.",

  Line 1696:     "merchant_keeper_no_join": "Eser Bekçisi kaleye katılmaz.",

  Line 1697:     "merchant_keeper_line": "Yalnız bir eser satın alabilirsin. Alışverişten veya ayrıldıktan sonra Bekçi gider.",

  Line 1712:     "merchant_keeper_leave": "Ayrıl",

  Line 1713:     "merchant_keeper_short": "Tek alışveriş",

  Line 2723:     "intro_merchant_artifact_keeper_line": "Yalnızca bir eser satar. Ayrılmadan önce savunmana uyanı seç.",

  Line 2777:     "intro_name_artifact_keeper": "Eser Bekçisi",

  Line 3390:     "bz3_merchant_keeper": "Eser Bekçisi",
```
- GREP `{"pattern": "bz3_merchant_keeper|merchant_artifact_keeper", "path": "game", "include": "*.gd", "limit": 20}`

```
Found 3 matches
game/tests/test_artifact_texts.gd:
  Line 65: 		t.check(Artifacts.text("C02", "desc").contains(T.t("merchant_artifact_keeper")),


game/tests/test_artifacts_v2.gd:
  Line 138: 		for key in ["artifact_take", "artifact_decline", "artifact_single_offer", "merchant_artifact_keeper", "merchant_keeper_no_join", "merchant_keeper_line", "artifact_buy", "merchant_artifacts", "merchant_keeper_leave", "merchant_keeper_short"]: t.check(T.t(key) != key, key + "/" + language)


game/scripts/structures.gd:
  Line 1321: 			out.title = T.t("merchant_artifact_keeper" if d.has("merchant") else "artifact_offer_title")
```
- GREP `{"pattern": "\"ev3_fx_resident_capacity\"|\"ev3_fx_merchant_visit\"|\"ev3_fx_any_merchant\"|\"ev3_fx_resident_restock\"|\"ev3_fx_exchange_rate\"|\"ev3_fx_priest_heal\"|\"ev3_fx_priest_heal_next\"|\"ev3_fx_free_dismantle\"|\"ev3_fx_merchant_chest\"|\"ev3_fx_rune_category\"", "path": "game/scripts/locale/en.json", "limit": 20}`

```
Found 10 matches
game/scripts/locale/en.json:
  Line 3789:     "ev3_fx_resident_capacity": "+{n} merchant can live in the castle",

  Line 3790:     "ev3_fx_merchant_visit": "A {name} comes next map",

  Line 3791:     "ev3_fx_any_merchant": "travelling merchant",

  Line 3792:     "ev3_fx_resident_restock": "The castle merchants restock",

  Line 3793:     "ev3_fx_exchange_rate": "Money changer rate {n} mana",

  Line 3794:     "ev3_fx_priest_heal": "Castle +{n} HP",

  Line 3795:     "ev3_fx_priest_heal_next": "Castle +{n} HP at the next map start",

  Line 3796:     "ev3_fx_free_dismantle": "One free dismantle this map",

  Line 3797:     "ev3_fx_merchant_chest": "Free {what}",

  Line 3798:     "ev3_fx_rune_category": "The castle merchant favours {what}",
```
- GREP `{"pattern": "\"ev3_curse_", "path": "game/scripts/locale/tr.json", "limit": 30}`

```
Found 16 matches
game/scripts/locale/tr.json:
  Line 3226:     "ev3_curse_greed_name": "Açgözlülük",

  Line 3227:     "ev3_curse_greed_effect": "Çarşı ve tüccar fiyatı ×1,2",

  Line 3228:     "ev3_curse_heavy_magic_name": "Ağır büyü",

  Line 3229:     "ev3_curse_heavy_magic_effect": "Aşı ücreti ×1,25",

  Line 3230:     "ev3_curse_fragile_throne_name": "Kırılgan taht",

  Line 3231:     "ev3_curse_fragile_throne_effect": "Kale azami canı −4",

  Line 3232:     "ev3_curse_dry_spring_name": "Kuru pınar",

  Line 3233:     "ev3_curse_dry_spring_effect": "Dalga temizleme manası ×0,8",

  Line 3234:     "ev3_curse_hungry_crown_name": "Aç taç",

  Line 3235:     "ev3_curse_hungry_crown_effect": "Şampiyon parası ×0,5",

  Line 3236:     "ev3_curse_thin_stock_name": "İnce stok",

  Line 3237:     "ev3_curse_thin_stock_effect": "Çarşı satırı −2",

  Line 3238:     "ev3_curse_night_blindness_name": "Gece körlüğü",

  Line 3239:     "ev3_curse_night_blindness_effect": "Kule menzili −0,5",

… (3 more lines)
```
- GREP `{"pattern": "\"ev3_curse_", "path": "game/scripts/locale/en.json", "limit": 30}`

```
Found 16 matches
game/scripts/locale/en.json:
  Line 3226:     "ev3_curse_greed_name": "Greed",

  Line 3227:     "ev3_curse_greed_effect": "Market and merchant prices ×1.2",

  Line 3228:     "ev3_curse_heavy_magic_name": "Heavy Magic",

  Line 3229:     "ev3_curse_heavy_magic_effect": "Graft fee ×1.25",

  Line 3230:     "ev3_curse_fragile_throne_name": "Fragile Throne",

  Line 3231:     "ev3_curse_fragile_throne_effect": "Castle max HP −4",

  Line 3232:     "ev3_curse_dry_spring_name": "Dry Spring",

  Line 3233:     "ev3_curse_dry_spring_effect": "Wave clear mana ×0.8",

  Line 3234:     "ev3_curse_hungry_crown_name": "Hungry Crown",

  Line 3235:     "ev3_curse_hungry_crown_effect": "Champion reward ×0.5",

  Line 3236:     "ev3_curse_thin_stock_name": "Thin Stock",

  Line 3237:     "ev3_curse_thin_stock_effect": "Market lines −2",

  Line 3238:     "ev3_curse_night_blindness_name": "Night Blindness",

  Line 3239:     "ev3_curse_night_blindness_effect": "Tower range −0.5",

… (3 more lines)
```
- GREP `{"pattern": "active_curses|event.*curse|ledger.*curse|curse.*ledger", "path": "game/ui", "include": "*.gd", "limit": 30}`

```
No matches found
```
- GREP `{"pattern": "active_curses", "path": "game/scripts", "include": "*.gd", "limit": 30}`

```
Found 4 matches
game/scripts/events.gd:
  Line 397: func active_curses() -> Array:

  Line 456: 				var has_any := not active_curses().is_empty() or _legacy_curse_count() > 0

  Line 576: 				if active_curses().is_empty() and _legacy_curse_count() == 0:

  Line 1280: 	for e in active_curses():
```
- GREP `{"pattern": "structure_run", "path": "game/ui", "include": "*.gd", "limit": 30}`

```
No matches found
```
- GREP `{"pattern": "artifact_packs|artifact_pack_pricing", "path": "game/data/merchants_v3.json", "limit": 20}`

```
Found 2 matches
game/data/merchants_v3.json:
  Line 164:     "artifact_packs": {

  Line 200:     "artifact_pack_pricing": {
```
- GREP `{"pattern": "v3_coupon_mult|v3_use_coupon", "path": "game", "include": "*.gd", "limit": 20}`

```
Found 4 matches
game/scripts/rune_store.gd:
  Line 696: 	if fee > 0 and game.has_method("v3_use_coupon") and game.v3_coupon_mult() < 1.0: game.v3_use_coupon()   # run v3 graft coupon


game/scripts/game.gd:
  Line 1568: func v3_coupon_mult() -> float:

  Line 1575: func v3_use_coupon() -> void:

  Line 3447: 	return artifacts.graft_price(fee * (structures.modifier("graft") if structures != null else 1.0) * preload("res://scripts/v3_artifacts.gd").fee_mult(self) * v3_coupon_mult())
```
- READ `game/data/events_v1.json` lines 1070-1084
- READ `game/data/events_v1.json` lines 1476-1490
- READ `game/scripts/game.gd` lines 1573-1592
- READ `game/data/events_v1.json` lines 952-1006
- GREP `{"pattern": "^func choose", "path": "game/scripts/structures.gd", "limit": 5}`

```
Found 1 matches
game/scripts/structures.gd:
  Line 880: func choose(index: int) -> bool:
```
- GREP `{"pattern": "\"type\": \"artifact_swap\"|\"type\": \"artifact_offer\"", "path": "game/data/events_v1.json", "limit": 30}`

```
Found 10 matches
game/data/events_v1.json:
  Line 253:               "type": "artifact_offer",

  Line 569:                   "type": "artifact_offer",

  Line 973:               "type": "artifact_offer",

  Line 1297:                   "type": "artifact_offer",

  Line 1310:                   "type": "artifact_offer",

  Line 1614:               "type": "artifact_offer",

  Line 1641:                   "type": "artifact_offer",

  Line 1687:               "type": "artifact_offer",

  Line 1703:               "type": "artifact_offer",

  Line 1769:               "type": "artifact_offer",
```
- GREP `{"pattern": "\"type\": \"curse_remove\"|\"type\": \"curse\"", "path": "game/data/events_v1.json", "limit": 30}`

```
Found 5 matches
game/data/events_v1.json:
  Line 1140:               "type": "curse_remove",

  Line 1153:               "type": "curse_remove",

  Line 1621:               "type": "curse",

  Line 1654:                   "type": "curse",

  Line 2355:               "type": "curse",
```
- GREP `{"pattern": "\"v3_seal_(hp30|fast_swarm|shield_escort|double_champion|two_entries|castle15|bazaar_closed|night|no_terrain)\"", "path": "game/scripts/locale/tr.json", "limit": 20}`

```
Found 9 matches
game/scripts/locale/tr.json:
  Line 3178:     "v3_seal_hp30": "Düşman canı +%30",

  Line 3179:     "v3_seal_castle15": "Kırılgan Kale",

  Line 3180:     "v3_seal_bazaar_closed": "Kapalı Çarşı",

  Line 3181:     "v3_seal_night": "Gece",

  Line 3182:     "v3_seal_fast_swarm": "Hızlı Sürü",

  Line 3183:     "v3_seal_shield_escort": "Kalkanlı Muhafız",

  Line 3184:     "v3_seal_double_champion": "Çifte Şampiyon",

  Line 3185:     "v3_seal_two_entries": "İki Giriş",

  Line 3186:     "v3_seal_no_terrain": "Arazisiz",
```
- GREP `{"pattern": "\"v3_seal_(hp30|fast_swarm|shield_escort|double_champion|two_entries|castle15|bazaar_closed|night|no_terrain)\"", "path": "game/scripts/locale/en.json", "limit": 20}`

```
Found 9 matches
game/scripts/locale/en.json:
  Line 3178:     "v3_seal_hp30": "Enemy HP +30%",

  Line 3179:     "v3_seal_castle15": "Fragile Castle",

  Line 3180:     "v3_seal_bazaar_closed": "Closed Bazaar",

  Line 3181:     "v3_seal_night": "Night",

  Line 3182:     "v3_seal_fast_swarm": "Fast Swarm",

  Line 3183:     "v3_seal_shield_escort": "Shielded Escort",

  Line 3184:     "v3_seal_double_champion": "Double Champion",

  Line 3185:     "v3_seal_two_entries": "Two Entries",

  Line 3186:     "v3_seal_no_terrain": "Barren Ground",
```
- GREP `{"pattern": "V3Terrain.range_add|range_add\\(game", "path": "game", "include": "*.gd", "limit": 20}`

```
Found 5 matches
game/scripts/v3_terrain.gd:
  Line 67: static func range_add(game, t) -> float:


game/scripts/tower.gd:
  Line 295: 	r += V3Terrain.range_add(game, self)           # run v3: rock ridge


game/tests/test_v3_stats.gd:
  Line 210: 	var hr0: float = V3Terrain.range_add(g, tw)

  Line 212: 	var hr1: float = V3Terrain.range_add(g, tw)

  Line 919: 	var h_rng: float = V3Terrain.range_add(g, tw)
```
- GREP `{"pattern": "\"weight\": 0", "path": "game/data/events_v1.json", "limit": 20}`

```
Found 6 matches
game/data/events_v1.json:
  Line 1716:       "weight": 0.0,

  Line 1754:       "weight": 0.0,

  Line 1794:       "weight": 0.0,

  Line 1836:       "weight": 0.0,

  Line 1875:       "weight": 0.0,

  Line 2551:       "weight": 0.0,
```
- GREP `{"pattern": "CastleCourt|castle_court", "path": "game", "include": "*.gd", "limit": 30}`

```
Found 6 matches
game/tests/test_castle_court.gd:
  Line 5: const Court := preload("res://scripts/castle_court.gd")


game/scripts/castle_court.gd:
  Line 51: 	name = "CastleCourt"


game/scripts/game.gd:
  Line 140: var court                               # scripts/castle_court.gd (run v3): annexes + merchant wagons

  Line 3478: 	court = preload("res://scripts/castle_court.gd").new()


game/tools/court_shot.gd:
  Line 49: 	for a in preload("res://scripts/castle_court.gd").ANNEXES:

  Line 50: 		if preload("res://scripts/castle_court.gd").annex_owned(acc, a): owned.append(a.id)
```
- READ `game/tools/events_v2_build.py` lines 1-80
- GREP `{"pattern": "selectable|rune_family|choices|artifact_offer|seal_preview|wave_preview", "path": "game/tools/events_v2_build.py", "limit": 60}`

```
Found 19 matches
game/tools/events_v2_build.py:
  Line 54:         [("Cezalandır", "Punish him", {}, [{"type": "artifact_offer", "count": 3, "rarities": ["common"]}], [], {}),

  Line 73:          ("Ustaları işe al", "Hire the craftsmen", S(10), [{"type": "body", "role": "attacker", "grade": 1, "choices": 3}], [], {})],

  Line 94:            (20, "Nadir eser", "Rare artifact", [{"type": "artifact_offer", "count": 1, "rarities": ["rare"]}]),

  Line 102:         [("Gövde satın al", "Buy a body", S(5), [{"type": "body", "role": "any", "grade": 1, "choices": 3, "price_mult": 0.8}], [], {}),

  Line 122:         [("Haritayı incele", "Study the map", {}, [{"type": "wave_preview", "waves": 2, "double_wave_bonus_add": 0.1}], [], {}),

  Line 140:         [("Bir gövde seç", "Pick a body", {}, [{"type": "body", "role": "attacker", "grade": 2, "choices": 3}], [], {}),

  Line 147:         [("Bir eser feda et", "Sacrifice an artifact", {"artifact_sacrifice": 1}, [{"type": "artifact_offer", "count": 3, "rarities": ["rare", "epic"]}], [], {}),

  Line 153:         [("Kehaneti dinle", "Hear the prophecy", M(20), [{"type": "seal_preview", "extra_choices": 1}, {"type": "faith", "axis": "faith_gain", "mult": 1.25, "maps": 2, "starts_next_map": True}], [], {}),

  Line 184:           [(30, "Nadir eser teklifi", "Rare artifact offer", [{"type": "artifact_offer", "count": 3, "rarities": ["rare"]}]),

  Line 185:            (70, "Nadir eser teklifi · kale −4 can", "Rare artifact offer · castle −4 HP", [{"type": "artifact_offer", "count": 3, "rarities": ["rare"]}, castle(-4)])], {})],

  Line 222:         [("Kanla öde", "Pay in blood", HP(3), [{"type": "rune", "family": "open", "grade": 3, "selectable": True}], [], {}),

  Line 223:          ("Manayla pazarlık et", "Haggle with mana", M(60), [{"type": "rune", "family": "open", "grade": 2, "selectable": True}], [], {})],

  Line 228:         [("Sandığı aç", "Open the chest", {}, [{"type": "artifact_offer", "count": 1, "rarities": ["rare"]}, {"type": "curse", "id": "random", "maps": 2}], [], {}),

  Line 230:           [(50, "Nadir eser, lanetsiz", "Rare artifact, no curse", [{"type": "artifact_offer", "count": 1, "rarities": ["rare"]}]),

… (9 more lines)
```
- GREP `{"pattern": "merchant_visit|priest_heal|free_dismantle|resident_restock|exchange_rate|merchant_chest", "path": "game/tests", "include": "*.gd", "limit": 40}`

```
Found 4 matches
game/tests/test_events_v3.gd:
  Line 147: 	# 1. mana cost + merchant_visit (v4: the castle has no lines; a visitor comes instead)

  Line 148: 	t.check(ev.choose("market_fire", 0), "market_fire merchant_visit succeeds")


game/tests/test_bazaar_v3.gd:
  Line 330: 	t.check(g.events.apply_effect({"type": "priest_heal", "amount": 4}, "test") and int(g.castle_hp) == 14, "priest_heal effect")

  Line 332: 	t.check(g.events.apply_effect({"type": "merchant_visit", "merchant": "gambler"}, "test"), "merchant_visit effect")
```
- READ `game/tests/test_bazaar_v3.gd` lines 275-359
- GLOB `{"pattern": "rules/python/*.py", "path": "game"}`

```
game/rules/python/v3_mods.py
game/rules/python/summon_decay.py
game/rules/python/sim_statuses.py
game/rules/python/sim_routes.py
game/rules/python/sim_geometry.py
game/rules/python/sim.py
game/rules/python/rune_modes.py
game/rules/python/resolver.py
game/rules/python/report.py
game/rules/python/quality.py
game/rules/python/measure_v2.py
game/rules/python/mana_economy_report.py
game/rules/python/golem_defense.py
game/rules/python/enemy_v3.py
game/rules/python/enemy_support.py
game/rules/python/enemy_scaling.py
game/rules/python/enemy_auras.py
game/rules/python/data_override.py
game/rules/python/crit.py
game/rules/python/camp_threat.py
game/rules/python/balance.py
game/rules/python/artifacts.py
```
- GLOB `{"pattern": "tools/*event*", "path": "game"}`

```
game/tools/events_v2_build.py
```
- GLOB `{"pattern": "tools/*court*", "path": "game"}`

```
game/tools/court_shot.gd
```
- READ `game/tools/court_shot.gd` lines 1-104
- GREP `{"pattern": "\"id\": \"EVENT_ROOT\"", "path": "game/data/meta/faith_tree_v1.json", "limit": 5}`

```
Found 1 matches
game/data/meta/faith_tree_v1.json:
  Line 4264:    "id": "EVENT_ROOT",
```
- READ `game/data/meta/faith_tree_v1.json` lines 4260-4299
- GREP `{"pattern": "func _unhandled_input|func _input|KEY_1|keycode", "path": "game/ui/structure_decision.gd", "limit": 30}`

```
Found 4 matches
game/ui/structure_decision.gd:
  Line 790: func _input(event: InputEvent) -> void:

  Line 795: 	var k: int = (event as InputEventKey).keycode

  Line 796: 	if k >= KEY_1 and k <= KEY_9:

  Line 797: 		var idx := k - KEY_1
```
- READ `game/ui/structure_decision.gd` lines 786-835
- READ `game/data/meta/faith_tree_v1.json` lines 3100-3144
- GREP `{"pattern": "\"ft_MERCHANT_ROOT\"|\"ft_MERCH_M3\"|\"ft_MERCH_M2\"|\"ft_MERCH_M1\"", "path": "game/scripts/locale/tr.json", "limit": 20}`

```
Found 4 matches
game/scripts/locale/tr.json:
  Line 3056:     "ft_MERCHANT_ROOT": "Tüccarlar",

  Line 3058:     "ft_MERCH_M1": "Rün Tüccarı",

  Line 3060:     "ft_MERCH_M2": "Paketçi",

  Line 3063:     "ft_MERCH_M3": "Dövizci",
```
- GREP `{"pattern": "\"ft_MERCHANT_ROOT\"|\"ft_MERCH_M3\"|\"ft_MERCH_M2\"|\"ft_MERCH_M1\"", "path": "game/scripts/locale/en.json", "limit": 20}`

```
Found 4 matches
game/scripts/locale/en.json:
  Line 3056:     "ft_MERCHANT_ROOT": "Merchants",

  Line 3058:     "ft_MERCH_M1": "Rune Merchant",

  Line 3060:     "ft_MERCH_M2": "Packer",

  Line 3063:     "ft_MERCH_M3": "Money Changer",
```
- GREP `{"pattern": "-1539\\.0|-1741\\.0|-2011\\.0", "path": "game/data/meta/faith_tree_v1.json", "limit": 60}`

```
Found 6 matches
game/data/meta/faith_tree_v1.json:
  Line 3087:     -2011.0,

  Line 3113:     -1539.0,

  Line 3193:     -1741.0,

  Line 4681:     -1539.0,

  Line 4705:     -1741.0,

  Line 4729:     -2011.0,
```
- READ `game/data/meta/faith_tree_v1.json` lines 3170-3209
- GREP `{"pattern": "catalogue_line|merchant_visit|post|patch", "path": "game/tools/events_v2_build.py", "limit": 60}`

```
Found 3 matches
game/tools/events_v2_build.py:
  Line 4: tools/locale_put.py. User 9 Dec: no "ignore" card (closing the panel postpones), never a single real choice, a short

  Line 41:         [("Yangını söndür", "Put out the fire", M(40), [{"type": "catalogue_line", "delta": 1}], [], {}),

  Line 67:          ("Yamalarla yetin", "Just patch it", S(3), [castle(2)], [], {})],
```
- GREP `{"pattern": "tm_caravan|rm_apprentice|pr_pilgrim|castle_rune_category|merchants\"", "path": "game/tools/events_v2_build.py", "limit": 30}`

```
No matches found
```
- READ `game/tools/events_v2_build.py` lines 280-326
- GREP `{"pattern": "MERCH_M4|MERCH_M5|MERCH_M6|EV_M2|EV_M4", "path": "game/tools/faith_tree_build.py", "limit": 30}`

```
Found 4 matches
game/tools/faith_tree_build.py:
  Line 58:     ["MERCH_M1", "MERCH_M2", "MERCH_K3", "MERCH_M4"],           # rune merchant -> packer -> champion chest -> gambler

  Line 59:     ["MERCH_M3", "MERCH_N1", "MERCH_M5"],                       # money changer -> old friend -> priest

  Line 60:     ["MERCH_K2", "MERCH_K5", "MERCH_M6"],                       # invitation -> prices -> blacksmith

  Line 65:     ["EV_M2", "EV_K4", "EV_M4", "EV_N1"],                       # event groups
```
- GREP `{"pattern": "\"ev3_axis_", "path": "game/scripts/locale/en.json", "limit": 30}`

```
Found 11 matches
game/scripts/locale/en.json:
  Line 3450:     "ev3_axis_alchemy_exchange": "{n} mana ⇄ 1 stone exchange",

  Line 3451:     "ev3_axis_kill_mana": "kill mana {p}",

  Line 3452:     "ev3_axis_tower_price_growth": "tower price growth {p}",

  Line 3453:     "ev3_axis_next_champion_hp": "next champion's HP {p}",

  Line 3454:     "ev3_axis_rune_power": "rune power {p}",

  Line 3455:     "ev3_axis_burn_damage": "burn damage {p}",

  Line 3456:     "ev3_axis_upgraded_rune_tower_speed": "that rune's tower attack speed {p}",

  Line 3457:     "ev3_axis_faith_gain": "Faith gain {p}",

  Line 3458:     "ev3_axis_mana_gain": "mana gain {p}",

  Line 3459:     "ev3_axis_stones_gain": "stone gain {p}",

  Line 3460:     "ev3_axis_traveling_merchant_price": "travelling merchant prices {p}",
```
- GREP `{"pattern": "\"bz3_chest_(rune|tower|artifact)\"", "path": "game/scripts/locale/tr.json", "limit": 10}`

```
Found 3 matches
game/scripts/locale/tr.json:
  Line 3698:     "bz3_chest_tower": "Kule Sandığı",

  Line 3699:     "bz3_chest_rune": "Rün Sandığı",

  Line 3759:     "bz3_chest_artifact": "Eser Sandığı",
```
- GREP `{"pattern": "\"bz3_chest_(rune|tower|artifact)\"", "path": "game/scripts/locale/en.json", "limit": 10}`

```
Found 3 matches
game/scripts/locale/en.json:
  Line 3698:     "bz3_chest_tower": "Tower Chest",

  Line 3699:     "bz3_chest_rune": "Rune Chest",

  Line 3759:     "bz3_chest_artifact": "Artifact Chest",
```
- READ `game/scripts/bazaar_v3.gd` lines 196-300
- READ `game/ui/merchant_panel.gd` lines 990-1069
- READ `game/tests/test_playtest_1209_ui.gd` lines 100-154
- GREP `{"pattern": "is_event|open_event|EventLetter|event_letter", "path": "game/tests", "include": "*.gd", "limit": 40}`

```
Found 4 matches
game/tests/ui/capture_playtest_1209.gd:
  Line 117: 		game.structures.open_event("guild_offer")

  Line 128: 		game.structures.open_event("rune_master")


game/tests/v3_run_smoke.gd:
  Line 73: 			if view.get("is_event", false):

  Line 93: 		if s.game.structures.open_event(str(id)): await _decisions()
```
- GREP `{"pattern": "kill_mana", "path": "game", "limit": 60}`

```
Found 51 matches
game/tools/vnext/vn2_targets.py:
  Line 66:     print("  ", k, {a: r.get(a) for a in ("kill_mana", "rune_mana", "kills", "leaks", "time") if a in r})


game/tools/vnext/balance_sims.gd:
  Line 352: 			"kills": kills, "kill_mana": kills * float(game.spec.economy.mana_per_kill), "real_damage": 0.0, "real_dps": 0.0, "cost": 0,


game/tools/vnext/balance_report.py:
  Line 65:         tot = r["rune_mana"] + r["kill_mana"]

  Line 66:         ratio = tot / max(1e-6, base["rune_mana"] + base["kill_mana"]) if base else 0

  Line 67:         out.append(f"| {r['build']} | `{r['recipe']}` | {r['rune_mana']:.0f} | {r['kills']} | {r['kill_mana']:.0f} | {tot:.0f} | {ratio:.2f}× |")


game/tools/events_v2_build.py:
  Line 60:         [("Şenliği düzenle", "Hold the feast", M(50), [buff("kill_mana", 1.3)], [], {}),


game/docs/CODEMAP.md:
  Line 146:   API: data, power_mult, on_high, range_add, speed_mult, kill_mana_mult, stone_mult, gate_road, on_water, hit_mult, on_hit


game/tools/balance_calc/model.py:
  Line 36: full stones/kill) and "run_v3 data" (kill_mana / wave_clear / stones scale

  Line 926:         kill_mana = SPEC["economy"].get("mana_per_kill", 6) * count

… (129 more lines)
```
- READ `game/docs/research/BALANCE_CALC_V1.md` lines 136-147
- READ `game/docs/research/BALANCE_CALC_V1.md` lines 428-437