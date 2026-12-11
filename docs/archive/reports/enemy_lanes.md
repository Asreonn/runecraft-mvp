> ARCHIVED 2026-12-11: moved from `docs/reports/enemy_lanes.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# AM9–AM10 — Düşman şeritleri ve kamplar, c1

Tarih: 2026-11-04. Çalışma yalnız `repo/` kopyasında; `repo_base/` değiştirilmedi.
Git komutu, commit/push, GPU veya gamescope kullanılmadı. Her Godot işlemi
ortak `godot.lock`, `timeout` ve `nice -n 10` altında çalıştırıldı.

## Yapılanlar

- `scripts/enemy_lanes.gd`: üç kalıcı şerit; köşelerde kuadratik merkez dönüşü
  ve türev normaline göre yanal konum. Kaynak modeller ×0,28; kaynak GLB/VOX
  değişmedi. Şerit merkezleri −0,16 / 0 / +0,16 karo; minimum merkez aralığı
  0,16 karo, büyük gövdelerde çevrel yarıçaplar toplamı +0,02 karo.
- Trafik süpürülmüş 0,06 karo alt adımlarıyla kontrol edilir. Öndeki önce
  yürür. Başka şeritte hızlı birlik geçebilir; aynı şeritte sıraya girer.
  Dinamik şerit değiştirme yoktur. Boss merkez şeridindedir.
- W01'in tür sırası ve temel zamanlaması **şerit farkındalıklı** kaldı.
  Boş şerit yoksa birlik kamptan çıkmaz; toplam, tür, temel HP/hız/taş ve
  rün yarıçapları değişmez. Düzenli tek aralıklı ilk deneme küçük AoE'leri
  zayıflattığı için görevde izin verilen şerit farkındalıklı seçenek uygulandı.
- `scripts/enemy_camps.gd`: büyük dünyadaki mevcut 1/4/7/10/14/18 girişleri
  sabit kamplardır. Dalga n için açılmış kamplar aynı birliği eşit sayıya
  yakın ardışık dilimlerle paylaşır. Kale tarafındaki kamp önce gönderir;
  iç rezervi bitince arkasındaki başlar. Yürüyen düşmanların ölmesi beklenmez.
  Son kampın rezervi bitince çatışma aşaması sürer. Tek girişte bütün dalga
  tek kamptan, gerçek `map.spawn` hücresinden çıkar.
- Kamplarda mevcut `deco_crate` / `deco_wood_marker` GLB'leri kullanıldı.
  Prop'lar yolun iki omzunda; sis altındaki kamplar çizilmez/seçilmez.
  Eski hareketli yarık çizimi kaldırıldı; araçların eski giriş API'si korunur.
- Kampa gerçek dünya tıklaması seçimi açar. `ui/camp_inspector.gd`, mevcut
  Penpot `hud8_tower` paneliyle sağ altta isim, mevcut/sonraki dalga,
  dört türün içerideki sayısı, toplam, durum ve sıradaki kampı gösterir.
  EN/TR anahtarları eşittir. Sağ tık seçimi kapatır; havada panel yoktur.
- HP çubukları küçültüldü; ekran dikdörtgenleri çakışırsa gerekli kadar
  yukarı alınır; oyun duraklatılmışken kamera dönüşü/zoom da HUD akışında
  günceller. Durum zerreleri, buz kabuğu ve baş üstü işaretleri küçültüldü.
  Alanların gerçek etki halkaları oyun alanını göstermeye devam eder.
- `Combat.move` gerçek gerçekleşen yolu kan hasarına verir; engellenmiş
  itme hayali mesafeden hasar yazmaz. Alan/zincir sorguları yeni konumu
  aynı anda görür. `s` merkez yol ilerlemesidir; hücre hedeflemesi değişmedi.
- Sandbox özel akışı da `try_spawn` ile kabul bekler. `_spawn` düşük seviye
  API'si bilinçli olarak üst üste düşman kuran eski test fixture'larını korur;
  oyunun dalga akışı bu istisnayı kullanmaz.

## Ölçülen sonuçlar

Öldürmesiz prob: seed 3, büyük dünya, aynı 1/5/11/20 dalgaları;
iki tarafta da **131 düşman**, önce 33.978 ve sonra 24.820 sanal vuruş.
Probun iki tarafı da 0,05 sn sabit adım ve aynı zamanlama yuvarlamasıyla yürür.
Her 0,25 sn'de yaşayan her düşmanın gerçek konumuna bir AoE yerleştirilir;
kendisi dahil menzildeki hedefler sayılır. `tools/enemy_lane_probe.gd`
eski W01 zamanlamasını ayrı bir ölçüm yordamında yeniden oynatır. Önceki
hareket çarpışmasız merkez çizgisi, sonraki hareket gerçek şerit/trafiktir.
Kamp bölüşümü ve farklı girişlerin etkisi de sonuca dahildir.

| Yarıçap (karo) | Önce hedef/vuruş | Sonra | Değişim |
|---|---:|---:|---:|
| 0.30 | 3.2893 | 2.8380 | -13.72% |
| 0.40 | 4.1454 | 3.7561 | -9.39% |
| 0.45 | 4.7726 | 4.0840 | -14.43% |
| 0.55 | 5.3612 | 4.8607 | -9.34% |
| 0.60 | 5.6428 | 5.1232 | -9.21% |
| 0.65 | 5.9409 | 5.3649 | -9.70% |
| 0.70 | 6.0003 | 5.5472 | -7.55% |
| 0.75 | 6.4931 | 5.6806 | -12.51% |
| 1.00 | 6.9345 | 6.4267 | -7.32% |
| 1.20 | 7.1385 | 6.8598 | -3.90% |
| 1.40 | 7.3221 | 7.1228 | -2.72% |

**Toplam vuruş sayısına göre ağırlıklı 11 ortalamanın tamamı ±%15 içinde.**
Bu, her dalganın veya her kule kombinasyonunun ±%15 içinde olduğunu göstermez.

| Dalga | Her iki tarafta adet | Sonra min. aralık (karo) | 1080p, size=24 min. merkez uzaklığı | O dalgada AoE değişimi aralığı |
|---|---:|---:|---:|---:|
| 1 | 12 | 0.19955 | 14.68 px | -9.56% … +0.75% |
| 5 | 25 | 0.15999 | 10.28 px | +9.97% … +28.14% |
| 11 | 42 | 0.15999 | 10.18 px | -28.03% … -13.28% |
| 20 | 52 | 0.15999 | 10.19 px | -9.52% … +3.66% |

Özellikle 5. dalgada +%28,14 ve 11. dalgada −%28,03 uçları vardır.
Bu sapmalar **açık denge sınırıdır**; ortalamada geçiş tek tek dalgaların
kabulü olarak sunulmaz. Sayı/HP/hız/taş veya rün yarıçapı değiştirerek
örtülmedi. Şerit/model seçimi ve kamp bölüşümü playtest sonrası ayarlanabilir.

Şerit probunda sıfır boşluk ihlali (1e−4 karo tolerans); tüm mevcut köşelerde
yol karolarının birleşimi içinde gövde çevresi ve süreklilik doğrulandı.
1080p ölçümü, 45° pitch / diagonal yaw'ın ortografik izdüşüm hesabıdır;
GPU ekran görüntüsü değildir. Aynı prob dört kamera köşesi ve 8/24/40
zoom'da hasarlı HP çubuklarının dikdörtgenlerinin çakışmadığını kontrol eder.
Durum VFX'inin son görsel kabulü GPU'da bekler.

Gerçek sandbox kıyası (`tools/enemy_lane_benchmark.gd`), seed 3 büyük dünya,
90 sn, aynı Meteor G3 ve Su G3→Kan G3 kuleleri, dalga-1 girişinden 6/10
karo ileride. İki sürümde ilk dört dalganın **66/66** düşmanı öldü,
**0 sızıntı**, gerçek HP hasarı **966,1 → 966,1**. AoE yan hedef olayı
**68 → 74** (+%8,82); ham hasar **1230,0 → 1211,1**. Önce sonraki dalga
sayacı 5'e, sonra 4'e geldi; bu süre penceresinde yeni dalgadan düşman
çıkmadı. Tam tur zamanları eşit kabul edilmez. Bu dar bir çatışma örneğidir.
Su itmesi/kan olayları iki tarafta da gerçekten üretildi.

## Kayıt ve referans

Kayıt v7 kaldı. İsteğe bağlı `camps: {completed_wave, next_wave}` tutarlılığı
kontrol edilir; kayıt yalnız dalga arasında olduğundan rezervler, sıra ve
bekleme durumu aynı seed + sonraki dalgadan deterministik yeniden kurulur.
Eski kayıtlar alan olmadan açılır. Eşya veya para taşınması/silinmesi yoktur.
Çatışma ortası `serialize()` eski sözleşme gibi son biten dalgayı saklar;
canlı yarım rezervi geri yüklemek veya dalga ortası kaydetmek eklenmedi.

Ortak `data/rune_mechanics_v1.json` ve Python rün kuralları değişmedi.
Trafik/yerleşim runtime katmanıdır (DECISIONS 17'deki ölçek ayrımı gibi).
Hücre hedefleme farkı `docs/DECISIONS.md` AM9–AM10 altında belgelendi.

## Doğrulama

| Kontrol | Sonuç |
|---|---|
| `bash tests/run.sh` | **6013/6013**, çıkış 0; yeni kamp 24/24, şerit 35/35 dahil |
| Son ek HP/hız/taş kontrolüyle `--only waves` | **109/109**; 1–25 dalga ve dört tür sabiti |
| `bash tests/python/run.sh` | 12 crafting + 202 mechanics + 10 v3 + 13 field testi; 403 monotonic eklemede 0 düşüş; parite 2185 + 171 + 29 / **2385** |
| Gerçek sandbox | Önce/sonra JSON dolu, 66 öldürme ve 966,1 gerçek hasar; kullanıcı kombosu smoke JSON'u da dolu (7 ölçüm içi öldürme, 705,0 gerçek hasar) |
| World suite, headless | **54/58**; dört çizim kontrolü dummy renderer'da başarısız. Değişmemiş kopya **44/48**, aynı dört çizim hatası; GPU geçişi sayılmadı |
| `tools/import_check.sh` | Script parse/compile hatası yok; editör socket `ERR_CANT_CREATE` nedeniyle çıkış 1, **host kapısı** |
| `tools/verify_layout.py` | **Çıkış 1**: yalnız önceden eksik `.cursor` skill linki; tek proje/spec ve 3 onaylı varlık kontrolü temiz |
| `tests/rendered.sh` / gamescope | **Çalıştırılmadı**, COMMON.md yasağı; Claude GPU kabulünü yapar |

Dummy renderer kapanış RID/ObjectDB uyarıları loglarda tutuldu; test harness'inin
mevcut izin verdiği kapanış tanılarıdır. Script hatası olarak gizlenmedi.

Kanıtlar: `tests/artifacts/bg/lanes-final.log`, `lanes-waves-final.log`,
`lanes-python.log`, `lanes-world.log`, `lanes-import-final.log`;
`tests/artifacts/enemy-lanes-measure.json`, `enemy-lanes-summary.json`,
`enemy-lanes-combat-before.json`, `enemy-lanes-combat-after.json`,
`sandbox-smoke.json`. Tekrar AoE ölçümü:
`bash tests/run.sh -- --only enemy_lanes` (ortak kilit + timeout altında).

## Claude'a görsel istekler ve açık kabul

- Onaylı voxel ölçüsünde kamp çadırı/barınak, birlik çıkış ağzı, küçük
  erzak/yığın ve bayrak; yoldaki üç şeridin koridorunu boş bırakmalı.
- Bekleyen/gönderen/tükenmiş durumunu ayıran mevcut stile uygun kamp varyantı;
  kalabalık üst yazı veya havada bilgi paneli gerekmiyor.
- Penpot'tan yalnız gerekirse kamp ve dört birlik türü için küçük inspect ikonları.
  Mevcut kart bugün metin ve onaylı taş yüzeyle çalışır.
- GPU'da beş viewport, 45° dört yaw, köşede yığılma/itme ve çoklu durum VFX'i;
  küçük modellerin okunurluğu ve sağ alt kartın gerçek görüntüsü henüz kabul edilmedi.
- Model ölçeği ×0,28 / üç şerit ve kamp başına dalga paylaşımı **uygulanan geçici
  tercihlerdir**. Yeni rün/eşya/para dengesi kararı değildir. Dalga bazındaki
  AoE sapmaları için sonraki playtest ölçümü gerekir.

Teslim: `enemy_lanes.diff` birleşik yama; `--- a/` / `+++ b/`, zaman damgası yok,
yeni dosyalar dahil; 29 dosya ve kuru uygulama kontrolü temiz; `.godot`, `tests/artifacts`, `__pycache__` ve geçici kopyalar hariç.
