# Perf v2 — tamamlanan headless çalışma (2026-11-02)

Önceki ajanın değişiklikleri incelendi ve aynı görev tamamlandı. HUD'un değişmeyen bildirim maliyeti **%97,0 azaldı**; terrain yeniden kurmada geçici düğüm artışı **400 → 0** oldu. Terrain kurma süresinde kazanç yok; GPU FPS veya görsel kabul iddiası yok. Sonuçlar `repo_base` ile `repo` arasındadır.

## Yapılanlar

1. **HUD:** `rune_store.gd` envanter ve craft sürümlerini başarılı mutasyonlarda artırıyor; yükleme/temizleme ve geliştirici fixture yazımları da kapsandı. `game.gd` yalnızca para/ayar sayaçları ve bildirim kancalarıyla değişti. `hud_refresh.gd`, envanter, craft, mağaza fiyat/erişilebilirlik, kule kartı/ringi ve inceleyiciyi ilgili değişime göre yönlendiriyor. Para değişimi craft slotlarını yeniden oluşturmuyor; gerçekten canlı sayılar yalnızca metin farklıysa atanıyor. Seçim/dalga bildirimsiz de yakalanıyor. Yalnız craft çıktısı değişince envanter sürümü artmıyor. Slotlar hover/sürükleme animasyonu bitince işlemeyi bırakıyor; yerinde düzenlenen rünün açık ipucu da yenileniyor.
2. **Dünya:** terrain chunk düğümleri, mesh türüne göre batch düğümleri ve MultiMesh kaynakları yeniden kullanılıyor; boş batch sıfır instance ile saklanıyor. Kamera/zoom mevcut görünürlük yolunu kullanıyor; camera pan/Q/E keşif başlatmıyor. Fog zaten kalıcı chunk/reveal MultiMesh havuzu kullanıyordu; bu korundu. Kirli veri yokken array/dictionary üretimi atlandı; reveal filtre kopyası kaldırıldı. Tekrar setup, küçük prop kaldırma, zoom ve gizle/geri yükle döngüleri test edildi. Chunk yeniden kurarken grup/buffer tahsisleri hâlâ var; tüm güncellemelerin tahsissiz olduğu iddia edilmiyor.
3. **Ek ölçülmüş israf:** VFX hiçbir canlı kaydı, bekleyen sayısı veya temizlenecek ribbon'ı yokken erken dönüyor. Süresi bitmiş graft havuz kayıtları da bu koşulu engellemiyor. Canlı pulse, duraklatma, sayı zamanlayıcıları, son ribbon temizliği ve RNG durumu test edildi. `tower.gd` değişikliği yalnız UI sürümü; saldırı hesabı değişmedi.
4. **Teslim düzeni:** yanlışlıkla `repo/runs/` ve `repo_base/runs/` altına yazılan dört JSON `runs/after/` ve `runs/before/` altına taşındı. `repo_base` kaynak envanterindeki **1969 dosya aynı** (cache/artifact dizinleri hariç). `economy.gd`, `combat.gd`, mekanik şartname ve `enemy.gd` byte düzeyinde değişmedi. Git işlemi yapılmadı.

## Önce / sonra ölçümleri

Godot `4.7.2.stable.arch_linux.ed1daf0bf`, headless/dummy renderer, aynı makine ve seed. Üç ayrı süreç çifti; sıra önce/sonra, sonra/önce, önce/sonra. HUD her süreçte 5, VFX 9 iç tekrarın medyanını alıyor; aşağıda üç süreç medyanı var. Dünya örneği 16×16 chunk; demo büyük dünya, stres tam keşfedilmiş haritada 14 G5 kule. Mikro problar aynı mutlak script ile iki farklı `--path` üzerinde çalıştı; baseline'a probe kopyalanmadı.

