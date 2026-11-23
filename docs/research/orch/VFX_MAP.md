# RuneCraft Uyarlanabilir VFX Motoru ve Kod Haritası (Araştırma Raporu — Raund 2)

Tarih: 2026-11-22  
Kapsam: Salt-okunur VFX mimari analizi, GPU parçacık tamponları, stil anahtarları, savaş tarafı VFX çağrı haritası, aşı/mod (crafting modes) bağlam akışı ve uyarlanabilir anime tarzı VFX motoru uygulama planı.  
Bağlayıcı Referanslar: `docs/DECISIONS.md`, `work/orch/COMMON.md`, `work/r_vfx_map/TASK.md`, `work/r_vfx_map/REVIEW_1.md`.

---

## Yönetici Özeti

Kullanıcı hedefi: Oyun mekanikleri aşı/mod (`MECHANIC_FUSION`, `NATIVE_ATTACK`, `ROOT_REPLACEMENT`) ile biçim ve element değiştirdiğinde (ör. zehir yayılmasının ateşe aşılanarak ateş yayılmasına dönüşmesi), görsel efektlerin (VFX) her bir kombinasyon için tek tek elle üretilmeden otomatik olarak **"Biçim / Geometri = Operatör Ailesi"** ve **"Renk / Doku / Parçacık = Taşınan Element"** kuralıyla uyum sağlaması; ayrıca daha geniş ve etkileyici "impact" tarzı anime hissinin tüm mekaniklere yansıtılmasıdır.

QA Raund 1 incelemesi (`REVIEW_1.md`) doğrultusunda raporda düzeltilen ve derinleştirilen temel mimari bulgular:
1. **Derleyici ve Parite Disiplini**: `_make_op()` fonksiyonu `element` parametresi almaz (10 ayrı noktadan çağrılır); `op` sözlüğüne rastgele anahtar eklemek Python derleyici eşliğini (`rules/python/resolver.py`, `tests/python/compiler_parity.py`) bozar. Zaten derleyicide mevcut olan `op["host_element"]` sunum alanının ve çalışma zamanı `ctx["element"]` bağlamının kullanılması en temiz ve pariteyi koruyan yoldur.
2. **Aşı/Mod Çalışma Zamanı Davranışı**:
   - **Mode B (`NATIVE_ATTACK`)**: Mermi (`vfx.projectile`) ateşlemez; `_invoke_native_attack` (`combat_propagators.gd:359`) doğrudan `attack_ops` çalıştırır. Sarmalayıcısı (`InvokeNativeAttack`) zaten donörün `p.params.element` bilgisini taşır. Konak elementinin yanlışlıkla donör propagatörlerine sızmaması için `_invoke_native_attack` ve `minis.attack_ctx` içinde `ctx["element"]` donör elementiyle ezilmelidir.
   - **Mode C (`ROOT_REPLACEMENT`)**: `validate_root_replacement` gereği A ve B rünleri **her zaman aynı rün kimliğine ve elementine** sahiptir (`ar == br`). Dolayısıyla kök değişimi elementi değil, **`grade`** değerini (`effective_root.grade` vs `rune.grade`) etkiler; kule 3B modeli (`runes/%s_g%d.glb`) ve mermi darbe yoğunluğu donörün seviyesini yansıtmalıdır.
3. **Savaş Tarafı VFX Çağrıları Envanteri**: Eksik olan kule çağırma/kaldırma (`vfx.summon`, `vfx.unsummon`), mini kaldırılışları, sahne sıfırlama (`drop_movers`, `field_end`), ana ölüm döngüsü (`game.gd:618`), VN3 kule gövdeleri (`bodies.gd:190, 245, 248, 342`) ve uzmanlık kancaları (`spec_combat.gd:121, 149`) haritaya eksiksiz dahil edilmiştir. `combat_propagators.gd:189` (`_pierce`)'ın ölü kod olduğu, `combat.gd:801, 805`'in ise yalnızca buz ölümünde şarapnel şartıyla çalıştığı doğrulanmıştır.
4. **Alan, Statü ve Sabit Kodlanmış Görseller**: `CombatFields.make_field()` (`L33`) yanı sıra `_burn_drop_trail()` (`combat.gd:894`), `ash_field()` (`combat_fields.gd:93`) ve `_trailing_drop()` (`combat.gd:923`) doğrudan alan açarak veya yeni bağlam başlatarak element kaybına yol açmaktadır. `vfx_monitor.gd:_statuses()` çalışma zamanı durum elementini okumayıp JSON tablosuna bakmakta, `imprint` durumunu filtrelemekte; `mana_mark` durum kaydı ise `"element"` alanı içermediğinden bulaşma anında mor arcane yerine poison rengine düşmektedir.

---

## 1. VFX Mimarisi: API'ler, GPU Havuzları, Stil Anahtarları ve Kapsam Tabloları

### 1.1. Modüler Yapı ve Dosya Dağılımı

- **`scripts/vfx.gd`** (Ana VFX Düğümü — `Node3D`):
  - `game.gd:337` üzerinde başlatılan ana görselleştirici.
  - Hareketli mermileri/nesneleri (`movers`), bağlantı şeritlerini (`links`), kozmetik parçacıkları (`fx`), zemin alanlarını (`field_nodes`) ve uçuşan metin/sayıları (`floaters`) yönetir.
  - `kit` (`scripts/vfx/vfx_kit.gd`) aracılığıyla GPU parçacıklarına ve `Styles` (`scripts/vfx/vfx_styles.gd`) aracılığıyla JSON stillerine erişir.
- **`scripts/vfx/vfx_styles.gd`** (`RefCounted`):
  - `res://data/vfx_styles_v1.json` dosyasını işlem başına bir kez yükler (`PATH`, `L5`).
  - Statik fonksiyonlar: `element(el)` (`L19`), `has_element(el)` (`L24`), `color(el, key)` (`L29`), `layers(el, key)` (`L43`), `family(kind)` (`L48`), `quality(name)` (`L52`), `status(kind)`, `death(cause)`, `event(name)`.
- **`scripts/vfx/vfx_kit.gd`** (`Node3D`):
  - Dört adet tek-çizim-çağrılı (one draw call) GPU MultiMesh ring buffer'ını barındırır (değişken bildirimleri `L47-50`, kurulum `setup()` içinde `L137-140`):
    - `add`: "Sparks" (`P_ADD`, kapasite 4096, additive parıltılar).
    - `soft`: "Smoke" (`P_SOFT`, kapasite 1024, yumuşak duman, `render_priority = -1`).
    - `ground`: "Ground" (`G_ADD`, kapasite 448, zemin additive dekal/şok dalgaları, `render_priority = -1`).
    - `ground_soft`: "GroundSoft" (`G_SOFT`, kapasite 224, zemin yanık/gölge dekalı, `render_priority = -2`).
  - Havuzlanmış örgü sistemi (`_pool` — `take()`, `release()`, `L466-513`): `crystal`, `spike`, `rock`, `dome`, `band`, `swirl`, `crescent`, `slash`, `impact`.
  - Şader materyalleri önbelleği (`_energy`, `_ribbon`, `_glow` — `L53-55`; `energy_mat()`, `ribbon_mat()`, `glow_mat()`, `aura_mat()`, `lit_mat()`).
  - Katman Yorumlayıcısı: `play(layers, at, el, o)` (`L244-321`).
  - AN10 gövde yarıçapı disiplini: `envelope()`, `reset_extent()`, `limit(kind)`.
