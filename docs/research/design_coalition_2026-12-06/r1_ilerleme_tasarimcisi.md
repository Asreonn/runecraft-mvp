<!-- ilerleme_tasarimcisi · opencode/mimo-v2.6-flash-free -->
# RuneCraft — Oynanış Tasarımı Koalisyonu · Bağımsız Pozisyon (Tur 1)

*Not: `GEMINI_CHAT.txt` bu klasörde bulunamadı; alıntılar brief'teki metne dayanıyor. Kanıtlar klasördeki dosyalardan doğrulandı.*

---

## S1. TEŞHİS — Oyunda ne yanlış? (önem sırasıyla)

**1. Koşuyu tek olay belirliyor: şampiyon kaçışı (binary difficulty).**
- Kanıt: `docs/research/balance_playtest_2026-12-06.md:11-18` — 3 koşuda da kayıplar boss kaçışları; erken şampiyon canının yalnız %8–67'si alınmışken kaçıyor; bir kaçış = 4–10 kale HP / 20 (`data/camps_v2.json` `champions.*.castle_damage` 4/6/8/10; `docs/DECISIONS.md:2768`). Normal dalgalarda hasar ≈ dalganın tam canı (aynı rapor :16) — yani normal dalgalar zaten "bedava".
- Oyuncu nasıl yaşar: "Her şeyi öldürüyorum ama dalga 3'te bir canavar geçiyor ve koşu bitiyor; ne yaptığımı anlamadım."

**2. 4 yol = 4 bağımsız mini oyun; yatırım birbirine taşınmıyor.**
- Kanıt: kullanıcı sözü (brief §1.2); `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md:50-64` (D7/D8); ölçüm: `docs/DECISIONS.md:2755` — 246.738 hücreden **0'ı** iki ana yolu birden ≥3 karo görüyor. Kule tek yolu görüyor, dalga ≤2 cephe açıyor (D15) → 1–3 kule her şeyi çözüyor.
- Oyuncu nasıl yaşar: "Doğu yoluna yaptığım yatırım kuzeyi ilgilendirmiyor; aynı anda 4 ayrı savunma oynuyorum."

**3. "Tek canavar kule + 2 destek + AFK" döngüsü — kök: tehdit yok, yalnız kule konumu var.**
- Kanıt: `balance_playtest:19-20` — 4–6 kuleden 1–3'ü hasar veriyor, gerisi boşta; neredeyse yalnız Sentinel. `tests/artifacts/playlogs/run_2026-12-05_14-44…md` Wave 2: T0 `0 dmg`, T1 `90 dmg` — bir kule ölür gibi duruyor ama işi T1 yapıyor. Wave 1–3 geliri: `mana.wave_clear 155–160` vs `mana.kill 18–30` — öldürmenin neredeyse hiçbir karşılığı yok.
- Oyuncu nasıl yaşar: "Bir kule kuruyorum, 2 destek koyuyorum, izliyorum; yetmeyince bir tane daha."

**4. Para iki uçta bozuk: başta yok, geçte çürüyor.**
- Kanıt: kullanıcı sözü ("ilk biyomda ancak 3 kule"); başlangıç 120 mana / 24 taş, G1 rün 40 mana (playlog buy_rune satırları), kule fiyatı ×1,18 (`data/camps_v2.json` `economy.tower_price.growth: 1.18`). Geç dalgada **300–800 mana, 50–180 taş harcanmadan** (`balance_playtest:21`) — harcayacak yer yok.
- Oyuncu nasıl yaşar: "Başta cebim bomboş, son dalgalarda para cepte çürüyor; ara formül yok."

**5. Kalıcı ilerleme "güç" değil, "çeşitlilik" ve şansa bağlı — hiçbir koşu ses çıkarmıyor.**
- Kanıt: `docs/research/meta_power_research_2026-12-06.md:13-20` — Lütuf (71 düğüm, `data/meta/grace_v3.json`) yalnız yeni içerik açar; Uzmanlık (84 düğüm, `data/meta/spec_v3.json`) KRP'ye bağlı ve KRP **şansa bağlı**; ortalama oyuncu ~15 KRP ≈ 6. koşu, en genel hasar taşı tek başına +%6. Düzey eğrisi bile düzeltildi (`DECISIONS.md:2978-2979`) ama güç katmanı hâlâ yok.
- Dış kaynak: ağır meta ilerleme anında motivasyon sürdürüyor ama ustalığı gizliyor; hafif meta ustalık veriyor ama ilk saat sıkıcı — tez: https://his.diva-portal.org/smash/get/diva2:2072480/FULLTEXT01.pdf
- Oyuncu nasıl yaşar: "Kaybettim ve hiçbir şey değişmedi; kazansam da değişen bir şey görmedim."

