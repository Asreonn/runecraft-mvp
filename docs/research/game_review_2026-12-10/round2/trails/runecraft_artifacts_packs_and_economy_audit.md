# Trail: RuneCraft artifacts, packs and economy audit
session `ses_d9f8b8fa0ffeg5z9SL9mVtvfnB`, about 19.3 M tokens read; no report was written.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303
- EXECUTE `{"code": "const { execSync } = await import('node:child_process');\nconst out = execSync(\"wc -l game/docs/DECISIONS.md game/docs/PACKS.md game/docs/ECONOMY_STACKING.md game/data/artifacts_v1.json game/scripts/artifacts.gd game/scripts/artifact_effects.gd game/scripts/packs.gd game/ui/pack_stage.gd game/scripts/economy.gd game/scripts/merchants.gd game/scripts/merchant_offers.gd game/scripts/merchant_pools.gd game/scripts/quality.gd game/scripts/bazaar_v3.gd game/scripts/v3_artifacts.gd game/scripts/structures.gd game/TODO.md\", { cwd: '/home/asreonn/sandbox/repo', encoding: 'utf8' });\nconsole.log(out);"}`

```
Error: Cannot import "node:child_process": this runtime doesn't provide it. (line 1, col 28)
```
- READ `/home/asreonn/sandbox/repo` entries 1-2
- READ `game/TODO.md` lines 1-152
- GREP `{"pattern": "artifact|Artifact|eser|Eser", "path": "game/docs/DECISIONS.md", "limit": 120}`

```
Found 120 matches
game/docs/DECISIONS.md:
  Line 30: | 7 | **Light / Fog of War**, **Golem defence** and **Poison heal suppression** stay in the design. Fog of War and exploration are now built (decisions 13–15); light runes extending sight (`probe.sight_radius`, the reserved "currently visible" state) are prepared, not built. Golem defence now receives enemy contact damage (BD/D6 below); heal suppression gains meaning through healer enemies. Nothing here is removed. | fog: implemented (v1); light sight: future; golem defence: BD/D6 implemented, headless acceptance below; heal suppression: support enemies |

  Line 31: | 8 | **Roguelike scope** is the long-term goal, not built now: tower chassis / variety, global artifacts, local tower modifiers, post-wave rewards, map exploration + fog, chests / merchants / finds, multiple biomes, three castles / stages, god powers, run-based progression, the Demon God story and rebirth cycle. Nothing here is cancelled. | future |

  Line 38: | 15 | **Fog of war v1:** exploration is a data layer (unexplored / explored; "currently visible" reserved) separate from its drawing. Look per the user's feedback: a **flat, opaque, minimal slab** with soft tile-by-tile mist tones; only the **border moves** (edge tiles heave as 2×2 blocks, small cubes bubble up). Unexplored terrain, path, props and content are not drawn at all. Only the **scout wisp** (right-click the ground with nothing selected) and the start area explore; the camera never does. **Towers target only explored cells** (AO7: explicitly confirmed by the user, 2026-11-04). | implemented; decided |

  Line 105: - Marks preserve separate tower + node ownership so equal recipes cannot overwrite another tower's

  Line 337: pause until dismissed, preserving an existing manual pause. `hud.select_tab("menu")` remains a compatibility

  Line 377: **Kabul:** Devam görevinin ölçümleri `tests/artifacts/claude-resume-20261103/REPORT.md`

  Line 671: `run.carry.artifacts = []` geleceğe ayrılmış boş kancadır. Envanterin taşınmaması,

  Line 723: Kaynak ölçümleri `tests/artifacts/army_balance/`; Türkçe devralma raporu görev

  Line 806: bedeli kullanır. Sunak seçenek listesi gelecekte eser eklenmesine açıktır;

  Line 807: bugün yalnız kutsama + bağlı lanet sunulur. v2 ocakları ve eser motoru kapsam dışıdır.

  Line 812: gelecek eser burayı açar. Seraph'ın etkin doğuş olasılığı kapalıyken sıfır,

  Line 821: lanetler eser yuvası kullanmaz. Aynı lanetin veri sınırı ve güvenli lanet

  Line 838: `artifact_token` yalnız “Kadim eser — yakında” makbuzudur. Başsız ölçümler görev

  Line 960:   2. harita W20–29. Tecrübe farkı eğriyle yaratılamaz; beceriyi ödüllendiren mekaniklerden (aşı, karşı-tür, eserler)

… (214 more lines)
```
- GREP `{"pattern": "chest|Chest|sandık|Sandık|pack|Pack|paket|Paket|merchant|Merchant|tüccar|Tüccar", "path": "game/docs/DECISIONS.md", "limit": 150}`

```
Found 150 matches
game/docs/DECISIONS.md:
  Line 6: `source_package/`, and older TODO wording. Older documents are kept for history. Where they disagree, the

  Line 31: | 8 | **Roguelike scope** is the long-term goal, not built now: tower chassis / variety, global artifacts, local tower modifiers, post-wave rewards, map exploration + fog, chests / merchants / finds, multiple biomes, three castles / stages, god powers, run-based progression, the Demon God story and rebirth cycle. Nothing here is cancelled. | future |

  Line 36: | 13 | **Large world** (user brief 2026-11-01): 64×64 deterministic world (configurable, `data/world_v1.json`), castle near one edge, one long precomputed route (2.6–4.2 × width), 1–2 rivers with bridges, 4–9 plateaus, mountains, forests, explorable side regions and future content points (merchant / chest / event ids). The **classic 22×14 map stays available** (`--world classic`; old v1/v2 saves load on it). | decided (brief); implemented, 300/300 seeds valid |

  Line 40: | 17 | **Faster, more crowded pace** (user, 2026-11-02: "more enemies, faster towers, higher stack requirements, the same balance, more to look at"). In data `scale`: tower attack ×2, power of each attack ×0.40, enemies per wave ×1.5, enemy HP ×0.67. Thresholds ×1.5, except Ice: Ice cold threshold 3 → **4** (the research's 5 broke freeze combos); Electric charge 3 → 5; Poison stacks and Blood intensity ×1.5. Burn, poison and bleed damage per second are compensated. The W01 kind order remains; **AM9 makes every release lane-admitted; AN9 removes the long pack gaps for a continuous army** (see below). Research: `docs/research/scale_v1/REPORT.md`, 1,984 waves. Balance stays close on average (kill rate within 3.8 points), not per setup. Frame rate in the late-game stress test: iGPU 65 → 45 fps (accepted "for now"), NVIDIA 260 → 287 fps. The Python reference does not model `scale`; it is a Godot runtime layer. | decided by the user; implemented; tested |

  Line 85:   was round(4 × min(1.15^owned, 3))). Merchant packs/bodies scale from it; joining a traveling

  Line 86:   merchant costs 24 stones (was 12).

  Line 93: - Normal G1 stays 40, passive pack stays 40, graft fee stays 20 × 1.3^(N−2): the first graft

  Line 94:   remains 20, the second 26. Pack 80 and alternative graft/G1 prices are experiments, not decisions.

  Line 120:   global pace. The purchase bot uses the actual Godot game, unchanged pace and wave packs.

  Line 221: ## Tüccarlar, paketler ve kule gövdeleri — 2026-11-02 kararı, 2026-11-03 uygulaması

  Line 223: **Kullanıcı kararı:** 6 pasif tema + 7 kule paketi; boyut gösterilen/tutulan

  Line 224: sayısını, kalite tier/gövde nadirlik havuzunu belirler. Rün paketi yoktur.

  Line 225: Tüm paketler, gövde sözleşmeleri ve gezgin ürünleri **mana taşı** ile alınır;

  Line 227: `placeholder: true` taşır; küçük common paket başlangıç kule bedelinden türetilir.

… (274 more lines)
```
- READ `game/docs/PACKS.md` lines 1-86
- READ `game/docs/ECONOMY_STACKING.md` lines 1-90
- READ `game/data/artifacts_v1.json` lines 1-1281
- READ `game/scripts/artifacts.gd` lines 1-692
- READ `game/scripts/artifact_effects.gd` lines 1-297
- READ `game/scripts/packs.gd` lines 1-90
- READ `game/scripts/quality.gd` lines 1-210
- READ `game/ui/pack_stage.gd` lines 1-847
- READ `game/scripts/economy.gd` lines 1-271
- READ `game/scripts/merchants.gd` lines 1-720
- READ `game/scripts/merchants.gd` lines 721-1443
- READ `game/data/shop_v1.json` lines 1-190
- READ `game/data/quality_v1.json` lines 1-352
- GREP `{"pattern": "artifact_packs|artifact_keeper|artifact_pack", "path": "game/data", "include": "*.json"}`

```
Found 4 matches
game/data/merchants_v3.json:
  Line 164:     "artifact_packs": {

  Line 200:     "artifact_pack_pricing": {


game/data/merchants_v1.json:
  Line 160:     "artifact_keeper": {

  Line 161:       "name_key": "merchant_artifact_keeper",
```
- GREP `{"pattern": "artifact_packs|artifact_pack|artifact_keeper|keeper", "path": "game/scripts", "include": "*.gd", "limit": 80}`

