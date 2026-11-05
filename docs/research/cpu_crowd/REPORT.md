# Büyük harita / kalabalık ordu CPU — AP1 / AP12

2026-11-05, Codex c1. CPU çalışması tamamlandı; istenen başsız testler ve gerçek sandbox geçti. Import/TCP ve GPU kabulü hostta açık.

Büyük harita, seed 3, 60 adet 3× koşunun tamamı **p95 ≤14 ms / max ≤33 ms** hedefini geçti. Yalnız her yeni haritanın ilk adımı hedef dışında bırakıldı. En kötü p95 **13,561 ms** (A_frozen_inferno W25), en kötü tek adım **24,886 ms** (A_frozen_inferno W15). 1× dahil 120 koşunun ilk adım sonrası en yüksek tepesi **31,885 ms** oldu.

İlk adım dahil ham p95 karşılaştırmasında matrisin en kötüsü **24,982 → 13,570 ms** (%45,7 azalma). Aynı A_frozen_inferno W20/3× satırı **24,982 → 12,341 ms**; W25/3× **21,968 → 13,570 ms**. İlk harita adımı dahil en yüksek sonra süresi **134,423 ms**: açılıştaki dünya hazırlığı hâlâ açık bir maliyet, aşağıdaki 14/33 ms kabulünün dışında.

**120/120 sonuç tam eşit:** 180.292 simülasyon adımı, 6.626 öldürme ve 1.654 kaçak. Her satırda tüm olay sayaçları, gerçek hasar, öldürme/kaçak, üyelik olayları, adım sayısı ve her adımın aktör/olay SHA256'sı eşleşti. Canlı tepe, statü tepe, aktif alan tepe ve ortalama da 120/120 aynı. 1× / 3× eşlerinin 60/60'ında aynı adım hash'i üretildi. Ölçüm fixture'ı `repo/tests/fixtures/crowd_cpu_outcomes.json`; tam sonuçlar `repo/tests/artifacts/cpu_crowd/{before,after,equality,population-equality}.json`.

Nerede zaman harcanıyordu: ana maliyet tüm orduyu yeniden tarayan `enemy_lanes.advance` / `clear_at` ve saf üyeliğiydi. W25/3× Donan Cehennem'de adım başına ortalama `advance` **9,285 → 3,871 ms**; karma referansta **6,214 → 2,511 ms**. W25/3× giriş/kabul üst zarfı (`_waves` eksi `_spawn`) bütün build'lerde en çok **0,00585 ms/adım**. Statü tikleri, alan teslimi, üyelik, VFX ve HUD ayrı ölçüldü; aşağıda kapsayıcı profil tablosu var.

Hedefleme: `tower.in_range` içindeki hücre mesafesi ve canlı `cell_visible` kontrolü aynen durur. `range_cells` bu savaş döngüsünde hedefleme sıcak yolu değil, menzil gösterimi içindir. W25/3× hedefleme ortalaması 0,033–0,220 ms/adım. VFX p95 en çok 2,454 ms; HUD p95 en çok 1,873 ms. Bunlar ölçülen W25/3× satırlarının değerleridir, bütün olası menü/ekran durumları için sınır iddiası değildir.

Alanlar: doğal `fire_trail` ve aşılı `fire_field` ayrı izlendi. W25/3× ateş referansında en çok 30 alan (160 oluşturma / 115 tazeleme), Donan Cehennem'de toplam en çok 6 alan (17/87 aşılı alan, 19/54 doğal iz oluşturma/tazeleme), Derin Ağaç'ta en çok 8 iz (41/248) vardı. `add_field` zaten aynı kule+tür+hücreyi tazeliyor; seçilmiş kaynaklarda kaynak kimliğini de koruyor. Farklı kaynakların ayrı alt programları korunuyor. Mevcut `test_crafting_v3_runtime.gd` bu iki durumu sınar. Alan, statü veya teslim kuralları değiştirilmedi.

Yapılan değişiklik: her adım başında rota kovaları ve saf üye listeleri bir kez kurulur. Bir hareket çağrısının bütün alt adımları/ikili aramaları boyunca diğer aktörlerin değişmeyen konumları, Float64 ilerlemeleri ve çarpışma eşiği bir kez okunur. Eski ±1,5 rota filtresi, Vector2 mesafe hesabı, epsilon, 0,06 alt adım ve dokuz ikili arama korunur. Hareket/itme sonunda aktörün kovası güncellenir; hasar, kontrol, ölüm ve kayıp üye safı aynı anda çözer. Adım bitince indeksler temizlenir. Adım dışı sorgular canlı taramayı kullanır. `game.gd` yalnız iki isteğe bağlı yaşam döngüsü çağrısı aldı; eski ölçüm şeritleri de uyumludur. Doğurma ve hasar tesliminin zamanı/sırası korunur. İlk kova adayında W20/3× p95 14,365 ms kaldığı için hareket içindeki tekrarlı liste/özellik okumaları da kaldırıldı.

