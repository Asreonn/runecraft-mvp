# AW — Küçük dünya dekorları / Codex c2

Tarih: 2026-11-05. Çalışma yalnız `work/deco_v2/repo` kopyasında; taban `repo_base` salt okunur kaldı. Git komutu, commit/push, GPU/gamescope/rendered çalıştırılmadı. Godot: ortak `flock`, `nice -n 10`, headless ve sert timeout; uzun süreçlerin PID/çıkışları `repo/tests/artifacts/bg/` altında.

## Değişiklikler ve gerekçeler

- Küçük dekor zoom nedeniyle gizlenmiyor. `SMALL_HIDE_ZOOM` ve değişken görünürlük durumu kaldırıldı; kamera API çağrısı no-op kalıyor. Sis ve hücre işgali görünürlüğü belirlemeye devam ediyor.
- `_decorate` bütün harita üretimi ve POI seçiminden sonra çalışır. İlk sürüm, henüz seçilmemiş komşu büyük kayaları göremiyordu; artık harita/apron dahil bütün büyük objeleri biliyor.
- Hücre merkezine sabitleme yok: sürekli konum, serbest yaw, ana modeller ×0,60–0,80; eşlikçiler ×0,45–0,65. Dar banttaki büyük küçük-taşlar ayrıca küçülür. Ağaçlar, büyük engeller ve su kıyısı sazlarının eski yerleşimi korunur.
- Model köşeleri için büyük kenar yerine ayak izinin köşegeni + pivot yuvarlama payı kullanılır. Daireler arası 1,5 voksel açıklık; hücre kenarından 4, büyük komşuya bakan kenardan 14 voksel pay. Ölçek bu alana sığdırılır; sınırlı 12 deneme sonunda sığmayan eşlikçi eklenmez.
- Çiçek/çalı/taş aileleri; 4×4 hücrelik alan tohumu ile değişen küme olasılığı. Tekil bitkiler çoğunlukta, yer yer 2–4 modelden kümeler var. Bu başsız geometrik düzenlemedir; görsel doğallık onayı değildir.
- Hücre başına en çok 4 küçük prop; kaynak küçük dekor sayısının en fazla %50’si kadar ek örnek (harita/apron bütçeleri ayrı). Eşlikçi havuzu pahalı `deco_rock_block_c` içermez.
- POI hücreleri dekor son geçişinde temizlenir. Kamp, kale/gezgin tüccar ve kuleler mevcut `take_cell`/`remove_small` üzerinden hücredeki bütün küçük objeleri kaldırır. Mevcut runtime zaten çoklu kaldırmayı destekliyordu; davranış gerçek örneklerle sınandı. Satış ve sonraki chunk/zoom yenilemesi dekoru geri getirmez.
- Bir-prop/hücre varsayan dünya doğrulayıcısı çoklu küçük objeyi kabul edecek şekilde güncellendi; büyük/küçük aynı hücreye yine izin yok. Üretilen doğrulama raporu `tests/artifacts/` içine taşındı.

## Determinizm ve kayıt kanıtı

`tools/terrain_gpu_audit.gd --decor-counts --reference-root ROOT --out tests/artifacts/deco-counts.json`, taban üreticilerini adayın artifact dizinine okur ve eski WorldGen preload’unu eski MapGen’e yöneltir. Böylece büyük dünya karşılaştırması yanlışlıkla yeni MapGen’i kullanmaz. Taban kaynak SHA-256 değerleri `tests/fixtures/decor_baseline.json` içinde kayıtlıdır.

Klasik 22×14/apron 8 ve büyük 64×64/apron 24; her ikisinde 3 / 7 / 54776:

- Her dekor dahil tam üretim aynı seed ile iki kez eşit.
- Küçük prop dizileri dışında dönen **her harita alanının** SHA-256 özeti tabanla eşit: yol, karo/dönüş/yükseklik/su, köprü, merdiven/plato, dağ, blok, buildable, POI kimliği/konumu/bölgesi ve apron karoları dahil.
- Bütün ağaç/büyük prop sözlükleri birebir eşit. Küçük kaynak prop kimliği, hücresi, eski quarter-turn kaydı ve seviyesi korunur; POI temizliği istisnadır. Yeni eşlikçiler açık `companion` işareti taşır.
- Taban haritasını aynı oynanış runtime’ında kurarak alınan merchant serialization ve kamp dressing hücresi özetleri, aday haritanın runtime kurulumu ile eşit. Bu, taban yürütülebilir dosyasıyla ayrı bir GPU oturumu değildir.
- Klasik v1/v2/v7/v8 ve büyük v7/v8 biçimleri, üçer seed’de JSON üzerinden yüklenir. Kule hücresi/iç içe rün, envanter ve cüzdan aynıdır; v7/v8 için kuleler, envanter, armory, tüccarlar, dünya/keşif ve ekonomi serialization’ı da aynı. Şema değişmedi; yeni eşya/para geçişi yok.
- Tabanla yalnız küçük prop transformları/eşlikçiler ve POI üzerindeki küçük dekor temizliği farklıdır. Bu son istisna POI çakışması isteğini yerine getirir; POI veya inşa hücresi taşınmaz.

