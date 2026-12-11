<!-- rahat_strateji · openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Bu taslağı kırmızı takım gözüyle inceliyorum. Önce projeyi derinlemesine anlayayım — dosyaları okuyup, referans oyunların tasarım prensipleri üzerine hızlı araştırma yapayım.
Şimdi GEMINI sohbetini okuyup sentez taslağına karşı kırmızı takım eleştirisini yazayım.
Artık tüm veriye sahibim. Kırmızı takım eleştirisini yazıyorum.

---

# KIRMIZI TAKIM ELEŞTİRİSİ — Sentez Taslağına Saldırı (6 Aralık 2026)

## (a) Oyuncuyu Sıkacak / Kaçıracak En Zayıf 3 Nokta

### 1. **"Tarif Taşınır" Adım 0.a — Yalınca Envanter Yönetimi Yapar, Oyun Değil**
**Gerçek:** `game.gd` `_next_map` yalnız `mana/stones/artifacts` taşıyor; `inventory` (24 yuva), `armory` (12 yuva), `craft` masası, `towers[]` hepsi `_clear_run` ile boşaltılıyor.  
**Taslak çözümü:** "Tarifler haritalar arası taşınır, gövdeler cephaneliğe döner."  
**Neden kaçırır:** Oyuncu 1. haritada 45 dk harcayıp `electric3{chain:[poison3:poison_tick]}` + `fire3{burn:[ice3:freeze]}` kurdu. 2. haritada bu tarifleri **boş hücrelere yerleştirmek** tek eylemi oluyor. Yerleşim hücreleri değişmiş, yollar değişmiş — ama karar "eski tarif nereye?" değil, **"hangi hücre boş?"** oluyor. Bu **yerleştirme işi**, strateji değil.  
**Kanıt:** Playloglarda 1. harita 15 dalgaya 45 dk; 2. harita dalga 8'de ölüm. Oyuncu 2. haritada 0 anlama, 0 uyarlama — sadece yerleştirme.  
**Referans oyun karşılaştırması:** *Into the Breach*'te mech'ler taşınır ama **her adada yeni harita, yeni Vek kompozisyonu, yeni bonus hedefler** gelir; mech'lerinizi **yeniden konumlandırırken** düşman telegrafıyla hesap yaparsınız [1]. *Rogue Tower*'da kuleler taşınır ama **yol uzadıkça/kıvıra giderek** mevcut kulelerin menzili artar — yerleşim geometriyle etkileşir [2]. RuneCraft'ta "tarif taşı" **+ "yeni geometriye yerleştir"** = **boşluk doldurma**.

### 2. **Adım 1 "Tek Baskın Tehdit Rozeti" — Model A'da Bilgi = Karar Değil, Sadece Bekleme**
**Gerçek:** Model A (`game.gd` satır 153-156): savaşta **müdahale yok**, taktik duraklatma yok, `can_act` her şeyi reddeder. Hazırlıkta yalnız yön + "tek baskın tehdit ikonu" + şampiyon sayacı gösteriliyor.  
**Sorun:** Oyuncu "Kuzey: Kalkanlı sürü, şampiyon 2 dalga sonra" görüyor. Ne yapabilir? **Kule dikmek / rün aşılama / gövde almak** — hepsi zaten yapıyordu. Yeni bilgi **yeni eylem kapısı** açmıyor; sadece "hazırlıkta biraz daha bekle" diyor.  
**Bilişsel yük analizi:** *Into the Breach* "telegraphed attack" çalışır çünkü **sıra sizde**: Vek hedefini gösterir → siz 3 mech hareket ettirirsiniz → Vek vurur. RuneCraft'ta **sıra oyuncuda değil, simülasyonda**. Bilgi → aksiyon aralığı **sonsuz** (hazırlık sınırsız). Bu "planlama" hissini verir ama **karar yoğunluğu** yaratmaz — oyuncu menüyü kapatıp "Dalga Başlat"a basar.  
**Ölçülebilecek hedef:** Hazırlık süresi ortalaması artmamalı, aksiyon başına bilgi oranı (actionable info / decision) ≥ 1 olmalı. Şu an ≈ 0.

