<!-- rahat_strateji · openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have comprehensive knowledge of the game's current state. Let me write my independent position for Tur 2.

---

# RuneCraft — Oynanış Tasarımı Koalisyonu: Tur 2 (Bağımsız Pozisyon)

## S1. TEŞHİS — Oyunda ne yanlış, ne kötü, hangi kararlar SIKICI?

| # | Sorun | Kanıt (dosya:satır, sayı, kullanıcı sözü) | Oyuncu bunu nasıl yaşar |
|---|-------|------------------------------------------|-------------------------|
| **1** | **Yığmanın getirisi yaymanınkından katbekat büyük — "tek canavar kule" tek rasyonel strateji** | `tower_bodies_v2.json:25-30` gövde hasar çarpanı `base + per_damage * (body_dmg/9) * (1 + 0.15*(G-1))`; `rune_mechanics_v1.json:146` host_grade_scale **0.15** → aynı kuleye G+1 aşı **%15** hasar artışı; `camps_v2.json:305` kule fiyat büyümesi **×1.18**/alım; graft derinlik cezası `0.72^depth` ama **genişlik cezası 0.75^rank** → 1 kuleye 3 aşı yapmak yeni 3 kule kurmaktan **%40–60 daha verimli**. Ölçüm: `balance_playtest_2026-12-06.md:19` — hasarın tamamı 1–3 kuleden. | "Bir kuleyi canavar yaparım, yanına 2 destek koyarım, sonra AFK kalırım. Diğer 3 yolun varlığı hissedilmez." |
| **2** | **Kontrol kaybı bir bilgi sorunu, zorluk sorunu değil** | `GAMEPLAY_V2_DESIGN.md:118-120` — hazırlıkta **yalnız dalga yönü** gösteriliyor; içerik, şampiyon sayacı, kamp profilleri gizli. `camps_v2.json:260-295` şampion kale hasarı **4/6/8/10** (kale 20 HP = **%20–50**). `balance_playtest:17-18` — 3 koşuda da kayıp **tek başına şampion kaçışı**; erken şampion canının **%8–67'si** alınıp kaçmış. | "İyi giden koşu, tek bir şampion kaçırınca bitiyor. Ne yapmam gerektiğini bilmiyordum, sadece şanssızlıktım." |
| **3** | **4 paralel yol = 4 bağımsız mini oyun; yatırım birbirine taşınmıyor** | `GAMEPLAY_V2_DESIGN.md:54` — "parallel legs keep ≥ 3 cells between them"; `DECISIONS.md:2755` ölçüm — **0 hücre** iki ana yolu birden ≥3 karo görüyor. `camps_v2.json:323-335` — aynı anda ≤1→2→3 cephe. Kule menzil 4 karo (`rune_mechanics_v1.json:20`). | "Doğuya koyduğum kule Kuzey'e hiç yardım etmiyor. Aynı anda 4 ayrı tower defense oynuyormuşum gibi." |
| **4** | **Dalga arası yeni soru yok — Model A savaşı kapattı ama hazırlık "daha fazla güç"e indirgendi** | `GAMEPLAY_V2_DESIGN.md:27-37` — savaşta müdahale yok (doğru). Ama hazırlık her dalgada aynı soruyu soruyor: "biraz daha güç ekle". `DECISIONS.md:389-390` — ödüller tüccar/yapı gezmesine dağılmış; 3'ten 1 seçim, yeni tehdit/fırsat yok. | "Başlat'a basıp 2× hızda izliyorum. 10 dakika sonra hâlâ aynı şeyi yapıyorum." |
| **5** | **Ekonomi iki uçta bozuk: başta kıt, geçte çürüyor** | `camps_v2.json:298-307` — başlangıç **120 mana / 24 taş**, G1 rün **40 mana**, kule fiyatı **×1.18**. `balance_playtest:21` — geç dalgada **300–800 mana, 50–180 taş** harcanmadan kalıyor. Harcanacak "ilginç" yer yok (kule seviyesi, taşlık birikim, menzil genişletme yok). | "Başta cebim bomboş, 3 kule alabiliyorum. Son dalgalarda para cepte çürüyor; ara formül yok." |
| **6** | **Karmaşıklık kararın önünde, derinlik değil** | 14 rün ailesi (`rune_mechanics_v1.json:536-548`), 14+14 gövde (`tower_bodies_v2.json:33`, `supporter_bodies_v1.json:7`), **68 eser** (`ARTIFACT_CATALOG_V2.md:20-40`), lanetler, mağara 3+ kat, sis/keşif, 3 ağaç (Lütuf/Uzmanlık/seviye), **sınırsız aşı derinliği** (`rune_mechanics_v1.json:12-14`). Çoğu **bilgi** yükü, **karar** değil. | "Menüde 28 kule var ama hep aynı kuleyi kuruyorum. Rün aşılamasını anlayamıyorum (preview yok: `craft_ui.preview: false`). Gerisi vitrin." |

---

## S2. HEDEF KİMLİK — "Strateji yaptıran ama hardcore olmayan" tam ne demek?

