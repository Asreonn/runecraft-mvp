<!-- rahat_strateji · openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have a thorough understanding of the game's current state. Let me provide my comprehensive analysis.

---

# RuneCraft — Oynanış Tasarımı Koalisyonu: Tur 1 Bağımsız Pozisyon

## S1. TEŞHİS — Oyunda ne yanlış, ne kötü, hangi kararlar SIKICI?

| # | Sorun | Kanıt (dosya:satır / sayı / kullanıcı sözü) | Oyuncu bunu nasıl yaşar |
|---|-------|---------------------------------------------|--------------------------|
| 1 | **Tek canavar kule döngüsü** — 1–3 kule hasar yapar, gerisi boşta | `balance_playtest_2026-12-06.md:19-20`: "Damage comes from 1–3 towers. Of 4–6 built towers, usually 1–3 deal damage… the rest are IDLE. Sentinel is almost the only body used" | Oyuncu bir kuleyi "canavar" yapar, yanına 2 destek koyar, sonra AFK kalır. Diğer 3 yolu gözetlemez. Yetmezse bir kule daha ekler. Karar yok, sadece bekler. |
| 2 | **Şampiyon sızıntısı = koşuyu bitiren tek mekanik** | Aynı rapor: "Boss leaks decide the run. One champion leak costs 4–10 castle HP (20–50 %). Early champions leaked with only 8–67 % of their HP taken" | Oyuncu 10 dalga mükemmel oynar, 1 şampiyon kaçırır, kale %50 can kaybeder. Bu his "becerim yetmedi" değil "şanssızlık" hissi verir. Kontrol hissi yok. |
| 3 | **4 paralel yol = 4 ayrı oyun, arası boşluk ≥3 karo** | `GAMEPLAY_V2_DESIGN.md:54`: "parallel legs keep ≥ 3 cells between them"; `camps_v2.json:313-336`: director 3. dalgada ≤2 cephe, 9. dalgada ≤3 cephe | Bir yola yatırım diğerini etkilemez. Oyuncu "aynı anda 4 tower defense oynuyormuşum" hissine kapılır. Bilişsel yük 4×, karar yoğunluğu 0. |
| 4 | **Ekonomi çökertmesi: erken 3 kule, geç 300–800 mana birikiyor** | `balance_playtest_2026-06.md:21`: "Resources pile up. Late waves end with 300–800 unspent mana and 50–180 stones"; `camps_v2.json:300-308`: tower_cost_growth 1.26, start 120 mana / 24 stone | İlk biyomda "ancak 3 kule alacak parası var" (kullanıcı), dalga 15'te 1650 hasar/dalga ama para harcanacak yer yok. "Güç kazanmak kolay, kontrol etmek zor" (kullanıcı sözü). |
| 5 | **Kalıcı ilerleme "variety, not power" — Slay the Spire modeli, Hades hissi yok** | `meta_power_research_2026-12-06.md:13-20`: Lütuf = çeşitlilik, Uzmanlık = %6 genel hasar (tek taş), KRP şansa bağlı, 57 koşuda tamamlanır | Oyuncu her koşuda "biraz daha ileri" gitmediğini hisseder. Yeni hesap 1. biyomda kaybeder (kasıtlı, 2 Aralik kararı), ama bugün "hardcore olmasın" istiyor — çelişki. |
| 6 | **Rün/aşılama derinliği Sonsuz ama okunamaz; 14 aile, 70 yetenek, 68 eser, 3 ağaç, lanetler, sis…** | `rune_mechanics_v1.json:5-15`: "70 abilities, 3 craft modes"; `GAMEPLAY_V2_DESIGN.md:10-14`: "What stays: the rune/graft engine… What changes: the loop, the map topology" | Oyuncu rün aşılamasını anlayamaz (iç içe graft, pick mekanizması). Craft sonucu ne çıkacağını bilmez (preview yok, `craft_ui.preview: false`). Bilişsel yük: karmaşıklık, derinlik değil. |

---

## S2. HEDEF KİMLİK — "Strateji yaptıran ama hardcore olmayan" tam ne demek?

### Hedef: **"Kingdom Rush'un okunabilirliği + Into the Breach'in karar yoğunluğu + Hades'in ilerleme hissi"**

