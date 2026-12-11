> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/SUMMON_REWORK_PROPOSAL_C2.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Çağrı rünleri · Faz A önerisi

Golem ordusu, volkan vadisi ve böcek sürüsü genel aşı yuvalarıyla kurulabilmeli. Dördüncü kimlik Meteor, sonucu gecikmeli ve farklı geometrilerde teslim eden taşıyıcı. Her rün için yerli kullanım, aşı, aşı taşıyan konak ve uygulanabilir sayısal deney birlikte ele alındı.

- **[M]** Doğrudan ölçüm veya kaynak/derleme denetimi.
- **[H]** Yeni davranış ve beklenen etkisi.
- **[J]** Kanıta dayalı yorum veya Claude'un değerlendirmesine sunulan karar önerisi.

## Karar özeti

- [M] Seçimli Golem G5 Zincir aşısı 1.297,73 gerçek DPS ile çıplak Elektrik G5'in yaklaşık altı katına ulaştı. G3 Zemin Darbesi füzyonu, G3 Golem çağrısından daha yüksek DPS üretti. Dengeleme iki teslim yolunu da kapsamalı.
- [M] Kovan G5 kendi başına 44,07 DPS, Zincirde 621,64 DPS üretti. Tek Zincir kulesi örneklemede 755 canlı kovan/böcek toplamına ulaştı. Yerli kovanın daha sık böcek doğurması yerli DPS'i artırdı ve Zincir sonucunu sabit tuttu.
- [M] Volkan alanı ve Meteor artçısı aşıyı düzenli olarak taşıdı. 1500 HP akışındaki Volkan konağı 391, Meteor konağı 764 Zehir uygulaması verdi. Aynı akışta Golem Deprem Adımı ve Kovan Sürü Aktarımı kendi Zehir dallarını teslim etmedi. Ana olay sayaçları sırasıyla 48 ve 15'ti.
- [J] İlk değerlendirme için Golem'in yaşayan çıpası, Kovan'ın erken başlayan sürüsü, Volkan'ın beslenebilen lav alanı ve Meteor'un ayrışan taşıyıcıları. Rün kimlikleri ve ayrı aşı kararları aşağıdaki seçeneklerde korunur.

## [M] 20 yetenek ve taşıyıcı denetimi

Katalogdaki yuva adı derlenebiliyor olsa bile ilgili çalışma zamanı bu yuvayı okumayabilir. Tablodaki **sessiz**, yerli ve G1-seçimli mevcut teslim yolunda o özel yuva için çağrı bulunmadığını belirtir. **B**, donörün G1 yeteneğini seçer ve gerçek eşya derecesindeki yerli paketi, donör elementiyle çağırır. Hazırlanmamış B'de içeride yalnız G1 aşı dalı taşınır. **A**, seçili G2–G5 davranışı ve dalını taşır. Açık seçimi olmayan eski paket ayrı çalışır. Aşağıdaki derleme ağaçlarında seçilen yetenek, konak yuvası ve alt aileler görülebilir. [Derleme ağaçları](results/compile_audit.json)

### Golem

Korunacak kimlik `Golem çağrısı → taş deri → zemin darbesi → önleme → deprem adımı.`

| Derece ve yetenek | Yerli | Donör | Konak yuvası ve dışarıdan okunabilen etki |
| --- | --- | --- | --- |
| G1 `golem_punch` | Bir canlı golem, temas alanında yumruk, hasar alan gövde | B → Konak temas noktasında kısa boylu tam dereceli `SummonGolem` | `event / entity_attack` → kökte yumruk listesi, B'de `attack`. Üst derecedeki slam, aynı derinlikteki vuruş hasarını alır ve G1'in ek aşılarını o turda atlar. |
| G2 `stone_skin` | Gelen hasarı azaltır. En güçlü koruma kazanır | A → `Guard` dost çağrılara, ardından kuleye/kale korumasına tutunur | `defense / defense` → gerçekten HP alan temas eden düşmana karşı tepki. Ham fiziksel hasar azalması bir düşman durumu oluşturmaz. |
| G3 `ground_slam` | Her ikinci yumruk yerine yerdekilere disk, 0,25 sn taban sarsma | A → `GroundedShockwave` her ikinci konak olayı. Yerdeki hedef filtresi, alt aşılar disk temasına | `slam / impact_area` → disk başına temas. Donma/sersemletme sonraki düşman temas hasarını önler. |
| G4 `intercept` | Yumrukta yaşayan hedefe tutma ve %30 kısa yavaşlatma | A → `Intercept` dost gövde/kule konumuna siper, yakın tehdidi tutar | `intercept / field` yerli tutmada sessiz. A'da siperin kabul edilmiş hedefi alt yuvayı tetikler. Yerli etki konumda kalıcı yer alanı yaratmaz. |
| G5 `quake_step` | Slam'den hedef yönüne kısa hat, fiziksel hasar ve kısa sersemletme | A → `TravelingWave` konak yükünü ilerleyen şeritte teslim eder | `quake / impact_area` yerli kısa hatta sessiz. A dalı dalga teması alır. Kendiliğinden yeni alan, durum yığını veya kalıcı işaret yok. |

### Kovan

Korunacak kimlik `Kovan çağrısı → üreme → sürü odağı → sürü aktarımı → ana kovan.`

