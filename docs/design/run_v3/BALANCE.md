# Koşu v3 — denge ve sayılar (Claude, 7 Aralık 2026)
> **SUPERSEDED IN PART — 9–14 Ara.** 13 Ara denge düzeltmesi (taban can ×3, bütçeler, dalga ödülü 14) `SEALS_V2.md` §2; 14 Ara İnanç ağacı bedelleri (TREE.md). **9–10 Ara:** Kademe/dalga/ekonomi sayıları: oyun testi kararı + 10 Ara düzeltmesi (`DECISIONS.md`, koşu v3 denge bölümleri). Güncel değerler `data/run_v3.json` içindedir (tier.hp_growth 1.35, tier.count_growth 1.1, wave.hp_growth_in_map 1.14, economy.kill_mana 5, wave_clear 45 + 10 × dalga); bu dosyadaki tablolar güncellendi ama gelecekte elle kopyalanmayıp JSON'a işaret edilir. Boss haritası 2 kamplıdır (ön kamp + kale; `data/run_v3.json` run.maps[].camps).
> Current rule: numbers live in `data/run_v3.json`. This file is kept as history; do not implement from superseded tables.

Ana plan: `docs/design/RUN_V3_MASTER_PLAN.md`.

**Kullanıcının kuralı (K32, K36):** sayılar uzun testlerle değil, mantıkla ayarlanır; kullanıcı oynayarak test eder.
Bu yüzden her sayı tek bir veri anahtarındadır (§9) ve gerekçesi yanında yazılıdır.

**Hedef:**
- İnanç Ağacı güç verdiği için düşmanlar ve dalgalar bugünden zordur. Koşu erken bitebilir.
- Ağaç hızlı ilerletir: her koşu, kaybedilse bile, 1–3 düğüm aldırır.

---

## 1. Referans gerçekler (veriden)

| Değer | Bugün | Kaynak |
|---|---|---|
| Kule menzili | 4 karo | `rune_mechanics_v1.json reference.tower_range_tiles` |
| Düşman taban hızı | 1 karo/sn | `reference.wave.speed_tiles_s` |
| Dalga canı tabanı | 22,4 × 1,09 (ilk dalga), dalga başına ×1,1761 | `waves.hp_base / hp_growth / initial_hp_mult` |
| G1 rün | 40 mana (çağırma 60) | `economy.rune_buy_g1_mana` |
| Birleştirme ücreti | 10 × (hedef derece − 1) | `economy.combine` |
| Aşı ücreti | 20 × 1,3^(N−2) | `economy.graft_fee` |
| Kule (gövde) | 7 taş × 0,85, her alımda ×1,18 | `camps_v2.json economy` |
| Öldürme manası | 6 | `economy.mana_per_kill` |
| Dalga temizleme | 50 + 5 × dalga + 100 (katlanmış geri sayım geliri) | `economy.wave_clear_mana` |
| Başlangıç | 120 mana, 24 taş | `camps_v2.json economy` |

---

## 2. Koşu ve harita sayıları

- **Koşu:** 6 harita.

| Biyom | Harita 1 | Harita 2 |
|---|---|---|
| B1 | normal | boss |
| B2 | normal | boss |
| B3 | normal | boss |

- **Normal harita:** 2 kamp, 5 dalga. Sıra: A · B · A+B · A★ · B★ (★ = kampın şampiyonu).
- **Boss haritası:** 2 kamp (ön kamp + kale), 6 dalga. Sıra: A · K · A+K · A★ · K · K★ (savaş beyi). Kamp listesi: `data/run_v3.json` run.maps[].camps.
- Toplam 33 dalga, hedef ≈ 35–45 dk.
- **Kale:** 20 can; her harita başında tam yenilenir. Kale canı koşu boyu taşınmaz; her harita kendi sınavıdır.

---

## 3. Düşmanlar

