> ARCHIVED 2026-12-11: moved from `docs/reports/agents/REFACTOR_LOAD_C1_REPORT.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# REFACTOR-LOAD — DONE

**L1.** Kayıt doğrulaması ve alan bazlı sayı dönüşümü `save_codec.gd` dosyasına ayrıldı. Normal aşı ağacı yinelemeli geziliyor. v13 biçimi ve eski kayıtların özgün bayt yedeği korundu.

**L2, ilk dilim.** Aynı haritada yükleme önce haritayı, yerleşimi, kule tariflerini ve cüzdanı hazırlar, sonra tek uygulama adımında koşuya aktarır. Bozuk kayıt ve ön hazırlık sonrası enjekte edilen hata, çalışan koşuyu, hesabı ve kayıt baytlarını korudu. Sıradaki dilim, sahne yenilemeli devam akışının işlemsel hâle getirilmesi.

**Doğrulama.** Yalnız hedefli testler ve kayıt karşılaştırması ortak kilit altında `nice -n 19` ile çalıştı. `test_save` 213/213, `test_save_robust` 29/29, `test_autosave_ui` 73/73, `test_run_meta_ui` 19/19, `test_save_codec` 9/9, `test_save_transaction` 28/28. Keşif maskesi boşken kule ve rün kurtarma denetlendi. Kodek 2.048 katmanlı aşıyı doğruladı ve döngüyü reddetti. Toplam **372/372** (test keşfi dâhil), çıkış 0. Tam paketler ve GPU kabulü bu tur çalıştırılmadı. Başsız kapanışta tabanda da görülen Godot RID sızıntısı tanıları vardı.

**Kayıt karşılaştırması.** 18 giriş dosyası bayt bayt eşleşti. Beş mevcut dosya ve üretilen v1–v13 örneklerinde kuleler ve tarifleri, cüzdan, dalga, keşif, kamp rezervi, eserler ve tüccarlar karşılaştırıldı. 16 geçerli kayıt iki yolda da tabanla eşleşti. İki geçersiz kayıt reddedildi.

| Kayıt | Sürüm | Yeni sahne | Aynı harita |
|---|---:|---|---|
| corrupt | -1 | Reddedildi | Reddedildi |
| robust_save | 4 | Aynı | Aynı |
| roundtrip | 4 | Aynı | Aynı |
| version_01 | 1 | Aynı | Aynı |
| version_02 | 2 | Aynı | Aynı |
| version_03 | 3 | Aynı | Aynı |
| version_04 | 4 | Aynı | Aynı |
| version_05 | 5 | Aynı | Aynı |
| version_06 | 6 | Aynı | Aynı |
| version_07 | 7 | Aynı | Aynı |
| version_08 | 8 | Aynı | Aynı |
| version_09 | 9 | Aynı | Aynı |
| version_10 | 10 | Aynı | Aynı |
| version_11 | 11 | Aynı | Aynı |
| version_12 | 12 | Aynı | Aynı |
| version_13 | 13 | Aynı | Aynı |
| world_save | 4 | Aynı | Aynı |
| wrong_version | 1004 | Reddedildi | Reddedildi |