| Derece ve yetenek | Yerli | Donör | Konak yuvası ve dışarıdan okunabilen etki |
| --- | --- | --- | --- |
| G1 `beetle_bite` | Bir kovan, 1,5 sn taban arayla 2–5 böcek, kısa menzilli fiziksel ısırık | B → `SummonHive`, başlangıç böcekleri birlikte oluşur, derecenin doğal sürü davranışları açık | `event / entity_attack` → ısırık, B'de `attack`. Uygulanan durumlar normal süre ve sahipliği izler. |
| G2 `brood` | İlk neslin öldürmesi bir yavru doğurur. Yavru yeniden üremez | A → `OnKill` yakın canlı hedefe bir çocuk konak olayı, kalıcı böcek oluşmaz | `birth / spawn` → yerli böcek doğuşu veya tanımlı teslim ilkesine göre ilk temas. A'da ölüm sonrası çocuk olayının dalı. |
| G3 `swarm_focus` | Kovan bir hedef seçer. Böcekler aynı hedefi izler | A → `ApplyStatus(focus)` konak hedefinde 3 sn odak | `mark / mark` → yerli hedef ediniminde. Yerli `entity.mark` kovanın işaretçisi. A'nın düşmana yazdığı `focus` genel hedefleme/çatal tarafından okunabilir. |
| G4 `swarm_relay` | Her böceğin ilk ısırığı, diğer böcek varsa ek ısırık yükü taşır | A → `Relay` yakın dost birimden saldırı, yoksa süreli işaretli hedef ağı | `relay / entity_attack` yerli ek ısırıkta sessiz. Yerli yol genel ısırık listesini yeniden oynatır. A'nın aktarımı kendi alt dalını taşır. |
| G5 `mother_hive` | `mother=0,85` ile koloninin ısırık aralığı kısalır | A → `Aura` dost çıpasında UID ile tazelenen hız aurası | `command / status_apply` yerli kovan çağrısında sessiz. Çağrı sesi ve yerli hız parametresi ayrı. A aurası konum/üyelik üzerinden saldırı temposunu etkiler. |

### Volkan

Korunacak kimlik `Volkan çağrısı → lav sıçraması → çift püskürme → lav birikintisi → kızışan krater.`

| Derece ve yetenek | Yerli | Donör | Konak yuvası ve dışarıdan okunabilen etki |
| --- | --- | --- | --- |
| G1 `lava_blob` | Yol kenarında geçici gövde, hedefe gecikmeli lav topu | B → Tam dereceli `SummonVolcano`. Kendi lavı, top sayısı, yaşayan süre | `event / entity_attack` → başarılı top inişi. B'de `attack`. Hedef ölürse uçuş düşebilir. |
| G2 `splash` | Yerel sıçrama, en çok üç ek hedef | A → `LocalSplash` konak yükünü dar komşuluğa taşır | `area / impact_area` → sıçrama teması, kalıcı durum taşıyıcıdan gelen yükle oluşur. |
| G3 `wide_eruption` | İki top. İkinci top ayrı dal alır | A → `Volley` iki paralel konak yükü | `extra_blobs / entity_attack` → yalnız ilave top. A'nın dalı volley tesliminde çalışır. |
| G4 `lava_pool` | `CreateGroundField(lava_pool)`, hücrede 4 sn taban ömür ve dönemsel lav hasarı | A → Olay konumunda konak elementli alan | `field / field` → alan tiki. Aynı kaynak/hücre birleştirme kuralları işler. Alan bulunabilir ve tick graft taşıyabilir. Mevcut katalog bu yeteneğe üyelik girişi/çıkışı veya yakıt deposu bağlamaz. |
| G5 `heating_crater` | Yaşayan volkan her 2 sn yaş diliminde hızlanır | A → `CadenceRamp` konağın saldırı temposunu hızlandırır | `ramp / entity_attack` yerli yaş rampasında sessiz. A'da kademe değişimi kendi dalını çalıştırabilir. |

### Meteor

Korunacak kimlik `Meteor düşüşü → krater → gök şarapneli → artçı halka → meteor yağmuru.`

| Derece ve yetenek | Yerli | Donör | Konak yuvası ve dışarıdan okunabilen etki |
| --- | --- | --- | --- |
| G1 `meteor_strike` | Öngörülen hücreye 0,8 sn sonra düşüş. Hedef canlılığı inişte yeniden değerlendirilir | B → `MeteorFall` bir gecikmeli düşüş ve tam derece paketi. Sabit gövde yok | `event / impact_hit` → kökte iniş, B'de `impact`. Yerli hücre merkezi ile B'nin sürekli iniş noktası ayrı örnekleme yapar. |
| G2 `meteor_area` | İnişte anlık dolu disk | A → `PointImpactDisc`, konak konumunda anlık dolu disk | `area / impact_area` → disk teması. Krater adı kalıcı yer alanı kurmaz. |
| G3 `meteor_fragments` | En çok üç izlenebilir parçacık teması | A → `SpawnFragments`, komşulara konak yükünü aktarır | `fragment / retarget` → her yeni hedef. Soy/ziyaret takibi. |
| G4 `aftershock` | 0,7 sn gecikmeden sonra genişleyen halka | A → `ExpandingRing`, konak olayı etrafında gecikmeli genişleyen cephe | `ring / impact_area` → cephe teması, olay içi ziyaret tekilliği. |
| G5 `meteor_shower` | `MultiImpact` iki küçük, saçılmış ikincil iniş denemesi | A → `ScatteredImpacts` üç gecikmeli serpinti, konak yükü | `mini / impact_hit` → ikincil iniş teması. Etki kalıcı gövde/alan yaratmaz. Durum aşıdan gelirse başka aile okuyabilir. |

[M] Kaynaklar `tools/vnext/build_spec.py`, `data/rune_mechanics_v1.json`, `scripts/rune_lib.gd`, `scripts/rune_modes.gd`, `scripts/tower.gd`, `scripts/minis.gd`, `scripts/golem_defense.gd`, `scripts/summon_runtime.gd`, `scripts/combat_fields.gd`, `scripts/combat_statuses.gd`, `scripts/combat_propagators.gd`, `rules/python/resolver.py`, `rules/python/sim.py`. Yürürlükteki JSON basıncı 6 sn, `alpha=0,30`, `depth_base=1,35`, küçük eşya/yüksek kök farkı %15/kademe. Çağrı adedi, ömrü ve yarıçap basınçla küçülmez. L03 eser kotası ayrı ve bu deneylerde kapalı.