### 3. **Adım 4 "Karmaşıklık Kapısı" — İlk 3 Koşu "Öğretici" Oluyor, Oyun Değil**
**Taslak:** "İlk 3 koşuda mağara, kervan, lanet kapalı. İlk biyom eser havuzu 12. Başlangıç: 4 aile, 2 saldırı + 1 destek gövdesi."  
**Neden sıkıcı:** *Thronefall* günde 10-15 dk, gece 2-3 dk; ilk geceden **tüm mekanikler açık** (kuleler, surlar, ekonomı binaları) — oyuncu **hemen** "gelir mı savunma mı?" ikilemi yaşar [3]. *Dorfromantik* ilk 5 dk'da **tüm taç tipleri** (köy, orman, nehir, tren) görünür; kilitli hiçbir şey yok [4]. RuneCraft'ta **68 eser**, **14 rün ailesi**, **28 kule gövdesi** var ama ilk 3 koşuda **%15'i** görünür.  
**Sonuç:** Yeni oyuncu 3 koşu (≈ 2 sa) "gerçek oyun henüz başlamadı" hissiyla oynar. *Slay the Spire* akt 1 boss'una (≈ 30 dk) kadar **tüm kart havuzu** erişilebilir; kilitli şeyler **çeşitlilik** (yeni karakter, ascension), **temel mekanik** değil [5]. RuneCraft temel mekaniği (mağara/kervan/lanet) kilitliyor — bu **ön yüklenmiş bilişsel yük** yaratır, oyunu erteliyor.

---

## (b) Taslağın Kaçırdığı En Önemli Şey: **"Yatırımın Çoklu Cepheye Yayılması" Mekaniği Yok**

**Tez:** 4 yol → 2 giriş + ortak kesit + 2 son yaklaşım (Adım 2) geometriyi düzeltir ama **ekonomik akışı** düzeltmez.

**Gerçek playlog verisi (3 koşu):**
| Koşu | Kule Sayısı | Hasar Yapan | Boşta/IDLE | Mana Birikimi (son dalga) |
|------|-------------|-------------|------------|---------------------------|
| 4 Ara | 6 | 2 (T0, T2) | 4 | 439 mana, 170 stone |
| 5 Ara A | 6 | 2-3 | 3-4 | 785 mana, 150 stone |
| 5 Ara B | 7 | 2 | 5 | 706 mana, 181 stone |

**Sorun:** Oyuncu **1 ana kule** (genelde T0 Sentinel) + **1-2 yardımcı** kuruyor. Diğer 3-5 kule **farklı yollarda** veya **menzil dışında**. "Ortak orta kesit" (Adım 2) iki girişin düşmanını görür ama **kule sayısı 4-6'da kalıyorsa** yine tek kule baskın olur.

**Eksik mekanik:** *Kingdom Rush* "kule yetenekleri" (ör. Barracks askeri yolu bloklar, Mage kule zırh kırar) → **kuleler arası rol bölüşü** zorunlu [6]. *Bad North* pikeman sahil, okçu tepe, warrior içeri → **pozisyon bazlı zorunlu rol** [7]. RuneCraft'ta **gövde = menzil/hız/hedefleme**, **rün = hasar tipi** — ama **hiçbir sistem "bu kule şu cepheyi, o kule bu cepheyi tutmalı" demiyor**.

**Çözüm olmalı:** **"Destek Kulesi = Alan Etkisi" zaten var (11/14 destek `capacity: 0`)** ama **geç açılıyor** (Lütuf DT15+). **Adım 0.c "Nöbetçi + Avcı garantili"** doğru ama yetersiz. **İlk biyomda 1 saldırı + 1 destek gövdesi BAŞLANGIÇTA** verilmeli — oyuncu **ilk 5 dk'da** "bu kule yollar, o kule güçlendirir" hissini yaşamalı. *Into the Breach* 3 mech **hemen** veriliyor; *Thronefall* ilk gecede 3 kule türü **hemen** [3].

---

## (c) Uygulama Sırasına İtirazlarım

