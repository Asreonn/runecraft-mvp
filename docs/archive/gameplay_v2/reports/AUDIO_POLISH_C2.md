> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/AUDIO_POLISH_C2.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# AUDIO-POLISH

**Teslim hazır.** Headless Godot ses yönetmeni **244/244**, keşif dahil **245/245** (çıkış 0). Godot kapanışında test çalıştırıcısının bilinen nesne ve RID sızıntısı tanıları görüldü. Ücretsiz model eleştirisi OpenCode soket engeli nedeniyle açık kaldı. [Godot günlüğü](repo/tests/artifacts/bg/audio-polish-godot-acceptance.log)

**17 tarif revize edildi, 62 Vorbis aday dışa aktarıldı.** Rüzgâr −9,26 → −32,22 LUFS, orman −9,12 → −28,59 LUFS (3 sn tepe). Rüzgârın 0,055 Hz hamlesi ve 3,2 kHz alçak geçiren filtresi var. Rüzgâr, orman, nehir ve kamp ateşinde CC0 kayıt kesitleri eşit güçlü geçişle birleşiyor. Menüde kısa taş ve ahşap temasları, ilgili olaylarda D Dorian akustik notalar var. Hover ve ipucu yaklaşık −40 ve −41 LUFS (400 ms) düzeyinde. En hızlı menü atağı 2.31 ms, açma/onay dışındaki en uzun kuyruk 118.3 ms. Menüde 5 kHz üstündeki toplam enerji en çok %0.11, 8 kHz üstü en çok %0.004.

Adaylar varsayılan açık. Ambience −18 dB ve UI −13 dB ayarları yürürlükte. Yönetmen işaretli olay kazancını sabit bir kısma yerine simetrik değişim aralığı olarak kullanıyor. Hover ve ipucunun düşük düzeyi tariften geliyor. Rüzgârın −32,22 LUFS aday tepesi, başlangıçta mümkün olan +6 dB sapmaya pay bırakıyor. Diğer üç yatak −29,59…−28,59 LUFS ile T4 hedefinin hemen altında. Müzik dosyaları ve kaydı bayt düzeyinde doğrulandı. Kayıt göçü ve yeni görsel varlık gereksinimi yok.

## Eleştiri ve doğrulama

- OpenCode, proje ağacı dışında ayrı Git deposunda çalıştı. Düzenleme ve kabuk yetkileri kapalıydı. Üç turda birincil ve yedek modeller devreye girmeden yerel sunucu `EPERM: listen` ile kapandı. Model yanıtı alınamadı. Yerel ölçümle kamp ateşindeki birleşim farkı 4,27 → 0,28 dB, ormandaki birleşim adımı −1,78 → −9,72 dB oldu. Rüzgâr ile dört menü vuruşuna ek tepe payı açıldı. Tıklamayla benzer çıkan uyarı kısa akustik D4 ve ahşap temasıyla ayrıştırıldı. [Tur 1](critique/round_1.md) · [Tur 2](critique/round_2.md) · [Tur 3](critique/round_3.md)
- Fabrika testi **7/7**. Önceki Ogg QA 25 PASS, 8 WARN, 29 FAIL. Son WAV ve Ogg dosya ölçümleri **62/62**. Fabrikanın benzerlik dahil render QA sonucu **40 PASS, 22 WARN, 0 FAIL**. 22 uyarının tümü dalga biçimi benzerliği. 425 kapsam dışı aday dosyası ve onaylı manifest tabanla aynı. Diff'in 18 metin bölümü `patch --dry-run --fuzz=0` ile ve 62 ikili bölüm ileri/geri bayt eşitliğiyle doğrulandı. [audio_polish.diff](audio_polish.diff)
- Oyundaki fiziksel dinleme yapılmadı. Teknik ölçümlerde kullanıcı ses seviyesi, 3B mesafe ve anlık bastırma uygulanmadı.

## Ölçümler

Her hücre önce → sonra, varyantlar için min…maks. Oyun manifestindeki her varyantın çözülmüş Ogg sesi ölçüldü. I = entegre, ST = en yüksek 3 sn, M = en yüksek 400 ms LUFS. Süresi kısa dosyalarda I ve ST için 400 ms ve 3 sn'ye sessizlik eklendi. Kademe karşılaştırması kısa olaylarda M, yataklarda ST üzerinden yapıldı. Tepe 4× örnekleme ile ölçüldü. Atak ilk belirgin RMS tepesinin %10–90 yükselişi, kuyruk bu tepeden son −40 dB RMS örneğine kadar. Döngüde atak/kuyruk uygulanmaz. Birleşim adımı, dosya içindeki %99'luk normal adım düzeyine göre dB cinsindendir. [Tam varyant ölçümleri, önce](repo/tests/artifacts/audio_polish/before.json) · [Sonra](repo/tests/artifacts/audio_polish/after.json)

### Ses düzeyi ve dinamik