[J] Sessiz yuvalar, görünür bir tarifin hiç teslim edilmemesine yol açıyor. Faz B'de hangi yeni oyun olayının hangi mevcut yuva kimliğine bağlanacağı baştan belirlenmeli. İlk kontrol, mevcut düşman temasından ayrı bir aşı teslim sayacı ve kule kaynağı kaydı olmalı.

## [M] Sandbox ölçümleri

168/168 koşu tamamlandı. Hücreler **gerçek DPS · öldürme/kaçak · son/örneklenen tepe canlı çağrı gövdesi** biçiminde. Kovan gövdesi ve her böcek ayrı sayılır. Meteor bekleyen düşüşleri ayakta çağrı gövdesi sayılmaz.

### Okuma anahtarı

- Klasik harita, tohum 3, tek kule, rota konumu 8,0 (yerleşen hücre 0,8 ve rota koordinatı 8,5), x3, 60 sn. İlk 8 sn ısınma, hasar ve öldürme/kaçak sayaçları son 52 sn. Aynı neutral/default sandbox gövdesi, ekonomisiz, L03 kapalı.
- 1500 ve 220, test girdisi baz HP. Godot mevcut `scale.enemy_hp=0,446667` ve türe özgü çarpan/direnci yine uygular. Her 0,35 sn bir normal düşman. Boss akışı her 0,70 sn `boss, boss, normal`. Baz HP 1500 ve doğal boss zırhı/hızı. Önceki raporun 220 HP tarif dosyaları 0,50 sn kullanıyordu. Bu deneyde görevdeki 0,35 sn iki normal akışta da kullanıldı.
- `damage.real_dps` gerçekten azaltılan canı ölçer. `damage.dps` aşırı hasarı içerebilir. Toplam doğuş ısınmayı içerir. Canlılar yerli gövde, aşı gövdesi, kovan çocukları ve yardımcılar üzerinden ~0,25 sn arayla sayıldı. Kesin son değer ayrıca okundu. `MeteorFall` kalanları aynı anda düşüşte olanları sayar. Yerli Meteor ve `ScatteredImpacts` bekleyenleri bu sayaçtan ayrı. Son kaçak sayısı 60 sn sonunda hâlâ ilerleyen düşmanları kapsamaz.
- B matrisi her taşıyıcıya G5 eşyanın G1 çağrı yeteneğini seçer. Zincirde G3 ara kontrolü vardır. G3 konaklarda Zehir G2 ve Elektrik G2. G5 konaklarda Ateş, Buz ve Zehir G3, gerçekten seçilmiş yetenekler olarak takılıdır. Çatal ve Zincir aynı çıplak Elektrik G5'i, Prizma ve Delme aynı çıplak Işık G5'i paylaşır. Sıçrama için çıplak Volkan G5 kullanılır.

### Yerli ve çıplak karşılaştırmalar

| Rün | 1500 | 220 | Boss ağırlıklı |
| --- | ---: | ---: | ---: |
| Elektrik G5 | 216,78 · 1/5 · 0/0 | 191,99 · 80/0 · 0/0 | 165,07 · 0/1 · 0/0 |
| Işık G5 | 72,80 · 0/12 · 0/0 | 68,88 · 5/7 · 0/0 | 59,87 · 0/2 · 0/0 |
| Golem G1 | 2,50 · 0/12 · 1/1 | 2,50 · 0/12 · 1/1 | 2,25 · 0/2 · 1/1 |
| Golem G3 | 34,35 · 0/11 · 1/1 | 34,79 · 3/11 · 1/1 | 15,43 · 0/2 · 1/1 |
| Golem G5 | 259,97 · 2/8 · 1/1 | 194,65 · 41/5 · 1/1 | 134,56 · 0/1 · 1/1 |
| Kovan G1 | 3,08 · 0/12 · 3/3 | 3,08 · 0/12 · 3/3 | 2,83 · 0/2 · 3/3 |
| Kovan G3 | 11,88 · 0/12 · 2/4 | 10,95 · 4/10 · 2/5 | 11,13 · 0/2 · 2/4 |
| Kovan G5 | 44,07 · 2/11 · 3/7 | 58,99 · 26/9 · 3/12 | 42,47 · 1/1 · 3/7 |
| Volkan G1 | 4,02 · 0/12 · 1/1 | 4,02 · 0/12 · 1/1 | 3,64 · 0/2 · 1/1 |
| Volkan G3 | 21,74 · 0/12 · 1/1 | 21,74 · 0/12 · 1/1 | 12,90 · 0/2 · 0/1 |
| Volkan G5 | 171,90 · 0/12 · 1/1 | 152,75 · 19/8 · 1/1 | 147,93 · 0/2 · 1/1 |
| Meteor G1 | 2,45 · 0/12 · 0/0 | 2,45 · 0/12 · 0/0 | 2,05 · 0/2 · 0/0 |
| Meteor G3 | 22,21 · 0/12 · 0/0 | 22,21 · 0/12 · 0/0 | 13,30 · 0/2 · 0/0 |
| Meteor G5 | 231,12 · 0/12 · 0/0 | 198,31 · 42/0 · 0/0 | 128,87 · 0/2 · 0/0 |

### Tek G1 seçimiyle aşı · Mod B

