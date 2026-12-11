# Wind / Rüzgâr — mekanik tasarımı ve uygulama haritası
> **SUPERSEDED header:** Implemented as a provisional candidate (DECISIONS Wind section, 22 Nov; numbers unapproved). §1 "13 runes" snapshot is dated 22 Nov; the "tasarım önerisi; uygulanmadı" status above is stale.

22 Kasım 2026 · `work/wind_design`, round 1 · **tasarım önerisi; uygulanmadı, denge ölçülmedi.**

[x] Kullanıcı isteği: mevcut rünleri kopyalamayan Wind rününü planla, uygulayıcıya aktar.
Bu görev yalnız bu belgeyi ve `work/wind_design/ROUND_1.md` dosyasını üretir. Salt-okunur görev
sınırı nedeniyle `TODO.md` güncellenmedi. Godot, test koşucuları, sandbox ve varlık üretimi çalıştırılmadı.

## 1. Bağlayıcı taban ve canlı ağaç farkları

- Öncelik: [DECISIONS](../DECISIONS.md), özellikle **Rune Kit vNext**, **VN3**, **Crafting Engine V4**.
  [RUNE_MECHANICS](../RUNE_MECHANICS.md) ve [CRAFTING_V3](../CRAFTING_V3.md) tarihsel bağlamdır;
  eski ×0,72 derinlik, taşıyıcı dışı ×0,5/ICD, mini ömür ve 16 uygulama sınırı geri getirilmez.
- [RUNES_REPORT](../RUNES_REPORT.md), [vNext uygulama raporu](../RUNE_VNEXT_IMPLEMENTATION_REPORT.md)
  ve [CODEMAP](../CODEMAP.md) okundu. Eski raporların başarı sayıları bu turda doğrulanmış sonuç değildir.
- Okunan canlı `data/rune_mechanics_v1.json`: **13 rün, 65 yetenek**, `version=2`,
  `coefficients.model=vnext`, `v4.version=v4-1`, `v4.save_version=13`.
  `scripts/rune_modes.gd`, `combat_geometry.gd` ve Python ikizlerinde V4 kodu bulunuyor.
  DECISIONS'ın V4 bölümündeki “henüz uygulanmadı” etiketi canlı kaynakla geride kalmış görünüyor;
  kod bulunması çalışma zamanı kabulünün geçtiğini kanıtlamaz. Uygulayıcı V4'ü yeniden yazmamalı.
- **Açık veri/belge uyuşmazlığı:** DECISIONS vNext metni `alpha=0.45`, `depth_base=0.9` diyor;
  canlı spec ve `tools/vnext/build_spec.py` şu an **0.30 / 1.35** içeriyor. Karar belgesi önceliklidir;
  bu araştırma uyuşmazlığı çözmez veya yeni sayı onaylamaz. Wind kodu ortak basınç fonksiyonunu
  kullanmalı; birleşim incelemesinde Claude bu farkı ayrıca uzlaştırmalı. Wind eklerken 13 rünün
  değerleri ya da ortak katsayılar sessizce değiştirilmemeli.
- **Bu belgedeki bütün yeni sayılar `provisional` başlangıç adaylarıdır.** Mekanik önerileri kullanıcı
  tarafından tek tek onaylanmış karar veya ölçülmüş üstünlük olarak sunulmamalı.

## 2. Kimlik ve beş kilit açılımı

Wind, düşman ordusunun **yol üzerindeki düzenini** değiştirir: bir noktaya toplar, akıma karşı
taşır, saldırıyı yol kıvrımlarından geçirir ve kısa ömürlü bir hortumda birleştirir.
Su'nun tek hedefe anlık `ForceMove` itişinden farklı olarak **sabit yol çapası + iki yönlü
yakınsama + zamana yayılan yol akımı** kullanır. Düşmanlar havaya kaldırılmaz; görsel dönse de
yer/toprak etiketi, rota, şerit ve kamp sahipliği korunur.

`id=wind`, `element=wind`, `kind=projectile`, `order=14`, `buy=default`,
`attack_s=1.5`, `balance.role=control`, `balance.damage_stats=[hit]` önerilir.
Her G bir yeni fiil açar; önceki fiiller kalır. G1–G5 = **5/5 ayrı yetenek**, toplam katalog **14/70**.

| G | EN / TR | `ability_id` | İşlem ve doğal tetik | Aşı yuvası / taşıyıcı |
|---|---|---|---|---|
| 1 | Air Cut / Hava Kesiği | `wind_hit` | Her doğal isabette düşük `Damage:wind` | `event` / `projectile_hit` |
| 2 | Confluence / Kavuşma | `confluence` | Her isabette hedefin çevresindekileri hedefin sabit yol konumuna yaklaştıran **PathGather** | `gather` / `forced_move` |
| 3 | Countercurrent / Ters Akım | `countercurrent` | Her isabette kısa sabit **geri akış alanı**; doğal hasarı yok | `current` / `field` |
| 4 | Wind Tunnel / Rüzgâr Tüneli | `wind_tunnel` | Her isabette rotada geriye ilerleyip konak yükünü karşılaştığı hedeflere taşıyan **PathStream** | `pass` / `retarget` |
| 5 | Vortex / Hortum | `vortex` | Her isabette sabit **yakınsama alanı**; iki taraftan çekiş + konak yükünün küçük kısmını her tikte teslim | `vortex` / `field` |

G2'nin kendi isabetine yeni hasar eklenmez. G3 yalnız geri taşıma; G4 hareket eden tek geçiş;
G5 sabit merkezli, periyodik ve iki yönlüdür. `slow`, `stun`, `frozen`, `wet`, yeni DoT ya da
çağrı Wind'in doğal yeteneklerine sızmaz. G1 sıradan temel isabet olsa da rünün ayırt edici oyunu
G2'den başlayan ordu konumlandırmasıdır. Mermi saptırma bu sürüme dahil değildir; görsel uçuş
geri çağrılarını yeni bir oynanış sistemine dönüştürmek bu planın gereği değildir.

## 3. Genel operatör sözleşmeleri

Yeni bir `wind+fire` dalı yoktur. **PathGather / PathStream ve alanların `route_flow`
tanımı herhangi bir elementin işlemi olabilir.** Mevcut `PAYLOAD`/`PROPAGATORS` ayrımı korunur:

- `PathGather`, `PathStream`: `PROPAGATORS`; derleyici, Python aile sınıflaması, açıklama ve
  basınç tahmini birlikte genişletilir. Godot'ta mevcut `register_propagator` uzantısı uygundur;
  kalıcı kayıt tüm normal/test başlatmalarında aynı şekilde yapılmalıdır.
- `CreateGroundField`: mevcut `PAYLOAD`; isteğe bağlı `route_flow` parametresi alanın hareket
  davranışını tanımlar. Rün adı sorgulamak yerine `route_flow` varlığına bakılır.
- Yeni taşıyıcı zorunlu değildir: `forced_move`, `field`, `retarget` yeterlidir. `field_enter`
  ve `field_exit` altyapısı üyelik gözlemleri/testleri için korunur; aynı yeteneğe ikinci bir
  seçilebilir yuva eklenmez.

### 3.1 Yol çapası ve seçim

`path_s` karo cinsinden merkez rota uzaklığıdır: Godot `Enemy.s`, Python `Enemy.x`.
İlerleme kaleye doğru artar. Olay **isabet öncesi** `target_s`, hedef kimliği ve konumunu yakalar;
hasar öldürücü olsa da yayıcı kaynak olarak bu konumu kullanabilir, cesede yük teslim etmez.
Çapa bir kez yakalanır, hedef yürürken sürüklenmez.

Hedef yoksa `ctx.path_s` kullanılır; o da yoksa olayın dünya konumu en yakın rota noktasına
deterministik yansıtılır (eşit uzaklıkta küçük `s`). Aktif rota yoksa işlem `no_route` sayılır;
harita/kale üzerinde uydurma düşman ya da gizli rota üretilmez. Savunma/ally-only olaylarında
müttefik taşınmaz: mevcut olay konumundan yerel düşmanlar aranır. Seçim yalnız canlı, kaçmamış,
keşfedilmiş hedeflerden ve **aynı rota kimliğinden** yapılır.

Üyelik `abs(enemy.s-anchor_s) <= route_radius` ile belirlenir. İki fiziksel olarak komşu fakat
rotada uzak U-dönüşü kolu birbirine karışmaz. Godot alan çizimi ve üyelik katmanı bu yol bandını
açıkça desteklemeli; mevcut “aynı hücre OR geniş yarıçap” kontrolüne güvenilmemeli.
Şerit çarpışmaları Godot'ta hareketi azaltabilir; Python şeritleri modellemez.

### 3.2 `PathGather` — tek seferlik yakınsama

Önerilen parametreler: `route_radius`, `dist`, `anchor=event_progress`, `exclude_seed=true`,
`carry_host=false`. Çevredeki bütün uygun hedefler **hareket öncesi** bir fotoğraftan seçilir;
aynı hedef bir kez ziyaret edilir. Sıra `(abs(s-anchor_s), eid)` ile sabittir.

Her hedef için `delta_s = sign(anchor_s-s) * min(abs(anchor_s-s), dist)`.
Hem öndeki geriye hem arkadaki ileri çekilebilir; çapa aşılmaz. Asıl isabet hedefi merkezde
kalır, ikinci kez vurulmaz. Kopyalanan konak yükü yoktur. Yalnız gerçek mesafesi > epsilon
olan hedefte `gather` alt dalı bir `forced_move` olayı alır. Hareket reddi/boş kalabalık telemetrisi
ayrıdır; aşı yuvası için hayali hareket olayı sayılmaz.

### 3.3 `CreateGroundField.route_flow` — akım ve hortum

Yeni parametreler: `shape=route_band`, `route_radius`, `route_flow={mode, dist}`,
`tick_interval`, `carry_host`, `frac`. Çapa sabittir.

- G3 `kind=route_current`, `mode=rewind`: her alan tikinde `delta_s=-dist` ister,
  `carry_host=false`, `native=[]`. Tik yuvasındaki seçilmiş aşılar çalışabilir.
- G5 `kind=route_vortex`, `mode=converge`: aynı fotoğraftaki hedefleri G2 formülüyle
  yaklaştırır; `carry_host=true`, `frac=vortex_frac`, `native=[]`.
  Böylece ateş isabetine eklenen hortum ateş yükünü, yavaşlatma olayına eklenen hortum
  o yavaşlatmayı taşır. Donörden Wind hasarı eklemez.
- Doğal Wind G5'te taşınabilir temel yük G1 `Damage:wind`'dir; G2/G3/G4/G5 alan/yayıcılarının
  kendileri otomatik kopyalanmaz. G3 kendi başına hiç alan hasarı üretmez.
- Oluşumda yalnız üyelik girişi vardır; ilk tik `created_at + tick_interval` anında.
  Ömür `dur` boyunca tik sayısı `floor(dur/tick_interval)`; tam bitişe denk gelen son tik
  **bir kez**, sonra çıkış/temizlik. Canlı `combat_fields.gd` önce süreyi azaltıp silebildiği
  için bu sınır testle açıkça güvenceye alınmalı; eski alanların sonuçları ayrıca denetlenmeli.
- Aynı `(tower, source_uid, kind, anchor_cell, route_id)` alanı yenilenir; ilk `anchor_s`,
  `fid`, üyelik, tik saati ve taşınan yük korunur. Yenileme anlık tik/giriş üretmez, çapayı
  kaydırmaz, güç yığmaz. Yeni oluşum yalnız kalan ömrü uzatır. Başka kaynak düğüm ayrı alandır.
- Aynı kaynak/aynı hedef/aynı mantıksal tik yalnız bir teslimattır. Alan sayısı tavanı yoktur.
  Farklı kaynakların hareket talepleri aşağıdaki ortak hedef hesabını paylaşır.
- Tik sırası: üyelik fotoğrafı → hareket öncesi etkinleştiriciler → gerçek yol hareketi → canlı
  hedefe taşınan yük → tek yuva alt dalı → üyelik çıkış kuyruğu. Merkezde duran ya da harekete
  direnmiş canlı hedef de **alan** yükünü alır; alan yuvası hareket başarısına bağlı değildir.

### 3.4 `PathStream` — yolu izleyen tek geçiş

Parametreler: `length`, `speed`, `direction=-1`, `front_width`, `frac`, `carry_host=true`.
Kaynak çapadan **rotanın geri yönüne** ilerleyen bir cephe başlar; çizgisel dünya ışını veya
Water'ın yelpaze dalgası değildir. Virajları ve köprüyü aynı rotadan izler. Kaynak hedef hariç,
cepheyle kesişen her canlı hedef tek `pass` olayı alır. `(stream_id,eid)` ziyaret kümesi
geri çekilen hedefin ikinci temasını önler; hedef sayısı tavanı yoktur.

