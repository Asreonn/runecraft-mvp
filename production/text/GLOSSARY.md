# RuneCraft terim sözlüğü (Claude'un kararları)

Metin kitabını (`RUNECRAFT_TEXTS.json`) düzenlerken bu terimler her yerde aynı kullanılır. Yeni bir terim sorusu
olursa buraya eklenir.

## 13 Aralık 2026 (Duet'in soruları)

### Kör etme etkisi: **Kamaşma** (EN: Blind)

- Işık rününün "Kamaştırma" yeteneğinin bıraktığı, süreli bir durum: düşman bir süre göremez, sonra geçer.
  "Körlük" kalıcı bir hâl gibi okunur; oyundaki etki geçici, ışıktan gelen bir göz alması.
- Oyunda zaten 12 yerde "Kamaşma / kamaşmış" geçiyor (durum adı, yetenek, şablonlar, eserler).
- Düzeltilecek tek yer: `ui.support_status_blind` = "Körlük" → **"Kamaşma"**.
- Fiil ve sıfat: "kamaştırır", "kamaşmış düşman". "Kör Nişan" eserinin adı bir isim olarak kalabilir; açıklaması
  "kamaşmış düşmanlara" der.

### "Taşıyıcı" ve "ana rün" **ayrı kavramlar**

- **Ana rün** (EN: host rune): kuleye takılan, zanaat masasının ortasındaki rün. Diğer rünler ona **aşılanır**
  (graft). "Ana rün yap", "masadaki ana rün" doğru kullanımlar.
- **Taşıyıcı** (EN: carrier): bir yeteneğin **ne zaman ve nasıl tetiklendiği**; aşılanan yeteneğin üstüne bindiği
  olay: "her isabette", "her tikte", "her çarpmada", "zincir sekmesinde", "durum uygulandığında", "eşik dolduğunda"…
  Bir aşı, ana rünün bir yeteneğinin taşıyıcısına biner. Örnek: "{family}, '{carrier}' taşıyıcısıyla uyumsuz".
- Kısaca: ana rün **bir nesne** (taş), taşıyıcı **bir an** (tetik). Biri diğerinin yerine kullanılmaz.
- "Yük Taşıyıcı", "Efsane Taşıyıcısı" (`ui.st3_SZE1`, `ui.st3_SE5`) eski Uzmanlık ağacının düğüm adları; v3'te
  görünmüyorlar, bu kavramla ilgisizler. İstersen karışmasın diye "Yük Bekçisi", "Efsane Bekçisi" gibi
  değiştirebilirsin.

## Terimler ve yazım kuralları (metin cilası, 13 Ara 2026)

Türkçe ana dil. İngilizce aynı anlamı söyler, ne fazla ne eksik.

### Terimler (TR / EN) — her yerde aynı
| Kavram | TR | EN |
|---|---|---|
| rün | rün (adlarda Rün) | rune |
| derece | derece, kısaltma G1–G5 | grade, G1–G5 |
| aşı | aşı, aşılamak | graft, to graft |
| aşının takıldığı rün | ana rün | host rune / host |
| aşı olarak takılan rün | aşı rünü | grafted rune |
| aşının bindiği tetik anı (her isabette, her tikte…) | taşıyıcı (ana rün ile karıştırma) | carrier (never "host") |
| yetenek | yetenek | ability |
| tetik | tetik, tetiklenir | trigger, triggers |
| üretmek (craft) | Üret / birleştirmek | Craft / combine |
| kule | kule | tower |
| gövde | gövde | body |
| saldırı kulesi / destek kulesi | saldırı kulesi / destek kulesi | attacker / supporter |
| kale | kale | castle |
| dalga / harita / koşu | dalga / harita / koşu | wave / map / run |
| kamp / şampiyon / boss | kamp / şampiyon / boss | camp / champion / boss |
| mana | mana | mana |
| Mana Taşı | Mana Taşı (her zaman büyük harf) | Mana Stone |
| İnanç, İnanç Ağacı | İnanç, İnanç Ağacı | Faith, Faith Tree |
| Lütuf Ağacı (eski meta ağaç, ayrı sistem) | Lütuf | Grace |
| eser | eser (Kutsal Eser) | relic (Sacred Relic) — "artifact" kullanma |
| mühür | Mühür | Seal |
| karo | karo | tile |
| saniye | sn | s |
| can | can, azami can | HP, max HP — "health/life" yerine HP |
| zırh | zırh | armor |
| yüzde puan | yüzde puan | percentage points |
| kontrol direnci | kontrol direnci | control resistance |
| menzil / saldırı hızı | menzil / saldırı hızı | range / attack speed |
| isabet | isabet | hit |
| yığın / tik / eşik / yoğunluk | yığın / tik / eşik / yoğunluk | stack / tick / threshold / intensity |
| alan (zemin alanı) | alan | field |
| çağrı (golem, kovan, volkan) | çağrı, çağırır | summon, summons; adlarda "Call" (Golem Call) |
| Zincir sekmesi | Zincir … seker, sekme | Chain … jumps, jump |
| yan dal (çatal) | yan dal | side branch |
| itmek / çekmek | iter / çeker | pushes / pulls |
| tüccar / tezgâh / çarşı | tüccar / tezgâh / Çarşı | merchant / stall / Bazaar |
| koşucu / zırhlı / kalkanlı | koşucu / zırhlı / kalkanlı | runner / armored / shielded |

