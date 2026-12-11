# RuneCraft — Crafting Engine V4 Boşluk Analizi ve Onaylı Karar Defteri
> **SUPERSEDED IN PART:** V4 modes are implemented (`scripts/rune_modes.gd`, `resolve_craft_mode`); the "henüz başlatılmadı" status above is stale. K-V4-09 was amended 24 Nov for status ops (DECISIONS; Mode-A status ops keep donor element) — see the appended pointer on the K-V4-09 row. Poison G3 rows were renamed to corrosion on 9 Dec. Decision text below is kept as decided; do not rewrite it.

**Tarih:** 2026-11-22  
**Durum:** **10/10 karar kullanıcı tarafından onaylandı (`docs/DECISIONS.md` içine `decided` olarak işlendi); uygulama (P0→P8) henüz başlatılmadı.**  
**Yöntem:** Arşivlenen 5 V4 / QA v2 belgesi, canlı RuneCraft kod tabanıyla (`data/rune_mechanics_v1.json`, `scripts/rune_lib.gd`, `rules/python/resolver.py`, `scripts/rune_store.gd`, `scripts/combat.gd`, `scripts/combat_propagators.gd`, `scripts/combat_fields.gd`, `scripts/minis.gd`, `scripts/save_system.gd`, `docs/DECISIONS.md`) satır düzeyinde karşılaştırıldı.

---

## 1. Depoya Arşivlenen Kaynak Belgeler

Tüm 5 kaynak belge `docs/design/crafting_v4/` altında birebir (değiştirilmeden) saklandı (`docs/.gdignore` kapsamındadır):

| Dosya | Rol | SHA-256 (ilk 12) |
|---|---|---|
| `RuneCraft_Crafting_Engine_V4_Uygulama_Mimarisi.md` | V4 uygulama mimarisi, 3 mod sözleşmesi, P0–P8, T-01..T-20, Ek A/B | `67a1e5f345dd` |
| `RuneCraft_130_Fuzyon_Kalite_Denetimi.md` | 130 füzyon kalite denetimi ve 8 kritik karar riski özeti | `1007e7632135` |
| `RuneCraft_65_Yetenek_130_Fuzyon_QA_v2.md` | 65 yetenek operatör planı ve revize 130 senaryo tanımı | `b698e319cc09` |
| `RuneCraft_130_Fuzyon_Senaryosu_QA_v2.csv` | 130 satırlık makine-okunur QA matrisi (CSV) | `2b1bd2065d8a` |
| `RuneCraft_130_Fuzyon_Senaryosu_QA_v2.json` | 130 satırlık QA matrisi + 32 `unresolved_contract` kaydı (JSON) | `d98b5308ef8e` |

---

## 2. Canlı vNext Kod Tabanı vs Crafting Engine V4 — Gerçek Boşluk Analizi

### 2.1 Halihazırda Mevcut ve Güçlü Olan Altyapı (Yeniden Yazılmayacak)

- **Tek mekanik veri dosyası + çift derleyici paritesi:** `data/rune_mechanics_v1.json` (`version 2`, `model: "vnext"`, 13 aile × 5 = 65 yetenek); `scripts/rune_lib.gd` ve `rules/python/resolver.py` birebir pariteli (`2683 + 204 + 29 + 590` test).
- **Rün çifti `if/else` yasağı ve genişletilebilir kayıtçılar:** Canlı derleyici ve savaş motorunda rün çifti dalı yok. Ayrıca 21 Kas refaktöründe eklenen `RuneLib.register_rune` / `validate_spec`, `Combat.register_payload`, `CombatPropagators.register_propagator` ve `Bodies.register_body` / `register_mechanic` (`tests/test_extensibility.gd` 34/34) V4'ün kayıtçı mimarisi için hazır temel sunar.
- **Basınç modeli ve sınırsız olaylar:** `R = max(1, N/N0)` (derleme + çalışma anı 6 sn pencere `pressure_window`), `alpha = 0.3`, `economy_alpha = 0.7`, `depth_base = 1.35`, `realized_window = true`; eski uygulama/alan/kuşak/ICD tavanları zaten kaldırılmış (`vnext.removed_caps`).
- **Soy (lineage) döngü koruması ve sim-zamanı çizelgeleyici:** `combat.lineage_blocked`, `combat.schedule` / `step_scheduled`, `cc_res` kontrol direnci (`resist_per_s: 0.25`, `resist_max: 0.75`, `decay_after_s: 4.0`).
- **Atomik işlem ve mevcut Crafting ağacı:** `scripts/rune_store.gd` (`pick_split`, kapasite kontrolü, atomik iade), `ui/craft_table.gd` + `ui/craft_graph_expanded.gd` (uyarlanabilir radyal ağaç).
- **Kayıt sürümü notu (önemli düzeltme):** V4 taslağı "Save v11 → v12" varsayıyor; **canlı kod tabanı VN3 ile halihazırda Save `v12` sürümündedir** (`scripts/save_system.gd:22`). Dolayısıyla V4 şema genişlemesi **Save `v13`** olacaktır.

