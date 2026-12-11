# RuneCraft — Crafting Engine V4
> **SUPERSEDED IN PART:** V4 modes are implemented (`scripts/rune_modes.gd`); the "kodlanmış/oyunda doğrulanmış değildir" status below is stale. K-V4-09 amended 24 Nov for status ops (DECISIONS). Poison G3 rows renamed to corrosion 9 Dec. Historical QA rows below are not silently rewritten.
## Veri odaklı, genişletilebilir ve rün çiftlerine özel koşul içermeyen mekanik füzyon motoru

**Belge türü:** Uygulama mimarisi, karar sözleşmesi, göç ve doğrulama planı  
**Tarih:** 21 Kasım 2026  
**Durum:** **Uygulama için teknik taslak — kodlanmış/oyunda doğrulanmış değildir.**  
**Dayanaklar:** `RUNE_VNEXT_IMPLEMENTATION_REPORT.md` (Rune Kit vNext, 13 aile × 5 = 65 beceri); `CRAFTING_V3.md` (tek seçili beceri + alt graft ağacı, atomik iade); `RuneCraft_65_Yetenek_130_Fuzyon_QA_v2.md`; `RuneCraft_130_Fuzyon_Senaryosu_QA_v2.csv` / `.json`; `RuneCraft_130_Fuzyon_Kalite_Denetimi.md`. Bu belgedeki *öneri* ve *kesin kullanıcı kararı* ayrı işaretlenmiştir.

---

## 0. Yönetici özeti ve tamamlanma tanımı

**Amaç:** Oyuncu, bir yeteneğin başka yeteneğe davranışını aşılayabilsin. G2–G5 aşısında donörün rün kimliği, doğal G1 hasarı veya bütün yükseltmeleri taşınmasın; **yalnız seçilen mekanik**, konağın gerçek olayı ve etkisine uyarlanarak yeni bir davranış üretsin. Örneğin `Bounce + Crater Impact` sekmenin temas noktasında konağın etkisini alan hasarı olarak uygular; meteoru çağırmaz. `Poison Tick + Frost Ring` zehri uzamsal bir halka şeklinde yayar; sırf Buz G5 seçildi diye Chill/Freeze üretmez.

**Mimari başarı:** Yeni 14. rün, beş becerisini mevcut *operatör sözlüğü* ve *tiplenmiş olay sözleşmeleri* ile tanımlayabiliyorsa **eski 13 rüne dair tek satır yeni eşleşme kodu yazılmadan** bunların tümüyle birleştirilebilir. Tamamen yeni ilkel davranış gerekiyorsa **bir kez genel operatör** yazılır; `if rune == ice and host == poison` gibi çift yönlü branch eklenmez.

**Dürüst sınır:** “Bütün rün çiftleri otomatik olarak eğlenceli sonuç verir” kodla tek başına garanti edilemez. Motorun sözü: (1) her geçerli çift tür güvenliğiyle derlenir; (2) etki sessizce kaybolmaz; (3) hangi olay ve etkinin üretileceği önizlenebilir; (4) sırf donor kimliğinden beklenmeyen element/hasar gelmez. Tasarımsal kalite 130 referans senaryo ve oyun testiyle ayrıca değerlendirilir.

**Kaynak QA gerçeği:** 65/65 beceri, 130 yönlü örnek; 47 yakın tekrar adayı ve 19 belirsiz ilk tarama bulgusu, 95 revize açıklama ve 54 ciddi mekanik ayrımı. 130 satırın **32'sinde** açık sözleşme notu var; bunlar otomatik **PASS** sayılamaz.

### Uygulamanın vazgeçilmez invariants'ları

1. **Aynı element değil, aynı davranış operatörü yeniden kullanılır.** Element, hasar/status sahipliği ve gerçek hedef hosttan miras alınır (G2–G5); donörün doğal G1 payload'u taşınmaz.
2. **Üç işlem ayrıdır:** `MECHANIC_FUSION` (G2–G5), `NATIVE_ATTACK` (G1), `ROOT_REPLACEMENT` (aynı aile hazırlanmış tam rün).
3. **G1 saldırısı:** Kaynak rünün o item grade'inde açık **bütün doğal** yetenekleri çalışır; yalnız G1'in altındaki hazır graftlar taşınır, G2–G5 yuvalarına yapılmış üçüncü taraf graftlar taşınmaz.
4. **Tam aktarım:** A'da kullanılan en yüksek beceri seviyesi `max_used_grade` ise taşıyıcı B aynı aileden ve `B.grade >= max_used_grade` olmalı. B kendi kök saldırısını **eklemez**; A'nın açık doğal becerilerini ve bütün hazırlanmış graftlarını tek seferde çalıştırır.
5. **Saldırı başına semantik bir kez:** Her uygun gerçek host tetiği `NATIVE_ATTACK`/`ROOT_REPLACEMENT` için bir saldırı oluşturur; ikinci bir doğal saldırı cooldown'u zorlanmaz. Sık tetiklenme güç dengesi pressure modeliyle ölçülür, meşru tetikler sessizce düşürülmez.
6. **Atalara dönüş yok:** Olay kendi ancestry'sindeki operatör/graft kaynağını tekrar çağırmaz; yeni meşru kök saldırılar engellenmez. VFX kotası gerçek hasar/tetik sayısını azaltmaz.
7. **Eşik gerçek olay sayar:** Freeze, Overload ve Rupture tek AoE'nin aynı düşmana tek temasını üç farklı stack gibi görmez; field tick/enter, hit, threshold, kill, death farklı olaylardır.
8. **Oyuncu varlığı güvenliği:** Graft işlemi, seçilmeyen dalların atomik iadesi, maliyet, inventory kapasitesi, save/load ve migrasyon bozulmaz. Gizli güç/öğe üretimi yoktur.
9. **Aynı Crafting ağacı:** Yeni ekran, ayrı editor veya rün başına özel UX akışı gerekmiyor; mevcut slot/pick/alt ağaç UI semantik metadata ile genişler.

---

## 1. Kaynakta mevcut olan ile yeni gereksinimi ayırma

**vNext raporunda mevcut olduğu bildirilenler:** `scripts/rune_lib.gd` ve `rules/python/resolver.py` derleyicileri; `graft.mode=add|transform`; `under` slotları; `@element` host bağlamı; presssure katsayıları; `scripts/combat.gd`/`scripts/minis.gd` olayları ve sim-time scheduler; lineage; kontrol direnci; Save v11; Developer Lab. Bunların yeni mimaride **yeniden yazılması değil, adaptörlere ayrılıp korunması** hedeflenir. Bu, mevcut yerel çalışma dalında sorunsuz çalıştıklarının yeni doğrulaması değildir.

**V3 ile fark:** V3, donörün seçilen tek becerisini ve o beceriye bağlı graftları taşıyordu. V4'ün ihtiyacı, seçimin anlamını **mod + derleyici sözleşmesi** olarak açıkça taşımak ve mekanik operatörleri hostun tiplenmiş olayıyla birleştirmek. V3'teki legacy tarifi sessiz biçimde yeni modlara çevirmeyin.

**Öncelik sırası:** Bu konuşmadaki en son üç mod kararı > vNext teknik uygulama detayı > eski V3 defaultları > önceki v1 `never_exported` kısıtları. Eski belgelerde MeteorCall veya summon aktarımı yasaklanmış olması artık G1 modu için bağlayıcı değildir; bunun yerine yeni karar ve migrasyon testleri kullanılmalı. QA V2'deki yeni ring/groundslam davranışları ise **öneridir**, kesinleşmiş eski oyun gerçeği değildir.

---

## 2. Rün adından bağımsız çalışma modeli

Motor aşağıdaki dört öğeyi **tiplenmiş veri** olarak ele alır:

| Varlık | Kimlik / veri | Görev |
|---|---|---|
| `RuneDefinition` | `rune_id`, aile, natural grade unlocks, native attack descriptor | Rünün doğal saldırısı ve yetenek kayıtları; element kimliği **yalnız doğal saldırı** için |
| `AbilityDefinition` | `ability_id`, unlock grade, semantic operator, typed operands, constraints, params, slot | Bir **yetenek mekanizmasının** neyi dönüştürdüğü |
| `EventEnvelope` | event ID, owner, root ID, parent ID, lineage, phase, source, targets, payload, time, position, direction | Gerçek savaş olayını temsil eder |
| `EffectEnvelope` | damage/status/field/resource/control/ally effect türleri, stack/counter, element, origin, attribution | Konağın **gerçek çıktısı**; G2–G5 donörü bunu zorla değiştiremez |