```
Found 59 matches
game/scripts/bazaar_v3.gd:
  Line 15: const LEGACY_TYPES := {"smith": "tower_merchant", "runesmith": "rune_merchant", "keeper": "packer"}

  Line 152: 		options = _roll_artifact_pack_options(pdef, shown, rng)

  Line 188: 		"artifact": return pr.get("artifact_packs", {})

  Line 196: func _roll_artifact_pack_options(pdef: Dictionary, shown: int, rng: RandomNumberGenerator) -> Array:

  Line 435: func _artifact_pack_price(pdef: Dictionary, shown: int) -> float:

  Line 443: 	var f: Dictionary = cfg().prices.get("artifact_pack_pricing", {}).get("shown_factor", {"2": 0.6, "3": 0.75, "4": 0.9})

  Line 880: 				base = _artifact_pack_price(pdef, int(item.get("shown", pdef.get("shown", 3))))

  Line 1034: 		var counts: Array = cfg().prices.artifact_pack_pricing.shown_choices


game/scripts/merchants.gd:
  Line 16: ## artifact keeper unchanged (one artifact, then it leaves).

  Line 18: const V2_ARCHETYPE := {"rune_trader": "runesmith", "tower_architect": "tower_smith", "relic_dealer": "artifact_keeper", "gambler": "pack_trader"}

  Line 110: 	if archetype_id == "artifact_keeper": return stock

  Line 126: func is_keeper(id: String) -> bool:

  Line 127: 	return str(traveling.get(id, {}).get("archetype", "")) == "artifact_keeper"

… (105 more lines)
```
- READ `game/data/merchants_v3.json` lines 120-239
- READ `game/data/merchants_v1.json` lines 120-192
- GREP `{"pattern": "artifact", "path": "game/scripts/bazaar_v3.gd", "limit": 120}`

```
Found 53 matches
game/scripts/bazaar_v3.gd:
  Line 10: const Artifacts := preload("res://scripts/artifacts.gd")

  Line 11: const V3Artifacts := preload("res://scripts/v3_artifacts.gd")

  Line 151: 	elif kind == "artifact":

  Line 152: 		options = _roll_artifact_pack_options(pdef, shown, rng)

  Line 169: 		"pack": {"kind": {"body": "tower_any", "artifact": "artifact_any", "gamble": "gamble_any"}.get(kind, "rune_any"), "size": size, "quality": quality},

  Line 181: ## The price/roll table of a pack kind ("body" | "rune" | "artifact").

  Line 188: 		"artifact": return pr.get("artifact_packs", {})

  Line 193: ## Artifact packs (user 9 Dec 2026): N unowned artifacts from one narrow rarity band, keep one.

  Line 196: func _roll_artifact_pack_options(pdef: Dictionary, shown: int, rng: RandomNumberGenerator) -> Array:

  Line 197: 	var band := _artifact_band(pdef)

  Line 204: 		var pool: Array = _artifact_pool(rar).filter(func(x): return not used.has(x))

  Line 207: 				pool = _artifact_pool(str(r)).filter(func(x): return not used.has(x))

  Line 215: 		out.append({"artifact": aid, "rarity": rar})          # the band rarity the pool was drawn from

  Line 219: ## Unowned run-v3 artifacts of one rarity.

… (77 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 120-579
- READ `game/scripts/v3_artifacts.gd` lines 1-770
- READ `game/data/artifacts_v3.json` lines 1-938
- GREP `{"pattern": "V3_DOCK_MASTER|V3_STORM_CLOUD|V3_ECHO_ARC|V3S_STORM_SEED|V3S_CROWD|V3S_TRADER|V3S_HEIGHTS|V3S_SUPPORT_RING|V3S_DEEP_ROOT|V3_GROWING_FIELD|V3_HOT_GROUND|V3_BRITTLE_ICE|V3_BLIND_AIM|V3_GROUNDING|V3_STEAM|V3_POISON_TRAIL|V3_HIGH_TOWER|V3_BARE_TARGET|V3_HEAVY_HAMMER|V3_MASTER_GRAFTER|V3_SPOILS|V3S_FLAME_CHAIN|V3S_WET_GROUND|V3S_EARLY_MASTER|V3S_ICE_HEART|V3S_POISON_MASTER|V3S_METEOR_CALLER|V3S_BLOOD_OATH|V3S_CRYSTAL_HEART|V3S_ASH_RITE|V3_STONE_GIANT|V3_QUEEN_BEE|V3_FAST_TICK|V3_DEEP_WOUND|V3_BLOOD_MOON|V3_WIDE_RINGS|V3_BOUNCE_MASTER|V3_PIERCING_LIGHT|V3_STAR_RAIN|V3_BOILING_LAVA|V3_ROCK_BREAKER", "path": "game", "include": "*.gd", "limit": 200}`

```
Found 194 matches
game/scripts/v3_terrain.gd:
  Line 66: ## Extra range (rock ridge, high-ground faith node v3_high_ground_range, V3S_HEIGHTS, night seal).

  Line 75: 		if preload("res://scripts/v3_artifacts.gd").has(game, "V3S_HEIGHTS"):


game/scripts/economy.gd:
  Line 159: 	if role == "supporter" and preload("res://scripts/v3_artifacts.gd").has(game, "V3S_SUPPORT_RING"):


game/scripts/damage_ledger.gd:
  Line 197: 		var aname: String = Artifacts.text("V3_POISON_TRAIL", "name")

  Line 199: 		out.icon = str(Artifacts.data().get("artifacts", {}).get("V3_POISON_TRAIL", {}).get("icon", "icon_ab_poison_trail"))


game/scripts/combat_statuses.gd:
  Line 311: 		if s == "poison" and not bool(p.get("v3_trail_child", false)) and V3Artifacts.has(cb.game, "V3_POISON_TRAIL"):

  Line 321: 		if V3Artifacts.has(cb.game, "V3_POISON_TRAIL"):

  Line 606: 		elif s == "poison" and v.left > 0.0 and not bool(v.op.params.get("v3_trail_child", false)) and V3Artifacts.has(cb.game, "V3_POISON_TRAIL"):

  Line 607: 			var p_step := minf(0.35, V3Artifacts.param("V3_POISON_TRAIL", "trail_s", 2.0) * 0.25)


game/scripts/combat_routes.gd:
  Line 249: 		if e.alive and V3Artifacts.has(cb.game, "V3_STORM_CLOUD"):

… (391 more lines)
```
- GREP `{"pattern": "grants_effect", "path": "game", "include": "*.gd", "limit": 60}`

```
Found 8 matches
game/tools/craft_advisor.gd:
  Line 450: 	var grants := str(a.get("grants_effect", ""))


game/scripts/artifacts.gd:
  Line 125: 			var pre := str(a.get("grants_effect", "")).get_slice(".", 0)


game/scripts/meta/spec_effects.gd:
  Line 13: ##   4. owned artifacts' `grants_effect` (sync_artifacts).

  Line 84: ## Combat-rule effects carried by artifacts (`grants_effect` in data/artifacts_v1.json). The run's effect set =

  Line 92: 		var eff := str(catalog.get(str(id), {}).get("grants_effect", ""))


game/ui/i18n.gd:
  Line 57: 		var effect := str(data.get("grants_effect", ""))


game/tests/test_artifact_texts.gd:
  Line 32: 			if catalog[id].has("grants_effect"):

  Line 33: 				params = SpecEffects.params_of_effect(str(catalog[id].grants_effect))
```
- READ `game/scripts/meta/spec_effects.gd` lines 1-104
- GREP `{"pattern": "burn\\.ash_crown|burn\\.ash_legacy|burn\\.ash_trail|burn\\.ember_strike|burn\\.first_ignition|burn\\.flame_wave|burn\\.heat_mark|burn\\.keep_strongest|chain\\.bridge|chain\\.first_hop|chain\\.focus|chain\\.graft_seal|chain\\.no_recent|chain\\.prefer_unhit|chain\\.spread|chain\\.storm_net|chain\\.track_load|poison\\.clock|poison\\.contagious_end|poison\\.intensify|poison\\.plague|poison\\.threshold_mark|graft\\.first_bond|graft\\.repeat_filter|graft\\.second_place|graft\\.delayed_warning|tower\\.combined_defense|tower\\.crossfire|tower\\.distributed_realm|tower\\.field_base|tower\\.outer_line|tower\\.road_cutter|tower\\.sibling_mark|tower\\.spread_watch|tower\\.support_band|tower\\.wide_defense", "path": "game/data/meta/meta_registry_v1.json", "limit": 100}`

```
Found 36 matches
game/data/meta/meta_registry_v1.json:
  Line 2835:    "effect_id": "burn.heat_mark",

  Line 2861:    "effect_id": "burn.ember_strike",

  Line 2885:    "effect_id": "burn.keep_strongest",

  Line 2907:    "effect_id": "burn.ash_trail",

  Line 2932:    "effect_id": "burn.first_ignition",

  Line 2980:    "effect_id": "burn.ash_crown",

  Line 3029:    "effect_id": "burn.flame_wave",

  Line 3056:    "effect_id": "burn.ash_legacy",

  Line 3400:    "effect_id": "chain.prefer_unhit",

  Line 3424:    "effect_id": "chain.first_hop",

  Line 3448:    "effect_id": "chain.no_recent",

  Line 3472:    "effect_id": "chain.bridge",

  Line 3496:    "effect_id": "chain.track_load",

  Line 3520:    "effect_id": "chain.spread",

