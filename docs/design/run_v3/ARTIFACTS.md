# Koşu v3 — eserler, sıfırdan (Claude, 7 Aralık 2026)
> **SUPERSEDED IN PART — 9 Ara.** Kaynaklar: eser bekçisi tüccarı kaldırıldı (MERCHANTS_V4). Gösterim: eserler sol panel altında değil, **sağ panelde** (`DECISIONS.md`, koşu v3 eser bölümü). Katalog içeriği tarih olarak kalır; gösterim/kaynak satırlarından uygulama yapılmaz.

Ana plan: `docs/design/RUN_V3_MASTER_PLAN.md`.

**Kullanıcı (K8, K30):** "Eserler yeni oynanış döngüsüne göre tamamen baştan yapılacak; her eser gerçekten
işlevsel; %5 tüccar indirimi çöp; tik hızın artar, alanların büyür, sekmelerin artar, zehir arkada iz bırakır gibi."

## İlkeler

1. **Her eser build kararıdır.** Ya bir kuralı değiştirir ya da bir eksende hissedilen büyüklükte (≥ × 1,25) sayı
   verir.
2. **Bir eksen = bir aile grubu.** Eksenler ağaçla aynıdır (`TREE.md`): tik, alan, kontrol, iletkenlik, sekme,
   çağırma. Bunlara kule mimarisi / konum, aşı ve az sayıda büyük ekonomi eseri eklenir.
3. **Kaynaklar (koşu içi):**
   - Kamp şampiyonu: 3'ten 1 (K18).
   - Olaylar.
   - Eser bekçisi tüccarı.

   Kartlar hep açık gelir.
4. **Yuvalar:** 8 yuva baştan açık. Dolunca yeni eser bir yuvadakinin yerine geçer ya da geçilir.
5. **Gösterim:** eserler sol panelin altında iki grupta durur: **Başlangıç** (Neow eseri) ve **Koşu**. Kartta isim,
   tek cümlelik etki ve sayılar görünür.
6. **Kod:** etkiler genel kancalardan geçer (stat çarpanları, durum kuralları, olay tetikleri). Rüne özgü kod yazılmaz;
   Python referansına da girer.
7. **Eski eserler:** eski 68 eser `run_v3` koşularında havuzda yer almaz; eski kayıtlar için veri dosyası kalır. Yeni
   katalog `data/artifacts_v3.json`.

Nadirlik ağırlıkları:
- Şampiyon: karakol (O 70 / N 27 / D 3), kamp (60 / 33 / 7), kasaba (45 / 40 / 15), savaş beyi (0 / 45 / 40 / E 15).
- Mühür ödülü nadirliği bir basamak kaydırabilir.

Kısaltmalar: O = ortak, N = nadir, D = destansı, E = efsane.

---

## Koşu eserleri (45)

### Tik (6)
| # | Ad | N. | Etki |
|---|---|---|---|
| 1 | Hızlı Tik | N | Bütün tikler × 1,5 sık işler (süre aynı, toplam hasar × 1,5) |
| 2 | Derin Yara | O | Yanma, zehir ve kanamanın en çok yığını + 2 |
| 3 | Salgın Öğretisi | D | Tik durumu olan düşman ölünce bütün yığınları en yakın 2 düşmana geçer |
| 4 | Zehir İzi | N | Zehirli düşman 2 sn boyunca arkasında 0,6 karoluk zehir izi bırakır; iz aşısız zehir uygular |
| 5 | Ortak Yığınlar | E | Yanma, zehir, soğuk, yük ve kanama, hasar ve eşik hesabında hedefteki bütün yığınları birlikte sayar |
| 6 | Kan Ayı | O | Kanayan düşman × 1,25 tik hasarı alır |

### Alan (6)
| # | Ad | N. | Etki |
|---|---|---|---|
| 7 | Geniş Halkalar | N | Bütün zemin alanları ve patlama yarıçapları × 1,4 |
| 8 | Kalıcı İz | O | Bütün zemin alanları × 1,6 süre |
| 9 | Büyüyen Alan | D | Zemin alanları yaşadıkları her saniye % 15 büyür (en çok × 1,6 yarıçap) |
| 10 | Kül Mirası | D | Yanmayla ölen düşman 3 sn kül alanı bırakır (yanma dps × 0,5); her düşmana ilk ateş isabeti × 1,5 |
| 11 | Ölüm Bahçesi | E | Tik durumuyla ölen düşman 2 sn, 0,6 karoluk alan bırakır; alan o durumu yeniden uygular |
| 12 | Kızgın Toprak | N | Zemin alanının üstündeki düşman bütün isabetlerden × 1,2 alır |