### 3.1 Türler
Oranlar `normal` türe göredir. Can mutlak değil: dalga canı × tür oranı.

| Tür | Can | Hız | Zırh | Taş | İnanç | Tanıtım sırası | En erken biyom | Not |
|---|---|---|---|---|---|---|---|---|
| normal | 1,0 | 1,0 | 0,10 | 1 | 1 | 0 (hep bilinir) | B1 | — |
| hızlı | 0,6 | 1,4 | 0,0 | 1 | 1 | 1 | B1 | Can 0,55 → 0,6: tek vuruşta ölmesin, hız hissi kalsın |
| ağır | 2,6 | 0,84 | 0,25 | 3 | 2 | 2 | B1 | — |
| kalkanlı | 1,2 + kalkan 1,2 | 0,88 | 0,15 | 2 | 2 | 3 | B1 | — |
| büyücü | 1,1 | 0,95 | 0,05 | 2 | 2 | 4 | B1 boss | — |
| şifacı (support) | 1,1 | 0,9 | 0,05 | 2 | 2 | 5 | B2 | — |
| bölünen | 1,6 (→ çamurcuklar) | 0,9 | 0,05 | 2 | 2 | 6 | B2 | Çamurcuklar 0 taş, 0,5 İnanç |
| yağcı | 0,9 | 1,15 | 0,05 | 1 | 2 | 7 | B2 | — |
| armadillo | 1,8 | 0,85 | 0,30 | 2 | 2 | 8 | B2 boss | — |
| kavalcı | 1,3 | 0,9 | 0,10 | 2 | 3 | 9 | B3 | Kule aurası etkili, geç gelir |
| portal | 1,2 | 0,95 | 0,05 | 2 | 3 | 10 | B3 | — |
| nekromant | 1,4 (+ iskelet) | 0,8 | 0,10 | 3 | 3 | 11 | B3 | İskelet 0 taş, 0,5 İnanç |
| saatçi | 1,5 | 0,8 | 0,15 | 3 | 3 | 12 | B3 boss | Kule nabzı en geç gelir |

### 3.2 Elit ve şampiyon
- **Elit** (yeni etiket): herhangi bir tür × 3 can, × 1,1 boy, taş × 3, İnanç 4.
  - Kademe ≥ 3 haritalarda dalga başına en çok 1, kademe ≥ 5'te 2.
- **Şampiyonlar** (can = dalga canı × oran):

| Şampiyon | Kamp | Can | Eşlik | Kaçış tabanı |
|---|---|---|---|---|
| hafif | karakol | × 6 | — | 2 |
| normal | kamp | × 9 | — | 3 |
| eskortlu | kasaba | × 10 | + 2 ağır | 4 |
| savaş beyi | kale (boss) | × 16 | + 2 elit | 5 |

**Kaçış hasarı** = `ceil(taban × kalan can oranı)`. %10 canla kaçan savaş beyi 1 hasar verir, tam canla 5.

### 3.3 Kademe ölçeği
Kademe = biyom tabanı (B1: 1, B2: 3, B3: 5) + harita içi (+0 normal, +1 boss) + Mühür artısı (+0 / +1 / +2)
+ koşu başı kademe seçimi (0…N).

| Eksen | Kademe başına | Gerekçe |
|---|---|---|
| Can | `data/run_v3.json` tier.hp_growth = 1.35 | Eski ×1,40 ölçeği (harita ×2, 15 dalga ≈ ×10) 9–10 Ara oyun testiyle değiştirildi; tek kaynak JSON |
| Zırh | + 0,02 (tavan 0,5) | Zırh kıran build'lere yer açar |
| Hız | Değişmez | Okunurluk: hızlı tür hep aynı hızda görünür |
| Düşman sayısı | `data/run_v3.json` tier.count_growth = 1.1 | Kalabalık yavaş artar; zorluğu daha çok can taşır (eski ×1,06 değiştirildi) |