| Olay | Adet | Hedef LUFS | I | ST | M | dBTP | Crest dB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| amb.campfire | 1 | T4 −28 | -23.4 → -30.5 | -23.1 → -28.7 | -21.6 → -26.0 | 1.1 → -12.8 | 24.9 → 16.6 |
| amb.forest | 1 | T4 −28 | -11.8 → -29.7 | -9.1 → -28.6 | -8.5 → -27.5 | -0.2 → -16.6 | 14.9 → 15.3 |
| amb.river | 1 | T4 −28 | -26.5 → -29.9 | -24.7 → -29.6 | -21.0 → -29.4 | -0.4 → -15.6 | 28.3 → 14.8 |
| amb.wind | 1 | T4 −28 | -11.9 → -33.2 | -9.3 → -32.2 | -8.7 → -31.8 | -0.7 → -21.3 | 14.0 → 14.5 |
| ui.cancel | 4 | T2 −20 | -12.3…-12.1 → -28.0 | -19.7…-19.6 → -36.8…-36.7 | -10.9 → -28.0 | -1.0…-0.9 → -6.5…-6.0 | 11.6…11.7 → 15.9…16.4 |
| ui.click | 6 | T2 −20 | -20.7…-20.6 → -30.9 | -29.4 → -39.7…-39.6 | -20.7…-20.6 → -30.9 | -1.2…-1.0 → -7.2…-7.0 | 18.8…19.0 → 16.1…16.2 |
| ui.close | 4 | T2 −20 | -17.9…-17.8 → -28.2…-28.1 | -26.6…-26.5 → -37.0…-36.8 | -17.9…-17.8 → -28.2…-28.1 | -0.9…-0.5 → -5.7…-4.5 | 13.6…13.9 → 15.8…16.9 |
| ui.confirm | 4 | T2 −20 | -13.1…-12.0 → -26.0 | -18.6…-18.0 → -34.8…-34.7 | -10.0…-9.5 → -26.0 | -1.0…-0.9 → -12.6…-11.4 | 10.5…11.0 → 10.1…11.2 |
| ui.drag_drop | 5 | T2 −20 | -24.5…-24.4 → -31.2…-31.1 | -33.2…-33.1 → -39.9 | -24.5…-24.4 → -31.2…-31.1 | -1.3…-0.9 → -7.0 | 16.6…16.9 → 15.3…15.4 |
| ui.drag_pick | 5 | T3 −24 | -24.8…-24.6 → -35.2…-35.0 | -33.6…-33.4 → -43.9…-43.8 | -24.8…-24.6 → -35.2…-35.0 | -3.3…-0.8 → -13.9…-11.9 | 13.1…15.3 → 12.5…14.1 |
| ui.error | 3 | T2 −20 | -17.1 → -30.0 | -25.9 → -38.8…-38.7 | -17.1 → -30.0 | -0.9…-0.8 → -7.3…-6.9 | 12.4…12.5 → 16.3…16.6 |
| ui.hover | 6 | T3 −24 | -30.6…-30.3 → -40.1…-40.0 | -39.4…-39.0 → -48.8…-48.7 | -30.6…-30.3 → -40.1…-40.0 | -2.7…-1.8 → -16.2…-16.0 | 19.3…20.3 → 13.2…13.6 |
| ui.notice_gain | 4 | T2 −20 | -17.4…-16.4 → -27.1…-27.0 | -22.6…-22.0 → -35.9…-35.8 | -13.9…-13.5 → -27.1…-27.0 | -1.1…-0.9 → -12.0…-11.9 | 17.6…17.8 → 7.6 |
| ui.notice_warning | 3 | T1 −16 | -20.4 → -25.0 | -29.2…-29.1 → -33.8…-33.7 | -20.4 → -25.0 | -1.0…-0.8 → -12.0…-11.9 | 17.6…17.8 → 7.6 |
| ui.open | 4 | T2 −20 | -18.0…-17.9 → -27.2…-27.1 | -26.7…-26.6 → -35.9…-35.8 | -18.0…-17.9 → -27.2…-27.1 | -1.3…-0.7 → -5.1…-4.8 | 13.5…13.9 → 17.4…17.7 |
| ui.tab | 5 | T3 −24 | -28.2…-28.1 → -34.1…-34.0 | -37.0…-36.9 → -42.9…-42.8 | -28.2…-28.1 → -34.1…-34.0 | -2.2…-1.3 → -9.6…-9.5 | 16.3…17.3 → 15.8…15.9 |
| ui.tooltip | 5 | T3 −24 | -24.6…-24.2 → -40.9…-40.8 | -33.3…-32.9 → -49.7…-49.5 | -24.6…-24.2 → -40.9…-40.8 | -3.1…-1.5 → -18.4…-16.3 | 15.4…16.3 → 14.0…16.0 |

### Spektrum

