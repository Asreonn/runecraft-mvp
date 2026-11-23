# RuneCraft: oyun döngüsü ve bağımlılık analizi (VN2-D, 2026-11-18)

Kullanıcının isteği şuydu: mekanikleri incelemek, oyun döngüsünü ve bağımlılık yapıcılığı internette araştırmak, benzer mekanikli oyunlar hakkındaki oyuncu yorumlarına (Reddit, Steam) bakmak. Sonuçta eklenebilecek, çıkarılabilecek, basitleştirilebilecek ve detaylandırılabilecek şeyler belirlenecekti.

Bu belge bir **araştırma ve öneri** belgesidir; karar değildir. Bağlayıcı kararlar `docs/DECISIONS.md` dosyasında durur. Öneriler, kullanıcının önceki tercihleriyle (hafıza notları) çakıştığında bu açıkça yazılmıştır.

**Kaynakların niteliği:** Doğrudan Reddit başlıkları aramada az çıktı. Yalnız r/roguelites ve r/PathOfExile2'den birer yorum bulundu. Oyuncu görüşleri çoğunlukla Steam yorum özetlerinden, forumlardan ve eleştirmen yazılarından geliyor. Steam özet sitelerinin (vaporlens vb.) bir kısmı otomatik özet olduğu için bu belgede yalnız birden fazla kaynakta tekrar eden bulgular kullanıldı.

---

## 1. Özet: beş madde

1. **RuneCraft'ın kancası doğru yerde:** "basit kurallardan beklenmedik güçlü kombinasyon". Benzer oyunlarda en çok övülen şey build denemesi ve kombinasyon keşfidir: GemCraft gem birleştirme, 9 Kings, Noita asaları, PoE destek gemleri.
2. **En büyük risk karmaşıklık ve okunamazlık.** Aynı oyunların en sık eleştirisi "tablo (spreadsheet) gibi karmaşık" ve "tooltip/DPS bilgisi güvenilmez" yorumlarıdır.

   RuneCraft'ta şu katmanlar üst üste biniyor:
   - 13 rün × 5 yetenek, sınırsız aşı;
   - kule sınıfı, nadirlik, pasif yuvalar;
   - Kutsal Eser, tüccar havuzları, paketler;
   - Mana ile Mana Taşı ve keşif bedeli.

   Bu yük bugünkü haliyle yeni oyuncu için fazla.
3. **Derin craftın ödülü oyuncuya görünmüyor.** Ölçümlerde G5 yerli rünler aşılı yapılardan mana başına daha güçlü çıkıyor (VN2-A bunu düzeltiyor). Ama sayılar düzelse bile oyuncu "bu craft işe yaradı mı?" sorusunun cevabını oyun içinde görmüyor. Benzer oyunlarda bu açık, en çok şikâyet edilen eksik oluyor.
4. **Sürekli geri dönme isteği kısa döngü ve hızlı yeniden başlamayla gelir.** Bir dalgada ödül seç → build'i güçlendir → hayatta kal döngüsü ve "aklımda denemek istediğim bir kombo var" duygusu bunu sağlar. RuneCraft'ta harita/koşu sonu bir hedef ve koşular arasında taşınan hafif bir ilerleme yok. Overhaul v2 kalıcı ilerlemeyi bilinçli olarak dışarıda bırakmış.
5. **En sık eleştiri grind ve zorluk sıçramaları.** Rogue Tower, GemCraft, 9 Kings ve Thronefall'da tekrar eden eleştiriler bunlar. Kalıcı ilerleme eklenecekse güç değil **seçenek/keşif** açmalı, aksi halde grind şikâyeti gelir.

---

## 2. RuneCraft'ın bugünkü döngüsü (koddan ve kararlardan)