### 2.1 Bir olayı minimum bilgilerle tanımlama

Önerilen **şema örneği** (son kod şeması değildir):

```json
{
  "event_id": "evt-482", "root_attack_id": "attack-19", "parent_event_id": "evt-480",
  "owner_tower_id": "tower-3", "ability_instance_id": "slot-root/graft-2",
  "phase": "valid_hit", "timestamp_ms": 7240,
  "target_ids": ["enemy-12"], "position": [8, 5], "direction": [1, 0],
  "hit_uid": "attack-19/contact-4/enemy-12",
  "payload": {"kind": "status", "status_family": "poison", "tick_damage": 11,
              "element": "poison", "stack_owner_id": "tower-3"},
  "lineage": ["ability@a1", "operator@b7"]
}
```

**Kural:** Görsel efekt, sprite, alan mesh'i ve hit VFX `EventEnvelope` üretmek için kanıt değildir. Hasar/temas olayları simülasyonun yetkili katmanından gelir. Graftların element taşıması G2–G5 için `payload` üzerinden hesaplanır; örneğin host `burn` ise `Spread` başka hedefe **burn**, host `poison_tick` ise **poison** taşır.

### 2.2 Olay fazları / semantik türler

`attack_request`, `attack_cast`, `projectile_spawn`, `valid_hit`, `impact`, `area_contact`, `status_apply`, `status_refresh`, `dot_tick`, `field_enter`, `field_tick`, `field_exit`, `threshold`, `movement`, `forced_movement`, `unit_attack`, `unit_damage`, `ally_defense`, `kill`, `death`, `summon_spawn`, `support_aura_tick`.

Genişletilebilir enum/registry kullanılmalı; bir olayın sınıfı ayrı rün ID'sine göre seçilmemeli. Olaylar typed capability de bildirir: `has_target`, `has_world_position`, `has_direction`, `has_status`, `has_damage`, `has_owner_ally`, `is_repeatable`, `can_attribute_kill`, `has_link_graph`.

### 2.3 Mekanik = davranış operatörü; element değil

Örnek genel operatör aileleri:

- **Dağıtım/topoloji:** `ChainTransfer`, `Fork`, `Split`, `Pierce`, `Relay`, `TargetLink`, `TargetPriority`.
- **Geometri:** `PointDisc`, `LocalSplash`, `ExpandingRing`, `TravelingWave`, `GroundImpact`, `LineImpact`, `AreaPulse`.
- **Zamanlama:** `Periodic`, `DelayedReplay`, `Aftershock`, `RepeatVolley`, `RampCadence`, `FieldLifetime`, `StatusRefresh`.
- **Durum:** `ApplyStatus`, `ScaleStacks`, `ScaleIntensity`, `ExtendDuration`, `PrimeStatus`, `ThresholdCounter`, `ControlEffect`, `HealDebuff`, `VulnerabilityMark`.
- **Yaşam döngüsü:** `OnKill`, `OnDeath`, `SpawnPayloadFragments`, `ReapplyMark`, `ReproduceEvent`.
- **Çevre/destek:** `CreateField`, `GuardAlly`, `InterceptThreat`, `SupportAura`, `ResourceConversion`, `ResourceDrop`.
- **Özel saldırı tetikleme:** `InvokeNativeAttack`, `ReplaceRootAttack`; **bunlar yalnız B/C crafting modlarının operasyonlarıdır**, normal G2–G5 füzyonunun genel adları değil.

Bu liste *işlevsel ilkel* kaydıdır. 65 beceri için 65 farklı `if` yazmak gerekmez. Yeni rün mevcut operatörleri ve parametrelerini kullanabilir; yeni geometri/ilkel gerekiyorsa yalnız ilgili **tek handler** eklenir.

---

## 3. Üç crafting modunun kesin sözleşmesi

| Kriter | A: `MECHANIC_FUSION` | B: `NATIVE_ATTACK` | C: `ROOT_REPLACEMENT` |
|---|---|---|---|
| Donör seçim | **Tek G2–G5 ability** | **G1 ability** | **A hazırlanmış tam rün**, **B aynı aile** |
| Doğal G1 damage/element | **Taşınmaz** | **Taşınır** | **A'nınki taşınır** |
| Diğer doğal G2–G5 | **Taşınmaz** | Donör grade'inde açık olanlar **çalışır** | A'da açık olanlar **çalışır** |
| Üçüncü taraf graft | Yalnız seçili ability alt dalı | Yalnız G1 alt dalı | A'nın **bütün açık slotlarının** dalları |
| Native saldırı sahipliği | Konak | Donörün tam saldırısı | A'nın tam saldırısı, B proxy |
| Gerekli ek rün | Hayır | Hayır | **İkinci, aynı aileden B** |
| Grade | Seçilen G2–G5 açık | Gerçek donör item grade'i | `B.grade >= max_used_grade(A)` |
| Zaman | Konak semantiği | Her gerçek tetikte bir native attack | Her gerçek tetikte **bir** A native attack |
| İki saldırı üretimi | Yalnız operatör açıkça çoğaltırsa | Donörün kendi saldırısı + hostun normal olayı (tasarıma göre) | B'nin saldırısı **yerine** A; **asla A+B** |

**Açıklama:** `NATIVE_ATTACK`'in hosta eklenmesi hostun normal hareketini silmez; host tetiği + donör saldırısı aynı ana zincirde var olabilir. `ROOT_REPLACEMENT` ise B'nin kökünde **replace** semantiğidir ve onun doğalı ayrıca çalışmaz. B'nin diğer native upgrade'lerini A'ya fazladan karıştırmak yasaktır.

### 3.1 İki Meteor ile gerçek örnek — kabul senaryosu M-ROOT-001

- **A — Meteor G3:** G2 `Crater Impact` yuvasına `Ice G5 Frost Ring`, G3 `Sky Shrapnel` yuvasına `Poison G1 Poison Tick` aşılanmış olsun. Frost Ring burada **kendi Buz G1 saldırısını/donmasını değil, kraterin host payload'ını** uzamsal yayar. Parçalar zehir payload'u üretebilir; Poison G1 seçimi G1 modu olduğundan bu örnekte gerçekten **Zehir rününün kendi grade'inde native saldırısını** çalıştıracağı unutulmamalıdır. Oyuncunun amacı yalnız parçaların zehir uygulamasıysa Poison G1 yerine zehir etkisinin ayrı bir G2–G5 semantik operatörü veya Poison G1 doğal saldırısının tetiklenmesi açıkça seçilmeli. Bu fark *yanlışlıkla* silinemez.
- **B — Meteor G3 (ikinci fiziksel item):** A, B'nin G1/root davranışına `ROOT_REPLACEMENT` ile devredilir. `B.grade >= 3`. A'nın G2/G3 slotlarındaki graftlar kaybolmaz. B kendi meteorunu ek olarak üretmez.
- **Elektrik G2 Bounce:** B'nin G1'i `NATIVE_ATTACK` olarak sekmeye eklenir. **Her gerçek sekme hit'inde bir A saldırısı**; A'nın doğal G1–G3 yetenekleri ve hazırlanmış alt dalları çalışır. Hasar pressure ve host-event hacmiyle dengelenir; meteor sayısı sekme sayısına eşittir (başka meşru etki yoksa).
- A meteorunun parçalarının ürettiği alt olaylar aynı ata Bounce'u yeniden başlatamaz. Fakat bağımsız bir sonraki gerçek sekme yeniden tetikleyebilir.

**Önemli tutarsızlık / karar:** Kullanıcının eski örneğinde `Sky Shrapnel + Poison G1` “parçalar zehir uygular” diye ele alındı. Yeni kesin G1 kuralında G1 Poison Tick yalnız basit statü kopyalama değil, **Zehir doğal saldırısı**dır. Bu işin bir genel operand-adaptörüyle farklı moda dönüşmesini otomatik varsaymak kuralları bozar. Üretimden önce bunun UX tarifinde, beklenen event trace'inde ve mekanik maliyetinde ayrı kabulü gerekir.

### 3.2 G1'in diğer yuvalara yapılan graftları neden taşımadığı

