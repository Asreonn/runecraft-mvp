# RuneCraft — Supporter Sistemi ve 14 Yeni Kule Gövdesi
> **SUPERSEDED IN PART:** Supporter v1 is implemented (`docs/design/supporter/SUPPORTER_V1.md` is the implementation report; this plan file is history). Jolt/supporter timer state is **not** saved (DECISIONS, supporter section) — any "must persist in save" text below is void. Slot renames: poison G3 `heal_suppression` → corrosion (9 Dec), water slot migration (DECISIONS).
## Uygulama planı / geliştiriciye görev sözleşmesi — 23 Kasım 2026

> **Durum:** ONAYLANAN TASARIM KARARLARI + ÖNERİLEN UYGULAMA PLANI. Bu dosya kodun yazıldığını veya sayıların dengelendiğini iddia etmez.
> **Amaç:** Halihazırdaki Attacker gövdelerinin yanında, kendi saldırısı olmayan; dost kulelerin yeteneklerini güçlendiren veya düşmanların onlardan aldığı etkileri artıran 14 farklı Supporter gövdesi oluşturmak. Mevcut RuneCraft crafting motoru, pasifler, Lütuf/Uzmanlık ağaçları, kayıt ve performans sistemiyle entegre etmek.

## 0. İnceleme ve kaynak önceliği

Implementasyondan önce **çalışma dizinindeki gerçek güncel repo** okunmalı. Önceki belge ve raporlar yalnız bağlamdır; kodun bugünkü durumunun kanıtı değildir.

- 20 Kasım gövde/balance dökümünde 14 gövde görüldü: **Ritim, Nöbetçi, İşaretçi, Akıntı, Tuzakçı, Avcı, Hasat, Delici, Sekme, Prizma, Bozucu, Çan, Rezonans, Cellat** (4 Common / 4 Uncommon / 3 Rare / 2 Epic / 1 Legendary). Bunlar planlanan Supporter'lardan **ayrı mevcut gövdelerdir**. Özellikle eskiden `aura` teslimatı bulunan **Rezonans** adını yeni Supporter ile ID düzeyinde karıştırmayın; var olan gövdeyi sessizce silmeyin/dönüştürmeyin.
- Kaynak izleri: `data/tower_bodies_v2.json`, `scripts/tower.gd`, `scripts/towers.gd`, `scripts/combat.gd`, `scripts/minis.gd`, `scripts/rune_lib.gd`, `data/rune_mechanics_v1.json`, `scripts/save_system.gd`, ilgili UI, `data/meta/…`, test ve Developer Lab. **Dosya yollarının güncel olup olmadığını teyit edin.**
- Rune kit vNext raporunda **13 rün × G1–G5 = 65 yetenek**; G1 native saldırı, seçilmiş G2–G5 mekanik füzyonu, nested graft ve olay-soy (`lineage`) altyapısı var. Yeni Supporter bunları baştan ayrı bir crafting sistemi olarak kopyalamayacak.
- Daha önce konuşmada kabul edilmiş **üç crafting türü** korunur: (1) G2–G5 mekanik aşısı, (2) G1 doğal rün davranışını tetikleme, (3) aynı rün ailesinden yeterli grade'deki taşıyıcı ile tam hazırlanmış rün aktarımı. Supporter'da **hiçbirinden hasar veren bağımsız saldırı çıkmaz**; yetenekler buff/debuff projeksiyonunda değerlendirilir.
- Mevcut **Lütuf (kalıcı açılım)** ve **Uzmanlık (build)** sistemleriyle uyuşmalı. Sırf Supporter eklemek için eski kule/rün açılımlarını, puan ekonomisini veya kayıtları sıfırlamayın.

## 1. Değişmez tasarım kuralları

