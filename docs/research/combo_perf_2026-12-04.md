# COMBO-PERF — C1 deney raporu (4 Aralık 2026)

**Durum: DONE — araştırma, deneyler ve teslimler tamamlandı.** Performans hedefleri sağlanmadı; bu sonuç başarı diye sunulmuyor. Bu raporda uygulama, ölçüm ve öneri ayrı tutulmuştur. Kanıt yolları `repo/` köküne göredir.

## Yöntem ve bazın geçerliliği

Godot 4.7.2, NVIDIA RTX 4060 Laptop GPU, Forward+, 1920×1080, yüksek grafik/VFX kalitesi. Ekranlı işler gamescope headless compositor içinde **gerçek GPU ile**, `--audio-driver Dummy` ve ortak `work/locks/godot.lock` altında seri çalıştırıldı. Her iş `tools/bg.sh`, somut PID ve sert zaman aşımıyla izlendi. Başsız süreler GPU/FPS sonucu değildir. Yeni araçlar proje kökünü kendi konumundan/Godot proje ayarından türetir; çıktılar `tests/artifacts/` içindedir.

İlk iki başlangıç sorunu ölçüme dahil edilmedi: eksik `XDG_RUNTIME_DIR` ve yeni kopyada import/global-class önbelleğinin bulunmaması. Import tamamlandıktan sonra baz yeniden alındı. `status_cleanbase.json` geçerli üç koşuluk durum bazıdır; eski `status_baseline.json` sonuç olarak kullanılmadı.

Verilen `worst_combo_x3.json` güncel W1 kotaları yüzünden beş düşmandan sonra büyücüde kuyruğu durduruyor. Girdi aynen `tests/fixtures/combo_perf.json` içinde korundu. Son koşuda da yalnız beş düşman doğdu; bu, sürekli yoğun kombo kabulü değildir. Aynı tarif, seed, hız, HP, süre ve giriş aralığını koruyan `combo_perf_active.json` yalnız deney için W1 büyücü/kalkanlı kotasını 2/3 yapar. Çalışan oyunun/spec dosyasının kotaları değiştirilmedi. Araçta dizi içindeki **skaler** spec yolları için atomik ve sınır kontrollü destek eklendi.

Kotaları tümden kapatan ek deney (`combo_perf_stream.json`) 1.102 canlı düşmana ulaştı: kare p50/p95/maksimum 3368,82 / 4918,82 / 5603,69 ms; hareket ortalaması 1970,920 ms/kare. 9.498 shader kapasitesi hatası, 11.253 tekrar instance tahsisi hatası ve 12 silinmiş VFX ankrajı betik hatası vardı (`diagnostic_counts.json`). Sonuç teşhis içindir; geçerli performans kabulü sayılmadı. Aynı sınırsız yükün ikinci, başsız koşusu PID 3981971 ile durduruldu; yoğun hareketin çağrı sorgularını örttüğü görüldü. Ana kıyas kontrollü 2/3 kotasıyla yapıldı.

Canlı zaman adımlı kombo koşularında hızlanma savaşın adımlarını ve yükünü de değiştirir. Bu yüzden kazanç iddiası yalnız bu koşulara dayanmaz: sorgular izole ölçüldü; sandbox eşitliği 1/60 adımda sınandı; ayrıca 1/60 adımlı **ekranlı** önce/sonra tekrar oynatımı yapıldı. Burada `--fixed-fps 60` simülasyon adımıdır; ölçülen duvar kareleri 16,7 ms'ye zorlanmaz ve sonuçlar 60 FPS kabulü değildir.

## Deneyler

Tüm süreler ms, p50 / p95. Durum satırları `cpu_sections_ms.vfx` içindir; tüm simülasyon/kamera toplamı değildir.