- **`scripts/vfx/vfx_batch.gd`** (`MultiMeshInstance3D`):
  - GPU üzerinde tek çizim çağrısında binlerce parçacık/dekal çizen halka tampon (ring buffer).
  - `alive(t)` (`L53-55`): Meşguliyet kontrolü.
  - `emit()` (`L58-67`): Serbest parçacık üretimi (dünya konumu, hız, ivme, drag, wobble, ömür, boyut, şekil indeksi, tohum, renk).
  - `decal()` (`L70-76`): Zemin dekalı üretimi (merkez, yönelim/yaw, çap, ömür, şekil indeksi, tohum, renk, özel parametre).
- **`scripts/vfx/vfx_monitor.gd`** (`RefCounted`):
  - Her kare düşman durumlarını (`_statuses()`, `L125-165`), kalkanları (`_shield()`), auraları (`_aura()`), destek yeteneklerini (`_support_cast()`), kale darbesini (`_castle()`), kule şarjını (`_towers()`) ve zemin alanlarını (`_fields()`, `L324-363`) izleyip periyodik görsel parçacıklar üretir.
  - `kinds_of(e)` (`L50-64`): Aktif durumları filtreler; `Styles.status(s)` boş olmayanları alır ve `priority` sırasına dizer.
- **`data/vfx_styles_v1.json`**:
  - `elements`: 12 element (`fire`, `ice`, `electric`, `poison`, `water`, `physical`, `light`, `blood`, `arcane`, `impact`, `lava`, `shield`).
  - `families`: `hit`, `area`, `burst`. Anime impact frame kartları (`impact` 8 kollu yıldız, `slash` konik kesim).
  - `statuses`: 17 durum kaydı (`priority`, `element`, `shape`, `visual`).
  - `deaths`: 8 ölüm reçetesi (`poof`, `ash`, `shatter`, `melt`, `spark`, `blood`, `crystal`, `boss`).
  - `events`: 14 genel oyun olayı (`spawn`, `boss_spawn`, `castle_hit`, `punch`, `trap_set`, vb.).
- **`data/vfx_coverage_v1.json`**:
  - Üst düzey anahtarlar: `schema`, `version`, `doc`, `abilities` (65), `statuses` (26), `enemies` (7), `tower_classes` (6), `composition` (7). *(Not: `deaths` üst düzey bir anahtar değildir; ölümler `data/vfx_styles_v1.json` içindedir).*
  - `tests/test_vfx_system.gd:27-52` Doğrulama Kısıtları:
    - `Styles.has_element(r.element)` ve `cov.abilities[a.id]` kaydı `"implemented"` olmalıdır (toplam 65 ability).
    - Tüm `spec.statuses` (26 durum), `cov.statuses` içinde yer almalı ve `Styles.status(s)` satırına veya `frozen` istisnasına sahip olmalıdır.
    - Tüm düşman türleri (7) ve kule sınıfları (6) eksiksiz haritalanmalıdır.
    - Katmanlardaki her bir `layer`, `shape` ve `mesh` adı `vfx_kit` tarafından tanınmalıdır (`_scan_layers`).

---

### 1.2. `scripts/vfx.gd` API Envanteri ve Doğrulanmış Satır Numaraları

| Fonksiyon | Satır | Parametreler | Görevi ve Savaş Entegrasyonu |
| :--- | :--- | :--- | :--- |
| `projectile` | `L416` | `(from, target, el, rune_id, cb, timing_from)` | Temel saldırı mermisi (lob, spiral, spin, wake, muzzle). |
| `beam` | `L437` | `(a, b, el)` | Işın kuleleri / lazer saldırısı; `_family("hit")` çağırır. |
| `link` | `L452` | `(a, b, el, verb)` | İki nokta arası bağ (ışın, lav topu, mermi, ark, yıldırım). |
| `add_bolt` | `L493` | `(a, b, el, life, jag, w)` | Elektrik ark/çatallanması üretir. |
| `_family` | `L504` | `(kind, at, el, o)` | Operatör ailesi üst katmanını (anime impact frame) çalar. |
| `area` | `L509` | `(at, r, el)` | Zemin alan patlaması; `_family("area")` çağırır. |
| `burst` | `L524` | `(at, el, scale)` | Eşik patlamaları (overload, rupture, kırılma); `_family("burst")` çağırır. |
| `tick` | `L535` | `(e, el)` | DoT durum darbesi (küçük vuruş pulsu). |
| `death` | `L554` | `(e)` | Düşman ölümü (sebep ve element kontrolü). |
| `puff` | `L578` | `(at, c: Color)` | Küçük duman pufu (ıslak-ateş sönmesi). |
| `freeze` | `L593` | `(e, _dur)` | Buz kabuğu (translucent ice shell). |
| `stun` | `L613` | `(e)` | Sersemletme yıldızları. |
| `mark` | `L623` | `(e, r, dur)` | Mana işareti torus halkası ve dönen elmas. |
| `ring` | `L637` | `(at, c, r)` | Genişleyen halka dekalı / şok dalgası. |
| `push` | `L647` | `(e)` | İtme su dalgası (sabit su efekti). |
| `shard` | `L655` | `(from, target, i, el, to)` | Uçan kristal/kaya parçacığı. |
| `meteor` | `L672` | `(at, delay, cb)` | Göktaşı düşüşü ve zemin telegrafı. |
| `mini_meteor` | `L698` | `(at)` | Küçük göktaşı çarpması. |
| `summon` | `L720` | `(rel, pos, sc, owner)` | Çağrılan birim (volcano, golem, hive, bug). |
| `summon_health` | `L744` | `(n, fraction, hit)` | Çağrılan birim sağlık göstergesi/darbe tepkisi. |
| `unsummon` | `L792` | `(n)` | Çağrılan birimin kaybolması. |
| `eruption` | `L810` | `(at)` | Volkan püskürmesi. |
| `lava_blob` | `L817` | `(from, target, flight, cb)` | Uçan lav topu. |
| `punch` | `L834` | `(n)` | Golem yumruğu / böcek ısırığı sarsıntısı. |
| `focus` | `L853` | `(e)` | Odaklama işareti (kırmızı elmas ve zemin halkası). |
| `field_start` | `L874` | `(f: Dictionary)` | Hücre zemin alanı başlatma (`shaders/field_blob.gdshader`). |
| `field_end` | `L911` | `(f: Dictionary)` | Hücre zemin alanını sonlandırma ve duman pufu. |
| `damage_number` | `L926` | `(e, amount, el)` | Hasar sayısı ve gövde darbe aksanı (`_accent`). |
| `float_text` | `L958` | `(at, text, c, size)` | Serbest uçuşan metin (mana/taş ödülleri). |
| `drop_movers` | `L1035` | `()` | Sahne sıfırlamada hareketlileri temizler. |

---

### 1.3. Katman Yorumlayıcısı (`vfx_kit.gd:play`) ve Desteklenen Katman Türleri