### Durumlar (oyun anahtar kelimesi, cümle içinde de Büyük harfle)
Yanma/Burn · Soğuk/Cold · Donma/Freeze · Yavaşlatma/Slow · Islaklık (sıfat: Islak)/Wet · Zırh Aşınması/Armor Shred ·
Kanama/Bleed · Zehir/Poison · Kamaşma/Blind · Sersemletme (fiil: sersemletir)/Stun (stuns) · Yük/Charge ·
Aşırı Yük/Overload · Mana İşareti/Mana Mark · İletken/Conductive · Aydınlatma (aydınlatılmış)/Illumination ·
Hasat İzi/Harvest Mark · İz/Imprint · Hazırlık/Prime · Sürü Odağı/Swarm Focus · Koruma/Guard · Tutulma/Hold ·
Kızışma/Frenzy · Statik/Static · Ölüm Gözetimi/Death Watch

### Elementler (hasar türü, Büyük harf)
Ateş/Fire · Buz/Ice · Elektrik/Electric · Su/Water · Fiziksel/Physical · Işık/Light · Kan/Blood · Çarpma/Impact ·
Lav/Lava · Zehir/Poison · Mana/Mana · Rüzgâr/Wind. "12 Ateş hasarı" / "12 Fire damage".

### Yazım kuralları
1. Kısa, net, oyuncunun hemen anlayacağı dil. Önce ne olduğu, sonra sayılar. Gereksiz kelime yok.
2. Türkçe doğal olsun, çeviri kokmasın: "-mektedir", "gerçekleştirir", "sağlar" gibi kalıplar yerine düz fiil
   ("verir", "artar"). Oyuncuya "sen" diye hitap (Seç, Bas, Kur).
3. Yer tutucuya ({n}, {pct}…) kesme işaretiyle ek getirme: "%{x}'i", "{n}'de" sayıya göre yanlış okunur.
   "%{x} kadarı", "{n} sn sonra" gibi yaz. ("sn'de", "G{g}'de" gibi sabit kısaltmaya ek serbesttir.)
4. Türkçede yüzde "%{x}", İngilizcede "{x}%". Çarpan "×{x}".
5. İngilizcede düşman/birim için he/she/her/his kullanma: "it/its". Adlar Title Case, cümleler sentence case.
6. Yer tutucuları ve [bbcode] etiketlerini AYNEN koru (keep listesi). Cümle içinde yerleri değişebilir.
7. "max" sınırını aşma; mümkünse eski uzunluktan çok uzatma (panel yeri sabit).
8. Baştaki/sondaki boşlukları ve noktalama kalıbını koru: " Yalnız dostlara uygulanır." gibi boşlukla başlayan
   parçalar başka cümlenin arkasına eklenir; "{indent}" ile başlayanlar girinti alır.
9. "short" metinler kısa ibaredir, nokta koyma; "desc" tam cümledir, noktayla biter.
10. Aynı şeyi anlatan iki metin (ör. yetenek adı ile etki adı, TR ile EN) birbirini tutmalı.
11. Oyun mantığını değiştirme: sayıların anlamını, koşulları, kimin etkilendiğini aynen koru. Emin olmadığın bir
    anlamı "düzeltme"; anlam belirsizse olduğu gibi bırak.
12. Düzgün olan metne dokunma. Her değişiklik bir şeyi iyileştirmeli (açıklık, tutarlılık, doğal dil, TR/EN eşliği).

## Yer sınırı notları (Claude, 14 Aralık 2026)

- `inspect_l_resist` EN **"Control resist"** kalır: düşman inceleme kartının 4 sütunlu istatistik ızgarası "Control resistance" ile 20 px taşıyor (test `visual_coverage` enemy inspector). TR "Kontrol direnci" sığıyor.
