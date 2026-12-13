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
