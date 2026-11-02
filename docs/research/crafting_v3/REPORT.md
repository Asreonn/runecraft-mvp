# Crafting v3 — sonuçlar (2026-11-02)

Kullanıcı kararı: yeni aşıda donörün **tek seçilen yeteneği** ve ona bağlı alt ağaç aktarılır. Eski kayıtlar bozulmaz,
ama eski "her açık yetenek" aktarımı yeni crafting'de güç avantajına dönüşmez. Seçilmeyen dallar için envanter
kapasitesi ve atomik iade kontrol edilir. Donma → Ateş izi → Chill örneği gerçek savaşta doğrulanır. Ücretler ve 0,72
değişmez; yalnız güç ve maliyet farkı raporlanır.

Tasarım: `docs/CRAFTING_V3.md`. Karar: `docs/DECISIONS.md` 21. Uygulama: Codex c1 (`work/crafting_v3/`, Claude
inceledi ve birleştirdi) + Claude (legacy kuralı, testler, ölçümler).

## 1. Ne uygulandı

- **47 yeteneğin her biri** `graft_export` ile seçilince ne aktardığını veride tanımlar. Python ve Godot aynı dosyadan
  okur; rün çiftine özel kod yoktur.
- Tarif yazımı `donör<grade>:<yetenek>`, örneğin `ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]}]}`.
  Kanonik metin seçimi saklar. Kilitli yetenek seçilirse `locked_on_donor` hatası ve açılacağı grade gösterilir.
- **Seçili Ateş izi ve Lav havuzu** olayın olduğu yerde zemin alanı açar. Alan tikinde yerel hasar ve alanın alt
  aşıları içerideki düşmanlara çalışır. Ölümcül donmada da alan oluşur. Alan bütçeyi, nesil sınırını ve kule başına
  alan sınırını korur. M09 giriş / çıkış taşıyıcıları tikte tekrar çalışmaz.
- **Kayıt v5:** düğüm `pick` taşıyabilir. v1–v4 kayıtları seçimsiz (legacy) olarak yüklenir.
- **Seçim penceresi** (`ui/graft_picker.gd`, mevcut Penpot parçaları) iki yoldan açılır: rünü yuvaya sürükleyip
  bırakmak ya da envanterdeki rüne tıklamak. Pencerede:
  - açık yetenekler seçilebilir; kilitliler gri ve "G{g} seviyesinde açılır" notuyla gösterilir;
  - her satırda bu yuvadaki katkı, tetik cümlesi, ücret ve ICD / mini notu yazar;
  - geri dönecek rünler onaydan önce listelenir;
  - Enter onaylar, Esc iptal eder.

## 2. Legacy kuralı (Claude)

Codex sürümünde seçimsiz çağrı hâlâ seçimsiz düğüm üretebiliyordu. Seçilen dalın içindeki eski seçimsiz alt düğümler
de yeni ağaca taşınıyordu. Kapatıldı (`scripts/rune_store.gd` `pick_split`):

- **Her yeni aşı `pick` taşır.** Seçim penceresi olmayan çağıranlar (botlar, geliştirici oturumları, testler)
  donörün en yüksek açık yeteneğini alır. Oyuncu her zaman pencereden seçer.
- Seçilen dalın içindeki **her seçimsiz düğüm, alt ağacıyla envantere döner**; seçilmeyen yetenek dallarıyla aynı
  kural. Geri dönen rün düz rün olur. Tekrar aşılanırsa yine seçim ister ve kendi eski alt düğümleri de döner.
- **Kapasite ve atomiklik:** geri dönecek rünlerin hepsi, donörün boşalttığı yuva dahil, envantere sığmazsa işlem
  tamamen reddedilir. Envanter ve craft masası değişmeden kalır (testli).
- Eski kulelerdeki seçimsiz düğümler oldukları yerde bugünkü gibi çalışır. Eski 2185 tarifin derleme çıktısı birebir
  aynı.

Testler (`tests/test_crafting_v3_legacy.gd`, 18 kontrol):

- eski donör seçimle aşılanabiliyor;
- yalnız seçilen dal taşınıyor ve içindeki eski düğüm geri dönüyor;
- geri dönen rün kendi alt ağacını koruyor;
- yeni aşıya seçimsiz düğüm girmiyor;
- yeniden aşılamada da aynı kural işliyor;
- seçimsiz çağrı seçimli düğüm üretiyor (Buz G4 → `ice_shards`);
- seçili donör eski donörden az işlem aktarıyor;
- yer yokken red atomik.

