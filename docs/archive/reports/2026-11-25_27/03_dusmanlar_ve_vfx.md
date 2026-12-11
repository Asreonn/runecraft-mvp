> ARCHIVED 2026-12-11: moved from `docs/reports/2026-11-25_27/03_dusmanlar_ve_vfx.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# 03 — Düşman hissi, durum rozetleri, hasar VFX'i (26 Kasım 2026)

- [x] Kullanıcı (26 Kas): "VFX'ler yeni düşmanlarla uyuyor mu kontrol et (status effect'ler); animasyon ekleyelim; tam yan yana yürümesinler, hızlarda çok küçük varyantlar olsun, köşeyi birlikte dönüyorlar; hızlı/orta/yavaş düşmanlar arası mesafe çok açılıyor, iki sebebi var, ikisini de çöz, farkı biraz azalt; map'i biraz küçült; bunları Neon'a ver" → Neon (agy `gemini-4-neon-high`) görevde: `work/enemy_feel/TASK.md` (1: durum/VFX bağlantı noktaları yeni modellerin gerçek boyuna göre; 2: görüntüye özel yürüme/bekleme/vuruş/ölüm animasyonu, düşman başına faz farkı; 3: düşman başına ±%3–5 hız sapması + yanal ofset çeşitliliği, mesafe açılmasının iki nedeni ve tür hız farkının biraz daraltılması — Godot + Python referansı birlikte, DECISIONS kaydı; 4: yeni koşular için ~52×52 harita, eski kayıtlar 64×64 kalır). Rapor `work/enemy_feel/CHANGES.md`; Claude inceleyecek. — **Bitti (Neon):** VFX bağlantıları gerçek model boylarına göre (büyücüde can çubuğu kafaya gömülüydü, boss'ta odak elması göğüste); türe özel yürüme/vuruş/ölüm animasyonu; iki neden: spec'te fast 2,10 (enemy.gd'deki 1,65'i eziyordu) ve yalnız fast'a kamp başına +%20 hız → yeni fast 1,45 (+%3/kamp, tavan 2,2), boss 0,72, brute 0,84, shielded 0,88; düşman başına ±%4 hız, ±0,045 karo yanal sapma, sıra başına 0–0,12 karo kademe; yeni koşular 52×52 (`compact_world_v1`), eski kayıtlar 64×64. Hedefli Godot testleri yeşil (Neon), validate_worlds 52/64 300/300, Claude: `tests/python/run.sh` rc=0. GPU görsel kontrol yapılmadı. Rapor `work/enemy_feel/CHANGES.md`.
- [x] Kullanıcı (26 Kas): "şimdi bu düşman üstü ikonları geliştirip polish edelim, aynı anda birden fazla ikon gözükebilsin, daha iyi dursun, görünürlük vs." — **Bitti (Claude):** tek Sprite3D glyph+halo yerine `shaders/vfx/status_icons.gdshader`: düşman başına tek ekran-sabit quad, öncelik sırasıyla en fazla 4 yuvarlak rozet (gölge, koyu mürekkep kenar, element renkli kalan-süre halkası, koyu plaka, Penpot ikonu runtime atlas'tan). Girişte pop, kendi DoT tick'inde zıplama + element renginde parlama, son 0.25 s'de küçülme; mark ailesi (prime/imprint/mana_mark) tek rozet. Konum view-space'te (Forward+ y-flip sorunu çekimde bulunup düzeltildi). `status_skin.gd` (badges_of, icon_statuses, status_left), `vfx_monitor.gd` (now + kit saati), `enemy.gd` ölümde gizleme; showcase'e "four badges + poison tick" vakası + `vfx_inventory.json`. Testler: vfx_status_skin 23/23, enemy_feel 131/131, vfx_round11 72/72, vfx_round12 176/176, vfx_system 80/80, test_vfx_cli_selection OK. GPU çekimi `tests/artifacts/vfx_stage/badges3/` (kırpım `sheets/claude_badges_close.jpg`). Tam suite / rendered.sh çalıştırılmadı.

![durum_rozetleri.jpg](images/durum_rozetleri.jpg)

---
## Ek: Neon raporu — enemy_feel (`work/enemy_feel/CHANGES.md`)
### enemy_feel — Changes Report (2026-11-26)

Completed all four jobs from `work/enemy_feel/TASK.md` directly in `/home/asreonn/uwu/Scripts/games/godot/project-TD`, without editing `TODO.md`, without touching `work/hg_*`, without writing outside the project, and without committing/pushing.

---

#### Job 1 — VFX / status effects vs the new enemy models

##### Findings (real GLB AABB measurements)
Measured every remade `assets/units/enemy_*.glb` after `model.scale = Vector3.ONE * t.scale * Lanes.MODEL_SCALE (0.28) * Enemy.VIEW_SCALE (1.6)`:

| Kind | `t.scale` | Effective scale | World `W × H × D` | Real 3D radius (`0.5 * len`) | Old `Kit.body` | Old `hit_point.y` | Old `bar_home` | Issue found |
|---|---:|---:|---|---:|---:|---:|---:|---|
| `fast` | 1.00 | 0.4480 | `0.340 × 0.269 × 0.108` | 0.223 | 0.170 | 0.202 (75% H) | 0.480 (1.78× H) | HP bar floated ~1 body above head; `hit_point` high; freeze cube tiny (`0.106`) |
| `normal` | 1.00 | 0.4480 | `0.305 × 0.412 × 0.287` | 0.293 | 0.198 | 0.202 (49% H) | 0.480 | Freeze cube buried inside body (`0.124`); `mark` gem buried at `0.197` |
| `shielded` | 1.05 | 0.4704 | `0.358 × 0.414 × 0.301` | 0.312 | 0.320 (fallback) | 0.202 (49% H) | 0.480 | Missing from `Lanes.RADII`; `shield_bar` not lifted in `layout_bars()` |
| `support` | 1.00 | 0.4480 | `0.305 × 0.448 × 0.215` | 0.292 | 0.320 (fallback) | 0.202 (45% H) | 0.480 | Missing from `Lanes.RADII`; freeze cube buried (`0.200`) |
| `brute` | 1.00 | 0.4480 | `0.358 × 0.466 × 0.394` | 0.354 | 0.282 | 0.202 (43% H) | 0.480 | HP bar clipped top (`+0.014`); freeze cube buried (`0.176`) |
| `mage` | 1.00 | 0.4480 | `0.287 × 0.502 × 0.287` | 0.323 | 0.320 (fallback) | 0.202 (40% H) | **0.480 (< 0.502)** | **HP bar sank inside mage's head**; `hit_point` down at knees |
| `boss` | 1.15 | 0.5152 | `0.598 × 0.762 × 0.659` | 0.585 | 0.403 | 0.349 (46% H) | 0.864 | **`focus` diamond buried inside chest (`0.515`)**; freeze cube buried (`0.230`); `burst`/`puff` at ankle height (`0.202`) |

Additional issues found:
- `status_skin.gd` computed `st_y0` from live `mi.global_transform`, which would drift whenever `model` animated (walk bob/lean/float).
- `enemy.gd` lifted the root `e.position.y` during walk bob, causing `contact_shadow`, ground aura rings (`mage` haste aura, `mana_mark` sigil, `focus` reticle), and bars to bounce off the ground.
- `enemy.gd` contact shadow used a square `maxf(w, d) * 1.6`, overly wide for the slender `fast` model (`0.340 × 0.108`).

##### Changes made
- `scripts/enemy.gd`:
  - Added cached rest-pose AABB measurement (`Enemy.metrics_for(kind)`, `bounds_of(e)`, `size_of(e)`) reading actual scaled mesh extents once per kind (`model_bounds`, `model_size`, `model_radius`).
  - Anchored `bar_home = model_bounds.y + (0.10 if kind == "boss" else 0.08)` (`fast` 0.349, `normal` 0.492, `shielded` 0.494, `support` 0.528, `brute` 0.546, `mage` 0.582, `boss` 0.862).
  - Sized `contact_shadow` from real `(model_size.x * 1.5, model_size.z * 1.5)` (min `0.24`), and kept root `e.position` grounded on `world_pos()`.
- `scripts/vfx/vfx_kit.gd`:
  - `Kit.body(kind)` now returns the real scaled model 3D enclosing radius (`EnemyScript.metrics_for(kind).radius_3d`), with `Lanes.radius` fallback only if unavailable.
- `scripts/vfx.gd`:
  - Added `VFX.hit_height(e)` (`lerpf(bounds.x, bounds.y, 0.52)`) and wired `hit_point(e)` to it (`fast` 0.140, `normal` 0.214, `shielded` 0.215, `support` 0.233, `brute` 0.242, `mage` 0.261, `boss` 0.396).
  - Added optional `height := -1.0` parameter to `burst()` and `puff()` so enemy-originated calls center on the enemy's real body height while preserving existing Vector3-only probe/test signatures.
  - Replaced `freeze()`'s tiny `minf(0.23, Lanes.radius * 2.0)` cube with a `BoxMesh` proportional to `EnemyScript.size_of(e)` fitted cleanly inside `Kit.aura_limit(kind)` at the 1.25× snap peak and centered at `(bounds.x + bounds.y) * 0.5`.
  - Moved `mark()` gem to `bounds.y + 0.08` and `focus()` diamond to `bounds.y + 0.14` (cleanly above head on all kinds including boss scale 1.15).
- `scripts/combat_statuses.gd`:
  - Passed `cb.game.vfx.hit_height(e)` to `vfx.burst()` (3 sites) and `vfx.puff()` (1 site).
- `scripts/vfx/vfx_monitor.gd`:
  - `status_model_bounds(e)` now prefers rest-pose `e.model_bounds` (immune to walk animation and spawn tween), falling back to mesh traversal and `EnemyScript.bounds_of(e)`.
  - `_shield(e)` centers the shield sphere at `(bounds.x + bounds.y) * 0.5` with diameter `minf(b * 2.04, Kit.aura_limit(kind) * 2.0 - 0.01)` (wraps `shielded` and any shielded body cleanly).
  - Stun stars fallback anchors at `bounds.y + 0.10` instead of `b * 1.55`.
- `scripts/vfx/status_skin.gd`:
  - Computed `st_y0` from rest-pose mesh offset relative to `e.model` (`_local_to_model`), preventing animation bob from shifting shader height normalization.
  - Raised `StatusGlyph` / `StatusGlyphHalo` anchor to `bounds.y + 0.14` (above `bar_home` and `shield_bar` on every model).
- `scripts/enemy_lanes.gd`:
  - `layout_bars()` now lifts `e.shield_bar` together with `e.hp_back` and `e.hp_bar`.

---

#### Job 2 — Enemy animations

##### Design & numbers chosen (`scripts/enemy.gd`, `scripts/game.gd`)
Display-only procedural animation on `model` local transform (`model.position`, `model.rotation`, `model.scale`); root `e.position` stays planted on `world_pos()` and gameplay never reads any animation state:

| Kind | Walk `freq` | Bob `y` | Forward lean (`-Z` rad) | Side roll (`X` rad) | Stride yaw (`Y` rad) | Squash | Hover | Hit flinch (rad) | Character |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `fast` | 14.5 | 0.052 | 0.18 | 0.07 | 0.08 | 0.08 | 0.0 | 0.20 | Quick bouncy darting hop + eager lean |
| `normal` | 9.2 | 0.030 | 0.09 | 0.06 | 0.06 | 0.04 | 0.0 | 0.16 | Steady march |
| `shielded` | 7.8 | 0.022 | 0.07 | 0.05 | 0.04 | 0.03 | 0.0 | 0.11 | Measured shielded march |
| `support` | 8.6 | 0.026 | 0.06 | 0.05 | 0.05 | 0.03 | 0.0 | 0.15 | Light rhythmic caster step |
| `brute` | 5.6 | 0.024 | 0.10 | 0.13 | 0.09 | 0.05 | 0.0 | 0.09 | Heavy slow shoulder sway + stomp |
| `boss` | 4.4 | 0.034 | 0.08 | 0.14 | 0.08 | 0.04 | 0.0 | 0.07 | Commanding heavy slow sway |
| `mage` | 3.8 | 0.038 | 0.12 | 0.04 | 0.03 | 0.02 | 0.055 | 0.15 | Smooth arcane float above shadow (hovers while idle, freezes solid when frozen) |

- **Phase diversity:** Golden-angle distribution `bob = fposmod(float(id) * 2.39996323, TAU)` guarantees any 7 consecutive enemies are at least ~0.38 rad (~22°) apart — zero synchronized bobbing.
- **Hit flinch:** Automatically triggered when `flash` rises (no combat hooks), decays smoothly over `0.14 s` (backward pitch recoil + brief squash, scaled down on `brute`/`boss`).
- **Death sink/fade:** `Enemy.play_death()` called from `game.gd` `_cleanup_dead()` immediately hides HP/shield bars and status glyphs, then runs a parallel `0.24 s` (`0.34 s` for boss) sink/tip/squash/alpha-fade tween before `queue_free` (hidden/out-of-tree enemies `queue_free` immediately).
- **Frame-budget efficiency:** Zero per-frame allocations, zero walk tweens; fogged/invisible enemies (`not visible`) skip all animation/bar/material updates; `_emissive_on` guard skips the `_mats` loop when not flashing or frozen.

---

#### Job 3 — Natural walking + speed spread

##### Two root causes found for the excessive fast / medium / slow gap
1. **Cause 1 — Wide base speed spread in `data/rune_mechanics_v1.json`:** `fast` was **2.10** (overriding `enemy.gd` default 1.65) vs `normal` 1.00, `brute` 0.80, `boss` 0.60 — a **3.50×** spread (`fast/boss`) and **2.63×** (`fast/brute`) already at Camp 1.
2. **Cause 2 — Exclusive per-camp speed scaling on `fast` only:** With `waves.per_type_scaling = true`, every other kind had `scaling.speed.camp = 0`, while `fast` alone had `"speed": {"camp": 0.2, "cap": 3.5}` (+20%/camp). By Camp 5–6, `fast` accelerated to **3.50** while `normal` stayed 1.00, `brute` 0.80, and `boss` 0.60 — opening up a **5.83×** gap (`fast/boss`) and **4.38×** (`fast/brute`).

##### Changes made (Godot + Python shared spec)
- **Narrowed kind speed table & scaling** in `data/rune_mechanics_v1.json` (read by both Godot and Python `rules/python/resolver.py` + `enemy_scaling.py` + `sim.py`) and synced `Enemy.DEFAULT_TYPES` in `scripts/enemy.gd`:

| Kind | Old base / camp / cap | Old C1 → C6 | New base / camp / cap | New C1 → C6 | Time in 8-tile tower range (C1) | Time in 8-tile tower range (C6) |
|---|---|---|---:|---:|---:|---:|
| `fast` | `2.10 / +0.20 / 3.5` | `2.10 → 3.50` | **`1.45 / +0.03 / 2.2`** | `1.45 → 1.67` | `3.81 s → 5.52 s` (+44.8%) | `2.29 s → 4.80 s` (+109.9%) |
| `normal` | `1.00 / 0.00 / 2.5` | `1.00 → 1.00` | **`1.00 / 0.00 / 2.2`** | `1.00 → 1.00` | `8.00 s → 8.00 s` (0.0%) | `8.00 s → 8.00 s` (0.0%) |
| `mage` | `0.95 / 0.00 / 2.5` | `0.95 → 0.95` | **`0.95 / 0.00 / 2.2`** | `0.95 → 0.95` | `8.42 s → 8.42 s` (0.0%) | `8.42 s → 8.42 s` (0.0%) |
| `support` | `0.95 / 0.00 / 2.5` | `0.95 → 0.95` | **`0.95 / 0.00 / 2.2`** | `0.95 → 0.95` | `8.42 s → 8.42 s` (0.0%) | `8.42 s → 8.42 s` (0.0%) |
| `shielded` | `0.85 / 0.00 / 2.5` | `0.85 → 0.85` | **`0.88 / 0.00 / 2.2`** | `0.88 → 0.88` | `9.41 s → 9.09 s` (-3.4%) | `9.41 s → 9.09 s` (-3.4%) |
| `brute` | `0.80 / 0.00 / 2.5` | `0.80 → 0.80` | **`0.84 / 0.00 / 2.2`** | `0.84 → 0.84` | `10.00 s → 9.52 s` (-4.8%) | `10.00 s → 9.52 s` (-4.8%) |
| `boss` | `0.60 / 0.00 / 2.5` | `0.60 → 0.60` | **`0.72 / 0.00 / 2.2`** | `0.72 → 0.72` | `13.33 s → 11.11 s` (-16.7%) | `13.33 s → 11.11 s` (-16.7%) |

  Resulting ratios: Camp 1 `fast/boss` `3.50× → 2.01×`, `fast/brute` `2.63× → 1.73×`; Camp 6 `fast/boss` `5.83× → 2.32×`, `fast/brute` `4.38× → 1.99×`. Fast units still feel distinctly nimble without vanishing half a map ahead of the army.

- **Natural walking & group loosening** (`scripts/enemy.gd`, `scripts/enemy_lanes.gd`, `scripts/game.gd`):
  - Deterministic per-enemy speed variance `±4%` (`[0.96, 1.04]`, `boss = 1.0`) via `Enemy.speed_variance_for(id, type)`, applied in `Enemy.setup()` (clamped to `speed_cap`) while keeping `Enemy.scaled_stats()` pure for exact Python parity.
  - Deterministic per-enemy lateral jitter `±0.045` tiles (`boss = 0.0`) via `Enemy.lateral_jitter_for(id, type)` and `EnemyLanes.natural_lateral(e, base)`, clamped to `[-MAX_OFFSET, MAX_OFFSET]` (`0.282`) and used both at rank admission in `game.gd` `_waves()` and during lane selection in `enemy_lanes.gd` `_steer()`.
  - Small safe deterministic longitudinal stagger (`0.0..0.12` tiles) on multi-wide rank spawns in `game.gd` `_waves()`, guarded by `lanes._motion_clear()` so solid cores never overlap at birth.
  - Updated `tests/test_army_ranks.gd` lockstep-only checks (`<= 0.03` spread, identical `8.5` distance) to match the new user-requested natural loosening while keeping every lane, corner, soft-core, and flow invariant intact.
- **Balance effect note:**
  - `tools/balance_model.py` (`tests/artifacts/balance_p2` is not present in this working tree) models wave effective HP demand `ln D - 4 ln n`, which does not change (zero HP/armor/shield/damage edits).
  - Real combat exposure shifts as quantified above: `fast` spends +45% (Camp 1) to +110% (Camp 6) longer in tower range (reducing late-game "unfair fast leak" spikes), while `brute` (-4.8%) and `boss` (-16.7%) cross tower range moderately faster — tightening pressure on heavy waves while keeping overall wave cohesion higher so AoE/chain towers see mixed groups together.
  - Sandbox smoke (`docs/sandbox/user_combo.json`, normal wave) stayed unchanged: 60 kills, 0 leaks, 35.51 real DPS (vs 35.52 baseline).
- **Decision logged** in `docs/DECISIONS.md`.

---

#### Job 4 — Smaller map (opt-in for new runs only)

##### Changes made
- `data/world_v1.json`: Added `"compact_size": 52` while keeping `"size": 64` for old saves and frozen test fixtures.
- `scripts/game.gd`: Added `static var new_runs_compact_world := true` and set `campaign.run.modifiers["compact_world_v1"] = true` for new runs (`loaded == null and new_runs_compact_world`).
- `scripts/world/world_runtime.gd`: When `world_size == 0`, reads `compact_world_v1` from `g.campaign.run.modifiers` to select `cfg.compact_size` (52) vs `cfg.size` (64). Explicit `--world N` CLI sizes and loaded save sizes (`loaded.world.size`) take precedence, so old 64×64 saves regenerate identically at 64×64 and new 52×52 saves regenerate identically at 52×52.
- `tests/run_all.gd`: Added `var fresh_compact_world := false` propagated to `game.new_runs_compact_world` in `fresh_game()` so all frozen test fixtures remain on 64×64.

---

#### Files Changed

- `data/rune_mechanics_v1.json` — narrowed kind speeds, lowered `fast` camp speed scaling (`0.2 → 0.03`), lowered speed caps (`2.5/3.5 → 2.2`).
- `data/world_v1.json` — added `"compact_size": 52` (kept `"size": 64`).
- `docs/DECISIONS.md` — documented 2026-11-26 enemy feel, speed spread, natural walking, and compact 52×52 world decisions.
- `scripts/combat_statuses.gd` — passed `vfx.hit_height(e)` to enemy `vfx.burst()` and `vfx.puff()` calls.
- `scripts/enemy.gd` — synced `DEFAULT_TYPES`, added cached rest-pose GLB AABB metrics, model-fitted `bar_home` and elliptical `contact_shadow`, per-enemy speed variance/lateral jitter/stagger helpers, procedural per-kind walk/idle/hit-flinch/death animations.
- `scripts/enemy_lanes.gd` — added `natural_lateral()`, varied lane choice in `_steer()`, synced `shield_bar` lift in `layout_bars()`.
- `scripts/game.gd` — added `new_runs_compact_world` / `compact_world_v1` modifier, applied natural lateral jitter + safe longitudinal stagger on multi-wide rank spawns, switched `_cleanup_dead()` to `e.play_death()`.
- `scripts/vfx.gd` — added `hit_height()`, updated `hit_point()`, `burst()`, `puff()`, proportional `freeze()` ice shell, and head-relative `mark()` / `focus()` heights.
- `scripts/vfx/status_skin.gd` — rest-pose `st_y0` (`_local_to_model`), glyph anchor `bounds.y + 0.14`.
- `scripts/vfx/vfx_kit.gd` — `Kit.body(kind)` backed by real measured GLB `radius_3d`.
- `scripts/vfx/vfx_monitor.gd` — rest-pose `status_model_bounds(e)`, centered/fitted `_shield(e)`, head-relative stun stars fallback.
- `scripts/world/world_runtime.gd` — opt-in `compact_world_v1` 52×52 world size selection.
- `tests/run_all.gd` — `fresh_compact_world := false` for frozen test fixtures.
- `tests/test_army_ranks.gd` — updated lockstep assertions for natural walking variance.
- `tests/test_enemy_feel.gd` *(new)* — targeted regression suite covering all 4 jobs (130 checks).
- `tests/python/test_enemy_v2.py` — added `test_narrowed_speed_spread_and_camp_scaling`.

---

#### Tests Run (exact pass totals)

##### Godot targeted tests (`flock work/locks/godot.lock timeout 1200 nice -n 10 bash tests/run.sh -- --only <name>`)
| Suite | File result | Runner total | Exit code |
|---|---:|---:|---:|
| `test_enemy_feel.gd` | 130/130 | 131/131 | 0 |
| `test_vfx_sizes.gd` | 691/691 | 692/692 | 0 |
| `test_vfx_status_skin.gd` | 16/16 | 17/17 | 0 |
| `test_vfx_round8.gd` | 1090/1090 | 1091/1091 | 0 |
| `test_vfx_round9.gd` | 183/183 | 184/184 | 0 |
| `test_vfx_round12.gd` | 173/173 | 174/174 | 0 |
| `test_vfx_system.gd` | 79/79 | 80/80 | 0 |
| `test_perf_vfx.gd` | 10/10 | 11/11 | 0 |
| `test_enemy_v2.gd` | 35/35 | 36/36 | 0 |
| `test_enemy_flow.gd` | 34/34 | 35/35 | 0 |
| `test_enemy_lanes.gd` | 40/40 | 41/41 | 0 |
| `test_army_ranks.gd` | 116/116 | 117/117 | 0 |
| `test_enemy_camps.gd` | 244/244 | 245/245 | 0 |
| `test_layout_v2.gd` | 34/34 | 35/35 | 0 |

##### World generator validation (`tests/world/validate_worlds.gd`)
- **52×52, `--layout 2 --spread 1`:** `WORLD_VALIDATION 300/300 seeds ok | avg 146.83 ms max 200.12 ms | path 136..175 | old 20/20 ok`
- **52×52, `--layout 1`:** `WORLD_VALIDATION 300/300 seeds ok | avg 141.92 ms max 234.07 ms | path 136..151 | old 20/20 ok`
- **64×64, `--layout 2 --spread 1`:** `WORLD_VALIDATION 300/300 seeds ok | avg 227.14 ms max 319.36 ms | path 167..204 | old 20/20 ok`

##### Sandbox smoke
- `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json` → `SANDBOX_RESULT_OK`: 71 spawned, 60 killed, 0 leaked, 35.51 real DPS (1846.7 real damage over 52.0 s).

##### Python tests
- `python3 tests/python/test_enemy_v2.py` — **5/5 OK**
- `python3 tests/python/test_phase2_v2_scaling.py` — **5/5 OK**
- `python3 tests/python/test_enemy_support.py` — **9/9 OK**
- `python3 tests/python/test_army_balance.py` — **3/3 OK**
- `python3 tests/python/test_mechanics.py` — **204/204 passed**
- `python3 tests/python/test_crafting_v4.py` — **31/31 OK** (130/130 scenarios, 350/350 synthetic rune deliveries)
- `python3 tests/python/test_vfx_status_atlas.py` — **2/2 OK**

---

#### Anything Left Open / Host Gates
- **Visual / GPU inspection (host gate):** Per task rules, no full GPU/gamescope suite was run. Visual verification of the remade enemy VFX fit (freeze shell, shield bubble, glyph spacing, boss focus/burst heights), procedural walk/idle/flinch/death animation feel, and 52×52 world pacing/camera feel remains for Claude / user live review.
- **Full-campaign balance measurement:** `tests/artifacts/balance_p2` campaign logs were not present in this tree to re-run `tools/balance_model.py` predictions; the narrowed speed table is documented as provisional in `docs/DECISIONS.md` and ready for full-bot balance verification if desired.
- **`docs/CODEMAP.md`:** Not regenerated automatically since only existing files were modified (plus one test file `tests/test_enemy_feel.gd`, which `CODEMAP.md` intentionally omits).