| Referans Oyun | Alınacak Somut Mekanik | Alınmayacak |
|---------------|------------------------|-------------|
| **Kingdom Rush** | • 3–4 kule tipi + yükseltme yolları (şeffaf seçim)<br>• Şampiyona karşı "son çare" kale yeteneği (ballista)<br>• Dalga arası net: yükselt / sat / taşı | • Hero mikro yönetimi<br>• Sabit harita/yol (replayability düşük) |
| **Into the Breach** | • Tam bilgi: gelecek dalga **ne, nereden, ne zaman** belli<br>• 1 eylem = büyük etki (kule taşıma, rün değiştirme)<br>• Küçük harita, yoğun karar | • Tam tabanlı, sıralı savaş (RuneCraft real-time) |
| **Hades** | • Her koşu öder (başarısızsa bile)<br>• Görünür rekor: "Önceki 7 → Bugün 9"<br>• Küçük, sık, sayısal artışlar (+%3–5/kademe) | • Oyun içi vorüber güçlenme (boon'lar)<br>• God Mode zorunlu değil — isteğe bağlı |
| **Bad North / Thronefall** | • Az kule, net roller, yükseltme ağacı<br>• Gece/gündüz veya üs/sefer ayrımı | • Roguelike kart/bonus yoğunluğu |

### Oyuncu her dakika ne düşünmeli?
- **Hazırlık (sınırsız):** "Bu dalgaya hangi yoldan geliyor? Hangisi zayıf? Rün aşılamasını mi değiştirim, kule mi taşıyım, yeni kule mi kurarım?" → **2–3 anlamlı karar/dalga arası**
- **Savaş (otomatik):** İzler, planlar. Müdahale yok (Model A).

### Koşu / dalga süresi hedefleri
| Metrik | Hedef |
|--------|-------|
| Koşu süresi (3 harita) | 25–35 dakika (Hades: ~30 dk) |
| Dalga arası karar sayısı | 2–3 (yol seçimi, rün/gövde yatırımı, keşif) |
| Dalga süresi (savaş) | 45–90 sn (hız 1×/2×/3×) |

### Çelişkiye net tavır: **"Yeni hesap 1. biyomda kaybetmeli" KALDIRILIR.**
- Gerekçe: "Hardcore olmayan, kafa yormayan" ile çelişir. Hades'te bile ilk koşu Boss'a ulaşır (1–2 oda).
- Yeni hedef: **Taze hesap 1. haritayı %60–70 temizlesin** (dalga 10–12). Kaybederse de "Kor" kazanır, bir sonraki koşuda daha ileri gider. Bu **"her koşuda biraz daha ileri"** hissini verir.

---

## S3. "TEK CANAVAR KULE" DÖNGÜSÜ — Kök neden ve Model A'ya uygun 3 mekanik

### Kök neden (sayılarla)
1. **Menzil 4, yollar arası ≥3 boş karo** → 1 kule en fazla 1 yolu kapsar (`GAMEPLAY_V2_DESIGN.md:54`).
2. **Sentinel `proximity` mekanikası** kaleye yakın +%30 hasar → kale civarı "en iyi" yer, oyuncu oraya yığar.
3. **Destek kuleleri (14 supporter)** sadece menzil/APS buff verir; **farklı yollara yayılmaya teşvik yok** (`supporter_bodies_v1.json`: coverage radius 1.6–4.0, cross-road yok).
4. **Savaş otomatik** → oyuncu zayıf yolu güçlendiremez, sadece önceden koyar.

### Model A'yı bozmadan (savaşta müdahale yok), dalga ARASI ilginç kılan 3 mekanik:

| Mekanik | Nasıl Çalışır | Neden "Kafa Yormaz" |
|---------|---------------|---------------------|
| **1. Kale Ballistası (Crossing Shot)** | Her kapıda 1×/dalga kullanımlık, **2 yolu aynı anda vuran** kale yeteneği. Hazırlıkta "Bu dalga N/E kapısından geliyor → Ballista N'E'ye" der, 1 tıkla atar. | Tek eylem, 2 cepheye etki. Mikro yok. Savaşta otomatik tetiklenmez — sadece hazırlıkta kullanılır. |
| **2. Kule Taşıma (Relocate) — 1×/dalga arası, ücretsiz** | Hazırlıkta bir kuleyi sürükleyip boş hucreye bırakır. Fiyat: 0 mana. Sınır: 1 kule/dalga arası. | "Yanlış yola koydum" acısını giderir. Savaşta müdahale yok. Stratejik: "Bu dalga güneyden geliyor, kuzeydeki kuleyi güneye taşıyayım." |
| **3. Supporter "Kavşak" (Crossing) gövdesi zaten var!** → **Aktif hale getir** | `supporter_bodies_v1.json:63-68`: `support_crossing` — "overlap" coverage, 2+ kule kesişiminde +%100 potency. **Yeni kural:** 2 farklı yoldan gelen düşmanı aynı anda etkileyen destek kulenin buff'u **çiftleşir**. | Oyuncu "bu kavşakta 1 destek + 2 farklı yol kullesi" kurar. Karar: hangi kavşak? Hangi 2 yol? Savaşta otomatik çalışır. |

### Gemini fikirlerinin değerlendirmesi:
| Fikir | Değerlendirme |
|-------|---------------|
| Kule susturan düşman (silencer) | **KULLANMA.** Model A'da savaşta müdahale yok → susturulan kuleyi oyuncu düzeltemez. Frustrating. |
| Aşırı ısınma / soğuma (overheat) | **KULLANMA.** Aynı neden: savaşta müdahale yok, sadece "kuleniz 5 sn durdu" izlersiniz. |
| Kuleler arası kombo (chain lightning → poison spread) | **KULLAN.** Bu zaten rün motorunda var (`wet_conducts`, `burning_push`, `frozen_refracts`). **UI'da gösterilmiyor.** Çözüm: Craft/İnceleme panelinde "Bu rün + Bu rün = Şu kombo" önerisi (read-only). |

---

## S4. HARİTA VE KOŞU YAPISI — 4 yol gidiyor; yerine ne?

### Öneri: **Tek Büyük Harita + 3 Biyom Aşaması (Hades "bölge" modeli)**

| Mevcut (4 yol, 3 ayrı harita) | Yeni: **Tek 64×64 Harita, 3 Bölge (Biyom)** |
|-------------------------------|---------------------------------------------|
| 4 paralel yol, arası boş | **1 ana yol (trunk) + 3 yan kol (branch)** — kale kapısından çıkıp 3 ana yöne dallanır |
| Her harita bağımsız, rünler taşınmaz | **Rünler ve kuleler koşu boyunca taşınır** (biom 1→2→3 geçişinde koruyan bir "Geçit" mekanikası) |
| 15/15/16 dalga, her harita sıfırdan | **Toplam 35–40 dalga** (Biyom 1: 12, Biyom 2: 13, Biyom 3: 15). Kamp yıkılınca yol açılır. |
| Sis/keşif her harita ayrı | **Tek sis katmanı**, biyom geçtikçe geriler. Keşif ödülü: "Bu kamp yıkıldı → o yoldaki sis açıldı + rün ödülü" |

### Yeni düşman tanıtım ritmi (Into the Breach "telegraphed" prensibi):
| Biyom | Yeni Düşman Türleri | Tanıtım Yöntemi |
|-------|---------------------|-----------------|
| 1 (Dalga 1–12) | normal, fast, brute, mage, support, splitter, oiler, armadillo | Dalga 1, 3, 5, 7, 9, 11'de **1 yeni tür** (kind_first_wave korur) |
| 2 (Dalga 13–25) | shielded, piper, portal, necromancer, clockwright | Her 3 dalgada 1 yeni tür + **şampiyon varyantı** (light→normal→escorted) |
| 3 (Dalga 26–40) | rattle, boss varyantları (warlord + özel yetenekler) | Sadece şampiyon ve boss; normal düşman havuzu sabit |

### Rün aşılarını biriktirme zamanı:
- **Biyom 1:** G1–G2 rünler, basit graft (1–2 donor). "Öğrenme alanı."
- **Biyom 1→2 geçişinde:** **"Rün Ocağı" (Forge)** yapısı — 1 rünü "kalıcı hafızaya" alır (sonraki koşularda G1 bedava başlar).
- **Biyom 2:** G3–G4, iç içe graft açılır. Mana geliri artar → graft ücreti karşılanabilir.
- **Biyom 3:** G5, derin graft ağaçları. "Power fantasy" tamamen açılır.

---

## S5. EKONOMİ VE İLERLEME — Somut sayılar

### A. Koşu İçi Ekonomi (Gameplay V2 D6/D17 baz alındı)

| Parametre | Mevcut | Öneri | Gerekçe |
|-----------|--------|-------|---------|
| Başlangıç mana | 120 | **100** | Daha dar, "her mana önemli" hissi |
| Başlangıç taş | 24 | **20** (2 kule: 8+12) | İlk 2 kule net, 3. kule karar |
| Kule fiyat büyümesi | 1.26^owned (cap 12×) | **Piecewise: 1.20^owned (ilk 6), 1.08^owned (sonra), cap 8×** | `PROGRESSION_BALANCE.md:45-46` — linear/piecewise erken erişim, geç erken bindetmez |
| Mana/kill | 6–8 (değişken) | **Sabit 8** | Okunurluk |
| Dalga temizleme manası | 50 + 5×dalga | **40 + 8×dalga** | Erken daha az, geç daha çok (scaling) |
| Kamp yıkma ödülü (taş) | 4/6/9/14 | **6/10/15/22** | Kamp yıkma = ana taş kaynağı, "3 kule" sorununu çözer |
| **Yeni: Kule Seviyesi (Level Up)** | Yok | **Lv+1 = +%12 hasar, maliyet: mevcut kule fiyatı × Lv** | 300–800 biriken mana → hasara dönüşür. `meta_power_research.md:98-100` önerisi. |

### B. Kalıcı İlerleme — 3 Katman Yeni Tasarım

| Katman | Para | Ne Verir | Hedef |
|--------|------|----------|-------|
| **1. Rün Ocağı (Forge) — YENİ, Ana Güç Merdiveni** | **Kor** (deterministik: dalga başına 1, kamp başına 3, rekor bonus 5) | 12 kademe, her biri küçük sayısal artış:<br>• Kule hasarı +%3<br>• Saldırı hızı +%2<br>• Başlangıç manası +5<br>• Mana geliri +%3<br>• Kale canı +1<br>• Rün graft ücreti −%5<br>• Şampiyona karşı hasar +%3<br>• Keşif hızı +%5<br>**Toplam hedef: ≈2.0× hasar, ≈1.7× ekonomi, +6 kale canı** | Her koşu öder. Kaybeden de kazanır. "Her koşuda biraz daha ileri." |
| **2. Lütuf Ağacı (Grace) — Çeşitlilik** | Seviye puanı (XP) | Mevcut: yeni rün aileleri, gövdeler, yapılar, artefact slotu | **Değişmez.** Sadece "güç" verir diye algılanmasın; "yeni oyun stilleri açar" diliyle sunulur. |
| **3. Uzmanlık Ağacı (Specialization) — Build Şekillendirme** | KRP (artık **deterministik**: kamp başına 1, şampiyon başına 3) | Mevcut filtreli/takaslı taşlar (+%8 DoT ama −%4 hız vb.) | **KRP şansını kaldır.** Her kamp/şampiyon net KRP verir. Ağaç "build çeşitliliği" için, ham güç için değil. |

### C. "Yeni hesap 1. biyomda kaybetmeli" → **"Yeni hesap 1. biyomda %60–70 temizler"**

| Metrik | Mevcut (Bot) | Hedef (İnsan + Bot) |
|--------|--------------|---------------------|
| Taze hesap 1. harita temizleme | 0/57 (0%) | **%60–70** (dalga 10–12) |
| 5. koşunda 1. harita tamamlanma | — | **%90+** |
| 15. koşunda 2. biyom | — | **%70+** |
| 30. koşunda 3. biyom (kazanma) | — | **%40+** |

---

## S6. KARMAŞIKLIK BÜTÇESİ — Ne KESİLİR, GİZLENİR, BİRLEŞTİRİLİR?

| Sistem | Mevcut | Karar | Gerekçe |
|--------|--------|-------|---------|
| **14 Rün Ailesi** | 14 (ateş, buz, elektrik, zehir, su, taş, ışık, kan, meteor, volkan, golem, kovan, mana, rüzgâr) | **10'a indir** — **KES: meteor, volkan, golem, kovan** | Bu 4 "summon" ailesi: mini summon motoru karmaşık, UI'da karmaşık, oyuncu "ne yapıyor?" diye bilmez. Mana, Rüzgâr, Kan, Işık, Taş, Su, Zehir, Elektrik, Buz, Ateş = 10 **temel element** yeterli. Summon'lar **destek gövdesi (supporter)** veya **artefakt** olur. |
| **28 Gövde (14 attacker + 14 supporter)** | 28 | **18'e indir** — **BİRLEŞTİR: attacker 10, supporter 8** | `tower_bodies_v2.json`: 14 attacker, `supporter_bodies_v1.json`: 14 supporter. Çok fazla. **Attacker:** Hunter, Ricochet, Prism, Bell, Piercer, Marker, Resonance, Harvest, Sentinel, Executioner = 10 (Current, Disruptor, Trapper, Rhythm → supporter'a taşınır veya kesilir). **Supporter:** Core, Horizon, Lodestone, Pulse, Resonator, Crossing, Tracker, Constellation = 8. |
| **68 Eser (Artefakt)** | 68 (6 slot → 8) | **24'e indir (3 tier × 8)** | `ARTIFACT_CATALOG_V2.md`: "Quiet Watch rejected, Mint Licence revised". 68 çok fazla, çoğu "+%X" pasifi. **Tier 1 (Common, 8):** Basit stat (+hasar, +menzil, +mana). **Tier 2 (Uncommon, 8):** Koşullu (+ateş hasarı, −soğuk). **Tier 3 (Rare, 8):** Build-tanımlayıcı (ör. "İlk vuruş her dalgada 2×"). Slot: 4→6 (Grace ile). |
| **Lanetler / Kutsamalar** | 2 ayrı sistem | **BİRLEŞTİR: "Yan Etki" (Side Effect) tek sistemi** | Lanet = kötü, kutsama = iyi ama bedelli. Tek UI: "Bu rün/aşılama şu yan etkiyi getirir." 15–20 yan etki yeterli. |
| **Sis / Keşif / Wisp** | 3 sistem (sis, keşif ışığı, wisp) | **KORU ama BASITLEŞTİR: "Görünür Alan" tek kavram** | `DECISIONS.md:15`: "Flat opaque slab, only border moves." Wisp = "keşif eylemi" (sağ tık). Keşif = binary (keşfedildi/keşfedilmedi). 3. durum ("currently visible") **KALDIRIL** (light rune sight reserved, not built). |
| **3 Ağaç (Lütuf, Uzmanlık, Seviye)** | 3 | **2'ye indir: Oca (Güç) + Lütuf (Çeşitlilik)** | Seviye = XP barı, sadece Lütuf için araç. Oyuncuya "Seviye 5 oldum" demezsin; "5 Lütuf puanı kazandın" dersin. Uzmanlık = Oca'dan ayrı "Build şekillendirme" için kalabilir ama KRP deterministik olmalı. |
| **Sınırsız Aşı Derinliği** | Sonsuz nested graft | **Derinlik 3'e SABİTLE (G1 host → G2 donor → G3 donor)** | `rune_mechanics_v1.json:146`: "depth_damage 1.0 (no graft-depth damage penalty)" ama okunamaz. Derinlik 3 = 2 donor. UI: "Maks 2 aşılama katmanı." Derinlik 4+ = "Usta Aşılama" (Oca kademe 10+ ile açılır). |