### Kontrol (5)
| # | Ad | N. | Etki |
|---|---|---|---|
| 13 | Uzun Nefes | O | Süreli durumlar (yavaşlatma, donma, sersemletme, kamaşma, ıslaklık) × 1,5 sürer |
| 14 | Derin Kış | E | Soğuk uygulamaları × 2 yığın ekler |
| 15 | Zehirli Kış | E | Her yeni zehir yığını 1 soğuk ekler; zehir + 2 yığın taşır, donma eşikleri + 1 |
| 16 | Kırılgan Buz | N | Donmuş düşman ilk isabetten × 2 alır ve donma biter |
| 17 | Kör Nişan | O | Kamaşmış düşman × 1,25 hasar alır |

### İletkenlik (4)
| # | Ad | N. | Etki |
|---|---|---|---|
| 18 | Topraklama | N | Islak düşmana elektrik isabeti × 1,5; sekme ıslak hedefleri önceler |
| 19 | Sel Yatağı | O | Islaklık süresi × 2 |
| 20 | Buharlaşma | D | Islak düşmana ateş isabeti ıslaklığı tüketir: 1 karo alana × 1 isabet hasarı + 1 yanma yığını |
| 21 | Fırtına Bulutu | N | Rüzgârın topladığı düşmanlar 2 sn iletken sayılır (ıslak gibi) |

### Sekme ve delme (5)
| # | Ad | N. | Etki |
|---|---|---|---|
| 22 | Sekme Ustası | N | Bütün zincir ve sekmeler + 2 |
| 23 | Fırtına Ağı | D | + 4 sekme; ikinciden sonraki her sekmede güç % 15 daha düşer |
| 24 | Delici Işık | O | Işın ve delme + 1 hedef |
| 25 | Son Kıvılcım | D | Bir durumun son yığını bitince o durumu uygulayan kule hemen saldırır (düşman ve durum başına bir kez) |
| 26 | Yankılanan Ark | N | Son sekme vurduğu düşmandan ilk hedefe geri seker |

### Çağırma (5)
| # | Ad | N. | Etki |
|---|---|---|---|
| 27 | Parçalı Lejyon | E | Çağrılar 3'lü gruplar hâlinde gelir; her biri × 0,85 boy, × 0,67 hasar |
| 28 | Gök Taşı Yağmuru | N | Meteor periyodu × 0,75 |
| 29 | Kaynayan Lav | N | Lav birikintisi × 1,5 süre, volkan + 1 sıçrama |
| 30 | Taş Dev | O | Golem canı × 1,5, darbe × 1,25 |
| 31 | Ana Arı | N | Kovan + 2 böcek |

### Fiziksel ve zırh (3)
| # | Ad | N. | Etki |
|---|---|---|---|
| 32 | Kaya Kıran | O | Zırh aşındırma × 1,5 |
| 33 | Çıplak Hedef | N | Zırhı 0'a inen düşman × 1,25 alır |
| 34 | Ağır Çekiç | D | Kuşatma gövdeli kulelerin her 3. saldırısı 1 karo alanı 0,5 sn sersemletir |

### Kule mimarisi ve konum (7)
| # | Ad | N. | Etki |
|---|---|---|---|
| 35 | Ortak Hedef | N | 2 sn içinde başka bir kulenin vurduğu hedefe × 1,25 |
| 36 | Karma Savunma | N | 3 karo içinde farklı gövdeli bir kule varsa rün gücü × 1,15 |
| 37 | Yalnız Kuleler | D | Bütün kuleler birbirinden ≥ 5 karo uzaksa × 1,35; değilse × 0,9 |
| 38 | Alan Üssü | N | 3 karo içinde başka kule varsa alan yarıçapı × 1,3 |
| 39 | Yol Kesici | N | Menzili yolun iki kesitine değen kule ikinci kesitte × 1,4 vurur |
| 40 | Yüksek Burç | O | Yükseltideki kuleler + % 20 hasar ve + % 10 kritik şansı |
| 41 | Rıhtım Ustası | O | Su üstündeki kulelerin ıslatması × 2 süre ve kuleler + % 10 hasar |