… (43 more lines)
```
- GREP `{"pattern": "spec_fx\\.has\\(|spec_fx\\.p\\(|\\.has\\(\"(burn|chain|poison|graft|tower)\\.", "path": "game/scripts", "include": "*.gd", "limit": 200}`

```
Found 17 matches
game/scripts/tower.gd:
  Line 758: 	if fx != null and fx.has("tower.no_empty_shot") and not _in_range_at_impact(t):

  Line 765: 	_bolt(_muzzle(), t, el, ops, ctx, g, fx != null and fx.has("tower.long_aim"))


game/scripts/merchants.gd:
  Line 636: 			p = maxi(int(game.spec_fx.p("merchant.price_memory", "min_price", 1)), p - int(game.spec_fx.p("merchant.price_memory", "stones_off", 1)))

  Line 647: 	return game.spec_fx != null and game.spec_fx.has("merchant.inspect") and traveling.has(id) and traveling[id].has("v2") \

  Line 726: 	if game.spec_fx == null or not game.spec_fx.has("merchant.offer_tag"):

  Line 782: 	var has_discount: bool = (game.spec_fx != null and game.spec_fx.has("merchant.price_memory")) or (game.mods != null and game.mods.any("shop_first_discount"))


game/scripts/merchant_offers.gd:
  Line 84: 		return chosen.slice(0, int(game.spec_fx.p("merchant.narrow_specialty", "tags", 2)))

  Line 87: 	return fams.slice(0, int(game.spec_fx.p("merchant.narrow_specialty", "tags", 2)))


game/scripts/game.gd:
  Line 2512: 	if spec_fx.has("target.two_lines"):

  Line 2515: 		return "first" if tiles <= float(spec_fx.p("target.two_lines", "inner_tiles", 4.0)) else "last"

  Line 2516: 	if spec_fx.has("target.run_default"):

… (11 more lines)
```
- GREP `{"pattern": "ash_crown|first_bond|outer_line|storm_net|plague|distributed_realm|support_band|combined_defense", "path": "game", "include": "*.gd", "limit": 100}`

```
Found 65 matches
game/scripts/vfx.gd:
  Line 1424: 	if kit != null and kit.cosmetics and f.kind in ["fire_trail", "fire_field", "ash_crown"]:

  Line 1430: 		tongues.scale = Vector3(0.92, 1.05 if f.kind == "ash_crown" else 0.92, 0.92)

  Line 1713: 	return {"fire_trail": "fire", "fire_field": "fire", "ash": "fire", "ash_crown": "fire", "lava_pool": "lava",

  Line 1724: 			if kit != null and kit.cosmetics and fk in ["fire_trail", "fire_field", "ash_crown", "lava_pool"]:


game/scripts/combat_statuses.gd:
  Line 724: 	if s == "poison" and cb._fx("poison.plague"):

  Line 725: 		dmg *= cb._fxp("poison.plague", "tick_mult", 0.8)


game/scripts/combat.gd:
  Line 1013: 	if element == "fire" and _fx("burn.ash_crown") and _in_field_kind(e, "ash_crown"):

  Line 1014: 		amount *= _fxp("burn.ash_crown", "fire_taken", 1.1)       # UF07: fire taken inside an ash crown

  Line 1015: 		count("burn.ash_crown.hit")


game/scripts/vfx/vfx_monitor.gd:
  Line 690: 			"poison_trail": "poison", "v3_wet_ground": "water", "conductive_trail": "water", "ash": "fire", "ash_crown": "fire"}.get(kind, "")))

  Line 717: 		if kind in ["fire_field", "fire_trail", "ash_crown"] and kit.rng.randf() < 3.5 * strip_scale * dt * float(kit.q.get("particles", 1.0)) * fade:

… (125 more lines)
```
- GREP `{"pattern": "graft_price|extend_field|prepare_field|hit_bonus|pack_extra_options|active_units_per_tower|armory_bonus|inventory_unlock|mana_regen_mult|wave_clear_mana_mult|grade_step|\\.effective\\(|artifact_effects\\.graft\\(|\\.graft\\(o|field_expired|\\.expiring\\(|\\.applied\\(|\\.death\\(|\\.summon_units\\(|\\.summon_damage\\(|\\.summon_scale\\(", "path": "game/scripts", "include": "*.gd", "limit": 200}`

```
Found 45 matches
game/scripts/vfx.gd:
  Line 929: 		game.audio.death(at)

  Line 931: 		kit.play(Styles.death(cause), at, el, _target_opts(e))

  Line 938: 				kit.play(Styles.death("crystal"), at, str(v.get("element", "arcane")), _target_opts(e))     # crystallize: the mark pays a stone

  Line 941: 			kit.play(Styles.death("boss"), at, el, {"mode": "world"})


game/scripts/minis.gd:
  Line 52: 	return active_units(tower) + combat.effects.summon_units() <= int(combat.Artifact.param(game, "L03", "active_units_per_tower"))

  Line 58: 	var units: int = combat.effects.summon_units()

  Line 110: 		source_power *= combat.effects.summon_damage()

  Line 111: 	var visual_scale: float = combat.effects.summon_scale() * (1.0 / SCALE if P.get("native_legion", false) else 1.0)

  Line 534: 	ctx["artifact_status_mult"] = combat.effects.summon_damage()


game/scripts/combat_statuses.gd:
  Line 126: 			if float(p.get("freeze", 0)) > 0 and cb.effects.effective(e, int(cur.stacks)) >= maxi(1, thr):

  Line 144: 			if cb.effects.effective(e, int(cur.stacks)) >= int(p.max):

  Line 166: 	cb.effects.applied(e, o, ctx, artifact_before)

… (83 more lines)
```
- GREP `{"pattern": "\"N15\"|N15", "path": "game", "include": "*.gd", "limit": 60}`

```
Found 28 matches
game/scripts/rune_store.gd:
  Line 152: 		str(target.tower) == str(donor.tower) or (game.artifacts != null and game.artifacts.has("N15")))


game/tools/progression/policy.gd:
  Line 256: 			if cross and ("N15" not in obs.artifacts or a.role != b.role):


game/scripts/game.gd:
  Line 2412: ## Stage E (N15 Ancient Foundation): combine two different same-grade bodies in the armory; target_slot survives at +1 grade.


game/tests/test_artifacts_v2b.gd:
  Line 7: ## 5. N15 Ancient Foundation full UI + transaction test (drag-drop & click, full armory, G5 cap, refusal, save/load)

  Line 401: # ------------------------------------------------------------------ 5. N15 Ancient Foundation full UI + transaction

  Line 408: 	# Without N15: click selects second body instead of combining

  Line 416: 		"N15 UI click: without N15 clicking different body switches selection without combining")

  Line 418: 	# Equip N15 -> click primary (slot 0 hunter) then donor (slot 1 ricochet): primary survives at G2

  Line 419: 	t.check(g.artifacts.add("N15"), "N15: equip Ancient Foundation")

  Line 424: 		"N15 UI click: player-selected primary survives at +1 grade and donor is consumed")

  Line 432: 	t.check(g.armory_free_slots("tower") == 0, "N15: armory is full (0 free slots)")

… (37 more lines)
```
- READ `game/scripts/bodies.gd` lines 150-199
- READ `game/scripts/game.gd` lines 2400-2459
- GLOB `{"pattern": "game/docs/design/**/*.md"}`

```
game/docs/design/wind_rune.md
game/docs/design/vfx_pack_map.md
game/docs/design/skill_trees_v3_nodes.md
game/docs/design/skill_tree_v2.md
game/docs/design/TUTORIAL_V1.md
game/docs/design/TOWER_BODY_STYLE.md
game/docs/design/STRUCTURE_DIRECTION.md
game/docs/design/SKILL_TREE_V4.md
game/docs/design/RUN_V3_MASTER_PLAN.md
game/docs/design/REWORK_PLAN_2026-12-06.md
game/docs/design/MERCHANTS_V4.md
game/docs/design/MERCHANTS_V2.md
game/docs/design/LOOT_FEEL_V1.md
game/docs/design/KENNEY_REMAKE_MAP.md
game/docs/design/ENEMIES_V3.md
game/docs/design/CURSES_V1.md
game/docs/design/run_v3/TREE.md
game/docs/design/run_v3/PLAYTEST_2026-12-09.md
game/docs/design/run_v3/MAPS.md
game/docs/design/run_v3/EVENTS_V2.md
game/docs/design/run_v3/EVENTS.md
game/docs/design/run_v3/BALANCE.md
game/docs/design/run_v3/ARTIFACTS.md
game/docs/design/meta/LUTUF_UZMANLIK_PLAN.md
game/docs/design/meta/GDD_Lutuf_Uzmanlik_v1.md
game/docs/design/vn3/VN3_PLAN.md
game/docs/design/vn3/VN3_BACKLOG.md
game/docs/design/vn3/RuneCraft_Tuccar_Ekonomi_Tasarimi_V2.md
game/docs/design/vn3/RuneCraft_Kule_Govdeleri_Kodeksi_V2.md
game/docs/design/crafting_v4/RuneCraft_Crafting_Engine_V4_Uygulama_Mimarisi.md
… (13 more lines)
```
- READ `game/docs/design/run_v3/ARTIFACTS.md` lines 1-177
- READ `game/docs/design/MERCHANTS_V4.md` lines 1-167
- GLOB `{"pattern": "game/data/merchants*.json"}`

```
game/data/merchants_v4.json
game/data/merchants_v3.json
game/data/merchants_v1.json
```
- GLOB `{"pattern": "game/data/*artifact*"}`

```
game/data/artifacts_v3.json
game/data/artifacts_v1.json
```
- GLOB `{"pattern": "game/data/*chest*"}`

```
No files found
```
- READ `game/data/merchants_v4.json` lines 1-111
- GREP `{"pattern": "merchants_v4|merchants_v3", "path": "game", "include": "*.gd", "limit": 40}`

```
Found 3 matches
game/scripts/bazaar_v3.gd:
  Line 4: const PATH := "res://data/merchants_v3.json"

  Line 5: const V4_PATH := "res://data/merchants_v4.json"


