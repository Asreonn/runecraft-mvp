> ARCHIVED 2026-12-11: moved from `docs/reports/camps_vfx.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# AN9–AN10 — Kamp sırası, ordu akışı, düşman boyutunda VFX

2026-11-04; Codex c1; çalışma yalnız `work/camps_vfx/repo/` içinde. Commit/push yapılmadı.
Referans `repo_base/` değiştirilmedi. GPU/gamescope çalıştırılmadı; bütün Godot çağrıları
ortak `godot.lock`, `timeout 1200`, `nice -n 10` altında ve headless çalıştı.

## Uygulananlar ve seçimler

- Rota boyunca kaleye en yakın, rezervi olan **tek kamp** gönderir. Her kamp beş tam dalga tutar:
  kamp 1 = 1–5, kamp 2 = 6–10, …, kamp 6 = 26–30. Dalga hiçbir başka kampla paylaşılmaz.
- Mevcut W01 tür/adet ve tür bloklarının sırası korunur. Uzun blok sonu beklemeleri kaldırıldı;
  iç ritim en çok 0,24 sn. Boş şerit yoksa asker kampta bekler; üst üste doğmaz veya kaybolmaz.
- Son dalganın son askeri çıktıktan sonra kamp `destroyed` olur. Mevcut sandık/işaret propsları
  0,6 sn'de dikey olarak çöker, sonra gizlenir. Keşfedilmiş kampta mevcut VFX sistemiyle
  0,55 sn toz çıkar; sis altında toz çıkarılmaz. Yıkılan kamp hücresi inceleme için seçilebilir.
- **Zincir sonu seçimi:** sonsuz dalgalar kesilmesin diye son konum beş dalgalık rezervlerle
  yeniden dolar (31–35, 36–40, …). Yıkım görünür; dalga temizlenince aynı propslar geri gelir.
  Klasik tek kamp aynı kuralı kullanır. Son kamp inceleyicide sıradaki kamp olarak kendisini gösterir.
- İnceleyici kalan dalgayı, rezervdeki tüm birlikleri türlerine göre, toplamı, waiting / attacking /
  destroyed durumunu ve sıradaki kampı gösterir. `attacking` çıkış sırasındaki durumdur;
  sonraki dalga rezervi içeride beklerken `waiting` gösterilir. EN/TR 350/350 anahtar eşitliği korunur.
- Mermi, çağrı meshleri, durum işaretleri ve ışın/kuyruk kalınlıkları ×0,28 ölçeklenir.
  Parlamalar ×0,06; parçacık hızı ×0,06 (önceden kompakt durumlarda ×0,28), taneler ×0,28,
  en az 0,012 dünya birimi. Tüm yaşam boyu yayılım en küçük gövde +0,026 ile sınırlanır.
  Zincir sapması ilk düzeyde 0,02 dünya birimini aşmaz; kuyruk uzunluğu ≤0,224 dünya birimi.
  Buz kabuğu gövde türüne uyar. Meteor mesh/kuyruk/gölgesi de küçülür.
- Gerçek alan yarıçapı halkası `r × 2` dünya birimidir ve animasyon sonunda aşmaz.
  Alan marker dış yarıçapı, alan hücreleri ve bütün hasar/hedef sorguları aynı kalır.
  Kozmetik meteor / mini meteor halkaları kaldırıldı; gerçek alanı `area()` gösterir.
- Mevcut props, GLB ve Penpot VFX dokuları kullanıldı. Yeni UI sanatı yok; kaynak/onarılmış
  voxel dosyası, onaylı model veya görsel manifest değiştirilmedi.

## Ölçüm: birlikler ve çıkış zamanı

Seed 3, büyük dünya, üretim `_waves` / şerit kabulü / hareket; öldürmesiz ve 1/60 sn adım.
Önce AM9–AM10 kodu değiştirilmeden ölçüldü; sonra yeni kod ölçüldü. Süre ilk çıkıştan son çıkışa;
çatışmanın tamamlanma süresi değildir. Türler N/F/B/Boss sırasındadır. HP toplamı aynı;
hız çarpanları N=1, F=1,65, B=0,7, Boss=0,55, taş ödülleri 1/1/3/10 aynıdır.
Zırh ve HP eğrisi de değişmedi. Spec / dünya / enemy / lanes SHA256 makbuzu
`tests/fixtures/camp_vfx_provenance.json` içindedir.

| Dalga | Tür adetleri önce=sonra | Toplam | HP önce=sonra | Taş önce=sonra | Çıkış sn önce → sonra | En uzun ara önce → sonra | Grup sonra |
|---|---|---:|---:|---:|---:|---:|---:|
| 1 | 12/0/0/0 | 12 | 112.56 | 12 | 8.083 → 2.417 | 2.117 → 0.233 | 1 |
| 2 | 10/5/0/0 | 15 | 145.91 | 15 | 12.967 → 3.067 | 2.550 → 0.233 | 1 |
| 3 | 10/5/3/0 | 18 | 286.90 | 24 | 15.517 → 3.733 | 2.550 → 0.233 | 1 |
| 4 | 11/6/4/0 | 21 | 420.71 | 29 | 17.200 → 4.000 | 3.000 → 0.200 | 1 |
| 5 | 13/7/4/1 | 25 | 815.61 | 42 | 23.800 → 4.800 | 3.400 → 0.200 | 1 |
| 6 | 14/8/5/0 | 27 | 796.03 | 37 | 23.800 → 5.200 | 3.200 → 0.200 | 1 |
| 7 | 16/8/6/0 | 30 | 1113.43 | 42 | 25.667 → 5.217 | 4.567 → 0.183 | 1 |
| 8 | 18/9/6/0 | 33 | 1454.61 | 45 | 25.850 → 5.750 | 4.200 → 0.183 | 1 |
| 9 | 19/10/7/0 | 36 | 1965.66 | 50 | 35.700 → 6.300 | 5.100 → 0.183 | 1 |
| 10 | 21/11/7/1 | 40 | 3215.27 | 63 | 40.800 → 7.083 | 5.100 → 0.250 | 1 |
| 11 | 22/12/8/0 | 42 | 3384.76 | 58 | 34.450 → 6.250 | 6.050 → 0.183 | 1 |
| 12 | 24/12/9/0 | 45 | 4513.93 | 63 | 40.800 → 6.733 | 6.350 → 0.183 | 1 |
| 13 | 26/13/9/0 | 48 | 5767.05 | 66 | 47.633 → 7.183 | 6.650 → 0.183 | 1 |
| 14 | 27/14/10/0 | 51 | 7552.13 | 71 | 47.767 → 7.667 | 6.500 → 0.183 | 1 |
| 15 | 27/14/10/1 | 52 | 11035.06 | 81 | 54.417 → 7.950 | 6.650 → 0.283 | 1 |
| 16 | 27/14/10/0 | 51 | 11240.59 | 71 | 47.767 → 7.500 | 6.500 → 0.150 | 1 |
| 17 | 27/14/10/0 | 51 | 13713.52 | 71 | 47.767 → 7.500 | 6.500 → 0.150 | 1 |
| 18 | 27/14/10/0 | 51 | 16730.49 | 71 | 47.767 → 7.500 | 6.500 → 0.150 | 1 |
| 19 | 27/14/10/0 | 51 | 20411.20 | 71 | 47.767 → 7.500 | 6.500 → 0.150 | 1 |
| 20 | 27/14/10/1 | 52 | 29824.56 | 81 | 54.433 → 8.167 | 6.650 → 0.667 | 2 |
| 21 | 27/14/10/0 | 51 | 30380.03 | 71 | 47.767 → 7.667 | 6.500 → 0.183 | 1 |
| 22 | 27/14/10/0 | 51 | 37063.63 | 71 | 47.767 → 7.667 | 6.500 → 0.183 | 1 |
| 23 | 27/14/10/0 | 51 | 45217.63 | 71 | 47.767 → 7.667 | 6.500 → 0.183 | 1 |
| 24 | 27/14/10/0 | 51 | 55165.51 | 71 | 47.767 → 7.667 | 6.500 → 0.183 | 1 |
| 25 | 27/14/10/1 | 52 | 80607.08 | 81 | 54.433 → 7.950 | 6.650 → 0.283 | 1 |
| 26 | 27/14/10/0 | 51 | 82108.34 | 71 | 47.767 → 7.517 | 6.500 → 0.167 | 1 |
| 27 | 27/14/10/0 | 51 | 100172.18 | 71 | 47.767 → 7.517 | 6.500 → 0.167 | 1 |
| 28 | 27/14/10/0 | 51 | 122210.06 | 71 | 47.767 → 7.517 | 6.500 → 0.167 | 1 |
| 29 | 27/14/10/0 | 51 | 149096.27 | 71 | 47.767 → 7.517 | 6.500 → 0.167 | 1 |
| 30 | 27/14/10/1 | 52 | 217857.41 | 81 | 54.433 → 7.767 | 6.650 → 0.250 | 1 |
| 31 | 27/14/10/0 | 51 | 221914.89 | 71 | 47.767 → 7.517 | 6.500 → 0.167 | 1 |
| 32 | 27/14/10/0 | 51 | 270736.17 | 71 | 47.767 → 7.517 | 6.500 → 0.167 | 1 |
| 33 | 27/14/10/0 | 51 | 330298.13 | 71 | 47.767 → 7.517 | 6.500 → 0.167 | 1 |
| 34 | 27/14/10/0 | 51 | 402963.72 | 71 | 47.767 → 7.517 | 6.500 → 0.167 | 1 |
| 35 | 27/14/10/1 | 52 | 588805.00 | 81 | 54.433 → 7.767 | 6.650 → 0.250 | 1 |

Kabul: X=0,75 sn; 0,6 sn üzeri aralar alt grup sayılır; dalga başına en çok 3 grup.
35/35 dalga bu koşulu karşılar; 20. dalga iki, diğerleri bir gruptur. **Dondurma, sersemletme
veya trafik blokajı çıkışı süresiz bekletebilir**; bu testte kule kontrol etkisi yoktur.
Bu istisna çakışmasız şerit sözleşmesini korur; serbest şeride zorla üst üste doğurma yapılmaz.

### Dağılımın alan etkisine etkisi

Mevcut `tools/enemy_lane_probe.gd`, önceki AM10 kamp dilimlerini ve eski ritmi ölçüm için
ayrıca üretir; eski tek merkez şeridiyle kıyaslanmaz. 1/5/11/20 dalgaları, 0,25 sn'de bir
bütün yaşayan merkezlere sanal alan vuruşu, gerçek mesafe sorgusu, öldürmesiz. Ortalama
vuruş sayısıyla ağırlıklıdır. Bütün kamp/şerit geçişlerinde çakışma ihlali 0'dır.

| Alan yarıçapı (karo) | Hedef/vuruş önce | Sonra | Değişim |
|---:|---:|---:|---:|
| 0.30 | 2.838 | 3.470 | %+22.27 |
| 0.40 | 3.756 | 5.021 | %+33.68 |
| 0.45 | 4.084 | 5.666 | %+38.74 |
| 0.55 | 4.861 | 7.180 | %+47.72 |
| 0.60 | 5.123 | 7.703 | %+50.35 |
| 0.65 | 5.365 | 8.401 | %+56.60 |
| 0.70 | 5.547 | 8.798 | %+58.61 |
| 0.75 | 5.681 | 9.061 | %+59.51 |
| 1.00 | 6.427 | 11.684 | %+81.80 |
| 1.20 | 6.860 | 13.566 | %+97.76 |
| 1.40 | 7.123 | 15.147 | %+112.65 |

**Denge sınırı:** Sayı değişikliği yoktur; fakat sık akış ve tek giriş, alan hedeflerini
artırır ve son kampların kullanılma dalgalarını değiştirir. Bu, istenen dağılım değişikliğinin
ölçülen dolaylı etkisidir; aynı kazanma oranı iddiası değildir. Önceki ±%15 alan kabulü AN9'un
ordu isteğine uygulanamaz; test artık bu farkı raporlar, şerit emniyetini sert kontrol eder.
Hiçbir güç/HP/ödül sayısı bu etkiyi telafi etmek için değiştirilmedi.

## VFX boyutu: önce / sonra

`tools/vfx_size_probe.gd` 32 profil × 4 gövde = **128 çift** ölçer.
Gövde yarıçapı dünya birimi olarak N=0,124; F=0,106; B=0,176; Boss=0,252.
Tek hedef kozmetik sınırı gövde +0,03'tür (en sıkı sınır F=0,136).
Mesh sınır küresi, animasyonun en büyük ölçeği ve parçacığın tüm yaşamında dışa tam hızlı
hareketi hesaplanır; dikey yerçekimi yatay zarfı büyütmez. Zincirde iki sapma ekseni ve
bütün düzeyler; kuyrukta enine sınır ve gerçek boyuna uzunluk ölçülür. Saydam doku köşeleri
dahil muhafazakâr geometri zarfıdır; GPU parlama ölçümü değildir. 116/116 kozmetik çift
sınırı karşılar; kalan 12 çift gerçek alan göstergesidir ve kozmetik sınırına tabi değildir.

Aşağıdaki tablo en küçük koşucuyu gösterir; diğer üç gövdenin bütün satırları JSON'dadır.

| Efekt profili | Önce yarıçap | Sonra yarıçap | F sınırı / sınıf |
|---|---:|---:|---|
| flash | 1.1879 | 0.0713 | ≤0,136 |
| projectile | 0.3984 | 0.1115 | ≤0,136 |
| projectile_trail | 0.2400 | 0.0672 | ≤0,136 |
| projectile_impact | 0.7606 | 0.0590 | ≤0,136 |
| beam | 0.8316 | 0.0728 | ≤0,136 |
| link_lava | 0.1225 | 0.0343 | ≤0,136 |
| link_bullet | 0.1126 | 0.0315 | ≤0,136 |
| link_beam | 0.2600 | 0.0728 | ≤0,136 |
| link_fragment | 0.1039 | 0.0291 | ≤0,136 |
| link_status | 2.5633 | 0.0994 | ≤0,136 |
| link_chain | 1.3317 | 0.0910 | ≤0,136 |
| burst | 1.7073 | 0.1177 | ≤0,136 |
| tick | 0.0525 | 0.0190 | ≤0,136 |
| puff | 0.8039 | 0.0711 | ≤0,136 |
| freeze | 0.2490 | 0.1147 | ≤0,136 |
| stun | 0.0520 | 0.0145 | ≤0,136 |
| mark | 1.5976 | 1.6119 | gerçek alan (korundu) |
| push | 1.0593 | 0.0788 | ≤0,136 |
| shard | 0.1039 | 0.0291 | ≤0,136 |
| meteor | 0.8486 | 0.1192 | ≤0,136 |
| meteor_trail | 0.5000 | 0.0700 | ≤0,136 |
| meteor_impact | 2.9416 | 0.1320 | ≤0,136 |
| mini_meteor | 1.6546 | 0.0866 | ≤0,136 |
| summon | 1.0866 | 0.0842 | ≤0,136 |
| eruption | 1.7839 | 0.1299 | ≤0,136 |
| lava_blob | 0.1470 | 0.0412 | ≤0,136 |
| focus | 0.1212 | 0.0339 | ≤0,136 |
| area | 1.5779 | 1.9799 | gerçek alan (korundu) |
| area_cosmetic | 1.5779 | 0.1118 | ≤0,136 |
| field | 1.4199 | 1.4199 | gerçek alan (korundu) |
| field_cosmetic | 0.5406 | 0.0458 | ≤0,136 |
| freeze_thaw | 0.0497 | 0.0182 | ≤0,136 |

Buz kabuğu sonraki yarıçapları: normal=0.1342, fast=0.1147, brute=0.1905, boss=0.2490.
Kuyruk boyu `projectile_trail`: 2.0126 → 0.2240 dünya birimi.
Kuyruk boyu `meteor_trail`: 2.5360 → 0.2240 dünya birimi.

### Gerçek savaşla VFX izolasyonu

Mevcut sandbox'ın aynı yerleşimli alt sınıfı, 60 sn, klasik seed 3; Ice + Electric zinciri,
Light, Volcano, Meteor; düşman sırası normal/fast/brute, 0,36 sn, HP girdisi 100. Önceki VFX
kaynağı salt okunur yüklenir; üretim kule kodunun `hit_point` çağrısına eski 0,45 yüksekliği
veren bir ölçüm adaptörü eklenir. Bu kıyas kamp dağılımını değiştirmez, VFX'yi izole eder.
İki sonuç JSON'u bütünüyle eşittir:

- 167 doğan, ölçüm aralığında 31 öldürme, 0 kaçan, sonda 135 yaşayan.
- Toplam hasar 3147,9; gerçek HP kaybı 3041,4; DPS 60,54; gerçek DPS 58,49.
- Olay sayaçları, kuleler, yoğunluk örnekleri ve diğer sonuç alanları birebir aynı.

Standart `tools/sandbox.sh docs/sandbox/user_combo.json` da gerçek sonuç verdi:
71 doğan, ölçüm aralığında 7 öldürme, 0 kaçan; 718,3 hasar / 705,0 gerçek HP;
1 freeze, 1 kill_frozen, 3 shard, 6 chain hit. Bu da yalnız çalışan dosya/çıkış kodu kontrolü değildir.

## Kayıt ve Python paritesi

Save **v7** korunur. Tamamlanan dalgadan rezerv / sıra / yıkılmış kamplar yeniden türetilir;
3/5/13/25/30/33 dalga sınırları test edilir. Eski v7 `camps` alanı yoksa aynı göç uygulanır.
Eşya çoklu kümesi, mana ve taş aynen korunur; bozuk next_wave atomik reddedilir.
Disk kayıt hâlâ dalgalar arasındadır. Dalga ortası snapshot son tamamlanan dalgayı tutar;
kesilmiş dalga tekrar başlar. Son asker çıkıp kamp yıkıldıktan alınan snapshot da o dalgayı
tekrar oynatır, arkadaki kampı erken açmaz. Yarım savaşın kaldığı yerden devamı eklenmedi.
Kamp/trafik/VFX runtime katmanları Python simülasyonunda yoktur; ortak rün spec'i,
resolver/compiler ve mekanik sayılar değişmedi.

## Doğrulama ve açık kapılar

- Son tam `bash tests/run.sh`: **8118/8118**, rc=0. Yeni kapsam: ordu 249/249, kamp 242/242,
  şerit 35/35, VFX 261/261, dalga 133/133 (dosya içi toplamlar; runner toplamı üsttedir).
- `bash tests/python/run.sh`: 35/35 unittest (12 crafting, 10 mechanics v3, 13 field),
  202/202 mekanik, 403 monotonicity eklemesi / 0 düşüş; compiler parity **2185/2185 + 171/171 + 29/29**.
- Standart sandbox rc=0 ve gerçek JSON; VFX izolasyonu önce/sonra sonuçları bütünüyle eşit.
- Yeni gerçek tween kontrolü: kamp propsları 0,7 sn beklemenin ardından çökmüş/gizli ve hücre seçilebilir.
- EN/TR UI anahtarları 350/350; spec/dünya/enemy/lanes hash'leri aynı.

- `tests/rendered.sh` **çalıştırılmadı**, COMMON.md gereği GPU/gamescope yasak.
  Claude kamp yıkımı, yeni VFX görünürlüğü ve 5 viewport'ta alt sağ paneli gerçek GPU'da doğrulamalı.
- `tools/import_check.sh`: **başarısız / host kapısı**. Kaynak importu yürür; editör soketi
  sandbox'ta `_inet_open` / `TCPServer.listen: ERR_CANT_CREATE` ile engellenir. Başarı sayılmadı.
- `tools/verify_layout.py`: **1 hata**, görev kopyasında baştan olmayan `.cursor/skills/rune-voxel-factory`
  bağı. Eksik work/_build ignore metadata'sı kopyada tamamlandı; tek proje, tek spec ve 3 onaylı asset
  hash'i doğru. Asıl projeye birleştirmede mevcut `.cursor` bağıyla yeniden çalıştırılmalı.
- Statik lint: 0 hata, 8 önceden var olan uyarı (7 dinamik/üretilen artifact yolu, ui/hud.gd:347 tip
  çıkarımı). Değiştirilen kodda yeni uyarı yok. Dummy renderer'ın mevcut kapanış allocator/RID
  uyarıları kayıtlarda tutuldu; bunlar `tests/run.sh` içindeki mevcut iki dar istisnadır.

## Dosyalar, sanat ihtiyacı ve sorular

Küçük runtime temas alanı: `enemy_camps.gd`, `game.gd` dalga ritmi, `tower.gd` iki ışın hedefi,
`vfx.gd`, `camp_inspector.gd`, üçer EN/TR anahtar. `enemy.gd`, `enemy_lanes.gd`, `save_system.gd`,
`ui/hud.gd`, mekanik ve dünya verileri değiştirilmedi. Yeni ölçüm araçları, sabit önce fixture'ları,
provenance makbuzu, testler ve karar notu eklendi. Bütün ham JSON/loglar `tests/artifacts/` içindedir.

**Gerekli yeni sanat yok.** Mevcut Penpot panel/glow/spark/ring ve var olan kamp propsları kullanılır.
Daha sonra kalıcı enkaz veya kampın yeniden kurulma sanatı istenirse ayrı sanat işi olur; mevcut
uygulamayı engellemez. Bu teslimatı bekleten kullanıcı sorusu yoktur. Son kampın sonsuz yenilenmesi
uygulanan geçici seçimdir; gelecekte rota uzatma ayrı bir karar olabilir.
