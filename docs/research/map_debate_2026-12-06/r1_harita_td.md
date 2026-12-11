<!-- harita_td · openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# RuneCraft Harita ve Koşu Yapısı — Bağımsız Pozisyon (Tur 1)

---

## H1. HARİTA BİRİMİ VE GEOMETRİ

### Küçük Harita Tanımı
**Küçük harita = 1 kamp + 1 giriş + tek yol.**  
Mevcut 64×64 büyük haritada 8–10 kamp, 4 yol var. Bu "4 paralel koşu" hissi yaratıyor. Küçük harita bunu tek bir odaklı deneyime indirger.

| Parametre | Değer | Gerekçe |
|-----------|-------|---------|
| Kamp sayısı | 1 (outpost) | 5 dalga = 1 tam kamp döngüsü (`WAVES_PER_CAMP = 5`, `camps_v2.json`) |
| Giriş sayısı | 1 | Çoklu giriş "hangi yola kurayım" paralizini yaratıyor; tek giriş = tek karar |
| Yol tipi | **Tek yol, 2–3 virajlı** | Konum stratejisi virajlardan (U-dönüş içi kule 2 kesit görür) ve sıra efektlerden (önce ıslat sonra çarp) gelir |
| Harita boyutu | 24×24 karo (48×48 world unit) | Mevcut 64×64'ün 1/7'si; 5–8 dk'ta bitirilebilir |
| İnşa alanı | Yol etrafında 2–3 karo genişliğinde şerit | Kule pahalı (taban 7, ×1.18 büyüme), az kule kurulduğu için her hücre kritik |

### Kol Birleşimi — "Killbox" Sorunu ve Çözümü
**Kollar kale dibinde BİRLEŞMESİN.** Kale çevresinde 4 yol birleşirse (mevcut `roads_v1` gibi), oyuncu tek bir "killbox" hücresine her şeyi yığar. Bu stratejiyi ortadan kaldırır.