### 2.2 Üç Crafting Modundaki Kritik Boşluklar

| Mod | V4 Sözleşmesi | Canlı vNext Gerçeği | Boşluk Seviyesi |
|---|---|---|---|
| **A · `MECHANIC_FUSION` (G2–G5)** | Yalnız seçilen yeteneğin davranış operatörü + kendi alt dalı; konak elementi/hasarı/statüsü; donör kimliği sızmaz. | Kısmen mevcut (`@element`, `mode: "transform"`, `imprint`). **Ancak** 8 somut sızıntı/çakışma var (aşağıda §2.3). | **Orta–Yüksek** |
| **B · `NATIVE_ATTACK` (G1 seçimi)** | Donör rünün **gerçek item grade'inde** açık tüm doğal yetenekleriyle tam doğal saldırısı + **yalnız G1 alt dalı**; donörün kendi doğal elementi korunur. | **YOK.** 13 G1 yeteneğinin 11'i `graft.ops` içinde `"element": "@element"` kullanıyor (donör elementi kayboluyor); **hiçbiri** donörün o grade'deki doğal G2–G5 yeteneklerini çalıştırmıyor (`meteor3:meteor_strike` krater/parça üretmiyor; `fire3:fire_hit` burn/trail üretmiyor; `mana3:mana_siphon` sadece sifon üretip arcane vuruşu atmıyor). | **Kritik (Yok)** |
| **C · `ROOT_REPLACEMENT` (Tam aktarım)** | Hazırlanmış `A` rünü, aynı aileden `B` (`B.grade >= max_used_grade(A)`) rününün G1/kökünü **değiştirir** (asla `A+B`). `A`'nın açık tüm doğal yetenekleri + bütün yuvalardaki graftları tek saldırıda çalışır. | **HİÇ YOK.** `rune_store.gd` yalnız `pick_split` (diğer dalları iade eder) ve `combine` (aynı grade+1 birleştirme) içerir. Derleyici, `resolver.py`, `save_system.gd` ve `ui/craft_table.gd` içinde `root_replacement` kavramı yok. | **Kritik (Yok)** |

### 2.3 Canlı Kodda Tespit Edilen Somut Mekanik Çakışma ve Sızıntılar (Satır Kanıtlı)

1. **Tek anlık diske indirgenmiş 5+ alan yeteneği (`scripts/combat_propagators.gd:151-171, 253-273`):**
   - `fire G5 heat_wave`, `ice G5 frost_nova`, `water G5 wave`, `meteor G2 meteor_area`, `volcano G2 splash`, `golem G3 ground_slam` → **altısı da aynı anlık `_area_impact()` disk kontrolünü çalıştırır** (`(n.tile_pos() - pos).length() <= P.r`).
   - `meteor G4 aftershock` (`Ring`, `combat_propagators.gd:267`) gecikmeli (`0.7s`) **dolu disk** kontrolüdür; dışa ilerleyen halka cephesi değildir.
   - `golem G5 quake_step` (`Wave`, `combat_propagators.gd:229-250`) `stone G4 Line` ile aynı anlık çizgi segmentidir ve sabit `"physical"` VFX + `stun` taşır.