| Katman | Süre | İçerik |
|---|---|---|
| **Mikro (dalga içi)** | 30–120 sn | Kuleler otomatik vurur. Oyuncu hız düğmesi, erken çağrı (+mana) ve keşif ışığı kullanır, yoğunluğu izler. Aktif karar azdır. |
| **Mezo (dalga arası)** | 20 sn geri sayım ya da oyuncunun çağrısı | Mana/taş harcar: rün/kule/paket alır, combine (G1→G5), aşı (craft masası, ücretli), soket, pasif. Sisi keşfeder (karo başına 2 mana), POI kararları verir (runestone, sunak, mağara (çanta/tuzak), kervan, kabile, eser teklifi). Tüccar katılımı da burada olur. |
| **Makro (harita)** | 5 dalgalık kamp zincirleri, kamp bossları | Son kamptan sonra yeni harita. Kale canı 20, kaybedince koşu biter. |
| **Meta (koşular arası)** | yok | Overhaul v2 kalıcı para/ağacı bilinçli olarak dışarıda bırakıyor. |

Döngüde güçlü olan yanlar:
- mezo katmanında karar yoğunluğu yüksek;
- keşif (sis, POI) "ne çıkacak" merakı yaratıyor;
- mağaranın "kazancı çantada tut, tuzak hepsini yakar" kuralı iyi bir şansını zorlama (push-your-luck) kararı.

Zayıf yanlar:
- mikro katmanda oyuncu çoğunlukla seyirci;
- makroda koşunun nereye vardığı belirsiz (hedef/skor yok);
- meta katman yok.

---

## 3. Araştırma bulguları: sürekli oynatan döngüler

| Bulgu | Kanıt | RuneCraft için anlamı |
|---|---|---|
| **Kısa koşu ve hızlı yeniden başlama** "bir tur daha" etkisinin temelidir | Slay the Spire koşusu 45–90 dk; Vampire Survivors daha kısa. Yorumcular hızlı geri dönmeyi tekrar denemenin ana nedeni sayıyor (r/roguelites, roguelite analizleri) | Tam koşu süresi ölçülmeli. Kısa mod (tek harita/3 kamp) düşünülebilir |
| **"Aklımda denemek istediğim bir kombo var"** | r/roguelites yorumu: yeni koşuyu bir kombo/desteyi denemek için başlatıyor; 9 Kings'te en çok övülen şey build denemesi | RuneCraft'ın aşı sistemi tam bunu üretir. Yeter ki oyuncu bir sonraki denemeyi **hatırlayabilsin ve hedefleyebilsin** |
| **3'ten 1 seç + atla** ödülü | Slay the Spire kart ödülü; atlamanın da değeri var (deste inceltme) | Paket seçimi zaten var. "Atla" ödüllü olabilir (küçük mana ya da taş) |
| **Dalga dalga gerilim: seç → güçlen → hayatta kal** | TD-roguelite mağaza açıklamaları ve yorumlar | Var. Ödülü her dalga sonuna dağıtmak gerilimi korur |
| **Meta ilerleme kaybı yumuşatır, ama grind şikâyeti getirir** | Rogue Tower'da en büyük eksi "grind"; GemCraft ve 9 Kings'te "grindy progression"; BTD6'da bilgi ağacının yeni oyuncuyu ezmesi | Kalıcı ilerleme gerekiyorsa **güç değil yeni seçenek** açmalı |
| **Karmaşıklık ancak okunabilirse sevilir** | GemCraft: füzyon "öne çıkan özellik", ama "spreadsheet gibi". PoE: tooltip'ler "güvenilmez", destek geminin DPS'i görünmüyor, oyuncular DPS hesaplayıcıyla karar veriyor. 9 Kings: oyuncular düşman/kule istatistiği istiyor | Aşı karmaşıklığının bedeli **net sayısal geri bildirimle** ödenmeli |
| **Sade döngü + güçlü görsel kimlik** | Thronefall: "öğrenmesi kolay, ustalaşması zor", gündüz kur / gece savun; eleştirisi zorluk sıçramaları ve "savaş geri bildirimi eksik" | Yeni ışık/gölge görünümü (VN2-C) bu yönde. Vuruş hissi (juice) ve okunur savaş geri bildirimi aynı ölçüde önemli |
| **Dalga arası ölü zaman** | TD forumları: "dalgayı bitirdim, sayaca bakıyorum". Çözüm erken çağrı / 2× hız | Erken çağrı ve 1×/2×/3× var. Ölü zaman sorun değil |
| **Ortaya çıkan (emergent) kombinasyon keşfi** | Noita asaları ve Balatro: "oyunu kırma" hissi | Overhaul v2 hedefiyle aynı. Kırılan kombinasyonun **ekranda görülmesi** gerekir (meteor sayısı, zincir uzunluğu) |
| **Şansını zorlama (push-your-luck)** | Çerçeveleme davranışı değiştirir ("kazancını koru" ile "kaybetme riski"); kayıp asimetrisi | Mağara/Seraph doğru tipte karar. Oranlar gizli kalsın (kullanıcı kararı), ama sonuç anı dramatik olsun |
| **Metrik odaklı denge** | Slay the Spire GDC 2019: kart seçim/kazanma oranları ile denge | RuneCraft'ta başsız oyuncu botu ve simülasyonlar var. Koşu günlüklerinden seçim/kazanma oranı çıkarılabilir |