| Yuva / Çağrı | 1500 | 220 | Boss ağırlıklı |
| --- | ---: | ---: | ---: |
| Zincir / Golem G5 | 1297,73 · 68/0 · 115/120 | 329,58 · 151/0 · 35/45 | 917,14 · 10/0 · 84/120 |
| Zincir / Kovan G5 | 621,64 · 15/2 · 750/755 | 330,52 · 153/0 · 348/453 | 488,28 · 2/1 · 720/750 |
| Zincir / Volkan G5 | 636,84 · 5/4 · 95/95 | 317,73 · 146/0 · 75/80 | 450,95 · 0/1 · 90/95 |
| Zincir / Meteor G5 | 339,00 · 5/4 · 0/0 | 262,37 · 119/0 · 0/0 | 241,49 · 0/1 · 0/0 |
| Delme / Golem G5 | 656,84 · 9/2 · 50/50 | 328,58 · 153/0 · 22/44 | 381,95 · 2/0 · 50/50 |
| Delme / Kovan G5 | 292,95 · 2/10 · 324/324 | 234,05 · 102/0 · 312/339 | 205,18 · 1/1 · 306/312 |
| Delme / Volkan G5 | 388,66 · 0/12 · 40/40 | 242,27 · 101/0 · 40/40 | 234,90 · 0/2 · 38/39 |
| Delme / Meteor G5 | 150,28 · 0/12 · 0/0 | 135,13 · 14/0 · 0/0 | 104,01 · 0/2 · 0/0 |
| Çatal / Golem G5 | 745,15 · 19/0 · 115/120 | 321,21 · 149/0 · 80/90 | 506,42 · 7/0 · 91/115 |
| Çatal / Kovan G5 | 383,92 · 6/3 · 750/751 | 302,78 · 139/0 · 622/682 | 288,44 · 1/1 · 720/750 |
| Çatal / Volkan G5 | 577,77 · 4/5 · 95/95 | 307,69 · 143/0 · 75/95 | 383,22 · 0/1 · 90/95 |
| Çatal / Meteor G5 | 289,38 · 4/5 · 0/0 | 238,71 · 108/0 · 0/0 | 211,05 · 0/1 · 0/0 |
| Prizma / Golem G5 | 543,74 · 2/0 · 49/49 | 274,16 · 125/0 · 43/43 | 323,82 · 4/0 · 46/49 |
| Prizma / Kovan G5 | 209,65 · 1/11 · 282/294 | 184,26 · 65/0 · 296/301 | 165,38 · 1/1 · 264/282 |
| Prizma / Volkan G5 | 322,20 · 0/12 · 34/37 | 237,04 · 95/0 · 31/33 | 218,99 · 0/2 · 31/36 |
| Prizma / Meteor G5 | 118,85 · 0/12 · 0/0 | 112,39 · 9/1 · 0/0 | 89,90 · 0/2 · 0/0 |
| Sıçrama / Golem G5 | 1007,20 · 20/0 · 71/89 | 264,19 · 120/0 · 6/36 | 377,22 · 2/2 · 37/46 |
| Sıçrama / Kovan G5 | 429,05 · 6/10 · 259/357 | 254,15 · 118/1 · 195/263 | 193,78 · 0/2 · 25/67 |
| Sıçrama / Volkan G5 | 416,19 · 0/12 · 37/46 | 240,50 · 103/2 · 28/39 | 190,77 · 0/2 · 4/9 |
| Sıçrama / Meteor G5 | 250,93 · 0/12 · 1/1 | 211,97 · 63/3 · 1/1 | 164,13 · 0/2 · 1/1 |
| Zincir / Golem G3 | 473,89 · 9/0 · 95/95 | 280,56 · 129/0 · 70/90 | 280,34 · 0/0 · 90/95 |
| Zincir / Kovan G3 | 324,89 · 7/3 · 380/382 | 270,98 · 126/0 · 369/369 | 245,93 · 1/0 · 360/380 |
| Zincir / Volkan G3 | 305,95 · 3/5 · 60/65 | 247,70 · 109/0 · 55/65 | 228,23 · 0/1 · 60/65 |
| Zincir / Meteor G3 | 245,56 · 3/5 · 0/0 | 211,87 · 91/0 · 0/0 | 184,57 · 0/1 · 0/0 |

### Çağrı rünü konak

| Rün / Derece | 1500 | 220 | Boss ağırlıklı |
| --- | ---: | ---: | ---: |
| Golem G3 | 51,68 · 0/11 · 1/1 | 46,05 · 11/10 · 1/1 | 27,47 · 0/2 · 1/1 |
| Golem G5 | 552,27 · 4/2 · 1/1 | 261,95 · 101/0 · 1/1 | 238,23 · 1/0 · 1/1 |
| Kovan G3 | 21,24 · 0/12 · 2/4 | 19,58 · 7/10 · 2/6 | 20,37 · 0/2 · 2/4 |
| Kovan G5 | 91,17 · 3/10 · 3/7 | 129,64 · 57/8 · 3/16 | 72,85 · 1/1 · 3/6 |
| Volkan G3 | 38,42 · 0/12 · 1/1 | 38,42 · 0/12 · 1/1 | 29,98 · 0/2 · 0/1 |
| Volkan G5 | 399,83 · 0/10 · 1/1 | 226,05 · 94/0 · 1/1 | 287,87 · 0/2 · 1/1 |
| Meteor G3 | 35,04 · 0/12 · 0/0 | 34,16 · 3/9 · 0/0 | 24,13 · 0/2 · 0/0 |
| Meteor G5 | 595,58 · 5/2 · 0/0 | 269,81 · 120/0 · 0/0 | 420,29 · 4/0 · 0/0 |

### 1500 baz HP · Aşı modu ve tarihsel kontrol