---

## S7. PLAN — Öncelik sırasıyla en fazla 6 değişiklik

| # | Değişiklik | Neden | Nasıl Ölçülür | Risk |
|---|------------|-------|---------------|------|
| **1** | **Harita Topolojisi: 4 Paralel Yol → 1 Ana Trunk + 3 Branch** | "Tek canavar kule" ve "4 ayrı oyun" sorunlarını kökten çözer. Kale ballistası ve kule taşıma için geometrik zemin yaratır. | • `tools/road_coverage.gd` benchmark (buildable area, cross-road coverage)<br>• Bot: 3 cepheyi 4–5 kuleyle kapatma oranı (hedef %90+)<br>• İnsan test: "Kaç yol düşünüyorum?" anketi (hedef: 1–2) | Yüksek: World gen, director, fog, kamp yerleşimi, keşif yeniden yazılır. `GAMEPLAY_V2_DESIGN.md` D7–D15 revize. |
| **2** | **Kalıcı Güç: Rün Ocağı (Forge) + Deterministik Kor Ekonomisi** | "Her koşuda biraz daha ileri" hissini verir. Yeni hesap 1. biyomda kaybetmez, ama yine de ilerler. | • Bot kuyruğu (q1): taze hesap 1. harita temizleme %60+<br>• 5/15/30 koşu hedefleri (S2 tablosu)<br>• İnsan: "Kazanamadım ama güçlendim" hissini anketle ölç | Orta: Yeni para (Kor), yeni UI (Oca paneli), save formatı v8. Mevcut Lütuf/Uzmanlık dokunmaz. |
| **3** | **Hazedalık Kararları: Kale Ballistası (1×/dalga, 2 yol vurur) + Kule Taşıma (1×/dalga arası, ücretsiz)** | Model A'ya uygun, savaşta müdahale yok, dalga arası "tek tık, büyük etki" kararları. | • Bot: ballista kullanım oranı %80+, taşima kullanım %60+<br>• İnsan: Dalga arası süre < 60 sn, karar sayısı 2–3<br>• Savaşta müdahale denemesi 0 (log kontrol) | Düşük: Yeni sistemler, mevcut loop'un üzerine eklenti. `game.can_act` zaten hazırlıkta izin verir. |
| **4** | **Ekonomi Yeniden Dengesi: Piecewise Kule Fiyatı + Kule Seviyesi (Lv Up)** | 300–800 biriken mana sorunu, "ilk 3 kule" sorunu, geç oyun güç artışı. | • Bot: dalga 15'te unspent mana < 100, stone < 20<br>• İnsan: "Her mana wichti" hissi (anket)<br>• Kule seviyesi kullanım oranı %70+ (geç oyun) | Orta: `economy.gd`, `tower.gd` seviye sistemi. Mevcut graft/kombo dengesi etkilenebilir. |
| **5** | **Karmaşılık Bütçesi Kesimi: Rün 10'a, Gövde 18'e, Eser 24'e, Lanet/Kutsama → Yan Etki** | Bilişsel yük azaltır, "ne yapıyorum?" anlama süresini kısaltır. Craft UI'da öneri sistemi ekler. | • Yeni oyuncu: İlk 15 dk craft anlama süresi (hedef < 5 dk)<br>• Craft hata oranı (reddedilen graft) %10 altına<br>• UI audit: `penpot-audit-accessibility` geçiş | Yüksek: İçerik silme, oyuncu tepkisi. **Yapım aşamasında "arsiv"e taşı, silme.** `production/archive/` altına. |
| **6** | **Düşman Tanıtım Ritmi + Şampion Yumuşatma** | Erken şampion kaçırılma (8–67% hasar alınmış) = "adaletsiz" hissi. Into the Breach telegrafi. | • Bot: 1. şampion dalga 5+ (şu an 3–4)<br>• Şampion leak castle damage: erken 2–3, geç 6–10<br>• İnsan: "Şampiyonu gelmesi belliydi" anket %80+ | Düşük: `camps_v2.json` director parametreleri, `kind_first_wave` ayarı. |