`play(layers, at, el, o)` (`L244`), JSON stil tablolarındaki katman listesini yorumlar:
1. **`flash`** (`L284-295`): Hedef veya dünya koordinatında anlık ışık parlaması (`ADD_SHAPES` veya yumuşak karışım).
2. **`burst` / `soft`** (`L296-297`, `_burst` `L323-373`): Parçacık saçılımı. Hız, sürüklenme (drag), yerçekimi ve yön vektörü destekler.
3. **`decal` / `soft_decal`** (`L298-311`): Zemin izi / şok dalgası (`GROUND_ADD`: shock, flash, cracks, frost, splash, ripples, runes, telegraph, wave, dashes, hexagram; `GROUND_SOFT`: scorch, dustring, wet, shadow).
4. **`mesh`** (`L312-314`, `_mesh_layer` `L522-579`): Havuzdan çekilen 3B modeller (`dome`, `band`, `swirl`, `slash`, `impact`, `spikes`, `rocks`).
   - `slash` ve `impact` katmanları (`L538-552`): Kameraya bakan Blender-CLI anime impact kartlarıdır. Hedef gövde boyutuna göre dinamik ölçeklenir (`b` veya `R`).
5. **`arcs`** (`L314-321`): Zemin veya hedef etrafında rastgele elektrik arkları üretir (`vfx.add_bolt`).

---

## 2. Savaş Tarafındaki Tüm VFX Çağrılarının Eksiksiz Haritası

Aşağıdaki tabloda oyunun tüm savaş mantığında (`scripts/combat.gd`, `combat_propagators.gd`, `combat_fields.gd`, `combat_geometry.gd`, `combat_statuses.gd`, `minis.gd`, `summon_runtime.gd`, `tower.gd`, `game.gd`, `bodies.gd`, `meta/spec_combat.gd`) yer alan **83 aktif VFX çağrısı**, ait olduğu operatör ailesi, geçilen element/renk ve **sabit kodlanmış (hardcoded) durumlar** listelenmiştir:

| Dosya:Satır | Bulunduğu Fonksiyon | Operatör / Mekanik Ailesi | Çağrılan VFX API | Geçilen Element / Renk | Sabit Kodlanmış Değer Var mı? |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `combat.gd:133` | `reset()` | Lifecycle / Cleanup | `vfx.drop_movers` | (Parametresiz) | **Hayır**: Sahne temizliği. |
| `combat.gd:140` | `reset()` | Lifecycle / Field | `vfx.field_end` | `field` (sözlük) | **Evet**: `f` içindeki element okunmaz; `_el_of` sabit haritasına bakar. |
| `combat.gd:723` | `deal()` | Status / Payload | `vfx.damage_number` | `"shield"` | **Evet**: Kalkan hasarı rengi `"shield"` olarak sabitlenmiştir. |
| `combat.gd:741` | `deal()` | Status / Payload | `vfx.damage_number` | `element` | **Hayır**: Hasar veren element dinamik aktarılır. |
| `combat.gd:765` | `deal()` | Status / Payload | `vfx.damage_number` | `element` | **Hayır**: Hasar veren element dinamik aktarılır. |
| `combat.gd:801` | `kill()` | Death / Shard | `vfx.shard` | (Parametresiz) | **Koşullu Buz**: `L790` gereği yalnızca buz ölümü ve `shards > 0` şartında çalışır; varsayılan `el := "ice"`. |
| `combat.gd:805` | `kill()` | Death / Shard | `vfx.shard` | (Parametresiz) | **Koşullu Buz**: Yalnızca buz ölümü ve `shards > 0` şartında çalışır; varsayılan `el := "ice"`. |
| `combat.gd:983` | `move()` | Status Tick | `vfx.tick` | `str(v.element)` | **Hayır**: DoT kaydındaki element kullanılır. |
| `combat.gd:1034` | `push()` | ForceMove | `vfx.push` | (Parametresiz) | **Evet**: `vfx.push()` içinde `"water"` elementi sabit kodlanmıştır (`L649`). |
| `combat.gd:1311` | `_link()` | Link (Propagator) | `vfx.link` | `str(P.get("element", "blood"))`, fiil: `"bağ"` | **Kritik Sorun**: `"bağ"` fiili `vfx.link`'teki `elif` zincirine uymadığı için **mor elektrik arkına** düşer! |
| `combat_propagators.gd:147` | `_chain_transfer()` | ChainTransfer | `vfx.link` | `el`, fiil: `"seker"` | **Kritik Sorun**: `"seker"` fiili `vfx.link`'te eşleşmez; `el` yoksayılır ve **mor elektrik** çizilir. |
| `combat_propagators.gd:189` | `_pierce()` | Pierce (Ölü Kod) | `vfx.link` | `"light"`, fiil: `"ışın deler"` | **Ölü Kod**: `propagate()` (`L58`) Pierce'ı `CombatGeometry.pierce_v4`'e yönlendirir; bu satır çalıştırılmaz. |
| `combat_propagators.gd:197` | `_area_impact()` | AreaImpact | `vfx.area` | `el` | **Hayır**: `carry_element` sonucu aktarılır. |
| `combat_propagators.gd:223` | `_spawn_fragments()` | SpawnFragments | `vfx.shard` | `el` | **Hayır**: `carry_element` sonucu aktarılır. |
| `combat_propagators.gd:228` | `_spawn_fragments()` | SpawnFragments | `vfx.shard` | `el` | **Hayır**: `carry_element` sonucu aktarılır. |
| `combat_propagators.gd:238` | `_multi_impact()` | MultiImpact | `vfx.mini_meteor` | (Parametresiz) | **Evet**: `mini_meteor()` doğrudan `"impact"` / `"lava"` kullanır. |
| `combat_propagators.gd:262` | `_fork()` | Fork | `vfx.link` | `el`, fiil: `"çatal"` | **Kritik Sorun**: `"çatal"` fiili `vfx.link`'te `else`'e düşer ve **mor elektrik arkı** üretir. |
| `combat_propagators.gd:274` | `_line_or_wave()` | Line / Wave | `vfx.link` | `el`, fiil: `"çatlak"` | **Kritik Sorun**: `"çatlak"` fiili `vfx.link`'te `else`'e düşer ve **mor elektrik arkı** üretir. |
| `combat_propagators.gd:276` | `_line_or_wave()` | Wave | `vfx.area` | `el` | **Hayır**: `carry_element` sonucu aktarılır. |
| `combat_propagators.gd:303` | `_ring()` | ExpandingRing | `vfx.area` | `el` | **Hayır**: `carry_element` sonucu aktarılır. |
| `combat_propagators.gd:327` | `_replay()` | Replay | `vfx.area` | `el` | **Hayır**: `carry_element` sonucu aktarılır. |
| `combat_propagators.gd:347` | `_volley()` | Volley | `vfx.lava_blob` | (Parametresiz) | **Evet**: Her voleybol atışı `"lava"` topu olarak sabit kodlanmıştır! |
| `combat_propagators.gd:389` | `_relay()` | Relay | `vfx.link` | `el`, fiil: `"aktarım"` | **Kritik Sorun**: `"aktarım"` fiili `vfx.link`'te `else`'e düşer ve **mor elektrik arkı** üretir. |
| `combat_propagators.gd:420` | `_meteor_fall()` | MeteorFall | `vfx.meteor` | (Parametresiz) | **Evet**: `vfx.meteor()` doğrudan `"impact"` / `"lava"` kullanır. |
| `combat_propagators.gd:427` | `_meteor_fall()` | MeteorFall | `vfx.mini_meteor` | (Parametresiz) | **Evet**: `mini_meteor()` doğrudan `"impact"` kullanır. |
| `combat_fields.gd:71` | `add_field()` | CreateGroundField | `vfx.field_start` | `f` (sözlük) | **Evet**: `f` içinde element gitmez; `vfx._el_of(f.kind)` yalnızca 4 sabit ada bakar. |
| `combat_fields.gd:110` | `update_fields()` | CreateGroundField | `vfx.field_end` | `f` (sözlük) | **Evet**: `vfx._el_of(f.kind)` yalnızca 4 sabit ada bakar. |
| `combat_geometry.gd:43` | `expanding_ring()` | ExpandingRing | `vfx.area` | `el` | **Hayır**: Çağırandan gelen `el` aktarılır. |
| `combat_geometry.gd:64` | `traveling_wave()` | TravelingWave | `vfx.link` | `el`, fiil: `"dalga"` | **Kritik Sorun**: `"dalga"` fiili `vfx.link`'te `else`'e düşer ve **mor elektrik arkı** üretir. |
| `combat_geometry.gd:137` | `scattered_impacts()` | ScatteredImpacts | `vfx.area` | `el` | **Hayır**: Çağırandan gelen `el` aktarılır. |
| `combat_geometry.gd:161` | `area_impact_v4()` | AreaImpact | `vfx.area` | `el` | **Hayır**: Çağırandan gelen `el` aktarılır. |
| `combat_geometry.gd:232` | `pierce_v4()` | Pierce (Aktif Yol) | `vfx.link` | `el`, fiil: `"ışın deler"` | **Kısmen**: `"ışın"` anahtar kelimesiyle `beam` şeridi açar; renk `el`'dir. |
| `combat_geometry.gd:274` | `angle_split_fork()` | Fork / Prism | `vfx.link` | `el`, fiil: `"çatal"` | **Kritik Sorun**: `"çatal"` fiili `vfx.link`'te `else`'e düşer ve **mor elektrik arkı** üretir. |
| `combat_statuses.gd:84` | `apply_status()` | ApplyStatus (focus) | `vfx.focus` | (Parametresiz) | **Evet**: `vfx.focus()` içinde `"blood"` materyali sabit kodlanmıştır (`L854`). |
| `combat_statuses.gd:88` | `apply_status()` | ApplyStatus (mana_mark)| `vfx.mark` | (Parametresiz) | **Evet**: `vfx.mark()` içinde `"arcane"` materyali sabit kodlanmıştır (`L633`). |
| `combat_statuses.gd:99` | `apply_status()` | ApplyStatus (stun) | `vfx.stun` | (Parametresiz) | **Evet**: `vfx.stun()` içinde `"physical"` ve sarı renk sabitlenmiştir (`L620`). |
| `combat_statuses.gd:116` | `apply_status()` | ApplyStatus (cold nova)| `vfx.area` | `"ice"` | **Evet**: Soğuk nova alanı doğrudan `"ice"` olarak sabit kodlanmıştır. |
| `combat_statuses.gd:133` | `apply_status()` | ApplyStatus (charge) | `vfx.burst` | `el` (`p.element` veya electric) | **Hayır**: Parametredeki element kullanılır. |
| `combat_statuses.gd:207` | `threshold_counter()`| ThresholdCounter | `vfx.burst` | `el` (`p.element` veya arcane) | **Hayır**: Parametredeki element kullanılır. |
| `combat_statuses.gd:234` | `apply_dot()` | Status Interaction | `vfx.puff` | `Color(0.9, 0.95, 1.0)` | **Evet**: Islak-yanma dumanı rengi sabit kodlanmıştır. |
| `combat_statuses.gd:365` | `rupture()` | Threshold / Rupture | `vfx.burst` | `v.element` (veya blood) | **Kısmen**: `v.get("element", "blood")` varsayılanı kan rengidir. |
| `combat_statuses.gd:394` | `freeze()` | CC / Freeze | `vfx.freeze` | (Parametresiz) | **Evet**: `vfx.freeze()` içinde `"ice"` kabuğu sabit kodlanmıştır (`L599`). |
| `combat_statuses.gd:542` | `dot_tick()` | DoT Tick | `vfx.tick` | `str(v.element)` | **Hayır**: DoT kaydındaki element kullanılır. |
| `combat_statuses.gd:568` | `spread_on_death()` | DeathStatusTransfer | `vfx.link` | `str(v.get("element", "poison"))`, fiil: `"bulaşma"` | **Kritik Zaafiyet**: `mana_mark` durumunda `"element"` alanı olmadığı için `"poison"` rengine düşer! |
| `combat_statuses.gd:591` | `echo_on_death()` | DeathStatusTransfer | `vfx.link` | `str(v.get("element", "arcane"))`, fiil: `"yankı"` | **Kritik Sorun**: `"yankı"` fiili `vfx.link`'te `else`'e düşer ve **mor elektrik arkı** çizer! |
| `combat_statuses.gd:618` | `copy_death_status()`| ApplyStatus | `vfx.mark` | (Parametresiz) | **Evet**: `vfx.mark()` içinde `"arcane"` sabittir. |
| `minis.gd:62` | `_node()` | Summon Spawn | `vfx.summon` | `rel` yolu | **Kısmen**: Element model yolundan türetilir (`_summon_el`), konak elementini görmez. |
| `minis.gd:89` | `_spawn_one()` | Meteor | `vfx.meteor` | (Parametresiz) | **Evet**: Sabit göktaşı efekti. |
| `minis.gd:168` | `step()` | Summon Eruption | `vfx.eruption` | (Parametresiz) | **Evet**: Sabit lav püskürmesi. |
| `minis.gd:180` | `step()` | Summon Projectile | `vfx.lava_blob` | (Parametresiz) | **Evet**: Sabit lav topu. |
| `minis.gd:201` | `step()` | Summon Mark | `vfx.focus` | (Parametresiz) | **Evet**: Sabit kan odaklaması. |
| `minis.gd:243` | `_strike()` | Summon Attack | `vfx.punch` | (Parametresiz) | **Evet**: `vfx.punch()` içinde `"physical"` olay şablonu sabittir (`L850`). |
| `minis.gd:288` | `quake()` | Golem Quake | `vfx.area` | `"physical"` | **Evet**: Golem sarsıntı adımı doğrudan `"physical"` olarak sabitlenmiştir! |
| `minis.gd:342` | `_remove()` | Summon Despawn | `game.vfx.unsummon` | `m.node` | **Hayır**: Varlık yok edilişi. |
| `minis.gd:344` | `_remove()` | Summon Despawn | `game.vfx.unsummon` | `m.bug` | **Hayır**: Varlık yok edilişi. |
| `minis.gd:349` | `_remove()` | Summon Despawn | `game.vfx.unsummon` | `child.bug` | **Hayır**: Varlık yok edilişi. |
| `summon_runtime.gd:97` | `ground_slam()` | Golem GroundSlam | `vfx.area` | `damage[0].element` veya `"physical"` | **Kısmen**: Hasar dizisi boşsa doğrudan `"physical"`'e düşer. |
| `tower.gd:432` | `_deliver()` | Basic Attack (Beam) | `vfx.beam` | `rdef.element` | **Hayır**: Temel saldırı elementi kullanılır. |
| `tower.gd:481` | `_fire()` | Basic Attack (Beam) | `vfx.beam` | `el` (`rdef.element`) | **Hayır**: Temel saldırı elementi kullanılır. |
| `tower.gd:510` | `_bolt()` | Basic Attack (Bolt) | `vfx.projectile` | `el`, `rune.rune` | **Hayır**: Mermi tipi ve elementi dinamik aktarılır. |
| `tower.gd:532` | `_meteor()` | MeteorCall | `vfx.meteor` | (Parametresiz) | **Evet**: Sabit göktaşı düşüşü. |
| `tower.gd:558` | `_volcano()` | Summon Spawn | `game.vfx.summon` | `"summons/volcano.glb"` | **Kısmen**: Volkan modeli çağrılır; element `_summon_el` ile `"lava"` seçilir. |
| `tower.gd:564` | `_volcano()` | Summon Despawn | `game.vfx.unsummon` | `entity.node` | **Hayır**: Varlık silinişi. |
| `tower.gd:578` | `_volcano()` | Volcano Eruption | `vfx.eruption` | (Parametresiz) | **Evet**: Sabit volkan püskürmesi. |
| `tower.gd:585` | `_volcano()` | Volcano Attack | `vfx.lava_blob` | (Parametresiz) | **Evet**: Sabit lav topu. |
| `tower.gd:599` | `_golem()` | Summon Spawn | `game.vfx.summon` | `"summons/golem.glb"` | **Kısmen**: Golem modeli çağrılır; element `"physical"` seçilir. |
| `tower.gd:606` | `_golem()` | Summon Despawn | `game.vfx.unsummon` | `entity.node` | **Hayır**: Varlık silinişi. |
| `tower.gd:627` | `_golem()` | Summon Despawn | `game.vfx.unsummon` | `n` | **Hayır**: Varlık silinişi. |
| `tower.gd:639` | `_golem()` | Golem Punch | `vfx.punch` | (Parametresiz) | **Evet**: Sabit fiziksel yumruk. |
| `tower.gd:656` | `_hive()` | Summon Spawn | `game.vfx.summon` | `"summons/hive.glb"` | **Kısmen**: Kovuk modeli çağrılır; element `"physical"` seçilir. |
| `tower.gd:663` | `_hive()` | Summon Despawn | `game.vfx.unsummon` | `entity.node` | **Hayır**: Varlık silinişi. |
| `tower.gd:680` | `_hive()` | Hive Focus | `vfx.focus` | (Parametresiz) | **Evet**: Sabit kan odaklaması. |
| `tower.gd:723` | `_spawn_beetle()` | Summon Spawn | `game.vfx.summon` | `"summons/bug.glb"` | **Kısmen**: Böcek modeli çağrılır; element `"physical"` seçilir. |
| `tower.gd:731` | `_clear_beetles()` | Summon Despawn | `game.vfx.unsummon` | `b.node` | **Hayır**: Varlık silinişi. |
| `tower.gd:750` | `cleanup()` | Summon Despawn | `game.vfx.unsummon` | `entity.node` | **Hayır**: Kule temizliğinde varlık silinişi. |
| `tower.gd:761` | `_legion_step()` | Summon Despawn | `game.vfx.unsummon` | `entity.node` | **Hayır**: Lejyon döngüsünde varlık silinişi. |
| `game.gd:618` | Enemy loop | Death (Root Trigger)| `vfx.death` | `e` (düşman) | **Kısmen**: `death(e)` statü önceliğine göre element seçer (`L554-562`). |
| `bodies.gd:190` | `chain` | VN3 Body Attack | `vfx.beam` | `_el(t)` | **Hayır**: Kule elementiyle zıplayan lazer çizilir. |
| `bodies.gd:245` | `_hit()` | VN3 Body Attack | `vfx.beam` | `_el(t)` | **Hayır**: Kule elementiyle lazer çizilir. |
| `bodies.gd:248` | `_hit()` | VN3 Body Attack | `vfx.projectile` | `_el(t)`, `rune.rune` | **Hayır**: Kule elementi ve rünüyle mermi ateşlenir. |
| `bodies.gd:342` | Death Wave | VN3 Body Payload | `vfx.ring` | `Color(0.75, 0.95, 0.55)` | **Evet**: VN3 gövde ölüm şok dalgası sabit açık yeşil renklidir. |
| `meta/spec_combat.gd:121` | `poison_mark()`| Poison Threshold | `vfx.mark` | (Parametresiz) | **Evet**: Zehir eşiğinde `vfx.mark` sabit `"arcane"` mor elmas çizer. |
| `meta/spec_combat.gd:149` | `poison_death()`| Contagious End / Plague| `vfx.link` | `"poison"`, fiil: `"bulaşma"` | **Hayır**: Zehir elementi açıkça geçirilir. |

