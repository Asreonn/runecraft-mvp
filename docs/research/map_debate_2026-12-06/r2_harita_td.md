<!-- harita_td · openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# RuneCraft Harita ve Koşu Yapısı — Bağımsız Pozisyon (Tur 1)

---

## H1. HARİTA BİRİMİ VE GEOMETRİ

### Küçük Harita Tanımı
**Küçük harita = 1 kamp + 1 giriş + tek yol.**  
Mevcut 64×64 büyük haritada 8–10 kamp, 4 yol var (`camps_v2.json:313-322`, `road_net.gd:168-188`). Bu "4 paralel koşu" hissi yaratıyor. Küçük harita bunu tek bir odaklı deneyime indirger.

| Parametre | Değer | Gerekçe |
|-----------|-------|---------|
| Kamp sayısı | 1 (outpost/town/fortress) | `WAVES_PER_CAMP = 5` (`campaign.gd:4`), 5 dalga = 1 tam kamp döngüsü |
| Giriş sayısı | 1 | Çoklu giriş "hangi yola kurayım" paralizini yaratıyor; tek giriş = tek karar |
| Yol tipi | **Tek yol, 2–3 virajlı** | Konum stratejisi virajlardan (U-dönüş içi kule 2 kesit görür) ve sıra efektlerden (önce ıslat sonra çarp) gelir |
| Harita boyutu | 24×24 karo (48×48 world unit) | Mevcut 64×64'ün ~1/7'si; 5–8 dk'ta bitirilebilir |
| İnşa alanı | Yol etrafında 2–3 karo genişliğinde şerit | Kule pahalı (taban 7, ×1.18 büyüme), az kule kurulduğu için her hücre kritik |

### Kol Birleşimi — "Killbox" Sorunu ve Çözümü
**Kollar kale dibinde BİRLEŞMESİN.** Mevcut `roads_v1` kale ortada, 4 kapıdan gelen yolları kale çevresinde birleştiriyor (`road_net.gd:18-19`, `world_v1.json` compound_radius=5). Bu, oyuncuyu tek bir "killbox" hücresine her şeyi yığmaya iter. Ölçüm kanıtı: `ROADS_V1_REPORT.md` — 246.738 geçerli hücrenin **hiçbiri** iki ana yolu ≥3 karo içinde görmüyor. Sonuç: kuleler yollar arası paylaşım sağlayamıyor, her yol bağımsız bir koşu.