2. **G2–G5 içinde donör kimliği / çağrı / meteor sızıntıları:**
   - `ice G5 frost_nova` (`data/rune_mechanics_v1.json` + `combat_propagators.gd:475`): `statuses_only: true`, `fallback_status: "slow"` → konak statüsü yoksa veya `host_carry` açıksa zorla **Buz yavaşlatması (`slow`)** ekler.
   - `meteor G5 meteor_shower`: `MeteorFall` üretir (`vfx.meteor` düşen meteor görseli + `Damage:@element`), konak payload'lı dağınık darbe değil.
   - `volcano G5 heating_crater`: konak Volkan değilse (`summon_patch` tutmazsa) doğrudan **`SummonVolcano`** çağırır!
   - `hive G2 brood`: `OnKill` doğrudan `minis.spawn_helper()` ile **`bug.glb` yardımcı böcek** doğurur (`scripts/combat.gd:374`, `scripts/minis.gd:119`).
   - `golem G4 intercept`: konak Golem değilse düşman yavaşlatan `CreateGroundField(kind="barrier", native=[ApplyStatus:slow])` açar; müttefik koruma bölgesi değildir.
3. **Birebir kopya operatörler:**
   - `poison G4 contagion` ve `mana G4 mana_echo` → ikisi de `contagion_n/range/frac` yaması yazıp aynı `combat.gd:1519` `_spread_on_death()` işlevini çağırır (V4 denetimi birebir doğrulandı).
   - `fire G4 ember_splash`, `electric G5 fork_arc`, `light G4 prism` → üçü de aynı `combat_propagators.gd:208` `_fork()` (hedef etrafında `nearest`) işlevini çağırır.
   - `light G3 pierce` (`combat_propagators.gd:134-148`) mermi doğrultusunu (`ctx.dir`) izlemek yerine `nearest(..., 0.9)` ile en yakın hedefe sıçrar ve VFX rengi sabit `"light"`tır.
4. **Düşman türleri gerçeği (Grounded-only uyarısı):**
   - `data/rune_mechanics_v1.json` içindeki **7 düşman türünün 7'si de yerdedir** (`normal`, `fast`, `brute`, `boss`, `support`, `mage`, `shielded`). Oyunda **uçan/hava düşmanı yoktur**. `K-V4-02` ile `grounded` etiketi + her 2. temasta kısa sarsmalı zemin şoku olarak karara bağlandı.
5. **Çapraz-element etkileşim çelişkisi (`Water G2 wet`):**
   - `data/rune_mechanics_v1.json:162-248` içindeki `wet_conducts`, `wet_freezes_faster`, `wet_douses_burn` kuralları `e.has("wet")` durumuna bakar. `K-V4-03` ile G2+ Su aşısının `PrimeStatus(HOST)` olması, gerçek `Wet` ve çapraz-element kombolarının yalnız doğal/Mode B (G1) Su'da çalışması kesinleştirildi.
6. **Kenar vakalar ve determinizm bulguları:**
   - **İlk kare alan tiki (`scripts/combat_fields.gd:48`):** `next_tick = cb.game.now` → `K-V4-06` ile ilk tik interval sonunda atılacak.
   - **Yığınsız konakta `Rupture` (`scripts/rune_lib.gd:826` + `scripts/combat.gd:995`):** `imprint` 3 sn / `rupture_every: 4` → `K-V4-05` ile `valid_event_counter` eklenecek.
   - **`Stone Skin` yalnız golem korur (`scripts/minis.gd:329`):** → `K-V4-08` ile tüm dost çağrılar (golem/kovan/volkan) → kule → kale sırası uygulanacak.
   - **`Mother Hive` aura birikmesi (`scripts/combat_propagators.gd:379`):** → `K-V4-08` ile `uid` bazlı tek tazelenen aura olacak.
   - **Kardeş `transform` sırası (`scripts/rune_lib.gd:835-841`):** Aynı konak durumuna eklenen kardeş transform'larda `mt` çarpanı tek birleşik geçişle normalize edilecek (T-16).
   - **Craft önizlemesi vs Karar 5:** → `K-V4-10` ile mevcut yetenek seçicisi genişletilerek tek satırlık mod/sonuç özeti ve uyumsuzluk gerekçesi gösterilecek.

---

## 3. Onaylanan 10 Kritik Karar (`K-V4-01` .. `K-V4-10`)

QA v2'deki **32 `unresolved_contract` satırı** ve canlı kodla tespit edilen **2 yapısal çelişki** 2026-11-22'de kullanıcıyla tek tek karara bağlandı ve `docs/DECISIONS.md` içine **`decided`** olarak işlendi:

| Kod | Kapsadığı F-ID / Risk | Canlı vNext Bugün | Kesinleşen Kullanıcı Kararı (2026-11-22) | Durum |
|---|---|---|---|---|
| **K-V4-01** | F009–010, F019–020, F049–050, F083–084, F089–090, F093 | 6 yetenek tek anlık `_area_impact`, `aftershock` gecikmeli disk, `meteor_shower`=`MeteorFall`, `frost_nova` zorla `slow` | Tam V4 geometrik ayrımı: `Crater`=anlık disk, `Splash`=dar sıçrama, `Frost Ring`/`Heat Wave`/`Aftershock`=genişleyen halka cephesi (zorunlu `slow` yok), `Tide`/`Quake Step`=yönlü ilerleyen dalga (fiziksel stun yok), `Meteor Shower`=meteor çağırmadan dağınık konak darbeleri | **DECIDED** |
| **K-V4-02** | F105–106 (`Ground Slam`) | `AreaImpact(every=2, r=$slam_r, frac=0.8)` | Geleceğe hazırlık için `grounded` etiketi + bugün gerçek fark için her 2. temasta tetiklenen kısa sarsmalı zemin şoku (`Crater`=her temasta temiz disk) | **DECIDED** |
| **K-V4-03** | F043–044 (`Water G2 wet`) | Gerçek `wet` statüsü (`wet_conducts`, `wet_freezes_faster`, `wet_douses_burn`) | Saf V4 kuralı: Su G2 aşısı generic `PrimeStatus(HOST)` (sonraki konak etkisine hassasiyet); gerçek `Wet` ve çapraz-element komboları yalnız doğal/G1 Su'da | **DECIDED** |
| **K-V4-04** | F037–038, F113–114, F127–128 (`Contagion` / `Mana Echo` / `Brood`) | `Contagion`=`Mana Echo` (aynı `_spread_on_death`); `Brood` `bug.glb` çağırır | Kesin 3'lü ayrım: `Contagion`=kalan yığın/süre devri; `Mana Echo`=yeni hedefte sıfırdan taze konak işareti/durumu; `Brood`=ölümde tek çocuk konak olayı (böcek yalnız yerli Kovan'da) | **DECIDED** |
| **K-V4-05** | F077–078 (`Blood G4 rupture`) | Yığınsız/utility konakta 3 sn `imprint` + `rupture_every: 4` tik | Donör Kanama uydurmadan `(kaynak, hedef, geçerli_olay)` `valid_event_counter`; her N (3–4) geçerli konak olayı/tikinde konak elementli Rupture patlaması | **DECIDED** |
| **K-V4-06** | F015–016, F027–028, F059, F087, F098 (Sayaçlar, Alan İlk Tiki, CC) | `cold`/`charge` op-bazlı; alanlar koyulduğu karede (`next_tick=now`) anında tik atar | Benzersiz `valid_hit_uid` (tek AoE/aynı kare çift sayımı yok); `field_enter` ile ilk `field_tick` ayrılır (ilk tik interval sonunda); perma-CC olmadığını kanıtlayan otomatik test | **DECIDED** |
| **K-V4-07** | F025–026, F115–118 + `Pierce`/`Prism` | `conductive`/`focus` yalnız `Chain`/`Fork`; `Relay` aynı hedefe vurur; `Pierce` yön izlemez; `Prism`=`Fork` | `Conductive`=`TargetLinkGraph`; `Focus`=tüm yayıcı/parçacıklarda öncelik+fallback; `Relay`=işaretli hedefler arası yerel ağ (fallback: hedef konumu); `Pierce`=gerçek doğrultu hattı; `Prism`=çıkıştan açılı bölünme | **DECIDED** |
| **K-V4-08** | F103–104, F107–108, F119–120 (`Stone Skin` / `Intercept` / `Mother Hive`) | `Stone Skin` yalnız golem→kale; `Intercept` yavaşlatan alan; `Mother Hive` aura birikiyor | Kesin ally-only: `Stone Skin` tüm dost çağrılar (golem/kovan/volkan) → kule → kale; `Intercept` dost koruma / tehdit engelleme (düşmana buff yok); `Mother Hive` `uid` bazlı tek tazelenen dost aurası | **DECIDED** |
| **K-V4-09** | M-ROOT-001 (`Poison G1`) & `Heating Crater` G5 & 3 Mod | G1'ler `@element` + tek op; `Heating Crater` `SummonVolcano` çağırır; Mode C yok | İstisnasız 3 mod: Poison G1 dahil tüm G1'ler Mode B (`NATIVE_ATTACK`, gerçek item grade + doğal element + yalnız G1 alt dalı); G2–G5 (`Heating Crater`=`RampCadence` dahil) asla donör çağrısı/elementi üretmez; Mode C = hazırlanmış `A` → aynı aileden `B` G1 devri (asla `A+B`) | **DECIDED** *(24 Kas değişikliği: Mode-A status op'ları donör elementini korur — bkz. banner / DECISIONS)* |
| **K-V4-10** | Craft Önizlemesi & Mode C UX (`DECISIONS.md` Karar 5) | Karar 5: zorunlu önizleme yok; Mode C UI yok | Yeni ekran açmadan mevcut yetenek seçicisi genişler: G1=Mode B, G2–G5=Mode A, aynı aileden hazırlanmış `A` → `B` (`B.grade >= max_used_grade(A)`) G1'ine bırakılınca Mode C seçeneği + tek satırlık net mod/sonuç özeti ve uyumsuzluk gerekçesi | **DECIDED** |

---

## 4. Uygulama Hazırlık Haritası (P0 → P8 · Onay Sonrası)

| Faz | Etkilenecek Gerçek Dosyalar | Çıkış Kapısı |
|---|---|---|
| **P0** | Mevcut yeşil taban dondurulur (`tests/run.sh` 15691, `tests/python/run.sh`, `tests/rendered.sh` 4588) | Geri dönüş tabanı ve 130 QA fixture referansı hazır |
| **P1** | `tools/vnext/build_spec.py`, `data/rune_mechanics_v1.json`, `scripts/rune_lib.gd`, `rules/python/resolver.py` | 65/65 tipli `native`/`graft` + operatör/geometri/capability sözleşmesi, 0 pair-specific `if` |
| **P2** | `scripts/rune_lib.gd`, `rules/python/resolver.py` | Mode A semantik compiler + sibling normalize + Godot/Python IR paritesi |
| **P3** | `scripts/rune_store.gd`, `scripts/rune_lib.gd`, `rules/python/resolver.py`, `scripts/save_system.gd` (v12→v13) | Mode B (`NATIVE_ATTACK`) + Mode C (`ROOT_REPLACEMENT`) + `M-ROOT-001` iki Meteor senaryosu + atomik iade |
| **P4** | `scripts/combat.gd`, `scripts/combat_propagators.gd`, `scripts/combat_fields.gd`, `scripts/minis.gd`, `rules/python/sim.py` | `ExpandingRing`, `TravelingWave`, `ScatteredImpacts`, `GroundImpact`, `PrimeStatus`, `valid_hit_uid`, `valid_event_counter`, `TargetLinkGraph`, `Relay`, `Pierce`/`Prism`, ally-only destekler, `Contagion`≠`Mana Echo`≠`Brood` |
| **P5** | `ui/craft_table.gd`, `ui/craft_graph_expanded.gd`, `scripts/rune_describe.gd`, `scripts/locale/{tr,en}.json` | Aynı Crafting ağacında Mode A/B/C seçimi, tek satırlık önizleme + uyumsuzluk gerekçesi, v12→v13 save göçü |
| **P6** | `tests/fixtures/crafting_v4/`, `tests/test_crafting_v4*.gd`, `tests/python/test_crafting_v4*.py` | T-01..T-20 + 130 QA senaryo oracle doğrulaması |
| **P7** | `tests/test_extensibility.gd` (veya `test_crafting_v4_synthetic_rune.gd`) | Sentetik 14. rün × 65 konak otomatik derleme/çalışma kanıtı (0 eski rün değişikliği) |
| **P8** | Tam 6 kabul kapısı + `tools/vnext/balance_sims.gd` / perf ölçümü | Tüm Godot/Python/GPU/sandbox/import/layout geçer + denge/FPS raporu |