| Deney | Tarif | Gerçek DPS | Çıplak konağa oran | Öldürme / kaçak | Son / tepe gövde |
| --- | --- | ---: | ---: | ---: | ---: |
| donor_a_golem3 | `electric5{chain:[golem3:ground_slam]}` | 577,67 | ×2,67 | 12/0 | 0/0 |
| donor_a_golem5 | `electric5{chain:[golem5:quake_step]}` | 496,82 | ×2,29 | 4/3 | 0/0 |
| donor_a_hive3 | `electric5{chain:[hive3:swarm_focus]}` | 219,61 | ×1,01 | 1/5 | 0/0 |
| donor_a_hive5 | `electric5{chain:[hive5:mother_hive]}` | 260,90 | ×1,20 | 5/4 | 0/0 |
| donor_a_volcano3 | `electric5{chain:[volcano3:wide_eruption]}` | 396,47 | ×1,83 | 5/1 | 0/0 |
| donor_a_volcano5 | `electric5{chain:[volcano5:heating_crater]}` | 343,69 | ×1,58 | 4/4 | 0/0 |
| donor_a_meteor3 | `electric5{chain:[meteor3:meteor_fragments]}` | 542,11 | ×2,50 | 12/0 | 0/0 |
| donor_a_meteor5 | `electric5{chain:[meteor5:meteor_shower]}` | 979,41 | ×4,52 | 15/1 | 0/0 |
| legacy_chain_golem3 | `electric5{chain:[golem3]}` | 865,03 | ×3,99 | 31/0 | 90/95 |
| legacy_chain_golem5 | `electric5{chain:[golem5]}` | 1320,78 | ×6,09 | 66/0 | 115/115 |
| legacy_chain_volcano4 | `electric5{chain:[volcano4]}` | 730,82 | ×3,37 | 8/1 | 75/80 |
| legacy_pierce_hive5 | `light5{pierce:[hive5]}` | 271,70 | ×3,73 | 5/7 | 288/324 |

### 1500 baz HP · Sayısal prototipler ve uygulanabilir tarifler

| Deney | Eşleşen karşılaştırma | Gerçek DPS önce → sonra | Öldürme/kaçak önce → sonra | Canlı gövde tepesi önce → sonra | Olay kanıtı |
| --- | --- | ---: | ---: | ---: | --- |
| `golem1_native` | `golem5` | 259,97 → 156,60 | 2/8 → 0/9 | 1 → 1 | `unit.golem.slam` 48,0→46,0, `stun.quake` 324,0→303,0 |
| `golem1_chain` | `electric5{chain:[golem5:golem_punch]}` | 1297,73 → 857,15 | 68/0 → 27/0 | 120 → 80 | `unit.golem.slam` 2432,0→1878,0, `stun.quake` 7932,0→10407,0 |
| `golem2_native` | `golem5` | 259,97 → 259,97 | 2/8 → 2/8 | 1 → 1 | `golem.prevented` 2660,9→4257,4 |
| `golem2_host` | `golem5{golem_punch:[fire3:fire_hit],ground_slam:[ice3:ice_hit],quake_step:[poison3:poison_tick]}` | 552,27 → 552,27 | 4/2 → 4/2 | 1 → 1 | `golem.prevented` 4599,2→7358,7 |
| `hive1_native` | `hive5` | 44,07 → 52,70 | 2/11 → 3/10 | 7 → 7 | `attack.0` 396,0→475,0, `unit.hive.reproduce` 2,0→3,0 |
| `hive1_chain` | `electric5{chain:[hive5:beetle_bite]}` | 621,64 → 621,64 | 15/2 → 15/2 | 755 → 755 | `attack.0` 80,0→80,0, `unit.hive.reproduce` 11,0→11,0 |
| `hive2_native` | `hive5` | 44,07 → 55,29 | 2/11 → 3/10 | 7 → 7 | `attack.0` 396,0→496,0, `unit.hive.relay` 12,0→15,0 |
| `hive2_host` | `hive5{beetle_bite:[fire3:fire_hit],swarm_focus:[ice3:ice_hit],swarm_relay:[poison3:poison_tick]}` | 91,17 → 103,48 | 3/10 → 6/10 | 7 → 8 | `attack.0` 395,0→502,0, `unit.hive.relay` 15,0→17,0 |
| `volcano1_native` | `volcano5` | 171,90 → 156,47 | 0/12 → 0/12 | 1 → 1 | `field.hit` 324,0→267,0, `field.merged` 128,0→125,0 |
| `volcano1_host` | `volcano5{lava_blob:[fire3:fire_hit],wide_eruption:[ice3:ice_hit],lava_pool:[poison3:poison_tick]}` | 399,83 → 359,10 | 0/10 → 0/10 | 1 → 1 | `field.hit` 1383,0→1308,0, `field.merged` 735,0→731,0, `status.poison` 391,0→316,0 |
| `volcano2_native` | `volcano5` | 171,90 → 164,02 | 0/12 → 0/12 | 1 → 1 | `attack.0` 72,0→64,0 |
| `volcano2_chain` | `electric5{chain:[volcano5:lava_blob]}` | 636,84 → 615,33 | 5/4 → 5/4 | 95 → 95 | `attack.0` 80,0→80,0, `unit.volcano.blob` 6710,0→5990,0 |
| `meteor1_native` | `meteor5` | 231,12 → 243,12 | 0/12 → 0/12 | 0 → 0 | `meteor.native.impact` 64,0→63,0, `meteor.native.miss` 1,0→2,0 |
| `meteor1_chain` | `electric5{chain:[meteor5:meteor_strike]}` | 339,00 → 334,80 | 5/4 → 5/4 | 0 → 0 | `meteor.graft.impact` 399,0→395,0, `meteor.graft.miss` 1,0→0,0 |
| `meteor2_native` | `meteor5` | 231,12 → 229,98 | 0/12 → 0/12 | 0 → 0 | `prop.ExpandingRing.hit` 514,0→508,0, `meteor.mini_impact` 130,0→130,0 |
| `meteor2_host` | `meteor5{meteor_strike:[fire3:fire_hit],meteor_fragments:[ice3:ice_hit],aftershock:[poison3:poison_tick]}` | 595,58 → 594,25 | 5/2 → 6/2 | 0 → 0 | `prop.ExpandingRing.hit` 764,0→766,0, `meteor.mini_impact` 130,0→130,0 |
| `hive_nested` | `electric5{chain:[hive5:beetle_bite]}` | 621,64 → 729,23 | 15/2 → 15/2 | 755 → 753 | `status.poison` 0,0→35194,0 |
| `golem_nested` | `electric5{chain:[golem5:golem_punch]}` | 1297,73 → 1324,48 | 68/0 → 76/0 | 120 → 120 | `status.poison` 0,0→2828,0 |