**Öneri:** Kollar **kaleden 12–15 karo uzakta** (yolun %60–70'inde) birleşsin. Birleşme noktası **tek bir hücre değil, 3×3 bir "kavşak plazası"** olsun. Burada:
- 3 inşa hücresi var (tek kule 2 yolu kısmen kapsar)
- Destek kulesi (alan aurası `capacity: 0` = yarıçaptaki tüm saldırganlar, `supporter_bodies_v1.json`: 14 destek gövdesinin 11'i) ikisini de besler
- Ama **kaleye kalan 12 karoda** yollar **tekrar ayrılır** (2 yaklaşım kolu)

Bu geometri:
1. Erken oyun: Tek yol, sıralı etki zinciri (viraj → viraj)
2. Orta oyun: Kavşakta "iki yolu da etkile" pozisyonu değerli
3. Son oyun: Kale yaklaşımında yollar ayrılır → iki ayrı kill zone, oyuncu ikinci kule ZORUNLU

### ASCII Şablonlar

#### Şablon A: "Y" Havzası (Önerilen — Tek yol → kavşak → çift yaklaşım)
```
    GİRİŞ (kuzey)
       │
       ▼
    ╭──╮     ← Viraj 1 (U-dönüş: iç hücre 2 kesit görür)
    │  │
    │  │
    ╰──╯
       │
       ▼
    ┌─────┐    ← KAVŞAK PLAZASI (3×3, 3 inşa hücresi)
    │█ █ █│    ← Destek kulesi ortada → her iki kolu besler
    │ █ █ │    ← Saldırgan kule sol/sağ → sıralı etki (önce yavaşlat)
    │█ █ █│
    └─────┘
     ╱    ╲
    ▼      ▼
  KALE    KALE   ← 2 yaklaşım kolu (kale yarıçapı 5'ten 12 karo önce)
 (sol)   (sağ)   ← Her kol 6–8 karo, ayrı kill zone
```

#### Şablon B: "Denge" (4 Kapı + Barikat — Sadece Mühür Değiştiricisi Olarak)
```
  GİRİŞ1  GİRİŞ2  GİRİŞ3  GİRİŞ4   (köşelerden, kaleden 20 karo uzak)
   │       │       │       │
   ▼       ▼       ▼       ▼
 ┌──┐   ┌──┐   ┌──┐   ┌──┐    ← 4 ayrı outpost kampı, her biri 5 dalga
 │  │   │  │   │  │   │  │
 └──┘   └──┘   └──┘   └──┘
   │       │       │       │
   ▼       ▼       ▼       ▼
   ═════════════════════      ← KALE SURU (yarıçap 8)
   █ █ █ █ █ █ █ █ █ █        ← 4 kapı, her kapıya 1–2 inşa hücresi
   █  KALE  █  █  █  █        ← Barikat mekanizması: 1 dalga = 1 kapıyı kilitle
   █ █ █ █ █ █ █ █ █ █        ← "Hangi cepheyi zayıf bırakıyorum?" kararı
```

**Benim tercihim: Şablon A.** Şablon B hala "4 paralel koşu" hissini korur; barikat yalnızca bir kolu kapatır, diğer 3'ü etkilemez. Şablon A doğal birleşme → ayrılma akışıyla tek bir stratejik odak verir. "Çift giriş" **yalnız bir Mühür değiştiricisi** olsun (kademe + değiştirici + ödül çarpanı), baseline değil.

### "Az ama Verimli" Psikolojisi ve Konum Stratejisi
Kule maliyeti: `tower_cost_base: 7`, `growth: 1.18`, `max_mult: 12.0` (`camps_v2.json:297-308`). 4. kule ≈ 13 taş, 5. kule ≈ 15 taş. Başlangıç 24 taş = **2–3 kule**.

Konum stratejisi **kule sayısından değil, mekaniklerden** doğmalı:

| Mekanik | Konum Kararı | Veri Kaynağı |
|---------|--------------|--------------|
| **Sıralı etki zinciri** | Viraj içi kule: önce Su (ıslat) → sonra Elektrik (wet_conducts ×1.5) | `rune_mechanics_v1.json:161-172` |
| **Viraj çift kesit** | U-dönüş iç hücresi: 2× yol segmenti → 2× vuruş fırsatı | `reference.tower_range_tiles: 4.0`, `reference.wave.speed_tiles_s: 1.0` |
| **Destek alanı** | `capacity: 0` destek kulesi kavşak plazasında → her iki kolu besler | `supporter_bodies_v1.json`: 11/14 `capacity: 0` |
| **Yüksek zemin bonusu** | Plato kenarında +1 menzil → virajı uzaktan kapatma | `DECISIONS.md:9,158` high-ground +1 range |
| **Sis/keşif** | Keşfedilmemiş yol segmentine kule kurulamaz → erken oyun kule yerleşimini kısıtlar | `DECISIONS.md:15` fog of war v1 |

---

## H2. KAMP VE DALGA

### Kamp Saldırı Sırası: **Sıralı, Ama Çakışmalı**
Mevcut `camps_v2.json:323-336` `director.parallel_cap`:
```json
"parallel_cap": [[1,1], [3,2], [9,3]]  // [harita][min/max eşzamanlı kamp]
```
Bu **harita 1'de max 1, harita 2'de max 2–3, harita 3'te max 3** eşzamanlı kamp demek. **Doğru karar.**

**Öneri:** Küçük haritalarda **tek kamp** (outpost/camp/town/fortress). Dalga arası seçim (Mühür/ödül) odaklı olsun. Eşzamanlı kamp **yalnız Mühür değiştiricisi** olarak gelsin (ör. "İki Giriş" Mühürü: +1 kamp, ödül ×1.3).

### Dalga Sayısı ve Bitiş Koşulu
| Harita | Kamp Arketipi | Dalga | Bitiş |
|--------|--------------|-------|-------|
| 1 (Biyom 1) | outpost | 5 | Şampiyen yenilince |
| 2 (Biyom 1) | camp | 5 | Şampiyen yenilince |
| 3 (Biyom 1) | town | 5 | Şampiyen yenilince → Biyom bossu (fortress) |
| 4 (Biyom 2) | camp | 5 | ... |
| 5 (Biyom 2) | town | 5 | ... |
| 6 (Biyom 3) | fortress | 5 | Final boss → Koşu bitirir |

**Toplam: 6 küçük harita × 5 dalga = 30 dalga / koşu.** Hedef süre: 25–35 dk (koalisyon raporu).

### Şampiyon Zamanlaması
- **Outpost (1. harita):** 5. dalgada **light** şampiyon, kale hasarı 4 (bugün 4–10, koalisyon: 1. biyomda taban 3)
- **Camp (2. harita):** 5. dalgada **normal** şampiyon, kale hasarı 6
- **Town (3. harita):** 5. dalgada **escorted** şampiyon (2 brute eşlik), kale hasarı 8
- **Fortress (Biyom bossu):** 5. dalgada **warlord**, kale hasarı 10

**Şampiyon kaçışı kesirli birikimle** (`castle_leak_debt`, `game.gd:121`). %11 canla kaçan şampiyon 0.33 hasar yazar. Bu **tehdit eğrisini uçurumdan eğriye çevirir**.

### Hesap Düzeyinde Düşman Tanıtımı
Mevcut `kind_first_wave` ve `kind_first_biome` (`camps_v2.json:230-243`) zaten bunu yapıyor:
- `mage`: 3. dalgada ilk kez (tek 1 adet)
- `shielded`, `support`: 5. dalgada
- `splitter`, `oiler`, `armadillo`: 9–11. dalgada
- `necromancer`, `clockwright`: 2. biyomda

**Küçük haritalarda bu oturur:** Her harita 5 dalga = 1 kamp döngüsü. 1. haritada sadece `normal` + `fast` (+ 3. dalgada 1 `mage`). 2. haritada `shielded` tanıtımı. 3. haritada `splitter` + `healer` tanıtımı. Oyuncu **her haritada 1–2 yeni mekanik** öğrenir, ezberlemez.

---

## H3. KOŞU İSKELETİ

### StS Düğüm Haritası Mı, Düz Sıra Mı?
**Karma: "Dallanmalı Satır" (Linear with Branches)**

```
HARİTA 1 (Biyom 1)          HARİTA 2 (Biyom 1)          HARİTA 3 (Biyom 1 BOSS)
    │                           │                           │
  [Savaş]                     [Savaş]                     [Savaş+Boss]
    │                           │                           │
  ┌─┴─┐                       ┌─┴─┐                       ┌─┴─┐
  ▼   ▼                       ▼   ▼                       ▼   ▼
[Yapı] [Tüccar]             [Dinlen] [Yapı]             [Eser] [Mühür]
  │     │                       │     │                       │     │
  └─┬─┘                       └─┬─┘                       └─┬─┘
    ▼                           ▼                           ▼
  [Mühür]                     [Mühür]                     [Mühür]
    │                           │                           │
    ▼                           ▼                           ▼
HARİTA 4 (Biyom 2)          HARİTA 5 (Biyom 2)          HARİTA 6 (Biyom 3 FINAL)
```

**Kurallar:**
- Her harita **zorunlu 1 Savaş düğümü** (5 dalga kamp)
- Harita bitiminde **1 Mühür seçimi** (kademe + değiştirici + ödül çarpanı)
- Arada **0–1 seçim düğümü**: Yapı (keşif ödülü), Tüccar (paket), Dinlen (kale HP + mana), Eser (başlangıç eseri)
- **Dallanma yalnız Mühür sonrası**: 2 Mühür sun, birini seç. Diğerini bir daha göremezsin.
- Toplam **6 harita, 5 Mühür seçim noktası**.

### PoE Tarzı Mühür Nereye Girer?
**Harita bitiminde (dalga 5 sonrası), "Seyahat" fazında.** `game.gd:1083-1091` zaten `wave_state = "travel"` yapıyor ve `_next_map` çağırıyor. Bu aşamaya Mühür seçim ekranı eklenir.

Mühür bileşenleri (`data/structures_v1.json` curses + `campaign.gd:26-36` ramp):
| Bileşen | Kaynak | Etki |
|---------|--------|------|
| Kademe | `per_map` ramp | Düşman HP ×2, ×4, ×6... (biyom başına) |
| Değiştirici | `curses` (ör. "Kuru Bahar": mana rejensiz; "Kısa Füze": hızlı düşmanlar) | Stratejiyi zorlar |
| Ödül Çarpanı | `relic_depth` + `threat_class` | Mana/taş/eser ödülü ×1.2–×2.0 |

### Koşu Süresi Hedefleri
| Aşama | Dakika | Not |
|-------|--------|-----|
| Harita 1 (öğretici sonrası) | 5–7 dk | 5 dalga, 1 kamp, basit tanıtımlar |
| Harita 2–3 | 6–8 dk | Yeni düşman tipi, ilk Mühür seçimi |
| Harita 4–5 (Biyom 2) | 7–10 dk | HP ×2, yeni archetype (town/fortress) |
| Harita 6 (Final) | 8–12 dk | HP ×4, warlord boss, 2 Mühür seçeneği |
| **TOPLAM** | **33–47 dk** | Hedef 25–35 dk; hız 3×/5× ile 15–20 dk'ye indirilebilir |

---

## H4. YATIRIM TAŞINMASI

### Seçenekler Karşılaştırması

| | (a) Her Şey Taşınır | (b) Kuleler Sökülür, Envantere Dönüşür | (c) Hiçbir Şey Taşınmaz (Mevcut) | (d) Tek Harita Genişler |
|---|---|---|---|---|
| **Aşılı rünler** | Taşınır | Envantere döner | Silinir | Taşınır |
| **Kule gövdeleri** | Yeni haritada yeniden yerleştir | Cephanelik (`armory`) | Silinir | Yerinde kalır |
| **Mana/Taş/Eser** | Taşınır | Taşınır | Taşınır (mevcut) | Taşınır |
| **Yeniden kurma sıkıcılığı** | **Yüksek** — her haritada 2–3 kule yerleştir | **Orta** — envanterden sürükle-bırak | **Yok** — ama "sıfırdan başlama" hissi | **Düşük** — kuleler yerinde |
| **"Az ama verimli" psikolojisiyle uyum** | Zayıf — kule sayısı büyür, karar erir | **Güçlü** — her haritada "hangi 2 kule?" kararı yeniden | Zayıf — yatırımın silinmesi hırsızlık hissiyatı | Orta — kule sayısı artar, "az" kuralı bozulur |
| **Teknik zorluk** | Save migration, pozisyon doğrulama | Mevcut `armory` sistemiyle uyumlu | **En basit** (zaten var) | Harita büyümesi zaten var (`world_gen.gd:19-22`) |

### Benim Önerim: **(b) Kuleler Sökülür, Envantere/Çephanelik Dönüşür — Ama "Kule Çekirdeği" Korunur**

Mevcut sistemde zaten `armory` var (`game.gd:143`, `shop_v1.json` armory.size=12). `_clear_run()` (`game.gd:2695-2738`) kuleleri `cleanup()` → `queue_free()` → `towers.clear()` ediyor. **Bunu değiştir:** Kule sökülürken:
1. Gövde `armory`'ye döner (mevcut `store.put_armory()`)
2. **Aşılı rün ağacı ayrı bir "Rün Çekirdeği" (Rune Core) objesi olarak `inventory`'ye döner** — bu yeni bir öğe tipi
3. Yeni haritada: `armory`'den gövde çek → hücreye yerleştir → `inventory`'den Rün Çekirdeği sok → anında tam güçlü kule

**Neden bu en iyisi:**
- **"Az ama verimli" psikolojisi korunur:** Her haritada 2–3 kule kararı **yeniden alınır**, ama önceki haritanın "recebi" (aşılı rün) taşınmış olur
- **Sıkıcılık engellenir:** Sürükle-bırak 5 saniye, sıfırdan rün alma/graft yapma 2 dakika
- **Stratejik derinlik:** "Bu haritada Su-Elektrik zinciri gerekiyor, önceki haritada Ateş-Zehir vardı" → rün çekirdeklerini swap etme kararı
- **Teknik olarak güvenli:** Mevcut `armory` + `inventory` sistemleriyle uyumlu, save formatı değişmez (sadece yeni `rune_cores` alanı eklenir)

**Kullanıcının "aşılı rün taşınmasını istemediği" reddi:** Bu **tamamen ayrı bir nesne**. Aşılı rün *kulede* kalmaz; kule söküldüğünde "çekirdek" ayrılır. Oyuncu "rünümü kaybettim" demez, "çekirdeğimi yeni gövdeye taktım" der.

---

## H5. SİS, KEŞİF, YAPILAR, TÜCCARLAR

### Küçük Haritada mı, Haritalar Arası Düğümlere mi?

| Unsur | Yerleşim | Gerekçe |
|-------|----------|---------|
| **Sis + Keşif Işığı** | **Küçük haritada** | `DECISIONS.md:15` — kuleler sadece keşfedilen hücreleri hedefler; küçük haritada keşif 2–3 dk, mekanik olarak anlamlı |
| **Yapılar (rün taşı, sunak, mağara...)** | **Haritalar arası seçim düğümlerine** | Kullanıcı: "yapılar anlaşılır değil, ne seçtiğimi ve ne çıkabileceğini anlamıyorum." Mevcut `structures_v1.json` placement anchor'ları (roadside/junction/branch_end/dead_end) küçük haritada dar alan → dar seçim. Düğümde "3 seçenekten 1" (StS tarzı) netleşir. |
| **Gezgin Tüccarlar** | **Haritalar arası düğümlerde (kalıcı mağaza)** + **Harita içi 1 "Tüccar" düğümü** | Mevcut `AM8` kalıcı kale tüccarı (`merchants_v1.json` archetype + joined). Küçük haritada yol kenarı tüccarı yer açmaz. |

**Yapı Düğümü Tasarımı (Seçim Ekranı):**
```
┌─────────────────────────────────────┐
│  YOLDA BİR YAPI BULDUNUZ            │
├─────────────────────────────────────┤
│  [Sunak]       [Mağara]    [Kervan] │
│  "Rün teklifi" "Derinlik"  "Paket"  │
│  Maliyet: 8💎  Maliyet: 25💙  Bedava  │
│                                     │
│  [Seç]        [Seç]         [Seç]   │
└─────────────────────────────────────┘
```
- Her yapı **tek bir net ödül** verir (rün / mana/taş / paket)
- Maliyet şeffaf (mana taşı / mana / yok)
- "Ne çıkacak?" belirsizliği yok — **açık teklif**

---

## H6. RİSK VE ÖLÇÜM

### Gri Kutu Denemesi Nasıl Yapılır

**Araç:** `tools/sandbox.sh` + `tools/sandbox_map_gen.gd` (yeni) — harita şablonlarını parametreleştirip binlerce seed'de headless koştur.

**Metrikler (her seed için):**

| Metrik | Hedef | Ölçüm Yöntemi |
|--------|-------|---------------|
| **Boşta kule oranı** | < 20% | `damage_ledger.gd`: dalga başına hasar veren kule sayısı / toplam kule |
| **En çok vuran kulenin payı** | < 50% | Aynı ledger: top1_damage / total_damage |
| **Ölüm noktası dağılımı** | Yolun %30–70'si | `enemy.death_cell` → yol yüzdeliği histogramı |
| **"İkinci kuleyi kaldır" testi** | Kale hasarı ≤ 2× | A/B: 2 kule vs 1 kule (aynı rün), kale hasarı farkı |
| **Kule başına DPS verimliliği** | > 150 DPS/taş | Toplam DPS / harcanan taş |
| **Mana/taş dengesizliği** | ±30% | Wave N'de biriken mana/taşa, harcanan mana/taş oranı |

**Test Protokolü:**
1. 50 seed × 3 şablon (A/B/C) × 2 rün başlangıcı (Ateş/Elektrik) = 300 koşu
2. Her koşu 6 harita, 5× hız, headless
3. Çıktı: `tests/artifacts/map_geometry_report.json` — istatistiksel özet + outliers

### "Kesinlikle YAPMAYIN" Listesi (3 Madde)

1. **❌ Kule maliyetini düşürme / başlangıç taşını artırma** — "Az ama verimli" psikolojisinin temelini yıkar. Mevcut `tower_cost_base: 7, growth: 1.18` (`camps_v2.json:300-301`) **dokunulmaz**. Dengesizlikse düşman HP/sayısı ayarlanır.

2. **❌ "Her hücreye inşa" (Kingdom Rush serbest yerleşim)** — `DECISIONS.md:10` "D10 building anywhere" zaten küçük haritada **ölür**. Menzil 4 karo, yol 18–24 karo → serbest yerleşim her zaman tek blob'a yakınsar. **Sabit inşa yuvaları (platformlar)** zorunlu.

3. **❌ 4 paralel yolu "baseline" tutma** — Ölçülen gerçek: düşmanlar yolun **%14–45**'inde ölüyor, kaleye yakın yarı boş; 1 kule %82 hasar yapıyor. 4 yol **sıkıcı** (kullanıcı şikayeti) VE **dengesiz** (telemetri). Ya tek yol (Şablon A), ya da 4 yol **yalnız Mühür değiştiricisi**.

---

## H7. SONUÇ

### Önerdiğim Tek Yapı (1 Paragraf)

**RuneCraft'ta 6 küçük, tek yollu harita (24×24 karo, 5 dalga/kamp) ard arda oynanır; her harita bir kamp (outpost→camp→town→fortress) ve bir Mühür seçimi (kademe+değiştirici+ödül çarpanı) içerir.** Yollar kaleden 12–15 karo uzakta 3×3 bir kavşak plazasında birleşir, sonra kaleye 2 ayrı yaklaşım koluyla gider — bu "killbox"i yok eder ve ikinci kuleyi zorunlu kılar. Harita geçişinde kuleler sökülüp gövdeleri `armory`'ye, aşılı rünler "Rün Çekirdeği" olarak `inventory`'ye döner; yeni haritada 5 saniyede yeniden kurulur. Sis/keşif harita içinde kalır; yapılar ve tüccarlar StS tarzı seçim düğümlerine taşınır (3 net tekliften 1). Koşu 30–35 dakika, 5× hızda 15 dk; başlangıç Neow'esi, hesap düzeyinde düşman tanıtımı, PoE tarzı Mühür zorluk sözleşmesi korunduğu için her koşu farklı hisseder, "AFK izleme" imkansız hale gelir.

### Şema: Koşu Akışı

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           RuneCraft KOŞU İSKELETİ                           │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  KOŞU BAŞI:  [Neow] 3'ten 1 Başlangıç Eseri Seçimi                         │
│       │                                                                    │
│       ▼                                                                    │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │ HARİTA 1 (Biyom 1) — outpost, 5 dalga                               │   │
│  │   Tek yol → U-viraj → Kavşak Plazası → 2 Yaklaşım Kolu → Kale      │   │
│  │   Düşman tanıtımı: normal, fast, (w3: 1× mage)                     │   │
│  │   Şampiyon: Light (4 hasar)                                        │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│       │                                                                    │
│       ▼  [MÜHÜR SEÇİMİ: Kademe 1 + Değiştirici + Ödül ×1.2]               │
│       │     ┌─────────────┐  ┌─────────────┐                              │
│       └────►│  Kuru Bahar │  │  Kısa Füze  │  (Diğerini bir daha görmez) │
│             │ (mana -)    │  │ (hızlı dm)  │                              │
│             └─────────────┘  └─────────────┘                              │
│       │                                                                    │
│       ▼  [SEÇİM DÜĞÜMÜ: Yapı / Tüccar / Dinlen / Eser]                    │
│       │                                                                    │
│       ▼                                                                    │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │ HARİTA 2–3 (Biyom 1) — camp → town → fortress (Boss)               │   │
│  │   Yeni düşman: shielded, support, splitter, healer                 │   │
│  │   Şampiyon: Normal (6) → Escorted+2Brute (8) → Warlord (10)       │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│       │                                                                    │
│       ▼  [MÜHÜR SEÇİMİ ×2]  →  Biyom 2'ye geçiş (HP ×2)                  │
│       │                                                                    │
│       ▼                                                                    │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │ HARİTA 4–5 (Biyom 2) — camp → town                                 │   │
│  │   Yeni düşman: necromancer, clockwright                            │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│       │                                                                    │
│       ▼  [MÜHÜR SEÇİMİ ×2]  →  Biyom 3'e geçiş (HP ×4)                  │
│       │                                                                    │
│       ▼                                                                    │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │ HARİTA 6 (Biyom 3 FINAL) — fortress                                │   │
│  │   2 Mühür seçeneği, Warlord boss, koşu bitirir                     │   │
│  │   Faith (KRP) ödülü → Kalıcı ağaçta harcama                        │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  HARİTA GEÇİŞİ: Kuleler → armory, Aşılı Rünler → Rün Çekirdeği (inv)      │
│  YENİ HARİTA: armory'den gövde çek → yerleştir → çekirdek sok → OYNA      │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```