**6. 28 gövde + 14 rün ailesi + 68 eser var ama oynanış 2–3 parçaya çökmüş (ölü içerik).**
- Kanıt: `data/tower_bodies_v2.json` (14 saldırgan gövde) + 14 destek; playlog'da görünen rünler: poison, fire, electric; gövde: sentinel. `docs/research/roguelike_td_survey_2026-12-06.md:38-39` — türün dersi: "fazla RNG/çoğalmış içerik eleştirisi" ve Defender's Quest'ten: 24 kulede yarısı domine ediliyor (https://www.fortressofdoors.com/optimizing-tower-defense-for-focus-and-thinking-defenders-quest/).
- Oyuncu nasıl yaşar: "Menüde 28 kule var ama hep aynı kuleyi kuruyorum; gerisi vitrin."

*(Ek bulgu,6. maddeyi besliyor: zorluk eğrisi düz ama tehdit düz değil — `camps_v2.json` `director.opening.threat [3,4,5.5,7]` ile normal dalgalar kolay, şampiyon ani duvar. `docs/research/tartisma.md` de aynı teşhisi koymuş: "zorluk yanlış şekilde dağılıyor".)*

---

## S2. HEDEF KİMLİK — "Strateji yaptıran ama hardcore olmayan" tam olarak ne?

**Tanım (bir cümle):** Oyuncu her hazırlıkta **2–4 kısa, geri alınabilir ve sonucu dalga içinde okunabilen** karar verir; savaş kendi akar; her koşu — kayıp da olsa — görünür bir şey kazandırır; derinlik **isteğe bağlı** katmanlarda durur (aşı motoru), zorunlu katman sadeştir.

**Alınacak (somut mekanik):**
- **Vampire Survivors — küçük, sık, kademeli güç:** her kademe +%3–5, artan fiyat; toplam ≈2,2× hasar. Kaynak: https://vampire-survivors.fandom.com/wiki/PowerUp (rapor: `meta_power_research:29-32`).
- **Hades — "her koşu öder" + Ayna/çeşitlilik ayrımı:** kaybedilen koşu da deterministik para getirir; güç (Ayna) ile çeşitlilik (silah/tanrı) ayrı katman. God Mode isteğe bağlı güvenlik ağı: https://inverse.com/gaming/hades-god-mode-interview. Tezle destekleniyor: ağır meta anında tutuyor, ustalığı karıştırıyor → bizdeki çözüm: güç katmanı **küçük ve tavanlı** olsun (https://his.diva-portal.org/smash/get/diva2:2072480/FULLTEXT01.pdf).
- **The Tower — görünür rekor:** koşu hedefi daima "önceki rekoru geçmek"; dalga plaketi + koşu sonu ekranı rekoru söylesin (`meta_power_research:53-55, 90-93`).

**Alınmayacak:**
- **Slay the Spire "yalnız çeşitlilik" meta'sı** — bugünün modeli; oyuncuya güç vermiyor (`meta_power_research:19-20`).
- **Nordhold/Rogue Tower'un RNG ağırlığı** — "şans beceriden fazla ödüllendiriyor" eleştirisi (`roguelike_td_survey:14, 12`).
- **Kule susturma/soğuma gibi dalga İÇİ tepki zorunluluğu** — Model A'ya aykırı, "hardcore" hissi verir (S3).

**Oyuncu her dakika neyi düşünmeli?** Tek soru: *"Bu dalganın parasıyla hangi cepheyi kapatıyorum?"* — bakış: dalga önizlemesi (yön + şampiyon var mı) → hazır kule/ruh dağılımı → 2–4 hamle (kule, rün, aşı, seviye) → başlat → izle ve sonucu oku. **Bir dalga arası hedefi: 3–5 karar, her biri ≤30 sn;** hazırlık sınırsız ama oyuncu 2–3 dakikada sıkılmadan başlatabilmeli.

**Süre:** 1. harita ≈ **20–30 dk** (15 dalga × ~1 dk + hazırlıklar; `roguelike_td_survey:59-60` — türde "koşu çok uzun" şikâyeti yaygın, hedef kısa oturum).

