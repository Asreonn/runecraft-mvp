# RuneCraft — 130 Füzyonun Gerçek Kalite Denetimi ve V2 Mekanik Ayrıştırma
> **SUPERSEDED IN PART:** V4 modes are implemented (`scripts/rune_modes.gd`); the "oyun içi test edilmedi" status below is stale. K-V4-09 amended 24 Nov for status ops (DECISIONS). Poison G3 (`heal_suppression`) rows were renamed to corrosion on 9 Dec. The 130-scenario corpus history below is not rewritten.

**Durum:** Tasarım önerisi; oyun içi test edilmedi. Bu belgede G1/G2–G5/tam aktarma kararları korunur. Amaç 130 satırı yalnız renkle değil, hareket, hedef topolojisi, olay/konum, koşul ve zamanlamayla ayrıştırmaktır.

**Kaynaklar:** `RUNE_VNEXT_IMPLEMENTATION_REPORT.md` (65 beceri vNext kataloğu), `CRAFTING_V3.md`, önceki `RuneCraft_65_Yetenek_130_Fuzyon_Tasarim_Matrisi.md`. Yetenekler kaynaklardan alınmıştır; bu V2’de yeni geometri/olay önerileri uygulanmış oyun mekaniği değildir.

## Kalite denetimi: bulgular

- **Kapsama:** 65/65 donör yeteneği, her biri iki senaryo; 130/130 yönlü eşleşme benzersiz.
- **Temel kusur:** Farklı operatörler, sonuç açıklamalarında çoğu kez yalnız “yakındakilere yayılır” düzeyinde kalmış. Açıkça birbirinin yerine kullanılabilecek örnekler vardı.
- **Başlangıçta incelenmesi gereken:** 47 mekanik yakın-tekrarı, 19 belirsiz/ankraj/eşik senaryosu işaretlendi. Bunlar çakışabilen kümelerdir, toplanmamalıdır.
- **Bu revizyonda:** 95/130 açıklama yeniden yazıldı; bunların 54 tanesinde zamanlama, geometri, tetik veya sonuç mantığı ciddi biçimde ayrıştırıldı.
- **Sınır:** 130 eşleşmenin her biri tamamen yeni bir *çekirdek operatör* üretmiyor. 102 farklı `operatör × konak olay sınıfı` imzası var; bu yalnız kaba otomatik kümeleme. Kaynak-özel gerçek özgünlük ancak Godot telemetrisi ve oynanış testiyle kanıtlanabilir.

### Mekanik türleri birbirinden gerçekten nasıl ayrılır?

| Operatör | Aynı görünen alternatifinden ayrımı | Kesin teknik beklenti |
|---|---|---|
| `SERIAL_CHAIN` | Hedefler **sırayla**, bir sonraki hedef önceki isabetten belirlenir | Sıralı hit + önceki hedef öyküsü |
| `DUAL_FORK` / `SHORT_FORK` | Aynı anda ayrılan **sınırlı kollar**; tüm çevreyi vurmaz | Kollara ayrı hit id, kısıtlı hedef seti |
| `ANGLE_SPLIT` | Projectile **başlangıçta açılı yörüngelere** ayrılır | Yol önceden belirlenir, sekme değildir |
| `EXPANDING_RING` | Çevreye **ilerleyen halka cephesi**; hedef yalnız halka geldiğinde etkilenir | Zamanlı radyus, tek temas per hedef |
| `POINT_IMPACT_DISC` | Tek anda **dolu disk**; merkeze yakın ve uzak eşzamanlı | Anlık yarıçap teması |
| `LOCAL_SPLASH` | Kısa menzilli **yakın sıçrama**, seçilmiş alt bölge | Lokal komşular, gövdeli halka değil |
| `GROUNDED_SHOCKWAVE` | **Zemin ankrajı** ve grounded hedef kuralı (öneri) | Ground-only filtre |
| `TRAVELING_FAN_WAVE` | **Yöne bağlı hareket eden ön cephe** | Farklı mesafeye farklı vurma zamanı |
| `STATIONARY_FIELD` / `FIELD_TRAIL` | İlk sabit konumda **kalıcı** / düşmanı izleyen **hareket izi** | Field life, enter vs tick, owner |
| `DELAYED_EXACT_REPLAY` | İlk saldırının **aynısını tek kez** gecikmeli uygular | Aynı event payload, replay-of-replay yok |
| `DELAYED_RING` | Gecikme sonunda **yeni halka** kurar; aynı event replay değildir | Ring origin + scheduled action |
| `DEATH_STATUS_TRANSFER` | Mevcut **kalan stack/süreyi** aktarır | Miras kalan state, tek ölüm |
| `DEATH_MARK_ECHO` | Yeni hedefte **yeni mark/etki uygulaması** yaratır | Eski stack taşınmaz, yeni uygulama |
| `ON_KILL_OFFSPRING_EVENT` | Ölümden sonra **yeni saldırı olayı** doğurur | Yalnız kill; ölümü tekrar başlatmaz |
| `COUNT_CONTROL` vs `STAGGER` | İlki **eşik dolunca**, ikincisi **temas başına kısa** kontrol | Counter/tolerance ayrı |
| `STACK_SCALING` vs `INTENSITY_SCALING` | İlki stack adedi, ikincisi **stackten bağımsız güç** | İki sayacın birbirine karışmaması |

**Önemli:** Bazı ayrımlar (Frost Ring’in ilerleyen ön cephe olması, Ground Slam’in zemin hedeflemesi vb.) mevcut kaynakta doğrudan garanti edilmiyor. Bunlar kabul edilirse veri odaklı evrensel op parametreleri olarak eklenecek; rün çifti özel `if/else` yazılmayacak.

### Eski listede özellikle zayıf olan örnekler

- **F019 / F084 / F093:** Üçü “zehir çevreye yayılır” diyordu. Şimdi sırasıyla ilerleyen halka, anlık dolu disk, kısa lokal sıçrama.
- **F083 / F105:** İkisi “sekmede elektrik alan hasarı” idi. Şimdi ilki disk, ikincisi zemin-ankrajlı şok. İkinci ayrım onay gerektiriyor.
- **F007 / F067 / F085:** Hepsi parçacık gibi görünüyordu. Şimdi ilk vuruşta kısa sıçrama / atış anında açılı bölünme / uçuş süreli çarpma parçaları.
- **F037 / F127:** İkisi ölümle statü yayılımıydı. Şimdi eski kalan stack aktarımı / yeni işaret kaynağı oluşturma ayrımı var.
- **F077 / F078:** Host’ta doğal intensity/stack olmaması no-op yaratıyordu. Gizli geçerli-olay sayacı + ayrı host payload ile çalışabilir hale getirildi; bu da onay gerektiren tasarım kararı.
- **F025 / F026 / F115 / F117 / F118:** Bağlantı/işaret/relay ön koşulları belirsizdi. Bir genel ağ/mark semantiği önerildi; koşul sağlanmadığında sessizce etkisiz kalmamalı.
- **F001 vb. G1 satırları:** G1 beceri kilit açma derecesi ile kullanılan donörün **gerçek item grade’i** farklıdır. V2 CSV’de ikisi ayrı sütun; tam doğal saldırının grade’i doğru taşınmalı.

### Açık kararlar — uygulamaya geçmeden önce

1. **Kalıtılmış payload:** Bounce/Crater başka rünün altındaysa “elektrik” etiketi sabit olmamalı; ata kökün gerçek element/status’u kullanılmalı.
2. **Mekanik karakteri:** `Frost Ring` büyüyen halka, `Crater Impact` dolu disk, `Tide` ilerleyen dalga, `Ground Slam` zemin teması olarak farklılaşsın mı? V2’nin kalite artışı buna dayanıyor.
3. **Belirsiz host statüleri:** Wet gibi kendi stack'i olmayan hosta Rupture eklendiğinde ayrı `valid_apply_counter` tutulabilir; başka rünün bağımsız ability’si ödünç alınmamalı.
4. **Yardımcı birimler:** Stone Skin/Intercept/Mother Hive düşman hasarını değil dost birim/kaleyi etkiler. Ankraj bulunamazsa görünür preview geri dönüşü gerekir; sessiz no-op kabul edilmez.
5. **Frekans:** G1 çağrıları DoT veya sekme üstünde gerçekten her event tetiklenebilir; test/telemetri deterministik, zarar gücü pressure-model ile dengelenir.
6. **G1 kaynak grade:** 65 kayıt içinde her G1 yeteneğinin örnek için gerçek donör item grade’i açık tutulmalı; başlangıç grade alanı yeteneğin açıldığı seviyedir.

---

## 1. Değişmez kullanıcı kararları

1. **G2–G5 mekanik aşısı:** Donörün `G1` saldırısı, doğal hasarı/elementi ve bağımsız diğer yetenekleri gelmez. Donörün seçilen yeteneğinin **davranış operatörü** konağın hasarı, durumu, olay tetikleyicisi ve etki kaynağına bağlanır. Seçilen yeteneğe daha önce graftlanmış çocuk dal taşınır; başka grade yuvalarındaki graftlar gelmez. Nova → Poison Tick = zehirin alan yayılımı, buz hasarı/donma değil.
2. **G1 aşısı:** Donör rünün mevcut grade'inde **açık doğal yetenekleriyle bir gerçek saldırısı** üretilir. Donörün G1'e bağlı çocuk graftları taşınır; G2–G5'e eklenmiş üçüncü taraf graftlar **taşınmaz**. Bu saldırının tipi, elementi ve sayacı donörün kendi doğal saldırısına aittir. Kaynak tetik her geçerli oluşunda bir saldırı; ikinci bir doğal cooldown tetiklemez. Aşırı sıklık hasar basıncıyla dengelenir.
3. **Aynı aileden tam rün aktarımı:** Hazırlanmış A rünü, **en az A'nın kullanılan en yüksek grade'ine sahip** aynı aileden B rününün G1'ine devredilir; B kendi saldırısını ek olarak üretmez. B tetiklendiğinde A'nın **tüm açık doğal yetenekleri + bütün grade yuvalarındaki hazırlanan graftlar** tek tam saldırı olarak çalışır. B'nin G1'i sonra başka aşıya aktarılabilir. Rün derecesi A'nın G3 olmasını gerektiriyorsa B ≥ G3; A G5 ise B ≥ G5.
4. **Soy zinciri:** Çocuk etki kendi atasını yeniden başlatamaz. Fakat farklı geçerli oyuncu saldırıları gerçekten tekrar tetiklenebilir. Döngü önleme, ‘çok güçlü’ diye meşru saldırı iptal etme gerekçesi değildir.
5. **Oyun mekaniği ≠ ekran efekti:** Grafikler host hasar/konum/durumunu temsil etmeli, donörün eski elementine mecburen dönmemelidir. Donörden gelen mekanik **atomik olayların şeklini** değiştirir.
6. **Kontrol/ekonomi:** Freeze/Overload gerçek geçerli hedef-teması sayaçlarını korur. Tek AoE teması üç yük sayılmaz; tek ölüm iki mana taşı vermez. Kontrol direnci ve basınç çarpanı mevcut tasarımın bir parçasıdır; sayılar playtest sonrası.

## 2. Mekanik operatör dili (tasarım önerisi)

**Olay ve taşıyıcı (host):** `attack`, `valid_hit`, `status_apply`, `dot_tick`, `area_contact`, `field_enter`, `field_tick`, `move`, `forced_move`, `threshold`, `kill`, `death`, `summon_attack`, `ally_defense`.

**Etki paketi (host'a ait):** `damage_type`, `damage_amount`, `status_family`, `stack_state`, `origin`, `position`, `target`, `target_set`, `owner`, `root_id`, `lineage`, `hit_uid`, `source_event`.

**Mekanik operatörleri:** `AddStatus`, `CountToThreshold`, `ApplyControl`, `Spread`, `AreaPulse`, `CreateField`, `Split`, `ChainTransfer`, `Pierce`, `DelayedReplay`, `GroundRing`, `Line`, `RepeatVolley`, `ScaleCadence`, `ExtendDuration`, `StackIncrease`, `Guard`, `Intercept`, `Mark`, `OnKillSpawnEvent`, `Aura`, `ConvertDamageToResource`.

### Bileşim örneği

`Poison Tick + Frost Ring` → `AreaPulse(payload = host.poison_tick, origin = infected_target, radius = donor.nova_radius)`. **Donörün Ice hasarı ve Freeze'i gelmez.**

`Electric Bounce + Crater Impact` → `AreaPulse(payload = host.electric_hit, origin = bounce_contact, radius = donor.crater_radius)`. **Meteor düşmez.**

`Poison Tick + Electric Overload` → `CountToThreshold(source = host.valid_poison_tick, key = victim, threshold = 3) -> Burst(payload = host.poison)`. Yükün hangi olayda sayılacağı açık olmalı.

`Electric Bounce + Meteor G3 G1` → `InvokeNativeRuneAttack(rune=meteor, grade=3, on=bounce_contact)`. Bu **mekanik füzyonu değil**, G1 türü tam doğal saldırı tetiklemesidir.

**Derleyici kuralı:** Mekanik özelinde ‘elektrik + meteor = ...’ şeklinde iki rün adını kontrol eden `if/else` yok. Her yetenek semantik op, gereksinim, olay bağlamı ve birleştirme kuralıyla tanımlanır. Aynı operatör farklı host'larda aynı kuralı uygular.

### Birleştirme kararı gerektiren istisna sınıfları

- **Durum ailesi:** `Wet`, `Freeze`, `Stagger`, `Illuminate` gibi etkilerde hangi kısmın soyut davranış, hangi kısmın korunacak durum kimliği olduğu açıkça veri modeliyle tanımlanmalı. Örneğin `Wet` farklı konaklara aşılandığında tüm koşullarda birebir su ıslaklığı mı uygulanacak, yoksa host elementinin ‘hassasiyet işareti’ mi olacak? Aşağıda **host bağlamına uyarlanan işaret** varsayılmıştır; henüz kesin karar değildir.
- **Çağrıya bağlı gelişmeler:** `Double Eruption`, `Heating Crater`, `Stone Skin`, `Intercept`, `Mother Hive` birim olmadan da anlamlı bir **host yeteneği** üretmeli. Doğal summon yaratılmamalı. Örneğin `Heating Crater` host durumunun tick hızını artıran `ScaleCadence` olur; `Stone Skin` müttefik savunma rolüne bağlanır.
- **Tetik önceliği:** Dalga → bölünme → alan → status → death tetikleri deterministik sıralanmalı; kardeş operatörler farklı sırada takılınca sonuç sessizce değişmemeli (order-invariant birleştirme hedefi).
- **Ölüm/öldürme:** DoT ölümünü hangi graft sahibinin yaptığı kaybolmamalı; kaynak üretiminde gerçek sebep izlenmeli.
- **Koruma:** Rün kökleriyle oluşan olayların `lineage` bilgisi ve birim/alan sahipliği save/load sonrası korunmalı.

## 3. 65 yeteneğin anlamsal operatör planı — **her biri için tek genel kural**

Bu tabloda `G1` satırları **tam doğal saldırı tetikleyicisi**, `G2–G5` satırları **konak mekaniğine dönüşen operatörlerdir**. 65 ayrı rün çifti koşulu tanımlamıyoruz; kaynak yetenek, olay gereksinimi ve çıktı semantiği tanımlıyoruz.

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



## 4. Kalite kontrolünden geçmiş 130 öneri

### Ateş — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F001** | Ateş G1 · `fire_hit` | Zehir G1 Poison Tick | Her zehir tick'i, Ateş G3'ün bir normal saldırısını başlatır; G1 ateş isabeti ve açık doğal yanma/iz kendi koşullarıyla çalışır. | NATIVE · doğrulama gerekli |
| **F002** | Ateş G1 · `fire_hit` | Elektrik G2 Bounce | Her geçerli sekme, Ateş G3'ün bağımsız bir saldırısını çağırır; ateş saldırısı elektrik hasarına dönüşmez. | NATIVE · doğrulama gerekli |
| **F003** | Ateş G2 · `burn` | Buz G1 Ice Needle | Buz iğnesi isabet ettiğinde hedefte periyodik **buz hasarı** başlar; soğuk yığını veya Freeze eklenmez. Yeni DoT kendi tick kimliğiyle raporlanır. | DOT · doğrulama gerekli |
| **F004** | Ateş G2 · `burn` | Elektrik G2 Bounce | Sekmenin **gerçekten vurduğu her farklı hedef** elektrik DoT alır. Aynı hedefe bir kök olaydan çift teması engelleyen hit kimliği kullanılır; ata sekme yeniden başlatılmaz. | DOT · doğrulama gerekli |
| **F005** | Ateş G3 · `fire_trail` | Zehir G1 Poison Tick | Zehir tick’i düşmanın o anki konumuna kısa ömürlü **zemin izi** bırakır. Düşman yürürken ardında nokta dizisi oluşur; her iz, yalnız giren hedefe konağın zehrini uygular; anlık halka yayılımından farklıdır. | FIELD_TRAIL · doğrulama gerekli |
| **F006** | Ateş G3 · `fire_trail` | Kan G1 Bleed | Kanayan düşman **yol boyunca hareket ettikçe** yerde kanama izi üretir; düşmanın sabit durması yeni iz doğurmaz. İz teması hareket kaynaklı kanama taşıyabilir; normal alan patlaması değildir. | FIELD_TRAIL · doğrulama gerekli |
| **F007** | Ateş G4 · `ember_splash` | Su G1 Water Strike | Su mermisi ilk çarpmada birkaç **kısa açılı bağımsız sıçrama** üretir. Her sıçrama yalnız kendi isabet hedefini etkiler; zincirleme sekme veya tam halka değildir. | SHORT_FORK · doğrulama gerekli |
| **F008** | Ateş G4 · `ember_splash` | Kan G4 Rupture | Rupture eşiği dolunca hedefin çevresindeki en yakın birkaç düşmana **eşzamanlı kısa kan sıçraması** gider; bunlar ayrı seyahat eden Sky Shrapnel parçaları gibi geç çarpmaz. | SHORT_FORK · doğrulama gerekli |
| **F009** | Ateş G5 · `heat_wave` | Taş G2 Armor Break | Zırh kırılması uygulandığında hedefin çevresine **tek merkezli genişleyen etki halkası** yayılır; halkaya temas eden düşmanların zırhı azalır. Aynı hedef dalga üzerinde bir kez etkilenir. | RADIAL_PULSE · ⚠ karar gerekli |
| **F010** | Ateş G5 · `heat_wave` | Mana G3 Mana Mark | Mana işareti uygulandığında **bir defalık genişleyen işaret halkası** çıkar. Halkaya sonradan girenler otomatik işaretlenmez; bu kalıcı field değildir. | RADIAL_PULSE · ⚠ karar gerekli |

### Buz — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F011** | Buz G1 · `ice_hit` | Zehir G1 Poison Tick | Her geçerli zehir tick'i Buz G3'ün bir doğal saldırısını üretir; Chill ve Freeze eşikleri, Buz G3'te açık olduğu için işler. | NATIVE · doğrulama gerekli |
| **F012** | Buz G1 · `ice_hit` | Taş G1 Heavy Blow | Taş isabeti Buz G3 saldırısını ayrıca çağırır; fiziksel taş vuruşu ile buz saldırısı ayrı kök/çocuk olaylarıdır. | NATIVE · doğrulama gerekli |
| **F013** | Buz G2 · `chill` | Zehir G1 Poison Tick | Zehir tick’i her hedefin **yavaşlatma süresini yeniler**; Freeze için gereken cold charge üretilmez. Tick frekansı yalnız yavaşlatma uptime’ını etkiler. | SLOW · doğrulama gerekli |
| **F014** | Buz G2 · `chill` | Elektrik G2 Bounce | Sekme hedefleri yavaşlar; etki sekmenin elektrik hasarına bağlıdır, buz saldırısı çağrılmaz. | SLOW · doğrulama gerekli |
| **F015** | Buz G3 · `freeze` | Ateş G2 Burn | Aynı düşmandaki **üç ayrı yanma tick kimliği** bir kontrol eşiği oluşturur; eşik tamamlanınca kısa sabitleme olur, tek tick iki sayılmaz. G1 buz hasarı taşınmaz. | COUNT_CONTROL · ⚠ karar gerekli |
| **F016** | Buz G3 · `freeze` | Su G5 Tide | Her düşman su dalgasının **bir geçişinden bir sayaç** alır; üçüncü ayrı dalga teması kontrol oluşturur. Dalganın aynı düşman üzerinde kalan alan süresi ekstra yük üretmez. | COUNT_CONTROL · ⚠ karar gerekli |
| **F017** | Buz G4 · `ice_shards` | Zehir G4 Contagion | Zehri taşıyan düşmanın ölümünde zehir payload’lı **uçuş süresi olan parçalar** yayılır; hedeflere çarptıklarında zehir bulaştırır. Bu, Contagion’ın doğrudan en yakın hedefe anlık transferinden ayrıdır. | DEATH_FRAGMENTS · doğrulama gerekli |
| **F018** | Buz G4 · `ice_shards` | Taş G2 Armor Break | Zırhı kırılmış hedef ölürken **çarpışma konumundan fiziksel parçalar** saçar. Parçalar vurduklarında zırh kırma durumunu taşır; bir defalık ölüm tetikleyicisidir. | DEATH_FRAGMENTS · doğrulama gerekli |
| **F019** | Buz G5 · `frost_nova` | Zehir G1 Poison Tick | Zehir tick’i bulaşmış hedefin etrafında **genişleyen halka cephesi** üretir; yalnız halka sınırından geçenler zehir alır. Aynı andaki sabit disk, sıçrama veya zincir değildir; otomatik Chill/Freeze yoktur. | EXPANDING_RING · ⚠ karar gerekli |
| **F020** | Buz G5 · `frost_nova` | Elektrik G4 Overload | Overload eşiği dolunca boşalma **merkezden dışa yürüyen elektrik halkası** olur. Halkanın bir düşmanı geçişi tek temas sayılır; yük eşiğini yeniden dolduracak ata olay üretmez. | EXPANDING_RING · ⚠ karar gerekli |

### Elektrik — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F021** | Elektrik G1 · `electric_hit` | Kan G1 Bleed | Kanama hareket olayı, Elektrik G4'ün bir doğal saldırısını başlatır; yük ve Overload, doğal elektrik saldırısının içindedir. | NATIVE · doğrulama gerekli |
| **F022** | Elektrik G1 · `electric_hit` | Su G4 Backflow | Gecikmeli tekrar, Elektrik G3'ün bir normal saldırısını başlatır; elektrik G3'ün iletken işareti de kendi koşulunda işleyebilir. | NATIVE · doğrulama gerekli |
| **F023** | Elektrik G2 · `chain` | Ateş G2 Burn | Yanma tick’i bir yakın hedefe **seri olarak** aktarılır; yeni hedef kendi yanma süresini kazanır. Aynı kök olayda hedef sırası deterministiktir; alan patlaması veya elektrik hasarı değildir. | SERIAL_CHAIN · doğrulama gerekli |
| **F024** | Elektrik G2 · `chain` | Su G3 Push Back | Su itişi ilk hedefe uygulandıktan sonra yakın hedefleri **sırayla** takip eder. Her sıradaki hedef gerçek su kuvveti alır; ilk hedefe geri dönerek sonsuz itme olmaz. | SERIAL_CHAIN · doğrulama gerekli |
| **F025** | Elektrik G3 · `conductive` | Zehir G1 Poison Tick | Zehir tick’i hedefler üzerinde **yönlendirme izi** bırakır. İz tek başına hasar veya ek hedef yaratmaz; sonraki bir Chain/Pierce/Relay operatörü varsa tercih edilen sonraki hedefi değiştirir. İz yoksa vanilla hedefleme sürer. | TARGET_LINK · ⚠ karar gerekli |
| **F026** | Elektrik G3 · `conductive` | Işık G5 Illuminate | Illuminate işaretli hedefler arasında **görünür hedef bağlantı izi** oluşur. Bu iz kendi başına ekstra ışın atmaz; sonraki retarget operatörünün rota tercihine veri sağlar. | TARGET_LINK · ⚠ karar gerekli |
| **F027** | Elektrik G4 · `overload` | Meteor G2 Crater Impact | Her hedef, **ayrı krater çarpması** gördüğünde bir yük alır; aynı kraterin tek alan temasından üç yük doğmaz. Üç temasla konağın çarpma tipi boşalması + kısa kontrol oluşur. | COUNT_DISCHARGE · ⚠ karar gerekli |
| **F028** | Elektrik G4 · `overload` | Kan G1 Bleed | Kanama hareket hasarının **üç ayrı geçerli hareket olayı** aynı düşmanda boşalma sayacını doldurur; zorlama hareket tek adım olarak kaydedilir; eşikte kan tipi patlama olur. | COUNT_DISCHARGE · ⚠ karar gerekli |
| **F029** | Elektrik G5 · `fork_arc` | Ateş G3 Fire Trail | Ateş izi **alan tick’inde iki seçilmiş yakındaki hedefe kollanır**; yeni iki alana dönüşmez. Kollar tek tick payload’ını taşır, bir sonraki tick’te yeni seçim yapabilir. | DUAL_FORK · doğrulama gerekli |
| **F030** | Elektrik G5 · `fork_arc` | Zehir G1 Poison Tick | Zehir tick’i aynı anda **iki ayrı yakın hedefe çatallanır**; seri sekme gibi önce birine sonra ötekine geçmez. Kaynağın kendi ata graftını tekrar çağırmaz. | DUAL_FORK · doğrulama gerekli |

### Zehir — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F031** | Zehir G1 · `poison_tick` | Ateş G2 Burn | Her yanma tick'i Zehir G3'ün doğal saldırısını başlatır; zehir yığınları kendi kurallarıyla birikir, ateş tick'i de korunur. | NATIVE · doğrulama gerekli |
| **F032** | Zehir G1 · `poison_tick` | Buz G3 Freeze | Freeze eşiği gerçekleştiğinde Zehir G2'nin bir normal saldırısı tetiklenir; bu ekstra zehir saldırısıdır, Freeze dönüştürülmez. | NATIVE · doğrulama gerekli |
| **F033** | Zehir G2 · `toxic_stack` | Ateş G2 Burn | Burn üzerinde **tek bir yanma statüsünün** yığın kapasitesi ve tick yoğunluğu değişir; yeni zehir statüsü eklenmez. Ayrı yoğunluk ve yığın eksenlerinin hesabı açık tutulur. | STACK_SCALING · doğrulama gerekli |
| **F034** | Zehir G2 · `toxic_stack` | Buz G2 Chill | Chill’in **yavaşlatma şiddeti** kontrollü biçimde birikir, ama yeni cold charge veya Freeze doğurmaz. Üst üste uygulama sonunda yavaşlama kapasitesi koşulla sınırlandırılır. | STACK_SCALING · doğrulama gerekli |
| **F035** | Zehir G3 · `heal_suppression` | Kan G1 Bleed | Kanaması olan düşmanın iyileşmesi azalır; zehir hasarı veya zehir yığını oluşmaz. | HEAL_DEBUFF · doğrulama gerekli |
| **F036** | Zehir G3 · `heal_suppression` | Işık G5 Illuminate | Aydınlatma işareti, hedefin aldığı iyileştirmeyi baskılayan işarete de dönüşür; etkiler host işaretinden türetilir. | HEAL_DEBUFF · doğrulama gerekli |
| **F037** | Zehir G4 · `contagion` | Ateş G2 Burn | Yanan hedef öldüğünde **kalan yanma süresi/yığını** en yakın geçerli hedefe tek ölüm devri olarak aktarılır; yeni ayrı saldırı veya zehir oluşturmaz. | DEATH_STATUS_TRANSFER · doğrulama gerekli |
| **F038** | Zehir G4 · `contagion` | Mana G3 Mana Mark | Mana işaretli hedef öldüğünde **aynı işaretin ödeme ilişkisi** başka düşmana geçer; ne ölüm anında mana basılır ne aynı hasar iki kere ödenir. | DEATH_STATUS_TRANSFER · doğrulama gerekli |
| **F039** | Zehir G5 · `resistant_toxin` | Buz G2 Chill | Yavaşlatma tekrar uygulanınca **kalan Chill süresi kaybolmadan dayanıklılık kazanır**; yavaşlatma yüzdesi veya Freeze eşiği artmaz. | REFRESH_PERSIST · doğrulama gerekli |
| **F040** | Zehir G5 · `resistant_toxin` | Işık G5 Illuminate | Illuminate işareti yenilendiğinde **yenileme süresi ve düşürülmeye dayanıklılığı** artar; takım hasar bonusunun sayısal büyüklüğü zorunlu olarak yükselmez. | REFRESH_PERSIST · doğrulama gerekli |

### Su — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F041** | Su G1 · `water_hit` | Elektrik G2 Bounce | Her sekme, Su G3'ün bir doğal saldırısını tetikler; ıslaklık ve itiş, Su G3'te açık olduğundan çalışır. | NATIVE · doğrulama gerekli |
| **F042** | Su G1 · `water_hit` | Kovan G1 Hive Call | Her geçerli böcek ısırığı Su G2'nin normal saldırısını üretir; böcek sayısı ile saldırı sayısı ilişkilidir. | NATIVE · doğrulama gerekli |
| **F043** | Su G2 · `wet` | Elektrik G2 Bounce | Sekmeyle vurulan düşmanda **bir sonraki geçerli konağın hasarına hassasiyet** işareti kalır; otomatik gerçek Wet ve su-özel etkileşimleri uygulanmaz. Bir sonraki hit işareti tüketebilir. | PRIMER_MARK · ⚠ karar gerekli |
| **F044** | Su G2 · `wet` | Zehir G1 Poison Tick | Zehir bulaşan hedefe **hazırlık etiketi** konur; sonraki zehir uygulaması tek ek yoğunluk/yenileme fırsatı kazanır. Generic primer; su ıslaklık statüsü değildir. | PRIMER_MARK · ⚠ karar gerekli |
| **F045** | Su G3 · `push` | Kan G1 Bleed | Kanama kaynağı vururken düşmanı kısa iter; **gerçek kat edilen yol** ayrıca bleed hareket hasarını doğurur. Aynı karede itişin başlangıç ve bitişi iki kez sayılmaz. | FORCED_MOVE · doğrulama gerekli |
| **F046** | Su G3 · `push` | Ateş G3 Fire Trail | Ateş izine ilk giriş düşmanı kısa mesafe iter; **giriş olayı** ile iz tick’i farklıdır. İtişle aynı hücreye dönen düşmanın alan teması sürekli tekrar üretilmez. | FORCED_MOVE · doğrulama gerekli |
| **F047** | Su G4 · `backflow` | Meteor G2 Crater Impact | Bir krater alan darbesi **aynı konumda kısa gecikmeyle bir kez daha** işlenir; ilk darbeyi doğuran Meteor Fall tekrarlanmaz. Bu, yayılan gecikmeli Aftershock Ring değildir. | DELAYED_EXACT_REPLAY · doğrulama gerekli |
| **F048** | Su G4 · `backflow` | Zehir G1 Poison Tick | Belirli zehir tick’inin **tek kopyası kısa gecikme ile** aynı hedefe döner; replay olayı tekrar kendisini kopyalayamaz ve başka yakına sıçramaz. | DELAYED_EXACT_REPLAY · doğrulama gerekli |
| **F049** | Su G5 · `wave` | Işık G1 Beam | Işık ışını çarpışma yönünde **ilerleyen yelpaze şeklinde dalga** üretir; farklı mesafedeki hedeflere farklı anlarda ulaşır. Tek merkezli eşzamanlı halka değildir. | TRAVELING_FAN_WAVE · ⚠ karar gerekli |
| **F050** | Su G5 · `wave` | Elektrik G2 Bounce | Her sekme temasından **ön tarafa yayılan yönlü elektrik dalgası** çıkar; sekme temasları yeni dalga doğurabilir ama dalga temasları aynı atanın Bounce’unu tekrar çalıştırmaz. | TRAVELING_FAN_WAVE · ⚠ karar gerekli |

### Taş — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F051** | Taş G1 · `stone_hit` | Ateş G2 Burn | Yanma tick'i Taş G2'nin doğal saldırısını başlatır; fiziksel darbe ve zırh azaltma kendi koşullarıyla çalışır. | NATIVE · doğrulama gerekli |
| **F052** | Taş G1 · `stone_hit` | Elektrik G2 Bounce | Her geçerli sekme Taş G3'ün tam normal saldırısını üretir; Rock Shards da taş saldırısının kendi çarpmasına bağlıdır. | NATIVE · doğrulama gerekli |
| **F053** | Taş G2 · `armor_shred` | Zehir G1 Poison Tick | Zehir tick'leri hedefin zırhını azaltır; etki zehir davranışından doğar, ayrı taş darbesi eklenmez. | ARMOR_DEBUFF · doğrulama gerekli |
| **F054** | Taş G2 · `armor_shred` | Işık G1 Beam | Işın isabetleri zırh azaltır; ışık hasarı korunur ve zırh kırma alana otomatik yayılmaz. | ARMOR_DEBUFF · doğrulama gerekli |
| **F055** | Taş G3 · `fragments` | Mana G1 Mana Siphon | Mana darbesi **uçan fiziksel/enerji parçalarına** ayrılır; her parça isabeti ayrı gerçek hasar ve dolayısıyla gerçek hasar oranında ayrı mana üretir, sadece görsel saçılma sayılmaz. | BALLISTIC_FRAGMENTS · doğrulama gerekli |
| **F056** | Taş G3 · `fragments` | Buz G5 Frost Ring | Buz halkası, ulaştığı noktalardan **ayrı uçuş yörüngeli parçalar** çıkarır; parçalar daha dış hedeflere isabet edebilir. Halka etkisi ve parçanın ikinci isabeti kökenleriyle ayrılır. | BALLISTIC_FRAGMENTS · doğrulama gerekli |
| **F057** | Taş G4 · `fracture_line` | Ateş G3 Fire Trail | Ateş izinin açıldığı yön boyunca **birbiriyle bağlantılı tek doğrusal field şeridi** oluşur. Rastgele zemin lekeleri veya halka değildir; düşman şeridi izleyip yakabilir. | LINE_TRAVEL · doğrulama gerekli |
| **F058** | Taş G4 · `fracture_line` | Elektrik G4 Overload | Overload boşalması **tek doğrultuda ilerleyen elektrik yarığına** dönüşür; yalnız hat üzerindeki düşmanlara geç ulaşır. Tüm yakın hedeflere eşzamanlı yayılmaktan farklıdır. | LINE_TRAVEL · doğrulama gerekli |
| **F059** | Taş G5 · `concussion` | Zehir G1 Poison Tick | Zehir tick’i kısa sarsma oluşturur; aynı hedefin art arda kontrollerinde **mevcut hedefe-özgü kontrol direnci** uygulanır. Yüksek tick ile sonsuz sabitleme kabul testi başarısız sayılır. | STAGGER · doğrulama gerekli |
| **F060** | Taş G5 · `concussion` | Meteor G2 Crater Impact | Krater temasında **yer teması gerektiren kısa sarsma** uygulanır; havadaki/grounded olmayan birim uygun değilse etkilenmez (önerilen semantik). Metorun kendi damage tipi korunur. | STAGGER · doğrulama gerekli |

### Işık — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F061** | Işık G1 · `light_beam` | Elektrik G2 Bounce | Her sekme Işık G3'ün normal ışınını başlatır; G3 Pierce doğal ışınının üzerinde çalışır. | NATIVE · doğrulama gerekli |
| **F062** | Işık G1 · `light_beam` | Ateş G2 Burn | Yanma tick'i Işık G2'nin normal saldırısını çağırır; ışın ve kamaştırma, alevden ayrı yetenek olaylarıdır. | NATIVE · doğrulama gerekli |
| **F063** | Işık G2 · `dazzle` | Zehir G1 Poison Tick | Zehir tick'leri düşmanın isabetliliğini azaltır; ışık hasarı veya ışın çağrılmaz. | ACCURACY_DEBUFF · doğrulama gerekli |
| **F064** | Işık G2 · `dazzle` | Taş G3 Rock Shards | Parça isabetleri hedefleri kamaştırır; parçaların fiziksel kimliği korunur. | ACCURACY_DEBUFF · doğrulama gerekli |
| **F065** | Işık G3 · `pierce` | Su G1 Water Strike | Su mermisi ilk hedefe çarptıktan sonra **aynı doğrultuda delip devam eder**, her arka hedefte su payload’ı taşır; hedefler yakın seçilerek sekmez. | PENETRATION · doğrulama gerekli |
| **F066** | Işık G3 · `pierce` | Elektrik G1 Arc Strike | Elektrik isabeti **tek hat üzerinde** ek hedeflerden geçer; retarget sekmesinden farklı olarak merminin yönü sabit kalır. Elektrik elementi kök host durumundan çözülür. | PENETRATION · doğrulama gerekli |
| **F067** | Işık G4 · `prism` | Ateş G1 Spark | Tek ateş mermisi **başlangıçta çoklu açılı kollara** ayrılır; her kolun hedefi farklıdır. Çarpma sonrası komşuya atlayan Ember Splash değildir. | ANGLE_SPLIT · doğrulama gerekli |
| **F068** | Işık G4 · `prism` | Zehir G1 Poison Tick | Zehir uygulaması **eşzamanlı farklı yönlü kollar** üretir. Chain gibi seri yakın hedef seçmez; her kol bağımsız geçerli zehir teması yaratır. | ANGLE_SPLIT · doğrulama gerekli |
| **F069** | Işık G5 · `illuminate` | Zehir G1 Poison Tick | Zehirli hedef, diğer kulelerden gelen hasara karşı işaretlenir; ışık hasarı otomatik eklenmez. | TEAM_VULNERABILITY · doğrulama gerekli |
| **F070** | Işık G5 · `illuminate` | Su G2 Soak | Su hazırlık işaretinin etkilediği hedefe takım hasarı işareti eklenir; iki işaretin sahipliği ayrı tutulur. | TEAM_VULNERABILITY · doğrulama gerekli |

### Kan — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F071** | Kan G1 · `bleed` | Elektrik G2 Bounce | Her sekme Kan G3'ün normal saldırısını çağırır; kanama/yoğunluk/açık yara kendi koşullarıyla çalışır. | NATIVE · doğrulama gerekli |
| **F072** | Kan G1 · `bleed` | Ateş G2 Burn | Her yanma tick'i Kan G4'ün normal saldırısını tetikler; açık doğal yırtılma eşiği ayrıca takip edilir. | NATIVE · doğrulama gerekli |
| **F073** | Kan G2 · `intensity` | Zehir G1 Poison Tick | Zehirde yığın sayısına dokunmadan **ayrı yoğunluk ekseni** artar. İki zehir build’i aynı stack sayısında farklı DPS üretebilir; G2 Toxic Stacks ile özdeş değildir. | INTENSITY_SCALING · doğrulama gerekli |
| **F074** | Kan G2 · `intensity` | Ateş G2 Burn | Burn yenilemeleri **tek yanmanın yoğunluğunu** artırır; yığın adedi veya ayrı kanama DoT’u oluşturmaz. Statü ve yoğunluk ilişkisi açık görselleştirilir. | INTENSITY_SCALING · doğrulama gerekli |
| **F075** | Kan G3 · `open_wound` | Zehir G1 Poison Tick | Zehirli düşman **gerçekten yol kat ettikçe** zehir durumunun kalan süresi uzar; sabit duran düşmanda ek süre kazanımı olmaz. Hasarı doğrudan çoğaltmaz. | MOVEMENT_REFRESH · doğrulama gerekli |
| **F076** | Kan G3 · `open_wound` | Buz G2 Chill | Chill’li düşman az da olsa hareket ettiği ölçüde **yavaşlatma süresi uzar**; aynı düşmanın yerinde sayması veya zorlama hareketin çift kaydı sınırsız süre üretmez. | MOVEMENT_REFRESH · doğrulama gerekli |
| **F077** | Kan G4 · `rupture` | Ateş G2 Burn | Yanma yoğunluğu **ayrı olaylarda birikir**, belirlenen eşiği geçince tek ateş rupture patlaması olur ve ilgili yoğunluk boşaltılır. Burn üzerinde önceden intensity şart koşulmaz; graft kendi gizli eşik sayacını taşır. | COUNTER_RUPTURE · ⚠ karar gerekli |
| **F078** | Kan G4 · `rupture` | Su G2 Soak | Wet birikmeyen ikili statü olabileceği için **her ayrı Soak uygulaması** bir olay sayacına kaydedilir; üç gerçek yenilemede kök su darbesinin payload’ıyla rupture patlaması olur. Tek ıslaklık tik’i patlatmaz. | COUNTER_RUPTURE · ⚠ karar gerekli |
| **F079** | Kan G5 · `arterial_link` | Elektrik G4 Overload | Overload işaretli iki hedef arasında **gerçekleşmiş boşalma hasarı** bağ üzerinden paylaştırılır. İkinci hedefe gelen yansıtma yeni Overload yük olayı başlatmaz. | LINKED_DAMAGE · doğrulama gerekli |
| **F080** | Kan G5 · `arterial_link` | Zehir G1 Poison Tick | Zehirli iki hedef **gerçek hasarın belirli payını** aralarında paylaşır; paylaşılan ikincil hasar tekrar aynı link üzerinden geri dönmez. | LINKED_DAMAGE · doğrulama gerekli |

### Meteor — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F081** | Meteor G1 · `meteor_strike` | Elektrik G2 Bounce | Her geçerli sekme, Meteor G3'ün bir doğal saldırısını çağırır; G2 krater ve G3 parçalar Meteor G3'ün doğal davranışlarıdır. | NATIVE · doğrulama gerekli |
| **F082** | Meteor G1 · `meteor_strike` | Zehir G1 Poison Tick | Her geçerli zehir tick'i Meteor G2'nin bir normal saldırısını üretir; düşen meteorun kendi bekleme süresi ayrıca başlamaz. | NATIVE · doğrulama gerekli |
| **F083** | Meteor G2 · `meteor_area` | Elektrik G2 Bounce | Her sekme **nokta-merkezli sabit yarıçaplı elektrik darbesi** oluşturur; yalnız darbe anında içindekilere vurur, zeminde kalmaz. Havadaki hedefler de etkilenebilir. | POINT_IMPACT_DISC · doğrulama gerekli |
| **F084** | Meteor G2 · `meteor_area` | Zehir G1 Poison Tick | Zehir tick’inin konumunda **anlık dolu disk temas alanı** oluşur; o an alandakiler zehir alır. Dışa yürüyen Frost Ring veya kalıcı Fire Trail değildir. | POINT_IMPACT_DISC · doğrulama gerekli |
| **F085** | Meteor G3 · `meteor_fragments` | Ateş G2 Burn | Yanma tick’inin kaynağından **uçuş süresi olan birkaç parçacık** çıkar; gecikmeli gerçek çarpma zehir değil host ateşi taşır. Aynı anda hedef seçen Ember Splash’tan ayrıdır. | IMPACT_SHARDS · doğrulama gerekli |
| **F086** | Meteor G3 · `meteor_fragments` | Kan G4 Rupture | Rupture patlaması **çarpışma fiziği olan dağılan parçacıklar** üretir; her parça kendi geçerli kan etkisini taşır. Bir anda yakın hedefe sırayla sıçrayan mekanik değildir. | IMPACT_SHARDS · doğrulama gerekli |
| **F087** | Meteor G4 · `aftershock` | Buz G3 Freeze | Freeze eşiğinin ardından **bir süre sonra dışa büyüyen kontrol halkası** gelir; halka gerçek yeni valid hit’ler sayılmamalı, aksi hâlde bir düşmanı kendi kendine tekrar freeze’ler. | DELAYED_RING · doğrulama gerekli |
| **F088** | Meteor G4 · `aftershock` | Su G3 Push Back | İtiş uygulandıktan sonra **gecikmeli dışa ilerleyen ForceMove halkası** oluşur. Bu, Backflow gibi aynı itişi aynı hedefte ikinci kez yapma değildir. | DELAYED_RING · doğrulama gerekli |
| **F089** | Meteor G5 · `meteor_shower` | Elektrik G4 Overload | Overload tek darbe yerine **farklı konumlara sıralı küçük elektrik isabetleri** dağıtır; hiçbirinde meteor modeli çağrılmaz. Her küçük isabet bir defa hasar verir; aynı overload eşiğini büyütmez. | SCATTERED_IMPACTS · ⚠ karar gerekli |
| **F090** | Meteor G5 · `meteor_shower` | Zehir G1 Poison Tick | Her zehir tick’inden **dağıtılmış birkaç farklı zemine gecikmeli zehir teması** düşer. Anlık halka veya tek nokta alanı değil; konum ve çarpma zamanı ayrı hesaplanır. | SCATTERED_IMPACTS · ⚠ karar gerekli |

### Volkan — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F091** | Volkan G1 · `lava_blob` | Meteor G2 Crater Impact | Krater olayı Volkan G3'ün normal çağrısını başlatır; volkanın çoklu lav topları kendi doğal G3 davranışıyla işler. | NATIVE · doğrulama gerekli |
| **F092** | Volkan G1 · `lava_blob` | Elektrik G2 Bounce | Her geçerli sekme Volkan G4'ün normal çağrısını yapar; lav havuzu dahil doğal davranış volkan birimindedir. | NATIVE · doğrulama gerekli |
| **F093** | Volkan G2 · `splash` | Zehir G1 Poison Tick | Zehir temasında **küçük kısa menzilli komşu sıçraması** oluşur; sadece seçilen dar yan bölgede zehir yayılır. Frost Ring’in tam dış halkası veya Crater’ın dolu diski değildir. | LOCAL_SPLASH · doğrulama gerekli |
| **F094** | Volkan G2 · `splash` | Mana G1 Mana Siphon | Mana isabetinin **çarpma yakınında tek sıçrama diskine** ayrılan gerçek hasarı, sadece isabet eden hasar kadar mana öder; hasarsız boş alan için mana üretilmez. | LOCAL_SPLASH · doğrulama gerekli |
| **F095** | Volkan G3 · `wide_eruption` | Elektrik G2 Bounce | Sekmenin aynı gerçek vuruş tetikleyicisinden **iki eşzamanlı ayrı elektrik vuruşu** çıkar; ikisi hedeflerini ayrı seçer. Fork yalnız tek payload’ı iki kola bölüyorken burada iki ayrı volley olayı vardır. | PARALLEL_VOLLEY · doğrulama gerekli |
| **F096** | Volkan G3 · `wide_eruption` | Kovan G1 Hive Call | Kovan böceğinin her uygun saldırısına **eşzamanlı ikinci gerçek ısırık** eklenir; ekstra böcek çağrılmaz. Her ısırığın hangi hedefi vurduğu ve hasarı ayrı raporlanır. | PARALLEL_VOLLEY · doğrulama gerekli |
| **F097** | Volkan G4 · `lava_pool` | Elektrik G1 Arc Strike | Elektrik isabetinden sonra aynı hücrede **bir süre yaşayan zemin alanı** açılır; her tick konağın elektrik hasarını verir. Anlık krater darbesinden farklıdır. | STATIONARY_FIELD · doğrulama gerekli |
| **F098** | Volkan G4 · `lava_pool` | Buz G3 Freeze | Donma eşiği gerçekleşince **süreli zemin kontrol alanı** doğar; alanın her yeni girişi gerçek yeni temas olarak sayılır, tek düşman sabit dururken sınırsız Freeze sayılmaz. | STATIONARY_FIELD · doğrulama gerekli |
| **F099** | Volkan G5 · `heating_crater` | Ateş G2 Burn | Tek yanma kaynağı aktif kaldıkça **tick aralığı kademeli kısalır**; yeni hedefe geçildiğinde her kaynak kendi rampasını başlatır. Bu sadece DPS katsayısı değil, gerçek tick zamanlamasıdır. | CADENCE_RAMP · doğrulama gerekli |
| **F100** | Volkan G5 · `heating_crater` | Zehir G1 Poison Tick | Tek zehir uygulaması kesilmeden sürdükçe **tick kadansı adım adım hızlanır**; durum yenilendiğinde rampanın nasıl korunacağı açık yazılır. Hızlanan tick’ler yeni zincir doğurabilir; baskı dengelemesi ölçülür. | CADENCE_RAMP · doğrulama gerekli |

### Golem — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F101** | Golem G1 · `golem_punch` | Zehir G1 Poison Tick | Zehir tick'i Golem G3'ün tam çağrısını yapar; golem saldırı ve slam davranışı kendine aittir. | NATIVE · doğrulama gerekli |
| **F102** | Golem G1 · `golem_punch` | Elektrik G2 Bounce | Sekme Golem G2 normal çağrısını başlatır; taş deri doğal golem savunmasına aittir. | NATIVE · doğrulama gerekli |
| **F103** | Golem G2 · `stone_skin` | Kovan G1 Hive Call | Kovanın gerçek böceklerine **koruma zırhı** verilir; kendi summon’ı değil mevcut host minion’larına uygulanır. Böcek yoksa zırh doğal olarak boşa çıkmaz, uygun müttefik ankraj aranır. | DEFENSIVE_GUARD · ⚠ karar gerekli |
| **F104** | Golem G2 · `stone_skin` | Taş G1 Heavy Blow | Taş vuruşu işlendiğinde **kule/kaleye bağlı kısa savunma kalkanı** etkinleşir; düşmana geçmez. Bu, ofansif damage bonusu değil, ters yönlü ally-defense payload’ıdır. | DEFENSIVE_GUARD · ⚠ karar gerekli |
| **F105** | Golem G3 · `ground_slam` | Elektrik G2 Bounce | Sekmenin yere bağlı çarpma noktasında **zeminden yükselen dar şok dalgası** oluşur; grounded hedeflere işler, havadakilere işlemez (önerilen ayırt edici kural). G2 Crater’ın her hedefe vuran diskinden farklıdır. | GROUNDED_SHOCKWAVE · ⚠ karar gerekli |
| **F106** | Golem G3 · `ground_slam` | Ateş G3 Fire Trail | Ateş izi **her geçerli zemin temasında** kısa grounded şok uygular; iz kendi tick’inde aynı ata slamı tekrar başlatamaz. Anlık alan çarpmasına değil, zemin temasına bağlıdır. | GROUNDED_SHOCKWAVE · ⚠ karar gerekli |
| **F107** | Golem G4 · `intercept` | Su G3 Push Back | İtilen hedefle kule arasındaki bölgeye **saldırıları yakalayan dost savunma alanı** kurulur; düşmana kalkan vermek veya ekstra itme hasarı değildir. Dost ankrajı ve yaşam süresi açıkça gerekir. | ALLY_INTERCEPT · ⚠ karar gerekli |
| **F108** | Golem G4 · `intercept` | Kovan G1 Hive Call | Kovanın mevcut böcekleri **kuleye yaklaşan tehditlere müdahale** görevi alır; temas ettiklerinde gerçek saldırılarından birini kullanır. Yeni golem veya kovan doğmaz. | ALLY_INTERCEPT · ⚠ karar gerekli |
| **F109** | Golem G5 · `quake_step` | Zehir G1 Poison Tick | Zehir hedefinin bulunduğu noktadan **ilerleyerek hücre hücre zehir bulaştıran dalga** çıkar; her hücre farklı zamanda etkilenir. Nova/Crater gibi sabit merkezli alan değildir. | PROPAGATING_WAVE · doğrulama gerekli |
| **F110** | Golem G5 · `quake_step` | Elektrik G2 Bounce | Elektrik sekmesinin yönüne göre **ileri seyreden elektrik dalgası** oluşur; her yeni hücrede gerçek temas yaratır. Bu dalga kendi ata sekmesini yeniden tetikleyemez. | PROPAGATING_WAVE · doğrulama gerekli |

### Kovan — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F111** | Kovan G1 · `beetle_bite` | Ateş G2 Burn | Her geçerli yanma tick'i Kovan G3'ün doğal saldırı/çağrı rutinini tetikler; böcekler kendi çağrı ve hedef kurallarına uyar. | NATIVE · doğrulama gerekli |
| **F112** | Kovan G1 · `beetle_bite` | Meteor G2 Crater Impact | Krater olayı Kovan G2 çağrısını üretir; kovan/üreme doğal G2 mekaniğidir, meteor alanının dönüşümü değildir. | NATIVE · doğrulama gerekli |
| **F113** | Kovan G2 · `brood` | Zehir G1 Poison Tick | Zehirden **gerçekten ölen** hedefin en yakın uygun düşmanına tek çocuk zehir olayı doğar; otomatik böcek oluşmaz. Contagion’dan fark: önceki zehirin kalan stack’leri taşınmaz, yeni bağımsız uygulama başlar. | ON_KILL_OFFSPRING_EVENT · doğrulama gerekli |
| **F114** | Kovan G2 · `brood` | Elektrik G2 Bounce | Bounce’un **öldürdüğü** düşman yeni bir bağımsız elektrik kolu üretir; kalan stack devri değil, kill sonrası yeni vurma girişimidir. Bir çocuk olayı aynı soyda bir daha çocuk üretmez. | ON_KILL_OFFSPRING_EVENT · doğrulama gerekli |
| **F115** | Kovan G3 · `swarm_focus` | Elektrik G2 Bounce | Bounce ilk temasında **hedef kilidi** oluşturur; sonraki dallar öncelikle kilitli düşmana uygun şekilde yaklaşır, o düşman zaten vurulduysa en yakın başka hedefe geçer. Kilit için ayrı Swarm mark gerekmez. | FOCUS_TARGET · ⚠ karar gerekli |
| **F116** | Kovan G3 · `swarm_focus` | Buz G4 Ice Shards | Ölüm parçaları **öncelikli tek hedefte yoğunlaşır**; hedef yoksa en yakın geçerli hedef seçilir. Böylece standart rastgele dağılan parçalar yerine tek hedeftenik hasar profili oluşur. | FOCUS_TARGET · ⚠ karar gerekli |
| **F117** | Kovan G4 · `swarm_relay` | Zehir G1 Poison Tick | Zehir uygulanan hedefler **kaynak düğümüne bağlı geçici relay ağına** katılır. Yeni zehir olayı ağdaki bağlanmış başka hedefe geçer; sıradan en yakın hedef sekmesinden farklıdır. | RELAY_NETWORK · ⚠ karar gerekli |
| **F118** | Kovan G4 · `swarm_relay` | Meteor G2 Crater Impact | Kraterin darbesi hedefe değil **önceden kurulmuş relay ağı üzerindeki başka bir düğüm konumuna** taşınır; o noktada ikinci krater oluşur. Ağ yoksa uygulama mevcut hedef konumunda kalır. | RELAY_NETWORK · ⚠ karar gerekli |
| **F119** | Kovan G5 · `mother_hive` | Golem G1 Golem Call | Golem ekibi **konum temelli dost aura** edinir; auranın alanındaki müttefik çağrılar desteklenir, düşmana uygulanmaz. Yeni kovan doğmaz. | ALLY_SUPPORT_AURA · ⚠ karar gerekli |
| **F120** | Kovan G5 · `mother_hive` | Elektrik G2 Bounce | Sekme kule kaynaklı **kısa ömürlü dost saldırı aurasını besler**; aynı aileden gelen vuruşlar süreyi tazeler. Aynı anda çok sekme tek tek üst üste yüzlerce aura yaratmaz. | ALLY_SUPPORT_AURA · ⚠ karar gerekli |

### Mana — 10 kombinasyon

| ID | Donör | Konak | Yeni önerilen davranış | Ayırıcı mekanik / QA |
|---|---|---|---|---|
| **F121** | Mana G1 · `mana_siphon` | Elektrik G2 Bounce | Her sekme Mana G3'ün doğal saldırısını tetikler; G1 mana kazanımı ve G3 Mana Mark kendi kurallarıyla çalışır. | NATIVE · doğrulama gerekli |
| **F122** | Mana G1 · `mana_siphon` | Ateş G2 Burn | Yanma tick'i Mana G2'nin normal saldırısını başlatır; mana ödülü gerçek hasarla ve tekrar sahipliğiyle ölçülür. | NATIVE · doğrulama gerekli |
| **F123** | Mana G2 · `harvest` | Zehir G1 Poison Tick | Zehir tick’i hedefe **bir sonraki gerçek hasar için bekleyen hasat borcu** bırakır; o ilk sonraki vuruş tek mana ödemesi üretir. Tick kendi ödemesini peşin yapamaz. | NEXT_REAL_DAMAGE_PAYOUT · doğrulama gerekli |
| **F124** | Mana G2 · `harvest` | Taş G3 Rock Shards | Taş parçalarından vurulan hedefte **her isabet için ayrı hak değil, hedef-işaret için tek harcama hakkı** kurulur. İlk sonraki gerçek hasar öder; farklı parça çoklu sonsuz hasat üretmez. | NEXT_REAL_DAMAGE_PAYOUT · doğrulama gerekli |
| **F125** | Mana G3 · `mana_mark` | Ateş G3 Fire Trail | Ateş izine giren düşman **mana işareti** alır; sonraki yakındaki gerçek hasarların uygun oranı mana üretir. Alanın her tick’i yeni ödenmiş mark sayılmaz. | NEARBY_DAMAGE_PAYOUT · doğrulama gerekli |
| **F126** | Mana G3 · `mana_mark` | Su G5 Tide | Su dalgasının ulaştığı hedeflerde **takımca değerlendirilen mana işareti** oluşur; farklı kulelerin sonraki gerçek hasarı pay oranına göre sayılır. İşaret uygulamak tek başına kaynak vermez. | NEARBY_DAMAGE_PAYOUT · doğrulama gerekli |
| **F127** | Mana G4 · `mana_echo` | Zehir G1 Poison Tick | Zehirli düşman ölünce **son zehir kaynağının işareti yeni bir hedefte sürer**, ama eski poison stack’leri doğrudan kopyalanmaz. Contagion (F037) kalan stack’leri taşırken Echo etki hakkının yeni bağlamda yeniden kurulmasıdır. | DEATH_MARK_ECHO · ⚠ karar gerekli |
| **F128** | Mana G4 · `mana_echo` | Buz G2 Chill | Chill taşıyan hedef ölünce **yavaşlatma kaynağının yankısı** en yakın hedefte tekrar uygulanır; önceki hedefin bitmekte olan süresi aynen devredilmez. Kontrol/Freeze eklenmez. | DEATH_MARK_ECHO · ⚠ karar gerekli |
| **F129** | Mana G5 · `crystallize` | Ateş G2 Burn | Yanma kaynağı nedeniyle ölen hedef **katkı hesaplamasına göre mana taşı ihtimali** doğurur; mana oluşumu gerçek ölümde bir kez yapılır. Yanan fakat hayatta kalan hedef kaynak vermez. | DEATH_RESOURCE_CONTRIBUTION · doğrulama gerekli |
| **F130** | Mana G5 · `crystallize` | Elektrik G2 Bounce | Elektrik sekmesi öldürmesine bağlı **hedef başına tek kaynak katkı kaydı** tutulur; kaç sekme dokunduysa dokunsun düşmanın ölüm ödülü yalnız bir kez hesaplanır. | DEATH_RESOURCE_CONTRIBUTION · doğrulama gerekli |

## 5. Oyun içinde eşleşmenin gerçekten farklı olduğunu ölçme

Her satır için tek durumun yalnızca hasar rengi değişiyorsa **özgün mekanik PASS değildir.** Aşağıdaki doğrulamalar önerilir:

1. **Tetikleme:** `root_event_id`, `parent_event_id`, `valid_hit_id`, `target_id`, `event_clock` loglanır. G1 normal saldırı bütünü, G2–G5 only operator; donor aile etkisi sızmaz.
2. **Topoloji:** `targets_ordered`, `radius`, `angle`, `travel_time`, `ground_only`, `field_duration`, `max_contacts_per_target` kaydedilir.
3. **Özgünlük testi:** Aynı konak üzerinde `Crater/Frost Ring/Splash/Ground Slam` ayrı hedef dağılımı ve zamanlama histogramı üretmelidir; birebir aynıysa fail.
4. **Host kimliği:** Donörün G2–G5 doğal element/durum kimliği taşınmaz; hostun payload'ı ve kök zincir yönü korunur. Host effect yoksa rastgele element yaratılmaz; açık bağımlılık/adaptör gerekir.
5. **Durum / eşik:** Yükler sadece gerçek geçerli target contact ile birikir; sadece damage görseli veya tek AoE çoklu hit olamaz.
6. **Death / kill:** OnDeath, OnKill, spread, echo ve kaynak düşürme ayrı kök olaylar olarak atfedilir; çocuk olay kendi atasını tekrar çalıştırmaz.
7. **Pratik kalite:** 130 senaryonun her biri 1) anlamlı çıktıya sahip, 2) bağımsız alternatiften farkı açıklanabilir, 3) kaynak rüne özgü özellik taşımıyor, 4) kayıt/yükleme koruyor ve 5) otomatik test oracles’a bağlanıyor olmalı.

### Kapanmamış gerçek sınır

**Eşleşme benzersizliği = mekanik özgünlüğü değildir.** 130 farklı donör/konak kombinasyonu mevcut; bazıları aynı operatörün iki bağlam varyantı olmayı sürdürecektir. Bunun yanlışlığı yok. Hedef her kombinasyonun değerli ve öngörülebilir olması; yalnız isim/renk değişimiyse işlevsel farklılık hedefleniyor. Bu belgeki tüm sonuçlar tasarım spesifikasyonudur; çalıştığı doğrulanmadı.