`Poison Tick` hostuna `Ice G3 G1` eklendiğinde her geçerli tick **Buz G3'ün doğal saldırısı** başlar (G1 buz, G2 Chill, G3 Freeze kendi gerçek koşullarında), fakat Ice G2 ya da G3 yuvalarına başka rünlerle yapılan ek graftlar taşınmaz. Ice G1'in altına hazırlanmış graft varsa taşınabilir. Tam hazırlanmış Ice gerekiyorsa aynı aileden ikinci Ice ile **C işlemi** şarttır.

### 3.3 Çeşitli graft ağacı biçimleri

- Aynı host yeteneğe birden fazla kardeş graft bağlanabilir; dallar birbirinin çocuk mekaniklerini yanlış sahiplenmez.
- G2–G5 seçili yeteneğin **kendi çocuk graftları** taşınır; aynı donor'un başka yuvaları iade edilir.
- C aktarımında A'nın açık bütün yuvaları ve her yuvanın kendi alt dalları taşınır.
- Birden fazla katman aynı prepared root'u taşıdığında compiler her defasında `pick` ve `mode` bilgisini **aynı** tutar; yalnız `depth`, event host ve power context yeniden bağlanır.
- Yaprakların sayısını sabit 5 ile sınırlamayın; veri ağacını dolaşın. İnsan okunabilirliği için UI collapsed/expanded temsili kullanılabilir, yeni ekran gerekmez.

---

## 4. Veri formatı: örnek sözleşme

**Uygulanabilir öneri:** Statik beceri verisini, oyuncuya ait crafting ağacını ve derlenmiş savaş planını ayrı katmanlarda tutun.

### 4.1 Statik beceri tanımı (önerilen şema)

```json
{
  "id": "meteor_area", "rune_family": "meteor", "unlock_grade": 2,
  "native": {"operator": "PointDisc", "payload_source": "native_meteor_impact"},
  "graft": {
    "mode": "mechanic", "operator": "PointDisc",
    "event_selector": ["valid_hit", "impact", "dot_tick", "threshold"],
    "payload_binding": "HOST", "target_binding": "HOST_TARGETS",
    "geometry": {"shape": "disc", "radius_param": "area_r"},
    "requires": ["world_position", "effect_payload"],
    "adaptation_policy": "typed_registry", "unsupported_policy": "EXPLICIT_VALIDATION_ERROR"
  },
  "params": {"area_r": 0.7, "falloff": 0.6}
}
```

`native` ve `graft` **ayrı semantik sözleşmelerdir**. Native Meteor G2 gerçek meteor çarpmasının alanını genişletebilir; aynı yetenek G2 graft olarak başka hosta aktarılınca *meteor çağırmaz*, host etkisini dolu disk alanına yayar. Sayılar yalnız şema örneğidir, mevcut denge verisinin doğrulanmış değerleri değildir.

### 4.2 Craft reçetesi (öneri)

```json
{
  "recipe_version": 12,
  "root_item_id": "electric-7", "root_family": "electric", "root_grade": 2,
  "abilities": [{
    "id": "chain", "grafts": [{
      "mode": "native_attack", "source_family": "meteor", "source_grade": 3,
      "selected_ability": "meteor_strike", "source_item_id": "meteor-B",
      "root_replacement": {
        "mode": "prepared_root", "source_item_id": "meteor-A",
        "source_family": "meteor", "source_grade": 3,
        "abilities_snapshot": "serialized_compound_rune_A"
      }
    }]
  }]
}
```

Bu JSON örneğindeki `abilities_snapshot`, gerçek projede tipli immutable tree referansı/serileştirilmiş alt yapı ile değiştirilebilir. **Döngüsel referans**, kendi item'ını graftlama veya aynı item'ın iki yuvada kullanımı compile öncesi reddedilir. `recipe_version` örnek yeni sürümdür; Save v11'den otomatik v12 geçişi **ancak test edilip onaylandıktan sonra** yapılır.

### 4.3 Çalışma anı / serileştirme sınırı

`RuneDefinition` statik veri; `CraftRecipe` kullanıcı kararı ve öğe sahipliği; `CompiledEffectGraph` geçici runtime; `BattleEvent` zaman damgalı çalışma verisidir. **Runtime graph'ı save'e yazmayın**; reçeteden aynı sonuç deterministik olarak yeniden derlenebilmeli. Reçete ağacının immutable kimliği, çocuk graftları, mode/pick ve ability snapshot sürümü korunmalı; değiştirilemeyen/eski itemler migrasyonla çözümlenmeli.

---

## 5. Derleyici katmanları

### 5.1 Pipeline: parse → validate → bind → lower → normalize → plan

1. **Parse:** `CraftRecipe` ağacı; item/grade, seçilen `ability_id`, crafting mode, graft slotu, bağımlılıklar. Legacy `pickless` açıkça `legacy_bundle` olarak korunur; yeni craftta otomatik uygulanmaz.
2. **Validate:** grade ve aile, item sahipliği, aynı item tüketimi, inventory iadesi, operatör şeması, izinsiz çember, hedef role uyumu. *Tüm değişiklik atomik.*
3. **Resolve semantic host:** Konağın olaylarını, payload tipini, statü ailesini, hedef konumunu, owner/ally kaynaklarını, cadence ve root saldırı kaynağını çıkar.
4. **Bind donor operator:** G2–G5 ise donorun *operator* semantiğini ve parametrelerini konak türüne bağla; donorun natural G1 payload'unu filtrele. G1 ise `InvokeNativeAttack`; C ise `ReplaceRootAttack`.
5. **Lower:** Graft operatörlerinden tipli IR (intermediate representation) / EffectGraph oluştur; parent/child, event subscriptions, output payload, attribution kimlikleri ayrı tutulur.
6. **Normalize:** Çakışan fazlar için sabit işlem sırası, idempotency grupları, sayacı paylaşma politikası, immutable sibling merge, deterministic sort.
7. **Pressure estimate:** vNext'in `N`, `N0`, `R`, ekonomi çarpanı ve derinlik etkisini yeniden hesapla; event sayısını / saldırı sayısını değiştirme.
8. **Plan/preview:** Oyuncuya `her sekmede 1 Meteor A saldırısı`, `3 geçerli temasta Overload`, `zehir halkası` gibi gerçek event-trace önizlemesi; uyumsuzsa işlemden önce gerekçeli hata.

### 5.2 Rün çifti `if/else` yerine handler registry

Godot-benzeri **tasarım pseudocode**:

```gdscript
# Pseudocode: signatures and Registry are design, not drop-in runnable GDScript.
func compile_graft(graft: GraftNode, host: HostContract) -> EffectGraph:
    var mode_handler = CRAFT_MODE_REGISTRY.get(graft.mode)
    assert(mode_handler != null)
    var source = ability_catalog.get(graft.source_ability_id)
    var op_spec = mode_handler.build_operator(source, graft, host)
    var op_handler = MECHANIC_REGISTRY.get(op_spec.operator_id)
    assert(op_handler != null)
    var adapted = ADAPTER_REGISTRY.resolve(op_spec.required_caps, host.capabilities)
    if adapted.is_error():
        return compilation_error(adapted.explain())
    return op_handler.lower(op_spec, host, adapted)
```

**İzin verilen branching:** Operatör türü, event phase, payload type, ally/enemy rolü, adapter yeteneği, craft mode gibi **genel tipe** göre dispatch. **Yasak:** `if donor_rune == "ice" and host_rune == "meteor"`, `match "meteor+electric"` veya kaynak/hedef rune ID eşleştirmeleri. Handlers isimleri rünlerden değil mekanikten türesin (`PointDiscHandler`, `StatusSpreadHandler`).

### 5.3 Tür sözleşmesi ve adaptör politikası

Bir mekanik yalnız `requires` alanı sağlandığında doğrudan bağlanır. Eksik capability varsa **semantik adaptör** seçilir:

| İhtiyaç | Olası genel adaptör | Kabul şartı |
|---|---|---|
| `world_position` | Son valid contact konumu / owner tower konumu | Host semantiğiyle tutarlı ankraj, rastgele dünya merkezi değil |
| `target` | Hit target / infected target / selected target | Olayın gerçek hedefi, hayali hedef değil |
| `direction` | Host projectile heading / path tangent | Yön deterministik ve preview'da görünür |
| `status` | Hostun mevcut status/mark kimliği | Donörden yeni element veya status **uydurulmaz** |
| `counter` | `(source_instance,target,valid_event_kind)` anahtarlı sayaç | Eşik başka bir yetenek gerektirmeden çalışabilir |
| `ally_anchor` | Host summon → kule → kale uygun rol önceliği | Enemy'ye savunma buff'ı uygulanamaz; fallback preview'da açık |
| `link_graph` | Etkiyle işaretli hedeflerden yerel dinamik ağ | Sahte sınırsız ağ kurulmaz; sahiplik/maks. menzil kayıtlı |
| `repeatable_attack` | Tek host event'inden zamanlı tekrar planı | Kendi tekrarının tekrarını sonsuza dek başlatamaz |

