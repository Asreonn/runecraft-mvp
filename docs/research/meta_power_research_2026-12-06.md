# "Her koşuda biraz daha ileri" hissi — roguelite ve tower defense araştırması (6 Aralık 2026)

**Kullanıcı (6 Ara):** "Şu anda oyunda güçlenmiyoruz. Hades gibi: ilk aşamada ne yaparsan yap 1–2 oda geçebiliyorsun,
sonradan oyunun sonuna yaklaşabiliyorsun. Bu hissi istiyorum ama bizde hasarı ya da geliri doğrudan artıracak şeyler
olmadığı için veremiyoruz. Keep on Mining: başta hasarımız az, kayalar da az; sonra hasarımız artıyor, kayalar da.
Kazı oyunları: başta bir gıdım kazıyorsun, her koşuda baştan başlıyorsun ama her koşuda gittiğin mesafe artıyor.
Roguelike ve tower defense oyunlarını kapsamlı araştır."

Bölümler: ölçülen/okunan gerçekler → diğer oyunlar → bizdeki boşluk → öneri (Claude). Henüz hiçbir şey uygulanmadı.

## 1. Bizim bugünkü kalıcı ilerleme (koddan okunan)

| Katman | Para | Ne verir | Neden "güçlenme" hissi vermiyor |
|---|---|---|---|
| Lütuf ağacı (`grace_v3.json`) | Seviye puanı (öldürme XP'si) | Yeni rün aileleri, gövdeler, özellikler | Çeşitlilik verir, güç vermez (Slay the Spire modeli) |
| Uzmanlık ağacı (`spec_v3.json`, 84 taş, 145 KRP) | KRP (boss/yapı ödülünde **şansa bağlı**) | Çoğu filtreli (+%8 DoT, +%12 ateş…) ya da takaslı ("X ama −Y") build taşları | Genel güç küçük (tek genel hasar taşı ST1 = +%6), para seyrek ve rastgele (ortalama oyuncu 15 KRP ≈ 6. koşu, tamamı ≈ 57 koşu) |
| Koşu içi | Mana / taş | Rün, gövde, birleştirme | Geç dalgalarda 300–800 mana ve 50–180 taş harcanmadan kalıyor (denge raporu); fazla parayı güce çeviren yer yok |

Sonuç: oyun bugün **"variety, not power"** (Slay the Spire) modelinde. Kullanıcının istediği his ise
**"variety + power"** (Hades, Rogue Legacy, Vampire Survivors, The Tower) modeli.

## 2. Diğer oyunlar ne yapıyor

### Roguelite / artımlı (incremental)
- **Hades: Mirror of Night.** Her koşuda (başarısız olsa bile) kazanılan Karanlık ile kalıcı pasifler: can,
  hasar, ek atılma, ölümden dönme. Anahtarlar daha derin kademeleri açar (hemen güç mü, derin kademe mi seçimi).
  Ayrıca **God Mode**: %20 hasar direnciyle başlar, her ölümde +%2, en çok %80. Kasavin bunu "hemen hissedilen ama
  oyunu bozmayan" bir eğri olarak tarif ediyor. Hades'te güç ile çeşitlilik birlikte (silahlar ve tanrılar = çeşitlilik).
- **Vampire Survivors: PowerUps.** Altınla alınan hesap kalıcı stat kademeleri; her kademe daha pahalı, %100 iade
  edilebilir. Bir analize göre toplamı kâğıt üstünde ≈2,5× hasar ve ≥2× can. Oyuncu ilerlemeyi yine de kendi
  becerisine bağlıyor; asıl çekici olan koşu içi silah büyümesi. Küçük ve sık artışlar kademeli sıçramalardan daha iyi
  tempo veriyor. Kısa bir koşu "boşa gitmiş" hissettirmiyor, hemen tekrar deneme isteği doğuyor.
- **Keep on Mining! (2025).** 200+ düğümlü yetenek ağacı; materyaller kalıcı statları büyütüyor; kaya dayanıklılığı da
  oyuncuyla birlikte artıyor (ikincil kaynak). His = "sayılar birlikte büyüyor ama ben biraz önde".
- **A Game About Digging a Hole / kazı oyunları; Learn to Fly, Dig to China.** "Zayıf başla → koş → az biraz
  yükselt → bir sonrakinde biraz daha ileri git" döngüsü. Mesafe (derinlik, uçuş metresi) **görünür bir rekor**;
  başarısız deneme de para getiriyor; ekipman her seferinde biraz daha uzağa götürüyor.
- **Texplore, Rift Miner, Wall World.** Koşu içi dükkân her koşuda sıfırlanıyor; performansa göre kazanılan puanlar
  kalıcı ağaçta harcanıyor. Wall World'de kalıcı yükseltmeler pahalı ve az, bu yüzden his zayıf kalıyor (yorumcu
  eleştirisi). Dome Keeper'da kalıcı güç neredeyse yok; "gerçek roguelite ilerleme" isteyen oyuncu Wall World'e
  yönlendiriliyor.