1. `tower_role`: şimdilik **`attacker`** ve **`supporter`**. Genişlemeye açık kayıt; roller arasında çok sayıda `if/else` veya kule ID karşılaştırması oluşturma.
2. Supporter **kendi hasarını, projectile'ını, hasar veren summon'ını veya AoE hasar olayını üretmez**. Attacker'ın saldırısına parametre/olay-dönüşümü ekleyebilir; ortaya çıkan hasarın sahibi Attacker'dır.
3. **Kule gövdesi NASIL desteklediğini belirler**: geometrisi, menzili, yoğunluğu, aralığı, hedef seçme ve yerleşim kuralı. **Ana rün NEYİ güçlendirdiğini veya zayıflattığını belirler**. Graftlar ana rüne koşullu bağlı bir destek davranışı oluşturur; derin graftlar ebeveyn graftın olayını dönüştürür.
4. Supporter'ın Dost/Düşman modu, mevcut kule hedef politikası arayüzüne benzer sade bir seçimdir. **Kule/düşman kimliklerinin tek tek seçimi YOK.** “En yakın iki kule”, “en yakın uygun düşman”, “en yakın iki Supporter” vb. **otomatik, deterministik** seçilir. Destek gövdesi ilerde gerekiyorsa tek moda kilitlenebilir; v1'de çoğunluğu iki modu da destekler.
5. Dost modu: dost **Attacker** kulelerin doğal rün/hasar/graft mekaniklerine destek verir. Düşman modu: alandaki düşmanlara kalıcı veya koşullu savunmasızlık uygular; **yeni hasar başlatmaz**. Bir Supporter aynı anda iki moda geçmez.
6. Doğrudan Attacker crafting'inin değeri korunur. Örnek: Attacker'a Bounce aşılamak **+3 sekme** (örnek) sağlarken, aynı mekanik Supporter'dan **+1 sekme** sağlayabilir. Attacker'da sekme yoksa 0→1, zaten 3 varsa 3→4. Destek kaynağının katkısı ayrı tutulur. Sayılar testle netleşir.
7. Aynı tür destek üst üste geldiğinde **mekanik başına birleşme sözleşmesi** kullanılır: sayısal katkılar toplanabilir, yüzdelikler belirli sıralama/kategoriyle birleşir, aynı özel olay dönüştürücü kopyalanıp ayrı hasar üretmez, kontrol etkisi direnç sisteminden geçer. Her kuleye özel istisna yazılmaz.
8. **Graft kapsamı:** Ana rünün buff/debuff etkisi graft koşuluna bağlı değildir. İlk graft uygun hedeflere mekanik destek ekler; onun altındaki çocuk graft yalnız **ebeveynin desteklediği/ürettiği olay** üzerinde çalışır. Birden fazla kardeş graft bağımsız olarak değerlendirilebilir; zincirdeki derinlik korunur.
9. Destek herhangi bir mekanik kazandırsa bile **hafif ve sınırlı bir sürümünü** kazandırır; Attacker'ın kendi crafting ile elde edebileceği gücü ücretsiz aynen kopyalamaz. *Genişletici* (mevcut değeri artıran) ile *dönüştürücü* (mevcut Attacker olayını başka teslimata çeviren) operatörler farklıdır.
10. Supporter->Supporter **doğrudan sayısal aura buff'ı varsayılan kapalı**; yalnız **Kavşak, Bağ Dokuyucu, Takımyıldız** gibi gövdelerin _yerleşim geometrisi/kaynak olarak diğer Supporter'ları okuması_ mümkün. Aura çarpanları birbirini sonsuz büyütmez.
11. Gelecekte 14. rün ailesi eklendiğinde Supporter gövdelerine özel yeni eşleşme kodu gerekmemeli: rün yeteneği tag/operatör/projeksiyon tanımıyla mevcut bütün uygun gövdelere otomatik uyarlanmalı. Yepyeni bir operatör türü gerekiyorsa **bir kere genel operatör** eklenir.
12. Kullanıcı onayı olmadan rün yeteneklerinin Attacker'daki doğal işlevini değiştirme; yalnız yeni destek projeksiyonu ekle. Prototip sadeliği, 45° voxel/low-poly dünyası, grid kullanımı ve mevcut crafting UI korunur.

## 2. Kule listesi: 14 Supporter

**Rarity önerisi:** Common ×4, Uncommon ×4, Rare ×3, Epic ×2, Legendary ×1. Başlangıç katsayıları **konsept**; `balance_report` olmadan final sayılmaz. Etki gücü çarpanı **ana buff/debuff operasyonunun etkinliği** içindir; doğrudan ×hasar demek değildir.

