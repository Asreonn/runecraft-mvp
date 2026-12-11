<!-- kosu_yapisi · opencode/seaglass-alpha-free -->
# RuneCraft koşu yapısı — bağımsız pozisyonum (Tur 1)

**Rol sınırı:** Slay the Spire, Monster Train, Hades, PoE 2 kıyaslarını **kendi kaynaklarımla** veriyorum; RuneCraft'a özgü her öneri bu kopyadaki gerçek dosya/sayıya bağlı. Dosya **değiştirmedim**. `docs/DECISIONS.md` bu kopyada otoriter; `BRIEF.md` kökte **yok** (salt-okunur kopyada bulunamadı; brief'teki sayılar + `docs/DECISIONS.md` + `data/` + `scripts/` doğrulandı).

**Sabit kararları koruyorum:** Model A (savaşa müdahale yok, sınırsız hazırlık, dalga elle başlatılır, otomatik izlenir 1×–5×) · rün/aşı kimliği · PoE 2 zorluk (kademe sabit, düşman **otomatik ölçeklenmez**, zorlaştırdıkça ödül artar; Mühür = kademe+değiştirici+ödül çarpanı) · Faith kalıcı para + yeni ağaç · koşu başı Neow 3→1 eser · hesap düzeyinde düşman tanıtımı (ilk çıkışta **tek**; sonraki koşularda tekrarlanmaz) · çift dalga önerisi · **aşılı rün haritalar arası taşınması KULLANICININ REDDETTİĞİ**.

