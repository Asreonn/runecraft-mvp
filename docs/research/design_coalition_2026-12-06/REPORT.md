# Oynanış tasarımı koalisyonu — sonuç raporu (6 Aralık 2026)

**İstek (kullanıcı):** Gemini'nin yorumları yetersizdi. Claude, Codex ve ücretsiz modeller koalisyon kurup tartışsın.
Gameplay designer gözüyle internette araştırsınlar: oyunda ne yanlış, ne sıkıcı? Oyun nasıl eğlenceli, tutarlı,
oyuncuyu tutan, kafa yormayan, strateji yaptıran ama hardcore olmayan bir hale gelir?

**Nasıl yapıldı:** Yedi üye üç turda tartıştı.

| Üye | Model | Rol |
|---|---|---|
| Sistem tasarımcısı | Codex gpt-6.2-sol | StS, Monster Train, Hades koşu ve seçim yapısı |
| Oyuncu araştırmacısı | Codex gpt-6-luna | Steam ve Reddit yorumları, ilk 2 saat |
| Rahat strateji | Nemotron Ultra (ücretsiz) | Kingdom Rush, Thronefall, okunurluk |
| TD ekonomi/harita | DeepSeek v4.1 (ücretsiz) | Harita, dalga ritmi, para |
| İlerleme | MiMo (ücretsiz) | Kalıcı güç, "bir koşu daha" hissi |
| Şeytanın avukatı | Big Pickle (ücretsiz) | Kesilecek şeyler |
| Claude | — | Üye ve moderatör |

Turlar:
1. **Tur 1:** herkes bağımsız pozisyonunu yazdı.
2. **Tur 2:** herkes diğerlerini okuyup çapraz sorguladı.
3. **Tur 3:** Claude'un sentez taslağına kırmızı takım olarak saldırdılar.

Üyeler oyunun yalıtılmış, salt okunur bir kopyasını okudu ve web araması açıktı. Her iddia dosyadan doğrulandı;
yanlış çıkanlar aşağıda işaretli. Turların tam metinleri bu klasörde (`r1_*`, `r2_*`, `r3_*`,
`SYNTHESIS_DRAFT.md`). Araç: `tools/coalition_debate.py`.

Süreçteki aksaklıklar:
- Codex hesap 2'nin kotası 2 Ocak'a kadar dolu; iki Codex üyesi de hesap 1'de koştu.
- MiMo'nun 2. tur cevabı gelmedi.
- 3. turda üç ücretsiz üye `openrouter/free` yedeğine düştü. Şeytanın avukatının 3. tur metni bu yüzden zayıf;
  iki iddiası yanlış.

---

## 1. Teşhis: oyun neden sıkıcı (doğrulanmış)

Tek bir kötü karar yok. Dört kopukluk var ve "tek canavar kule" döngüsü bunların ortak sonucu.

| # | Kopukluk | Kanıt (doğrulandı) | Oyuncu nasıl yaşıyor |
|---|---|---|---|
| 1 | **Yatırım taşınmıyor: yollar arasında ve haritalar arasında** | `_next_map` yalnız mana, taş ve eserleri taşıyor; `_clear_run` rün envanterini, aşılı rünleri ve cephaneliği siliyor (`scripts/game.gd`). 96332 koşusunun 2. harita açılışı: 12 rün alımı ve 6 birleştirmeyle eski tarif yeniden satın alındı. **"300–800 harcanmayan mana"nın büyük kısmı bunun park yeri.** | "Yeni haritada ilk işim eski tarifi dükkândan geri almak." / "Bir yola koyduğum kule öbür dalgada işe yaramıyor." |
| 2 | **Bilgi karara dönüşmüyor** | Hazırlıkta yalnız yön görünüyor. Aşının katkısı oyuncuya gösterilmiyor; günlükte zincir 13–18 kez çalıştığı hâlde donörler `SILENT` (oyuncu bunu hiç görmüyor). | "Aşı yaptım, ne yaptığını bilmiyorum." |
| 3 | **Risk eğri değil, uçurum** | Normal dalgalar tamamen temizleniyor. Koşuyu şampiyon kaçışı bitiriyor: kale 20 HP, kaçış 4–10 hasar. Düşmanlar yolun **%14–45'inde** ölüyor (`telemetry.gd` `progress_at_death`), kale tarafındaki yarı boş. | "Dokuz dalga film izledim, sonra bir şampiyon koşuyu bitirdi." |
| 4 | **Kayıp hiçbir şey bırakmıyor** | Uzmanlık KRP'si şansa bağlı, tek genel hasar düğümü +%6. | "Tekrar denemem için bir sebep yok." |

