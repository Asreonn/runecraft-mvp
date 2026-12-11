> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/VFX_ENGINE_REVIEW_C1_REPORT.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# VFX motoru v2 inceleme raporu

Neon'un dissolve/ramp shader'ları, mesh ve doku kiti ile efekt tarifleri RuneCraft çalışma kopyasında incelendi. Hasar vurgusu uygulanmış kritik çarpanını kullanıyor. Aynı hedefte farklı elementlerden gelen kritikler tek bir kısa görsel pencereyi paylaşıyor. Normal vuruluşun gerçek hasar yolu ember katmanını oynatıyor. Golem Slam ve buz novası kendi derlenmiş derecelerini aktarıyor. Hasar sayıları önceki biçimini koruyor.

GL Compatibility'nin 16 bitlik MultiMesh özel verisi yerine doğum zamanı 32 bitlik dönüşüm bileşeninde tutuluyor. Ember kartı ve hareketi aynı alan sınırı içinde hesaplanıyor. Derinlik okuması yalnız ihtiyaç duyan shader varyantlarıyla açılıyor. Low/medium'a geçiş canlı distortion disklerini havuza döndürüyor. Ekran örnekleme yönü diskle birlikte kameraya projekte ediliyor. Opak ekran örneği saydam darbe katmanlarından önce birleştiriliyor. Materyal önbelleği tarif parametrelerini ayırt ediyor ve yalnız etkin materyallerin saati güncelleniyor. Efekt havuzu kalan animasyonları aynı sırayı koruyarak tek geçişte topluyor. [Godot 4.7 MultiMesh](https://docs.godotengine.org/en/4.7/classes/class_multimesh.html), [Ekran okuma shader'ları](https://docs.godotengine.org/en/4.7/tutorials/shaders/screen-reading_shaders.html).

Runtime, mevcut kayıt şemasını ve ortak mekanik kurallarını kullanıyor. Görsel renk ve materyal parametreleri Claude'un tasarımı doğrultusunda uygulandı. Shader kaynakları RuneCraft kodundan, GLB ve PNG dosyaları yerel tarif ve üreticilerden geliyor. 42 dosyanın içerikleri klasör makbuzlarında ve ikili teslim arşivinde yer alıyor.

## Kabul

| Kontrol | Sonuç |
| --- | --- |
| Godot başsız paket | 193/193 dosyada 34.233/34.233 dosya içi kontrol. İlk `bash tests/run.sh` çağrısı 1.200 sn sınırında 124 ile kapandı (113 dosya, 19.590/19.590 kontrol). Kalan 80 dosya aynı komutun `--only` gruplarıyla tamamlandı. `test_skill_tree_layout.gd` dosyasındaki mevcut yüzde kaçış hatası düzeltilip ilgili test 16/16, çıkış 0 olarak yeniden çalıştırıldı. |
| Python paketi | `bash tests/python/run.sh` çıkış 0. 50 unittest grubunda 558 başarılı, 3 isteğe bağlı atlama. Derleyici paritesi 3.098/3.098 temel, 219/219 seçili, 31/31 alan ve 650/650 Wind tarifi. Görsel vitrin CLI testi 12/12 grubu doğruladı. |
| Son VFX regresyonu | 5.795/5.795, çıkış 0. VFX motoru v2 292/292, görsel kapsam 261/261, görsel QA 134/134. |
| Yerleşim | Çıkış 0. Üç onaylı varlık doğrulandı ve hata raporlanmadı. |
| Savaş sandbox’ı | Çıkış 0. 52 sn, 71 doğuş, 60 öldürme, 0 kaçış, 1.846,7 gerçek hasar. Temiz tabanla sonuç dosyası bayt düzeyinde aynı. |
| Çekim aracı | Başsız modda 260 vaka, 780 zaman örneği, 0 boş vaka. 26/26 normal vuruş karşılaştırmasında ember emisyonu arttı. Geçersiz efekt adı çıkış 2 verdi. Eski vitrinde ilk karşılaşma kilidinden önce sandbox açılıyor. Eksik katalog açık hata mesajıyla çıkış 1 veriyor. |
| Editör importu | Host kapısı. Dört motor hatası editörün TCP soketi açamamasından kaynaklandı. |
| GPU çizim, GL Compatibility piksel ve kare süresi | Host kapısı. Görev gereği GPU ve gamescope kullanılmadı. |

Godot günlükleri `repo/tests/artifacts/bg/vfx-full.log` ve `repo/tests/artifacts/vfx-remaining-*.log` içinde. Son VFX ve Python paketleri `repo/tests/artifacts/bg/vfx-perf-target.log` ve `repo/tests/artifacts/bg/vfx-python-accept.log` içinde.

## Başsız VFX benchmark’ı

`tools/vfx_bench.gd --cpu-only` ile Godot 4.7.2 üzerinde senaryo ve kalite başına iki tekrar alındı. Her tekrarda 180 ölçüm karesi ve zoom 22 kullanıldı. Tablodaki süreler iki tekrarın medyanı. Parçacık kolonu, ısınma dahil senaryo boyunca emisyon sayısıdır. Ground ve ground_soft decal sayaçları bu toplama girmez.

| Senaryo | Kalite | CPU ort. ms (önce → sonra) | CPU p95 ms (önce → sonra) | Parçacık (önce → sonra) | Son ember |
| --- | --- | ---: | ---: | ---: | ---: |
| wave | low | 5.418 → 6.372 | 6.667 → 8.742 | 34 → 492 | 459 |
| wave | high | 6.318 → 5.858 | 7.515 → 7.203 | 118 → 1131 | 1013 |
| wave | ultra | 5.819 → 6.321 | 6.831 → 7.949 | 174 → 1550 | 1375 |
| attacks30 | low | 7.910 → 7.916 | 13.152 → 13.713 | 50 → 1023 | 978 |
| attacks30 | high | 7.792 → 8.607 | 12.703 → 14.616 | 823 → 3016 | 2200 |
| attacks30 | ultra | 8.438 → 8.117 | 13.925 → 13.866 | 1196 → 4159 | 2972 |
| aoe | low | 1.825 → 2.016 | 3.314 → 3.459 | 41 → 150 | 109 |
| aoe | high | 2.273 → 2.277 | 4.277 → 4.111 | 90 → 332 | 240 |
| aoe | ultra | 2.337 → 1.975 | 4.457 → 3.590 | 122 → 451 | 326 |

Dalga izi 12/12 tekrarda aynı SHA-256 değerini verdi (`dcd81b5eb6f6b7bfdd3d17b63e742f55f1d5f9ed1ecd6d7c58a2ce3c67d83401`). Yeni katmanlarla en büyük ölçülen CPU artışı wave/low'da ortalama 0,954 ms ve p95 2,075 ms oldu. En yüksek son medyan p95 14,616 ms. GPU ve gerçek kare süresi host ölçümüne açık.

Ham sonuçlar `repo/tests/artifacts/vfx-pair-before.json` ve `repo/tests/artifacts/vfx-pair-after.json` dosyalarında.

## q2 bot bulgusu

Görev notunda tüm destekçi yerleştirmelerinin sıfır olduğu belirtilmişti. Kaynak ağaçtaki `tests/artifacts/progression/q2_accounts/*/result.json` dosyalarında 72 koşu var. Eldeki çıktılarda `adaptive_generalist` 36 koşunun tamamını destekçisiz kapattı. `support_architect` 36 koşuda toplam 27 destekçi alımı yaptı ve 10 koşuyu tahtada 1–3 destekçiyle, 26 koşuyu destekçisiz kapattı. Biyom 2'de biten 64 koşunun 31'i 15–30 taş ve 3–5 kule aralığındaydı. Alınan farklı gövde türü sayısı `adaptive_generalist` için 1–2, `support_architect` için 2–4. Bot araştırması ayrı bir iş olarak kaldı.

## Teslim ve görsel kabul

Temiz taban, görevle gelen `repo_base/` kopyasıdır. Metin değişiklikleri `vfx_review.diff` içinde, 7 GLB ve 35 PNG `vfx_assets.tar.gz` içindedir. Birleştirme sırasında yama temiz proje köküne `patch -p1` ile uygulanır, varlık arşivi aynı köke açılır. Varlıklar alternatif olarak proje kökünde `python3 tools/vfx/mesh_kit.py` ve `python3 tools/vfx/texture_kit.py` ile üretilebilir. Taban kopyasında uygulama ve SHA-256 karşılaştırması doğrulandı.

Claude'un GPU kontrolü için `tools/vfx/vfx_v2_shot.gd`, 13 elementte hit/crit, G1/G5 area, normal/şampiyon ölüm ve doğuşu 24 ve 8 zoom'da üretir. Projenin mevcut masaüstü ayarı Forward+ olduğundan GL Compatibility çekimi `--rendering-method gl_compatibility` ile seçilir. Görsel okunurluk, ekran deformasyonu, shader piksel çıktısı ve GPU kare süreleri bu çekime bağlıdır. Python testlerinin ihtiyaç duyduğu proje referansları ile görsel baseline fixture'ı çalışma kopyasına geri kondu. Bunlar VFX yamasına eklenmedi.


Host çekimi proje kökünde, proje içindeki kullanıcı ve önbellek dizinleriyle başlatılır.

```bash
mkdir -p tests/artifacts/vfx-v2-host/{data,config,cache}
XDG_DATA_HOME="$PWD/tests/artifacts/vfx-v2-host/data" \
XDG_CONFIG_HOME="$PWD/tests/artifacts/vfx-v2-host/config" \
XDG_CACHE_HOME="$PWD/tests/artifacts/vfx-v2-host/cache" \
flock "$(realpath work/locks/godot.lock)" timeout 1200 nice -n 10 godot \
  --rendering-method gl_compatibility --fixed-fps 60 --path . --resolution 1920x1080 \
  --script res://tools/vfx/vfx_v2_shot.gd -- --out tests/artifacts/vfx-v2-host/shots
```