## Ham mesh sayımı (GPU sayacı / FPS değildir)

Araç: `tools/terrain_gpu_audit.gd`; ölçüm: `repo/tests/artifacts/deco-counts.json`. Tabloda yalnız oynanabilir 64×64 alan; su kıyısı sazları küçük sayısına dahildir. Mesh başına gerçek GLB üçgenleri, ölçekten bağımsız; yüz budama/frustum/sis öncesi kaynak geometri. Kamp/tüccar/kule runtime temizliği bu üretici sayımından ayrıca düşer.

| Seed | Küçük örnek önce → sonra | Küçük üçgen önce → sonra | Bütün örnek önce → sonra | Bütün üçgen önce → sonra | Kümeli hücre |
|---|---:|---:|---:|---:|---:|
| 3 | 923 → 1247 | 54646 → 73084 | 6336 → 6660 | 368430 → 386868 | 172 |
| 7 | 884 → 1160 | 53682 → 68834 | 6256 → 6532 | 371416 → 386568 | 154 |
| 54776 | 894 → 1206 | 53330 → 70872 | 6346 → 6658 | 364596 → 382138 | 171 |

24 karoluk apron dahil aynı sayım:

| Seed | Küçük örnek önce → sonra | Küçük üçgen önce → sonra | Bütün üçgen önce → sonra |
|---|---:|---:|---:|
| 3 | 1502 → 2041 | 90208 → 120728 | 1673860 → 1704380 |
| 7 | 1431 → 1914 | 85876 → 112828 | 1664782 → 1691734 |
| 54776 | 1389 → 1887 | 82460 → 110364 | 1664408 → 1692312 |

64×64 iç alanda küçük örnek artışı %31,2–35,1; bütün ham üçgen artışı %4,1–5,0. Görünen boyutu küçültmek üçgen sayısını azaltmaz. Eski sürüm zoom >26’da küçük objeleri hiç çizmediğinden maksimum zoomda karşılaştırma farklıdır: eski küçük katkı **0**, yeni potansiyel katkı iç alan için **68.834–73.084 üçgen**. Bütün iç alanın aynı anda çizildiği ham üst sınır varsayımında, eski uzak-zoom geometrisine göre yaklaşık %21,7–23,3 artıştır; gerçek ekranda frustum, sis, chunk paylaşımı ve örtüşen pikseller sonucu değiştirir.

**Uygulanan sınır:** %50 ek örnek ve 4/hücre. **Öneri (uygulanmadı):** Claude maksimum uzaklaştırmada iGPU ölçümünde fazla maliyet görürse ek örnek bütçesini %25’e indirsin; zoomla kaybetme geri gelmesin. Önce doğal kümelerin görünümünü incelemek gerekir. Küçük prop gölgeleri büyük dünya terrain batch’lerinde eskisi gibi kapalıdır.

## Doğrulama