| ID / Görünen ad | Rarity | Kule kimliği / uygulama bölgesi | Otomatik hedef / yerleşim kuralı | Avantaj & yumuşak bedel |
|---|---|---|---|---|
| `support_core` — **Çekirdek** | Common | Küçük daire, yüksek etkinlik | Daire içindeki uygun dost Attacker'lar **veya** düşmanlar; kimlik seçimi gerekmez | Az hedef, örn. destek yoğunluğu ~×1,5; sıkı dizilim ödülü |
| `support_horizon` — **Ufuk** | Common | Geniş daire, düşük yoğunluk | Alanındaki bütün uygun hedefler | Çok geniş kapsama, örn. ~×0,5 yoğunluk |
| `support_director` — **Yön Taşı** | Common | Sabit veya otomatik yönlenen koni | Yakınlarda hedef yoğunluğunu en fazla kapsayan **geçerli açı** (grid adımları); kararlı yeniden yönlenme | Güçlü sektörel destek; arkası boş |
| `support_pulse` — **Nabız** | Common | Zamanlı destek penceresi | Alanındaki hedefler, periyodik olay | Her zaman açık değil; örn. belirli aralıklarla kısa kuvvetli etki |
| `support_resonator` — **Alan Rezonatörü** | Uncommon | Yakındaki Attacker'ların **gerçekten ürettiği** alan/field bölgelerini destek kapsama alanı olarak kullanır | En yakın uygun Attacker alan kaynağını veya bütün uygun alanları tanımlı sayma kuralıyla otomatik izler | Alan kullanan build'de özel yerleşim değeri; bağımsız alan üretmez; `attacker` Rezonans gövdesiyle farklı kimlik |
| `support_annulus` — **Çember Mührü** | Uncommon | Ortası boş, halkasal bölge | Yalnız iç-dış yarıçap arasında kalan hedefler | Yola/yerleşime duyarlı; merkez kör nokta |
| `support_twins` — **İkiz** | Uncommon | Seçim kapasitesi tam **2 hedef** | Dost modunda **en yakın iki uygun Attacker**; düşman modunda **en yakın iki uygun düşman**; mesafe eşitse stabil `instance_id` | İki odağa iyi katkı; üçüncüyü etkilemez; oyuncu hedef seçmez |
| `support_accumulator` — **Biriktirici** | Uncommon | Süreyle artan destek yoğunluğu | Uygun hedef alan içinde kaldıkça kendi hedef-kaynak sayacı artar; çıkınca sıfırlar | Sabit konum/uzun karşılaşma ödülü; yeni hedefe zayıf başlar |
| `support_crossing` — **Kavşak** | Rare | **Farklı Supporter kapsama bölgelerinin gerçek kesişimi** | Kesişim alanlarında kalan uygun hedefleri otomatik seçer; yalnız geometri kullanır | Supporter dizilimiyle güçlenir; kendi buff'ını başka Supporter'a çoğaltmaz |
| `support_tracker` — **İz Sürücü** | Rare | Tek hedef üzerinde takip edilen hareketli destek | Dost: menzildeki uygun Attacker'lar arasından hedefleme skoruna göre otomatik; düşman: tehdit/yol ilerlemesi/mesafe skoruna göre otomatik; kısa hysteresis | Düşman hareketine tepki verir, ama hedef değişimi masraflı/ara verir; Monolit'in sabit büyük gücünden farklı |
| `support_weaver` — **Bağ Dokuyucu** | Rare | Yakın kulelerden **bağ grafı** kurar | Deterministik en yakın uygun düğümlerle bağ kurar; dost modunda bağlı Attacker'ları, düşman modunda bağlı Attacker yakınındaki düşmanları kapsar | Zincir dizilimi teşvik eder; bağlantı yoksa değeri az; kademeli graf büyütme için kaynak/mesafe maliyeti |
| `support_sacrifice` — **Fedakârlık Monoliti** | Epic | Tek hedef, çok yüksek etkinlik | **En yakın uygun Attacker / en yakın uygun düşman**; kilitli hedefi kısa süre korur, elverişsizse otomatik yeniler | Büyük tek hedef destek; ikinci hedef yok; İkiz'den de İz Sürücü'den de farklı |
| `support_threshold` — **Eşik** | Epic | Uygun hedefin gerçek savaş durumuna göre destek | Dost: desteklenen Attacker'ın saldırdığı hedef belirlenen can eşiğindeyse; düşman: kendi canı eşiğin altındaysa. Hedef seçimi otomatik | Koşullu yüksek etki; normal zamanda düşük veya sıfır ek katkı; yeni düşman statüsü uydurmaz |
| `support_constellation` — **Takımyıldız** | Legendary | Kendisi + **en yakın iki farklı Supporter** konumu ile üçgen bölge | İki partner otomatik seçilir; eşitlik ID ile; alan yalnız üçgen içi; partner hareketi/satışı/ölümü otomatik günceller | Güçlü taktik geometri; 3 uygun düğüm yoksa düşük pasif etkinlik veya açıkça “eksik bağlantı”; **oyuncu partner seçmez** |

### 2.1. Yalnızca görünüşü değil oyunu değiştirmeliler

- Çekirdek/Ufuk: **ölçek farkı**. Çekirdek/İkiz/Monolit: **kalabalığa karşı tüm hedef, yalnız iki, yalnız bir** farkı. Çember/Yön Taşı: **halka ile koni** ayrımı.
- Nabız/Biriktirici: **zaman penceresi ile hedef başına kalış süresi** farkı. İz Sürücü/Monolit: **dinamik hedef takibi ile sürekli tek hedef yüksek yatırım** farkı.
- Alan Rezonatörü/Kavşak/Bağ Dokuyucu/Takımyıldız: sırasıyla **Attacker'ın hasar alanını devralma / Supporter alan kesişimi / yakınlık grafı / üçgen bölge**. Bunlar aynı davranışın yalnız yarıçap varyantları değildir.
- Özellikle `support_resonator`, Attacker alanının **hasarını tekrar çalıştırmaz**. Yalnız o alanın geometrisini/ömür aralığını destek selector'ı olarak kullanır. Anlık AoE isabetinde destek için event-snapshot; devamlı field'da field ömrüne bağlı pencere.
- İlk implementasyonda 14'ü de **Dost/Düşman** modu desteklesin; veri modeli `allowed_modes` içerdiğinden tasarım ileride özel yalnız-dost/y yalnız-düşman kule eklenmesine açık kalsın.

### 2.2. Otomatik seçim sözleşmesi

Oyuncu *yalnızca* Supporter'ı kurar, rün/graft düzenler ve mevcut UI'dan **Dost/Düşman** modu seçer. Kule, düşman, bağlantı partneri, üçgen düğümü, halka hedefi, koni yönü **elle atanmaz**.

Sıralama: `eligible → mode-specific scorer → stabil sort → capacity`; eşitlikte `distance_sq → placement_serial/instance_id`. `nearest 2` tam iki veya mevcutsa daha az hedef; harita dışı/görünmeyen/uygunsuz kule yok. Düşmanlar yalnız gerçek/aktif varlıklardan. **Hysteresis** ile her frame farklı hedefe sıçrama önlenir; sahte kalıcı kilit olmaz. `target_mode` değiştirilince önceki bonusların temizliği atomik, geri kazanım deterministik. Otomatik seçim görseli tooltip/alan önizlemesinde açıklansın.

## 3. Rün ve crafting entegrasyonu — yeni saldırı üretme

### 3.1. Dört aşamalı SupportProgram