| Sıra | Taslak Adımı | İtiraz | Neden Yanlış Sıra |
|------|--------------|--------|-------------------|
| 1 | **Adım 0.a** (Tarif taşınır) | **ÖNCE Adım 2 (Harita) gelmeli** | Tarif taşımak **yeni geometride anlamlı** olmalı. Önce "iki giriş → ortak kesit" haritasını prototype'la (gri kutu, `tools/road_coverage.gd`), **sonra** tariflerin yeni hücrelerde nasıl etkileşeceğini ölç. Ters sıralama = "eski tarifi yeni boşluğa sıkıştırma" oyunu. |
| 2 | **Adım 1** (Tehdit rozeti) | **Adım 3 (Tempo) ve Adım 4 (Karmaşıklık) ÖNCE gelmeli** | "Tek baskın tehdit" bilgisinin değeri, **dalga sayısı 15→8-10 düştüğünde** ve **yeni düşmanlar 3'lü ritimle (Tanıt→Karıştır→Test) geldiğinde** artar. Şu an 15 dalga, 17 düşman tipi, kaotik kamp dağılımıyla rozet "bilgi yükü" olur, karar kapısı değil. |
| 3 | **Adım 5** (Meta ilerleme) | **En son gelmeli, Adım 0-4 doğrulandıktan SONRA** | *Hades* Mirror of Night **koşu içi büyüme (God Mode, silah Aspects) doğrulandıktan sonra** eklendi [8]. *Vampire Survivors* PowerUps **koşu içi silah evrimi** (kısa oturum, hızlı güçlenme) kanıtlandıktan sonra [9]. RuneCraft'ta koşu içi ekonomik akış (Adım 0-4) **henüz çözülmedi** — meta merdiven eklemek "kazanılan parayı nereye harcayacağım?" sorusunu cevapsız bırakır. |
| 4 | **Adım 4** (Karmaşıklık kapısı) | **Adım 0.b (Şampiyon yumuşatma) ve Adım 2 (Harita) İLE BİRLİKTE test edilmeli** | İlk 3 koşu "mağara/kervan/lanet kapalı" ama **şampiyon dalga 3-4'te gelip %20-50 kale alıyorsa** (playlog: dalga 3 boss 4 HP, dalga 4 boss 5 HP), oyuncu **hiçbir sistem görmeden ölür**. Önce "şampiyon en erken dalga 5, hasar 2-3" (Adım 0.b) + "harita iki giriş" (Adım 2) → **sonra** karmaşıklık kapısı. |

---

## (d) Taslakta Kesinlikle Kalması Gereken 3 Şey

### 1. **Adım 0.b — Şampiyon Kaçışı Kalan Canla Orantılı + İlk Şampiyon Dalga 5'ten Önce Gelmez**
**Neden kritik:** Playlog verisi **kesin**: "Erken şampiyonlar (dalga 3–4) canının yalnız %8–67'si alınmış hâlde kaçtı." Bu **binary spike** (ya öldürürsün ya %50 kale gider) oyuncuyu **strateji değil, şans** hissettirir. `ceil(taban × kalan_can_oranı)` + "ilk şampiyon en erken dalga 5" = **telegraf edilebilir, yönetilebilir tehdit**. *Into the Breach* Vek HP'si ve hasarı **her zaman görünür**; oyuncu "bu Vek'i bu tur öldürmezsem 2 hasar alırım" hesaplar [1]. RuneCraft'ta bu hesaplanabilirlik **şart**.

### 2. **Adım 2 — "İki Giriş → Ortak Orta Kesit → İki Son Yaklaşım" Harita Topolojisi**
**Neden kritik:** Mevcut `roads_v1` (4 paralel yol, ≥3 boş karo, hücre iki yolu ≥3 görmüyor) **ölçülen faktör**: "Hasarı 1–3 kule yapıyor; 4–6 kuleden gerisi boşta (başka yolda, menzil dışı ya da soketsiz)." **Ortak kesit** = tek kule **iki girişi de** görür; **son yaklaşımlar** = kısa/uzun menzil ayrımı (Sentinel vs Hunter vs Ricochet). `tools/road_coverage.gd` + GPU capture ile **boşta kule oranı < %20**, **en çok vuran kulenin hasar payı < %60**, **ölüm noktası medyanı** ölçülmeli. Bu **tek geometrik değişiklik** "4 paralel run" hissini kırar.

