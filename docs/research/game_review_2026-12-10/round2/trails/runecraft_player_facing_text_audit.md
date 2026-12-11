# Trail: RuneCraft player-facing text audit
session `ses_d9f88bf83ffeMOKAuY9mZNUNck`, about 16.9 M tokens read; no report was written.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303
- READ `game/docs/DECISIONS.md` lines 1-565
- READ `game/TODO.md` lines 1-152
- EXECUTE `{"code": "const fsTools = [];\n// shell isn't in code mode catalog; use fetch? no. Use glob/read outside. Let's just search with glob for locale files.\nconst g = await tools.search({ query: \"locale\" });\nreturn g;"}`

```
{"items":[],"remaining":0,"next":null}
```
- GLOB `{"pattern": "scripts/locale/*", "path": "game"}`

```
game/scripts/locale/tr.json
game/scripts/locale/meta_en.json
game/scripts/locale/en.json
```
- READ `game/scripts/locale/en.json` lines 1-120
- READ `game/scripts/locale/tr.json` lines 1-60
- EXECUTE `{"code": "const q = await tools.search({ query: \"run shell command terminal\", limit: 20 });\nreturn q;"}`

```
{"items":[{"path":"tools.automation.create","description":"Create an automation that runs a prompt, a Code Mode script, or a shell command once at a set time, on an interval, on a cron, or when an MCP server sends an event.","signature":"tools.automation.create({\n  /** A short label shown in lists. @minLength 1 */\n  name: string,\n  /**\n   * When it runs: { type: \"at\", at: \"in 20 minutes\" | \"2026-10-27T09:00\" }, { type: \"every\", every: \"1 hour\" } or { type: \"cron\", cron: \"0 9 * * 1-5\" }, each with an optional tz. Or { type: \"event\", server, event, args? } for a connected MCP server advertising push delivery.\n   */\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  /**\n   * What it does: { type: \"prompt\", prompt, to? } sends a prompt; { type: \"code\", code, args? } runs Code Mode; { type: \"shell\", command } runs a fixed shell command.\n   */\n  action: {\n      type: \"prompt\",\n      /**\n       * The message the target Session receives, with enough context to act on it without this conversation.\n       * @minLength 1\n       */\n      prompt: string,\n      to?: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      /**\n       * Code Mode JavaScript run on each trigger with no model (32 KB output cap). Call tools statically as tools.<ns>.<tool>(...) or tools[\"ns-name\"].tool(...); each is authorized once at creation to run unattended. Receives input = { state, now, runs, args } (also globals): state starts null, now is epoch ms, runs counts earlier runs. Event triggers also receive input.event = { id, timestamp, data }; data follows the event type's payloadSchema. Return nothing, or { state?, done?, send? }. JSON state is kept for the next run; done: true stops. lastOutput shows the delivery target and any logs. Return at most one send per run. { send: { prompt } } steers the creating session; { send: { prompt, to: { subagent } } } starts a permitted child that does not report back. No session IDs. Omit send to stay quiet. A rejected send commits neither state nor done. Example code string: if (runs < 2) return; return { done: true, send: { prompt: \"Three checks elapsed. Review the build.\" } }\n       * @minLength 1\n       */\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** The fixed shell command to run on each trigger without a model. @minLength 1 */\n      command: string,\n    },\n  expires?: string,\n}): Promise<{\n  /** @pattern ^aut_ */\n  id: string,\n  name: string,\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  tz: string,\n  status: \"active\" | \"paused\" | \"done\",\n  nextDueAt?: string,\n  expires?: string,\n  runCount: number,\n  lastRunAt?: string,\n  lastOutcome?: \"fired\" | \"late\" | \"skipped\" | \"disabled\" | \"failed\" | \"expired\",\n  action: {\n      type: \"prompt\",\n      prompt: string,\n      to: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** @minLength 1 */\n      command: string,\n    },\n  lastOutput?: string,\n  state?: unknown,\n}>"},{"path":"tools.automation.pause","description":"Pause an automation. It keeps its settings and does not run until resumed.","signature":"tools.automation.pause({\n  /** Automation id from automation.list. @pattern ^aut_ */\n  id: string,\n}): Promise<{\n  /** @pattern ^aut_ */\n  id: string,\n  name: string,\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  tz: string,\n  status: \"active\" | \"paused\" | \"done\",\n  nextDueAt?: string,\n  expires?: string,\n  runCount: number,\n  lastRunAt?: string,\n  lastOutcome?: \"fired\" | \"late\" | \"skipped\" | \"disabled\" | \"failed\" | \"expired\",\n  action: {\n      type: \"prompt\",\n      prompt: string,\n      to: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** @minLength 1 */\n      command: string,\n    },\n  lastOutput?: string,\n  state?: unknown,\n}>"},{"path":"tools.automation.list","description":"List this project's automations with their status and next run, and the current time.","signature":"tools.automation.list(): Promise<{\n  /** The current time, in UTC. */\n  now: string,\n  automations: Array<{\n      /** @pattern ^aut_ */\n      id: string,\n      name: string,\n      trigger: {\n          type: \"at\",\n          /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n          at: string,\n          tz?: string,\n        } | {\n          type: \"every\",\n          /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n          every: string,\n          tz?: string,\n        } | {\n          type: \"cron\",\n          cron: string,\n          tz?: string,\n        } | {\n          type: \"event\",\n          /** @minLength 1 */\n          server: string,\n          /** @minLength 1 */\n          event: string,\n          args?: {},\n        },\n      tz: string,\n      status: \"active\" | \"paused\" | \"done\",\n      nextDueAt?: string,\n      expires?: string,\n      runCount: number,\n      lastRunAt?: string,\n      lastOutcome?: \"fired\" | \"late\" | \"skipped\" | \"disabled\" | \"failed\" | \"expired\",\n      action: {\n          type: \"prompt\",\n          prompt: string,\n          to: {\n              /** @pattern ^ses */\n              session: string,\n              subagent?: unknown,\n            } | {\n              subagent: string,\n              session?: unknown,\n            },\n        } | {\n          type: \"code\",\n          code: string,\n          args?: unknown,\n        } | {\n          type: \"shell\",\n          /** @minLength 1 */\n          command: string,\n        },\n      lastOutput?: string,\n      state?: unknown,\n    }>,\n}>"},{"path":"tools.automation.resume","description":"Resume a paused automation. A missed `at` runs once; repeating timers resume at their next slot. Event watches request replay from their saved cursor.","signature":"tools.automation.resume({\n  /** Automation id from automation.list. @pattern ^aut_ */\n  id: string,\n}): Promise<{\n  /** @pattern ^aut_ */\n  id: string,\n  name: string,\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  tz: string,\n  status: \"active\" | \"paused\" | \"done\",\n  nextDueAt?: string,\n  expires?: string,\n  runCount: number,\n  lastRunAt?: string,\n  lastOutcome?: \"fired\" | \"late\" | \"skipped\" | \"disabled\" | \"failed\" | \"expired\",\n  action: {\n      type: \"prompt\",\n      prompt: string,\n      to: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** @minLength 1 */\n      command: string,\n    },\n  lastOutput?: string,\n  state?: unknown,\n}>"},{"path":"tools.opencode.session.move","description":"Move a session to another directory, or omit sessionID to move the current session. The current session moves at the next safe boundary; do not run destination-dependent tools in the same execute call.","signature":"tools.opencode.session.move({\n  /** Omit to move the current session. @pattern ^ses */\n  sessionID?: string,\n  /** Destination directory, relative to the target session's directory or absolute. Supports ~. @minLength 1 */\n  directory: string,\n}): Promise<{\n  /** @pattern ^ses */\n  sessionID: string,\n  directory: string,\n}>"},{"path":"tools.automation.delete","description":"Delete an automation for good.","signature":"tools.automation.delete({\n  /** Automation id from automation.list. @pattern ^aut_ */\n  id: string,\n}): Promise<{\n  /** @pattern ^aut_ */\n  id: string,\n  removed: boolean,\n}>"}],"remaining":0,"next":null}
```
- GREP `{"pattern": "^  \"[a-z_]+\":", "path": "game/scripts/locale/en.json", "limit": 200}`

```
Found 14 matches
game/scripts/locale/en.json:
  Line 2:   "locale_id": "en",

  Line 3:   "decimal": ".",

  Line 4:   "tower_names": [

  Line 66:   "runes": {

  Line 572:   "carriers": {

  Line 593:   "elements": {

  Line 607:   "statuses": {

  Line 632:   "families": {

  Line 675:   "mini_kind": {

  Line 681:   "verbs": {

  Line 705:   "templates": {

  Line 967:   "status_ops": {

  Line 972:   "family_ops": {

  Line 982:   "ui": {
```
- EXECUTE `{"code": "const q = await tools.search({ query: \"bash\", limit: 20 });\nreturn q;"}`

```
{"items":[],"remaining":0,"next":null}
```
- GREP `{"pattern": "^  \"[a-z_]+\":", "path": "game/scripts/locale/tr.json", "limit": 200}`

```
Found 14 matches
game/scripts/locale/tr.json:
  Line 2:   "locale_id": "tr",

  Line 3:   "decimal": ",",

  Line 4:   "tower_names": [

  Line 66:   "runes": {

  Line 572:   "carriers": {

  Line 593:   "elements": {

  Line 607:   "statuses": {

  Line 632:   "families": {

  Line 675:   "mini_kind": {

  Line 681:   "verbs": {

  Line 705:   "templates": {

  Line 967:   "status_ops": {

  Line 972:   "family_ops": {

  Line 982:   "ui": {
```
- READ `game/docs/DECISIONS.md` lines 566-1213
- GREP `{"pattern": "alt açıklama|yardımcı|helper|subtitle|explainer|ipucu|tooltip", "path": "game/docs/DECISIONS.md", "limit": 100}`