| Deney | Ölçüm | Karar |
|---|---|---|
| E0 — shader instance kapasitesi 262144 adayı | Yalnız durum smoke 23/23; taşan yükte kontrollü hız kıyası yapılmadı | Geri alındı. Kapasite hatası teşhisi var, hız kazancı kanıtı yok. |
| E1 — aynı skin/rozet değerini tekrar GPU'ya göndermeme | Geçerli baz medyanı 6,608 / 10,661 → tek koşu 5,553 / 9,545 | Tutuldu; E6 rozet kısmını iyileştirir. Saat, süre, renk ve örnekleme sıklığı aynı. |
| E2 — golem temaslarını tek sırayı koruyan taramayla toplama; boş tepki saatinde kimlik kümesi kurmama | 96 düşman × 80 birim, 300 örnek: 5,436 / 6,603 → 3,757 / 3,868 | Tutuldu. Tepkilerden önce temas snapshot'ı ve düşman sırası korunur. |
| E3 — nearest sıralama anahtarını her aday için dizi yerine üç skalerde tutma | Aynı mikro test: E2 kontrolü 7,905 / 8,120 → 6,199 / 6,333 (ilk baz 7,977 / 9,516) | Tutuldu. Mesafe hesabı, tercih sırası, sınır ve eid eşitlik bozması aynı. |
| E4 — durum elementi/süre/stack bilgilerini tek taramada toplama | E1 5,553 / 9,545 → 5,357 / 9,471 | Geri alındı. ~0,2 ms medyan farkı bu oturumun gürültüsüne yakın; ek kod haklı çıkmadı. |
| E5 — küçülmesi biten mini çağrı model ağacını havuzlama | Sabit ekranlı bütün aday paketi: kare ort. 51,06 → 50,92; p50 48,26 → 47,67; p95 80,52 → 81,87; maks. 274,07 → 269,64 | Geri alındı. Toplam kare kazancı güvenilir değil, p95 kötüleşti; bekleyen düğümler de arttı. |
| E6 — rozet satırının exact-value önbelleğini tek metadata okuması/toplu alan kontrolüyle güncelleme | Üç koşunun medyanı: 6,608 / 10,661 → **5,376 / 8,599** | Tutuldu. p50 −%18,6, p95 −%19,3. Tüm değerler tam karşılaştırılır, nicemleme yok. |

E5'in ilk geniş havuzu normal çağrıların gerçekten silinmesini bekleyen 15 assertion'ı bozdu (486/501). Mini opt-in sürümünde bu giderildi (588/588); buna rağmen son performans kıyası kazanmadığı için havuzun tamamı son yamadan çıkarıldı. Deney kodu/capture aracı `tests/artifacts/combo_perf/vfx_pool_candidate.gd.txt` ve `combo_summon_shot.gd.txt` içinde inceleme için arşivlidir. Son runtime'da havuz, ek düğüm ömrü veya yeni görsel bütçe yoktur.

Ekranlı kombo sırasında bulunan ayrı doğruluk hatası düzeltildi: `enemy_fx._valid` önceden serbest bırakılmış bir nesneyi `Node3D` parametresine alırken kontrolün içine girmeden hata veriyordu. Geçersiz ankraj artık güvenle atlanır. Bu koruma sabit ekranlı baz ve adayda ortak tutuldu; hız kazancı diye sayılmadı.

## Son ölçümler ve kanıt

- Durum VFX, 600 örnek × 3 koşu: baz p50 **6,400 / 6,608 / 6,676**, p95 **10,746 / 10,661 / 9,721**; son E6 p50 **5,218 / 5,435 / 5,376**, p95 **8,599 / 8,469 / 9,780**. Dosyalar: `status_cleanbase.json`, `status_e6.json` (`tests/artifacts/combo_perf/`). Tarihî Phase-C raporundaki 3,4/4,1 ms ile farklı kaynak/oturum karşılaştırması kazanç sayılmaz. Bu oturumda 2 ms ve tarihî 4,1 ms p95 hedefleri **sağlanmadı**.
- Kontrollü canlı zaman adımlı baz: kare p50/p95/maks. **38,32 / 107,51 / 452,50** ms, ort. 58,19 / tepe 140 mini. Son: **44,33 / 104,02 / 125,04** ms, ort. 66,42 / tepe 150 mini. Farklı adımlar farklı yük üretti; bu satır nedensel hızlanma iddiası değildir. Kaynaklar `perf_active_baseline.json`, `perf_kept.json`.
- Verilen orijinal girdi, son sürüm: **16,67 / 23,13 / 267,49** ms; p99 41,74 ms. Beş düşmanlık durmuş akışta dahi 33 ms maksimum hedefi **sağlanmadı**. Kaynak `perf_original_kept.json`.
- Sabit başsız aktif kombo E2+E3: minis ort. **10,259 → 9,538** ms/kare; kare p50 **17,87 → 16,90**, p95 **31,46 → 30,26**. CPU araştırmasıdır, ekranlı kabul değildir. `cpu_active_baseline.json`, `cpu_e3.json`.
- Son tutulan kodun sabit ekranlı kıyası (`perf_replay_base.json` → `perf_replay_kept.json`): p50 **48,26 → 48,60**, p95 **80,52 → 82,83**, maks. **274,07 → 255,39**, ort. **51,06 → 51,12** ms. Toplam kare süresinde güvenilir kazanç **doğrulanmadı**; 33 ms / 16,7 ms hedefleri **sağlanmadı**. Aynı karelerde düğüm sayısı ort./tepe **6194,62 / 6990** olarak aynıdır; kalite/bütçe kesilmedi. GPU ort. 7,24 → 7,02 ms; CPU tarafı baskın. Son hotspotlar: minis 19,196; scheduled 4,822; VFX 9,129 (içinde kit_anims 3,538 ve monitor 1,288); hareket 1,613 ms/kare. Bunlar iç içe bölümlerdir, üst üste toplanmamalıdır.