| Olay | Adet | Merkez Hz | 2–5 kHz % | >5 kHz % | >8 kHz % |
| --- | --- | --- | --- | --- | --- |
| amb.campfire | 1 | 1742 → 209 | 7.86 → 0.10 | 7.36 → 0.00 | 5.35 → 0.00 |
| amb.forest | 1 | 1233 → 393 | 9.02 → 0.91 | 4.61 → 0.00 | 2.31 → 0.00 |
| amb.river | 1 | 2438 → 1108 | 40.61 → 9.20 | 7.56 → 0.05 | 0.08 → 0.00 |
| amb.wind | 1 | 860 → 549 | 5.46 → 2.06 | 2.84 → 0.01 | 1.46 → 0.00 |
| ui.cancel | 4 | 325…329 → 343…354 | 0.18…0.21 → 0.42…0.48 | 0.33…0.36 → 0.03 | 0.04 → 0.00 |
| ui.click | 6 | 629…682 → 510…545 | 0.06…0.07 → 0.02 | 0.00 → 0.00 | 0.00 → 0.00 |
| ui.close | 4 | 276…333 → 418…439 | 0.57…0.81 → 0.72…1.05 | 0.06…0.11 → 0.00 | 0.01…0.03 → 0.00 |
| ui.confirm | 4 | 614…620 → 621…627 | 0.17…0.21 → 0.09…0.10 | 0.01…0.02 → 0.00 | 0.00…0.01 → 0.00 |
| ui.drag_drop | 5 | 259…266 → 291…300 | 0.00 → 0.08…0.12 | 0.00 → 0.00 | 0.00 → 0.00 |
| ui.drag_pick | 5 | 537…581 → 658…775 | 0.54…1.24 → 2.09…4.39 | 0.09…0.13 → 0.02…0.04 | 0.03…0.05 → 0.00 |
| ui.error | 3 | 181…182 → 175…177 | 0.00 → 0.00 | 0.00 → 0.00 | 0.00 → 0.00 |
| ui.hover | 6 | 1541…1916 → 246…252 | 0.45…0.87 → 0.00…0.01 | 1.88…4.56 → 0.00 | 1.53…4.03 → 0.00 |
| ui.notice_gain | 4 | 1201…1236 → 1177…1196 | 1.23…1.75 → 1.20…1.29 | 0.10…0.16 → 0.00 | 0.01…0.02 → 0.00 |
| ui.notice_warning | 3 | 305…308 → 302…304 | 0.00 → 0.01 | 0.00 → 0.00 | 0.00 → 0.00 |
| ui.open | 4 | 1168…1704 → 532…588 | 4.33…7.91 → 1.30…2.00 | 4.85…8.59 → 0.01…0.02 | 3.33…5.71 → 0.00 |
| ui.tab | 5 | 621…685 → 388…406 | 0.22…0.80 → 0.42…0.57 | 0.09…0.32 → 0.00 | 0.05…0.15 → 0.00 |
| ui.tooltip | 5 | 2502…2949 → 921…1230 | 57.97…76.38 → 5.81…13.06 | 5.28…8.74 → 0.03…0.11 | 1.17…2.70 → 0.00 |

### Menü zamanları

| Olay | Adet | Atak ms | Kuyruk ms |
| --- | --- | --- | --- |
| ui.cancel | 4 | 0.9…3.0 → 6.9…7.0 | 595.7…624.8 → 112.8…113.6 |
| ui.click | 6 | 0.8 → 5.2…5.4 | 400.0…400.3 → 59.9…61.0 |
| ui.close | 4 | 4.5…15.7 → 31.9…32.9 | 190.4…197.5 → 31.7…34.3 |
| ui.confirm | 4 | 2.1…2.2 → 5.3…5.4 | 740.9…741.4 → 187.0…187.9 |
| ui.drag_drop | 5 | 0.9…1.0 → 5.8…6.0 | 77.5…80.3 → 28.9…32.7 |
| ui.drag_pick | 5 | 1.6…1.7 → 4.0…4.1 | 46.6…47.0 → 29.5…32.7 |
| ui.error | 3 | 0.9 → 6.9…7.0 | 206.0…207.0 → 81.8…82.0 |
| ui.hover | 6 | 1.2…1.3 → 3.7…3.8 | 6.7…7.1 → 12.9…19.1 |
| ui.notice_gain | 4 | 1.7…1.9 → 2.3…2.4 | 735.6…737.0 → 116.8…118.3 |
| ui.notice_warning | 3 | 2.4…2.5 → 17.7…17.8 | 202.6…203.8 → 100.5…101.5 |
| ui.open | 4 | 1.0 → 4.6…4.9 | 141.0…144.7 → 85.5…93.5 |
| ui.tab | 5 | 1.5…1.6 → 4.8…5.3 | 22.8…25.7 → 24.5…26.0 |
| ui.tooltip | 5 | 3.9…7.7 → 6.4…9.9 | 22.8…32.4 → 21.6…38.5 |

### Ortam döngüsü birleşimi

| Olay | Adet | Birleşim adımı dB | 100 ms RMS farkı dB |
| --- | --- | --- | --- |
| amb.campfire | 1 | -25.68 → -10.06 | 0.61 → 0.28 |
| amb.forest | 1 | -10.01 → -9.72 | 0.08 → 0.51 |
| amb.river | 1 | -37.26 → -25.21 | 2.80 → 0.78 |
| amb.wind | 1 | -3.26 → -15.94 | 0.15 → 0.59 |