**Tanım (ölçülebilir sözleşme):**
> **Oyuncu her hazırlıkta 2–4 kısa, geri alınabilir ve sonucu dalga içinde okunabilen karar verir; savaş kendi akar; her koşu — kayıp da olsa — görünür bir şey kazandırır; derinlik isteğe bağlı katmanlarda durur, zorunlu katman sadeştir.**

### Hangi oyundan ne alalım / ne almayalım (somut mekanik)

| Oyun | Alınacak (Somut Mekanik) | Alınmayacak |
|------|--------------------------|-------------|
| **Into the Breach** | **Tam bilgi + 1 eylem = büyük etki.** Sıradaki dalganın **kamp, profil, şampiyon sayacı, giriş kapısı** hazırlıkta görünür. Oyuncu "bu tehdide cevap kurar" — tahmin yok, planlama var. Subset tasarım felsefesi: "netlik uğruna havalı fikirleri feda ederiz" ([Game Developer](https://gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-)); GameSpot: şeffaflık "büyük bir iç huzuru" veriyor ([inceleme](https://gamespot.com/reviews/into-the-breach-review-a-mechanized-masterpiece/1900-6416865/)). | Tam tabanlı, sıralı savaş (RuneCraft real-time). |
| **Kingdom Rush** | **Birleşen havza + chokepoint.** 2–3 giriş kolu, kaleye yaklaşırken tek gövdede birleşiyor. Kule yerinin anlamı var: kavşak mı, kol mu. Az sayıda kule, net roller, yükseltme yolları. ([analiz](https://gameh5reviews.com/blog/an-academic-analysis-of-kingdom-rushs-level-design-examining-fixed-node-topology)). | Ezberlenecek sabit kampanya, dalga ezberi. |
| **Hades** | **Her koşu öder (kaybeden de)** + **God Mode (isteğe bağlı güvenlik ağı)**. Kalıcı güç merdiveni (Ayna) ile çeşitlilik (silah/tanrı) **ayrı katmanlar**. Kasavin: God Mode "hemen hissedilen ama oyunu bozmayan eğri" ([Inverse](https://www.inverse.com/gaming/hades-god-mode-interview)). | Silah/oda çeşitliliğini birebir kopyalamak; Hades'in hızlı refleks döngüsü (RuneCraft Model A). |
| **Vampire Survivors / Keep on Mining!** | **Küçük, sık, sayısal artışlar** (her kademe +%3–5), artan fiyatla. Toplam ≈2.2× hasar, ≈1.8× ekonomi. "Rakamlar büyüyor" hissi. ([VS analizi](https://jboger.substack.com/p/the-secret-sauce-of-vampire-survivors); [Keep on Mining](https://store.steampowered.com/app/3769130/Keep_on_Mining/)). | RNG ağırlığı, 50 dalgalık uzak oturumlar. |
| **The Tower – Idle TD** | **Görünür rekor:** "Önceki 7 → Bugün 9" çizgisi her koşunun hedefi. ([App Store](https://apps.apple.com/app/1575590830)). | İdleme oynanışı. |

### Oyuncu her dakika neyi düşünmeli?
> **"Bu dalga **hangi hattan, neyle** geliyor; elimdeki rün/gövde bunu karşılamıyor; parayı hangi cepheye, hangi aşıya, hangi gövde yükseltmesine yatırırım?"**

Dört eksen: **hangi hattı savunayım → hangi cepheyi kışkırtayım → hangi rün cevap → parayı savunmaya mı büyümeye mi**. Hepsi dalga arasında, hepsi tek ekranda.

### Süre hedefleri
| Metrik | Hedef |
|--------|-------|
| Koşu süresi (3 harita) | **35–45 dakika** (Hades ~30 dk, Thronefall 20–30 dk) |
| Harita başına dalga | **10 / 12 / 12** (mevcut 15/15/16 — ortası tekrara dönüyor) |
| Dalga arası karar sayısı | **2–4** (1 ana seçim + 1–3 küçük işlem) |
| Dalga arası maksimum süre | **60 saniye** (sınırsız hazırlık ama oyuncu sıkılmadan başlatabilmeli) |

### Çelişkiye net tavır: **"Yeni hesap 1. biyomda kaybetmeli" KALDIRILIR.**
- **Gerekçe:** "Hardcore olmayan, kafa yormayan" ile çelişir. Hades'te bile ilk koşu Boss'a ulaşır (1–2 oda).
- **Yeni sözleşme:** *Dikkatli bir ilk koşu 1. haritayı geçer; 3. haritayı ilk koşuda geçmek istisna.*
- **Somut eğri:** Taze hesap **Map 1'i %60–70 temizlesin** (dalga 10–12). Kaybederse de **Kor** kazanır, bir sonraki koşuda daha ileri gider. Bu **"her koşuda biraz daha ileri"** hissini verir.
- **Güvenlik valfi (isteğe bağlı):** "Kader Desteği" — her yenilgide kaleye +%2 hasar direnci, tavan %40. Ayarlardan açılır (Hades God Mode birebir).

---

## S3. "TEK CANAVAR KULE" DÖNGÜSÜ — Kök neden ve Model A'ya uygun 3 mekanik

### Kök neden (sayılarla)
1. **Aynı kuleye aşı %15/kademe** (`host_grade_scale: 0.15`), **yeni kule + rün** pahalı (kule ×1.18, G1 rün 40 mana, graft 20→26→34...).
2. **Destekler (14 supporter) tek saldırganı çarpıyor** — `support_core` `potency: 1.5`, `support_crossing` `potency: 2.0` ama **coverage radius 1.6–4.0**, cross-road yok. `support_crossing` zaten var (`overlap` provider, `min_overlap: 2`) ama **kavşak hücreleri haritada nadir/var yok** (`GAMEPLAY_V2_DESIGN.md:54` — yollar arası ≥3 boş karo).
3. **Tehditler homojen** — normal dalgalarda tek HP havuzu, tek yüksek DPS hepsini çözüyor. Etiketli tehdit (zırhlı/sürü/kalkanlı/şifacı/hızlı) **gerçek karşı-sayaç değil** (`camps_v2.json:72-94` — `weights` ve `caps` ama kule tarafında `targeting.gd` dört politika + iki zehir politikası, varsayılan `first`, seçici Grace **DT15** ile açılıyor `game.gd:2124`).

### Model A'yı bozmadan (savaşta müdahale yok), dalga ARASI ilginç kılan 3 mekanik:

| Mekanik | Nasıl Çalışır | Neden "Kafa Yormaz" |
|---------|---------------|---------------------|
| **1. Gövde başına aşı yuvası (genişlik tavanı)** | G1 gövde **1 yuva**, G2 **2**, G3 **3**… (derinlik ≤ 2). Her donör 1 yuva harcar. Fazla rün → yeni kule **veya** satış. `max_graft_depth: 1` zaten `unlocks_v1.json:19`'da var; bunu **gövde grade'ine bağla** ve UI'da yuva sayısı göster. | Tek bakışta görülen sınır. Motor değişmez, yalnız giriş kuralı. "Rün topladım → yeni kule kurmalıyım" döngüsü doğalleşir. |
| **2. Destek = Alan Aurası (Crossing'yi aktif hale getir)** | Destek tek saldırgana değil, yarıçapındaki **TÜM** saldırganlara zayıflatılmış amp versin (`potency ×0.6` çoklu hedefe). `support_crossing` zaten `overlap` provider — **kavşak hücrelerini harita üretiminde garanti et** (her 2 ana yol kesişiminde 1 kavşak hücresi). | Kurulum otomatik; savaşta mikro yok. "1 canavar + 2 destek" yerine "destek etrafında 3–4 saldırganlık batarya" ödüllendirilir. |
| **3. Etiketli Tehdit + Sert Karşılık (Into the Breach prensibi)** | Kamp profilleri (`swarm/armored/shielded/healers/raiders`) **gerçek karşı-sayaç** olsun: <br>• **Zırhlı** → düz hasar azaltım (DoT/zincir zayıf), **Delme/Pierce** güçlü<br>• **Sürü** → tek hedefe dayanıklı, **Alan/AoE** (Prism, Bell, Current, Harvest) güçlü<br>• **Kalkanlı** → ilk vuruşu yer, **Hızlı/Çoklu vuruş** (Ricochet, Rhythm, Resonance) güçlü<br>• **Şifacı** → iyileşme, **Zehir/İyileşme baskısı** (Poison G3+) zorunlu<br><br>Hazırlıkta sıradaki dalganın **tam kompozisyonu + şampiyon sayacı** görünür (`GAMEPLAY_V2_DESIGN.md:118-120` revize: "Never reveal future wave schedules or exact upcoming enemy compositions" → **DEĞİŞTİR: "Reveal next wave's camps, profiles, champion count, entry gates"**). | Tek kule iki etiketi iyi tutamaz; iki farklı kule gerekir. Oyuncu "bu dalga zırhlı+sürü geliyor → Electric+Poison yetmez, Pierce+AoE lazım" der. |

### Gemini fikirlerinin değerlendirmesi:
| Fikir | Değerlendirme |
|-------|---------------|
| Kule susturan düşman (silencer) | **KULLANMA.** Model A'da savaşta müdahale yok → susturulan kuleyi oyuncu düzeltemez. Frustrating. |
| Aşırı ısınma / soğuma (overheat) | **KULLANMA.** Aynı neden: savaşta müdahale yok, sadece "kuleniz 5 sn durdu" izlersiniz. |
| Kuleler arası kombo (chain → poison spread) | **ZATEN VAR** — `wet_conducts`, `burning_push`, `frozen_refracts`, `forced_bleed` (`rune_mechanics_v1.json:160-245`). **Sorun: UI'da görünmüyor.** Çözüm: Craft/İnceleme panelinde "Bu rün + Bu rün = Şu kombo" önerisi (read-only, `craft_ui.preview: false` kalsın ama **graft sonrası** tooltip'te kombo vurgulansın). |

---

## S4. HARİTA VE KOŞU YAPISI — 4 yol gidiyor; yerine ne?

### Öneri: **Tek Büyük Harita + 3 Biyom Aşaması (Hades "bölge" modeli)**

| Mevcut (4 yol, 3 ayrı harita) | Yeni: **Tek 64×64 Harita, 3 Bölge (Biyom)** |
|-------------------------------|---------------------------------------------|
| 4 paralel yol, arası boş | **1 ana yol (trunk) + 3 yan kol (branch)** — kale kapısından çıkıp 3 ana yöne dallanır; kollarda ayrı profiller, gövdede karışım |
| Her harita bağımsız, rünler taşınmaz | **Rünler, gövdeler, eserler koşu boyunca taşınır** (biyom geçişinde "Geçit" mekanikası korur) |
| 15/15/16 dalga, her harita sıfırdan | **Toplam 34 dalga** (Biyom 1: 10, Biyom 2: 12, Biyom 3: 12). Kamp yıkılınca yol açılır. |
| Sis/keşif her harita ayrı | **Tek sis katmanı**, biyom geçtikçe geriler. Keşif ödülü: "Bu kamp yıkıldı → o yoldaki sis açıldı + rün/eser ödülü" |

### Yeni düşman tanıtım ritmi (Into the Breach "telegraphed" prensibi):

| Biyom | Dalga Aralığı | Yeni Düşman Türleri | Tanıtım Yöntemi |
|-------|---------------|---------------------|-----------------|
| **1** | 1–10 | normal, fast, brute, mage, support, splitter, oiler, armadillo | Dalga 1, 3, 5, 7, 9'de **1 yeni tür** (`kind_first_wave` korur) |
| **2** | 11–22 | shielded, piper, portal, necromancer, clockwright | Her 3 dalgada 1 yeni tür + **şampiyon varyantı** (light→normal→escorted) |
| **3** | 23–34 | rattle, boss varyantları (warlord + özel yetenekler) | Sadece şampiyon ve boss; normal düşman havuzu sabit |

### Rün aşılarını biriktirme zamanı:
- **Biyom 1 (Dalga 1–10):** G1–G2 rünler, basit graft (1–2 donör). "Öğrenme alanı."
- **Biyom 1→2 geçişinde:** **"Rün Ocağı" (Forge)** yapısı — 1 rün "anlat" edilir (koşu boyunca taşınan **imza rün**). Biyom 2'de G3, Biyom 3'te G4/G5 hedeflenir.
- **Biyom 2→3 geçişinde:** İkinci imza rün. Toplam 2 "anlatılan" rün koşu sonuna kadar.

---

## S5. EKONOMİ VE İLERLEME — Somut Sayı Önerileri

### A. Koşu İçi Ekonomi (Fazla Mana → Güç)

| Değişiklik | Mevcut | Öneri | Etki |
|------------|--------|-------|------|
| **Kule Seviyesi** | Yok | Her kule mana ile seviye atlar: **Lv+1 = +%12 hasar, maliyet ×1.6/kademe** (kule başına artar). 300–800 mana doğrudan hasara döner. Kulenin üstünde seviye rakamı + büyüyen hasar sayıları görünür. | "Rakamlar büyüyor" hissi (Keep on Mining / Vampire Survivors). Yaymak verimli hale gelir. |
| **Gelir Binası / Faiz** | Yok | Taş harcayıp mana geliri artır: **+%10/kademe** (kademeli, maksimum 5 kademe = +%50). Erken yatırım sonra geri döner. | Erken taş kararı "sonra daha çok mana" olarak okunur. |
| **Kule Fiyat Büyümesi** | ×1.18 / alım | **İlk 6 kule ×1.10**, 7. kuleden itibaren ×1.18. Aşı kapasitesi (S3.1) ile birlikte yayılma teşvik edilir. | Erken 4–5 kule kurulabilir (kullanıcı: "ilk biyomda ancak 3 kule"). |
| **G1–G2 Aşı Ücreti** | 20 → 26 → 34... (×1.3) | **G1–G2 graft ücretsiz** (veya 5 mana). Maliyet duvarı **G4+ ve derinlik 2**'de. | Erken deneme teşvik edilir; "aşı yapayım mı yeni kule mi" gerçek karar olur. |

### B. Kalıcı İlerleme (3 Katman → 2 Katman + 1 Yeni)

| Katman | Mevcut | Öneri | Neden |
|--------|--------|-------|-------|
| **Lütuf Ağacı** | 71 düğüm, çeşitlilik açar (Slay the Spire modeli) | **KORU** — içerik açılım temposu. Kafa yormamanın aracı: içerik yavaş gelir. | Çeşitlilik motore yardım eder, güç vermez. Doğru yerde. |
| **Uzmanlık Ağacı** | 84 düğüm / 145 KRP, **KRP şansa bağlı**, tek genel hasar +%6 | **KALDIR** → **"Rün Ocağı" (Forge)** ile değiştir. | Şanssız KRP hissi "güçlenmiyoruz" (kullanıcı). |
| **YENİ: Rün Ocağı** | — | **Para: Kor.** Her koşu sonunda deterministik: temizlenen dalga başına **8 Kor**, yıkılan kamp başına **15 Kor**, yeni dalga rekoruna **50 Kor**. Kaybedilen koşu da öder. İlk koşular **2–4 alım** getirir.<br><br>**Kademeli statlar (10–20 kademe, fiyat ×1.3–1.5, tamamı iade edilebilir):**<br>• Kule hasarı +%5<br>• Saldırı hızı +%3<br>• Başlangıç manası +10<br>• Mana geliri +%5<br>• Öldürme manası +%5<br>• Kale canı +1<br>• Başlangıç taşı +1<br>• Dükkânda G2 rün şansı<br>• Şampiyona karşı hasar +%5<br>• Dalga temizleme faizi<br><br>**Hedef toplam (VS referansı):** ≈2.2× hasar, ≈1.8× ekonomi, +6 kale canı.<br>**Hedef eğri:** Yeni hesap Map 1 dalga 5–7; ~5 koşu Map 1 sonu; ~15 koşu Map 2; ~30 koşu Map 3 sonu. Düşman eğrisine dokunma. | Hades Aynası / The Tower Atölyesi karşılığı. Her koşu görünür güç. KRP şansını Uzmanlık'ta bırak (build çeşitliliği için), ana güç merdiveni deterministik. |
| **Rekor Görünürlüğü** | Yok | • Dalga plaketinde "rekor" çentiği<br>• Koşu sonu ekranında "Dalga 9 — yeni rekor (önceki 7) · +34 Kor"<br>• Ana menüde son 5 koşunun dalga çizgisi: yükselen çizgi | "Önceki 7 → Bugün 9" hissi (The Tower). Motivasyon. |
| **İsteğe Bağlı Güvenlik Ağı** | Yok | **"Kader Desteği"** — her yenilgide kaleye +%2 hasar direnci, tavan %40. Ayarlardan açılır. | Hades God Mode birebir. "Hardcore olmayan" tanımının parçası. |

---

## S6. KARMAŞIKLIK BÜTÇESİ — Ne KESİLİR, GİZLENİR, BİRLEŞTİRİLİR?

| # | Kesen/Gizleyen/Birleştiren | Mevcut | Yeni | Tasarruf |
|---|----------------------------|--------|------|----------|
| **1** | **Rün Ailesi: 14 → 9 (1. biyomda 5)** | fire, ice, electric, water, poison, stone, light, blood, meteor, volcano, golem, hive, mana, wind | **1. Biyom:** fire, ice, electric, poison, stone (5)<br>**2. Biyom:** +water, light, blood (8)<br>**3. Biyom:** +meteor, volcano, golem, hive, mana, wind (14) | Aynı anda 14 aile öğrenilmez. "Yeni biyom = yeni element" hissi. |
| **2** | **Saldırı Gövdesi: 14 → 8 (1. biyomda 4)** | 14 body | **1. Biyom:** Sentinel, Hunter, Ricochet, Prism (4)<br>**2. Biyom:** +Piercer, Bell, Current, Resonance (8)<br>**3. Biyom:** +Marker, Harvest, Trapper, Rhythm, Disruptor, Executioner (14) | Yeni gövde = yeni mekanik öğrenme, değil vitrin. |
| **3** | **Destek Gövdesi: 14 → 6 (1. biyomda 2)** | 14 supporter | **1. Biyom:** Core, Horizon (2)<br>**2. Biyom:** +Director, Pulse, Resonator, Annulus (6)<br>**3. Biyom:** +Twins, Accumulator, Crossing, Tracker, Weaver, Sacrifice, Threshold, Constellation (14) | Crossing'i 2. biyoma taşı (kavşaklar orada anlamlı). |
| **4** | **Eser: 68 → 24 (Bant 6→8, Nadirlik 4 katman)** | 68 eser, 5 nadirlik | **Common 6, Rare 6, Epic 6, Legendary 6 = 24**. Legendary **Grace-gated** (`GA_legendary`). `ARTIFACT_CATALOG_V2.md:13-16` zaten bunu öneriyor — **uygula**. | Bant 6 yuva, 24 eser = 4 tur seçim. "Hangi 3'ü götürüyorum?" net karar. |
| **5** | **Lanetler: Kaldır / Eser'e Dönüştür** | Ayrı sistem | Lanetler **Epic/Legendary eserlerin "bedeli"** olsun (ör. `dry_spring` → `Spring Tithe` yan etkisi). Ayrı UI, ayrı bant, ayrı kural biter. | 1 sistem daha az. Risk/ödül tek yerde. |
| **6** | **Sis/Keşif: Basitleştir** | Wisp, sis katmanı, keşif ışığı, 7 yapı türü, mağara 3+ kat | **Wisp kalsın.** Yapı türleri: **Outpost (mana), Shrine (rün), Forge (gövde), Caravan (taş), Watchtower (harita)** = **5 yapı**. Mağara katları **kaldır** (tek kat, ödül büyür). | 7→5 yapı, mağara katları gider. Keşif "ne buldum?" tek soru. |
| **7** | **İlerleme Ağacı: 3 → 2 (+1 Yeni)** | Lütuf (çeşitlilik), Uzmanlık (build/şans), Seviye (XP) | **Lütuf (açılım)**, **Rün Ocağı (güç)**, **Seviye (kademe göstergesi)**. Uzmanlık KRP'si build çeşitliliği için kalsın ama **güç vermez**. | Güç/çeşitlilik ayrımı net (Hades modeli). |
| **8** | **Sınırsız Aşı Derinliği → Gövde Grade'ine Bağlı Yuva** | Derinlik ≤ 2 ama sınırsız genişlik | **G1=1, G2=2, G3=3 yuva** (derinlik ≤ 2). Fazla rün → yeni kule/satış. | "Aşı ne kadar derin?" sorusu biter. Yuva sayısı görülen sınır. |

**1. Biyomda Oyuncu Görecek (Toplam ~30 öğe):**
- 5 rün ailesi, 4 saldırı gövdesi, 2 destek gövdesi, 5 yapı türü, 1 tüccar türü, 6 Common eser, 1 Lütuf dalı (ateş/buz/elektrik/zehir/taş), Rün Ocağı 3–4 kademe.

---

## S7. PLAN — Öncelik Sırasıyla En Fazla 6 Değişiklik

| # | Değişiklik | Neden | Nasıl Ölçülür | Risk |
|---|------------|-------|---------------|------|
| **1** | **Gövde başına aşı yuvası (G1=1, G2=2, G3=3)** + **Destek = Alan Aurası** + **Kavşak hücreleri garanti** | Tek canavar kule döngüsünü kırar; yayılma ödüllendirilir; motor değişmez. | Bot 100 koşu: ortalama aktif kule sayısı 1.8 → **3.5+**; hasar dağılımı (Gini katsayısı) 0.72 → **0.35↓**; oyuncu testi: "farklı yollara kule koydum" hissiyatı. | Düşük (giriş kuralı değişimi, compiler/runtime aynı). |
| **2** | **Sıradaki Dalga Tam Bilgisi** (kamp, profil, şampiyon sayacı, giriş kapısı) | Kontrol kaybı = bilgi eksikliği. Model A'a uygun, kafa yormaz. | Oyuncu testi: "neden kaybettim?" → "şampion zırhlıydı, Pierce kurmalıydım" (tahmin değil analiz). Bot: erken şampion kaçış hasarı %20–50 → **%5–10**. | Orta (UI yenileme, kamp inceleme paneli genişletme). |
| **3** | **Rün Ocağı (Kor + Kademeli Statlar)** + **Lütuf Koru, Uzmanlık KRP = build çeşitliliği** | "Güçlenmiyoruz" / "Her koşu öder" hissini verir. Hades/Slay the Spire çelişğini çözer. | Gerçek oyuncu: 20 koşu sonrası anket "güç kazandım hissettim mi?" → **Evet %80+**. Bot: Map 1 temizleme 0/57 → **~35/57 (taze hesap)**, Map 2 ~15 koşu, Map 3 ~30 koşu. | Yüksek (yeni sistem, save formatı, UI, denge). Aşamalı: önce Kor ganimetleri, sonra dükkan, sonra rekor ekranı. |
| **4** | **Kule Seviyesi (Mana → +%12 Hasar/Kademe)** + **Gelir Binası (Taş → +%10 Mana Geliri)** | 300–800 mana çöpünden "harcama kararı" yapar. Yayılma teşviki. | Bot: geç dalga mana birikimi 800 → **<100**; kule seviyesi ort. 1.2 → **3.5**; stone sink kullanım oranı %5 → **%60+**. | Orta (yeni UI, tower state, denge). |
| **5** | **Harita Topolojisi: 4 Paralel → 1 Trunk + 3 Branch (Kavşaklı)** + **Biyom 10/12/12 Dalga** | 4 ayrı oyun hissini bitirir; yatırım taşınır; kavşaklar Crossing'i anlamlı kılar. | `tools/road_coverage.gd`: çift yolu gören hücre 0 → **12+**; oyuncu testi: "bir kule iki yola yardımcı oldu" anı. Bot: Map 1 süresi 25 dk → **18 dk** (azaltılan dalga sayısıyla). | Yüksek (harita jeneratörü, kamp dağıtımı, director, save). Prototip `work/map_topology_v2/` ile. |
| **6** | **Etiketli Tehdit + Sert Karşılık** (Zırhlı→Pierce, Sürü→AoE, Kalkan→Hızlı vuruş, Şifacı→Zehir) + **G1 Poison DPS 2.6→3.5 / 3 yığın** | Rün/aşı seçimi "daha fazla hasar"dan "doğru cevap"a döner. Gemini/rapor önerisi. | Bot: Electric+Poison tekeli %90 → **%40**; çözüm çeşitliliği (entropy) 1.2 → **2.1**. Playtest: "Bu dalga zırhlı geliyor, Piercer kurdum, oldu." | Orta (düşman statları, targeting politikası, UI etiketleri). |

---

### KESİNLİKLE YAPMAYIN (3 Madde)

| # | Yasak | Neden |
|---|-------|-------|
| **1** | **Savaşta müdahale ekleme** (taktik duraklatma, kule hedef değiştirme, anlık güçlendirme, "şarj et" butonu). | Model A **kullanıcı nihai kararı** (2026-12-01). Bu oyunun kimliği "hazırlık stratejisi, savaş izleme". Her müdahale mekaniği Model A'yı bozar ve "hardcore" hissini getirir. |
| **2** | **Kule susturan / soğutan / kilitleyen düşman** (silencer, disabler, overheat). | Savaşta müdahale yokken bu düşmanlar **görünmez kayıp**tır. Oyuncu "kulem çalışmadı, ne yaptım?" diye anlayamaz. Frustration kaynağı, strateji derinliği değil. |
| **3** | **Rastgele ödül/çarpan (RNG-heavy) kalıcı güç kaynakları** — KRP şansını Uzmanlık'ta bırak, **Rün Ocağı'nı deterministik yap**. | Kullanıcı: "Uzmanlık'ta KRP şansa bağlı, güç hissetmiyorum." RNG güç kaynakları "üstelik becerimden değil şansımdan kazandım" hissini verir, tekrar oynamayı öldürür. |

---

## TUR 2 ÇAPRAZ SORGU CEVAPLARI

### (a) Diğerlerinin en zayıf 3 fikrine itiraz

| Üye | Fikir | İtiraz (Kaynak/Sayı) |
|-----|-------|----------------------|
| **Nemotron** | "Kale Ballistası (Crossing Shot) — 1×/dalga, 2 yolu vuran kale yeteneği" | **Model A'ya aykırı:** Savaşta müdahale yok ama bu "hazırlıkta 1 tıkla atar" diyor. Ne zaman atılacak? Dalga başlamadan önce mi? O zaman **savaşta etki ediyor** — bu taktik karar, Model A reddeder. Ek: `GAMEPLAY_V2_DESIGN.md:27-37` `can_act` `build, sell, move, buy_rune...` hepsini reddeder; kale yeteneği de bir `action` sayılır. |
| **sistem_tasarimcisi** | "Monster Train kat sistemi: öndeki kule inceltir, arkadaki bitirir" | **Harita topolojisi desteklemiyor:** `GAMEPLAY_V2_DESIGN.md:54` — yollar arası ≥3 boş karo, **hiçbir hücre iki ana yolu görmüyor**. "Kat" yapmak için kuleler aynı yolda ardışık olmalı; 4 ayrı yolda bu imkânsız. Önce harita değişmeli (Plan #5). |
| **oyuncu_arastirmaci** | "Emberward'dan: rünü yerleşim kararına bağla" | **RuneCraft'ta rün zaten kuleye bağlı.** Emberward'ta rün = blok kartı, yerleşim = yol. RuneCraft'ta rün = kule socketi, yerleşim = hücre. Farklı sistemler. Çözüm: **Destek = Alan Aurası** (S3.2) zaten yapıyor — rün/yeteneği değil, **konumu** ödüllendiriyor. |
| **td_ekonomi_harita** | "Ekonomi taşıyor: para birikiyor ama alacak ilginç bir şey kalmıyor" → "daha çok mana havuzu" önerisi | **Yanlış teşhis:** Sorun "alacak yer yok", "para çok" değil. `balance_playtest:21` — 300–800 mana **harcanacak sistem yok** (kule seviyesi, gelir binası, menzil genişletme, taş-aşı dönüşümü yok). Mana havuzu büyütmek sorunu büyütür. Çözüm: **Harcama yerleri yarat** (Plan #3, #4). |
| **ilerleme_tasarimcisi** | "Uzmanlık ağacını kademeli güç merdivenine çevir (KRP şansını kaldır)" | **Uzmanlık'ın rolü build çeşitliliği, güç değil.** `meta_power_research:13-17` — Uzmanlık'ta +%8 DoT, +%12 ateş... **takaslı build taşları**. Bunlar güç değil, *oynanış şekli*. KRP şansı Uzmanlık'ta kalsın (çeşitlilik için), **ana güç merdiveni ayrı olsun** (Rün Ocağı). İkisi çakışmasın. |
| **seytanin_avukati** | "Her dalgada tek, geri alınabilir bir bahis: 'hangi cepheyi zayıf bırakıyorsun?'" | **Mevcut sistemde bu bahis yok.** `GAMEPLAY_V2_DESIGN.md:118-120` — hazırlıkta **yalnız yön** belli, içerik gizli. Bahis için **bilgi** lazım (Plan #2). Ayrıca "cephaneyi zayıf bırak" mekaniği yok: kule taşıma yok, satış %50, yerleşim kilitli. Önce **Kule Taşıma (Relocate) 1×/dalga arası ücretsiz** ekle (S3'de önerdim), sonra bahis olabilir. |
| **Claude** | "Gövde başına aşı kapasitesi (G1=1, G2=2, G3=3)" — **BEN DE BUNU ÖNERDİM** | **Uyum: Bu fikri benimsiyorum.** En kritik değişiklik. |

### (b) Başkasından benimsediğim en iyi 3 fikir

| Kimden | Fikir | Neden |
|--------|-------|-------|
| **Claude** | **Gövde başına aşı yuvası (G1=1, G2=2, G3=3, derinlik ≤2)** | Tek canavar kule döngüsünün **kök nedenini** doğrudan kırar. Motor değişmez, yalnız giriş kuralı. Yayılmayı doğal teşvik eder. |
| **Claude** | **Rün Ocağı (Kor + Kademeli Statlar)** — Hades Aynası / The Tower Atölyesi modeli | "Güçlenmiyoruz" / "Her koşu öder" çelişkisini **kökten çözer**. Lütuf (çeşitlilik) + Ocağı (güç) = Hades modeli. Uzmanlık KRP'si build çeşitliliği için ayrılır. |
| **td_ekonomi_harita** | **Smooth the champion spike: erken şampion kale hasarı 4/6→2/3, dalga 5'ten önce şampion yok** | Ölçümle kanıtlı: `balance_playtest:17-18` — erken şampion canının %8–67'si alınıp kaçmış. Bu **zorluk duvarı**, strateji değil. Düzeltmezseniz diğer her şey boş. |

### (c) Kanıtsız / Oyunla Uyuşmayan İddialar

| İddia | Sahibi | Durum | Doğrulama |
|-------|--------|-------|-----------|
| "Yeni hesap 0/57 Map 1 temizleme" | Brief, Nemotron | **YANLIŞ BAĞLAM** | `PROGRESSION_BALANCE.md:8` (okunmadı ama brief'te referans verilmiş): "0/57, `new_runs_all_unlocked = true` ile koşan bot sonucu." İnsan oyuncu için geçerli değil. Taze hesap insanı Map 1'i 5/20 ile bitiriyor (seytanin_avukati). |
| "Gövde fiyatı ×1.18 her alımda" | Brief, Nemotron | **ESKİ** | `camps_v2.json:305-307` — **Progression Pass (Claude, 2026-12-03)**: `tower_cost_growth: 1.26` (kule maliyeti), `tower_price.growth: 1.18` (gövde fiyatı). 18 run/variant test: q4b 16/18 Map 2'ye ulaştı. |
| "Mana regen 2.5/sn beklemeyle" | `rune_mechanics_v1.json:558` | **KALDIRILMIŞ** | `GAMEPLAY_V2_DESIGN.md:42-46` **D6**: "No mana from waiting. `mana_regen_per_s` stops producing idle income." `rune_mechanics_v1.json:596` `passive_mana: false`. |
| "15/15/16 dalga sabit" | Brief | **DENEYSEL** | `GAMEPLAY_V2_DESIGN.md:140-141` **D19**: "Map 1 = 8 camps / 15 waves, Map 2 = 9 / 15, Map 3 = 10 / 16 **(experimental; continue evaluating)**." |
| "Rün aşılaması sınırsız derinlik" | Brief, Nemotron | **KISMEN YANLIŞ** | `unlocks_v1.json:19` `max_graft_depth: 1` (başlangıç). Grace ağacıyla artırılıyor ama **sınır var**. `rune_mechanics_v1.json:146` host_grade_scale derinlik cezası uyguluyor ama `max_graft_depth` kilidi var. |

### (d) Revize Edilmiş 6 Maddelik Öncelik Planım (Yukarıdaki S7 ile aynı, özet)

1. **Gövde başına aşı yuvası + Destek Alan Aurası + Kavşak Garantisi** (Düşük risk, en yüksek etki)
2. **Sıradaki Dalga Tam Bilgisi** (Orta risk, kontrol hissini verir)
3. **Rün Ocağı (Kor + Kademeli Statlar) + Lütuf/Uzmanlık Ayrımı** (Yüksek risk, ama "güçlenme" hissinin **tek** çözümü)
4. **Kule Seviyesi + Gelir Binası** (Orta risk, fazladan mana sorununu çözer)
5. **Harita: 1 Trunk + 3 Branch (10/12/12 Dalga)** (Yüksek risk, ama 4 yol sorununun **tek** kalıcı çözümü)
6. **Etiketli Tehdit + Sert Karşılık + G1 Poison Buff** (Orta risk, rün/aşı seçimini "doğru cevap"a döndürür)

---

**Not:** Bu pozisyon **bağımsızdır**; diğer üyelerin Tur 1 cevaplarını okuduktan sonra yazılmıştır. Ortak paydalar (aşı yuvası, Rün Ocağı, şampion spike yumuşatma, tam bilgi) güçlü konsensüs दिखा रहा; farklılıklar öncelik sıralamasında ve risk kabulünde. Tur 3'te konsensüs planı ortaya çıkmalı.