```
Found 25 matches
game/docs/DECISIONS.md:
  Line 34: | 11 | **Rune readability (UI v6):** the rune is shown as a **radial stone tree** — the main rune in the middle, its abilities on an engraved glyph ring, donor runes branching outward through carved grooves, nested donors further out. The Craft tab shows abilities + direct donors; the floating Inspector shows the whole recipe. No metadata subtitles ("14 runes · depth 3"). **Grade reads like loot rarity**: the slot behind the rune glows grey / green / blue / purple / gold (G1–G5). Rune icons are renders of the in-game 3D voxel runes. | decided by the user's feedback; implemented |

  Line 69: - Graft slots show one localized trigger sentence, selected by ability metadata or carrier, in crafting, inspector and tooltips. Grafted operations have a pooled, rate-limited donor-color pulse using the existing Penpot ring. GPU appearance/performance acceptance remains with Claude on the host.

  Line 333: Alt freezes the tooltip and enables keyword hover; nested panels use the same data and clamp to the viewport.

  Line 334: Release Alt or leave the tooltip group to close it (250 ms traversal grace across gutters).

  Line 526: olarak kalır. Alt yardımcı açıklamalar yoktur; nadirlik kartta yalnız renktir.

  Line 569: Rünler başlığının altında ayrı kart ızgarasındadır; alt açıklama eklenmez.

  Line 939: Aura0,20sn üyelik yenilemesi dünya X/Z karo kovalarını kullanır; en güçlü aktif kaynak kazanır; kendisi/mage/boss dışlanır, ölüm/kaçışta anında yenilenir. Son hareket taban×(1+haste)×(1−slow), hız sınırı sonucun üstündedir. Python1B sürekli mesafe kullanır; Godot2B hücre/rota/trafik ve runtime pace katmanları referansta hâlâ yoktur. Referansın saf tip ölçekleme yardımcısı aynı eğrileri hesaplar; normal Python rune-wave senaryosu kampanya üretmez.

  Line 1529:   UC01 her kule için ana yeteneklerin olay sayısı dalga başına tutulur, rün ipucunda son dalganın sayıları görünür (UI

  Line 1546:   UA01 eser ipucunda bu koşunun olay sayısı (`artifacts_v1.json` `counter`, 8 olaylı eser; sürekli bonuslu eserlerde sayı

  Line 1846: oyuncu seviyesi rozeti (ağaç glifi + sayı) ve sonraki seviyeye ince XP çubuğu (ipucu "Seviye N — X / Y öldürme",

  Line 1851: dokuları ve RU/S/HW yardımcıları. Koşu kesinleşmesi yolları (kale düşüşü, kayıtlı koşunun üstüne yeni koşu, Koşuyu

  Line 1858: "Seviye N — X / Y öldürme" ipucu canlı oyunda hiç görünmüyordu. Düzeltme: üst plaket seviye rozeti + XP çubuğu

  Line 1859: `MOUSE_FILTER_STOP`; hesap sayfası tamamlama çubuğu (`gr_bar.tooltip_text` aynı sebepten ölüydü) `MOUSE_FILTER_PASS`

  Line 1860: (ipucu canlanır, ScrollContainer'a iletilmemiş sürükleme/tekerlek korunur). `tests/test_meta_level_ui.gd` bunu

… (21 more lines)
```
- GREP `{"pattern": "^### |^## ", "path": "game/docs/DECISIONS.md", "limit": 200}`

```
Found 108 matches
game/docs/DECISIONS.md:
  Line 20: ## Decisions

  Line 46: ### Decision 19 — M09 implementation note (2026-11-02)

  Line 64: ## Mechanics v3 — event timing and mini payload delivery (2026-11-02)

  Line 75: ## Implemented economy v2 (2026-11-02)

  Line 81: ### Shop and non-Mana income

  Line 96: ### Mana conversion

  Line 124: ### Historical pre-v2 measurements

  Line 143: ### Save / load (format v2; v1 files still load)

  Line 153: ### Grid

  Line 160: ## Measurements after the UI revision (Codex c1, commit 5065a12, before rule 10)

  Line 167: ## Known open design questions

  Line 175: ### Passive v1 implementation audit — 2026-11-02

  Line 187: ## Crafting v3 — tek seçilmiş donör yeteneği (2026-11-02)

  Line 221: ## Tüccarlar, paketler ve kule gövdeleri — 2026-11-02 kararı, 2026-11-03 uygulaması

… (187 more lines)
```
- READ `game/docs/DECISIONS.md` lines 2318-2447
- READ `game/docs/DECISIONS.md` lines 2824-2903
- READ `game/ui/i18n.gd` lines 1-77
- READ `game/scripts/rune_describe.gd` lines 1-300
- GREP `{"pattern": "locale", "path": "game/tests", "include": "*.gd", "limit": 80}`

```
Found 80 matches
game/tests/test_craft_explain.gd:
  Line 39: 	var old_lang: String = g.rl.locale_id

  Line 48: 		g.rl.set_locale("res://scripts/locale/%s.json" % lang)

  Line 126: 	g.rl.set_locale("res://scripts/locale/%s.json" % old_lang)


game/tests/test_autosave_ui.gd:
  Line 175: 		var locale: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/%s.json" % lang))

  Line 177: 			t.check(locale.ui.has(key) and not str(locale.ui[key]).is_empty(), "%s has autosave text %s" % [lang, key])

  Line 179: 			t.check(str(locale.ui.menu_autosave_row).contains(token), "%s row translates placeholder %s" % [lang, token])


game/tests/test_army_balance.gd:
  Line 18: 	var previous: String = g.rl.locale_id

  Line 20: 		g.rl.set_locale("res://scripts/locale/%s.json" % language)

  Line 24: 	g.rl.set_locale("res://scripts/locale/%s.json" % previous)


game/tests/test_artifacts_v2b.gd:
  Line 556: 	t.check(all_en_tr, "Curated builds: all 31 recipes have EN and TR curated_<id> locale keys")


game/tests/ui/run_ui.gd:
… (168 more lines)
```
- GLOB `{"pattern": "tools/**/*locale*", "path": "game"}`

```
game/tools/vnext/locale_vnext.py
game/tools/v3_faith_locale.py
game/tools/locale_put.py
game/tools/meta/trees_v3_locale.py
```
- READ `game/tests/test_locale.gd` lines 1-54
- READ `game/tests/test_describe.gd` lines 1-65
- READ `game/scripts/locale/en.json` lines 121-1020
- READ `game/scripts/locale/en.json` lines 1021-1863
- READ `game/scripts/locale/en.json` lines 1864-2746
- READ `game/scripts/locale/en.json` lines 2747-3639
- READ `game/scripts/locale/en.json` lines 3640-3860
- GREP `{"path": "game", "pattern": "artifact_V3_FAST_TICK_short|V3_FAST_TICK", "limit": 30}`

```
Found 10 matches
game/tools/v3_artifact_sigils.py:
  Line 13:     "V3_FAST_TICK": "M-5 -8 H5 M-5 8 H5 M-4 -8 Q-4 -2 0 0 Q4 -2 4 -8 M-4 8 Q-4 2 0 0 Q4 2 4 8 M7 -3 L9 -6 M7 1 L10 1",


game/tools/v3_ui_shot.gd:
  Line 31: 	game.artifacts.add("V3_FAST_TICK")


game/scripts/locale/tr.json:
  Line 1476:     "artifact_V3_FAST_TICK_name": "Hızlı Tik",

  Line 1477:     "artifact_V3_FAST_TICK_desc": "Bütün tikler × 1,5 sık işler.",

  Line 1478:     "artifact_V3_FAST_TICK_short": "Bütün tikler × 1,5 sık işler",


game/scripts/locale/en.json:
  Line 1476:     "artifact_V3_FAST_TICK_name": "Quick Tick",

  Line 1477:     "artifact_V3_FAST_TICK_desc": "Every damage-over-time ticks 1.5× as often.",

  Line 1478:     "artifact_V3_FAST_TICK_short": "Every damage-over-time ticks 1",


game/tests/test_v3_artifacts.gd:
  Line 12: 	t.check(cat.has("V3_FAST_TICK") and bool(cat.V3_FAST_TICK.get("v3_only", false)), "v3 ids merged into the catalogue as v3-only", "")


game/data/artifacts_v3.json:
… (1 more lines)
```
- GREP `{"path": "game/scripts/locale/tr.json", "pattern": "artifact_V3_(FAST_TICK|BLOOD_MOON|STAR_RAIN|GROWING_FIELD|HEAVY_HAMMER)_(desc|short)", "limit": 30}`

```
Found 10 matches
game/scripts/locale/tr.json:
  Line 1477:     "artifact_V3_FAST_TICK_desc": "Bütün tikler × 1,5 sık işler.",

  Line 1478:     "artifact_V3_FAST_TICK_short": "Bütün tikler × 1,5 sık işler",

  Line 1486:     "artifact_V3_BLOOD_MOON_desc": "Kanama hasarı × 1,25.",

  Line 1487:     "artifact_V3_BLOOD_MOON_short": "Kanama hasarı × 1,25",

  Line 1492:     "artifact_V3_GROWING_FIELD_desc": "Zemin alanları her saniye % 15 büyür (en çok × 1,6).",

  Line 1493:     "artifact_V3_GROWING_FIELD_short": "Zemin alanları her saniye % 15 büyür (en çok × 1,6)",

  Line 1525:     "artifact_V3_STAR_RAIN_desc": "Meteor × 0,75 sürede düşer.",

  Line 1526:     "artifact_V3_STAR_RAIN_short": "Meteor × 0,75 sürede düşer",

  Line 1543:     "artifact_V3_HEAVY_HAMMER_desc": "Kuşatma gövdelerinin her 3. saldırısı 1 karoda 0,5 sn sersemletir.",

  Line 1544:     "artifact_V3_HEAVY_HAMMER_short": "Kuşatma gövdelerinin her 3",
```
- GREP `{"limit": 50, "path": "game/tools", "pattern": "_short\\\"|_short'|short.*split|split\\(\\\"\\.\\\"\\)"}`