Harita içi can büyümesi dalga başına: `data/run_v3.json` wave.hp_growth_in_map = 1.16 (13 Ara, SEALS_V2 §2; önce 1,14, ilk taslak ×1,10).

---

## 4. Dalga bütçeleri (kademe 1)

Sayılar `normal` eşdeğeridir; yönetmen bütçeyi profil ağırlıklarıyla türlere böler (ağır = 2,6, hızlı = 0,6…).

| Harita | W1 | W2 | W3 | W4 | W5 | W6 |
|---|---|---|---|---|---|---|
| Normal | 14 (A) | 16 (B) | 26 (A+B) | 20 + A★ | 24 + B★ | — |
| Boss | 18 (A) | 22 (K) | 30 (A+K) | 24 + A★ | 28 (K) | 26 + savaş beyi★ |

Bütçeler ve sıra: `data/run_v3.json` wave.budgets / wave.schedule (9–10 Ara güncellemesi; yukarıdaki eski taslak bütçeler değiştirildi).

**Kalabalık (K42, "düşman sayısı çok az"):** bütçeler ilk taslağa göre × 1,6. Düşman başına can × 0,8
(`wave.enemy_hp_scale`). Net tehdit × 1,28: hem daha kalabalık hem daha zor (K36). Kalabalığın işlemci maliyeti
`tools/army_cpu_lanes.gd` ile bir kez ölçülür.

**Açılış:** her normal haritanın W1–W2'si tohumlu şablondan gelir: sürü / hızlı / ağır / karışık.
- Yalnız bilinen türler kullanılır.
- Yeni hesabın ilk koşusu hep "karışık-yumuşak" şablonla açar: yalnız normal ve hızlı.

**Tanıtım dalgası:** o haritada yeni bir tür tanıtılıyorsa W2'de 1 tane gelir; o dalganın kalan bütçesi % 70.

**Çift dalga:** iki dalga birlikte; mana, taş ve İnanç ödülü + % 25. Boss haritasının W6'sında kapalı.

---

## 5. Ekonomi (K13, K18, K25)

### 5.1 Kurallar
- Harita bitince yalnız **mana ve taş** taşınır. Kuleler, gövdeler, rünler, aşılar ve cephanelik silinir.
- Eserler koşu boyu kalır.
- Kule fiyat sayacı her haritada sıfırlanır.

### 5.2 Gelir
| Kaynak | Değer (kademe 1) | Kademe ölçeği | Gerekçe |
|---|---|---|---|
| Koşu başı | 150 mana, 20 taş | — | İlk haritada 2 kule + 2 G1 rün + 1 birleştirme |
| Öldürme | `data/run_v3.json` economy.kill_mana = 5 mana + tür taşı | Mana × (1 + 0,15 × (k − 1)) | Daha zor içerik daha çok öder (PoE kuralı); eski 6 mana değiştirildi |
| Dalga temizleme | `data/run_v3.json` economy.wave_clear = 45 + 10 × (haritadaki dalga no) | Aynı ölçek | Katlanmış geri sayım geliri kalkar; tek, okunur sayı (eski 60 + 12 değiştirildi) |
| Şampiyon | Para: karakol 40 + 4, kamp 60 + 6, kasaba 80 + 8, savaş beyi 120 + 14; ayrıca 3'ten 1 eser | Para aynı ölçekle | K18, K25: mana ve taş birlikte |
| **Harita sonu söküm** | Kulelere ödenen mana ve taşın % 60'ı geri döner | — | "Yalnız mana ve taş taşınır" kuralının doğal sonucu. Soğuk başlangıcı önler; tarif taşımaz |
| Harita zafer bonusu | 80 mana + 8 taş | Aynı ölçek | Yeniden kuruluma pay |

Kesilen gelirler:
- Erken çağrı.
- Pasif mana.
- Keşif ödülleri.
- Yapılar.

