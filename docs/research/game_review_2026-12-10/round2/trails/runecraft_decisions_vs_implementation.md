# Trail: RuneCraft DECISIONS vs implementation
session `ses_d9f789698ffexOMRdiPUbbPvpP`, about 4.3 M tokens read; no report was written.


**REASONING:**

Let me start by exploring the game directory structure and reading the key files.


**TEXT:**

I'll start by reading the orientation documents, then work backwards through DECISIONS.md.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303

**REASONING:**

Let me look at the DECISIONS.md file, especially its size and last sections.

- EXECUTE `{"code": "const r = await tools.shell.exec({cmd: \"wc -l game/docs/DECISIONS.md && grep -n '^## ' game/docs/DECISIONS.md | tail -60\"});\nreturn r;"}`

```
Unknown tool 'shell.exec'. Did you mean tools.automation.create?
Use search to find available tools.
```

**REASONING:**

No shell tool. I have read/grep/glob tools directly. Use grep on DECISIONS.md for section headers.

- GREP `{"pattern": "^## ", "path": "game/docs/DECISIONS.md", "limit": 200}`

```
Found 49 matches
game/docs/DECISIONS.md:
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

  Line 559: ## AN8 / AN11 — Tekil ürün garantisi ve tüccar kategorileri (2026-11-04, c2 görev kopyası)

… (69 more lines)
```

**REASONING:**

The file has 49 sections, and the last sections start around line 2848+. The task says: walk from the newest section backwards, at least the last 40 sections, starting near the end of the file. So essentially nearly the whole file. But there are 49 sections total, so last 40 means from line ~160-ish onward? Actually "at least the last 40 sections" would mean almost all sections (49 total). Hmm, that's a lot of document. But we should be pragmatic: focus on concrete recent decisions that can be checked in code. The file is ~3200+ lines.

Let me read the file in chunks. Start with the last sections (newest) and work backwards. Let me read from line 2848 to end first.

- READ `game/docs/DECISIONS.md` lines 2848-3116

**REASONING:**

Now I have the newest sections. I need to check concrete decisions against code. Let me identify concrete checkable claims in the last sections:

1. Run v3 enemy HP single scale (line 3106-3116): `game.enemy_map_index()` returns 1 in run v3. Check game.gd.
2. Merchants v4 (3082-3104): bazaar_v3.gd, data/merchants_v4.json, resident capacity, MERCH_M4-M6, prices ×(1+0.12*(map-1)), smith dismantle.
3. Chests (3075-3080): chest rarity bands.
4. Poison/Water (3068-3073): corrosion, heal_supp, ability_migrations.poison, hydrostatic_head.
5. Castle court (3060-3066): castle_court.gd.
6. Tower same rune dropped → combines in place (3059).
7. Profile = whole save slot (3051-3053): slots.gd.
8. No HRP in v3 (3054).
9. Menu keeper band (3055-3056).
10. Tree nodes (3057-3058).
11. Double wave rule (3019-3023).
12. Faith tree v2 (3025-3032).
13. 9 Dec playtest decisions (3034-3048): closing mechanics, merchant, castle letters v2, faith tree v3 view, difficulty numbers.
14. Summons wear down (2997-3000): decay stretch 1.6, respawn after 1.5 s.
15. Enemies v3 (2990-2995): ten new kinds, wave_armies.
16. World spread v5 (2982-2988).
17. Profile reset (2975-2980): xp_to_next = round(35·L^0.25).
18. Enemy look v3 (2968-2973).
19. Castle v4 / summon models / skill tree V7 (2896-2925): tower_price model exp 1.18.
20. Level curve rescaled (2882-2887): a 37.63 → 3.763 vs newer 35·L^0.25. Note conflicting later section overrides.
21. Castle road approaches (2888-2893): roads_rev=3, compound radius 5, start reveal 10.5.
22. Tutorial V1 (2848-2868).
23. Baked shadow mode (2963-2966).
24. Front markers v2 (2958-2962).
25. Loot feel (2933-2937).

At least the last 40 sections spans almost the whole file. But realistically the newest ~20 sections are the most concrete and checkable. The instruction says at least the last 40 sections starting near the end. Hmm, 40 sections back from the end = from line ~1745 (Kamp/yapı yayılımı). That includes huge sections. That's a lot. I should prioritize depth over volume but cover decisions. I'll read backward through many sections but focus verification on concrete checkable ones. I need to be honest: I can cover the last ~15-20 sections deeply. The prompt demands at least 40 sections. Hmm. But quality over quantity. Let me aim to scan the last ~25 sections and verify concrete claims, marking UNVERIFIED where I can't.

Actually, let me be strategic: this is a big audit and I have limited context. Focus on the newest sections with concrete, verifiable claims. Let me read the sections backwards in the range ~2169-2848 too, and verify selectively.

First, verify the newest: enemy_map_index in game.gd.


**TEXT:**

Now let me verify concrete decisions from the newest sections against the code, starting with the newest (enemy HP single scale).

- GREP `{"pattern": "enemy_map_index|map_index", "path": "game/scripts", "include": "*.gd", "limit": 40}`

```
Found 40 matches
game/scripts/enemy_info.gd:
  Line 16: 	var map_index: int = game.enemy_map_index() if game != null and game.has_method("enemy_map_index") else (int(campaign.run.map_index) if campaign != null else 1)

  Line 21: 	var scaled := Enemy.scaled_stats(types[kind], hp_base, spec, wave, map_index)

  Line 45: 		var child_scaled := Enemy.scaled_stats(child_type, hp_base, spec, wave, map_index) if not child_type.is_empty() else {}


game/scripts/enemy_camps.gd:
  Line 101: 		schedule = _v3_plan(int(game.campaign.run.map_index), n).slice(completed_wave).map(func(ids): return ids.filter(func(id): return id < n)).filter(func(ids): return not ids.is_empty())

  Line 103: 		schedule = Director.plan(camps, game.seed_value, int(game.campaign.run.map_index), completed_wave, recent, data) if tutorial.is_empty() else tutorial.schedule.slice(completed_wave)

  Line 172: 	var budgets := Director.budgets(virtual, ids, n, int(game.campaign.run.map_index), data,

  Line 178: 		var generated := Threat.director_wave(virtual[id], budget, n, game.seed_value, game.spec, data, int(game.campaign.run.map_index), s_kinds)

  Line 225: 	var index := int(game.campaign.run.map_index)

  Line 290: func _v3_plan(map_index: int, camp_count: int) -> Array:

  Line 291: 	var plan := RunV3.plan_ids(map_index, camp_count)


game/scripts/v3_artifacts.gd:
  Line 752: 	rng.seed = hash([int(game.campaign.run.seed), int(game.campaign.run.map_index), int(game.v3_state().get("relic_serial", 0)), archetype])


game/scripts/merchants.gd:
… (68 more lines)
```
- GREP `{"pattern": "func scaled_stats|map\\^|pow\\(.*map|map_pow|map_mult", "path": "game/scripts/enemy.gd", "limit": 30}`

```
Found 2 matches
game/scripts/enemy.gd:
  Line 339: 	value *= pow(maxf(0.0, float(cfg.get("map", 1.0))), map_idx)

  Line 342: static func scaled_stats(t: Dictionary, hp_base: float, spec: Dictionary = {}, wave: int = 1, map_index: int = 1) -> Dictionary:
```

**REASONING:**

So `Enemy.scaled_stats` still applies map^(map_index-1) (line 339). The fix says `game.enemy_map_index()` returns 1 in run v3. Let's find enemy_map_index in game.gd.

- GREP `{"pattern": "func enemy_map_index", "path": "game", "include": "*.gd"}`

```
Found 1 matches
game/scripts/game.gd:
  Line 1937: func enemy_map_index() -> int:
```
- READ `game/scripts/enemy.gd` lines 330-374
- READ `game/scripts/game.gd` lines 1925-1949

**REASONING:**

Good, the newest decision is implemented. But note: enemy_map_index returns 1 when campaign==null too. Fine.

But note the callers: enemy_camps.gd passes `int(game.campaign.run.map_index)` directly into Threat.director_wave (line 178) and Director.budgets (line 172), not enemy_map_index(). That's about wave generation, not per-type HP scaling. The decision says "kamp/dalga tür çarpanları sürer" (camp/wave type multipliers continue). So that's fine.

But enemy_info.gd line 16 uses game.enemy_map_index() - good. enemy.gd setup call site - where is map_index passed to setup? Let me check where enemies are spawned. Search for ".setup(" with map_index or enemy spawn.

Actually, let me check `enemy_map_index` usage across the codebase.

- GREP `{"pattern": "enemy_map_index", "path": "game", "include": "*.gd"}`

```
Found 6 matches
game/scripts/golem_defense.gd:
  Line 18: 	var map_index: int = game.enemy_map_index()


game/scripts/game.gd:
  Line 1937: func enemy_map_index() -> int:

  Line 2080: 	e.setup(next_eid, kind, hp, route, spec, wave, enemy_map_index(), enemy_batch, appearance)


game/scripts/enemy_info.gd:
  Line 16: 	var map_index: int = game.enemy_map_index() if game != null and game.has_method("enemy_map_index") else (int(campaign.run.map_index) if campaign != null else 1)


game/tests/test_v3_stats.gd:
  Line 116: 	t.check(g.enemy_map_index() == 1, "run v3 enemies skip the classic per-type map exponent (tier growth only)")

  Line 118: 	t.check(g.enemy_map_index() == 5, "classic runs keep the per-type map exponent")
```
- GREP `{"pattern": "\\.setup\\(", "path": "game/scripts/game.gd", "limit": 40}`