**Kritik kural:** Genellik uğruna anlamı olmayan adaptörü sessizce seçmeyin. Otomatik ve anlamlı adaptasyon mümkün değilse craft önizlemesi net hata üretmeli; bir sonraki genel adaptör tasarım toplantısında eklenmeli. Hedef, 65 becerinin üretim kataloğunda görünür **no-op bulunmaması**, bunun geliştirme zamanı garantilenmesidir.

---

## 6. Event routing, hedefleme ve hasar sahipliği

### 6.1 Sahiplik ve element bağlama

- `MECHANIC_FUSION`: `payload.owner` ve `payload.element/status` **host**; `behavior.geometry/timing/topology` **donor operator**. Örn. `Poison Tick + Chain` sonucu sekerek **poison** yayar, elektrik hasarı eklemez.
- `NATIVE_ATTACK`: Donörün doğal attack element, projectile, summon, cooldown-independent *one attack* semantiği; owner = tetikleyen kule, attribution = çağrılan donor alt kaynağı. Host etkisi ayrıca aynen sürer.
- `ROOT_REPLACEMENT`: A'nın statik/natural kimliği, owner kule, B proxy item reference; **B'nin native payload'u yok**.
- `Reapply / copy / share`: gerçek kaynak hasarı bir kez hesaplanır. `actual_damage` ile `estimated_damage` karıştırılmaz; ölüm ve kaynak ödülleri duplicate verilmez.

### 6.2 Hareketli geometri / zaman: ayırt edicilik

Bütün `area` mekanikleri tek `radial_damage()` fonksiyonuna indirilmemeli:

| Operatör | Topoloji ve zaman | Örnekte beklenen fark |
|---|---|---|
| `PointDisc` | Anlık, dolu disk; merkez/dış eşzamanlı | Crater Impact |
| `ExpandingRing` | Zamanla genişleyen ince cephe; hedefe cephe ulaşınca temas | Frost Ring **QA V2 önerisi** |
| `LocalSplash` | Sınırlı yakın alt-bölge/komşu hedefler | Lava Splash |
| `SerialChain` | Bir hit → sıradaki hedef, deterministik seri | Bounce |
| `Fork` | Tek event'ten birkaç paralel dal | Ember Splash/Forked Arc |
| `Split` | Uçuş öncesi yönlere ayrılan taşıyıcı | Prism |
| `GroundImpact` | Zemin kaynaklı darbe, grounded/zemin semantiği | Ground Slam **onay bekleyen ayrım** |
| `TravelingWave` | İlerleyen, yönlü cephe | Tide / Quake Step |
| `Field` | Kalıcı alan: `enter`, `tick`, `exit`, `refresh` ayrı | Fire Trail/Lava Pool |
| `Replay / Aftershock` | Aynı payload'u gecikmeyle yeniden örnekler | Backflow/Aftershock; tekrarında self-loop yasak |

### 6.3 Tetik kaynağını gerçek tutma

- Sekmenin *görsel olarak değmesi* `valid_hit` değildir; physics/combat trace'teki gerçek temas sayılır.
- Aynı genişleyen halka bir hedefe tek geçişte bir kez etki eder; yeni bağımsız halka yeni olay kimliği alır.
- `field_enter` ile aynı frame içindeki `field_tick` iki ayrı olaydır; tetik tasarımında hangisinin sayılacağı açıkça beyan edilir.
- `Freeze` ve `Overload` gibi eşikler **aynı hedefte farklı gerçek contact** sayar; status görsel yenilemesi art arda stack üretmez.
- `Contagion` kalan host status stack/süresini aktarır; `Mana Echo` yeni kaynağı/işareti yeniden uygular. Biri diğerinin isim değiştirmiş hali olamaz.
- Ölüm bir kez, kill attribution nedensel olarak yalnız bir kaynak zincirine bağlanır; her dal aynı ölümü farklı kill olarak sayamaz.

---

## 7. Durum, sayaç, kontrol ve kaynak modeli

### 7.1 Ortak status modeli

`StatusInstance = {family, source_instance, owner, target, stacks, intensity, duration, tick_interval, last_valid_contact, lineage}`. `stacks` ve `intensity` ayrı eksen. `Burn` üstünde `Toxic Stacks` seçildiğinde **burn stack** davranışı değişir, yeni poison status zorunlu değildir. `Chill` tek başına yavaşlatır; `Freeze` seçilince kendi `valid_contact` sayacından eşik üretir, başka grade Chill vermek zorunda değildir.

`Wet` gibi elemente özgü önkoşullar için QA V2'nin *host primer* önerisi varsayılan seçenek olabilir; native G1 Su'da gerçek Wet korunur. Bu **onaysız tasarım sözleşmesidir**, rollout öncesi imzalanmalı.

### 7.2 Eşik / Hard CC

`ThresholdCounter` anahtarı **per target + per graft source + olay türü + gerekirse root context** olmalı. 3 geçerli temas → 1 Overload; bir temasın parçacık animasyonları 3 ayrı hit değildir. `control_dur` direnç sistemi var diye perma-CC önlenmiş varsaymayın: çok hızlı valid hit testinde hareket edebilirlik ölçülür. Sorun önce sahte sayaç/tetik hatası olarak araştırılır; ardından denge parametresi tartışılır. Rastgele yeni cooldown/hard-cap eklemeyin.

### 7.3 Sahici ekonomi

Mana Siphon yalnız **realized damage** üzerinden; Crystallize ölüm ve kaynak atamasına göre yalnız bir mantıksal ödül; Harvest Strike sonraki **gerçek** hasara bağlanır. Aynı root attack -> fork -> replay zincirinde kaynak çift sayımı `reward_claim_id`/attribution ile önlenir; yine farklı gerçek hasarların hak ettiği ekonomi olayları korunur. Pressure economy katsayısı ayrı test edilir.

---

## 8. Composition algebra: sıralama, idempotency ve otomatik füzyon

Önerilen kanonik sıralama:

1. **Source/Target Resolve:** Owner, target, position, hit ID, damage/status source belirlenir.
2. **State transforms:** Stack/intensity/prime/cadence/guard/target priority; veri üstünde plan oluşturur, yeni saldırı uydurmaz.
3. **Delivery geometry/topology:** Chain/Fork/Split/Pierce/Disc/Ring/Wave/Field, hedeflerin temas setini üretir.
4. **Payload application:** Hedefe **tek kanonik hit/status transaction** uygular; farklı payload'lar kuralına göre birleşir.
5. **Reactive triggers:** threshold/kill/death/mark/echo/replay/summon; ayrı evreye schedule edilir.
6. **Effects/telemetry:** Gameplay sonucu doğrulanınca VFX/SFX/rapor üretir.

**Bunun üstüne yazılı sözleşme:** kardeş graftların konum sırası sonuçları değiştirmemeli. Bir operatörün çıktısı bilinçli olarak diğerinin girdisi olacaksa parent-child bağıyla yazılmalı; **kardeşlerin listede önce/sonra olması gizli avantaj oluşturmamalı.** İki aynı tip `Modify` varsa order-independent merge (`max`, `sum`, `multiply`, `set`) her operatör tanımında belirtilir. İki `Replace` aynı çıkışa yarışırsa sonuncuyu sessizce seçmeyin; conflict kuralı veya compile error.

Aynı graft ağacını farklı edit sırasıyla kuran iki oyuncu, semantik olarak aynı grafı oluşturduysa aynı event trace üretmelidir. Tohumla random farklılıklar için seed ve operator sort key kararlı kalır.

### 8.1 Birleşim imzası

`signature = (mode, donor_operator_id, host_event_kind, host_payload_family, geometry, temporal_policy, anchor_role, output_payload_family)`.

Bu imza rün adına bağlanmaz. QA V2 102 kaba `operator × host event class` imzası saymıştı; bu *mekanik özgünlük kanıtı değildir*. Uygulama sonrası VFX, hedef kümesi, olay sayısı, alan geometrisi ve hasar/kontrol akışından gerçek fark ölçülmeli.

---

## 9. Döngü güvenliği, determinism, performans