Mekanik sayıları, `rules/python/` altındaki 7 dosya, iki locale, `rune_lib.gd` ve `ui/hud.gd` base ile bayt düzeyinde aynı (`scope-check.json`). Aşı modu canlı `picked_plus_hit`; kampanya rampası nötrlenmedi. Kayıt şeması değişmez, göç gerekmez. Yeni sanat ihtiyacı veya kullanıcıdan beklenen tasarım kararı yok. Commit/push yapılmadı.

Ölçüm düzeni: dört standart referans (single / area / field / mixed) + JSON'daki altı niyet build'i; W1/5/10/15/20/25, 1×/3×, büyük harita seed 3. Her satır yeni harita ve yeni kurulumdur. Referanslarda sekiz sıradan sharpshooter, rotanın son 20 karosunda ikişer karo aralıkla en yakın inşa hücrelerine konur; derece eski `army_feel_probe.gd` gibi dalga bandından gelir. Niyet tarifleri JSON'dan aynen alınır, G4/G5 dereceleri düşük dalgalarda da korunur. Keşif verisi açıktır; kuleler canlı keşif kontrolünü yapar. Kale sandbox'ta düşmez, kaçaklar sayılır. Bağımsız dalga ordu boşalınca biter; boss tekrar denemesi / sonraki harita bu ölçümün dışındadır.

Her çağrı 50 ms simülasyon ilerletir: gerçek dt = 0,05/hız. Oyun, VFX çarpma callback'leri ve HUD açıkça çağrılır; otomatik script process'leri kapalıdır. Adımlar arasındaki SceneTree silme/tween işleri, örnekleme, hash ve çizim süreye dahil değildir. Süreler kapsayıcı headless process duvar zamanıdır. Sonra koşusunda `in_range`, keşif kontrolü ve alan oluşturma/tazeleme ek sayaçları da vardır; maliyetleri sonra süresine dahildir. Bütün Godot çalışmaları ortak flock, nice10 ve sert timeout altında yapıldı. Süre sınırında tamamlanan satırlar korunup aynı kaynak sürümüyle kalanlar sürdürüldü. Bu sonuçlar GPU/FPS ölçümü değildir.

Yeni kontroller: donmuş eski şerit koduna karşı köşe/kova sınırı, hasar, hız/kontrol, ölüm, kaçak, adım ortasında gezinme değişimi, uzun ileri/geri itme ve kova güncellemesi; 900 aktörde yerel aday sayısı; 1.200 sorgu + indeks kurulumuna 250 ms sınırı. Karşılaştırıcının negatif kontrolleri 4/4: eşit veri kabul edildi, hasar/hash/bütçe bozulması reddedildi. Tam matris regresyon sınırı ilk adım sonrası p95 50 ms / max 150 ms; ürün hedefi 3× 14/33 ms ayrıca denetlenir. Yeniden çalıştırma komutu `repo/tests/README.md` AP12 bölümünde; source snapshot ve sonuç fixture'ı yamaya dahildir.

Ölçülen CPU süreleri ms: p50 / p95 / p99 / max. Son sütun, haritanın yalnız ilk adımı çıkarıldıktan sonraki p95 / max değerlerini gösterir. Tablodaki diğer sayılar ilk adımı içerir.

| Build | Dalga | Hız | Önce p50 / p95 / p99 / max | Sonra p50 / p95 / p99 / max | Sonra p95 / max (ilk hariç) |
|---|---:|---:|---|---|---:|
| single | 1 | 1× | 1.263 / 2.133 / 3.321 / 62.567 | 2.987 / 5.256 / 7.656 / 134.423 | 5.117 / 8.876 |
| single | 5 | 1× | 1.563 / 3.825 / 5.139 / 58.384 | 2.312 / 4.580 / 5.623 / 90.688 | 4.575 / 12.461 |
| single | 10 | 1× | 2.260 / 8.211 / 9.283 / 66.126 | 3.298 / 6.769 / 8.559 / 90.591 | 6.765 / 11.562 |
| single | 15 | 1× | 3.387 / 14.569 / 15.353 / 60.335 | 3.976 / 9.443 / 10.693 / 91.953 | 9.435 / 13.011 |
| single | 20 | 1× | 3.004 / 18.138 / 20.210 / 57.162 | 3.944 / 9.746 / 11.616 / 91.640 | 9.722 / 13.318 |
| single | 25 | 1× | 3.575 / 14.502 / 17.426 / 60.057 | 4.067 / 8.931 / 10.742 / 95.811 | 8.929 / 13.123 |
| single | 1 | 3× | 1.405 / 2.087 / 2.884 / 73.048 | 2.488 / 4.502 / 5.395 / 93.630 | 4.205 / 5.701 |
| single | 5 | 3× | 1.650 / 3.755 / 4.659 / 61.366 | 2.527 / 4.653 / 5.950 / 97.345 | 4.614 / 6.925 |
| single | 10 | 3× | 2.269 / 8.248 / 9.208 / 64.210 | 3.008 / 6.716 / 8.404 / 87.573 | 6.693 / 10.255 |
| single | 15 | 3× | 3.522 / 15.056 / 15.684 / 62.381 | 3.616 / 8.393 / 10.126 / 82.008 | 8.382 / 15.425 |
| single | 20 | 3× | 3.019 / 18.382 / 20.388 / 62.737 | 3.361 / 8.229 / 9.470 / 100.030 | 8.225 / 12.128 |
| single | 25 | 3× | 3.620 / 14.431 / 17.308 / 61.092 | 3.843 / 7.690 / 9.002 / 78.914 | 7.684 / 11.506 |
| area | 1 | 1× | 1.384 / 2.025 / 2.688 / 64.823 | 1.825 / 3.328 / 4.734 / 92.295 | 3.172 / 6.200 |
| area | 5 | 1× | 1.801 / 4.201 / 4.841 / 61.780 | 2.220 / 3.815 / 4.365 / 86.206 | 3.795 / 5.396 |
| area | 10 | 1× | 2.161 / 8.313 / 9.630 / 64.850 | 2.624 / 5.498 / 6.591 / 81.287 | 5.491 / 8.897 |
| area | 15 | 1× | 2.912 / 14.966 / 16.077 / 61.228 | 3.223 / 7.484 / 9.331 / 76.837 | 7.462 / 13.204 |
| area | 20 | 1× | 3.178 / 18.346 / 20.432 / 61.594 | 3.526 / 7.779 / 9.033 / 76.035 | 7.763 / 10.954 |
| area | 25 | 1× | 3.831 / 14.585 / 17.155 / 103.649 | 4.028 / 7.460 / 9.208 / 76.459 | 7.445 / 11.946 |
| area | 1 | 3× | 1.386 / 2.079 / 2.620 / 65.432 | 1.890 / 3.346 / 4.090 / 86.427 | 3.291 / 6.092 |
| area | 5 | 3× | 1.804 / 4.300 / 5.014 / 63.814 | 2.316 / 4.118 / 4.884 / 81.529 | 4.106 / 6.416 |
| area | 10 | 3× | 2.188 / 8.285 / 9.222 / 63.240 | 3.267 / 6.551 / 7.995 / 82.737 | 6.549 / 11.998 |
| area | 15 | 3× | 3.091 / 14.812 / 16.711 / 63.671 | 3.650 / 8.607 / 10.494 / 98.896 | 8.605 / 17.517 |
| area | 20 | 3× | 3.347 / 18.508 / 20.285 / 61.976 | 3.430 / 8.331 / 10.441 / 83.332 | 8.328 / 14.652 |
| area | 25 | 3× | 3.757 / 14.830 / 17.629 / 62.393 | 3.754 / 6.968 / 9.160 / 71.748 | 6.965 / 11.509 |
| field | 1 | 1× | 1.422 / 1.845 / 2.298 / 63.981 | 1.631 / 2.136 / 2.813 / 71.882 | 2.118 / 16.960 |
| field | 5 | 1× | 1.640 / 4.661 / 5.640 / 72.892 | 1.798 / 3.391 / 3.613 / 72.079 | 3.390 / 4.478 |
| field | 10 | 1× | 2.286 / 8.371 / 9.311 / 66.226 | 2.135 / 5.228 / 6.584 / 71.695 | 5.222 / 9.111 |
| field | 15 | 1× | 2.733 / 15.134 / 16.168 / 62.017 | 2.867 / 7.307 / 8.074 / 70.047 | 7.281 / 20.036 |
| field | 20 | 1× | 6.104 / 18.556 / 20.768 / 68.419 | 4.440 / 7.571 / 8.267 / 64.943 | 7.571 / 11.217 |
| field | 25 | 1× | 8.488 / 15.047 / 18.072 / 83.484 | 5.246 / 7.782 / 9.589 / 78.155 | 7.779 / 13.651 |
| field | 1 | 3× | 1.441 / 1.861 / 2.401 / 62.202 | 2.193 / 3.444 / 4.407 / 81.970 | 3.444 / 5.485 |
| field | 5 | 3× | 1.643 / 4.599 / 5.909 / 63.444 | 2.527 / 4.408 / 5.057 / 85.791 | 4.402 / 5.552 |
| field | 10 | 3× | 2.053 / 8.408 / 9.194 / 70.345 | 3.080 / 6.630 / 7.389 / 88.570 | 6.629 / 9.297 |
| field | 15 | 3× | 3.225 / 14.981 / 16.180 / 66.554 | 3.791 / 9.110 / 10.690 / 88.708 | 9.107 / 13.150 |
| field | 20 | 3× | 7.399 / 20.031 / 24.070 / 64.387 | 5.527 / 9.557 / 10.634 / 86.412 | 9.553 / 13.016 |
| field | 25 | 3× | 9.774 / 19.581 / 23.812 / 87.733 | 6.373 / 9.184 / 9.986 / 86.838 | 9.177 / 13.378 |
| mixed | 1 | 1× | 1.840 / 2.838 / 4.030 / 75.161 | 2.076 / 2.881 / 4.352 / 87.886 | 2.866 / 4.881 |
| mixed | 5 | 1× | 2.336 / 5.996 / 7.740 / 80.813 | 2.460 / 4.425 / 5.268 / 96.444 | 4.419 / 6.540 |
| mixed | 10 | 1× | 3.622 / 9.996 / 11.382 / 69.849 | 3.686 / 6.225 / 7.106 / 88.412 | 6.214 / 11.237 |
| mixed | 15 | 1× | 7.966 / 19.378 / 22.234 / 75.583 | 5.739 / 8.871 / 9.832 / 90.182 | 8.867 / 11.838 |
| mixed | 20 | 1× | 9.616 / 22.249 / 26.297 / 90.405 | 6.110 / 9.498 / 10.583 / 93.054 | 9.480 / 13.401 |
| mixed | 25 | 1× | 7.838 / 17.923 / 21.133 / 91.186 | 5.823 / 9.487 / 10.507 / 103.853 | 9.484 / 16.087 |
| mixed | 1 | 3× | 1.880 / 3.474 / 4.472 / 76.785 | 2.112 / 2.756 / 4.487 / 97.017 | 2.754 / 4.531 |
| mixed | 5 | 3× | 2.204 / 5.450 / 6.927 / 75.828 | 2.398 / 4.153 / 4.778 / 93.821 | 4.131 / 6.017 |
| mixed | 10 | 3× | 3.498 / 10.623 / 12.594 / 76.246 | 3.538 / 6.238 / 6.923 / 102.639 | 6.231 / 8.316 |
| mixed | 15 | 3× | 8.092 / 18.048 / 21.193 / 77.480 | 5.692 / 9.119 / 10.203 / 92.172 | 9.117 / 10.741 |
| mixed | 20 | 3× | 8.904 / 22.036 / 25.159 / 78.225 | 6.027 / 9.643 / 10.943 / 99.927 | 9.641 / 14.381 |
| mixed | 25 | 3× | 7.920 / 19.108 / 24.442 / 77.774 | 5.951 / 9.588 / 10.516 / 94.495 | 9.587 / 14.763 |
| A_frozen_inferno | 1 | 1× | 1.690 / 2.759 / 5.579 / 75.337 | 1.930 / 3.164 / 6.251 / 98.406 | 3.141 / 7.876 |
| A_frozen_inferno | 5 | 1× | 1.608 / 4.147 / 7.530 / 90.053 | 1.798 / 3.900 / 7.389 / 98.869 | 3.891 / 8.746 |
| A_frozen_inferno | 10 | 1× | 1.905 / 10.365 / 11.954 / 79.073 | 2.226 / 6.808 / 8.632 / 90.890 | 6.800 / 14.318 |
| A_frozen_inferno | 15 | 1× | 2.689 / 18.817 / 22.571 / 77.304 | 2.516 / 9.340 / 11.279 / 91.849 | 9.334 / 31.885 |
| A_frozen_inferno | 20 | 1× | 10.591 / 25.804 / 31.255 / 111.543 | 7.341 / 12.128 / 14.379 / 101.691 | 12.118 / 19.214 |
| A_frozen_inferno | 25 | 1× | 14.908 / 22.161 / 25.141 / 85.622 | 8.116 / 12.761 / 14.444 / 89.481 | 12.755 / 18.490 |
| A_frozen_inferno | 1 | 3× | 1.757 / 3.342 / 6.084 / 84.653 | 1.962 / 2.731 / 5.654 / 91.719 | 2.688 / 6.801 |
| A_frozen_inferno | 5 | 3× | 1.555 / 4.259 / 7.496 / 82.470 | 1.662 / 3.820 / 7.645 / 86.537 | 3.809 / 8.953 |
| A_frozen_inferno | 10 | 3× | 1.910 / 10.000 / 12.838 / 76.557 | 2.144 / 6.772 / 8.838 / 100.516 | 6.758 / 15.001 |
| A_frozen_inferno | 15 | 3× | 2.626 / 18.314 / 21.398 / 83.801 | 2.624 / 9.223 / 11.480 / 100.586 | 9.216 / 24.886 |
| A_frozen_inferno | 20 | 3× | 10.647 / 24.982 / 31.044 / 84.267 | 7.319 / 12.341 / 14.919 / 101.249 | 12.329 / 19.969 |
| A_frozen_inferno | 25 | 3× | 14.927 / 21.968 / 26.274 / 95.602 | 8.365 / 13.570 / 15.302 / 99.805 | 13.561 / 18.092 |
| B_storm_chain | 1 | 1× | 1.661 / 2.869 / 4.059 / 83.456 | 2.016 / 3.606 / 5.296 / 100.654 | 3.583 / 5.296 |
| B_storm_chain | 5 | 1× | 1.780 / 4.211 / 5.493 / 75.122 | 2.141 / 4.495 / 6.138 / 103.218 | 4.429 / 7.248 |
| B_storm_chain | 10 | 1× | 2.616 / 10.366 / 11.871 / 107.450 | 2.968 / 6.716 / 7.749 / 101.109 | 6.715 / 9.838 |
| B_storm_chain | 15 | 1× | 6.418 / 18.305 / 24.253 / 84.514 | 4.850 / 9.422 / 10.721 / 94.793 | 9.422 / 16.744 |
| B_storm_chain | 20 | 1× | 6.237 / 22.247 / 26.675 / 80.928 | 4.764 / 9.470 / 10.475 / 101.596 | 9.469 / 13.950 |
| B_storm_chain | 25 | 1× | 7.828 / 17.944 / 21.569 / 78.752 | 5.640 / 9.060 / 10.915 / 95.779 | 9.056 / 15.582 |
| B_storm_chain | 1 | 3× | 1.620 / 2.728 / 4.802 / 72.172 | 2.048 / 3.578 / 4.954 / 100.204 | 3.402 / 4.954 |
| B_storm_chain | 5 | 3× | 1.725 / 3.992 / 5.131 / 113.683 | 2.003 / 4.371 / 5.848 / 98.326 | 4.224 / 7.733 |
| B_storm_chain | 10 | 3× | 2.223 / 9.647 / 10.837 / 84.215 | 2.605 / 5.814 / 6.848 / 94.304 | 5.814 / 8.753 |
| B_storm_chain | 15 | 3× | 4.748 / 17.470 / 18.545 / 76.350 | 4.835 / 8.992 / 10.862 / 107.648 | 8.992 / 12.181 |
| B_storm_chain | 20 | 3× | 6.030 / 22.199 / 24.656 / 87.482 | 5.049 / 9.883 / 11.050 / 94.342 | 9.868 / 13.961 |
| B_storm_chain | 25 | 3× | 8.231 / 18.319 / 21.001 / 80.196 | 5.614 / 9.061 / 11.161 / 95.845 | 9.060 / 14.409 |
| C_stone_breaker | 1 | 1× | 1.763 / 3.125 / 3.618 / 78.290 | 2.132 / 3.287 / 4.911 / 94.270 | 3.028 / 6.034 |
| C_stone_breaker | 5 | 1× | 1.827 / 4.321 / 5.669 / 79.140 | 1.963 / 3.572 / 4.705 / 92.734 | 3.537 / 5.103 |
| C_stone_breaker | 10 | 1× | 2.390 / 10.181 / 11.676 / 80.974 | 2.541 / 6.407 / 7.246 / 97.080 | 6.403 / 8.199 |
| C_stone_breaker | 15 | 1× | 4.036 / 18.388 / 20.343 / 77.743 | 4.318 / 8.448 / 9.404 / 100.848 | 8.437 / 12.402 |
| C_stone_breaker | 20 | 1× | 7.966 / 22.063 / 24.181 / 82.615 | 5.595 / 9.482 / 11.003 / 115.461 | 9.481 / 15.180 |
| C_stone_breaker | 25 | 1× | 10.858 / 17.325 / 20.563 / 74.925 | 6.991 / 9.836 / 11.123 / 99.232 | 9.826 / 20.413 |
| C_stone_breaker | 1 | 3× | 1.652 / 2.663 / 3.525 / 83.805 | 2.203 / 3.637 / 5.046 / 101.012 | 3.538 / 5.398 |
| C_stone_breaker | 5 | 3× | 1.782 / 4.143 / 5.083 / 76.613 | 2.088 / 4.224 / 4.912 / 101.622 | 4.124 / 6.063 |
| C_stone_breaker | 10 | 3× | 2.225 / 9.763 / 10.771 / 78.433 | 2.519 / 6.285 / 7.143 / 99.493 | 6.277 / 9.689 |
| C_stone_breaker | 15 | 3× | 3.865 / 17.689 / 19.375 / 81.710 | 4.292 / 9.364 / 10.966 / 105.163 | 9.348 / 12.968 |
| C_stone_breaker | 20 | 3× | 7.589 / 21.701 / 23.879 / 86.036 | 5.699 / 9.567 / 10.754 / 103.063 | 9.567 / 18.651 |
| C_stone_breaker | 25 | 3× | 10.639 / 17.294 / 20.057 / 78.628 | 6.965 / 9.643 / 10.893 / 96.008 | 9.636 / 14.381 |
| D_plague | 1 | 1× | 1.686 / 2.818 / 4.100 / 75.527 | 2.152 / 3.171 / 5.073 / 96.627 | 3.139 / 5.073 |
| D_plague | 5 | 1× | 2.196 / 5.027 / 5.815 / 75.222 | 2.454 / 4.323 / 5.156 / 99.441 | 4.308 / 5.797 |
| D_plague | 10 | 1× | 4.298 / 9.856 / 11.238 / 77.808 | 4.124 / 6.776 / 7.720 / 100.014 | 6.749 / 9.592 |
| D_plague | 15 | 1× | 6.433 / 17.565 / 19.048 / 77.889 | 5.555 / 9.196 / 10.302 / 123.688 | 9.188 / 20.718 |
| D_plague | 20 | 1× | 3.051 / 21.542 / 23.686 / 76.512 | 3.646 / 9.637 / 10.770 / 102.973 | 9.632 / 14.695 |
| D_plague | 25 | 1× | 3.253 / 17.330 / 20.276 / 75.339 | 3.923 / 9.506 / 10.387 / 92.306 | 9.500 / 14.085 |
| D_plague | 1 | 3× | 1.696 / 2.685 / 3.833 / 88.535 | 2.291 / 3.639 / 5.214 / 100.452 | 3.548 / 5.214 |
| D_plague | 5 | 3× | 2.126 / 5.064 / 5.785 / 75.839 | 2.774 / 4.842 / 5.395 / 104.973 | 4.829 / 6.075 |
| D_plague | 10 | 3× | 4.642 / 9.873 / 11.836 / 76.237 | 4.044 / 7.126 / 8.041 / 106.106 | 7.102 / 8.879 |
| D_plague | 15 | 3× | 6.410 / 17.500 / 18.683 / 73.723 | 4.987 / 9.214 / 10.289 / 95.551 | 9.209 / 12.500 |
| D_plague | 20 | 3× | 2.893 / 21.693 / 23.693 / 76.852 | 3.606 / 9.617 / 10.732 / 104.856 | 9.603 / 12.550 |
| D_plague | 25 | 3× | 3.258 / 17.372 / 19.515 / 72.071 | 3.858 / 9.114 / 9.984 / 98.039 | 9.112 / 12.847 |
| E_volcanic_ground | 1 | 1× | 1.675 / 3.049 / 4.538 / 75.451 | 1.914 / 3.425 / 4.774 / 97.753 | 3.263 / 9.863 |
| E_volcanic_ground | 5 | 1× | 1.640 / 4.456 / 6.094 / 76.652 | 2.213 / 4.400 / 6.534 / 93.511 | 4.397 / 7.753 |
| E_volcanic_ground | 10 | 1× | 2.191 / 9.814 / 11.116 / 77.905 | 2.627 / 6.678 / 7.897 / 100.683 | 6.674 / 10.899 |
| E_volcanic_ground | 15 | 1× | 2.754 / 17.859 / 19.355 / 76.165 | 3.452 / 9.458 / 10.939 / 102.215 | 9.449 / 12.709 |
| E_volcanic_ground | 20 | 1× | 2.471 / 21.641 / 24.354 / 73.415 | 3.181 / 9.835 / 11.007 / 94.748 | 9.832 / 15.491 |
| E_volcanic_ground | 25 | 1× | 4.817 / 18.221 / 21.027 / 76.024 | 5.276 / 10.670 / 12.649 / 98.020 | 10.664 / 16.151 |
| E_volcanic_ground | 1 | 3× | 1.627 / 2.762 / 3.712 / 78.906 | 2.006 / 3.418 / 5.601 / 102.091 | 3.283 / 5.739 |
| E_volcanic_ground | 5 | 3× | 1.656 / 4.238 / 5.841 / 78.739 | 2.059 / 4.165 / 6.178 / 100.664 | 4.138 / 7.559 |
| E_volcanic_ground | 10 | 3× | 2.158 / 9.990 / 11.003 / 76.662 | 2.809 / 6.521 / 8.265 / 97.853 | 6.520 / 10.587 |
| E_volcanic_ground | 15 | 3× | 2.902 / 17.638 / 18.514 / 78.224 | 3.611 / 9.065 / 10.365 / 94.670 | 9.065 / 11.665 |
| E_volcanic_ground | 20 | 3× | 2.533 / 21.658 / 23.562 / 76.282 | 3.208 / 9.798 / 11.632 / 107.682 | 9.790 / 19.205 |
| E_volcanic_ground | 25 | 3× | 4.925 / 17.923 / 21.368 / 77.774 | 5.096 / 10.981 / 13.210 / 99.025 | 10.974 / 17.385 |
| F_deep_tree | 1 | 1× | 1.646 / 2.686 / 4.046 / 112.971 | 2.026 / 3.055 / 4.841 / 86.389 | 3.052 / 4.841 |
| F_deep_tree | 5 | 1× | 1.560 / 4.211 / 4.931 / 83.217 | 2.098 / 4.301 / 5.330 / 95.844 | 4.301 / 5.678 |
| F_deep_tree | 10 | 1× | 2.157 / 9.804 / 11.282 / 75.094 | 2.782 / 6.580 / 7.685 / 97.879 | 6.575 / 8.458 |
| F_deep_tree | 15 | 1× | 2.472 / 17.644 / 18.534 / 77.178 | 3.078 / 8.707 / 10.099 / 98.999 | 8.694 / 12.265 |
| F_deep_tree | 20 | 1× | 2.634 / 21.662 / 23.817 / 73.586 | 2.999 / 10.359 / 12.203 / 97.430 | 10.351 / 16.141 |
| F_deep_tree | 25 | 1× | 4.328 / 19.437 / 24.905 / 83.564 | 4.581 / 11.466 / 13.477 / 98.130 | 11.434 / 19.477 |
| F_deep_tree | 1 | 3× | 1.649 / 2.713 / 3.813 / 82.192 | 2.027 / 3.487 / 4.145 / 92.866 | 3.485 / 4.145 |
| F_deep_tree | 5 | 3× | 1.686 / 4.213 / 4.929 / 89.321 | 2.132 / 4.196 / 5.302 / 99.209 | 4.196 / 5.816 |
| F_deep_tree | 10 | 3× | 2.234 / 9.987 / 11.255 / 78.300 | 2.707 / 6.767 / 7.861 / 90.634 | 6.763 / 9.771 |
| F_deep_tree | 15 | 3× | 2.582 / 17.394 / 18.696 / 75.880 | 3.072 / 9.110 / 10.721 / 97.789 | 9.101 / 14.993 |
| F_deep_tree | 20 | 3× | 2.694 / 21.693 / 23.963 / 79.301 | 3.204 / 10.322 / 11.930 / 103.374 | 10.319 / 14.333 |
| F_deep_tree | 25 | 3× | 4.510 / 20.460 / 26.024 / 95.180 | 4.951 / 11.873 / 14.379 / 100.212 | 11.867 / 19.041 |

Profil toplamları kapsayıcıdır: alt çağrı üst çağrıda da vardır, sütunlar toplanamaz. Bir adım başına ortalama ms:

| Build (3× W25) | Şerit advance önce → sonra | Statü önce → sonra | Alan önce → sonra | Alan üyeliği sonra | VFX p95 önce → sonra | HUD p95 önce → sonra | Hedefleme in_range sonra | Canlı tepe | Alan tepe / ortalama |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| single | 4.860 → 1.987 | 0.031 → 0.040 | 0.001 → 0.001 | 0.000 | 0.139 → 0.183 | 0.956 → 1.160 | 0.194 | 96 | 0 / 0.00 |
| area | 4.657 → 1.754 | 0.028 → 0.033 | 0.001 → 0.001 | 0.000 | 2.158 → 2.454 | 0.950 → 1.005 | 0.156 | 96 | 0 / 0.00 |
| field | 6.275 → 2.338 | 0.076 → 0.082 | 0.101 → 0.104 | 0.169 | 0.777 → 0.791 | 1.668 → 1.410 | 0.193 | 96 | 30 / 5.69 |
| mixed | 6.214 → 2.511 | 0.052 → 0.061 | 0.007 → 0.007 | 0.013 | 1.569 → 1.855 | 1.559 → 1.525 | 0.220 | 96 | 4 / 0.24 |
| A_frozen_inferno | 9.285 → 3.871 | 0.123 → 0.154 | 0.155 → 0.183 | 0.312 | 1.244 → 1.409 | 1.626 → 1.873 | 0.058 | 96 | 6 / 2.01 |
| B_storm_chain | 6.190 → 2.447 | 0.070 → 0.081 | 0.001 → 0.001 | 0.000 | 1.901 → 2.211 | 1.445 → 1.447 | 0.054 | 96 | 0 / 0.00 |
| C_stone_breaker | 6.457 → 2.649 | 0.072 → 0.092 | 0.001 → 0.002 | 0.000 | 0.343 → 0.421 | 1.294 → 1.646 | 0.061 | 96 | 0 / 0.00 |
| D_plague | 5.742 → 2.297 | 0.057 → 0.072 | 0.001 → 0.002 | 0.000 | 0.473 → 0.583 | 1.314 → 1.601 | 0.055 | 96 | 0 / 0.00 |
| E_volcanic_ground | 5.804 → 2.353 | 0.067 → 0.087 | 0.083 → 0.103 | 0.192 | 1.654 → 1.997 | 1.432 → 1.809 | 0.051 | 96 | 8 / 2.72 |
| F_deep_tree | 6.420 → 2.568 | 0.118 → 0.160 | 0.079 → 0.103 | 0.173 | 0.821 → 1.158 | 1.397 → 1.783 | 0.033 | 96 | 8 / 2.42 |

Kabul sonuçları (tam loglar `repo/tests/artifacts/cpu_crowd/` içinde):

| Denetim | Gerçek sonuç |
|---|---|
| `bash tests/run.sh` | **8813/8813**, exit 0 |
| Yeni `test_crowd_cpu.gd` | **10/10**; beş zaman örneği 20,042 / 21,896 / 23,442 / 23,990 / 24,407 ms; sınır 250 ms |
| `bash tests/python/run.sh` | exit 0; **46 unittest**, **203/203** mekanik kontrol |
| Derleyici eşliği | **2185/2185** legacy, **171/171** seçilmiş, **29/29** alan |
| Üç aşı modu | her modda **491/491** eşlik; temel monotonluk 403 ekleme/mod, >%2 düşüş 0, en kötü %0 |
| Temel monotonluk | **403** ekleme, >%2 düşüş 0, en kötü %0 |
| Tam replay | **120/120** tam eşit; 60/60 hız eşi aynı hash; bütçe hatası 0; 3× 14/33 ms hedef hatası 0 |
| Gerçek sandbox | **52 sn**, 71 doğum, **62 öldürme / 0 kaçak**, sonda 6 canlı; **1649,9 gerçek hasar**, 2450,9 ham hasar; exit 0 |
| `python3 tools/verify_layout.py` | exit 0; 1 proje, 1 mechanics spec, 3 onaylı asset, hata 0 |
| `tools/import_check.sh` | **exit 1**: `_inet_open` / `TCPServer.listen` `ERR_CANT_CREATE`; betik/parse hatası yok, editör TCP sunucusu açılamıyor |
| Kaynak lint | yeni crowd tanısı 0; 1 mevcut hata: `tools/terrain_gpu_audit.gd` için ölçüme özel, eksik `tests/artifacts/perf_w/baseline_terrain.gd`; 14 uyarı |

Python paketi ayrıca test başarısını değiştirmeyen ileri monotonluk tanılarını yazdırıyor: picked 23/403 düşüş, en kötü %68,60; picked_plus_hit 5/403, %21,85; all_open 7/403, %22,28. Bunlar CPU çalışmasında değişmeyen spec/reference üzerinde alınan ayrı denge tanılarıdır; “bütün ileri senaryolar monoton” kabulü değildir. Bu görevde bu sayıları düzeltmek için denge veya Python kuralı değiştirilmedi.

Python graft testi aynı flock'u tekrar aldığı için kabul koşusunda, zaten kilit sahibi olan üst süreç altında yalnız aynı kilidin yeniden alınmasını atlayan bir PATH sarmalayıcısı kullanıldı. Bu sarmalayıcı yalnız `tests/artifacts/cpu_crowd/locked-bin/` içindedir; test/Python kaynakları değişmez ve bütün Godot çocukları üstteki ortak kilit, nice ve timeout kapsamındadır.

İlk dalga tepesinin ayrılması (`boot.json`, son kaynak sürümü): ilk `world_rt.process` **90,174 ms**; bundan sonraki ilk dalga adımı **14,528 ms**; üç düşmanın doğurulması **3,588 ms**. Soğuk ilk harita güncellemesi esas açılış maliyetidir. Büyük ordunun hedefi geçildi; ilk harita hazırlığına ait 134,423 ms ham tepe ayrıca kalıyor. Gerçek çizim CPU/GPU, görünen takılma ve beş viewport kabulü bu başsız işte çalıştırılmadı; Claude hostta import ve GPU kabulünü tekrar yapmalı.

Tekrar üretim ve inceleme: `repo/tests/README.md` AP12 komutu; `before.json`, `after.json`, `equality.json`, `population-equality.json`, `scope-check.json`, `full-godot.log`, `full-python.log`, `sandbox-smoke.json`, `boot.json`. Başlangıç/sonra kaynak hash'leri kayıtlı ve son kaynaklarla doğrulandı. Aktarım yaması `cpu_crowd.diff`; ham loglar ve `.godot` yamaya dahil değildir. Donmuş şerit kaynağı ve 120 satırlık sonuç fixture'ı yamaya dahildir. İstenen tüm CPU kapsamı incelemeye hazır; kalan host kapıları geçilmiş sayılmadı.

Yama, base dosyalarından oluşturulan bağımsız artefakt kopyasında `patch --dry-run -p1` ile doğrulandı (26 dosya, exit 0). Base ve diğer görev kopyaları değiştirilmedi.