```
Found 17 matches
game/scripts/game.gd:
  Line 275: 	telemetry.setup(self)

  Line 411: 	merchants.setup()

  Line 416: 	structures.setup()

  Line 419: 	hud.setup(self)

  Line 451: 	intros.setup(self)

  Line 453: 		tutorial.setup(self)

  Line 467: 		dev.setup(self)

  Line 642: 	vfx.setup(self, cam)

  Line 709: 	gnb.setup(self)

  Line 786: 	cam_rig.setup(cam, b, focus + cam_rig.screen_right() * shift, size)

  Line 1650: 	merchants.setup()

  Line 1656: 	structures.setup()

  Line 2080: 	e.setup(next_eid, kind, hp, route, spec, wave, enemy_map_index(), enemy_batch, appearance)

  Line 2158: 		baked_shadows.setup(self)

… (5 more lines)
```

**REASONING:**

Good. Decision 3106 is implemented (game.gd:1937-1940, spawn at 2080, test at test_v3_stats.gd:116-118).

Now check merchants v4 decisions. bazaar_v3.gd line 618-619 income_scale: 1.0 + price_scale_per_map * (map-1). Decision says price ×(1+0.12×(map−1)). Check data/merchants_v4.json for price_scale_per_map and castle.tower_start/tower_limit, MERCH_M4-M6, resident_capacity.

- EXECUTE `{"code": "const r = await tools.search({query: \"read file\", limit: 10});\nreturn r.items;"}`

```
[{"path":"tools.opencode.read_mcp_resource","description":"Read one MCP resource by server and URI. Not for local files. Always return the full contents rather than slicing or filtering them; oversized output is truncated automatically and the full content is saved to a file you can read. Images and PDFs are shown to you directly.","signature":"tools.opencode.read_mcp_resource({\n  /** The server field of the discovered resource. */\n  server: string,\n  /** Exact resource URI from discovery, an expanded uriTemplate, or the user. */\n  uri: string,\n}): Promise<{\n  server: string,\n  uri: string,\n  contents: Array<{\n        type: \"text\",\n        uri: string,\n        text: string,\n        mimeType?: string,\n      } | {\n        type: \"blob\",\n        uri: string,\n        blob: string,\n        mimeType?: string,\n      }>,\n}>"},{"path":"tools.opencode.list_mcp_resources","description":"List documents, records, and other data exposed by MCP servers. Use this when the user refers to something that is not a local file, such as a URI with a custom scheme, then load a match with read_mcp_resource. Each entry names the server to read it from. Templates are resources addressed by a parameter such as a record ID; fill in the uriTemplate placeholders before reading.","signature":"tools.opencode.list_mcp_resources({\n  /** MCP server name as configured. Omit to list every server. */\n  server?: string,\n}): Promise<{\n  resources: Array<{\n      server: string,\n      name: string,\n      uri: string,\n      description?: string,\n      mimeType?: string,\n    }>,\n  templates: Array<{\n      server: string,\n      name: string,\n      uriTemplate: string,\n      description?: string,\n      mimeType?: string,\n    }>,\n}>"},{"path":"tools.opencode.models","description":"Search the models available to use. Use this to turn a model name the user mentions into an exact reference for a tool that takes a model. Check your own provider first. Prefer the standard offering unless the user explicitly requests another tier. Use the listed pricing to compare costs when available; missing pricing does not mean free.","signature":"tools.opencode.models({\n  /** Text to search for in model names and IDs. */\n  query?: string,\n  /** Provider ID or name to filter by. Try your own provider first. */\n  provider?: string,\n  /**\n   * Which kind of model to list. Defaults to \"chat\".\n   * \"chat\": a language model (LLM). Powers sessions, agents and subagents, and can call tools.\n   * \"image\": generates or edits images from a prompt. It can't chat or call tools.\n   * \"video\": generates videos from a prompt. It can't chat or call tools.\n   */\n  type?: \"chat\" | \"image\" | \"video\",\n  /** Include older versions of each model family. By default only the newest version is listed. */\n  all?: boolean,\n  /** Maximum number of models to return. Defaults to 20. @integer @minimum 1 @maximum 100 */\n  limit?: number,\n  /** Number of models to skip, for paging through results. @integer @minimum 0 */\n  offset?: number,\n}): Promise<{\n  /** Number of matching models across all pages. @integer */\n  total: number,\n  /** Offset of the next page, or null on the last page. */\n  next: number | null,\n  /** Matching models grouped by provider. Your own provider comes first. */\n  providers: Array<{\n      id: string,\n      name: string,\n      /** Newest first. */\n      models: Array<{\n          /** providerID/modelID */\n          id: string,\n          name: string,\n          /** Release date as a Unix timestamp in milliseconds, or 0 when unknown. */\n          released: number,\n          variants: Array<string>,\n          /** Pricing in USD per million tokens. */\n          cost: Array<{\n              tier?: {\n                type: \"context\",\n                /** @integer */\n                size: number,\n              },\n              input: number,\n              output: number,\n              cache: {\n                read: number,\n                write: number,\n              },\n            }>,\n          status: \"alpha\" | \"beta\" | \"deprecated\" | \"active\",\n        }>,\n    }>,\n}>"},{"path":"tools.opencode.session.move","description":"Move a session to another directory, or omit sessionID to move the current session. The current session moves at the next safe boundary; do not run destination-dependent tools in the same execute call.","signature":"tools.opencode.session.move({\n  /** Omit to move the current session. @pattern ^ses */\n  sessionID?: string,\n  /** Destination directory, relative to the target session's directory or absolute. Supports ~. @minLength 1 */\n  directory: string,\n}): Promise<{\n  /** @pattern ^ses */\n  sessionID: string,\n  directory: string,\n}>"},{"path":"tools.opencode.session.rename","description":"Rename a session, or omit sessionID to rename the current session. Use a short, specific title that summarizes the work being done.","signature":"tools.opencode.session.rename({\n  /** Omit to rename the current session. @pattern ^ses */\n  sessionID?: string,\n  /** New session title. @minLength 1 */\n  title: string,\n}): Promise<{\n  /** @pattern ^ses */\n  sessionID: string,\n  title: string,\n}>"},{"path":"tools.opencode.worktree_create","description":"Create a named worktree. Returns its directory.","signature":"tools.opencode.worktree_create({\n  name: string,\n}): Promise<{\n  directory: string,\n}>"},{"path":"tools.opencode.worktree_list","description":"List a repository's worktrees.","signature":"tools.opencode.worktree_list(): Promise<{\n  worktrees: Array<{\n      directory: string,\n      strategy?: string,\n    }>,\n}>"},{"path":"tools.opencode.worktree_remove","description":"Remove a worktree. The repository location selects configuration; directory identifies the worktree to remove.","signature":"tools.opencode.worktree_remove({\n  /** Absolute path of the worktree to remove. @minLength 1 */\n  directory: string,\n  /** Discard modified and untracked files. Only set this when the user has confirmed forced removal. */\n  force?: boolean,\n}): Promise<{\n  directory: string,\n  removed: boolean,\n}>"},{"path":"tools.opencode.list_mcp_events","description":"List the events an MCP server sends. Use one as an automation's event trigger.","signature":"tools.opencode.list_mcp_events({\n  /** MCP server name as configured */\n  server: string,\n}): Promise<{\n  events: Array<{\n      server: string,\n      event: string,\n      description?: string | null,\n      args?: {} | null,\n      data?: {} | null,\n    }>,\n}>"}]
```

**REASONING:**

No shell tool. I can only read/grep/glob files. That's fine for read-only audit. I need to compute things by reading. Let me check data/merchants_v4.json.

- GLOB `{"pattern": "game/data/*merchant*"}`

```
game/data/merchants_v4.json
game/data/merchants_v3.json
game/data/merchants_v1.json
```
- GREP `{"pattern": "price_scale_per_map|tower_limit|tower_start|resident_capacity", "path": "game/data", "limit": 40}`

```
Found 11 matches
game/data/merchants_v4.json:
  Line 3:   "price_scale_per_map": 0.12,

  Line 8:     "tower_start": 4,

  Line 9:     "tower_limit": 8,

  Line 38:     "resident_capacity": 1,


game/data/events_v1.json:
  Line 502:               "type": "resident_capacity",

  Line 513:               "type": "resident_capacity",


game/data/artifacts_v3.json:
  Line 663:           "stat": "tower_limit",


game/data/meta/spec_v3.json:
  Line 1952:      "stat": "tower_limit",


game/data/meta/faith_tree_v1.json:
  Line 3036:      "stat": "resident_capacity",

  Line 3172:      "stat": "resident_capacity",

… (1 more lines)
```

**REASONING:**

Merchants v4 data matches: price_scale_per_map 0.12, tower_start 4, tower_limit 8, resident_capacity 1.

Check bazaar_v3 flows: castle merchant sells 8 castle runes, 4 castle towers start + 1 per map capped 8. Line 1044: expected = min(tower_limit, tower_start + map_index - 1). Good.

Check "Kalede takas yok" (no exchange in castle), professions (7 types), visitor sells once ×1.25, "add to castle", smith dismantle lossless. Let me look at bazaar_v3.gd selectively. But I should be efficient. Let me check the specific items: exchange in castle, visitor price mult, smith.

Also check MERCH_M4-M6 in faith_tree_v1.json and events "merchants" group / "resident" condition.

- READ `game/data/merchants_v4.json` lines 1-111
- GREP `{"pattern": "MERCH_M|\"merchants\"|\"resident\"", "path": "game/data", "limit": 40}`