**Döngü güvenliği**, çok sayıda meteorun/alanın meşru olmasıyla karıştırılmamalı. Event ancestry mantığı:

- Aynı graph instance kendi ancestor node'una geri çağrı yapamaz; `root_attack_id` + `lineage` korunur.
- Zamanlı `Replay` kendi Replay düğümünü tekrar başlatamaz; başka parent'tan yeni gerçek tetik buna engel değildir.
- `OnDeath` tek ölüm ID'sinden tek lifecycle event oluşturur; death effect'inin başka hedefi öldürmesi **yeni hedefe ait** yeni death event'i doğurabilir. Döngü yalnız aynı ata grafta geri dönüyorsa kesilir.
- Hedef ve field hit identity, `same target + same semantic contact` için doğru zamanda benzersizdir; farklı tick'ler ayrı, aynı tick içi görsel parçalar tek.
- Gereksiz event cancellation ile balancing yapmayın. Olay hacmi yüksekse VFX LOD ve pooled render kullanın; gameplay olaylarını eşdeğer **batch execution** ile işlerken telemetri semantiği kaybolmasın.
- Aşırı olay üreten stres testinde simülasyon yavaşsa rapor verin; watchdog bütün hesaplamayı sessizce kesmek için kullanılmasın. Gerekirse deterministik zaman dilimlerine bölme/yük yayma yapılır.

**Tahmini basınç modeli:** Eski rapordaki 6 saniyelik effective contact oranı `R = max(1, N/N0)` ve `damage × R^-0.45 × 0.9^(depth−1) × Q` başlanıç noktasıdır (sayısal denge onaylanmış değildir). G1'de her sekme bir meteor üretir; **meteor sayısını** azaltmak yerine meteor hasarı ve ekonomi katkısı bu fiilî sıklığa göre dengelenir. Ana kuralı değiştiren gizli `proc chance` ve `minimum cooldown` eklemeyin.

---

## 10. Yeni rün eklendiğinde otomatik uyumluluk: plugin sözleşmesi

Yeni bir Rune Definition yalnız şunları sunar:

1. `rune_id`, family, grade unlocklar, doğal G1 saldırı üreticisi (mevcut generic carrier arayüzü).
2. G2–G5 için: `operator_id` (katalogdan), `required_capabilities`, `effect_policy`, `geometry`, `temporal_policy`, `target_role`, `params`, `preview` metin şablonu.
3. Doğal/füzyon farkı: `native_ops` **ve** `graft_operator` aynı veride ama ayrı anlam taşır; yeni rün G2 yeteneği G1 hasarı taşıyacak şekilde yanlış işaretlenemez.
4. Lokalizasyon: tüm isim, tooltip ve ortaya çıkan *mekanik adı* semantik yapısına göre üretilir (TR/EN). İsimler hardcoded `electric + poison` birleşimlerinden gelmez.
5. İsteğe bağlı yeni primitive: `IAbilityOperator`, `IHostAdapter`, `IEventMatcher`, `IEffectEmitter` arayüzlerine tek handler; registry'ye eklenir. Eski rune `if` blokları değiştirilmez.
6. Build/import sırasında generated compatibility matrix: yeni rune **G1–G5 × mevcut 65 host ability** (gerekli bağlamlarda daha fazlası); her biri başarılı compile + anlamlı effect veya **açıklamalı incompatibility**. Üretim kabulü için hedeflenen çiftler no-op'a izin vermez; kapsama raporu yayımlanır.

**Örnek yeni mekanik:** “Spore Burst” rünü G3 `DelayedSpread` operatörü ve `status_apply|dot_tick` adaptörünü kullanıyorsa Buz, Ateş, Zehir, Meteor, Golem ve daha sonra eklenecek rünlerde yeni çift kodu olmadan çalışır. Başka bir yerde yeni `orbiting_projectile` fiziği gerekiyorsa bu tek bir yeni **operatör**dür; 13 ayrı entegrasyon değildir.

---

## 11. Kod modülleri ve uygulanacak refaktör sınırları

Aşağıdakiler **önerilen bileşenlerdir**, mevcut repo'da bu adlarda dosyalar var demek değildir.

| Alan | Mevcut kodla ilişki | Refaktör / yeni sorumluluk |
|---|---|---|
| `AbilityCatalog` / schema validation | `data/rune_mechanics_v1.json`, `tools/vnext/build_spec.py` | 65 capability/typed contract ve yeni rune registration |
| `CraftRecipe` / migrate | `scripts/rune_lib.gd`, `scripts/rune_store.gd`, `scripts/save_system.gd` | `mode`, `pick`, grade, root-replacement, atomic branch-return, legacy migration |
| `Compiler` + `SemanticIR` | `scripts/rune_lib.gd`, `rules/python/resolver.py` | parse/validate/bind/lower/normalize/pressure/preview parity |
| `MechanicRegistry` | yeni soyutlama | Her generic operator tek uygulama; hiçbir donor×host ID if'i yok |
| `HostAdapterRegistry` | yeni soyutlama | Payload/capability uyuşmaları ve açık nedenli red |
| `RuntimeEventBus` | `scripts/combat.gd` | Typed event, ordering, hit UID, status context, lineage, deterministic schedule |
| `Unit/Field/Projectile adapters` | `scripts/minis.gd`, `scripts/tower.gd`, field/meteor runtime | Summon/area/projectile davranışları ortak event sözleşmesine çıkar |
| `Rune UI` / tooltip | `ui/craft_table.gd`, ilgili inspector/ring | Üç mod aynı ağaçta, gerçek füzyon preview, maliyet ve iade |
| `DevLab / telemetry` | `scripts/dev/*`, `ui/dev_lab.gd`, test paketleri | 130 oracle, 65 ability smoke, 2-Meteor root chain, performance profili |

**Prensip:** Bir modül taşınmadan önce `code_map`, referans testler ve gerçek mevcut API okunmalı; büyük çaplı yeniden yazımın doğru olduğunu varsaymayın. `RuneDefinition` ve `CompiledEffectGraph` ayrılması sistemin kritik mimari kazancıdır.

---

## 12. Uygulama aşamaları ve çıkış kapıları

| Faz | İş | Kabul kapısı |
|---|---|---|
| **P0 — Mevcut durumun dondurulması** | Aktif branch, baseline Godot/Python testleri, item/save örnekleri, 130 QA satırı ve source revision kaydedilir | Başlangıç test raporu ve güvenli geri dönüş noktası |
| **P1 — Şema ve registry** | Statik ability contract, typed event/effect, handler registry, JSON validator, legacy dönüştürme planı | 65/65 schema doğrulanır, çift ID koşulu sıfır |
| **P2 — Semantik compiler** | G2–G5 host binding + tek picked subtree; `native_ops`/`graft_ops` ayrımı; role adapters | 65 yetenekten seçilen örnekler hem Godot hem Python ile aynı IR üretir |
| **P3 — Üç crafting modu** | `NATIVE_ATTACK`, iki-rün `ROOT_REPLACEMENT`, grade ve inventory transaction | İki Meteor G3 → Electric Bounce senaryosu: tek tam A saldırısı/sekme; B double fire yok |
| **P4 — Runtime operatörleri** | Geometry, field/tick, status/counter, summoned unit, death/kill, currency, order normalization | Her op family deterministic trace, no-op yok, elemental contamination yok |
| **P5 — UI & migration** | Mevcut crafting ağacında mod/pick/konak önizlemesi, engeller, iade; save v11 uyumluluğu | Eski save/recipe round-trip, TR/EN tooltip, mouse & crafting smoke |
| **P6 — 130 senaryo doğrulama** | QA CSV'nin her F-ID'si için fixture, expected event trace ve negative oracle | 130/130 tasarım sözleşmesi netleşmiş, testler PASS veya belgeli tasarım engeli |
| **P7 — Yeni rün simülasyonu** | Projede bulunmayan 14. sahte/test rünü ekle ve 65 host'a karşı derle/oynat | Eski 13 rüne tek satır pair-specific kod yazılmadığı kanıtlanır |
| **P8 — Denge/perf/UX** | Gerçek event throughput, DPS, CC uptime, mana, drops, FPS; çok katmanlı build testleri | Kullanıcı oynanış onayı, beklenen saldırı sayıları ve açık kalan risk listesi |

**Kapı kuralı:** Entegrasyonun sonlarına doğru tests-first değil, **her fazda test + görsel geri bildirim + ölçüm**. Kod tüm testleri geçse bile yeni rünlerle otomatik uyum kanıtı olmadan bitmiş sayılmaz.