Codex'in UI / kayıt testleri (28) ve envanterdeki rün sayımının korunduğunu gösteren testi de geçiyor.

## 3. Donma → Ateş izi → Chill: gerçek savaş

Ölçüm aracı `tools/crafting_v3_example.gd`. Koşullar:

- büyük dünya, gerçek dalga ve gerçek spawner;
- tek kule, 3× hız, 60 simülasyon saniyesi;
- elle yığın enjekte edilmedi.

"Alan-Chill" sayımı yalnız alanın içindeki Chill düğümünün kendi uid'sini (`r.freeze0.fire_trail0.ice2.slow`)
sayar; kulenin kendi Chill'i sayılmaz.

| Tarif | Dalga | Saldırı | Donma | Donmada açılan ateş alanı | Alan teslimi | Alan-Chill ile yavaşlayan düşman | Alandaki düşman-karelerinin alan-Chill'li oranı | Alanda can kaybeden düşman | Gerçek ateş hasarı |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **Yeni** `ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]}]}` | 6 | 50 | 7 | **7** | 15 | **13** | 189 / 230 (%82) | 9 | 3,1 |
| | 12 | 17 | 4 | **4** | 14 | **12** | 136 / 248 (%55) | 5 | 3,0 |
| Eski `ice4{freeze:[fire3]}` | 6 | 49 | 8 | 0 | 0 | 0 | – | 0 | 22,7 |
| | 12 | 17 | 3 | 0 | 3 | 0 | – | 3 | 29,9 |
| Eski, iç içe `ice4{freeze:[fire3{fire_trail:[ice2]}]}` | 6 | 49 | 6 | 0 | 0 | 0 | – | 0 | 16,2 |
| | 12 | 17 | 3 | 0 | 4 | 0 | – | 4 | 29,1 |

Sonuç:

- **Zincir gerçek olaylarla çalışıyor:** her donmada donan düşmanın yerinde ateş alanı açılıyor, alana giren
  düşmanlar yanıyor ve alanın Chill'iyle yavaşlıyor.
- Eski sistemde donmada **hiç alan açılmıyor**. İz yalnız yanan düşman yürürken düşüyor; donmuş düşman yürümüyor.
- **Bedeli:** seçili Ateş izi donörün vuruş ve yanma hasarını taşımadığı için ateş hasarı 22,7–29,9'dan ~3'e düşüyor.
  İz alanının kendi hasarı G3'te 0,67 / sn ve yarıçapı 0,35 (tek hücre).
- Gerçek zamanlı kare akışı nedeniyle aynı tarifin iki koşusu arasında ±1–2 donma oynuyor (örneğin 7 / 9).

## 4. Güç ve maliyet: yeni seçimli aşı ile eski aşı

Ölçüm `tools/crafting_v3_compare.py`, ham veri `compare.json`. Koşullar:

- Python referans simülasyonu, ölmeyen referans dalga (HP 1e6), 14 sn, tek kule;
- 4 host yuvası (`fire3:fire_hit`, `ice4:freeze`, `light3:light_beam`, `poison3:poison_tick`);
- 13 donör rünü × G1–G5 = **260 karşılaştırma**, hata 0.

| Donör | Eski +DPS (ort.) | En iyi seçim +DPS | En iyi / eski | Ortalama seçim / eski | Açık yetenek (G5) |
|---|---:|---:|---:|---:|---:|
| fire | 6,83 | 4,18 | %61 | %36 | 3 |
| ice | 4,84 | 4,71 | %97 | %31 | 5 |
| electric | 10,62 | 5,43 | %51 | %33 | 3 |
| poison | 5,01 | 5,01 | %100 | %76 | 4 |
| water | 5,19 | 4,64 | %89 | %34 | 4 |
| stone | 12,61 | 7,56 | %60 | %30 | 4 |
| light | 7,60 | 4,75 | %63 | %32 | 4 |
| blood | 5,18 | 5,17 | %100 | %86 | 3 |
| meteor | 16,32 | 9,77 | %60 | %32 | 4 |
| volcano | 11,70 | 12,37 | %106 | %59 | 4 |
| golem | 7,01 | 7,41 | %106 | %70 | 3 |
| hive | 2,74 | 2,74 | %100 | %100 | 3 |
| mana | 3,85 | 3,85 | %100 | %53 | 3 |