### 5.3 Giderler
| Kalem | Değer | Değişiklik |
|---|---|---|
| G1 rün | 40 mana (çağırma 60) | Aynı |
| Birleştirme | 10 × (hedef − 1) | Aynı |
| Aşı | 20 × 1,3^(N−2) | Aynı |
| Kule (gövde) | 6 taş, harita içinde her alımda × 1,18 | Taban 6; harita başında sıfır |
| Kule satışı | Ödenenin % 60'ı | % 50 → % 60, harita sonu sökümüyle aynı |

**Çarşı satır fiyatları** (§ ana plan 6):
- Gövde: 1,0 × gövde fiyatı.
- Küçük paket: 10 taş. Büyük: 16. Mega: 26.
- Kale onarımı ve takas satırları: **9 Ara'da kaldırıldı** (MERCHANTS_V4; kale onarımı katalogda yok, rahip ayrı v4 mesleğidir). Eski satırlar silindi.

**Gezgin tüccar:**
- "Ticarete aç": ortak 6 taş, nadir 10, destansı 16.
- "Bir kez al": çarşı fiyatı × 1,25.

### 5.4 Ölçek kontrolü (kademe 1, B1-H1, akıl yürütme)
- **Öldürme:**
  - Dalga bütçeleri 13 + 14 + 24 + 16 + 18 = 85 normal eşdeğeri ≈ 72 düşman + 2 şampiyon.
  - Öldürme manası kalabalık yüzünden 8 → 6 (`economy.kill_mana`): 72 × 6 = 430.
  - Taş: ≈ 85; kalabalık için taş ağırlıkları yarıya iner (normal 1, hızlı 0,5 → yuvarlanarak).
- **Dalga temizleme:** 72 + 84 + 96 + 108 + 120 = 480 mana.
- **Şampiyonlar:** karakol + kamp = 100 mana + 10 taş.
- **Toplam:** ≈ 1010 mana, 95 taş. Başlangıç 150 + 20 ile oyuncunun haritadaki bütçesi ≈ 1160 mana, 115 taş.
  - 6 kule ≈ 6 + 7 + 8 + 10 + 12 + 14 = 57 taş.
  - Rünlerin G2–G3'e ve 2–3 aşıya yetmesi ≈ 900 mana.
- **Harita sonu:** harcanan ≈ 950 mana + 57 taş. Söküm % 60 ≈ 570 + 34, artı bonus 80 + 8, artı artan para.
  - B1-H2'ye ≈ 700 mana, 50 taş ile girilir: 4 kule + G2–G3 rünler hemen kurulur.
  - Boss haritası W1'i (can × 1,40 × kademe) bununla karşılanır.
- **Ağaçtan gelen başlangıç manası ve taşı** (§ 7) ilk haritayı rahatlatır. İlk dalgayı boşaltmaz: ilk dalgalar kademeyle
  birlikte büyür.

---

## 6. Lanetler (K26)

**Kaynaklar:**
1. Olay sonuçları: kartta görünür.
2. Paketlerde şans: büyük ve mega paketlerde % 20 olasılıkla gösterilen kartlardan biri **lanetli** gelir. Daha güçlü
   bir eşya (bir derece yukarı ya da bir nadirlik yukarı) + bir lanet; almak oyuncunun seçimi.

**Süre:** 2 harita.

| Lanet | Etki |
|---|---|
| Açgözlülük | Çarşı ve tüccar fiyatı × 1,2 |
| Ağır büyü | Aşı ücreti × 1,25 |
| Kırılgan taht | Kale 20 → 16 can |
| Kuru pınar | Dalga temizleme manası × 0,8 |
| Aç taç | Şampiyon parası × 0,5 |
| İnce stok | Çarşı satırı − 2 (geçici) |
| Gece körlüğü | Kule menzili − 0,5 |
| Kanlı yol | Şampiyon kaçış tabanı + 1 |

