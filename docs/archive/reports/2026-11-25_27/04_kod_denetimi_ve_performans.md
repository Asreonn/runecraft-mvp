> ARCHIVED 2026-12-11: moved from `docs/reports/2026-11-25_27/04_kod_denetimi_ve_performans.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# 04 — Kod denetimi, GPU fanları, statik pişirme, performans (26–27 Kasım 2026)

Ücretsiz modellerle kod denetimi (hungerg, hy4, nemotron-ultra; deepseek/mimo kota, agy zaman aşımı), GPU fan nedeni
(sınırsız FPS + ultra) ve çözümü, açılıştaki parça yeniden kurma fırtınası, ölü kod temizliği. Statik dünya performans
araştırması 27 Kasım'da Neon'a verildi (`work/world_perf/`, sürüyor).

## Kod denetimi + statik pişirme + voksel inşa animasyonu + GPU fanları (26 Kasım 2026)
Kullanıcı: "beleş modellere kapsamlı kontroller yaptır: daha optimize edilebilir mi, ekstra gereksiz kodlar, eskiden kalma şeyler var mı; oyundaki çoğu şey statik env, onları önceden bake'leyebilir miyiz, belki optimizasyonu artırmak için; bir de kule inşa animasyonu istiyorum, voxel by voxel." + ara mesaj: "optimizasyon konusunda sen ve Neon kapsamlı araştırmalar yapın; çok performans gerektirmeyen bir oyun olmalıydı ama ekran kartımın fanları oyun açıldığında bağırıyor."
- [x] Ücretsiz modellerle kod denetimi (`work/code_audit/`, salt okunur kopya; raporlar `work/code_audit/reports/`): hungerg (sıcak yollar: 25 perf + 5 ölü + 5 artık), hy4 (dünya/statik ortam), nemotron-ultra (UI + oyun kökü, 27 bulgu; raporu yanlışlıkla proje köküne yazmıştı, taşındı). deepseek ve mimo ücretsiz kotası doldu; agy depo geneli taramada 20 dk sınırına takıldı (rapor yok). Claude her bulguyu grep ile doğruladı, yalnız doğruları uyguladı.
- [!] Yeni dünya modelleri (`production/exports/world/v12`, kurulum onayı bekliyor) oyundakilerden ~65× üçgenli; kurulum hattındaki greedy yeniden-mesh (`tools/optimize_meshes.gd`, `work/model_opt/v12` denemesi) sonrası bile ~33× (ör. büyük ağaç 254 → 9.540, çimen plato 92 → 11.344): voksel başına renk oynaması (gürültü/AO) aynı renkli yüzeylerin birleşmesini engelliyor. Bu haliyle kurulursa GPU yükü çok artar. Kurulumdan önce: zemin/karo renk oynaması shader'a (`ground_tiles.gdshader` zaten voksel ölçekli doku veriyor) taşınmalı ya da renkler kurulumda nicemlenmeli; hedef ≤ mevcudun ~2–3 katı.
- [!] Doğrulanmış ama uygulanmamış (oyun kuralı/kapsam): `stun_icd` hiç yazılmıyor (E02 artefakt stun ICD'si Godot + Python'da hiç devreye girmiyor — kural kararı), `minis.icd` hep boş (teşhis aracı), düşman başına malzeme kopyası + can barı başına ayrı mesh/malzeme (CPU tarafı; GPU kazancı küçük), duraklatmada VFX güncellemesinin dt=0 ile sürmesi.
- [x] GPU fanları — neden bulundu: kayıtlı ayarlar `graphics: ultra` + `max_fps: "0"` (sınırsız). 2560×1440'ta ultra kare ≈ 5,7 ms GPU → sınırsızda ~175 fps, kart sürekli %100. Ölçüm aracı `tools/gpu_cost_probe.gd` (ayar başına GPU ms): high 5,2 ms; tam boy SSAO ~1,6 ms, SSIL ~0,6, MSAA 4× ~1,1, güneş gölgesi ~0,7; gölge atlası 8192→4096 fark yok. Düzeltmeler: `scripts/frame_pacing.gd` — varsayılan 60 fps sınırı, "Sınırsız" seçeneği kaldırıldı (eski "0" ayarı 60 okunur), pencere odakta değilken 12 fps; ana menünün canlı 3D arka planı da aynı sınırla açılıyor. High/ultra SSAO yarım boy (görünür fark yok: ortalama piksel farkı 1,6/255; kare süresinin ~%22'si). Not: ölçümün ikinci yarısında makinede Cities: Skylines 2 açıktı (GPU %99), o koşular kirli sayıldı; kararlar temiz ilk koşu + aynı sahne oranlarıyla.
- [x] Statik ortam: büyük dünya zemini zaten parça başına MultiMesh (≈290 çizim çağrısı; GPU'yu yoran geometri değil ekran efektleri). Zemin karoları ve küçük dekor zaten gölge düşürmüyor. Gerçek israf açılıştaydı: kamp/yapı/tezgâh çevresindeki her temizlenen hücre 16×16 parçayı anında baştan kuruyordu → artık kare sonunda parça başına bir kez (`terrain_view._queue_rebuild` / `flush_rebuilds`; açılışta 254 istek → 77 kurulum). Test `test_decor_rebuild_batch` 12/12.
- [x] Kule inşa animasyonu, voksel voksel: `scripts/vfx/voxel_build.gd` modelin yüzey voksellerini çalışma anında çıkarıyor (greedy mesh yüzleri → kafes hücreleri, mesh başına önbellek), 2×2×2 voksellik tuğlalar (tek voksel oyun zoom'unda 2–3 px kalıp kar gibi görünüyordu) yukarıdan düşüp alttan yukarı, katman içinde rastgele sırayla yerine oturuyor; gerçek model her tuğlayı indiği karede gösteriyor (`tower_body.gdshader` build_*; ortak zamanlama `shaders/vfx/voxel_build.gdshaderinc`), inince kısa sıcak parıltı; rün gövde bitince yuvasına iniyor. ~1,45 sn, gerçek zaman, yalnız görüntü (kule ilk andan çalışır). Test `test_voxel_build` 22/22; GPU çekimleri `tests/artifacts/tower_build/v3/`, araç `tools/tower_build_shot.gd`.
- [x] Doğrulanan denetim düzeltmeleri: can barı yerleşimi her karede O(N²) → ekran sütunu kovaları (aynı sonuç; `enemy_lanes` 41/41); ölü kod silindi (`LEGACY_LAYOUTS`, `structures.reset_data`, `fog_view._level_of`, `merchants._stall_yaw` içindeki hiç okunmayan yol taraması, `vfx.DISC_SHADER` + kullanılmayan `impact_disc.gdshader`, `combat.dot_threshold_at`, `combat.TIME_DOTS` kopyası, ulaşılamayan eski `_pierce`, `vfx_monitor._field_t`), kullanılmayan `fps_unlimited` yerel anahtarı, `i18n.meta_name/meta_text` + `_meta_en` yükleyicisi, `hud.C_SPEED_ON/OFF` + `_panel_slide`, kaldırılmış pasif sistemin bozuk Echo aracı (`tools/passive_v2_echo.gd` + `_run.py`), `perf_v2_sandbox_trace.gd` içindeki olmayan `tower.blood_oath` okuması.
- [x] Tam `tests/run.sh`: 28557/28598 → başarısızların nedeni ayrıldı: `vfx_round13` tick sayısı (önceki rozet turunda eklenen 7. vaka) ve `waves` hız beklentisi + `army_waves` doğuş noktası (enemy_feel turunun kasıtlı hız daralması / sıra kademesi, spec 1,45 ile aynı) testleri güncellendi → 126/126, 134/134, 250/250. `meta_run_end` tek başına 21/21 (sıraya bağlı oynaklık). `crafting_v4_130_matrix/F114` (OnKill brood) tek başına da 1291/1292 — bu oturumun değişikliklerinden değil (yalnız ulaşılamayan kod silindi); önceki commitlenmemiş savaş/düşman değişiklikleriyle öldürme zamanlaması kaydı, incelenmeli. Diğer koşular: test_v8 255/255, qol 85/85, i18n 221/221, locale 2374/2374, Python OK. `rendered.sh` çalıştırılmadı (makinede oyun açıktı, GPU %99). Önceki turdan kalan hata: `Enemy.bounds_of/size_of` düşman olmayan düğümde (kale) `kind` okuyup çöküyordu → düzeltildi (`terrain_gpu` 70/70, hata yok).

## Neon — statik dünya performansı + yol/nehir dikişleri (sürüyor)
*(rapor henüz yok: `work/world_perf/CHANGES.md`)*

---
## Ek: Denetim raporları (`work/code_audit/reports/`, İngilizce; Claude yalnız doğrulananları uyguladı)
### hy4
### RuneCraft — world / static-environment audit (hy4)

Scope: `repo/scripts/world/*`, `repo/scripts/world_builder.gd`, `repo/scripts/structures.gd`, `repo/scripts/structure_dressing.gd`, `repo/scripts/camp_dressing.gd`, `repo/scripts/merchants.gd`, `repo/scripts/voxel_snap.gd`, static-environment shaders in `repo/shaders/`. Call sites in `repo/scripts/game.gd` and tests/tools were inspected only to verify reachability.

Method: static reading of the read-only copy plus repo-wide greps. All grep commands below were run from the audit root (`.../work/code_audit`) against `repo/`. Counts are literal hit counts from those commands. No runtime profiling was available, so impact is ranked by counted operations and allocation sites, not measured frame times. No gameplay/rule changes are proposed.

Facts that frame the findings:

- Large world is the default (`repo/scripts/game.gd:63` `world_kind := "large"`); classic (22×14) remains reachable for old saves and probes (`game.gd:246,255,359-361`).
- `data/world_v1.json`: `size 64`, `apron 24` → visibility rect 112×112 = 12,544 cells; `entry.stages` has 6 entries → 6 enemy camps.
- Large-world terrain is already chunked MultiMesh (`terrain_view.gd:2,12`); the waste is in how often chunks are rebuilt and how their buffers are written.

---

#### [perf]

##### P1 — Fog border ring is recomputed for every fogged cell on every chunk rebuild (high)
- `repo/scripts/world/fog_view.gd:244-250` `_ring()` scans 9 + 25 + 49 = 83 neighbour cells in the worst case (no explored cell within 3 rings). It is called at `:267` for each fogged cell and again via `_edge()` at `:286`.
- `fog_view.gd:16` `REBUILDS_PER_FRAME := 4`, `:165-168` performs up to 4 `_rebuild()` calls per frame. Worst case ≈ 256 cells × 83 checks ≈ 21k `is_explored()` calls per chunk, ≈ 85k/frame during reveal bursts. The already-maintained distance field (`:99-136`, `_field`) holds the same information.
- Grep: `grep -n '_ring\|_edge(' repo/scripts/world/fog_view.gd` → 5 hits (2 definitions, 3 call sites).

##### P2 — One temporary `PackedFloat32Array` allocated per fog instance push (high)
- `repo/scripts/world/fog_view.gd:320-326` `_push()` builds a fresh `PackedFloat32Array([...])` literal and `append_array()`s it into the destination. A ring-1/ring-2 fog cell pushes 4 blocks (`:279-282`), an edge cell pushes 2 bubbles per direction (`:304-313`), a reveal pushes 4 blocks (`:84-88`).
- Grep: `grep -n '_push(' repo/scripts/world/fog_view.gd` → 6 hits (5 call sites + definition). With 4 rebuilds/frame this is thousands of short-lived typed arrays per frame. Direct scalar `data.append(...)` calls would remove the allocation entirely.

##### P3 — Contact shadows uploaded with one `set_instance_transform()` call per shadow (medium-high)
- `repo/scripts/world/terrain_view.gd:583-608` `_draw_shadows()` builds `shadows: Array[Transform3D]` and then loops `mmi.multimesh.set_instance_transform(i, shadows[i])`. Geometry uses the batched `mm.buffer = buf` path (`:520-529`) instead.
- Grep: `grep -rn 'set_instance_transform' repo/scripts --include='*.gd'` → 5 hits in 3 files; the terrain hit is `:608`, the other world hit is `world_builder.gd:182` (one-time apron flush). Shadows exist for every non-tiny small prop in a chunk (`:466-468`), so this is an avoidable per-rebuild API-call loop.

##### P4 — Every batch rebuild allocates and resizes a fresh transform buffer (medium)
- `repo/scripts/world/terrain_view.gd:520` `var buf := PackedFloat32Array()`, `:521` `buf.resize(g[1].size()*12)`, filled `:523-528`, uploaded `:529`. This runs once per mesh batch per rebuilt chunk (`:492-532`), on every `process_terrain()` dirty event and on every `clear_decor()` call. A reusable scratch buffer per batch would avoid the allocation.
- Grep: `grep -n 'buf.resize\|mm.buffer' repo/scripts/world/terrain_view.gd` → 2 hits (`:521`, `:529`).

##### P5 — Camp dressing triggers a full 16×16 chunk rebuild per cleared cell (high, boot/restore)
- `repo/scripts/camp_dressing.gd:142-144` clears the 3×3 ring around the gate; `:164-166` clears a 3×3 ring around every placed piece. `VARIANT_LAYOUTS` has 14 pieces per camp (`:56-108`), `LAYOUT` 14 (`:36-51`), `LEGACY_LAYOUT` 8 (`:23-32`).
- Each call lands in `world_builder.gd:235-237` → `terrain_view.gd:393-399`, where `if ready_for_play: _rebuild(chunk)` re-scans all 256 cells of the chunk and rewrites every batch. With 6 camps (data/world_v1.json `entry.stages`) that is 9 + 14×9 = 135 calls per camp → 810 rebuilds at boot (486 for legacy). On staged map transitions `ready_for_play` is false, so the writes are collected but the same work recurs later.
- Grep: `grep -rn 'clear_decor' repo --include='*.gd'` → 9 hits in 6 files; production call sites are `camp_dressing.gd:144,166`, `structure_dressing.gd:84`, `merchants.gd:735`.

##### P6 — Structure dressing amplifies the same rebuild storm (high, boot/restore)
- `repo/scripts/structure_dressing.gd:81-84`: for every cell of a POI footprint, a 3×3 `clear_decor` ring. With `structure_spread_v1` the generator writes a 3×3 `poi.cells` (`world_gen.gd:627` `dims = [3,3]`; `:675` `poi["cells"] = cells`), so 9 × 9 = 81 calls per POI; without the flag footprints are 1×1–2×2 (`data/structures_v1.json` `kinds.*.footprint`) → 9–36 calls. Generator POI count is 6–14 (`world_gen.gd:215-216` `count_min/count_max`).
- Same chain as P5: each cell triggers `terrain_view.gd:399` `_rebuild()`.
- Grep: `grep -n 'clear_decor' repo/scripts/structure_dressing.gd` → 1 hit (`:84`), inside a nested `for c / for dy / for dx`.

##### P7 — Merchant stalls add another 9 rebuilds each (medium)
- `repo/scripts/merchants.gd:733-735` clears a 3×3 ring for every stall; `_stall()` is called for the castle stall (`:42`) and every discovered travelling merchant (`:225-226`).
- Grep: `grep -n 'clear_decor' repo/scripts/merchants.gd` → 1 hit, in a 3×3 loop.

##### P8 — Per-frame cell-height lookup in the scout wisp while it is stationary (low-medium)
- `repo/scripts/world/probe.gd:126-135` `_process()` runs every frame; `:137-140` `_place()` calls `game.cell_level(Vector2i(roundi(pos.x), roundi(pos.y)))` every frame even when `moving()` is false (`:96-97`). The cell only changes while flying. The rotation/pulse work at `:129-134` is animation and is not flagged.
- Grep: `grep -n 'func _process\|_place()\|cell_level' repo/scripts/world/probe.gd` → 5 hits (`:126`, `:128`, `:137`, `:139`, plus `:56` initial call).

##### P9 — Stall orientation scans the whole path and discards the result (medium, setup)
- `repo/scripts/merchants.gd:697-728`: `best_dir` is initialized `:697`, assigned `:706` and `:712`, and never read; only `best_d2` is read at `:711`. The O(path length) loop at `:700-706` therefore does nothing except set `best_d2` used by one castle-only branch. The chosen yaw comes from `facing` at `:719-727`.
- Grep: `grep -n 'best_dir' repo/scripts/merchants.gd` → 3 hits, all assignments, zero reads.

##### P10 — `_covering.keys()` allocates after a comment claiming the opposite (low)
- `repo/scripts/world/fog_view.gd:175` comment: "Avoid allocating a keys array on every idle frame." `:176-177` guards on `not _covering.is_empty()`, then `:181-184` `_expire_covering()` iterates `_covering.keys()` — one array allocation per frame for the ~1 s lifetime of each reveal batch (`:83` `REVEAL_SECONDS + 0.12`, stagger `:82`).
- Grep: `grep -n '_covering' repo/scripts/world/fog_view.gd` → 9 hits; the `.keys()` allocation is `:182`.

---

#### [dead]

##### D1 — `structure_dressing.LEGACY_LAYOUTS` is never read (maintainability, high)
- Defined at `repo/scripts/structure_dressing.gd:21-29` and mentioned only in a comment at `:11`. `layout()` at `:40-44` returns `LAYOUTS` (which is `V2_LAYOUTS`, `:20`) or `SPREAD_LAYOUTS`; neither branch touches `LEGACY_LAYOUTS`.
- Grep: `grep -rn -w LEGACY_LAYOUTS repo` → 2 hits in 1 file (`:11` comment, `:21` definition). No read anywhere.

##### D2 — `structures.reset_data()` has no caller (maintainability)
- `repo/scripts/structures.gd:19-20` clears the static JSON cache.
- Grep: `grep -rn -w reset_data repo` → 2 hits: `:19` definition and `repo/docs/CODEMAP.md:96` (generated API list). No code call.

##### D3 — `visibility.VISIBLE` state is reserved and unused (maintainability)
- `repo/scripts/world/visibility.gd:7-9`: `UNEXPLORED`, `EXPLORED`, `VISIBLE := 2 # reserved, not used yet`. All predicates use `>= EXPLORED` (`:44`, `:56`, `:135`).
- Grep: `grep -rn -w VISIBLE repo` → 3 hits in 2 files: `visibility.gd:3` (comment), `visibility.gd:9` (definition), `docs/CODEMAP.md:151` (generated). No code use.

##### D4 — `fog_view._level_of` is assigned but never read (maintainability)
- `repo/scripts/world/fog_view.gd:25` declares `_level_of: Callable`, `:52` assigns it from the `setup(vis, level_of)` parameter. No read in the file; callers pass a lambda (`world_runtime.gd:61`, `tools/fog_demo.gd:46,187,242`) that is ignored.
- Grep: `grep -n '_level_of' repo/scripts/world/fog_view.gd` → 2 hits, declaration and assignment only.

##### D5 — Invisible "rift" anchor node is dead art scaffolding (maintainability)
- `repo/scripts/world/world_runtime.gd:26,67-69,112-120,140-145`: `_make_rift()` creates a `Node3D` named `CampEntryAnchor` with one empty `Node3D` child, adds it to the tree, positions/visibility-toggles it on every reveal (`:87`) and on wave changes (`game.gd:775,891`). The comment at `:141` says camp props replaced the rift art.
- Grep: `grep -rn -w CampEntryAnchor repo` → 1 hit (`world_runtime.gd:143`); `grep -rn -w _make_rift repo` → 2 hits (`:67`, `:140`), both in the same file.

##### D6 — `terrain_view.set_zoom()` is an empty method called every frame (frame time + maintainability)
- `repo/scripts/world/terrain_view.gd:386-388` `func set_zoom(_ortho_size: float) -> void: pass`. `repo/scripts/world/world_runtime.gd:74-80` calls it unconditionally from the per-frame `process()`. Tests call it too, so removing the body has no runtime effect.
- Grep: `grep -rn 'set_zoom' repo/scripts` → 2 hits (the definition and the single runtime call). `grep -n 'set_zoom' repo/docs/CODEMAP.md` → 1 hit at `:150`, where the generated API list still advertises it.

##### D7 — `world_builder.prop_position()` has no runtime caller (maintainability)
- `repo/scripts/world_builder.gd:51-53` forwards to `GridCoords.prop_position`. Runtime code calls `prop_xform()` instead; only tests call this wrapper.
- Grep: `grep -rn -w prop_position repo --include='*.gd'` → 7 hits in 4 files: `grid_coords.gd:19,33`, `world_builder.gd:51,52`, a comment at `terrain_view.gd:265`, and `tests/test_decor.gd:120,121`. Zero runtime call sites.

##### D8 — `terrain_view._world_side()` is test-only (maintainability)
- `repo/scripts/world/terrain_view.gd:711-715` duplicates side-direction logic that runtime code gets from `terrain_faces.profile()` (`:631`, `:638-641`). Only tests call it.
- Grep: `grep -rn -w _world_side repo --include='*.gd'` → 6 hits in 2 files: `:711` definition and 5 hits in `tests/test_terrain_gpu.gd:91,99,176,182,250`. Zero runtime call sites.

##### D9 — `merchants._stall_yaw.best_dir` local is written and never read (maintainability)
- `repo/scripts/merchants.gd:697` init, `:706` and `:712` assignments; the returned value at `:728` uses `dir`, not `best_dir`.
- Grep: `grep -n 'best_dir' repo/scripts/merchants.gd` → 3 hits, all writes.

##### D10 — `DETAIL_GRASS` fourth field per entry is unused data (maintainability)
- `repo/scripts/world/terrain_view.gd:143-144` each entry is `[id, min_scale, max_scale, count]`. `:179` consumes only `d[0..2]`; the counts (10, 3, 3, 1, 1, 1) are never read — detail counts are recomputed from `pv`/`near_forest` at `:200-210`.
- Grep: `grep -n 'd\[3\]\|DETAIL_GRASS\|scale_of' repo/scripts/world/terrain_view.gd` → 5 hits; no `d[3]` hit.

---

#### [leftover]

##### L1 — `dressing_version < 2` branch returns V2 layouts; the actual legacy layouts are unreachable (medium)
- `repo/scripts/structure_dressing.gd:20` aliases `LAYOUTS := V2_LAYOUTS`; `:40-44` `layout()` returns `LAYOUTS[poi.kind]` for `dressing_version < 2` and `SPREAD_LAYOUTS[poi.kind]` otherwise. The comment at `:11` claims "LEGACY_LAYOUTS keep the old multi-piece dressing", but that constant is never used (see D1). The version flag therefore selects between two V2 compositions, not old vs. new.
- Grep: `grep -n 'LAYOUTS' repo/scripts/structure_dressing.gd` → 8 hits; none reference `LEGACY_LAYOUTS` except the `:11` comment.

##### L2 — Stale `world_runtime.content` comment contradicts current use (low)
- `repo/scripts/world/world_runtime.gd:29` says content is "reserved for merchants / chests / events"; `:151-154` says "Empty until those systems exist". In reality `structures.gd:136-149` writes `_structures` and per-POI state, and `merchants.gd:220,224,816` writes merchant entries into the same dictionary.
- Grep: `grep -rn 'world_rt.content' repo/scripts --include='*.gd'` → 15 hits in `structures.gd`, `merchants.gd`, `structure_dressing.gd`, `meta/meta_rewards.gd` and `save_system.gd`.

##### L3 — Duplicate synchronous/staged terrain setup paths (maintainability)
- `repo/scripts/world/terrain_view.gd:83-99` (`setup`) and `:103-137` (`_populate_staged`) repeat the same tile loop, prop loop, `_detail()`, `take_dirty_chunks("terrain")` and per-chunk `_rebuild()`; only the latter adds budget checks and `await`. Divergence risk: any fix to one path must be mirrored.
- Grep: `grep -n 'take_dirty_chunks("terrain")\|_rebuild(k)' repo/scripts/world/terrain_view.gd` → 6 hits: `:96,98` and `:131,133` (the two duplicated setup paths), plus `:377,383` (incremental path).

##### L4 — Unfinished W4 terrain prototype left in tools (maintainability)
- `repo/tools/w4/terrain_view_culled.gd:2` "TODO W4 PROTOTYPE (isolated, not used by the game)"; `repo/tools/w4/w4_prototype.gd:2` "TODO W4 prototype runner". No result document: `grep -rn 'w4\|culled' repo/docs --include='*.md'` → 0 hits.
- Grep: `grep -rn 'TODO W4' repo/tools/w4` → 2 hits (one per file).

##### L5 — Gate prop ordering is pinned to test internals (low)
- `repo/scripts/camp_dressing.gd:138` `n.add_child(gate)  # child 0: the tests read the first prop's visibility`. Runtime behaviour (prop order in the camp node) is constrained by a test assumption rather than a model contract.
- Grep: `grep -rn 'get_child(0)' repo/tests --include='*.gd'` → 12 hits in 9 files, of which 2 are camp-prop checks (`tests/test_enemy_camps.gd:34,43` read `camps.nodes[...].get_child(0).visible`). Evidence line: `camp_dressing.gd:138`.

---

#### [bake]

##### B1 — Classic world still builds one Node3D/GLB instance per tile and prop (high for classic saves)
- `repo/scripts/world_builder.gd:61-73` creates a separate `GLB.instance()` MeshInstance subtree for every one of the 22×14 = 308 map tiles (`:69-73`), and `:79-88` one per prop, each followed by `VoxelSnap.node()` (`:84`) which recursively walks `find_children("*", "MeshInstance3D")` and merges AABBs (`voxel_snap.gd:31-53`). Only the apron is batched (`:89-94`). The large-world path instead uses chunked MultiMesh (`terrain_view.gd:434-532`).
- Grep: `grep -n 'GLB.instance' repo/scripts/world_builder.gd` → 4 hits (`:70` tiles, `:81` props, `:152` apron prototypes, `:207` castle).
- Reachability: `game.gd:359-361` calls `wb.build(map, self)` for classic; `game.gd:246,255` selects classic for economy probes and v1/v2 saves.

##### B2 — Static apron ring is re-instantiated from every GLB on every map build (medium)
- `repo/scripts/world_builder.gd:90-94` loops all apron tiles/props and calls `_batch()`, which instantiates a GLB prototype and walks its `MeshInstance3D` children per item (`:150-160`), then `_flush_batches()` writes `set_instance_transform` per instance (`:173-186`). Every apron item re-decodes a prototype GLB and walks its `MeshInstance3D` children even though the models come from a fixed finite catalog (`assets/tiles`, `assets/props`) and only transform/mesh-id selection varies per seed. A pre-baked per-model MultiMesh template would avoid the repeated decode and child walks.
- Grep: `grep -n '_batch\|GLB.instance' repo/scripts/world_builder.gd` → 9 hits; `data/world_v1.json` sets `apron: 24` → apron tile count dominates the batched set.

##### B3 — Static tile face certificates and the whole GLB catalog are re-analysed at every process start (medium)
- `repo/scripts/world/terrain_view.gd:645-653` `_prepare_faces()` calls `_warm_catalog()`; `:660-672` walks every file in `res://assets/tiles` and `res://assets/props`, decodes each GLB via `_meshes()`, and computes 4 rotated `Faces.profile()` entries per tile. `terrain_faces.gd:52-104` `info()` walks every triangle, formats string keys at `:83`, and builds quad certificates; `:106-121` `side_range()` re-walks surfaces.
- This is static geometry data, identical for every run and seed; it could be serialized once per asset version and loaded instead of recomputed.
- Grep: `grep -n '_warm_catalog\|DirAccess.get_files_at\|_faces.profile' repo/scripts/world/terrain_view.gd` → 5 hits (`:631`, `:647`, `:660`, `:663`, `:671`; `:660` is the definition, `:663` the directory scan).

##### B4 — Fog mesh and material are recreated on every world attach (low-medium)
- `repo/scripts/world/fog_view.gd:60-68` creates a new `BoxMesh`, a new `ShaderMaterial`, loads/assigns `fog_cubes.gdshader`, and one `MultiMeshInstance3D` per chunk plus the reveal pool — all identical across maps. `terrain_view.gd:21-22` shows the project already uses static shared `SHADOW_MESH`/`SHADOW_MAT` for the same pattern.
- Grep: `grep -n 'BoxMesh.new\|ShaderMaterial.new\|_new_batch' repo/scripts/world/fog_view.gd` → 5 hits (`:60`, `:62`, `:65-68` three batch creations).

##### B5 — Soil skirt mesh/material rebuilt per world (low)
- `repo/scripts/world_builder.gd:218-231` `_add_skirt()` allocates a new `BoxMesh` and `StandardMaterial3D` for a static soil box whose size is the only variable.
- Grep: `grep -n '_add_skirt\|BoxMesh.new\|StandardMaterial3D.new' repo/scripts/world_builder.gd` → 5 hits (`:100`, `:123` call sites, `:222`, `:227` allocations, `:218` definition).

---

#### Top 5

1. **P5/P6/P7 — `clear_decor` rebuild amplification**: 4 production call sites, each nested in 3×3 loops; up to ~810 chunk rebuilds from camps alone at boot. Each rebuild re-scans 256 cells and rewrites all batches. Highest measured-by-count CPU cost on map entry.
2. **P1 — Fog `_ring()` recomputation**: 83 `is_explored()` checks per fogged cell, up to 4 chunks rebuilt per frame; the same data already exists in the distance field.
3. **P2 — `_push()` temporary arrays**: one `PackedFloat32Array` allocation per fog instance, 5 call sites, multiplied by the 4-per-frame rebuild budget.
4. **B1 — Classic world per-tile MeshInstance3D nodes**: 308 tile subtrees + all props with recursive `VoxelSnap.node()` AABB walks, versus the MultiMesh pipeline already present for the apron and large world.
5. **P3/P4 — Per-instance and per-rebuild MultiMesh upload churn**: `set_instance_transform()` per contact shadow plus a fresh `PackedFloat32Array` per batch; both run on every dirty-chunk refresh and can be replaced with one buffered upload.


### hungerg
### RuneCraft runtime hot-path audit

#### Scope and method

- Audited the read-only copy in `./repo`; no file under `./repo` was modified.
- Focus: `scripts/vfx.gd`, `scripts/vfx/*.gd`, `scripts/enemy.gd`, `scripts/enemy_lanes.gd`, `scripts/combat*.gd`, `scripts/minis.gd`, `scripts/tower.gd`, `scripts/body_view.gd`, and the `game.gd` process paths.
- This is a **static, source-verified audit**. No Godot/GPU profiler or test suite was run because those would write artifacts into the read-only copy. Grep counts below are matching source lines, not measured frequencies or timings.
- Whole-repo dead-code checks use `--hidden --no-ignore` and exclude only `.git`.
- Result: **37 findings** — 25 `[perf]`, 5 `[dead]`, 5 `[leftover]`, and 2 `[bake]`.

#### [perf]

##### P01 — Health-bar layout is quadratic to cubic every render frame — Impact: Critical

**Evidence:** `repo/scripts/enemy_lanes.gd:509-541`. For each visible damaged enemy, `layout_bars()` may run `game.enemies.size() + 1` iterations, and each iteration scans every rectangle already in `occupied` (`:528-531`). `repo/ui/hud.gd:551` calls this every render frame, including paused frames.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'for iteration in game\.enemies\.size\(\) \+ 1|for other in occupied' repo/scripts/enemy_lanes.gd` → **2** matching lines. Call site: `rg -n --hidden --no-ignore -g '!.git/**' 'game\.lanes\.layout_bars\(\)' repo/ui/hud.gd` → **1**.

**Impact:** Baseline work is `O(N²)` for `N` visible damaged bars; repeated vertical lifts can approach `O(N³)`. This runs in the HUD rather than the simulation-speed clock, so slowing or pausing the game does not reduce it.

##### P02 — Every due ground field scans all enemies and formats a key before testing overlap — Impact: Critical

**Evidence:** `repo/scripts/combat_fields.gd:139-150`. Each due field calls `cb.alive()`, then loops over the complete filtered enemy array. Line `:146` formats `"%d|%s|%d"` for every enemy before line `:149` checks whether that enemy is even inside the field. `repo/scripts/game.gd:640` invokes `combat.update_fields(dt)` every simulation step; `repo/scripts/combat.gd:306-307` shows that `alive()` itself allocates a filtered array.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'for e in cb\.alive\(\)|var k := "%d\|%s\|%d"|touched\.has\(k\)' repo/scripts/combat_fields.gd` → **3**. Runtime call: `rg -n --hidden --no-ignore -g '!.git/**' 'combat\.update_fields\(dt\)' repo/scripts/game.gd` → **1**.

**Impact:** Cost is `O(due_fields × enemies)` plus one full array allocation and one formatted string per field/enemy pair, even for enemies outside the field. The existing field-membership index already tracks the relevant members.

##### P03 — Field membership is fully reconciled again after per-enemy movement updates — Impact: Critical

**Evidence:** `repo/scripts/combat.gd:1080-1083` calls `membership.moved(...)` for every moving enemy when fields exist. Later, `repo/scripts/combat_fields.gd:124` calls `membership.step()` every simulation step. That step rebuilds `present`/`occupants`, duplicates `cb.fields`, walks every field, and re-syncs members/candidates (`repo/scripts/field_membership.gd:127-151`). `moved()` already performs the actor-specific index update at `:114-125`.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'membership\.moved|membership\.step|for e in cb\.game\.enemies|for f in cb\.fields\.duplicate' repo/scripts/combat.gd repo/scripts/combat_fields.gd repo/scripts/field_membership.gd` → **5**.

**Impact:** The common path pays both incremental membership maintenance and a second full `O(enemies + fields × members)` reconciliation every step, with fresh dictionaries and a duplicated field array.

##### P04 — Tower hot paths repeatedly filter and sort the complete enemy set — Impact: Critical

**Evidence:** `repo/scripts/tower.gd:371-378` implements `in_range()` as `game.combat.alive().filter(...)` followed by a full sort. Hot callers include:

- Meteor selection at `:465-468`, which calls `pick()` before checking whether the attack timer is ready.
- Volcano target selection at `:635-638`, which filters and prioritizes all alive enemies every simulation step while the volcano exists, even between eruptions.
- Trap maintenance at `:520-527`, which scans all alive enemies separately for every live trap every step.
- Volley/nova delivery at `:480-495`, which computes `in_range()` in `_attack_target()` and then computes it again in `_deliver()` for the same attack.

`repo/scripts/game.gd:646-647` calls `t.step(dt)` for every tower every simulation step.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'func in_range|game\.combat\.alive\(\)\.filter|es\.sort_custom|var t = pick\(\)|var front := in_range|var targets := in_range|for trap in traps\.duplicate|for e in game\.combat\.alive\(\)|var near: Array = game\.combat\.alive\(\)' repo/scripts/tower.gd` → **10**.

**Impact:** This creates `O(towers × enemies)` filtering, repeated sorts, and multiple temporary arrays in the simulation loop. Some scans are duplicated within one attack; meteor and volcano scans also run while attacks are not due.

##### P05 — Enemy health bars allocate unique draw resources and rewrite unchanged mesh state every step — Impact: High

**Evidence:** `repo/scripts/enemy.gd:337-387` creates two `MeshInstance3D`, two `QuadMesh`, and two `StandardMaterial3D` per enemy, plus a third of each for shielded enemies. `refresh_visual()` then rewrites `QuadMesh.size` and `center_offset` for HP and shield every simulation step (`:559-572`), even when the fractions have not changed. `repo/scripts/game.gd:635` calls it for every enemy. The same refresh also calls `speed_factor(now)` again at `repo/scripts/enemy.gd:503`, after movement already called it at `repo/scripts/game.gd:632`.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'hp_back = MeshInstance3D\.new|hp_bar = MeshInstance3D\.new|shield_bar = MeshInstance3D\.new|QuadMesh\.new|StandardMaterial3D\.new' repo/scripts/enemy.gd` → **9**. Mesh writes: `rg -n --hidden --no-ignore -g '!.git/**' '(qm|qms)\.(size|center_offset)\.x =' repo/scripts/enemy.gd` → **4**. Duplicate speed calls: `rg -n --hidden --no-ignore -g '!.git/**' 'speed_factor\(now\)' repo/scripts/enemy.gd repo/scripts/game.gd` → **2**.

**Impact:** Large crowds add 2–3 bar draw instances and unique mesh/material resources per actor, then continue mutating those resources every step. The repeated speed calculation scans slows and control-status values twice per enemy per step.

##### P06 — Every enemy duplicates all of its model materials at spawn — Impact: High

**Evidence:** `repo/scripts/enemy.gd:321-330` traverses every model mesh and duplicates every active `BaseMaterial3D` into a per-enemy surface override. This happens after `GLB.instance()`, whose contract at `repo/scripts/glb.gd:1-3,31` is to duplicate the node while sharing meshes/materials.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'for mi in model\.find_children|var mat := \(src as BaseMaterial3D\)\.duplicate|set_surface_override_material' repo/scripts/enemy.gd` → **3**.

**Impact:** Material sharing from the GLB cache is discarded for every actor. A wave with many same-kind enemies creates many material instances and increases memory/material-management cost during spawning.

##### P07 — Active waves, route streams, and intercept wards each rescan all enemies every simulation step — Impact: High

**Evidence:**

- `repo/scripts/combat_geometry.gd:73-109`: each active wave calls `cb.alive()`, scans all enemies, and sorts matches.
- `repo/scripts/combat_routes.gd:250-279`: each route stream scans `cb.game.enemies` and sorts matches.
- `repo/scripts/combat_statuses.gd:976-996`: each intercept ward calls `cb.alive()` and scans all enemies.

All three are reached from `repo/scripts/combat.gd:1269-1272` every simulation step.

**Grep:** Wave: `rg -n --hidden --no-ignore -g '!.git/**' 'for w in cb\.active_waves\.duplicate\(\)|w\.hit_eids\.has\(e\.eid\)' repo/scripts/combat_geometry.gd` → **2**. Stream: `rg -n --hidden --no-ignore -g '!.git/**' 'for s in cb\.route_streams\.duplicate\(\)|s\.visited\.has\(e\.eid\)' repo/scripts/combat_routes.gd` → **2**. Ward: `rg -n --hidden --no-ignore -g '!.git/**' 'for ward in cb\.intercept_wards\.duplicate\(\)|for e in cb\.alive\(\)' repo/scripts/combat_statuses.gd` → **2**.

**Impact:** Concurrent effects produce `O((waves + streams + wards) × enemies)` work and repeated filtered-array allocations in the simulation loop.

##### P08 — Paused VFX still executes the full update and mesh-write graph with `dt = 0` — Impact: High

**Evidence:** `repo/scripts/game.gd:573-574` makes `time_mult()` return zero while paused/lost/travelling. `repo/scripts/vfx.gd:1352-1362` still calls `kit.step(0)`, `_update_movers(0)`, `_update_fx(0)`, and `_draw_links(0)`. `repo/scripts/vfx/vfx_kit.gd:1023-1025` still duplicates and iterates all active animations. Mover updates still append trail points and rebuild ribbons; field shader parameters are still rewritten at `repo/scripts/vfx.gd:1383-1401`.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'kit\.step\(sdt\)|_update_movers\(sdt\)|_update_fx\(sdt\)|_draw_links\(sdt\)|for a in anims\.duplicate' repo/scripts/vfx.gd repo/scripts/vfx/vfx_kit.gd` → **5**. Pause predicate: `rg -n --hidden --no-ignore -g '!.git/**' 'return 0\.0 if paused or wave_state' repo/scripts/game.gd` → **1**.

**Impact:** Pausing freezes visual time but not VFX CPU work, transform writes, shader writes, trail-array churn, or ribbon mesh rebuilds.

##### P09 — `tower_owner()` linearly scans all towers from combat hot paths — Impact: High

**Evidence:** `repo/scripts/combat.gd:219-223` implements `tower_owner(id)` as a full `for t in game.towers` scan. It is called from `ctx_new()` at `:185-188`, `event_power()` at `:1499-1501`, mini speed at `repo/scripts/minis.gd:404-406`, geometry direction at `repo/scripts/combat_geometry.gd:287-297`, status code, support code, and artifact code.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' '\btower_owner\(' repo/scripts repo/tools repo/tests` → **15** matching lines.

**Impact:** Context creation and damage/tick/summon paths perform an `O(towers)` lookup each time, multiplying tower count by event count.

##### P10 — VFX monitoring copies every route stream's visited set every active frame — Impact: High

**Evidence:** `repo/scripts/vfx/vfx_monitor.gd:208-213` builds a new dictionary and calls `stream.visited.duplicate()` for every live route stream. `step()` invokes it at `:124`, before the cosmetics-active check. `repo/scripts/vfx.gd:1356-1357` calls `monitor.step()` every active VFX frame.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'func _sample_stream_visits|stream\.visited\.duplicate|_sample_stream_visits\(\)' repo/scripts/vfx/vfx_monitor.gd` → **4**. Monitor call: `rg -n --hidden --no-ignore -g '!.git/**' 'monitor\.step\(sdt\)' repo/scripts/vfx.gd` → **1**.

**Impact:** This is `O(total visited stream/enemy pairs)` copying per frame, even though gameplay only changes those sets at discrete route contacts.

##### P11 — Status kinds are rebuilt, allocated, and sorted for every enemy every active frame — Impact: High

**Evidence:** `repo/scripts/vfx/vfx_monitor.gd:75-91` allocates a dictionary, filtered array, and sorted list on every `kinds_of()` call. Line `:151` calls it for each visible enemy to detect changes; `_statuses()` calls it again at `:249` on status ticks or changes.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'func kinds_of|var out: Dictionary|out\.keys\(\)\.filter|list\.sort_custom|kinds_of\(e, now\)' repo/scripts/vfx/vfx_monitor.gd` → **6**.

**Impact:** Status-set discovery is polling-heavy: every visible enemy pays dictionary/array allocation and sorting each frame, with a second computation when a change is detected outside the periodic tick.

##### P12 — Status skin rewrites invariant uniforms per mesh and pulse uniforms per mesh per frame — Impact: High

**Evidence:** `repo/scripts/vfx/status_skin.gd:102-112` recomputes the parent transform chain and writes six per-mesh uniforms on every `skin.apply()`; mode/colors/height/rest-Y/seed are invariant during ordinary status aging. `repo/scripts/vfx/vfx_monitor.gd:339` calls this on the status refresh path. Separately, `status_skin.step()` at `:273-296` writes `st_pulse`, `st_tick`, and `st_tick_mode` for every mesh of every pulsing enemy every frame. `repo/scripts/vfx/vfx_monitor.gd:123` calls `skin.step()` every monitor frame.

**Grep:** Invariant uniforms: `rg -n --hidden --no-ignore -g '!.git/**' 'set_instance_shader_parameter\("st_(mode|a|b|h|y0|seed)"' repo/scripts/vfx/status_skin.gd` → **6**. Pulse path: `rg -n --hidden --no-ignore -g '!.git/**' 'for id in _pulse\.keys|set_instance_shader_parameter\("st_(pulse|tick|tick_mode)"' repo/scripts/vfx/status_skin.gd` → **6**.

**Impact:** DoT-heavy crowds cause repeated per-mesh shader writes; the pulse path runs every frame for the full 0.28-second pulse window.

##### P13 — The delayed-event queue is fully scanned and split into two new arrays every simulation step — Impact: Medium-High

**Evidence:** `repo/scripts/combat.gd:1263-1287`. Whenever `scheduled` is nonempty, `step_scheduled()` allocates `due` and `keep`, scans the entire queue, assigns `scheduled = keep`, and only then executes due callbacks. `repo/scripts/game.gd:641` calls this every simulation step.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'func step_scheduled|var due: Array|var keep: Array|for s in scheduled|scheduled = keep' repo/scripts/combat.gd` → **5**.

**Impact:** A continuous stream of meteors, volleys, rings, replays, or body delays keeps the queue nonempty, causing `O(queued events)` scanning plus two array allocations every step even when nothing is due.

##### P14 — VFX tower/status reconciliation scans global dictionaries inside per-entity loops — Impact: Medium

**Evidence:** `repo/scripts/vfx/vfx_monitor.gd:341-344` scans all `_loops` for each enemy processed by `_statuses()`. `repo/scripts/vfx/vfx_monitor.gd:580-585` scans all global `_traps` once per tower, including towers with no traps.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'for key in _loops\.keys|for id in _traps\.keys' repo/scripts/vfx/vfx_monitor.gd` → **5**.

**Impact:** The hot inner loops make reconciliation `O(enemies × active loops + towers × trap records)` instead of indexing records by their owner.

##### P15 — PackFX iterates inactive pooled clocks forever and rescans cached subtrees on reuse — Impact: Medium

**Evidence:** `repo/scripts/vfx/vfx_packfx.gd:194-214` iterates every `_clocks` entry each frame, including entries parked by `_park()` at `:365-371`; inactive clocks are skipped only after the dictionary iteration. `_prepare()` already caches `clock.particles` and `clock.players` at `:309-316`, but `_restart()` and `_park()` ignore those caches and perform four recursive `find_children()` scans at `:352-371`.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'for id in _clocks\.keys|if not clock.active|for p in n\.find_children|for player in n\.find_children|for ap in n\.find_children' repo/scripts/vfx/vfx_packfx.gd` → **6**.

**Impact:** The clock dictionary grows with pooled instances and is walked every frame regardless of activity; every effect reuse also pays redundant subtree discovery.

##### P16 — Each damage application formats counter keys and appends a fresh DPS array — Impact: Medium-High

**Evidence:** `repo/scripts/combat.gd:818,827-828` formats three counter-key strings on every `deal()`. `deal()` calls `game.record_damage()` at `:837,854,878`; `repo/scripts/game.gd:1127-1133` appends a new `[now, amount]` array and prunes with `pop_front()`.

**Grep:** Counter formatting: `rg -n --hidden --no-ignore -g '!.git/**' 'count\("src\.%s\.%d"|count\("dmg\." \+ element|count\("tower\.%d"' repo/scripts/combat.gd` → **3**. Damage-log calls: `rg -n --hidden --no-ignore -g '!.git/**' 'record_damage\(' repo/scripts/combat.gd repo/scripts/game.gd` → **4**. Log writes/pruning: `rg -n --hidden --no-ignore -g '!.git/**' 'lst\.append\(\[now, amount\]\)|lst\.pop_front\(\)' repo/scripts/game.gd` → **3**.

**Impact:** Hits, ticks, shield damage, and area members repeatedly allocate strings and two-element arrays in the damage hot path; `pop_front()` also shifts remaining log entries.

##### P17 — Status ticking allocates key snapshots and replacement stack arrays per enemy per step — Impact: Medium

**Evidence:** `repo/scripts/combat_statuses.gd:480` iterates `e.st.keys()`, allocating a key array for every enemy every simulation step. `repo/scripts/combat.gd:1085` does the same again during movement. For every DoT, `repo/scripts/combat_statuses.gd:512-525` allocates `kept` and `kept_m` arrays and rebuilds the stack timers even when no stack expired.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'for key in e\.st\.keys|var kept: Array|var kept_m: Array' repo/scripts/combat_statuses.gd repo/scripts/combat.gd` → **5**.

**Impact:** This creates at least two status-key arrays per moving enemy per step, plus two more arrays per active DoT, causing sustained GC/allocator pressure in status-heavy waves.

##### P18 — The game loop duplicates and sorts all enemies, then duplicates them again for cleanup — Impact: Medium

**Evidence:** `repo/scripts/game.gd:624-625` duplicates and sorts `enemies` in every `_sim_step()`. At game speeds above 3×, `_process()` may run multiple simulation steps per render frame (`:598-602`). `repo/scripts/game.gd:653-657` duplicates and scans all enemies again once per render frame for cleanup, even when none died.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'var movers := enemies\.duplicate|movers\.sort_custom|for e in enemies\.duplicate' repo/scripts/game.gd` → **3**.

**Impact:** Every real frame allocates at least one full enemy snapshot; every simulation substep allocates and sorts another. High speed multiplies the sorting/allocation cost.

##### P19 — Indicator updates repeat hover picking and rebuild/serialize unchanged overlay data every frame — Impact: Medium

**Evidence:** `repo/scripts/game.gd:1514` calls `tower_under()` in `_update_indicators()`, and `_update_ghost()` calls it again at `:1197` later in the same frame. While a body is previewed, `:1536-1538` loops all towers and allocates a temporary array for `hash([sig, t.cell, t.range_tiles()])` every frame. Overlay calls at `:1526,1529,1560,1573,1582` omit signatures; `repo/scripts/grid_overlay.gd:32,72` therefore calls `var_to_str(cells/circles)` every frame even when the mesh key is unchanged.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'hovered_tower = tower_under|var target = tower_under|sig = hash\(\[sig|var_to_str\(cells\)|var_to_str\(circles\)' repo/scripts/game.gd repo/scripts/grid_overlay.gd` → **6**.

**Impact:** Cursor interaction over the world performs duplicate tower projection/picking, per-tower temporary arrays, and overlay serialization every render frame despite mostly static tower/range data.

##### P20 — Ribbon meshes are cleared and rebuilt on frames with no ribbon geometry — Impact: Medium

**Evidence:** `repo/scripts/vfx.gd:1362` calls `_draw_links()` whenever VFX is busy, including when only fields/status animations are active. `_draw_links()` unconditionally clears `link_mesh` and `_rb` at `:1639-1641`; `_flush_ribbons()` unconditionally clears `ribbon_mesh` at `:1717-1731`, even when `movers` and `links` are empty.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'func _draw_links|link_mesh\.clear_surfaces|_rb\.clear|func _flush_ribbons|ribbon_mesh\.clear_surfaces|_draw_links\(sdt\)' repo/scripts/vfx.gd` → **7**.

**Impact:** Status/field-only VFX frames still perform mesh clear/rebuild bookkeeping with no geometry to submit.

##### P21 — Mini stepping duplicates the unit list and builds a new beetle array per hive per step — Impact: Medium

**Evidence:** `repo/scripts/minis.gd:153` iterates `list.duplicate()` every simulation step. For every hive/helper, `:205` constructs `[m] + m.get("children", []).duplicate()` every step. Additional list duplicates occur in owner cleanup/reset at `:364,392`, but the hot allocations are `:153` and `:205`.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'for m in list\.duplicate|for bug in \[m\] \+ m\.get\("children", \[\]\)\.duplicate' repo/scripts/minis.gd` → **4**.

**Impact:** Summon-heavy load allocates a full unit snapshot plus one concatenated array per hive every simulation step.

##### P22 — Tower/body presentation performs node discovery and config lookup every frame — Impact: Medium

**Evidence:** `repo/scripts/tower.gd:361` calls `orbit.get_children()` every render frame although orbit children change only when the rune changes. `BodyView.step()` runs for every body tower from `repo/scripts/tower.gd:352-353`; it re-reads `Bodies.def(bid)` and the fallback idle array at `repo/scripts/body_view.gd:165-167`, calls `get_node_or_null("Idle")` at `:168`, and while a pulse is active recursively scans all meshes and writes `pulse` at `:172-177`.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'for ch in orbit\.get_children|Bodies\.def\(bid\)|IDLE\.get\(bid|get_node_or_null\("Idle"\)|for mi: MeshInstance3D in view\.find_children' repo/scripts/tower.gd repo/scripts/body_view.gd` → **7**.

**Impact:** Every tower allocates a child array each frame; firing towers additionally repeat subtree scans and per-mesh shader writes throughout the pulse decay.

##### P23 — Palette cache lookup still formats a new string key on every call — Impact: Medium

**Evidence:** `repo/scripts/vfx/vfx_styles.gd:29-32` constructs `el + "|" + key` before checking `_colors`. A direct per-frame caller is `repo/scripts/vfx/vfx_monitor.gd:554`, which resolves `Styles.color(el, "core")` for every rune tower every monitor frame, even when no charge/nova/trap event needs the color.

**Grep:** Cache-key construction: `rg -n --hidden --no-ignore -g '!.git/**' 'func color|var ck := el \+ "\|" \+ key' repo/scripts/vfx/vfx_styles.gd` → **2**. Per-frame tower call: `rg -n --hidden --no-ignore -g '!.git/**' 'var glow: Color = Styles\.color\(el, "core"\)' repo/scripts/vfx/vfx_monitor.gd` → **1**.

**Impact:** The Color cache avoids material work but not string allocation; VFX ribbons, statuses, and tower monitoring call it repeatedly.

##### P24 — Every damage-number flush creates and frees a new `Label3D` — Impact: Medium

**Evidence:** `repo/scripts/vfx.gd:1324-1340` constructs a new `Label3D`, configures it, adds it to the scene, and stores it in `floaters`. `repo/scripts/vfx.gd:1364-1371` flushes accumulated numbers roughly four times per second per damaged enemy; `:1380-1382` later queues each label for deletion.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'Label3D\.new\(\)|func float_text|float_text\(n\.e\.global_position' repo/scripts/vfx.gd` → **3**. Free: `rg -n --hidden --no-ignore -g '!.git/**' 'l\.queue_free\(\)' repo/scripts/vfx.gd` → **1**.

**Impact:** Damage-heavy combat repeatedly creates/destroys scene nodes and label resources instead of reusing a bounded pool.

##### P25 — Projectile movers allocate snapshots and repeatedly slice/pop their trail arrays — Impact: Medium

**Evidence:** `repo/scripts/vfx.gd:1434` iterates `movers.duplicate()` every frame. Each mover appends to `m.trail` at `:1464`, prunes with `pop_front()` at `:1466`, and may allocate a new sliced array plus `push_front()` at `:1472-1474`.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'for m in movers\.duplicate|m\.trail\.append\(p\)|m\.trail\.pop_front|m\.trail = m\.trail\.slice' repo/scripts/vfx.gd` → **4**.

**Impact:** Every active projectile creates snapshot/trail allocation churn each frame; trail trimming can shift or copy the retained points.

#### [dead]

##### D01 — `DISC_SHADER` has no reader — Impact: Low

**Evidence:** `repo/scripts/vfx.gd:34` only preloads `shaders/impact_disc.gdshader`; the symbol is never used.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' '\bDISC_SHADER\b' repo` → **1**, the declaration only.

##### D02 — `dot_threshold_at()` has no caller — Impact: Low

**Evidence:** `repo/scripts/combat.gd:984-985` defines a helper that only returns `max_st`; no runtime, test, or tool calls it.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' '\bdot_threshold_at\b' repo` → **1**, the definition only.

##### D03 — The old `_pierce()` implementation is unreachable — Impact: Medium

**Evidence:** `repo/scripts/combat_propagators.gd:204-221` contains a complete Pierce implementation with no callers. The live dispatcher at `repo/scripts/combat_propagators.gd:67-68` calls `CombatGeometry.pierce_v4()` instead.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' '\b_pierce\b' repo` → **1**, the definition only.

##### D04 — `_field_t` is never incremented, reset, or read — Impact: Low

**Evidence:** `repo/scripts/vfx/vfx_monitor.gd:29` declares the timer; there are no other occurrences.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' '\b_field_t\b' repo` → **1**, the declaration only.

##### D05 — `unused_roll` is a dead local binding — Impact: Low

**Evidence:** `repo/scripts/vfx.gd:341` assigns `randf()` to `unused_roll`, which is never read. The `randf()` call itself is intentionally retained for seeded replay compatibility (`:336-340`); only the local binding is dead.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' '\bunused_roll\b' repo` → **1**, the assignment only.

#### [leftover]

##### L01 — The stun ICD check reads a dictionary that is never written — Impact: Medium

**Evidence:** `repo/scripts/enemy.gd:105` creates `stun_icd`. `repo/scripts/artifact_effects.gd:129` and `repo/rules/python/artifacts.py:133` check it before accepting an E02 stun graft, but no code writes an entry in either runtime. The Godot check therefore always reads the default `-1.0`; the Python check always reads `-1`.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' '\bstun_icd\b' repo` → **5**. Writes: `rg -n --hidden --no-ignore -g '!.git/**' 'stun_icd\s*\[|stun_icd\s*=' repo` → **0**.

##### L02 — Mini cooldown diagnostics and validation still depend on an always-empty `minis.icd` — Impact: Medium

**Evidence:** `repo/scripts/minis.gd:19` says vNext never writes the cooldown; the only runtime operation is `icd.clear()` at `:394`. Nevertheless, `repo/tools/meteor_graft_trace_combat.gd:14,21` records `icd_until` and can classify a miss as `"icd"`, while `repo/scripts/dev/vnext_validation.gd:154` tests `icd.blocked_mini`. No runtime writer for either exists.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'minis\.icd|\bicd\.clear\(\)|icd\.blocked_mini' repo` → **9**. Writers/counter producer: `rg -n --hidden --no-ignore -g '!.git/**' 'minis\.icd\s*\[|count\("icd\.blocked_mini"|stats\["icd\.blocked_mini"\]\s*=' repo` → **0**.

##### L03 — The active Echo v2 probe calls three removed `Towers` APIs — Impact: Medium

**Evidence:** `repo/tools/passive_v2_echo.gd:108-115` calls `Towers.value`, `Towers.has_effect`, and `Towers.effective`. None exists in `repo/scripts/towers.gd`; its header at `:3-5` states the passive system was removed. The probe is still launched by `repo/tools/passive_v2_echo_run.py:27-29`.

**Grep:** Calls: `rg -n --hidden --no-ignore -g '!.git/**' 'Towers\.(value|effective|has_effect)\b' repo/tools/passive_v2_echo.gd` → **3**. Definitions in `towers.gd`: `rg -n --hidden --no-ignore -g '!.git/**' '^func (value|effective|has_effect)\b|^static func (value|effective|has_effect)\b' repo/scripts/towers.gd` → **0**. Runner reference: `rg -n --hidden --no-ignore -g '!.git/**' 'passive_v2_echo\.gd' repo/tools/passive_v2_echo_run.py` → **2**.

##### L04 — The perf trace reads a removed live `tower.blood_oath` property — Impact: Medium

**Evidence:** `repo/tools/perf_v2_sandbox_trace.gd:53` reads `tower.blood_oath` while serializing live tower state. `repo/scripts/tower.gd` has no such member; only legacy save dictionaries still use the key in `save_system.gd`.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'tower\.blood_oath' repo` → **1**. Live member definitions: `rg -n --hidden --no-ignore -g '!.git/**' '^var blood_oath\b|^func blood_oath\b' repo/scripts/tower.gd` → **0**.

##### L05 — `combat.gd` retains an unread duplicate `TIME_DOTS` constant — Impact: Low

**Evidence:** `repo/scripts/combat.gd:29` defines `TIME_DOTS`, but the only Godot read is the separate active constant in `repo/scripts/combat_statuses.gd:11,497`. Python has its own twin, so the `combat.gd` copy has no reader.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' '\bTIME_DOTS\b' repo` → **6**. Restricting to `combat.gd`: `rg -n --hidden --no-ignore -g '!.git/**' '\bTIME_DOTS\b' repo/scripts/combat.gd` → **1**, the declaration only.

#### [bake]

##### B01 — The mechanics-derived enemy type table is rebuilt twice per spawn — Impact: Medium

**Evidence:** `repo/scripts/enemy.gd:47-58` deep-duplicates `DEFAULT_TYPES` and merges the mechanics table on every `get_types(spec)` call. `setup()` calls it at `:271` for the spawned kind and again at `:278` for the normal-HP ratio. `repo/scripts/game.gd:1059` passes the nonempty game spec on every spawn.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'get_types\(spec\)' repo/scripts/enemy.gd` → **3**. Deep duplicate: `rg -n --hidden --no-ignore -g '!.git/**' 'DEFAULT_TYPES\.duplicate\(true\)' repo/scripts/enemy.gd` → **1**. Spawn call: `rg -n --hidden --no-ignore -g '!.git/**' 'e\.setup\(next_eid' repo/scripts/game.gd` → **1**.

**Impact:** Static type data is reconstructed twice for every actor instead of once per spec/revision.

##### B02 — Targetless combat events re-project against the entire baked route — Impact: Medium

**Evidence:** `repo/scripts/combat_routes.gd:21-48` calls `curve.get_baked_points()` and scans every route segment whenever `capture()` lacks both a target and an existing route anchor. `repo/scripts/combat.gd:368` calls `capture()` at the start of every `run_event()`, so targetless events take the full projection path.

**Grep:** `rg -n --hidden --no-ignore -g '!.git/**' 'CombatRoutes\.capture|get_baked_points\(\)|for i in range\(1, points\.size\(\)\)' repo/scripts/combat.gd repo/scripts/combat_routes.gd` → **4**.

**Impact:** Static route geometry is copied and linearly projected for each targetless event instead of using cached segments or a route-distance index.

#### Top 5

1. **P01 — Health-bar layout:** `O(N²)` to `O(N³)` work every HUD frame.
2. **P02 — Ground-field ticks:** full enemy scan and formatted key per due field/enemy pair.
3. **P03 — Field membership:** incremental movement updates followed by a second full reconciliation every step.
4. **P04 — Tower targeting/maintenance:** repeated full-enemy filtering/sorting, including scans while attacks are not due.
5. **P05 — Enemy health bars:** 2–3 unique draw resources per enemy plus unchanged mesh rewrites and duplicate speed scans every step.


### nemotron
### RuneCraft Code Audit Report

**Area:** UI + game root (`ui/**`, `scripts/game.gd`, `scripts/hud*.gd`, `scripts/save_system.gd`, `scripts/world/campaign.gd`, `scripts/meta/**`, `scripts/locale`)
**Categories:** [dead], [leftover], [perf], [bake]
**Total Findings:** 27

---

#### [dead] Dead Code — Unused Functions, Variables, Constants, Files

##### 1. `meta_en.json` locale file and `_meta_en` loading in `i18n.gd` — entirely unused
**Files:** `scripts/locale/meta_en.json`, `ui/i18n.gd:7,33-40`
**Evidence:** `meta_en.json` contains 351 keys for Grace/Spec tree nodes (v1/v2). `i18n.gd` loads it in `_ensure_meta_en()` for `meta_name()`/`meta_text()`. **However**, current v3 trees (`ui/meta_trees_view.gd`, `ui/meta_menu.gd`) use `T.t("st3_...")` keys from the `ui` section of `en.json`/`tr.json` and `tree_text.gd` for descriptions — they never call `meta_name()`/`meta_text()`. Only the archived `production/archive/skill_trees_v1_v2/` code uses them. The file (351 keys) and loading logic are dead weight.
**Grep proof:**
```bash
$ grep -r "meta_name\|meta_text" ui/meta_trees_view.gd ui/meta_menu.gd
### (no matches)
$ grep -r "meta_en" scripts/
### (no matches outside i18n.gd)
```

##### 2. `meta_name()` and `meta_text()` functions in `ui/i18n.gd:43-56` — never called by live code
**Evidence:** Only referenced in archived v1/v2 skill tree code (`production/archive/skill_trees_v1_v2/`). Live v3 trees use `TT.filter_text()` from `scripts/meta/tree_text.gd` and `T.t("st3_...")` keys.

##### 3. `passive_pack_serial` variable in `scripts/game.gd:125` — save-compat only, never read in gameplay
**Evidence:** Written to saves (`save_system.gd:55`), restored (`save_system.gd:515`), reset on new map (`game.gd:825`). **Zero reads** in live gameplay logic. Only the save migration touches it.
**Grep proof:**
```bash
$ grep -n "passive_pack_serial" scripts/game.gd
125: var passive_pack_serial := 0
825:   passive_pack_serial = 0
### No other references in game.gd
```

##### 4. `base_tower_serial` variable in `scripts/game.gd:126` — updated but result never used
**Evidence:** Updated at `game.gd:1325` (`base_tower_serial = maxi(base_tower_serial, next_tid)`), reset at `game.gd:1924`, saved/restored. **The computed maximum is never read** by any gameplay system.
**Grep proof:**
```bash
$ grep -n "base_tower_serial" scripts/game.gd
126: var base_tower_serial := 0
825:   passive_pack_serial = 0  # (typo in comment, actually resets base_tower_serial too)
1325:  base_tower_serial = maxi(base_tower_serial, next_tid)
1924:  base_tower_serial = 0
### No reads of base_tower_serial value
```

##### 5. `armory_unlocked["passive"]` dictionary key — save-compat only, never used in live gameplay
**Files:** `scripts/game.gd:48,1968-1969,1988`, `scripts/save_system.gd:53,736`
**Evidence:** Initialized with `"passive": 99` default, saved/restored, `unlock_slots()` accepts `"passive"` bag but **`armory_limit()` only queries `"tower"` kind** (`game.gd:1988`). The passive unlock count is never consulted for capacity checks.

##### 6. `is_passive()` and `passive_ok()` in `scripts/towers.gd:53,58` — kept only for save validation
**Evidence:** Header comment: "the tower passive system is removed from live play. `is_passive` / `passive_ok` remain ONLY so pre-v12 saves validate". Called only from `save_system.gd` (10×), `merchants.gd` (save migration), `structures.gd` (save validation) — **zero calls from live gameplay**.

##### 7. `C_SPEED_ON` / `C_SPEED_OFF` constants in `ui/hud.gd:542-543` — declared, never used
**Grep proof:**
```bash
$ grep -r "C_SPEED_ON\|C_SPEED_OFF" --include="*.gd" .
ui/hud.gd:542: const C_SPEED_ON := Color("#8A6420")
ui/hud.gd:543: const C_SPEED_OFF := Color("#1E1D24")
### No other references
```

##### 8. `_panel_slide` variable in `ui/hud.gd:58` — declared, never used
**Grep proof:** Only declaration at line 58. No reads/writes anywhere.

##### 9. `panel_handle` variable in `ui/hud.gd:54` — intentionally kept as `null` (obsolete)
**Evidence:** Tests verify absence: `test_v8.gd:28` "obsolete collapse handle absent", `test_qol.gd:127` "collapse handle is removed". Variable declared but never assigned; exists only to satisfy test null-checks.

##### 10. `rune_shop_scroll` variable in `ui/hud.gd:57` — intentionally kept as `null` (obsolete)
**Evidence:** Tests verify absence: `run_ui.gd:255` "Craft and merchant use no scroll containers", `test_qol.gd:127`. Variable declared but never assigned.

---

#### [leftover] Leftover Code Paths for Removed Features / Commented-Out Blocks / Duplicate Implementations

##### 11. VN3-2b passive system leftovers — pervasive save-compat code in live paths
**Files:** `scripts/game.gd` (125, 126, 115, 1964, 1982, 2170, 2240), `scripts/save_system.gd` (36, 55, 81, 124, 127, 130, 135, 185, 191, 192, 253, 505, 515, 516, 519, 615, 654), `scripts/towers.gd` (3, 47, 53, 58, 85), `scripts/merchants.gd` (77, 805, 888, 908), `scripts/structures.gd` (92, 384, 409, 422, 428, 454, 819), `scripts/packs.gd` (3, 21, 26, 37), `scripts/rune_store.gd` (121, 153, 653), `ui/hud.gd` (103), `ui/hud_refresh.gd` (116), `ui/hud_towers.gd` (3), `ui/structure_decision.gd` (559), `ui/merchant_skin.gd` (24), `ui/dev_lab.gd` (223, 433, 547), `ui/pack_stage.gd` (387, 388)
**Evidence:** 65+ comment markers (`## VN3-2b`, `# VN3-2b`) document removed passive system. Live code still carries: passive serial counters, armory unlocked passive key, `is_passive`/`passive_ok` validators, migration logic running **on every load** (`save_system.gd:614-619`), passive reward handling in structures/merchants/packs. This is not dead code (saves need it) but it pollutes live paths — migration runs on **every load**, not just pre-v12.

##### 12. `tower_ring.gd` referenced as removed but no file exists
**Files:** `ui/hud.gd:103`, `ui/hud_refresh.gd:116`
**Evidence:** Comments: "the selected tower's world strip (tower_ring.gd, passive slots only) was removed with the passive system". `glob **/tower_ring.gd` returns no files. Pure documentation leftover.

##### 13. Duplicate `buy_base_tower` / `buy_base_tower_reason` kept for bot compat
**Files:** `scripts/game.gd:1289-1294`
**Evidence:** Comment: "Compatibility for bots/tools written against the class shelf... Never produces a legacy class item." Two wrapper functions delegate to `buy_body()` with legacy class map. Only used by external tools/bots — not by player-facing gameplay.

##### 14. `equip_passive` / `remove_passive` stubs in `rune_store.gd:653` — removed with passive system
**Evidence:** Comment: "`equip_passive` / `remove_passive` were removed with the passive system (no sockets other than the rune)". Functions don't exist; only comment remains.

##### 15. `passive_pack_cost` / `buy_passive_pack` removed — comment-only stubs
**Files:** `scripts/game.gd:2170-2171`
**Evidence:** Comment: "`passive_pack_cost` / `buy_passive_pack` were removed with the passive pack kinds". No function bodies.

##### 16. Legacy class tower path in `towers.gd` — validated but not produced
**Files:** `scripts/towers.gd:3, 93, 103`
**Evidence:** `is_passive`/`passive_ok` remain for save validation; `same_item()` compares legacy class items. Live gameplay only produces v2 bodies.

---

#### [perf] Per-Frame Waste — Allocations, O(n²), Redundant Work in Hot Loops

##### 17. `game.remaining()` called every frame from HUD — iterates all enemies
**Files:** `scripts/game.gd:1017-1022`, `ui/hud.gd:599`
**Evidence:** `_update_live()` (every frame) calls `game.remaining()` which loops `for e in enemies` (line 1019). Comment admits: "no filtered copy (the HUD reads this every frame)". With 50+ enemies, this is 50 iterations × 60 FPS = 3000 loop iterations/sec just for a counter.
**Code:**
```gdscript
### game.gd:1017
func remaining() -> int:
    var n := to_spawn.size()
    for e in enemies:  # <-- every frame
        if e.alive and not e.leaked: n += 1
    return n