---

## 3. Aşı / Mod (Crafting Modes) ve Bağlam (Context) Akışı İncelemesi

### 3.1. Üç Üretim Modunun Derleme Mimarisi (`scripts/rune_modes.gd` & `scripts/rune_lib.gd`)

1. **Mode A (`MODE_MECHANIC_FUSION` — Mekanik Füzyonu / Klasik Aşı)**:
   - Derinlik $\ge 1$ ve seçilen kabiliyet G2..G5 arasındadır (`is_g1_pick == false`).
   - Donör rünün kabiliyeti konak operatörün slotuna (`attack`, `impact`, `then`, `mark`, `nova`, `discharge`, `rupture`, `infect`, `echo`, vb.) eklenir.
   - `rune_lib.gd:1016` (`_compile_graft`): Konak ründen `host.get("element", r.element)` alınır.
   - Derleyicide `rune_lib.gd:1057, 1068, 1103` satırlarında sunum ve açıklama amaçlı `op["host_element"] = element` yazılmaktadır (`rune_describe.gd:76, 297` bunu kullanır). Ancak bu alan serileştirilmez ve yalnızca graft op'lara yazılır.
   - Operatörün kendisi `op.rune` bilgisini (`L620`) taşır; ancak `AreaImpact`, `Fork`, `ChainTransfer` gibi propagatörler derleme anında dinamik bir element parametresine sahip değildir.
2. **Mode B (`MODE_NATIVE_ATTACK` — Doğal Saldırı Aşısı)**:
   - Derinlik $\ge 1$ ve donörün G1 kabiliyeti seçilmiştir (`is_g1_pick == true`).
   - `rune_lib.gd:850` (`_compile_native_attack`): Donörün kendi rün tanımı (`src.rune`) ve kendi elementi (`str(r.element)`) ile tam doğal saldırı ops ağacı derlenir ve bir `wrapper` (`InvokeNativeAttack` `L940`, `MeteorFall` `L898` veya `Summon*` `L916`) içine sarılır.
   - **Kritik Olgusal Düzeltme**: Mode B bir mermi (`vfx.projectile`) **ateşlemez**! `_invoke_native_attack` (`scripts/combat_propagators.gd:359-370`), sarmalanan `attack_ops` listesini doğrudan `cb.run_event(attack_ops, target, at, nc)` ile çalıştırır ve `nc["carried"] = []` yapar (`L365`).
   - Donör sarmalayıcısı `p.params.element` bilgisini zaten üzerinde taşır. Eğer bağlam seviyesinde `ctx["element"]` aktarılacaksa; `_invoke_native_attack` (`scripts/combat_propagators.gd:364`) ve `minis.attack_ctx` (`scripts/minis.gd:404`) içinde `nc["element"]` alanı donörün kendi elementiyle ezilmelidir. Aksi takdirde Mode B propagatörleri yanlışlıkla donörün elementi yerine konak kulenin elementini devralır!