### 1500 baz HP · G5 aşı sapması ve yatırım

| Rün | Yerli | Aşılı/çıplak konak × min/ortanca/maks | Aşıyla ek DPS min/maks | G5 üç aşılı konak × | En büyük canlı gövde tepesi |
| --- | ---: | ---: | ---: | ---: | ---: |
| Golem | 259,97 | 3,44/5,99/9,02 | 470,94/1080,95 | ×2,12 | 120 |
| Kovan | 44,07 | 1,77/2,87/4,02 | 136,85/404,86 | ×2,07 | 755 |
| Volkan | 171,90 | 2,42/2,94/5,34 | 244,29/420,06 | ×2,33 | 95 |
| Meteor | 231,12 | 1,33/1,56/2,06 | 46,05/122,22 | ×2,58 | 1 |

## Seçenekler

Seçenekler alternatif tasarım yönleridir. Her sayısal prototip tablosundaki değişiklik, sandbox'ın `spec` nesnesinde tek koşuya uygulanmıştır. Yeni taşıyıcı veya durum davranışı için gerçek teslim kanıtı ancak Faz B'de alınabilir. Aşağıdaki adlar önerilen spec alanlarını tarif eder.

### Golem

**Yumruk, slam ve yaşayan çıpa.** [H] Yumruklar isabet dalını, zemin darbesi disk dalını taşır. Önleme ve deprem, o gövdeden gelen ayrı temaslar olur. Bir röle, aynı kuleye bağlı yaşayan gövdeyi çıkış noktası olarak kullanır ve aynı soyda bir kez teslim eder. Bir aşı Golemi oluşturan sık ev sahibi olayları daha fazla gövde oluşturabilir. Her gövdenin hasar/denetim katkısı, aynı tarif düğümünün yaşayan saldırı temasları üzerinden basınç görür. Yerli Golem kendi değerini ve savunmasını korur. [J] `SummonGolem.attack`, `slam`, `intercept`, `quake`. `TravelingWave`, `Relay` ve çağrı ailesi için mevcut ömür × tempo projeksiyonuna alan başına hedef sayısı ve gövdeden teslim edilen kontrol ağırlığı. Godot `ground_slam`/tutma/deprem yolunda ortak temas kimliği, Python'da aynı soy ve olay ağırlığı. [M] `golem1` yumruk 85→55, ömür 15→10 hassasiyeti. Bu iki ortak alan yerliyi de etkiler. Basınç ayrımı ayrıca uygulanırsa yeniden ölçülmeli. [J] Bin gövdede her slam için tüm düşmanları taramak sıcak yol. Mevcut yakın sorgu/bölgesel indeksle sınanmalı. Daha çok golem ile daha çok vuruş arasındaki fark tarif açıklamasında görünmeli.

**Taş Deri ve Önleme ile savunma tepkisi.** [H] Korunan gövde can kaybettiğinde, bir saldırgan için her saldırı çevriminde en fazla bir tepki kabul et. Başarılı önleme ayrı bir dal açsın ve sonraki dost olaya hedef işareti sağlayabilsin. `Guard` donörü dost gövdeye öncelik vererek işe yarar. Yerli Golem darbeyi alırken dal çalışır. [J] `ModifyIncomingDamage.defense`, `Guard.defense`, `Intercept.intercept`, kabul edilmiş hasar eşiği ve `contact_window_s`. Godot `golem_defense` ve siper kaydı ile Python eşleniğine pencere ve saldırgan anahtarı. [M] `golem2` can 135→190, zırh 0,25→0,40 sayısal duyarlılığı. `golem_nested` normal yumruğun Zehir dalını gerçekten taşıdığını gösteren tarif. [J] Temas her fizik adımında işlendiği için her adımda bir alt aşı savunmayı baskın yapar. Bin gövdede pencere kaydını gövde/saldırgan ömrüyle temizle. Öldürme kalan vuruş döngüsünü iptal etsin. Arayüz için hasar önleme ile önleme tetiklerinin sayacı ayrı olmalı.

### Kovan

**Erken başlayan sürü.** [H] Yerli koloninin ilk iki böceği birlikte çıksın, kalanlar normal aralıkla gelsin. B dalı sürü sayısını korurken kısa temaslar ortak düğüm basıncına girsin. G2 Üreme ve G3 Sürü Odağı, sürünün dağılması ve toparlanması için anlamlı konak dalları olsun. [J] `SummonHive.spawn_s`, olası `initial_beetles` ve `birth_delivery`, `mark`. Godot `tower._hive` ile `minis` arasına ortak doğuş tarifini, Python'a aynı doğuş sırasını koy. [M] `hive1` yerli doğuş aralığı 1,5→0,5 sn. Aşı başlangıç sürüsü zaten birlikte doğduğu için zincir koşusu bir karşı kontroldür. [J] Bin böcekte hedefi her kare yeniden aratma. Canlı işaret tutulmalı. Hızlı yerli açılış kalabalık aşı saldırı oranını aynı anda artırırsa sürü baskınlaşabilir.

**Sürü Aktarımı ile durum teslimi.** [H] Seçilen canlı böceğin ilk isabeti veya kabul edilmiş rölesi, aynı kaynağa ait taşınabilir bir durumun bir yığınını kalan süreyle komşuya aktarır. Aktarım bir soyda aynı düğüme dönmez. Yerli `relay` dalı ek ısırığın kendisine bağlanır. Donör A, `Relay` ile konak durumuna. Donör B, böceğin açık ısırık dalına dayanır. [J] `Relay`, `ApplyStatus` ve mevcut durum devrinin izin listesi, `transfer_max_stacks`, `origin_uid`, `first_contact`. Godot ve Python aynı kaynak/ömrü doğrular. [M] `hive_nested`, Zehir'i zincirle oluşan böceğin ısırığına bağlayarak uygulanabilir en yakın deneyi verir. `hive2` ısırık aralığını 1,0→0,75 sn yapar ve yerli/konak tempo maliyetini gösterir. [J] Zehir gibi yığılan durumların klonlanması ve her böceğin röleyle yeni röle üretmesi en büyük risk. Bin böcekte hedef başına tek kısa kaynak kaydı ve bir röle teslimi ölçülmeli. Odak, aktarım ve normal ısırık için oyuncunun göreceği ayrımı Claude değerlendirmeli.