---

### KESİNLİKLE YAPMAYIN (3 Madde)

| # | Yasak | Gerekçe |
|---|-------|---------|
| **1** | **Savaşta herhangi bir müdahale mekanizması ekleme** (taktiksel duraklatma, kule hedef değiştirme, yetenek kullanımı, "acil buton"). | Kullanıcı **nihai kararı verdi** (Model A, 2026-12-01). Bu oyunun kimliği "hazırlık stratejisi", "anlık反应" değil. Her müdahale Model A'yı bozar. |
| **2** | **Rün aşılamasını / graft motorunu basitleştirmek için "sadece 1 donor" veya "graft yok" yapma.** | Bu oyunun **benzersiz kimliği**. Gemini de bunu korudu. Sorun karmaşıklık değil, **okunabilirlik** (UI, öneri, görsel). Motor dokunmaz, arayüz düzeltilir. |
| **3** | **Roguelike kart/bonus/olay sistemi ekleme** (Slay the Spire, Rogue Tower, Isle of Arrows tarzı). | Kullanıcı "oyun biraz Slay the Spire olmuş" diye şikayet etti. RuneCraft'in çekiciliği **voksel diorama + rün mühendisliği + keşif**, kart oyunu değil. Kalıcı güç = Oca (sayısal), Çeşitlilik = Lütuf (açılımlar). |

---

**Hazırlayan:** Strateji Tasarımcısı (Koalisyon Üyesi)  
**Tarih:** 6 Aralık 2026  
**Sonraki Tur:** Codex / Diğer Modeller'in pozisyonları bekleniyor. Ortak kararlar için `TODO.md` güncellenecek.