| Ölçüm | Önce | Sonra | Değişim |
|---|---:|---:|---:|
| HUD: 2000 değişmeyen bildirim | 642.245 ms | 19.333 ms | -97.0% |
| Terrain: 200 yeniden kurma | 150.620 ms | 155.382 ms | +3.2% |
| Terrain: 20000 boş güncelleme | 11.586 ms | 6.478 ms | -44.1% |
| Fog: 20000 boş güncelleme | 21.710 ms | 14.023 ms | -35.4% |
| VFX: 100000 boş kare | 115.841 ms | 32.025 ms | -72.4% |
| VFX: 8 bitmiş havuz kaydıyla 100000 kare | 183.410 ms | 102.432 ms | -44.2% |
| 200 terrain kurulumunda silme kuyruğu boşaltılmadan düğüm artışı | 400 | 0 | −400 |
| Demo yakın görünüm CPU/kare | 1.23 ms | 1.16 ms | -5.7% |
| Demo uzak görünüm CPU/kare | 1.38 ms | 1.27 ms | -8.0% |
| 14 G5 kule stres CPU/kare | 5.93 ms | 5.18 ms | -12.6% |

Terrain kurma **%3,2 daha yavaş**; bu değişiklikten CPU kurma hızlanması sonucu çıkarılmıyor. Esas kazanım düğüm/renderer kaynağı oluşturma-silme döngüsünün kaldırılması. Demo ve stres ölçümleri `Performance.TIME_PROCESS` örnekleridir; aralıklar örtüşür, tüm oyun için garantili hızlanma değildir. Baseline/aday boş HUD düğümü 416/416, nesne sayısı 3049/3051; demo sonu düğüm sayısı 557–558/557–558, statik bellek 98,5/98,6 MiB. Kalıcı havuz daha önce kullanılan batch'leri harita ömrünce tutar.

Birinci baseline demo ölçümüne editör import denetimi denk geldi; o örnek istatistikten çıkarılıp testler bittikten sonra tek başına tekrarlandı. Dışlanan örnek ve gerekçe `runs/comparison.json` içinde saklandı; yeni log `runs/before/verified/perf-0-recheck.log`. Diğer ölçümler seri çalıştı. Headless araçların yazdığı `fps`, sıfır draw-call ve sıfır video belleği alanları GPU performans kanıtı olarak kullanılmadı. Render ablation aracı GPU özelliklerini karşılaştırdığı için bu ortamda anlamlı değil.

Tam sayılar: [measurements.json](runs/measurements.json). Komutlar, karşılaştırmalar ve kaynak kontrolü: [comparison.json](runs/comparison.json). Tekrar: `python3 -B runs/recheck.py` (tüm çıktılar bu görevdeki `runs/` altında).

## Savaş ve görünüm verisinin aynı kalması

Üç deneyde sandbox JSON dosyaları **byte düzeyinde aynı**. Ek `perf_v2_sandbox_trace.gd`, değişmeyen sandbox'ı genişletir; her simülasyon karesinde yuvarlanmamış zaman, para, dalga/spawn durumu, düşman HP/konum/status, kule zamanlayıcı/hedef/summon/trap durumu, combat sayaç/alanları ve mini çağrıları `var_to_bytes` ile hash'ler. Süreçler arası nesne kimlikleri tower/enemy sabit ID'lerine dönüştürülür. 4803 karede önce/sonra hash aynı. Bu, bu deneylerde kaydedilen durumların bit eşitliğidir; bütün olası kurulumlar için matematiksel kanıt değildir.

| Deney | Ham kare | Spawn / kill / leak | Aynı JSON SHA-256 |
|---|---:|---:|---|
| combo | 1201 | 71 / 8 / 0 | `d6e6bf223d737e66b1db0d388606c286ce404d415d2b945e16761fd6d6341d64` |
| waves | 2401 | 49 / 33 / 5 | `19882c20bbb836759584ec93ed1b5a963efaf73650381ef409e418b9efb4c1f1` |
| mini-large | 1201 | 75 / 53 / 0 | `c2b105bb7bf6b929ca09544de87c7497d00fea92ed00d162ba894e1b42fb710d` |