### Volkan

**Beslenebilen lav alanı.** [H] Lav Birikintisi'nin sahibi, aynı hücrede kabul edilen olaylarından sınırlı bir alan yükü biriktirir. İlk giriş veya eşik dolması, seçili aşıyı tek kez boşaltır. Yerli volkan birkaç hücreyi besler. A donörü konak olayının yerine geçici bir düğüm koyar. [J] `CreateGroundField.field`, üyelik altyapısında `field_enter` / `field_exit`, olası `field_charge_cap` ve `source_uid`. Aynı tür/sahip/hücre birleştirmesini koru. Godot hücre ve Python sürekli yarıçap için aynı kazanç, boşaltma ve sahiplik kuralları. [M] `volcano1` havuz süresi 4→2,5 sn, çıplak ve alan aşılı konak. Alanın gerçekten çalıştığı mevcut konak tarifinde Zehir tikleri ölçülür. [J] Bin alan/aktörde her alanın her düşmanı taraması riskli. Hücre bazında bir kayıt ve giriş ICD'si sıcak noktayı sınırlar. Oyuncunun alana neyin yakıt sağladığını ve ne zaman boşalacağını anlayabilmesi gerekir.

**Çift püskürme ve sıcaklık kademesi.** [H] Yaş basamağında bir kez `ramp` dalı açılır. İkinci top G3 yuvasını korur ve yeni hedef bulduğunda başka aşının yönünü değiştirebilir. A olarak Kızışan Krater konak temposunu yükseltir ve yalnız basamakta aşı taşır. [J] `SummonVolcano`, `Volley`, `CadenceRamp`. `ramp_every` ve `cadence_cap` ile ortak yaş olayı, `extra_blobs` ayrı. Godot yerli/aşılı volkan ve Python ortak basamak sayacını kullanır. [M] `volcano2` rampa 0,12→0,06, çıplak ve zincir donörü. [J] Yaşlanmış çok sayıda volkan, kayda değer fizik maliyeti ve gecikmeli top kuyruğu yaratabilir. Bin aktörde saldırı anında yakın hedef listesini yeniden oluşturma ve gövde başına tek basamak kaydı ölçülmeli. Kalabalıkta hangi topun G3 dalını taşıdığı okunabilmeli.

### Meteor

**Gecikmeli işaretli iniş.** [H] Hedef işaretliyse iniş anında geçerli koordinat ve etiket filtresiyle krater dalını teslim et. İşaret yoksa normal iniş çalışır. Düşüşü çağıran donör veya yerli sonuç aynı etiket okuyucusunu kullanır ve hasar öngörüden değil gerçek temas anından gelir. [J] `MeteorFall.impact`, `AreaImpact.area`, generic `requires_target_tag`, `consume_tag_once` ve geçerli isabet kimliği. Godot'un yerli hücre/B sürekli konumu ve Python öngörüsü mevcut farkları korurken tek tüketim ve iptali eşlemeli. [M] `meteor1` düşüş gecikmesi 0,80→0,45 sn. İniş/miss sayacı temas geometrisi için kanıt sağlar. [J] Gecikme kontrolünün tamamen kaybolması Meteor'u kalabalıkta yaygın bir anlık yüke çevirir. Bin bekleyen olayda iptal/temizleme kuyruk maliyetini ve görünür iniş uyarısını denetle.

**Şarapnel ve artçı farklı görevlere ayrılır.** [H] Parçalar bir sonraki komşuya taşıyıcı açar, artçı cephe önceden vurulmuş hedefte seçilmiş durum dalını çalıştırır veya bir sonraki hedefe açar. Yağmur kendi alt dalını serpiştirir. Aynı meteorun bir alt dalı aynı hedefe tekrarlı teslim olmasın. [J] `SpawnFragments.fragment`, `ExpandingRing.ring`, `MultiImpact.mini` ve `ScatteredImpacts`. `impact_group_uid` ile dal başına tek teslim ve `schedule` sahibi/epoch. Godot ve Python aynı ziyaret kurallarını kullanır. [M] `meteor2` artçı gecikmesi 0,70→0,35 sn, çıplak ve üç aşılı konak. Mevcut slot dağılımı zemin olayı bekleyen A ve B tariflerinin karşılaştırmasıyla okunabilir. [J] Serpinti ve her cephe ziyareti yeni bir alan üretirse geometrik büyüme olur. Bin olayda kuyruk uzunluğu ve benzersiz hedef temasları ölçülmeli. Şarapnel, dalga ve yağmurun kontrol veya durum etkileri ayrı okunabilmeli.

[J] İlk uygulama turu için Yumruk ve yaşayan çıpa, erken başlayan sürü, beslenebilen lav alanı ve ayrışan Meteor dalları değerlendirilebilir. Bunlar sırasıyla ordu ölçeğini tek gövdenin gücünden ayırır, yerli ve B başlangıç farkına dokunur, volkan vadisine hücre etkileşimi verir ve mevcut Meteor taşıyıcılarını kullanır. Sürüde durum devri ve Meteor'da işaret tüketimi daha geniş etkileşim testi gerektirir. Bu sıranın onayı Claude'a aittir.

## [J] Denge hedef bantları