**"Tek canavar kule"nin asıl kökü:** ikinci saldırı kulesinin ayrı bir işi yok. Üç ek neden de doğrulandı:
- Yeni hesabın rafında tek common saldırı gövdesi **Nöbetçi** (Avcı uncommon, Sekme ve Prizma rare). Raf dolunca
  hep Nöbetçi geliyor.
- Kule hedefleme seçimi (ilk / en güçlü) **Lütuf DT15'e kilitli**, yani iki kule aynı rünle farklı iş yapamıyor.
- 96332 koşusunun dalga 15'inde iki kule hasarın %82'sini yaptı; altı kuleden ikisi sıfırdaydı.

## 2. Tartışmada çürüyen fikirler (Gemini'ninkiler ve kendi ilk önerilerim dahil)

| Fikir | Kimin | Neden düştü |
|---|---|---|
| Aşı derinliği veya kapasitesini sınırlamak | Claude T1, Nemotron | Yeni hesapta derinlik zaten 1, yuva derece başına 1. Sınır ikinci kuleye iş vermiyor, oyunun kimliğini kesiyor. |
| Destek kulesini alan aurasına çevirmek | Claude T1, Nemotron | Zaten öyle: 14 desteğin 11'i `capacity: 0` ile alandaki tüm saldırganları besliyor. |
| Etiketli düşman + sert karşı-sayaç (zırh DoT'u keser vb.) | Claude T1, Gemini | Bir TD tasarımcısı bu kalıbı başarı hissi vermeyen bir "vergi testi" diye eleştiriyor ([Defender's Quest notu](https://www.fortressofdoors.com/optimizing-tower-defense-for-focus-and-thinking-defenders-quest/)). Model A'da yanlış tahminin telafisi yok. Boss'un %30–75 kontrol direnci zaten bu hatanın örneği. |
| Kule susturan düşman, aşırı ısınma/soğuma | Gemini | Model A'da oyuncu müdahale edemiyor, yalnız cezayı izliyor. `clockwright` zaten 1,2 sn durduruyor. |
| Her dalga ücretsiz kule taşıma | Nemotron, MiMo | Rozet + bedava taşıma = "topu rozetin peşinden taşı". Tek kule döngüsünü çözmüyor, hareketli yapıyor. |
| Kule seviyesiyle mana eritme | Nemotron, MiMo | Baskın kuleye yeni bir yatırım basamağı veriyor. |
| "0/57 → yeni hesap 1. biyomu geçemiyor" | birkaç üye | O ölçüm tüm kilitleri açık botlarla yapılmış; yeni hesap kanıtı değil. |
| Kule fiyatı ×1,26 | Nemotron | Aktif değer ×1,18; 1,26 eski anahtar. |
| Summon ailelerini kesmek, sisi tamamen silmek, tarifi taşımamak, şampiyon kaçışını sıfır yapmak | Nemotron, Big Pickle (yedek model) | Kimlik kaybı ya da tehdit tamamen yok oluyor. Ayrıntı turlarda. |

## 3. Uzlaşı: hedef kimlik

**"Hazırlıkta görünür bir soruya, iki kuleyle bir cevap kur; sonucu izle, ne öğrendiğini gör."**

- **Model A kalır.** Savaş otomatik, kararlar dalga arasında. Hiçbir üye savaşa müdahaleyi geri istemedi.
- **2 Aralık'taki "yeni hesap 1. biyomda kaybetmeli" kararı kalkmalı.** Yedi üyenin yedisi de böyle dedi. Yeni
  sözleşme: dikkatli bir ilk koşu 1. biyomu geçebilir. Kayıp mümkün, ama hedef değil. 3. biyom ustalık ister.
- **Dalga arası:** sıradan hazırlıkta 0–1 anlamlı karar, eşiklerde (ödül, şampiyon, biyom) en fazla 2.
- **Koşu:** 3 harita × 8/9/10 dalga, hedef 25–35 dk. Bu ölçülmüş değil, prototip hedefi.
- **Örnek alınacaklar:**
  - **Balatro:** sıradaki sınavı harcamadan önce görmek.
  - **Monster Train:** aynı düşman grubuyla birden fazla noktada iş yapmak.
  - **Hades:** her yenilgi bir şey bırakır; isteğe bağlı kolaylık modu.
  - **Into the Breach:** netlik. Ama tam liste değil; yalnız karara yetecek kadar bilgi.

## 4. Önerilen plan (Claude'un son kararı, kırmızı takım sonrası)

Oyuncu araştırmacısının uyarısı haklı: her şeyi aynı anda değiştirirsek neyin işe yaradığını ayıramayız. Bu yüzden
her madde ayrı bir bayrakla (flag) gelir ve tek tek ölçülür.

### Faz 1 — ucuz, bağımsız düzeltmeler (her biri ayrı ölçülür)

1. **Tarif haritalar arası taşınır.**
   - Kulelerdeki aşılı rünler envantere, bütün gövdeler cephaneliğe döner. Son haritanın en çok hasar veren iki
     gövdesi hızlı kurulum için öne alınır.
   - Ölçüm: 2. haritanın 1. dalgasında rün alımı ≤ 2 olmalı.
   - Risk: aynı baskın tarif tekrar kurulur. Buna 2. biyomun yeni tehditleri cevap vermeli.
2. **Şampiyon kaçışı kalan canla orantılı.**
   - Mevcut kesirli birikim (`castle_leak_debt`) kullanılır, 1. biyomda taban 3 (bugün 4–10). %11 canla kaçan
     şampiyon 0,33 yazar.
   - Kamp ganimeti yalnız öldürmede. İlk şampiyon en erken 5. dalgada.
   - Sıfır hasar reddedildi, çünkü tehdit tamamen kayboluyor.
3. **Başlangıç rafı ve hedefleme.**
   - Rafta Nöbetçi ve Avcı garantili, bir destek gövdesi de başlangıçta var.
   - "İlk / en güçlü" hedefleme baştan açık; DT15 başka bir düğüme dönüşür. Böylece aynı rün iki kulede iki ayrı
     iş yapabilir.
4. **İlk aşı kararı (2. dalga sonu).**
   - Rün Taşı bir kez iki hazır paket sunar. Örnek: `frost_arc` ile Elektrik kulesini sürü kontrolüne çevir, ya da
     Su G2 + Avcı ile önde ıslatıp arkadaki Elektrik'i güçlendir (`wet_conducts` ×1,5 zaten var).
   - Bu, ikinci kuleye ilk 10 dakikada bir sebep verir.
5. **Dalga sonu en fazla 2 bulgu.**
   - Örnekler: "Avcı şampiyona yetişemedi", "Islatma 7 elektrik vuruşunu güçlendirdi".
   - Telemetri bu veriyi zaten üretiyor; yalnız oyuncuya gösterilecek.

### Faz 2 — hazırlıkta görünür tehdit

6. **Sonraki dalga rozeti: yön + tek baskın tehdit ikonu + şampiyon sayacı.**
   - Teknik olarak hazır: `enemy_camps.gd` `armies(n)` orduyu zaten üretip `wave_armies` içinde saklıyor ve savaş
     aynı kaydı kullanıyor. Rozet buradan beslenir.
   - Tam düşman listesi gösterilmez.
7. **Sis değişimi.** Yollar ve saldıran kamplar baştan görünür. Keşif ışığı yalnız yapı ve tüccar bulmak için
   kullanılır.

### Faz 3 — harita (tek biyomluk gri kutu, A/B ölçümüyle)

8. **4 paralel yol yerine iki aday, aynı tohum ve aynı bütçeyle karşılaştırılacak.**
   - **A (Codex + Claude):** iki giriş → ortak orta kesit → iki son yaklaşım. İki tamamlayıcı atış bölgesi; kale
     çevresi inşa alanı küçük. Risk: ortak kesit yeni bir killbox olur.
   - **B (Big Pickle):** 4 kapı kalır, kollar kısalır. Kaleye yakın ortak gövdede yalnız 2 inşa hücresi; paralı
     barikatla bir kapı bir dalga kapatılır ("hangi cepheyi bilerek zayıf bırakıyorum?").
   - Ölçüm:
     - Boşta kule oranı.
     - En çok vuran kulenin hasar payı < %60.
     - Ölüm noktası medyanı.
     - "İkinci saldırı kulesi çıkarılınca kaç sızıntı olur?" Codex'in testi: ikinci kule bir şeyi önlemiyorsa
       harita sorunu çözmemiştir.
9. **1. biyomda kamp sayısı azalır, 8 dalga olur.** Tanıtımlar: 4. dalgada tek kalkanlı, 6. dalgada tek `splitter`;
   8. dalga görülenleri birleştiren final.

### Faz 4 — kalıcı ilerleme (yeni para birimi olmadan)

10. **Uzmanlık ağacı (rastgele KRP) ana akıştan çıkar.**
    - Mevcut oyuncu seviyesine garantili, görünür kilometre taşları bağlanır.
    - İlk adım **+20 başlangıç manası**. Bu bir eşik: 120 mana G2 + farklı aileden G1'e yetmiyor, 140 yetiyor.
    - Sonra +2 kale canı ve başlangıçta bir G1 seçimi gelir.
    - Koşu sonunda görünür rekor: "En uzak: Harita 2 · Dalga 7".
    - Hades'teki gibi isteğe bağlı bir kolaylık modu sonraya kalır.
11. **Karmaşıklık:**
    - İlk 3 koşuda mağara, kervan ve lanet kapalı; 1. biyomun eser havuzu 12.
    - Hiçbir sistem silinmez, Lütuf ile kademeli açılır.
12. **Mana fazlası için yeni harcama yeri sonra.** Önce tarif taşınınca birikimin ne kadar kaldığını ölç; gerekirse
    sonra ekle.

### Kesinlikle yapmayın (uzlaşı)
1. Savaşa müdahale, duraklatma, susturma/soğuma, rün çalma.
2. Kilit-anahtar düşmanlar ve yalnız HP şişirerek zorluk.
3. Ücretsiz sınırsız kule taşıma ve baskın kuleye sınırsız seviye.

## 5. Kullanıcının kararı gereken noktalar

1. **2 Aralık kararını kaldıralım mı?** ("Yeni hesap 1. biyomda kaybetmeli" → "dikkatli ilk koşu geçebilir".)
2. **Tarif taşınsın mı?** Haritalar arası aşılı rünler ve gövdeler korunur.
3. **Harita:** A (birleşen havza) ile B (4 kapı + barikat) gri kutuda yarışsın mı, yoksa birini mi seçersin?
4. **Uzmanlık ağacı:** ana akıştan çıkıp seviye kilometre taşlarına mı dönüşsün?

## Kaynaklar (üyelerin kullandığı, seçme)

- [Into the Breach — Road to the IGF](https://gamedeveloper.com/game-platforms/road-to-the-igf-subset-games-i-into-the-breach-i-),
  [netlik röportajı](https://gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-),
  [GameSpot](https://gamespot.com/reviews/into-the-breach-review-a-mechanized-masterpiece/1900-6416865/)
- [Defender's Quest — TD'yi düşünmeye göre optimize etmek (Lars Doucet)](https://www.fortressofdoors.com/optimizing-tower-defense-for-focus-and-thinking-defenders-quest/)
- [Balatro SSS](https://www.playbalatro.com/faq), [LocalThunk yama notu](https://steamcommunity.com/games/2379780/announcements/detail/4208127528883891676)
- [Hades SSS (Supergiant)](https://www.supergiantgames.com/blog/hades-faq/), [God Mode — Inverse](https://www.inverse.com/gaming/hades-god-mode-interview), [Polygon](https://www.polygon.com/hades-guide/21456205/god-mode-difficulty-easy-damage-reduction/)
- [Monster Train](https://store.steampowered.com/app/1102190/Monster_Train/), [Slay the Spire](https://store.steampowered.com/app/646570/Slay_the_Spire/)
- [Thronefall incelemesi — Games Asylum](https://www.gamesasylum.com/2026/11/11/thronefall-review/), [Siliconera](https://www.siliconera.com/review-thronefall-is-a-beautifully-simplistic-rts-game/), [Jonas Tyroller](https://bysolopreneurs.com/jonas-tyroller-founder-story)
- [Rogue Tower Steam](https://store.steampowered.com/app/1843760/Rogue_Tower), [Tower Dominion yorumları](https://steamcommunity.com/app/3226530/reviews/?browsefilter=toprated), [Emberward](https://store.steampowered.com/app/2459550/Emberward/)