**Öneri:** Kollar **kaleden 12–15 karo uzakta** (yolun %60–70'inde) birleşsin. Birleşme noktası **tek bir hücre değil, 3×3 bir "kavşak plazası"** olsun. Burada:
- 3 inşa hücresi var (tek kule 2 yolu kısmen kapsar)
- Destek kulesi (alan aurası `capacity: 0` = tüm saldırganları besler) ikisini de destekler
- Ama **kaleye kalan 12 karoda** yollar **tekrar ayrılır** (2 yaklaşım kolu)

Bu geometri:
1. Erken oyun: Tek yol, sıralı etki zinciri (viraj → viraj)
2. Orta oyun: Kavşakta "iki yolu da etkile" pozisyonu değerli
3. Son oyun: Kale yaklaşımında yollar ayrılır → iki ayrı kill zone, oyuncu ikinci kule ZORUNLU

### ASCII Şablonlar

#### Şablon A: "Y" Havzası (Claude + Codex önerisi)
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

#### Şablon B: "Denge" (4 Kapı + Barikat — Big Pickle önerisi)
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

**Benim tercihim: Şablon A.** Şablon B hala "4 paralel koşu" hissini korur; barikat yalnızca bir kolu kapatır, diğer 3'ü etkilemez. Şablon A doğal birleşme → ayrılma akışıyla tek bir stratejik odak verir.

### "Az ama Verimli" Psikolojisi ve Konum Stratejisi
Kule maliyeti: `tower_cost_base: 7`, `growth: 1.18` (`camps_v2.json`). 4. kule ≈ 13 taş, 5. kule ≈ 15 taş. Başlangıç 24 taş = **2–3 kule**.

Konum stratejisi **kule sayısından değil, mekaniklerden** doğmalı:
| Mekanik | Konum Kararı |
|---------|--------------|
| **Sıralı etki zinciri** | Viraj içi kule: önce Su (ıslat) → sonra Elektrik (wet_conducts ×1.5) |
| **Viraj çift kesit** | U-dönüş iç hücresi: 2× yol segmenti → 2× vuruş fırsatı |
| **Destek alanı** | `capacity: 0` destek kulesi kavşak plazasında → her iki kolu besler |
| **Yüksek zemin bonusu** | Plato kenarında +1 menzil → virajı uzaktan kapatma |
| **Sis/keşif** | Keşfedilmemiş yol segmentine kule kurulamaz → erken oyun kule yerleşimini kısıtlar |

---

## H2. KAMP VE DALGA

### Kamp Saldırı Sırası: **Sıralı, Ama Çakışmalı**
Mevcut `camps_v2.json` `director.parallel_cap`:
```json
"parallel_cap": [[1,1], [3,2], [9,3]]  // [harita][min/max eşzamanlı kamp]
```
Bu **harita 1'de max 1, harita 2'de max 2–3, harita 3'te max 3** eşzamanlı kamp demek. **Doğru karar.**

**Öneri:** Küçük haritalarda **tek kamp** (outpost). Dalga arası seçim (Mühür/ödül) odaklı olsun. Eşzamanlı kamp **yalnız Mühür değiştiricisi** olarak gelsin (ör. "İki Giriş" Mühürü: +1 kamp, ödül ×1.3).

### Dalga Sayısı ve Bitiş Koşulu
| Harita | Kamp | Dalga | Bitiş |
|--------|------|-------|-------|
| 1 (Biyom 1) | 1 outpost | 5 | Şampiyen yenilince |
| 2 (Biyom 1) | 1 camp | 5 | Şampiyen yenilince |
| 3 (Biyom 1) | 1 town | 5 | Şampiyen yenilince → Biyom bossu (fortress) |
| 4 (Biyom 2) | 1 camp | 5 | ... |
| 5 (Biyom 2) | 1 town | 5 | ... |
| 6 (Biyom 3) | 1 fortress | 5 | Final boss → Koşu bitirir |

**Toplam: 6 küçük harita × 5 dalga = 30 dalga / koşu.** Hedef süre: 25–35 dk (koalisyon raporu).

### Şampiyon Zamanlaması
- **Outpost (1. harita):** 5. dalgada **light** şampiyon, kale hasarı 4 (bugün 4–10, koalisyon: 1. biyomda taban 3)
- **Camp (2. harita):** 5. dalgada **normal** şampiyon, kale hasarı 6
- **Town (3. harita):** 5. dalgada **escorted** şampiyon (2 brute eşlik), kale hasarı 8
- **Fortress (Biyom bossu):** 5. dalgada **warlord**, kale hasarı 10

**Şampiyon kaçışı kesirli birikimle** (`castle_leak_debt`, `game.gd:1012`). %11 canla kaçan şampiyon 0.33 hasar yazar. Bu **tehdit eğrisini uçurumdan eğriye çevirir**.

### Hesap Düzeyinde Düşman Tanıtımı
Mevcut `kind_first_wave` ve `kind_first_biome` (`camps_v2.json:230–243`) zaten bunu yapıyor:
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
**Harita bitiminde (dalga 5 sonrası), "Seyahat" fazında.** `game.gd:1083–1091` zaten `wave_state = "travel"` yapıyor ve `_next_map` çağırıyor. Bu aşamaya Mühür seçim ekranı eklenir.

Mühür bileşenleri (`data/structures_v1.json` curses + `campaign.gd:26–36` ramp):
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
| **Aşılı rünler** | Kulede kalır, yeni haritada yeniden yerleştir | Envantere döner (graft ağacı korunur) | **Silinir** (`_clear_run:2724–2730`) | Aynı kulede kalır, yeni kamp/kol açılır |
| **Gövdeler** | Yeni haritada ücretsiz yerleştir | Cephaneliğe (`armory`) döner | **Silinir** (`armory.clear()`) | Aynı gövdelerde kalır |
| **Mana/Taş** | Taşınır | Taşınır | Taşınır (zaten) | Taşınır |
| **Eserler** | Taşınır | Taşınır | Taşınır (zaten) | Taşınır |
| **Yeniden Kurma Sıklığı** | Her haritada **tam yeniden kurma** | Her haritada **yerleştirme** (rün zaten hazır) | Her haritada **baştan** (eskisi yok) | **Yok** (sürekli büyür) |
| **"Az Verimli" Psikolojisi** | ❌ Bozar — güçlü tarif yeni haritada hemen kurulu | ✅ Korur — tarif envanterde, *nerede* kuracağını seçersin | ❌ Yıkar — "eski tarifi geri al" işi | ⚠️ Riskli — erken yatırım son haritada obsolete olabilir |
| **Koalisyon Önerisi (Faz 1)** | ❌ | ✅ **Kabul edildi** | ❌ | ❌ |

### Benim Pozisyonu: **(b) + Hafif (a) Karışımı — "Tarif Taşınır, Yerleşim Seçilir"**

**Mekanik:**
1. Harita bitiminde `_clear_run` **gövdeleri `armory`'ye, aşılı rünleri `inventory`'ye atar** (silmez)
2. `inventory` doluysa (24 yuva), fazlası **geçici "seyahat çantası"**'na (yeni 8 yuva) geçer — kaybolmaz
3. Yeni haritada **hazırlık fazında** (savaş yok, Model A) oyuncu:
   - `armory`den gövde seçer → hücreye ücretsiz yerleştirir
   - `inventory`den rün sokar → anında çalışır
4. **En çok hasar veren 2 gövde** (damage_ledger'den) **hızlı erişim için öne alınır** (HUDda "Son Harita MVP" etiketiyle)

**Neden bu "az verimli" psikolojisiyle uyumlu:**
- Tarif **yeniden inşa edilmez** (mana/taş harcanmaz) — "eski tarifi dükkândan al" derdi biter
- Ama **yerleşim stratejisi yenilenir** — yeni haritanın viraj/kavşak geometrisine göre en iyi hücreyi seçersin
- Gövde nadirliği (`common/uncommon/rare`) korunur — `armory` zaten nadirlik havuzuyla roll atıyor (`packs.gd`)
- **Sıfır maliyetli yeniden kurma** = sıkıcı değil, stratejik

**Risk:** Aynı baskın tarif her haritada kurulduysa 2. biyomun yeni tehditleri (shielded, healer, splitter) cevap veremez.  
**Önlem:** Mühür değiştiricileri ("Koruma": şampiyonların zırhı +50%), düşman profilleri (harita 2'de `shielded` profili zorunlu) bu tarifi zayıflatır.

---

## H5. SİS, KEŞİF, YAPILAR, TÜCCARLAR

### Küçük Haritada mı, Haritalar Arası Düğümlere mi?

| İçerik | Yerleşim | Gerekçe |
|--------|----------|---------|
| **Sis / Keşif Işığı** | **Küçük haritada** | Her harita kendi keşif oyunu: yol + kamp baştan görünür (Faz 2 karar), yapı/tüccar sis altında. Keşif ışığı (sağ tık) yalnız yapı/tüccar bulmak için. |
| **Yapılar** (rün taşı, sunak, mağara, kervan, kabile, gözcü kulesi, demirhane, yankı taşı) | **Küçük haritada** (2–3 adet/harita) | Mevcut `structures_v1.json` 7 yapı türü. Küçük haritada 1–2 yapı = keşif ödülü odaklı. "Ne seçtiğimi ne çıkabileceğini anlamıyorum" şikâyeti için: **Yapı tıklanınca → olası ödüller listesi + olasılık** gösterilsin (Balatro अगली सınav önizlemesi). |
| **Gezgin Tüccarlar** | **Küçük haritada** (1–2 adet) + **Kaleye Katılım** (kalıcı) | Mevcut `merchants_v1.json` `joined` mekanizması zaten var. Küçük haritada gezgin = o harita için özel paket/eser. Kaleye katılan = koşu boyu erişilebilir uzman tüccar. |
| **Mühür Seçimi** | **Haritalar arası (Seyahat fazında)** | Bu tek "meta karar" noktası. Harita içinde Mühür YOK. |

### Yapı Anlaşılırlığı Düzeltmesi (Kullanıcı Şikâyeti)
Mevcut: Yapı tıklayınca sadece isim + açıklama.  
**Öneri:** `structures.gd` `interact` sonrası gösterilen panelde:
```
┌─────────────────────────────┐
│  TERK EDİLMİŞ DEMİRHANE     │
├─────────────────────────────┤
│  🎲 Olası Sonuçlar:         │
│  • 60% → 1 Rün Taşı (G2)    │
│  • 25% → 1 Common Gövde     │
│  • 10% → Lanet: "Kısa Füze" │
│  •  5% → Eser: Demir Hale   │
├─────────────────────────────┤
│  [Keşfet: 1 Keşif Işığı]    │
└─────────────────────────────┘
```
Bu `structures_v1.json` `outcomes` alanından otomatik üretilir. Oyuncu **risk/ödül** görür, tahmin etmez.

---

## H6. RİSK VE ÖLÇÜM

### Gri Kutu Denemesi (Graybox) Nasıl Yapılır

**Araç:** `tools/sandbox.sh` + `tools/map_graybox.gd` (yeni)

**Yöntem:**
1. **Harita şablonu** (Şablon A / B) `data/graybox_maps/` altına JSON olarak kaydedilir (yol hücreleri, kamp hücreleri, inşa alanları, kale)
2. `sandbox.sh` başlatılır: `--map graybox_A --seed 42 --waves 5 --speed 5 --no-economy --invincible-castle`
3. **Bot politikası** (`scripts/dev/profile_bot.gd`): "En iyi DPS hücresine kur, sonra destek, sonra ikinci DPS"
4. **50 run** toplanır, metrikler hesaplanır

### Ölçülecek Metrikler

| Metrik | Hedef | Ölçüm Yöntemi |
|--------|-------|---------------|
| **Boşta kule oranı** (idle tower %) | < 15% | `damage_ledger` dalga başına: hasar veren kule sayısı / toplam kule sayısı |
| **En çok vuran kulenin hasar payı** | < 60% | `damage_ledger` dalga 15'te: max(DPS) / sum(DPS) |
| **Ölüm noktası medyanı** (yol ilerlemesi %) | 60–75% | `telemetry.gd` `progress_at_death` ortalaması (bugün 14–45%) |
| **"İkinci kuleyi kaldır" testi** | ≤ 2 sızıntı artışı | Aynı seed/run: 2 kule vs 1 kule (en iyiyi sil), sızıntı farkı |
| **Kavşak plazası kullanım oranı** | > 70% | 3 inşa hücresinden en az 2'si dolu mu (harita 2+3'te) |
| **Yeniden kurma süresi** (hazırlık fazında) | < 60 sn | Oyuncu `armory`+`inventory`den kule+rün yerleştirene kadar |

### "Kesinlikle YAPMAYIN" Listesi (3 Madde)

| # | Yasak | Neden |
|---|-------|-------|
| **1** | **Savaşa müdahale / duraklatma / zaman kontrolü ekleme** | Model A kararı (kullanıcı 2026-12-01): "Savaş otomatik, kararlar dalga arasında." Koalisyonun 7/7 üyesi onayladı. Taktiksel müdahale Model A'yı bozar, "izleme" deneyimini "stresli mikro"ye çevirir. |
| **2** | **Kilit-anahtar düşman tasarımı (sadece X rünü işe yarar)** | Koalisyon raporu: "Bir TD tasarımcısı bu kalıbı 'vergi testi' diye eleştiriyor" (Defender's Quest). RuneCraft'ta 14 aile, graft, etkileşimler var; tek bir rünle çözüm = sistemin derinliğini yok eder. Boss'ların %30–75 kontrol direnci zaten bu hatanın örneği. |
| **3** | **Ücretsiz sınırsız kule taşıma (her dalgada/tüm haritada)** | "Rozet + bedava taşıma = topu rozetin peşinden taşı" (Nemotron). Kule pahalı olmalı (taş/mana), taşıma maliyetli olmalı (veya imkansız). Yerleşim kararı **kalıcı** olmalı ki viraj/kavşak stratejisi anlamlı olsun. |

---

## H7. SONUÇ — TEK YAPI ÖNERİSİ

### Özet Paragraf

RuneCraft'ın harita ve koşu yapısı **"6 Küçük Harita × 5 Dalga = 30 Dalga"** iskeletine oturtulmalı. Her harita **tek kamp, tek giriş, tek yol** (2–3 virajlı) ile başlar; 3. haritada kavşak plazasında yollar birleşir, kaleye 12 karo önce tekrar iki kol olarak ayrılır. Bu geometri "4 paralel koşu" hissini yok eder, konum stratejisini **viraj sıralı etki → kavşak destek alanı → çift kill zone** üçlemesine odaklar. Koşu **StS düğüm haritası** değil, **dallanmalı satır**dır: her harita zorunlu savaş düğümü + Mühür seçimi, arada 0–1 seçim düğümü (yapı/tüccar/dinlen/eser). **Yatırım taşınır** — harita bitiminde gövdeler cephaneliğe, aşılı rünler envantere döner; yeni haritada hazırlıkta **sıfır maliyetli yeniden yerleştirme** yapılır (aynı tarif, yeni geometri). Sis/keşif/yapılar/tüccarlar **küçük haritada** kalır; Mühür **haritalar arası seyahat fazında**. Risk ölçümü **gri kutu sandbox botuyla** (boşta kule <15%, en çok vuran <60%, ölüm medyanı 60–75%, "ikinci kule testi" ≤2 sızıntı) yapılır. **Yasaklar:** savaşa müdahale, kilit-anahtar düşman, bedava kule taşıma.

### Şema: Koşu Akışı

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           RUNECRAFT KOŞU İSKELİ                              │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  BAŞLANGIÇ: 3'ten 1 Başlangıç Eseri (Neow benzeri)                         │
│       │                                                                    │
│       ▼                                                                    │
│  ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐      │
│  │HARİTA 1 │──▶│HARİTA 2 │──▶│HARİTA 3 │──▶│HARİTA 4 │──▶│HARİTA 5 │      │
│  │Biyom 1  │   │Biyom 1  │   │Biyom 1  │   │Biyom 2  │   │Biyom 2  │      │
│  │Outpost  │   │Camp     │   │Town     │   │Camp     │   │Town     │      │
│  │5 Dalga  │   │5 Dalga  │   │5 Dalga  │   │5 Dalga  │   │5 Dalga  │      │
│  │Şamp: L. │   │Şamp: N. │   │Şamp: E. │   │HP ×2    │   │HP ×2    │      │
│  └────┬────┘   └────┬────┘   └────┬────┘   └────┬────┘   └────┬────┘      │
│       │             │             │             │             │            │
│       ▼             ▼             ▼             ▼             ▼            │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                    SEYAHAT FAZI (Harita Arası)                       │   │
│  │  • Mana + Taş + Eserler taşınır                                      │   │
│  │  • Gövdeler → Cephanelik (armory)  • Aşılı Rünler → Envanter        │   │
│  │  • MÜHÜR SEÇİMİ: 2 adetten 1'i  (Kademe + Değiştirici + Ödül ×)     │   │
│  │  • Seçim düğümü: Yapı / Tüccar / Dinlen / Eser (0–1 per geçiş)      │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│       │                                                                    │
│       ▼                                                                    │
│  ┌─────────┐                                                              │
│  │HARİTA 6 │                                                              │
│  │Biyom 3  │  FINAL BOSS (Fortress, Warlord, HP ×4)                      │
│  │5 Dalga  │  2 Mühür seçeneği → biri "Kolaylık Modu" (Kader Desteği)    │   │
│  └────┬────┘                                                              │
│       │                                                                    │
│       ▼                                                                    │
│  KOŞU BİTİŞİ: Dalga Rekoru + Kor Kazancı → Rün Ocağı'na Yatırım           │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘

HARİTA İÇİ GEOMETRİ (Şablon A — "Y" Havzası):
      
      GİRİŞ          Viraj 1          KAVŞAK PLAZASI        KALE YAKLAŞIMLARI
       │              (U-dönüş)         (3×3, 3 hücre)         (2 kol, ayrı)
       ▼               ▼                  ▼                    ▼
    ┌─────┐        ╭──╮              ┌─────┐              ┌─────┐ ┌─────┐
    │     │        │  │              │█ █ █│              │ █   │ │ █   │
    │  ▼  │        │  │              │ █ █ │   ──────▶    │ ▼   │ │ ▼   │
    │     │        ╰──╯              │█ █ █│              │     │ │     │
    └─────┘                              └─────┘              KALE  KALE
  (kamp)                              Destek: ortada         (2 kill zone)
  5 dalga                             Saldırgan: kenarlarda
                                      Sıralı etki: viraj→kavşak
                                      
KOŞU BOYU GÜÇLENME:
  1. Koşu içi: Mana → Kule seviyesi (+%12 hasar/Lv) + Gelir binası
  2. Harita arası: Tarif (aşılı rün + gövde) taşınır, yeni geometriye yerleştir
  3. Kalıcı: Rün Ocağı (Kor parası) → deterministik stat kademeleri (+%5 hasar/kademe)
  4. Görünür rekor: "En uzak: Harita 5 · Dalga 3" ana menüde çizgi grafikle
```