Konak yükü mevcut `carry`/`host_ctx` seçimiyle alınır; ham kök `program.ops` kopyalanmaz.
`frac` aynı yükün gücüne **bir kez** uygulanır; kendi paralel yayıcıları veya alan oluşturucuyu
yeniden çağırmaz. Ayrı seçilmiş `pass` aşıları kendi gerçek dalıyla çalışır. Yerli Wind'de
konak yükü düşük G1 isabetidir. `speed` yalnız cephe hızı, düşmana hız buff'ı değildir.
Takvim simülasyon zamanındadır; pause/3× hız ve büyük `dt` için süpürülen aralık testi yapılır.

### 3.5 Miras, kimlik ve döngü

Bütün teslimatlar `owner/tower`, `node/uid`, `element`, `source_effect`, `delivery`,
`valid_hit_uid`, `lineage` ve gerekli `propagation_lineage` bilgisini korur. Gecikmiş olaylar
kule/koşu epoch'u kontrolü yapar; satılan kule veya yeni koşu eski işi çalıştırmaz.
Yeni olay UID'si `(source_uid, instance_id, tick_or_pass, target_eid)` ile benzersizdir.

`PathGather` → zorla hareket → Kanama → alt aşı döngüsünde **zorlanan** hareket doğal yeni
kök sayılmaz; hareketi başlatan UID aynı soyda kalır. Alan tiki doğal yeni olaydır; taşınan
yükten kendi alan üreticisi/yayıcıları çıkarılır, kalıcı alt etkilerin mevcut
`propagation_lineage` koruması korunur. Böylece yeni tiklerde seçilmiş dal çalışabilir,
aynı tetikleyici kendi ardılı üzerinden tekrar kendine dönemez. Buna özel test şarttır;
eski `move()` içinde yeni bağlam üretimi bu bilgiyi otomatik korumuyor.

## 4. Zorla hareket, direnç ve sonsuz tutmayı önleme

`combat.move(e, dist, forced=true)` geri itiş işaret düzenini kullanıyor;
`enemy_lanes.force_advance(e, signed_delta)` ise işaretli ilerleme alıp **mutlak gerçek
mesafeyi** döndürüyor. Mevcut yordamı negatif itişle çağırmak Kanama mesafesini yanlış
işaretleyebilir. Yeni genel `move_route(e, delta_s, ctx)` bu ayrımı açık çözmeli:

1. Canlı/keşfedilmiş hedef, kalkan teslimat engeli, yol sınırı ve çapa kontrolü yap.
   Hareket isteğinin miktarına `control_factor()` ve mevcut donmuş-hedef azaltması uygulanır.
   Boss direnci `enemies.boss.control_resist`'ten gelir; ikinci bir boss çarpanı eklenmez.
   `burning_push` bu **çekiş** ailelerine otomatik taşınmaz; mevcut ForceMove davranışı korunur.
2. İleriyi `route_end - 0.02`, geriyi hedefin **doğduğu `spawn_s`** ile sınırla; aktör
   kamp girişinin gerisine, suya, harita dışına ya da kaleye ışınlanamaz. Uç sınıra zaten
   erişmiş/kaçmış hedef yeniden canlandırılmaz. Kamp sahipliği/yeniden doğuş değişmez.
3. `start_s` yakala, Godot'ta `force_advance` ile mevcut şerit/çarpışma çözümünü kullan;
   Python'da aynı işaretli yol hesabını uygula. Sonra `actual_delta=end_s-start_s`,
   `travel=abs(actual_delta)` hesapla. İstenen mesafe değil **gerçek** mesafe Kanama'ya yazılır.
4. Konumu hemen eşitle, üyeliği `pushed_out` dahil güncelle, hedeflemeyi sonraki olaydan
   önce yenile. Görsel savurma mesafesi oyun hesabına geri yazılmaz. Boş hareket hasar üretmez.

**Yeni genel `route_control` hareket doygunluğu önerisi:** her düşmanın bu sınıftaki tüm
kaynaklarca paylaşılan `rewind_credit` hesabı olsun. Başlangıç/tavan **1.0 karo**;
yalnız gerçek **doğal ileri yürümenin** **0.25** katı kadar dolar. Geri zorla hareket
gerçek tükettiği kadar kredi harcar. Başarısız hareket, ileri çekiş, alan yenilemesi,
ölüm olayı, yeni kaynak veya `field_enter` kredi üretmez. Kaynak değiştirerek sıfırlanamaz.
Kalkan ve direnç sonrası miktar hesaplanır, çarpışma sonrası gerçekleşen miktar harcanır.

Ek yumuşak azalma: hareket talebini `credit / credit_max` ile çarp; kredi azaldıkça mesafe
sıfıra yaklaşır, ayrıca tüketim eldeki krediyi aşmaz. Her olay/alan/yük teslimatı var olmaya
devam eder; yalnız geri taşıma miktarı sınırlanır. Bu, vNext'in kaldırdığı **olay/alan/çağrı
sayısı** tavanlarını geri getirmez. Mevcut Su `ForceMove`'u bu görevde değiştirme;
gelecekte aynı `route_control` özelliğini seçen başka mekanikler aynı genel hesabı kullanır.

Yalnız bu hareket sınıfının olduğu deneyde doğal yürüyüş W, toplam geri taşıma D ise
**D ≤ 1.0 + 0.25·W**. Dolayısıyla `s ≥ spawn_s + 0.75·W − 1.0`; 1, 10 veya 50 Wind
kaynağı tek hedefi sonsuza kadar aynı yerde tutamaz. Başka rünlerin CC'si ayrı kontrol
doygunluğu kullanır; karma kurulumlar ayrıca ölçülür. Bu yeni kural ve sayılar öneridir,
oyunda zaten bulunduğu iddia edilmez. Doygunluğu turlar arasında kaydetmek gerekmez
(kayıt yalnız dalga arasında); hedef ölünce/koşu sıfırlanınca kayıt temizlenir.

## 5. Başlangıç verisi ve basınç hesabı