game/tests/test_pack_bands.gd:
  Line 3: ## every body pack rolls inside its narrow rarity band (data/merchants_v3.json prices.packs.*.rarity_weights), grades come
```
- READ `game/scripts/bazaar_v3.gd` lines 1-120
- READ `game/scripts/bazaar_v3.gd` lines 580-1079
- READ `game/scripts/bazaar_v3.gd` lines 1080-1320
- READ `game/scripts/bazaar_v3.gd` lines 1320-1320
- READ `game/scripts/bazaar_v3.gd` lines 1300-1320
- GREP `{"pattern": "chest128|artifact_s|rune_s|tower_s|gamble|mystery", "path": "game/ui", "include": "*.gd", "limit": 80}`

```
Found 67 matches
game/ui/world_input.gd:
  Line 47: 	game.hud.set_drag_hint(self, T.t("drop_tower_socket", {"name": name, "grade": int(data.node.grade)}) if t.rune == null else T.t("drop_tower_swap"), true)


game/ui/hud_tooltip.gd:
  Line 95: 	out += "\n\n" + rl.rune_summary(node, 6)


game/ui/hud_pages.gd:
  Line 30: func rune_shop() -> VBoxContainer:


game/ui/relic_reward.gd:
  Line 77: 	skip_btn = V3.place_close(panel, _skip, T.t("artifact_skip"))

  Line 127: 	skip_btn.tooltip_text = str(view.get("cancel_text", T.t("artifact_skip")))


game/ui/hud_armory.gd:
  Line 70: 	hud.set_meta("artifact_slots", slots)

  Line 203: 		var slots: Array = hud.get_meta("artifact_slots")

  Line 230: 	for body_id in hud.tower_shop_slots:

  Line 232: 		hud.tower_shop_slots[body_id].dim = blocked

  Line 233: 		hud.tower_shop_slots[body_id].locked = blocked

… (153 more lines)
```
- GREP `{"pattern": "pack_kind_|artifact_any|gamble_any|rune_any|tower_any", "path": "game/scripts/locale", "limit": 80}`

```
Found 18 matches
game/scripts/locale/tr.json:
  Line 1257:     "pack_kind_tower_sharpshooter": "Uzakgöz",

  Line 1258:     "pack_kind_tower_volley": "Yaylım",

  Line 1259:     "pack_kind_tower_siege": "Kuşatma",

  Line 1260:     "pack_kind_tower_nova": "Dalga",

  Line 1261:     "pack_kind_tower_focus": "Kavur",

  Line 1262:     "pack_kind_tower_trapper": "Kapan",

  Line 1263:     "pack_kind_tower_any": "Herhangi kule",

  Line 1815:     "pack_kind_rune_any": "Rün",

  Line 3760:     "pack_kind_artifact_any": "Eser",


game/scripts/locale/en.json:
  Line 1257:     "pack_kind_tower_sharpshooter": "Deadeye",

  Line 1258:     "pack_kind_tower_volley": "Barrage",

  Line 1259:     "pack_kind_tower_siege": "Bombard",

  Line 1260:     "pack_kind_tower_nova": "Pulse",

… (9 more lines)
```
- GREP `{"pattern": "pack_kind_gamble|gamble_any|gamble_name|bz4_gamble", "path": "game", "limit": 40}`

```
Found 4 matches
game/ui/merchant_panel.gd:
  Line 1625: 				"gamble": return T.t("bz4_gamble_name")


game/scripts/locale/tr.json:
  Line 3783:     "bz4_gamble_name": "Kumarbaz Sandığı",


game/scripts/bazaar_v3.gd:
  Line 169: 		"pack": {"kind": {"body": "tower_any", "artifact": "artifact_any", "gamble": "gamble_any"}.get(kind, "rune_any"), "size": size, "quality": quality},


game/scripts/locale/en.json:
  Line 3783:     "bz4_gamble_name": "Gambler's Chest",
```
- READ `game/ui/i18n.gd` lines 1-77
- GREP `{"pattern": "chest128", "path": "game", "limit": 40}`

```
Found 2 matches
game/ui/pack_stage.gd:
  Line 414: 	_chest.texture = Kit.tex("render.chest128", kind)


game/docs/DECISIONS.md:
  Line 2476:     - 3D renders are published by the factory at their display sizes: `render.chest72`, `render.chest128`,
```
- GREP `{"pattern": "v8_pack_title|v8_pack_summary|v8_keep_plain|v8_take_name", "path": "game/scripts/locale/en.json", "limit": 20}`

```
Found 4 matches
game/scripts/locale/en.json:
  Line 1291:     "v8_pack_title": "{kind} Pack",

  Line 1292:     "v8_pack_summary": "{quality} · {size} · choose {n} of {m}",

  Line 1873:     "v8_take_name": "Take {name}",

  Line 3761:     "v8_keep_plain": "Keep",
```
- READ `game/ui/f2d.gd` lines 1-106
- GREP `{"pattern": "render\\.chest128", "path": "game/assets/ui/f2d/manifest.json", "limit": 40}`

```

```
- GLOB `{"pattern": "game/assets/ui/f2d/**", "limit": 20}`

```
No files found
```
- READ `game/assets` 
- READ `game/docs/DECISIONS.md` lines 2740-3079
- READ `game/docs/DECISIONS.md` lines 3075-3116
- READ `game/scripts/minis.gd` lines 1-130
- GREP `{"pattern": "artifact", "path": "game/scripts/structures.gd", "limit": 150}`

```
Found 124 matches
game/scripts/structures.gd:
  Line 8: const Artifacts = preload("res://scripts/artifacts.gd")

  Line 84: 	if kind == "caravan" and game.unlocks != null and not game.unlocks.artifacts_open(): return pool   # VN3-1b: relics locked

  Line 85: 	if kind == "caravan": return pool + [{"kind": "artifact_token", "weight": Artifacts.source_config("caravan").reward_weight}]

  Line 91: 	var out: Dictionary = {"mana": 0.0, "stones": 0.0, "rune": 0.0, "body": 0.0, "trap": 0.0, "empty": 0.0, "artifact_token": 0.0, "curse": 0.0, "cursed_cache": 0.0}

  Line 118: ## Future artifacts set campaign.run.modifiers[feature] = true. No artifact engine is implied.

  Line 219: 	return open_start_artifact()

  Line 233: ## Run v3 start artifact (K5, Neow): three start relics, one reroll (+ tree rerolls), no skip.

  Line 234: func open_start_artifact() -> bool:

  Line 235: 	if is_open() or game.v3_state().has("start_artifact"): return false

  Line 237: 		game.v3_state()["start_offers"] = preload("res://scripts/v3_artifacts.gd").start_offers(game, 0)

  Line 238: 		game.v3_state()["start_rerolls"] = 1 + (int(game.mods.flat("v3_start_artifact_rerolls")) if game.mods != null else 0)

  Line 247: 		var row: Dictionary = Artifacts.data().artifacts.get(str(id), {})

  Line 248: 		out.options.append({"label": T.t("artifact_%s_name" % id), "cost": "", "desc": T.t("artifact_%s_desc" % id), "disabled": false,

  Line 249: 			"reason": T.t("artifact_%s_desc" % id), "icon": str(row.get("icon", "icon_ar_C01")), "rarity": "epic"})

… (219 more lines)
```
- READ `game/scripts/structures.gd` lines 340-519
- READ `game/scripts/merchant_pools.gd` lines 1-166
- GREP `{"pattern": "dot_tick_rate|dot_max_stacks|chain_bounces|body_targets|status_duration|status_power|tower_limit|threshold_reduce|area_radius|field_radius|attack_speed|field_duration", "path": "game/scripts", "include": "*.gd", "limit": 200}`

```
Found 81 matches
game/scripts/v3_artifacts.gd:
  Line 427: 		r *= bm.value("field_radius", 1.0, {"rune": "poison", "kind": "poison_trail"})

  Line 428: 		dur *= bm.value("field_duration", 1.0, {"rune": "poison", "kind": "poison_trail"})

  Line 459: 	if bm != null and bm.any("area_radius"):

  Line 460: 		r *= bm.value("area_radius", 1.0, {"rune": str(o.get("rune", "fire")), "family": "AreaImpact"})

  Line 600: 	var r: float = 0.6 * float(bm.value("field_radius", 1.0, {"rune": "water", "kind": "conductive_trail"}))

  Line 601: 	var dur: float = 3.0 * float(bm.value("field_duration", 1.0, {"rune": "water", "kind": "conductive_trail"}))

  Line 636: 	if bm.any("area_radius"):

  Line 637: 		r *= bm.value("area_radius", 1.0, {"rune": "meteor", "family": "Ring"})


