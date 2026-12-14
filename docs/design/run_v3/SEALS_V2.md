# Mühürler v2 ve denge düzeltmesi (Claude, 13 Aralık 2026)

Kullanıcı (oyun testi, 13 Aralık): "Zorluk artırma seçimleri eğlenceli değil, daha çok risk daha çok ödül istiyorum."
"Kale tüccarı kapalı mühür geldi, en sonunda rün de kule de alamadım, nasıl oynamam gerekiyor." "Oyun çok kolay;
aynı kombo bütün dalgaları zorlanmadan öldürüyor, dalgalar zorlaşmıyor; daha güçlü rünlere ve kademelere ihtiyacım
olmalı."

`data/run_v3.json` tek ayar dosyası olarak kalır (BALANCE.md §9). Bu belge kuralı ve ilk sayıları tanımlar.

## 1. Ölçülen durum (13 Aralık koşusu, tohum 33500, 4 harita, 22 dalga)

| Ölçü | Değer |
|---|---|
| Ölüm anında düşmanın yol ilerlemesi (ortalama) | %6–25 (harita 1: %16–22, harita 2: %7–13, harita 3: %18–25, harita 4: %6–20) |
| Kaçak | 22 dalgada 3 düşman, kale canı hiç 15'in altına inmedi |
| Seçilen mühür | 4 haritada da ikinci (zor) mühür |
| Son harita | "Kapalı Çarşı" geldi: kale tezgâhı ve gezgin tüccar kapalı, oyuncu hiçbir şey alamadı |

Sonuç: savunma dalgaların birkaç kat üstünde. Dalganın ölümleri yolun ilk çeyreğinde bitiyor; oyuncunun
yükseltmeye, birleştirmeye ve yeni rüne ihtiyacı kalmıyor.

**Hedef:** iyi oynayan oyuncuda ortalama ölüm ilerlemesi %45–65, dalga sonu şampiyonlarında %70–85. Yükseltme
yapmayan oyuncu harita 3–4'te kaçak verir ve kale canı düşer. Zor mühür seçen oyuncu her haritada en az bir
"yetişemiyorum" anı yaşar.

## 2. Denge sayıları (ölçülmüş ilk tur)