Her satır **kümülatif grade_stats sonucu**dur; gerçek JSON önceki derecelerden miras alabilir.
Uygulayıcı `tools/vnext/build_spec.py` tanımı ile üretilen tek spec'i birlikte değiştirmeli.

| Parametre | G1 | G2 | G3 | G4 | G5 |
|---|---:|---:|---:|---:|---:|
| `hit` | 4.8 | 8 | 16 | 30 | 60 |
| `gather_radius` | — | 0.8 | 0.9 | 1.0 | 1.1 |
| `gather_dist` | — | 0.22 | 0.26 | 0.30 | 0.34 |
| `current_radius` | — | — | 0.7 | 0.8 | 0.9 |
| `current_dist` / tik | — | — | 0.10 | 0.12 | 0.14 |
| `current_dur` | — | — | 1.5 | 1.5 | 2.0 |
| `current_tick_s` | — | — | 0.5 | 0.5 | 0.5 |
| `stream_length` | — | — | — | 1.6 | 2.0 |
| `stream_speed` | — | — | — | 2.0 | 2.0 |
| `stream_front_width` | — | — | — | 0.15 | 0.15 |
| `stream_frac` | — | — | — | 0.30 | 0.35 |
| `vortex_radius` | — | — | — | — | 1.1 |
| `vortex_dist` / tik | — | — | — | — | 0.10 |
| `vortex_dur` / `vortex_tick_s` | — | — | — | — | 2.0 / 0.5 |
| `vortex_frac` | — | — | — | — | 0.15 |

Kontrol mesafeleri mevcut Su'nun 0.35–0.55 karo itişiyle aynı mertebededir; çok hedef ve
tekrar değerleri tek hedef hasar bütçesi sayılmaz. G1 doğrudan hasarı 8'lik referans bütçenin
%60'ıdır. G5 `hit=60`, toplam grade bütçesi 210'un %28.6'sıdır; kalan kısmın “kontrole tam
eşdeğer harcandığı” iddia edilmez. Kontrolün değerini takım ölçümü belirleyecek.

Önerilen op tanımları (şema genişlemesi; bugün çalışır JSON örneği değildir):

```json
{
  "hit": {"family":"Damage", "element":"wind", "amount":"$hit"},
  "gather": {"family":"PathGather", "route_radius":"$gather_radius", "dist":"$gather_dist", "exclude_seed":true, "carry_host":false},
  "current": {"family":"CreateGroundField", "kind":"route_current", "shape":"route_band", "r":"$current_radius", "route_radius":"$current_radius", "dur":"$current_dur", "tick_interval":"$current_tick_s", "tick_slot":"current", "route_flow":{"mode":"rewind", "dist":"$current_dist"}, "carry_host":false, "native":[]},
  "stream": {"family":"PathStream", "length":"$stream_length", "speed":"$stream_speed", "front_width":"$stream_front_width", "direction":-1, "frac":"$stream_frac", "carry_host":true},
  "vortex": {"family":"CreateGroundField", "kind":"route_vortex", "shape":"route_band", "r":"$vortex_radius", "route_radius":"$vortex_radius", "dur":"$vortex_dur", "tick_interval":"$vortex_tick_s", "tick_slot":"vortex", "route_flow":{"mode":"converge", "dist":"$vortex_dist"}, "carry_host":true, "frac":"$vortex_frac", "native":[]}
}
```

Native yeteneklerin `ops` listesi sırasıyla `[hit]`, `[gather]`, `[current]`, `[stream]`,
`[vortex]`; kilit açılınca derleyici doğal işlemi bir kez ekler. Mode A aynı mekanik
tanımını `delivery=event_position` ve konak bağlamı ile kullanır. Mode B mevcut
`InvokeNativeAttack` yolunu kullanır; `wind_hit.graft.ops` tek başına ek hasar yolu değildir.

Basınç: `R=max(1,N/N0)`; `m=R^(-alpha)·depth_base^(d-1)·Q`,
`Q=1+quality_host_grade·max(0,host_grade-donor_grade)`; ekonomi ayrı ortak `economy_alpha`.
Katsayılar yalnız ortak spec/fonksiyondan okunur; §1'deki uyuşmazlık Wind içine kopyalanmaz.
Taşınan konak yüküne ve `frac`'a mevcut motorun tek uygulama sözleşmesi korunur; ikinci
derinlik/olay çarpanı yoktur. `dist`, `route_flow.dist` kontrol miktarı olarak kayıtlanıp
en çok 1 olan güç çarpanı + hedef direnci/doygunluğu ile azaltılabilir; **yarıçap, süre,
tik sayısı, stream hızı/uzunluğu** bu yüzden küçülmez. Q/depth artışı çekişi tabanın üstüne çıkarmaz.

Yol yoğunluğu için yeni açık tahmin `vnext.pressure.route_density=1.0 hedef/karo` önerilir;
bu, mevcut dünya alan yoğunluğu 0.6/karo²'nin yerine geçirilmez. İlk temas tahminleri:

- Gather: `max(1, 2*route_radius*route_density)` (başarılı hareket ölçümü ayrıca).
- Stream: `max(1, length*route_density*success)`.
- Akım/hortum: `floor(dur/tick_interval)*max(1,2*route_radius*route_density)`.

`contacts_per_trigger`, `slot_ctx` (özellikle 0.5 sn alan tiki) ve `native_ctx` ikizlerinde
N/N0 aynı formülle hesaplanmalı; genel `CreateGroundField` tahmini bu alanlarda süreyi
yanlışlıkla saniyede bir tik saymamalı. Gerçekleşen basınç **düğüm+hedef+tik/geçiş** başına
bir kez sayılır, hareket ve aynı tik yükü iki temas sayılmaz. Kredi tükenmesi basınç
sayacını sıfırlamaz; farklı hedeflere taşınan yük gerçek temas üretir.

## 6. Aşıların iki yönü ve V4 modları