3. **Mode C (`MODE_ROOT_REPLACEMENT` — Kök Değişimi)**:
   - Derinlik 0'da `node.has("root_replacement")` olduğunda devreye girer.
   - **Kritik Olgusal Düzeltme**: `scripts/rune_modes.gd:138` (`validate_root_replacement`) kuralı:
     ```gdscript
     if ar != br:
         return {"ok": false, "reason": "root_family_mismatch"}
     ```
     kontrolüyle farklı rünlerin kök değişimine girmesini engeller. Yani A ve B **her zaman aynı rün kimliğine ve elementine** sahiptir!
   - Dolayısıyla `scripts/tower.gd:159` (`rdef = game.spec.runes[rune.rune]`) kule atışının elementinde bir bozulmaya yol açmaz; A ve B zaten aynı elementtedir.
   - Mode C'de `effective_root(rune)` eksikliğinin gerçek görsel etkisi **element değil, `grade` üzerindedir**!
     - `scripts/tower.gd:162`: `rune_node = GLB.instance("runes/%s_g%d.glb" % [game.color_id(rune.rune), int(rune.grade)])` kule üzerindeki 3B modeli yüklerken `rune.grade`'e bakar.
     - `scripts/vfx.gd:421`: Temel mermi darbe yoğunluğu ve şader parametreleri `int(m.get("grade", 1))` üzerinden ölçeklenir.
     - Kök değişimi yapıldığında kule görseli ve mermi şiddeti, içteki A rününün yüksek seviyesini (`effective_root.grade`) değil, dış kabuk B rününün seviyesini yansıtır.

---

### 3.2. Savaş Çalışma Zamanında Bağlam (`ctx`) ve Taşıyıcı (`carry`) Durumu

Savaş anında bir olay tetiklendiğinde veri akışındaki kritik darboğazlar:

1. **`ctx` Nesnesi (`scripts/combat.gd:175-184`)**:
   ```gdscript
   func ctx_new(tower_id: int, gen := 0, budget = null, power := 1.0) -> Dictionary:
       return {"gen": gen, "budget": ..., "power": power, "carried": [], "tower": tower_id, ...}
   ```
   - `ctx` içinde `ctx.element` (veya `ctx.el`) alanı hiç tanımlanmamıştır. `child_ctx()` kopyalama yaparken de element aktarmaz.
2. **Taşıyıcı (`carry`) ve Propagatör Eleman Çözümlemesi (`scripts/combat_propagators.gd:507-514`)**:
   ```gdscript
   static func carry_element(carry: Array, natives: Array = []) -> String:
       for o in natives + carry:
           if o.family == "Damage":
               return o.params.element
       for o in carry:
           if o.family == "ApplyStatus":
               return {"burn": "fire", "poison": "poison", "slow": "ice", "cold": "ice", "bleed": "blood", "wet": "water"}.get(o.params.status, str(o.params.get("element", "arcane")))
       return "electric"
   ```
   - Fonksiyon `ctx` parametresi almaz (`scripts/combat_propagators.gd:53` çağrısı yalnızca `carry_element(carry, natives)` geçirir).
   - `carry` listesinde açık bir `Damage` yoksa ve statü listesinde adı geçmeyen bir statü varsa (ör. `stun`, `prime`, `shred`, `mana_mark`), ya da bir alan/itme/zemin mekaniği taşınıyorsa, fonksiyon kaçınılmaz olarak **`"electric"`** döner!
3. **Alan (Field) Üretiminde Element Kaybı**:
   - `CombatFields.make_field()` (`scripts/combat_fields.gd:33-53`): Üretilen `f` sözlüğüne `element` alanı yazmaz.
   - `_burn_drop_trail()` (`scripts/combat.gd:894-906`) ve `ash_field()` (`scripts/combat_fields.gd:93-98`): `make_field()`'i tamamen atlayıp doğrudan `add_field()` çağırır.
   - `_trailing_drop()` (`scripts/combat.gd:923-926`): Yeni bir `ctx_new(...)` açarak mevcut bağlamdaki element bilgisini siler.
   - `vfx_monitor.gd:332-335` (`_fields`): Ortam parçacıkları için `{"fire_trail": "fire", "fire_field": "fire", "lava_pool": "lava"}` sabit sözlüğünü kullanır; aşılı/özelleştirilmiş alanlar ortam parçacıklarını kaybeder.
4. **Durum Auraları (Status Auras) ve `mana_mark`**:
   - `scripts/vfx/vfx_monitor.gd:132-160`: `_statuses()` düşmandaki `e.st[key]` kaydının çalışma zamanındaki `element` alanını okumaz! Her zaman `Styles.status(s).element` statik tablosuna bakar.
   - `imprint` statüsü `data/vfx_styles_v1.json` içinde tanımlı değildir; bu yüzden `kinds_of()` (`vfx_monitor.gd:61`) `imprint` durumunu tamamen yoksayar.
   - `scripts/combat_statuses.gd:85-94`: `mana_mark` durum kaydına `"element"` alanı yazılmaz (`e.st[key] = {"op": o, "left": float(p.dur), "tower": int(ctx.tower)}`). Bulaşma (`spread_on_death`, `scripts/combat_statuses.gd:568`) tetiklendiğinde `str(v.get("element", "poison"))` varsayılana düşerek `mana_mark`'ı `"arcane"` yerine `"poison"` renginde yayar!
5. **Kritik `vfx.link()` Zaafiyeti (`scripts/vfx.gd:452-490`)**:
   - `link()` fonksiyonu aktarılan fiil parametresinde Türkçe alt dize araması yapar:
     - `"lav"` $\to$ lav topu mover (`L457`) — sabit `"lava"` rengi ve stili (`L461-462`).
     - `"mermi"`, `"vuruş"`, `"ısırık"` $\to$ mermi mover (`L463`).
     - `"ışın"` $\to$ lazer şeridi (`L469`).
     - `"parça"` $\to$ şarapnel (`L474`).
     - `"durum"`, `"alev"`, `"atla"`, `"bulaşma"` $\to$ organik ark (`L476`).
   - Savaş kodlarından gönderilen `"seker"`, `"çatal"`, `"çatlak"`, `"aktarım"`, `"yankı"`, `"dalga"`, `"bağ"` gibi fiiller bu `if/elif` dallarının hiçbirine uymaz!
   - Kod doğrudan `else` (`L481`) bloğuna düşer: Aktarılan `el` parametresini tamamen yok sayar ve `Styles.element("electric")` kullanarak **mor elektrik zinciri** çizer!

---

## 4. Uyarlanabilir VFX Motoru Öneri Taslağı (Biçim × Element Çözümleyicisi)

### 4.1. "Şekil = Op Ailesi, Renk/Doku = Element" Ayrıştırma Matrisi

Görsel motor iki bağımsız boyutu birleştirerek stili tek bir merkezden çözmelidir:

$$\text{VFX Çıktısı} = \text{Geometri/Şablon}(\text{Op Ailesi}) \times \text{Palet/Parçacık/Doku}(\text{Element})$$

```
                   ┌────────────────────────────────────────────────────────┐
                   │                 OPERATÖR AİLESİ (Şekil)                │
                   │  Hit, Area, Burst, Link/Chain, Link/Arc, Field, Shard  │
                   └───────────────────────────┬────────────────────────────┘
                                               │
                                               ▼
┌─────────────────────────┐        ┌───────────────────────┐        ┌─────────────────────────┐
│     ELEMENT (Renk)      │ ─────► │   STİL ÇÖZÜMLEME      │ ─────► │     VFX MOTORU          │
│ Fire, Ice, Poison,      │        │      MOTORU           │        │ GPU Batches + Shaders   │
│ Electric, Blood, vb.    │        │ (Adaptive VFX Router) │        │ + Anime Impact Frames   │
└─────────────────────────┘        └───────────────────────┘        └─────────────────────────┘
```