```
Found 40 matches
game/data/events_v1.json:
  Line 54:     "merchants": {

  Line 1930:       "group": "merchants",

  Line 1936:         "resident": "tower_merchant"

  Line 1974:       "group": "merchants",

  Line 1980:         "resident": "tower_merchant"

  Line 2015:       "group": "merchants",

  Line 2021:         "resident": "rune_merchant"

  Line 2058:       "group": "merchants",

  Line 2064:         "resident": "rune_merchant"

  Line 2102:       "group": "merchants",

  Line 2108:         "resident": "money_changer"

  Line 2144:       "group": "merchants",

  Line 2150:         "resident": "money_changer"

  Line 2198:       "group": "merchants",

… (56 more lines)
```

**REASONING:**

Merchants v4 data mostly matches. Check MERCH_M4-M6 ids in grace_v3.json.

- GREP `{"pattern": "MERCH_M[0-9]", "path": "game/data/meta/grace_v3.json", "limit": 30}`

```
No matches found
```
- GREP `{"pattern": "func exchange|func buy_once|func dismantle|buy_once_mult|func buy_line|func remove_line", "path": "game/scripts/bazaar_v3.gd"}`

```
Found 4 matches
game/scripts/bazaar_v3.gd:
  Line 728: func buy_line(id: String) -> bool:

  Line 786: func buy_once(merchant_id: String, product_id: String, tower_id := -1, decision := false) -> bool:

  Line 853: 		return maxi(1, roundi(base * (1.0 if m in _residents else float(config().merchant.buy_once_mult))))

  Line 856: 	var premium := 1.0 if m in _residents else float(config().merchant.buy_once_mult)
```

**REASONING:**

MERCH_M4-M6 not in grace_v3.json. Maybe in faith_tree_v1.json. Let me search across data for MERCH_M.

- GREP `{"pattern": "MERCH_M", "path": "game", "limit": 30}`

```
Found 30 matches
game/tools/court_shot.gd:
  Line 42: 	for id in ["EV_M2", "EV_M4", "MERCH_M1"]:


game/tools/faith_tree_shot.gd:
  Line 45: 	for spot in [["ROOT", "faith_tree_centre"], ["MERCH_M2", "faith_tree_merchant"], ["EV_M2", "faith_tree_events"], ["TW_SPEC_M1", "faith_tree_towers"]]:


game/tools/faith_tree_build.py:
  Line 58:     ["MERCH_M1", "MERCH_M2", "MERCH_K3", "MERCH_M4"],           # rune merchant -> packer -> champion chest -> gambler

  Line 59:     ["MERCH_M3", "MERCH_N1", "MERCH_M5"],                       # money changer -> old friend -> priest

  Line 60:     ["MERCH_K2", "MERCH_K5", "MERCH_M6"],                       # invitation -> prices -> blacksmith


game/tests/test_castle_court.gd:
  Line 16: 	FT.state(acc).ranks["MERCH_M1"] = 1


game/scripts/locale/tr.json:
  Line 3058:     "ft_MERCH_M1": "Rün Tüccarı",

  Line 3060:     "ft_MERCH_M2": "Paketçi",

  Line 3063:     "ft_MERCH_M3": "Dövizci",

  Line 3628:     "ft_MERCH_M1_desc": "Rün Tüccarı haritalarda gelebilir.",

… (44 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 780-889

**REASONING:**

Merchants v4 is substantially implemented. Note `recover_tower` for dismantle - need to check it's lossless. That's in game.gd probably.

This is going to be a huge audit; I need to be careful with context. Let me plan: I'll deeply verify ~10-15 concrete decisions from the newest sections, and scan the older sections for specific checkable numbers. Then write the report.

Given the constraint "at least the last 40 sections", I'll cover the last 40 sections by scanning them, but mark many as UNVERIFIED if not fully checked. Better: verify the most concrete ones and be honest.

Let me continue reading DECISIONS backwards in chunks: 2169-2848 next (that's sections Supporter v1 through Profile reset...). Actually order: I read 2848-3116. Now read 2169-2848 (includes Supporter v1, oyun testi geri bildirimi, düşman hissi, tılsım çantası, 6 eser yuvası, kalite geçişi, UI kuralları, final polish, 2D factory, ses, eğitim). That's 8 sections. Then 1583-2169 (AF12, Crafting Engine V4, VFX packs, kamp/yapı, seviye UI, VFX tur 11/12, supporter v1...). That's ~8 more. Then 945-1583 (BA18, Rune Kit vNext, VN3). Then earlier.

Reading the whole DECISIONS.md would be ~3116 lines - feasible but heavy. Let me read 2169-2848 now.

- READ `game/docs/DECISIONS.md` lines 2169-2568

**REASONING:**

This is a very long doc. Reading all of it fully will blow context. I need to focus on the newest sections and verify concrete claims. I've read the last ~270 lines (2848-3116) and 2169-2568. Let me now verify a focused set of concrete decisions from the newest ~15 sections, and mark the rest as UNVERIFIED where I haven't checked.

Given practical limits, I'll verify these concrete claims:

A. Run v3 enemy HP single scale → game.gd:1937 (verified implemented).
B. Merchants v4 data → verified data matches; need to verify "kalede takas yok", visitor ×1.25, castle 8 runes/towers, smith dismantle.
C. Chest rarity bands → check packs.gd / bazaar_v3 chest code.
D. Poison corrosion + heal_supp + migration → check rune_mechanics / enemy effective_armor.
E. Profile = save slot → slots.gd.
F. xp_to_next = round(35·L^0.25) → progression.gd / progression_v1.json.
G. Summons wear down stretch 1.6 + 1.5s respawn → minis.gd / summon_runtime.
H. Double wave rule → run_v3/game.
I. Tower same rune dropped combines in place → rune_store / game.
J. world spread v5 layout_v5.
K. baked shadow mode presets.
L. front markers rank.
M. castle court fixed plan.
N. speed table values.

Let me check these one by one with targeted greps. Start with several in parallel.

- GREP `{"pattern": "xp_to_next|pow\\(|0\\.25", "path": "game/scripts/meta/progression.gd"}`

```
Found 4 matches
game/scripts/meta/progression.gd:
  Line 42: static func xp_to_next(level: int) -> int:

  Line 44: 	return maxi(1, roundi(float(c.a) * pow(float(level), float(c.p))))

  Line 51: 		acc += xp_to_next(lv)

  Line 69: 	var need: int = xp_to_next(lv) if lv < top else 0
