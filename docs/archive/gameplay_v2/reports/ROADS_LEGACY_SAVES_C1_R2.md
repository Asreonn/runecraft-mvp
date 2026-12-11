> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/ROADS_LEGACY_SAVES_C1_R2.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Round 2 · Yol haritası kayıt uyumluluğu

Eski yol haritası kayıtları yeniden açılıyor. Bayraksız üretim yarıçap **7**, başlangıç keşfi **12** ve yedi eski yapıyı kullanıyor. Yeni koşular `roads_rev = 2` ile yarıçap **5**, keşif **10,5** ve Aşama E yapılarını alıyor.

İki gerçek kayıt farklı tarihsel yerleşimleri gösterdi. v13 dalga 5 kaydının kale tüccarı **(31, 24)** hücresinde. v14 dalga 11 kaydının kale tüccarı **(31, 26)** hücresinde ve `poi_83244_8` gezgin tüccarı **(31, 42)** konumunda. Bu ikinci kayıt yarıçap 5’e geçildikten sonra, Gözcü Kulesi ve Demirhane eklenmeden önce yazılmış. Yükleyici eski kale sınırı içindeki tüccar konumundan küçük yerleşimi, yapı kayıtlarından ilgili yapı setini tanıyor. Gezgin tüccar kimliği ve konumu yeniden üretilen haritayla doğrulanıyor. Ara yerleşim sonraki kayda `roads_rev = 1` olarak yazılıyor. Kayıt biçimi v14 olarak kalıyor.

Orijinal üretici kaynak kopyası elde yoktu. Yama öncesi anlık kopyanın yarıçap ve yapı verileriyle yapılan kontrollü yeniden üretim, kayıtlı tüccar konumlarıyla karşılaştırıldı. İki haritanın yeniden üretilen yol, kamp ve POI çıktısı donduruldu. Ham kayıtlar baytları korunarak `tests/fixtures/roads_legacy/` altına alındı. [Önceki anlık kopya ölçümü](repo/tests/artifacts/bg/neon-r2-map-baseline.log) · [Ara yerleşim ölçümü](repo/tests/artifacts/bg/neon-r2-map-interim.log)

- **Godot hedefli paket · 654/654**, 11 dosya. Dondurulmuş kayıt testi **42/42**. İki kayıt da `check()` ile doğrulandı, `load_game()` ile diskten açıldı ve yeniden kaydedilip aynı haritada açıldı. Yapı hakları, tüccar stoku ve konumları, sis, cüzdan ve kamp ilerlemesi doğrulandı. [Test günlüğü](repo/tests/artifacts/bg/neon-r2-focused-final.log)
- **Yerleşim denetimi · 3 onaylı varlık, 0 hata.** Anlık kopyada eksik kanonik fikstürler denetim süresince yerel kopyaya alındı. [Yerleşim çıktısı](repo/tests/artifacts/neon_review/r2/layout.log)
- **Harita doğrulaması · 900/900.** Bayraksız yerleşim, `roads_rev = 1` ve `roads_rev = 2` için üç kampanya haritasının her birinde 100/100 tohum geçti. Dokuz koşunun her birinde deterministik tekrar ve klasik 20/20 kontrolü geçti. [Tohum taraması](repo/tests/artifacts/bg/neon-r2-worlds.log)

Yama, eşitlenmiş `repo_base` üzerinden üretildi ve `patch --dry-run -p1` ile doğrulandı. [neon_review_r2.diff](neon_review_r2.diff)