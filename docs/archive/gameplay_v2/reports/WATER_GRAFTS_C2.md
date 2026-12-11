> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/WATER_GRAFTS_C2.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Su aşıları

Claude’un 2 Aralık düzeltmesi uygulandı. Yerli Su ve aktif katalog, G3 Hidrostatik Baş, G4 Basınç Boşalması ve G5 Basınç Dalgası dâhil yalnız Aday E yeteneklerini kullanıyor. Godot ve Python aynı spec’i okuyor. Doğrudan isabetlerde en yüksek okuyucu oranı seçiliyor. Baş tavandaysa bir patlama oluşuyor ve isabetin elementi sıçramaya geçiyor. Basınç Dalgası sağ kalan ıslak komşuları bir baş yükseltiyor. Sıçrama çocukları ayrı bir alan olayında çalışıyor. Bu soy, baş okuması ve yeniden patlama dışında tutuluyor.

Her ıslatma kaynağı tek hedef sayacını besliyor. Sürekli ıslaklık 1’den başlayıp her 0,5 sn’de artıyor ve 5’te duruyor. Fire douse ve son ıslaklığın bitişi sayacı sıfırlıyor. Wet + Electricity iletkenliği ve sekme menzili, Wet + Ice donma eşiği ve Wet + Blood yürüyüş kanaması mevcut kurallarını kullanıyor. Su itişinin kaldırılması Blood zorunlu hareket kanamasının bu kaynağını kaldırdı. Wind yer değiştirmeyi sağlıyor.

Kayıt ve metin tarifleri Water’a özgü `push → hydrostatic_head`, `backflow → decompression`, `wave → pressure_wave` eşlemelerini kullanıyor. Dereceler, sahiplik, dallar, yuvalar ve ödenen fiyatlar korunuyor. Kayıt biçimi aynı. 130 QA vakasının 12’si ve Wind parite girdilerinin 30’u güncellendi. 118 QA vakası ve 620 Wind girdisi aynı baytları koruyor. Orijinal dosyalar arşivlendi. Eski yol kayıtları tarihsel girdiler olarak kaldı. [Göç sözleşmesi](repo/docs/gameplay_v2/WATER_MIGRATION.md).

## Katsayılar ve uygulama kararları

Onaylı %5/%6/%7 baş başı oranı ve tavandaki %35 bonus ile %35 sıçrama sabit. Ayrı denge katsayısı önerilmedi. Tetik bütçesinde mevcut temas formülü kullanılıyor. 0,7 karo için yaklaşık 1,924, 1,2 karo için yaklaşık 3,714 öngörülen temas. Bunlar derleyici tahmini. Eşzamanlı patlamalarda geniş yarıçap bir defa hasar verir. Alt dallar kendi yarıçapları içinde çalışır.

Godot komşu aramasını dünya karosu üzerinden yapıyor. Mevcut şerit indeksi, farklı yollara ve keskin dönüşlere uzanan alan sorgusunu cevaplamıyor. Bu nedenle mevcut düşman sırası ve karesel mesafe kullanıldı. Python referansı rota eksenini koruyor. Destekçi ölçümünde Godot gerçek SupportProgram kapsamını, Python derlenmiş taşıma op’larını kullanıyor.

EN/TR etiketleri ve derlenmiş açıklamalar güncellendi. 2D Factory’de mevcut derece yuvalarının çizimleri yeni kimliklere taşındı. Yeteneklere özel yeni simge, ses veya VFX tasarımı Claude incelemesine açık.

## Claude tamamlaması (2 Ara ~22:00, C2 kotası dolduktan sonra)
- Tam Godot koşusu kopyada 33.339/33.352 idi; 13 hatanın hepsi eski Su yeteneklerine bağlı kalmış test/kayıtlardı ve düzeltildi:
  ses kayıtları `ab.water.{hydrostatic_head,decompression,pressure_wave}` (aynı biçimle), VFX kapsamı (3 yeni satır, emekli 3 satır silindi,
  `_decompress` artık vuruş elementinde alan VFX'i çiziyor — yalnız görüntü), `vnext_validation` T15 (sıçrama tekrar boşalmaz) ve T16 (eski
  `push` tarifi `hydrostatic_head`'e göç eder), ikili tarama artık 0 açık ret bekliyor (eski 3 ret Su `backflow` Replay idi), `graft_everywhere`
  (yanık tikinde Su G3 = tek Head okuyucu, ForceMove yok), donmuş eser fikstürüne yeni `non_decompressive: false` alanı (hasar/HP aynı),
  Rüzgâr kanama testi sis altında kalan düşmanı görünür yapıyor (rota kontrolü yalnız görünen düşmana etki eder). Hedefli: 1.024/1.024.