Ham izlerin tam hash'leri ve her iki tarafın sonuçları `runs/comparison.json` içinde. Kullanıcı kombosu ve gerçek dalga deneyleri ayrıca son kaynaklarla **`bash tools/sandbox.sh` üzerinden** tekrar geçti; JSON'lar baseline ile aynı (`runs/after/sandbox-wrapper-{combo,waves}.json`). Wrapper yalnız proje içi hedef kabul ettiği için çıktılar önce `tests/artifacts/` içine üretildi, sonra görev `runs/` dizinine taşındı.

Terrain dönüşüm tamponları ve fog'un başlangıç/reveal/bitmiş reveal tamponlarının SHA-256 değerleri tüm önce/sonra süreçlerinde aynı. Havuz regresyonu kaynak kimliğini, instance sayılarını ve küçük prop davranışını da doğruluyor. Penpot artwork, asset/font, shader, kamera açıları veya mekanik sayılar değişmedi. Piksel eşitliği bu ortamda doğrulanmadı.

## Kabul ve kesin sonuçlar

| Komut / kontrol | Sonuç |
|---|---|
| `bash tests/run.sh` | **2808/2808**, çıkış 0; yeni HUD dosyası 186/186, VFX dosyası 14/14 |
| `bash tests/python/run.sh` | Mekanik **182/182**, v3 **10 test OK**, monotonluk **403 ekleme / 0 düşüş**, derleyici **2185/2185**, çıkış 0 |
| `tests/world/world_pool_regression.gd` headless | **44/44**, çıkış 0 |
| İki sandbox wrapper koşusu | Gerçek sonuç dosyası var; çıkış 0; baseline ile byte eşit |
| Statik Godot linter | 0 hata / 0 parse hatası; baseline ve adayda aynı 3 uyarı |
| `bash tests/rendered.sh` | **Engelli, çıkış 1**: gamescope `failed to find physical device`; ilk viewport'ta durdu, GPU test toplamı yok |
| `bash tools/import_check.sh` | **Engelli, çıkış 1**: editör soketi `_sock == -1` / `ERR_CANT_CREATE`; geçer sayılmadı |
| `python3 tools/verify_layout.py` | **Çalışma kopyası eksik, çıkış 1**: `production/specs/asset_manifest.json` yok; geçer sayılmadı |

Birebir sonuç satırları: [TEST_RESULTS.txt](TEST_RESULTS.txt). Godot suite logunda **0 script/parse hatası** var; hem eski baseline hem aday kapanışta bilinen dummy-renderer allocator/RID ailelerinden 5 `ERROR:` satırı yazıyor. Harness yalnız bu mevcut aileleri hariç tutuyor. Uyarı sayıları baseline 65 / aday 67 (save korunma fixture'ı ve dummy bağımlılık/ObjectDB kapanışı); loglar korunmuştur. Linter'ın üç mevcut uyarısı test açıklaması ile çalışma anında üretilecek artifact yollarına ilişkindir.

## Riskler ve Claude'a kalan host kapısı

- GPU arayüz/dünya suite'leri beş viewport'ta; gerçek sürükleme/hover, Penpot görünümü, fog geçişleri ve Q/E kamera dönüşlerinde piksel/görünüm kabulü; iGPU FPS ölçümü.
- Soket izni olan host'ta editor import ve tam `production/` içeren ana projede layout denetimi. Çalışma kopyasını bu kontroller geçsin diye harici dosyalarla değiştirmedim.
- Yeni runtime envanter/craft yazıcıları `rune_store` üzerinden veya uygun `invalidate(...)` kancasıyla geçmeli; yeni kule rune/passive derlemesi UI sürümünü artırmalı. Açık `hud.refresh()` zorlanmış fixture yenilemesi için kalır; normal bildirimler zorlamaz.
- Diğer ekonomi çalışmasıyla birleşirken yalnız `game.gd` sayaç/setter kancaları korunmalı; burada ekonomi/şartname değiştirilmedi. Birleşimden sonra kabul tekrarlanmalı.

Yama: [perf_v2.diff](perf_v2.diff), `repo_base → repo`; `.godot`, `tests/artifacts`, `*.uid` ve Python cache dosyaları dışarıda. Rapor/test sonuçları görev kökünde, çalışma kayıtları `runs/` altında.