game/scripts/tower.gd:
  Line 457: func attack_speed() -> float:

  Line 459: 	ramp *= _mod("attack_speed")                   # ST3 Specialization (1.0 without a build)

  Line 465: 	return game.artifacts.attack_speed_mult(self) * float(class_def().get("attack", 1.0)) * float(rolls.get("attack", 1.0)) * ramp

  Line 610: 	return float(rdef.get("attack_s", game.spec.reference.attack_period_s)) / (game.pace("attack_speed") * attack_speed()) * _tower_interval()

  Line 674: 					timer = float(summon.params.period) * mp_mult / (game.pace("attack_speed") * attack_speed()) * _tower_interval() + carry(timer, attack_dt)

… (163 more lines)
```
- GREP `{"pattern": "func castle_body_price|func body_price|castle_body_price\\(", "path": "game/scripts", "include": "*.gd", "limit": 40}`

```
Found 6 matches
game/scripts/bazaar_v3.gd:
  Line 719: 			"currency": "stones", "stock": -1, "price": castle_body_price(str(id))})

  Line 723: func castle_body_price(id: String) -> int:


game/scripts/game.gd:
  Line 2372: func body_price(body_id: String, grade := 1, apply_discount := true) -> int:

  Line 2379: func castle_body_price(body_id: String, grade := 1) -> int:

  Line 2389: 	if stones < castle_body_price(body_id, grade):

  Line 2401: 	var cost := castle_body_price(body_id, grade)
```
- READ `game/scripts/game.gd` lines 2330-2419
- GREP `{"pattern": "castle_body_price|buy_line|castle_towers", "path": "game/tests", "include": "*.gd", "limit": 60}`

```
Found 9 matches
game/tests/test_bazaar_v3.gd:
  Line 37: 	_test_v4_castle_towers(g, t)

  Line 171: func _test_v4_castle_towers(g, t) -> void:

  Line 174: 	var towers: Array = g.merchants.v3_castle_towers()

  Line 182: 		t.check(g.merchants.v3_castle_towers().size() == want, "map %d: %d castle towers" % [mi, want], str(g.merchants.v3_castle_towers().size()))

  Line 183: 	var first: String = str(g.merchants.v3_castle_towers()[0])

  Line 186: 	t.check(g.merchants.v3_buy_line("castle_" + first) and int(g.stones) < before, "a castle tower is bought for stones")

  Line 201: 				t.check(m.products.all(func(p): return str(p.item.tower) not in g.merchants.v3_castle_towers()), "tower merchant: not the castle towers")

  Line 358: 	t.check(g.merchants.v3_castle_towers() == bodies, "old lines become castle towers", str(g.merchants.v3_castle_towers()))


game/tests/test_v3_stats.gd:
  Line 931: 	var bz_sup_cost: int = bz_sup.castle_body_price(sup_id)
```
- GREP `{"pattern": "economy|tower_cost|tower_price", "path": "game/scripts/run_v3.gd", "limit": 40}`

```
Found 8 matches
game/scripts/run_v3.gd:
  Line 2: ## Run v3 rules (Claude, 2026-12-07; docs/design/RUN_V3_MASTER_PLAN.md): six small maps, tiers, seals, the v3 economy.

  Line 86: 	var e: Dictionary = cfg().economy.wave_clear

  Line 91: 	return float(cfg().economy.kill_mana) * money_mult(k)

  Line 103: static func tower_price(bought_this_map: int) -> int:

  Line 104: 	var t: Dictionary = cfg().economy.tower

  Line 110: 	var s := float(cfg().economy.salvage)

  Line 146: static func rune_value(node, economy) -> float:

  Line 151: 		total += float(economy.rune_grade_cost(str(n.rune), int(n.get("grade", 1))))
```
- READ `game/scripts/run_v3.gd` lines 80-179
- GREP `{"pattern": "RunV3\\.tower_price|tower_price\\(", "path": "game", "include": "*.gd", "limit": 40}`

```
Found 2 matches
game/scripts/run_v3.gd:
  Line 103: static func tower_price(bought_this_map: int) -> int:


game/tests/test_run_v3_flow.gd:
  Line 22: 	t.check(RunV3.tower_price(0) == 6 and RunV3.tower_price(1) == 7, "tower price 6, x1.18", "%d %d" % [RunV3.tower_price(0), RunV3.tower_price(1)])
```
- GREP `{"pattern": "run_v3\\.json|RunV3\\.cfg\\(\\)\\.economy|cfg\\(\\)\\.economy", "path": "game/scripts", "include": "*.gd", "limit": 60}`

```
Found 12 matches
game/scripts/v3_artifacts.gd:
  Line 171: 	var base := float(RunV3.cfg().economy.start.mana)

  Line 177: 	var base := int(RunV3.cfg().economy.start.stones)


game/scripts/bazaar_v3.gd:
  Line 868: 			var tower: Dictionary = RunV3.cfg().economy.tower


game/scripts/game.gd:
  Line 1588: ## of what it cost (data/run_v3.json economy.salvage), plus the map-victory bonus. The dissolve animation is view only.

  Line 1592: 	var share := float(RunV3.cfg().economy.salvage)

  Line 1609: 	var bonus: Dictionary = RunV3.cfg().economy.map_bonus


game/scripts/run_v3.gd:
  Line 3: ## Pure helpers over data/run_v3.json; game.gd asks `active(game)` before using any of it, so runs without the

  Line 6: const PATH := "res://data/run_v3.json"

  Line 86: 	var e: Dictionary = cfg().economy.wave_clear

  Line 91: 	return float(cfg().economy.kill_mana) * money_mult(k)

  Line 104: 	var t: Dictionary = cfg().economy.tower