### 3. **Adım 0.c — Başlangıç Rafında Nöbetçi (Sentinel) + Avcı (Hunter) Garantili**
**Neden kritik:** Lütuf ağacı DT15 "Sentinel" açıyor — yani **yeni hesap 15 seviye (≈ 10+ koşu) Sentinel göremiyor**. Playlog: "Neredeyse yalnız Sentinel gövdesi kullanılıyor." Çünkü **Sentinel = kaleye yakın, yüksek menzil, güçlü vuruş** — 4 yol geometrisinde tek gövde ki her yolu kapatabilir. **Başlangıçta Sentinel + Hunter** = "menzilli ana kule + hareketli/ileri hat avcısı" **rol çifti** hemen veriliyor. *Thronefall* ilk gecede **Bowman (menzil) + Knight (blok) + Cannon (alan)** veriliyor — 3 rol, 3 cephe [3]. RuneCraft'ta 2 rol başlangıçta **minimum**.

---

## (e) Bu Tasarımla Oyuncunun İlk 30 Dakikası — Adım Adım

> **Varsayımlar:** Adım 0.a-b-c + Adım 2 (harita) uygulanmış. Adım 1, 3, 4, 5 **henüz yok**. Yeni hesap, biyom 1, seed `19234` (playlog seed'i).

---

### **Dakika 0-2: Oyuna Giriş + İlk Bakış**
- **Ekran:** 64×64 büyük dünya, kale merkezde, **2 ana giriş** (Kuzey-Kuzeybatı, Güneydoğu), ortada **geniş ortak kesit** (kale etrafı 7×7 inşa yasak, ama kesit kale dibinde **değil**, yolların kesiştiği yer).
- **HUD:** Sağ panel kapalı. Mana 120, Taş 24, Kale 20 HP. **Envante: 24 boş yuva. Cephanelik: Sentinel (Common) + Hunter (Common) — her ikisi de ücretsiz, zaten sahibiymiş gibi.**
- **Rün Dükkanı:** Ateş G1 (40), Buz G1 (40), Elektrik G1 (40), Zehir G1 (40), Su G1 (40), Taş G1 (40). **Sadece 6 aile açık** (Lütuf DT0). Geri kalan 8 aile kilitli (gri).
- **Oyuncu hissi:** "Anladım, 2 yol geliyor, ortada birleşiyor, sonrada 2'ye bölünüyor. 2 kulem var, 120 manam var. Başlıyorum."

---

### **Dakika 2-5: İlk Kurulum (Dalga 1 Öncesi)**
- **Eylemler:**
  1. `Sentinel` → **Ortak kesitin kenarına** (iki girişi de gören hücre, menzil 4). 0 mana (ücretsiz).
  2. `Hunter` → **Kuzey girişi yakınına** (ileri hat, menzil 5, hızlı atış). 0 mana.
  3. Dükkândan `Elektrik G1` ×2 al (40+44=84 mana), birleştir → `Elektrik G2` (sekme 2). Kalan mana: 36.
  4. `Elektrik G2`'yi **Sentinel'e** soketle. Sentinel artık `electric2` (sekme + arc).
- **Bilgi:** Hazırlık ekranında **yön rozetleri**: Kuzey (mavi ok), Güneydoğu (turuncu ok). **Tehdit rozeti YOK** (Adım 1 henüz yok). Sadece "Dalga 1: Kuzey girişi" yazıyor.
- **Karar:** "Kuzeyden geliyor, Sentinel orayı görüyor. Hunter güney için beklesin." → **Dalga Başlat.**

---

### **Dakika 5-8: Dalga 1-3 (Tanıtım Aşaması — Gemini 3 Dalga Ritmi)**
| Dalga | Cephe | Düşman | Oyuncu Eylemi (Dalga Arası) | Sonuç |
|-------|-------|--------|----------------------------|-------|
| 1 | Kuzey (Outpost) | 3× Normal (C tier) | — | Sentinel `electric2` hepsini %15 yolda öldürür. Mana 187. |
| 2 | Güneydoğu (Outpost) | 2× Fast (B) + 1× Normal | Hunter'ı güneye taşımak **isteğe bağlı** (ücretsiz taşıma YOK, ama yeni kule dikebilir). 9 Taş → 2. Sentinel güneye. | 2. Sentinel `electric2` (yeni al, 10 mana) Fast'ları yakalar. Mana 201. |
| 3 | Kuzey (Camp) | 4× Normal + 1× Brute (A) | **Şampiyon sayacı: "Kuzey Kampı şampiyonu: 2 dalga sonra"** (Adım 1 yok ama kamp tespiti var). Elektrik G1 ×2 al, birleştir → 2. `Elektrik G2` güney Sentinel'e. | 2 Sentinel sekmeyle Brute'ı da yakalar. Mana 334. |

- **Öğrenme:** "Sekme (chain) sürü temizliyor. Brute dayanıklı ama 2 kule yetiyor. Hunter hâlâ boşta — güney boş."

---

### **Dakika 8-14: Dalga 4-7 (Karıştırma Aşaması — Yeni Düşman Tipleri)**
| Dalga | Cephe | Yeni Düşman | Oyuncu Kararı | Ekonomi |
|-------|-------|-------------|---------------|---------|
| 4 | Kuzey + Güneydoğu (eşzamanlı, Adım 2 koordineli saldırı) | **Shielded (A)** — kalkan, fiziksel hasarı engeller | Elektrik zırhı geçmez → **Buz G1 ×2 al (84 mana), birleştir → Buz G2 (yavaşlatma). Buz G2'yi Hunter'a soketle.** Hunter artık `ice2` (yavaşlatır). | Mana 215, Taş 26 |
| 5 | Kuzey (Town) | **Mage (A)** — uzaktan saldırı, Sentinel menzili dışından vuruyor | Hunter menzili 5 → Mage'i yakalayabiliyor. **Buz G2 yavaşlatma + Hunter hızlı atış = Mage sızmıyor.** | Mana 218, Taş 39 |
| 6 | Güneydoğu (Fortress) | **Boss (Light Champion)** — 4 kale hasarı, kontrol direnci yüksek | **Adım 0.b sayesinde: Şampiyon HP'si %100, kale hasarı 3 (taban 3 × 1.0).** 2 Sentinel (elektrik) + 1 Hunter (buz) = yeterli DPS. Boss %89 hasar alıp ölür. | Mana 379, Taş 47 — **Şampiyon kaçmadı!** |
| 7 | Kuzeu (Camp) | **Support (S)** — arkadaşlarını iyileştiriyor | Zehir G1 ×2 (84 mana) → Zehir G2 (yığılma). **Zehir G2'yi güney Sentinel'e ekle (graft: `electric2{chain:[poison2:poison_tick]}`).** Artık sekme her atışta zehir yayar. | Mana 266, Taş 45 |

- **Kritik an (Dalga 6):** Oyuncu **ilk şampiyonu** karşılar. **Kaçmıyor** çünkü Adım 0.b (hasar 3, dalga 5+). Oyuncu "Peki, şampiyon dayanıklı ama 3 kule yetiyor" öğrenir. **Kaygı değil, kontrol hissi.**

---

### **Dakika 14-22: Dalga 8-11 (Sınav Aşaması — Kombo Derinleşiyor)**
- **Dalga 8:** İki cephe eşzamanlı (Kuzey Town + Güneydoğu Camp). **Koordineli saldırı** (Adım 2: `coordinated_same_road_chance 0.15`). Oyuncu 4. kule (Sentinel) dikmek ister → **Taş 97 var, kule maliyeti 11+12+14=37**. 4. Sentinel ortak kesitin **diğer yanına** (güney cepheye yakın).
- **Dalga 9:** **Oiler (B)** — ölümde yanık alan bırakıyor. Ateş G1 ×2 → Ateş G2 (yanma). **Ateş G2'yi kuzey Sentinel'e graft et (`electric2{chain:[fire2:burn]}`)** — sekme ateş yayar.
- **Dalga 10:** **Boss (Normal Champion)** — 6 kale hasarı, escort 2× Brute. **Adım 0.b: hasar 3 × (kalan HP oranı).** Boss %60 HP'de kaçarsa 1.8 ≈ 2 kale hasarı. Oyuncu 4 kule + graftlerle %95 öldürür. **Kazanma hissi.**
- **Dalga 11:** **Armored (A) + Healer (S) karışık.** Zehir graft'i (yalnışma) iyileşmeyi bastırıyor. Oyuncu "Zehir iyileşme engelliyor" keşfeder (SILENT donor artık görünür — Adım 1 henüz yok ama oyun logunda `graft_trigger` flag'i var).