Envanter yuvası kilitleyen lanet kalkar (K37).

---

## 7. İnanç

**Kazanç:**
- Düşman İnancı (§ 3.1) × kademe çarpanı (1 + 0,25 × (k − 1)) × Mühür çarpanı.
- Yeni rekor dalga + % 20. Kaybedilen koşu kazandığını korur.
- Ölçek (kademe 1):
  - B1-H1'de ölen yeni oyuncu ≈ 60–80 İnanç.
  - B1'i bitiren ≈ 200.
  - Tam koşu ≈ 550. Kademe 3 başlangıçla ≈ 1000.

**İnanç seviyesi:** eşik(n) = 100 × n + 10 × n × (n − 1). Toplam İnanç; seviyeler 100, 220, 360, 520, 700, 900…

| Durum | Seviye |
|---|---|
| İlk koşu | 0–1 |
| 5. koşu | ≈ 5 |
| 15. koşu | ≈ 12 |

Her seviye 1 mekanik hakkı verir. İki koşu arasında en çok 1 yeni mekanik açılır.

**Düğüm bedelleri:**

| Düğüm | Bedel |
|---|---|
| Küçük, dereceli (K43) | Derece başına 30 / 45 / 60 / 80 / 100 (5 derece = 315; 14 Ara, önce 25…65) |
| Önemli | 400 (14 Ara, önce 150) |
| Anahtar | 1200 (14 Ara, kullanıcı: "çok daha pahalı olmalı"; önce 250) |
| Mekanik | 300 + 1 hak |

Ağacın tamamı ≈ 26.000 İnanç, ≈ 40–50 koşu. Bir build'in ana kolu ≈ 1700 İnanç, ≈ 4–6 koşu. İlk dereceler
ucuz olduğu için her koşu 2–5 derece aldırır. "Ağaçla hızlı
ilerleme" (K36) bu ikinci sayıdır.

---

## 8. Kademe açılımı ve Mühür ödülleri
- **Koşu başı kademe:** 0'dan başlar. B1 boss'unu başlangıç kademesi N ile geçmek N + 1'i açar. En çok 10.
- **Mühür:** her değiştirici + % 15–40 ödül (İnanç, mana, taş, eser nadirlik şansı). Kademe artısı + 1 = + % 30,
  + 2 = + % 70. Bir seçenek her zaman değiştiricisiz.

---

## 9. Tek dosyada ayar anahtarları
Kullanıcı test ederken yalnız bu anahtarlar değişir. Hepsi `data/run_v3.json` içinde:

| Anahtar | Ne yapar |
|---|---|
| `tier.hp_growth` (1,40) | Kademe başına düşman canı |
| `tier.armor_add` (0,02) | Kademe başına zırh |
| `tier.count_growth` (1,06) | Kademe başına düşman sayısı |
| `tier.money_growth` (0,18) | Kademe başına mana ölçeği |
| `wave.hp_growth_in_map` (1,16) | Harita içinde dalga başına can |
| `wave.budgets.normal` / `wave.budgets.boss` | Dalga bütçeleri |
| `wave.enemy_hp_scale` (2,4; 13 Ara SEALS_V2 §2) | Düşman başına can ölçeği |
| `economy.start` | Koşu başı mana ve taş |
| `economy.kill_mana` | Öldürme manası |
| `economy.wave_clear` | Dalga temizleme (taban, dalga başı) |
| `economy.salvage` (0,60) | Harita sonu söküm oranı |
| `economy.map_bonus` | Harita zafer bonusu |
| `economy.tower` | Gövde taban fiyatı ve büyümesi |
| `champions.*` | Can oranı, eşlik, kaçış tabanı, para ödülü |
| `faith.*` | Ağırlıklar, kademe çarpanı, seviye eşiği, düğüm bedelleri |
| `curses.pack_chance` (0,20) | Pakette lanetli kart olasılığı |