1. **Gövde:** `Role=supporter`, `TargetMode=ally|enemy`, `CoverageProvider`, `DeliveryClock`, `PotencyProfile`, `TargetPolicy`.
2. **Ana rün:** `EffectSelector` + dost modu `BuffBase` / düşman modu `DebuffBase`. Örn. ana rün Zehir: dost hedefte gerçek zehir üreten mekanizmaları destekler; düşman alanında zehir direnci koşulsuz azalır. **3 saniye koşulu ana rüne uygulanmaz.**
3. **İlk graft(lar):** aynı ana rünün **uygun hedefleri** üzerinde ek destek modifikasyonları. Örn. `Poison → Bounce`: Zehir hasarı üreten dost Attacker'ın saldırısına küçük +sekme katkısı; düşman modunda son N saniyede zehir hasarı almış düşmandan **zaten var olan sekmelerin hak tüketimini** değiştirir.
4. **Derin graft:** ebeveyn destek operatörünün ortaya çıkardığı **aynı olayın teslimini/özelliğini** değiştirir. Örn. `Poison → Bounce → Crater`: Dost modunda Bounce ile ulaşılan isabeti **tek hedef isabetinden küçük alan isabetine dönüştürür**; bağımsız ikinci saldırı üretmez. Düşman modunda uygun sekme çarpışmasında **Sarsıntı** uygular.

Şema **sınırsız sabit üç katmana mahsus değildir**; genel ağaç gezginiyle her nested dalın `scope, parent_op_id, trigger, attribute selector, owner` alanları korunur. Kardeş dallar ayrı değerlendirilir; aynı event'in iki kez kaynağa yazılması önlenir.

### 3.2. Referans tarif: `Zehir → Bounce → Crater`

| Durum | Beklenen sonuç |
|---|---|
| Dost, ana Zehir | Etkilenen Attacker gerçek zehir hasarı üretiyorsa rün temalı küçük güçlendirme; **üretmiyorsa zehir hasarı yaratma** |
| Dost, Bounce alt dalı | Bu uygun Attacker'ın sekme kapasitesi `+1` (örnek); yoksa `0→1`, varsa `3→4`. Attacker'a doğrudan yapılan graft örn. `+3` ile **aynı güçte değil** |
| Dost, Crater derin dalı | **Bounce kapsamındaki isabet** küçük AoE isabetine *dönüşür*; mevcut hasar bütçesi paylaşılır, Supporter kaynaklı ayrı hasar yaratılmaz |
| Düşman, ana Zehir | Destek alanındaki **bütün düşmanların** zehir direnci azalır; geçmişte zehir almış olma şartı **yok** |
| Düşman, Bounce alt dalı | Yalnız son `T` saniyede zehir hasarı almış uygun düşmandan **mevcut sekme** yapıldığında hak eksilmez: ör. `2 hakla geldi → 2 hakla çıktı`. **Sekmesi olmayan saldırıya yeni sekme verilmez**. `T` örn. 3 sn, data üzerinden ayarlanır |
| Düşman, Crater derin dalı | Ancak ebeveyn Bounce'un **o uygun düşmandan çıkan/geçerli sekme olayı** ile ilişkili isabette kısa **Sarsıntı**; bağımsız patlama/ek hasar yok |

**Özellikle test:** Dost tarafında `Poison` ana rünün filtrelediği **kule** uygunluğu, düşman tarafında `Poison` ana rünün **pasif direnç düşürmesi** ve alt graftın **yakın geçmişte zehir almış düşman** şartı aynı şey değildir. Ayrı predicate katmanları olacak.

### 3.3. Yeni genel mekanik projeksiyon sözleşmesi

Her rune ability kaydı en az şu kavramları taşıyabilmeli:

- `mechanic_tags`: `poison`, `periodic`, `bounce`, `area_impact`, `freeze`, `ring`, `summon`, `mana`, `threshold` vb. **Gerçekte üretilen etki** kaynak rün kimliğinden daha önemlidir: Zehir'den aşılı bir stacking operatörü Ateş Burn'ünü geliştiriyorsa sonuç `burn` kalır.
- `support_projection.ally`: uygun dost mekanik özelliği, `additive`/`multiplier`/`transform` gibi **support** operatörü, düşük değer profilinin uygulanacağı alan.
- `support_projection.enemy`: uygun düşman özelliği/son-hasarı, savunmasızlık, isabet olayı modifier'ı veya koşullu kontrol. Düşmana buff vermemeli.
- `delivery_contract`: event türü, doğrudan/sekme/alan/movement/status tick ayrımı; olaysız destek efekti; dal/parent scope.
- `source_context`: `attacker_tower_id`, `supporter_id`, `rune_id`, `ability_id`, `graft_path`, `owner_event_id`, `lineage`, `damage_kind`, `status_kind`, `crit_source` vb. Hasar ve ekonominin sahibi Attacker olarak kalır.

**YASAK:** `if donor_rune == 'poison' and supporter == 'twins'` gibi çift bazlı kombinasyon kodu. Kabul edilen özel kod yalnız **genel operatör sınıfı** ve **gövde CoverageProvider/TargetPolicy stratejisi** seviyesindedir. Rune yeteneğinin `projection` konfigürasyonu veri odaklıdır.

### 3.4. 65 yetenek destek incelemesi