---

### **Dakika 22-30: Dalga 12-15 (Biyom 1 Finali + Harita Geçişi)**
- **Dalga 12-14:** Mana 400-600, Taş 100-170 **birikiyor** (hâlâ Adım 1/3/4 yok → mana sink yok). Oyuncu **5. kule (Hunter)** ve **6. kule (Ricochet)** dikiyor ama **hemen hepsi dolu** — yerleşim alanı daralıyor (kale çevresi inşa alanı küçük, Adım 2 notu).
- **Dalga 15:** **Boss (Escorted Champion)** — 8 kale hasarı, 2× Brute escort. 6 kule tam DPS → Boss %5'te ölür. **Biyom 1 TEMİZLENDİ.** Kale 9/20 HP.
- **Harita Geçiş Ekranı (Adım 0.a):**  
  - **Taşınan:** 6 kule + full graft tarifleri (envantere/cephaneye).  
  - **Sıfırlanan:** Harita geometrisi, kamp yerleşimi, keşif (sis), kale HP **20'ye sıfırlanır** (Adım 3: "her harita taze başlangıç").  
  - **Yeni harita:** Biyom 2, 9 kamp, 15 dalga, **3 yeni düşman tipi** (Necromancer S, Portal S, Clockwright S — `kind_first_biome`).