### Aşı (3)
| # | Ad | N. | Etki |
|---|---|---|---|
| 42 | Yankı Tohumu | D | Her kulenin her 3. aşı tetiklemesi bir kez tekrarlanır |
| 43 | Element Antlaşması | D | Aşılı kulede her farklı ek aile + % 8 hasar (en çok + % 40) |
| 44 | Usta Aşıcı | O | Aşı ve birleştirme ücretleri − % 30 |

### Büyük ekonomi (1)
| # | Ad | N. | Etki |
|---|---|---|---|
| 45 | Savaş Ganimeti | D | Şampiyon para ödülü × 2 |

Bilinçli olarak yok:
- Küçük indirimler.
- Yuva ve cephanelik eserleri (yuvalar açık).
- Pasif mana eserleri (pasif mana yok).
- Hedefleme ince ayarları (oyuncu görmüyor).

Eski eserlerin işe yarayan fikirleri yukarıya taşındı: L01–L05, E01, E02, E05, R02, R04, R07, N25, XUF10, XUP10, XUE10,
XUT02/04/15/20/23. Küçük aile ayarları ağaca geçti (`TREE.md`). "Alanı bir karo ileri kopyala / yankıla" fikri (R03, E03) kullanıcının notuyla
(K28) bilerek çıkarıldı.

---

## Başlangıç eserleri (Neow, 16)

**Kurallar:**
- Koşu başında 3 teklif çıkar. Biri ağaçta en çok İnanç yatırılmış eksene uyar.
- 1 ücretsiz yenileme hakkı var; ağaçla + 1.
- Yüksek başlangıç kademesi teklifleri bir nadirlik yukarı kaydırır.
- Bir başlangıç eseriyle başlangıç kademesi N'de B1 boss'u geçilirse, o eser sonraki koşularda serbest seçilebilir
  (ustalık).

| # | Ad | Eksen | Etki |
|---|---|---|---|
| S1 | Alevli Zincir | Tik + Sekme | Sekme isabetleri 1 yanma yığını uygular |
| S2 | Islak Toprak | İletkenlik | Yolun ilk 8 karosu kalıcı ıslak alandır |
| S3 | Erken Usta | Genel | Her haritada ilk kurulan kulenin gövdesi ve rünü G2 başlar |
| S4 | Üç Kule Yemini | Kule | En çok 3 saldırgan kule; her biri × 1,8 hasar |
| S5 | Kalabalık Ordu | Kule | Kule fiyat büyümesi × 1,18 → × 1,08; kuleler × 0,85 hasar |
| S6 | Buz Kalbi | Kontrol | Donma eşiği − 2; soğuk yığınları × 2 sürer |
| S7 | Zehir Ustası | Tik | Zehir en çok yığın + 4; zehir tiki × 0,8 |
| S8 | Fırtına Tohumu | Sekme | Elektrik + 3 sekme; sekme başına güç kaybı × 1,2 |
| S9 | Meteorcu | Çağırma | Her harita bir G2 meteor rünüyle başlar; meteor periyodu × 0,8 |
| S10 | Kan Yemini | Genel | Kale 12 can; bütün hasar × 1,3 |
| S11 | Tüccar Dostu | Ekonomi | Çarşı 12 satırla başlar; ilk 3 "ticarete aç" ücretsiz |
| S12 | Kristal Kalp | Ekonomi | Her haritada bir ek mana kristali öğesi |
| S13 | Yükseklerin Efendisi | Konum | Her haritada + 2 yükselti hücresi; yükseltide + 2 menzil |
| S14 | Destek Çemberi | Destek | Destek gövdeleri taş tutmaz; en çok 2 destek kulesi |
| S15 | Kül Ayini | Tik | Yanmayla ölen düşman + 2 mana |
| S16 | Derin Kök | Aşı | Bu koşu aşı derinliği tavanın + 1 üstüne çıkar |

---

## Uygulama notları

- **Veri şeması** (`data/artifacts_v3.json`): `id`, `rarity`, `axis`, `start` (bool), `params`, `hooks` (stat
  çarpanı / durum kuralı / tetik).
- **Metinler:** `scripts/locale/{tr,en}.json`, `{param}` yer tutucularıyla.
- **İkonlar:** eser ikon hattı (2D Factory); her eksen kendi renk tonunda.
- **Python:** her eser `rules/python/` içinde aynı kancayla; eşlik testleri eser başına en az bir senaryo.
- **Testler:**
  - Her eser için "etki uygulandı" Godot testi.
  - 8 yuva açık.
  - Değiştirme akışı.
  - Ustalık kilidi.
  - Teklifte build'e uyum garantisi.
