<!-- seytanin_avukati · opencode/big-pickle -->
Önce gerçekleri dosyalardan doğrulayayım; sonra araştırma ve pozisyon.
# RuneCraft — Şeytanın Avukatı Pozisyonu (Tur 1)

**Tez:** Oyun bilgi eksikliğinden değil, **bahis** eksikliğinden sıkıcı. Oyuncuya her dalga "hangi cepheyi bilerek zayıf bırakıyorsun?" diye sorulmuyor; sorulan tek soru "biraz daha hasar var mı?" ve cevabı hep "evet, aynı kuleye". Koalisyonun üç üyesi de bunu **daha çok bilgi** (rozet, etiket, telegraf) ve **daha çok para** ile çözmeye çalışıyor. İkisi de aynı soruya aynı cevabı veriyor; bu yüzden onların çözümü döngüyü hızlandırır, kırmaz.

---

## S1. TEŞHİS — En önemli 6 sorun

| # | Sorun | Kanıt (dosya:satır / sayı) | Oyuncu bunu nasıl yaşar |
|---|---|---|---|
| **1** | **Zorluk eğri değil, iki uç.** Aynı hesap, aynı tarif, iki harita: biri neredeyse hiç vurulmuyor, öteki her dalga vurulup 8. dalgada ölüyor. | `playlogs/run_2026-12-05_14-14-09_seed96332_map1.md`: Map 1'de 15 dalganın 11'i **−0** (W8–W15 tamamı sıfır); Map 2'de 8 dalganın 6'sında hasar, W4'te tek dalgada **−10/20**, W8'de kale 0. | "Aynı şeyi yaptım; biri geçti, biri geçmedi." Bu zorluk değil, kura hissi. |
| **2** | **Tek gerçek düşman şampiyon.** Diğer 16 tür kale hasarı üretmiyor; onlar sadece hasar sayacı. | `balance_playtest_2026-12-06.md:17`: "Şampiyon dalgaları dışında oyuncu **her şeyi** öldürüyor." Aynı dosya:15–16: kazanılan koşudaki üç kaybın üçü de patron sızıntısı (w3 −4, w4 −5, w7 −5). | "15 dalga boyunca hiçbir şey olmuyor; sonra bir patron kaçıyor ve koşu bitiyor." |
| **3** | **Hasar tek kuleye biniyor — ama sebep aşı değil, raf.** Yeni hesapta satın alınabilir tek `common` saldırgan var. | Log W15: 6 kulenin **5'i Sentinel** (T0,T1,T2,T4,T5), biri Hunter. `DECISIONS.md:2218`: "yeni hesapta yalnız Nöbetçi common olduğu için" raf onunla dolar. `unlocks_v1.json start.bodies`: hunter(uncommon), ricochet(rare), prism(rare), sentinel(common). Hasar: 767 / 682 / 155 / 152. | "6 kule kurdum, 2'si hiç ateş etmedi; nedenini bilmiyorum." |
| **4** | **Yerleşim bir karar değil, kumar.** Kalıcı kule, haritanın %82'si görünmezken konuyor; geri alma cezası ağır, düzeltme yolu RNG. | Log W15: `map: explored 18.2%`, `structures used 0`. `GAMEPLAY_V2_DESIGN.md:156` (D22): satış %50 iade, sınırsız taşıma yasak. Tek kurtarma: Abandoned Forge, `per_map: 1`, yol kenarında rastgele (`structures_v1.json`). | "Kuleyi koydum, işe yaramadı; elimden bir şey gelmiyor." |
| **5** | **Oyunun kimliği — aşılama — çoğu dalgada görünmez.** Oyuncu 40–50 mana ödüyor, aşının hiçbir şey yapmadığını ancak araçta görebiliyor. | Log W15: `SILENT chain>water3` (host 18 kez tetiklendi), `SILENT fire_trail>ice3` (48 kez). W12: 2 SILENT + 2 IDLE / 6 kule. `SILENT/DOMINANT` yalnız `tools/run_log_report.py:6-7`'de tanımlı; `scripts/`+`ui/` içinde geçmiyor. Üstelik `rune_mechanics_v1.json:648` `craft_ui.preview: false` (kullanıcı kararı). | "Aşı yaptım, ne yaptığını bilmiyorum; zaten hep aynı rünü basıyorum." |
| **6** | **Harita geçişi tarifi siliyor; oyuncu aynı 30 tıklamayı baştan yapıyor.** Ve 785 mana "fazla" değil — bir sonraki haritanın yeniden alım bütçesi. | `game.gd:2695 _clear_run()`: `inventory[i]=null`, `armory.clear()`. `game.gd:1221 _next_map()` yalnız mana/taş/eser taşıyor. Log Map 2 W1: **12 buy_rune + 6 combine + 2 craft**, sonra 785→466. | "Yeni haritaya geçtim, ilk işim eski tarifi dükkândan geri almak." |

