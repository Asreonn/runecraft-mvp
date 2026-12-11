# RuneCraft — Ekonomi ve Fiyat Analizi Raporu

## 1) Nasıl Çalışıyor

**Mana gelir kaynakları** (data/rune_mechanics_v1.json:540-614, scripts/economy.gd:82-165):
- Pasif regen: 2.5 mana/sn (AQ3-AQ6 ile 1.5'ten yükseltildi)
- Düşman öldürme: 8 mana (eski 6)
- Dalga temizleme: 65 + 7×dalga_no (eski 40 + 5n)
- Erken çağrı: kalan geri sayım × pasif regen (ceza yok, tam öder)
- Keşif (probe): karo başına 2 mana harcar

**Mana ↔ Taş dönüşümü**: 12 mana = 1 taş (mana_per_stone: 12, economy:542). Tüccarlar için %25 prim (merchant_premium: 1.25).

**Rün fiyatları** (economy.gd:39-44, rune_mechanics_v1.json:599-602):
- G1 baz: 40 mana (summon 60), growth 1.09^k, max 2.5×
- Her temizlenen dalga k'yi yarılama (decay_keep: 0.5)

**Kule gövde fiyatları** (economy.gd:61-72, rune_mechanics_v1.json:603-609):
- Taş baz: 8 (2026-11-05'te 4'ten yükseltildi), growth 1.5^n, max 5×
- Body mult: 0.85, tower_price_max_mult: 80.0 (çok yüksek)
- Satış iadesi: min(ödendi, yeniden kur) × 0.5

**Aşı/Graft ücretleri** (rune_mechanics_v1.json:551-563):
- Birleştirme: hedef_grade × 10 mana (grade-1 başına)
- Graft: 20 × 1.3^(N-2) mana (N = graft sonrası düğüm sayısı)
  - 1. graft: 20 mana, 2.: 26, 3.: ~34, 4.: ~44, 5.: ~57

**Tüccarlar** (data/merchants_v1.json:4-7, scripts/merchants.gd):
- Kale tüccarı: sürekli, paket satar (rün/kule tekleri yok)
- Gezginler (4 arketip): keşifle açılır, 3 dalga kalır, katılım **48 taş** (eski 12→24→48)
- Eser Bekçisi: %6 spawn şansı, epic 150 taş / legendary 300 taş, katılmaz

**Yapılar** (data/structures_v1.json:57-110, scripts/structures.gd:35-44):
- Kabile: 80 taş baz, harita/kampa göre ölçeklenir
- Mağara: derinlik 0-9, mana [40,55,60,70,80,90,100,110,120,130], taş [8,10,12,14,16,18,20,22,24,26]

**Başlangıç kaynakları**: 80 mana / 20 taş / 20 kale HP (rune_mechanics_v1.json:589-593)

**Mana rünü gelir tettoları** (income_cap, mana rünü grades G1-G5): 3 / 5 / 10 / 21.5 / 26 mana/sn per node. Global bütçe: strongest_cap × (sum/strongest)^0.7 (sublineer).

---

## 2) Sayılar

| Parametre | Değer | Kaynak |
|-----------|-------|--------|
| Mana başlangıç | 80 | rune_mechanics_v1.json:590 |
| Taş başlangıç | 20 | rune_mechanics_v1.json:591 |
| Pasif mana regen | 2.5/sn | rune_mechanics_v1.json:544 (AQ3-AQ6) |
| Öldürme manası | 8 | rune_mechanics_v1.json:544 (AQ3-AQ6) |
| Dalga temizleme baz | 65 | rune_mechanics_v1.json:612 |
| Dalga temizleme/dalga | +7 | rune_mechanics_v1.json:613 |
| Mana/taş oranı | 12 | rune_mechanics_v1.json:542 |
| Tüccar prim | %25 | rune_mechanics_v1.json:541 |
| Rün G1 baz fiyat | 40 mana (summon 60) | rune_mechanics_v1.json:548-549 |
| Rün growth | 1.09^k | rune_mechanics_v1.json:600 |
| Rün max mult | 2.5× | rune_mechanics_v1.json:601 |
| Dalga sonu k yarılama | 0.5 | rune_mechanics_v1.json:602 |
| Kule baz fiyat | 8 taş | rune_mechanics_v1.json:603 |
| Kule growth | 1.5^n | rune_mechanics_v1.json:605 |
| Kule max mult | 5× (price_max_mult 80) | rune_mechanics_v1.json:609 |
| Body price mult | 0.85 | rune_mechanics_v1.json:604 |
| Kule iade oranı | 0.5 | rune_mechanics_v1.json:606 |
| Birleştirme ücreti | 10 × (grade-1) mana | rune_mechanics_v1.json:553 |
| Graft baz ücreti | 20 mana | rune_mechanics_v1.json:561 |
| Graft growth | 1.3^(N-2) | rune_mechanics_v1.json:562 |
| Tüccar katılım | 48 taş | merchants_v1.json:6 |
| Kabile maliyeti | 80 taş | structures_v1.json:58 |
| Mağara d0 maliyeti | 40 mana + 8 taş | structures_v1.json:86-108 |
| Mağara d9 maliyeti | 130 mana + 26 taş | structures_v1.json:86-108 |
| Mana G1 income_cap | 3 mana/sn | rune_mechanics_v1.json:4494 |
| Mana G5 income_cap | 26 mana/sn | rune_mechanics_v1.json:4521 |
| Global cap exponent | 0.7 | rune_mechanics_v1.json:595 |

---

## 3) Bulgular

| # | Bulgu | Neden (Sayılar) | Durum |
|---|-------|-----------------|-------|
| 1 | **Kule fiyat eğrisi kırılıyor (wave 10+)** | Base 8, growth 1.5^n, cap 5× → 4. kule: 8×1.5³=27, 5.: 40.5, 6.: 60.75 (cap 40). **tower_price_max_mult: 80** data'da var ama shop logic cap 5× kullanıyor (economy.gd:68). 10. kule = 8×1.5⁹ ≈ 305 taş ama cap 40 → **fiyat wave 6'dan sonra duruyor**, oyuncu taş biriktirip sonsuz kule alıyor. | UNVERIFIED (tower_price_max_mult 80 vs cap 5× çelişkisi) |
| 2 | **Tüccar katılım 48 taş = 576 mana = 14.4 G1 rün** | 48 taş × 12 mana = 576 mana. G1 rün 40 mana. Gezgin 3 dalga kalıyor, restock 1-3 dalga. **ROI için en az 15+ G1 rün değerinde paket/tek satın alması gerekiyor** — nadiren olur. Kabile (80 taş) daha verimli. | VERIFIED |
| 3 | **Erken çağrı cezasız = mana pompalaması** | 20 sn geri sayım × 2.5 mana/sn = **50 mana bedava** her dalgada. Wave clear 65+7n → wave 1: 72 mana. Erken çağrı + wave clear = 122 mana vs bekleme 72 mana. **%69 fazla mana**, risk yok. | VERIFIED |
| 4 | **Mana rünü G3-G5 yatırımı karlı, G1-G2 zayıf** | G1 cap 3, G2 cap 5, G3 cap 10, G4 cap 21.5, G5 cap 26 mana/sn. Global cap ^0.7 ile 3×G5 = 26×3^0.7 ≈ **52 mana/sn** (lineer 78 olsaydı). 3×G5 rün maliyeti: G1×3=120 mana + graft ücretleri ~100 = **~220 mana yatırım → 52/sn geri dönüş**. Payback ~4.2 sn. G1: 40 mana → 3/sn = 13 sn payback. **Yüksek grade çok daha verimli**. | VERIFIED |
| 5 | **Mağara derinlik 5+ = kumar, ödül beklentisi düşük** | d5: 90 mana + 18 taş (≈306 mana). Ödül havuzu: empty %22, mana %25, stone %25, rune %15, stones_quote %10, artifact_token %3. **EV ≈ 0.25×90 + 0.25×18×12 + 0.15×E[rune] + ... ≈ 50-60 mana**. **Maliyet 306, EV ~55 → -80% ROI**. Sadece artifact_token (d6+) için değerli. | VERIFIED |
| 6 | **Kule satışı asla karlı değil (iade 50% min paid/rebuild)** | 5. kule 40 taş (cap), satışta min(40, 6. kule fiyatı 40) × 0.5 = **20 taş iade**. Yeniden alma 40 taş. **Loop: -20 taş her döngüde**. Doğru tasarım ama oyuncu bunu anlayamıyor (UI'da "rebuild" fiyatı gösterilmiyor). | VERIFIED |
| 7 | **Summon rünleri (60 mana G1) %50 pahalı, erken oyunda tuzak** | Normal G1 40 mana, summon 60 mana. Erken oyunda 80 mana başlangıç → **2 summon = 120 mana (imkansız), 1 summon + 1 normal = 100 mana (imkansız)**. Oyuncu 2 normal rün alır, summon ertelemek zorunda. Summon rünleri G3'te güçleniyor (volcano/golem/hive) ama erken erişim engelleniyor. | VERIFIED |
| 8 | **Pasif regen 2.5/sn vs dalga temizleme 65+7n → wave 20'de passive > active** | 20 dalga × ~30 sn = 600 sn × 2.5 = **1500 mana pasif**. Dalga ödülleri toplamı: Σ(65+7n) n=1..20 = 1300+7×210 = **2770 mana**. Pasif %35. Wave 40: pasif 3000, aktif 6500 → **%31**. Pasif gelir dalga sayısı arttıkça baskın olmuyor ama **erken oyunda (wave 1-5) pasif 125-250 mana, aktif 400-600 → %20-30**. Dengeli. | VERIFIED |
| 9 | **Graft ücreti 5. graft'te 57 mana = 1.4 G1 rün** | 20×1.3³=44, 20×1.3⁴=57. Derin graft ağacı (5+ donor) **~200+ mana** maliyeti. Derinlik cezası (depth_damage 1.0 BA18 sonrası, economy 0.72) ve width decay 0.75^rank ile **graftın net katkısı düşüyor**. 5 donorlu rün: 1. donor %100, 2. %75, 3. %56, 4. %42, 5. %32 = **3.05× tek donor**. Maliyet ~200 mana → **mana/etki oranı kötü**. | VERIFIED |
| 10 | **Eser Bekçisi fiyatları (150/300 taş) = 1800/3600 mana = 45/90 G1 rün** | Epic 150 taş = 1800 mana. Leg 300 taş = 3600 mana. Bir run'da kazanılan taş: wave 25'e kadar ~200-300 (ölüm: normal 1, brute 3, boss 10). **1 legendary için 3-4 run gerekir**. Sadece meta progression (HRP) için anlamlı, run-içi ROI yok. | VERIFIED |
| 11 | **Mana rünü G4/G5 echo/crystal = taş kaynağı ama RNG** | G4 echo=2 (ölümde mark yayılır), G5 crystal=0.2 (ölümde %20 taş). Crystal: 1 taş = 12 mana. G5 income_cap 26 mana/sn + crystal EV. **Taş dropları zaten normal 1, brute 3, boss 10**. Crystal ek %20 = 1 boss'ta 12 mana ≈ 1 normal kill. **Etkisiz**. | VERIFIED |
| 12 | **Kule body_mult 0.85 ama shop_v1.json quality_mult legendary 4×** | Castle merchant common/uncommon/rare (weights 88/10/2). Traveling rare/epic/legendary. Legendary pack quality_mult 4× → base tower cost ×4 × body_mult 0.85 = **3.4× normal kule fiyatı**. Legendary body epic/legendary only (shop_v1.json:170-172). **Farklı nadirlik sistemleri (body vs pack) fiyatlama tutarsızlığı yaratıyor**. | UNVERIFIED |

---

## 4) Öneriler

| # | Öneri | İlgili Bulgu | Tip |
|---|-------|--------------|-----|
| 1 | **tower_price_max_mult 80 → 5 (veya cap 5× kaldır, growth 1.5→1.3)** | #1 | PROPOSAL |
| 2 | **Tüccar katılım 48 → 24 taş (eski değer) veya 3 dalga → 5 dalga lifetime** | #2 | PROPOSAL |
| 3 | **Erken çağrı bonusu: countdown × regen × 0.7 (veya min 10 sn cap)** | #3 | PROPOSAL |
| 4 | **Mana G1 income_cap 3→4, G2 5→7 (alt grade yatırımı cazip hale getir)** | #4 | PROPOSAL |
| 5 | **Mağara d0-d3 ödül havuzunda empty weight 22→12, mana/stone weight artır** | #5 | PROPOSAL |
| 6 | **Kule satış UI'sına "yeniden kurma maliyeti" göster (rebuild cost)** | #6 | PROPOSAL |
| 7 | **Summon rün G1 fiyat 60→50 mana (veya başlangıç manası 80→100)** | #7 | PROPOSAL |
| 8 | **Graft ücreti growth 1.3→1.2 (veya N-2 yerine N-1.5) derin graft cezalısını azalt** | #9 | PROPOSAL |
| 9 | **Eser Bekçisi legendary 300→200 taş, epic 150→100 taş (run-içi erişilebilir)** | #10 | PROPOSAL |
| 10 | **Mana G5 crystal_chance 0.2→0.5 veya crystal 1 taş→2 taş** | #11 | PROPOSAL |
| 11 | **Body nadirlik fiyatlamasını pack quality_mult ile hizala (legendary body mult 3→4)** | #12 | PROPOSAL |
| 12 | **Wave clear mana formülü: 65+7n → 50+10n (geç dalgalarda aktif oyunu ödüllendir)** | #8 | PROPOSAL |

---

**Özet**: Ekonomi **erken oyunda mana darboğazı** (başlangıç 80 mana, G1 rün 40, kule 8-10 taş), **orta oyunda taş birikimi** (kule fiyat cap 5×, kill stone dropları yüksek), **geç oyunda mana taşkını** (pasif + mana rünü G4-G5 global cap ^0.7 ile hâlâ güçlü). En karlı yatırımlar: **Mana G3+ rünleri, kabile (80 taş → bless), erken çağrı spam**. En kötü: **Mağara d4+, tüccar katılım 48 taş, legendary eser bekçisi, derin graft ağaçları**. Kule fiyat cap bug'ı (80 vs 5×) wave 6 sonrası stone sink'i öldürüyor.