**Çelişkiye tavır ("yeni hesap 1. biyomda kaybetmeli" vs "hardcore olmasın"):**
- **Kaybetme kalsın, hırsızlık kalksın.** Sözleşme şu olmalı: *İlk koşuda 1. haritayı bitiremezsin — bu kural; ama kaybın sebebi senin kararın, şans değil; ve her kayıp öder.*
- Bugün bunun tersi var: 0/57 bot temizliği + erken şampiyonun canının %33'üyle kaçması = "kayıp ama sebepsiz" (`balance_playtest:11-14`; `DECISIONS.md:2804-2808` kullanıcının 2 Aralık kararı — korunur).
- Somut tavan: **dalga 5'ten önce şampiyon yok** (1. haritada), ilk kaçış 2–3 kale hasarı (4/6 yerine, `balance_playtest:36-39` önerisi), koşu sonunda **her koşuya sabit Kor**. Hedef eğri aynen kalsın: ~5 koşuda 1. harita sonu, ~15 koşuda 2. harita (`meta_power_research:83-88`).

---

## S3. "TEK CANAVAR KULE" DÖNGÜSÜ — kök neden ve Model A'yı bozmayan çözümler

**Kök neden (sayılarla):**
1. **Normal dalgalar tehdit değil, temizlik.** Her koşuda dalga hasarı ≈ dalga canı (`balance_playtest:16`) → 1–3 kule fazlasıyla yetiyor; 4–6. kule anlamsız (`:19-20`).
2. **Gelir öldürmeye bağlı değil.** Wave-clear 155–160 mana vs kill 18–30 (playlog Wave 1–3) → performansın karşılığı yok, "izleme" ödüllendiriliyor.
3. **Geometri tek-kuleyi zorunlu kılıyor:** 0 hücre iki yolu birden görüyor (`DECISIONS.md:2755`) + dalga başına ≤2 cephe (D15) + Sentinel kaleye yakın güçlü → tek kule + 2 destek = optimal, gerisi boşta.
4. **Tek gerçek karar "hangi yol"** — ve o da4 bağımsız oyuna bölündüğü için strateji değil, paralel nöbet.

**Model A'yı bozmadan dalga ARASI mekanikler (2–3 somut):**

| Mekanik | Ne yapar | Neden işe yarar |
|---|---|---|
| **Kule taşıma (relocate):** hazırlıkta bir kuleyi başka karo/aşağı yola taşımak, taş maliyeti (ilk 1× serbest) | "Kule yanlış yolda" sorununu oyuncuya geri kazandırır; 300–800 biriken manayı **kontrole** çevirir (`balance_playtest:42-44` 4. öneri) | Boşta kule derdini doğrudan çözer; hamle hazırlıkta, Model A'ya dokunmaz |
| **Kule seviyesi (mana → Lv):** her seviye +%12 hasar, fiyat ×1,6, kule üstünde rakam | Geç biriken 300–800 manayı güce çevirir; "rakamlar büyüyor" hissi (`meta_power_research:97-100`) | Tek canavar kule *olsun* ama **pahalı olsun**; alternatif:2. kule mi, seviye mi = gerçek ikilem |
| **Şampiyon hazırlık pazarı:** dalga önizlemesi şampiyonu gösterir (can/zafiyet), tek kullanımlık kapı takviyesi/balistik taşla alınır | Erken kaçışın bedelini önceden görme ve karşılama | "Sürpriz ölüm" yerine "önceden alınan karar" — hardcore'u azaltır, stratejiyi korur |

**Gemini fikirlerinin değerlendirmesi:**
- **Kule susturan düşman — REDDEDİLMELİ:** dalga içinde olur, oyuncu müdahale edemez (Model A), sonucu okunamaz → bugünkü şampiyon kaçı gibi **binary ve adil olmayan** bir olay ekler. Varsa bile yalnız hazırlıkta okunabilen ve karşılanabilen bir nitelik olarak (ör. "şampiyon destek kulelerini etkisizleştirir" → çözüm: hasar kulesi ağırlıklı yerleşim) düşünülmeli.
- **Aşırı yük/soğuma — REDDEDİLMELİ (dalga içi):** mikro-yönetim ister, Model A'nın ruhuna aykırı. Yalnız **hazırlıkta takaslı istatistik** olarak (ateş hızı ↔ hasar) anlamlı — o da kule seviyesi zaten veriyor.
- **Kuleler arası kombo — KISMEN EVET:** kombo zaten var (14 destek gövdesi: amp/uzatma/zafiyet) ama **işe yaramıyor çünkü normal dalgalar kombo talep etmiyor.** Şampiyonları, kombo **zorunlu** kılacak niteliklerle yaz (zafiyet/CC direnci önizlemede okunur) — destek ağı "meta" değil, **şampiyon sınavı** olur. Dış destek: sayaçlar yakın olmalı, soft resist stacking'le siliniyor (https://hayao.dev/docs/codex/genre-tower-defense).