Ölüm ilerlemesi süreyle, süre de cana göre doğrusal artar. %15'ten %55'e çıkmak için taban can ~3 kat artmalı;
kademe büyümesi aynı kalır (ilk denemede onu da dikleştirmek harita 6'yı imkânsız yaptı: talep/kapasite 18-42).

| Anahtar (`data/run_v3.json`) | Önce | Yeni |
|---|---|---|
| `wave.enemy_hp_scale` | 0,8 | **2,4** |
| `wave.hp_growth_in_map` | 1,14 | **1,16** |
| `wave.budgets.normal` | [14, 16, 26, 20, 24] | **[13, 16, 28, 23, 27]** |
| `wave.budgets.boss` | [18, 22, 30, 24, 28, 26] | **[17, 24, 32, 27, 31, 29]** |
| `tier.money_growth` | 0,15 | **0,18** |
| `economy.wave_clear.per_wave` | 10 | **14** |
| `tier.biome_base`, `tier.hp_growth`, `tier.count_growth` | [1,3,6], 1,35, 1,10 | aynı |

`tools/balance_calc/run_calc.py` (kalabalık ordu: en çok 12 Nöbetçi/Ateş, birleştirme var, aşı yok), talep/kapasite:

| | H1 baş/son | H2 son | H3 son | H4 son | H5 son | H6 baş/son |
|---|---|---|---|---|---|---|
| Önce | 0,31 / 0,29 | 0,52 | 0,36 | 0,61 | 0,82 | 0,69 / 1,66 |
| Yeni | ~0,9 / 0,99 | 1,48 | 1,01 | 2,13 | 2,56 | 1,83 / 4,39 |

Temel ordu harita 2'den sonra yetmez: oyuncu birleştirme, aşı ve daha güçlü rünlerle büyümek zorunda. İyi bir kombo
(oyuncunun 13 Aralık kurulumu) eski oranların ~3-4 katı kapasite veriyordu; yeni sayılarla harita 4'ten sonra zorlanır.
Doğrulama: profil botu ve oyun testi (ölüm ilerlemesi %45-65 hedefi).

## 3. Mühürler v2: üç yol, açık risk, büyük ödül

Her harita sonunda **üç mühür** gelir. Her birinin riski ve ödülü kartın üstünde açıkça yazar:

| Mühür | Kademe | Zorluk | Ödül |
|---|---|---|---|
| **Sakin** | +0 | yok | yok (bir sonraki harita olağan) |
| **Sınama** | +1 | 1 zorluk (hafif ya da orta grup) | mana / taş / inanç **+%50** |
| **Kıyamet** | +2 | 2 zorluk (biri en ağır gruptan) | mana / taş / inanç **+%120** ve o haritada **her şampiyon eser seçiminde +1 kart** |

> **Uygulanan hâl (14 Aralık 2026, Claude).** İlk taslaktaki "bir nadirlik üstü sandık", "seçmeli efsanevi eser" ve
> "+1 eser yuvası" uygulanmadı: eser kuşağı (Craft paneli 8 yuva) taşıyordu ve üç ayrı ödül kartı okunmuyordu. Kıyamet'in
> eşya ödülü tek kural: `seals.paths[doom].relic_choices = 1` → `v3_state().seal_relic_choices` →
> `V3Artifacts.champion_offer_count` bir kart fazla gösterir. Sayılar `data/run_v3.json` `seals.paths`.

- Zorluklar her mühürde tohumla seçilir; aynı mühürde aynı zorluk iki kez çıkmaz.
- Zorluk ağırlık grupları: hafif (Hızlı Sürü, Gece, Arazisiz), orta (Düşman canı +%30, Kalkanlı Muhafız, Kırılgan
  Kale), ağır (Çifte Şampiyon, İki Giriş). Kıyamet'in bir zorluğu ağır gruptan gelir.
- Mühürlerin ödülleri katlanmaz, seçilen mührünki uygulanır; yolun ödül çarpanı zorlukların kendi ödül sayılarının
  yerine geçer.

### "Kapalı Çarşı" kalkar

Tüccarın tamamen kapanması oyuncuyu çıkmaza sokuyor (rün ve kule alınamıyor), bu bir risk değil bir ceza. Yerine
**"Pahalı Çarşı"** (orta grup) gelir: kale tezgâhı ve gezgin tüccar **×1,6 fiyatla** açık. Eski kayıtlardaki
`bazaar_closed` mührü yüklenince `bazaar_expensive` olarak okunur.

### Kart dili

Mühür kartı: adı, kademe artışı, zorluk satırları (her biri tek cümle), altında ödül satırı (altın). Risk ve ödül
aynı kartta, ödül sayıyla: "+%120 mana, taş ve İnanç · eser seçimlerinde +1 kart".

## 4. Uygulama

1. `data/run_v3.json`: yeni sayılar, `seals.paths` (sakin / sınama / kıyamet: tier_add, mod sayısı, ödül çarpanı,
   ödül eşyaları), `modifiers.bazaar_expensive` (`price_mult` 1,6), `bazaar_closed` kaldırılır.
2. `scripts/run_v3.gd` `roll_seals`: üç yol, ağırlık grupları; `seal_reward` yolun ödül çarpanını da verir.
3. Ödül eşyası: Kıyamet'te şampiyon eser seçimine +1 kart (`relic_choices`; uygulandı).
4. `bazaar_closed()` yerine fiyat çarpanı (`economy` / `bazaar_v3` fiyat yolu).
5. Testler: `tests/test_v3_seals.gd` üç yol, ağırlık grupları, ödüller, eski kayıt dönüşümü; denge için bot ölçümü.