```
Found 6 matches
game/tools/desc_rewrite.py:
  Line 142:         if ".short" in it["id"] or it["id"].endswith("_short"):

  Line 183:         path = p["id"].split(".")


game/tools/sandbox.gd:
  Line 428: 		var parts: PackedStringArray = str(path).split(".")


game/tools/tr_loop.py:
  Line 36: - Keys ending in "short" or "_short" are card lines: one short phrase, at most 64 characters after placeholders.

  Line 91:     if (key.endswith("short") or key.endswith("_short")) and len(PH.sub("00", trv)) > 64:

  Line 123:         g = re.sub(r"_(desc|short|name)$", "", k.rsplit("/", 1)[0] if k.startswith("runes/") else k)
```
- GREP `{"limit": 50, "path": "game", "pattern": "artifact_%s_short|artifact_.*_short", "include": "*.gd"}`

```
Found 5 matches
game/scripts/artifacts.gd:
  Line 580: ## Card text (reward cards): the short "artifact_<id>_short" line when it exists, else the full description.

  Line 582: 	return text(id, "short") if T.has("artifact_%s_short" % id) else text(id, "desc")


game/ui/i18n.gd:
  Line 52: 	if key.begins_with("artifact_") and (key.ends_with("_desc") or key.ends_with("_short")):


game/tests/test_artifacts_v2.gd:
  Line 138: 		for key in ["artifact_take", "artifact_decline", "artifact_single_offer", "merchant_artifact_keeper", "merchant_keeper_no_join", "merchant_keeper_line", "artifact_buy", "merchant_artifacts", "merchant_keeper_leave", "merchant_keeper_short"]: t.check(T.t(key) != key, key + "/" + language)


game/tests/test_boss_relic_reward.gd:
  Line 75: 	t.check(rt != null and rt.get_parsed_text().contains(Artifacts.card_text(aid0).left(12)) and T.has("artifact_%s_short" % aid0), "card shows the short text as rich text")
```
- READ `game/tools/tr_loop.py` lines 1-223
- GREP `{"limit": 30, "path": "game", "pattern": "STAR_RAIN_short|Meteors fall every"}`

```
Found 4 matches
game/scripts/locale/tr.json:
  Line 1526:     "artifact_V3_STAR_RAIN_short": "Meteor × 0,75 sürede düşer",


game/scripts/locale/en.json:
  Line 1525:     "artifact_V3_STAR_RAIN_desc": "Meteors fall every × 0.75 of the time.",

  Line 1526:     "artifact_V3_STAR_RAIN_short": "Meteors fall every × 0",


game/data/artifacts_v3.json:
  Line 416:         "Meteors fall every × 0.75 of the time."
```
- READ `game/data/artifacts_v3.json` lines 80-219
- GREP `{"limit": 80, "path": "game/tools", "pattern": "short", "include": "*.py"}`

```
Found 33 matches
game/tools/vnext/write_report.py:
  Line 84: w("English text: `scripts/locale/en.json` › `runes.<id>.abilities.<ability>` (`name`, `desc`, `short`, `effect`). "


game/tools/vnext/locale_vnext.py:
  Line 8: Ability `desc`/`short` use the rune's own grade stats ({hit}, {burn_dps}, {slow_pct} = 100x, ...) - the same

  Line 22: # (name, desc, short) per ability; EN then TR.

  Line 86:                              'Poison can build up to {max_stacks} stacks. Each extra stack shortens the time between '

  Line 109:                     'it, and it Freezes with fewer Cold stacks. The next Burn starts shorter and uses up Wet.',

  Line 132:                            'shorter.',

  Line 896:         for aid, (name, desc, short) in abilities.items():

  Line 897:             ab[aid] = {"name": name, "desc": desc, "short": short, "effect": EFFECT[lang][aid]}


game/tools/faith_tree_build.py:
  Line 14:                 with two short twigs of its own. So a build reads as one branch: fire -> tick -> poison.

  Line 54: # merchant / event root clusters (v3): ordered branches, each a short chain hanging from the cluster root

  Line 189:     # and event roots are no longer one long chain but small root clusters with 3-4 short branches each.


game/tools/events_v2_build.py:
… (57 more lines)
```
- GREP `{"limit": 80, "path": "game", "pattern": "_short' %|_short\\\" %|%s_short|_short\\]"}`

```
Found 2 matches
game/tests/test_boss_relic_reward.gd:
  Line 75: 	t.check(rt != null and rt.get_parsed_text().contains(Artifacts.card_text(aid0).left(12)) and T.has("artifact_%s_short" % aid0), "card shows the short text as rich text")


game/scripts/artifacts.gd:
  Line 582: 	return text(id, "short") if T.has("artifact_%s_short" % id) else text(id, "desc")
```
- GREP `{"limit": 80, "path": "game", "pattern": "get_slice\\(\\\"\\.\\\"|split\\(\\\"\\.\\\"\\)|find\\(\\\"\\.\\\"\\)", "include": "*.gd"}`

```
Found 12 matches
game/scripts/rune_lib.gd:
  Line 1191: 			var parts := own.split(".")


game/tools/sandbox.gd:
  Line 428: 		var parts: PackedStringArray = str(path).split(".")


game/scripts/artifacts.gd:
  Line 125: 			var pre := str(a.get("grants_effect", "")).get_slice(".", 0)


game/scripts/artifact_effects.gd:
  Line 138: 	var node := uid.substr(0, uid.rfind(".")) if uid.contains(".") else uid


game/docs/research/audit_v1/tools/sandbox_ice_audit.gd:
  Line 316: 			var parts: PackedStringArray = str(path).split(".")


game/scripts/damage_ledger.gd:
  Line 53: 	var parts := uid.split(".")

  Line 246: 	var segs := uid.split(".")


game/scripts/support/support_runtime.gd:
  Line 123: 			for x in _fam_tags.get(str(k).get_slice(".", 0), []):

… (11 more lines)
```
- READ `game/scripts/rune_describe.gd` lines 300-914
- READ `game/scripts/locale/tr.json` lines 66-575
- GREP `{"limit": 100, "path": "game/scripts/locale/en.json", "pattern": "_short\": \".*(× [0-9]+|for [0-9]+|× [0-9]+[^.]*)\""}`

```
Found 14 matches
game/scripts/locale/en.json:
  Line 1487:     "artifact_V3_BLOOD_MOON_short": "Bleed damage × 1",

  Line 1493:     "artifact_V3_GROWING_FIELD_short": "Ground fields grow 15 % per second (up to × 1",

  Line 1496:     "artifact_V3_HOT_GROUND_short": "Enemies standing in a ground field take × 1",

  Line 1499:     "artifact_V3_BRITTLE_ICE_short": "A frozen enemy takes × 2 from the first hit and thaws",

  Line 1502:     "artifact_V3_BLIND_AIM_short": "Blinded enemies take × 1",

  Line 1505:     "artifact_V3_GROUNDING_short": "Electric hits on wet enemies × 1",

  Line 1526:     "artifact_V3_STAR_RAIN_short": "Meteors fall every × 0",

  Line 1529:     "artifact_V3_BOILING_LAVA_short": "Lava pools last × 1",

  Line 1532:     "artifact_V3_STONE_GIANT_short": "Golem HP × 1",

  Line 1538:     "artifact_V3_ROCK_BREAKER_short": "Armour shred × 1",

  Line 1541:     "artifact_V3_BARE_TARGET_short": "Enemies with no armour left take × 1",

  Line 1544:     "artifact_V3_HEAVY_HAMMER_short": "Every 3rd siege-body attack stuns 1 tile for 0",

  Line 1556:     "artifact_V3_SPOILS_short": "Champion money rewards × 2",

  Line 1571:     "artifact_V3S_CROWD_short": "Tower prices grow × 1",
```
- GREP `{"limit": 100, "path": "game/scripts/locale/en.json", "pattern": "_short\": \"[^\"]*[0-9]\""}`

```
Found 16 matches
game/scripts/locale/en.json:
  Line 1478:     "artifact_V3_FAST_TICK_short": "Every damage-over-time ticks 1",

  Line 1487:     "artifact_V3_BLOOD_MOON_short": "Bleed damage × 1",

  Line 1490:     "artifact_V3_WIDE_RINGS_short": "Every field and blast is 1",

  Line 1493:     "artifact_V3_GROWING_FIELD_short": "Ground fields grow 15 % per second (up to × 1",

  Line 1496:     "artifact_V3_HOT_GROUND_short": "Enemies standing in a ground field take × 1",

  Line 1502:     "artifact_V3_BLIND_AIM_short": "Blinded enemies take × 1",

  Line 1505:     "artifact_V3_GROUNDING_short": "Electric hits on wet enemies × 1",

  Line 1526:     "artifact_V3_STAR_RAIN_short": "Meteors fall every × 0",

  Line 1529:     "artifact_V3_BOILING_LAVA_short": "Lava pools last × 1",

  Line 1532:     "artifact_V3_STONE_GIANT_short": "Golem HP × 1",

  Line 1538:     "artifact_V3_ROCK_BREAKER_short": "Armour shred × 1",

  Line 1541:     "artifact_V3_BARE_TARGET_short": "Enemies with no armour left take × 1",

  Line 1544:     "artifact_V3_HEAVY_HAMMER_short": "Every 3rd siege-body attack stuns 1 tile for 0",

  Line 1556:     "artifact_V3_SPOILS_short": "Champion money rewards × 2",

… (3 more lines)
```
- GREP `{"limit": 40, "path": "game/scripts/minis.gd", "pattern": "mother"}`