… (1 more lines)
```
- READ `game/data/run_v3.json` lines 1-120
- GREP `{"pattern": "\"economy\"|\"tower\"|\"base\"|\"growth\"|\"salvage\"|\"start\"", "path": "game/data/run_v3.json", "limit": 40}`

```
Found 7 matches
game/data/run_v3.json:
  Line 278:   "economy": {

  Line 279:     "start": {

  Line 286:       "base": 45,

  Line 289:     "salvage": 0.6,

  Line 295:     "tower": {

  Line 296:       "base": 6,

  Line 297:       "growth": 1.18,
```
- GREP `{"pattern": "\"economy\"", "path": "game/data/merchants_v3.json", "limit": 10}`

```
No matches found
```
- READ `game/data/run_v3.json` lines 276-345
- GREP `{"pattern": "\"shop\"|tower_cost_base|tower_cost_growth|tower_price_max_mult|tower_body_price_mult|rune_price_growth|rune_price_max_mult|rune_price_decay_keep|tower_price", "path": "game/data/rune_mechanics_v1.json", "limit": 40}`

```
Found 8 matches
game/data/rune_mechanics_v1.json:
  Line 627:   "shop": {

  Line 628:    "rune_price_growth": 1.09,

  Line 629:    "rune_price_max_mult": 2.5,

  Line 630:    "rune_price_decay_keep": 0.5,

  Line 631:    "tower_cost_base": 8,

  Line 632:    "tower_body_price_mult": 0.85,

  Line 633:    "tower_cost_growth": 1.5,

  Line 637:    "tower_price_max_mult": 80.0
```
- READ `game/data/rune_mechanics_v1.json` lines 620-659
- GREP `{"pattern": "tower_cost\\(|tower_price|RunV3", "path": "game/scripts/game.gd", "limit": 80}`

```
Found 69 matches
game/scripts/game.gd:
  Line 226: const RunV3 = preload("res://scripts/run_v3.gd")

  Line 349: 		if forced_biome != "" and RunV3.has_biome(forced_biome):

  Line 352: 			v3_state()["biomes"] = RunV3.pick_run_biomes(int(campaign.run.seed))

  Line 377: 	if loaded == null and RunV3.active(self):            # run v3: the faith tree decides the open map elements

  Line 398: 	elif RunV3.active(self):

  Line 412: 	if RunV3.active(self) and loaded == null: merchants.v3_on_map_start(int(campaign.run.map_index))   # run v3 bazaar (İP 5)

  Line 426: 	elif RunV3.active(self):

  Line 442: 	if RunV3.active(self):                             # run v3 castle events (K19)

  Line 446: 		else: events.schedule(str(RunV3.map_info(int(campaign.run.map_index)).kind), int(campaign.run.map_index), campaign.map_seed())

  Line 449: 	if RunV3.active(self) and loaded == null:            # run v3 (K5): pick the start relic before the first wave

  Line 489: 	var is_v3 := RunV3.active(self)

  Line 494: 		var bdef := RunV3.biome_def(v3_biome(m_idx))

  Line 1104: 	if e.kind == "boss" and RunV3.active(self) and camps.roads_v1:      # run v3 / K9: proportional to the HP it kept

  Line 1106: 		cost = float(RunV3.champion_leak(arch, float(e.hp) / maxf(1.0, float(e.max_hp))))

… (109 more lines)
```
- GREP `{"pattern": "roads_v1\\s*=|roads_v1:", "path": "game/scripts", "include": "*.gd", "limit": 40}`

```
Found 39 matches
game/scripts/enemy_info.gd:
  Line 76: 	elif kind == "boss" and game != null and game.camps.roads_v1:


game/scripts/enemy_camps.gd:
  Line 33: 	roads_v1 = game.map.has("road_net")

  Line 34: 	if roads_v1:

  Line 88: 	if roads_v1: return

  Line 132: 	if not roads_v1: return n > 0 and n % WAVES_PER_CAMP == 0

  Line 148: 	if roads_v1:

  Line 448: 	if roads_v1:

  Line 454: 	if not roads_v1: return [owner(n)]

  Line 459: 	if roads_v1: return int(camp_waves[id][0]) if not camp_waves[id].is_empty() else 0

  Line 467: 	if roads_v1:

  Line 492: 		if roads_v1: camps[i].discovered = nodes[i].visible

  Line 525: 	if not roads_v1:

  Line 539: 	if roads_v1:

… (69 more lines)
```
- READ `game/scripts/world/strip_net.gd` lines 1-89
- GREP `{"pattern": "\"economy\"", "path": "game/data/camps_v2.json", "limit": 10}`

```
Found 1 matches
game/data/camps_v2.json:
  Line 297:   "economy": {
```
- READ `game/data/camps_v2.json` lines 297-366
- GREP `{"pattern": "body_rarity_mult|body_grade_mult|body_mult|\"prices\"", "path": "game/data/merchants_v3.json", "limit": 20}`

```
Found 4 matches
game/data/merchants_v3.json:
  Line 26:   "prices": {

  Line 27:     "body_mult": 1.0,

  Line 28:     "body_rarity_mult": {

  Line 35:     "body_grade_mult": [
```
- READ `game/data/merchants_v3.json` lines 1-90
- GREP `{"pattern": "func add_mana|func passive_mana|func effective_mana_regen|func gain_mana|wave_clear_reward|wave_clear_mana", "path": "game/scripts/game.gd", "limit": 40}`

```
Found 8 matches
game/scripts/game.gd:
  Line 900: func passive_mana() -> bool:

  Line 1174: 				var reward := wave_clear_reward(wave)

  Line 1279: 		reward += wave_clear_reward(w)

  Line 1662: func wave_clear_reward(n: int) -> float:

  Line 1663: 	var reward: Dictionary = spec.economy.wave_clear_mana

  Line 1668: 			total *= artifacts.wave_clear_mana_mult()

  Line 2186: func add_mana(x: float, at: Vector3, why := "") -> void:

  Line 3170: func effective_mana_regen() -> float:
```
- READ `game/scripts/game.gd` lines 1650-1719
- READ `game/scripts/game.gd` lines 2170-2229
- READ `game/scripts/game.gd` lines 3155-3204
- GREP `{"pattern": "CHEST_BY_QUALITY|static func quality_of|static func colour", "path": "game/ui/card_v8.gd", "limit": 20}`

```
Found 4 matches
game/ui/card_v8.gd:
  Line 35: const CHEST_BY_QUALITY := {"common": "satchel", "uncommon": "crate", "rare": "supply", "epic": "merchant", "legendary": "sealed"}

  Line 221: static func quality_of(value: Dictionary) -> String:

  Line 227: static func colour(quality: String) -> Color:

  Line 267: 		var chest := "tower" if _is_tower_pack() else str(CHEST_BY_QUALITY.get(quality, "satchel"))
```
- READ `game/ui/card_v8.gd` lines 200-319
- READ `game/ui/card_v8.gd` lines 1-200
- GREP `{"pattern": "func _artifact", "path": "game/ui/card_v8.gd"}`

```
Found 1 matches
game/ui/card_v8.gd:
  Line 322: func _artifact(quality: String) -> void:
```
- READ `game/ui/card_v8.gd` lines 320-469
- READ `game/tests/test_artifact_texts.gd` lines 1-74
- GREP `{"pattern": "\"artifact_R02_desc\"|\"artifact_R04_desc\"|\"artifact_R07_desc\"|\"artifact_C02_desc\"|\"artifact_C03_desc\"|\"artifact_N18_desc\"|\"artifact_N25_desc\"", "path": "game/scripts/locale/en.json", "limit": 20}`

```
Found 7 matches
game/scripts/locale/en.json:
  Line 1609:     "artifact_C02_desc": "Runes in the shop, tower purchases and merchant stock cost {merchant_discount_pct}% less, with prices rounded to the nearest mana and never below {min_price}. The Artifact Keeper is excluded from this discount.",

  Line 1613:     "artifact_C03_desc": "On each map, the first tower you build attacks ×{attack_speed_mult} as fast while you hold this relic, but only if you held it when you built the tower. Selling that tower ends the bonus for that map.",

  Line 1624:     "artifact_R02_desc": "Rune statuses that last a set time, along with Freeze and Stun, last ×{status_duration_mult} as long.",

  Line 1630:     "artifact_R04_desc": "Every ground field lasts ×{field_duration_mult} as long.",

  Line 1639:     "artifact_R07_desc": "If another tower was the last to hit that enemy, and did so within the last {shared_target_window_s} s, a direct tower hit deals {shared_target_bonus_pct}% more damage. Each tower has a {shared_target_icd_s} s cooldown, and only direct hits from the original attack count.",

  Line 2594:     "artifact_N18_desc": "While you hold it, each road structure or traveling merchant you discover by exploring gives 1 Trade Favour (max {max_favours}); Watchtower reveals don't count. Buying any merchant offer (never the Mint exchange) spends 1 Favour and cuts the price by {discount_pct}% (rounded down, at least 1).",

  Line 2600:     "artifact_N25_desc": "If a tower has grafted runes, each different extra rune family in its rune tree adds +{dmg_per_extra_family_pct}% damage. The family only counts if its grade is at least max(2, root grade - 1), and the total bonus is capped at +{max_bonus_pct}%.",
```
- GREP `{"pattern": "\"artifact_R02_desc\"|\"artifact_R04_desc\"|\"artifact_R07_desc\"|\"artifact_C02_desc\"|\"artifact_C03_desc\"|\"artifact_N18_desc\"|\"artifact_N25_desc\"", "path": "game/scripts/locale/tr.json", "limit": 20}`

```
Found 7 matches
game/scripts/locale/tr.json:
  Line 1609:     "artifact_C02_desc": "Dükkândaki rünler, kule alımları ve tüccar ürünleri %{merchant_discount_pct} daha ucuzlar. Fiyatlar en yakın tam manaya yuvarlanır ve {min_price} mananın altına inmez; Eser Bekçisi bu indirimin dışındadır.",

  Line 1613:     "artifact_C03_desc": "Her haritada kurduğun ilk kulenin saldırı hızı, eser elindeyken ×{attack_speed_mult} olur. Bu bonus için eseri kuleyi kurarken de elinde tutmuş olman gerekir; kuleyi satarsan o haritadaki bonus biter.",

  Line 1624:     "artifact_R02_desc": "Süreli rün durumları, Donma ve Sersemletme ×{status_duration_mult} kat daha uzun sürer.",

  Line 1630:     "artifact_R04_desc": "Tüm zemin alanları ×{field_duration_mult} kat daha uzun sürer.",

  Line 1639:     "artifact_R07_desc": "Hedefe {shared_target_window_s} sn içinde en son başka bir kule vurduysa, doğrudan bir kule vuruşu %{shared_target_bonus_pct} fazla hasar verir. Her kulenin {shared_target_icd_s} sn bekleme süresi vardır ve yalnız asıl saldırının doğrudan vuruşları sayılır.",

  Line 2594:     "artifact_N18_desc": "Takılıyken keşifle bulduğun her yol yapısı ya da gezgin tüccar 1 Ticaret İyiliği verir (en fazla {max_favours}); Gözcü Kulesi açılışları sayılmaz. Bir tüccar teklifini alınca (Darphane hariç) 1 İyilik harcanır ve fiyat %{discount_pct} düşer (aşağı yuvarlanır, en az 1).",

  Line 2600:     "artifact_N25_desc": "Aşılı rün taşıyan bir kulede her farklı ek rün ailesi +%{dmg_per_extra_family_pct} hasar ekler. Bir ailenin sayılması için derecesi en az maks(2, kök derece - 1) olmalı; toplam bonus +%{max_bonus_pct} ile sınırlı.",
```
- GREP `{"pattern": "artifact_[A-Z0-9]+_(desc|short)_roads", "path": "game/scripts/locale/en.json", "limit": 40}`

```
Found 6 matches
game/scripts/locale/en.json:
  Line 1610:     "artifact_C02_desc_roads": "Travelling merchants' stock costs {traveling_discount_pct}% less, never below {min_price}, and they stay {traveling_waves_add} wave longer. Castle shop prices do not change.",

  Line 1614:     "artifact_C03_desc_roads": "While you hold this relic, the first tower you build beside each road attacks ×{roads_attack_speed_mult} as fast as long as you keep holding the relic.",

  Line 1618:     "artifact_C04_desc_roads": "While you hold this relic, each camp champion you defeat gives {stones_per_attack} Mana Stones for every attack its camp made.",

  Line 1694:     "artifact_S05_desc_roads": "Multiplies the mana you get for each cleared wave by {wave_clear_mult}.",

  Line 2595:     "artifact_N18_desc_roads": "While you hold it, each road structure or traveling merchant you discover by exploring gives 1 Trade Favour (max {max_favours}); Watchtower reveals don't count. Buying any merchant offer (never the Mint exchange) spends 1 Favour and cuts the price by {discount_pct}% (rounded down, at least 1).",

  Line 2597:     "artifact_N18_short_roads": "Road finds grant Trade Favours (max {max_favours}): -{discount_pct}% on merchant offers",
```
- GREP `{"pattern": "artifact_[A-Z0-9]+_(desc|short)_roads", "path": "game/scripts/locale/tr.json", "limit": 40}`

```
Found 6 matches
game/scripts/locale/tr.json:
  Line 1610:     "artifact_C02_desc_roads": "Gezgin tüccarların ürünleri %{traveling_discount_pct} daha ucuzlar; fiyatlar en az {min_price} mana olur ve tüccarlar {traveling_waves_add} dalga daha kalır. Kale dükkânının fiyatları değişmez.",

  Line 1614:     "artifact_C03_desc_roads": "Eser elindeyken her yolun yanına kurduğun ilk kule, eser elinde kaldıkça ×{roads_attack_speed_mult} saldırı hızına sahip olur.",

  Line 1618:     "artifact_C04_desc_roads": "Eser elindeyken yendiğin her kamp şampiyonu, kampının yaptığı her saldırı için {stones_per_attack} mana taşı verir.",

  Line 1694:     "artifact_S05_desc_roads": "Temizlenen her dalga için verilen manayı {wave_clear_mult} ile çarpar.",

  Line 2595:     "artifact_N18_desc_roads": "Takılıyken keşifle bulduğun her yol yapısı ya da gezgin tüccar 1 Ticaret İyiliği verir (en fazla {max_favours}); Gözcü Kulesi açılışları sayılmaz. Bir tüccar teklifini alınca (Darphane hariç) 1 İyilik harcanır ve fiyat %{discount_pct} düşer (aşağı yuvarlanır, en az 1).",

  Line 2597:     "artifact_N18_short_roads": "Yol keşifleri Ticaret İyiliği verir (en çok {max_favours}): tüccarlarda -%{discount_pct}",
```
- GREP `{"pattern": "func combine_armory|N15|grade \\+ 1|grade\\+1", "path": "game/scripts/rune_store.gd", "limit": 40}`

```
Found 2 matches
game/scripts/rune_store.gd:
  Line 152: 		str(target.tower) == str(donor.tower) or (game.artifacts != null and game.artifacts.has("N15")))

  Line 162: func combine_armory(a: int, b: int) -> bool:
```
- READ `game/scripts/rune_store.gd` lines 130-219
- GREP `{"pattern": "\"showcase\"|price_mult|champion_pack", "path": "game/data/merchants_v3.json", "limit": 30}`

```
Found 3 matches
game/data/merchants_v3.json:
  Line 239:   "showcase": {

  Line 240:     "price_mult": 0.8,

  Line 241:     "champion_pack": {
```
- GREP `{"pattern": "eser|sandık|paket|tüccar|fiyat|gelir|ekonomi", "path": "game/TODO.md", "limit": 120}`

```
Found 120 matches
game/TODO.md:
  Line 9: - [x] **Başlangıç eseri:** "Yenile" kart olmaktan çıktı; "Seç"in yanında ayrı ikinci düğme (`ui/structure_decision.gd` DecisionReroll, 4 tuşu da çalışır). Veri katmanı: 3 kart + `reroll_*` alanları (`scripts/structures.gd` `_start_view`). Hover hâli çekimle doğrulanacak. Hover hatası (Claude, gerçek fare hover'ıyla çekildi): kartlar OptionsScroll'un en üstündeyken ScrollContainer, kartın 5 px üstündeki nadirlik elmasını ve hover/seçim kalkmasını kesiyordu → `CardRoom` (kartlar ilk satırdayken üstte boşluk) + UI 1:1 kuralına aykırı hover/seçim ölçek tween'leri ve seçim pop'u kaldırıldı (yalnız 3/6 px kalkma). `tools/start_panel_shot.gd` artık gerçek fare olayı gönderir (pencere/tuval ölçeği çevrilir). structure_modal 53/53, ui_inspect_layout 1040/1040.

  Line 10: - [x] **Oyun kıran hata — kale kuleleri SATILDI:** kök neden işaret uyuşmazlığı: backend sınırsızı `stock: -1` gönderir, UI `stock <= 0`'ı satıldı sayardı → hepsi kilitli görünürdü. Düzeltme: yalnız `stock == 0` satıldı (`ui/merchant_panel.gd`, sandık + döviz satırları dahil). Backend alımı zaten çalışıyordu.

  Line 11: - [~] **Kale 3D + yerleşim:** yeni structure modelleri reddedildi (aşağıdaki kalem); kale eski castle2 ile çizilir, tüccar tezgâhları eski stall modelleriyle kale kapısı yanında (avlu köşkleri eski stall'lara düştü). Tapınak/maden kanatları castle5 modelleri reddedildiği için kurulmuyor; kale sınırlarını büyütme yeni model işi olurdu, eski model kararıyla yapılmadı.

  Line 12: - [x] **Eski modeller:** sandıklar hariç bütün yeni structure GLB'leri oyundan alındı: `assets/props/v2/` HEAD sürümlerine döndü (castle2/camp4 ana parçaları/eski stall'lar/`_idle` katmanları), HEAD'de olmayan 84 yeni GLB `work/rejected_models_2026-12-10/props_v2/` altına "başarısız aday" olarak taşındı (+README). Silinmiş eski `assets/props/` modelleri HEAD'den geri yüklendi. Kod yedekleri: kale castle5/castle4 yoksa castle2; kamp parçaları eski camp4 eşlemesi (`camp_dressing.gd` OLD_FALLBACK); avlu tezgâhları eski stall'lar; seraph standardı yoksa konmaz. `deco_*` optimize yeniden dışa aktarımları korundu (aynı eski modeller). Sandıklar aynen kaldı.

  Line 13: - [x] **Kullanıcı (10 Ara): "en eski modellere dönülmüş, o kadar eskiye değil bir öncekine dönecekti; senin son yaptığını geri alacaktık"** → `assets/props` (sandıklar hariç) 9 Ara 22:41 ağacına (`work/merchants_v4/repo_base`, Claude'un referans çizimlerinden önce: 8 Ara onaylı castle5 + biyom varyantları, avlu parçaları, camp4 varyantları + `_ruin`, eski meslek tezgâhları, hareketli parçalar) eşitlendi: 99 dosya geri, HEAD'den getirilmiş 20 eski dosya `work/rejected_models_2026-12-10/head_restored/` altına; `structures_meta.json` da o anki hâli. Tek istisna: kullanıcının onayladığı referans tapınak ("güzel oldu", kâseler boş, alev parçası yok). Geri alınan son iş: ref_court/ref_world/ref_stalls/ref_camp + castle5_v3/biomes_v2. Kod yedekleri koşullu olduğundan model varken asıl yollar çalışır. Çekim: menü arka planında castle5_canyon.

  Line 15: - [x] **Ekran ortası paneller tek:** structure kararları birbirini kapatır (tek karar durumu, vardı); sandık/paket paneli açıkken Esc ile kapanmıyor (yalnız kendi Tut/Vazgeç akışı çözer) ve structure kararı sandık arkasında bekleyip sandık çözülünce açılıyor (`structures.gd` `_deferred_decision` + `flush_deferred`, `pack_stage.gd` kapanış kancası). İkinci sandık zaten backend'de açılamaz (pending escrow tek).

  Line 34:     - Tüccar tezgâhları: arka yüze tezgâh renginde asılı tabela (rün / kule / mücevher / zar); rün malları koyu taş; mimarın mavi tepsisi çizimli plan; kopuk tente basamakları birleşti; tabela braketi; çimdeki kırıntılar silindi. Kale tezgâhı: pencere ahşap pervazı, mallar (mavi kumaş, sandık, altın), üç duvara mavi-altın sancak.

  Line 39:   - [x] Kırık testler: paket sahnesi testleri yeni akışa uyduruldu (kart kendiliğinden dönmez → `finish_ritual()` artık kalan kartları da çevirir = atla/Boşluk; azaltılmış harekette Boşluk tweensiz açar; teslim = seç + Tut) — ui_motion 67/67, v8 253/253, qol 89/89, vn3_damage_ui 82/82; aşındırma VFX'i (zehir ailesinde asit sarı-yeşili `corrosion` stili, `author_vfx_v3.py` ile eşit; heal_suppression satırı kapsamda durumlar bölümüne) — vfx_system 80/80, vfx_v3_all 801/801; `artifact_no_owned_godot.json` fikstürü aşındırma kural değişikliğine göre (can/hasar aynı) — artifacts_combat 80/80; armory/bot_front/camera zaten yeşil.

  Line 43: - [ ] Kabul: tam test takımı + Python + sandbox + import + layout; GPU çekimlerinde başlangıç eseri hover/Yenile, kale tüccarı (SATILDI yasağı), yuvarlak köşeler incelenecek.

  Line 47: - [x] **P1 Kullanıcı:** "Paketler şu anda nasıl, nadirlik dengesi?" → ölçüldü: ekonomi tersti (küçük 1,8–2,5×, mega 1,0–1,6× değer), kart garantisi zorlanmıyordu (büyükte %30 common, başta megada %100 alt nadirlik), derece nadirliğe yapışıktı. Kullanıcı: "common ile rare aynı paketten çıkmasın, karar zorlaşsın" → `merchants_v3.json packs.*.rarity_weights` (küçük common/uncommon, büyük uncommon/rare, mega rare/epic/legendary) + ayrı `grade_weights`; bandında açık gövde yoksa sandık satılmaz, şampiyon ödülü bir küçüğe iner. Ölçüm: değer küçük 1,28×, büyük 1,43×, mega 1,65× (orta oyun). Test: test_pack_bands (11), tüccar/paket 1338 yeşil.

  Line 48: - [x] **P3 Kullanıcı:** "Paketlerden eser paketleri de olacak, ayarla ve uygula; paket açılışını cilala, açılışı ve seçimi GIF olarak at" + "kule/rün paketi G5'e kadar; eser paketi normalden ucuz, nadirliğe göre ve seçenek sayısına göre artsın (biraz kumar)" → eser sandıkları (`artifact_packs`: küçük common, büyük rare, mega epic/legendary; 2–4 kart, fiyat = tek eser × 0,6/0,75/0,9; Eser Bekçisi getirir; eser yuvası doluysa satılmaz), altıgen kabartmalı Fabrika sandığı, `card_v8` eser yüzü, `merchants.confirm_pack` eser teslimi; kule/rün sandıkları G5'e kadar ve ağaç derece sınırını aşabilir; açılış cilası (yelpaze dağıtım + dönüş, kenardan açılan kart, süzülme, üstüne gelince kalkıp eğilme, seçili kart havada); GIF'ler `tools/pack_gif.gd` + `tools/pack_gif.py` ile çekilip gönderildi. Testler: test_pack_bands 13, tüccar/paket 1337.

  Line 49: - [x] **P4 Kullanıcı:** "'Tüm rünlerle uyumlu' yazısı ve ilk ikisinin baştan açık olması iyi değil; 9 sandık (kule/rün/eser × 3) 3D render; sandıklar birbirinin üst seviyesi gibi hissettirmiyor; kapak ve gövde hareketli 3D açılış; otomatik seçim olmasın, Tut biri seçilene kadar pasif; GIF olarak birkaç varyant" → etiket kalktı, bütün kartlar kapalı gelir (oyuncu açar, Boşluk hepsini), tıklama yalnız seçer + Tut düğmesi alır, ön seçim yok; `chests_v4.py` tek parametrik sandık (aile = biçim + renk, kademe = boy + süs: küçük sade, büyük köşe kaplaması/çerçeveli amblem, mega altın bant/taç/köşe taşı); render 56/72/128 (boyut farkı görünür), tüccar kartlarında 3D render; `ui/chest3d.gd` + paket ritüelinde menteşeli kapakla 3D açılış; 5 GIF varyantı gönderildi. Testler 1339 yeşil.

  Line 54: - [~] **P4 Kullanıcı (yeni meslek tezgâhları):** dövizci, rahip, demirci, paketçi tezgâhları `structures_v2.py` (STALL + `_stall_*`) ilk tasarım; her biri döngüde kendi referansıyla ayrı parça (`model_loop5`, 32 parça). Oyuna kurulum tüccar sistemi v4 ile. Eser tüccarı (relic_dealer) döngüden çıkarıldı.

  Line 56: - [~] **P4 Kullanıcı (tüccar sistemi v4):** tasarım `docs/design/MERCHANTS_V4.md`; Codex hesap 1 sınıra takıldı, hesap 2 modeli desteklemedi → Claude bitirdi ve birleştirdi: kale rünleri (8 + kategori mektubu), kale kuleleri (4 + harita başı 1, en çok 8), 7 meslek (özellikleri: kur, iyileştirme, havuz), kaleye yerleşme/değiştirme, harita içi fiyat düşüşü yok + gelir ölçeği, kumarbaz sandığı, rahip onarımı, demirci sökmesi (seçili kule), meslek olayları (14) + koşul `resident`, ağaç (Kale Konağı, M4–M6), eski kayıt dönüşümü, arayüz (kale kuleleri, tüccar başı "Kaleye ekle", dolu kalede değiştirme). Hedefli testler 2326/2326; tam koşu sürüyor. — kale tüccarı başta 4 kule + 8 rün; kategori seçimi (8'den fazla rün açılınca); kule/rün/dövizci/paketçi/kumarbaz/rahip/demirci meslekleri, kaleye ekleme (azami sayı ağaçtan); fiyat artışı düşmesin, gelire göre; dövizci kuru rastgele aralık; rahip harita başı mana ile kale canı; eser bekçisi kalkar (eser: boss + paketçi); kumarbaz sandığı her şey çıkabilir; meslek havuzları kale mektuplarına; demirci pahalı kule sökme; çelişen ağaç açıklamaları düzeltilecek.

… (214 more lines)
```
- GREP `{"pattern": "_has\\(game, \"[a-z]+\\.[a-z_0-9]+\"\\)|fx\\(cb, \"[a-z]+\\.[a-z_0-9]+\"\\)|fxp\\(cb, \"[a-z]+\\.[a-z_0-9]+\"", "path": "game/scripts/meta", "include": "*.gd", "limit": 200}`

```
Found 77 matches
game/scripts/meta/spec_towers.gd:
  Line 56: 	if _has(game, "tower.single_crown"):

  Line 58: 	if _has(game, "tower.distributed_realm"):

  Line 66: 	if _has(game, "tower.combined_defense") and str(t.get("body_id")) != "":

  Line 81: 	if _has(game, "tower.crossfire"):

  Line 90: 	if _has(game, "tower.road_cutter"):

  Line 100: 	if _has(game, "tower.wide_defense"):

  Line 156: 	if not _has(game, "tower.outer_line"):

  Line 165: 	if not _has(game, "tower.sibling_mark") or str(t.get("body_id")) == "":

  Line 177: 	if not _has(game, "tower.spread_watch"):

  Line 187: 	if not _has(game, "tower.field_base"):

  Line 202: 	if not _has(game, "tower.single_crown"):

  Line 208: 	return _p(game, "tower.command_post", "aura_add_tiles", 1.0) if _has(game, "tower.command_post") else 0.0

  Line 212: 	return _p(game, "tower.support_band", "extra_s", 1.0) if _has(game, "tower.support_band") else 0.0


game/scripts/meta/spec_artifacts.gd:
… (129 more lines)
```
- GREP `{"pattern": "rarity_weights", "path": "game/scripts/artifacts.gd", "limit": 20}`

```
Found 2 matches
game/scripts/artifacts.gd:
  Line 210: func rarity_weights(source: String, depth: int = 0) -> Dictionary:

  Line 264: 	var weights_by_rarity: Dictionary = _open_weights(rarity_weights(source, depth))
```
- GREP `{"pattern": "rarity_weights", "path": "game", "include": "*.gd", "limit": 60}`

```
Found 30 matches
game/scripts/towers.gd:
  Line 35: 	return str(data().rarities.keys()[weighted(rng_for(run_seed, serial, 1), data().rarity_weights)])


game/scripts/merchants.gd:
  Line 223: 		fixed_cfg.rarity_weights = [0, 0, 0, 0, 0]

  Line 224: 		fixed_cfg.rarity_weights[rank] = 1

  Line 428: 		var rank := Towers.weighted(rng, cfg.rarity_weights)

  Line 525: 	var weights_by_rarity: Dictionary = game.artifacts.rarity_weights("keeper")


game/scripts/merchant_pools.gd:
  Line 76: 	var rank := Towers.weighted(rng, cfg.rarity_weights)


game/scripts/bazaar_v3.gd:
  Line 236: 	for r in pdef.get("rarity_weights", {}):

  Line 237: 		if float(pdef.rarity_weights[r]) > 0.0 and not _artifact_pool(str(r)).is_empty():

  Line 238: 			band[str(r)] = float(pdef.rarity_weights[r])

  Line 244: 	if pdef.get("rarity_weights") is Dictionary:

  Line 292: 	for r in pdef.get("rarity_weights", {}):

… (49 more lines)
```
- GREP `{"pattern": "func modifier\\(", "path": "game/scripts/structures.gd"}`

```
Found 1 matches
game/scripts/structures.gd:
  Line 614: func modifier(axis: String) -> float:
```
- READ `game/scripts/structures.gd` lines 600-659