| Seçim | Başka rüne ne taşır? | Wind üzerine başka rün geldiğinde |
|---|---|---|
| G1 `wind_hit` | **Mode B**: donörün gerçek item grade'indeki bütün doğal Wind yetenekleri, Wind elementi; yalnız G1 alt graft dalı | Başka G1 seçimi de kendi doğal elementi/grade'iyle tam saldırıdır |
| G2 `confluence` | **Mode A**: yalnız PathGather + kendi `gather` dalı; ilave Wind hasarı yok | `gather`'a takılan seçilmiş fiil yalnız gerçekten taşınan hedefte çalışır |
| G3 `countercurrent` | Yalnız geri akış alanı + `current` dalı; konak konumu/elementi/sahibi | Alan tiki seçilmiş fiili her üye canlı hedefe teslim eder |
| G4 `wind_tunnel` | Yalnız konak yükünü rotada taşıma + `pass` dalı | Tünelin ulaştığı hedefte o fiil çalışır |
| G5 `vortex` | Yalnız yakınsama alanı + konak yükünün payı + `vortex` dalı | Hortum tiklerinde seçilmiş fiil; ateş/elektrik/buz şekli genel element/taşıyıcıdan gelir |

Somut tarifler (Wind eklendikten sonra geçerli olacak):

- `fire3{fire_hit:[wind5:vortex]}`: ateş konaklı yakınsama alanı; Wind G1 hasarı, Tünel,
  Ters Akım kendiliğinden gelmez. Ateş hortumu = aynı operatör, ateş paleti/yükü.
- `wind5{vortex:[fire2:burn]}`: hortum tikinde konak-elementli periyodik yük;
  Mode A nedeniyle bağımsız doğal Ateş saldırısı gelmez. Görsel temel element **Wind** kalır.
- `wind5{vortex:[fire3:fire_hit]}`: Mode B; her geçerli tikte **Ateş G3 tam doğal saldırısı**,
  yalnız donör G1 alt ağacıyla. Bu, `fire2:burn` seçimiyle aynı işlem değildir.
- `blood3{bleed:[wind2:confluence]}`: Kanama hareket olayı çevreyi toplar; zorla hareket
  soy/kredi kurallarıyla tekrar kendini sonsuza kadar çalıştıramaz.
- `electric3{chain:[wind4:wind_tunnel]}`: sekilen noktadan başlayan yol tüneli elektrik
  yükünü rotada taşır; görsel elektrik tünelidir, Wind hasarı/DoT'u yoktur.
- `wind3{countercurrent:[ice2:chill]}`: alan üyelerine yavaşlatma fiili eklenir; doğal
  Wind hâlâ kendiliğinden donma veya su ıslaklığı üretmez.

Mode C: hazırlanmış Wind A yalnız aynı aile Wind B'yi `B.grade >= max_used_grade(A)`
şartıyla değiştirir; A+B çift ateş yoktur. Hazırlanmış iç kökün bütün açık dalları korunur;
dış B G1'inden Mode B aktarımı mevcut `rune_modes` sözleşmesini izler. Yeni aşı oluştururken
seçilmemiş dallar envantere atomik döner; dolu çantada hiçbir rün kaybolmaz.

## 7. Oyun içi EN/TR metinleri

`scripts/locale/{en,tr}.json` içinde `runes.wind.name`, `runes.wind.abilities.<id>`
(`name`, `desc`, `short`, `effect`) ve mevcut biçimde tetik anahtarları eş tutulur.
Sayıları canlı derlenmiş açıklama verir; aşağıdaki kısa metinler ek yardımcı satır değildir.

| Anahtar | English | Türkçe |
|---|---|---|
| `name` | Wind | Rüzgâr |
| `wind_hit.name` / `.desc` | Air Cut / Cuts one enemy with compressed air. | Hava Kesiği / Sıkışmış havayla bir düşmana vurur. |
| `confluence.name` / `.desc` | Confluence / Pulls nearby enemies toward the struck enemy along the path. | Kavuşma / Yakındaki düşmanları yol üzerinde vurulan hedefe yaklaştırır. |
| `countercurrent.name` / `.desc` | Countercurrent / Leaves a short current that carries enemies backward. | Ters Akım / Düşmanları geriye taşıyan kısa bir akım bırakır. |
| `wind_tunnel.name` / `.desc` | Wind Tunnel / Carries the attack backward along the path, reaching each enemy once. | Rüzgâr Tüneli / Saldırıyı yol boyunca geriye taşır; her düşmana bir kez ulaşır. |
| `vortex.name` / `.desc` | Vortex / Draws enemies toward its centre and repeatedly delivers the attack. | Hortum / Düşmanları merkezine çeker ve saldırıyı aralıklarla uygular. |
| `slot_trigger_wind_hit` | On each air hit | Her hava isabetinde |
| `slot_trigger_confluence` | When an enemy is moved | Düşman taşındığında |
| `slot_trigger_countercurrent` | On each current tick | Her akım tikinde |
| `slot_trigger_wind_tunnel` | When the tunnel reaches an enemy | Tünel düşmana ulaştığında |
| `slot_trigger_vortex` | On each vortex tick | Her hortum tikinde |

`short` için aynı tablonun kısa adı, `effect` için konak elementini kullanan mevcut
formatter tercih edilir; “Ateş Hortumu” gibi bileşik sonuç rün çifti tablosuyla yazılmaz.
Seçicide yalnız mevcut V4 tek satır mod/sonuç metni kullanılır; yeni ekran/altyazı yoktur.

## 8. Görsel, ikon ve Claude VFX devri

**Palet önerisi:** `hot=#FFFFFF`, `core=#F0FFF4`, `mid=#B7D9C1`,
`body=#86AF98`, `dark=#354A40`, `smoke=#D7DED8`.
Mevcut Mana `body=#1EBFB4`, Su `#2A82E6`, Buz `#4FB8E8`, Zehir `#6CC832`.
Bu yüzden doygun teal yerine **soluk adaçayı-beyaz**, koyu çerçeve ve boşluklu hava şeritleri
önerilir. Golem'in yeşil taşıyla karışma riski şekille azaltılmalı; okunurluk henüz görsel
olarak doğrulanmadı. Aşıda operatör şekli korunur, renk `host.element`'ten gelir; Mode B
doğal donör rengine döner. Statü göstergesi sadece gerçek statüyü gösterir.

**Voxel rün ikonu:** aynı onaylı küp/gövde üstünde kalın, iki kıvrımlı hava glifi; küçük
detay/göz/kanat yerine kesintili çift spiral ve geniş negatif alan. Beş derecede aynı aile
kimliği; derece boncuk sayısı, nadirlik çerçeve rengiyle gösterilir (eski grade renkleri
karar sayılmaz). Üretici `production/skills/rune-voxel-factory/` ve
`tools/render_rune_icons.gd`; yeni kaynaklar versiyonlu ayrı klasörde, hash/provenans ile.
Bu turda model üretilmedi/onaylanmadı. `production/vox/user`, `vox/final`,
`approved_models` üzerine yazılmaz. 50×50 voxel = 2 birim, 0.04 birim/voxel,
zemin 4 voxel, kaynak Z-yukarı → Godot Y-yukarı korunur.