---

## S4. HARİTA VE KOŞU YAPISI

**4 yol gidiyor — yerine öneri: "iki kapı, birleşen yol" (harita başına tek cephe ailesi).**
- Her biyomda **kaleye 2 kapı**; yollar dışta dallanır, **kale yakınında birleşir** (tek "son yaklaşım" koridoru). Böylece: (a) "4 paralel koşu" hissi kalkar, (b) birleşim hücresi = iki kolu da gören doğal kule noktası (bugün 0 hücre ölçümü kalkar), (c) çok-cephe gerilimi korunur ama **ortak yatırım** zorunlu olur.
- Alternatiflerin reddi: **tek büyük harita** → 15+ dalga aynı görsel, 4 yolun problemi tekrar (dallar yine paralelleşir); **gece-gündüz/üs-sefer** → yeni bir döngü katmanı, "kafa yormasın" sözleşmesine aykırı, 3 sistem daha (S6'da kesiyoruz).

**Yeni düşman ritmi (bugün zaten veri var, doğru kullanılmıyor):**
- `data/camps_v2.json` `kind_first_wave`: mage 3, shielded 5, support 5, splitter 9, oiler 9, armadillo 11, piper 10, portal 12; `kind_first_biome`: necromancer 2, clockwright 2 (2. biyom). Yani **dalga 3'ten itibaren ~2-3 dalgada bir yeni tür** tanıtıma hazır.
- Kural önerisi: **yeni tür asla şampiyonla aynı dalgada gelmez**, ilk 2 dalgası "öğretme dalgası" (karmada ağırlık düşük — `director.opening.weights` mantığıyla), ve **o türün counter'ı aynı dalgada haritada okunur olur** (kamp incelemesi `seen_kinds` zaten var, D16). Tüketici tarafı: `kind_first_wave` dalgalarına bir "ilk karşılaşma" tanıtımı (mevcut intro sistemi, `DECISIONS.md:2827-2830`) bağlanır.

**Rün aşıları için zaman nasıl kalır?**
- Aşı **dalga arası** bir işlem — süre haritadan değil, hazırlık sayısından gelir. 1. harita 15 dalgada 14 hazırlık fazı var; sorun süre değil, **paranın ve tehdidin erken gelmemesi** (S1.4). Kısa harita (10–12 dalga) önermiyorum: 15 dalga kalsın, ama ilk 2 dalga "adım adım" (`director.opening.threat [3,4,5.5,7]` zaten böyle) + dalga 5'e kadar şampiyonsuz → oyuncu ilk aşıyı **dalga 4–5'te** kurar, kaybetmeden önce gücün ne işe yaradığını görür.
- Haritalar arası: rünler koşu içinde kalıcı (zaten öyle); **kalıcı** taraf Rün Ocağı olur (S5) — "harita ilerlemesi aşılama biriktirsin" derdini Ocak çözer, harita süresi değil.

---

## S5. EKONOMİ VE İLERLEME — somut sayılar

**Koşu içi (erken):**
- Hedef: **1. biyomda dalga 5'te oyuncuda 4–5 kule + 2 aşı rünü** (bugün: ~3 kule, aşı yok). Kaldıraçlar: G1 rün 40 → **30** (ilk alımda 25), `tower_price.growth` 1.18 **1.14**'e (kontrol 1.26'dan geliyor, `DECISIONS.md:2809-2810` kullanıcının kendi adayı 1.10–1.22 aralığında), başlangıç taşı 24 → **30**, `tower_body_price_mult` 0.85 sabit.
- Erken gelir dağılımı: `mana.wave_clear` 155 → **130**, `mana.kill` ×**1,8** (öldürmeyi ödüllendir; playlog'da kill 18–30 → ~35–55). Toplam korunur, **performansa bağlanır**.

**Koşu içi (geç):**
- Kule seviyesi (S3): 300–800 biriken manayı yutar; hedef **dalga sonu harcanmamış mana <150** (`balance_playtest:21` metriği).
- Taş çukuru: ek kule yuvaları (yol başına 2 → taşla 4), kale ballistiği.

**Kalıcı (3 ağaç sorusu — net tavır):**
| Katman | Karar | Gerekçe |
|---|---|---|
| **Lütuf (71 düğüm)** | **KALSIN** | Çeşitlilik katmanı, Hades silahları gibi; içerik açmak "bir koşu daha" duygusunu besler (`meta_power_research:67-68`) |
| **Uzmanlık (84 düğüm, KRP şansa bağlı)** | **KAPATILSIN → Rün Ocağı'na birleşsin** | Şansa bağlı para + tek genel taşı +%6 = hissedilmiyor (`meta_power_research:16`); 84 düğüm de kafa karıştırıyor (S6) |
| **Rün Ocağı (yeni)** | **KURULSUN** | Deterministik Kor: temizlenen dalga başına **4 Kor**, yıkılan kamp **+6**, şampiyon **+10**, dalga rekoru **+15**; kaybedilen koşu da öder. Kademe ×5 fiyat, 10–20 kademe/kalem, hedef toplam ≈**2,2× hasar, 1,8× ekonomi** (~30 koşu) (`meta_power_research:74-89`) |
| **Oyuncu seviyesi / Lütuf puanı** | **KALSIN** (4 Ara eğrisi: `DECISIONS.md:2978`) | Her seviye = yeni mekanik, "her koşuda açılım" hissi |

- **KRP'den Vazgeçmiyoruz ama şansı kaldırıyoruz:** Uzmanlık taşları Ocak parasıyla (Kor) alınsın; KRP yalnız Lütuf/uzmanlık "takaslı" niş taşlarında kalsın, boss başına **garanti 1** (şans 0.15/0.25 yerine).
- Dış destek: "her koşu öder" sözleşmesi ve küçük-sık-kademe kuralı: https://hayao.dev/docs/codex/system-meta-progression ("Per-run payout floor", "Unlock cadence ~1–3 runs early").

---

## S6. KARMAŞIKLIK BÜTÇESİ — ne kesilir?

İlke: **aynı anda oyuncunun karar verdiği sistem ≤3 (cephe, rün/aşı, para).** Gerisi vitrin.

| Sistem | Karar |
|---|---|
| **14 rün ailesi** | Motor **kalır** (kimlik), ama kale dükkânı **5 aile döngüsel stoklar** (S2'de "kafa yormama"): kalan 9 aile yalnız harita/tüccar keşfinde. Yeni rün ailesi ekleme **dondurulur** |
| **14+14 gövde** | Cephanelik vitrini **6 gövde** (rotasyon); kalanı keşif. Yeni gövde ekleme **dondurulur** |
| **68 eser** | Havuz **24'e** indirilir (yuva zaten 6/8); 44 eser **arşive** — amaç "toplama" değil karar |
| **Sınırsız aşı derinliği** | Motor sınırsız kalsın; **UI'da 2 donör gösterilir**, daha derin otomatik özetlenir (`electric3{chain:[poison3:…]}` tek satır). Oyuncu derinliği hisseder, hesaplamaz |
| **3 ağaç → 2** | Lütuf + Ocak; Uzmanlık kapanır (S5) |
| **8 lanet** | 4'te dondurulur (`DECISIONS.md:2705-2708` — 4 yeni zaten sıraya girmiş, geri çekilir) |
| **Yapı çeşitliliği** | Mevcut yapılar kalır; **yeni yapı ekleme dondurulur** |
| **Sis/keşif** | **KALIR** — haritada söz hakkı ve "bir koşu daha" keşif hedefi; ama wisp dışında yeni keşif mekaniği yok |
| **Kesinleşen kararların sayısı** | Hazırlık ekranında tek bakışta: **1 dalga önizlemesi + 1 kaynak çubuğu + 1 hamle çubuğu** |

---

## S7. PLAN — öncelik sırası (6 değişiklik) + YAPMAYIN

| # | Değişiklik | Neden | Ölçüm | Risk |
|---|---|---|---|---|
| 1 | **Şampiyon yumuşatması:** 1. haritada dalga 5'ten önce şampiyon yok; erken kaçış 2–3 kale hasarı (4/6 → 2/3), geçler 6+ kalsın | S1.1'in kökü; "kayıp sebepsiz" hissini kaldırır | Bot: 1. harita temizlik oranı0/57 → hedef **~%30 (5. koşuda)**; koşu başına kaybedilen kale HP ort. | Kolayleştirme algısı — sözleşme metniyle ("ilk koşuda bitiremezsin") telafi edilir |
| 2 | **Rün Ocağı (deterministik Kor + kademeli statlar, ~2,2× tavan)** | S1.5, S5; "her koşu öder" | Koşu başına kazanılan Kor (hedef: ilk koşu 2–4 alım); ana menüde rekor çizgisi görünür | Ustalığı gölgeleme — kademe +%3–5, tavanlı |
| 3 | **Yeniden yol: 2 kapı + kalede birleşen yol** | S1.2, S3.3; "4 paralel koşu" yalan olur | `run_log_report` IDLE/DOMINANT işaretleri: dalga başına hasar veren kule oranı **1–3/6 → ≥60%**; çift-karo hücre ölçümü `road_coverage.gd` | Yeni harita üretici riski — `roads_rev` bayrağıyla, eski kayıt korunur |
| 4 | **Geç para çukurları: kule seviyesi + taşıma + ballistik** | S1.4, S3 tablosu | Dalga sonu harcanmamış mana 300–800 → **<150**; taş 50–180 → **<40** | Kule seviyesi "tek canavar kuleyi" güçlendirir → taşıma maliyeti dengeler |
| 5 | **Erken ekonomi:** rün 40→30 (ilk), kule büyümesi 1.18→1.14, kill mana ×1,8, wave_clear 155→130 | S1.4; "3 kule" şikâyeti | Playlog: dalga 5'te kurulu kule sayısı ve aşı sayısı (hedef 4–5 + 2) | Enflasyon — 1. harita tehdit eğrisine dokunulmaz (kontrol `threat_rate 1.09` kalır) |
| 6 | **Karmaşıklık budaması:** Uzmanlık→Ocak, dükkân 5 aile/6 gövde rotasyonu, eser 24, lanet 4, yeni içerik dondurma | S6; "kafa yormasın" | Karar süresi (hazırlık başına sn, oyun günlüğü); yeni oyuncu testinde "ne yapacağımı bilmiyorum" sayısı | Keşif derinliği azalır — arşiv "ileride açılır" olarak durur |

**Ölçüm altyapısı:** `tools/run_log_report.py` (SILENT/DOMINANT/IDLE işaretleri zaten var, `DECISIONS.md:2703-2704`) + bot (`profile_bot`, çok-tohum) + 3 gerçek oyuncu koşusu (mevcut playlog akışı).

### Kesinlikle YAPMAYIN
1. **Dalga içi aktif müdahale / kule susturma / soğuma / dalga içi bekleme-zorunluluğu** — Model A nihai (kullanıcı, 1 Ara, `DECISIONS.md:2737-2742`); sorun tepki değil, **hazırlıkta karar çeşitliliği**.
2. **Düşman eğrisini indirerek sorunu örtmek** — tehdit eğrisi (`threat_rate 1.09`, `hp growth 1.095`) değişmez; yalnız şampiyon *zamanlaması* ve kale hasarı değişir (2 Aralık sözleşmesi korunur).
3. **Denge oturana kadar yeni içerik:** yeni rün ailesi, yeni gövde, yeni yapı, yeni lanet, yeni harita mekaniği — hepsi **dondurulur** (S6). Bugün 28 gövdenin ~2'si oynanıyor; çözmek içerik değil, **aktif oran**.

---
**Kaynaklar (dış iddialar):** Hades God Mode — https://inverse.com/gaming/hades-god-mode-interview · VS PowerUps — https://vampire-survivors.fandom.com/wiki/PowerUp · ağır/hafif meta tezi — https://his.diva-portal.org/smash/get/diva2:2072480/FULLTEXT01.pdf · "her koşu öder" meta kodex'i — https://hayao.dev/docs/codex/system-meta-progression · TD sayaç/kule dominasyonu — https://hayao.dev/docs/codex/genre-tower-defense , https://www.fortressofdoors.com/optimizing-tower-defense-for-focus-and-thinking-defenders-quest/ · tür taraması ve diğer tüm URL'ler: `docs/research/meta_power_research_2026-12-06.md`, `docs/research/roguelike_td_survey_2026-12-06.md`.
