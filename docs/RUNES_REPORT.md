# RuneCraft — Rünler, aşılar ve mekanikler (inceleme raporu)
> **Stale generated snapshot:** Predates Wind and carries the old "package of all open abilities" model sentence (§1.1). Regenerate with `python3 tools/rune_report.py` (generator sentence fixed in Batch 2); until then this file is history, not the current spec.

Kaynak: `data/rune_mechanics_v1.json` (oyunun ve Python referansının okuduğu tek mekanik spec). Bütün sayılar spec'ten otomatik alındı (`python3 tools/rune_report.py`); elle yazılmış sayı yok. Karo = 2 birim; süreler saniye. Notlar/öneriler için her bölümün altında boş satır bırakıldı.

## İçindekiler
1. Genel mekanikler — model, olaylar (taşıyıcılar), aşı kuralları, katsayılar, bütçeler, durumlar, etkileşimler, ekonomi
2. Rünler — her rünün kimliği, G1–G5 sayıları, yetenekleri ve aşıyla verdiği paket

## 1. Genel mekanikler

### 1.1 Model (tek cümle)
Her yetenek bir **olay** üretir. Bir aşı o olaya abone olur; olay her olduğunda verici rün, **kendi grade'inde açık** yeteneklerini bir paket olarak o olayın hedefine ve taşıyıcısına uygular. Kodda rün çiftine özel kural yoktur; 13. rün bir JSON girdisidir.