Bantlar klasik haritadaki 1500 baz HP akışında tek G5 kule için Faz B ayar hedefidir. Beş taşıyıcıya aynı G5 çağrı aşılanır. **Konak katı** aşılı DPS / eşleşen çıplak konağın DPS'i, **ek katkı** ise (aşılı DPS − çıplak konak DPS'i) / çağrı rününün kendi çıplak DPS'idir. Konak katı beş taşıyıcının ortancası üstünden izlenir. Ek katkı bandı uyumlu taşıyıcılar için kullanılır. Örneğin Işık'ın çıplak 72,80 DPS'i, aynı mutlak katkıyı Elektrik'in 216,78 DPS'ine göre çok daha büyük bir kata dönüştürür. Bir yuva hedef bulamazsa düşük sonuç geçerli bir crafting bedelidir.

| G5 rünü | [M] Yerli gerçek DPS | [M] Mod B ortanca konak katı / ek katkı aralığı | [J] Yerli DPS bandı | [J] Ortanca konak katı / ek katkı bandı |
| --- | ---: | ---: | ---: | ---: |
| Golem | 259,97 | ×5,99 / ×1,81–4,16 | 215–285 | ×2,2–3,2 / ×0,65–1,55 |
| Kovan | 44,07 | ×2,87 / ×3,11–9,19 | 80–135 | ×1,6–2,8 / ×0,65–2,25 |
| Volkan | 171,90 | ×2,94 / ×1,42–2,44 | 150–220 | ×1,7–2,7 / ×0,65–1,65 |
| Meteor | 231,12 | ×1,56 / ×0,20–0,53 | 190–270 | ×1,35–2,0 / ×0,25–0,80 |

- **Golem.** [M] Seçimli G5 Zincir 1.297,73 DPS ve tepe 120 gövde. Delme 656,84 DPS ile çıplak Işık'ın ×9,02'si. G3 Zemin Darbesi seçimi Zincirde 577,67 DPS ile aynı grade'deki Golem çağrısının 473,89 DPS'ini geçiyor. [J] Yerli gücü koruyarak hem Mod B'deki canlı gövde katkısını hem Mod A disk temasını ayrı ayarla. Golem ömrünü kısaltan ortak skalerin yerli sonucu 156,60'a indirmesi, ortak ömür/hasar ayarının tek başına hedefi kaçırdığını gösterir.
- **Kovan.** [M] Yerli başlama 1,5→0,5 sn ile 44,07→52,70 DPS. Aynı değişiklik Zincir aşısını 621,64 DPS'de bırakıyor. Isırık aralığı 1,0→0,75 sn ile yerli 55,29 DPS. Yerli G5 ortalama 3,74 canlı böcek taşırken tek Zincirli Kovan G5, gövde ve böcek birlikte, 755 tepeye ulaştı. Zehir'in ısırığa eklenmesi 35.194 durum uygulaması ve +107,59 gerçek DPS verdi. Bu fark, durum devrini her ısırığa bağlamanın yükünü gösterir. [J] Yerli başlangıç ve hedefte geçirilen süre üzerinde iki ayrı adım gerekir. B'nin aynı anda yaptığı çağrı sayısı korunarak aşı katkısı ayarlanabilir.
- **Volkan.** [M] Zincirde 636,84 DPS, Çatalda 577,77, kendi Sıçrama yuvasında 416,19. Üç aşılı yerli Volkan G5 399,83 DPS ve 391 Zehir uygulaması üretti. Lav alanı 4 sn'den 2,5 sn'ye inince aynı tarif 359,10 DPS ve 316 Zehir uygulaması verdi. [J] Gücü ilave top ve alan konumu üzerinden ayır. Lav alanı başka aileye anlamlı bir teslim yüzeyi sağlar. Atağa katılan alan payı, saldırı temposu ve alanda kalan düşmanlar birlikte izlenmeli.
- **Meteor.** [M] Kendi başına 231,12 DPS ve sıfır öldürme, üç aşının ardından 595,58 DPS ve beş öldürme. Artçı dalı aynı koşuda 764 Zehir uygulaması teslim etti. Mod B'de beş yuvada +46,05…+122,22 DPS. [J] Gecikmeli darbe ve artçı dalı güçlerini koruyabilir. Ayar önceliği ikincil inişlerin teslime katıldığı durumlar ve işaret tüketimidir. [M] Düşüş gecikmesi 0,80→0,45 sn iken yerli DPS 231,12→243,12, Zincir aşısı 339,00→334,80 oldu. Bu ölçüm iki teslim yolu için ayrı hız ayarını destekler.

[J] Bantlar tek başına kabul ölçütü değildir. Aynı mana ve taşla ek kule alternatifi, öldürme/kaçak, aktif süre, durum teslimi ve L03 açık senaryo Faz B'de karşılaştırılmalı. Örnek yatırım 1500 HP akışında çıplak Elektrik G5 900 mana, Golem G5 ile Zincir 2.140 mana, üç aşılı Golem/Meteor G5 1.900 mana. Bu fiyatlar rün ve aşı ücreti içerir. Sandbox kule taşını ayrı raporlar. 220 HP'de aşırı hasar ve hedef paylaşımı, boss karışımında ise direnç ve azalan alan teması nedeniyle aynı katları beklemeyiz. G1 ve G3 için tabloda görülen güç basamakları ve teslim sayıları ayrı izlenmeli.

[J] Faz B'de 1.000 etkin gövde için örnek başına ısırık/temas sorgusu, alan üyeliği, bekleyen iş zamanlayıcısı ve kaldırılan sahip kayıtları mutlaka sayılmalı. Bu matrisin ölçtüğü tavan 755 etkin çağrı gövdesi ve ayrı MeteorFall tavanı 10 bekleyen düşüştür. Kare süresi ve 1.000 gövdeli kabul bu tablolardan çıkmaz. Okunabilirlik, gösterilen hedef ve olay ayrımı Claude'un görsel kararına bağlıdır.

[Ham sandbox makbuzları ve tekrar talimatları](results/README.md) · [Tüm ölçüm satırları](results/matrix.csv)