Tek kare teşhisi (`perf_replay_kept.json`): index 80'de 255,4 ms karenin `sim.towers` bölümü 163,415 ms, `sim.scheduled` 34,785 ms; `kit_uber_emit` bu iç içe yükün 15,194 ms'sini işaretliyor. Index 571'de 205,9 ms karenin VFX bölümü 95,938 ms, monitor 88,678 ms. Bu sıçramalar küçük hedef/temas sorgusu kazanımlarıyla çözülmedi. Index 119'da 190,4 ms duvar karesini örneklenen script bölümleri bütünüyle açıklamıyor; motor/render beklemesi ayrıca ölçülmeli. İlk kullanım shader/mesh/material maliyetleri ayrı nedensel A/B ile henüz ayrıştırılmadı.

**Oynanış eşitliği:** `equality_e3.json`, `equality_e5.json`, `equality_replay.json`, `equality_kept_replay.json` tüm sandbox JSON anahtarlarını karşılaştırır: experiment, measured_s, damage, density, enemies, events, mini_summons ve towers. Tamamı PASS; son tutulan kod da ayrı tekrar ölçüldü. Aynı sabit adımda 38 spawn, 23 ölçülen kill, 0 leak; gerçek hasar 87286,8, gerçek DPS 1678,59; 144 olay anahtarı birebir eşit. Bu, raporun sayısal hassasiyetindeki eşitliktir; bütün olası tarifler için bit düzeyinde ispat iddiası değildir. Nearest ayrıca eşit mesafe, tercih derinliği, dışlanan/ölü/kaçan hedefler ve yarıçap sınırında eski algoritmayla diferansiyel sınanır.

**Görsel kayıpsızlık:** `shots_base/` ↔ `shots_final/` dokuz aynı simülasyon karesi (1,4,11,22,60,90,120,160,179). Değişme/yenileme/bitiş, element değişimi, donma/stun ve ayrı element tick'leri kapsanır. `pixels_final.json`: 9/9 PASS; en yüksek ortalama RGB farkı **0,491363/255 < 2/255**. `status_state_equality.json`: bütün mesh/rozet shader değerleri, efekt ve durum emisyon sayıları, VFX RNG durumu birebir eşit. Zamanla/rastgele başlayan GPU/pack katmanları nedeniyle tekil piksel maksimumu sıfır değildir; ortalama fark kuralı ve tam CPU durum eşitliği ayrı doğrulandı. Tick/focus dış güncellemeleri ve cosmetics clear sonrası geri yükleme testleri eklendi. E1 ve E4 ara kanıtları `shots_e1/`, `shots_e4/`, `pixels_e1.json` içindedir.

Atılan havuz adayı da kayıpsızdı: `summon_shots/before/` ↔ `after/`, 10/10 kare; en yüksek ortalama fark **0,042960/255**; görünür poz, grup üyeliği ve emisyon/RNG kayıtları aynı. `pixels_pool.json`. Kayıpsız olmak hız kazandığı anlamına gelmediği için tutulmadı.

## Kabul ve sınırlar