Uygulama için **13 × 5 = 65** yeteneğin tamamı iki bağlamda denetlenmeli: `ally` projeksiyon, `enemy` projeksiyon. Çoğu ortak operatörlerden üretilecek. Çok özel bazı yetenekler (SummonGolem/Volcano/Hive, Stone Skin, Mother Hive, Mana Crystallize) sırf hasar kodundan dolayı otomatik summon yaratmamalı: **uygun projeksiyon** tasarlanmalı ve test edilmeli. Teknik olarak anlamsız bir sonuç *sessiz no-op* olarak bırakılmamalı; gerekli destek projeksiyonu açık, faydalı ve crafting önizlemesinde görünür olmalı.

Gelecek rün kuralı: kayıt doğrulayıcı yeni rünün her G1–G5 yeteneğinde `mechanic_tags`, `support_projection.ally/enemy` veya operatör tabanlı varsayılan projeksiyon bulmalı. Belirsizlik varsa CI `UNRESOLVED_SUPPORT_PROJECTION` üretmeli; **otomatik “çalıştı” deme**. Yeni mekanik family eklendiğinde genel projeksiyon kaydıyla sistem bütün Supporter sınıflarına yayılmalı.

### 3.5. G1 / tam rün aktarımı

Attacker'daki üç crafting modu **aynen korunur**; Supporter üzerinde bu tarifler de seçilebilir. G1 aktarımı donor rune'nin grade'ine kadar doğal beceri setini *support davranış kaynağı olarak* çalıştırır; bunu hasar veren bir saldırı çağrısı saymayın. Tam rün aktarımı, **aynı aile iki rün** ve **taşıyıcının hazırlanmış rünün kullandığı en yüksek grade'den düşük olmaması** koşulunu korur; bütün graft dalları proje edilir, çift native saldırı/hasar oluşmaz. Save ve ağaç şeması korunur.

## 4. Yeni kontrol etkisi: Sarsıntı

**Sarsıntı**, Freeze ile Chill arasında ama toplamda daha kısa bir kontrol etkisidir. Düşman **kısa an durur**, ardından hızı **yaklaşık 1 saniye** içinde kademeli artarak o anda geçerli etkilerle belirlenen hıza geri gelir. Gözle görünür ama oyuncunun oyunu tamamen kilitlemesine izin vermeyecek kadar hafiftir.

- Örnek parametreler: `stop_duration` ~0.08–0.15 sn, `recovery_duration` ~0.85–1.0 sn; `curve` hızlı değil **kademeli**. Test ve pacing ile değişebilir.
- `velocity_factor(t)` durma sonunda 0'dan 1'e artar. Normal hıza kör şekilde dönülmez: **mevcut Chill/diğer yavaşlatmalar** hâlâ hesaba katılır; Freeze devam ediyorsa hareket 0 kalır.
- Mevcut `control_dur` / hedef bazlı kontrol direnci, Sarsıntı'ya da uygulanır; tekrar vurulmalar sonsuz sıfır-hız döngüsü veya hiç hareket edememe yaratmaz.
- Aynı olay birden çok destekten Sarsıntı getirirse yeni ayrı hareket kesintileri üretmek yerine `stack_policy` ile çözülür. Düşman kimliği, olay kimliği ve kaynak path üzerinden çift tetik engellenir.
- Sarsıntı düşman yol takibini, animasyonunu, grid ilerlemesini veya öldürülme sayacını bozmaz. VFX kısa, voxel görselliği temiz. Tooltip: **"Kısa süre durur; yaklaşık 1 saniyede hızlanarak eski etkili hareket hızına döner."**

## 5. Stacking, sahiplik, kritik ve hasar güvenliği

- **Stack C kararı:** +sekme, belli `attribute` katkıları data tanımlı toplama/çarpma kullanır. Aynı `AreaConvert` iki kez bindirildiğinde iki ayrı ek darbe doğmaz; alan geometrisi birleştirilir veya güçlü olan geçerli olur. Sarsıntı mevcut kontrol direnç sistemine tâbi.
- `support_source_id + parent_op_id + event_id` ile tek işlem tek uygulama. Düşman geçerli zehir hasarını gerçek `damage_applied` olayından takip eder; yalnız status etiketi yeterli olmayabilir. Zehir ana debuff'ı için önceki zehir şartı **aranmaz**.
- Düşman Bounce desteği yalnız zaten var olan **sekme aktarımında** çalışır; sekme hakkını yeniden oluşturmadan **o geçerli çıkışın tüketimini iptal eder**. `lineage` ve daha önce vurulan hedef seti korunur; aynı düşmana sonsuz dönüş yapılmaz.
- Dost Bounce desteğinde 0→1 geçişine izin vardır; `supporter_generated` provenance bilgisi yer alır. Doğrudan graftın native hop sayısı ayrı raporlanır.
- Crater dönüştürücü **mevcut Attacker isabetinin teslimini** ufak alana genişletir; Supporter'a hasar/kill/mana/crit ownership aktarmaz, ikinci bağımsız `hit` yaratmaz. Küçük yumuşak hasar paylaşımı dengeleme simlerinden seçilir.
- Kritik normal kule saldırısı kurulurken **bir kez roll** edilir. Dönüştürülmüş isabetlerin kritik bilgisi orijinal kaynak kuralından gelir; destek kaynaklı olaylar yeni bağımsız kritik roll yapmaz. DoT stackleri kule/kaynak bazlı ayrı kalır.
- Denge: +sekme sayısı, alan dönüştürücü, yayılma ve buff çarpanları gerçek tetik hacmine göre ölçülür. Yapay 1-olay/2 sn gibi kör proc sınırları getirmeyin; mevcut lineage ve basınç modeliyle ölçün.