- **Ball x Pit (2025).** Koşular arasında bir üs kuruluyor: 70+ bina (kaynak üretimi, karakter açma, kalıcı stat
  binaları). Kalıcı ilerleme **görünür bir yer** olarak duruyor.

### Tower defense
- **Kingdom Rush (1–3).** Bölümlerden kazanılan yıldızlarla kule türü başına kalıcı yükseltmeler. Hepsi için
  110 yıldızın 65'i yetiyor. Frontiers'ta kahraman seviyeleri kalıcı. "Geri dönüp eski bölümü daha iyi oynayınca
  daha güçlüsün" hissi var.
- **Bloons TD6: Monkey Knowledge.** Seviye 30'dan sonra 6 ağaç, kademeli; global düğümler var (tüm kulelere saldırı
  hızı, harita sonu daha çok para); puanlar iade edilip yeniden dağıtılabiliyor.
- **Rogue Tower.** "Kalıcı yükseltmeler her oyununa taşınır ve bir sonraki oyunun başına küçük bir destek verir."
  Yol sürekli uzuyor; oyuncu her koşuda biraz daha uzun dayanıyor.
- **The Tower – Idle Tower Defense.** Türün en net "her koşu biraz daha ileri" örneği. Koşuda kazanılan
  paralar Atölye'de kalıcı statlara gidiyor (hasar, atış hızı, can, dalga başına para); Lab ayrı araştırmalar
  yapıyor. Dalga 101'e ulaşmak bir sonraki kademeyi açıyor. Oyuncunun hedefi her zaman dalga rekorunu geçmek.
- **Isle of Arrows, Thronefall, Hexguardian, Nordhold.** Koşu içi kart/bonus ve olay odaklı. Kalıcı güç az; bunlar
  tekrar oynanabilirliği çeşitlilikten alıyor (bizim bugünkü modelimize yakın).

### Ortak dersler
1. **Her koşu öder, başarısız olan da öder.** Para deterministik ve ilerlemeyle orantılı (dalga, mesafe), şansa
   bağlı değil.
2. **Küçük, sık, sayısal artışlar** (her kademe +%3–5), artan fiyatla. Toplamı büyük: ≈2–2,5× hasar,
   ≈2× ekonomi.
3. **Görünür rekor.** Dalga/mesafe rekoru her koşunun hedefi; ekran "önceki rekor 7 → bugün 9" der.
4. **Düşmanlar sabit eğride kalır**, oyuncu zamanla onları aşar (Learn to Fly). İsteğe bağlı bir güvenlik ağı da
   eklenebilir: Hades God Mode gibi her yenilgide küçük bir artış.
5. **Güç ile çeşitlilik ayrı katmanlar.** Hades'te Ayna güç verir, silah ve tanrı seçimi çeşitlilik verir. Kalıcı
   güç merdiveni, Slay the Spire tarzı açılımları ortadan kaldırmaz.
6. **Koşu içinde fazla parayı güce çevirmek.** Keep on Mining'deki "sayılar büyüyor" hissi, harcanacak bir
   yükseltme yerinin hep olmasından geliyor.

## 3. Öneri (Claude) — iki parça

### A. Kalıcı güç merdiveni: "Rün Ocağı" (Hades Aynası / The Tower Atölyesi karşılığı)
- **Para: Kor.** Her koşunun sonunda deterministik olarak ödenir: temizlenen dalga başına sabit Kor, yıkılan kamp
  başına bonus, yeni dalga rekoruna ek ödül. Kaybedilen koşu da öder. İlk koşular 2–4 alım getirir.
- **Kademeli statlar** (her biri 10–20 kademe, fiyat ×1,3–1,5 büyür; tamamı iade edilebilir):
  kule hasarı +%5, saldırı hızı +%3, başlangıç manası +10, mana geliri +%5, öldürme manası +%5, kale canı +1,
  başlangıç taşı +1, dükkânda G2 rün şansı, şampiyona karşı hasar +%5, dalga temizleme faizi.
  Hedef toplam (VS referansı): ≈2,2× hasar, ≈1,8× ekonomi, +6 kale canı.
- **Mevcut ağaçlar kalır.** Lütuf yeni mekanikleri açar (çeşitlilik), Uzmanlık build'i şekillendirir. Ocak ise ham
  güçtür. KRP'nin şansa bağlı düşmesi Uzmanlık'ta kalabilir; Ocak'ın parası şansa bağlı olmaz.