```
Found 2 matches
game/scripts/minis.gd:
  Line 272: 				var mother := float(P.get("mother", 0.0))

  Line 273: 				var every := float(P.get("bite_s", 1.0)) * (mother if mother > 0.0 else 1.0)
```
- GREP `{"limit": 40, "path": "game/scripts/locale/tr.json", "pattern": "artifact_V3_(WIDE_RINGS|HOT_GROUND|BRITTLE_ICE|BLIND_AIM|GROUNDING|BOILING_LAVA|STONE_GIANT|ROCK_BREAKER|BARE_TARGET|STEAM|SPOILS)_short|artifact_V3S_CROWD_short"}`

```
Found 12 matches
game/scripts/locale/tr.json:
  Line 1490:     "artifact_V3_WIDE_RINGS_short": "Bütün alanlar ve patlamalar × 1,4 büyük",

  Line 1496:     "artifact_V3_HOT_GROUND_short": "Zemin alanındaki düşman × 1,2 hasar alır",

  Line 1499:     "artifact_V3_BRITTLE_ICE_short": "Donmuş düşman ilk isabetten × 2 alır, donma biter",

  Line 1502:     "artifact_V3_BLIND_AIM_short": "Kamaşmış düşman × 1,25 hasar alır",

  Line 1505:     "artifact_V3_GROUNDING_short": "Islak düşmana elektrik isabeti × 1,5",

  Line 1511:     "artifact_V3_STEAM_short": "Islak düşmana ateş isabeti ıslaklığı tüketir: 1 karo buha…",

  Line 1529:     "artifact_V3_BOILING_LAVA_short": "Lav birikintisi × 1,5 sürer",

  Line 1532:     "artifact_V3_STONE_GIANT_short": "Golem canı × 1,5, darbesi × 1,25",

  Line 1538:     "artifact_V3_ROCK_BREAKER_short": "Zırh aşındırma × 1,5",

  Line 1541:     "artifact_V3_BARE_TARGET_short": "Zırhı 0'a inen düşman × 1,25 alır",

  Line 1556:     "artifact_V3_SPOILS_short": "Şampiyon para ödülü × 2",

  Line 1571:     "artifact_V3S_CROWD_short": "Kule fiyatı × 1,08 büyür",
```
- GREP `{"limit": 40, "path": "game/data/rune_mechanics_v1.json", "pattern": "mother_speed_pct|mother"}`

```
Found 6 matches
game/data/rune_mechanics_v1.json:
  Line 4252:      "mother": 0.85,

  Line 4253:      "mother_speed": 0.15

  Line 4268:      "mother": "$mother"

  Line 4485:      "id": "mother_hive",

  Line 4523:         "mult": "$mother",

  Line 4531:         "mother": "$mother"
```
- GREP `{"limit": 40, "path": "game/scripts/rune_lib.gd", "pattern": "mother_speed_pct|op_mother"}`

```
No matches found
```
- READ `game/scripts/tutorial.gd` lines 1-187
- READ `game/docs/design/TUTORIAL_V1.md` lines 1-185
- READ `game/data/tutorial_v1.json` lines 1-335
- GREP `{"limit": 60, "path": "game/scripts/economy.gd", "pattern": "passive|regen|income"}`

```
Found 26 matches
game/scripts/economy.gd:
  Line 2: ## Shop pricing and mana income.

  Line 8: ## Mana income (spec runes.mana.grades[g].income_cap): mana from siphon / mana marks is attributed to the Mana

  Line 10: ## Overkill damage never becomes mana. The HUD shows the real income rate (regen + recent rune income).

  Line 16: var _bucket: Dictionary = {}            # source key -> {t, amt} income within the current second

  Line 17: var _income_log: Array = []             # [time, amount] of rune mana income (for the displayed rate)

  Line 18: var tower_income: Dictionary = {}       # tower id -> Array[[time, amount]] (last 10 s, for display)

  Line 20: var source_income: Dictionary = {}        # exact lifetime income by producing tower + Mana recipe node

  Line 21: var total_rune_income := 0.0            # cumulative mana from siphon / marks (reports, tests)

  Line 50: ## (MERCHANTS_V4 §5): prices follow the map's income (`income_scale`) and the purchase counter never decays in a map.

  Line 58: 		scale = preload("res://scripts/bazaar_v3.gd").income_scale(int(game.campaign.run.get("map_index", 1)))

  Line 177: # ------------------------------------------------------------------ mana income

  Line 181: 	return float(g.get("income_cap", 1e9))

  Line 184: ## Rune mana income (siphon / mark). `src` identifies the producing Mana node (tower + op uid), `grade` its grade.

  Line 194: func rune_income(amount: float, src: String, grade: int, tower_id: int, at: Vector3, why: String) -> float:

… (23 more lines)
```
- GREP `{"limit": 60, "path": "game/scripts/game.gd", "pattern": "passive_income|mana_regen|passive"}`

```
Found 25 matches
game/scripts/game.gd:
  Line 52: var armory_unlocked: Dictionary = (Packs.data().get("armory", {}).get("unlocked", {"tower": 99, "passive": 99}) as Dictionary).duplicate()

  Line 100: var mana_regen := 1.5

  Line 137: var passive_pack_serial := 0

  Line 290: 	mana_regen = float(e.mana_regen_per_s)

  Line 900: func passive_mana() -> bool:

  Line 901: 	return not is_tutorial() and bool(spec.economy.get("passive_mana", true))

  Line 982: 	if passive_mana():

  Line 983: 		mana += effective_mana_regen() * (minf(dt, maxf(0.0, countdown)) if wave_state == "build" else dt)

  Line 1401: 	passive_pack_serial = 0

  Line 1664: 	var folded := 0.0 if passive_mana() else float(spec.economy.mana_regen_per_s) * float(reward.get("regen_equivalent_s", 0.0))

  Line 1666: 	if not passive_mana():

  Line 1673: ## Stage E: roads_v1 retargets two curses (Model A has no passive mana / countdown): data/structures_v1.json

  Line 2428: ## passive-era shelf — a legacy class item purchased now could never become a body without the load-time

  Line 3154: ## VN3-2b: the removed passive kind's count can still be restored from old saves but has no live meaning.

… (21 more lines)
```
- GREP `{"limit": 20, "path": "game/data/rune_mechanics_v1.json", "pattern": "passive_mana|mana_regen_per_s"}`

```
Found 4 matches
game/data/rune_mechanics_v1.json:
  Line 594:   "mana_regen_per_s": 2.0,

  Line 595:   "passive_mana": false,

  Line 596:   "passive_mana_note": "Gameplay V2 D6 (2026-12-01): no mana from waiting; regen_per_s stays only for old tools that set passive_mana true.",

  Line 643:    "regen_note": "Gameplay V2 D6 provisional: with passive_mana off, each cleared wave also pays mana_regen_per_s x regen_equivalent_s (the regen a prep + fight used to earn). Re-tuned from the baseline measurement (docs/gameplay_v2/SIMULATION_RESULTS.md)."
```
- READ `game/scripts/game.gd` lines 895-914
- GREP `{"limit": 100, "path": "game/scripts/locale/en.json", "pattern": "\"intro_.*_line\""}`

```
Found 51 matches
game/scripts/locale/en.json:
  Line 2701:     "intro_normal_line": "It marches steadily. Slow it to give your towers time.",

  Line 2702:     "intro_fast_line": "It runs quickly but has low health. Slow it to land more hits.",

  Line 2703:     "intro_brute_line": "It shrugs off hits with armor. Break its armor or use Poison.",

  Line 2704:     "intro_mage_line": "It speeds up nearby enemies. Take it out before the group rushes past.",

  Line 2705:     "intro_shielded_line": "Its shield blocks effects. Break it with direct hits first.",

  Line 2706:     "intro_support_line": "It heals nearby enemies. Stun it or suppress its healing with Poison.",

  Line 2707:     "intro_boss_line": "Resists control and hits the castle hard. Focus fire and break its armor.",

  Line 2708:     "intro_altar_line": "It blesses a rune at a cost. Choose a rune worth the curse.",

  Line 2709:     "intro_caravan_line": "It hides supplies in chests. Open one if you can spare the cost.",

  Line 2710:     "intro_cave_line": "It holds loot deeper inside. Leave before a collapse takes your bag.",

  Line 2711:     "intro_forge_line": "It recovers a placed body. Dismantle a tower you can spare.",

  Line 2712:     "intro_runestone_line": "It offers crafted runes. Pick the one that fits your defense.",

  Line 2713:     "intro_tribe_line": "It offers aid. Check what the tribe can provide before you choose.",

  Line 2714:     "intro_watchtower_line": "It reveals hidden camps. Survey the horizon before expanding.",

… (73 more lines)
```
- READ `game/scripts/intro_director.gd` lines 1-301
- READ `game/ui/intro_card.gd` lines 1-190
- GREP `{"limit": 100, "path": "game/data/structures_v1.json", "pattern": "^    \"[a-z_]+\": \\{|\"kind\":"}`