## 6. Veri odaklı önerilen mimari

**Önerilen dosya/servisler (güncel repo incelendikten sonra isim uyarlanabilir):**

- `data/supporter_bodies_v1.json`: 14 gövde; rarity, `coverage_provider`, `range`, `potency`, `delivery_clock`, `target_policy`, `allowed_modes`, `stack_profile`, unlock/ref ID.
- `data/support_projections_v1.json` ya da ana rune ability metadata genişletmesi: `ability_id → mechanic_tags → ally/enemy support_ops`. **İkinci paralel rune kataloğu yaratma**; ana spec'in tek otorite olmasını koru.
- `scripts/support/support_coverage.gd`: circle/cone/annulus/attacker_area/overlap/graph/triangle/target/focus provider'ları. Veri kaydından parametre alır.
- `scripts/support/support_selector.gd`: duyarlı ama deterministik otomatik hedef sıralaması ve hedef yaşam döngüsü.
- `scripts/support/support_compiler.gd`: mevcut recipe/compiled graph üzerinden *damage-free* `SupportProgram` üretir. Graft parent-child ilişkilerini korur.
- `scripts/support/support_runtime.gd`: ally modifier ve enemy vulnerability/query; dynamic aura add/remove/refresh; olay üzerine projeksiyon.
- `scripts/support/support_stack.gd`: genel mekaniğe göre birleşim, provenance, snapshot, invalidation; iki Supporter'ın bir etkisini iki kez değerlendirmeme.
- `scripts/combat.gd`: `StaggerRecovery` ve attacker-owned event transform hook'ları; mevcut attack path'i komple kopyalama.
- UI: kule kartı, `Dost/Düşman` hedef seçimi, menzil ve destek alanı ghost/preview, hangi kulelerin destek aldığı, gerçek etkisi ve debuff koşulları. **İkiz/Takımyıldız için tek tek hedef seçme UI'si çıkarma.**
- Meta: Lütuf'ta yeni Supporter gövdeleri ayrı tekil unlock'lar; Uzmanlık'ta uygun rün/summon/alan/supporter sinerji node'ları (yeni skill tree kararlarını bozmadan). En az bir erken erişim gövdesi **Çekirdek** önerilebilir; mevcut unlock durumuna göre doğrula.

### 6.1. Gövde kaydı örneği — şematik, doğrudan üretim JSON'u değil

```json
{
  "id": "support_twins",
  "role": "supporter",
  "rarity": "uncommon",
  "allowed_modes": ["ally", "enemy"],
  "coverage_provider": "nearest_targets",
  "target_policy": {"capacity": 2, "sort": ["distance_squared", "instance_id"]},
  "potency_profile": "two_target_focus",
  "can_deal_damage": false,
  "auto_target": true
}
```

### 6.2. Runtime basamakları

1. **Load/validate** data + rune ability projections + gövde role invariant.
2. **Compile** Supporter rune recipe → `SupportProgram` ve açık parent-child graft graph.
3. **Acquire** coverage ve otomatik hedefler (event-driven refresh: kule inşa/yıkım, düşman grid değişimi, field spawn/expiry, mode switch, target death).
4. **Apply base** (mod ve ana rün) hedeflere; ayrı `support_buff` / `support_debuff` kayıtları.
5. **Process graft**: ilk graft uygunluk filtresini değerlendir, nested graft ebeveyn olayını dönüştürür. Gerekirse Attacker'ın event hazırlığına/modifier pipeline'ına bağlan.
6. **Aggregate** destek katkılarını mekanik türüne göre birleştir, invalidation ve aura sona ermesini yönet.
7. **Execute** gerçek hasarı yalnız Attacker combat üzerinden ver; destek sadece öncelikli modifier/query/transform sağlar.
8. **Record** deterministik telemetri: etkilenen hedef, hangi graft, hasar/olay değişimi, katkı kaynağı, kontrol süresi, gerçek FPS.

## 7. UI/UX, dünya, içerik ve meta ilerleme

- Kule satın alma/yerleştirme: Attacker ve Supporter tek mantıksal gövde sisteminde ayrı kategorilerle listelenir. **14 Supporter** rarity kademeleriyle sunulur. Oyuncu yeni Supporter'a rün takar; mevcut crafting tree ve rune slot kullanılır. Yeni karmaşık Supporter editörü yapılmaz.
- Kule menüsü: Supporter kartı **özgün gövde davranışını** (“En yakın iki uygun kuleyi otomatik destekler”, “Bağlı iki Supporter ile üçgen alan oluşturur”) ve gerçek +/− katkıları gösterir. Yalnızca Dost/Düşman modu oyuncu tarafından değiştirilir; uygun olmayan modlar veriden disable edilebilir.
- Aura VFX: daire/koni/halka/üçgen/bağ; sade, düşük poligon, transparan hafif shader, kalabalıkta overlay. Kapsama alanını sürekli karoyu çizen ağır 3D halkalara çevirmeyin; seçiliyken minimal preview, gameplay'de hafif gösterge.
- Görsel tasarım: 14 gövde birbirinin rengini değiştiren klonlar olmasın; siluet ve ortak varlık dili ayrışsın. `asset forge` yaklaşımına uygun üretim; ayrı bir **asset üretim turu** ile basit siluet prototipleri, sonra kabul edilen final modeller. Planlama aşaması, onaysız 14 final asset üretme görevi değildir.
- Lütuf ağacı: her Supporter tek tek açılabilir. Dallar rarity/yerleşim ailesine göre bölünür; erken oyunda bir Supporter erişimi olmalı. Tüm alt ağaç zamanla açılabilir. Uzmanlık build ağacı destek güç çarpanı, stacking, aura kapsamı gibi opsiyonlar içerebilir; ikisini birbiri yerine kullanma.
- Gelecekteki artefact ve rün içerikleri: `supporter_role`, `support_effect_tags`, `on_support_apply`, `on_enemy_weakened`, `coverage_change` gibi genel event/tag bağlayıcıları eklenir. Yeni eser veya 2 yeni support rünü bu **planın zorunlu parçası değildir**; entegrasyon delikleri hazırlanır. Eserler Supporter'ın rün crafting'ini bypass ederek otomatik Attacker mekanikleri yaratmamalı.
- Save: `tower_role`, `support_body_id`, mode, ready/target runtime state (yalnız gerekli süreli buff/durum), rune graft yapısı ve rune item ownership. Old save'lerde Supporter olmaması normal; runtime caches yeniden hesaplanabilir. Sarsıntının kalan zamanı sürdürülmeli veya engine'deki kontrol-state politikasıyla tutarlı taşınmalı.