- **PASS — `bash tests/run.sh`: 9520/9520**, `SUITE_EXIT_CODE=0`, shell exit 0. Yeni `test_decor.gd` dosyasının tam koşu katkısı **343/343** (runner/discovery dahil hedef koşu **344/344**). Script/parse hatası 0, FAIL 0.
- **PASS — `bash tests/python/run.sh`: exit 0.** 46 unittest (4 + 3 + 12 + 10 + 13 + 4), mekanik **203/203**; ana monotonluk **403 ekleme / 0 düşüş >%2**. Derleyici **2185/2185**, seçilmiş **171/171**, test alan spec'i **29/29**. Üç aşı modunun her biri **491 parite tarifi / 0 hata** ve **403 ekleme / 0 monotonluk düşüşü >%2**.
- Python'un ek `advanced diagnostic` taraması başarı koşulu değildir ve mevcut düşüşleri raporlar: picked **23/403**, picked_plus_hit **5/403**, all_open **7/403**; en kötü %68,60 / %21,85 / %22,28. Bu görev mekanik sayıları değiştirmedi; bunlar gizlenmedi veya dekor sorunu diye düzeltilmedi.
- Python paketini bütün olarak dış `flock` altında çalıştıran ilk denemeyi, `test_graft_modes.py` zaten aynı kilidi aldığı için oluşan iç içe bekleme sırasında kontrollü SIGINT ile durdurdum (session exit 130). Son başarılı koşuda `GODOT_BIN="$PWD/tests/artifacts/deco-locked-godot"` kullanıldı: doğrudan Godot çağrıları ortak kilit/timeout/nice alır; zaten aynı kilidi alan `graft_modes_dump.gd` çağrısı tekrar kilitlenmez. Sarıcı ve süreç günlükleri artifact dizininde. Godot eşzamanlı çalıştırılmadı.
- **PASS — gerçek sandbox:** `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/deco-sandbox.json`, exit 0 + `SANDBOX_RESULT_OK`. 60 sn deney / 8 sn ısınma / **52 sn ölçüm**; **71 spawn, 62 öldürme, 0 kaçak, 6 sonda canlı**; ölçülen gerçek hasar **1649,9**, gerçek DPS **31,73**. Sonuç JSON'u okunup doğrulandı; yalnız çıkış kodu sayılmadı. Isınma kapsamı nedeniyle sayaçların kapsamları aynı değildir.
- **PASS — `tests/world/validate_worlds.gd -- --seeds 20`: 20/20** büyük dünya, ayrıca eski klasik üretici **20/20**; yol uzunluğu 168–183, ortalama 128,14 ms / en büyük 144,01 ms (bu koşuya ait CPU verisi).
- **PASS — `tests/world/world_pool_regression.gd`: 44/44**, exit 0.
- **PASS — `tools/terrain_gpu_audit.gd` normal headless yolu**, seed 3: gerçek terrain batch sayımı JSON'u oluştu; script/parse hatası yok. Tam keşfedilmiş 64×64 + apron: **22.745 instance / 1.495.534 üçgen**, bunun küçük prop kısmı runtime kamp/tüccar temizliği sonrası **2030 instance / 120.030 üçgen**. Bu değerler mevcut yüz budaması uygulanmış terrain batch verisidir. CHUNK=16, kale odağı, max zoom 40 için **276 tahmini ana draw / 3952 gönderilen instance / 1912 frustum içi instance**; gerçek GPU sayaçları değildir. `deco-terrain-audit.json` ve logu saklandı.
- **HOST KAPISI — `bash tools/import_check.sh`: exit 1.** Import ilerledi, GDScript parse hatası yok; sandbox editörün TCP soketini açmasına izin vermedi: `_inet_open: _sock == -1` / `tcp_server.listen: ERR_CANT_CREATE` (iki tekrar, dört ERROR satırı). Başarı sayılmadı.
- **KOPYA SINIRI — `python3 tools/verify_layout.py`: exit 1.** Kopyaya alınmayan `work/` için `FileNotFoundError`; `_build/` de kopyada yok. Araç bu aşamada durdu; ana projedeki yapıyı doğruladığı iddia edilmiyor. Düzeni değiştiren dekor yaması yok; ana projede Claude tekrar çalıştırmalı.
- Başsız dummy renderer / Font / CanvasItem kapanış RID ve ObjectDB tanıları loglarda korunur. `tests/run.sh` kendi belirlediği mevcut kapanış tanılarını ayırıp geçti; sandbox/audit sonuçları bu tanılardan bağımsız JSON üzerinden doğrulandı. Rendered/GPU/FPS yapılmadı.

Başlıca kanıtlar: `repo/tests/artifacts/deco-godot.log`, `bg/deco-python-safe.log`, `deco-sandbox.json`, `world-validation.json`, `deco-pool.log`, `deco-counts.json`, `deco-terrain-audit.json`, `deco-import.log`, `deco-layout.log` (sonraki kısa adlar da aynı artifacts dizinindedir).

## Sınırlar / devir

- Başsız koşular görsel doğallık, çiçek okunabilirliği, max zoom iGPU FPS veya beş viewport GPU kabulü değildir. Bunlar Claude’da bekliyor; `tests/rendered.sh` güvenlik talimatı gereği çalıştırılmadı.
- Oyun mekaniği, Python referansı, fiyat/denge, UI/Penpot ve görsel kaynaklar değişmedi. Yeni sanat ihtiyacı yok. Kullanıcıya açık soru yok.
- `tools/play_turn.gd`, `player_session.gd`, savaş/şerit/field-membership dosyaları değiştirilmedi. Diğer görev kopyalarına yazılmadı; merge, klasör değişimi ve kör oyun testi Claude’da.
- Varlıkların onaylı/user kaynaklarına dokunulmadı. Teslim yaması `deco_v2.diff`; TODO’da AW bölümü.

Import taramasının bu görevle ilgisiz yeni `.gd.uid` çıktıları seçilerek kaldırıldı; önceden var olan dosyalar değişmedi. Kendi yeni testinin UID dosyası yamaya dahildir. Kaldırılan otomatik çıktılar `deco-import-generated-uids.json` makbuzunda.

Yama doğrulaması: 11 dosya; `patch --dry-run -p1` geçti, tabanın yalnız ilgili dosyalarına gerçek uygulama sonrası 11/11 dosya adayla byte düzeyinde eşit (`deco-patch-receipt.json`). Diff başlıkları `a/` / `b/`, zaman damgası yok; `.godot`, artifacts ve `__pycache__` dahil değil.