| Oyun olayı | Claude'un hazırlayacağı VFX |
|---|---|
| `wind_hit` | Hedef gövdesiyle sınırlı kısa hava kesiği; ince beyaz çekirdek + soluk gövde |
| Gather gerçek hareket | Çapaya bakan iki kısa kıvrık şerit; hedefte küçük toz; tüm grubu kaplayan patlama yok |
| Current oluşum/tik/bitiş | Yol bandında geriye kayan alçak hava izleri; tikte kısa toz, bitişte sönme |
| Stream başlangıç/geçiş | Rota kıvrımlarını izleyen hareketli hava cephesi; temas başına küçük konak-elementli isabet |
| Vortex oluşum/tik/bitiş | **Blender swirl/funnel mesh + `assets/vfx/flipbooks/fire_swirl.png` konak paletinde + toz**; merkezde okunur boşluk, bitişte incelerek kaybolma |
| Direnç/kredi nedeniyle sıfır hareket | İsabet/alan varlığı görünür; sahte düşman savurma animasyonu yok |

VFX yalnız olayları okur; takvim/çekiş/hasar VFX callback'ine bağlanmaz. Hareket VFX'i gerçek
`actual_delta` yönünü okur. Tek isabet boyutları mevcut AN10 gövde kuralına uyar; alanın
yol bandı gerçek oynanış kapsamını, hortum aktörü mevcut boyut politikasını izler.
**Gereken Penpot sanatı:** 5 yetenek glifi (hava kesiği, kavuşma, ters akım, tünel, hortum).
Yeni panel/çerçeve gerekmiyor; mevcut Rün Dili kiti ve temiz `slot__armory__empty` kullanılır.
Sadece mevcut Penpot export akışıyla alınır; aile ikonu onaylı voxel render istisnasıdır.

## 9. Ölçüm planı — çalıştırılmadı

`tools/balance_model.py` kampanya ölüm dalgasından `capacity/demand` uyduran tarihsel
**çevrimdışı analizdir**; yeni rünün DPS/çekiş simülatörü değildir. Eski kapasite sabitleriyle
Wind'in dengeli olduğu sonucuna varılmaz. Önce kontrollü sandbox/gerçek-runtime ölçümü,
sonra aynı aday verilerinden yeni kampanya ölçümleri ve kapasite karşılaştırması gerekir.

Sonuçlar `tests/artifacts/wind/` altında, girdi spec/hash/tohum/dt/tarif/fiyat/gövde ve
gerçek sonuçla saklanır. Gövdesiz/nötr kol Python karşılaştırması içindir; gerçek gövdeler
ayrı Godot kollarıdır. Runtime ölçek ve 2-B şerit farkları ayrı raporlanır.

- Yerli `wind1..5`; aynı derece Su/Buz/Ateş/Elektrik. Sabit HP'li 1 normal, 1 boss,
  3/10/25 hedef, hızlı, zırhlı/kalkanlı, destekli ve U-dönüşlü rota senaryoları.
- Aynı toplam mana+taş ve aynı yerleşimle: hasar kulesi + Wind; iki hasar kulesi;
  hasar kulesi + Su; hasar kulesi + Buz; yerli ve eş maliyetli Wind graft kolları.
  Mevcut rün fiyatı/geliri/HP eğrisi değişmez. En az 3 sabit tohum, eşleştirilmiş kollar.
- İlk ayıklama 30 sn; sonsuz tutma testi yüksek HP/hasarsız hedefte **120 simülasyon sn**.
  Her iş tek seferlik, sonlu ve timeout'lu; GPU performansı Claude'un host kapısıdır.
- Ölç: gerçek HP kaldırımı/DPS, öldürülen/kaçan, kule menzilinde geçen süre, ileri/geri
  **gerçek** mesafe, hedef aralığı dağılımı, alan üye sayısı, başarısız/kredi sınırlı hareket,
  `N/N0`, kaynak başına temas, maksimum aktif alan/tünel, adım CPU maliyeti ve sim süresi.
  Kuleyi geçen düşman ile kaleye kaçan düşman ayrı sayılır.
- Başlangıç **inceleme eşikleri**: aynı derecede Wind'in tek hedef DPS'i Su/Buz'un üstüne
  çıkmasın; Wind+hasar takımı en az bir kalabalık/viraj senaryosunda aynı bütçeli iki hasar
  kulesinden fayda göstersin; bütün senaryolarda baskın olmasın. Bunlar ölçülmüş sonuç veya
  başarısızlıkta otomatik sayı düzeltme yetkisi değildir; sonuç/öneri Claude'a teslim edilir.
- Sonsuz tutma matematik kapısı: 1/10/50 kaynakta `D<=1+0.25W` (float toleransı ile),
  hedef ilerler; alan tekrarından/kredi resetinden taşma yok. Boss aynı talepte daha az
  hareket eder. Karışık Kanama/Link/CC senaryolarında soy ve hareket hesabı korunur.

Uygulama sonrası örnek headless komutlar (bu işçi **çalıştırmadı**):

```bash
flock work/locks/godot.lock timeout 1200 nice -n 10 bash tests/run.sh -- --only wind
timeout 120 python3 -B tests/python/test_wind.py
flock work/locks/godot.lock timeout 1200 nice -n 10 bash tools/sandbox.sh tests/fixtures/wind/sandbox.json tests/artifacts/wind/sandbox.json
```

`tests/fixtures/wind/sandbox.json` uygulayıcı tarafından mevcut sandbox şemasında hazırlanır.
`SANDBOX_RESULT_OK` ve beklenen yeni sayaçlar şarttır; sadece exit 0 yeterli değildir.
Tam Python koşusu **Godot çağırır**; bu salt-okunur turda çalıştırılmaz. Son kabulde ortak
kilit sahipliği/dahili kilitler kontrol edilir; özellikle `tests/python/run.sh` içindeki
parite kilidi yüzünden bütün script dıştan aynı kilitle sarılarak deadlock yaratılmaz.
Tam Godot/Python/import/layout kabulü uygulayıcı/Claude devrindedir; GPU/rendered suite
yalnız Claude tarafından çalıştırılır. Hiçbiri bu belgenin geçti saydığı kapı değildir.