## 8. Uygulama fazları ve çıkış kriterleri

### P0 — Kod tabanı ve sözleşme denetimi
- [ ] Güncel 14 Attacker gövdesini, rarity, tag, current aura delivery ve rün slot yapılarını çıkar; eski/güncel çelişkileri not et.
- [ ] 65 yeteneğin support projeksiyon envanterini çıkar, her biri için dost/düşman davranışını veya genel operatör eşlemesini doğrula.
- [ ] Rune Kit V4 / skill tree rework ile yarışan değişikliklere dokunmadan modüler entegrasyon planını kesinleştir.

### P1 — Temel Supporter role ve motor
- [ ] `role=attacker|supporter`, `CoverageProvider`, auto `TargetSelector`, `SupportProgram`, data validation.
- [ ] Supporter'ın tek başına hasar üretmeyeceğine dair kod düzeyi invariant ve otomatik test.
- [ ] Tek rün, Dost/Düşman modları, aura girme/çıkma ve default stack policy uçtan uca.
- [ ] Mevcut Attacker DPS/crafting/save geriye dönük parity.

### P2 — 14 gövde ve otomatik seçim
- [ ] 14 gövdenin tüm geometry/delivery/identity kuralı uygula; listeyi card/tooltip/envanterde gör.
- [ ] `İkiz`: **iki en yakın Attacker** ve **iki en yakın düşman**; hiç manuel tıklama yok.
- [ ] `Takımyıldız`: iki yakın Supporter otomatik; üçgen degeneracy, satış ve hareket/placement değişiminde yeniden çözüm.
- [ ] Çember/Koni/Nabız/Biriktirici/Rezonatör gibi özel durumları davranış testleriyle ayır.

### P3 — Derin crafting ve saldırı olayı dönüşümü
- [ ] Tek ana rün + iki kardeş graft + 3/4/5 derinlik için parent scope doğrula.
- [ ] Dost: Bounce 0→1 ve 3→4; Crater tek hit→ufak AoE dönüşümü; Supporter'a kill/crit ownership kaçmaması.
- [ ] Düşman: Zehir ana debuff'ı koşulsuz; alt dal geçmiş-zehir predicate; **2 hakla geliş/2 hakla çıkış**; Crater→Sarsıntı.
- [ ] G1 davranış aktarımı + aynı aile tam prepared rune aktarımında grade ve graft ownership doğrulaması.

### P4 — Sarsıntı, denge ve performans
- [ ] `StaggerRecovery`: mikro duruş, ~1 sn ease ile önceki etkili hıza dönüş; Freeze, Chill ve kontrol direnciyle uyum.
- [ ] Farklı Supporter kombinasyonlarında stack ve idempotence; gerçek hasar/event sayıları, seken hit sayıları, alan toplam hasarı, ekonomide çift kredi yok.
- [ ] 14 Supporter + çok sayıda Attacker/düşman ile FPS; aura bölgelerini **her frame tüm kule/düşman çarpımıyla taramak yerine** spatial grid ve olay-temelli invalidation kullan.

### P5 — Meta, UI, asset ve teslim
- [ ] Kule açılımları / satın alma / rarity / tooltip / localization TR+EN / save migration / AI olmayan hedefleme önizlemesi.
- [ ] Minimal voxel siluetler onaylı tema ve gövde farklarıyla oluştur; alan gösterimini gözü yormadan tamamla.
- [ ] Developer Lab'da 14 gövde × iki mod × 13 ana rün, nested graft, stacked support, Stagger test presetleri.
- [ ] Godot/Python referans parity varsa korunur; mevcut testler yeşil; yenileri ayrı raporlanır. Sadece headless testle “GPU/render sorunsuz” iddia edilmez.

## 9. Asgari QA senaryoları / başarısızlık koşulları