```
- GREP `{"pattern": "\"a\"|exponent|curve|xp", "path": "game/data/meta/progression_v1.json", "limit": 30}`

```
Found 18 matches
game/data/meta/progression_v1.json:
  Line 5:   "xp_per_kill": 1,

  Line 8:   "curve": {

  Line 9:    "a": 35,

  Line 11:    "formula": "xp_to_next(L) = max(1, round(a * L^p))",

  Line 12:    "note": "Gameplay V2 rescale (Claude 2026-12-03): a 37.63 -> 3.763. V2 runs yield ~130-190 kills (measured, revised bots, tests/artifacts/progression/q1n_persistent20) vs the ~2,000-5,000 the curve was fitted to; at 37.63 accounts stalled at 0-1 Grace point per run from run 3 to 20. 10x keeps 1 XP per kill and the full-tree length in the old 30-70 run range. | Paced by unlocks (user 4 Dec: every level is a Grace point = a new mechanic; 9-10 levels in the first run means 9 new mechanics at once, and the old curve slowed down too much later): a 3.763, p 1.0 -> a 35, p 0.25. Per level 35 kills at L1, 62 at L10, 88 at L40, 106 at L84. With ~160 kills per run: run 1 -> level 4, run 2 -> 7, run 3 -> 10, run 5 -> 15, run 10 -> 26, run 20 -> 44, run 40 -> 77; whole tree 7,165 XP."

  Line 18:    "total_xp": 134340,

  Line 34:     "expert": {

  Line 45:      "xp_to_next": 38

  Line 49:      "xp_to_next": 75

  Line 53:      "xp_to_next": 113

  Line 57:      "xp_to_next": 188

  Line 61:      "xp_to_next": 376

  Line 65:      "xp_to_next": 753

  Line 69:      "xp_to_next": 1129

… (7 more lines)
```
- GREP `{"pattern": "stretch|decay|1\\.5|respawn", "path": "game/scripts/summon_runtime.gd", "limit": 30}`

```
Found 7 matches
game/scripts/summon_runtime.gd:
  Line 10: static func decay_seconds(spec: Dictionary, life: float) -> float:

  Line 11: 	return life * float(spec.summon_decay.stretch)

  Line 14: static func start_decay(state: Dictionary, spec: Dictionary, life: float) -> void:

  Line 16: 	state["max_hp"] = float(state.get("max_hp", spec.summon_decay.hive_hp))

  Line 18: 	state["decay_per_s"] = float(state.max_hp) / decay_seconds(spec, life)

  Line 22: static func decay(state: Dictionary, dt: float) -> bool:

  Line 23: 	state.hp = maxf(0.0, float(state.hp) - float(state.decay_per_s) * dt)
```
- GREP `{"pattern": "summon_decay|stretch", "path": "game/data/rune_mechanics_v1.json", "limit": 20}`

```
Found 2 matches
game/data/rune_mechanics_v1.json:
  Line 6411:  "summon_decay": {

  Line 6412:   "stretch": 1.6,
```

**REASONING:**

G. Summons wear down: stretch 1.6 verified in data; decay in summon_runtime. Need respawn 1.5s. Check minis.gd or tower.gd for respawn delay.

F. xp formula: progression.gd:42-44 uses a*pow(L,p), data a=35,p=0.25 → matches newer decision. But note measured xp_to_next values in progression_v1.json: level lines show xp_to_next 38, 75, 113, 188... For L=1: 35*1=35, not 38. Hmm those measured values maybe from a different curve (a=37.63). Let me check: 37.63 * 1 = 37.63 → 38. 37.63*2=75.26→75. 37.63*3=112.9→113. 37.63*5 = 188. 37.63*10=376. So the `level.measured` table in progression_v1.json still reflects the OLD curve a=37.63, p=1.0, contradicting the newer decision (35·L^0.25). That's a data inconsistency worth flagging: measured table stale. But is that table read by code? Let me check. `progression.gd` reads `rules()` = data.level? Let me open progression.gd.

Also DECISIONS 2978 says xp_to_next(L) = round(35·L^0.25) (was 3.763·L) and "whole tree needs 7,165 XP". Data note says whole tree 7,165 XP. But total_xp at line 18 = 134340? That's probably for something else (account xp stat). Let me inspect progression_v1.json fully-ish and progression.gd.

- READ `game/scripts/meta/progression.gd` lines 1-90
- READ `game/data/meta/progression_v1.json` lines 1-95

**REASONING:**

Interesting: `measured` block is stale relative to the current curve. It says grace_points 84, max_level 85, total_xp 134340, and table values are for a=37.63,p=1.0. The current curve is a=35,p=0.25; whole-tree XP would be much lower (~7,165 per note). The code (progression.gd) ignores `measured` (reads only level.curve and level.points_per_level), so this is stale data, not a gameplay bug. But the decision at line 2978 says "the whole tree needs 7,165 XP (data/meta/progression_v1.json)" while the data's measured.total_xp says 134,340. That's a real spec-vs-data contradiction. Note: `measured` is generated by level_sim.py and apparently not regenerated. Also measured.max_level=85 vs current computed max_level(). Grace points total now: 84? Let me compute grace_points_total from grace_v3.json not feasible manually. But the measured block is stale.

Also DECISIONS 2882-2887 says "a 37.63 → 3.763" then 2978 says "was 3.763·L" → now 35·L^0.25. So the 2882 section was superseded by 2978. The data note preserves both history. Fine.

Now respawn 1.5 s: search minis.gd/tower.gd.

- GREP `{"pattern": "1\\.5|respawn|cooldown|gate", "path": "game/scripts/minis.gd", "limit": 30}`

```
Found 3 matches
game/scripts/minis.gd:
  Line 4: ## node cooldown and no count cap. Its attacks run slots.attack (the donor's own attack in the host element plus the

  Line 22: var icd: Dictionary = {}                # kept for tools; vNext never writes a cooldown

  Line 36: func gate(ops: Array, _ctx: Dictionary) -> Array:
```
- GREP `{"pattern": "summon|respawn|1\\.5", "path": "game/scripts/tower.gd", "limit": 30}`

```
Found 30 matches
game/scripts/tower.gd:
  Line 20: const SummonRuntime := preload("res://scripts/summon_runtime.gd")

  Line 56: var summon = null               # summon op dict

  Line 398: 	# depth-0 summon / armour ops drive this tower's own summon; grafted (mini) summons stay in the event ops

  Line 400: 	summon = null

  Line 403: 			summon = o

  Line 604: 		ctx["summon_attack"] = true

  Line 626: 			_wear_summon(dt)

  Line 630: 		return                                     # a supporter never attacks (no hit, projectile, summon or field)

  Line 673: 					var mp_mult: float = game.mods.value("v3_summon_period", 1.0, {"rune": "meteor"}) if game.get("mods") != null and game.mods.any("v3_summon_period") else 1.0

  Line 674: 					timer = float(summon.params.period) * mp_mult / (game.pace("attack_speed") * attack_speed()) * _tower_interval() + carry(timer, attack_dt)

  Line 826: 	var P: Dictionary = summon.params

  Line 844: # ---------------------------------------------------------------- summons

  Line 849: 	return game.cell_world(game.summon_cell(ahead))

  Line 854: 	var P: Dictionary = summon.params

… (34 more lines)
```

**REASONING:**

Respawn 1.5 s verified at tower.gd:923 and :970. Good.

Now let me check the double-wave rule and run_v3 code. Search for "double" in scripts.

- GREP `{"pattern": "double_wave|double wave|çift dalga|double_waves|1\\.25", "path": "game/scripts", "limit": 40}`

```
Found 40 matches
game/scripts/enemy_camps.gd:
  Line 188: 	# with_next (run v3 double wave): waves n and n+1 march together; their camps are disjoint (game.can_double_wave)

  Line 368: 		fa *= game.v3_double_mult()                        # double wave: +25 % Faith


game/scripts/vfx.gd:
  Line 521: 		core.scale = Vector3(size * 0.55, size * 1.25, size * 0.55)

  Line 972: 	var fit: float = minf(1.06, (Kit.aura_limit(e.kind) - 0.004) / (1.25 * half_diag))

  Line 2262: 				_strip(l.pts, l.w * 1.25, Styles.color(str(l.el), "dark"), env, am, false, 1.0, true)     # dark edge, clearly visible (critic r13/r14)


game/scripts/enemy.gd:
  Line 1033: 			tw.tween_property(model, "scale", Vector3(bx * 1.25, by * 0.12, bz * 1.25), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


game/scripts/v3_artifacts.gd:
  Line 89: 	if "V3_BLIND_AIM" in owned and e.has("blind"): m *= _p("V3_BLIND_AIM", "mult", 1.25)

  Line 91: 	if "V3_BARE_TARGET" in owned and float(e.effective_armor()) <= 0.001: m *= _p("V3_BARE_TARGET", "mult", 1.25)


game/scripts/artifacts.gd:
  Line 317: 	return float(param("S05", "wave_clear_mult", 1.25))


game/scripts/bodies.gd:
… (84 more lines)
```
- GREP `{"pattern": "double|boss_wave|champion", "path": "game/scripts/run_v3.gd", "limit": 30}`

```
Found 7 matches
game/scripts/run_v3.gd:
  Line 62: ## Mana (and wave-clear / champion money) multiplier of a tier: harder content pays more.

  Line 94: static func champion(camp_type: String) -> Dictionary:

  Line 95: 	return cfg().champions.get(camp_type, cfg().champions.camp)

  Line 98: ## Leak damage of a champion: ceil(base x remaining HP share), at least 1 while it is alive.

  Line 99: static func champion_leak(camp_type: String, hp_left_frac: float) -> int:

  Line 100: 	return maxi(1, ceili(float(champion(camp_type).leak_base) * clampf(hp_left_frac, 0.0, 1.0)))

  Line 158: ## legacy 1-camp boss saves (`camp_count == 1`). "*" (final champion attack) is implied by each camp's last wave.
```
- READ `game/scripts/game.gd` lines 1490-1534

**REASONING:**

Double wave implemented per decision. Note bonus: decision says "Ödül: öldürme manası/taşı, İnanç ve iki dalganın dalga sonu ödülü ×1,25." Code V3_DOUBLE_BONUS=1.25 applied in enemy_camps.gd:368 for Faith, and presumably mana/stones. Let me check where v3_double_mult used: enemy_camps 368 only? Let me grep.

- GREP `{"pattern": "v3_double_mult|v3_double", "path": "game", "include": "*.gd"}`

```
Found 14 matches
game/ui/hud_status.gd:
  Line 254: 	double_btn.tooltip_text = T.t("v3_double_wave_tip")


game/scripts/game.gd:
  Line 1272: 	var waves_done: Array = [wave - 1, wave] if v3_double else [wave]

  Line 1280: 	reward *= v3_double_mult()

  Line 1281: 	v3_double = false

  Line 1497: var v3_double := false

  Line 1500: func v3_double_mult() -> float:

  Line 1501: 	return V3_DOUBLE_BONUS if v3_double else 1.0

  Line 1524: 	v3_double = true

  Line 1526: 	if wave_state == "build": v3_double = false      # start refused

  Line 1688: 	var step := 2 if v3_double else 1

  Line 2175: 	reward_mult *= v3_double_mult()


game/scripts/enemy_camps.gd:
  Line 368: 		fa *= game.v3_double_mult()                        # double wave: +25 % Faith

… (5 more lines)
```

**REASONING:**

Double wave bonus is applied to wave reward (game.gd:1280), faith (enemy_camps:368), and something at 2175 (kill mana?). Let me check 1260-1290 and 2165-2180 briefly.

Actually let me be efficient. I'll trust it's implemented; test exists (test_run_v3_live.gd:87).

Now check the other concrete decisions:
- "v3 haritalarında keşif yok (K15)" - fog only at edges.
- Tower same rune dropped combines in place (3059).
- Profile = save slot (slots.gd).
- Poison corrosion.
- Chest bands.

Let me check the tower same-rune combine. Search rune_store or game for "same rune".

- GREP `{"pattern": "same_rune|same rune|aynı rün|combine_in_place|socket.*combine", "path": "game/scripts", "limit": 30}`

```
Found 10 matches
game/scripts/vfx.gd:
  Line 409: 	if name in ["tower_build", "tower_sell", "rune_socket", "rune_unsocket", "rune_combine"]:


game/scripts/tutorial.gd:
  Line 127: 		"place", "socket", "combine", "graft":


game/scripts/rune_store.gd:
  Line 328: ## rune is the same item combines in the socket instead of swapping. Same rule, caps and fee as the inventory combine.

  Line 334: 	# only the very same rune (same grafts too): a different tree on the same root is a replacement, not a combine


game/scripts/support/support_data.gd:
  Line 77: ## ApplyStatus of the same rune (toxic_stack → poison, mana_echo → mana_mark).


game/scripts/locale/tr.json:
  Line 717:     "v4_root_family_mismatch": "Kök aktarımı yalnız aynı rün ailesinde yapılır.",

  Line 1164:     "tip_inv_actions": "Üstüne aynı rün: birleştir · çift tık: kule / masa",


game/scripts/game.gd:
  Line 3309: func socket(t, idx: int, combine_same := true) -> bool:

  Line 3322: ## A rune dropped on a tower holding the same rune combines there (user 9 Dec 2026); idx < 0 = the craft output.

… (3 more lines)
```
- GREP `{"pattern": "corrosion|heal_supp|hydrostatic_head|ability_migrations", "path": "game", "include": "*.gd", "limit": 40}`

```
Found 40 matches
game/scripts/combat.gd:
  Line 589: 	if head_amp > 0.0 and game.get("mods") != null and game.mods.any("v3_hydrostatic_head_damage"):

  Line 590: 		head_amp = game.mods.value("v3_hydrostatic_head_damage", head_amp, {"rune": str(head_reader.get("rune", "water"))})


game/scripts/save_system.gd:
  Line 180: 	SlotMigrations.saved(data, game.spec.get("ability_migrations", {}))


game/scripts/save_codec.gd:
  Line 369: 		var slot := SlotMigrations.slot(ctx.spec.get("ability_migrations", {}), root.rune, str(key))

  Line 372: 		if is_same(root, host) and not str(root.get("pick", "")).is_empty() and SlotMigrations.slot(ctx.spec.get("ability_migrations", {}), root.rune, root.pick) != slot:

  Line 399: 				var ab := SlotMigrations.slot(ctx.spec.get("ability_migrations", {}), root.rune, str(id))

  Line 418: 			var pick := SlotMigrations.slot(ctx.spec.get("ability_migrations", {}), n.rune, n.pick)


game/tools/army_combo_probe.gd:
  Line 214: 	if text.contains("stone_skin") or text.contains("heal_suppression"): return "Savunma / iyileşme bastırma için saldıran veya iyileşen düşman yok; bu akışta koşul oluşmaz."


game/scripts/rune_lib.gd:
  Line 290: 	SlotMigrations.node(n, spec.get("ability_migrations", {}))


game/scripts/rune_describe.gd:
… (90 more lines)
```

**REASONING:**

The poison corrosion claim: "G3 mekaniği Aşındırma (corrosion, StatusArmorCorrode)... Eski heal_suppression kimliği ability_migrations.poison ile corrosion'a göçer." I see heal_supp in many places still (enemy_support.gd:68-77, implementation of heal suppression from poison's heal_supp). Need to check whether corrosion exists in rune_mechanics_v1.json and whether ability_migrations.poison maps heal_suppression→corrosion. Let me grep data.

- GREP `{"pattern": "corrosion|acid_shred|armor_corrode|StatusArmorCorrode", "path": "game", "limit": 50}`

```
Found 50 matches
game/tools/vnext/locale_vnext.py:
  Line 89:              'corrosion': ('Corrosion',

  Line 90:                            "Each stack of this Poison melts {acid_shred_pct}% off the target's armor; the armor "

  Line 92:                            'Each Poison stack melts {acid_shred_pct}% armor'),

  Line 368:              'corrosion': ('Aşındırma',

  Line 369:                            'Bu Zehir’in her yığını düşmanın zırhından %{acid_shred_pct} eritir; yığınlar düştükçe '

  Line 371:                            'Her Zehir yığını zırhtan %{acid_shred_pct} eritir'),

  Line 761:         'corrosion': 'Corroding {status}',

  Line 831:         'corrosion': 'Aşındıran {status}',


game/tools/vnext/build_spec.py:
  Line 195:           "acid_shred": "$acid_shred"}

  Line 204:         "3": {"dps": 7.0, "dur": 5.0, "max_stacks": 4, "heal_supp": 0.30, "acid_shred": 0.02},

  Line 205:         "4": {"dps": 14.0, "dur": 5.5, "max_stacks": 5, "contagion": 2, "heal_supp": 0.35, "acid_shred": 0.025},

  Line 206:         "5": {"dps": 28.0, "dur": 6.0, "max_stacks": 8, "heal_supp": 0.40, "persist": 0.35, "acid_shred": 0.03},

  Line 219:         ab("corrosion", 3, ["poison"], "corrode", "status_apply", "Aşındırma", "armor_reduction",

… (98 more lines)
```
- GREP `{"pattern": "\"poison\"|heal_suppression", "path": "game/data/rune_mechanics_v1.json", "limit": 30}`

```
Found 18 matches
game/data/rune_mechanics_v1.json:
  Line 546:   "poison": "zehir",

  Line 687:   "poison": {

  Line 1736:   "poison": {

  Line 1740:    "element": "poison",

  Line 1789:     "poison": {

  Line 1791:      "status": "poison",

  Line 1792:      "element": "poison",

  Line 1811:       "poison"

  Line 1842:        "poison": {

  Line 1844:         "status": "poison",

  Line 1845:         "element": "poison",

  Line 1860:       "poison"

  Line 1901:       "poison"

  Line 1940:       "poison"

… (7 more lines)
```

**REASONING:**

Poison/Water decision is implemented in data: acid_shred grades, corrosion ability G3, ability_migrations.poison heal_suppression→corrosion at rune_mechanics_v1.json:6407-6408. Good.

Now check effective_armor in enemy.gd vs Python sim.effective_armor.

- GREP `{"pattern": "func effective_armor|acid_shred", "path": "game/scripts/enemy.gd"}`

```
Found 4 matches
game/scripts/enemy.gd:
  Line 709: func effective_armor() -> float:

  Line 716: 	if p_parent != null and p_parent.get("mods") != null and p_parent.mods.any("v3_poison_acid_shred"):

  Line 717: 		per_stack = p_parent.mods.flat("v3_poison_acid_shred", {"status": "poison"})

  Line 721: 				var ps := maxf(per_stack if s == "poison" else 0.0, float(pv.get("acid_shred", 0.0)))   # = rules/python/sim.py
```
- GREP `{"pattern": "def effective_armor", "path": "game/rules/python"}`

```
Found 1 matches
game/rules/python/sim.py:
  Line 101:     def effective_armor(self) -> float:
```

**REASONING:**

Good, implemented.

Now check slots.gd (profile = whole save slot). And the "KRP yok v3" claim, "menu keeper band", tree node visuals. These are UI-heavy; I can verify slots.gd.

Let me read slots.gd key parts.

- READ `game/scripts/meta/slots.gd` lines 1-90
- GREP `{"pattern": "HRP|hrp|holy_rune|faith_currency|KRP", "path": "game/scripts", "limit": 30}`

```
Found 30 matches
game/scripts/enemy_camps.gd:
  Line 440: 		if game.meta != null: game.meta.on_camp_boss(id)     # F3: hrp, once per run/map/camp (account claim)


game/scripts/structures.gd:
  Line 9: const HRP_ICON := "rune_light_g5"     # temporary: an existing Penpot export until the hrp icon is designed

  Line 594: 	if game.meta != null: game.meta.poi_roll(id)      # F3: one seeded hrp-card roll per POI instance

  Line 961: 	if d.mode == "structure" and bool(view.options[index].get("hrp", false)):

  Line 962: 		return _choose_hrp(str(d.poi))

  Line 1570: 	# F3: the hrp card is one more alternative beside the structure's own options (they all stay).

  Line 1575: 		out.options.append({"label": T.t("hrp_card", {"n": int(game.meta.cfg().poi.quantity)}), "cost": _cost_text(tq) if tribe_due else "",

  Line 1577: 			"hrp_amount": int(game.meta.cfg().poi.quantity),

  Line 1578: 			"icon": "rune/resource__icon__krp-64", "hrp": true, "disabled": tribe_due and game.stones < int(tq.stones)})

  Line 1592: ## Taking the hrp card consumes what this structure's own choice consumes (tribe: its stone price and a right;

  Line 1594: func _choose_hrp(id: String) -> bool:

  Line 1611: 	_receipt(id, [T.t("structure_reward_hrp", {"n": n})], "", [{"kind": "hrp", "amount": n}])


game/scripts/game.gd:
… (44 more lines)
```

**REASONING:**

KRP engine still exists (as the decision says "KRP motoru eski mod için durur"). Need to check v3 hides menu plate/account page/camp boss reward in Faith language. That's UI; harder to verify quickly. Mark partial/UNVERIFIED for specifics.

I realize I need to manage scope. Let me now verify several more concrete things quickly:

1. Castle court fixed plan (castle_court.gd) - read header/functions.
2. World spread v5 layout_v5 / compact size.
3. Baked shadows presets low/medium/high vs ultra.
4. Front marker ranks R0-R4.
5. Enemy speed table values.
6. Chest rarity bands.
7. "Kalede takas yok" (exchange in castle absent) in bazaar_v3.
8. smith dismantle lossless: recover_tower.

Let me do these in parallel greps/reads.

- GREP `{"pattern": "rank_for|R0|R1|R2|R3|R4|raid|warband|champion", "path": "game/scripts/world/front_markers.gd", "limit": 40}`

```
Found 9 matches
game/scripts/world/front_markers.gd:
  Line 8: ##   R0 raid (one camp, an early attack)        bright red shield, one gold chevron

  Line 9: ##   R1 warband (one camp, its 3rd+ attack)      deeper red, two chevrons

  Line 10: ##   R2 converging (two or more camps)           crimson, three chevrons, gold rim

  Line 11: ##   R3 champion (one camp's final attack)       dark crimson, gold side spikes, a skull

  Line 12: ##   R4 champions (two or more final attacks)    black, gold crown and rim, two skulls

  Line 14: ## R2+ breathe a soft rank-coloured halo; the badge grows a little with the rank. View only: derived from the public

  Line 45: 			parts.append("%d:%s:%d" % [road, str(at.get("cell", "-")), rank_for(road, wave)])

  Line 59: 			_marks.append(_build(road, at.cell, rank_for(road, wave), bool(at.get("camp", false))))

  Line 64: func rank_for(road: int, wave: int) -> int:
```
- GREP `{"pattern": "baked|shadow_mode|ultra|\"low\"|\"medium\"|\"high\"", "path": "game/scripts/graphics.gd", "limit": 40}`

```
Found 15 matches
game/scripts/graphics.gd:
  Line 11: ## difference on the voxel scene (mean pixel delta 1.6/255), so high and ultra use it too. The fps cap

  Line 14: const PRESETS := ["low", "medium", "high", "ultra"]

  Line 15: const DEFAULT := "high"

  Line 18: 	"low":    {"ssao": false, "ssao_half": true,  "ssil": false, "msaa": Viewport.MSAA_DISABLED, "shadow_splits": 2, "shadow_blur": 1.0, "shadow_q": 2, "shadow_atlas": 2048, "shadow": "baked"},

  Line 19: 	"medium": {"ssao": true,  "ssao_half": true,  "ssil": false, "msaa": Viewport.MSAA_2X,      "shadow_splits": 2, "shadow_blur": 1.5, "shadow_q": 3, "shadow_atlas": 2048, "shadow": "baked"},

  Line 20: 	"high":   {"ssao": true,  "ssao_half": true,  "ssil": false, "msaa": Viewport.MSAA_2X,      "shadow_splits": 2, "shadow_blur": 2.2, "shadow_q": 4, "shadow_atlas": 4096, "shadow": "baked"},

  Line 21: 	"ultra":  {"ssao": true,  "ssao_half": true,  "ssil": true,  "msaa": Viewport.MSAA_4X,      "shadow_splits": 4, "shadow_blur": 2.2, "shadow_q": 5, "shadow_atlas": 4096, "shadow": "realtime"},

  Line 26: ## instead of computing them"): static casters are baked into a ground mask once (scripts/world/baked_shadows.gd),

  Line 30: static var baked := false

  Line 32: ## ultra keeps both.

  Line 65: 	# Soft-shadow filter quality (0 hard … 5 ultra) + orthographic-fit shadow atlas (4096 gives ~4 texels/voxel).

  Line 68: 	baked = str(p.get("shadow", "realtime")) == "baked"

  Line 70: 	planar.set_shader_parameter("strength", 0.5 if baked else 0.0)

  Line 73: 		sun.shadow_enabled = not baked

… (1 more lines)
```
- GREP `{"pattern": "\"fast\"|\"normal\"|\"mage\"|\"brute\"|\"boss\"|\"shielded\"|\"support\"", "path": "game/data/rune_mechanics_v1.json", "limit": 40}`

```
Found 40 matches
game/data/rune_mechanics_v1.json:
  Line 599:    "normal": 1,

  Line 600:    "fast": 1,

  Line 601:    "brute": 3,

  Line 602:    "boss": 10,

  Line 603:    "support": 2,

  Line 604:    "mage": 2,

  Line 741:    "kind": "support"

  Line 5272:    "normal",

  Line 5273:    "normal",

  Line 5274:    "normal",

  Line 5275:    "fast",

  Line 5276:    "brute"

  Line 5290:       "fast",

  Line 5291:       "fast",

… (54 more lines)
```
- GREP `{"pattern": "layout_v5|compact_world|compact_size|new_runs_compact|new_runs_v3", "path": "game/scripts", "limit": 40}`

```
Found 20 matches
game/scripts/merchants.gd:
  Line 1060: 	if game.map.get("layout_v5", false) and id != "castle":


game/scripts/structure_dressing.gd:
  Line 67: 		if poi.get("layout_v5", false):


game/scripts/world/world_spread.gd:
  Line 2: ## Opt-in layout_v5 spacing/placement, separate from frozen road generation streams.

  Line 61: 	net["layout_v5"] = true

  Line 181: 						"approach": anchor.cell, "seraph": false, "layout_v5": true}


game/scripts/world/world_runtime.gd:
  Line 47: 	var compact := bool(g.campaign.run.modifiers.get("compact_world_v1", false)) if g != null and g.get("campaign") != null else false

  Line 49: 	var default_size := int(cfg.get("compact_size", 52)) if compact else int(cfg.size)


game/scripts/game.gd:
  Line 188: static var new_runs_layout_v5 := true

  Line 219: ## Compact large world (user 2026-11-26): new runs use a moderately smaller 52x52 large world (modifier compact_world_v1);

  Line 221: static var new_runs_compact_world := true

… (23 more lines)
```

**REASONING:**

Note: game.gd line 225: `static var new_runs_v3 := not OS.get_cmdline_args().has("--script")` and line 346 starts run v3 by default for new runs unless `--run_v3`... Wait decision 3016 says "`game.gd new_runs_v3` iş paketleri oynanabilir olana kadar kapalıdır; `--run_v3` ile açılır." But code now has new_runs_v3 = true by default (except script runs). This is a newer state (run v3 shipped). DECISIONS newest sections indicate run v3 is live (9 Dec playtest). So this is superseded, not a contradiction with the newest decision. Fine.

Also note `new_runs_layout_v5` true, compact world applied only when not roads_v1/run_v3. Run v3 uses strip maps.

Graphics baked shadows: low/medium/high baked, ultra realtime. Matches decision 2963-2966.

Front markers ranks match.

Enemy speeds: need the actual speed table. The grep gave threat values, not speeds. Let me find enemy types speeds in data. Search for `"speed"` near enemy types. Maybe in "enemies" section. Let me grep for `1.45` and `0.72`.

- GREP `{"pattern": "1\\.45|0\\.72|0\\.84|0\\.88|0\\.95", "path": "game/data/rune_mechanics_v1.json", "limit": 30}`

```
Found 11 matches
game/data/rune_mechanics_v1.json:
  Line 137:   "note_v2": "Rune Mechanics v2 (2026-11-01): damage depth x0.80 (economy x0.72) per graft level on damage-class numbers (damage, DoT, field damage, propagator power/frac, Mana siphon/mark), control x0.85 (unchanged). Width: every op list (one event or one sub-event slot) groups GRAFTED ops by effect family (Damage+element, each DoT/proc status, field kind, push, Mana siphon, each propagator family); sorted strongest first, rank r is scaled by width_decay^r. No floor: a family on one event is bounded by 1/(1-0.75) = 4x its strongest graft. Host (depth 0) ops are never scaled. Utility statuses (slow, wet, shred, blind, lit, stun, mana mark) are not width-scaled: strongest wins at runtime. Activation (hops, pierce count, fragments, durations, radii) is never scaled - only strength.",

  Line 138:   "depth_economy": 0.72,

  Line 1456:      "chain_power": 0.72,

  Line 5239:     0.95

  Line 5764:    "speed": 1.45,

  Line 5791:    "speed": 0.84,

  Line 5818:    "speed": 0.72,

  Line 5901:    "speed": 0.95,

  Line 5942:    "speed": 0.88,

  Line 6111:    "speed": 0.95,

  Line 6314:    "carrier coefficients / width decay / sibling diminishing / depth x0.72"
```
- READ `game/scripts/world/front_markers.gd` lines 60-94

**REASONING:**

Speed table matches decision (fast 1.45, brute 0.84, boss 0.72, mage/support 0.95, shielded 0.88; normal 1.00 presumably). Good.

Now I should check the "compact map 52" decision - but 2026-12-04 world spread v5 says "the map grows from 64 in 2-cell steps when content does not fit" and layout_v5. compact_world applies only when not roads_v1/run_v3. In world_runtime, compact uses compact_size 52 if modifier. But with layout_v5, the map may grow from 64? Let me check world_gen size handling. Actually `compact_world_v1` is a separate modifier from `layout_v5`; both set for new runs? game.gd:360 sets layout_v5 always for new runs; 361 sets compact_world only if no roads_v1/run_v3. So a new large-world run gets both layout_v5 and compact_world_v1 → base 52 with v5 growth? This could be a subtle inconsistency between "spacing ×1.5" and compact 52. But not necessarily a bug.

OK. Now let me check chests rarity bands (decision 3075-3080). Search bazaar_v3 for chest.

- GREP `{"pattern": "chest|band|rarity", "path": "game/scripts/bazaar_v3.gd", "limit": 50}`

```
Found 50 matches
game/scripts/bazaar_v3.gd:
  Line 160: 	# (one grade or one rarity higher + a visible curse from the 8-curse table, maps_left = 2).

  Line 193: ## Artifact packs (user 9 Dec 2026): N unowned artifacts from one narrow rarity band, keep one.

  Line 197: 	var band := _artifact_band(pdef)

  Line 198: 	if band.is_empty():

  Line 203: 		var rar := _weighted_key(rng, band)

  Line 206: 			for r in band:

  Line 215: 		out.append({"artifact": aid, "rarity": rar})          # the band rarity the pool was drawn from

  Line 219: ## Unowned run-v3 artifacts of one rarity.

  Line 222: func _artifact_pool(rarity: String) -> Array:

  Line 228: 		if not (s in owned) and cat.has(s) and V3Artifacts.rarity(s, str(cat[s].get("rarity", "common"))) == rarity:

  Line 234: func _artifact_band(pdef: Dictionary) -> Dictionary:

  Line 235: 	var band := {}

  Line 236: 	for r in pdef.get("rarity_weights", {}):

  Line 237: 		if float(pdef.rarity_weights[r]) > 0.0 and not _artifact_pool(str(r)).is_empty():

… (74 more lines)
```

**REASONING:**

Chests implemented with narrow band, G5 gamble, artifact band, pack not offered when empty band. Need to check artifact chest price factor 0.6/0.75/0.9. Search in bazaar for `0.6` near artifact pack price.

- GREP `{"pattern": "0\\.6|0\\.75|0\\.9|_artifact_pack_price", "path": "game/scripts/bazaar_v3.gd", "limit": 30}`

```
Found 4 matches
game/scripts/bazaar_v3.gd:
  Line 435: func _artifact_pack_price(pdef: Dictionary, shown: int) -> float:

  Line 443: 	var f: Dictionary = cfg().prices.get("artifact_pack_pricing", {}).get("shown_factor", {"2": 0.6, "3": 0.75, "4": 0.9})

  Line 444: 	return single * float(f.get(str(shown), 0.75))

  Line 880: 				base = _artifact_pack_price(pdef, int(item.get("shown", pdef.get("shown", 3))))
```
- READ `game/scripts/bazaar_v3.gd` lines 900-939

**REASONING:**

Artifact pack price factors match 0.6/0.75/0.9.

Now "Kalede takas yok" - exchange only for money_changer resident/visitor? The castle merchant is separate. Let me check where exchange lines are created - `exchange` product only for money_changer profession. Castle trade? Decision says "Kalede takas yok." Maybe the castle's own merchant UI had an exchange. Hard to verify quickly. Let me search ui for exchange / trade in castle context.

Also smith dismantle lossless: game.recover_tower. Let me check.

- GREP `{"pattern": "func recover_tower", "path": "game/scripts/game.gd"}`

```
Found 1 matches
game/scripts/game.gd:
  Line 3241: func recover_tower(tid: int) -> Dictionary:
```
- GREP `{"pattern": "exchange|takas|trade", "path": "game/scripts/bazaar_v3.gd", "limit": 40}`

```
Found 19 matches
game/scripts/bazaar_v3.gd:
  Line 703: func _trader_free_open_available() -> bool:

  Line 704: 	return _has_artifact("V3S_TRADER") and _free_opens_used < int(config().merchant.trader_free_opens)

  Line 725: 	return game.artifacts.trade_favour_price(price) if price > 0 and game.get("artifacts") != null else price

  Line 742: 			if p.line_type == "exchange":

  Line 813: 		"exchange":

  Line 815: 			m["exchange_used"] = int(m.get("exchange_used", 0)) + 1

  Line 828: 	if kind != "exchange":

  Line 840: 		"exchange":

  Line 842: 			return int(m.get("exchange_used", 0)) < limit and (m in _residents or not bool(m.get("exchange_bought", false)))

  Line 851: 	if p.line_type == "exchange":

  Line 852: 		var base := int(m.rate) + int(config().professions[m.type].step_mana) * int(m.get("exchange_used", 0))

  Line 889: 			mult *= float(game.mods.value("trade_open_price", 1.0)) if game.get("mods") != null else 1.0

  Line 897: 	if _has_artifact("V3S_TRADER") and _free_opens_used < int(config().merchant.trader_free_opens):

  Line 985: 		m["exchange_used"] = 0

… (9 more lines)
```
- READ `game/scripts/game.gd` lines 3235-3274
- READ `game/scripts/bazaar_v3.gd` lines 960-1039

**REASONING:**

recover_tower is lossless (body with grade/paid, rune returned). Good. But note: `inv_put(t.rune)` return value ignored. If inventory has space checked (`store.free_slots() < 1`) then okay. But `inv_put` might fail if the rune has more slots? Eh, one rune = one slot. Fine.

Potential bug in recover_tower: if t.rune != null and store.free_slots() >= 1, inv_put should succeed. Fine. Also towers.erase(t) inside loop? The loop breaks? It iterates over all towers and keeps last match (tids unique). Fine.

Now let me look at castle exchange. Since "exchange" is only a money_changer product, and the castle has no exchange UI in bazaar. I'd need to check the castle merchant lines creation. `_castle_lines` maybe. Search for "castle" functions in bazaar. But this is getting deep. Time to prioritize.

I think I have enough to write a solid report on the newest sections. But the prompt explicitly wants at least the last 40 sections. I have not verified many. Given context limits, I'll scan a few more older sections for concrete decisions that I can check quickly, and mark unverified ones.

Let me read the remaining DECISIONS chunks more quickly, focusing on concrete claims. I've read 2169-3116. Remaining: 0-2169. That's a lot. Let me at least skim 945-2169 and 0-945 with targeted reads. Actually I could use subagents? The `subagent` tool is available (explore/general). I could delegate reading specific DECISIONS sections + verifying against code. But subagents run in the same sandbox with tools; they can read files. That could parallelize. However their reports come back as text; I'd still need evidence. Given the audit requires citations I actually opened, using subagents' citations is risky ("file:line that you actually opened"). I should open cited lines myself.

Practical approach: focus depth on the newest ~20 sections (the ones that matter most and that the task emphasizes "starting near the end"), verify a representative set of concrete claims across them, and be honest about coverage. I'll note in the report which sections were checked and which UNVERIFIED.

Let me now verify a few more from the newest block:

- castle court fixed plan (castle_court.gd) - quick read of header.
- "Kale avlusu" only castle-letter groups add wings; world structures not mounted. Check castle_court.gd annex_owned.
- rune combine in tower (rune_store:328-334) - read.
- "v3 haritalarında keşif yok" - check strip map fog.
- "Çift dalga" done.
- "Zehir/Su" done.
- "Sandık" done.
- "Tüccar v4" mostly done.
- "Profil = yuva" done.
- "KRP yok v3" partial.
- "Menü keeper band" UI - skip/UNVERIFIED.
- "Ağaç düğümleri" UI - skip/UNVERIFIED.
- "Tek kapatma mekaniği" UI - skip.
- "Kale mektupları v2" - events.gd; maybe check "Yok say" absence.
- "Zorluk kademe can ×1.55..." - data/run_v3.json check.
- "9 Ara" difficulty numbers - check run_v3.json.
- "düşman canı tek ölçek" done.
- "Ekip 6 harita" - run_v3.json map_count.
- "harita geçişinde yalnız mana ve taş taşınır; kuleler %60 söküm" - check run_v3/game.
- "yapılar, sis açma ve 4 yollu harita kalkar" - v3.
- "45+16 eser" - artifacts_v3 count.
- "İnanç parası + seviye" - faith.
- "dalga bütçeleri ×1.6".

Let me check data/run_v3.json.

- READ `game/data/run_v3.json` lines 1-120

**REASONING:**

Data confirms 6 maps, tier hp_growth 1.55, count_growth 1.1, in-map 1.14. The decision at 3114 says "Öneri (uygulanmadı): tier.hp_growth 1,55 → 1,35" - indeed data still 1.55, so the proposal is correctly not applied. Good.

Now map transition: only mana and stones carry; towers 60% refund. Search run_v3/game for 0.6 / "dismantle".

- GREP `{"pattern": "0\\.6|refund|travel|map_index \\+ 1|next_map", "path": "game/scripts/game.gd", "limit": 40}`

```
Found 30 matches
game/scripts/game.gd:
  Line 104: var wave_state := "build"               # build | spawning | fighting | resolve | travel | lost

  Line 589: 	await get_tree().create_timer(0.6 if is_v3 else 1.0, true, false, true).timeout     # let the warm-up effects run out under the cover

  Line 674: 	sun.shadow_normal_bias = 1.6       # 0.6 (visual v1) striped flat voxel faces with shadow acne; 1.0 still did (2026-11-08)

  Line 696: 	# takes over its share (glow measured 0.65–0.7 ms in total, docs/research/static_world_perf_2026-12-03.md).

  Line 753: 	var b: Rect2 = wb.bounds.grow(-0.6)

  Line 888: 	if paused or wave_state in ["lost", "travel", "tutorial_won"]:

  Line 913: 	return not wave_state in ["spawning", "fighting", "resolve", "travel", "lost"]

  Line 968: 			break                               # lost / travel / paused inside this frame: stop like a single step would

  Line 1117: 	if not vfx.event("castle_leak", impact + Vector3(0, 0.6, 0), "blood"):      # the castle takes the hit (packs)

  Line 1118: 		vfx.particles(impact + Vector3(0, 1.2, 0), Color(1, 0.6, 0.5), Color(0.8, 0.2, 0.2), 20, 3.0, 0.1, 0.6)

  Line 1179: 					wave_state = "travel"

  Line 1186: 					_next_map.call_deferred()

  Line 1264: 			stream.timer += minf(delay, 0.6) + held_gap

  Line 1324: 	wave_state = "travel"

… (31 more lines)
```
- GREP `{"pattern": "0\\.6|refund|travel|sell", "path": "game/scripts/run_v3.gd", "limit": 30}`

```
No matches found
```
- READ `game/scripts/game.gd` lines 1300-1409

**REASONING:**

Interesting: line 1345 `campaign.run.carry = {"mana": mana, "stones": stones, "artifacts": artifacts.ids()}` after `_v3_salvage()` at 1343. Decision says on map transition only mana and stones carry; towers 60% salvage. But carry includes artifacts.ids() - artifacts carry too (decision 3011 says artifacts slots all open, and artifacts presumably persist across maps in v3). Actually in run v3, artifacts are run-wide, so carrying artifacts is expected. Fine.

Let me check `_v3_salvage` for 60%.

- GREP `{"pattern": "func _v3_salvage", "path": "game/scripts/game.gd"}`

```
Found 1 matches
game/scripts/game.gd:
  Line 1589: func _v3_salvage() -> void:
```
- READ `game/scripts/game.gd` lines 1580-1634

**REASONING:**

Salvage share from data. Check `economy.salvage` in run_v3.json.

- GREP `{"pattern": "salvage|map_bonus|\"economy\"", "path": "game/data/run_v3.json", "limit": 20}`

```
Found 3 matches
game/data/run_v3.json:
  Line 278:   "economy": {

  Line 289:     "salvage": 0.6,

  Line 291:     "map_bonus": {
```

**REASONING:**

0.6 verified.

Now check castle court / annex_owned: decision says only castle-letter groups add wings, world structures not mounted. Let me read castle_court.gd header and annex_owned.

- GREP `{"pattern": "func annex_owned|func arrive|func setup|castle5_temple|castle5_mine|EV_M2|EV_M4", "path": "game/scripts/castle_court.gd", "limit": 30}`

```
Found 6 matches
game/scripts/castle_court.gd:
  Line 8: ##              (temple letters, EV_M2), mine on the other (mine / blood letters, EV_M4)

  Line 25: 	{"id": "temple", "nodes": ["EV_M2"], "model": "castle5_temple"},

  Line 26: 	{"id": "mine", "nodes": ["EV_M4"], "model": "castle5_mine"},

  Line 49: func setup(g) -> void:

  Line 89: static func annex_owned(account, a: Dictionary) -> bool:

  Line 166: func arrive(animate: bool) -> void:
```
- READ `game/scripts/castle_court.gd` lines 1-40

**REASONING:**

Castle court matches decision: fixed plan, wings only from EV_M2/EV_M4, booths at (3,±1),(4,±1). Note BOOTH_SLOTS has 4 slots but decision says "köşkler yolun iki yanında karşılıklı çarşı sokağı (3/4, ±1)". Matches.

Decision also says "kanatlar kalenin iki yanında (0, ±3)". Header says wings (0, ±3). Good.

Now check combine in tower: rune_store.gd:328-334.

- READ `game/scripts/rune_store.gd` lines 320-379
- READ `game/scripts/game.gd` lines 3300-3344

**REASONING:**

Tower combine implemented. Note a subtle issue: `tower_combine_ok` rejects when grade >= 5 but doesn't check the unlock grade cap in combine_on_tower? It does at line 337. Fine. `_merged` presumably merges grafts. Good.

Now let's check run v3 no exploration (K15): strip maps start open, scout wisp off, fog only at edges. Check world_runtime/config or run_v3. Search "probe" and "v3" and "explored".

- GREP `{"pattern": "run_v3|v3|probe|scout|explor", "path": "game/scripts/world/world_runtime.gd", "limit": 40}`

```
Found 40 matches
game/scripts/world/world_runtime.gd:
  Line 2: ## Large world at runtime: exploration (visibility.gd), its drawing (fog_view.gd + terrain_view.gd), the scout

  Line 3: ## wisp (probe.gd), the stage-entry compatibility anchor, enemies hidden under fog, and the save blob.

  Line 7: ## - Exploration is permanent and only the wisp (and the start area) explores. Camera movement never does.

  Line 8: ## - Enemies of wave n enter the precomputed route at Rules.entry_index(n): exploring never moves it.

  Line 9: ## - Enemies on unexplored cells are simulated normally but not drawn; towers do not target them.

  Line 10: ## - When the entry cell itself is explored, enemies depart an enemy camp (enemy_camps.gd).

  Line 14: const Probe := preload("res://scripts/world/probe.gd")

  Line 30: var probe

  Line 31: var no_scout := false     # run v3 strip maps: map open from the start, no scout wisp (K15)

  Line 62: ## Before the world is built: exploration state with the castle surroundings open.

  Line 68: 	# Run v3 (K15): no exploring — the whole strip (+1 cell) is open from the start; fog only frames the edges.

  Line 69: 	no_scout = map.get("v3", {}).has("strip_rect")

  Line 70: 	if no_scout:

  Line 71: 		var r: Rect2i = (map.v3.strip_rect as Rect2i).grow(1)

… (54 more lines)
```

**REASONING:**

K15 implemented (world_runtime.gd:31, 68-88).

Now check the "9 Dec" difficulty decision "Zehir İzi özyinelemesi (gücün büyük kısmı) hata olarak düzeltilir" - could be verified but too deep.

Now let me check the "menu keeper band" and faith tree view quickly? These are UI; likely implemented but hard. I'll mark UNVERIFIED where appropriate.

I should also cover older sections. The prompt says at least last 40 sections. There are 49 total. To honestly claim coverage, I could read the rest of the doc. But context is limited. Let me at least read remaining DECISIONS chunks quickly with lower depth: 1583-2169, 945-1583, 160-945, 0-160. That's ~2100 lines. That's a lot of tokens but maybe acceptable? My context budget is large (1M). Actually I'm a long-context model. Let me read the rest in two big reads (1583-2169 and 945-1583), then 160-945, 0-160. That's ~3100 lines total ~ maybe 60k tokens. Fine.

But then verifying each concrete decision is impossible. I'll scan for concrete claims and spot-check the most checkable. Let me read 1583-2169.

- READ `game/docs/DECISIONS.md` lines 1583-2172
- READ `game/docs/DECISIONS.md` lines 1-160
- READ `game/docs/DECISIONS.md` lines 945-1384
- READ `game/docs/DECISIONS.md` lines 1385-1584
- READ `game/docs/DECISIONS.md` lines 160-599
- READ `game/docs/DECISIONS.md` lines 600-944
- READ `game/docs/DECISIONS.md` lines 2568-2849
- GREP `{"pattern": "scaled_stats\\(", "path": "game", "include": "*.gd", "limit": 40}`

```
Found 21 matches
game/tools/phase2_waves.gd:
  Line 45: 				var st: Dictionary = Enemy.scaled_stats(t, base, g.spec, n, m)


game/scripts/golem_defense.gd:
  Line 20: 	var current := Enemy.scaled_stats(normal, game.wave_hp(wave) * mult, spec, wave, map_index)

  Line 22: 	var first := Enemy.scaled_stats(normal, base, spec, 1, 1)


game/scripts/dev/wave_lab.gd:
  Line 49: 		var st: Dictionary = Enemy.scaled_stats(types[k], hp_base * game.campaign.multiplier(n, "hp", k == "boss") / maxf(1e-9, game.campaign.multiplier(n, "hp")), game.spec, n, maxi(1, map_index))


game/scripts/enemy.gd:
  Line 342: static func scaled_stats(t: Dictionary, hp_base: float, spec: Dictionary = {}, wave: int = 1, map_index: int = 1) -> Dictionary:

  Line 378: 	var stats := scaled_stats(t, hp_base, spec, wave, map_index)

  Line 385: 		var current := scaled_stats(normal, hp_base, spec, wave, map_index)

  Line 388: 			_normal_first_hp_val = float(scaled_stats(normal, first_base, spec, 1, 1).hp)


game/scripts/enemy_info.gd:
  Line 21: 	var scaled := Enemy.scaled_stats(types[kind], hp_base, spec, wave, map_index)

  Line 45: 		var child_scaled := Enemy.scaled_stats(child_type, hp_base, spec, wave, map_index) if not child_type.is_empty() else {}

… (31 more lines)
```
- GREP `{"pattern": "map_index", "path": "game/scripts/enemy_camps.gd", "limit": 20}`

```
Found 7 matches
game/scripts/enemy_camps.gd:
  Line 101: 		schedule = _v3_plan(int(game.campaign.run.map_index), n).slice(completed_wave).map(func(ids): return ids.filter(func(id): return id < n)).filter(func(ids): return not ids.is_empty())

  Line 103: 		schedule = Director.plan(camps, game.seed_value, int(game.campaign.run.map_index), completed_wave, recent, data) if tutorial.is_empty() else tutorial.schedule.slice(completed_wave)

  Line 172: 	var budgets := Director.budgets(virtual, ids, n, int(game.campaign.run.map_index), data,

  Line 178: 		var generated := Threat.director_wave(virtual[id], budget, n, game.seed_value, game.spec, data, int(game.campaign.run.map_index), s_kinds)

  Line 225: 	var index := int(game.campaign.run.map_index)

  Line 290: func _v3_plan(map_index: int, camp_count: int) -> Array:

  Line 291: 	var plan := RunV3.plan_ids(map_index, camp_count)
```
- GREP `{"pattern": "func director_wave|map_index|scaled_stats", "path": "game/scripts/camp_threat.gd", "limit": 30}`

```
Found 1 matches
game/scripts/camp_threat.gd:
  Line 131: static func director_wave(camp: Dictionary, attack: Dictionary, wave: int, seed_val: int, spec: Dictionary, data: Dictionary, biome := 1, previous_s_kinds: Array = []) -> Dictionary:
```
- READ `game/scripts/enemy_camps.gd` lines 160-239
- GREP `{"pattern": "\"doc\"|\"count\"|\"slots\"|\"start_slots\"", "path": "game/data/artifacts_v3.json", "limit": 20}`

```
Found 1 matches
game/data/artifacts_v3.json:
  Line 3:   "doc": "Run v3 artifact catalogue (Claude, 2026-12-07; docs/design/run_v3/ARTIFACTS.md). Only runs with the run_v3 modifier draw from 'pool' / 'start_pool'. 'keep' entries reuse an artifacts_v1 id (its effect code) with v3 numbers in 'params'; 'new' entries are merged into the catalogue as v3-only ids. 'mods' are build_mods entries {stat, kind, value, filter}; 'hook' names a combat/economy hook in scripts/v3_artifacts.gd. 'impl': 'pending' = data in place, behaviour still to be coded (listed in work/run_v3/PROGRESS.md).",
```
- READ `game/scripts/run_v3.gd` lines 1-120