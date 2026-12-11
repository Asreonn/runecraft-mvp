> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/ENEMY_BATCH_C1.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Düşman çizim gruplaması

Yedi düşman türünün gövdesi, düzlemsel güneş gölgesi ve temas gölgesi VFX yöneticisinin altındaki `EnemyBatch` tarafından çiziliyor. Her tür, GLB ve renk malzemesi bileşimi kendi grubunu kullanıyor. Gövde ve güneş gölgesi kaynak GLB'nin aynı ağını ve dünya dönüşümünü alıyor. Temas gölgesi düşmanın köküne bağlı kalıyor. Gerçek zamanlı gölge seçeneği gövde grubunda da çalışacak şekilde korunuyor. Godot, düzlemsel gölge shader'ının kullandığı `NODE_POSITION_WORLD` değerini iki render yolunda da model matrisinin dünya orijininden alıyor. [GL Compatibility](https://github.com/godotengine/godot/blob/master/drivers/gles3/storage/material_storage.cpp), [Forward+](https://github.com/godotengine/godot/blob/master/servers/rendering/renderer_rd/forward_clustered/scene_shader_forward_clustered.cpp).

MultiMesh örnekleri yalnızca dönüşüm verisi taşıyor. Slotlar 64'lük bloklarla büyüyor. Bir slot boşaldığında son aktif slot o konuma taşınıyor. Hareket etmeyen dönüşümler yeniden yazılmıyor. Sis dışındaki ekran dışı düşmanlarda salınım, can çubuğu ve renk güncellemesi eski ekran testiyle atlanıyor. Kök konumunun izlenmesi kamera dönerken, doğuş animasyonu işlerken ve itme sonrasında aynı son pozu koruyor. Render motorunun görüş hacmi elemesi MultiMesh grubunun sınırlarını kullanıyor.

Vuruş parlaması, donma ve düşmana özgü shader parametresi kullanan durum kaplamaları gerektiğinde havuzdaki özgün modeli kullanıyor. Efekt bitince gövde gruba dönüyor. Her grup en çok 32 boş modeli havuzda tutuyor. Ölümde mevcut eğilme, batma, saydamlaşma ve temas gölgesi animasyonu düğümde çalışıyor. Hasar ve kalkan çubukları, rozetler, seçim işaretleri ve aura düğümleri mevcut çizim yolunu kullanıyor. Yedi üretim GLB'si birer yüzey içeriyor. Birden çok parçası veya yüzeyi olan bir ikame GLB, yüzey malzemeleri ve parça gölgeleri için mevcut düğüm yolunu kullanır.

**Kayıt geçişi ve sanat ihtiyacı.** Pozlar, slotlar ve havuz oyun çalışırken oluşturuluyor. Kayıt geçişi gerekmiyor. Çizim kaynakları mevcut yedi GLB ve mevcut gölge malzemeleri. Can çubuklarının çizim maliyeti ve piksel farkı host ölçümü bekliyor.

Test ve araç süreçleri kapanışta ayrık GLB şablonlarını serbest bırakıyor. Odaklı Godot çalışması bu temizlikle kapanış hatası vermeden tamamlandı.
## Ölçüm

`tools/sandbox.gd --perf`, Godot 4.7.2, başsız, sabit 60 simülasyon karesi/s, tohum 3, büyük harita, oyun hızı 3×. İlk 60 kare çıkarıldı. Gerçek başlangıç kopyası `*.before.perf.json`, aynı kodda düğüm çizimi `*.nodes.perf.json`, gruplu çizim `*.batch.perf.json`. Aşağıdaki A/B tablosu son iki koşudan. CPU ve kare süreleri ms cinsinden.

| Ölçüm | worst_x3 düğüm | worst_x3 grup | crowd_x3 düğüm | crowd_x3 grup |
|---|---:|---:|---:|---:|
| Örnek kare | 1.141 | 1.141 | 841 | 841 |
| Canlı düşman p95 | 286 | 286 | 69 | 69 |
| Sahne düğümü p50 | 5.504 | 4.821 | 4.645 | 4.400 |
| Sahne düğümü p95 | 6.260 | 5.153 | 4.666 | 4.409 |
| Duvar saati kare p50 / p95 | 30,45 / 67,44 | 31,00 / 67,85 | 6,55 / 9,32 | 6,66 / 8,73 |
| Motor process p50 / p95 | 44,90 / 160,38 | 46,23 / 182,15 | 10,72 / 353,59 | 9,98 / 353,97 |
| `sim.enemies` ort. | 27,369 | 28,122 | 4,880 | 5,006 |
| `e.move` ort. | 23,711 | 23,892 | 3,702 | 3,663 |
| `e.visual` ort. | 1,808 | 2,347 | 0,596 | 0,763 |
| `e.statuses` ort. | 0,278 | 0,289 | 0,094 | 0,094 |
| `e.world` ort. | 0,416 | 0,410 | 0,139 | 0,135 |
| `sim.auras` ort. | 1,246 | 1,285 | 0,370 | 0,367 |
| `sim.towers` ort. | 1,223 | 1,233 | 0,315 | 0,310 |
| `vfx` ort. | 0,065 | 0,066 | 0,047 | 0,047 |
| Render CPU, GPU, çizim çağrısı | Ölçülemedi | Ölçülemedi | Ölçülemedi | Ölçülemedi |

Düğüm sayısı p95'te `worst_x3` için **1.107 (%17,7)**, `crowd_x3` için **257 (%5,5)** azaldı. `e.visual` ölçümünde kare başına **0,539 ms** ve **0,167 ms** artış var. Başsız sürücü çizim çağrısı ve render sürelerini sıfır olarak raporladı. Sıfır değerleri çizim kazancı olarak yorumlanmamalı. Motor process sayacı örnekler arasında büyük sıçramalar gösterdi. Karşılaştırma için kare aralıkları ve doğrudan bölüm zamanları da tabloda bulunuyor.

Değişiklik öncesi gerçek kopyada `worst_x3` / `crowd_x3` kare p95 değerleri 68,61 / 8,72 ms, process p95 değerleri 153,52 / 390,41 ms, `e.visual` ortalamaları 1,684 / 0,542 ms idi.

İki deneyin tüm sonuç JSON'ları üç koşuda da eşit. `worst_x3` 1.201 doğuş, 889 kaçış ve bitişte 307 canlı düşman üretti. `crowd_x3` 375 doğuş, 307 kaçış ve bitişte 66 canlı düşman üretti. İki ölçümde de kuleler sıfır hasar kaydetti. Vuruş, donma ve öldürme akışı ayrı olarak `user_combo.json` duman testinde çalıştı.

Ham veriler [repo/tests/artifacts/enemy_batch](repo/tests/artifacts/enemy_batch) ve [sandbox-smoke.json](repo/tests/artifacts/sandbox-smoke.json) altında.
## Kabul sonuçları

| Kontrol | Sonuç |
|---|---|
| Yeni düşman gruplaması | **PASS**, 46/46 dosya kontrolü. Yedi ağ ve üç çizim geçişi, düğümle aynı poz, blok büyümesi ve swap-remove, sis ve sahne ağacına dönüş, vuruş/donma havuzu, durum katmanı, renk ve ölüm sınandı. |
| Odaklı Godot | **PASS**, 392/392 kontrol. Düşman animasyonu 148/148, VFX R12 175/175 ve durum kaplaması 22/22. |
| Tam Godot komutu | **PARTIAL**, 35.003/35.007. Değişmemiş başlangıç kopyasında yeniden üretilen üç assertion hatası ve `test_waves.gd` aşamasında dolan 180 saniyelik test süiti watchdog'u. Tam koşu 195 dosyanın sonuç satırını yazdı. |
| Başlangıç karşılaştırması | **551/554**, aynı üç hata. `test_army_waves.gd` dalga 28 tek kamp sınırı 248/249. Dalga sonuç JSON'u yama ile bayt düzeyinde aynı. `test_craft_explain.gd` Water G5 Türkçe ve İngilizce golden beklentileri 302/304. |
| Sandbox duman testi | **PASS**, bir kule, 52,0 s ölçüm, 71 doğuş, 60 öldürme, 0 kaçak, 10 donma, 35,51 gerçek DPS. JSON doğrulayıcısı `SANDBOX_RESULT_OK` yazdı. |
| Import | **PASS**, başsız editör çıkış kodu 0. |
| Yakalama aracı | **PASS**, başsız kuru çalışma, dört durum ve iki zoom. PNG ve piksel farkı host aşamasında ölçülür. |
| Yerleşim doğrulayıcı | **PARTIAL**, başlangıç ve görev kopyasında `production/specs/asset_manifest.json` bulunmadığı için denetleyici dosyayı açarken durdu. |
| Intel iGPU piksel kabulü, render CPU/GPU, çizim çağrıları ve beş çözünürlük | **NOT TESTED**, Claude'un host kabulü. |

Tanı ve sonuçlar [tam Godot logu](repo/tests/artifacts/bg/eb-full.log), [başlangıç tekrar logu](repo/tests/artifacts/bg/eb-original-waves.log), [odaklı log](repo/tests/artifacts/enemy_batch/target-final.log) ve [kuru çalışma logunda](repo/tests/artifacts/enemy_batch/compat-dry-run-final.log).
## Claude için GPU kabulü

Ortak çalışma kuralı bu görevde yalnızca başsız Godot çalıştırılmasına izin veriyor. Intel/Mesa piksel farkları, GPU kare süresi, çizim çağrıları, render CPU ve beş çözünürlüklü `tests/rendered.sh` kabulü host ölçümüne bırakıldı. Tam ekran ortalama fark hedefi her çiftte **< 1/255**. Donanım logunda Intel aygıtının seçildiğini kontrol edin.

Birleştirilmiş proje kökünden, Intel iGPU ile:

```bash
mkdir -p tests/artifacts/enemy_batch_gpu
export XDG_DATA_HOME="$PWD/tests/artifacts/enemy_batch_gpu/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/enemy_batch_gpu/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/enemy_batch_gpu/xdg-cache"
DRI_PRIME=pci-0000_00_02_0 flock work/locks/godot.lock timeout 1200 nice -n 10 \
  godot --path . --rendering-method gl_compatibility --resolution 1920x1080 \
  --script res://tools/enemy_batch_capture.gd \
  > tests/artifacts/enemy_batch_gpu/intel.log 2>&1
```

Araç, 1× yürüyen yedi türü, vuruş parlamasını, donmayı ve ölümün 0,10 saniyesini zoom 24 ve 8'de iki çizim yoluyla alır. On altı PNG ve sekiz `ENEMY_BATCH_PIXEL` satırı üretir. Aynı aracı masaüstü Forward+ ile de çalıştırıp PNG'leri ayrı klasöre alın. Can göstergelerinin çizim maliyeti ve 2K'da 120 FPS ortalama / 3× sahnede istikrarlı 60 FPS hedefi için iki yoğun deneyde 2560×1440'ta sabit FPS zorlaması olmadan `--perf` ölçün. Her deneyde `--enemy-node-visuals` anahtarı düğüm yolunu, anahtarsız çağrı gruplu yolu seçer.

```bash
for scenario in worst_x3 crowd_x3; do
  for route in node batch; do
    extra=()
    if [[ "$route" == node ]]; then extra=(--enemy-node-visuals); fi
    prefix="tests/artifacts/enemy_batch_gpu/${scenario}_${route}"
    flock work/locks/godot.lock timeout 1200 nice -n 10 \
      gamescope --backend headless -w 2560 -h 1440 -- \
      godot --path . --resolution 2560x1440 --script res://tools/sandbox.gd -- \
      --exp "tests/artifacts/wave_perf/$scenario.json" --world large --seed 3 \
      --out "${prefix}.result.json" --perf "${prefix}.perf.json" "${extra[@]}" \
      > "${prefix}.log" 2>&1
  done
done
```