```
Found 100 matches
game/data/structures_v1.json:
  Line 5:     "tribe": {

  Line 14:     "altar": {

  Line 23:     "caravan": {

  Line 32:     "cave": {

  Line 41:     "runestone": {

  Line 50:     "watchtower": {

  Line 61:     "forge": {

  Line 75:     "placement": {"anchor": "roadside", "dist_min": 4, "dist_max": 45, "per_map": 3}

  Line 156:     "mana": {

  Line 159:     "stones": {

  Line 162:     "trap": {

  Line 165:     "rune": {

  Line 168:     "stones_quote": {

  Line 172:     "body": {

… (174 more lines)
```
- GREP `{"limit": 50, "path": "game", "pattern": "intro_normal_line|intro_fast_line"}`

```
Found 4 matches
game/scripts/locale/tr.json:
  Line 2701:     "intro_normal_line": "Düzenli ilerler. Kulelerine zaman kazandırmak için onu yavaşlat.",

  Line 2702:     "intro_fast_line": "Hızlı koşar ama canı azdır. Daha çok isabet için onu yavaşlat.",


game/scripts/locale/en.json:
  Line 2701:     "intro_normal_line": "It marches steadily. Slow it to give your towers time.",

  Line 2702:     "intro_fast_line": "It runs quickly but has low health. Slow it to land more hits.",
```
- GREP `{"limit": 80, "path": "game/scripts/world", "pattern": "kind.*(temple|mine|runestone|altar|cave|caravan|tribe|watchtower|forge|merchant)"}`

```
Found 6 matches
game/scripts/world/world_spread.gd:
  Line 138: 			if not is_wild(kind) and kind != "merchant" and int(entries[kind].placement.per_map) > 0:


game/scripts/world/world_gen.gd:
  Line 70: 			content_cfg = {"kinds": {"runestone": content_cfg.kinds.runestone}, "merchant": content_cfg.merchant}

  Line 71: 			for entry: Dictionary in [content_cfg.kinds.runestone, content_cfg.merchant]:

  Line 378: 	var kinds: Array[String] = ["merchant", "chest", "event"]

  Line 1960: 		if poi.kind == "merchant": continue


game/scripts/world/road_net.gd:
  Line 358: 	return pois.any(func(p): return p.kind != "merchant" and (p.approach in quiet.principal
```
- GREP `{"limit": 80, "path": "game/scripts/game.gd", "pattern": "\"temple\"|\"mine\"|poi\\.kind|kind =="}`

```
Found 14 matches
game/scripts/game.gd:
  Line 346: 	if loaded == null and world_kind == "large" and not dev_map and not training and (new_runs_v3 or args.has("run_v3")):

  Line 354: 	if (loaded == null and world_kind == "large" and not dev_map

  Line 627: 	if world_kind == "large":

  Line 1103: 	var cost := float(camps.champion_castle_damage(e.camp_id)) if (e.kind == "boss" and camps.roads_v1) else (2.0 if e.kind == "boss" else 1.0)

  Line 1104: 	if e.kind == "boss" and RunV3.active(self) and camps.roads_v1:      # run v3 / K9: proportional to the HP it kept

  Line 1114: 	cam_rig.impact(0.85 if e.kind == "boss" else 0.35)

  Line 1115: 	hurt_flash = minf(1.0, hurt_flash + (0.9 if e.kind == "boss" else 0.55))     # red screen edge (post shader `hurt`)

  Line 2039: 		if actor.alive and not actor.leaked and actor.kind == kind and (camp_id < 0 or actor.camp_id == camp_id):

  Line 2070: 		if kind == "boss" and camp_id >= 0:

  Line 2078: 		hp *= campaign.multiplier(wave, "hp", kind == "boss")

  Line 2167: 	if e.kind == "boss":

  Line 3054: 			if kind == "replay":

  Line 3063: 			replay_seed = int(campaign.run.seed) if kind == "replay" else -1

  Line 3638: 			if is_instance_valid(enemy) and enemy.alive and enemy.kind == "boss":
```
- GREP `{"limit": 80, "path": "game/scripts/structures.gd", "pattern": "\"chest\"|\"event\"|kind ==|poi\\.kind|kinds"}`

```
Found 50 matches
game/scripts/structures.gd:
  Line 50: 	if kind == "tribe": out.stones = _scaled(float(data().tribe.stones_cost), rules.get("tribe_stones_cost", {}), depth)

  Line 51: 	if kind == "watchtower": out.mana = float(data().get("watchtower", {}).get("mana_cost", 30))

  Line 52: 	if kind == "cleanse": out.stones = _scaled(float(data().altar.cleanse_stones), rules.get("tribe_stones_cost", {}), depth)

  Line 53: 	if kind == "cave" and depth >= 0 and depth < data().cave.depth_costs.size():

  Line 70: 	if kind == "rune" and cfg.has("grade") and game.unlocks != null and int(cfg.grade) > game.unlocks.rune_grade_cap():

  Line 84: 	if kind == "caravan" and game.unlocks != null and not game.unlocks.artifacts_open(): return pool   # VN3-1b: relics locked

  Line 85: 	if kind == "caravan": return pool + [{"kind": "artifact_token", "weight": Artifacts.source_config("caravan").reward_weight}]

  Line 102: 		elif reward_kind == "stones_quote":

  Line 105: 		elif reward_kind == "trap":

  Line 138: 		if data().kinds.has(str(p.kind)): state(str(p.id))

  Line 153: 		if str(p.id) == id and data().kinds.has(str(p.kind)): return p

  Line 284: 		var map_line := T.t("v3_seal_map_boss" if map_kind == "boss" else "v3_seal_map_normal", {"n": camp_count})

  Line 305: ## Run v3 castle letter (K19, docs/design/run_v3/EVENTS.md): shown in this same decision panel ("event" mode).

  Line 309: 	_open({"mode": "event", "event": event_id})

… (71 more lines)
```
- GREP `{"limit": 40, "path": "game/scripts/world/world_gen.gd", "pattern": "chest|event"}`

```
Found 3 matches
game/scripts/world/world_gen.gd:
  Line 378: 	var kinds: Array[String] = ["merchant", "chest", "event"]

  Line 1942: ## Retain the original placement RNG and merchant anchors, then replace reserved chest/event identities with

  Line 2031: 		# never leave a chest/event placeholder or create a fictitious interaction.
```
- READ `game/scripts/world/world_gen.gd` lines 365-404
- READ `game/scripts/world/world_gen.gd` lines 1938-2037
- GREP `{"limit": 80, "path": "game/scripts/world/strip_gen.gd", "pattern": "pois|kind"}`

```
Found 14 matches
game/scripts/world/strip_gen.gd:
  Line 43: 	var kind := str(v3_req.get("kind", "normal")).to_lower()

  Line 44: 	if kind != "boss":

  Line 45: 		kind = "normal"

  Line 52: 	var strip_cfg: Dictionary = cfg.strips[kind]

  Line 60: 	rng.seed = hash([seed_value, idx, kind, template, "run_v3_strip"])

  Line 63: 	var two_entries: bool = kind == "boss" and _has_seal(seal_mods, "two_entries")

  Line 65: 	var boss_two_camps: bool = kind == "boss" and req_camps.size() >= 2

  Line 76: 	if kind == "boss":

  Line 286: 		elements = _place_elements(kind, v3_req, strip_rect, buildable_set, all_road_set, river_set, water_buildable, raised, stairs, blocked_set, camp_halo, large, cfg, rng)

  Line 348: 		"kind": kind,

  Line 353: 		"camp_archetypes": req_camps.duplicate() if not req_camps.is_empty() else (["fortress"] if kind == "boss" and not two_entries else []),

  Line 388: 		"pois": [],

  Line 1324: static func _place_elements(kind: String, v3_req: Dictionary, strip_rect: Rect2i, buildable_set: Dictionary,

  Line 1349: 	var range_arr: Array = ecfg.count[kind]
```
- GREP `{"limit": 120, "path": "game/data/tower_bodies_v2.json", "pattern": "^    \"[a-z0-9_]+\": \\{"}`

```
Found 14 matches
game/data/tower_bodies_v2.json:
  Line 33:     "hunter": {

  Line 69:     "ricochet": {

  Line 106:     "prism": {

  Line 148:     "bell": {

  Line 191:     "piercer": {

  Line 228:     "marker": {

  Line 264:     "resonance": {

  Line 300:     "harvest": {

  Line 336:     "trapper": {

  Line 373:     "sentinel": {

  Line 408:     "rhythm": {

  Line 444:     "current": {

  Line 481:     "disruptor": {

  Line 524:     "executioner": {
```
- GREP `{"limit": 120, "path": "game/data/supporter_bodies_v1.json", "pattern": "^    \"[a-z0-9_]+\": \\{"}`

```
Found 14 matches
game/data/supporter_bodies_v1.json:
  Line 7:     "support_core": {

  Line 14:     "support_horizon": {

  Line 21:     "support_director": {

  Line 28:     "support_pulse": {

  Line 35:     "support_resonator": {

  Line 42:     "support_annulus": {

  Line 49:     "support_twins": {

  Line 56:     "support_accumulator": {

  Line 63:     "support_crossing": {

  Line 70:     "support_tracker": {

  Line 77:     "support_weaver": {

  Line 84:     "support_sacrifice": {

  Line 91:     "support_threshold": {

  Line 98:     "support_constellation": {
```
- GREP `{"limit": 80, "path": "game/data/rune_mechanics_v1.json", "pattern": "\"kind\": \"[a-z_]+\"|^    \"[a-z_]+\": \\{$"}`