```

##### 18. `layout_bars()` in `enemy_lanes.gd` called every frame — O(n²) nested loops
**Files:** `scripts/enemy_lanes.gd:509-541`, `ui/hud.gd:551`
**Evidence:** `hud._process()` calls `game.lanes.layout_bars()` every frame. `layout_bars()` iterates all enemies (line 511), and for each visible enemy runs an inner loop `for iteration in game.enemies.size() + 1` with another loop over `occupied` (lines 528-534). **O(n²) per frame** for HP bar screen-position deconfliction.
**Code:**
```gdscript
### enemy_lanes.gd:528
for iteration in game.enemies.size() + 1:  # outer: enemy count
    for other in occupied:                # inner: up to enemy count
        if rect.intersects(other): ...
```

##### 19. `camp_inspector.refresh()` called every frame regardless of selection
**Files:** `ui/hud.gd:645`, `ui/camp_inspector.gd:79-116`
**Evidence:** `_update_live()` calls `camp_inspector.refresh()` every frame. The function early-returns if nothing selected (line 101-106) but still computes visibility, checks `Selection.selectable()`, accesses `game.camps.camps`, and modifies `tower_card` anchors every frame.

##### 20. `_update_indicators()` rebuilds coverage hash every frame when body preview active
**Files:** `scripts/game.gd:1508-1588`
**Evidence:** Called every frame from `_process()` (line 586). When `has_body and over_world` (placing a tower body), computes `sig = hash([sig, t.cell, t.range_tiles()])` for **every tower** (lines 1538-1541) and rebuilds `cover` dictionary with `range_cells()` for each tower (lines 1544-1546) — **even when Shift is not held** (`show_all` false). The `cover_ov.clear()` at line 1552 discards the result.

##### 21. `range_cells()` allocates new Array every call — used heavily in indicators
**Files:** `scripts/game.gd:496-505`, `scripts/game.gd:1545, 1548, 1567-1573, 1581-1582`
**Evidence:** `range_cells()` creates `var out := []` and appends per cell. Called from `_update_indicators()` for every tower (coverage), every buildable cell (body drag), every tower (rune drag). **Hundreds of Array allocations per frame** during build phase.

##### 22. `game.lanes.layout_bars()` called twice per frame (HUD + game)
**Files:** `ui/hud.gd:551`, `scripts/game.gd` (not directly, but `enemy_lanes.gd` has no other caller)
**Evidence:** Only caller is `hud._process()`. Not a duplicate call, but see #18 for the O(n²) cost.

##### 23. String formatting with `T.t()` every frame for wave plaque
**Files:** `ui/hud.gd:595-598`
**Evidence:** `_update_live()` constructs `plaque_text` via `T.t("campaign_plaque", {...})` + ternary `T.t("campaign_boss")` every frame, then compares to `wave_lbl.text`. The `T.t()` lookup + string interpolation allocates new strings every frame even when wave/map unchanged.

##### 24. `tower_dps()` called every frame for selected tower — iterates damage log
**Files:** `scripts/game.gd:1136-1143`, `ui/hud.gd:642`
**Evidence:** `_update_live()` calls `game.tower_dps(st)` every frame when tower selected. `tower_dps()` loops `for x in lst` over `dmg_log[t.tid]` (pruned to 8s window but still allocates/iterates).

##### 25. `ui_sparks` loop with Dictionary allocations in `hud._process()`
**Files:** `ui/hud.gd:573-585`
**Evidence:** Every frame with active sparks: `for i in range(ui_sparks.size() - 1, -1, -1)` accesses `var sp: Dictionary = ui_sparks[i]`, modifies `sp.t`, `sp.p`, `sp.v`. Dictionary mutation is fine, but `ui_sparks.remove_at(i)` causes array shift. Max 14 sparks (line 503) — minor but measurable.

##### 26. `status.update_counters()` called every frame with lerped values
**Files:** `ui/hud.gd:591-593`, `ui/hud_status.gd` (not shown)
**Evidence:** `_update_live()` lerps `shown_mana`/`shown_stones` and calls `status.update_counters()` every frame. If counters use `HW.set_text()` internally, this triggers label text property sets every frame.

---

#### [bake] Static Content Rebuilt Every Frame/Run That Could Be Cached

##### 27. Coverage circles (`_cover_circles`) rebuilt on tower change but could be event-driven
**Files:** `scripts/game.gd:1503-1505, 1538-1548`
**Evidence:** `_cover_sig` hash tracks tower count/cell/range changes. Rebuilt when signature changes (line 1541). **However**, the signature is recomputed every frame when `has_body and over_world` (line 1538) — not event-driven. Could connect to `game.changed` signal (tower added/removed/range changed) instead of polling.

---

#### Top 5 Findings by Impact

| Rank | Finding | Category | Impact | Location |
|------|---------|----------|--------|----------|
| 1 | `layout_bars()` O(n²) every frame | [perf] | **High** — CPU spikes with many enemies; called from HUD every frame | `scripts/enemy_lanes.gd:509-541`, `ui/hud.gd:551` |
| 2 | `game.remaining()` iterates all enemies every frame | [perf] | **High** — 50+ iterations × 60 FPS for a single counter | `scripts/game.gd:1017-1022`, `ui/hud.gd:599` |
| 3 | `_update_indicators()` rebuilds coverage hash/arrays every frame during body preview | [perf] | **Medium-High** — Array allocations, `range_cells()` calls per tower | `scripts/game.gd:1508-1588` |
| 4 | VN3-2b passive migration runs on **every load**, not just pre-v12 | [leftover] | **Medium** — `migrate_bodies_v12()` executes on all loads (save_system.gd:614-619) | `scripts/save_system.gd:614-619` |
| 5 | `meta_en.json` + `_meta_en` loading dead code (351 keys, unused) | [dead] | **Medium** — Memory bloat, startup I/O, maintenance burden | `scripts/locale/meta_en.json`, `ui/i18n.gd:7,33-56` |

---

#### Summary by Category

| Category | Count | Notes |
|----------|-------|-------|
| [dead] | 10 | Unused locale file, functions, constants, variables; passive compat vars never read |
| [leftover] | 6 | VN3-2b passive system pervasive in live paths; removed file references; bot-compat stubs |
| [perf] | 10 | O(n²) layout_bars, per-frame enemy iterations, Array allocations, string formatting |
| [bake] | 1 | Coverage signature polling instead of event-driven |
| **Total** | **27** | |