#### Stil Çözümleyici Tablosu (Op Ailesi × Element Katmanları)

| Operatör Ailesi | Geometrik Biçim / Şablon (Shape Recipe) | Elementten Gelen Özellikler (Palette & Textures) | Anime "Impact" Hissi Katmanı |
| :--- | :--- | :--- | :--- |
| **`Hit`** (Doğrudan Vuruş / Tekil Hedef) | Küçük flash pulsu + 4 parçacık radyal fırlama (`vfx_styles: families.hit`). | Element `hot` ve `core` renkleri, `spark`/`drop`/`crystal` parçacık şekli. | Gövdeye kilitli dönen **`impact` (8 kollu yıldız kartı)**. |
| **`Area`** (Zemin Alanı / Halka / Çatlak) | Zemin şok dalgası dekalı (`shock`) + radyal zemin sıçraması (`families.area`). | Element `core` ve `mid` renkleri, element şaderi (`vfx_energy.gdshader`). | Merkezde dikey kalkan **`impact` kartı** + yer kabarması. |
| **`Burst`** (Eşik Patlaması / DoT Rupture / Aşırı Yük) | Geniş zemin dekalı + radyal sıçrama + yüksek HDR parlaması (`families.burst`). | Element `hot` ve `body` renkleri, elemente özel patlama parçacığı. | Dünya boyutlu çift **`impact` + 2× `slash` (kesik kartı)**. |
| **`Link_Chain`** (Zincir Atlama / Sıçrama) | Kırık yıldırım şeridi (`kind: bolt`, 2 strand, 2 fork). | Element `core` ve `hot` renkleri (`ribbon_mat` / `ribbon_mix`). | Her atlama hedefinde anlık **`impact` anime parlaması**. |
| **`Link_Arc`** (Bulaşma / Yayılma / Transfer) | Yumuşak dalgalı organik ark (`kind: arc`, jag: 0.22, kalın şerit). | Element `mid` rengi, hedefte element `onset` aurası. | Bulaşmanın ulaştığı her kurbanda **`slash` / `hit` kartı**. |
| **`Link_Beam`** (Işın / Lazer) | Düz yüksek hızlı enerji şeridi (`kind: beam`, ramp destekli). | Element `core` şaderi (`ENERGY_MIX`), element muzzles. | Işının vurduğu noktada sürekli titreşen **`slash` kartı**. |
| **`Field`** (Zemin Alanı / Alev / Asit Göleti) | Organik zemin lekesi (`field_blob.gdshader`) + hücre sınır dekalı. | Element `body_color`, `hot_color` ve periyodik ortam parçacıkları (embers/bubbles). | Alanın ilk açılışında element renkli **zemin şok dalgası**. |
| **`Shard`** (Parçalanma / Sekme Mermisi) | Havuzdan çekilen `crystal` veya `rock` 3B örgüsü + çekirdek izi. | Element `energy_mat` veya `lit_mat` rengi, element izi (`wake`). | Parçanın çarptığı yerde mini **`impact` kartı**. |
| **`Control`** (İtme / Dondurma / Sersemletme) | Dalga / kabuk / dönen taç örgüsü. | Su mavisi, buz kristali, fiziksel sarı veya aşı elementinin tonu. | CC başladığı anda hedef üzerinde **şok halkası**. |

---

### 4.2. Eksik Bilgiyi Taşımak İçin En Küçük Değişiklik Planı (Minimal Invasive Pipeline)

Mevcut mimariyi bozmadan, Python derleyici paritesini (`tests/python/compiler_parity.py`) koruyarak ve Godot 4.7 GL Compatibility sınırları içinde sistemi uyarlanabilir kılmak için gereken **4 adımlı somut uygulama planı**:

#### 1. Adım: Çalışma Zamanı Bağlamında (`ctx`) Element Devamlılığı (`scripts/combat.gd` & `scripts/tower.gd`)
*Derleyicide `_make_op()` imzasını ve `Op` dataclass'ını değiştirmeden*, element bilgisini savaş bağlamında (`ctx`) taşımak hem Python derleyici eşliğini korur hem de tüm propagatörlerin doğru elementi bilmesini sağlar:

1. **`scripts/tower.gd`**:
   - Dosya başına eksik olan `const RuneModes := preload("res://scripts/rune_modes.gd")` eklenir.
   - `set_rune()` (`L158-164`) içinde Mode C için kök çözülür:
     ```gdscript
     var eff_rune = RuneModes.effective_root(rune) if rune != null and rune.has("root_replacement") else rune
     var eff_grade: int = int(eff_rune.grade) if eff_rune != null else int(rune.grade)
     rune_node = GLB.instance("runes/%s_g%d.glb" % [game.color_id(rune.rune), eff_grade])
     ```
   - `root_ctx()` (`L345-350`) içine kulenin elementi yazılır:
     ```gdscript
     ctx["element"] = str(rdef.element) if rdef != null else "physical"
     ```
2. **`scripts/combat.gd`**:
   - `child_ctx(ctx, gen, power)` (`L186-193`) içine:
     ```gdscript
     c["element"] = ctx.get("element", "")
     ```
3. **`scripts/combat_propagators.gd`**:
   - `propagate()` (`L53`) çağrısı güncellenir: `var el := carry_element(carry, natives, ctx)`
   - `carry_element()` fonksiyon imzası ve varsayılan dönüşü güncellenir:
     ```gdscript
     static func carry_element(carry: Array, natives: Array = [], ctx: Dictionary = {}) -> String:
         for o in natives + carry:
             if o.family == "Damage":
                 return o.params.element
         for o in carry:
             if o.family == "ApplyStatus":
                 return {"burn": "fire", "poison": "poison", "slow": "ice", "cold": "ice", "bleed": "blood", "wet": "water"}.get(o.params.status, str(o.params.get("element", "arcane")))
         if ctx.has("element") and str(ctx.element) != "":
             return str(ctx.element)
         return "electric"
     ```
4. **Mode B Yalıtımı (`scripts/combat_propagators.gd` & `scripts/minis.gd`)**:
   - `_invoke_native_attack()` (`combat_propagators.gd:364`):
     ```gdscript
     nc["element"] = str(p.params.get("element", nc.get("element", "")))
     ```
   - `attack_ctx()` (`minis.gd:407`):
     ```gdscript
     ctx["element"] = str(m.get("element", "physical"))
     ```
     *(Bu sayede Mode B donör doğal saldırıları, konak kulenin elementini yanlışlıkla devralmaz).*

#### 2. Adım: Alanlar ve Durumlarda Dinamik Element Bütünlüğü (`combat_fields.gd`, `combat.gd`, `combat_statuses.gd`)
1. **Alanlar (Ground Fields)**:
   - `CombatFields.make_field()` (`scripts/combat_fields.gd:33-53`): Üretilen `f` sözlüğüne `"element": str(ctx.get("element", p.get("element", "")))` alanı eklenir.
   - `scripts/combat.gd:_burn_drop_trail()` (`L898-900`): `tf["element"] = str(v.get("element", "fire"))` eklenir.
   - `scripts/combat_fields.gd:ash_field()` (`L95`): `{"element": "fire"}` eklenir.
   - `scripts/combat.gd:_trailing_drop()` (`L926`): `ctx_new` içine `v.op`'un veya durumun elementini aktarır.
   - `scripts/vfx/vfx_monitor.gd:_fields()` (`L333-335`): Sabit harita yerine `var el: String = str(fn.f.get("element", {"fire_trail": "fire", "fire_field": "fire", "lava_pool": "lava"}.get(kind, "")))` kullanılır.