```
Found 80 matches
game/data/rune_mechanics_v1.json:
  Line 238:     "retarget": {

  Line 660:    "kind": "dot"

  Line 664:    "kind": "control"

  Line 668:    "kind": "load",

  Line 673:    "kind": "control"

  Line 677:    "kind": "load"

  Line 681:    "kind": "mark"

  Line 685:    "kind": "control"

  Line 689:    "kind": "dot"

  Line 693:    "kind": "mark",

  Line 701:    "kind": "debuff"

  Line 705:    "kind": "debuff"

  Line 709:    "kind": "debuff"

  Line 713:    "kind": "movement"

… (134 more lines)
```
- GREP `{"limit": 80, "path": "game/scripts/locale/en.json", "pattern": "\"enemy_[a-z_]+_desc\""}`

```
Found 17 matches
game/scripts/locale/en.json:
  Line 2550:     "enemy_normal_desc": "Walks to the castle. No special ability.",

  Line 2555:     "enemy_fast_desc": "Runs fast but has little health.",

  Line 2560:     "enemy_brute_desc": "Walks slowly. High health; armor cuts the damage it takes by {armor}%.",

  Line 2565:     "enemy_boss_desc": "Comes in its camp's last wave. Very high health; armor cuts damage by {armor}% and slows, freezes and stuns work {control}% less.",

  Line 2570:     "enemy_mage_desc": "Plays the drum: enemies within {radius} tiles walk {speed}% faster and slows work {control}% less on them.",

  Line 2575:     "enemy_shielded_desc": "Carries a shield with {shield} HP. Until it breaks her health does not drop and statuses do not stick.",

  Line 2582:     "enemy_support_desc": "Heals enemies within {radius} tiles by {regen}% of their max HP per second and gives them {armor}% armor.",

  Line 2781:     "enemy_splitter_desc": "When killed, splits into {count} Mudlings; each of them splits again into {child_count} Mudlets.",

  Line 2786:     "enemy_mudling_desc": "Fast. When killed, splits into {count} Mudlets.",

  Line 2791:     "enemy_mudlet_desc": "Small and fast. Does not split again.",

  Line 2796:     "enemy_necromancer_desc": "Every {every} s stops for {pause} s and raises {count} skeletons {ahead} tiles ahead of him.",

  Line 2801:     "enemy_rattle_desc": "A fast, weak skeleton raised by Mortimer. Gives no stones.",

  Line 2806:     "enemy_portal_desc": "When killed, opens two portals: enemies that reach the first one come out {ahead} tiles further along the road.",

  Line 2811:     "enemy_clockwright_desc": "Every {every} s stops the towers within {radius} tiles for {duration} s.",

… (5 more lines)
```
- READ `game/scripts/enemy_info.gd` lines 1-92
- GLOB `{"path": "game/data", "pattern": "*enem*"}`

```
No files found
```
- GREP `{"limit": 40, "path": "game/scripts/enemy.gd", "pattern": "static func get_types|func get_types"}`

```
Found 1 matches
game/scripts/enemy.gd:
  Line 112: static func get_types(spec: Dictionary = {}) -> Dictionary:
```
- GREP `{"limit": 80, "path": "game/data/rune_mechanics_v1.json", "pattern": "^ \"enemies\"|^  \"[a-z_]+\": \\{"}`

```
Found 80 matches
game/data/rune_mechanics_v1.json:
  Line 22:   "wave": {

  Line 75:   "width_params": {

  Line 147:   "graft_event_power": {

  Line 248:   "projectile_hit": {

  Line 267:   "impact_hit": {

  Line 281:   "entity_attack": {

  Line 299:   "dot_tick": {

  Line 310:   "status_apply": {

  Line 321:   "threshold": {

  Line 335:   "retarget": {

  Line 347:   "impact_area": {

  Line 359:   "field": {

  Line 370:   "forced_move": {

  Line 380:   "movement": {

… (134 more lines)
```
- READ `game/scripts/enemy.gd` lines 100-139
- GREP `{"limit": 20, "path": "game/scripts/enemy.gd", "pattern": "DEFAULT_TYPES"}`

```
Found 4 matches
game/scripts/enemy.gd:
  Line 15: const DEFAULT_TYPES := {

  Line 122: 	var out: Dictionary = DEFAULT_TYPES.duplicate(true)

  Line 124: 		if not out.has(k): out[k] = DEFAULT_TYPES.normal.duplicate(true)

  Line 298: 	var t: Dictionary = types.get(type, DEFAULT_TYPES.normal)
```
- GREP `{"limit": 30, "path": "game/data/rune_mechanics_v1.json", "pattern": "\"enemies\""}`

```
Found 1 matches
game/data/rune_mechanics_v1.json:
  Line 5734:  "enemies": {
```
- READ `game/scripts/enemy.gd` lines 15-99
- READ `game/data/rune_mechanics_v1.json` lines 5734-5853
- GREP `{"limit": 80, "path": "game/data/run_v3.json", "pattern": "hp30|castle15|night|fast_swarm|shield_escort|double_champion|two_entries|bazaar_closed|no_terrain|seals"}`

```
Found 11 matches
game/data/run_v3.json:
  Line 325:   "seals": {

  Line 339:       "hp30": {

  Line 343:       "fast_swarm": {

  Line 348:       "shield_escort": {

  Line 353:       "double_champion": {

  Line 357:       "two_entries": {

  Line 361:       "castle15": {

  Line 365:       "bazaar_closed": {

  Line 367:         "flag": "bazaar_closed"

  Line 369:       "night": {

  Line 373:       "no_terrain": {
```
- READ `game/data/run_v3.json` lines 320-378
- READ `game/tests/test_events_v3.gd` lines 25-104
- GREP `{"limit": 100, "path": "game/ui", "pattern": "T\\.t\\(\"[a-z_]+_\" \\+|T\\.t\\(\"intro_|T\\.t\\(\"structure_|T\\.t\\(\"enemy_|T\\.t\\(\"artifact_|T\\.t\\(\"v8_|T\\.t\\(\"bz"}`

```
Found 100 matches
game/ui/world_input.gd:
  Line 19: 			tooltip_text = T.t("structure_" + str(poi.kind))


game/ui/hud_tooltip.gd:
  Line 161: 		var meta_lbl := S.label("%s · G%d" % [T.t("rarity_" + rar), grade], 13, rcol, "bold")


game/ui/reward_fly.gd:
  Line 396: 		_spawn_muted_beat(str(r.get("name", T.t("structure_reward_empty"))), start, delay)

  Line 502: 			txt = T.t("structure_cave_collapse") if kind == "collapse" else T.t("structure_seraph_loss")

  Line 654: 			caption = game.structures.curse_title(str(r.curse)) if rs.cursed else str(r.get("name", RU.upper_tr(T.t("structure_reward_artifact_token"))))


game/ui/hud_status.gd:
  Line 293: 	hud.start_btn.text = T.t("v8_start_wave")

  Line 521: 		chip.tooltip_text = T.t("director_gate_" + ["north", "east", "south", "west"][road])


game/ui/relic_reward.gd:
  Line 77: 	skip_btn = V3.place_close(panel, _skip, T.t("artifact_skip"))

  Line 127: 	skip_btn.tooltip_text = str(view.get("cancel_text", T.t("artifact_skip")))

  Line 128: 	take_btn.text = RU.upper_tr(str(view.get("confirm_text", T.t("artifact_take"))))

… (208 more lines)
```
- GREP `{"limit": 20, "path": "game/scripts/locale/en.json", "pattern": "\"structure_merchant|\"structure_chest|\"structure_event"}`

```
Found 3 matches
game/scripts/locale/en.json:
  Line 1312:     "structure_chest_supply": "Supply Chest",

  Line 1313:     "structure_chest_merchant": "Merchant Case",

  Line 1314:     "structure_chest_sealed": "Sealed Coffer",
```
- GREP `{"limit": 40, "path": "game/scripts/bazaar_v3.gd", "pattern": "\"kind\":|kind.*=.*\"|\"exchange\"|\"heal\"|\"dismantle\""}`

```
Found 40 matches
game/scripts/bazaar_v3.gd:
  Line 82: 	var item := {"kind": str(entry.get("kind", "body")), "size": str(entry.size), "role": "any"}

  Line 137: 	var kind := str(item.get("kind", "body"))

  Line 149: 	if kind == "rune":

  Line 151: 	elif kind == "artifact":

  Line 153: 	elif kind == "gamble":

  Line 169: 		"pack": {"kind": {"body": "tower_any", "artifact": "artifact_any", "gamble": "gamble_any"}.get(kind, "rune_any"), "size": size, "quality": quality},

  Line 317: 	if str(item.get("kind", "")) == "artifact":

  Line 373: 	if kind == "body" and opt.has("tower"):

  Line 396: 	elif kind == "rune" and opt.has("rune"):

  Line 476: 	var kind := str(item.get("kind", "body"))

  Line 485: 		"kind": kind,

  Line 496: 	var kind := str(entry.get("kind", "body"))

  Line 497: 	var meta := _pack_meta({"size": size, "kind": kind})

  Line 502: 		"kind": kind,

… (54 more lines)
```
- READ `game/ui/world_input.gd` lines 1-40
- GREP `{"limit": 20, "path": "game/scripts/locale/en.json", "pattern": "pack_kind_"}`

```
Found 9 matches
game/scripts/locale/en.json:
  Line 1257:     "pack_kind_tower_sharpshooter": "Deadeye",

  Line 1258:     "pack_kind_tower_volley": "Barrage",

  Line 1259:     "pack_kind_tower_siege": "Bombard",

  Line 1260:     "pack_kind_tower_nova": "Pulse",

  Line 1261:     "pack_kind_tower_focus": "Sear",

  Line 1262:     "pack_kind_tower_trapper": "Snare",

  Line 1263:     "pack_kind_tower_any": "Any tower",

  Line 1815:     "pack_kind_rune_any": "Rune",

  Line 3760:     "pack_kind_artifact_any": "Artifact",
```
- READ `game/ui/hud.gd` lines 420-449
- READ `game/scripts/bazaar_v3.gd` lines 128-182
- GREP `{"limit": 30, "path": "game/data", "pattern": "gamble"}`