---

## 13. Test stratejisi ve gözlemlenebilir oracles

### 13.1 Test fixture biçimi

Her `F001…F130` QA satırına en az:

```json
{
  "scenario_id": "F083", "recipe": "fixture://F083",
  "input": {"seed": 42, "enemy_ids": ["e1", "e2", "e3"], "run_seconds": 10},
  "expected": {
    "operator": "PointDisc", "payload_source": "HOST",
    "forbidden_effects": ["MeteorFall", "donor_native_damage"],
    "event_checks": ["correct_hit_uid", "no_lineage_loop", "deterministic_targets"]
  }
}
```

Örnek şema, F083'ün gerçek test sonuçlarının iddiası değildir. Oracles yalnız `expected_damage` sayısı değil; hedef/konum/hasar türü, olay sırası, farklı hedefte stack, single event attribution, reward idempotency, görsel-sim ayrımı ve save/load sürekliliği içerir.

### 13.2 Zorunlu özel testler

- **T-01 G2/G3 donor id leak:** `Electric Bounce + Crater` → elektrik payload, meteor yok; `Fire Burn + Bounce` → ateş yayılır, elektrik hasarı yok.
- **T-02 iki Meteor:** A G3 G2-Nova/G3-Poison hazırlanmış, B G3 root replace, Electric Bounce üstüne B G1 graft. **1 gerçek sekme = 1 A meteor; B kendisi meteor atmaz**; tüm A dalları korunur; tek spawn root.
- **T-03 grade:** A G5, B G4 **reddedilir** ve inventory sağlam kalır; B G5 geçer. A G3, B G3 geçer. C işlemi G1 ve B'nin G2–G5'ini yanlışlıkla iki kat işlemez.
- **T-04 full graft exclusion:** Donörün G2 slotundaki hazırlanmış graft, normal G1 graftına **gelmez**; C ile **gelir**; G2 seçili graftın kendi child branch'i A ile **gelir**.
- **T-05 Freeze / Overload:** 2 gerçek contact sonrası 0 threshold, 3. sonrası 1; aynı hit'in VFX tekrarında 0 ek sayaç; yeni gerçek hitte yeniden progression.
- **T-06 DoT → Chain:** Yanma tick'i gerçek olay olduğunda ateş/zehir statüsü yayılır, donör Electric G1 hasarı yok.
- **T-07 Poison → Frost Ring / Crater / Splash:** sırasıyla ilerleyen halka / anlık disk / lokal sıçrama; farklı hedef-zaman trace, 1 grafik/1 payload köken.
- **T-08 Chain + Area:** Her sekme noktasında doğru disc; ilk vuruşa veya eski projectile konumuna sabitlenmez.
- **T-09 Status → Contagion vs Mana Echo:** kalan stack transferi ≠ yeni mark uygulaması, iki farklı trace.
- **T-10 Rupture on nonstack host:** donor Bleed üretmeden kendi valid_event_counter'ını kullanır veya açık compile red; silent no-op yok.
- **T-11 Ally-only:** Stone Skin/Intercept/Mother Hive asla düşmanı buff'lamaz; ally/castle fallback görünür.
- **T-12 Field tick:** field enter, frame/render, tick farklıdır; G2 slow ve G3 freeze sayacı gecikmeli aynı hitten üç yük almaz.
- **T-13 Death chain:** doğru kill owner, en fazla gerçek ölüm başına bir death, kaynağı paylaşma yok; yeni farklı hedef ölümü meşru tetik.
- **T-14 Economy:** aynı realized damage yalnız bir kez ManaSiphon/Harvest'a yazılır; Crystallize aynı düşmandan iki ödül üretmez.
- **T-15 Runtime pressure:** 1 bounce → 1 meteor, 8 bounce → 8 meteor (gerçek 8 hit varsa); çarpan hasar/economy değerinde uygulanır, event sayısında değil.
- **T-16 Order independence:** aynı kardeş graftların tersten eklenmesi aynı kanonik olay grafını üretir.
- **T-17 Save roundtrip:** prepared A/B + nested 5+ graft, farklı slotlar; kaydet/yükle sonrası tam aynı sonuç ve item sayısı.
- **T-18 New Rune Day 0:** sahte rün G1–G5, 65 host; registry operatörleriyle runs/preview, eski kodun çift tablosuna hiçbir ekleme yok.
- **T-19 Negative compatibility:** gerçek ally anchor olmayan destek mekanikleri görünür reason + önerilen generic adapter; crash/no-op değil.
- **T-20 Performance:** binlerce gerçek event; determinism, fixed timestep, VFX LOD sırasıyla; frame budget ve gerçek DPS bağımsız ölçülür.

### 13.3 130 testin otomatik üretimi

`RuneCraft_130_Fuzyon_Senaryosu_QA_v2.csv` kolonları (`id`, `donor_ability_id`, `host`, `expected`, `operator_class`, `host_event_class`, `risk_and_required_validation`, `unresolved_contract`, `acceptance_oracle`) temel alınsın. Fikir cümlelerini tek başına hardcoded expected numeric output kabul etmeyin; `expected_event_trace` ayrı fixture olarak oluşturulsun. Önce 32 açık sözleşme için karar kaydedilsin, sonra PASS kriterleri oluşturulsun. 130 / 130 yalnız **design decisions + runtime proofs** varsa PASS olabilir.

---

## 14. QA V2'den kapanmamış 32 sözleşme: önerilen genel çözümler

32 senaryo, aynı kök sorunun iki host örneğini barındırır. Ayrım ve karar önerileri:

| İlgili F-ID | Sorun | Generic çözüm / karar |
|---|---|---|
| F009–F010, F019–F020 | Ring / disc ayırt edilemiyor | `shape=ring`, `expand_speed`, `front_width`, `hit_once_per_wave` sözleşmesi; onay bekliyor |
| F015–F016, F027–F028 | Freeze / Overload sayacı | `valid_hit_uid`, target/source keyed threshold; gerçek kontrol direnci testi |
| F025–F026 | Conductive link kimliği | `TargetLinkGraph` hedef üyeliği + TTL; host etkisiyle bağlanma |
| F043–F044 | Wet kimliği | Native G1 Wet ayrı, G2+ graft `PrimeStatus(HOST)` önerisi; onay bekliyor |
| F049–F050 | Dalga ilerleyişi | `TravelingWave` yön + zamana bağlı front, tek anlık disc değil |
| F077–F078 | Rupture hostta stack yok | `valid_event_counter` bağlama önerisi; donor Bleed eklenmez |
| F089–F090 | Meteor Shower vs Splash | Çok noktalı zamanlı impact ile tek nokta alan hasarı ayrımı |
| F103–F104, F107–F108 | Ally anchor / tehdit | Ally summon → tower → castle fallback; enemy'ye buff yok; preview'da açıklık |
| F105–F106 | Ground Slam kimliği | Ground-contact / grounded target özellikli `GroundImpact` önerisi; onay bekliyor |
| F115–F116 | Focus no target | TargetPriority with explicit fallback (nearest valid) |
| F117–F118 | Relay ağ bağlantısı | Paylaşılan host mark'larından local network, hedef/mesafe/hak sahipliği |
| F119–F120 | Aura stacking | `AuraPolicy` source refresh & anchor; host ally yapı bilgisi gerekir |
| F127–F128 | Mana Echo/Contagion farkı | `ReapplyNewMark` vs `TransferRemainingStatus` açık ayrı operatörler |

**Not:** Yukarıdaki açık konular QA V2 kaynak metninin önerileri olup hepsi otomatik olarak onaylanmış tasarım kararı değildir. Üretim kayıtlarında `DECIDED/PROPOSED` statüsü tutulmalı; onay gerektirenler işlevsiz/yanlış varsayılan implementasyona dönüşmemeli.

---

## 15. Uygulama sırasında yasak anti-pattern'ler

