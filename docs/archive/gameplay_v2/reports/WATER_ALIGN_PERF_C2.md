> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/WATER_ALIGN_PERF_C2.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Su Aday E — Tasarım uyumu ve performans

**Durum.** DONE. Uygulama ve 181 dosyanın başsız test kapsamı tamamlandı. Tek süreçte tam koşu 1.200 sn sınırına ulaştı.

Spec ve iki motor artık Decompression’ı yalnız baş 5’e ulaştığında tetikliyor. G4/G5, isabete +%35 hasar ekliyor ve %35 sıçramayı sırasıyla 0,7 ve 1,2 karoda uyguluyor. G5, sıçrama sonrasında hayatta kalan ve aktif baş verisi taşıyan ıslak komşulara tavana kadar +1 baş ekliyor. Kaynak başı korunuyor, Fire douse başı temizliyor, sıçrama zincirlenmiyor. Komşu taraması mevcut düşman sırasını doğrudan kullanıyor. Godot dünya karosu, Python rota ekseni üzerinden ölçüyor.

## Başsız Godot performansı

300 canlı düşman, 500 kök isabet. Süreler üç tekrarın medyanı, ms.

| Dizilim | Kol | Önce | Sonra |
|---|---|---:|---:|
| Yoğun | Baş kapalı | 5,996 | 5,982 |
| Yoğun | Yalnız baş | 6,112 | 6,086 |
| Yoğun | Decompression | 1.187,489 | 1.095,480 |
| Seyrek | Baş kapalı | 6,147 | 6,191 |
| Seyrek | Yalnız baş | 6,343 | 6,412 |
| Seyrek | Decompression | 51,603 | 53,832 |

İki Decompression koşulunda da tekrar başına 500 tetikleme var. Yoğun koşuda 78.758 → 75.233 gerçek sıçrama teslimatıyla süre **%7,7 düştü**. Seyrekte sıçrama sayısı sıfır kaldı ve süre **%4,3 arttı**.

Tek Hunter G1 / Su G5 kulesi, 100 düşman, 20 simülasyon saniyesi ve 1.200 adım. Kare süresi hareket, durum tikleri ve ölü temizliği dahil başsız savaş adımını ölçer.

| Canlı yoğun dalga | Önce | Sonra |
|---|---:|---:|
| Decompression / simülasyon sn | 10,2 | 8,6 |
| Ortalama savaş ms/kare | 4,829 | 8,109 |
| Tepe canlı düşman | 43 | 61 |
| Öldürme / kaçak | 59 / 0 | 40 / 0 |
| Gerçek DPS | 1.020,5 | 750,9 |

Daha çok düşmanın aynı anda hayatta kaldığı yeni koşuda toplam savaş adımı **%67,9 pahalılaştı**.

## Yedi profil ortalama DPS

| Ölçüm | Önce / eski Su | Sonra / Aday E |
|---|---:|---:|
| Godot `bare_water3` | 22,8 | 22,8 |
| Godot `bare_water4` | 68,3 | 64,9 |
| Godot `bare_water5` | 126,3 | 119,3 |
| Godot `tidal_conduit` | 10,9 | 10,9 |
| Python aday modeli, yerli G3 | 19,92 | 21,33 |
| Python aday modeli, yerli G5 | 76,34 | 66,80 |

Canlı G3, tarihsel 20,1 DPS tabanının üstünde. Python G5 boss 109,60 → 117,33 yükselirken zırhlı, dağınık, kalkanlı ve şifacı profilleri geriledi. Python stresinde tüm kollar 500 kök isabeti aynı hasar yordamına iletti. Aday E 75.447 hasar çağrısı ve 500 Decompression kaydetti. Sıçramadan tetiklenen Decompression sayısı sıfır. Profil dökümleri `repo/docs/gameplay_v2/WATER_BENCHMARK_RESULTS.md` içinde.

## Kabul ve sınırlar

- Hedefli Godot **2.781/2.781** kontrol, **6/6** dosya. Su **34/34**, crafting matrisi **1.293/1.293**.
- Sandbox `SANDBOX_RESULT_OK`. 52 sn ölçüm, 60 öldürme, 0 kaçak, 35,51 gerçek DPS.
- Yerleşim doğrulaması, çalışma kopyasında eksik olan manifest kaynakları geçici olarak sağlanınca geçti. 3 onaylı varlık, 0 hata.
- Godot toplam **181/181 dosya, 33.172/33.172 dosya içi kontrol**, 0 assertion hatası ve 0 betik hatası. Tam koşu 174 dosya ve 32.755 kontrolün ardından süre sınırında durdu (124). Kalan 7 dosya 417 dosya içi kontrolle geçti (koşucu kontrolü dahil 418/418, çıkış 0).
- Python tam paket çıkış **0**. 59 komut, 550 unittest vakası (547 geçti, arşiv/GPU kanıtına bağlı 3 isteğe bağlı vaka atlandı). Su **3/3**, derleyici 3.998/3.998, graft modu 635/635, eser 13/13, trees_v3 1.299/1.299, monotonluk 462 ekleme ve 0 düşüş. İlk koşuda eksik olan voxel ölçek dosyası yeniden koşu için geçici olarak sağlandı.
- Host kabulü. `tools/import_check.sh` editör TCP soketini açarken `ERR_CANT_CREATE` verdi. GPU kabulü Claude’a ait. Başsız motorun kapanışında mevcut dummy renderer RID uyarıları görüldü.
- Kayıt göçü gerekmiyor. Mevcut tarif kimlikleri geçerli. Ek denge ayarı, kullanıcı kararı ve yeni görsel gereksinimi yok.
- Ortak kural okunmadan önceki tek Git işlemi salt okunur `git status` oldu.

Ham ölçümler ve test günlükleri `repo/tests/artifacts/` altında. Yama 15 dosya içeriyor ve `patch --dry-run -p1` ile `repo_base` üzerinde doğrulandı.