---

## 4. Benzer mekanikli oyunlar: oyuncu yorumları

| Oyun | Benzerlik | Sevilen | Eleştirilen |
|---|---|---|---|
| **GemCraft** (Chasing Shadows, Frostborn Wrath) | **En yakın akraba:** aynı gemleri birleştirerek derece yükseltme, çok renkli gemler | Füzyon/özelleştirme derinliği, tekrar oynanabilirlik | "Spreadsheet gibi karmaşık" kurallar, grind, (Frostborn) beklenenden zor ve performans sorunları; forumlar "optimal birleştirme" matematiğiyle dolu |
| **Path of Exile** destek gemleri | Bir yeteneğe destek bağlama ≈ aşı | Alt tuşuyla anahtar kelime inceleme | Tooltip güvenilmez, destek DPS'i görünmüyor, yeni oyuncu bunalıyor. Rehberler kademeli tanıtım öneriyor |
| **Noita** | Asaya büyü dizme, iç içe tetikleyiciler | Ortaya çıkan absürt kombinasyonlar | Öğrenme duvarı, wiki zorunluluğu |
| **9 Kings** | Roguelike krallık savunması, kart kombinasyonu | Build denemesi, erişilebilir ama bağımlılık yapıcı | Hata/performans, geç oyunda zorluk dengesi, **düşman/kule istatistiği eksikliği** |
| **Rogue Tower** | Roguelike TD, yol keşfi | Minimal ama zengin | Grind; belli kilometre taşlarından sonra tekrar oynama isteği düşüyor |
| **Thronefall** | Minimal TD + RTS, kral olarak sahada olmak | Sade döngü, görsel stil, zamanı oyuncu ilerletiyor | Zorluk sıçramaları, minimalizm yüzünden savaş geri bildirimi zayıf |
| **Bloons TD 6** | Klasik TD, kahramanlar, paragon (üç yolu birleştiren süper kule) | Uzun ömür, düzenli güncelleme, "birleştirince süper birim" hedefi | Kalıcı bilgi ağacının yeni oyuncuyu ezmesi |
| **Slay the Spire** | Koşu yapısı, 3'ten 1 ödül | Kısa koşu, atlama kararı, metrikle denge | Mağazaların seyrek olması kararları keskinleştiriyor (bazılarına göre fazla katı) |

**Ortak ders:** Kombinasyon sistemi oyunun kalbi olarak seviliyor, ama oyuncu ancak sonucu **görebildiği ve ölçebildiği** sürece onu seviyor. Görünmez hesap ("pressure R^-α", "depth_base") oyuncu için yoktur. Oyuncu yalnızca ekranda gördüğü sonuca (meteor sayısı, ölen düşman, DPS) tepki verir.

---

## 5. Öneriler

Öncelik: **Y** yüksek, **O** orta, **D** düşük. Emek: **S** küçük, **M** orta, **L** büyük.

### 5.1 Eklenebilecekler

1. **Dalga sonu hasar tablosu (Y, S–M).** Dalga bitince her kule için tek satırlık bir çubuk gösterilir: toplam hasar ve hasarın aşı dallarına göre payı (ör. "Meteor Yağmuru %62"). Çubuk ve sayı yeterli, açıklama metni gerekmez.
   - Neden: PoE ve 9 Kings yorumlarının ana şikâyeti DPS/istatistik görünmemesi. Derin craftın değerini oyuncuya gösterir.
   - Uyum: kullanıcının "craft önizlemesi yok" kararıyla çakışmaz, çünkü bu craft sonrası bir ölçüm. Kod tarafında savaş ölçüm aralığı ve kule DPS'i zaten var (`inspect_dps_help`).