- **Oyuncu hissi:** "Biyom 1'i geçtim! Kulelerim ve kombolarım geldi. Biyom 2'de 3 yeni düşman var — NECROMANCER ölüleri direltiyor, PORTAL düşman ışınlıyor, CLOCKWRIGHT kuleleri susturuyor. Şimdi stratejim: **Zehir graft'ini koruyorum (iyileşme engeller), Elektrik'ten Buz'a geçiyorum (Clockwright donur), Ateş ekliyorum (Portal ışınlanma öncesi vurur).** Taş 170, Mana 439 — **yeni kuleler ve graftler için hazırım.**"

---

### **30. Dakika Özeti — Ne Oldu, Ne Olmadı**

| ✅ **Çalışanlar** (Taslak Adım 0.a-b-c + Adım 2 sayesinde) | ❌ **Eksikler** (Adım 1, 3, 4, 5 henüz yok) |
|------------------------------------------------------------|---------------------------------------------|
| 1. Şampiyon kaçışı **yönetilebilir** (dalga 6, 10, 15 — hepsi öldü) | 1. **Mana sink yok** → 439 mana harcanmadan bitti |
| 2. 2 giriş → ortak kesit → 2 çıkış haritası **4 kuleyi hepsi aktif etti** | 2. **Tehdit rozeti yok** → dalga 8-9'da "neyin geleceğini" tahmin etti, görmedi |
| 3. Başlangıç Sentinel + Hunter → **rol çifti anında** | 3. **İlk 3 koşu öğretici değil** — bu koşu **gerçek oyun**du (mağara/kervan/lanet açıldı mı? Playlog: açıldı, 8 yapı kullanıldı) |
| 4. Graft derinlemesi (Elektrik→Zehir→Ateş→Buz) **doğal geldi** | 4. **Meta güç merdiveni yok** — biyom 2'ye "güçlenmiş" girdi ama **kalıcı güç artışı 0** |
| 5. Harita geçişinde **tarifler taşındı** → "devam ediyorum" hissi | 5. **Rekor görünürlüğü yok** — "Biyom 1 dalga 15" yazıyor ama "önceki rekor: yok" |