- `if donor == fire && host == poison`, `match host_rune + donor_rune` veya giderek büyüyen pair override dosyaları.
- G2–G5 graftın donör doğal element/hasarını kopyalaması; seçilmeyen grade yeteneklerini otomatik taşımak.
- `NATIVE_ATTACK` ile `ROOT_REPLACEMENT`'ı tek modda karıştırmak; B ve A'nın aynı anda saldırması.
- “No handler” durumunda hiçbir şey yapmadan dönüş; ekran efektini gameplay kanıtı olarak sunmak.
- Mekanikleri yalnız renk değişen `AreaImpact` olarak eşitlemek; ring, disc, splash, chain, fork, field, line, wave arasındaki farkı kaybetmek.
- Legacy save'i güvenlik yedeği ve test olmadan yeni semantiğe zorlamak.
- Tekrarlı gerçek tetikleri gizli chance, event cap veya keyfî cooldown ile yok etmek; performans nedeniyle gameplay eventlerini sessizce düşürmek.
- Kardeş graftların sırasını gizli güç belirleyicisi yapmak; status sayaçlarını görsel hit sayısı üzerinden ilerletmek.
- `G1 source_ability_grade = 1` üzerinden doğal saldırı item grade'ini 1'e düşürmek; C'de B grade kontrolünü atlamak.
- 130 açıklamayı “testler geçti” diye kabul etmek; gerçekten oynanan build ve `expected_event_trace` doğrulaması olmadan kapatmak.

---

## 16. Nihai kabul şartları

**Fonksiyonellik:** 3 craft mode doğru; G2–G5 host element/status bağlama; B ile A tam aktarımı; çok katmanlı/sibling graftlar; kaynak grade; no double spawn; no fake CC stacks; event lineage; atomik inventory; save migration ve determinism.

**Mimari:** Yeni rün için mevcut çiftleri düzenleyen kod gerekmiyor. Genel operatör + adapter + typed schema üzerinden 65 host'a otomatik bağlama. Yeni primitive, yalnız kendi handler'ına ekleniyor. Pair-specific koşul aranması için kaynak kod taraması ve registry denetimi var.

**Doğrulama:** 65/65 schema; 130/130 tasarım oracle / test; 32 açık sözleşme kararı; 2 Meteor uçtan uca senaryosu; Godot/Python compiler parity; runtime telemetry; 14. deneme rünü; TR/EN tooltip; gerçek oyun screenshot ve UI testleri; DPS/CC/economy/perf ölçümü.

**Teslim paketi:** `CRAFTING_V4_ENGINE_SPEC.md`, mapping/dependency tablosu, operator & adapter registry, görsel/etkileşimli crafting önizlemesi, F001–F130 oracle JSON'ları, test raporu, performans çıktıları, save migration notu, yeni rün ekleme rehberi ve açık karar listesi. Bu belge rapordur; bu çıktıların **henüz üretildiği iddia edilmemektedir**.

**Son ilke:** Bir rün yeni eklendiğinde diğer rünler ona özel bir şey bilmek zorunda kalmamalı. Motor mekaniklerin anlamını bilir; rünler bu anlamların yapılandırılmış tarifleridir.


---

## EK A — 65 becerinin mekanik operatör ve host sözleşmesi

Aşağıdaki tablo QA V2 tasarımından **aynen alınmış semantik öneri tablosudur**. Özellikle `Wet`, `GroundImpact`, destek birimi ve halka semantiği gibi satırlar hâlâ karar bekliyor.

