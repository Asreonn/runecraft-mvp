# RuneCraft MVP — TODO

Kullanıcının istediği her şey burada. Yeni istekler eklenir, durumlar güncellenir.
Durumlar: `[ ]` yapılacak · `[~]` sürüyor · `[x]` bitti (doğrulandı) · `[!]` sorun/karar bekliyor.
Son güncelleme: 2026-11-01

## A. Oynanış / dünya
- [x] Zaman ölçeği (1×/2×/3×, durdur) yalnızca simülasyonu etkilesin; UI, craft efekti ve kamera gerçek zamanda kalsın
- [x] Kule ilk kurulduğunda küçük kalma hatası (pop animasyonu artık gerçek zamanlı)
- [x] Menzil ve etki alanları grid hücreleri olarak gösterilsin; yalnızca hover'da ve inşa modunda görünsün (hedefleme de hücre tabanlı)
- [x] Yer alanları (ateş izi, lav birikintisi) grid hücresine otursun
- [x] Volkan, kovan, golem ve meteor hücre merkezine otursun
- [x] Dekorlar voxel grid'ine otursun (anchor/foot, 0.04 birim)
- [x] Her haritada nehir + köprü, yükselti (plato + merdiven) ve taşlık/dağlık alan olsun
- [x] Haritanın dışında boşluk görünmesin: harita çevresinde dekoratif apron (orman, nehir ve yol devamı)
- [x] Kamera: Q/E keskin 90° dönüş, WASD/oklar ile arcade pan, tekerlekle imlece doğru zoom, orta tuşla sürükleme; en uzak zoom ve kenarlarda bile harita dışı görünmesin (Codex c1)
- [x] Nehir daha doğal kıvrılsın (3–6 menderes, apron'da da kıvrılıyor) — Codex harita v3, 300/300 seed
- [x] Ağaçlar tile başına bir tane; orman derinliği: kenarda küçük, ortada orta, çekirdekte büyük ağaç — Codex harita v3
- [x] Diğer dekorlar da tile başına bir tane, tile ortasında — Codex harita v3
- [x] Yüksek zemin bonusu (+1 menzil) — kalıyor (F maddeleri "Claude'un önerisiyle", DECISIONS karar 9)
- [ ] Her şey grid sistemine uyumlu olsun (genel kural; yeni özellikler bu kurala göre)

## B. UI / UX (oyun)
- [x] Menü takılması: HUD yenilemeleri kare başına bir kez, craft masası yalnızca değişince yeniden kuruluyor, açıklama/aşı kontrolü önbellekli
- [x] Sürükle-bırak: kabul eden yuvalar parlıyor, sürüklenen rün eğilip zıplıyor, altında "ne olacak" çipi (Birleştir → G3, Kuleye yerleştir...)
- [x] Rünü kuleye götürünce gösterge: tüm kuleler hedef olarak işaretleniyor, imleç altındaki kulede gelecek rün havada önizleniyor + menzili görünüyor
- [x] 45° köşeler kalsın, köşe yuvarlaklığı azaltıldı
- [x] Üst orta bar bulanıklığı (yarım piksel) — pikselde sabitlendi
- [x] UI daha "taş" görünsün, paletle uyumlu
- [x] Tuğla değil taş: her yerde aynı doku olmasın → v4: terrain kaya paletinden fasetli taş bloklar, yosun, rün taşlı köşeler, koyu okunur iç yüzey
- [x] Python ile UI üretimi bırakıldı: UI yalnızca Penpot'ta, oyuna Penpot export'u gidiyor (`production/ui_design/pull_penpot_exports.sh`)
- [x] Üst orta: büyük "W1/W2" sayacı + yanında kalan birim sayısı (captures/v13)
- [x] Dalga bitince altında sadece "Remaining 12s" + "Start now"
- [x] Sol üst panel kalktı; barlar çıplak
- [x] Durdur / 1× / 2× / 3× çıplak taş butonlar
- [x] "Build tower" Shop sekmesinde
- [x] Sağ panel sekmeli: Craft (masa + envanter), Shop (kule + rünler), Menu
- [x] Menu sekmesi oyunu durdurur: Resume, Settings (hasar sayıları, tam ekran, kenar kaydırma, kamera hızı), Save, Load, Quit
- [x] Oyun İngilizce; dil altyapısı hazır (`scripts/locale/{en,tr}.json`, Codex c1 70.738/70.738 test)
- [ ] Daha fazla güzel gösterge, UX iyileştirmeleri, akıcılık ve animasyonlar (sürekli)

## C. Penpot (HD UI tasarımı)
- [~] Tüm UI Penpot'ta HD olarak tasarlansın ve orada iyileştirilsin (sayfa "HUD v3 · Stone", token seti `runecraft-stone`)
  - [x] Kit v4 (Penpot board'ları `rcui / *`): panel, kart, sekmeler, 4 buton türü × durumlar, coin, yuvalar, bar, çip, 16 ikon, 65 rün ikonu (13×G1–G5), craft çemberi
  - [x] Ekran: HUD · Craft
  - [x] Ekran: HUD · Shop (+ tooltip örneği)
  - [x] Ekran: HUD · Menu (duraklatılmış, ayarlar açık)
- [x] Animasyonlar Penpot'ta: sekme/Resume prototip geçişleri (dissolve 160 ms) + "Motion spec" board'u (craft, dalga banner'ı, sekme, buton); Godot süreleri buna göre
- [x] VFX Penpot'ta: glow, spark, ring, burst, puff, shard, rün glifleri → oyunda vuruş parlaması, zemin halkası, UI kıvılcımları ve craft ışığı bunları kullanıyor
- [x] Penpot tasarımı Godot HUD'unda: 124 Penpot export'u (2×) → `assets/ui/`, 9-slice StyleBox (`ui/tex_box.gd`), Cinzel başlık fontu

## D. Teslim
- [x] Repo public yapıldı; AI incelemesi için `docs/PROJECT_OVERVIEW.md`, `design/` (mekanik doküman, referans uygulama + testler, raporlar, GDD) eklendi
- [x] Codex ile temizlik: 21 script temizlendi, 3 kullanılmayan dosya silindi; 142 kullanılmayan dosya release dışı (harita 40 tohumda birebir, oyun/kayıt sonuçları aynı)
- [x] GitHub'a temiz, private yükleme: https://github.com/Asreonn/runecraft-mvp (release kopyası `production/tileset/release/runecraft-mvp/`)

## E. Revizyon görevi (2026-10-31, "Hata Düzeltme, Mekanik Revizyon ve Dokümantasyon Senkronizasyonu")
Bu bölümdeki kararlar önceki belgelerin önüne geçer.
- [x] 1. Kamera: 90° zorunlu değil. **Karar (kullanıcı, F maddeleri "Claude'un önerisiyle"): 45° varsayılan**; 30° ve zoom'a bağlı Settings'te seçenek olarak kalıyor
- [x] 2. Mana rünü kalıyor: overkill manaya dönmez, öldürücü vuruş sifonu sayılır, Mana düğümü başına gelir tavanı (2,5–11/sn, fazlası %25), tek kristal, HUD gerçek gelir hızı + kule kartında mana/sn. 8 dalga ölçümü (yolun başında): toplam mana G1 +%10, G3 +%30, G5 +%51; sınırsız döngü yok (`reports/mana_economy.md`). Değerler geçici
- [x] 3. Shop çarpansal: rün ×1,15/alım (tavan ×3, dalga başına soğuma ½), kule 4×1,25^n, satış = min(ödenen, yeniden kurma)×½. Canlı fiyat, gerçek tahsilat, save/load ile korunur (testlerle). Oranlar geçici
- [x] 4.1 socket_output(): dolu envanterde artık işlem reddedilir, rün kaybolmaz (test)
- [x] 4.2 Tüm rün hareketleri işlemsel (`scripts/rune_store.gd`): iptal, ana rün değiştirme, bekleyen geri alma, sökme, teslim, combine, satış — kayıp/çoğalma yok (1448/1448 kontrol)
- [x] 4.3 Summon temizliği: rün değişimi/çıkarma/satışta tüm summon'lar kalkar; havadaki lav/meteor eski rünü uygulamaz (test)
- [x] 4.4 Save v2 (v1 de okunur): her şey + fiyat durumu + geri sayım korunur; kayıt yalnızca dalga aralarında; bozuk/yanlış sürüm/eksik dosya hiçbir şeyi değiştirmez; eski haritada kule en yakın uygun hücreye taşınır (test)
- [x] 5. Okunabilirlik (ilk tur): Rune inspector (sağ tık / Inspect: tüm ağaç, yetenek→donor→katkı, kilitli ◇, taşınmayan ✗), kulede en çok 4 donor + "+N", slotlarda "+N" rozeti, tooltip'te rün sayısı/derinlik
- [x] 6. Eşdeğerlik (Codex c2): derleyici 188/188 aynı; savaş farkları sınıflandırıldı (grid vs sürekli yarıçap vb.); bulunan 3 hata düzeltildi (B1 itilen düşman konumu, B2 ilk ateş izi — Godot; B3 öldürücü vuruş sifonu — Python). Rapor: `docs/PARITY_REPORT.md`
- [x] 7. Işık/Fog, Golem savunması, Zehir/iyileşme gelecek kapsamı olarak belgelendi (DECISIONS, RUNE_MECHANICS, PROJECT_OVERVIEW); kod korunuyor
- [x] 8. Roguelike sistemler gelecek kapsamı olarak belgelendi; hiçbiri iptal değil
- [~] 9. UI/teknik: game.gd'den rune_store/economy/save_system ayrıldı; paneller kenarlara sabitli ve 9-slice; partiküller pause/hıza uyuyor; fiyatlar canlı. Kalan: hud.gd hâlâ büyük, geniş/dar oran ekran görüntüsüyle kontrol ediliyor
- [x] 10. Dokümanlar: yeni `design/DECISIONS.md` (öncelikli), README baştan yazıldı, PROJECT_OVERVIEW, RUNE_MECHANICS (Mana, ekonomi, gelecek), raporlar yeniden üretildi, GDD'lere durum notu; yüksek zemin bonusu "onay bekliyor"; .vox kaynaklarının repoda olmadığı açık
- [x] 11. Testler: Godot invariant 1448/1448 (main'de 703/1134), Python 130/130, eşdeğerlik raporu + yeniden çalıştırma, ekonomi ölçümü, 21:9 / 4:3 / kamera ekran görüntüleri
- [x] 12. Nihai rapor (sohbette) — repo commit 94a1c1a

## F. Craft UI, Rune Inspector ve UX/QA revizyonu (2026-10-31)
Kullanıcı ara notları: "rün gösterimi AI slop olmuş — ortada bir rün, etrafında dallanan alt rünler", "14 runes depth 3 gibi alt başlıkları kaldır, bu bir oyun", "stonish'i koru, craft'taki runik dekor gibi", "grade'i loot oyunu gibi arka plan rengiyle göster", "rün ikonlarını çizmek yerine render'ını PNG al, güzel post efektlerle", "F'teki her şey senin önerinle olsun".
- [x] Craft sekmesi sırası: Crafting → Rün yapısı → Envanter (24 yuva her çözünürlükte tamamen görünür, doluluk çubuğu)
- [x] Yuva arkasındaki daireler kaldırıldı: G3+ rün ikonlarındaki gri hale (Penpot `svg-circle`), taban yuvasının arkasındaki vfx_glow ve yuvaların içinden geçen halkalar. Büyük büyü çemberi ve craft animasyonu korundu
- [x] Yeni kare taş yuvalar (Penpot `slot5_*`): normal / hover / selected / drop / invalid / output / pending / locked + kare drop ışığı (yuvarlak glow yok)
- [x] Grade = loot ışığı: yuvanın arka planı grade renginde (G1 gri, G2 yeşil, G3 mavi, G4 mor, G5 altın, ışıltılı); alttaki noktalar kaldırıldı
- [x] Rün ikonları artık oyundaki 3D voxel rün modellerinin render'ı (`tools/render_rune_icons.gd`: izometrik, anahtar+dolgu+rim ışık, bloom, koyu dış hat, 3× süper örnekleme)
- [x] Kilitli yetenekler craft masasında mühürlü yuva + "G4" olarak görünüyor; kilitliye bırakma kırmızı "olmaz" durumu
- [x] Craft butonu: mana ikonu + ücret, durum satırı (taban yok / aşı yok / mana yetmiyor / hazır)
- [x] Rün yapısı (orta): radyal taş ağacı — ortada ana rün, runik halka üstünde yetenek soketleri, oyulmuş kanallardan dallanan donor'lar, akan rün ışığı; tık = seç, hover = önizle; altında taş levha (açıklama). Bekleyen donor "pending" olarak görünür, etkisi craft'tan önce gösterilmez. "Geri al" / "Aşıyı sök" eylemleri levhada
- [x] Floating Inspector: ekran ortası taş panel, tam ağaç (iç içe tüm aşılar), sağda seçili düğümün levhası + yol (Fire G4 › Fire Hit › …). Meta alt başlıklar ("14 runes · depth 3") kaldırıldı
- [x] Inspector durum yönetimi: rün değişince takip eder, rün çıkarılınca / kule satılınca / tüketilince / load'da kapanır, yerinde düzenlemede yenilenir; Esc, ✕, dışarı tık kapatır; dışarı tık alttaki sekmeye geçmez; açıkken dünya ve kısayollar (B vb.) kilitli, Space/1/2/3 serbest; oyun duraklamaz (bilinçli seçim)
- [x] Tooltip: kısa loot tarzı (isim grade renginde, kimlik, aşı taşıyan yetenekler ≤4, kilitliler, "sağ tık: ayrıntı"), taş levha, ekran içinde kalır, yuvayı örtmez, Inspector açıkken çıkmaz
- [x] Kule kartı: uzun isim kırpılır, DPS ve mana/sn ayrı satır, 3 eşit buton; taşma yok (test)
- [x] Yerelleştirme: tüm HUD/Inspector/mesaj metinleri `scripts/locale/{en,tr}.json` "ui" bölümünde (105 anahtar); Settings → Language (yeniden başlatınca); `--lang tr`; TR'de taşma testleri geçiyor
- [x] UI etkileşim testleri (`tests/ui/run_ui.gd`, gerçek render + sentetik fare): 66 kontrol × 1280×720, 1366×768, 1920×1080, 2560×1080, 1440×1080, TR 1280×720, TR 1440×1080
- [x] Penpot: Kit v5 (taş yuvalar, düğüm soketleri, kanallar, glif halkası, levha, grade ışıkları, ikonlar), v5 kompozisyonlar (A satırlar / B dal haritası / floating / gömülü / tooltip+kart — kullanıcı geri bildirimiyle "superseded"), v6 radyal taş ağacı kompozisyonu; hızlı export: kit board tek PNG → `production/ui_design/pull_penpot_sheets.sh`
- [x] Eşdeğerlik yeniden çalıştırma (c2): 5065a12 → N1–N3 üç motorda geçti; d2d3af1 → istifleme/sahiplik probları eşit, R1/R2 düzeldi, yeni R3 (ölüm bütçesi) bulundu → düzeltildi; 20e959d → R3 üç motorda eşit (167,2632), 136/136 Python, 1242/1242 harness, 231/231 izolasyon
- [x] Ekonomi + istifleme ölçümü (c1, 108 tam koşu): bkz. `docs/ECONOMY_STACKING.md`
- [x] İstifleme kararı (kullanıcı onayı: "F senin önerinle"): yanma/zehir/kanama kule başına ayrı; yavaşlatma/ıslak/zırh/kamaşma/ışık/işaret düğüm başına tek (en güçlü kazanır) — iki motorda + testler
- [x] Muhasebe hataları: zehir bulaşması, donmuş ölüm kırıkları, kristal aşıları artık sahibine yazılıyor (öldürene değil) — iki motorda + testler
- [x] `vfx.gd` serbest bırakılmış hedef yakalayan geri çağrılar (108 koşunun 70'inde hata) düzeltildi
- [x] ~~Açık karar: çok sayıda Mana donor'u tek yeteneğe (1→64) süper-doğrusal gelir~~ → G bölümündeki Rune Mechanics v2 genişlik kuralıyla çözüldü (64 donor = tek donorun 8,5 katı; v1'de 261 kat). Kule başına Mana tavanı gerekmedi
- [x] hud.gd bölündü (2026-11-01): 1105 → 470 satır; hud_status / hud_pages / hud_tower_card / hud_tooltip / hud_craft_page / hud_widgets (bkz. H bölümü)

## Codex işleri
| İş | Hesap | Durum |
|---|---|---|
| Kamera rig (`codex-mvp/camera_rig`) | c1 | [x] 167.638/167.638 kontrol, entegre |
| Harita üreticisi v2 (`codex-mvp/map_gen_v2`) | c2 | [x] 300/300 seed, entegre |
| Rün metinleri yerelleştirme TR/EN (`codex-mvp/rune_lib_i18n`) | c1 | [x] 70.738/70.738 test, entegre |
| Harita v3: doğal nehir, tile başına ağaç, orman derinliği (`codex-mvp/map_gen_v3`) | c1 | [x] 300/300 seed, ort. 45 ms, entegre |
| Kod temizliği (`codex-mvp/cleanup_code`) | c2 (c1 limit) | [x] 0 parse hatası, uyarı 37→33, entegre |
| Dosya manifesti + repo README (`codex-mvp/cleanup_files`) | c2 | [x] 298 tut / 142 at |
| Invariant testleri (`codex-mvp/invariant_tests`) | c1 | [x] main: 703/1134 → düzeltmelerle 1448/1448 |
| Godot ↔ Python eşdeğerlik (`codex-mvp/parity`) | c2 | [x] rapor + 3 hata düzeltildi |
| Eşdeğerlik yeniden çalıştırma (commit 94a1c1a) | c2 | [x] B1/B2/B3 düzeldi (doğrulandı); yeni N1–N3 (gelir tavanı anahtarı) bulundu → iki motorda düzeltildi, Python testleri eklendi |
| Eşdeğerlik yeniden çalıştırma (commit 5065a12) | c2 | [x] N1–N3 Python/grid/replay'de geçti; 1242/1242 kontrol, yeni regresyon yok |
| Ekonomi + istifleme ölçümü (`codex-mvp/econ_stacking`) | c1 | [x] 108 koşu, 3 seed; 2 muhasebe hatası + genişlik riski bulundu |
| Eşdeğerlik d2d3af1 + 20e959d (istifleme, sahiplik, R1–R3) | c2 | [x] R3 bulundu ve düzeltildi; üç motor eşit |
| Büyük dünya üreticisi (`codex-mvp/world_v1`) | c2 | [x] 300/300 seed, ort. 128 ms, entegre |
| Sis görselleştirici ilk sürüm (`codex-mvp/fog_v1`) | c1 | [x] çalıştı; kullanıcı geri bildirimiyle Claude tarafından yeniden yazıldı (düz minimal sis) |
| Rune Mechanics v2 eşdeğerlik + Godot ölçümü (`codex-mvp/mechanics_v2`) | c2 | [x] 226 yapılandırma/motor; v2 kaynaklı hata yok; eski C1 hatası bulundu → düzeltildi |

## G. Rune Mechanics v2 + Large World & Cubic Fog v1 (2026-11-01)
Kullanıcı ara notları (sis): "daha az küpten, ağaçlardaki gibi az detaylı küpler", "kenarda gittikçe küçülen küpler, transparan hissi", sonra "sis düz, opak, minimal olsun; yalnızca sınırdaki sis kıpır kıpır hareketli olsun", "sınırdaki tile'lar kendileri hareket etsin", "açık mavi kötü; renk vereceksen tüm sise tile tile, hafif geçişli ver ki düz hissettirmesin". Ayrıca: "C2, DeepSeek ve GLM'leri kullanmayı unutma".
- [x] A. Derinlik ×0,72 / genişlik ×0,75^sıra (etki ailesi başına, tabansız), ana rün tam, yardımcı durumlar en-güçlü, etkinleşme ≠ güç — Python + Godot, testler (136/136, 1475/1475, 403 eklemede 0 düşüş)
- [x] A. max_generation=2'nin derin aşılarda neyi engellediği ölçüldü (derinlik 3+ sekmeler hiç çalışmıyordu); yeni kural: derinlik başına bir kuşak, sert tavan 8, bütçe bitince yayılım durur, önce yüzey sonra derinlik
- [x] A. Eski/yeni ölçüm 1/2/4/8/16/32/64 donor ve 1–8 derinlik (`runes/reports/mechanics_v2_measure.md`)
- [x] A. Godot ↔ Python eşdeğerlik (c2, snapshot ebacc10): derleyici 142/142 aynı; savaş grid 55/110 / replay 78/110 değişmedi, v2 kaynaklı hata yok; c2'nin bulduğu eski C1 hatası (kararsız sıralama, ıslaklık yanmayı söndürüyordu) düzeltildi + test
- [x] B. 64×64 deterministik dünya (c2 üreticisi, 300/300 seed): kale kenarda, uzun rota, nehir+köprü, plato, dağ, orman, yan bölgeler; klasik 22×14 harita `--world classic`
- [x] C. Düşman girişleri: rota önceden hesaplı, giriş yalnızca dalga numarasına bağlı (24→96 karo), keşif girişi değiştirmez, sisteki düşman mantıkta yürür / çizilmez, keşfedilmiş girişte yarıktan yükselir
- [x] D. Görünürlük katmanı (keşfedilmemiş / keşfedilmiş, "görünür" ayrılmış) ayrı; sis: düz opak minimal levha, tile tile yumuşak renk tonları, yalnızca sınır hareketli (kenar tile'ları 2×2 blok olarak inip kalkar + kabarcık küpler), keşif çözülme animasyonu; chunk + MultiMesh
- [x] D. Sızma yok: keşfedilmemiş hücrenin arazisi / yolu / dekoru / içerik noktası çizilmiyor (test). Kullanıcı isteği: hareketli sınır sisinin altında yalnızca zemin tile'ı çiziliyor (boşluk görünmesin), dekor hiç
- [x] E. Keşif ruhu: sağ tık (seçim/inşa yokken), suyun ve platonun üstünden uçar, kalıcı keşif; kamera keşif açmaz (test); ışık rünü için `sight_radius` kancası
- [x] F. Gelecek içerik noktaları: merchant / chest / event, kararlı kimlik `poi_<seed>_<n>`, save'de `world.content` alanı (boş)
- [x] G. Ekran: 1280×720, 1920×1080, 2560×1440, 3840×2160, 1080×1080, 1440×1080, 2560×1080, 1080×1920, 720×1280 — dünya testi 41/41 her birinde; UI testi büyük dünyada geçiyor
- [x] H. Save v3 (keşif + ruh + içerik), v1/v2 save'ler klasik haritada açılır, bozuk keşif verisi reddedilir
- [x] H. Performans eski ↔ yeni dünya (`tools/perf_probe.gd`, `docs/WORLD_FOG.md`): başlangıçta 25–27 fps (klasik 5,6), çizim çağrısı 4645 → 993; tamamen keşfedilmiş en kötü durum klasikle aynı düzeyde
- [!] Karar bekliyor: kuleler yalnızca keşfedilmiş hücreleri hedefliyor (benim seçimim; kısıtlama, bonus değil)
- [!] Not: DeepSeek (ds) ve GLM (opencode/OpenRouter) bu oturumda çalışmadı — OpenRouter kredisi bitti, opencode ücretsiz kotası doldu. İşler Codex c1/c2'ye verildi

## H. Ücretsiz modellerle kod incelemesi + refactor (2026-11-01)
Kullanıcı: "şu ana kadar yapılanın geliştirilmesi gereken, daha iyi backend, code simplify, refactor araştırmalarını beleş AI'lara yaptır, sen uygula".
- [x] 4 ücretsiz model salt-okunur kopyada inceledi (DeepSeek v4.1 flash free, Nemotron 3 Ultra free, MiMo v2.6 flash free, OpenRouter free) — `codex-mvp/review_v1/repo/review_*.md`
- [x] Gerçek hata bulundu ve düzeltildi: sağ tık keşif ruhunu hiç göndermiyordu (HUD tıklamayı yutuyordu); artık gerçek girişten test ediliyor
- [x] game.gd 1323 → 1061 (geliştirici modları `scripts/dev/session_modes.gd`), hud.gd 1105 → 470 (6 parça dosya)
- [x] Save: atomik yazma, yarı-geçerli kayıtların reddi, yüklemede rün kaybı yok (+18 test)
- [x] Duraklatma sahipliği (menü açıkken hız tuşları oyunu arkada başlatmıyor), tek inşa kuralı, buildable tek yerden
- [x] Performans: savaş sıcak yolu ayırmasız, mana işareti taraması gerektiğinde, HUD kare başına iş azaldı, arazi tek tampon yükleme — ekonomi ölçümü birebir aynı
- [x] Yanlış öneriler reddedildi (gerekçeli): `docs/CODE_REVIEW_2026-11-01.md`
- [ ] Ertelenenler: rün hareketi sayacıyla HUD yenileme, inşa denetleyicisi, ortak grid/koordinat modülü, chunk düğüm yeniden kullanımı

## I. Kasma, rün görünürlüğü, sabit çapraz kamera, her aşı mümkün (2026-11-01)
Kullanıcı: "oyun çok kasıyor, rünler kule üstünde gözükmüyor, zoom-based bir tercih değil, fix olacak: açı ve çaprazdan bakış, Q/E ile smooth şekilde diğer köşeden bakışa geçeceğiz, tam ekrandaki axisten bakılmayacak; summons can't be grafted diyor, çok güçlü olmayacak şekilde her şey imkanlı olsun".
- [x] Kasma: modeller voksel yüzü başına çiziliyordu (çim karosu 11.600 üçgen). Greedy re-mesh, renk değişmeden: 1,74 M → 117 k üçgen. iGPU'da klasik harita 5,6 → 54 fps, büyük dünya 23 → 60 fps, tam keşifli 5,8 → 51 fps (`docs/PERF.md`, `tools/optimize_meshes.gd`; orijinaller `production/mesh_originals/`)
- [x] Rün kuleye bırakılınca görünmez kalıyordu (sürükleme önizlemesi gizleyip geri açmıyordu). Düzeltildi; gerçek sürükle-bırak UI testi eklendi, düzeltme olmadan başarısız oluyor
- [x] Kamera sabit: 45° eğim, çapraz bakış (asla eksen boyunca değil), Q/E 0,5 sn yumuşak köşe dönüşü; açı ayarı ve `--cam` kaldırıldı (karar 2)
- [x] Her aşı mümkün (karar 16): çağırma vericileri mini çağrı (yarı ömür, yarı hasar, düğüm başına tek, bekleme süreli); taşıyıcıya uymayan aileler taşıyıcı dışı (×0,5, 2 sn'de bir). Python + Godot, derleyici eşitliği 714/714, Python 158/158, Godot 1570/1570
- [ ] Oyuncu denemesi: mini çağrıların hissi ve güç oranı (ölçüm: ana rünün %7–21'i)

## J. Sis geçişi, daha fazla FPS, açık renk kuleler (2026-11-01)
Kullanıcı: "border fog tile'ın bir sonraki tile'ları farklı olsun, gene fog ardında görsel geçiş; FPS için görsel kaliteden kaçmadan daha fazla şey araştır; turretleri daha açık renkli yap".
- [x] Sis: sınırın arkasında iki geçiş halkası (2×2 bloklar %45 hareket, tam karo %18), hareket ve parlaklık kademeli sönüyor (`docs/world/fog_rings.gif`)
- [x] FPS araştırması: özellik başına maliyet ölçüldü (`tools/perf_ablation.gd`, `docs/PERF.md`). Gölgeler, MSAA ve glow görüntü için korundu
- [x] Modeller tek yüzey + köşe rengi: çizim çağrıları büyük dünyada 808 → 346, klasik haritada 3589 → 1287; kare 15–16 → 13–14 ms (iGPU), görüntü aynı
- [x] Ekran rengi katmanı artık her karede mipmap üretmiyor
- [x] `./run.sh`: oyunu RTX 4060'ta açar (iGPU'da 13–14 ms, NVIDIA'da 2 ms)
- [x] Kuleler açık taş rengi (renkler %42 açık taşa), onaylı model değişmedi

## K. 2K/4K keskinlik + slot köşesi (2026-11-01)
Kullanıcı: "arayüzü SVG tarzı yapabiliyor muyuz, 2K/4K olsa da sorun olmasın, piksel fln" → öneri onaylandı; "rünlerin sağ alt köşesinde bir sorun mu var".
- [x] Ölçüm: 4K'da panel, buton ve yazılar zaten 1:1 keskin (Penpot @2x, 1920×1080 tabanlı ölçek); SVG'ye geçmek gerekmedi (`docs/ui/res4k/`)
- [x] Rün ikonları 112 → 256 px yeniden render edildi (görünüm aynı), ekranda mipmap ile küçültülüyor (`skin.gd` CanvasTexture); ikon aracı oyunun yükleyicisini kullanıyor (tek yüzey modeller)
- [x] Slot çerçevelerinin sağ alt köşesindeki büyük çentik (Penpot'ta rastgele "taş çentiği") diğer köşelerle eşitlendi: 8 `rcui / slot5_*` board Penpot'ta düzeltildi, yeniden dışa aktarıldı (`docs/ui/slot_corner_fix_4k.jpg`)
- [ ] Bekleyen vericinin "+1" rozeti sağ alt köşede çerçeveye taşıyor (sağ üstteki sayı rozetiyle aynı stil) — kullanıcıya soruldu

## L. Kule seçenekleri dünyada, FPS sınırı ve göstergesi (2026-11-01)
Kullanıcı: "kulelere tıklayınca detaylar/seçenekler çıkmıyor; seçenekler o turret'in etrafında game world'da bir UI ile çıksın; oyun hâlâ kasıyor hissettiriyor; FPS kapatma seçeneği ekle, max FPS belirleyelim, FPS'i göster".
- [x] Neden: tıklama yere düşürülüp hücreye çevriliyordu; çapraz 45° kamerada kulenin gövdesi/rünü 1–2 hücre arkadaki zeminin üstünde çiziliyor, tıklama boş hücreye gidip seçimi kaldırıyordu. Artık kule ekrandaki görüntüsünden seçiliyor (`game.tower_at_screen` / `tower_under`; üzerine gelme ve rün bırakma da aynı yoldan)
- [x] Seçilen kulenin üstünde dünyaya bağlı menü: rün adı + İncele / Rünü çıkar / Sat (+iade), Penpot butonları, kameranın her hareketini izliyor (`ui/tower_ring.gd`); sol alttaki kart duruyor
- [x] Menü → Ayarlar: FPS sınırı (VSync, 30, 60, 120, 144, 240, sınırsız) ve "FPS'i göster" (FPS + kare süresi, sol üst)
- [x] UI testi 74/74 (gerçek tıklama ile rüne tıklayıp seçim, menünün kulenin yanında açılması, boş zemine tıklayınca kapanması, dünyadaki Sat butonu)

## M. Ortalanmış yazılar, dünya menüsü tasarımı, oynanış araştırması (2026-11-01)
Kullanıcı: "castle fell gibi yazılar sağ panel yokmuş gibi tam ortada olsun; sol alt paneldeki tuşlar kaldırılabilir; in-world UI daha iyi olabilir, ikonlar çok kötü, Penpot kullan; sonra balance ve rune crafting sorunu: buz parçası sekmesine içinde buz olan elektrik verdim, donmuş ölüm etrafı dondursun istedim ama donuk ölmek çok zor, düşmanlar yan yana değil; önce düşman yoğunluğu artmalı, sonra rün mekanikleri incelenmeli; oyunu headless çalıştırıp bir ajana (Codex) oynat, sınırsız düşman, kale ölmesin, sınırsız kombo, ekonomi yok; yoğunluk, can, mekanik, stat araştırması yapsın, kombo düşünüp test etsin".
- [x] Başlık yazısı ve bildirim tam ekran ortasında (sağ panel hesaba katılmadan)
- [x] Sol alt kartın butonları kaldırıldı (eylemler kulenin yanındaki dünya menüsünde); kart rün yuvası + bilgi olarak kaldı
- [x] Dünya menüsü Penpot'ta yeniden tasarlandı: "Kit v6 · world tower actions" — sekizgen taş madalyon (4 durum), yeni ikonlar (büyüteç+küp, soketten yükselen küp, mana taşı+geri dönüş oku), ad levhası
- [x] Deneme alanı: `tools/sandbox.gd` + `tools/sandbox.sh` + `docs/SANDBOX.md` — gerçek oyun headless, sonsuz düşman, ölümsüz kale, sınırsız tarif, spec üstüne yazma, olay sayaçları (donma, donmuş ölüm, parça, sekme, durumlar, itme, mini çağrı), yoğunluk ölçümü
- [x] Kullanıcının kombosu deneme alanında: 52 sn'de 32 soğuk, 0 donma, 0 parça, 0 sekme — sorun ölçüldü
- [x] Codex (c2) oynanış araştırması: `docs/research/sandbox_research/REPORT.md` — 1300+ deney, 49 kombo (32 evet / 14 kısmen / 3 hayır), 14 yeni mekanik adayı (M01–M14), öncelik listesi; kilit deney Claude tarafından ana kopyada birebir yeniden üretildi
- [x] Kullanıcı sorusu: rapor her kombo için "mekanik destekliyor mu / gereken mekanik" sütunlarını ve yeni mekanik kataloğunu içeriyor
- [ ] Araştırma sonuçlarına göre yoğunluk / can / mekanik değişiklikleri — kullanıcı onayıyla

## N. Araştırma sonrası kararlar ve oyuncu gözüyle kombo turu (2026-11-02)
Kullanıcı: araştırmanın önerilerine yanıt + "Codex bir oyuncu gibi davransın; rünleri ve ne yaptıklarını bilsin, olabildiğince farklı kombolar düşünsün (tek rün, iki kule birlikte, derin ya da sığ); her biri için çalışıyor mu, performansı nasıl, mekanik eksik mi, onu yapmak için ne gerekir; önce düşman sayısı değişikliğini uygula, yeni sayılarla yapsın".
- [x] **Yoğunluk (W01) uygulandı:** dalga başına düşman sayısı / tür karışımı / can aynı; düşmanlar tek türden paketlerle gelir — dalga 1–3: 3'lü (0,22 sn içte, 2,55 sn periyot), 4–6: 4'lü (0,20 / 3,4), 7–10: 6'lı (0,18 / 5,1), 11+: 8'li (0,15 / 6,8); desen 3 normal + 1 hızlı + 1 iri paket; boss en sonda tek. Veri: `data/rune_mechanics_v1.json` "waves". Test: `tests/test_waves.gd` (40 kontrol)
- [x] Deneme alanında gerçek dalga modu (`"enemies": {"mode": "waves", "from": N}`)
- [x] Codex oyuncu gözüyle kombo turu (yeni dalgalarla): `docs/research/player_combos/PLAYER_REPORT.md` — 50 kombo, 34 taban çizgisi, maliyet defteri, oyun sonu (15–25) denemeleri
  - Kullanıcı eki: ilginç mekanik birikimlerini denesin; oyun sonuna doğru (dalga 15–25+) güç fantezisi kurulabiliyor mu baksın; her kombonun maliyetini (mana / taş) kaydetsin, güç ve maliyet dengeli mi incelesin
- [x] Deneme alanı maliyetleri raporluyor (`cost_mana`, `tower_stones`; `--describe` sonunda COST satırı)
- [x] **M01 olay sıraları** — kullanıcı: "güzel". Kullanıcı notu: bir etkinin başka bir etkiyi beslediği durumlarda sıra ona göre olmalı. Örnek: yanan hedefte elektrik sekmesi etkili çalışıyor; o durumda yanma hasarının sekmeden sonra gelmesine gerek yok. Kural: besleyen durum (yanma, ıslaklık, soğuk) onu kullanan etkiden (sekme, donma) önce işlenir; öldürücü vuruşta da sayılır. Sıra, aile başına veriyle seçilir; her durum körlemesine hasarın önüne alınmaz
- [x] **Aşının ne zaman tetiklendiği anlaşılır olsun** (kullanıcı: "bir rünü başka rüne aşıladım; o rünün özelliği tam olarak ne zaman tetiklenecek, bunu algılamakta zorlandım"): craft tablosu / inceleyici / ipucunda her yuvanın tetik anı tek, net cümleyle (örn. "her isabette", "düşman donduğu an", "yanma her tiklediğinde", "donmuş düşman öldüğünde"); oyunda aşı tetiklendiğinde küçük görsel işaret. M03 (doğuş aşısını ilk temasta uygulamak) bu başlık altında
- [x] **M08 mini çağrı kendi aşılarını taşısın** — kullanıcı: "evet"
- [~] **M09 alan giriş/çıkış olayları — onaylandı** (kullanıcı, 2026-11-02): gelecekteki rün yetenekleri için mekanik altyapı + testler (Godot + Python). Mevcut Ateş/Buz vb. alanların davranışı buna zorla bağlanmaz; yeni rün veya UI yok. → §V
- [x] ~~**M02 her donmuş ölüm zinciri sürdürsün**~~ — **kesin iptal** (kullanıcı, 2026-11-02): her donmuş ölüm yeni kök olay başlatmaz; zincirler tarifin yapısı ve olay bütçesiyle sınırlı. Tekrar sorulmayacak (DECISIONS 19)
- [ ] **Buz sayıları T01 — bekliyor** (kullanıcı, 2026-11-02): ölçek sonrası eşik zaten 4, M01 yeni bitti. Eski T01 sayıları uygulanmayacak; önce mevcut buz kombolarının gerçek tetiklenme oranları ve donma süreleri ölçülecek (§V)
- [x] ~~**Zehir G5 tavanı 5 → 3 (T02)**~~ — **kapandı, reddedildi**: G5 Zehir azami birikimi 5 kalır (DECISIONS 19)
- [ ] Diğer adaylar (sonraki aşama): M06 dost çağrılara saldırı / hasar olayları (Golem savunma yuvası, Işık kamaşması bugün hiç tetiklenmiyor), M10 durum başına yayılma politikası, M11 dost hedefe kaynak aktarımı, M12 güç deposu, M13 iyileşme olayı, M14 görüş / keşif etkisi
- [ ] Yapma (araştırma): toplu can artışı, sekme menzili artışı, mini çağrıyı zayıflatma
- [ ] **Saldırı hızı etkeni** (kullanıcı fikri): bugün her kule 1,5 sn'de bir vuruyor; saldırı hızı tavanlara, eşiklere ve aşı tetiklerine daha hızlı ulaştırır. Kule çeşitliliğinin bir statı olarak tartışılıyor
- [ ] **Kule çeşitliliği** (kullanıcı fikirleri, tartışılıyor):
  1. Balatro'daki farklı kartlar gibi bulunabilen kuleler: farklı statlar, pasif ve aktif özellikler. Örnek: "füzyon kulesi" rünü güçlendirir, "saldırı hızı kulesi" daha hızlı vurur (yığınlar için)
  2. Destek taşı (support gem) tarzı kuleler
  3. Her kuleye rünler gibi bireysel stat yükseltmesi; ayrı envanter / craft sistemi (kullanıcı emin değil)
- [x] Deneme alanı gerçek can kaybını ayrıca raporluyor (`real_dps`; ajanın bulduğu ölçüm eksiği: DPS boşa giden hasarı da sayıyordu)
- [ ] **Ekonomi / güç eğrisi uyumsuzluğu** (oyuncu turu): oyun sonu güç fantezisi kurulabiliyor (#50: üç G5 Kovan, dalga 25'i 0 kaçakla bitirdi) ama 10.632 mana + 15 taş; ekonomi ölçümünde dalga 7 sonunda toplam ~1.371 mana kazanılıyor ve dükkân zammıyla gerçek alışveriş ~2 katı. Geç oyun gelirini ölçmek (ekonomi ölçümü 8. dalgada kaybediyor) ve maliyet / gelir eğrisini birlikte ayarlamak gerekiyor
- [ ] **Değerli ama ucuz kalabilecekler** (izle): #39 ateş + üç küçük elektrik kardeş (1.580 mana; dalga 8'de 65 öldürme / 0 kaçan, düz ateş 16/16); #25 zehirli meteor
- [ ] **Boşa para giden kombolar**: donmuş ölüm hiç oluşmazsa buz parçası alt ağacı tamamen boşa gidiyor (#17: 446 mana, sıfır etki) → M01 + Buz sayıları + "tetik anı anlaşılır olsun" maddesi
- [ ] **Görünürlük** (oyuncu turu): hedefsiz uçan parça, aşının hangi olayda tetiklendiği, taşıyıcı dışı 2 sn sınırı, zincirin yolu, maliyet ekranında dükkân zammı ve beklenen tetik koşulu

## O. Kule sistemi, sonsuz döngü, ekonomi tartışması (2026-11-02)
Kullanıcı: "gerçek sonsuz döngüyü craft sistemimize nasıl ekleyebiliriz, eklemeli miyiz; Balatro'daki gibi kule türü seçeriz, içinden rastgele bir kule gelir (gözcü, füzyon…), nadirliğine göre statları belli aralıklarda zar atılmış olur; kulelere pasif yetenek yuvası ekleyelim (saldırı hızı bir süre sürerse 2 katına çıkar, kule öldürdükçe rünün hasar çarpanı kalıcı artar…) ya da kule koleksiyonu yapıp her şeyi sabitleriz, pasifler tier'e göre rastgele; destek kulesi ileride. Maliyet sorunu için Mana rünü ekledik, testlerde kullanılmadı; çok hasar veren rüne bir Mana rünü takınca mana artışı 1,5–2 kat (Plants vs Zombies gibi). Bulduğu diğer sorunları da TODO'ya ekle; önce kule işine karar verelim; donma süresini çok artırabiliriz ya da saldırı hızı gelince daha iyi olabilir; daha fazla mekanik etkileşim / cila gerekir mi, rün sayısını artırmak ve sonsuzluk hakkında düşüncen".
- [ ] **Kule sistemi** (karar bekliyor): kule türü seçilir → o türden rastgele kule gelir; nadirliğe göre stat aralıkları (zar); pasif yetenek yuvaları (nadirliğe göre sayı); türler sabit kimlikli (Gözcü, Füzyon, Hızlı…); destek kulesi sonraki aşama
- [ ] **Saldırı hızı** kule statı olarak (rün değil); donma süresi bununla birlikte ayarlanır (bugün donma 1,2 sn < atış aralığı 1,5 sn)
- [x] ~~**Sonsuz döngü**~~ — kaldırıldı (§P) ve M02 kesin iptal (§N)
- [ ] **Ekonomi Mana rünüyle yeniden ölçülecek**: oyuncu turu Mana rününü kullanmadı. Gelir 1,5–2 kat (ya da daha fazla) Mana rünü yatırımıyla — Plants vs Zombies ayçiçeği mantığı. Ölçülecek: 0 / 1 / 2 / 3 Mana rünüyle dalga başına gelir, geç oyun kurulumlarının (≈10.000 mana) hangi dalgada alınabildiği; ekonomi ölçümü dalga 8'de kaybediyor, daha güçlü sabit savunmayla dalga 25'e kadar
- [ ] Oyuncu turunun diğer bulguları:
  - DPS ile öldürme ayrışabiliyor: kontrol rünleri DPS'i düşürüp öldürmeyi artırabiliyor; arayüzde DPS tek başına yanıltıcı olabilir
  - "Su donmayı hızlandırır" beklentisi: su donma yuvasında donmadan SONRA geliyor (#16), oyuncu ıslaklığın donmayı kolaylaştırmasını bekliyor (M01 olay sıralarıyla ilgili)
  - Tooltip'teki "donmuşken öldürülürse" şartı oyunda görünmüyor (donma var, donmuş ölüm yok)
  - Parça sayacı ≠ isabet: hedefsiz uçan parçalar oyuncuya gösterilmeli
  - Elektrik aşırı yüküne buz: soğuk uygulaması var ama aynı hedefte birikmediği için donma 0 (#27)
  - Su + ateş: ıslaklık yanmayı kısaltıyor mu, net etkisi görünmüyor (#22) — sönme sayacı / görseli yok
  - Zincirin sonuna pahalı rün koymak orta halkalara yatırım kadar verimli değil (derinlik ×0,72)
  - Mana rünü: işaret / sifon geliri, kristal taşı ve geri ödeme süresi deneme alanı raporunda yok → sandbox'a gelir sayaçları eklenecek
  - Kovan / çağırma: brood, rupture, slam ve özel yetenek atfı ayrı sayılmıyor → sayaçlar
  - Dükkân fiyatı (1,15^k, en çok ×3) maliyet ekranında görünmüyor; COST nominal taban

## P. Sonsuz döngü ve kule sınıfları — ikinci tur tartışma (2026-11-02)
Kullanıcı: "sonsuzlukla ilgili kök olay sıkıntısı var; sonsuz olursa mekaniği derinleştirmeye gerek kalmaz, bozuk olmaz mı? Kule türlerini beğenmedim; daha iyi sınıflar yapabiliriz, rünlerimizi düşünerek: buz kullanacaksan garanti kullanacağın kule, ya da çağrıları güçlendiren bir sınıf (çağırma rününü o kuleye sabitlemeye gerek yok). Genel oynanışı akıcı kılmak için tüm dengeyi büyütebiliriz: düşman sayısı artar, varsayılan kule saldırı hızı artar, rün birikim gereksinimleri artar, böylece göz doyuruculuğu artar. Uygulamaya geçmeden tekrar tartışalım".
- [x] **Sonsuz döngü: kaldırıldı** (kullanıcı: "sonsuz döngü muhabbetini direk kaldıralım, hiç denemeyelim"). Zincir yazıldığı derinlik kadar sürer. Kitlesel yok oluş saldırı hızı ve ölçekle gelecek, bu zaten mümkün. M02 de kapandı
- [x] Rün arketipli sınıflar (Ayaz, Ocak, İletken…) reddedildi: "İletken'i ateşte asla kullanamam". Bunlar sınıf değil, **pasif rün / eser** olacak (aşağıda)
- [ ] **"Hızlı ve kalabalık" ölçek** (kullanıcı: büyük ölçek deneme alanında test edilerek uygulanacak): düşman sayısı ×1,5–2 (düşman başına can azalır), saldırı hızı ×2 (vuruş başı hasar ×0,5, DPS aynı), eşikler süre bazında aynı kalacak şekilde ×2, sık tetiklenen aşı taşıyıcısının katsayısı ×0,5. Önce deneme alanında, performansla birlikte ölçülecek
- [ ] **Pasif rünler** (kullanıcı: "tick hızı artırma, sekme +1 güzel pasifler; bunlar sınıf değil, pasif rün olsun"): kulenin pasif yuvasına takılan, komboya derinlik katan değiştiriciler (Path of Exile destek taşları gibi). Mekanik ailesine bağlı, her rünle çalışır; ilgili aile yoksa etkisiz olduğunu arayüz söyler
- [ ] **Kule sınıfları yeniden** (kullanıcı: "Path of Exile 2'deki sınıflar gibi genel düşün; savaşçı oynasan da büyücü becerisi kullanabiliyorsun; her kule türü her rünle uyumlu olmalı"): sınıf rünün NE yaptığını değil kulenin NASIL attığını belirler (hedef sayısı, hız, menzil, isabet şekli)

## Q. Uygulama planı: büyük ölçek, kule sınıfları, pasif rünler (2026-11-02, kullanıcı onayı: "güzel, isimler daha iyi olabilir; hepsini TODO'ya ekle, Codex / GLM / DeepSeek kullanarak uygulamaya başla")
Tasarım belgesi: `docs/TOWERS_AND_PASSIVES.md`. Ajanlar: Codex c2 (sınıflar + pasif rünler), Codex c1 ya da ücretsiz modeller (büyük ölçek deneyleri); DeepSeek / GLM ücretsiz kotası 2026-11-02'de dolu.
- [x] **Q1 Büyük ölçek ("hızlı ve kalabalık")** — araştırma bitti (`docs/research/scale_v1/REPORT.md`, 1984 dalga deneyi). Aday "compensated40": saldırı ×2, vuruş ×0,40, düşman ×1,5, can ×0,67; eşikler ×1,5 (buz için 4 öneriyorum, 5'te kullanıcının kombosu yine çalışmıyor); yanma / zehir / kan DPS telafisi. Denge ortalamada yakın (öldürme oranı farkı 3,8 puan), kurulum başına değil. FPS (Claude ölçümü, geç oyun stres testi): iGPU 65 → 45 fps, NVIDIA 260 → 287 fps. Kullanıcı kombosu, dalga 8, 3 kule: eski 0 donmuş ölüm → aday + buz eşiği 4: 30 donmuş ölüm, 81 parça, 88 sekme. **UYGULANDI** (kullanıcı: "önerileni uygula; iGPU'da 45 fps şimdilik evet"): `data/rune_mechanics_v1.json` scale + eşikler (buz 4) + DoT telafisi; DECISIONS 17. Testler 2563/2563, Python 158/158, monoton 403/0, arayüz 83/83, dünya 45/45. Yedek: `mvp_backups/rune_mechanics_v1.pre_scale.json`
  - Önceki tanım: spec "scale" bölümü (saldırı hızı, vuruş başı hasar, düşman sayısı, düşman canı) + deneme alanında eski / yeni ölçek karşılaştırması ve FPS; ardından onaylanan sayılar oyuna
- [x] **Q2 Kule sınıfları** (Codex c2 uyguladı, Claude birleştirdi ve gerçek ekranda test etti) (her sınıf her rünle çalışır; sınıf kulenin nasıl attığını belirler):
  - Keskin Nişancı (tek hedef, hızlı, uzun menzil)
  - Yaylım (aynı anda 3 hedef, her biri ×0,5)
  - Mancınık (yavaş, ağır + küçük sıçrama alanı)
  - Nova (kısa menzil, çevresindeki herkese birden)
  - Odak (sürekli ışın, hasarı zamanla artar)
  - Tuzakçı (rünü yola tuzak olarak koyar)
- [x] **Q3 Kule nadirliği (Balatro)**: sınıf seçilir; nadirlik gri → altın; statlar (hız / menzil / güç) nadirliğe göre aralıkta zarla; nadirliğe göre 0–2 pasif yuvası
- [x] **Q4 Pasif rünler** (destek taşı gibi, mekanik ailesine bağlı; uymadığı kulede "etkisiz"). Kullanıcı: 5 kademe (rünler gibi), birleştirerek ya da paket nadirliğine göre; değerler kademeye göre SABİT (deterministik, rastgele aralık yok); görseli şimdilik yok, yalnızca envanterde normal rünlerden ayırt edilebilsin; kulenin dünya menüsünde pasif rün yuvaları:
  - Çürüme Hızı (DoT tik hızı)
  - Zincir Ustası (+1 sekme / delme)
  - Kalıcı Etki (kontrol süresi / gücü)
  - Kırılma Noktası (eşiğe bir vuruş önce)
  - Genişleme (alan +%, +1 parça)
  - Ruh Bağı (çağrı ömrü)
  - Yankı (her N. atışta aşılar iki kez)
  - Kan Yemini (öldürdükçe kalıcı hasar, sınırlı)
  - İvme (sürekli ateşte saldırı hızı ×2'ye kadar)
  - Hasat (öldürme başına mana)
- [ ] **Q5 Kaynaklar**: kule ve pasif rün; sandık, tüccar ve dalga ödülü; büyük dünyanın POI'lerine bağlanacak
- [ ] **Q6 Arayüz**: kule kartı / dünya menüsünde sınıf, nadirlik ve pasif yuvaları (Penpot)
- [ ] **Q7 Ekonomi yeniden ölçümü** — Codex luna ölçtü (`docs/research/economy_v1/REPORT.md`): dalga 25'e kadar Mana'sız 9.694 mana; 1 / 2 / 3 Mana yatırımıyla 29.488 / 44.295 / 60.077 (3–6 kat). Mana G5 dalga 5–8'de kendini ödüyor ve uzun oyunda fiilen zorunlu; 10.000 mana Mana'sız hiç, Mana ile dalga 11–14'te aşılıyor. Öneri (oyunda henüz doğrulanmadı): regen 3 → 1,5/sn, sifon %60–100 → %25–45, işaret %20–30 → %8–16, Mana gelir tavanı yarıya, G5 kristali +2 → +1 taş, dalga temizleme +15, G1 rün 40 / 60 → 50 / 75, aşı ücreti 20×1,3^(N−2) → 40×1,25^(N−2), pasif paketi 40 → 80, kule fiyat artışı 1,25 → 1,15 (en çok 3×), dükkân artışı 1,15^k / 3× → 1,08^k / 2×. Kullanıcı kararı bekleniyor (kullanıcının hedefi: Mana yatırımı geliri 1,5–2 kat). Önceki tanım:: Mana rünü yatırımıyla (0–3), yeni ölçek ve sınıflarla
- [ ] Destek kulesi: sonraki aşama
- [x] İsimler (gpt-6-luna önerileri, `docs/NAMES_PROPOSALS_gpt6luna.md`):
  - Sınıflar: Uzakgöz, Yaylım, Kuşatma, Dalga, Kavur, Kapan
  - Pasifler: Sızı, Sekme, Mühür, Çatlak, Yayılma, Dirim, Yankı, Kan Yemini, Hararet, Ruh Hasadı
  - Birleştirmede uygulanacak; tanımlayıcılar değişmiyor
- [ ] Ajanlar çalışıyor:
  - Codex c2 (gpt-6.1-sol, karmaşık iş): kule sınıfları + nadirlik + pasif rünler, `docs/research/towers_v1/`
  - Codex c1 (gpt-6.1-sol): büyük ölçek araştırması + FPS, `docs/research/scale_v1/`
- [x] Kullanıcı tercihi: basit / araştırma işleri gpt-6-luna, karmaşık işler gpt-6.1-sol
- [x] Kule sınıfları + nadirlik + pasif rünler oyunda (`docs/research/towers_v1/REPORT.md`; 28 dosya; testler 2563/2563, arayüz 83/83 beş boyutta, dünya 45/45). Claude: isimleri uyguladı, pasif bırakıldıktan sonra açık ipucunun eski içeriği göstermesi hatasını düzeltti (`ui/slot.gd`). Yedek: `mvp_backups/pre_towers_v1/`
- [x] **Kule sınıfı ikonları — yapıldı** (kullanıcı, 2026-11-02): altı sınıfa Penpot'ta ayırt edilebilir ikonlar (saldırı karakterini anlatır, kule modeline benzemek zorunda değil), taş/rün UI'ya uyumlu, küçükte okunur, düzenlenebilir; mevcut Penpot akışıyla oyuna → §V
- [ ] Geçici fiyatlar (Codex): pasif paketi 40 mana; birleştirme 4 / 8 / 12 / 16 mana — ekonomi ölçümünde gözden geçirilecek

## R. Ekonomi kararları (kullanıcı, 2026-11-02)
İlke: **Mana yatırımı güçlü bir stratejik tercih olmalı, oyunun sonuna ulaşmak için zorunlu bir vergi olmamalı.** Oyuncu Mana'sız da güçlü kurulum yapabilmeli; Mana kullanan erken savaş gücünden vazgeçip ileride daha çok kombinasyon kurabilmeli. Ekonominin görevi oyun sonu güç fantezisini engellemek değil, oraya ulaşmak için ilginç kararlar aldırmak.
- Hedefler: Mana'sız oyuncuya göre gelir çarpanı 1 Mana yatırımı ×1,7, 2 yatırım ×2,1, 3 yatırım ×2,5. Mana'sız oyuncu 25. dalgaya kadar kabaca 12.000–15.000 brüt mana (ilk deneme hedefi)
- Kararlar:
  - pasif gelir 3 → 1,5: revize (geliri azalt, ama savaş dışı bekleme de çözülmeli)
  - Mana sifonu ve işareti düşsün: onay (ölçümle ayarlanacak)
  - G5 kristali +2 → +1 taş: onay
  - dalga temizleme +15: revize (dalgayla artan ödül)
  - G1 fiyatı 40 → 50: beklesin
  - pasif paketi 40 → 80: test
  - aşı ücreti 40 × 1,25^(N−2): revize (ilk aşılar pahalanmasın)
  - kule fiyatı ×1,15, en çok ×3: onay
  - dükkân ×1,08, en çok ×2: onay
- Değişecek iki mekanik:
  1. **Mana işareti ekonomisi**: işaret kalır. Üretilen mana işaretli düşmana gerçekten verilen hasarla ve toplam gelir bütçesiyle sınırlı. Bir işaret etrafında 8 güçlü kule 8 kat mana getirmez. Çok sayıda Mana aşısı aynı hasarı tekrar tekrar gelire çevirmez. Getiri azalarak artar
  2. **Pasif gelir ve tempo**: 25. dalgaya kadar Mana'sız gelirin ~%87'si zaman geçmesinden geliyor. Pasif gelir biraz azalsın, öldürme ve dalga tamamlama ödülleri artsın. Dalga arasında sınırsız bekleyerek mana toplanmasın; erken dalga başlatmak ekonomik olarak cezalandırılmasın
- Ölçüm sorunu: 25 dalgalık test gerçek oyuncunun 25. dalgaya ulaştığını kanıtlamıyor (ücretsiz 6 G5 kule, baştan Mana, ölümsüz kale; Mana'sız düzenin taş geliri 22. dalgada duruyor = öldüremiyor). Gerçek test: 80 başlangıç manası, her şey satın alınır, kale hasar alır; 5 / 10 / 15 / 20 / 25. dalgalarda kurulum gücü ölçülür; Mana geri ödemesi satın alınabildiği dalgadan hesaplanır
- Öncelik sırası:
  - [x] **R1** Mana sifonu, işareti, kristal taşı ve çoklu Mana yatırımının azalan getirisi
  - [x] **R2** Mana'sız oyuncunun ekonomik ilerleyişi (pasif gelir ↓, öldürme / dalga ödülü ↑, bekleme sınırı)
  - [x] **R3** Rün, pasif, aşı ve dükkân fiyatları ayrı ayrı test
  - [x] **R4** Gerçek satın alma akışıyla, kale ölebilir, 25 dalgalık koşular (satın alma botu)

- [!] Ekonomi v2 ölçümü: mekanikler ve satın alma botu uygulandı; ×1,7/×2,1/×2,5 hedeflerinin tamamı tutmadı. Ayrıntı görev klasöründeki REPORT.md ve U bölümünde; sayılar geçicidir.

## S. Proje klasörünü tek oyun projesine dönüştürme (kullanıcı, 2026-11-02)
Kullanıcı: "Diğer Codex project-TD klasörünü refactor yapsın; her şey çok dağılmış, çok fazla eski gereksiz resim var, dokümanlar, testler ve MVP'ler dağınık. Artık MVP değil, oyunun ana projesi; project-TD klasörü direkt Godot projesinin klasörü olacak, altında asset üretim alanları, test klasörleri, dokümanlar, TODO dokümanları vs. Arşivleri falan da kaldır."
- [x] Kullanıcı (2026-11-02): "tüm klasörü baştan kur; kurallar / referanslar konuştuklarımıza göre, güzel bir AGENTS / CLAUDE; ekonomi işini durdur; bu işler yeni bir klasörde yapılsın; sonra şu anki dosyalar yeni klasöre geçirilsin, eskisi silinip yenisi onun yerine yazılsın; Codex'e yaptır". Ekonomi ajanı (economy_v2) ve plan ajanı durduruldu (ekonomi kısmi sonuçları `docs/research/economy_v2/`)
- [x] **S1 Yeni klasör** (Codex c1, gpt-6.1-sol): `/home/asreonn/uwu/Scripts/games/godot/project-TD.new/` — kök = oyunun Godot projesi; tests/, tools/, rules/ (Python referansı tek spec'i okur), docs/, production/, work/; yeni AGENTS.md + CLAUDE.md; release git geçmişi yeni köke; `_build/sync_latest.sh` son değişiklikleri taşır
- [ ] ~~S1 Plan~~ (Codex c1, yalnızca okuma): envanter, hedef yapı, taşıma haritası, silme listesi (boyutlarıyla), değişecek yol referansları, yeni sahiplik kuralları önerisi, çalıştırılmamış uygulama betiği — `docs/research/restructure_v1/`
- [x] **S2 Kullanıcı onayı**: silme listesi (arşivler dahil) ve yeni kurallar (AGENTS.md / CLAUDE.md "Claude yalnızca production/tileset" kuralı değişecek)
- [x] **S3 Uygulama**: yeni klasör kuruldu, son eşitleme yapıldı, testler geçti, eski klasör silindi ve yenisi `project-TD` oldu (2026-11-02). Release aynası artık yok: kök, GitHub reposunun çalışma ağacı

## T. Üst-sol göstergeler (kullanıcı, 2026-11-02)
Kullanıcı: "sol üstteki barlar: can barı bir bar evet ama diğer ikisi bar değil, stok sayacı, maksları yok, progress bar olmamalı; kale canını in-game UI'da kalenin tepesine mi koysak".
- [x] Mana ve taş artık sayaç rozeti (ikon + sayı + küçük bilgi: mana için +x/sn, taş için sıradaki kulenin fiyatı)
- [x] Kale canı kalenin üstünde dünyaya bağlı çubuk (`ui/castle_bar.gd`); sol üstte küçük kale sayacı kaldı (kale ekran dışındayken; %30 altında kırmızı). Testler 2563/2563, arayüz 83/83

- [x] Kullanıcı (2. tur): "kule parası sol üstte olmasın, kale canını sol üstten kaldır (kalenin üstünde zaten), kalan iki rozet sabit boyutta olsun: mana 7 basamak (9 999 999), mana taşı 6 basamak (999 999)". Kale sayacı ve gri kule fiyatı kaldırıldı. Mana ve taş rozetleri en büyük değere göre sabit genişlikte (sayı büyüdükçe kaymıyor). Değerler bu tavanda kırpılıyor. Mana'nın +x/sn yazısı kaldı. Kullanılmayan `stone_next_tower` metni silindi. Ayrıca combat ↔ minis RefCounted döngüsü (kapanışta sızıntı, suite HARNESS_ERROR) weakref ile giderildi. Testler 2563/2563, arayüz 83/83 (1920x1080 tr, 1280x720 en, 1080x1920 en). Görüntü: `docs/ui/counters_v2/top_left_zoom.png`


## T. Tek ana proje — yeni klasörde yeniden kurulum (2026-11-02)
Kullanıcı bu yeni klasörde tam uygulamayı onayladı; eski klasör salt okunur.
- [x] Oyun kökte; üretim `production/`, tek mekanik şartnamesi `data/`, Python referansı `rules/python/`.
- [x] Ortak AGENTS / CLAUDE kuralları, yol haritası, idempotent `_build/sync_latest.sh`, git geçmişi (commit yok).
- [x] Eski oyun kopyaları, arşivler, v13 öncesi arazi dışa aktarımları ve referanssız eski görseller yeni ağaca alınmadı.
- [x] Yeni kökte doğrulama (Claude, değişimden önce): Godot 2563/2563; Python 158/158, monotonluk 403/0, derleyici eşleşmesi 2174/2174; deneme alanı tamam; editör içe aktarma hatasız; GPU arayüz 83/83 ve dünya 48/48 — 1920x1080, 1280x720, 1440x1080, 2560x1080, 1080x1920. Değişimden sonra suite yine 2563/2563
- [x] Claude: son eşitleme (`sync_latest.sh --full`), git geçmişi köke kuruldu (`finalize_metadata.py`, commit yok), kabul testleri, klasör değişimi, eski klasör silindi, bellek yolları güncellendi. Durdurulan ekonomi işinin birleşmemiş kodu yama olarak saklandı: `docs/research/economy_v2/partial/`

## U. Kullanıcı yokken TODO'lara devam (2026-11-02)
Kullanıcı: "PC başından kalktım; bunlar bitince hiç durmadan TODO'ları uygulamaya devam et, paralel Codex'ler falan".
- [x] **Ekonomi v2 (R1–R4)** — Codex c1 (gpt-6.1-sol), rapor `docs/research/economy_v2/REPORT.md`, ana projeye birleştirildi: Mana işareti/sifon bütçesi ve azalan getiri, G5 kristal +1 taş, pasif gelir ↓ / öldürme ve dalga ödülü ↑, bekleme sınırı, kule ×1,15 (en çok ×3) ve dükkân ×1,08 (en çok ×2), satın alma botu (80 başlangıç manası, kale ölebilir, Mana'sız ve 1/2/3 Mana stratejileri, dalga 5/10/15/20/25). Önceki yarım işten devam
  - [x] R1: gerçek hasar, en güçlü tek dönüşüm, eşit güçte sahiplik/yük paylaşımı, sınırlı düğüm ve ortak bütçe; Godot/Python paritesi.
  - [x] R2: pasif 1,5/sn, öldürme 8, dalga 40+5n; kesirli erken çağrı telafisi ve sayaç sınırı.
  - [x] R4: gerçek satın alma botu; hybrid 0/1/2/3 yatırımla seed 3/17/42 üzerinde 12 koşu, her biri 25 dalga / 20 HP. Kayıp yolu ayrı koşuda 2. dalgada doğrulandı.
  - [x] R3: onaylı kule ×1,15/tavan ×3, dükkân ×1,08/tavan ×2; pasif40/80, G1=50 ve aşı ücretleri ayrı denendi. G1=40, paket40, ilk aşı20 korundu.
  - [x] Türkçe REPORT.md, economy_v2.diff ve TEST_RESULTS.txt görev kökünde; Godot 2660/2660, Python178/178, monotonluk403/0 düşüş, parite2174/2174.
  - [!] Çarpan hedeflerinin tümü sağlanmadı: 1/2/3 yatırım ortalaması yaklaşık ×1,64/×1,89/×2,05. Azalan getiri var; özellikle üçüncü yatırım düşük, denge sayıları geçici.
  - [!] Host: GPU rendered kabulü atlandı; editör import soket kısıtı; verilen görev kopyasında production/work/_build bulunmadığı için layout kabulü açık.
- [x] **Mekanik v3** — Codex c2 (gpt-6.1-sol), rapor `docs/research/mechanics_v3/REPORT.md`, ana projeye birleştirildi: M01 veriyle seçilen olay fazları (besleyen durum önce, öldürücü vuruşta da), aşı tetik anı cümleleri (EN/TR; craft tablosu, inceleyici, ipucu) + oyunda aşı tetiklenince küçük işaret, M03 doğuş yükü ilk temasta, M08 mini çağrı kendi aşılarını taşır. Sayı dengesi değişmiyor
- [~] **Performans v2** — Codex c2 (gpt-6.1-sol), `work/perf_v2/`: §H ertelenenleri — HUD yalnız durum değişince yenilensin (değişim sayaçları), dünya chunk düğümleri havuzdan yeniden kullanılsın, ölçümle kanıtlanan diğer kare başı israflar; oyun ve görüntü aynı kalır (deneme alanı çıktıları birebir)
- [x] Mekanik v3 birleştirildi (Claude): suite 2608/2608, Python 182/182 + 10/10, monotonluk 403/0, derleyici eşleşmesi 2185/2185, GPU arayüz 83/83 ve dünya 48/48 (5 çözünürlük). Tetik cümleleri ipucunda ve craft açıklamasında görünüyor (`tests/artifacts/ui-1920x1080/02_tooltip.png`)
- [x] Ekonomi v2 birleştirildi (Claude): mekanik v3 ile çakışan Mana dönüşümü elle birleştirildi — öldürücü vuruşun tepkisi (ör. donma yuvasındaki sifon, C31) yalnız başka dönüştürücünün almadığı HP'yi bir kez çevirir (Godot + Python, DECISIONS). Suite 2705/2705, Python 202/202, monotonluk 403/0, derleyici eşleşmesi 2185/2185. Rapor ve koşular: `docs/research/economy_v2/final/`. Birleşik sürümde bot yeniden koşuldu (seed 3): Mana'sız 13.961 brüt, 1/2/3 yatırım ×1,81 / ×2,00 / ×2,15, hepsi 25 dalga 20 HP — birleştirme öncesiyle %1 içinde (`tests/artifacts/economy_bot/merged-s3-i*.json`)
- [x] **Performans v2** — c2 4 Kasım'a kadar kotaya takıldı, c1 tamamladı. Rapor `docs/research/perf_v2/REPORT.md`: HUD boşta bildirim maliyeti −%97, terrain chunk düğümleri/MultiMesh havuzdan (200 yeniden kurmada geçici düğüm 400 → 0), boş VFX karesi −%72, 14 G5 kule stres CPU/kare 5,93 → 5,18 ms; üç sandbox çıktısı ve 4803 karelik ham savaş durumu birebir aynı
- [x] Performans v2 birleştirildi (Claude): suite 2905/2905, Python 202/202, derleyici eşleşmesi 2185/2185; GPU arayüz 83/83 ve dünya 48/48 (5 çözünürlük), dünya havuzu 44/44. İnceleyicide aşı seçilince yuvanın tetik cümlesi de görünüyor (eksikti)
- [x] iGPU oyun sonu FPS (`tools/stress_probe.gd`, 14 G5 kule, aynı oturum, 2'şer ölçüm): birleşik sürüm 36,2 / 37,6 fps, birleştirme öncesi kopya 38,0 / 37,0 fps — fark gürültü içinde, gerileme yok. Önceki 45 fps başka bir oturumda ölçülmüştü; makine durumu farkı (`docs/perf/v2/`)
- [!] Not: FPS ölçümünü bekleyen döngü kendi komut satırını bulduğu için ~2 saat boşa bekledi (Claude hatası); düzeltildi

## V. Son kararlar ve mevcut sürümün doğrulanması (kullanıcı, 2026-11-02)
Kararlar: M09 onaylı (altyapı + test, mevcut alanlara zorla bağlanmaz); M02 kesin iptal; T01 bekliyor (önce ölçüm); T02 kapandı (Zehir G5 tavanı 5); kule sınıfı ikonları yapılsın (Penpot); Mana ekonomisi v2 değerleri korunur (1 yatırım ×1,64 hedef aralığında; 3 yatırımın ×2,5 olması gerekmiyor) — yeni sayı revizyonundan önce net geri dönüş, savunma kaybı ve alınabilen build'ler incelenecek. Sıradaki büyük iş: roguelike içerik (sandık, tüccar, event, artifact, dalga ödülü, biome ilerlemesi).
Ekonomi, buz dengesi ve savaş ölçeğinde test sonucu olmadan sayı değişikliği yok.
- [x] V1 Kararlar belgelendi: TODO (§N, §O, §Q satırları güncellendi) + DECISIONS 19
- [x] V2 Bot incelendi (Codex luna, `docs/research/audit_v1/REPORT.md`): 12 kabul koşusunda hiçbir dalgada kaçak yok; 6 → 9 → 12 kule, volley/sharpshooter yarı yarıya, 25. dalgada 6 G5 + 6 G4. Zayıf oyuncu varyantları: 3 kule yükseltmesiz W8'de, 3 kule normal yükseltmeyle W21'de, yanlış elementler (ateş/taş) W24'te düştü; volley'siz 18 kaçakla W25'i 2 canla bitirdi; graftsiz, W10'a ertelenmiş yükseltme ve rastgele sıra 25/25 ve 20 can. Sonuç: düşmanlar her kurulum için kolay değil, ama bot düzenli 12 kule + volley + kademeli yükseltmeyle fazla güvenli oynuyor; makul ama özensiz bazı rotalar da hiç can kaybetmiyor (orta zorluk eksik). Mana: #1 +8.285 net (geri ödeme W16–18) ama geç oyunda −2,95 DPS; #2 +3.386; #3 +379, bir tohumda W25'e kadar geri ödenmedi. Sayı önerisi yok; sıradaki test insan-benzeri kör rotalar ve farklı haritalar
- [x] V3 Gerçek dalgalarda (dalga 3 ve 13, 60 sn, `docs/sandbox/verify_v3/`) tetikler doğru: itiş yuvasında kanama her itişte hareketten önce (66/66 ve 30/30, kanamasız itiş 0); yanma tikinde soğuk önce (`phase.pre_tick_damage` 80 / 26); öldürücü vuruşta donma ve sifon (`ice5{freeze:[mana1]}`: 14 donma, 152 HP dönüştü); M03 doğuş yükü 14 kez bekletildi, 11'i ilk temasta teslim (kalanı birim ölünce düştü); M08 mini golem yumruğu her saldırıda soğuk taşıyor (37/37). Kullanıcı kombosu dalga 3'te çalışıyor (donma → donmuş ölüm → 3 parça → 4 sekme), dalga 13'te tek kuleyle donmuş ölüm yok
  - **Bulgu — görsel işaret çok aşıda okunmuyor** (GPU çekimi, 4 aşılı kule, dalga 8: `docs/research/verify_v1/graft_pulse/`, `graft_pulse_crowded.png`): küçük halka (0,5→1,1 birim, 0,22 sn) hasar sayıları, üst üste can çubukları, beyaz/turuncu zemin alanları ve buz halkalarının altında kayboluyor. Tasarım kararı gerekiyor (kullanıcıya soruldu)
  - Yan gözlem: klasik haritada düşmanlar harita dışındaki giriş şeridinde (x = −1) de vuruluyor; paketler aynı hücrede üst üste binince can çubukları yığılıyor
- [x] V4 Aynı hasar iki kez gelire dönüşmüyor — doğrulandı. Combat'a ölçüm amaçlı denetim eklendi (`audit_conv`, `conv.hp` / `conv.late` sayaçları; oyun davranışı aynı), deneme alanında `"audit_conversion": true`. Beş gerçek savaş senaryosu (dalga 8'den, 60 sn, her kulede Mana; `docs/sandbox/audit_conv/`): doğrudan hasar (sifon + işaret + iki Mana kardeş), DoT (yanma / zehir tikinde sifon + işaret), ölüm etkisi (donma ve buz parçası yuvasında sifon), sekme (iç içe sifonlu sekme), çağrı (golem, mini golem, volkan). 208 düşmanın hiçbirinde dönüşen HP gerçek HP'yi aşmadı (en yüksek oran 1,00, ihlal 0). Ölüm senaryosunda öldürücü vuruşun daha önce dönüşmemiş 73 HP'si donma yuvası sifonuna bir kez gitti. Sonuçlar `docs/research/verify_v1/conv_*.json`
- [x] V5 Taban kaydedildi (`docs/PERF.md` "Third pass", ham veri `docs/perf/v2/`). 36–37 fps 08:50'de iki sürümde de (birleşik ve önceki) aynıydı, 09:40'ta aynı dosyalarla 66–69 fps — makine o sırada yavaş bir durumdaydı (neden kanıtlanamadı); taban: sınırsız ~64–69 fps, dikey senkronla ~58 fps, kötü durum 36–37. Yeni `tools/frame_budget_probe.gd`: kare ekran kartına bağlı (GPU p50 13,4–14,7 ms, çizim CPU 2,4–2,8 ms) → CPU kazancı FPS'e dönüşmüyor. Dalgalanma: 8 sn'de 3–8 kare > 33 ms, 1–4 kare > 50 ms (en çok 67–110 ms), GPU tarafında, tekrar ölçümde de var (yalnız ilk kullanım derlemesi değil). Görüntü kalitesi düşürülmedi. Sıradaki: takılan karelerin GPU geçişini yakalamak
- [x] V6 Kendini bekleyen döngü: proje araçlarında bu kalıp yoktu (hata benim elle yazdığım `until ! pgrep -f …` komutundaydı; desen kendi kabuğunu buluyordu). Yeni `tools/bg.sh` (start / wait / status): `timeout` ile çalıştırır, PID ve çıkış kodu dosyasıyla izler, bekleme süresi sınırlı; başarı / zaman aşımı / vazgeçme / hata yolları denendi. AGENTS.md'ye kural eklendi; Codex görevlerine de yazıldı
- [x] V7 Klasör taşıma denetimi: `tools/verify_layout.py` genişletildi (eski düzen yolları — asset-work/, claude-tileset, project-TD.new, codex-mvp, /mvp/ — canlı kod, test, araç, kural, veri ve güncel dokümanlarda aranıyor; work/ içindeki görev kopyaları sayılmıyor) → temiz: tek proje, tek spec, onaylı varlık hash'leri, tüm `res://` referansları, skill bağlantıları, MCP yolları
  - Git'te silinmiş görünen 34 dosyanın 24'ü yeni yerinde (design/ → docs/, rules/python/, tests/python/; ui_design/ → production/ui_design/). **Kayıp bulundu ve geri getirildi:** `fonts/OFL-NotoSans.txt` (Noto fontlarının lisansı — dağıtımda zorunlu), 5 parity raporu (→ `docs/reports/parity/`, README'den bağlantılı). README'nin 4 eski ekran görüntüsü yerine bugünkü arayüzden yeni görüntüler (`docs/images/readme/`; eskileri git geçmişinde)
  - `docs/research/` içindeki Godot önbellek klasörleri (xdg-*, 6,8 MB) silindi, `.gitignore`'a eklendi
- [x] V8 Buz ölçümü (76 deneme alanı koşusu, 19 kombo × dalga 3/8/13/20; aynı rapor): Buz G1–G2 hiç donmuyor (soğuk G3'te açılıyor); G3/G4 düşmanların %46–48'ini en az bir kez donduruyor, ilk soğuktan donmaya 3,9–4,0 sn, donma 0,94 / 1,06 sn (spec 1,0 / 1,1); G5 %70 (nova dahil); focus sınıfı eşiğe 1,1 sn'de ulaşıyor (%81). Darboğaz yalnız süre değil: hedefe isabet sıklığı ve 4 yük eşiği. Dikkat: buz taşıyan mini çağrılar (özellikle mini volkan: W20'de çok yüksek donma sıklığı, %100 donan) ve elektrikle sekme en güçlü buz kaynakları — T01 kararı için izlenecek
- [x] V9 M09 altyapısı + testler (Codex sol, `docs/research/m09/REPORT.md`): alan örneği başına canlı üyelik; `field_enter` / `field_exit` taşıyıcıları, çıkış nedenleri (walked_out / pushed_out / died / field_expired / despawned / leaked / field_replaced; ölüm ve kaçış varsayılan kapalı), yeniden giriş ICD'si 1 sn (`budgets.field_reentry_icd_s`), ortak uygulama bütçesi ve nesil sınırı. Gelecek yetenekler için altyapı; **mevcut alanlar bağlanmadı** (ateş izi, lav havuzu vb. deneme alanı çıktıları 5/5 byte birebir), yeni rün / UI yok; testler yalnız test spec'iyle (Godot 37/37, Python 12/12, test spec paritesi 27/27). CPU farkı ölçüm gürültüsü içinde (+0,11 ms)
- [x] V10 Kule sınıfı ikonları: Penpot "HUD v3 · Stone" → board "Kit v7 · tower class icons · export", 6 düzenlenebilir vektör ikon (`rcui / icon_class_*`, 32 px, 2× dışa aktarım, mevcut aksiyon ikonlarıyla aynı dil: koyu dış hat, kemik / camgöbeği / altın): Uzakgöz nişangâh, Yaylım yelpaze üç ok, Kuşatma gülle + çarpma, Dalga halkalar, Kavur kristal + ışın, Kapan dişli tuzak. Oyunda dükkânın kule sınıfı düğmeleri (harf kısaltmaları yerine) ve dünya menüsü plakası. Arayüz testi 84/84 (yeni: her sınıf düğmesinde ikon). İnceleme: `docs/research/verify_v1/class_icons_review.png`, `shop_class_icons.png`, `ring_class_icon.png`

## W. Voxel / render performans araştırması (kullanıcı, 2026-11-02)
Kullanıcı: araştırma notu ("görünmeyen voxel yüzlerini hiç üretmemek"; önce gerçek darboğazı ölç, sonra meshing, sonra renderer) + "zooma göre farklı model dışında yapacaklara ekle ve devam et". **Zooma göre farklı model (LOD / HLOD) yapılmayacak.** Sayılar ölçülmeden değişiklik yok; görüntü kalitesi düşürülmeyecek.
Not: notta geçen 36–37 fps o sabahki yavaş makine durumundan; aynı sahne şu an ~64–69 fps (dikey senkronsuz), kare GPU'ya bağlı (GPU p50 13,4–14,7 ms, çizim CPU 2,4–2,8 ms) — `docs/PERF.md` "Third pass".
- [ ] W1 Sabit test koşulu: aynı harita / kamera / zoom / dalga / kuleler / seed, dikey senkron kapalı, en az 5 ölçüm; ortanca kare süresi + p95 / p99 takılmalar (`tools/frame_budget_probe.gd` temel alınır)
- [ ] W2 Darboğaz matrisi: 1080p ↔ 720p (doldurma yükü), gölgeler açık ↔ kapalı, VFX açık ↔ kapalı, arazi açık ↔ kapalı; Godot Visual Profiler / GPU geçiş süreleri; takılan karelerin GPU geçişini yakala
- [x] W3 İç yüz denetimi — yeni `tools/mesh_face_audit.gd` (oyundaki 164 GLB: karolar, nesneler, birimler, çağrılar, rünler; her modelde aynı düzlemde sırt sırta duran yüz hücreleri). **İç yüz: 0** — `optimize_meshes.gd` yüz atmıyor ama kaynak dışa aktarıcı (`vox_to_glb.py`) zaten yalnız açık yüzleri üretiyor; burada kazanç yok. Görünmeyen alt yüzler (−Y, en alt düzlem): karolarda yüzey alanının %38,7'si, birimlerde %14,8, çağrılarda %12,8, rünlerde %3,8 (alan; üçgen olarak karo başına 2). Sonuç: `docs/perf/v2/mesh_face_audit.json`
  - W4 için veri: çim karosu 20 üçgen = üst 2 + alt 2 + 4 yan × 4 (komşu karoların kapattığı yanlar 16'ya kadar). 64×64 dünyada ~4.096 karo × 20 ≈ 82 bin üçgen; alt + kapalı yanlar atılırsa karo başına ~2–10 üçgen. Alt yüzler arka yüz elemesiyle zaten çizilmiyor (doldurma maliyeti yok, yalnız köşe işlemi); yanlar derinlik testine kadar gidiyor. Stres sahnesinde kare başına 270–430 bin primitive var — beklenen kazanç orta, ölçülerek karar verilecek
- [ ] W4 Komşu arazi karoları arasındaki kapalı dik yüzler ve görünmeyen alt tabanlar: dünya / chunk kurulurken ayıklama (köprü altı, nehir yatağı, plato duvarı, merdiven, görünür boşluklar korunur); yalnız değişen chunk'ta
- [ ] W5 Düz çim için chunk başına birleşik üst yüzey mesh'i ↔ mevcut MultiMesh — ölçülmeden değiştirilmez (keşif / inşa sırasında yeniden kurma maliyeti dahil)
- [ ] W6 MultiMesh chunk boyutu 8×8 ↔ 16×16 ↔ 32×32 (MultiMesh tek parça görünür/görünmez olur)
- [ ] W7 Gölgeler: gölge haritasına giden gereksiz geometri, uzak cascade'ler, görünmeyen gölge yüzleri (gölgeyi kapatmadan)
- [ ] W8 VFX / saydamlık üst üste çizimi: geç oyunda mermi, patlama, donma parçası, zincir, durum efektleri — ekranı kaç kez kapladıkları
- [ ] W9 Renderer karşılaştırması Compatibility ↔ Mobile ↔ Forward+ (görsel eşdeğerlik + FPS); en sona
- [ ] W10 Occlusion culling (düşük–orta öncelik; dağ / kale arkası) ve C++ / GDExtension (yalnız CPU darboğazı kanıtlanırsa) — şimdilik yalnız not
- Yapılmayacak: zooma göre farklı model (LOD / HLOD); `godot_voxel` modülüne geçiş şimdilik gerekmiyor
- [x] V — kabul (Claude, tüm birleştirmelerden sonra): Godot 2944/2944; Python 202/202, alan 12/12, monotonluk 403/0, derleyici eşleşmesi 2185/2185, alan test spec paritesi 29/29; klasör denetimi temiz; GPU arayüz 84/84 ve dünya 48/48 (1920×1080, 1280×720, 1440×1080, 2560×1080, 1080×1920); dönüşüm denetimi M09 sonrası da ihlalsiz

## X. Kullanıcı değerlendirmesi sonrası (2026-11-02)
Kullanıcı kararları: M09 ve kule ikonları tamam kabul; T01 bekliyor (sayılara dokunulmayacak; önce 1× / 3× hızda donma fark ediliyor mu); tetik işareti = C + sade A (aynı kısa aralıktaki tetikleri birleştir, kulenin rününde hangi mekaniklerin çalıştığını küçük işaretle göster; hedefte yalnız önemli sonuçlar: donma, ölüm, zincir); dev beyaz hücre vurguları incelensin (menzil / alan gösterimi düşmanların önüne geçmemeli); orta zorluk botu (sınıfları ve pasifleri gerçekten kullanan, insan gibi farklı stratejiler deneyen); performansta önce ani GPU takılmaları, sonra W4; LOD yok; büyük işe başlamadan güvenli Git kontrol noktası (silme / push öncesi liste gözden geçirilir). Kapan ikonu ve dünya menüsündeki küçük ikon şimdilik kalır.
- [x] X1 Git kontrol noktası: yerel commit `cfd402d` (1.837 dosya; kaynak + runtime asset + dokümanlar / araştırma raporları). Push yok, silme yok. Bu makineye özel mutlak yollar içeren 3 MCP ayar dosyası (`.mcp.json`, `.cursor/mcp.json`, `opencode.json`) commit dışında; gizli anahtar / kişisel e-posta taraması temiz
- [x] X2 Tetik işareti yeniden: hedefteki halka kaldırıldı. Tetikler kule + donör rün ailesine göre gruplanıyor (`combat.graft_recent`, 0,25 sn içindeki tetikler tek parlama, `graft_burst` sayacı). Kulenin rününün üstünde Penpot taş çip zeminli küçük rün ikonları sırası (`ui/graft_badges.gd`: en çok 4 aile + "+N", 1,6 sn sonra söner; seçili kulede dünya menüsü gösterildiği için gizli). İlk denemede ikonlar dönen 3D donör küpleriyle karışıyordu → sıra yukarı alındı ve çip zemin eklendi. Testler yeniden yazıldı (gruplama, kök op'lar sayılmaz, süre dolunca düşer). Görüntü: `docs/research/verify_v2/after/badges_*.png`
- [x] X3 Dev beyaz hücreler: iki kaynak bulundu. (1) Ateş izi / lav havuzu levhası (ışıma 1,2 + toplamsal parlak çerçeve 0,85 → glow ile beyaza yakın) → ışıma 0,45, çerçeve 0,45 ve inceltildi, levha opaklığı 0,55 → 0,4. (2) Alan vuruşu hücre vurgusu (`vfx.area`, buz novası çok sık): toplamsal en sıcak renk, %75 → elementin orta tonu, %35. Parçacıklar ve donma kabuğu aynı. Önce / sonra: `docs/research/verify_v2/before|after/fields_*.png`, `freeze/` ↔ `freeze_after/strip_speed3.jpg`
- [x] X4 T01 okunabilirlik ölçümü (`tools/freeze_read_shot.gd`, Buz G5 + G4, dalga 8, gerçek zaman): donuk görünme 1×'te ortanca 0,61–0,66 sn (37–46 kare), 3×'te 0,36–0,37 sn (15–16 kare), en kısa 0,18–0,19 sn. Donma yarı saydam buz kabuğu + parçacıkla belirgin ama 3×'te kısa. Sayılar değişmedi (karar kullanıcıda)
- [x] X5 Persona botu (Codex c1, `docs/research/bot_v2/REPORT.md`; araçlar `tools/persona_bot.gd`, `persona_fork.gd`, `run_personas.py`, `persona_experiments.py`, `analyze_personas.py`, `persona_bot.md`; eski kabul botu birebir aynı). 5 persona × 3 tohum, gerçek alışveriş, kale düşebilir:
  - Doğal oyun: **kurucu** (6 sınıftan ikişer kule, sığ aşılar, pasif paketler) 3/3 W25'i 20 canla bitirdi; **basit** W20–22, **zanaatkâr** (derinlik 2–3 tarifler) W21–23, **açgözlü** (erken Mana) W21–24, **acemi** W20–24'te düştü → orta beceri için oyun kolay değil; eski kabul botu fazla iyiydi
  - Eşit harcama (W10'dan aynı mana, alışveriş W11'de dondurulur): kurucu basitten %3,5 / %21 / %21 daha yüksek DPS/mana ve her tohumda +1 dalga; **zanaatkâr basite göre yalnız 1/3 tohumda daha uzun yaşadı** → derin aşı bu politikada güvenilir üstünlük vermiyor (bot sınırı: eski kökleri yeniden kullanmıyor, envanter doluyor)
  - Sınıflar: hiçbiri "işe yaramaz" çıkmadı; Odak (focus) aynı kurulumda bir tohumda 0,2, diğerinde 99.683 gerçek hasar → konum / fırsat bağımlı
  - Pasifler (83/83 çıkarma deneyi): Kan Yemini (blood_oath) en belirgin savunma katkısı (çıkarınca ort. +3,3 can kaybı), İvme ve Dirim yararlı; Agony (swift_decay), Bloom (expanse), Fracture (breaking_point) bu pencerelerde katkı göstermedi; Echo 341 paket içinde hiç takılmadı (460 mana boşa); Harvest savaşı değiştirmiyor, +70–90 mana / 5 dalga
  - Sayı değişikliği önerilmedi; adaylar ve sonraki testler raporda
  - Ana projede duman testi: kurucu, tohum 3, 4 dalga — çalışıyor (`--world classic` zorunlu)
- [x] X6 Ani takılmalar — neden bulundu (`docs/PERF.md` "Frame-time spikes"): boş + duraklatılmış sahnede de, düğüm değişmeden oluyor; makine sessizken de iGPU'da var (kare 94–187 ms, GPU süresi kareyle eşit); **NVIDIA RTX 4060'ta hiç yok** (300–500 fps, en kötü kare 13 ms). Sonuç: Intel iGPU'nun GPU tarafı duraklamaları (masaüstü / tarayıcı ile paylaşım, saat ölçekleme), oyun içeriği kaynaklı değil. Oyunun yapabileceği: iGPU'da kare başına GPU işini azaltmak (W2 / W4); bu dizüstünde önerilen yol `./run.sh` (NVIDIA). Sıradaki performans işi W4

## Y. Toplu kararlar ve eksik doğrulamalar (kullanıcı, 2026-11-02)
Kullanıcı: T01 sayılarına dokunma, 3×'te fark edilmeyi sağlayan sade görsel iyileştirme (donma bitince donmuş görünmesin), ölçüm farklarını açıkla; zanaatkâr botu düzelt + 5 profil tek tablo + aynı koşullarda sığ / derin aşı kontrollü deney (graft fiyatı ve 0,72'ye dokunma); pasif araştırması (Yankı neden 0, Sızı / Yayılma / Çatlak kendi senaryolarında; gerçek hataları düzelt, fiyat / tier / güç değiştirme); performansta p95 / p99 ve > 33 ms sayıları, iGPU'yu ayrı sürücü / render darboğazı olarak izle; W4 önce izole prototip (MultiMesh'i değiştirme, kazanç yoksa alma); 2944 → 2943 açıkla; rozetlerin 0,25 sn / 4 ikon / +N davranışı ve yoğun savaşta üst üste binme; sönük alanlar ve ikonlarda regresyon yok; son 29 değişikliği mantıklı commit'lere ayır (geçici dosyalar ve makine ayarları hariç, push yok); yeni rün / artifact / biome / büyük UI yok.
- [x] Y1 Commit'ler (push yok): `c675e1a` savaş işaretleri (rozetler, sönük alanlar, çekim araçları), `59e6a1b` performans aracı + takılma analizi, `aeef48b` persona botları + rapor, `798fc84` TODO. Ham kare çıktıları git'e girmeyen `tests/artifacts/verify_v2_raw/`'a taşındı; dokümanda seçilmiş önce / sonra görüntüleri kaldı. 3 MCP ayar dosyası dışarıda
- [x] Y2 2944 → 2943: kaldırılan hedef halkası kodunun 8 kontrolü silindi (hız sınırı, hedef başı bekleme, havuz sınırı, süresi dolanın gizlenmesi; boştaki havuz, duraklatmada donma, yeniden uyanma, normal bitiş), yerine 7 rozet kontrolü eklendi (tek patlama, grup penceresi, yeni patlama, aile gruplama + kök op'lar sayılmaz, hedefte halka yok, iki aile listelenir, süre dolunca düşer). Silinen kontroller artık var olmayan kodu test ediyordu; kapsam kaybı yok. Bu turda +3 buz kabuğu kontrolü → 2946
- [x] Y3 Rozet davranışı: arayüz testine eklendi — 6 aile "4 ikon + +2" gösteriyor; komşu kulelerin plakaları üst üste binmiyor (89/89). Yoğun savaş ölçümü (4 aşılı kule, dalga 8, 20 sn, 1.338 kare): rozet kule başına zamanın %15–33'ünde açık, gösterildiğinde ortalama 2,4 ikon, üst üste binen plaka karesi 0 → sürekli açık kalmıyor
- [x] Y4 T01 görsel (sayılar aynı): düşman başına tek buz kabuğu (yeniden donma yeni kabuk eklemiyor — önceden üst üste binen yarı saydam kabuklar düşmanı bembeyaz gösteriyordu), kabuk tam olarak `frozen_until` bitince aynı karede kalkıyor; başlangıçta gerçek zamanlı 0,16 sn'lik "çıt" büyümesi (3×'te de görünür), bitişte birkaç buz kırığı parçacığı. Testler: tek kabuk, donukken kalır, donma bitince yok (+3 kontrol)
- [x] Y5 T01 ölçüm tanımları ve kontrollü sonuç (`tools/freeze_read_shot.gd --speed 1|3`, aynı tohum / kuleler / dalga 8, aynı 40 simülasyon sn; `docs/research/verify_v3/freeze/`):
  - Tanımlar: **tek donma** = donup çözülen, arada uzatılmamış epizot; **birleşen** = donukken yeni donma ile uzatılan epizot; **yeniden donma** = aynı düşman çözüldükten < 0,5 sn sonra tekrar donan epizot; **görsel süre** = buz kabuğunun ekranda kaldığı süre (artık epizotla birebir aynı)
  - Sonuç: 1×'te 28, 3×'te 27 epizodun hepsi **tek donma**; simülasyon süresi ortanca 0,61 / 0,65 sn (hızdan bağımsız), gerçek süre **1×: 0,61 sn, 3×: 0,21 sn** (en kısa 0,19)
  - Önceki raporlarla fark: audit_v1 (Codex) simülasyon saniyesiyle, doğrudan + yarım süreli nova + uzatmaları tek epizotta birleştirerek ve 3×'te 0,15 sn örnekleme çözünürlüğüyle ölçtü (G5 0,68 sn ortalama: nova karışımı). Benim ilk ölçümüm (3×: 0,36 sn) gerçek zamanlıydı ama 1× ve 3× koşuları dalganın farklı anlarını kapsadı (daha kalabalık, uzatma içeren kısım) — kontrollü değildi; bu ölçüm onun yerine geçer
- [x] Y6 Performans tablosu (`docs/PERF.md` "Frame-time percentiles"): iGPU sessiz makinede 47–62 fps, p50 15–20 ms, p95 20–30 ms, p99 22–54 ms, 8 sn'lik pencerede 0–8 kare > 33 ms, en kötü 25–187 ms; NVIDIA RTX 4060 306–506 fps, p95 2,9–4,8 ms, p99 3,4–6,3 ms, en kötü 4,7–13 ms, 0 kare > 33 ms
- [ ] **Z — iGPU takılmaları ayrı sürücü / render darboğazı olarak izleniyor** (oyun dışı olduğu varsayılmıyor): takılan karenin GPU izini almak (Mesa `INTEL_DEBUG` / RenderDoc / Godot GPU geçiş süreleri); şüpheliler: MultiMesh / sis tampon yüklemeleri, saydam VFX, gölge haritası, shader varyantları
- [x] Y7 W4 izole prototip (`tools/w4/terrain_view_culled.gd` + `w4_prototype.gd`, oyun kodu değişmedi; `docs/PERF.md` "W4 prototype"): iç karolarda dış yan duvarlar + tüm karolarda alt yüz atıldı (kenar, sis sınırı, köprü, yükselti, merdiven, nehir kıyısı korunur). Görsel eşdeğer (farklar yalnız hareketli izci ruhu ve sis küpleri); primitive −%6–15; **GPU süresi −1,9 … +0,9 ms, gürültü içinde**; draw call +0–10; tüm chunk yeniden kurma 30–38 → 79–83 ms. Ölçülebilir kazanç yok → **ana projeye alınmadı**
- [x] Y8 Pasif araştırması (Codex c1, `docs/research/passive_v1/REPORT.md`; 80 koşu = 40 eşlenik çift + kontrollü testler `tests/test_passive_v1.gd`):
  - **Yankı:** edinilebiliyor (pakette %9,9), takılabiliyor, tetikleniyor (T1–T5 her 6/5/5/4/3 saldırıda aşı alt ağacı iki kez). Bot çalışmasındaki 0 tetik = **hiç takılmadı** (11 Yankı paketi, 5 birleştirme, 460 mana, 0 takma): bot uygun olmayan kökte atlıyor ve dolu yuvada farklı pasifi değiştirmiyor — bot politikası, oyun hatası değil. Gerçek dalgada uygun tariflerde aşı yürütmesi +%20–40, öldürme çoğunda +1–5
  - **Gerçek hata düzeltildi:** Yankı çoğaltması mini / taşıyıcı dışı bekleme (ICD) kontrolünden **sonra** yapılıyordu → aynı düğümden 2 mini çağrı kabul edilebiliyordu; çoğaltma ICD'den önceye alındı (regresyon: 2 → 1)
  - **Sızı:** yanma / zehir tik hızı ×1,6 (süre aynı), kanama mesafe bazlı (hasar / karo ×1,6); gerçek dalgada zehir 3 → 8 öldürme. Açıklama kanamanın mesafe saatini anlatmıyor (belgeye not eklendi)
  - **Yayılma:** alan r 0,55 → 1,05, zemin 0,30 → 0,80, parça 2 → 4; volkan G4 dalgasında kaçak 16 → 0. Ateş izi gibi aynı hücreye yığılmayan alanlarda geometri yoksa etki yok (koşul, hata değil)
  - **Çatlak:** eşikler −1 (buz 4 → 3, elektrik 5 → 4…), elektrikte öldürme 7 → 12; **zehirde takas:** eşik erken ama azami yığın 1 düşük → toplam hasar 711 → 633 (tasarım takası, değiştirilmedi)
  - Karar bekleyenler: Yankı T2 / T3 aynı (N = 5); DoT'ta ilk kurulum Yankı isabetine denk gelirse çift aşı statü ömrü boyunca kalıyor (semantik belirsiz); Çatlak zehir takası; bot paket / yuva politikası. Fiyat, tier ve güçler değişmedi
- [x] Y9 Bot v3 (Codex c1, `docs/research/bot_v3/REPORT.md`; araçlar `tools/persona_crafter_v2.gd`, `graft_control.gd`, `run_graft_control.py`, `analyze_*`, `crafter_policy_probe.gd`; eski personalar birebir aynı — 12/12 dalga bazında eşleşti):
  - **Zanaatkâr düzeltildi** (`crafter_v2`): sahip olduğu rünleri / eski kökleri önce kullanıyor (rezervasyonla çift tüketim yok), eş rün ve pasifleri birleştiriyor, paket yalnız boş pasif yuvası + 8 boş envanter yuvası varken; envanter en çok 6/24 (eski 101 paket → 7). Doğal oyunda W20/22/20 → 21/22/21
  - **Tek tablo** (5 profil × 3 tohum): dalga, can kaybı, öldürme / kaçak, DPS, mana / taş, harcama türü, sınıflar, takılı pasifler, derinlik, aşı tetikleri, statüler — raporda
  - **Kontrollü deney** (tek değişken = tarif yapısı; aynı W10 kaydı, aynı 8 kule / hücre / sınıf / rarity / rol, aynı 1.600 mana, sığ ve derin aynı 9 donör ve 9 aşı; 10 tohum, 40/40 koşu, 260/260 kontrol): tamamlanan dalga **kök 15,7 ± 0,7, sığ 21,8 ± 0,6, derin 20,0 ± 0,8**. Sığ derinden **her tohumda 1–2 dalga** uzun; ikisi de köke göre 4–6 dalga uzun. W11–15'te sığ DPS 64,2, derin 61,3, kök 58,4; derin daha çok aşı tetiği (405 bin / 271 bin), donma (15,3 bin / 9,5 bin) ve mini üretti ama daha yüksek DPS / yaşam vermedi
  - Kapsam sınırı: belirli 3 tarif ailesi, tek W10 bütçe basamağı, classic harita, G3 buz (parça yok), mini yalnız volkan, pasifsiz; 0,72 ve aşı fiyatı değişmedi; denge kararı değil

## AA. Son araştırma kararları (kullanıcı, 2026-11-02)
Kullanıcı: W4 kapalı (yeni arazi mimarisi / renderer değişikliği yok, iGPU takılmaları ayrı maddede kalır); 0,72 ve aşı fiyatları korunur, derin yapı ham DPS'te zorunlu üstün yapılmayacak; son hedefli derin aşı karşılaştırması (G4/G5 buz parçaları + donmuş ölüm, kendi aşısını taşıyan mini çağrılar, kontrol / alan avantajı, W15 / W20 yatırım noktaları, derinlik 2); Yankı T2 / T3 doğrula + ilerleme alternatifi öner; Yankı'nın DoT'ta ilk uygulamadaki çift programı statü ömrüne taşıması uygun değil → saldırıya bağlı geçici tetik niteliğini koruyan davranış tasarla, etkileri önce raporla, onaysız değiştirme; Çatlak'ın zehirde yığın tavanını düşürmesi gerekli mi (cezalı / cezasız iki kol; G5 zehir 5 değişmez); Sızı (kanama mesafe) ve Çatlak (zehir bedeli) tooltip'te doğru gösterilsin, yeni UI düzeni yok; T01 görseli korunur, 3×'te tam donmuş hâl yeterince görünüyor mu; sonra geniş araştırmaya girmeden rapor; sıradaki büyük aşama roguelike döngüsü (dalga ödülleri, artifact, sandık, tüccar, harita eventleri) — araştırmalar bunu geciktirmesin.
- [x] AA1 W4 kapatıldı (prototip `tools/w4/` arşivde; ana projeye alınmadı). iGPU takılmaları §Y "Z" maddesinde ayrı
- [x] AA2 Tooltip notları (yeni düzen yok, mevcut ipucu satırı): Sızı — "Kanama zamana değil yürünen mesafeye bağlı: karo başına hasar ×{x}, kanama aşıları her {d} karoda. Duran düşman kanamaz."; Çatlak — "Zehir: eşiği yığın tavanıdır; tavan da {n} düşer (en yüksek zehir hasarı azalır)." EN / TR; test (+3 kontrol → 3020)
- [x] AA3 T01 3× tam donmuş görünüm: önceki 0,16 sn / %35 başlangıç efektiyle 3×'te donuk karelerin yalnız %41'inde kabuk oturmuştu (1×: %78). Efekt 0,08 sn / %25'e kısaltıldı → **3×: %66, 1×: %89** oturmuş kabuk; donma süresi / eşik aynı (`docs/research/verify_v3/freeze/*_snap80.json`, `strip_speed3_snap80.jpg`)
- [~] AA4 Hedefli derin aşı karşılaştırması — Codex c1 (gpt-6.1-sol), `work/graft_v4/`
- [~] AA5 Yankı T2 / T3 + Yankı-DoT tasarım önerisi + Çatlak zehir cezası A/B — Codex c1 (gpt-6.1-sol), `work/passive_v2/` (oyun davranışı değişmeyecek)

## AB. Kullanıcının oyun testi ve yeni yön (2026-11-02)
Kullanıcı (oyun testi): "Buz ile donduracaktım, donunca etrafında ateş alanı oluşturacaktı; iz nadiren çıktı, çoğu zaman düşmanlar zaten donmadan öldü." Build: `ice4{freeze:[fire4], ice_hit:[mana2]}`, Uzakgöz epic, Sızı T2 + Yankı T2, dalga 6.
- [x] AB1 Teşhis (deneme alanında aynı kule, dalga 6'dan 87 sn): 89 saldırı, 25 öldürme, **yalnız 3 donma** — 4 soğuk eşiğinden önce düşman 2–3 isabette ölüyor. Ayrıca Ateş izi bir alan değil: **yanan düşman yürüdükçe arkasında** iz bırakır; donmuş düşman yürümez → donma anında 0 alan (testle doğrulandı). Oyun hatası değil; tasarımla beklenti uyuşmuyor
- [x] AB2 Ateş izi açıklaması düzeltildi (TR / EN `op_trail`): "yanarken yürüdükçe arkasında ateş izi bırakır … donukken ya da dururken bırakmaz"
- [x] AB3 Kule kartı ekranın ortasında kalıyordu: açılış animasyonu `position` atıyordu → o anki boyut ofsetlere gömülüyor, pencere sonradan boyut değiştirince (Hyprland döşeme) kart eski yerde / ekran dışında kalıyordu. Animasyon artık kenara bağlı `offset_*` değerlerini kaydırıyor; 684×693 → 1400×900 yeniden boyutlamada kart alt kenardan 16 px'te (önce ekran dışındaydı)
Kullanıcının yeni yönü (kendi fikri + değerlendirme; sıra: önce kamera ve kule fiyatı, sonra yetenek seçmeli crafting, sonra tüccar ve paketler):
- [x] **AB4 Kamera (kullanıcı düzeltmesi sonrası):** ilk sürümde kamera harita kenarını geçebiliyordu (dışarıda boş zemin görünüyordu); kullanıcı: "harita kamera sınırından büyük olsun, kamera harita dışını görmesin ama kale ve yol görünmeyecek kadar gezebilsin" → çevre kuşağı (apron) 6 → **24 karo** (`data/world_v1.json`, gerçek sisli arazi), kamera görüntüsü dünyanın içinde kalır (overscroll 0). Varsayılan zoomda dört yönde de kale ve yol ekrandan çıkıyor; C / Home kaleyi ortalıyor (dünya testi). Eski kayıtlar (apron 6) yükleniyor, keşfedilen kareler koordinatla aktarılıyor (kullanıcının kaydı denendi: dalga 6, kule, tarif, 377 keşfedilmiş kare). Maliyet (tüm dünya keşfedilmiş stres sahnesi, aynı koşullarda dönüşümlü): 37,1–37,2 → 33,7–35,2 fps (−%6–9), primitive +%30–45; normal oyunda kuşak sisli olduğundan etki daha küçük. — Önceki not:  kamera sınırı oynanabilir haritadan bağımsız; dört kenarı da geçebilsin, harita tamamen ekran dışına taşabilsin; kaleyi tek tuşla ortala; 45° çapraz kamera ve Q/E korunur. Harita dışı ikinci aşamada etkileşimsiz, düşük maliyetli dekoratif çevre kuşağı (çim, seyrek ağaç, hafif yükselti → sakin zemin rengi); siyah boşluk olmasın
- [x] **AB5 Kule fiyatı:** `economy.tower_buys` (koşudaki başarılı alım sayısı, kayıtlı; eski kayıtta kule sayısından başlar); satış fiyatı düşürmez (test). — Önceki not: kule satmak satın alma fiyatını düşürmesin; fiyat koşu boyunca yapılan başarılı kule alımı sayısına bağlı (mevcut katsayılar ×1,15, en çok ×3 korunur)
- [x] **AB6 Yetenek seçmeli crafting (v3):** uygulandı (bkz. §AC7–AC10). tasarım `docs/CRAFTING_V3.md` (her yeteneğin seçilince ne aktardığı tablosu; ateş izi ve lav havuzu seçilince olay yerinde zemin alanı; seçimsiz eski düğümler bugünkü gibi; kayıt v5). Uygulama Codex c1'de (`work/crafting_v3/`). — İstek: donör rün hâlâ kullanılır ama oyuncu donörün **grade'ine göre açık yeteneklerinden birini** seçer; aşıda yalnız o yetenek ve ona bağlı alt ağaç aktarılır. Sürükle-bırak → küçük seçim penceresi (yetenek adı, tetik koşulu, maliyet, grade gereksinimi, bekleme süresi; kilitliler gereksinimiyle). Donörün seçilmeyen yeteneklerine bağlı rünler sessizce kaybolmaz (envantere iade ya da işlem engeli). 0,72 ve olay bütçesi korunur; eski fiyat / güç dengesi kontrollü testle yeniden ölçülür. Örnek: Buz donma ← Ateş "Ateş izi" → donan düşmanın çevresinde yanan zemin; zemine Buz "Chill" → alana giren yavaşlar (M09 giriş / çıkış olayları burada kullanılır). Katalogdaki gerçek yetenek tanımlarına göre uyarlanır; olmayan beceri varmış gibi gösterilmez. Eski tarifler ve kayıtlar korunur (test)
- [~] **AB7 Paketler (Balatro tarzı, seçim hakkı):** paket büyüklüğü kaç seçenek (küçük 2 → 1 seç, büyük 4 → 1, mega 4 → 2), kalite nadirlik havuzu; açılınca seçenekler görünür (pasifte ad, tier, kule uyumu, etki), hemen tak ya da envantere koy; pahalı pakette en az bir kullanılabilir seçenek. Fiyatlar sabitlenmeden ekonomiyle test
- [x] **AB8 Kuleler:** altı sınıfın temel kulesi belirli, makul bedelle seçilebilir; özel kuleler tüccar sözleşmesi / paketinden görünen seçenekler arasından; mevcut kuleyi daha kaliteli gövdeye yükseltme (konum, rün ağacı ve kalıcı ilerleme korunur). Kule rarity'si gövde + pasif yuvası, rün G1–G5 yetenek + güç (karıştırılmaz)
- [~] **AB9 Tüccarlar:** kale tüccarı (kale yanında tezgâh, kalıcı: temel rünler, normal kuleler, uygun paketler; kısayol ya da tezgâha tıklama) + gezgin tüccar (sisli haritada keşifle bulunur, keşifte stok belirlenir, sınırlı ve süreli; nadir kule sözleşmeleri, kaliteli pasif paketleri, özel rünler, ileride artifact). Ulaşmak için yeni karakter yok: keşif ruhuyla bulunur, tezgâha tıklanır. Mağaza sağdan açılır / kapanır panel; kapalıyken tüm ekran dünya (kale, ortadaki yazılar, kamera kalıcı sağ panel varmış gibi kaydırılmaz). Penpot taş / rün stili. Fiyat / rarity gerçek satın alma botuyla
- [x] AA5 Pasif v2 (Codex, `docs/research/passive_v2/REPORT.md`, oyun davranışı değişmedi): Yankı T2 = T3 ölçüldü (30 saldırıda aynı tetikler ve hasar) → öneri C: T3'e 5/4 dönüşümlü ritim (A: 6/5/4/3/2 tam sayılar alternatifi); Yankı-DoT: ilk Yankı uygulaması çift aşıyı normal yenilemelerle süresiz taşıyor (10 sn'de 10 yerine 20 aşı) → öneri: saldırıya ait, süreli, biriktirilmeyen tek ek aşı hakkı (yanma, iz, zehir, kanama, mini, yenileme etkileri raporda); Çatlak zehir cezası kaldırılınca G3 DoT +%20, gerçek dalga hasarı +%12–14, taşma yok → ceza kaldırma yönü destekleniyor. **Bulunan çelişki:** veride Zehir G5 azami yığın 8 (onaylı ölçek ×1,5'ten), DECISIONS 19'da "5 kalır" yazıyor — kullanıcıya soruldu. Hepsi karar bekliyor

## AC. Kamera / pasif / crafting v3 kararları (kullanıcı, 2026-11-02)
Kullanıcı: kamera, kule fiyatı ve yeniden boyutlandırma düzeltmeleri onaylı; 24 karoluk çevre kuşağı kalsın, performans maliyeti izlensin. Pasif kararları: Yankı T3 dönüşümlü 5/4 (diğer tier'ler aynı, deterministik, save/load sıfırlayıp bedava tetik üretmesin); Yankı'nın DoT'ta süresiz çift aşı programı kaldırılsın → tek kullanımlık, süreli ek tetik hakkı (bütçe, ICD, çoğaltma sınırları korunur); Çatlak'ın zehir yığın tavanı cezası kalksın, erken eşik avantajı kalsın, G1'deki yüksek göreli artış ve G5 davranışı regresyon testinde; G5 Zehir 8 korunur, T02 (reddedilen 5→3) ile karar 17 ölçeği DECISIONS / TODO'da açıkça uzlaştırılsın, eşik ile azami yığın yanlışlıkla birlikte değişmesin. Crafting v3: yeni aşıda yalnız seçilen tek donör yeteneği + alt ağacı; eski kayıtlar bozulmasın ama legacy çoklu aktarım yeni crafting'de güç avantajı olmasın; seçilmeyen alt ağaçlar için envanter kapasitesi + atomik iade; Donma → Ateş izi → Chill gerçek savaş olaylarıyla doğrulansın; ücretler ve 0,72 aynı, yalnız yeni sistemin eskiye göre güç / maliyet farkı raporlansın. Derin crafting araştırmasını tamamla; 5 çözünürlüklü GPU kabulü bitmeden aşamayı bitti sayma. Tüccar / paket aşamasına geçmeden önce crafting v3 sonuçlarını ve açık kararları raporla. Push yok.
- [x] AC1 Kamera / kule fiyatı / boyutlandırma onaylandı; apron 24 kalıyor (maliyet §AB4: tam keşifli stres sahnesinde −%6–9 fps; izlenecek)
- [x] AC2 GPU kabulündeki tek hata (dünya 1440×1080, "sise sağ tık izci ruhu gönderir") test hatasıydı: seçilen sisli kare sağ üstteki dalga butonunun altına düşüyordu (apron 24 ile kale ekranda farklı yerde). Test artık yalnız tıklaması gerçekten dünyaya ulaşan kareyi seçiyor; oyun kodu değişmedi
- [x] AC3 Yankı T3 = dönüşümlü 5/4 (`echo.cycle`, sınırlar 5, 9, 14, 18 …); diğer tier'ler 6/5/4/3; kule saldırı sayısı kayda yazılıyor → yükleme ritmi sürdürüyor, eski kayıt 0'dan başlar (sonraki Yankı asla erken gelmez); ipucu "Sırayla her 5. ve 4. saldırıda"
- [x] AC4 Yankı-DoT: yanma / zehir / kanama statüsü artık kanonik programı saklıyor; Yankı uygulaması sonraki doğal tik / kanamada sonraki karo / ateş izinde sonraki izin ilk teslimi için **tek** hak bırakıyor (o uygulamanın süresiyle biter, birikmez, yenileme uzatmaz, ICD / bütçe reddi de harcar; eşik / patlama gibi anlık olaylar o an tekrarlar). Kabul: tek E yaşam boyu 3/4/4 → 4/5/5 aşı (eskiden 6/8/8), NE = EN = 3, 10 sn normal yenilemeyle 11 (eskiden 20), duran kanayan düşmanda hak düşüyor, ateş izinde yalnız ilk iz teslimi +1
- [x] AC5 Çatlak zehirde yalnız eşiği düşürüyor (`stack_threshold`), tavan derleyici değeri. Regresyon G1–G5: tavan 2/5/5/6/8 korunuyor, eşik 1/4/4/5/7, tavandaki DoT pasifsiz ile aynı (G1'de eskiden tavan 1 → +%50 göreli artış), eşik bir uygulama erken ve bir kez. İpucu: "Zehir: eşik 1 yığın erken dolar; yığın tavanı değişmez." Buz / elektrik / kanama değişmedi
- [x] AC6 G5 Zehir uzlaştırması (DECISIONS 19 düzeltildi + karar 20): taban 5, karar 17'nin ×1,5 ölçeğiyle veride **8**; T02 reddedilen 5 → 3 kesintisiydi, yeniden açılmıyor. Eşik ve tavan ayrı sayılar
- [x] AC7 Crafting v3 uygulandı ve birleştirildi (Codex c1, `work/crafting_v3/` → ana ağaç; 3 çakışma elle çözüldü: alan tiki + Yankı hakkı, dil dosyaları). 47 yeteneğin seçilince ne aktardığı veride (`graft_export`), Godot / Python eşliği; seçili Ateş izi / Lav havuzu olay yerinde alan; kayıt v5 (v1–v4 seçimsiz yüklenir); Penpot parçalarıyla seçim penceresi (sürükle-bırak ya da tıkla, kilitliler gri + "G{g}'de açılır", katkı / tetik / ücret, dönecek rünler, Enter / Esc)
- [x] AC8 **Legacy kuralı (Claude):** Codex sürümünde seçimsiz çağrı hâlâ seçimsiz düğüm üretiyordu ve seçilen dalın içindeki eski düğümler taşınıyordu → her yeni aşı `pick` taşır (seçim penceresi olmayan bot / test çağrıları donörün en yüksek açık yeteneğini alır), seçilen dalın içindeki her seçimsiz düğüm alt ağacıyla envantere döner; dönüşler kapasiteye sığmazsa işlem atomik reddedilir. Eski kulelerdeki düğümler oldukları yerde aynı (2185 eski tarif birebir). Test `tests/test_crafting_v3_legacy.gd` 18/18; DECISIONS 21
- [x] AC9 Donma → Ateş izi → Chill **gerçek savaşta** (`tools/crafting_v3_example.gd`, büyük dünya, gerçek dalga, yığın enjekte edilmedi): dalga 6'da 60 sn'de 7 donma → 7 ateş alanı, 15 alan teslimi, **alanın kendi Chill'iyle yavaşlayan 13 düşman** (alandaki düşman-karelerinin %82'si); dalga 12'de 4 → 4, 12 düşman. Eski `ice4{freeze:[fire3]}` donmada 0 alan açıyor ama ateş hasarı 22,7–29,9 (yeni ~3: seçili iz vuruş / yanma taşımıyor)
- [x] AC10 Güç / maliyet farkı (Python referansı, 4 host × 13 donör × G1–G5 = 260 karşılaştırma, `docs/research/crafting_v3/REPORT.md`): tek donörde **maliyet aynı** (260/260); aşı başına güç: eski +7,65 DPS, en iyi seçim +5,97 (%78), ortalama seçim +3,50 (%46). Çok yetenekli donörlerde (elektrik, taş, meteor, ateş, ışık) en iyi seçim eskinin %51–63'ü; zehir / kan / kovan / mana ~%100; volkan / golem %106 (seçili mini kendi ekini taşıyor). İç içe donörde seçilmeyen dal envantere döner → ücret 80 → 46, toplam 660 → 536 / 890 → 766 mana
- [x] AC11 Derin aşı araştırması bitti (graft_v4, Codex c1; eski bütün-donör aşılarıyla, 930 süreç, 10 tohum; `docs/research/graft_v4/REPORT.md`, ham veri git dışı `tests/artifacts/graft_v4_raw/`): anlamlı kazanç yalnız **derinlik-2 kontrol zincirinde** (`electric{chain:[water3{push:[electric4,ice3]}]}`: sığa göre W10/W15/W20 +1,1 / +0,7 / +0,8 dalga, aynı harcama, geç yola ulaşan düşman her tohumda daha az); derinlik-3 küçük ve koşullu (+0,3 / +0,1 / −0,1); G4/G5 buz parçaları, 4 mini ve ateş alanı ailelerinde düzenli derinlik kazancı yok (mini D3: −0,2 … −1,5 dalga). Sayı değişmedi
- [x] AC12 GPU kabulünde bulunan ve düzeltilen test sorunları: (a) 1440×1080 sise sağ tık (HUD altına düşen kare), (b) Codex'in seçim penceresi UI testi GPU'da hiç koşmamıştı: Esc sonrası yeniden kurulan soket ve açılır pencere içindeki tıklama koordinatı düzeltildi (UI 1080p 115/115, ekran görüntüsü `05_graft_picker.png`), (c) `test_craft` korunum karşılaştırması seçim etiketini yok sayıyor (rün kimliği + grade)
- [!] AC13 21:9 (2560×1080) kamera: W/A/S/D kaydırmada kale ve yol dört yönde de ekrandan çıkıyor, ama iki tuşla çapraz kaydırmada (dünya kuzey ekseni) kale üst kenarda görünür kalıyor (y ≈ 100 px). Düzeltmek ~28 karoluk kuşak ister; kullanıcı "24 kalsın" dediği için değiştirilmedi, test bunu ultrawide'da bilgi olarak yazıyor — karar bekliyor
- [ ] AC14 Seçim penceresi cilası: başlık çubuğu Godot varsayılanı (Penpot taş değil), soket ipucu pencerenin arkasında açık kalıyor
- [x] AC15 Kabul (birleştirilmiş son hâl): **GPU 5 çözünürlük** UI 115/115 ×5, dünya 51/51 ×4 + 2560×1080 50/50 (çapraz kaydırma 3/4 bilgi, AC13); headless 3385/3385; Python 202/202, eşlik 2185 / 171 / 29, monotonluk 0 düşüş; sandbox gerçek sonuç (709,3 gerçek hasar, 13,64 DPS, 71 doğum / 8 ölüm / 0 kaçak); import ve layout temiz

## AD. Seçimi rünün etrafında yap + kapsamlı Penpot tasarım yenilemesi (kullanıcı, 2026-11-02)
Kullanıcı: seçim penceresi ekranın ortasında açılmasın; rünün etrafındaki aşı yuvasına rün sürüklenince **rünün etrafında yeni bir halka** belirsin, seçim oradan yapılsın, craft masasından çıkılmasın. Oyundaki ipuçları, yeni pazar ekranları, paketler vb. için **Penpot'ta kapsamlı tasarım yenilemesi**; Penpot artık düzenli kullanılsın: sayfalar, bol component, token'lar. Loot grade / tier efektleri daha çok hissedilsin, ikonlar daha iyi ve anlaşılır, daha fazla UI VFX.
- [x] AD1 Radyal seçim halkası (`ui/graft_ring.gd`): rün yuvaya bırakılınca masa dairesinin üstünde halka açılır (bırakılan yuvadan büyür), ortada donör, çevresinde yetenekleri (kilitliler mühürlü + G{g}), üzerine gelince ipucu (tetik, katkı, dönecek rünler, ücret), tek tıkla aşılanır; Esc / sağ tık / ✕ / dışarı tıklama iptal, ←/→ + Enter klavye. Merkez pencere (`graft_picker.gd`) kaldırıldı. UI 1080p 116/116, headless 3385/3385. Eksik: her seçenek aynı rün küpünü gösteriyor → yetenek ikonları (AD4)
- [~] AD2 Penpot envanteri + yenileme planı yazıldı (`docs/UI_OVERHAUL.md`): dosyada 2 sayfa, 192 `rcui / *` export board, 2 token seti (~90, kısmen tekrar), yalnız 1 component. Öneri: 8 sayfa (Rehber, Temeller, İkonlar, Componentler, VFX, Ekranlar, Export, Arşiv), birleşik `rc.core` token seti (grade 1–5 base / glow / deep, rarity = aynı merdiven, glow gölgeleri, motion, tipografi), 47 yetenek + 12 statü + 10 pasif ikonu, grade başına artan VFX. **Onaylandı (kullanıcı: "komple başla")**
- [x] AD3 Token'lar: yeni `rc.core` seti (83 token): grade 1–5 base / glow / deep, rarity + tier = aynı merdiven, yüzey / metin / vurgu renkleri (taş paletine referans), tek renk ikon renkleri (`icon.fg*`), 13 rün ailesi rengi (`rune.*`), G2–G5 parlama gölgeleri, tipografi (Cinzel / Noto Serif Display / Noto Sans), motion (120 / 240 / 400 / 900 ms), ikon / yuva boyutları. Sayfalar: 00 Guide, 01 Foundations (loot merdiveni board'u), 02 Icons, 03 Components, 04 VFX, 05 Screens, 06 Export · kits v4–v7 (eski kitler, adlar değişmedi), 98 Legacy; eskimiş v5 board'ları aynı sayfada Archive board'unda (Penpot API sayfalar arası taşımaya izin vermiyor)
- [~] AD4 Component kütüphanesi: **PackTablet** (Kind Passive / Rune × Rarity Common…Legendary = 10 varyant; kullanıcı: "paketler bizim magic stone dizaynımıza benzemiyor" → ilk düz kart atıldı; taş kitin üreticisiyle (`penpot_stone_v4.js` S4) bloklu taş çerçeve, yosun, köşelerde rarity renginde yanan rün taşları, ortada grade ışıklı oyulmuş büyü çemberi + ikon, taş isim levhası, seçim hakkı mücevher noktaları (sunulan / tutulan), mana fiyat levhası; önizleme `docs/ui_overhaul/pack_tablets_v1.png`), **TierBadge** (I–V); kalan: ipucu, tüccar satırı, fiyat etiketi, buton / yuva componentleri
- [ ] AD5 Ekranlar: ipucu, sağdan kayan pazar paneli (kale / gezgin tüccar), paket açma (Balatro tarzı), radyal seçim halkası
- [ ] AD6 Grade / tier hissi: loot ışıması, kenar efektleri, açılış VFX'i (UI shader / animasyon), daha anlaşılır ikonlar
- [ ] AD7 Oyuna aktarım (pull script) + GPU UI testleri
- [x] AD8 **İç içe rün çemberleri (kullanıcı):** uygulandı — craft masası tam genişlikte rün arenası; her dolu yuvanın dışında donörün uydu çemberi (kullanıcı: "ortadaki büyü çemberi stilini koru" → taş disk, kenar, dönen rün çentikleri, iç çember, hexagram; donör rengiyle), yetenekleri kutu (seçilen dışa bakar ve parlar, kilitliler koyu), seçilen yeteneğin aşıları dışarıda daha küçük çemberler; yalnız görsel, büyük yuvalar etkileşimli. Çıktı / Craft / durum arenanın altında; yapı ağacı 150 → 110, açıklama 132 → 104 (envanter 1080p ve 720p'de sığıyor). GPU 5 çözünürlük: UI 116/116 ×5, dünya 51/51; headless 3385/3385. Ekran görüntüsü aracı `tools/craft_nested_shot.gd`. — İstek: craft alanı bir rün arenası; derinleştikçe daha çok büyü çemberi. Buz rünü ortada, çevresinde 5 aşı yuvası; birine Ateş konursa Ateş'in etrafında kendi yetenekleri yine rün çemberi + kutular olarak görünür; o yeteneklerde aşı varsa aşı orada, aşının da aşısı varsa onun etrafında. Etkileşilenler büyük, iç içe olanlar küçük ve yalnız görsel (etkileşimsiz)
- [~] AD9 **İkonlar tek renk (kullanıcı)** + **aile rengiyle tonlama (kullanıcı: "tek renk ama renklendirecek karakter verebiliriz, ayırt edilebilirlik artar")**: 69 tek renk glif (`production/ui_design/icons_v8.py`, 24 px ızgara): 47 yetenek, 12 statü, 10 pasif; önizleme 24 / 48 px + aile renkli; Penpot "02 Icons" sayfasında 69 component (`icon / ability|status|passive / <id>`). 69 glifin hepsi `icon.fg` token'ına bağlı. "Icons · family tint" board'u: 69 kopya, aile renkleri `rune.*` token'larıyla (Ateş bitti; diğer aileler sürüyor — Penpot'ta her token uygulaması ~10 sn/ikon sürüyor ve eklenti arada takılıyor). Kalan: kalan aileler, oyuna aktarım
- [!] AD10 Not (2026-11-02 akşam): kullanıcının PC'si çöktü; kaynağı belirsiz (Deadlock ya da bizim yükümüz). Bundan sonra: aynı anda tek ağır iş, paralel GPU testi / Codex yok, Penpot'a küçük partiler; kullanıcı oyundayken tarayıcı / GPU işleri bekletilir
- [x] AD11 **Paket görsel düzeni (kullanıcı):** "her paketin arka planı aynı, onu export et; adı oyunda render et, ikonu ayrı göster; rün paketi gereksiz (rünler tek tek satılıyor) → kule paketi; her paketin türüne göre ikonu (ör. saldırı hızı pasif paketi, Legendary xx sınıf kule paketi); Balatro gibi tek tek ve paket halinde" → Penpot `PackBack` (yalnız Rarity × 5: taş tablet, rarity rün taşları, oyulmuş çember, boş isim levhası, fiyat yuvası) → `assets/ui/pack_back_<rarity>.png`; yeni ikonlar: 6 tek renk sınıf amblemi (`icon_cl_*`), 6 pasif tema paketi (`icon_pk_passive_tempo|affliction|spread|duration|harvest|wild`, temalar pasiflerin gerçek ailelerinden), 7 kule paketi (`icon_pk_tower_<class>|any`: kule silueti + oyulmuş sınıf amblemi); toplam 88 ikon. Tasarım: `docs/PACKS.md` (boyut = gösterilen / tutulan, kalite = rarity havuzu, iki eksen ayrı)
- [x] AD12 (kullanıcı: "oyuna kur, tüccar UI'ı da hazırla, gezgin ve sabit tüccarlar, mağazalar ve paketler; Codex'leri kullan") — Codex c1 (gpt-6.1-sol) `work/merchants/` (TASK.md: paketler, kule gövdeleri + gövde yükseltme, kale tüccarı + gezgin tüccar (içerik noktaları, keşifle, sınırlı ve süreli stok), sağdan kayan tüccar paneli, Balatro tarzı açılış, kayıt v6, testler; yük için tek Godot süreci, GPU testini Claude koşar). Claude paralelde Penpot'ta tüccar paneli taş tasarımı. Eski not: Paket sistemini oyuna kur (AB7 + AB8): mağazada tek ürün + paket rafı (PackBack + ikon + ad + boyut noktaları + fiyat oyunda çizilir), açılış ekranı (seçenekleri göster, N tut), tema / sınıf havuzları, kayıt, testler; fiyatlar bot ölçümüyle
- [x] AD13 (kullanıcı: "mana stone ile alışveriş yapacağız; tüccarlarla para birimi, paketler de") → paketler, gövde sözleşmeleri, gezgin teklifleri ve temel kuleler mana taşı; rün tekleri mana kalır (Codex'e ek talimat)
- [x] AD14 Penpot tüccar parçaları: `Merchant / panel|header|divider|sign`, `VFX / loot_beam` → `rcuisheet__merchant8` → `assets/ui/merchant_*.png`, `vfx_loot_beam.png` çekildi; Codex panelinin derisine bağlanacak
- [!] AD15 2026-11-03 00:00: kullanıcı oturumu tekrar çöktü (makine açık kaldı, uptime 3 gün); Codex süreci öldü → aynı oturumla devam ettirildi (tek Godot süreci)
- [x] AD16 (kullanıcı: "build tower şeyini kaldırıp kule ve pasif rünler için ayrı bir inventory olabilir") → panelden inşa butonu / inşa modu kalkar; tüccardan alınan temel kule Common gövde eşyası olur; kuleler ve pasif rünler ayrı envanterde, haritaya sürükleyerek yerleştirilir; rün envanteri yalnız rünler — Codex c1 `work/armory/` (ayrı cephanelik ARMORY_SIZE 12 geçici, temel kule tüccar tekli ürünü, sürükle-yerleştir, kayıt v7, try_build bot uyumu) — birleştirildi: headless 4184/4184, GPU UI 144/144 ×5, world 51/51 (2560: 50/50 + INFO); Claude düzeltmeleri: test census cephanelik eşyalarını atlar, temel kule fiyatı mana taşı ikonlu çip

## AE — Tüccarlar, paketler ve kule gövdeleri (2026-11-02, Codex c1)

- [x] AB7 / AB8 / AB9 / AD12 uygulaması: veri güdümlü paketler, gövde yerleştirme/yükseltme, kale ve gezgin tüccar, sağ panel ve açılış sahnesi; v6 kayıt ve v5 geçişi. Fiyatlar geçici; GPU görsel kabulü aşağıda ayrı açık kapıdır.
- [x] Yeni invariant testleri dahil Godot 4074/4074; Python senaryoları ve derleyici eşliği geçti. Tek Godot süreciyle çalışıldı; rendered/gamescope çalıştırılmadı.

- [x] 2026-11-02 ek talimat: tüm paketler, gövde sözleşmeleri ve gezgin ürünler mana taşı; rün tekleri mana. Bot fiyat varsayımları, UI ve testler birlikte güncellendi.

- [!] Görsel kabul Claude’da: beş viewport / EN-TR / sağ panel / açılış animasyonu / sürükleme. Import editör TCP soketinde engellendi (rc=1); dizin kontrolü kopyada `work/` eksik olduğundan durdu (rc=1). Sandbox gerçek çıktı üretti. Ayrıntılar görev `REPORT.md` dosyasında.


## AF — Ayrı cephanelik ve UI inşa modunun kaldırılması (2026-11-03, Codex c1)

- [x] AD16: Rün çantası yalnız rün (24); kule gövdesi/pasif için veri güdümlü cephanelik (geçici 12). Kuleler sekmesi, tüccarda altı Common temel kule, ücretsiz gövde yerleştirme/yükseltme, gerçek roll menzilli önizleme; UI inşa modu ve sınıf seçicinin inşa rolü kaldırıldı.
- [x] Paket rezervasyonu, sözleşme, pasif paketi, sökme, satış ve yükseltme taşmaları cephaneliğe yönlendirildi; kapasite/para reddi atomik. Botların `try_build` API'si ve eski fiyat/roll akışı korundu; pasif indeksleri uyumlandı.
- [x] Kayıt v7: cephanelik ve temel kule seri sayacı; v6/eski geçişte kapasite üstü eşya ve ödenmiş paket rezervasyonu kayıpsız. Geçişin taşan yuvaları kaydırılarak erişilir.
- [x] Tek Godot süreci ve seri kontroller: Godot 4184/4184; Python 12 + 202 + 10 + 13; monotonluk 403/403; derleyici eşliği 2185 + 171 + 29. Sandbox gerçek sonuç üretti; UI/world ve dört bot/aracın kaynak yüklemesi geçti. EN/TR UI anahtarları 243/243 eşit.
- [!] Beş viewport GPU UI/world kabulü Claude'da; görev talimatıyla rendered/gamescope çalıştırılmadı. Import editör TCP soketi yüzünden rc=1; dizin kontrolü görev kopyasında `work/` yokluğunda rc=1. Tam rapor: `work/armory/REPORT.md`; inceleme yaması: `work/armory/armory.diff` (ana kopyaya taşımak Claude'un işi).

## AF — Oyun testi geri bildirimi: UI / QoL / mekanik (kullanıcı, 2026-11-03)

Kullanıcı: "UI geliştirmeleri çok önemli, QoL özellikleri çok önemli; hepsini TODO'ya liste olarak ekle, görev patlatması yap; bu konularda detaylıca çalış."

### AF-A Mekanik / sinyal
- [x] AF1 Kulenin üstünde hangi rünün tetiklendiğini gösteren rozet sistemi (`ui/graft_badges.gd`) kaldırılsın (kullanıcı: "gerek yok")
- [!] AF2 Kullanıcının kaydı (v7, seed 54776, dalga 5): `ice4{freeze:[fire3:fire_trail{fire_trail:[ice2:chill]}]}` — hedef: "birini dondur → donunca ateş izi → ize değen yavaşlar → tekrar eder, ilerleyemeden yanarak grup halinde ölür"; yapılamadı. Sandbox ölçümü (52 sn, paket 4): Ice G4 tek başına 2 öldürme / 14 kaçak; kombo 2 / 14 — **fark yok**: 2 donma, 2 iz, 16 iz tiki, toplam 3,47 ateş hasarı. Nedenler: donma aynı düşmana 4 soğuk ister (kalabalıkta dakikada 1–2 donma); iz 1 sn, r 0,35 karo, 0,2 ateş/sn, karo dışı ICD 2 sn; izdeki yavaşlatma %18 / 1,8 sn ve soğuk eklemez (döngü kapanmaz). Denge / mekanik değişikliği kullanıcı onayı bekliyor (seçenekler raporda)

### AF-B Sağ menü, craft, envanter akışı (QoL)
- [x] AF3 Sağ panel kapatılabilir / açılabilir olsun (kısayol + buton); kapalıyken tüm ekran dünya, kamera kaydırılmaz
- [x] AF4 Craft çıktısı doğrudan envantere düşsün (ayrı "Craft" tıklaması / çıktı yuvası kaldırılır ya da otomatik)
- [x] AF5 Craft iptali: X ikonu yerine açık "İptal" butonu; masadaki rünü / aşıyı envantere sürükleyince de söküp geri koysun (sürükle = iptal)
- [x] AF6 Tüccardan alınan şey tek tıkla doğru envantere (rün → rün çantası, kule / pasif → cephanelik); şu an "envantere kadar bir sürü tık"
- [x] AF7 Mana dükkânı ile mana taşı dükkânı ayrı: rünler (mana) eskisi gibi craft sayfasında; kuleyle ilgili her şey (kule, gövde, pasif, paket; mana taşı) tüccarlarda

### AF-C Kartlar, ipuçları, okunabilirlik
- [x] AF8 Kart / ipucu katman sıralama hatası: açıklamalar başka öğelerin altında kalıyor, okunmuyor (z-order / overlay)
- [x] AF9 Kule statları anlaşılır olsun: "attack" / "power" → "Saldırı hızı ×1,05", "Hasar ×1,02", "Menzil +0,36" (birim ve anlamıyla, EN/TR)
- [x] AF10 Tüccar ürünlerinde tür hemen anlaşılsın: kule mi, pasif rün mü, paket mi (tür rozeti / çerçeve / başlık); gezgin tüccardaki yatay butonlar ile kale tüccarındaki kare butonlar tek ortak "ürün kartı" bileşenine
- [x] AF11 Menü ikonları da yeni tek renk ikon sistemine (icons_v8 / Penpot "02 Icons") uysun: sekmeler, butonlar, ayarlar, hız, kapat vb. — 27 tek renk UI glifi (`icons_v8.py` "ui/*": kale, kule, craft, düşman, çıkış, kaydet, yükle, dükkân, uyarı, bağ, dişli, kum saati, kilit, mana, mana taşı, genişlet, menü, kapat, oklar, daralt, duraklat, oynat, hız, incele, sök, sat) → Penpot "02 Icons" `icon / ui / *` (token: icon.fg, mana / manastone) → `rcuisheet__ui8` → `assets/ui/icon_*.png` (48 px tasarım); buton glifleri buton mürekkep rengini alır; GPU doğrulaması Codex birleşmesinden sonra

### AF-D Kamera, dünya
- [ ] AF12 Daha çok uzaklaşabilme (zoom-out sınırı artsın; performans ölçülsün)
- [ ] AF13 Gezgin tüccarı bulmak çok zor: keşfedilince haritada / ekran kenarında işaret, mesaj, mini ok; ilk keşifte kamera yönlendirmesi ya da bildirim
- [ ] AF14 Düşman dalgaları: büyük üst üste binen gruplar yerine daha küçük ama kalabalık, yolda yan yana sıkışık yürüyen ve iç içe geçmeyen düzen (ayrışma / şerit)

### AF-E UI tasarım yenilemesi (Penpot, detaylı)
- [ ] AF15 Menülerin yeri ve düzeni baştan: hangi bilgi nerede, ne zaman açık (bilgi mimarisi taslağı Penpot "05 Screens")
- [ ] AF16 Paketler kötü duruyor: paket tableti, açılış kartları (ikon ile zemin aynı renk, okunmuyor) yeniden tasarım
- [ ] AF17 Gerilmiş çerçeveler: 9-slice olmayan / yanlış gerilen çerçeveleri bul ve düzelt (tüccar paneli taş blokları, kartlar)
- [ ] AF18 Çok daha fazla UI elemanı tasarla: ürün kartı, fiyat etiketi, tür rozeti, ipucu, buton durumları, sekme, panel başlığı, boş yuva, kapat / iptal, bildirim

- [x] Codex c1 QoL görevi: AF1 ve AF3–AF10 görev kopyasında uygulandı; Git komutu kullanılmadı. Godot 4263/4263 (QoL dosyası 84/84); Python 12 + 202 + 10 + 13, monotonluk 403/403, eşlik 2185 + 171 + 29 geçti. Yeni CPU kontrolleri doğrudan craft, atomik dolu çanta reddi, İptal/sürükleme, tek alış hedefleri, gerçek animasyonla tut-1/tut-2 otomatik paket, ödenmiş paket koruması, ayar ve yerleşimi kapsıyor.
- [!] QoL görsel kabulü Claude’da: beş viewport EN/TR UI/world, gerçek fare sürüklemesi, uçuş/parlama ve tooltip üst katman kontrolleri GPU’da çalıştırılmadı. Sandbox 52 sn gerçek ölçüm üretti; import TCP editör soketinde rc=1, dizin denetimi görev kopyasında work/ yokluğunda rc=1. İnceleme: work/qol/REPORT.md ve qol.diff.
- [x] AF-QoL birleşmesi (Codex c1, 2026-11-03): headless 4263/4263, GPU UI 170/170 ×5, world 51/51 (2560: 50/50 + INFO); Claude düzeltmesi: yapı ağacı gösterilince craft kaydırması ağaca iner (5 GPU hatası)

### AF-F Kullanıcı düzeltmeleri (2026-11-03, QoL sonrası)
- [ ] AF19 Tüccardaki X (kapat) gereksiz → kaldır
- [ ] AF20 Üstte kenar boşluğu: bazı öğeler üst dekoratif çerçeveyle (yosun / taş) çakışıyor
- [!] AF21 (yerine AG geçti) Tüccar sağ paneldeki sekmelerden biri olsun (kayan ayrı panel yerine sekme); gezgin tüccara tıklayınca da aynı sekme o tüccarın stoğuyla açılır
- [!] AF22 (yerine AG geçti) Menü sekmesi kalksın; menü ekranın sağ üstünde bir buton (zaten oyunu durduruyor)
- [!] AF23 (yerine AG geçti) Kule envanteri (cephanelik) rün envanterinin altına, envanter bölümüne; "Kuleler" sekmesi "Tüccar" sekmesine dönüşür; rün tek satışları (mana) da tüccar sekmesine taşınır

## AG — UI yenilemesi v2: oyun alanını serbest bırak (kullanıcı, 2026-11-03)

Kullanıcının yapıştırdığı yön (özet): sürekli açık sağ panel kalksın, rün envanteri ve armory gerektiğinde açılan çekmece; kule eylemleri kulenin çevresinde, ayrıntı yalnız istenince; crafting ayrı ve geniş bir rün tezgâhı (donör sürüklenirken olası bağlantılar aydınlanır, seçilen yetenek ağacı önizlenir, geçersiz bağlantılar açıkça görünür, craft sonucu otomatik envantere); tüccar vitrin gibi (kule gövdesi / pasif / paket farklı siluetli kartlar; fiyat, satın alma ve gideceği envanter tek bakışta); paket açılışı küçük bir ritüel (mühür kırılır, kartlar sırayla, nadirlik ses + kısa animasyon + kart davranışıyla, seçimde kıyaslama kolay); VFX etkileşim geri bildirimi (graft kurulunca çizgiden enerji akışı, craftta rünler merkeze çekilir, satın almada taş parıltıyla ilgili yuvaya gider; sürekli parlayan değil, eyleme tepki veren ekran).

Kullanıcının ek notları:
- [ ] AG1 Paket kartlarında, ışıklarda, köşelerde dekorasyonla çakışma var (kartlar / çerçeve köşe taşları / yosun)
- [ ] AG2 "Add a rune to an ability" ipucu yazısı kalksın
- [ ] AG3 İki tane Cancel butonu var → tek
- [ ] AG4 Craft + Cancel toplam genişliği panel genişliğine eşit; sağdaki boşluk gereksiz
- [ ] AG5 Rün fiyatları ayrı bir bedel rozetiyle (badge), daha kompakt; genel dekorasyon havası korunur
- [x] AG6 İpuçları önce yeteneğin **kendisi ne yaptığını** anlatsın (ör. Ateş İzi: tetik + aşı davranışı değil, önce kendi etkisi), sonra aşı davranışı; dil daha iyi
- [x] AG7 Kullanıcının kaydı: Kovan ısırığına Volkan aşıladı, "her yerde sürekli volkan doğar" sandı, olmadı — açıklama aşıdan doğan çağırmanın sınırlarını (aynı anda kaç tane, ne sıklıkla, ömür / ICD) açıkça söylemeli
- [x] AG8 PoE2 gibi renkli anahtar kelimeler (keyword) açıklamalarda; **Alt basılı tutunca** ipucu kilitlenir, fare içinde gezdirilip anahtar kelimelerin üstüne gelince iç içe yeni bilgi panelleri açılır
- [x] AG9 Menü sekme olmasın; ekranın sağ üstünde buton, ortada açılan modal (oyunu durdurur)
- [x] AG10 Kule oyun içi UI'ı kötü: Inspect butonu gereksiz (sol alttaki inceleme paneli zaten otomatik açılıyor); tıklayınca rün çıkar / sat / pasif ekle eylemleri kulenin **altında** görünsün; kule adı üstte gereksiz (incelemede zaten var)

Yeniden tasarım görevleri (Penpot önce, kullanıcı onayıyla uygulama):
- [~] AG11 Bilgi mimarisi + ekran taslakları (Penpot "05 Screens"): serbest oyun alanı HUD'u, envanter / armory çekmecesi, kule bağlam eylemleri, menü modalı — S1 + S2 hazır (`docs/ui_overhaul/v8_s1_play.png`, `v8_s2_inventory.png`): koyu taş yüzlü paneller (kullanıcı: "krem yerine daha koyu"), sağ üstte yatay kompakt sekmeler Envanter I / Tezgâh C / Tüccar B + menü, altında eskisi gibi sağ panel; Envanter sekmesi kaydırmasız: Rünler 8×3, Kuleler, Pasifler (cephanelik 12 ortak); alt dock ve dış çerçeve kaldırıldı
- [!] AG17 (kullanıcı vazgeçti, 2026-11-03: "dış birleştirme yapmadan önceki hale dönüyoruz") (kullanıcı çizimi, 2026-11-03): oyun ekranı dış sınırda **kale duvarı çerçevesiyle** çevrilir; bütün UI'lar bu duvara birleşik çıkıntılar (sol üst kaynaklar, üst orta geniş bant dalga çubuğu, sağ üst menü çentiği, kalın sol duvar, sol alt büyük blok kule kartı, alt orta-sağ yükselti dock); sağ menü / craft / tüccar açılınca sağ duvardan birleşik, sol üstü basamaklı taş köşeli uzun panel kayarak çıkar. Şimdilik yalnız 1920×1080; kullanıcı "tamam" deyince diğer çözünürlükler
- [!] AG18 (vazgeçildi, AG17 ile birlikte geri alındı) (kullanıcı referans görseli, 2026-11-03): **stil bire bir bu referans**: yuvarlatılmış yumuşak açık lavanta-gri taş çerçeve, sarmaşık / yapraklar köşelerde, mavi kristal süsler, koyu lacivert-arduvaz iç paneller, koyu hap şeklinde kaynak çipleri, krem butonlar, parlayan açık mavi birincil buton (Craft), yuvarlak dostane yazı; referansın **yerleşimi yanlış**, bazı şeyler eksik / fazla, **kenarlar çok kalın, oyun alanı çok küçük** → yerleşim AG17 kale çerçevesi çizimi, ince kenarlar; diğer açılardan daha cozy / cute; bütün taş dekorasyonları bu tarza geçer. Önce stil kartı (bileşen kiti) onayı, sonra S1
- [~] AG19 (kullanıcı, 2026-11-03): Envanter ile Tezgâh sekmesi **tek** olsun ("Craft"), kolay craft için envanter altta; üstünde öncekinden daha güzel, daha VFX'li, daha hisli, büyü dekorasyonlu tezgâh (katmanlı büyü çemberleri, parlayan ana rün, halkadaki yetenek yuvaları, aşılar uydu çemberlerde enerji çizgisiyle, sürüklerken geçerli yuvalar altın / geçersizler sönük kırmızı, renkli anahtar kelimeli tarif satırı, tam genişlik Craft + İptal); sekmeler: Craft C · Tüccar B · menü — S2 güncellendi (`docs/ui_overhaul/v8_s2_craft.png`): kullanıcı "önceki rün alfabesi tarzı iyiydi, daha sert / ağır, neon basılmış gibi durmasın" → oyunun rün-alfabe çemberi korunarak oyulmuş: kalın taş blok çember, oyulmuş rün harfleri (gölge oluk + soluk çizgi), ince heksagram, kare taş yuvalar (geçerli hedef altın kenar, kilitli sönük), merkezde taş kaide üstünde ana rün, aşı uydusu oyulmuş kanal + rün harfli mini çember; parlama / yıldız tozu yok; altında tarif satırı, tam genişlik Craft + İptal, Rünler 8×3, Cephanelik (Kuleler / Pasifler satırları); kaydırma yok, panel 604×953
- [~] AG20 (kullanıcı, 2026-11-03): Tüccar sekmesi; paketler, kartlar ve tekli ürünler daha iyi; görseller okunur ve atmosferik; **kart ve paketler modüler** (her kombinasyon üretilebilsin): tür başına silüet (kule = kemerli kart, pasif = yuvarlak madalyon, paket = mühürlü taş tablet, rün = küçük karo), nadirlik / kalite taş, kenar ve köşe noktalarıyla (neon yok), ortak parçalar (fiyat rozeti mana / mana taşı, hedef etiketi rün çantası / cephanelik, tükendi / kilitli kaplaması), Penpot bileşen varyantları (Tür × Nadirlik) — kullanıcı "çok roundy, daha stonish, gem vs." → v2: blok taştan sivri pencere kule kartı (kilit taşında kesik değerli taş), sekizgen taş pasif plaketi (köşe derzleri, kademe I–V), blok çerçeveli paket tableti (demir şerit + perçin + kesik taş mühür, sekizgen ikon penceresi, yosun), pahlı rün karosu; epic / legendary metal köşe braketleri; Penpot "03 Components" › "Kit v8 · merchant cards": Card / Tower (Rarity ×5), Card / Passive (Tier ×5), Pack (Quality ×5) bileşenleri, katmanlar icon / name / detail / tier / size — kullanıcı düzeltmesi: nadirlik renkten anlaşılır, "Common / base tower" yazısı yok; fiyat kartın üstünde oyulmuş fiyat yuvasında; kuleler 3×2 iki sıra; kartta statlar (saldırı hızı, hasar, menzil); Tüccar paneli Craft paneliyle aynı genişlik (604); aynı kurallar paket, pasif ve rün kartlarına da (kullanıcı: "bu değişiklikleri paket, pasif, rün için de uygula") — S3 hazır (`docs/ui_overhaul/v8_s3_merchant.png`): Tüccar paneli 604 geniş, kaydırmasız: Kuleler 3×2 (kartta saldırı hızı / hasar / menzil, ad levhası, fiyat yuvası), Paketler 4 (göster / tut demir şeritte, fiyat yuvası), Rünler 13 (mana, 2 sıra); bileşenler v3: Card / Tower (Rarity), Pack (Quality), Card / Passive (Tier; efekt satırı gerçek değerlerden), Card / Rune
- [~] AG21 (kullanıcı, 2026-11-03): pasif kart özellikleri taşmasın → kule kartı gibi metin penceresi (etki satırları); craft arayüzü daha iyi olmalı: "çok roundy oldu, ağırlık derken taş demiyorduk, daha magic hissi" → yuvarlak taş halka yerine köşeli kutsal geometri (sekizgen rün bandı, oktagram, elmas yuvalar), oyulmuş rünlerde yumuşak ışık (neon değil), sakin büyü parçacıkları — yapıldı: Card / Passive v4 (kule kartı gövdesi + sekizgen madalyon, Tier satırı, 3 etki satırı etiket / değer, taşma yok); Craft arenası v3 (köşeli büyü geometrisi: sekizgen çift bant arasında yumuşak ışıklı rün alfabesi, oktagram, merkezde elmas kaide, elmas yuvalar, aşı için ışıklı bağ + sekizgen mühür, sakin zerreler; taş halka yok). Önizlemeler `v8_s2_craft.png`, `v8_s5_ritual.png`
- [ ] AG12 Geniş rün tezgâhı ekranı (crafting deneyimi): bağlantı aydınlatma, yetenek ağacı önizlemesi, geçersiz bağlantı gösterimi, otomatik envantere gidiş
- [~] AG13 Tüccar vitrini: siluetle ayrışan kart aileleri (kule gövdesi / pasif / paket / rün), fiyat rozeti, hedef envanter işareti — S3 kale + S4 gezgin tüccar (`v8_s3_merchant.png`, `v8_s4_traveling.png`): 2 sözleşme (epic / legendary, statlar gerçek roll aralığında), large / mega paketler, "Sold" ve "armory full" kaplama bileşenleri, ayrılma süresi başlıkta
- [~] AG14 Paket ritüeli: mühür, sıralı açılış, nadirlik sesi + animasyon + kart davranışı, kıyaslama düzeni — S5 (`v8_s5_ritual.png`): karartılmış dünya, mührü kırık paket, 4 büyük pasif kart yan yana (kıyas için "fits …" satırı), seçili kart altın kenar, legendary kartın ardında sakin ışınlar, Keep / Keep nothing, zamanlama ve ses notu (oyuna uygulanacak). Not: ritüelde fiyat yuvası boş görünüyor; oyunda "fits" bilgisi oraya taşınabilir
- [ ] AG15 Etkileşim VFX'i: graft enerji akışı, craft çekimi, satın alma parıltı uçuşu (sürekli parlama yok)
- [~] AG16 Uygulama (taslak onayından sonra): çekmece HUD, tezgâh, vitrin, ritüel, VFX; beş çözünürlük GPU kabulü — kullanıcı "Build" (2026-11-03): önce Penpot `kit8` sayfası (koyu panel 9-dilim, sekmeler, butonlar, fiyat rozeti / yuvası, kart çerçeveleri nadirlik başına, paketler, rün karosu, satıldı damgası, arena tabanı, elmas yuvalar, aşı mührü) → `assets/ui`; sonra Codex: HUD v8 (S1–S5), yalnız 1920×1080 öncelikli

AG6–AG10 uygulama kaydı (Codex c2, 2026-11-03): önce kendi etki açıklaması, gerçek aşı/çağırma sınırları, 41 kavramlık EN/TR sözlük ve Alt-kilitli iç içe ipuçları, merkez menü ve kule altı Rün çıkar/Sat/pasif yuvaları uygulandı. Mekanik spec ve Python değişmedi. Başsız kabul 5214/5214 (yeni dosya 951/951); Python ve gerçek sandbox sonucu yeşil. AG8–AG10 görsel kabulü için [~]: güncellenmiş GPU matrisi Claude tarafından çalıştırılacak. Import kontrolü sandbox TCP soketi engeliyle, düzen kontrolü görev kopyasında üretim/work/_build klasörleri bulunmadığı için host kapısıdır; geçiş sayılmadı. Ayrıntılar görev REPORT.md dosyasında.
