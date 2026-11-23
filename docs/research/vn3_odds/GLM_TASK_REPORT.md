# VN3-3a Raporu — kalite roll referansı + Monte Carlo olasılık/ekonomi aracı

Görev: `TASK.md` (RuneCraft, opencode GLM 5.3, 2026-11-18). Tüm iş bu klasördeki
`repo/` kopyası içinde yapıldı; `/tmp` kullanılmadı; Godot çalıştırılmadı.

## 1. Ne yapıldı — dosya envanteri

| Dosya | İçerik |
|---|---|
| `repo/data/quality_v1.json` (108 satır) | Tüccar spec'inin (§2–§6) tüm sayıları veri olarak: üç kind taban ağırlığı, arka plan bias tablosu, level eğimi 0.08, paket kalitesi `q` + fiyat çarpanları, 8 paket formatı (N, K, fiyat çarpanı, asgari seviye), seviye başına format frekans tablosu (her satır 100), birim fiyatlar (rün 60 / gövde 100 / eser 240), gövde rarity ve grade fiyat çarpanları, gövde assortment (çeşni) modifikatörü 1.20, kumarbaz tablosu (N başına boş şansı 30/34/38/42%, tek zar 45/75 + %45, 0.85 risk indirimi), G5 kuralları (L5 + biome≥3, teklif başına %0.5 kap), kumarbaz grade kapıları (G5 yok; G4 için L≥4 + biome≥2), seviye başına stok tablosu (tekli/paket slotu). `"provisional": true` işaretli; formüller de string olarak içine yazıldı (Godot portu için sözleşme). |
| `repo/rules/python/quality.py` (426 satır) | Referans uygulama (Godot portu buna karşı denetlenecek): `weights()`, `probs()` (normalize + G5 kapı/kap + fazlalığı G1–G4'e oranlı dağıtma), `roll_quality()` (boş eligible → `None`, asla rank yükseltme yok), `pack_format()`, `price_single/price_pack/price_pack_gambler()` (tek `ceil`), `gambler_single_die()`, `open_pack()` (kumarbazda önce boş çekilişi; `[]` = tamamen boş, iade yok; `None` = format sunulamaz; paket içi `item_id+grade` tekrarı yok), `open_single_die()`, `item_price()/pick_best_k()/pack_keep_value()`. Saf stdlib; her çekiliş çağıranın `random.Random(seed)`'inden; çekiliş sırası sabit (determinizm sözleşmesi). |
| `repo/tools/vn3/odds_mc.py` (917 satır) | `python3 tools/vn3/odds_mc.py --samples 100000 --seed 1 --out repo/docs/research/vn3_odds/REPORT.md` (+ yanına `.json`; `--unlock-legendary` bayrağı). Kesin olasılık tabloları + MC doğrulaması, G5 denetimi, format frekansları, fiyat tabloları, normal paket EV/taş (2 bağlam × 8 format × 5 kalite × rün/gövde + arka plan taraması), kumarbaz (7 format × 2 bağlam, boş oranı, jackpot G3/G4 ve Epic/Legendary gövde oranı, taş başına kayıp) ve tek zar. Placeholder havuz: 4 açık rün + `tower_bodies_v2.json` gövdeleri (Legendary gövde kilitli). Bütçe haritası rapor içinde ve `--help`'de belgeli. |
| `repo/tests/python/test_vn3_odds.py` (453 satır) | 33 unittest: seviye tablosu satırları 100; `5→2` yalnız L5'te %2 ve MC ile; `2→1` her seviyede; ağırlıklar level/arka plan/kalite ile beklenen yönde (E[rank] monotoni; `pack_rarity` kaliteden bağımsız q=1); formül elle transkripsiyonla doğrulandı; G5 dışarıda tam 0, içeride ≤ %0.5 (kap aktif vaka dahil); kumarbazda G5 asla + G4 kapısı; boş kumar paketi 0 ürün; tek zar boş 0 ürün; paket içi tekrar yok; kilitli Legendary gövde pakete sızmıyor; havuz N'i dolduramayınca `None`; aynı seed → birebir aynı sonuç; bağımsızlık (Common G5 ve Legendary G1 ikisi de MC'te gözlemlendi + kesin marjinal); spec fiyat örnekleri (66/132/264/490/980/57/113/60/100/375/561) ve fiyat doğrulamaları. |
| `repo/docs/research/vn3_odds/REPORT.md` + `.json` | Kabul koşusu çıktısı (seed 1, Legendary kilitli). |
| `repo/docs/research/vn3_odds/REPORT_UNLOCKED.md` + `.json` | `--unlock-legendary` karşılaştırma koşusu (seed 2). |

## 2. Kabul çalıştırmaları — tam sonuçlar

- `python3 tests/python/test_vn3_odds.py` (repo/ kökünden): **33 test, 33 OK, 0 fail,
  ~1.4 sn**.
- MC kabul komutu (`work/vn3_odds/` kökünden, görevdeki `--out` yolu aynen):
  `python3 repo/tools/vn3/odds_mc.py --samples 100000 --seed 1 --out repo/docs/research/vn3_odds/REPORT.md`
  → **44–63 sn CPU** (sistem yüküne göre; 2 CPU-dakika bütçesinin çok altında;
  ağır faz `pack_ev` = 160 senaryo × 10 000 açılış). Toplam ~2.7M çekiliş/açılış.
- Determinizm: aynı seed ile tekrar koşu → örneklenen tüm sayılar **birebir aynı**
  (yalnız rapora gömülü duvar-saati süre alanları farklı; testlerde ayrıca
  `test_same_seed_identical_results` var).
- Kesin-yöntem çapaz denetimi: rün 2→1 (L1, common, common) EV/taş — elle
  enumerable hesap **1.1500** vs MC **1.1523** (10 000 açılışta ±0.009 σ) → uyumlu.
- Spec fiyat örnekleri: **11/11 ok** (66, 132, 264, 490, 980, 57, 113, 60, 100, 375, 561).
- İstatistik denetimleri: MC olasılık tabloları 5σ içinde (en kötü z=3.59, grade L4
  uncommon/uncommon G3); format frekansları 5σ içinde; kumar boş oranları tabloyla
  4σ içinde (en kötü z=2.51).

## 3. MC başlık sayıları (seed 1, Legendary gövde kilitli)

- **G5:** izinli tek hücre L5+biome≥3; kesin maks **%0.5000** (kap tam devrede),
  izinli olmayan her yerde kesin **0**; L5+biome3 MC frekansı maks %0.553
  (örnekleme gürültüsü; 15 000 çekiliş/kombinasyon). Kap, bg×quality'nin yüksek
  uçlarında aktif (kapsız %2.2'ye kadar çıkıp %0.5'e kırpılıyor), düşük uçlarda
  kap hiç gerekmeden %0.5 altında.
- **Normal paketler (common kalite, rasyonel en-iyi-K seçimi):** EV/taş bağlam A
  (formatın asgari seviyesi, biome 1) **1.059–1.274**; bağlam B (L5, biome 3)
  **1.055–1.433**. Yani provisional sayılarla normal paketler **oyuncu lehine**
  (spec'in "%60–100 kullanılabilir değer/fiyat" hipotezinin üzerinde).
- **Kalite vergisi:** legendary kalite etiketinde EV/taş **0.399–0.623** —
  fiyat 3.30× büyürken içerik olasılığı çok daha yavaş artıyor; yüksek kalite
  paketi fiyat/performans açısından kesinlikle kötü.
- **Kumarbaz:** boş oranları MC ↔ tablo uyumlu (%30/%34/%38/%42; tek zar %45).
  Rün teklifleri negatif EV (0.69–1.00). **Ancak gövde kumar paketleri oyuncu
  lehine:** tower 2→1 L5+biome3 **EV/taş 1.177** (ev %17.7 kaybediyor), tower
  3→1 1.053, tower 3→2 1.005, rune 2→1 (B) 1.002, tower 2→1 (A) 1.006, tek zar
  gövde (B) 1.105, tek zar gövde (A) 0.997 → spec'in "negatif/denetimli beklenen
  getiri" hedefi provisional sayılarla **ihlal**. Neden: gövde fiyat merdiveni
  (rarity 3.75× + grade 12× kuyruğu) ve en-iyi-K seçimi, 0.85 indirim + %30 boş
  şansından daha çok değer üretiyor. Spec §9.8 zaten canlı ekonomik kesinlik
  iddiasını MC raporuna bağlıyor: boş şansı ya da fiyat çarpanları
  kalibre edilmeli (öneri: gövde paketlerinde boş şansı %42–50'ye çekmek ya da
  assortment 1.20'yi gövde kumarına da uygulamak).
- `--unlock-legendary` (seed 2): Legendary gövde havuza giriyor, Epic/Legendary
  gövde jackpot oranı 2→1'de %14.2 → %15.4, EV 1.177 → 1.178. Davranış beklendiği
  gibi; kilit sızmıyor (testte 2000 pakette tek Legendary gözlem yok).

## 4. Spek/görev metnindeki belirsizlikler ve seçilen okumalar

1. **`weights()` imzasında biome yok** (görev metni 6 argüman veriyor), ama G5
   kuralı biome≥3 gerektiriyor. Çözüm: `biome=1` opsiyonel anahtar sözcüğü
   eklendi (varsayılanı `roll_quality` ile aynı); 6 argümanlı çağrılar
   değişmeden çalışır ve doğru kalır (biome 1'de G5/G4 ağırlıkları gerçekten 0).
   Kapı tek yerde yaşasın diye seçildi; Godot portu da böyle doğrulanmalı.
2. **`price_single(kind, rank_grade, ...)`'de `rank_grade`**: rank (0..4 =
   G−1) olarak okundu — `roll_quality`'nin dönüş değeri; grade = rank+1.
   5 girerse `ValueError` (0..4 dışı).
3. **Eser fiyatı:** spec §4 "eser G'si varsayılmıyor" → eserlerde grade çarpanı
   uygulanmıyor; `price_single("artifact", r)` her r için 240×markup; body_rarity
   yalnız gövdede geçerli.
4. **Kumarbaz kapılarının kapsamı:** görev metni kumarbaz kurallarını "kind ==
   grade" başlığı altında veriyor; spec §6 "Legendary body ... nadiren çıkabilir"
   diyor. Okuma: kumarbaz G5/G4 kapıları yalnız grade çekilişine uygulanır;
   gövde `base_rarity` Legendary'si kilit açıksa kumarbazdan da çıkabilir.
5. **Kumarbaz paket fiyatına kalite çarpanı:** spec "normal formülün 0.85×'i"
   diyor; normal formülde kalite fiyat çarpanı var → dahil edildi (örnekler
   common kalitede: 57/113 ✓).
6. **G5 fazlalık dağıtımı:** kap aşan olasılık 0..3 ranklarına *normalize
   ağırlıklarıyla orantılı* dağıtıldı (görev metni "in proportion to their
   weights"). Yalnız G5 eligible olan dejenere havuzda dağıtılacak yer yok;
   kap uygulanmaz (belgelendi; pratikte oluşmaz).
7. **G5 seviye koşulu:** "level == 5" yerine `level >= 5` (5 üstü seviye
   tanımlı değil; savunmacı okuma).
8. **Format seçimi vs havuz yeterliliği:** `pack_format()` salt seviye
   tablosundan çeker; havuz N adayı dolduramazsa `open_pack` → `None` ("format
   sunulmaz") — görev metninin birebir okuması. Spec §8 "format stok üretimine
   dahil edilmez"i öne sürecek başka bir okuma da mümkün; placeholder havuzlarda
   (≥16 kombinasyon) ikisi de hiç tetiklenmediği için sonuç aynı.
9. **Tekrarsızlık çekimi:** aday `item_id+grade` çakışırsa *tüm aday* yeniden
   çekilir (spec'in "5. aday farklı grade kullanılır ya da format gösterilmez"
   cümlesi). Bu, paket içi dağılımı hafif koşullar (ör. 2. adayın G1 olasılığı
   %89.0 → %86.4); istatistiksel etki ölçüldü ve raporlandı.
10. **Sınıf içinde gövde seçimi:** rolled rarity'ye denk açık gövdeler arasından
    **tekdüze** seçim (spec söylemiyor; en doğal okuma).
11. **EV bağlamı:** görev "for each pack format and quality" diyor ama
    level/arka plan/biome vermiyor. Seçim: bağlam A = formatın asgari seviyesi +
    biome 1, bağlam B = L5 + biome 3, arka plan common, markup 1.00; JSON'da
    ayrıca 2→1 için tüm arka planlar tarandı.
12. **Oyuncu modeli:** paketteki en değerli K adayı tutulur ("item value = its
    single price" gereği). Ortalama seçim EV'yi düşürür → rapor EV/taş
    değerleri **üst sınır**dır.
13. **Görev komut satırı iki kökü karıştırıyor:** script yolu `repo/`'ya göre,
    `--out repo/docs/...` ise `work/vn3_odds/`'a göre. Araç, `--out`'un başındaki
    `repo/` bileşenini script konumundan türetilen repo köküne sabitler; böylece
    komut her cwd'de aynı dosyaya yazar. Kabul koşusu `work/vn3_odds/`'dan
    çalıştırıldı.
14. **Kumar format listesi:** spec §6 tablosunda 2→2 yok → kumar formatları
    2→1, 3→1, 3→2, 4→1, 4→2, 5→1, 5→2; bunlar seviye tablosundan değil açıkça
    simüle edildi (kumarbaz stoku ayrı).
15. **Boş şansı ölçeği:** N'ye göre (2/3/4/5 → %30/%34/%38/%42); tek zar ayrı
    sabit %45 (veri dosyasında `blank_chance` + `single_die`).
16. **Tek zar ücretleri (45/75):** spec'in ilk referans sayıları; 0.85
    formülünden türetilmedi (60×0.75 mantığı belgelenmemiş) → sabit veri olarak
    alındı.
17. **Jackpot ölçütü:** boş çıkmayan alışverişler üzerinden; rün/gövde grade
    G3/G4 (kumarbazda G5 imkânsız) + gövdede ayrıca Epic/Legendary `base_rarity`.
    Görevin "jackpot"u tanımlamaması bu iki sütunla giderildi.
18. **MC bütçe haritası:** `--samples` aşama başına bütçeleri sürer ama nadir
    kuyruklar için istatistik tabanlar koyar (ör. 375 kombinasyon × 1200 çekiliş,
    160 EV senaryosu × 10 000 açılış); "100000 örnek" cümlesi bu haritayla
    karşılandı, haritanın kendisi raporda ve `--help`'de görünür.
19. **Olasılık tablolarının biome'u:** görevin tablo eksenleri biome içermiyor →
    ana tablolar biome=1'de; G5 ayrı bölümde biome 3/4 ile tarandı.
20. **`smallMerchantMarkup`:** spec aralığı 1.00–1.15 veriyor ama değer
    atamıyor → her yerde 1.00 (referans fiyatlar; veri dosyasında aralık saklı).

## 5. Sınırlamalar

- Tüm veri **provisional**: spec'in ilk balans denemesi; gerçek taş geliri ve VN2
  sonuçlarıyla kalibre edilecek (EV/taş > 1 bulgusu tam da bu kalibrasyonun
  girdisi).
- Placeholder havuz (4 rün + 13/14 gövde): oyun içi unlock akışı, stok yenileme,
  katılım bedeli ve Eser Sahafı (kilitli; eser fiyatları yalnız tablolaştırıldı)
  simüle edilmedi.
- MC hata marjları: kalite tabloları ±5σ'ya kadar doğrulandı ama nadir kuyruk
  (G5) hassasiyeti kesin hesaptan gelir; EV/taş ±0.009σ bandında.
- Kumarbaz MC'si common kalitede koştu (tüm kalitelerin fiyatları tabloda);
  arka plan taraması yalnız 2→1'de.
- Godot portu bu Python referansına karşı denetlenecek; `weights`'in `biome`
  anahtarı ve `open_pack`'in çekiliş sırası (boş → rarity → gövde → grade;
    ründe grade → aile) port sözleşmesinin parçasıdır.

DONE