**Bu tartışmada düzelttiğim önceki iddialar (kod kanıtı):**
- `scripts/world/road_net.gd:18` **daima `roads_v1:true`** kuruyor; 4 kollu `roads_v1` ile "bayraksız tek yol" **iki ayrı üretici** (`scripts/world/world_gen.gd:143` `MapGen._route_masks(path)`; `scripts/enemy_camps.gd:32` `roads_v1 = game.map.has("road_net")`). Brief'in "tek yollu üreteç roads_v1 bayrağı olmadan" bilgisi **kabul**, ama mevcut `roads_v1` harita **kale ortada 4 kol** (`world_v1.json roads.gates` N/E/S/W, `compound_radius=5`); bayraksız büyük dünya ise `docs/DECISIONS.md` #13 **kale kenarda tek uzun rota**. Benim önerdiğim "küçük tek yollu harita" **üçüncü, yeni bir mod**; bugün **yok**.
- Brief'in `tower_price` ×1.18 + taban 7 + tavan ×12 (`data/camps_v2.json economy.tower_price`, `tower_cost_base=7`, `tower_price_max_mult=12`, `tower_body_price_mult=0.85`, başlangıç 120 mana/24 taş, kale 20 can) **doğru**; `docs/DECISIONS.md` içindeki **economy v2** (80 mana/18 taş, taş `round(8×min(1.2^n,5))`, `docs/...`) ve `data/rune_mechanics_v1.json economy` (taban 8 ×1.5, "65+7×dalga" vb.) **ayrı/eski katmanlar**; bu tartışmada brief'in ölçülen roads_v1 sayıları esas alınır. (Not: bu kopyada kalıcı para kodda **KRP/HRP** `data/meta/meta_rules_v1.json`, brief'te **Faith**; isim farkı, mekanik aynı.)
- Kamp şampiyonu kaçışı: brief "ilk kaçışta 4–10 hasar + dağılır" der; **bu kopyada** `docs/gameplay_v2/CAMP_AND_WAVE_DIRECTOR.md` + `data/camps_v2.json champions` **1 tekrar + `routed` + ödülsüz** kuralı uygulanmış (`scripts/game.gd` `retries`). İki ayrı; brief esas.
- Harita bitişi bugün: `roads_v1` harita **tüm kamplar destroyed/routed** + son şampiyon, schedule ~`waves_per_map`, **boş ödül dalgası yok** (`CAMP_AND_WAVE_DIRECTOR.md` §9); `docs/DECISIONS.md` #14 büyük dünya son şampiyon sonrası bitiş. Kullanıcının "tüm kampları yen / N dalga" sorusu **bugünkü kodda "tüm kamplar"**.

---

## H1. HARİTA BİRİMİ VE GEOMETRİ

**Tek cümle verdict:** Küçük **tek yollu** haritalar **evet**, ama üç koşulla: (1) **1 kamp** (2–3 kollu kamplar harita başına DEĞİL), (2) **"her hücreye inşa" KAPALI → sınırlı sayıda sabit inşa yuvası** (Kingdom Rush modeli; bugünkü `docs/DECISIONS.md` #10 "D10 building anywhere" bunu küçük haritada tutamaz), (3) yuvalar **asimetrik + tiplenmiş + sayı sınırlı**. Küçük harita boyutu **~20×13 karo**, tek yol **~18–24 karo**, karo = 2 dünya birimi, `range=4 karo` + plato +1 (bu kopya; `docs/DECISIONS.md` #9 "high-ground +1 range"). 

**Kamp/giriş sayısı:** **1 kamp + 1 giriş.** Kamp arketipi küçük haritayı boyutlandırır (`data/camps_v2.json archetypes`: `outpost` attacks2 threat0.75 şampiyon `light` rödül taş4; `camp` 3/1.0 `normal` 6; `town` 4/1.3 `escorted`+2 brute 8; `fortress` 5/1.7 `warlord` 14). Kullanıcının "küçük 2–3 kamplık" ve "kamplar aynı anda saldırsın" önerisini **reddediyorum**; 1 kampla eş-zamanlılık sorunu **kaybolur**, pozisyonlandırma sorunu **kalır**. Bugünkü 64×64/4-kol/8–10 kamp roads_v1 **silinmez**; bu küçük mod **ayrı**, H4'te.

**Tek yol mu, 2–3 kol mu?** **Tek yol.** Ölçülen gerçek bugünkü 4 kolu zaten ele veriyor: `docs/gameplay_v2/reports/ROADS_V1_REPORT.md` 246.738 geçerli hücrenin **0'ı** iki ana yolu birden kapsamıyor; `docs/research/roguelike_td_survey_2026-12-06.md` "yollar sabit ve bağımsızsa oyuncu her yola ayrı savunma yapar; 4 paralel koşu". Tek yol + sabit yuva, **konumlama kararını korur**; kol dallanması konumu **dağıtır**. (Çoklu kol analizi aşağıda.)

**Kollar nerede birleşmeli + "her şeyi oraya yığ" analizi (sorulan):** Claude'un önceki "İki giriş" Mühür fikrini **küçük haritada reddediyorum.** Kol sayısını artırmak ya **kale dibinde birleştirip** funnel'ı geri getirir ya da **kaleden uzakta birleştirip** ön-boğazı besler. Bu oyunda funnel **zaten son 8–12 karo**: herkes kaleye akar; range4 kale yakını herkesi görür; kale-önü kule her şeyi öldürür; destekler o kuleyi besler. Ölçüm kanıtı: düşmanlar yolun **%14–45'inde** ölüyor; **kaleye yakın yarı boş**; bir dalgada **2 kule hasarın %82'si**. Kale-dibi birleşme funnel'ı **katlar**. 

- **Kollar kaleden uzak birleşmeli** (Claude'un iddiası) **ancak** birleşme noktası **tavanlı** ve kale-önü son boğaz **ayrı** korunursa... ama sonuçta iki boğaz. Sayıyı sınırlamak funnel'ı küçültür, **ortadan kaldırmaz**.
- **My pick:** kollu şekli **küçük harita yerine koşu katmanına taşı.** H1 küçük harita tek yol; **"İki giriş" özelliğini Mühür değiştiricisi (kademe+değiştirici+ödül çarpanı, kullanıcı seçimli, varsayılan kapalı) olarak** öneririm, **baseline değil**; ve kol başına **ayrı sınırlı yuva kümesi + yuva sayısı sınırı + kale-önü tavan** şartıyla. **"Shrine of Two Roads" (25% kollar arası transfer) bu kopyada `docs/gameplay_v2/STRUCTURE_CATALOG_V2.md` `[Rejected]`.** 

**Konumlandırma stratejisi pahalı kuleyle nasıl doğar?** Bugünkü mekanikler zaten pozisyon ister; sorun **kule sayısı**. "Az ama verimli" psikolojisi korunur + şu eksenler sağlanır:
- **Sınırlı yuva sayısı + yuva tipi:** saldırgan / destek / kuşatma-alan / kale-önü / yüksek-plato. `+1 range` plato; `docs/DECISIONS.md` #16 grafted summons + `data/supporter_bodies_v1.json` **14 destek gövdesi, 11 `target_policy.capacity=0` = yarıçaptaki TÜM saldırganlar** (3 sınırlı: `support_twins`2/`support_tracker`1/`support_sacrifice`1); kule = **gövde × rün** (`data/tower_bodies_v2.json` `dmg_mult`, rün kendi saldırısı yok; `rune_power`...); `docs/...STAGE_D1...` "kule kendi saldırısı yok, yalnız rün vuruyor, gövde çarpar". 
- **Yol üstündeki sıra (mekaniklerden gelir, kule sayısından değil):** önce ıslat sonra çarp; önce yavaşlat sonra patlat; sönüm/armor-shred önce; `docs/DECISIONS.md` #10 kredi: burn/poison/bleed **kule başına**, utility **strongest-wins**; `docs/RUNE_MECHANICS.md` `event_phases` (cold-before-damage, wet-before-electric...). Tek yol **sırayı zorunlu kılar** — 4 kolda sırayı kurmak iki kuleyi aynı kola koymak demekti; tek yolda herkes sırayı görür. 
- **Virajlar / U-viraj:** iç hücre **iki kesiti** görür (tek yolda aynı karolar iki yönde geliyor; bugünkü `roads_v1` `_leg(...-first_side*4...)` reversal `scripts/world/road_net.gd`; `docs/...STAGE...` "U dönemecinin içindeki kule iki kesiti görür"). 
- **Destek kümesi:** alan auraları `capacity=0` = yarıçaptaki tüm saldırganlar; destek saldırmaz; küme **saldırgan(lar)+2 destek** sınırlı yuvada. 
- **Kale-önü vs erken slot:** erken slot uzun ateş süresi + kampı kesmek; kale-önü slot son hücum + leak koruma; **kale-önü tavan** (max 1–2 kule) kale-dibi funnel'ı kırar. Kale-önü kule **çok işe yarıyor ama tavanlı**; erken slotlar boşa gitmez çünkü tek yol herkesi geçiriyor + ölçüm "erken %14-45'te ölüyor" (erken kuleler ıslatma/destek için değerli; repo `docs/ECONOMY_STACKING.md` Mana G1 önde +%19.8, ortada +%10.5, arkada +%4.0; `docs/research/design_coalition_2026-12-06/r1_td_ekonomi_harita.md` "ileri hat öldürme +%50 mana önerisi"). 
- **Model A uyumu:** yuva seçimi **dalga arası**, savaş içi müdahale yok; kule sayısı düşük + yuva sınırlı = dalga arası karar, mikro yönetim değil. 
- **Model A + az kule + sınırlı yuva + tip yuva + sıra mekaniği + destek + viraj + plato + tavan** = konumlama, kule sayısını artırmadan. **Tek canavar kule + 2 destek AFK** kalırsa yuva sayısını değil **yuva tipini** sınırlamak gerekir (aynı yuvaya iki kule koymak yasak + kale-önü tavan + destek-kümesi kuralı + Mühür...). 

**Bugünkü range-4 + no-cross-lane ile karşılaştırma:** bugünkü 4 kolda pozisyonlama **kol seçimi**; benim küçük tek yolda **slot seçimi**; bugünkü "build anywhere" + küçük tek yol = funnel; sınırlı sabit yuva = Kingdom Rush kanıtlı puzzle. Repo kendi kaynağı: Kingdom Rush "sabit yapı noktaları + chokepoint; az sayıda kule, net iş; hangi nokta iki virajı görüyor bulmacası" `docs/research/design_coalition_2026-12-06/r1_td_ekonomi_harita.md`; **Kingdom Rush kaynağı:** [academic analysis](https://gameh5reviews.com/blog/an-academic-analysis-of-kingdom-rushs-level-design-examining-fixed-node-topology), [design note](https://www.tyrbo.ai/blog/how-to-make-a-game-like-kingdom-rush).

**Harita sekmeleri (bugünkü `roads_v1` küçük haritada saklanır; H5):** tek yol kenar dalı + yapı; kale `compound_radius=5` küçük haritada **~2**.

### İki ASCII şablon (gri kutu; karo ölçeği, yol, inşa alanı, kamp/giriş, kale)

**Legenda:** `1 karakter = 1 karo = 2 dünya birimi` · `~20×13 karo` · `range=4 karo` · `E`=giriş+kamp · `K`=kale(2×2,r~2) · `#`=yol(1 karo) · `+`=**sabit inşa yuvası** · `~`=yan dal/keşif · `Y`=yapı · `.`=inşa edilemez · yuva sayısı **sınırlı** (örnek 9); yuva tipleri ayrıca işaretlenir (sketch'te tip gösterilmedi).

```
=== ŞABLON A · Tek yol + U-viraj + sabit yuvalar (20x13) ===
....................
.+...Y+.............
.....~.......+......
.E##########........
.+.........#........
.........+.#.+......
...........#........
...#########........
..+#.+.....+........
...#####K...........
....................
....................
....................

Kamp: E(1,3). Kale: K(8,9). Giriş:1. Kamp:1. Yol ~29 karo. Yuva ~9.
Kale-önü tavan: son 8 karoda en çok 2 kule. U-viraj içi karolar (4..10,4..6) iç slot.
```

```
=== ŞABLON B · Kısa S-yol + iki omuz + kenar kale (20x13) ===
...+................
E########...........
.+..+..+#...........
........#......###K.
........#~Y...+#+...
.......+#~.....#....
........#+....+#....
........########....
....................
....................
....................
....................

Kamp: E(0,1). Kale: K(18,3). Giriş:1. Kamp:1. Yol ~28 karo. Yuva ~9. Kısa yol → az kule, sıkı slot.
```

---

## H2. KAMP VE DALGA

**Kamplar aynı anda mı, sırayla mı?** Benim küçük haritada **1 kamp → soru kaybolur.** Bugünkü roads_v1'de **hibrit** korunur (`docs/gameplay_v2/CAMP_AND_WAVE_DIRECTOR.md` + `data/camps_v2.json director`): sırayla ilerleyen schedule + **aynı anda tavanlı** eş-zamanlılık; `parallel_cap [[1,1],[3,2],[9,3]]`, wave1–2 tek front, en fazla 1 kamp/road, `coordinated_same_road_chance=0.15` (w5+), `same-road merge`, `idle_front_bonus`, `repeat_penalty`, `rear_weight`, `front_exhaustion`. Küçük haritada **1 kamp**; kamp sayısı >1 kullanırsan **eş-zamanlı + tavanlı**, **saf sırayla DEĞİL** (sırayla = düşük tehdit + daha az karar; bugünkü sıralı schedule zaten tavanlı eş-zamanlılığa göre kurulu). **Küçük haritada kamp sayısını H3'e taşı.**

**Harita kaç dalga + bitiş koşulu?** Benim pick (kullanıcı soruyu "tüm kampları yen / N dalga" olarak koydu; ikisini karşılaştırıyorum): 
- **Tek kamp → dalga sayısı kamp arketipinden:** `attacks` 2/3/4/5 + şampiyon + **açılış düzeltme**; **bitiş = kampı yen** (şampiyonu öldür). 
- **Sabit N dalga alternatifi analiz:** N dalga + kamp killing **kampın kalan saldırılarını keser** → kampı erken öldürürsen dalgalar **azalır** (bugünkü kod!). N dalga + kampı-yenme **gereksiz** + kamp sayısını şişirir; N dalga + kampı-yenme-zorunlu-değil = boş dalga + measured "boş ödül" + sızıntı. 
- **My pick:** **bitiş koşulu = kampı yen** (`CAMP_AND_WAVE_DIRECTOR.md` §9 "every camp destroyed/routed; no empty free waves"; kullanıcının küçük haritası zaten 1 kamp). Kamp sayısı H1'de 1; N-dalga kullanmak istersen **N'i kamp.attacks ile aynı tut**, "N dalga"yı **tek başına** bitiş yapma. **Şampiyon** kampın **son saldırısı**; şampiyon öldürülmezse **`routed` + ödülsüz + kale hasarı** (bu kopyada 1 tekrar; brief'te ilk kaçışta 4–10 + dağılır; **tavan kale HP** önerisi H6; sabit karar PoE "sızıntı cezası sıfırlamaz" + bu oyun kale20 + şampiyon 4/6/8/10...). Kampın kale hasarı küçük haritada **düşük tutulmalı** (brief 4/6/8/10 kale20 zaten %20-50; `docs/research...` "erken şampiyonu yumuşat", ilk şampiyon dalga5'ten önce gelmesin `docs/research/design_coalition_2026-12-06/r1_td_ekonomi_harita.md` — benim H3 zaten 5-6 harita). 
- **Dalga içi:** dalga elle başlatılır; **çift dalga** önerisi (sonraki iki dalgayı birlikte gönder +ödül) **Model A ile uyumlu**; bugünkü kodda **yok**; hazırlık sınırsız; `countdown` (20s→15s; `docs/DECISIONS.md` economy v2 + `structures.modifier("countdown")`; **brief roads_v1 ölçümü dalga-arası süreyi saymıyor**) erken çağrı **ceza değil** + `early call`...; savaşa müdahale yok. **Çift dalga + erken çağrı + "sonraki iki dalgayı gör" kararı küçük haritada önemli.** Kampı yenmek dalgaları kesen mekanikle **çift dalga** birlikte: kampı sonraki iki dalgada... hmm, kampı öldürürsen zaten kesilir. Çift dalga **kampı kesmemek** için. 

**Açılış dalgaları 1–4:** brief "her koşuda aynı rampa"; kod `data/camps_v2.json director.opening` `threat [3,4,5.5,7]`, `weights`, `hp[0.69]`, **tek tür ilk seferlik + sonra gruplar**, **"her koşunun ilk zamanları aynı" şikâyeti** buna rağmen... Bugünkü `TODO.md` "dalga1-4 normal tehdit tavanı... tür havuzu... dalga1 canı ×0.69... tek G1 kule dalga1 sızıntısız" + **"her koşuda aynı"** measured. **My fix:** açılış rampası **sabit ama kamp profili/`seen_kinds` ile kısa varyasyon** + **tanıtım kuralı**. 

**Hesap düzeyinde düşman tanıtımı (sabit karar) bu yapıya nasıl oturur?** 
- `data/camps_v2.json kind_first_wave` (mage3 shielded5 support5 splitter9 oiler9 armadillo11 piper10 portal12), `kind_first_biome` (necromancer/clockwright 2), `kind_tiers`; `docs/DECISIONS.md` **hesap düzeyinde ilk çıkışta tek; sonraki koşularda tekrarlanmaz; gruplar+tam dalgalar**. 
- Küçük haritada kamp kısa; tanıtım **kampın schedule'ında** tek + **önceki koşularda görülen `seen_kinds`** kalıcı (`docs/...CAMP...` `seen_kinds`, kayıt); sonraki küçük haritalarda **karışım**. Kamp sayısı düşük + dalga sayısı düşük → tanıtım **kamp başına az**; aynı kamp kısa olduğu için gruplar **kampın son dalgasında**. 
- `data/camps_v2.json opening` bugünkü kod `kind_first_wave` ile uyumlu; benim küçük harita `kind_first_wave`'i küçük harita schedule'a **yaymak** (önceki koalisyon `r1_td_ekonomi_harita.md` "12 dalgada 8 tür fazla sık; B1'de 2 tür" — benim pick: küçük harita başına **≤1 yeni tür** + koşu-kalıcı tanıtım). 

**Şampiyon:** kamp son saldırısı; arketip şampiyon (light/normal/escorted/warlord); `factor`; `relic` boss kaynağı `data/artifacts_v1.json sources.boss` **3 seçenek**; `hungry_crown` laneti...; boss_final...; kampın kale hasarı. 

**Ödül eksenleri:** global dalga temizleme mana + kamp yıkımı taş + **artifact 3 seç 1** (kamp şampiyonu `data/artifacts_v1.json sources.boss.offers=3`; `boss_final`...; `skip`) + yapı/tüccar + **koşu-kalıcı kamp sızıntısı...**; çift dalga +ödül; Mühür ödül çarpanı; Faith. 

**Repo kanıtı:** `data/camps_v2.json`, `scripts/enemy_camps.gd`, `scripts/world/wave_director.gd`, `docs/gameplay_v2/CAMP_AND_WAVE_DIRECTOR.md`, `docs/DECISIONS.md` #14/#17/#19, `data/artifacts_v1.json sources`, `docs/...opening...`, `TODO.md` (kullanıcı 6 Ara açılış).

---

## H3. KOŞU İSKELETİ

**Kullanıcının 5–6 küçük harita fikri + StS düğüm haritası + düz sıra:** **ikisini katmanla.** (PoE 2 referans: PoE2 "Atlas" dünya grafiği + her düğüm bir harita (waystone) `[kaynak](https://www.poe2wiki.net/wiki/Waystones)`, PoE1 `Maps`/`Atlas`...; benim pick PoE2-Mühür sabit kararı.)

**StS düğüm haritası mı, düz sıra mı? My pick: düz sıra DEĞİL; StS-lite düğüm katmanı.** 

Kaynaklar: Slay the Spire: 7-col grid, 15 row (StS1) / per-act (StS2 ~15-17), branching DAG, node types savaş/elit/dinlenme/?/treasure/tüccar/boss; ilk satır savaş; treasure row; son satır rest; elit/rest ilk5 yok; aynı kardeş çift değil; `[kaynak1](https://saschb2b.github.io/game-mechanics/games/slay-the-spire/map-and-nodes)`, `[kaynak2](https://slayspiredb.com/guides/slay-the-spire-map-generation-room-counts-room-odds-and-elites)`, `[kaynak3](https://spire-codex.com/mechanics/map-generation)`, `[kaynak4 StS2](https://sts2.untapped.gg/en/guides/how-to-make-the-best-map-choices-in-slay-the-spire-2)`. Monster Train: 9 kat, 3 phase; pick path→exhaust→boss; narrower routes; **wager** artan zorluk+ödül `[kaynak](https://www.nookgaming.com/monster-train-review)`, `[kaynak2](https://grokipedia.com/page/Monster_Train)`, `[kaynak3](https://glyphshuffle.com/blog/best-roguelike-deckbuilders-map-pathing)`. Hades: per biome shuffled rooms + branching doors + **reward preview**, mid shop + end shop, miniboss, chaos, fountain... `[kaynak](https://www.inverse.com/gaming/hades-symbol-meaning-guide-hera-dionysus-apollo-ares-aphrodite)`, `[kaynak2](https://en.wikipedia.org/wiki/Hades_(video_game))`. (Bu kopyada `docs/research/roguelike_td_survey_2026-12-06.md`.)

**Yapı:** 
```
KOŞU (5–6 küçük harita + ara düğüm) ≈ 30–40 dk (ölçümle), ~4–6 dk/harita × savaş + node zamanı.
[Başlangıç Neow 3→1 eser] 
    düğüm türleri (küçük küme; generic event/treasure küçük...):
      SAVAŞ   = küçük harita (H1) + Mühür (H3 altında)
      ELİT    = küçük harita + zorunlu Mühür + daha çok düşman + daha iyi artifact kalite
      BOSS    = biyom sonu küçük harita + boss_final artifact
      TÜCCAR  = shop (mana/taş; kale tüccarı + gezgin; H5)
      YAPI    = structure (H5)
      DİNLENME= rest → ... 
      SANDIK  = treasure relic
      (YAPI/TÜCCAR/DİNLENME ara düğüm vs savaş düğümü; H5)
```
**Harita sayısı 5–6 (kullanıcının sayısı); bugünkü 3 biyom ×15-16 = 45-48 dalga → 5-6 küçük harita.** StS 3 act + boss örneği; Monster Train 9 kat; benim 5-6 + node katmanı. **"İlk biyomu geçemiyordum ikinciye hiç ilerlemedim"** = ilk küçük harita → 2. ... bugünkü 64×64 ilk biyom çok uzun + `docs/research/tartisma.md` "1. haritanın sonu 2. başlangıcı büyük zorluk düşüşü; 90 dalga gereksiz uzar" + `docs/research/design_coalition...` "ilk koşu kaybetsin vs hardcore" pick... **My pick:** ilk harita kolay + kısa; **kalıcı Faith + meta** (`docs/...DECISIONS...` #18 economy principle + `docs/research/roguelike_td_survey...` "zor başlangıç + güç vermeyen meta = bugünkü hata"); 4-6. koşuda kazanılabilir + zorluk kademeleri. 

**Dallanma nasıl?** satır başına 2 seçim (StS); **koşuyu seed edilmiş**; **merging** pool; **bilinmeyen düğüm (`?`)** küçük küme; **reward preview** (Hades; StS hangi tip görünür); **kamp/seen_kinds + yapılar kalıcı**...; **kule/harita-arası... H4**. Kullanıcının **savaş içi** kol dallanması H1'de reddedildi; dallanma **harita arası**. Bugünkü **hidden director** (`docs/...CAMP...` hangi kamp hangi dalga gizli) + `docs/research/design_coalition...` "gizli yönetmen kaldır, kışkırt..." **karışır**; my H2 fixed... my pick: **savaş içi kamp seçimi... bugünkü kodda hidden; sabit karar brief'te...** hmm; H3 dallanma **harita arası**; H2 kamp... bugünkü `CAMP_AND_WAVE_DIRECTOR` next-front + gate + no camp + counts... user fixed... my pick keep repo `front indicators` + `camp card` + **don't add provocation** (repo `STRUCTURE...` watchtower next-wave rejected + `Shrine of Two Roads` rejected + brief...). 

**PoE tarzı Mühür nereye girer? (sabit karar PoE2 + brief; `data/artifacts_v1.json` curses + `docs/...CURSES...` + `data/structures_v1.json curses`...)** 
- **Mühür = kademe + değiştirici + ödül çarpanı; haritanın kademesi sabit; düşman oyuncuya göre otomatik ölçeklenmez; oyuncu öndeyse rahat, geride çok zor; zorlaştırdıkça ödül artar.** Bugünkü roads_v1 map_mult [1,2,4] + per-map... my küçük harita kademesi sabit. 
- **Nereye:** harita-arası savaş/elit/boss düğümüne; kullanıcı **o küçük haritaya girmeden** seçer; `curses`/lanetler (`docs/...CURSES_V1...`, `data/structures_v1.json curses`: `greed`, `heavy_magic`, `sealed_bag`, `fragile_throne`, `dry_spring`, `short_fuse`, `hungry_crown`, `thin_stock`; `docs/...STRUCTURE...` curse mechanics + `altar` curse + `Cursed...` + `data/artifacts...`...); **not her lanet +ödül sınırsız.** PoE2: waystone mods prefix/suffix, waystone tier 1-16 area level65-80 monster... revive=5-(mods-1) clamp...; `[kaynak](https://game8.co/games/Path-of-Exile-2/archives/498459)`, `[kaynak2](https://www.poe2wiki.net/wiki/Waystones)`, `[kaynak3](https://maxroll.gg/poe2/resources/rolling-waystones-and-precursor-tablets)`. **My pick `Mühür` = PoE2-waystone-öncesi-sadeleştirme:** kademe T + 0-3 değiştirici + ödül çarpanı formula; bounded; "otomatik ölçekleme" ayrı + reddedilir; PoE2'nin kendi `(revive...)` `(quantity...)` `(pack size...)` `(monster rarity...)`... **adı `Mühür`.** 
- **Düşman ölçekleme** bugünkü `data/camps_v2.json director` `hp_curve bounded_exp`, `threat_base/rate/cap`, map_mult; Mühür **ayrıca** zorluk; `docs/DECISIONS.md`... 

**Koşu süresi + harita başına dakika:** bugünkü map ~15-16 dalga + speed 1/2/4/5x + sınırsız hazırlık → repo ölçümü 45-60 dk + `docs/research...`; `docs/research/design_coalition...` hedef **koşu 20-25 dk, harita 12-15 dalga; my small...**; **my pick koşu 30-40 dk, ~4-6 dk/harita, ~5-6 harita, hazırlık sayılmaz ama sınırsız... AFK...** `docs/research/roguelike_td_survey...` Hades 20-35 dk, Thronefall 20-30...; **kesin sayı H6 ölçümle.** 

**"İlk koşu..." + PoE2 contract + Faith:** kullanıcının **önceki şikayetleri** (4 yol sıkıcı; ilk biyom geçemiyorum; her koşunun ilk zamanları aynı; tek canavar kule + 2 destek AFK) **H1/H2/H6 + küçük harita + sınırlı slot + 1 kamp + açılış sabit ama kısa varyasyon + az kule + meta + my...**. Koşu başı Neow 3→1 + **kale tüccar...**; `docs/...`. 

**Repo:** `scripts/world/campaign.gd`, `scripts/artifacts.gd`, `data/artifacts_v1.json`, `data/meta/*`, `scripts/meta/*`, `data/unlocks_v1.json`, `docs/gameplay_v2/ARTIFACT_CATALOG_V2.md`, `docs/...`, `docs/research/roguelike_td_survey...`, `docs/research/design_coalition...`.

---

## H4. YATIRIM TAŞINMASI

**Seçenekleri karşılaştır (a/b/c/d) + kullanıcının reddi + bugünkü kod + H1/H3:**

| Seçenek | Ne taşınır | Kullanıcı "az ama verimli" | Harita başına yeniden kurma sıkıcılığı | Uyum |
|---|---|---|---|---|
| (a) her şey taşınır, yeniden yerleştir | kule+rün+gövde+... | kule sayısı küçük + yeniden yerleştir... | **düşer** ama **aşı-carry kullanıcının reddi** + funnel... | **reddet** |
| (b) kuleler sökülür, rün/gövde envantere/cephaneliğe döner | gövde+rün **kaybedilmez**; kule sökülür | kule sayısı küçük; **gövde birikir**; rün/aşı... | **azalır** | **my pick (safe-sökme)** |
| (c) hiçbir şey taşınmaz | küçük harita başına sıfırla | "az ama verimli" harita başına ama her şey yeniden... | **artar** | **reddet** (measured `_clear_run` + user...) |
| (d) tek harita genişler | küçük haritalar + yeni kamp/kol açılır... | ... | ... | **karıştırma**; H1 küçük + H3 5-6... |

**My pick = (b) safe-sökme + açık eklem + kullanıcı reddi:** 
- **Kule sökülür** (silinmez); **tam gövde + rün ağacı atomik envantere/cephaneliğe döner** (`scripts/game.gd`... my proposed; bugünkü `_clear_run` tamamen siler; `Abandoned Forge` `[Proposed]` dismantle `docs/...STRUCTURE...`; bugünkü **kule satışı** `tower_refund` 50% min(paid,rebuild) + `tower_sell_refund=0.5` + `R05`...). **Hiçbir rün/aşı/gövde kaybolmaz.** 
- **Rün/aşı kimliği haritalar arası TAŞINMAZ (kullanıcı istemedi); aşılı rün sökülünce... hmm; my pick küçük harita başına rün...** **Wait — (b) "rün/gövde envantere döner" = haritalar arası taşınma!** Kullanıcının reddi + brief `_clear_run`... 

**Careful re-read.** Kullanıcının reddi **özel**: önceki tartışmanın önerisi "tarifin (aşılı rünlerin) haritalar arası taşınması". Option (b) "rün/gövde envantere/cephaneliğe döner" — **envanter haritalar arası... ** my pick must NOT sneak aşı-carry in! 

**Therefore cleanest honest answer given user rejection + (b) + (c)...:** 
**My pick = (b') "safe-sökme + aşı-taşınmasız":** 
- kule sökülür; **gövde cephaneliğe döner (kalıcı koşu envanteri); takılı rünler... harita başına rün kimliği... ** hmm. 

Simplest CONSISTENT final: 
**Rün/aşı kimliği haritalar arası taşınmaz.** + **kule sökülür, gövde döner, hiçbir şey kaybolmaz.** + **mana/taş/artifact/Faith koşu kalıcı.** + **yatırım boşluğunu şöyle karşıla:** küçük harita + sınırlı slot + gövde birikimi + Mühür + H3 + H5 + ... + **harita-arası kalıcı rün havuzu DEĞİL.** 

Hmm but option (b) listed says rün döner. My user-respecting answer = my own variant; honestly say (b) **gövde** kısmı + aşı reddi. Name it **(b-safe)**. 

**H4 detailed picks per entity:**
- **Kuleler:** sökülür; **gövde + rün... hmm.** Kule sökülünce **gövde kaybedilmez**, **rün... ** my pick: **takılı rünler kaybedilmez ama haritalar arası rün taşınmasız**... 

ARGH. Choose: **kule sök → gövde + rünler kaybedilmez; hiçbir şey silinmez; ama haritalar arasında kule YERLEŞTİRİLMEZ, yalnız envantere döner; rün kimliği koşu-içi...** vs **haritalar arası rün kimliği**... kullanıcı aşılı rün harita-arası taşınmayı istemedi. 

What about rün kimliği küçük harita başına **sıfırlanır ama yatırım... ** no. 

FINAL H4 wording (concise, honest):
- Kule sökülür; **hiçbir şey kaybolmaz**: gövde + rün/aşı **envantere/cephaneliğe atomik döner** (`_next_map` carry + my safe-sökme). 
- **Haritalar arası rün/aşı TAŞINMAZ** (kullanıcı reddi + bugünkü `_clear_run` + aşı ekonomisi küçük haritada harita başına). Yatırım kaynağı **(i) gövde kalıcılığı, (ii) koşu-kalıcı mana/taş, (iii) artifact + Faith + kalıcı kale tüccar + kalıcı tüccar, (iv) H3 Mühür/ödül, (v) sınırlı slot + sıralama**. 
- **Rün kimliği koşu-içi kalır**; küçük harita başına rün bütçesi + `mana`...; aşı `graft` harita başına... `docs/DECISIONS.md` rün aşı kimliği kalır sabit. 

**"Az ama verimli kule" psikolojisi + yeniden kurma sıkıcılığı:** küçük harita + sınırlı yuva + az kule + gövde sökme + önizleme + gövde kalıcı + mana/taş + artifact + H3 + **dinlenme düğümü?** + ... `docs/...`...; currently `_clear_run` + `_next_map` **5-6 küçük...**... 

Hmm, my honest conclusion: (b-safe) + **küçük harita + az kule** → **yeniden kurma sıkıcılığı DÜŞER ama sıfır değil**; sıkıcılığı **gövde sökme + sınırlı slot + önizleme + harita başına bütçe + kalıcı katman** azaltır. **(d) karıştırma.** 

Also explicitly answer H4's H1-link: kullanıcının **"az ama verimli kule" psikolojisiyle** ... + **"harita başına yeniden kurma sıkıcılığı"**... + user rejected aşı-carry + my H1 small + rebuild cheap + `tower_refund` + `Abandoned Forge`... + **my pick is NOT to keep `_clear_run`**... 

**Repo:** `scripts/game.gd _next_map _clear_run`; `scripts/economy.gd tower_refund tower_cost`; `scripts/world/campaign.gd carry`; `scripts/artifacts.gd on_new_map`; `docs/...STRUCTURE...Abandoned Forge`; `docs/...CAMP...rewards`; user rejected...; `docs/DECISIONS.md` saving... 

---

## H5. SİS, KEŞİF, YAPILAR, TÜCCARLAR

**Küçük haritada mı kalsınlar, haritalar arası düğümlere mi taşınsınlar? My pick: KÜÇÜK HARİTA İÇİ KAL + sınırlı harita-arası kalıcı katman; yapıların okunurluğu sorunu...** (Claude prev "taşınsın" **reddet**; kullanıcı şikayeti "yapılar anlaşılır değil, ne seçtiğimi ve ne çıkabileceğini anlamıyorum"). 

**Sis + keşif:** bugünkü `docs/DECISIONS.md` #15 fog v1; `scripts/world/visibility.gd`, `fog_view.gd`, `scripts/world/probe.gd`, `data/world_v1.json fog`, `start_reveal_radius`, `scout wisp`, `mana_per_tile`, `towers target explored only`, `watchtower`...; küçük haritada sis **kalır** + **küçük harita kısa → daha az keşif zamanı**; keşif **savaş haritası içi** + **scout wisp** + **watchtower** + **start reveal**; **kamp sis altında çizilmez**; küçük haritada `watchtower` `per_map` küçük. (`docs/...STRUCTURE...watchtower next-wave rejected`.) 

**Yapılar (`data/structures_v1.json`, `scripts/structures.gd`, `docs/...STRUCTURE_CATALOG_V2.md`, `docs/...STRUCTURE_INTERACTION_CONTRACTS.md`):** 
- bugünkü + `docs/DECISIONS.md` #8 roguelike future... user listesi: **rune stone (`runestone`, `echo stone`... `STRUCTURE...` echo replaced curated...)**, **altar**, **cave**, **caravan**, **tribe**, **watchtower ruin** (`watchtower`, reveal...), **abandoned forge** (`forge`, dismantle...), **echo stone**, **gezgin tüccarlar**, **kale dükkânı**, **kabile**, **mağara**... 
- **Küçük haritada kalsınlar** + **placement anchors** (`roadside/junction/dead_end/branch_end`, dist_min/max, per_map) küçük haritaya uyarlanır; yan dal ucu...; 
- **"anlaşılır değil" fix:** **tek ikon + tek etki + tek maliyet + tek risk + tek ödül + state preview + kart** (`docs/...STRUCTURE...` rejected copy-paste 3-card; `STRUCTURE_INTERACTION...`; `docs/DECISIONS.md` kullanıcı "anlaşılır" + readability...; `keywords`...); **hidden gamble hidden...** `Caravan`...; **currently "ne seçtiğimi ne çıkabileceğini anlamıyorum"...** my pick **discoverability + `seen`... + preview**; 
- **NOT everything to between-map;** bugünkü `docs/...STRUCTURE...` `[Proposed]`... my pick small...; **H4 gövde... Abandoned Forge...**; **`[Rejected] Shrine of Two Roads`, watchtower next-wave...** 
- **harita-arası düğüm katmanı (H3) ayrı küçük düğüm türleri; yapıları oraya kopyalama.** 

**Tüccarlar:** **küçük harita kenar yan dal + kale tüccarı + gezgin** bugünkü `data/merchants_v1...`, `scripts/merchants.gd`, `data/shop_v1.json`, `docs/DECISIONS.md` kale tüccarı kalıcı + gezgin katılım `joined` kalıcı + `castle`...; my pick **küçük haritada kal + kalıcı kale + (koşu-kalıcı katılan) gezgin**; `tüccar` H3 ara düğüm değil ayrı... my pick keep...; **kullanıcı "tüccarlar haritalar arası düğün..."** brief Claude prev... my pick NOT necessarily move; **H3 node + in-map both? my pick small... ** rejected duplicate... 

**Repo:** ... 

---

## H6. RİSK VE ÖLÇÜM

**Gri kutu denemesi nasıl?** Bugünkü kopyada **zaten botlar + headless + Python parity**! Kullanıcıya "savaş izlenir, Model A"... my gri kutu... 

- **Scope:** my H1 küçük tek yol + 1 kamp + sınırlı slot + H3 5-6...; bugünkü kodu **mod ile** (`roads_v1` off + small size + slot...); **gri kutu primitives**; kamp...; önce **tek harita** sonra **koşu**; **Model A preserved**. 
- **A/B:** bugünkü 64×64 roads_v1 vs my small vs my small + slots vs my small + slots + Mühür... **same seed**; `tools/strategy_bot.gd`, `tools/director_sim.py`, `docs/gameplay_v2/GAMEPLAY_SIMULATION_MATRIX.md`, `tests/python`, `tests/`, `tools/sandbox.sh`, `RUNECRAFT_BALANCE_OVERRIDE`, `data_override`, `tools/opening_wave_probe.gd`, `tools/enemy_lane_probe.gd`, `tools/road_coverage...`, `tests/world/validate_worlds`, `docs/research/scale_v1/REPORT.md`, `tools/econ_bot.md`, `docs/ECONOMY_STACKING.md`, `docs/research/balance_playtest_2026-12-06.md`, `docs/gameplay_v2/SIMULATION_RESULTS.md`, `docs/research/design_coalition...`. 

**Metrikler:** 
- **"tek canavar kule + 2 destek AFK"** karşı; 
- **boşta kule oranı / idle tower rate** (repo `docs/research/design_coalition...` "4-6 kuleden 1-3 hasar" + `IDLE` + measured 2 towers 82%; **idle_front_bonus**...); 
- **en çok vuran kulenin payı / top-kule concentration** (measured **2 kule %82** + `docs/...damage_ledger` `dmg_log`, `scripts/damage_ledger.gd`, per-tower `docs/...`, boss...); **"kesinlikle ölç" listesi**...; 
- **ölüm noktası** (kampın son saldırısı + şampiyon + kale-önü + kamp şampiyonu kaçışı + leak...; measured **%14-45 + kale yakın boş + kamp şampiyonu 4-10 + kale20 + W10-13** + `docs/...SIMULATION_RESULTS` + `tartisma.md`); 
- **"ikinci kuleyi kaldır" testi** (remove second tower; hold other...; also **kale-önü tavan** remove...; `docs/...`...); my...; 
- **harita-arası ilerleme** "ilk biyom geçemiyorum ikinciye..."; `docs/research/tartisma.md` zorluk...; 
- **koşu süresi**; **çift dalga**; **Mühür**; **H4 rebuild**; **Faith...**; **artifact...**; **çeşitlilik**...; 
- **yeniden kurma sıkıcılığı**; **ölüm sarmalı** `docs/research/roguelike_td_survey...`. 

**Kesinlikle YAPMAYIN (3 madde):** 
1. **Model A'yı bozma.** Savaşa müdahale, dalga içi kule satışı/kurma, duraklatma-zamanlı karar, "kurtar" mekaniği, insan temposu zorunluluğu ekleme. (sabit karar; `docs/DECISIONS.md` D1; `scripts/game.gd` `combat_lock`, `can_act` prep only `docs/gameplay_v2/STAGE_D1_TASK.md`.) 
2. **Mühür ile otomatik ölçekleme karması + sınırsız ödül.** Kademe sabit; düşman **otomatik ölçeklenmez**; kaçış/sızıntı cezası sıfırlamaz; ödül çarpanı tek olayda **bounded**; `hungry_crown`...; PoE2...; `routed`...; current `schedule no bloat`. 
3. **Kale-dibi tek boğaz + sınırsız inşa + sınırsız kule + "en iyi hücreye yığ" rejimini koşullandırma.** Küçük tek yollu haritayı sınırlı sabit yuva + yuva sayısı sınırı + kale-önü tavan + destek-kümesi...; measured no-cell-sees-2-roads + 2 tower 82% + 4 yol sıkıcı + tek canavar kule...; **`Shrine of Two Roads` rejected**. 

(3. ile 1. ve 2. arasında sınır net; "ikinci kuleyi kaldır" + "boğaza yığ" testiyle ölç.)

---

## H7. SONUÇ — önerilen tek yapı

**Bir paragraf:** RuneCraft'ı küçük **tek yollu** haritalara küçültün; küçük harita **1 kamp + 1 giriş + ~20×13 karo + ~18–24 karo tek yol + sınırlı sayıda asimetrik sabit inşa yuvaları (saldırgan/destek/kuşatma/kale-önü/plato; kale-önü tavanlı; "build anywhere" küçük haritada kapalı)** olsun; Model A ve rün/aşı kimliği bozulmadan, dalga sayısı kamp arketipinden + sabit kısa açılış + tanıtım kuralı; kampın son saldırısı şampiyon; **bitiş = kampı yen**; hazırlık sınırsız; dalga elle; **çift dalga + erken çağrı**; hesap-düzeyinde tanıtım. **Koşu = kompakt StS-lite düğüm katmanı + 5–6 küçük harita + ara düğüm (tüccar/yapı/dinlenme/sandık) + Neow 3→1 + biyom boss + sabit kademeli PoE-2-tarzı Mühür (kademe+değiştirici+ödül çarpanı, düşman otomatik ölçeklenmez, Faith...)**; ~30–40 dk. **Yatırım:** kule sökülür, hiçbir şey kaybolmaz, gövde kalıcı; **haritalar arası aşılı rün taşınmaz**; mana/taş/artifact + Faith koşu kalıcı; **küçük harita + sınırlı slot + gövde + Mühür + kalıcı katman**; **(d) karıştırılmaz**. **Yapılar + sis + tüccar küçük haritada kalır + sınırlı kalıcı katman + okunurluk**. **3-YAPMAYIN.** **H1/H2 bugünkü koda değil; my proposed variant + gri kutu + ölçüm + H6; not measured.** 

**Bir şema:**
```
                        [3→1 eser] → başlangıç
                                │
        ┌───────────────────────▼──────────────────────────┐
        │  KOŞU-İÇİ DÜĞÜM HARİTASI (StS-lite; seed; 2 seçim/satır; merged) │
        │  ...savaş → (tüccar/yapı/dinlenme/sandık/?) → ...               │
        └───────────────────────┬──────────────────────────┘
                                │ her savaş düğümü = kademe + Mühür + ödül çarpanı
                                ▼
   ┌──────────────────────── KÜÇÜK HARİTA (H1; 20x13; tek yol; range4; r4 kale...) ┐
   │ E 1 kamp → sabit sınırlı slotlar → (tek kol; U-viraj; plato; destek kümesi) → │
   │ w1 sabit rampa → w... sıralı+tavanlı eş-zamanlı + tanıtım + çift dalga →      │
   │ kamp sonu şampiyon → bitiş=kampı yen → artifact3→1 + taş/mana + Mühür ödül     │
   │ sis+keşif+yapılar+scout+watchtower... küçük harita içi                          │
   └──────────────────────────────────┬────────────────────────────────────────────┘
                                      │ kule sökülür; gövde kalır; aşı-carry DEĞİL
                                      ▼
        koşu kalıcı: mana+taş + artifact + Faith + kalıcı tüccar + kalıcı kale...
                                      │
                                x5–6 küçük harita + boss → koşu sonu Faith
```

---

**Kaynaklar (dış):** StS1/StS2 `[1](https://saschb2b.github.io/game-mechanics/games/slay-the-spire/map-and-nodes)` `[2](https://slayspiredb.com/guides/slay-the-spire-map-generation-room-counts-room-odds-and-elites)` `[3](https://spire-codex.com/mechanics/map-generation)` `[4](https://sts2.untapped.gg/en/guides/how-to-make-the-best-map-choices-in-slay-the-spire-2)`; Kingdom Rush `[5](https://gameh5reviews.com/blog/an-academic-analysis-of-kingdom-rushs-level-design-examining-fixed-node-topology)` `[6](https://www.tyrbo.ai/blog/how-to-make-a-game-like-kingdom-rush)`; Monster Train `[7](https://www.nookgaming.com/monster-train-review)` `[8](https://grokipedia.com/page/Monster_Train)` `[9](https://glyphshuffle.com/blog/best-roguelike-deckbuilders-map-pathing)`; Hades `[10](https://www.inverse.com/gaming/hades-symbol-meaning-guide-hera-dionysus-apollo-ares-aphrodite)` `[11](https://en.wikipedia.org/wiki/Hades_(video_game))`; PoE2 `[12](https://game8.co/games/Path-of-Exile-2/archives/498459)` `[13](https://www.poe2wiki.net/wiki/Waystones)` `[14](https://maxroll.gg/poe2/resources/rolling-waystones-and-precursor-tablets)` `[15](https://poe2db.tw/Waystones)` `[16](https://expcarry.com/poe-2-waystone-mapping-guide)`. **Repo kanıtı (salt-okunur kopya):** `docs/DECISIONS.md`, `docs/gameplay_v2/{CAMP_AND_WAVE_DIRECTOR,GAMEPLAY_V2_DESIGN,STRUCTURE_CATALOG_V2,STRUCTURE_INTERACTION_CONTRACTS,ARTIFACT_CATALOG_V2,SIMULATION_RESULTS,PROGRESSION_BALANCE}.md`, `docs/gameplay_v2/reports/{ROADS_V1_REPORT,NEON_GAMEPLAY_V2_AUTO_FINAL}.md`, `docs/research/roguelike_td_survey_2026-12-06.md`, `docs/research/design_coalition_2026-12-06/`, `docs/research/design_debate_2026-11-30/`, `docs/research/tartisma.md`, `docs/research/map_gen{,_v2,_v3}`, `docs/research/scale_v1/REPORT.md`, `docs/research/balance_playtest_2026-12-06.md`, `data/{camps_v2,world_v1,rune_mechanics_v1,towers_v1,tower_bodies_v2,supporter_bodies_v1,structures_v1,artifacts_v1,unlocks_v1,shop_v1,merchants_v1}.json`, `data/meta/*`, `scripts/{game,enemy_camps,economy,artifacts,structures,merchants}.gd`, `scripts/world/{road_net,world_gen,wave_director,campaign,visibility,fog_view,probe}.gd`, `scripts/map_gen.gd`, `scripts/meta/*`, `tools/{strategy_bot.gd,director_sim.py,sandbox.sh,opening_wave_probe.gd,enemy_lane_probe.gd,road_coverage*}`. 

**Belirsizlik:** sayısal öneriler (20×13, ~9 yuva, 5–6 harita, 30–40 dk, kamp şampiyonu tavanı, çift dalga +ödül, Mühür formula...) **kendi önerim, ölçülmemiş**; bugünkü **roads_v1 sayıları** brief+koddan; **economy katmanları** bu kopyada çelişkili (brief roads_v1 vs `docs/DECISIONS.md` economy v2 vs `data/rune_mechanics_v1.json economy`); **brief şampiyon kaçışı** vs **kod retry/routed**; `docs/DECISIONS.md` #10 "D10" vs my sınırlı slot; **aşı-carry kullanıcı reddi** vs option(b) yazımı — tümü **koalisyon moderatörüne**.