```
Found 30 matches
game/data/quality_v1.json:
  Line 261:   "gambler": {

  Line 288:     "calibration": "VN3-4b (2026-11-19, Claude): spec start values (30/34/38/42%, die 45%) gave body gamble EV/stone up to 1.18 (player-favourable) in tools/vn3/odds_mc.py; blank chances raised so every gambler offer has EV/stone < 1 (spec: negative / controlled expected return). Provisional until real income is measured."

  Line 295:     "rule": "Non-gambler grade rolls: rank 4 (G5) weight is 0 unless level >= 5 and biome >= 3. When allowed, its per-offer probability is capped at cap_per_offer and the excess is redistributed to ranks 0..3 in proportion to their normalized weights. Gambler: G5 never; G4 gated separately."

  Line 297:   "gambler_grade_gates": {

  Line 337:     "g5_cap": "if kind==grade and not gambler and P[4] > cap_per_offer: excess = P[4]-cap; P[4] = cap; P[r in 0..3] += excess * P[r] / sum(P[0..3])",

  Line 338:     "gambler_gates": "if kind==grade and gambler: w[4]=0; w[3]=0 unless level>=4 and biome>=2",

  Line 341:     "price_pack_gambler": "ceil(unit_price[kind] * format_price_mult * pack_quality price_mult * assortment_modifier[kind] * markup * risk_discount)",

  Line 342:     "pack_blank": "gambler packs draw the whole-pack blank event FIRST with blank_chance[N]; blank => zero items, no refund"

  Line 348:     "gambler_formats": "The gambler sells no 2->2 pack; its pack formats are listed in gambler.formats.",

  Line 350:     "biome": "1-based world biome index; the spec only fixes the gate 'at least the 3rd biome' for G5 and 'at least the 2nd' for gambler G4."


game/data/merchants_v4.json:
  Line 80:     "gambler": {

  Line 82:       "product": "gamble",

  Line 84:       "fallback_stall": "gambler"

… (47 more lines)
```
- READ `game/ui/merchant_panel.gd` lines 1608-1652
- GREP `{"limit": 20, "path": "game/scripts/locale/en.json", "pattern": "\"bz3_(exchange|heal|dismantle|graft_coupon|castle_repair)_name\""}`

```
Found 3 matches
game/scripts/locale/en.json:
  Line 3398:     "bz3_exchange_name": "Mana Exchange",

  Line 3400:     "bz3_castle_repair_name": "Castle Repair (+3 HP)",

  Line 3402:     "bz3_graft_coupon_name": "Graft Coupon (−50%)",
```
- GREP `{"limit": 30, "path": "game", "pattern": "bz3_castle_repair_name|castle_repair"}`

```
Found 6 matches
game/ui/merchant_panel.gd:
  Line 732: 		if ltype == "consumable" and str(item.get("kind", "")) == "castle_repair":

  Line 1357: 		if str(p.get("line_type", "")) == "consumable" and str(p.get("item", {}).get("kind", "")) == "castle_repair":


game/scripts/bazaar_v3.gd:
  Line 1203: 				if item.get("kind") == "castle_repair":

  Line 1272: 			if cid == "castle_repair":


game/scripts/locale/tr.json:
  Line 3400:     "bz3_castle_repair_name": "Kale Onarımı (+3 can)",


game/scripts/locale/en.json:
  Line 3400:     "bz3_castle_repair_name": "Castle Repair (+3 HP)",
```
- GREP `{"limit": 30, "path": "game/data/run_v3.json", "pattern": "heal|repair|exchange"}`

```
No matches found
```
- READ `game/scripts/bazaar_v3.gd` lines 1190-1229
- READ `game/scripts/bazaar_v3.gd` lines 1262-1291
- GREP `{"limit": 40, "path": "game/scripts/rune_lib.gd", "pattern": "func _t\\(|func _f\\(|func _pct\\(|func _fixed\\(|func _seconds\\(|func _format_template\\(|func _text\\(|func set_locale"}`

```
Found 8 matches
game/scripts/rune_lib.gd:
  Line 1295: func _fixed(x: float, digits: int) -> String:

  Line 1338: func _f(x: float) -> String:

  Line 1343: func _pct(x: float) -> String:

  Line 1347: func _seconds(x: float) -> String:

  Line 1392: func _format_template(template: String, values: Dictionary) -> String:

  Line 1454: func set_locale(path: String) -> Error:

  Line 1508: func _text(section: String, key: String) -> String:

  Line 1511: func _t(key: String, values: Dictionary = {}) -> String:
```
- READ `game/scripts/rune_lib.gd` lines 1280-1429
- READ `game/tools/vnext/text_overrides.json` 
- GREP `{"limit": 40, "path": "game/docs/UI_RULES.md", "pattern": "açıklama|açıklayıcı|helper|subtitle|altyazı|explainer|ipucu"}`

```
Found 1 matches
game/docs/UI_RULES.md:
  Line 75: - No helper or explainer text. A panel is its title plus the decision.
```
- GREP `{"limit": 40, "path": "game/docs/DECISIONS.md", "pattern": "alt açıklama|yardımcı açıklama|explainer|helper text|subtitle"}`

```
Found 3 matches
game/docs/DECISIONS.md:
  Line 34: | 11 | **Rune readability (UI v6):** the rune is shown as a **radial stone tree** — the main rune in the middle, its abilities on an engraved glyph ring, donor runes branching outward through carved grooves, nested donors further out. The Craft tab shows abilities + direct donors; the floating Inspector shows the whole recipe. No metadata subtitles ("14 runes · depth 3"). **Grade reads like loot rarity**: the slot behind the rune glows grey / green / blue / purple / gold (G1–G5). Rune icons are renders of the in-game 3D voxel runes. | decided by the user's feedback; implemented |

  Line 526: olarak kalır. Alt yardımcı açıklamalar yoktur; nadirlik kartta yalnız renktir.

  Line 569: Rünler başlığının altında ayrı kart ızgarasındadır; alt açıklama eklenmez.
```
- READ `game/docs/UI_RULES.md` lines 1-86
- GREP `{"limit": 30, "path": "game", "pattern": "body_use|body_tip_inv|inspect_dps_help|inspect_mana_help"}`

```
Found 11 matches
game/tests/test_playtest_1209_ui.gd:
  Line 49: 			t.check(not tip.contains(T.t("body_use")), "D6 no body_use advice line in " + bid + " (" + lang + ")")


game/scripts/locale/tr.json:
  Line 1254:     "body_use": "Seçip keşfedilmiş boş yapı hücresine tıklayarak ücretsiz yerleştir. Eşit veya düşük nadirlikte kuleye bırakarak gövdeyi değiştir; rünler ve ilerleme korunur.",

  Line 1256:     "body_tip_inv": "Gövdeyi seç, ardından yapı hücresine veya kuleye tıkla. Yerleştirmek veya değiştirmek için sürükle.",

  Line 1724:     "inspect_dps_help": "DPS: savaş ölçüm aralığında bu kuleye yazılan saniyelik hasar; etkileri ve çağrıları dahildir.",

  Line 1725:     "inspect_mana_help": "Mana/sn: ekonomi ölçümünde bu kuleye yazılan saniyelik mana.",


game/scripts/locale/en.json:
  Line 1254:     "body_use": "Select, then click an explored free build cell to place for free. Drop onto a tower of equal or lower rarity to replace its body; runes and progress stay.",

  Line 1256:     "body_tip_inv": "Select a body, then click a build cell or tower. Drag to place or replace.",

  Line 1724:     "inspect_dps_help": "DPS: damage per second credited to this tower in the combat measurement window, including its effects and summons.",

  Line 1725:     "inspect_mana_help": "Mana/s: mana per second credited to this tower by the economy measurement.",


game/docs/research/gameplay_loop/OYUN_DONGUSU_RAPORU.md:
  Line 93:    - Uyum: kullanıcının "craft önizlemesi yok" kararıyla çakışmaz, çünkü bu craft sonrası bir ölçüm. Kod tarafında savaş ölçüm aralığı ve kule DPS'i zaten var (`inspect_dps_help`).


game/docs/design/run_v3/PLAYTEST_2026-12-09.md:
… (1 more lines)
```
- GREP `{"limit": 30, "path": "game", "pattern": "structure_line_"}`

```
Found 22 matches
game/scripts/structures.gd:
  Line 1367: 	out.line = T.t("structure_line_" + str(p.kind), {"mult": data().blessing.multiplier})

  Line 1413: 				out.line = T.t("structure_line_forge_melt")


game/tools/vn3/vn3_ui_shot.gd:
  Line 243: 		var long_lines: Array = Array((preload("res://ui/i18n.gd").t("structure_line_caravan") + "\n").repeat(35).split("\n"))


game/tools/ui_baseline/capture.gd:
  Line 754: 	var long_lines := Array((T.t("structure_line_caravan") + "\n").repeat(35).strip_edges().split("\n"))


game/tests/test_ui_inspect_layout.gd:
  Line 61: 					"long_receipt": d = {"mode": "receipt", "poi": ids.caravan, "lines": Array((T.t("structure_line_caravan") + "\n").repeat(35).split("\n")), "story": T.t("story_seraph_loss_1")}


game/tests/fixtures/visual_scenarios.gd:
  Line 32: 			"long_receipt": d = {"mode": "receipt", "poi": ids.caravan, "lines": Array((T.t("structure_line_caravan") + "\n").repeat(35).split("\n")), "story": T.t("story_seraph_loss_1")}


game/scripts/locale/tr.json:
  Line 1345:     "structure_line_tribe": "Mana taşı ödeyerek gizli bir yapının yerini öğren.",

  Line 1346:     "structure_line_altar": "Bir rünü ×{mult} kutsa; rastgele bir lanet al.",

  Line 1347:     "structure_line_caravan": "Ganimet ara; tuzak mana kaybettirebilir.",

… (27 more lines)
```
- GREP `{"limit": 40, "path": "game/ui/structure_decision.gd", "pattern": "line|story|desc"}`