2. **Durum Auraları ve Bulaşma**:
   - `scripts/combat_statuses.gd:89` (`mana_mark`):
     ```gdscript
     e.st[key] = {"op": o, "left": float(p.dur), "tower": int(ctx.tower), "element": str(p.get("element", "arcane"))}
     ```
   - `scripts/vfx/vfx_monitor.gd:_statuses()` (`L137, L158`): Sabit `Styles.status(s)` elementi yerine öncelikle düşmandaki çalışma zamanı kaydından `e.st[key].get("element", ...)` okunur.
   - `scripts/vfx/vfx_monitor.gd:kinds_of()` (`L61`): `imprint` statüsünün elenmemesi için `Styles.status("imprint")` tanımı yapılır veya `imprint` istisnası eklenir.

#### 3. Adım: `vfx.link()` ve Sabit Görsellerin Çözümlenmesi (`scripts/vfx.gd`)
1. **`vfx.link()` Reformu (`scripts/vfx.gd:452-490`)**:
   - Türkçe fiil aramasındaki eksiklikler giderilir. `"ışın"` lazer, `"lav"` lav topu mover açarken; diğer tüm fiillerde (`"seker"`, `"çatal"`, `"çatlak"`, `"aktarım"`, `"yankı"`, `"dalga"`, `"bulaşma"`, `"bağ"`) aktarılan `el` rengi temel alınır:
     ```gdscript
     # scripts/vfx.gd link() L482-490 düzeltmesi:
     var ch: Dictionary = Styles.element(e2).get("chain", Styles.element("electric").get("chain", {}))
     links.append({"kind": "bolt", "a": a, "b": b, "age": 0.0, "life": float(ch.get("life", 0.3)),
         "c": c, "hot": col(el, "hot"), "el": e2,
         "jag": 0.11 * CONTACT_SCALE, "w": 0.19 * CONTACT_SCALE, "seed": rng.randi(), "pts": [],
         "strands": int(ch.get("strands", 2)), "forks": int(ch.get("forks", 2))})
     if kit != null:
         kit.play(ch.get("contact", []), b, e2, _point_opts())
         _family("hit", b, e2, _point_opts({"intensity": 0.6})) # Anime darbe kartı patlatması
     ```
2. **Sabit Kodlanmış Diğer Noktaların Parametrik Hale Getirilmesi**:
   - `scripts/vfx.gd:461-462` (`link` lav dalı): Sabit `"lava"` yerine aktarılan `el` stilini (`col(el)`, `col(el, "hot")`) destekler.
   - `scripts/vfx.gd:554-562` (`death`): Düşmanın son hasar aldığı veya üzerinde en yüksek öncelikli DoT'un dinamik elementini kullanır.
   - `scripts/vfx.gd:706-718` (`summon`): Aşılı mini-çağrılarda sahibinin kule elementini (`_summon_el(rel, owner_el)`) alır.
   - `scripts/vfx.gd:1171-1176` (`_arrive`): `meteor` ve `blob` varışlarında merminin taşıdığı `m.el` rengiyle alan patlaması ve `_family("area", pos, m.el)` çalar.

#### 4. Adım: Veri Odaklı Aile Genişletmesi (`data/vfx_styles_v1.json` & `vfx_coverage_v1.json`)
`tests/test_vfx_system.gd:27-52` sözleşmesine tam uyumlu olarak:
- `data/vfx_styles_v1.json` içindeki `families` sözlüğüne mevcut `hit`, `area`, `burst` yanına:
  - `link_impact`: Bağlantının (bulaşma/ark/sekme) hedefe ulaştığı andaki anime kartı (`impact` mesh + flash).
  - `spread`: DoT veya statü yayılma anında kaynak düşmandan fırlayan anime şok dalgası (`shock` decal + `slash` mesh).
- `data/vfx_styles_v1.json` içindeki `statuses` sözlüğüne `imprint` tanımı (`priority: 40`, `element: "arcane"`, `shape: "ring"`, `visual: "rings"`) eklenerek `vfx_monitor.gd` izlemesine dahil edilir.
- `data/vfx_coverage_v1.json` dosyasına yeni eklenen kancalar işlenerek test sözleşmesinin yeşil kalması garanti edilir.

---

## 5. Doğrulama ve Kabul Kriterleri Karşılaştırması

| TASK.md Maddesi / İnceleme Kriteri | Rapor Bölümü | Durum ve Karşılama Detayı |
| :--- | :--- | :--- |
| **1. VFX Altyapısı, API'ler, Stil Anahtarları, Havuzlar ve Coverage** | Bölüm 1 | `scripts/vfx.gd` (30 API), `vfx_styles.gd` (L5), `vfx_kit.gd` (4 buffer: L47-50, L137-140, 9 mesh havuzu), `vfx_batch.gd` (emit L58, decal L70), `vfx_styles_v1.json` ve `vfx_coverage_v1.json` (65 ability, 26 status, 7 enemy, 6 class, 7 comp; `test_vfx_system.gd` kısıtları) eksiksiz haritalandı. |
| **2. Savaş Tarafındaki Tüm VFX Çağrıları Haritası** | Bölüm 2 | 11 savaş dosyasındaki **83 çağrının tümü** tabloda satır satır listelendi. `drop_movers`, `field_end`, `vfx.death`, kule çağırma/kaldırma (`summon`/`unsummon`), mini kaldırma, VN3 kule gövdeleri (`bodies.gd`) ve `spec_combat.gd` eklendi; `_pierce`'ın ölü kod olduğu ve `combat.gd:801`'in buz şartı doğrulandı. |
| **3. Aşı/Mod ve Context Eksiklikleri** | Bölüm 3 | Mode A (`host_element` varlığı ve serileşmeme durumu), Mode B (mermi değil `_invoke_native_attack` ve `nc["element"]` ezme ihtiyacı), Mode C (A=B element eşliği ve asıl etkinin `grade` üzerinde olması), alan üretimleri (`make_field`, `_burn_drop_trail`, `ash_field`, `_trailing_drop`), `vfx_monitor` sabitleri ve `mana_mark` element kaybı olgusal olarak kanıtlandı. |
| **4. Öneri Taslağı (Biçim × Element) ve Minimal Değişiklik** | Bölüm 4 | `_make_op` imzasını bozmayan ve Python derleyici paritesini koruyan; `ctx["element"]` tabanlı 4 adımlı minimal invaziv uygulama planı, `carry_element(carry, natives, ctx)` imzası, `vfx.link` renk reformu ve anime darbe hissi entegrasyonu sunuldu. |

---
## Claude değerlendirmesi (22 Kas 08:05)
QA REVIEW_2'nin üç düzeltmesi (minis doğum sözlükleri, Mode B `_meteor_fall` alt bağlamı, Mode C `vfx.gd` derecesi,
`ctx_new` yolları) haklı. §4 Adım 4'teki aile genişletmesinin şekil kısmı Claude C9'da yapıldı (`impact`/`slash`
kartları, `burst` aktör kapsamı). Element akışı (Adım 1–3) → `work/vfx_element_flow` (Neon, `v4_finish`'ten sonra;
aynı savaş dosyalarına dokunduğu için). Kural: `ctx.element` yalnız sunum; oyun izi değişmez.
