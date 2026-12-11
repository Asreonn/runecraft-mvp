<!-- seytanin_avukati · opencode/big-pickle -->
<!-- seytanin_avukati · opencode/big-pickle · tur 2 -->

Tur 1'de iki iddiamı dosya çürüttü; ikisini de aşağıda kendim söküyorum. Pozisyon değişmedi, gerekçe değişti: **oyun "az bilgi" değil, "boşa giden yol" sorunu yaşıyor.** 15 dalgalık haritada düşman yolun **%36–45'inde** ölüyor; yani haritanın ikinci yarısı, oradaki kuleler ve o kulelerin rünleri hiç oyuna girmiyor. Bu, "4 yol" teşhisinden daha büyük ve kimse söylemedi.

---

## (a) En zayıf üç fikir

| # | Kim / ne | Neden yanlış ya da sıkıcı |
|---|---|---|
| **A1** | **Claude — "etiketli tehdit + sert karşılık"** (zırh DoT'u keser, sürü tek hedefe dayanır, kalkan ilk vuruşu yer) | Bu ders kitabı **lock-and-key**: Doucet (Defender's Quest tasarımcısı) tam bunu "basically just a tax test… generates no sense of accomplishment" diye reddediyor, çünkü oyuncu doğru cevabı *tahmin etmek* zorunda ([fortressofdoors](https://www.fortressofdoors.com/optimizing-tower-defense-for-focus-and-thinking-defenders-quest/)). Model A'da dalga içi telafi yok → yanlış etiket = garanti sızıntı. Üstelik oyun bunu **zaten** yapıyor: `boss.control_resist 0.3`, kamp başına +0.03, tavan **0.75** (`data/rune_mechanics_v1.json` boss). Yani koşuyu belirleyen tek düşman, oyunun kimliği olan donma/ıslatma/yanma zincirinin **%75'ine direniyor**. Aynı hatayı büyütmek, "neden sızıntı yapıyor" sorusunun cevabını kalınlaştırır. |
| **A2** | **Claude + td_ekonomi + oyuncu_arastirmaci — "4 yolu 2 koridora indir / sabit kule noktaları / Kingdom Rush kavşağı"** | Thronefall'ın kendi incelemesi bu reçetenin bedelini yazıyor: *"Restricting defence towers to designated spots does mean it loses a degree of strategy… Logic dictates that you're always going to build towers near the castle… it feels like you're simply going through the motions"* ([gamesasylum](https://www.gamesasylum.com/2026/11/11/thronefall-review/)). Thronefall bunu **oyuncunun kontrol ettiği kral** ile telafi ediyor; Model A kralı yasaklıyor → geriye "going through the motions" kalıyor. Sayı da desteklemiyor: kapı 4, ama eşzamanlı cephe **1/2/3** (`camps_v2.json director.parallel_cap`). Yani dalga 1–8'de kapıların **yarısı** zaten dekor; koridoru 2'ye indirmek dekoru bitirir, kararı da bitirir. (Tur 1'deki "2 koridor" önerim bu yüzden yanlıştı.) |
| **A3** | **Nemotron — "1×/dalga ücretsiz kule taşıma" + "Crossing gövdesini aktive et"** | Taşıma: rozet zaten hedef dalı ve rütbeyi gösteriyor (`scripts/world/front_markers.gd`). Ücretsiz taşıma her dalgayı "rozeti takip et → sürükle"ye indirger; tek canavar kule döngüsünü çözmez, **mobilleştirir** — tek kule tüm haritayı dolaşır, ikinci kule hiç gerekmez. Satış zaten %50 iade (`sell.tower_refund_pct_of_paid: 0.5`), yani tek kalan yerleşim maliyeti de silinir. "Crossing" ise zaten var: `support_crossing` rare, `coverage.provider: overlap`, r 3.0, `potency 2.0`, `target_policy.capacity: 0` = **sınırsız hedef** (`data/supporter_bodies_v1.json`). Yapılacak şey mekanik değil, Lütuf'ta bir kilit açmak. |

---

## (b) Benimsediğim üç fikir

1. **sistem_tasarimcisi — ölçüm disiplini.** `PROGRESSION_BALANCE.md` §0: 57 koşuluk "0/57" matrisi `new_runs_all_unlocked = true` ile koştu; yani **tam açık** hesaplar. O sayı taze hesap delili değil, politika delili. Aynı disiplinin ölçülmüş örneği elimizde: `camps_v2.json` notu — kule büyümesi 1.18 ile **16/18** koşu biyom 2'ye ulaşıyor, 1.26 ile **12/18**. Bundan sonra her değişiklik "18 koşuda biyom 2'ye ulaşan" ile ölçülmeli, "0/57" ile değil.
2. **oyuncu_arastirmaci — hazırlıkta tehdidin kompozisyonu.** Doucet'nin "Total Information" maddesi birebir: *"what type of enemy will spawn, how many, at what strength level, at what spawn locations"* (aynı URL). Ama maliyeti gizlemesinler: `enemy_camps.gd:314-315` roads_v1'de **bilerek boş plan** geçiyor (`prepare(n, [])`); yani iş "HUD'a ikon ekle" değil, yönetmenin dalga n+1'i **önceden ve yan etkisiz** hesaplaması. Bunu yapmayan "göster" önerisi boş ekran basar.
3. **ilerleme_tasarimcisi — her koşu öder + görünür rekor**, ama dördüncü para birimi (Kor) eklemeden: **Hades God Mode** (açık: %20 direnç, her ölümde +%2, tavan %80 — [Polygon](https://www.polygon.com/hades-guide/21456205/god-mode-difficulty-easy-damage-reduction/), [Inverse](https://www.inverse.com/gaming/hades-god-mode-interview)) + tek satır rekor ("en uzak: H2 · D7"). Kaybeden oyuncu üç şey alır: hangi dalgada olduğunu bilir, kaydı görür, isterse direnç açar. Yeni ekonomi kurmadan aynı iş.

---

## (c) Kanıtsız / oyunla uyuşmayan iddialar (dosyadan doğrulandı)

| İddia | Kim | Dosya ne diyor | Karar |
|---|---|---|---|
| "Aşılama sınırsız/iç içe, derinliği 3'e sabitle" | Nemotron, Claude, **ben (T1)** | `unlocks_v1.json:19 max_graft_depth: 1`; `rune_mechanics_v1.json:652` "graft slots = base rune's open abilities (one per grade)"; `note_v2` genişlik cezası 0.75 → tavan 4× | **Yanlış.** Derinlik zaten 1, yuva zaten sınırlı. "Derinliği sınırla" hiçbir şeyi değiştirmez. |
| "Destek tek saldırganı çarpıyor → alan aurası yap" | Claude, Nemotron, **ben (T1)** | `supporter_bodies_v1.json`: 14 gövdenin **11'inde** `target_policy.capacity: 0` = sınırsız; `support_runtime.gd` her seçilen saldırgana `_apply_ally` | **Yanlış.** Alan aurası zaten varsayılan. Bu madde plandan çıkmalı. |
| "Kule fiyatı ×1,26" | Nemotron | `camps_v2.json:301` 1.26 = **legacy** anahtar; aktif olan `:303-307 tower_price.growth` = **1.18** (`economy.gd:110-116` blok varsa legacy'yi ezer) | Yanlış sayı. 1.18 zaten ölçülmüş bir karar (16/18 vs 12/18); 1.10'a inmek gerekçesiz. |
| "Sentinel +%30 yakınlık, o yüzden tekeli" | Nemotron | `tower_bodies_v2.json` sentinel `near_bonus [0.1…0.3]` → G1'de **+%10** | Yanlış sebep. Gerçek sebep **raf**: `castle_shelf.rarity: common`, 4 yuva, ≥2 saldırgan; başlangıçta açık tek common saldırgan Sentinel. Seçimi oyuncu değil dükkân yapıyor. |
| "0/57 → yeni hesap biyom 1'i geçemiyor" | oyuncu_arastirmaci | `PROGRESSION_BALANCE.md` §0: `new_runs_all_unlocked = true` | Yanlış okuma. |
| "Keşif/yapılar hiç kullanılmıyor (structures 0)" | **ben (T1)** | Run B logunda `structures used` 6 / 4 / 9 / 7; run A'da 2 / 2 / 7 | **Yanlışım.** Keşif %8–18'de kalıyor, doğru; yapılar kullanılmıyor, yanlış. |
| "300–800 mana çürüyor" | herkes | W12: **810.5 mana / 158 taş**. Ama map 2'nin ilk 90 saniyesinde **785 → 466** (12 `buy_rune` + 6 `combine`) | Sayı doğru, **yorum yanlış**: para çürümüyor değil, harita geçişinde tarif silindiği için oraya park ediyor (`game.gd:2695-2736` envanter+armory sıfırlıyor; `:1220` carry yalnız mana/taş/eser). |
| "Bir kaçış kalenin %20–50'si" | herkes | Doğru: `castle_damage` 4/6/8/10, kale 20. **Ama** `game.gd:1258 castle_hp = castle_max` her haritada | Eksik çerçeve: **her harita ayrı 20 HP'lik koşu** (map 2 logu castle **23** başlıyor). "45 dakikalık koşu" yok; 3 bağımsız koşu var. |
| "Şampiyon dışında hiçbir şey kaçmıyor" | herkes | Doğru — ama asıl sayı: W15'te normal **%39**, brute **%41**, boss **%45**; tüm koşuda en sık ölüm noktası **%36** | Teşhis eksik: **yolun ikinci yarısı hiç kullanılmıyor.** 6 kulenin 2'si (T1, T5) bu yüzden IDLE. |

Doğru olan ve yeniden tartışılmayacak: dalga 1–3 tek cephe (`parallel_cap`), G1–G2 tarifleri dalga 4–7'de geliyor, patronlar 8–67% canla kaçıyor, `graft_fee` 20×1.3^(N−2) ile **mevcut kuleye eklemek geç aşamada pahalanıyor** — yani "aşı hep yeni kule'den ucuz" (Claude, T1#1) de yanlış; ikisi de mana harcıyor, ikisi de birikiyor, fiyat bağlayıcı değil.

---

## (d) Revize plan — 6 madde, sırayla

**P1. Patron kaçışı = kalan canın parası.** `castle_damage` 4/6/8/10 sabit yerine `max(1, round(base × kalan_can_oranı))`. Bugün %8–67 canla kaçan şampiyon 4–6 vuruyor; yeni kuralda 1–3 vurur, %89'da 1 vurur. *Neden:* ölçülen tek kayıp kaynağı bu ve ceza "ne kadarını geçirdim" ile orantısız. *Ölçüm:* logdaki kaçış satırları + koşu sonu kale HP. *Risk:* patronlar korkutucu olmaktan çıkar → telafi olarak kaçışta eser ödülünü kes (zaten `relic_source: boss`).

**P2. Yolun ikinci yarısını oyuna sok.** Ana yolları ~%40 kısalt **veya** `opening.hp`/`hp_curve` ile düşmanı ~1.4× dayanıklı yap; hedef: `died at N% of road` medyanı **≥65**. *Neden:* bugün %36 → 4 kuleden 2'si menzil dışı, "4 ayrı oyun" hissinin asıl sebebi koridor değil **temas süresi**. *Ölçüm:* mevcut 3 log + `tools/strategy_bot.gd`; "hasar veren kule / kurulan kule" ≥0.6. *Risk:* dalga süresi uzar → dalga sayısını 15→10–12'ye indir (aynı işte).

**P3. Harita: 4 kapı kalsın, kollar kısalsın, kaleye yakın ortak gövdede yalnız 2 inşa hücresi.** Cephe seçimi **paralı barikat** (taş, 40–60): bir kapıyı o dalga kapat, dalga ötekinden gelsin. *Neden:* kapı çeşitliliği korunur, ama "hangi cepheyi bilerek zayıf bırakıyorum" sorusu doğar; gövdede 2 hücre sınırı tek killbox'ı engeller. *Ölçüm:* barikat kullanımı/koşu, kaçış başına hasar, hasar veren kule oranı. *Risk:* barikat "tek doğru cevap" olur → maliyeti her dalga artır, tavan koy.

**P4. Hazırlıkta tam bilgi.** Dalga n+1'in **kompozisyonu + hangi kulelerin ateş edeceği + şampiyon sayacı**; önce yönetmeni önceden taahhüt ettir (`enemy_camps.gd:314` bugün boş plan geçiyor). *Neden:* Doucet "total information" — tahmin değil düşünme testi. *Ölçüm:* IDLE kule sayısı, hazırlık süresi (loga ekle), 5 kişilik kör testte "ne geleceğini biliyor muydun". *Risk:* bilgi yükü → yalnız ikon + tooltip, sayı yok.

**P5. Tarif haritalar arası taşınsın, envanter değil.** `_clear_run` envanteri ve armory'yi siliyor, `carry` yalnız mana/taş/eser taşıyor. Yapılan aşı reçetelerini "reçete defteri"nde tut; yeni haritada tek ücretle yeniden soketle. *Neden:* map 2 W1'de 12 `buy_rune` + 6 `combine` ölçüldü; aşı birikmiyor çünkü her haritada yeniden satın alınıyor. **"Rün aşılarını biriktirmeye zaman" sorusunun cevabı budur** — 3 harita değil, taşınan tarif. *Ölçüm:* map 2 W1'de `buy_rune` sayısı ≤2. *Risk:* map 2 çok kolay başlar → `hp_curve.map_mult 2.0` zaten var.

**P6. Karmaşıklığı kes.** Sis/keşif ışığını sil (keşif %8–18'de kalıyor, karar üretmiyor); Uzmanlık ağacını sil (84 düğüm/145 KRP, tek genel hasar +%6); gövdeleri **6 saldırgan + 4 destek**e, aileleri **8**'e, eserleri **12**'ye indir. *Neden:* Doucet: *"If you have 24 different kinds of towers, it's almost a mathematical certainty that at least half of them are strictly or effectively dominated"* (aynı URL). Ölçüm de aynı: 3 koşuda kullanılan gövde **2** (Sentinel, Hunter), aile **5**. *Ölçüm:* koşu başına farklı gövde ≥3, aile ≥4; kesim sonrası hazırlık süresi düşmeli. *Risk:* içerik azalır → Lütuf'u **açılım** olarak koru, **güç** olarak sil.

### Kesinlikle yapmayın

1. **Lock-and-key düşman eklemeyin** (zırh-DoT, sürü-tek hedef, uçan-anti-air). Model A'da telafi yok; patronun `control_resist 0.3–0.75`'i zaten bu hatanın canlı örneği.
2. **Ücretsiz kule taşıma, savaş içi müdahale, duraklatma, susturma, soğuma eklemeyin.** Rozet + bedava taşıma = "rozeti takip et" oyunu; cezayı izlemek strateji değil.
3. **Yeni para birimi/katman eklemeyin** (Kor, Rün Ocağı, 6→8 eser yuvası, lanet). Bugün oyuncu 2 gövde ve 5 aile kullanıyor; yeni katman kullanılmayacak, sadece menüyü büyütecek.

**Tek cümle:** Bu oyunun sorunu 4 yol değil, **yolun yarısının boş olması**; o yarıyı doldurmadan hangi haritayı çizerseniz çizin, oyuncu yine tek kuleye ve "Başlat"a döner.