| Yetenek | Graft operatörü | Gerekli konak bağlamı | Üretilen davranış | Özellikle korunacak kural |
|---|---|---|---|---|
| Ateş G1 · `fire_hit` | `InvokeNativeAttack` | Konağın gerçek olay tetikleyicisi | Ateş rününün kendi grade’indeki tam doğal saldırısı | Doğal rün kimliği korunur; G1’e bağlı graftlar gelir. |
| Ateş G2 · `burn` | `AddPeriodicPayload` | Geçerli hedefe etki uygulanması | Host elementli periyodik hasar | Yeni ateş statüsü yerine host DoT oluşur. |
| Ateş G3 · `fire_trail` | `CreateField` | Konum taşıyan host olayı | Host etkili kalıcı zemin alanı | Alev yerine konak etkisi zeminde çalışır. |
| Ateş G4 · `ember_splash` | `ForkPayload` | Host temas olayı | Host etkisinin komşu hedeflere saçılan kolları | Ateş türü zorunlu değil. |
| Ateş G5 · `heat_wave` | `AreaPulse` | Host hit/threshold olayı | Host payload çevresel alan halkası | Hasar veya durum hosttan gelir. |
| Buz G1 · `ice_hit` | `InvokeNativeAttack` | Konak olay tetikleyicisi | Buz rününün grade’e bağlı doğal saldırısı | Doğal buz kimliği korunur. |
| Buz G2 · `chill` | `ApplySlow` | Hostun gerçek temas olayı | Hedefte yavaşlatma durumu | Cold Charge/Freeze otomatik değil. |
| Buz G3 · `freeze` | `ThresholdControl` | Hedef başına geçerli host temasları | Eşik sonrası kısa hareketsiz bırakma | Soğuk hasarı yok; sayaç kendi çalışır. |
| Buz G4 · `ice_shards` | `OnDeathFragments` | Host statüsü olan hedefin ölümü | Host payload taşıyan ölüm parçaları | Parça donor buz hasarı taşımaz. |
| Buz G5 · `frost_nova` | `AreaPulse` | Hostun etki olayı veya statü eşiği | Host payload halka alanına yayılır | Freeze ve Chill otomatik aktarılmaz. |
| Elektrik G1 · `electric_hit` | `InvokeNativeAttack` | Hostun gerçek olay tetikleyicisi | Elektriğin açık doğal saldırıları | G1 modunda elektrik kimliği korunur. |
| Elektrik G2 · `chain` | `ChainTransfer` | Host temas/durum olayı | Aynı host etkisi yeni hedefe gider | Zincirin enerji elementi hosttan gelir. |
| Elektrik G3 · `conductive` | `MarkPath` | Konak valid hit | Takip eden host temasını yönlendiren bağlantı işareti | İletim/işaret semantiği kararlaştırılmalı. |
| Elektrik G4 · `overload` | `CountToThreshold + Burst` | Aynı düşmana 3 geçerli host teması | Host tipi patlama + kısa kontrol | Sayaç işlenir; element elektrik olmaz. |
| Elektrik G5 · `fork_arc` | `ForkPayload` | Hostun temas/alan olayı | Host payload iki veya fazla kola ayrılır | Electric G1 gelmez. |
| Zehir G1 · `poison_tick` | `InvokeNativeAttack` | Hostun geçerli olayı | Zehirin grade’e bağlı tam doğal saldırısı | Zehir kendi saldırı kimliğini taşır. |
| Zehir G2 · `toxic_stack` | `IncreaseStatusStacks` | Hostun yenilenebilir statüsü | Host stack sınırı/etkinliği artar | Yeni zehir statusü oluşturulmaz. |
| Zehir G3 · `heal_suppression` | `ModifyHealingReceived` | Hostun durum/işaret olayı | Host durumlu hedefin healing baskısı | Ek zehir hasarı yok. |
| Zehir G4 · `contagion` | `OnDeathSpreadStatus` | Host durumlu hedef ölür | Mevcut host statusü komşu hedefe geçer | Host Burn ise Burn yayılır. |
| Zehir G5 · `resistant_toxin` | `PersistOrRefreshStatus` | Host statusü yenilenir | Host durumunun yenileme dayanıklılığı | Poison türü verilmez. |
| Su G1 · `water_hit` | `InvokeNativeAttack` | Host geçerli olay | Su rününün grade’e bağlı tam doğal saldırısı | G1 modunda doğal Wet/Push açıksa çalışır. |
| Su G2 · `wet` | `PrimeStatus` | Host temas/durum olayı | Konak etkisini hazırlayan hassasiyet işareti | Wet mi generic Prime mı? tasarım kararı açık. |
| Su G3 · `push` | `ForceMove` | Hostun hedef temas olayı | Hedefi yolda zorla hareket ettirme | Hareket Bleed ile doğal ilişkiye girer. |
| Su G4 · `backflow` | `DelayedReplay` | Hostun tekrarlanabilir olayı | Host event bir kez gecikmeli tekrar | Tekrar kendi tekrarını çoğaltamaz. |
| Su G5 · `wave` | `AreaWave` | Host hit/alan olayı | Host payload komşulara dalga şeklinde yayılır | Su hasarı G1 olmadan taşınmaz. |
| Taş G1 · `stone_hit` | `InvokeNativeAttack` | Host gerçek tetik | Taş rününün grade’e bağlı tam doğal saldırısı | Fiziksel darbe kimliği G1 modunda taşınır. |
| Taş G2 · `armor_shred` | `ApplyArmorReduction` | Host temas olayı | Hedef zırhının azaltılması | Fiziksel donor hasarı eklenmez. |
| Taş G3 · `fragments` | `SpawnPayloadFragments` | Hostun etki konumu | Host payload taşıyan parçacıklar | Görsel ve hasar hostta kalır. |
| Taş G4 · `fracture_line` | `LineDelivery` | Host konum/yön olayı | Host etkisinin çizgi boyunca taşınması | Taş elementi yok. |
| Taş G5 · `concussion` | `ApplyStagger` | Hostun hedefe teması | Kısa sersemletme/denge kaybı | Kontrol doygunluğu gözlenir. |
| Işık G1 · `light_beam` | `InvokeNativeAttack` | Host valid event | Işık rününün tam doğal saldırısı | G1 modunda beam, pierce vb. gerçek ışık. |
| Işık G2 · `dazzle` | `AccuracyDebuff` | Host etkisine yakalanan hedef | Hedefin isabet oranı düşer | Işık G1 hasarı eklenmez. |
| Işık G3 · `pierce` | `PierceDelivery` | Doğrultulu host vuruşu | Aynı host payload sonraki hedefleri deler | Projeksiyonsuz host için bağlam adaptörü gerek. |
| Işık G4 · `prism` | `SplitDelivery` | Host vuruşu / taşıyıcı | Host etkisinin geometrik dallara bölünmesi | Işık hasarı taşınmaz. |
| Işık G5 · `illuminate` | `TeamVulnerabilityMark` | Host işaret/teması | Diğer kule hasarına duyarlılık işareti | Işık hasarı G1 dışında yok. |
| Kan G1 · `bleed` | `InvokeNativeAttack` | Host olay tetikleyicisi | Kan rününün grade’e bağlı doğal saldırısı | Kanama hareket hasarı doğal kimliktir. |
| Kan G2 · `intensity` | `IncreaseStatusIntensity` | Hostun mevcut biriken durumu | Host status yoğunluğu ayrı eksende artar | Yeni bleed durumu yok. |
| Kan G3 · `open_wound` | `ExtendStatusOnMove` | Statuslü düşman hareket eder | Host status süresi/etkisi uzar | Kan hasarı zorunlu değil. |
| Kan G4 · `rupture` | `ThresholdBurst` | Host yığın/yoğunluk eşiği | Host hasar türünde tek patlama | Yığın yoksa kaynak-temas sayacı adaptörü. |
| Kan G5 · `arterial_link` | `LinkRealizedDamage` | İşaretli hedeflerin gerçek hasarı | Hasarın bir bölümü bağlı hedefe aktarılır | Soy takibi ikincil hasarın loopunu keser. |
| Meteor G1 · `meteor_strike` | `InvokeNativeAttack` | Host event | Meteor rününün grade’e bağlı bir gerçek saldırısı | G1’de gerçekten meteor düşer. |
| Meteor G2 · `meteor_area` | `AreaImpact` | Host temas konumu | Host hasarı/statusü alan darbesine dönüşür | Meteor çağrılmaz. |
| Meteor G3 · `meteor_fragments` | `SpawnFragments` | Host impact/temas | Host payload parçacıklara ayrılır | Meteor kimliği aktarılmaz. |
| Meteor G4 · `aftershock` | `DelayedRing` | Host hit/threshold olayı | Bir kez gecikmeli host etkili halka | Kendi ata olayını tekrar tetiklemez. |
| Meteor G5 · `meteor_shower` | `DistributedMultiImpact` | Hostun etki olayı | Çok sayıda küçük host tipli darbe | G1 değilse gerçek meteor çağrılmaz. |
| Volkan G1 · `lava_blob` | `InvokeNativeAttack` | Host event | Volkanın grade’e bağlı tam doğal çağrısı | G1 modunda lav ve doğal havuzları çalışır. |
| Volkan G2 · `splash` | `AreaSplash` | Host temas olayı | Host hasarı/durumu kısa menzile sıçrar | Lav elementi gelmez. |
| Volkan G3 · `wide_eruption` | `RepeatVolley` | Hostun tekrarlanabilir saldırısı | Host saldırısının paralel vurma sayısı artar | Summon varsa onun atışında, yoksa host eventinde. |
| Volkan G4 · `lava_pool` | `CreateField` | Konumlu host olayı | Host payloadlı kalıcı zemin | Lav taşımaz. |
| Volkan G5 · `heating_crater` | `RampCadence` | Tekrarlayan host kaynak/etki | Hostun tick/atış sıklığı giderek artar | Doğal volkan gerektirmez. |
| Golem G1 · `golem_punch` | `InvokeNativeAttack` | Host event | Golem rününün doğal çağrısı/saldırıları | G1’de golem gerçekten çağrılır. |
| Golem G2 · `stone_skin` | `GuardAlly` | Hostun müttefik source/summon anchorı | Uygun ally/kaleye savunma etkisi | Düşman güçlendirmesi engellenir. |
| Golem G3 · `ground_slam` | `GroundAreaImpact` | Hostun valid hit/ground olayı | Host etkisi geniş zemin darbesi olur | Golem/taş hasarı gelmez. |
| Golem G4 · `intercept` | `DefensiveInterceptZone` | Müttefik koruma ankrajı | Host tarafında müdahale alanı | Enemy targeta yanlış yönlenemez. |
| Golem G5 · `quake_step` | `TravelingWave` | Host konum + yön | Host payload ileri yürüyen dalga | Golem hareketi gerekmez. |
| Kovan G1 · `beetle_bite` | `InvokeNativeAttack` | Host event | Kovanın grade’e bağlı tam doğal çağrısı | G1’de kovan ve böcekler vardır. |
| Kovan G2 · `brood` | `OnKillChildEvent` | Hostun sahip olduğu gerçek öldürme | Host mekaniği yeni hedefe bir kez çoğalır | Yeni böcek yalnız G1 kovan varsa. |
| Kovan G3 · `swarm_focus` | `FocusTargetPriority` | Hostun mark/target seçim bilgisi | Host çocuk saldırıları öncelikli hedefe yönelir | Kovan birimi gerekmeyebilir. |
| Kovan G4 · `swarm_relay` | `RelayEffect` | İşaretli hedefler/host events | Host payload birbirinden ayrık hedeflere iletilir | Ata tekrar tetikleme engellenir. |
| Kovan G5 · `mother_hive` | `SupportAura` | Ally source/summon/tower | Host etkili destek aurası | Kovan çağrısı yapılmaz. |
| Mana G1 · `mana_siphon` | `InvokeNativeAttack` | Host valid event | Mana rününün grade’e bağlı doğal saldırısı | G1’de kendi mana dönüşümü ve işaretler çalışır. |
| Mana G2 · `harvest` | `HarvestOnNextDamage` | Hostun gerçek hedef işaretlemesi | Sonraki gerçek hasardan kaynak kazanımı | Aynı hasardan ikinci ödeme yok. |
| Mana G3 · `mana_mark` | `SharedDamageResourceMark` | Hostun status/alan işareti | İşaret çevresindeki gerçek hasar mana getirir | Arcane saldırı otomatik eklenmez. |
| Mana G4 · `mana_echo` | `OnDeathCopyHostMark` | Host işaretli hedef ölür | Host status/işaretini başka hedefe aktarır | Mana işareti yalnız host mana ise. |
| Mana G5 · `crystallize` | `OnDeathResourceDrop` | Hostun kaynakla işaretli gerçek öldürmesi | Mana taşı olasılığı/katkısı | Aynı enemy birden fazla taş üretmez. |

---

## EK B — 130 kombinasyonun otomasyon eşleştirmesi

Tüm `F001–F130` senaryoları ve 65 yetenek × 2 host örneği **kaynak** `RuneCraft_130_Fuzyon_Senaryosu_QA_v2.csv` ve `.json` dosyalarındadır; bu belge senaryo açıklamalarını ikinci kez çoğaltmak yerine onlara **kimlik üzerinden** referans verir. Uygulama reposuna test fixture olarak birlikte eklenmelidir.

**Referans karşılaştırma çiftleri:** F019/F084/F093 (ring/disc/splash), F083/F105 (disc/ground impact), F037/F127 (status transfer/mark reapply), F077/F078 (host-counter), F059/F087 (hard CC), F098 (field contact), F001-F130 G1 satırları (ability unlock grade ≠ item grade).

**Kaynak dosyaların statüsü:** Tasarım matrisi ve karar önerileri; şu anda RuneCraft Godot runtime testleri yapılmış yeni V4 uygulaması değildir.