## 10. Test kabul maddeleri ve 130 matrisinin genişlemesi

Uygulayıcı `tests/test_wind.gd` ve `tests/python/test_wind.py` ikizlerini eklemeli:

1. **Katalog:** 14 aile / 70 yetenek, Wind'de tam G1..G5; kilitli yeteneğe erişim reddi;
   validasyon/EN/TR alan eşliği, build_spec yeniden üretimi. Mevcut 13 rün tanımları değişmemeli.
2. **Modlar:** G1 seçimi donörün gerçek G3/G5 doğal setini taşır; G2–G5 yalnız seçilen
   mekanik, konak elementi/sahibi; donör hit'i/çağrısı/öteki Wind yetenekleri yok.
   Mode C tek kök, dolu envanterde atomik ret, hazırlanmış dallar ve eski kayıtlar kayıpsız.
3. **Gather:** ön/arka hedef aynı çapaya yaklaşır, çapa/rota kolu aşılmaz; tohum hedefe
   ikinci isabet yok; boş/tek hedefte hayali alt olay yok; seçim sırası deterministik.
4. **Hareket:** pozitif/negatif delta, kalkan, donmuş, boss, engelli şerit, başlangıç/son,
   spawn_s>0 kamp girişi, ölü/kaçmış hedef. Kanama gerçek `abs(end-start)` alır; geri çekiş
   negatif hasar/şifa üretmez. Üyelik `pushed_out` ve gerçek son konumu görür.
5. **Alan:** başlangıçta 0 tik; 2 sn/0.5 sn = tam **4** tik; yenileme fazı/çapası sabit;
   giriş ile ilk tik ayrı; çıkış/ölüm/owner reset temizliği; iki kaynak kredi paylaşır;
   U-dönüşünde yakın dünya koluna sızmaz. Current doğal hasarı sıfırdır.
6. **Stream:** kaynak dışlanır, hedef başına tek temas, kıvrım, boş yol, `dt=0.05` ve
   `dt=0.2` süpürme eşliği; taşınan yavaşlatma/işaret/hasar doğru, kendi yayıcısı kopyalanmaz.
7. **Vortex:** merkez sabit, öndeki/arkadaki zıt işaret; merkezde kontrol 0 ama alan yükü
   çalışır; elemental taşınan yük/sahiplik doğru; ölü hedef yalnız kaynak olabilir.
8. **Soy:** gather→bleed→gather; vortex→field→vortex; stream→chain→stream sonlu;
   doğal sonraki tikler çalışmaya devam eder. UC03/UC09 teslimat filtreleri yeni UID'yi
   ikinci kez saymaz. 120 sn ve 1/10/50 kaynak kredi eşitsizliği doğrulanır.
9. **Basınç:** N/N0 ve gerçekleşen basınç iki motorda aynı; 0.5 sn tik frekansı hesaba
   katılır; yüksek frekansta güç azalır, sayı/süre/yarıçap değişmez; hareket kredisi
   basınç/iç içelik çarpanlarıyla büyütülemez.
10. **Yaşam döngüsü:** pause/3× hız, kule satışı, harita değişimi, tam reset, kayıt v13
    gidiş-dönüş ve v12 göç. Yeni rün ID'si tek başına yeni kayıt sürümü gerektirmez.
    Sis açılmaz; kapalı içerik üreticiden düşmez; var olan kayıt eşyası silinmez.

**Matris devri:** canlı `build_130_fixtures.py`, Python ve Godot testleri tam 130/F001–F130
bekliyor. Onaylı 130 kaynak senaryoyu yeniden numaralandırma. Ayrı
`tests/fixtures/wind/scenarios_10.json` ve Wind testleriyle şu **10 ek satırı** çalıştır;
birleştirilmiş raporda 130+10=140 satır olarak göster. F131–F140 bu plandaki öneri kimlikleridir.

| ID | Tarif | Zorunlu oracle |
|---|---|---|
| F131 | `fire1{fire_hit:[wind3:wind_hit]}` | Mode B: Wind G1–G3, Wind elementi; yalnız G1 alt dalı |
| F132 | `poison1{poison_tick:[wind5:wind_hit]}` | Mode B: 5 doğal Wind fiili; DoT frekansı N/N0'da |
| F133 | `fire3{fire_hit:[wind2:confluence]}` | Yalnız PathGather; hareket var, Wind hasarı yok |
| F134 | `ice3{freeze:[wind2:confluence]}` | Eşik kaynaklı yakınsama; donma sonrası mesafe azalması |
| F135 | `fire3{burn:[wind3:countercurrent]}` | Yalnız geri akış alanı; ilk tik gecikir, yenileme çift tik yok |
| F136 | `blood3{bleed:[wind3:countercurrent]}` | Zorlanan hareket/kanama soyu sonlu; mesafe gerçek |
| F137 | `electric3{chain:[wind4:wind_tunnel]}` | PathStream elektrik yükünü taşır; Wind hasarı yok |
| F138 | `light3{pierce:[wind4:wind_tunnel]}` | Yol kıvrımı ve tek geçiş; Light doğrultusu tüneli düz ışına çevirmez |
| F139 | `fire3{fire_hit:[wind5:vortex]}` | Ateş hortumu; iki yönlü çekiş, konak yükü, 4 tik |
| F140 | `poison3{poison_tick:[wind5:vortex]}` | Zehir konaklı hortum; yeni kendi Wind DoT'u yok, basınç/atıf doğru |

**Ters yön testi:** her mevcut rünün 5 seçilebilir yeteneği Wind'in 5 açık yuvasında
parametrik derlenir (**65×5=325 tarif**). Wind'in 5 seçimi de mevcut 65 yuva üzerinde
derlenir (**5×65=325 tarif**): **650 yönlü derleyici parite girdisi**; sabit derece 5,
kilit/rün-içi alt ağaç testleri ayrıca. Bunlar 140 çalışma zamanı satırıyla karıştırılmaz.
En az `wind5{vortex:[fire2:burn]}`, `wind5{vortex:[fire3:fire_hit]}`,
`wind3{countercurrent:[ice2:chill]}` ters yön çalışma zamanı oracle'ları ayrıca çalışır.