- İstenen hedefli Godot komutu: **6824/6824 PASS**, `tests/artifacts/bg/cp_accept_target_final.log`.
- Tam Godot: ilk koşu eksik tarihî fixture yüzünden 4 assertion ve takım başına kurulan 180 s watchdog yüzünden 1 kontrolle durdu (36204/36209, eksik takım; PASS değil). Tarihî dört dosya asıl projeden hash kayıtlarıyla tamamlandı (`baseline_fixture_receipt.json`). Watchdog test başına 180 s olacak şekilde düzeltildi; test atlanmadı. Görsel fixture QA yeniden **396/396 PASS**. Son tam tekrar **210 dosya, 37257/37257 PASS**, `tests/artifacts/bg/cp_accept_full_final.log`; çıkış 0. Kapanışta 2347 ObjectDB nesnesi uyarısı ayrıca kaydedildi; temiz kaynak kapanışı iddia edilmiyor.
- Python/reference/compiler parity: ilk dış kilit iç yardımcı kilitle çakıştığı için koşu sonlandırıldı (143; PASS değil). İç yardımcıların kilitleri korunarak dış kilitsiz tam tekrar **PASS (çıkış 0)**: **52 unittest grubu / 602 test**, ayrıca **203/203** mekanik kontrolü; monotonluk **462 ekleme, 0 ihlal**. Derleyici paritesi: **3098/3098** genel, **219/219** seçilmiş, **31/31** alan, **650/650** Wind; picked graft modu **635 tarif, 0 hata**. Artefakt kontrolü **13/13**, 39 değer karşılaştırıldı. Günlük `tests/artifacts/bg/cp_accept_python_final.log`.
- Gerçek user_combo sandbox: **PASS**, 60 ölçülen kill, 0 leak, gerçek hasar 1608,0, gerçek DPS 30,92; `sandbox_user.json`, `accept_sandbox.log`. Import: **PASS**, `accept_import_final.log` (son tekrar, çıkış 0; 0 script/parse hatası). Yerleşim: kopyada eksik kanonik manifest/3 onaylı kaynak/skill bağlantıları ve `.gdignore` girdileri tamamlandı; 3 varlığın mevcut onaylı hash’leri değiştirilmeden doğrulandı, **0 hata PASS** (`accept_layout_final.log`, `layout_input_receipt.json`). Bunlar yeni üretim/onay değildir ve dağıtım yamasına dahil edilmeyen doğrulama girdileridir; asıl projede zaten vardır.
- Statik Godot lint: **0 hata, 48 mevcut uyarı** (ilk baz 0 hata/56 uyarı; eksik `.gdignore` girdileri tamamlanınca eski artifact kodu tarama dışına çıktı); `lint_final.json`. Kalanlar ağırlıkla vendor paketlerinin eski node yolları vb. başlıklardır; uyarılar gizlenmedi.
- Tam beş viewport UI/world `tests/rendered.sh`: **NOT TESTED**, COMMON.md bunu Claude'un host kapısı olarak bırakıyor. Yukarıdaki GPU araştırma koşuları ve eşit kare çekimleri bunun yerine geçmez.

Hiçbir mekanik/balance verisi, Python kuralı, save şeması veya onaylı görsel kaynak değişmedi; save migration yok, sanat ihtiyacı ve açık görsel tasarım kararı yok. Geciktirilmiş spawn, efekt azaltma, ömür/kapsam/sayı kesme yapılmadı. Zaman aşımına uğrayan/iptal edilen veya script hatalı koşular PASS sayılmadı. Render kapanışında kaynak/RID sızıntısı uyarıları ve vendor UID fallback uyarıları ayrıca günlüklerde durur; bunlar temiz kapanış kanıtı değildir.

Toplu makine okunur kabul kaydı: `tests/artifacts/combo_perf/acceptance.json`. Değişmediği hash ile doğrulanan 8 mekanik/stil/çağrı/shader girdisi: `unchanged_contracts.json`. Yardımcı benchmark çekimleri `cleanbase/`, `e1/`, `e4/`, `e6/` klasörlerindedir.

Yama: `diff -ruN` ile üretildi; `a/` / `b/` başlıkları zaman damgasızdır. `.godot`, `tests/artifacts`, `__pycache__`, `_build`, work/config kopyaları; mevcut asıl projeden tamamlanan değiştirilmemiş production doğrulama girdileri ve dört ilgisiz otomatik UID dosyası dışarıda bırakıldı. Yama test/süre limitini atlayarak yeşil göstermez: 180 s watchdog dosya başına taşındı, dış iş zaman aşımı ayrıca korunur. `repo_base` üzerinde yazma yapmadan `patch --dry-run -p1` ön kontrolü geçti.

Tekrarlama: `tools/bg.sh start NAME SECONDS -- bash tools/combo_perf.sh status TAG`, ardından `tools/bg.sh wait NAME MAX`; kombo için `RC_COMBO_FIXTURE=tests/fixtures/combo_perf_active.json` ile `combo TAG`, sabit ekranlı kıyas için `replay TAG`, başsız eşitlik için `fixed TAG`. `replay` artık `replay_TAG.json` / `perf_replay_TAG.json` yazar; canlı `combo` çıktısıyla etiket çakışmaz. Q/E kamera, görüntü boyutu, materyal ve UI tasarımına dokunulmadı.