**Maliyet**

- **Tek donörde maliyet aynı.** Ücret ağaçtaki düğüm sayısına bağlı ve rün değeri aynı; 260 / 260 durumda eski ve
  seçili tarifin toplamı eşit.
- **İç içe donörde seçim maliyeti düşürür,** çünkü seçilmeyen dal envantere döner, kaybolmaz:

  | Tarif | Toplam / ücret | Gerçek DPS |
  |---|---|---|
  | Eski `light3{light_beam:[fire3{fire_hit:[poison2],burn:[ice2]}]}` | 660 / 80 mana | 33,4 |
  | Seçili `…[fire3:burn{burn:[ice2]}]` | 536 / 46 mana (Zehir G2 envantere döner) | 17,4 |
  | Eski `…[ice4{ice_hit:[fire2],freeze:[electric2]}]` | 890 / 80 mana | 35,3 |
  | Seçili `…[ice4:freeze{freeze:[electric2]}]` | 766 / 46 mana (Ateş G2 envantere döner) | 12,9 |

**Güç**

- **Aynı ücrete aşı başına daha az güç.** Tüm durumların ortalamasında eski aşı +7,65 DPS, en iyi seçim +5,97 (%78),
  ortalama seçim +3,50 (%46).
- Çok yetenekli donörlerde (Elektrik, Taş, Meteor, Ateş, Işık) seçim eskinin yaklaşık yarısı ile üçte ikisi arasında.
- Tek baskın yeteneği olan donörlerde (Zehir, Kan, Kovan, Mana, Buz-hasar) fark yok ya da çok küçük.
- **Eskiyi geçen 36 / 260 durum:**
  - (a) Seçili Volkan "Geniş patlama" ve Golem "Yer sarsıntısı" mini çağrıya kendi ekini (çoklu lav, sarsıntı)
    taşıyor; eski aşıda mini 1 lav ve sarsıntısızdı (karar 16). +%6.
  - (b) Yalnız hasar seçildiğinde referans dalgada yavaşlatma olmadığı için düşmanlar menzile daha erken giriyor.
    Bu bir aktarım bonusu değil, referans ölçümün etkisi.
- Kontrolde de aynı tablo: seçim tek bir kontrolü aktarır. Örnek, Işık G3 host + Buz G5 donör:

  | | Donma | Yavaşlatma |
  |---|---:|---:|
  | Eski | 14 | 20 |
  | Seçili Buz patlaması | 10 | 0 |
  | Seçili Chill | 0 | 18 |

## 5. Testler ve kabul

| Kontrol | Sonuç |
|---|---|
| `bash tests/run.sh` | **3385 / 3385** |
| `bash tests/python/run.sh` | 202 / 202 mekanik; crafting 12, v3 10, M09 13; monotonluk 403 ekleme, 0 düşüş; eşlik legacy **2185 / 2185**, seçili **171 / 171**, alan **29 / 29** |
| `bash tests/rendered.sh` (5 çözünürlük) | Claude ayrıca raporlar (TODO AC9) |

## 6. Açık kararlar

1. **Seçili mini çağrıların ekleri.** Geniş patlama çoklu lav, Yer sarsıntısı sarsıntı, Kuluçka yavru ve Odak hedef
   ile geliyor. Bu, karar 16'nın "aşılanmış mini 1 lav, sarsıntısız" kuralından ayrılıyor; tasarım tablosu böyle
   istiyordu. Volkan ve Golem'de seçim eskiden %6 güçlü. Onay mı, yoksa mini kuralına mı uysun?
2. **Seçili Ateş izi alanı zayıf hasarlı.** G3'te 0,67 / sn ve tek hücre. Asıl değeri içine aşılananları
   (Chill vb.) taşımak. Sayı değişikliği yapılmadı.
3. **Aşı ücreti eski "bütün donör" gücüne göre.** Seçimle aşı başına güç düşüyor (ortalama %46, en iyi seçimde %78);
   ücret aynı kaldı. Ücret yeniden fiyatlanacaksa önce bot ölçümü (persona botları artık seçimli aşı yapıyor).
4. **Botların varsayılan seçimi** "en yüksek açık yetenek". Daha akıllı bir bot seçim politikası ölçüm
   aşamasında ele alınabilir.