1. **14 gövde ve rarity:** doğru ID, doğru role, uygun unlock, doğru şekil, Attacker'ların mevcut eski davranışı bozulmaz.
2. **İkiz seçimleri:** 3 kuleye yakında yalnız en yakın **iki** etkilenir; iki kulenin yer değiştirmesi ID tie-break ve hysteresis ile deterministik sonuç verir. Düşman modu farklı hedefe geçer.
3. **Zehir tek başına düşman:** Zehir görmemiş ama alan içindeki düşmanın zehir direnci azalır; 3 sn koşulu **uygulanmaz**.
4. **Zehir/Bounce/Crater düşman:** Zehir görmüş uygun düşmandan `2→2` hakla sekilir; diğer düşman `2→1` normal tüketir. Alt graft **yalnız ebeveyn Bounce** isabetinde kısa Sarsıntı verir.
5. **Zehir/Bounce/Crater dost:** Doğal sekmesi olmayan uygun kule `0→1`; doğal sekmesi olan `3→4`; sekme isabeti alan dönüşümü toplam hasar bütçesini muhafaza eder ve kill sahibi Attacker'dır.
6. **Derinlikle ilişki:** `Poison → Bounce → Crater`, `Poison → Crater → Bounce` ve iki ayrı kardeş graft **aynı sonuç olmak zorunda değildir**; program text, semantik ve event trace farklıdır.
7. **Supporter stacking C:** iki buff sayısal katkıyı doğru birleştirir, iki aynı AoE dönüştürücü saldırı kopyalamaz; hata ayrımı.
8. **Takımyıldız:** 2 partner yoksa kullanıcıya açık fallback; 2 uygun partner gelince otomatik üçgen; satıldığında hesap ve VFX temizlenir.
9. **Supporter->Supporter:** doğrudan sayısal çarpım yasak; Kavşak/Takımyıldız geometri bağımlılığı çalışır.
10. **Kontrol:** Sarsıntı + Chill, Freeze ve tekrar tekrar uygulamada hareket sıfıra kilitlenmez; 1 saniyede hızlanma görülebilir.
11. **Yeni rün testi:** Sahte bir yeni yetenek, mevcut support operatörü/tag'ini tanımladığında bütün uygun Supporter gövdelerinde **yeni özel `if rune_id` yazmadan** çalışır; tanımsız family CI'da açık hata.
12. **Save migration ve UI:** 14 gövde + mode + graftlar kayıt sonrası aynı sonucu verir; eski save açılır; yanlış hedef türü imkânsızdır; kullanıcıdan kule/düşman kimliği seçmesini isteyen arayüz yok.

**Minimum kapsam:** 14 × 2 gövde-mod davranış testi; 13 ana rün × 2 mod temel projeksiyon; 65 yeteneğin her birinin iki modda projeksiyon sözleşmesi; azami derin crafting örnekleri ve en az 12 uçtan uca QA. Bu, sadece doğrulama taban çizgisidir; çoklu Supporter kombinasyonlarının örneklemli testleri eklenmelidir.

## 10. Kabul edilmemesi gereken kestirme uygulamalar

- “Destek kulesi” diye Attacker'a sadece aura shader ekleme; her Supporter'ın **mekanik açıdan ayrı seçim/yerleşim değeri** olmalı.
- Tüm Supporter'ların aynı `area_multiplier` ve tek `get_nearby_towers()` fonksiyonuyla farklı renklerde sunulması kabul edilmez.
- Rün çiftlerine, Supporter gövde ID'lerine özel uzun `if/else` veya kopyala-yapıştır 14 class scripti kabul edilmez; generic registry + pluggable target/coverage/clock stratejileri kullan.
- Supporter kendi hasarını, otomatik G1 meteor saldırısını veya yersiz summon üretmemeli. **Attacker crafting'i yerine geçmemeli.**
- Rün ana etkisi, kendi graftının şartını sağlayamadı diye kapanmamalı. Zehir ana debuff'ının “son 3 saniyede zehir yeme” şartına bağlanması hatadır.
- Player'ın “İkiz hangi iki kule?” veya “Takımyıldız hangi iki partner?” sorularına elle seçim UI'si getirilmeyecek.
- Gereksiz yeni arayüz paneli, gerçekçi texture, yüzlerce çemberli yerleşim görüntüsü veya eski kayıtların sessiz silinmesi olmayacak.
- Test raporu olmadan 65/65 projeksiyon, perf veya balance tamamlandı denmeyecek. Bir yeteneğin işlevsiz kaldığı açıkca raporlanmalı ve düzeltilmeli.

## 11. Geliştirici teslim paketi

1. **Mimari fark raporu:** mevcut sistemin neyi desteklediği ve hangi servislerin eklendiği.
2. **14 Supporter gövde veri kataloğu** + TR/EN isimler, rarity, scope, otomatik hedefleme açıklaması, UI tooltip.
3. **65 mekanik × iki mod** projeksiyon matrisi; G1 ve nested craft örnekleri.
4. **Sarsıntı** kontrol mekanizması + telemetri (durma, toparlanma, kontrol direnci).
5. Godot unit/integration/sandbox testleri, mevcut baseline farkları, render/FPS ve save migration sonucu.
6. Onaylı görseller veya görsel tasarım eksikleri, açık kalan sayısal denge kararları ve tam dosya değişiklik listesi.

**Başarı ölçütü:** Oyuncu Çekirdek/İkiz/Kavşak/Takımyıldız arasında gerçekten farklı dizilim ve build stratejisi seçer; hangi rünü takarsa taksın support davranışı tutarlı olur; nested graft ilişkileri korunur; hedefler otomatik seçilir; mevcut 14 Attacker ve crafting sistemi zarar görmez.