- **Hedef eğri** (`tools/balance_model.py` + botlarla ayarlanacak):
  - Yeni hesap: 1. harita dalga 5–7 (1–2. kamp).
  - ~5 koşu: 1. haritanın sonu.
  - ~15 koşu: 2. harita.
  - ~30 koşu: 3. haritanın sonu.

  Düşman eğrisine dokunulmaz.
- **Rekor görünürlüğü:**
  - Dalga plaketinde "rekor" çentiği.
  - Koşu sonu ekranında "Dalga 9 — yeni rekor (önceki 7) · +34 Kor" ve tek tıkla Ocak.
  - Ana menüde son 5 koşunun dalga çizgisi: yükselen bir çizgi, his budur.
- **İsteğe bağlı güvenlik ağı ("Kader Desteği"):** Hades God Mode benzeri, her yenilgide kaleye +%2 hasar
  direnci, tavan %40. Ayarlardan açılır.

### B. Koşu içi büyüme: fazla mana → güç
- **Kule seviyesi:** her kule mana ile seviye atlar (Lv +1 = +%12 hasar, fiyat ×1,6). Harcanmayan 300–800 mana
  doğrudan hasara döner. Kulenin üstünde seviye rakamı ve büyüyen hasar sayıları görünür (Keep on Mining'deki
  "rakamlar büyüyor" hissi).
- **Gelir binası / faiz:** taş harcayıp mana geliri artırılır (+%10, kademeli). Erken yatırım sonra geri döner.
- Bu iki yer denge raporundaki "kaynak birikiyor" bulgusunu da kapatır.

### Riskler
- Kalıcı güç, ustalığın değerini azaltabilir. Kademe başı artışı küçük tutup düşman eğrisini sabit bırakmak bunu
  dengeler; Vampire Survivors analizine göre oyuncu ilerlemeyi yine de beceriye bağlıyor.
- Bot ölçümü gerekiyor: Ocak seviyesi = parametre olarak `profile_bot`/`balance_model` koşulmalı.
- Kayıt: Ocak hesap verisidir (koşu kaydı değil). Eski hesaplar 0 Kor ile başlar; isteğe bağlı olarak geçmiş
  koşulara göre başlangıç Koru verilebilir.

## Kaynaklar
- Hades Mirror/Pact/Arcana: https://saschb2b.github.io/game-mechanics/games/hades/meta-progression ,
  https://hades.wiki.fextralife.com/Mirror+of+the+Night ,
  https://primagames.com/gaming/hades-guide-mirror-of-night-upgrades-fated-list-of-prophecies
- Hades God Mode: https://inverse.com/gaming/hades-god-mode-interview , https://www.avclub.com/hades-god-mode ,
  https://www.gamesradar.com/hades-god-mode-achievements
- Variety vs power: https://saschb2b.github.io/game-mechanics/concepts/meta-as-variety-not-power ,
  https://gamedeveloper.com/design/on-roguelikes-and-metagames , https://bugnet.io/blog/how-to-design-a-roguelite-meta-progression
- Vampire Survivors: https://jboger.substack.com/p/the-secret-sauce-of-vampire-survivors ,
  https://vampire-survivors.fandom.com/wiki/PowerUp?oldid=2256 ,
  https://www.escapistmagazine.com/roguelites-items-power-scale-game-development-vampire-survivors/
- Keep on Mining!: https://store.steampowered.com/app/3769130/Keep_on_Mining/ , https://sourceforge.net/app/keep-on-mining/
- Kazı / atış oyunları: https://www.ludo.guide/guide/a-game-about-digging-a-hole/items-equipment/upgrades-progression ,
  https://store.steampowered.com/app/4404000 , https://learntofly.fandom.com/wiki/Research ,
  https://www.crazygames.com/game/dig-to-china-vny , https://www.moddb.com/games/mine-or-burn
- Wall World / Dome Keeper: https://happindie.pages.dev/posts/ranking-every-upgrade-in-wall-world ,
  https://steamcommunity.com/app/1637320/discussions/0/4520010286981152219
- Ball x Pit: https://gamerblurb.com/articles/ball-x-pit-buildings-guide-how-to-use-upgrade-buildings ,
  https://www.destructoid.com/ball-x-pit-review/
- Kingdom Rush: https://kingdomrushtd.fandom.com/wiki/Upgrades
- Bloons TD6: https://www.bloonswiki.com/Monkey_Knowledge_(BTD6)
- Rogue Tower: https://store.steampowered.com/app/1843760/Rogue_Tower
- The Tower: https://apps.apple.com/app/1575590830 , https://shapes.inc/guides/the-tower-guide
- TD roguelite listesi: https://choostgames.com/blog/best-tower-defense-roguelite-games/ ,
  https://vaporlens.app/app/1946970/isle_of_arrows.md