2. **Rün kodeksi / keşif defteri (Y, M).** Oyuncunun bulduğu her yeni "donör yeteneği → hedef yuvası" eşleşmesi, ilk kullanımda bir kodeks sayfasına işlenir (ör. 65 × N ızgara, keşfedilen hücreler ışıklı).
   - Neden: güç vermeden kalıcı hedef sağlar ve grind şikâyeti getirmez. Noita/Balatro tarzı keşif tatmini sunar ve oyuncuyu "denemediğim kombo" ile yeni koşuya çeker.
   - Uyum: Overhaul v2'nin "kalıcı para birimi yok" kuralıyla çakışmaz. Kodeks yalnız kayıttır.
3. **Koşu sonu özeti ve skor (O, S).** Koşu bitince ulaşılan harita/kamp, en güçlü kule, en derin aşı ve toplam öldürme gösterilir. Seed'le aynı haritayı tekrar deneme düğmesi de eklenebilir. Seed zaten var; "günlük seed" ucuz bir ek.
4. **Zorluk kademeleri (Ascension benzeri) (O, M).** Kazanılan koşudan sonra bir sonraki kademe açılır (+düşman canı, daha az mana, kamp başına ek boss özelliği). Slay the Spire'da tekrar oynamanın ana motoru budur.
5. **Sonraki dalga göstergesi (O, S).** Geri sayımda sonraki dalganın düşman türleri ikonlarla gösterilir (zırhlı, hızlı, şifacı, boss). Böylece "zırhlıya karşı derin craft, kalabalığa dağıtıcı" kararı anlamlı olur. Kullanıcının "açıklama metni yok" kuralına uyar: yalnız ikon ve sayı.
6. **"Atla" ödülü (D, S).** Paket seçiminde hiçbir şey almamak küçük bir taş/mana verir (StS'deki deste inceltme kararının karşılığı).

### 5.2 Çıkarılabilecekler / azaltılabilecekler

1. **Kule nadirliğindeki stat zarları (O, S).** Sınıf, nadirlik, stat rolleri, pasif yuvalar, rün ve eser altı ayrı güç kaynağı. Nadirlik yalnız pasif yuva sayısını belirlesin; rastgele stat rolleri kalksın. Bu, RNG gürültüsünü ve "spreadsheet" yükünü azaltır.
2. **Para birimlerinin sayısı (O, M).** Mana (kill + rün geliri), Mana Taşı ve keşif bedeli (mana) var. Taşın tek ve net bir rolü olmalı (ör. yalnız craft ücreti ve nadir alışveriş). Mana gelir/harcama kanalları da azaltılmalı. Kesin karar VN2-B mana önerisiyle birlikte verilmeli.
3. **Tüccar katılımı ve ayrı havuzlar (D, M).** Yeni oyuncu için görünmez bir kural. Ya katılım tek bir görünür seçime indirilmeli, ya da "kaleye katılmış tüccar" kalıcı bir dükkân yuvası olarak gösterilmeli.

### 5.3 Basitleştirilebilecekler

1. **Oyuncuya görünen aşı kuralı tek cümle olmalı (Y, S).** İçeride pressure modeli kalır. Oyuncuya şu tür bir kural yeterli: "Her derinlik aşının hasarını artırır; çok hedefe yayılan aşılar hedef başına daha az vurur." Bu cümle sayıyla desteklenir (5.1/1'deki tablo) ve uzun ipucu metni gerekmez.
2. **Kademeli tanıtım (Y, M).** PoE rehberleri ve 9 Kings'in erişilebilirlik övgüsü aynı yönü gösteriyor. İlk haritada yalnız rün alma ve combine açık olur, aşı masası ilk kamp bossundan sonra açılır, pasifler/eserler daha sonra gelir. Her sistem bir kamp ödülüyle "açılır". Bu, öğretici metin değil, oyun içi kilittir; kullanıcının "açıklama yok" kuralına uyar.
3. **Aşı ağacı ekranında derinlik sınırı (O, S).** Sınırsız derinlik kuralda kalabilir, ama craft masası ilk 3 seviyeyi doğrudan gösterip daha derini katlayabilir. Radyal ağaç zaten var; yalnızca katlama gerekir.

### 5.4 Detaylandırılabilecekler

1. **Craft gücünün ekranda büyümesi (Y, M).** Kullanıcı "meteor sayısı arttığı için çok çok güçlü olmalı" dedi. Güç yalnız sayıda değil görüntüde de büyümeli:
   - daha çok meteor = gökte görünür meteor yağmuru, kamera sarsıntısı, krater birikimi;
   - derin zincir = zincir boyunca ışığın derinlikle renk değiştirmesi.

   VFX sistemi bunu veri olarak taşıyabilir (`data/vfx_styles_v1.json`). Noita/Balatro'daki "oyunu kırdım" anı görsel olarak yaşanmalı.
2. **Mağara / Seraph sonucu anı (O, S).** Oranlar gizli kalsın (kullanıcı kararı). Ama sonuç anı (çanta yanması ya da çift ödül) kısa, dramatik ve sesli bir animasyon olsun. Çerçeveleme araştırması "kazancını koru" dilinin daha temkinli seçim ürettiğini gösteriyor; çantadaki kazanç ekranda birikirken görünmeli.
3. **Düşman tipleri ile build sınaması (O, M).** Zırhlı, şifacı, kontrol dirençli ve hızlı düşmanlar zaten var. Haritaların ağırlıklı düşman profili olsun (ör. "zırhlı harita"), sonraki dalga göstergesiyle birlikte. Böylece "dağıtıcı mı, derin mi" sorusunun her haritada farklı cevabı olur ve tek baskın build oluşmaz (VN2-A hedefi).
4. **Mikro katmana küçük bir aktif karar (D, M).** Thronefall'ın kralı, BTD6'nın yetenekleri gibi: kalenin uzun bekleme süreli tek bir aktif gücü (ör. seçilen kulenin rününü 5 sn aşırı yüklemek). Dalga sırasında oyuncu seyirci kalmaz. Overhaul v2'deki "Tanrı Himayeleri" bunun doğal yeri olabilir.
5. **Zorluk eğrisinin ölçülmesi (Y, S).** Eleştirilen oyunlarda en sık eksi zorluk sıçramaları. BA18 denge modeli (`tools/balance_model.py`) ve başsız oyuncu botu var. Her harita geçişinde kale canı kaybı dağılımı ölçülmeli; sıçrama olan dalgalar işaretlenmeli.

---

## 6. Önerilen sıra (kısa yol haritası)

1. VN2-A denge (çalışıyor), ardından **dalga sonu hasar tablosu** (5.1/1). Derin craftın değeri görünür olur.
2. **Kademeli tanıtım** (5.3/2) + **sonraki dalga göstergesi** (5.1/5). Yeni oyuncunun ilk 15 dakikası.
3. **Rün kodeksi** (5.1/2) + **koşu sonu özeti** (5.1/3). "Bir tur daha" kancası.
4. **Zorluk kademeleri** (5.1/4). Uzun süreli tekrar oynanabilirlik.
5. Sadeleştirmeler (5.2): kullanıcı onayıyla, mana önerisiyle birlikte.

Her adım, başsız oyuncu botuyla koşu süresi, ölüm dalgası ve seçim oranları ölçülerek kabul edilmeli (Slay the Spire'ın metrik yaklaşımı).

---

## Kaynaklar

- [r/roguelites: What was the initial hook that got you invested](https://redlib.belloworld.it/r/roguelites/comments/196kton/what_was_the_initial_hook_that_got_you_invested)
- [Why We Can't Stop Playing These Roguelites (feedme.design)](https://www.feedme.design/why-we-cant-stop-playing-these-roguelites)
- [Drill Core Review – Indiecator](https://indiecator.org/2025/08/10/drill-core-review/)
- [Pocket Tactics: roguelikes like Slay the Spire 2 and Balatro](https://www.pockettactics.com/roguelikes-changed-my-life)
- [GemCraft – Chasing Shadows review summary (vaporlens)](https://vaporlens.app/app/296490/gem_craft_chasing_shadows)
- [GemCraft – Frostborn Wrath review summary (vaporlens)](https://vaporlens.app/app/1106530/gem_craft_frostborn_wrath)
- [Gamezebo GemCraft review](https://www.gamezebo.com/reviews/gemcraft-review/)
- [Armor Games forum: Gemcraft CS semi-optimal combining](https://armorgames.com/community/thread/12309682/gemcraft-cs-semi-optimal-combining-method-for-mana-gems-and-amps?page=3)
- [Rogue Tower on Steam](https://store.steampowered.com/app/1843760/Rogue_Tower), [Rogue Tower (gamebrain)](https://gamebrain.co/game/rogue-tower), [Steambase reviews](https://steambase.io/games/rogue-tower/reviews)
- [Thronefall review – Siliconera](https://www.siliconera.com/review-thronefall-is-a-beautifully-simplistic-rts-game/), [The Sixth Axis](https://www.thesixthaxis.com/2023/08/03/thronefall-review/), [Start Menu](https://www.startmenu.co.uk/home/review-thronefall), [Gameluster EA review](https://gameluster.com/thronefall-early-access-review-king-for-a-wave/)
- [9 Kings review summary (vaporlens)](https://vaporlens.app/app/2784470/9_kings), [Steam Deck HQ 9 Kings](https://steamdeckhq.com/game-reviews/9-kings/), [Notebookcheck](https://www.notebookcheck.net/This-indie-strategy-game-with-92-positive-reviews-leaves-Early-Access-today.1448796.0.html)
- [PoE forum: tooltips and support gem synergy clarity](https://www.pathofexile.com/forum/view-thread/3612278), [PoE forum: support damage info](https://webcdn.pathofexile.com/forum/view-thread/3893140), [Steam PoE2 discussion](https://steamcommunity.com/app/2694490/discussions/0/830448327606711044), [Mobalytics PoE2 skill gem system](https://mobalytics.gg/poe-2/guides/skill-gem-system)
- [Noita review – PC Gamer](https://pcgamer.com/noita-review), [Noita wand mechanics guide](https://noita.wiki.gg/wiki/Guide:_Wand_Mechanics)
- [Roblox DevForum: What makes TD games boring or repetitive?](https://devforum.roblox.com/t/what-makes-td-games-boring-or-repetitive/2807796), [itch.io TD feedback](https://itch.io/post/5884193), [Whitevale Defender: the one problem with all TD games](https://www.moddb.com/games/whitevale-defender/features/the-one-problem-with-all-tower-defense-games)
- [Defender's Quest: Optimizing TD for focus and thinking (Game Developer)](https://gamedeveloper.com/design/optimizing-tower-defense-for-focus-and-thinking---defender-s-quest)
- [GDC 2019: Slay the Spire metrics-driven design and balance](https://gdconf.com/news/learn-slay-spires-successful-metrics-driven-approach-game-balancing-gdc-2019), [Slay the Spire card rewards wiki](https://slay-the-spire.fandom.com/wiki/Card_Rewards)
- [Vampire Survivors developer on its design (80.lv)](https://80.lv/articles/vampire-survivors-developer-on-its-design-sudden-success), [The Secret Sauce of Vampire Survivors](https://jboger.substack.com/p/the-secret-sauce-of-vampire-survivors), [Kotaku: Ball x Pit](https://kotaku.com/ball-x-pit-vampire-survivors-balatro-roguelike-2000642155)
- [Push Your Luck: risk-and-reward loops (NoobFeed)](https://www.noobfeed.com/articles/push-luck-risk-reward-loops-modern-games), [Ghost of Yotei bounty runs math](https://outof.games/news/9553-ghost-of-yoteis-bounty-runs-and-the-math-nobody-talks-about/)
- [Bloons TD 6 wiki](https://bloonswiki.com/Bloons_TD_6), [Steam BTD6 discussion](https://steamcommunity.com/app/960090/discussions/0/3202617741916773899)