Godot ve Python JSON dökümleri op ağacı/params/slot/mode/element/pressure için karşılaştırılır.
Düz, engelsiz yol + nötr kulede eşit konum, zaman ve hasar beklenir (float toleransı 1e-6).
Şerit engeli, 2-B görünürlük, fiziksel dünya şekli ve runtime `scale` ayrı Godot kabulüdür;
Python'ın bunları modellememesi parite geçti diye gizlenmez.

## 11. Uygulayıcı için açık bağımlılıklar

- `work/wind_impl` önce bu öneriyi ve varsa Claude incelemesini okumalı. Bu belge uygulama
  kopyasını değiştirmez ve başka işçinin rapor/aktif dosyalarına yazma yetkisi vermez.
- Wind yeni koşuda otomatik başlangıç dörtlüsüne eklenmemeli. Geliştirici modu ve tüm aileler
  açık test havuzu dinamik kataloğu kullanır. Üretim kilit açma düğümü/bedeli ayrıca
  kararlaştırılmalı; öneri mevcut genel `unlock.rune:wind` etkisine bağlanmasıdır.
  Bu araştırma yeni KRP bedeli veya Lütuf düğümü onaylamaz. Normal oyuncunun erişim yolu
  çözülmeden “oyunda edinilebilir Wind tamamlandı” denemez.
- Penpot glifleri, voxel model onayı, Claude hortum VFX'i ve GPU okunurluk/performans
  kontrolü dış bağımlılıklardır. Mekanik kodu görünür modele bağlı çalışmamalı.
- §1 basınç uyuşmazlığı ve V4 belge durum etiketi birleşim incelemesinde açık kalemdir.

## Uygulama adımları

1. **`tools/vnext/build_spec.py` → `data/rune_mechanics_v1.json`:** 14. aileyi, 5 yeteneği,
   grade verisini, yeni genel operatör etiketlerini, `route_flow`/`route_control` ve temas
   tahmini verisini ekle. `--check` tutmalı; eski 13 rün/ortak denge parametreleri değişmemeli.
2. **`scripts/rune_lib.gd` + `rules/python/resolver.py`:** aile/slot/ops bağlama,
   `contacts_per_trigger`, `slot_ctx`, basınç ve route parametre normalizasyonunu eşle.
   **`scripts/rune_modes.gd` + `rules/python/rune_modes.py`:** yeni genel rota yetenek
   gereksinimleri/adaptörleri ekle; Mode A/B/C altyapısını yeniden uygulama.
3. **Yeni `scripts/combat_route.gd` + `rules/python/sim_route.py`:** işaretli hareket,
   çapa/rota fotoğrafı, kredi/doygunluk, Gather/Stream yordamlarını genel aileler olarak
   ayır. **`scripts/combat_propagators.gd`, `combat.gd` + `rules/python/sim.py`:** yalnız
   kayıt/devir bağlantıları ve yaşam döngüsü sıfırlaması; büyük merkez refaktörü yapma.
4. **`scripts/enemy.gd`, `enemy_lanes.gd` + Python Enemy/World:** `spawn_s`, gerçek doğal
   ileri mesafe ve ortak geri taşıma hesabı. Var olan şerit çözümünü kullan; ForceMove
   ve diğer rün davranışını kapsam dışı değiştirme. Zorlanmış Kanama soy/mesafesini koru.
5. **`scripts/combat_fields.gd`, `field_membership.gd` + Python Field/üyelik yordamları:**
   açık `route_band` şekli, sabit route çapası, 0.5 sn takvim, taşınan yük snapshot'ı,
   yenileme/dedup/temizlik. `combat_statuses` / `sim_statuses` içinde hareket ön fazı ve
   kalkan teslimat bağlantısını testlerin gerektirdiği ölçüde bağla.
6. **`scripts/rune_describe.gd`, `scripts/locale/en.json`, `tr.json`, Python açıklayıcı:**
   EN/TR ad/metin/olay eşliği; yeni ailelerin önizleme metni. `scripts/game.gd` renk
   eşlemesi, `ui/skin.gd`, `ui/rune_icon.gd`, `tools/render_rune_icons.gd` katalog/asset
   varsayımlarını kontrol et; yeni ekran veya çizilmiş UI üretme.
7. **`scripts/unlocks.gd`, `data/unlocks_v1.json`, içerik üreticileri ve gerekirse meta
   registry:** dinamik 14. aileyi aynı kilit filtresinden geçir; başlangıç havuzunu sessizce
   açma. Normal erişim kararını Claude'la kapat; geliştirici/test erişimini doğrula.
8. **`production/` voxel üretimi, `data/rune_colors_v4.json`, `assets/runes/`, `assets/ui/`:**
   Claude/varlık sorumlusu onaylı modeli versiyonlu üretir, hash receipt alır; gerçek model
   renderlarını ikon hattına ekler. 5 yetenek glifi Penpot'ta hazırlanıp export edilir.
9. **`data/vfx_styles_v1.json`, `data/vfx_coverage_v1.json`, `scripts/vfx/` ve VFX facade:**
   Claude genel Gather/Current/Stream/Vortex olaylarını konak-elementli stillere bağlar;
   Blender funnel + mevcut fire_swirl + toz; görsel bütçeler mantık olayını düşürmez.
10. **`tests/test_wind.gd`, `tests/python/test_wind.py`, `tests/fixtures/wind/`, test
    listeleri ve parite araçları:** §10'daki 10 ek matrisi/650 derleme girdisini bağla;
    eski 130 oracle'ı koru. Hardcoded 13/65 test beklentilerini içerik türeterek güncelle,
    başarısız oracleyi gevşeterek gizleme.
11. **`tools/sandbox.gd`/ölçüm araçları, `tests/artifacts/wind/`:** §9 kollarını seri ve
    timeout'lu ölç; `balance_model.py`'a yalnız eşleşen yeni kampanya verisi ver.
    Başarı sayıları, gerçek sonuçlar ve eksikleri raporla; otonom sayı düzeltme döngüsü yok.
12. **`docs/DECISIONS.md`, `TODO.md`, gerekli test/katalog belgeleri:** yalnız inceleme ve
    uygulama sonucuyla durumları güncelle; yeni konum sözleşmesi/Python farklarını kaydet.
    Claude tam kabulü ve GPU kapısını çalıştırıp gözden geçirir. Bu tasarım turunun
    teslimi kod birleşimi, test başarısı veya görsel onay değildir.