**İlkeler (spec `principles`):**
- V4 (2026-11-22): 3 distinct crafting modes — Mode A MECHANIC_FUSION (G2-G5, host element/payload), Mode B NATIVE_ATTACK (G1, full donor native attack at actual item grade + G1 subtree only), Mode C ROOT_REPLACEMENT (same-family prepared A replaces B's root, never A+B).
- No gameplay caps: every meteor, volcano, fragment, wave and field is real. Power per contact falls with trigger pressure R = N/N0.
- Distinct geometries, valid_hit_uid deduplication, per-impact branch target groups, ally-only support anchors, and zero rune-pair code.

Referans: saldırı aralığı 1,5 sn, tik 1 sn, alan tiki 1 sn, kule menzili 4 karo.

### 1.2 Olaylar / taşıyıcılar
Aşı bir yeteneğin olayına takılır. Taşıyıcı yalnız **ne zaman** çalışacağını ve tetik sıklığını (N) belirler; vNext'te taşıyıcı katsayısı, taşıyıcı dışı azaltma ya da izin listesi yoktur: her mekanik her yuvada çalışır.

| Taşıyıcı | Ne zaman |
|---|---|
| `projectile_hit` | her isabette |
| `impact_hit` | her çarpmada |
| `entity_attack` | çağrının her vuruşunda |
| `dot_tick` | her tikte |
| `status_apply` | durum her uygulandığında |
| `threshold` | eşik dolduğu an |
| `retarget` | ulaşılan her yeni hedefte |
| `impact_area` | alandaki her hedefte |
| `field` | alanın içindekilere (her sn) |
| `forced_move` | itildiğinde |
| `movement` | yürüdüğü her karoda |
| `death` | öldüğü an |
| `spawn` | doğuşta (0,3 karo) |
| `mark` | işaretlendiğinde |
| `heal` | iyileşmeye çalıştığında |
| `defense` | golem hasar aldığında |
| `field_enter` | alana girişte |
| `field_exit` | alandan çıkışta |
| `decompression_splash` | basınç sıçraması |

### 1.3 Aşı kuralları (Rune Kit vNext)
- **Tek seçilmiş mekanik:** verici yalnız seçtiği yeteneği ve o yeteneğin alt ağacını taşır (`graft_pick_mode` = `picked`).
- **Bağlam mirası:** eklenen etkiler ev sahibinin elementini, hedefini, konumunu ve soyunu alır; dönüştürücüler (ör. Yığılma, Yoğunluk, Bulaşma) ev sahibinin mevcut durumunu değiştirir, yoksa `imprint` taşıyıcı durumu oluşur.
- **Güç:** R = max(1, N/N0) (6 sn pencere); temas başına hasar × R^-0,3 × 1,35^(derinlik−1) × Q (Q = 1 + 0,15 × max(0, ev sahibi grade − verici grade)); ekonomi R^-0,7. Sayı, süre, yarıçap ölçeklenmez.
- **Gerçekleşen yoğunluk:** R = max(1, N/N0) for one graft node; per-contact damage x R^-alpha x depth_base^(depth-1) x Q; economy uses economy_alpha. N = projected effective contacts in window_s at the receiving slot, N0 = the same mechanic natively. Counts, durations, radii and spawns are never scaled. At runtime the realized contacts of the node in the last window_s replace the projection when larger (scheduled bursts count at scheduling).
- **Kaldırılan sınırlar:** applications_per_root_event, fields_per_tower, max_generation / propagation ring cap, off_carrier ICD and x0.5 power, mini summon ICD, x0.5 power, x0.5 life, one blob/beetle, no slam, meteor graft period x2, extra_beetles_from_brood, status_tick_only_first_propagates, stun ICD, carrier coefficients / width decay / sibling diminishing / depth x0.72.
- **Soy (lineage):** A trigger node (propagator, counter, replay, spawn, spread, relay) never runs again inside its own event lineage. Natural later events (status ticks, summon attacks, field ticks, deaths) start a new lineage.
- **Kontrol doygunluğu:** Repeated freeze/stun/hold on one target builds control_resistance (target-specific); it fades after decay_after_s without control. Applies to duration, never to whether the event happens. Bosses' base resistance is their data trait (enemies.boss.control_resist), so boss_base stays 0 to avoid counting it twice. (saniye başına +0,25, en çok 0,75, 4 sn sonra söner, boss tabanı 0).
- **Grade bütçeleri:** G1 8, G2 18, G3 41, G4 93, G5 210 (referans 1,5 sn saldırı başına; yeteneklerce paylaşılır).

### 1.4 Evrensel adaptörler
- **imprint:** Host has no status/DoT: a 3 s host-element carrier status receives the transform. No damage of its own; each extra stack/intensity level makes the owning tower's damage on that target +amp_per_level.
- **micro_mark:** Mana transforms on a host without a status create a small 3 s mana mark.
- **virtual_impact:** tick/area events act as an impact at the same target/position
- **death_listener:** OnDeath: a host-conditioned watch; the death runs its sub-event
- **area_seed:** field mechanics on a host without a field create one at the event position
- **summon:** summon mechanics spawn a real unit at the event position (every event, full lifetime)
- **support_anchor:** Guard / Aura target the tower's summons, then the castle ward
- **actual_damage:** economy only converts damage that removed HP

### 1.5 Durumlar
| Durum | Tür | Not |
|---|---|---|
| yanma (`burn`) | dot |  |
| yavaşlatma (`slow`) | control |  |
| soğuk (`cold`) | load | reapply_immunity_s 0,4 |
| donma (`frozen`) | control |  |
| elektrik yükü (`charge`) | load |  |
| statik (`static`) | mark |  |
| sersemleme (`stun`) | control |  |
| zehir (`poison`) | dot |  |
| ıslaklık (`wet`) | mark |  |
| zırh aşınması (`shred`) | debuff |  |
| kamaşma (`blind`) | debuff |  |
| aydınlatılmış (`lit`) | debuff |  |
| kanama (`bleed`) | movement |  |
| kızışma (`ramp`) | load |  |
| mana işareti (`mana_mark`) | mark |  |
| iletken (`conductive`) | mark |  |
| sürü odağı (`focus`) | mark |  |
| hasat izi (`harvest`) | mark |  |
| iz (`imprint`) | carrier |  |
| koruma (`guard`) | support |  |
| tutulma (`held`) | control |  |
| ölüm izleme (`death_watch`) | carrier |  |
| hazırlık (`prime`) | mark |  |

**Olay içi sıra:** pre_tick_damage → before_force_move → pre_damage → damage → status → field → force_move → after_effect → setup. Compiler selects phases and stable order. Only selected enablers precede damage; other statuses retain family order. Early cold threshold reactions settle after payload damage, with that event damage for siphon.

### 1.6 Rünler arası etkileşimler
- **wet_conducts:** Islak hedef elektrikten ×1,5 hasar alır; sekme ıslak hedefleri önce seçer ve menzili ×1,5 olur.
- **wet_freezes_faster:** Islak hedef bir eksik soğukla donar.
- **wet_douses_burn:** Islak hedefte yanma yarı süre sürer ve ıslaklık kurur.
- **burning_push:** Yanan hedef ×1,5 itilir (v4 Su G4 kuralı, artık genel etkileşim).
- **forced_bleed:** Zorla hareket (itiş, çekiş) kanama mesafesine sayılır; ışınlanma sayılmaz.
- **frozen_pushed_short:** Donmuş hedef yarı mesafe itilir.
- **burn_softens_shred:** 
- **frozen_refracts:** 

### 1.7 Craft ekonomisi
- **mana:** Bekleyerek mana kazanılmaz (pasif gelir kapalı). Öldürme +6; dalga temizleme 50+5×dalga ve eski yenilenme eşdeğeri +2×50 mana. Keşif uçuşu karo başına 2 mana harcar.
- **mana_stone:** Düşman öldürünce kazanılır (normal/hızlı 1, iri 3, boss 10). Kule gövdeleri, pasifler, paketler ve tüccar katılımı için harcanır.
- **Rün satın alma (G1):** 40 mana, çağırma rünleri 60 mana.
- **Birleştirme:** Aynı tür ve aynı grade iki rün → bir üst grade. İki girdinin aşıları çıktıda birleşir. Ücret: (hedef grade − 1) × 10 mana.
- **Aşı ücreti:** 20 * 1.3^(N-2) mana (N = aşıdan sonraki ağaç düğüm sayısı); verici tüketilir; kurulum en derindeki düğümden başlanır, kardeşler kanonik sırada.
- **Aşı sökme:** verici rün ve onun alt ağacı aynen; ücret yanar.
- **Satış:** kule ödenen bedelin %50'i.
- **Denge hedefi:** G1 DPS 4,5, grade başına ×1,5; roller damage ×1, area ×1, dot ×1, summon ×1, control ×0,6, economy ×0,5. A grade-up costs two runes of the grade below, towers are limited by mana stone, so each grade must feel ~1.5x stronger per tower.

> Notlarım:

## 2. Rünler

| # | Rün | Tür | Element | Rol | Kimlik |
|---:|---|---|---|---|---|
| 1 | Ateş (`fire`) | projectile | ateş | dot | Doğrudan ısı → yanma → iz → köz sıçraması → hararet dalgası. |
| 2 | Buz (`ice`) | projectile | buz | control | Buz iğnesi → üşütme → donma eşiği → buz parçaları → kırağı halkası. |
| 3 | Elektrik (`electric`) | projectile | elektrik | damage | Ark → sekme → iletken iz → aşırı yük → çatal ark. |
| 4 | Zehir (`poison`) | projectile | zehir | dot | Zehir tiki (zehirli düşman az iyileşir) → yığılma → aşındırma → bulaşma → dirençli toksin. |
| 5 | Su (`water`) | projectile | su | debuff | Su darbesi → ıslatma → su basıncı → basınç boşalması → basınç dalgası. |
| 6 | Taş (`stone`) | projectile | fiziksel | damage | Ağır darbe → zırh aşındırma → kaya parçaları → çatlak hat → sarsıntı. |
| 7 | Işık (`light`) | beam | ışık | damage | Işın → kamaşma → delme → prizma → aydınlatma. |
| 8 | Kan (`blood`) | projectile | kan | dot | Kanama → yoğunluk → açık yara → yırtılma → atardamar bağı. |
| 9 | Meteor (`meteor`) | meteor | çarpma | area | Meteor düşüşü → krater → gök şarapneli → artçı halka → meteor yağmuru. |
| 10 | Volkan (`volcano`) | volcano | lav | summon | Volkan çağrısı → lav sıçraması → çift püskürme → lav birikintisi → kızışan krater. |
| 11 | Golem (`golem`) | golem | fiziksel | summon | Golem çağrısı → taş deri → zemin darbesi → önleme → deprem adımı. |
| 12 | Kovan (`hive`) | hive | fiziksel | summon | Kovan çağrısı → üreme → sürü odağı → sürü aktarımı → ana kovan. |
| 13 | Mana (`mana`) | projectile | mana | economy | Mana sifonu → hasat vuruşu → mana işareti → mana yankısı → kristalleşme. |
| 14 | Rüzgâr (`wind`) | projectile | rüzgâr | control | Hava kesiği → kavuşma → ters akım → rüzgâr tüneli → hortum. |

### 2.1 Ateş (`fire`)
*Doğrudan ısı → yanma → iz → köz sıçraması → hararet dalgası.*  
Tür: projectile · element: ateş · rol: dot · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 8 | 11 | 23 | 50 | 110 |
| `burn_dps` | — | 4,6 | 6,5 | 14 | 30 |
| `burn_dur` | — | 4 | 4,5 | 5 | 5,5 |
| `trail_dps` | — | — | 2 | 4 | 9 |
| `trail_dur` | — | — | 4 | — | — |
| `trail_r` | — | — | 0,6 | — | — |
| `ember_every` | — | — | — | 3 | — |
| `ember_dmg` | — | — | — | 14 | 30 |
| `heat_ticks` | — | — | — | — | 5 |
| `heat_r` | — | — | — | — | 0,8 |
| `heat_dmg` | — | — | — | — | 45 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Kıvılcım** (`fire_hit`, fiil `hit`, olay `projectile_hit` — her isabette)
  - Aşı: **ekler** — `hit` → hasar (element fire, amount 8) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Yanma** (`burn`, fiil `periodic_damage`, olay `dot_tick` — her tikte)
  - Aşı: **ekler** — `burn` → durum (status burn, element @element, dps 4,6, dur 4, max_stacks 1) (element ev sahibinden).
  - Kaynak: v4
- **G3 · Ateş İzi** (`fire_trail`, fiil `leave_field`, olay `field` — alanın içindekilere (her sn))
  - Aşı: **ekler** — `field` → yer alanı (kind fire_field, r 0,6, dur 4, native {'family': 'Damage', 'element': '@element', 'amount': '$trail_dps'}, delivery event_position) (element ev sahibinden).
  - Kaynak: v4
- **G4 · Köz Sıçraması** (`ember_splash`, fiil `fork`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `ember` → çatal (every 3, every_scope node, k 1, range 1,5, frac 0,5, native {'family': 'Damage', 'element': '@element', 'amount': '$ember_dmg'}) (element ev sahibinden).
  - Kaynak: v4
- **G5 · Hararet Dalgası** (`heat_wave`, fiil `area_pulse`, olay `impact_area` — alandaki her hedefte)
  - Aşı: **ekler** — `wave` → genişleyen halka (every 5, every_scope target, r 0,8, speed 3,2, front_width 0,4, frac 0,5, native {'family': 'Damage', 'element': '@element', 'amount': '$heat_dmg'}) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

### 2.2 Buz (`ice`)
*Buz iğnesi → üşütme → donma eşiği → buz parçaları → kırağı halkası.*  
Tür: projectile · element: buz · rol: control · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 8 | 13 | 27 | 58 | 125 |
| `slow` | — | 0,3 | 0,35 | 0,4 | 0,5 |
| `slow_dur` | — | 3 | — | — | — |
| `cold_threshold` | — | — | 2 | — | 1 |
| `freeze` | — | — | 1,3 | 1,7 | 2,2 |
| `shards` | — | — | — | 3 | — |
| `shard_dmg` | — | — | — | 16 | 34 |
| `nova_r` | — | — | — | — | 0,8 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Buz İğnesi** (`ice_hit`, fiil `hit`, olay `projectile_hit` — her isabette)
  - Aşı: **ekler** — `hit` → hasar (element ice, amount 8) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Üşütme** (`chill`, fiil `apply_status`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `slow` → durum (status slow, pct 0,3, dur 3) (element ev sahibinden).
  - Kaynak: v4
- **G3 · Donma Eşiği** (`freeze`, fiil `threshold_control`, olay `threshold` — eşik dolduğu an)
  - Aşı: **ekler** — `cold` → durum (status cold, per_hit 1, threshold 3, freeze 1,3) (element ev sahibinden).
  - Kaynak: v4
- **G4 · Buz Parçaları** (`ice_shards`, fiil `fragment`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `watch` → ölümde (dur 3, condition host, then {'family': 'SpawnFragments', 'n': '$shards', 'frac': 0.0, 'native': [{'family': 'Damage', 'element': '@element', 'amount': '$shard_dmg'}]}) (element ev sahibinden).
  - Kaynak: v4
- **G5 · Kırağı Halkası** (`frost_nova`, fiil `area_status`, olay `impact_area` — alandaki her hedefte)
  - Aşı: **ekler** — `nova` → genişleyen halka (every 2, every_scope target, r 0,8, speed 1,8, front_width 0,18, center_exclude 0,15, frac 0,5, carry_status evet) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

### 2.3 Elektrik (`electric`)
*Ark → sekme → iletken iz → aşırı yük → çatal ark.*  
Tür: projectile · element: elektrik · rol: damage · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 7 | 8,5 | 20 | 24 | 32 |
| `chain` | — | 2 | 3 | 4 | 5 |
| `chain_power` | — | 0,7 | 0,72 | 0,75 | 0,78 |
| `conduct_dur` | — | — | 3 | — | — |
| `charge_max` | — | — | — | 3 | — |
| `discharge` | — | — | — | 22 | 35 |
| `shock` | — | — | — | 0,4 | — |
| `fork_frac` | — | — | — | — | 0,4 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Ark Vuruşu** (`electric_hit`, fiil `hit`, olay `projectile_hit` — her isabette)
  - Aşı: **ekler** — `hit` → hasar (element electric, amount 7) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Sekme** (`chain`, fiil `bounce`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `chain` → sekme (hops 2, power 0,7) (element ev sahibinden).
  - Kaynak: v4
- **G3 · İletken İz** (`conductive`, fiil `mark`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `conduct` → durum (status conductive, dur 3, link_graph evet, link_range 2,5) (element ev sahibinden).
  - Kaynak: v4
- **G4 · Aşırı Yük** (`overload`, fiil `threshold_burst`, olay `threshold` — eşik dolduğu an)
  - Aşı: **ekler** — `charge` → durum (status charge, max 3, burst 22, stun 0,4, element @element) (element ev sahibinden).
  - Kaynak: v4
- **G5 · Çatal Ark** (`fork_arc`, fiil `fork`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `fork` → çatal (k 2, range 1,5, frac 0,4) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

### 2.4 Zehir (`poison`)
*Zehir tiki (zehirli düşman az iyileşir) → yığılma → aşındırma → bulaşma → dirençli toksin.*  
Tür: projectile · element: zehir · rol: dot · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `dps` | 2,6 | 3,6 | 7 | 14 | 28 |
| `dur` | 4 | 4,5 | 5 | 5,5 | 6 |
| `max_stacks` | 2 | 3 | 4 | 5 | 8 |
| `accel` | 1 | 0,92 | — | — | — |
| `heal_supp` | 0,2 | 0,25 | 0,3 | 0,35 | 0,4 |
| `acid_shred` | — | — | 0,02 | 0,025 | 0,03 |
| `contagion` | — | — | — | 2 | — |
| `persist` | — | — | — | — | 0,35 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Zehir Tiki** (`poison_tick`, fiil `apply_status`, olay `dot_tick` — her tikte)
  - Aşı: **ekler** — `poison` → durum (status poison, element poison, dps 2,6, dur 4, max_stacks 2, armor_bypass 0,5, heal_supp 0,2) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Yığılma** (`toxic_stack`, fiil `stack_count`, olay `threshold` — eşik dolduğu an)
  - Aşı: **dönüştürür** — ev sahibi durumuna extra_max_stacks 2, accel 0,85 (durum yoksa `imprint`).
  - Kaynak: v4
- **G3 · Aşındırma** (`corrosion`, fiil `armor_reduction`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **dönüştürür** — ev sahibi durumuna acid_shred $acid_shred (durum yoksa `imprint`).
  - Kaynak: v4
- **G4 · Bulaşma** (`contagion`, fiil `spread_on_death`, olay `death` — öldüğü an)
  - Aşı: **dönüştürür** — ev sahibi durumuna contagion_n 2, contagion_range 1,5, contagion_frac 0,5 (durum yoksa `imprint`).
  - Kaynak: v4
- **G5 · Dirençli Toksin** (`resistant_toxin`, fiil `persist_on_refresh`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **dönüştürür** — ev sahibi durumuna persist $persist (durum yoksa `imprint`).
  - Kaynak: v4

> Notlarım:

### 2.5 Su (`water`)
*Su darbesi → ıslatma → su basıncı → basınç boşalması → basınç dalgası.*  
Tür: projectile · element: su · rol: debuff · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 8 | 14 | 28 | 58 | 120 |
| `wet_dur` | — | 3 | 3,5 | 4 | — |
| `head_dmg` | — | — | 0,05 | 0,06 | 0,07 |
| `decomp_r` | — | — | — | 0,7 | 1,2 |
| `decomp_spread_head` | — | — | — | 0 | 1 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Su Darbesi** (`water_hit`, fiil `hit`, olay `projectile_hit` — her isabette)
  - Aşı: **ekler** — `hit` → hasar (element water, amount 8) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Islatma** (`wet`, fiil `apply_status`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `prime` → durum (status prime, element @element, prime_bonus 0,25, dur 3, consume_on_hit evet) (element ev sahibinden).
  - Kaynak: v4
- **G3 · Su Basıncı** (`hydrostatic_head`, fiil `hit`, olay `impact_hit` — her çarpmada)
  - Aşı: **ekler** — `head` → su basıncı (head_rate 0,05) (element ev sahibinden).
  - Kaynak: v4
- **G4 · Basınç Boşalması** (`decompression`, fiil `area_pulse`, olay `decompression_splash` — basınç sıçraması)
  - Aşı: **ekler** — `decompression` → basınç boşalması (head_bonus 0,35, splash_frac 0,35, r 0,7, spread_head 0) (element ev sahibinden).
  - Kaynak: v4
- **G5 · Basınç Dalgası** (`pressure_wave`, fiil `area_pulse`, olay `decompression_splash` — basınç sıçraması)
  - Aşı: **ekler** — `decompression` → basınç boşalması (head_bonus 0,35, splash_frac 0,35, r 1,2, spread_head 1) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

### 2.6 Taş (`stone`)
*Ağır darbe → zırh aşındırma → kaya parçaları → çatlak hat → sarsıntı.*  
Tür: projectile · element: fiziksel · rol: damage · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 11,7 | 21 | 40 | 64 | 135 |
| `shred` | — | 0,12 | 0,18 | 0,24 | 0,3 |
| `frags` | — | — | 2 | — | 3 |
| `fracture` | — | — | — | 0,4 | — |
| `stagger` | — | — | — | — | 0,4 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Ağır Darbe** (`stone_hit`, fiil `hit`, olay `projectile_hit` — her isabette)
  - Aşı: **ekler** — `hit` → hasar (element physical, amount 11,7) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Zırh Aşındırma** (`armor_shred`, fiil `resistance_shred`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `shred` → durum (status shred, pct 0,12, dur 3) (element ev sahibinden).
  - Kaynak: v4
- **G3 · Kaya Parçaları** (`fragments`, fiil `fragment`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `frags` → parça (n 2, frac 0,6) (element ev sahibinden).
  - Kaynak: v4
- **G4 · Çatlak Hat** (`fracture_line`, fiil `line_fracture`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `line` → çatlak hat (length 1,4, width 0,35, frac 0,55) (element ev sahibinden).
  - Kaynak: v4
- **G5 · Sarsıntı** (`concussion`, fiil `stagger`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `stun` → durum (status stun, dur 0,4) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

### 2.7 Işık (`light`)
*Işın → kamaşma → delme → prizma → aydınlatma.*  
Tür: beam · element: ışık · rol: damage · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 6,4 | 12 | 22 | 33 | 72 |
| `blind_dur` | — | 2 | — | — | — |
| `pierce` | — | — | 1 | 2 | — |
| `prism` | — | — | — | 2 | — |
| `lit` | — | — | — | — | 0,15 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Işın** (`light_beam`, fiil `hit`, olay `projectile_hit` — her isabette)
  - Aşı: **ekler** — `hit` → hasar (element light, amount 6,4) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Kamaşma** (`dazzle`, fiil `accuracy_debuff`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `blind` → durum (status blind, pct 0,3, dur 2, support_down 0,15, control_resist_down 0,2, slow_pct 0,05) (element ev sahibinden).
  - Kaynak: v4
- **G3 · Delme** (`pierce`, fiil `pierce`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `pierce` → delme (n 1, power 0,6, directional evet, range 2,5, width 0,35) (element ev sahibinden).
  - Kaynak: v4
- **G4 · Prizma** (`prism`, fiil `split_beam`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `prism` → çatal (k 2, range 1,8, frac 0,35, angle_split evet, spread_deg 35) (element ev sahibinden).
  - Kaynak: v4
- **G5 · Aydınlatma** (`illuminate`, fiil `team_damage_mark`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `lit` → durum (status lit, pct 0,15, dur 3) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

### 2.8 Kan (`blood`)
*Kanama → yoğunluk → açık yara → yırtılma → atardamar bağı.*  
Tür: projectile · element: kan · rol: dot · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `per_tile` | 4,5 | 9 | 18 | 35 | 72 |
| `dur` | 4 | 4,5 | 5 | — | 5,5 |
| `max_int` | 2 | 3 | 4 | 4 | 5 |
| `wound_ext` | — | — | 0,4 | — | — |
| `rupture` | — | — | — | 45 | 100 |
| `link_pct` | — | — | — | — | 0,35 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Kanama** (`bleed`, fiil `move_damage`, olay `movement` — yürüdüğü her karoda)
  - Aşı: **ekler** — `bleed` → durum (status bleed, element blood, per_tile 4,5, dur 4) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Yoğunluk** (`intensity`, fiil `intensity`, olay `threshold` — eşik dolduğu an)
  - Aşı: **dönüştürür** — ev sahibi durumuna max_int $max_int, int_step 0,2 (durum yoksa `imprint`).
  - Kaynak: v4
- **G3 · Açık Yara** (`open_wound`, fiil `wound_extend`, olay `movement` — yürüdüğü her karoda)
  - Aşı: **dönüştürür** — ev sahibi durumuna wound_ext $wound_ext (durum yoksa `imprint`).
  - Kaynak: v4
- **G4 · Yırtılma** (`rupture`, fiil `threshold_burst`, olay `impact_hit` — her çarpmada)
  - Aşı: **dönüştürür** — ev sahibi durumuna rupture $rupture, rupture_every 4 (durum yoksa `imprint`).
  - Kaynak: v4
- **G5 · Atardamar Bağı** (`arterial_link`, fiil `linked_damage`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `link` → bağ (pct 0,35, range 1,5, element @element) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

### 2.9 Meteor (`meteor`)
*Meteor düşüşü → krater → gök şarapneli → artçı halka → meteor yağmuru.*  
Tür: meteor · element: çarpma · rol: area · satın alma: summon

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 17 | 21 | 29 | 60 | 110 |
| `period` | 3,2 | 3,1 | 2 | 1,8 | 1,6 |
| `delay` | 0,8 | — | — | — | — |
| `area_r` | — | 0,45 | 0,55 | 0,65 | 0,75 |
| `frags` | — | — | 3 | — | — |
| `ring` | — | — | — | 0,35 | — |
| `minis` | — | — | — | — | 2 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Meteor Düşüşü** (`meteor_strike`, fiil `spawn_meteor`, olay `impact_hit` — her çarpmada)
  - Aşı: **ekler** — `meteor` → meteor (n 1, delay 0,8, spread 0, r 0,65, frac 1, impact {'family': 'Damage', 'element': 'impact', 'amount': '$hit'}) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Krater Darbesi** (`meteor_area`, fiil `impact_area`, olay `impact_area` — alandaki her hedefte)
  - Aşı: **ekler** — `area` → alan darbesi (shape disc, r 0,45, frac 0,8) (element ev sahibinden).
  - Kaynak: v4
- **G3 · Gök Şarapneli** (`meteor_fragments`, fiil `radial_fragment`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `frags` → parça (n 3, frac 1,4, radial evet, impact_group evet) (element ev sahibinden).
  - Kaynak: v4
- **G4 · Artçı Halka** (`aftershock`, fiil `delay_ring`, olay `impact_area` — alandaki her hedefte)
  - Aşı: **ekler** — `ring` → genişleyen halka (delay 0,7, r 1,25, speed 3, front_width 0,35, frac 0,7, impact_group evet) (element ev sahibinden).
  - Kaynak: v4
- **G5 · Meteor Yağmuru** (`meteor_shower`, fiil `meteor_shower`, olay `impact_hit` — her çarpmada)
  - Aşı: **ekler** — `shower` → dağınık darbeler (n 3, spread 0,75, r 0,45, delay 0,25, stagger_s 0,15, frac 0,55, impact_group evet) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

### 2.10 Volkan (`volcano`)
*Volkan çağrısı → lav sıçraması → çift püskürme → lav birikintisi → kızışan krater.*  
Tür: volcano · element: lav · rol: summon · satın alma: summon

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `life` | 6 | 7 | 8 | 10 | 12 |
| `lava` | 25 | 32 | 33 | 51 | 80 |
| `period` | 2,5 | 2,3 | 2,1 | 1,9 | 1,7 |
| `blobs` | 1 | — | 2 | — | — |
| `splash_r` | — | 0,35 | — | — | — |
| `pool_dps` | — | — | — | 10 | 16 |
| `pool_dur` | — | — | — | 4 | — |
| `ramp` | — | — | — | — | 0,12 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Volkan Çağrısı** (`lava_blob`, fiil `spawn_volcano`, olay `entity_attack` — çağrının her vuruşunda)
  - Aşı: **ekler** — `summon` → volkan çağrısı (life 6, period 2,5, blobs 1, reach 2,5, flight 0,6, attack {'family': 'Damage', 'element': 'lava', 'amount': '$lava'}) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Lav Sıçraması** (`splash`, fiil `splash`, olay `impact_area` — alandaki her hedefte)
  - Aşı: **ekler** — `splash` → alan darbesi (shape splash, r 0,35, max_targets 3, frac 0,6) (element ev sahibinden).
  - Kaynak: v4
- **G3 · Çift Püskürme** (`wide_eruption`, fiil `volley`, olay `entity_attack` — çağrının her vuruşunda)
  - Aşı: **ekler** — `volley` → çift atış (n 2, range 2, frac 0,65, carry_host evet) (element ev sahibinden).
  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: blobs.
  - Kaynak: v4
- **G4 · Lav Birikintisi** (`lava_pool`, fiil `leave_field`, olay `field_enter` — alana girişte)
  - Aşı: **ekler** — `pool` → yer alanı (kind lava_pool, r 0,45, dur 4, field_charge_cap 3, merge_owner_cell evet, native {'family': 'Damage', 'element': '@element', 'amount': '$pool_dps'}, delivery event_position) (element ev sahibinden).
  - Kaynak: v4
- **G5 · Kızışan Krater** (`heating_crater`, fiil `ramp_attack_rate`, olay `entity_attack` — çağrının her vuruşunda)
  - Aşı: **dönüştürür** — ev sahibi durumuna cadence_ramp $ramp, cadence_step_s 2, cadence_cap 0,6 (durum yoksa `imprint`).
  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: ramp, ramp_every.
  - Kaynak: v4

> Notlarım:

### 2.11 Golem (`golem`)
*Golem çağrısı → taş deri → zemin darbesi → önleme → deprem adımı.*  
Tür: golem · element: fiziksel · rol: summon · satın alma: summon

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hp` | 60 | 75 | 90 | 110 | 135 |
| `punch` | 6,1 | 13,6 | 23 | 47 | 85 |
| `life` | 10 | 11 | 12 | 14 | 15 |
| `armor` | — | 0,1 | 0,15 | 0,2 | 0,25 |
| `slam_r` | — | — | 0,7 | — | — |
| `slam_every` | — | — | 2 | — | — |
| `intercept` | — | — | — | 0,4 | — |
| `quake` | — | — | — | — | 1 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Golem Çağrısı** (`golem_punch`, fiil `spawn_golem`, olay `entity_attack` — çağrının her vuruşunda)
  - Aşı: **ekler** — `summon` → golem çağrısı (hp 60, life 10, attack_s 1, speed 1,8, slam_r $slam_r, slam_every $slam_every, slam_grounded_only evet, slam_stagger_dur 0,25, attack {'family': 'Damage', 'element': 'physical', 'amount': '$punch'}) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Taş Deri** (`stone_skin`, fiil `guard`, olay `defense` — golem hasar aldığında)
  - Aşı: **ekler** — `guard` → koruma (pct 0,1, dur 3, ally_only evet) (element ev sahibinden).
  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: gelen hasar.
  - Kaynak: v4
- **G3 · Zemin Darbesi** (`ground_slam`, fiil `slam`, olay `impact_area` — alandaki her hedefte)
  - Aşı: **ekler** — `slam` → alan darbesi (shape ground_slam, grounded_only evet, every 2, every_scope node, r 0,7, frac 0,8, stagger_dur 0,25) (element ev sahibinden).
  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: slam_r, slam_every, slam_grounded_only, slam_stagger_dur.
  - Kaynak: v4
- **G4 · Önleme** (`intercept`, fiil `intercept`, olay `defense` — golem hasar aldığında)
  - Aşı: **ekler** — `intercept` → önleme (r 0,8, dur 2,5, hold_dur 0,4, ally_only evet) (element ev sahibinden).
  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: intercept.
  - Kaynak: v4
- **G5 · Deprem Adımı** (`quake_step`, fiil `traveling_wave`, olay `impact_area` — alandaki her hedefte)
  - Aşı: **ekler** — `quake` → ilerleyen dalga (shape strip, length 1,6, width 0,45, speed 3,2, front_width 0,35, frac 0,6) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

### 2.12 Kovan (`hive`)
*Kovan çağrısı → üreme → sürü odağı → sürü aktarımı → ana kovan.*  
Tür: hive · element: fiziksel · rol: summon · satın alma: summon

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `life` | 10 | 11 | 12 | 14 | 16 |
| `bite` | 4,2 | 8,2 | 11,6 | 16,5 | 25 |
| `beetles` | 2 | — | 3 | 4 | 5 |
| `initial_beetles` | 2 | 2 | 2 | 2 | 2 |
| `bite_s` | 1 | 1 | 1 | 1 | 0,5 |
| `brood` | — | 1 | — | — | — |
| `focus` | — | — | 1 | — | — |
| `relay` | — | — | — | 1 | — |
| `mother` | — | — | — | — | 0,85 |
| `mother_speed` | — | — | — | — | 0,15 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Kovan Çağrısı** (`beetle_bite`, fiil `spawn_hive`, olay `entity_attack` — çağrının her vuruşunda)
  - Aşı: **ekler** — `summon` → kovan çağrısı (life 10, beetles 2, spawn_s 1,5, initial_beetles 2, bite_s 1, speed 2,5, attack {'family': 'Damage', 'element': 'physical', 'amount': '$bite'}) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Üreme** (`brood`, fiil `reproduce`, olay `spawn` — doğuşta (0,3 karo))
  - Aşı: **ekler** — `brood` → öldürmede (child_event evet, range 1,5, frac 0,8) (element ev sahibinden).
  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: brood.
  - Kaynak: v4
- **G3 · Sürü Odağı** (`swarm_focus`, fiil `focus`, olay `mark` — işaretlendiğinde)
  - Aşı: **ekler** — `focus` → durum (status focus, dur 3) (element ev sahibinden).
  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: focus.
  - Kaynak: v4
- **G4 · Sürü Aktarımı** (`swarm_relay`, fiil `relay`, olay `entity_attack` — çağrının her vuruşunda)
  - Aşı: **ekler** — `relay` → aktarım (range 2,5, network_ttl 4, frac 0,75) (element ev sahibinden).
  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: relay.
  - Kaynak: v4
- **G5 · Ana Kovan** (`mother_hive`, fiil `spawn_support`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `command` → komuta alanı (r 1,5, dur 3, mult 0,85, ally_only evet, dedupe_by_uid evet) (element ev sahibinden).
  - Ev sahibinde aynı türden çağrı varsa onu değiştirir: mother.
  - Kaynak: v4

> Notlarım:

### 2.13 Mana (`mana`)
*Mana sifonu → hasat vuruşu → mana işareti → mana yankısı → kristalleşme.*  
Tür: projectile · element: mana · rol: economy · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 5 | 11 | 24 | 52 | 115 |
| `siphon` | 0,2 | 0,23 | 0,26 | 0,47 | 0,53 |
| `income_cap` | 3 | 5 | 10 | 21,5 | 26 |
| `harvest` | — | 2 | — | — | — |
| `mark_pct` | — | — | 0,1 | 0,15 | 0,2 |
| `mark_dur` | — | — | 4 | — | — |
| `echo` | — | — | — | 2 | — |
| `crystal` | — | — | — | — | 0,2 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Mana Sifonu** (`mana_siphon`, fiil `siphon_actual_damage`, olay `projectile_hit` — her isabette)
  - Aşı: **ekler** — `siphon` → mana sifonu (siphon 0,2) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Hasat Vuruşu** (`harvest`, fiil `mark_on_hit`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `harvest` → durum (status harvest, dur 3, mana 2) (element ev sahibinden).
  - Kaynak: v4
- **G3 · Mana İşareti** (`mana_mark`, fiil `shared_damage_mark`, olay `status_apply` — durum her uygulandığında)
  - Aşı: **ekler** — `mark` → durum (status mana_mark, mark_pct 0,1, r 1, dur 4) (element ev sahibinden).
  - Kaynak: v4
- **G4 · Mana Yankısı** (`mana_echo`, fiil `spread_mark`, olay `death` — öldüğü an)
  - Aşı: **dönüştürür** — ev sahibi durumuna echo_n $echo, echo_range 1,2, echo_fresh evet (durum yoksa `micro_mark`).
  - Kaynak: v4
- **G5 · Kristalleşme** (`crystallize`, fiil `mana_stone`, olay `death` — öldüğü an)
  - Aşı: **dönüştürür** — ev sahibi durumuna crystal_chance $crystal (durum yoksa `micro_mark`).
  - Kaynak: v4

> Notlarım:

### 2.14 Rüzgâr (`wind`)
*Hava kesiği → kavuşma → ters akım → rüzgâr tüneli → hortum.*  
Tür: projectile · element: rüzgâr · rol: control · satın alma: default

| Sayı | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 4,8 | 8 | 16 | 30 | 60 |
| `gather_radius` | — | 0,8 | 0,9 | 1 | 1,1 |
| `gather_dist` | — | 0,22 | 0,26 | 0,3 | 0,34 |
| `current_radius` | — | — | 0,7 | 0,8 | 0,9 |
| `current_dist` | — | — | 0,1 | 0,12 | 0,14 |
| `current_dur` | — | — | 1,5 | — | 2 |
| `current_tick_s` | — | — | 0,5 | — | — |
| `stream_length` | — | — | — | 1,6 | 2 |
| `stream_speed` | — | — | — | 2 | — |
| `stream_front_width` | — | — | — | 0,15 | — |
| `stream_frac` | — | — | — | 0,3 | 0,35 |
| `vortex_radius` | — | — | — | — | 1,1 |
| `vortex_dist` | — | — | — | — | 0,1 |
| `vortex_dur` | — | — | — | — | 2 |
| `vortex_tick_s` | — | — | — | — | 0,5 |
| `vortex_frac` | — | — | — | — | 0,15 |

**Yetenekler** (açıldığı grade; açıklama o grade'in sayılarıyla):

- **G1 · Hava Kesiği** (`wind_hit`, fiil `hit`, olay `projectile_hit` — her isabette)
  - Aşı: **ekler** — `hit` → hasar (element wind, amount 4,8) (element ev sahibinden).
  - Kaynak: v4
- **G2 · Kavuşma** (`confluence`, fiil `path_gather`, olay `forced_move` — itildiğinde)
  - Aşı: **ekler** — `gather` → yolda yakınsama (element @element, route_radius 0,8, dist 0,22, anchor event_progress, exclude_seed evet, carry_host hayır, delivery event_position) (element ev sahibinden).
  - Kaynak: v4
- **G3 · Ters Akım** (`countercurrent`, fiil `route_current`, olay `field` — alanın içindekilere (her sn))
  - Aşı: **ekler** — `current` → yer alanı (element @element, kind route_current, shape route_band, r 0,7, route_radius 0,7, dur 1,5, tick_interval 0,5, tick_slot current, route_flow …, carry_host hayır, native , delivery event_position) (element ev sahibinden).
  - Kaynak: v4
- **G4 · Rüzgâr Tüneli** (`wind_tunnel`, fiil `path_stream`, olay `retarget` — ulaşılan her yeni hedefte)
  - Aşı: **ekler** — `stream` → yol tüneli (element @element, length 1,6, speed 2, front_width 0,15, direction -1, frac 0,3, carry_host evet, delivery event_position) (element ev sahibinden).
  - Kaynak: v4
- **G5 · Hortum** (`vortex`, fiil `route_vortex`, olay `field` — alanın içindekilere (her sn))
  - Aşı: **ekler** — `vortex` → yer alanı (element @element, kind route_vortex, shape route_band, r 1,1, route_radius 1,1, dur 2, tick_interval 0,5, tick_slot vortex, route_flow …, carry_host evet, frac 0,15, native , delivery event_position) (element ev sahibinden).
  - Kaynak: v4

> Notlarım:

