# M01 / M06 / M07 — meteor ve aşı olay ağırlığı

09 Kasım 2026, Codex c2 görev kopyası. Kaynak/başsız uygulama; GPU ve kullanıcı görünüş onayı değildir.
Son test toplamları ve birleştirme notu görev kökündeki `REPORT.md` içindedir.

## Model ve kuyruk

Eski kaynak `production/exports/claude_runes_v8/sources/summons/meteor_rock.vox`.
Yeni kaynak ve GLB'ler `production/exports/meteor_rock_v2/`; oyun
`assets/summons/meteor_rock_v2.glb` yükler. [Hash ve üretim makbuzu](../../../production/exports/meteor_rock_v2/provenance.json).
Kaynaklar/önceki runtime dosyası korunur. Aynı üreticinin yalnız `trail()` işlemi atlanır;
kuyruğun örttüğü taş geri gelir. 12×12×12 voxel, native 0,48³ birim, aynı görünüş çarpanıyla
oyunda yaklaşık 0,387³ birim. 1736 → 1597 dolu voxel; 278 → 196 optimize üçgen.
Pivot artık yalnız kayanın taban merkezidir; voxel ölçeği ve kaya ölçüsü aynı kalır.

![Dört köşeden CPU geometri karşılaştırması](rock-before-after.png)

Goxel MCP `goxel_info` dosya modunda bağlandı; workspace ana projenin
`production/goxel` klasörüydü, görev kopyasının dışında. Oraya yazılmadı veya GUI açılmadı.
Görev içindeki mevcut VOX/GLB üretim hattı, başsız optimize aracı ve CPU yüz çizimi kullanıldı.
Üretim/denetim: `tools/meteor_rock_v2.py generate|publish|verify`;
generate/publish yeni dosya üstüne yazmayı reddeder.

`data/vfx_styles_v1.json` → `movers.meteor`: ateş şeridi (0,55 uzunluk, 0,24 genişlik)
ve mevcut `fire.wake` közleri. Ayrı emitter/düğüm başına parçacık havuzu kurulmaz;
kitin MultiMesh halka tamponu, kare bütçesi ve kalite/LOD ayarları kullanılır.
Çarpma stili `impact`, taşın dönüşü ve 0,8 sn varış callback'i korunur.

## Her sekmede ne oluyor?

[Gerçek Godot önce/sonra izi](trigger-trace.json), `tools/meteor_graft_probe.gd`:
`electric5{chain:[meteor3:meteor_strike]}`, altı yüksek canlı sabit hedef, tek saldırı.

| Sekme | Taşınan güç (kök 1) | Meteor aktörü | Neden |
|---|---:|---:|---|
| 1 | 0,780000 | 1 | ICD açık |
| 2 | 0,608400 | 0 | ICD 6 sn'ye kadar kapalı |
| 3 | 0,474552 | 0 | ICD |
| 4 | 0,370151 | 0 | ICD |
| 5 | 0,288717 | 0 | ICD |

Meteorun aşılanan seçimi önemlidir: `meteor_strike` çağrı ihraç eder;
yalnız `meteor_fragments` veya `meteor_area` seçimi meteor aktörü çağırmaz.
`picked_plus_hit` modunda mevcut anlık donör yükü, aktör ICD'sinden bağımsız çalışır.
Bu yüzden hasar görmek her defasında bir meteor modelinin doğacağı anlamına gelmez.

Kasıtlı sınırlar:

- Düğüm+kule başına çağrı ICD'si: meteor `period×2` (G1–G3 6 sn, G4 5,6 sn,
  G5 5,2 sn); diğer çağrılar mini ömür+2 sn. Aynı düğümden aktörler üst üste binmez.
- 16 uygulamalık kök bütçesi; güçlü ana sekmeler önce, gecikmiş alt yuvalar sonra.
  Bütçe daha önce harcandıysa sonraki aşıya hak kalmaz. Çağrının hedefi olmayan doğuşu da bir hak öder.
- Yayıcılar depth'e bağlı nesil sınırında, sert tavan 8'de durur. Ana yayıcı durursa
  onun altındaki sekme olayı oluşmaz. Mini saldırıları yeni köktür; programlarından bütün çağrı aileleri filtrelenir.
- Yaşayan/kaçmamış, ziyaret edilmemiş hedef yoksa veya menzil dışındaysa sekme oluşmaz;
  sis ve hedef geometrisi runtime kurallarıdır. L03 varsa kule başına 24 birim kotası vardır.
- Meteor sabit öngörülmüş hücreye iner, en yakın yaşayan hedefi 0,45 karo içinde arar.
  Önceki hedef öldüyse başka hedefe çarpabilir; boş yere inerse çağrı başarılı, hasar sıfırdır.
  Python sürekli 1B yarıçap 0,35 kullanır; bu mevcut hedefleme farkıdır.
- Standart graft/meteor çağrısında rastgele tetik şansı yoktur.

Düzeltilen kusurlar:

- Eser yokken bütçe sıfır olsa da mini doğuyordu; artık her durumda reddedilir ve ICD harcanmaz.
- L03 kotası reddedince görünmeyen çağrı ICD tüketiyordu; artık reddedilen doğuş hakkı geri bırakır,
  kabul edilmiş aşı/tekrar hakkı da sayılmaz.
- Mini saldırı, tetikleyici olayın gücünü unutuyordu. Meteor ve diğer çağrılar şimdi aynı
  `ctx.power` değerini doğuşta saklar. Godot'ta `pace.hit_damage` de korunur; Python pace modellemez.
- Rün çıkarılınca/satılınca eski meteor ve lav callback'leri vurabiliyordu; owner epoch iptal eder.

## Genel denge kuralı ve ölçüm

Mevcut taşıyıcı katsayıları ortak spec'te korunur. `coefficients.graft_event_power.mode=all_payload`
bunları bütün aşı hasar/kontrol sınıfı parametrelere uygular. Önce yalnız anlık Damage etkileniyordu.
Alan native hasarı, DoT, kontrol gücü, yayıcı power/frac ve çağrı yükleri aynı sınıflandırmadan geçer;
adetler, süreler, yarıçaplar ve ICD değişmez. Rare/threshold/spawn katsayısı 1 tam güçtür.
RETARGET 0,6 / DOT_TICK 0,45 / FIELD 0,3, `1/sqrt(N)` olarak okunursa sırasıyla
2,78 / 4,94 / 11,11 olay ağırlığına denktir. **Bunlar mevcut sabit taşıyıcı ağırlıklarıdır;
bu görevde ölçülen gerçek ortalama tetik sayıları değildir.** Yeni dinamik sekme sayısı formülü eklenmedi.
Sabit ağırlıkların tüm grade'lerde yeterliliği **provisional** kalır.

Seçim önizlemesi gerçek alıcı tarif ile derlenir: host grade, aynı aile genişliği ve kutsama dahil.
EN/TR mevcut satırlarda çalışan sayıları gösterir; yeni açıklama metni yoktur.
34 metin snapshot'ının 20'sinde yalnız sayılar güncellendi; sayı dışındaki metin birebir eşit denetlendi.
Eser yok snapshot'larında yalnız yeni graft gücüne bağlı veriler yenilendi.

[Önce/sonra ölçümler](measurements.json), `tools/meteor_graft_measure.py`, mevcut
`craft_value_ab.gd` gerçek satın alma/craft işlemleri: aynı cüzdan, tek Common sharpshooter,
W15/M1, seed 3, dt 0,05, 45 sn sınırı. Çoğu kurulum dalgayı bitirmedi; bu kampanya kazanma ölçümü değildir.

| Kurulum | Önce gerçek hasar | Sonra | Değişim |
|---|---:|---:|---:|
| Elektrik G3 | 1707,77 | 1707,77 | %0 |
| Sekme → Meteor G3 çarpma | 2527,74 | 2486,23 | −%1,64 |
| Sekme → Volkan G3 lav topu | 2633,31 | 2442,16 | −%7,26 |
| Sekme → Golem G3 yumruk | 2534,14 | 2376,58 | −%6,22 |
| Yanma → Meteor G3 çarpma | 9372,97 | 9372,97 | %0 |
| Meteor parçaları → Ateş G3 yanma | 1838,05 | 1556,44 | −%15,32 |

Zincir+meteor yalın elektrikten **%45,58** fazla hasar verir; volkan %43,00, golem %39,16.
Öldürmeler önce/sonra: zincir+golem 1→0; yanma+meteor 12→12; diğer dört kurulum 0→0.
Yalın elektrik/meteor/golem G3 için `balance_metrics.gd` tek/kalabalık altı kontrolü
12 saniyede hasar, öldürme, hedef HP ve TTK'da birebir aynıdır. Temel rün sayıları değiştirilmedi.
Mevcut dummy renderer shutdown RID/Page uyarıları loglarda saklandı; script hatası değildir.

[Gerçek sandbox sonuçları](sandbox-results.json): zincir senaryosunda 26 ölçüm saniyesi,
150 sekme, 146 ICD reddi, 5 meteor çarpması (çağrı sayacı ısınmayı da içerir).
Standart smoke da gerçek sonuç üretir. Sandbox serbest/ölümsüz kale deneyidir;
eşit ücretli dalga ölçümünden ayrı okunmalıdır.

## Claude için GPU kontrolü (bu görevde çalıştırılmadı)

1. Meteor vitrini ve gerçek `meteor_chain.json` kombosunu dört kamera köşesinde, yakın/orta/uzak zoomda aç.
   Eski sabit magenta voxel kuyruk olmamalı; taşın mevcut girintileri, çatlakları ve ölçüsü korunmalı.
2. Dönen kayadan bağımsız, uçuş yönünün arkasında kalan kısa ateş şeridi ve közleri kontrol et.
   Şerit gövdesi gündüz zeminde okunmalı, beyaz levha olmamalı; çarpma hâlâ impact renginde kalmalı.
3. Low/High/Ultra ve cosmetics off: aynı hücre, aynı varış zamanı, tek callback;
   off'ta kaya kuyruksuz kalmalı. Duraklat/devam et ve 1×/3× hızı sınayarak kopuk iz/geri sıçrama ara.
4. Yoğun zincir, 30/100 meteor vitrininde kare bütçesi/LOD ve MultiMesh taşma davranışını izle;
   yeni sürekli emitter veya meteor başına ışık yok. FPS/GPU süreleri burada ölçülmedi.
5. Aktör ICD nedeniyle her sekmede model bekleme. Aşı önizleme/tooltip sayılarının gerçek
   meteor+volkan+golem yükleriyle uyumunu ve iki locale'de taşma olmamasını kontrol et.

Save v10 kalır; eşya/para veya kayıt geçişi yok. Kaynak görsel adaydır; onaylı kaynak ilan edilmedi.