---

## Kırmızı Takım Tavsiyesi: **Sıralamayı Yeniden Yaz**

1. **Hafta 1:** Adım 2 (Harita prototype) + Adım 0.b (Şampiyon yumuşatma) + Adım 0.c (Başlangıç Sentinel+Hunter) → **Headless 1000 koşu** ile `road_coverage.gd` metrikleri (boşta kule oranı, hasar payı, ölüm medyanı).
2. **Hafta 2:** Adım 0.a (Tarif taşıma) **+** yeni harita geometrisinde test → **Playtest 10 gerçek koşu** (yeni hesap + deneyimli) → "Tarif yerleştirme süresi < 30 sn", "İlk 5 dakika strateji kararı ≥ 3" ölç.
3. **Hafta 3:** Adım 3 (Tempo: 8/9/10 dalga) + Adım 4 (Karmaşıklık kapısı: mağara/kervan/lanet **açık** ama **basit versiyonla** — örn. mağara = "rün seç + graft yap", kervan = "taş ver + rün al") → **Bot + Playtest** ile 25-35 dk hedef.
4. **Hafta 4:** Adım 1 (Tehdit rozeti + Dalga sonu 2 bulgu) — **Artık anlamlı** çünkü dalga sayısı az, düşman tipi ritmi belli, harita geometrisi karar verdiriyor.
5. **Hafta 5+:** Adım 5 (Meta: Rün Ocağı / Kader Desteği) — **Koşu içi ekonomi ve tempo kanıtlandıktan SONRA**.

---

## Kaynaklar

[1] Subset Games, *Into the Breach Design Postmortem* (GDC 2019) — telegraphed attacks, deterministic combat, "least bad" decisions, Power Grid fail-state. https://media.gdcvault.com/gdc2019/presentations/Into%20the%20Breach%20Postmortem%20Final.pdf  
[2] Rocket Jump Technology, *Rogue Tower* (Steam 2022) — tower persistence, path lengthening, meta XP tree. https://store.steampowered.com/app/1843760/Rogue_Tower  
[3] GrizzlyGames, *Thronefall* (Steam 2023) — day/night cycle, minimalist TD, 3 tower types from night 1. https://store.steampowered.com/app/1736210/Thronefall  
[4] Toukana Interactive, *Dorfromantik* (Steam 2021) — no locked core mechanics, 30-40 min sessions, minimalism pillar. https://www.digitaltrends.com/gaming/dorfromantik-interview  
[5] Mega Crit, *Slay the Spire* (2019) — Act 1 boss ~30 min, full card pool unlocked, ascension = variety not power. https://store.steampowered.com/app/646570/Slay_the_Spire  
[6] Ironhide Game Studio, *Kingdom Rush* series — tower roles (Barracks block, Mage shred, Artillery splash), star upgrades. https://kingdomrushtd.fandom.com/wiki/Upgrades  
[7] Plausible Concept, *Bad North* (2018) — positional micro-tactics, unit roles (pikeman beach, archer hill, warrior inland), houses = cash + heal. https://www.rockpapershotgun.com/bad-north-and-the-golden-age-of-micro-tactics  
[8] Supergiant Games, *Hades* (2020) — Mirror of Night (stat ladder), God Mode (+2% DR per death, cap 80%), weapon Aspects = variety. https://inverse.com/gaming/hades-god-mode-interview  
[9] poncle, *Vampire Survivors* (2022) — PowerUps (account-wide stats, +100% refundable), run-in weapon evolution = core fun. https://jboger.substack.com/p/the-secret-sauce-of-vampire-survivors  
[10] RuneCraft playlogs (3 runs, 6 Dec 2026) — `tests/artifacts/playlogs/run_2026-12-04_01-45-13_seed19234_map1.md` ve diğerleri.