```
Found 40 matches
game/ui/structure_decision.gd:
  Line 54: var story_label: Label

  Line 58: var line_label: Label

  Line 67: var story_rule: ColorRect

  Line 69: var archetype := "story"

  Line 82: var _direct_cave := false       # true when Cave has 1 descend action (no HRP card) -> CTA directly descends

  Line 144: 	story_label = S.label("", 17, Color("#E6E0CF"), "medium")     # 30 Nov (user: "hard to read"): body font, larger, bone

  Line 145: 	story_label.add_theme_constant_override("outline_size", 2)

  Line 146: 	story_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.55))

  Line 147: 	story_label.name = "DecisionStory"

  Line 148: 	story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

  Line 149: 	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

  Line 150: 	body.add_child(story_label)

  Line 152: 	story_rule = ColorRect.new()

  Line 153: 	story_rule.name = "StoryRule"

… (54 more lines)
```
- GREP `{"limit": 30, "path": "game", "pattern": "body_mechanic_short_"}`

```
Found 29 matches
game/scripts/locale/tr.json:
  Line 1793:     "body_mechanic_short_focus": "Odak",

  Line 1794:     "body_mechanic_short_bounce": "Sekme",

  Line 1795:     "body_mechanic_short_split": "Prizma",

  Line 1796:     "body_mechanic_short_echo": "Yankı",

  Line 1797:     "body_mechanic_short_pierce": "Delme",

  Line 1798:     "body_mechanic_short_mark": "İşaret",

  Line 1799:     "body_mechanic_short_aura": "Rezonans",

  Line 1800:     "body_mechanic_short_death_wave": "Ölüm dalgası",

  Line 1801:     "body_mechanic_short_traps": "Tuzak",

  Line 1802:     "body_mechanic_short_proximity": "Yakınlık",

  Line 1803:     "body_mechanic_short_rhythm": "Ritim",

  Line 1804:     "body_mechanic_short_slow_tile": "Yavaşlık",

  Line 1805:     "body_mechanic_short_disrupt": "Bozma",

  Line 1806:     "body_mechanic_short_execute": "İnfaz",

… (33 more lines)
```
- GREP `{"limit": 40, "path": "game/data/rune_mechanics_v1.json", "pattern": "pressure|window_s|6\\.0"}`

```
Found 14 matches
game/data/rune_mechanics_v1.json:
  Line 13:   "No gameplay caps: every meteor, volcano, fragment, wave and field is real. Power per contact falls with trigger pressure R = N/N0.",

  Line 152:   "note_vnext": "vNext/V4: one central frequency normalization (vnext.pressure). Legacy carrier coefficients, width decay, sibling diminishing, off-carrier and mini multipliers are not applied."

  Line 1151:      "shard_dmg": 16.0

  Line 1781:      "dur": 6.0,

  Line 2261:      "id": "pressure_wave",

  Line 2266:      "slot": "pressure_wave",

  Line 3551:      "pool_dps": 16.0,

  Line 4857:      "hit": 16.0,

  Line 5732:   "contact_window_s": 1.0

  Line 6055:     "every": 6.0,

  Line 6286:   "pressure": {

  Line 6287:    "window_s": 6.0,

  Line 6302:    "note": "R = max(1, N/N0) for one graft node; per-contact damage x R^-alpha x depth_base^(depth-1) x Q; economy uses economy_alpha. N = projected effective contacts in window_s at the receiving slot, N0 = the same mechanic natively. Counts, durations, radii and spawns are never scaled. At runtime the realized contacts of the node in the last window_s replace the projection when larger (scheduled bursts count at scheduling)."

  Line 6405:    "wave": "pressure_wave"
```
- GREP `{"limit": 40, "path": "game/scripts", "pattern": "pressure_window|pressure.*window|window.*pressure"}`

```
Found 8 matches
game/scripts/combat.gd:
  Line 78: var pressure_window: Dictionary = {}   # "tower|node" -> {sec: contacts} realized contacts of one graft node (6 one-second buckets)

  Line 168: 		pressure_window, support_src, auras, active_waves, active_bolts, route_streams, threshold_counters,

  Line 1699: ## Realized pressure (vNext §2.2): contacts of one graft node in the last window_s. When reality exceeds the

  Line 1703: 	if pr.is_empty() or float(pr.get("n0", 0.0)) <= 0.0 or not bool(vnext.get("pressure", {}).get("realized_window", false)):

  Line 1729: 	var w: Dictionary = pressure_window.get(key, {})

  Line 1735: 	pressure_window[key] = w

  Line 1740: 	var w: Dictionary = pressure_window.get("%d|%s" % [tower, node], {})

  Line 1744: 		if int(k) > sec - int(vnext.get("pressure", {}).get("window_s", 6.0)):
```
- READ `game/tests/test_d3_tooltips.gd` lines 10-89
- GREP `{"limit": 40, "path": "game", "pattern": "card_text\\("}`

```
Found 8 matches
game/TODO.md:
  Line 520: - [x] Kart metni: anahtar kelimeler (altı çizili, renkli, üzerine gelince tanımı) ve sayılar (altın) rün açıklamalarındaki gibi (`keyword_text`), sığana kadar küçülür, kuyuda dikey ortalı; 63 eser için kısa EN/TR kart metni `artifact_<id>_short` (hungerg taslağı; Claude her birini eskisiyle karşılaştırdı: sayılar/koşullar aynı, sembol yığını olan 9 metin elle yeniden yazıldı — `work/relic_text/short_final.json`); uzun açıklama ipucunda kalıyor. `Artifacts.card_text()`. Testler: boss_relic_reward 50/50, locale 2445/2445, i18n 221/221.


game/tests/test_boss_relic_reward.gd:
  Line 75: 	t.check(rt != null and rt.get_parsed_text().contains(Artifacts.card_text(aid0).left(12)) and T.has("artifact_%s_short" % aid0), "card shows the short text as rich text")


game/tests/test_artifact_texts.gd:
  Line 28: 			var card := Artifacts.card_text(id)


game/scripts/structures.gd:
  Line 1333: 					"desc": Artifacts.card_text(str(aid))})

  Line 1354: 				"rarity": str(Artifacts.catalog().get("artifacts", {}).get(str(d.picked), {}).get("rarity", "")), "desc": Artifacts.card_text(str(d.picked)), "reason": game.artifacts.tooltip(str(d.picked))}

  Line 1590: 			"icon": cfg.icon, "rarity": cfg.rarity, "desc": Artifacts.card_text(id)})


game/docs/reports/2026-11-25_27/06_artefakt_sistemi.md:
  Line 26: - [x] Kart metni: anahtar kelimeler (altı çizili, renkli, üzerine gelince tanımı) ve sayılar (altın) rün açıklamalarındaki gibi (`keyword_text`), sığana kadar küçülür, kuyuda dikey ortalı; 63 eser için kısa EN/TR kart metni `artifact_<id>_short` (hungerg taslağı; Claude her birini eskisiyle karşılaştırdı: sayılar/koşullar aynı, sembol yığını olan 9 metin elle yeniden yazıldı — `work/relic_text/short_final.json`); uzun açıklama ipucunda kalıyor. `Artifacts.card_text()`. Testler: boss_relic_reward 50/50, locale 2445/2445, i18n 221/221.


game/scripts/artifacts.gd:
  Line 581: static func card_text(id: String) -> String:
```
- READ `game/tests/test_artifact_texts.gd` lines 1-74
- READ `game/scripts/artifacts.gd` lines 1-120
- GREP `{"limit": 50, "path": "game", "pattern": "V3_BLOOD_MOON|artifact_V3", "include": "*.py"}`

```
Found 1 matches
game/tools/v3_artifact_sigils.py:
  Line 16:     "V3_BLOOD_MOON": "M2 -8 A8 8 0 1 0 2 8 A6 6 0 1 1 2 -8 Z M7 -1 Q9 2 7 4 Q5 2 7 -1 Z",
```
- GREP `{"limit": 50, "path": "game", "pattern": "split\\(\"\\.\"\\)|split\\('\\.'\\)|partition\\(\"\\.\"\\)|find\\(\"\\.\"\\)", "include": "*.py"}`

```
Found 7 matches
game/tools/desc_rewrite.py:
  Line 183:         path = p["id"].split(".")


game/rules/python/sim.py:
  Line 2111:                     ck = cause.split(".")[-1] if cause else "?"

  Line 2132:         ck = cause.split(".")[-1] if cause else "?"


game/rules/python/resolver.py:
  Line 1062:             parts = own.split(".")


game/tests/python/test_crafting_v4_130_matrix.py:
  Line 248:     group, _, name = key.partition(".")


game/tests/python/test_mechanics.py:
  Line 33:     for part in key.split("."):


game/tests/python/test_trees_v3.py:
  Line 117:     art_groups.add("combat" if k == "combat" else ({"burn": "fire", "chain": "chain", "poison": "poison", "graft": "graft", "tower": "tower"}[row["grants_effect"].split(".")[0]] if k == "spec" else "basic"))
```