---

## S2. HEDEF KİMLİK

**"Strateji yaptıran ama hardcore olmayan" = her dalgada tek, geri alınabilir bir bahis.** Kaybedince ne olduğunu anlarsın; kayıp koşuyu bitirmez, borca dönüşür. Savaş izlenir (Model A), karar hazırlıkta verilir.

**Oyuncunun her dakika sorduğu soru şu olmalı:**
> "Bu dalgayı **hangi cepheden** karşılıyorum ve **hangi cepheyi bilerek** zayıf bırakıyorum?"

Claude'un önerdiği "hangi kuleye güveniyorum?" hâlâ bir hasar sorusu; eksik olan fiil **fedakârlık**. Bugün oyunda "bir cepheyi bilerek zayıf bırak, karşılığında şunu al" diye bir şey yok; bu yüzden oyuncu 785 manayla oturuyor.

| Referans | Alınacak (somut) | Alınmayacak |
|---|---|---|
| **Thronefall** | Gece/gündüz tek ekranda planla→savun; az kule, net rol ([inceleme](https://digitalchumps.com/thronefall-review/)) | 10 seviyelik kampanya şişkinliği |
| **Monster Train** | Aynı düşmanın katman katman geçmesi → aynı yolun iki kule kesitinden geçmesi ([Steam](https://store.steampowered.com/app/1102190/Monster_Train/)) | Kart oyunu döngüsü |
| **Hades** | Her yenilgi ilerletir + **isteğe bağlı** God Mode ([RPS](https://www.rockpapershotgun.com/hades-god-mode-hell-mode), `meta_power_research_2026-12-06.md:27`) | Boon/oda rastgeleliği |

**Into the Breach'i örnek almıyorum.** Orada bilgi değerli çünkü gördükten sonra **sıra tabanlı hamle** var. Model A'da hamle yok; ItB tarzı önceden gösterme, oyuncuya "gelecek treni izletir". ItB'den alınacak tek şey bilgi değil, **bilgiye 1:1 bağlı ön-taahhüt** (her dalga için önceden kurulmuş tek cevap). Yoksa telegraf boş.

**Süre:** 3 harita × **10–12 dalga**, toplam 25–35 dk (bugünkü 15 dalganın 8'i zaten boş geçiyor — S1#1). Dalga arası: 1 büyük karar (yönlendirme/kule/aşı) + en fazla 2 küçük işlem.

**Çelişkiye tavır:** "Yeni hesap 1. biyomda kaybetmeli" bir **kural değil, sonuç** olabilir. Bu kararı doğrulayan `0/57` ölçümü, `new_runs_all_unlocked = true` ile koşan bir botun sonucu (`PROGRESSION_BALANCE.md:8`); insan logunda taze hesap Map 1'i 5/20 ile bitiriyor. Yani oyun yeni oyuncuya "kolay" değil, **yazı tura** geliyor. Doğru hedef: taze hesap **gördüğü** şampiyona, dalga 8–10'da kaybetsin; görmediği 4. dalga kalesine değil. Güvenlik valfi: varsayılan kapalı "Kader Desteği" (her yenilgide +%2 direnç, tavan %80).

---

## S3. "TEK CANAVAR KULE" DÖNGÜSÜ

**Kök neden aşı ücreti ya da derinlik değil.** Ölçülen koşuda derinlik zaten 1 (`max_graft_depth: 1`, `unlocks_v1.json`) ve tarif `electric3{electric_hit:[fire3:fire_trail], chain:[ice3:chill]}` = **derinlik 1, genişlik 2**. Yani "derinliği 3'e sabitle" önerisi (Claude, Nemotron) bu koşuda **hiçbir şeyi değiştirmezdi**. Konsantrasyon üç şeyden geliyor:

1. **Raf tek gövde veriyor** (S1#3) → her koşu aynı topla başlıyor.
2. **Destek tek saldırganı çarpıyor** → 2 destek + 1 saldırgan, 3 saldırgan + 1 destekten iyi.
3. **Hedef doktrini kilitli** → `targeting.gd` dört politika + iki zehir politikası tanımlıyor, ama varsayılan `first` ve seçici Grace **DT15** ile açılıyor (`game.gd:2124`).

| Mekanik (Model A'ya uygun) | Nasıl | Neden kafa yormaz |
|---|---|---|
| **1. Gövde başına aşı yuvası (genişlik tavanı)** | G1=1, G2=2, G3=3 yuva; her donör bir yuva. Fazla rün ya yeni kuleye ya satışa. | Tek bakışta görülen sınır; motor değişmez, yalnız giriş kuralı. |
| **2. Destek = alan aurası** | Yarıçaptaki **tüm** saldırganlara zayıflatılmış amp. "1 canavar + 2 destek" yerine "3 saldırgan + 1 destek" kazanır. | Kurulum otomatik; savaşta mikro yok. |
| **3. Hedef doktrini dalga 1'den açık** | `first / last / strongest / weakest` hazırlıkta kule başına seçilir. Aynı rün iki kulede iki farklı iş yapar (ön cepheyi tut / şampiyonu avla). | Savaş öncesi tek tık; Model A'yı bozmaz. |

**Gemini'nin fikirleri:**

| Fikir | Karar |
|---|---|
| Susturan düşman | **Hayır.** Model A'da susturulan kuleyi düzeltemezsin; `clockwright` zaten 1,2 sn durdurma yapıyor (`rune_mechanics_v1.json`). Cezayı izlemek strateji değil. |
| Aşırı ısınma/soğuma | **Hayır.** Aynı sebep: müdahale yok. |
| Kuleler arası kombo | **Zaten var** (ıslak→iletim, yanma→itme, donma→kırılma). Yeni sistem eklemek yerine **görünür yap**; 3 SILENT bunun kanıtı. |

**Koalisyonun "ücretsiz kule taşıma" önerisine itiraz:** rozet zaten yönü ve rütbeyi gösteriyor (`scripts/world/front_markers.gd`). Ücretsiz taşımayla her dalga "rozet nereyi gösteriyorsa topu oraya taşı"ya indirgenir — bu, sahibin şikâyet ettiği tek-top döngüsünün **daha kötü** hâli, çünkü yerleşim riski de sıfırlanır. Yerine **paralı barikat/yonlendirme** (S4).

---

## S4. HARİTA VE KOŞU YAPISI

**4 yol gidiyor; yerine: 2 yaklaşım koridoru + kaleye yakın ortak gövde (yolun son ~%50'si).**

- **Neden 2, 3 değil:** menzil 4, yollar arası ≥3 karo, **hiçbir hücre iki ana yolu görmüyor** (`DECISIONS.md:2751`). 4 yol = en az 4 silahlı kule; ölçülen 6 kulenin 2'si zaten boşta. 2 koridor + ortak gövde, **3–4 kuleyle** tam kapsama verir. 3 kol hâlâ "her kola bir kule" vergisi.
- **Neden "tek büyük harita" değil (Nemotron):** oyuncu bugün haritanın **%18.2'sini** geziyor ve 0 yapı kullanıyor. Haritayı büyütmek kullanılmayan alanı büyütür. Küçült; yapıları ana rotaya koy ki ayağı takılsın.
- **Yeni kaldıraç: barikat/yonlendirme.** Hazırlıkta mana ödeyip bir koridoru bir dalga için kapat; dalga diğerinden gelir. Rozet artık **cevap** değil, **bahis**: "hangi koridoru kapatırsam öteki için yeterim?" Maliyeti var, geri dönüşü var, Model A bozulmuyor.
- **Düşman ritmi:** mevcut `kind_first_wave` + `kind_tier` kalsın; açılış (3 normal → koşucu → brute, `camps_v2.json director.opening`) doğru. Yeni davranış 2–3 dalgada bir, **asla final dalgasında**.
- **Aşılama zamanı:** zaman değil, **gerekçe** yok. 785 mana harcanmıyor çünkü ikinci tarifin işe yarayacağı bir cephe yok. Ortak gövde + barikat, ikinci tarifi anlamlı kılar.
- **Uzunluk:** 15/15/16 → **10/12/12**. Kale 5'te dururken 8 dalga oynamak yerine, kale 5'te dururken 3 dalga oyna ve bitir. Fortress her haritanın **son** dalgası olsun; Map 2'de kale hiç ateş etmedi (`camps_v2.json` fortress 5/5, koşu W8'de bitti).

---

## S5. EKONOMİ VE İLERLEME

**"İlk biyomda ancak 3 kule" bir gelir sorunu değil; marjinal değer sorunu.** Kanıt: oyuncu Map 1'i **150 taş ve 6 kuleyle** bitiriyor; 4. gövde `7 × 1.26³ × 0.85` ≈ **12 taş**. Tarihsel koşuda 3 kuleyle **419–577 taş** elde tutuluyor, 4. Sentinel 63 taş (`PROGRESSION_BALANCE.md:77`). Yani oyuncu **alamıyor değil, istemiyor** — çünkü rünü yok, destek aurası yok, hedefi `first`.

Asıl darboğaz **rün**: 120 mana, G1 40, birleştirme 10/20 → tek G2 = **104 mana**. Dalga 1'de **tek silahlı kule** var. Map 2 W1 logu bunu birebir gösteriyor: T0 runesiz 0 hasar, T1 silahlı.

| Karar | Bugün | Öneri | Gerekçe |
|---|---|---|---|
| Başlangıç | 120 mana / 24 taş | 120 mana + **2 bedava G1 rün (farklı aile)** | Dalga 1'de iki silahlı kule; "3 kule" hissi biter |
| Kule fiyatı | 1.18 (16/18 biyom-2) | **Dokunma** | Zaten ayarlı; indirim = daha çok boşta kule |
| Geç mana | 785 birikiyor | **Taşımayı kes** (S1#6) | Fazlalık "harcanacak para" değil, yeniden alım bütçesi |
| Kalıcı güç | Lütuf + 84 düğümlü Uzmanlık + KRP | **Lütuf (içerik) + tek deterministik merdiven**: 6/18/36 puanda +20 mana / +2 kale canı / +1 başlangıç rünü | Yeni para birimi **yok**; KRP şansı kalksın |
| Zorluk valfi | yok | **Kader Desteği** (varsayılan kapalı, +%2/yenilgi, tavan %80) | Hades modeli; "hardcore olmasın" isteğini kural değiştirmeden karşılar |

Kaynak: Hades God Mode %20 başlangıç, ölüm başına +%2, %80 tavan ([RPS](https://www.rockpapershotgun.com/hades-god-mode-hell-mode); `meta_power_research_2026-12-06.md:27`).

**Kritik itiraz:** "Geç manayı kule seviyesine (+%15) çevir" (Claude/Nemotron) önerisi, sahibin şikâyetinin **tanımı**: aynı topa yatırım. Fazlalığı **mekâna** çevir — bir dalgalık yedek gövde, barikat, keşif. Çarpan değil, seçenek sat.

---

## S6. KARMAŞIKLIK BÜTÇESİ

**Kesilecek şey içerik değil, ritüel.** Kanıt: kazanılan koşuda oyuncu **0 yapı** kullandı, haritanın **%18.2'sini** gördü ve yine de 3 SILENT aşıyla oynadı. Yani 7 yapı türü, sis/keşif ve 82% harita zaten pratikte "kesilmiş" — onları silmek kozmetik. Yük **hazırlık ritüelinde**: keşif → dükkân → birleştir → aşıla → yuvala → yerleştir → hedef → başlat, üstüne 3 ağaç.

| Sistem | Karar | Gerekçe |
|---|---|---|
| **7 yapı türü** | Ana rotada **Rün Taşı + Demirhane garantili**; mağara/kervan/sunak yan POI'ye, ödülü görünür | Kazanan koşuda 0 kullanım |
| **Sis / keşif ışığı / wisp** | Elle keşif eylemini **kaldır**; sis yalnız ödülü saklasın, savunma hattını değil | %18.2 keşif = kimse kullanmıyor; yerleşimi körleştiriyor |
| **3 ağaç** | **2'ye** indir: Lütuf (içerik) + tek güç merdiveni | 84 düğüm / 145 KRP kafa yormuyor, envanter yönetiyor |
| **14 rün ailesi** | **Veri kalır, maruziyet daralır** (yeni hesap zaten 4 aile görüyor: `unlocks_v1.json`). İlk biyomda 4, Grace ile açılır | Silmek kimliği keser; sorun sayı değil, okunamama |
| **28 gövde** | **Kalır**, ama erken oyunda **2 farklı `common` saldırgan** garanti | Gerçek sorun 28 değil, **1** kullanılabilir olması |
| **68 eser** | Veri kalır; rafta **aynı anda ≤3**, rol etiketli ("bu dalgayı çözer" / "bu build'i büyütür") | Sorun katalog değil, raf aşırı yüklemesi |
| **Sınırsız aşı** | **Genişlik tavanı** (S3#1) | Ölçülen koşu derinlik 1 kullandı; derinlik tavanı boşa gider |

**Kesilmeyecekler:** rün aileleri, eser kataloğu, iki para birimi (mana=rün, taş=gövde — rolleri net), voksel 45°, Model A.

---

## S7. PLAN — en fazla 6 değişiklik

| Sıra | Değişiklik | Ölçüm | Risk |
|---|---|---|---|
| **1** | **Destek aurası + gövde başına aşı yuvası + hedef doktrini dalga 1'den açık** | En çok vuran kulenin payı **<%50**; boşta kule **<%20**; 5. dalgada ≥2 farklı gövde | Destek aurası destek sayısını patlatabilir; tavan test edilmeli |
| **2** | **Raf ve açılış:** yeni hesaba 2 farklı `common` saldırgan + 2 bedava G1 rün | Dalga 2'de **2 silahlı kule**; gövde dağılımında Sentinel payı <%60 | İki rün erken gücü artırır; biyom-1 HP'si yeniden ölçülmeli |
| **3** | **Harita geçişi:** rün envanteri + aşı ağaçları taşınsın; yalnız kuleler yeniden konuşlansın | Geçişte yeniden alım tıklaması **0**; harita başı craft süresi | Taşınan G3'ler biyom 2'yi kolaylaştırır; `map_mult` yeniden ayarlanmalı |
| **4** | **Şampiyon:** `routed` kaldır; ilk sızıntı **kaynak kaybı** (mana/taş) + kale hasarı; kamp **yaralı** dönsün (D14 yazıldığı gibi) | `routed` sayısı 0; son 3 dalgada hasar alan koşu ≥%50; "adaletsiz" anketi | Ağır hedef hazırlığı gereksizleşebilir; hasar 4–10 kalmalı |
| **5** | **Harita:** 2 koridor + ortak gövde, **10–12 dalga**, paralı **barikat/yonlendirme** | Kapsama süresinin %35–50'si ortak gövdeden; dalga 4'te fortress **0** kez | Ortak gövde tek "killbox"a dönüşürse tek kale düzeni baskınlaşır |
| **6** | **Sonuç Karnesi** (craft önizlemesi değil, dalga sonrası gerçek katkı) + tek güç merdiveni + Kader Desteği | SILENT aşı oranı **<%10**; kör testte oyuncu aşının işini **%80** anlatır; ilk biyom geçişi %20–35 → 3.–5. koşuda %55–70 | Karne "hesap tablosu"na dönüşürse savaşı okumayı bırakır; 2 bulguyla sınırla |

**KESİNLİKLE YAPMAYIN**

1. **Daha fazla bilgi göstermeyi çözüm sanmayın** (ItB tarzı niyet/etiket/telegraf). Cevap mekaniği yokken bilgi sadece treni izletir; rozet zaten yönü ve rütbeyi gösteriyor (`front_markers.gd`).
2. **Geliri artırmayın, kule fiyatını düşürmeyin.** 785 mana + 150 taş harcanmadan bitiyor, 4. gövde 12 taş. Daha ucuz kule = daha çok boşta kule. (Nemotron'un S5'i ve Gemini'nin fiyat indirimi bu yüzden yanlış.)
3. **Rün ailesi/eser silmeyin.** Tek kazanılan dalgada 3 SILENT aşı var; sorun içerik sayısı değil okunabilirlik. Kimliği kesmek UI sorununu çözmez. (14→10, 68→24 önerileri bu yüzden yanlış.)

---

## Koalisyona itiraz (kısa)

- **Claude:** "kule seviyesi +%15" — sahibin şikâyetinin çözümü değil, tarifi. Fazlalığı hasara değil **mekâna** çevir.
- **Nemotron:** ücretsiz taşıma + kale ballistası — rozeti cevap anahtarına çevirir, tek-top döngüsünü güçlendirir. Barikat daha iyi: maliyeti ve kararı var. Ayrıca 14→10 aile kesintisi, yeni hesabın **zaten görmediği** içeriği keser (`unlocks_v1.json`: 4 aile).
- **Sistem tasarımcısı:** 2 yaklaşım + ortak kesit doğru; ama "3 kompakt diorama" hâlâ 3 cephe vergisi. 2 yeter. Aşı tavanı önerisi doğru, ama **genişlik** olmalı, derinlik değil.
- **Üçünün ortak kör noktası:** hiçbiri **W8–W15'in sıfır hasarla geçtiğini** ölçmedi. "Arka yarı ölü" bu oyunun en somut sıkıcılık kanıtı; bütün plan bunun üstüne kurulmalı.
