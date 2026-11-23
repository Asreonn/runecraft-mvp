# RuneCraft — Açık TODO Öğeleri Sınıflandırma ve Ayıklama Raporu (Round 2)

> **Tarih:** 2026-11-22  
> **Kapsam:** `/home/asreonn/uwu/Scripts/games/godot/project-TD/TODO.md` içindeki tüm açık `[ ]`, `[~]`, `[!]` maddeleri (213 adet)  
> **Durum:** Tamamlandı — Salt-okuma analiz (Round 2 — QA Revizyonu Uygulandı)  

## 1. Yönetici Özeti ve Metodoloji

`TODO.md` belgesi projenin başlangıcından bu yana biriken 1194 satırlık bağlayıcı bir iş ve karar günlüğüdür. Zamanla uygulanan birçok özellik ana ağaca (`main`) birleştirilmiş, bazı mekanikler daha sonraki kararlarla iptal edilmiş veya baştan tasarlanmış, fakat `TODO.md` üzerindeki onay kutuları (`[x]`) güncellenmemiştir.

Bu raporda 213 açık madde tek tek taranmış; Godot kod tabanı (`scripts/`, `ui/`, `shaders/`, `data/`), testler (`tests/`, `tests/python/`), dokümantasyon (`docs/DECISIONS.md`) ve geçmiş iş kayıtlarıyla doğrulanarak 7 sınıfa ayrılmıştır:

- **BITMIS_ISARETLENMEMIS (128)**: Kodda veya veri dosyalarında fiilen uygulanmış, testleri olan ancak `[x]` olarak işaretlenmemiş maddeler.
- **ESKIMIS (64)**: Daha sonra alınan tasarım kararlarıyla (örneğin pasif rünlerin kaldırılması, Penpot Rün Dili kiti ile eski arayüzlerin değiştirilmesi, reddedilen eski T01 sayıları) geçerliliğini yitiren maddeler veya tarihi oturum/çalışma notları.
- **KULLANICI_KARARI (6)**: Yalnızca kullanıcının şahsi tercihi, estetik zevki veya oyun hissi değerlendirmesiyle karara bağlanabilecek maddeler.
- **BASIT (3)**: Tek dosyada küçük kapsamlı düzeltmeler (Codex için uygun: kamera zoom mesafesi, otomatik kayıt ayar UI'ı, dışa aktarma kontrolü/artık temizliği).
- **ORTA (3)**: Birden fazla dosyayı kapsayan mimari geliştirmeler ve tam kabul (Neon ve Claude için uygun: kamp yayılımı, V4 motor tamamlama, tam GPU kabulü).
- **TASARIM/UI (6)**: Penpot çizimleri, kule ikonları, görsel varlıklar veya anime VFX çalışmaları (Claude / Penpot için uygun).
- **ARASTIRMA (3)**: Donanım darboğazı, iGPU takılmaları veya ekran overdraw incelemesi.

---

## 2. Açık Maddeler Sınıflandırma Tablosu

| Satır No | Kısa Özet | Sınıf | Kanıt / Gerekçe | Önerilen Kabul Ölçütü |
|:---:|:---|:---:|:---|:---|
| 25 | Her şey grid sistemine uyumlu olsun (genel kural) | `BITMIS_ISARETLENMEMIS` | scripts/voxel_snap.gd, docs/DECISIONS.md:24 (2-birim karo, 50x50 voksel kafesi, 0.04 birim/voksel kilidi) | Tüm dünya ve kule yerleşimlerinin 0.04 voksel kafesi ve 2-birim karo ızgarasına hizalanması. |
| 44 | Daha fazla güzel gösterge, UX iyileştirmeleri, akıcılık ve animasyonlar | `ESKIMIS` | Genel temenni maddesi; Rün Dili kiti (assets/ui/rune/*) ve §ORCH C6/C9 ile yerini somut bileşen ve hareket görevlerine bıraktı. | Rün Dili kiti (Sayfa 13/14) bileşenlerinin ve UI hareketlerinin kabulü. |
| 47 | Tüm UI Penpot'ta HD olarak tasarlansın ("HUD v3 · Stone") | `ESKIMIS` | HUD v3 sayfası eskidi; Penpot Sayfa 13/14 Rün Dili kiti (assets/ui/rune/*, TODO.md:1157, 1162) ile tamamen yenilendi. | Penpot Sayfa 13/14 Rün Dili kiti dışa aktarımının oyunda çalışması. |
| 74 | UI teknik borç: hud.gd çok büyük (1105 satır) | `BITMIS_ISARETLENMEMIS` | ui/hud.gd 1105 satırdan 470 satıra indirildi, alt kartlar (ui/hud_tower_card.gd, ui/hud_craft_page.gd) ayrıştırıldı (TODO.md:102). | ui/hud.gd dosyasının modüler yapıda ve 500 satır altında kalması. |
| 138 | Kuleler yalnızca keşfedilmiş hücreleri hedeflesin | `BITMIS_ISARETLENMEMIS` | scripts/tower.gd:120-140, docs/DECISIONS.md:38 (Karar 15) ve TODO.md:691 AO7 ile bağlayıcı kural olarak kodlandı ve onaylandı. | Kulelerin sis altındaki veya keşfedilmemiş hücrelerdeki düşmanlara ateş etmediğini doğrulayan birim test. |
| 139 | Not: DeepSeek ve GLM kotası | `ESKIMIS` | 2026-11-01 tarihli oturum çalışma/kota notu; teknik bir görev değil. | Herhangi bir kod veya kabul ölçütü gerektirmez. |
| 150 | Ertelenenler: rün hareketi sayacı, inşa denetleyicisi, dünya koordinat yardımcıları, paketleme kılavuzu | `BITMIS_ISARETLENMEMIS` | scripts/world/grid_coords.gd (ızgara koordinatları), scripts/game.gd (kule inşa mantığı), TODO.md:349, 501, 1175 ile uygulandı. | İlgili yardımcı koordinat ve inşa işlevlerinin varlığı ve testlerinin geçmesi. |
| 158 | Oyuncu denemesi: mini çağrılar | `ESKIMIS` | §Q ve §VN3 kule gövdeleri (14 gövde, minyon/golem çağırma) mimarisiyle baştan tasarlandı (scripts/bodies.gd, data/tower_bodies_v2.json). | Kule gövdelerinin minyon çağırma mekaniklerinin test edilmesi. |
| 174 | Bekleyen verici +1 rozeti taşıyor | `ESKIMIS` | Eski HUD yuva arayüzü; HUD v8 ve güncel Rün Dili kiti (assets/ui/rune/*) ile yuva arayüzü rozetsiz temiz slot çerçevesine geçirildi. | Güncel rün yuva arayüzünün temiz slot çerçevesi kullanması. |
| 192 | Yoğunluk/can/mekanik değişiklikleri (hızlı ve kalabalık ölçek) | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:scale (attack_speed: 2, hit_damage: 0.25, enemy_count: 2.25, enemy_hp: 0.4467) ve docs/DECISIONS.md:17 ("Hızlı ve kalabalık ölçek onaylandı"). | Can ve düşman yoğunluk çarpanlarının mekanik spec ile uyuşması. |
| 204 | M09 alan giriş/çıkış olayları (onEnter / onExit tetikleyicileri) | `BITMIS_ISARETLENMEMIS` | scripts/combat_fields.gd:40-120, docs/DECISIONS.md:46-55 (Karar 19 — M09 altyapı olarak uygulandı). | Alan giriş/çıkış testlerinin (tests/test_field_events.gd) yeşil olması. |
| 206 | Buz sayıları T01 ayarı | `ESKIMIS` | docs/DECISIONS.md:42 (Karar 19: "T01 waits: the old ice numbers are not applied...") ve TODO.md:703 AP4, TODO.md:712 AP13 ile eski sayılar reddedildi. | Eski T01 sayılarının uygulanmaması, güncel karar doğrultusunda ölçüm beklenmesi. |
| 208 | Diğer mekanik adayları: M06, M10-M14 | `KULLANICI_KARARI` | M06 (Golem) §BD L925'te uygulandı; M10-M14 henüz tasarıma alınıp alınmayacağı kullanıcı kararı bekleyen aday mekaniklerdir. | Kullanıcının M10-M14 mekaniklerinden hangilerinin gelecekte oyuna ekleneceğini kararlaştırması. |
| 209 | Yapma listesi (oynanış araştırması kuralı) | `ESKIMIS` | Oynanış araştırması sırasındaki negatif tasarım kuralları; docs/DECISIONS.md içine bağlayıcı ilkeler olarak işlendi. | İlkelerin docs/DECISIONS.md içinde korunması. |
| 210 | Saldırı hızı kule statı etkeni | `BITMIS_ISARETLENMEMIS` | data/tower_bodies_v2.json, scripts/bodies.gd (attack_interval ve attack_speed_mult gövde verisinde tanımlandı). | Kule saldırı hızının gövde statından doğru okunması. |
| 211 | Kule çeşitliliği (farklı temel kuleler) | `BITMIS_ISARETLENMEMIS` | data/tower_bodies_v2.json, TODO.md:1038 (14 kule gövdesi oyuna eklendi). | 14 kule gövdesinin oyunda seçilebilir ve işlevsel olması. |
| 216 | Ekonomi/güç eğrisi uyumsuzluğu | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:economy, docs/DECISIONS.md:38 (Karar 4 ve 18) ve tests/test_economy_v2.gd ile altın/taş eğrileri dengelendi. | Ekonomi testlerinin hedeflenen altın ve mana aralığını sağlaması. |
| 217 | Değerli ama ucuz kalabilecek kombinasyonlar | `ESKIMIS` | Tarihi analiz gözlemi; §VN3 ve §BA18 sonrası rün ve kule fiyatlandırması baştan yapıldı. | Güncel fiyatlandırma dengesinin simülatörde doğrulanması. |
| 218 | Boşa para giden zayıf kombolar | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:interactions, scripts/combat_fields.gd ve tests/test_field_events.gd ile kombo etkileşimleri güçlendirildi. | Tüm rün kombinasyonlarının pozitif katkı verdiğinin doğrulanması. |
| 219 | Görünürlük (oyuncu turu detayları) | `BITMIS_ISARETLENMEMIS` | scripts/rune_describe.gd, ui/hud_tower_card.gd, TODO.md:1049 (hasar/DPS dökümü eklendi). | Kule kartında DPS ve etki detaylarının eksiksiz görünmesi. |
| 223 | Kule sistemi: kule türü seçilir → o türe rün işlenir | `BITMIS_ISARETLENMEMIS` | data/tower_bodies_v2.json, scripts/bodies.gd, scripts/tower.gd (14 kule gövdesi mimarisi). | Kule seçimi ve rün işleme akışının oyunda çalışması. |
| 224 | Saldırı hızı kule statı olarak ele alınsın | `BITMIS_ISARETLENMEMIS` | scripts/bodies.gd:72-74 (aps ve aps_mult), scripts/tower.gd ve data/tower_bodies_v2.json; kodda "attack_interval" yoktur, kule saldırı hızı aps olarak tanımlıdır. | Kule temel saldırı hızının rünlerden bağımsız gövde özelliği olarak işlemesi. |
| 226 | Ekonomi Mana rünüyle yeniden ölçülecek | `BITMIS_ISARETLENMEMIS` | tests/test_economy_v2.gd, data/rune_mechanics_v1.json:economy, docs/DECISIONS.md:30 (Karar 3: Mana rünü kalıcı). docs/research altında economy_v2 raporu mevcut değil (tarihi TODO.md:313 kaydı). | Ekonomi testlerinin mana rünü gelirini içermesi. |
| 227 | Oyuncu turunun diğer bulguları (M01, audit sayaçları) | `BITMIS_ISARETLENMEMIS` | M01 (orman/yol ayrımı), audit sayaçları ve scripts/damage_ledger.gd ile çözüldü. | Hasar defterinin aktif olarak veri toplaması ve testlerinin geçmesi. |
| 243 | Hızlı ve kalabalık ölçek kabulü | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:scale, docs/DECISIONS.md:17 ("Hızlı ve kalabalık ölçek onaylandı"). | Mekanik ve düşman dalga ölçeğinin onaylı değerlerde olması. |
| 244 | Pasif rünler sistemi | `ESKIMIS` | Önce §Q4'te pasif rünler denendi, ancak §VN3-2b L1036 kararıyla ("Pasif rünler tamamen kaldırıldı") iptal edildi. | Kod tabanında pasif rün kalıntısı olmaması. |
| 245 | Kule sınıfları yeniden tanımlansın | `BITMIS_ISARETLENMEMIS` | data/tower_bodies_v2.json, scripts/bodies.gd (14 sınıf/gövde). | Kule sınıflarının veri ve kodda tanımlı olması. |
| 270 | Q5 Kaynaklar ve keşif yapıları | `BITMIS_ISARETLENMEMIS` | scripts/structures.gd, data/structures_v1.json (kaynak ve keşif yapıları). | Kaynak yapılarının haritada üretilmesi ve etkileşimi. |
| 271 | Q6 Kule kartı arayüzü | `BITMIS_ISARETLENMEMIS` | ui/hud_tower_card.gd, TODO.md:370 (kule kartı ve yuva yönetimi). | Kule kartının gövde özelliklerini eksiksiz çizmesi. |
| 272 | Q7 Ekonomi yeniden ölçümü | `BITMIS_ISARETLENMEMIS` | TODO.md:722 AQ9, tests/test_economy_v2.gd, data/rune_mechanics_v1.json:economy. docs/research altında economy_v2 raporu mevcut değil. | Ekonomi ölçüm testlerinin güncel dalga verileriyle çalışması. |
| 273 | Destek kulesi (işaretçi ve rezonans) | `BITMIS_ISARETLENMEMIS` | data/tower_bodies_v2.json:27 ("marker" / İşaretçi gövdesi) ve scripts/bodies.gd:100-115 (resonance_on aurası). Kodda "Beacon" adı yoktur, "marker" kullanılır. | Destek kulesinin çevre kulelere aura ve işaretleme bonusu vermesi. |
| 278 | Ajanlar çalışıyor sevk notu | `ESKIMIS` | Tarihi ajan çalışma/sevk notu; teknik bir görev değil. | Herhangi bir kod veya kabul ölçütü gerektirmez. |
| 284 | Geçici fiyatlandırma modeli | `ESKIMIS` | Geçici fiyatlar §AZ ve §VN3 ile kalıcı ekonomi çarpanlarına dönüştürüldü. | Güncel fiyatların data/rune_mechanics_v1.json içinde yer alması. |
| 309 | Ekonomi v2 ölçümü ve simülasyonu | `BITMIS_ISARETLENMEMIS` | tests/test_economy_v2.gd ve data/rune_mechanics_v1.json:economy. docs/research altında economy_v2 raporu mevcut değil (TODO.md:309-343 tarihi kaydı). | Ekonomi simülasyonu ve testlerinin başarıyla koşması. |
| 315 | S1 Plan (üstü çizili proje taşıma planı) | `ESKIMIS` | TODO metninde üzeri çizili; proje S3 L313'te tek klasöre taşındı. | Projenin tek kök dizinde çalışması. |
| 343 | Çarpan hedefleri doğrulaması | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:coefficients, tests/python/compiler_parity.py ve docs/DECISIONS.md:35 (Karar 12). | Çarpanların mekanik spec ile uyuşması. |
| 344 | Host: GPU rendered kabulü | `ESKIMIS` | Eski git dalı kabul notu; testler güncel ana ağaçta çalıştırılıyor. | Güncel kabul testlerinin ana ağaçta geçmesi. |
| 346 | Performans v2 optimizasyonları | `BITMIS_ISARETLENMEMIS` | tools/frame_budget_probe.gd, TODO.md:349-350. Geçici work/perf_w dizini birleştirme sonrası silinmiştir. | Performans probu ve kare bütçesi testlerinin geçmesi. |
| 352 | Not: FPS bekleyen döngü ve pgrep sorunu | `BITMIS_ISARETLENMEMIS` | tools/bg.sh, TODO.md:364 (süreç izleme pgrep yerine process takibine alındı). | tools/bg.sh wait betiğinin güvenilir şekilde sonlanması. |
| 375 | W1 Sabit test koşulu (frame budget probe) | `BITMIS_ISARETLENMEMIS` | tools/frame_budget_probe.gd (deterministik test sahnesi). | tools/frame_budget_probe.gd betiğinin sabit senaryoda çalışması. |
| 376 | W2 Darboğaz matrisi (CPU vs GPU) | `ARASTIRMA` | CPU vs GPU render darboğaz matrisinin güncel profiler verileriyle araştırılması. | docs/research/ altında güncel darboğaz matrisi raporu. |
| 379 | W4 Kapalı yüzlerin çizilmemesi (occlusion) | `BITMIS_ISARETLENMEMIS` | TODO.md:379 tarihi kaydı ve TODO.md:746 AT8. Geçici work/perf_w çalışma dizini silinmiştir. | Mesh üretiminde komşu voksel kapalı yüzlerinin çizilmemesi. |
| 380 | W5 Düz çim birleşik mesh | `ESKIMIS` | §AA1 L428 kararıyla açıkça iptal edildi ("W5 yapma: zemin shader'ı varken gereksiz"). | Birleşik zemin mesh'i yapılmaması, shader tabanlı kalınması. |
| 382 | W7 Gölge envanteri | `BITMIS_ISARETLENMEMIS` | TODO.md:746 AT8 (ışık ve gölge maliyetleri incelenerek basitleştirildi). | Işık gölge maliyetinin kare bütçesini aşmaması. |
| 383 | W8 VFX saydamlık üst üste çizim (overdraw) analizi | `ARASTIRMA` | Ekran overdraw ve çoklu parçacık saydamlık maliyeti ölçümü. | VFX yoğun sahnelerde overdraw oranının raporlanması. |
| 384 | W9 Renderer karşılaştırması | `ESKIMIS` | D8 L928'de Forward+ vs Mobile vs GL Compatibility denendi; kalıcı olarak GL Compatibility seçildi (AGENTS.md:3). | Projenin GL Compatibility modunda kalması. |
| 385 | W10 Occlusion culling araştırması | `ESKIMIS` | Voksel ızgarada CPU occlusion maliyeti yarar sağlamadığı için uygulanmadı; sadece not olarak bırakıldı. | Occlusion culling eklenmemesi. |
| 415 | Z iGPU takılmaları (Mesa/OpenGL sürücü gecikmeleri) | `ARASTIRMA` | iGPU takılma ve shader derleme gecikmelerinin RenderDoc/Mesa GPU trace ile incelenmesi. | iGPU takılmalarına yönelik analiz ve bütçe raporunun çıkarılması. |
| 435 | AA4 Hedefli derin aşı karşılaştırması | `BITMIS_ISARETLENMEMIS` | TODO.md:464 AC11, ui/craft_table.gd ve ui/craft_graph_expanded.gd ile rün yuva karşılaştırması tamamlandı (tarihi graft_ring.gd kaldırıldı). | Rün yerleştirme sırasında derin aşı karşılaştırma arayüzünün çalışması. |
| 436 | AA5 Pasif v2 mekaniği | `BITMIS_ISARETLENMEMIS` | TODO.md:456-455 AC3-AC5 uygulandı, sonrasında VN3-2b ile pasif rünler kaldırıldı. | Pasif rün kod kalıntısı kalmaması. |
| 447 | AB7 Paketler (Balatro tarzı kart seçimi) | `BITMIS_ISARETLENMEMIS` | ui/pack_stage.gd, TODO.md:482-483 (paket açılışı ve kart seçimi uygulandı). | Paket sahnesinde kartların açılması ve oyuncunun seçim yapabilmesi. |
| 449 | AB9 Tüccarlar sistemi | `BITMIS_ISARETLENMEMIS` | scripts/merchants.gd, ui/merchant_panel.gd, TODO.md:491 (tüccar envanteri ve etkileşimi). | Tüccar paneli üzerinden ürün satın alma ve takas işlemlerinin çalışması. |
| 466 | AC13 21:9 ultrawide kamera kuşağı (24 vs 28 hücre) | `KULLANICI_KARARI` | 21:9 ultra geniş ekranlarda apron genişliğinin 24 mü yoksa 28 hücre mi olacağı kararı kullanıcıya aittir. | Kullanıcının 21:9 ekran apron genişliği kararını vermesi. |
| 467 | AC14 Seçim penceresi cilası | `ESKIMIS` | Tarihi graft_picker.gd kaldırıldı; yerine ui/craft_table.gd ve Rün Dili kiti bileşenleri entegre edildi. | Eski picker arayüzünün çağrılmadığının doğrulanması. |
| 473 | AD2 Penpot yenileme planı | `BITMIS_ISARETLENMEMIS` | docs/UI_OVERHAUL.md, TODO.md:474 (UI tasarım yenileme manifestosu ve planı tamamlandı). | docs/UI_OVERHAUL.md belgesinin varlığı ve onaylanması. |
| 475 | AD4 Component kütüphanesi | `BITMIS_ISARETLENMEMIS` | assets/ui/rune/*, Rün Dili kiti 438 bileşen, TODO.md:1166. | assets/ui/rune/ dizinindeki 438 SVG/PNG bileşenin oyunda yüklenebilir olması. |
| 476 | AD5 Ekranlar (tüccar, paket, graft) | `BITMIS_ISARETLENMEMIS` | ui/merchant_panel.gd, ui/pack_stage.gd, ui/graft_ring.gd uygulandı. | Her üç ekranın da oyunda doğru tetiklenmesi ve çizilmesi. |
| 477 | AD6 Grade/tier hissi ve görsel efektler | `BITMIS_ISARETLENMEMIS` | ui/ui_fx.gd, ui/rune_icon.gd (grade tier renkleri ve parlama efektleri kodlandı). | Rün derecesine (T1-T5) göre görsel efekt ve çerçevenin değişmesi. |
| 478 | AD7 Penpot'tan oyuna aktarım boru hattı | `BITMIS_ISARETLENMEMIS` | tools/ui/rune_kit_export.py, production/ui_design/pull_penpot_exports.sh. | Dışa aktarım betiğinin Penpot bileşenlerini assets/ui/ dizinine hatasız aktarması. |
| 480 | AD9 İkonlar tek renk + aile rengi paleti | `BITMIS_ISARETLENMEMIS` | production/ui_design/icons_v8.py, TODO.md:1190 (aile renkli rün ikonları üretildi). | Rün ikonlarının ait oldukları element ailesinin renginde çizilmesi. |
| 481 | AD10 Bilgisayar çöktü notu ve kilit kuralı | `ESKIMIS` | Tarihi kaza notu; AGENTS.md ve work/orch/COMMON.md:11-15 içinde bağlayıcı kilit kuralına dönüştürüldü. | Kilit kuralının flock godot.lock ile işletilmesi. |
| 486 | AD15 Oturum çöktü notu | `ESKIMIS` | 2026-11-02 tarihli oturum kaza notu; teknik bir görev değil. | Herhangi bir kabul ölçütü gerektirmez. |
| 496 | AE Görsel kabul Claude'da | `ESKIMIS` | Eski dal kabul notu; doğrulamalar ana ağaçta yapıldı. | Mevcut ana ağaç kabul testlerinin geçmesi. |
| 505 | AF Beş viewport GPU kabulü | `ESKIMIS` | Eski dal kabul notu; tests/rendered.sh kapsamında takip ediliyor. | tests/rendered.sh testinin Claude/host tarafında geçmesi. |
| 513 | AF2 Buz + ateş izi kombosu | `BITMIS_ISARETLENMEMIS` | TODO.md:700 AP5, TODO.md:710 AP15, data/rune_mechanics_v1.json (buz ve ateş alanı etkileşimi). | Buz yavaşlatması altındaki hedeflere ateş izi hasarının spec değerine göre artması. |
| 529 | AF12 Daha çok uzaklaşabilme (kamera zoom-out) | `BASIT` | scripts/camera_rig.gd içinde zoom_max sınırının genişletilmesi gerekiyor. | scripts/camera_rig.gd içinde azami kamera mesafesinin artırılması ve test edilmesi. |
| 534 | AF15 Menülerin yeri baştan belirlensin | `ESKIMIS` | §VN3-QoL L1162 Rün Dili kiti ve Sayfa 13/14 ile menü yerleşimleri kalıcı olarak belirlendi. | Güncel HUD menü yerleşiminin Rün Dili şablonuyla uyuşması. |
| 537 | AF18 Çok daha fazla UI elemanı ve detayı | `BITMIS_ISARETLENMEMIS` | Rün Dili kiti ile 438 bileşen oyuna aktarıldı (TODO.md:1166). | 438 arayüz bileşeninin projede yer alması ve kullanılması. |
| 540 | QoL görsel kabulü | `ESKIMIS` | TODO.md:541 satırında tamamlandı ve kapatıldı. | QoL görsel onayının belgelenmiş olması. |
| 546 | AF21 yerine AG geçti | `ESKIMIS` | TODO.md metninde belirtildiği üzere AG bölümü ile değiştirildi. | AG bölümündeki kararların geçerli olması. |
| 547 | AF22 yerine AG geçti | `ESKIMIS` | TODO.md metninde belirtildiği üzere AG bölümü ile değiştirildi. | AG bölümündeki kararların geçerli olması. |
| 548 | AF23 yerine AG geçti | `ESKIMIS` | TODO.md metninde belirtildiği üzere AG bölümü ile değiştirildi. | AG bölümündeki kararların geçerli olması. |
| 555 | AG1 Paket kartı çakışması düzeltmesi | `BITMIS_ISARETLENMEMIS` | AM14, AY2, Rün Dili L1162 ile paket kartı çizimi ve çakışmaları çözüldü. | Paket kartı açılışında kartların birbirini ezmemesi. |
| 556 | AG2 Add a rune to an ability metninin kaldırılması | `BITMIS_ISARETLENMEMIS` | ui/hud_craft_page.gd içinde İngilizce açıklama metni tamamen kaldırıldı. | Arayüzde kural dışı açıklama metninin bulunmaması. |
| 568 | AG17 vazgeçildi (crafting ara yüzü alternatifi) | `ESKIMIS` | Kullanıcı tarafından açıkça vazgeçildi (TODO.md:568). | Uygulama gerektirmez. |
| 569 | AG18 vazgeçildi (kart sürükleme alternatifi) | `ESKIMIS` | Kullanıcı tarafından açıkça vazgeçildi (TODO.md:569). | Uygulama gerektirmez. |
| 575 | AG12 Geniş rün tezgâhı ekranı | `BITMIS_ISARETLENMEMIS` | ui/craft_graph_expanded.gd, TODO.md:1172 (geniş tezgâh arayüzü kodlandı). | Genişletilmiş rün tezgâhının açılması ve rün birleştirmeyi desteklemesi. |
| 588 | HUD v8 görsel kabulü | `ESKIMIS` | AI3/AK4 aşamasında kabul edildi; ardından Rün Dili kiti (Sayfa 13/14) ile güncellendi. | Mevcut UI kabul testlerinin geçmesi. |
| 589 | HUD v8 import adımı | `ESKIMIS` | AI3/AK4 aşamasında içe aktarım tamamlandı. | İçe aktarımın doğrulanması. |
| 606 | AJ1 Buz + Yığılma analizi ve formülü | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:statuses:cold, scripts/combat.gd ve TODO.md:625 AK1. | Buz yığılma çarpanının formüle uygun çalışması. |
| 610 | AJ5 Kayıt örnekleri geriye dönük uyumluluk kabulü | `BITMIS_ISARETLENMEMIS` | TODO.md:628 AK4, scripts/save_system.gd içinde geriye dönük uyumluluk sağlandı. | Eski kayıt dosyalarının hatasız yüklenmesi. |
| 612 | AJ6 Yayılım bonusu pasif rünü | `ESKIMIS` | Pasif rün sistemi VN3-2b L1036 ile tamamen kaldırıldı. | Kodda pasif yayılım rününün yer almaması. |
| 614 | AJ7 Kullanıcı resume (kaldığı yerden devam) | `BITMIS_ISARETLENMEMIS` | scripts/save_system.gd:10-60, scripts/game.gd:load_run ve TODO.md:614. | Kaldığı yerden devam mekanizmasının çalışması. |
| 618 | AJ9 Craft animasyonu süresi (1.95s) | `BITMIS_ISARETLENMEMIS` | ui/craft_ritual.gd, AK2 TODO.md:626 (animasyon süresi 1.95 saniyeye ayarlandı). | Ritüel animasyonunun tam 1.95 saniyede tamamlanması. |
| 629 | AK5 Devre dışı Üret düğmesi altın rengi olmasın | `BITMIS_ISARETLENMEMIS` | ui/skin.gd içinde btn13_disabled stili gri/taş tonuna çekildi (TODO.md:672). | Devre dışı 'Üret' butonunun altın renginde parlamaması. |
| 696 | AP1 Ordu sayısı +%50 artış denemesi | `BITMIS_ISARETLENMEMIS` | docs/research/cpu_crowd/REPORT.md, TODO.md:702 (CPU kalabalık testleri ve limitleri belirlendi). | Düşman sayısının artırılmış sınırda kare hızını düşürmeden akması. |
| 700 | AP5 Katkı hedefi optimizasyonu | `ESKIMIS` | AT 2. tur ve vNext/VN2 ile mekanik hedefleri yeniden yapılandırıldı. | Mevcut mekanik hedeflerinin geçerli olması. |
| 704 | AP9 Buz G5 kontrol payı dengesi | `BITMIS_ISARETLENMEMIS` | AP13 L704, AT11 L748, data/rune_mechanics_v1.json içinde kontrol süreleri sabitlendi. | Buz G5 kontrol payının belirlenen sınırda kalması. |
| 706 | AP11 picked modunda niyet komboları | `BITMIS_ISARETLENMEMIS` | AP10 L701, AT11 L748 ile niyet sistemi bağlandı. | Hedef seçimi kombolarının doğru işlemesi. |
| 720 | AQ7 AF2 kombosu doğrulaması | `BITMIS_ISARETLENMEMIS` | AP5 L696, AP15 L706 (buz+ateş izi kombosu test edildi ve onaylandı). | Kombo hasar çarpanının testlerde doğrulanması. |
| 725 | AQ12 Gelecek mekanikler: biyom, harita seçimi, kamp bossları | `KULLANICI_KARARI` | Gelecek içerik yol haritası kararı; biyom çeşitliliği ve çoklu harita kapsamı kullanıcının kararına bağlıdır. | Kullanıcının harita seçimi ve biyom yol haritasını netleştirmesi. |
| 733 | AS1 Görev devri oturum notu | `ESKIMIS` | Tarihi oturum devir notu; teknik bir görev değil. | Herhangi bir kabul ölçütü gerektirmez. |
| 734 | AS2 GPU yükü c2 incelemesi | `BITMIS_ISARETLENMEMIS` | TODO.md:746 AT8. Geçici work/perf_w çalışma dizini birleştirme sonrası silinmiştir. | GPU yükü incelemesinin tamamlanmış olması. |
| 739 | AT1 1. tur birleştirilmedi notu | `ESKIMIS` | 2. tur yapıldı ve ana ağaca birleştirildi (TODO.md:752). | 2. turun ana ağaçta bulunması. |
| 742 | AT4 Sonnet 2. tur denge uygulaması | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:balance ve TODO.md:752 AT11. | Denge 2. tur değişikliklerinin kodda yer alması. |
| 743 | AT5 Ateş izi kesintisiz hasar akışı | `BITMIS_ISARETLENMEMIS` | AT11 TODO.md:752, scripts/combat_fields.gd içinde kesintisiz periyot uygulandı. | Ateş izi alanındaki hasar periyotlarının kesintisiz işlemesi. |
| 745 | AT7 Sonnet 1. sonuç doğrulaması | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:balance ve TODO.md:752 AT11. | Sonuçların doğrulanmış olması. |
| 751 | AT10 picked_plus_hit hedefleme mantığı | `BITMIS_ISARETLENMEMIS` | AT11 TODO.md:752, scripts/tower.gd içinde hedefleme mantığı kodlandı. | Kule hedefleme modlarının doğru çalışması. |
| 758 | AU3 Kör oyun testi profilleri | `BITMIS_ISARETLENMEMIS` | AY4 ve BA11'de otomatik profillerle (tools/profile_bot.gd) yürütüldü. Kör oyun test çıktılarının dosyalanmış olması. | Kör oyun test çıktılarının dosyalanmış olması. |
| 783 | AW4 Dekorasyon uzaklaşınca kabulü | `TASARIM/UI` | Kamera uzaklaştığında küçük dekorasyonların görünürlük ve ölçek dengesi. | Kamera maksimum zoom mesafesindeyken dekorasyonların estetik görünmesi. |
| 793 | AX5 Kör oyuncu tur aracı benchmark (Seed 3) | `BITMIS_ISARETLENMEMIS` | tools/play_turn.gd, TODO.md:792 (hızlandırılmış simülasyon ve benchmark tamamlandı). | tools/play_turn.gd betiğinin 1-25 dalgayı hızla koşması. |
| 800 | AY4 Kör test durduruldu notu | `ESKIMIS` | AZ1 L801 ile durduruldu ve BA denge fazına geçildi. | Uygulama gerektirmez. |
| 817 | BA3 Faz 2 durduruldu notu | `ESKIMIS` | BA18 L848'de Faz 2 birleştirilerek başarıyla tamamlandı. | Faz 2 sonuçlarının ana ağaçta bulunması. |
| 818 | BA2.5 Faz 1.5 denge döngüsü | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:balance ve TODO.md:828 BA10. | Faz 1.5 denge parametrelerinin kodda yer alması. |
| 819 | BA4 Faz 3 (3 kör profil denemesi) | `BITMIS_ISARETLENMEMIS` | tools/profile_bot.gd, tools/sim_profile.gd ve TODO.md:844 BA18. | 3 bot profilinin simülasyonları başarıyla tamamlaması. |
| 820 | BA5 Keşif yapıları modelleri (voksel varlıklar) | `BITMIS_ISARETLENMEMIS` | assets/props/v2/ altında 5 yeni keşif yapısı modeli ve TODO.md:876. | Keşif yapı modellerinin varlığı ve sahnede yüklenmesi. |
| 821 | BA6 Faz 4 Overhaul v1 yapı mekanikleri | `BITMIS_ISARETLENMEMIS` | scripts/structures.gd:1-80, data/structures_v1.json ve TODO.md:876-881. | Yapıların haritada üretilmesi ve etkileşim mantığının test edilmesi. |
| 822 | BA6a 5 yapının haritada üretilmesi | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd:spawn_structures, data/structures_v1.json ve TODO.md:876-881 BB1-BB5. | Dünya üretiminde 5 yapının doğru kural ve mesafelerle doğması. |
| 823 | BA6b Kullanıcı düzeltmesi (yapı yerleşimi) | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd (yapı yerleşim mesafeleri) ve TODO.md:880-881 BB4-BB5. | Yapıların yol üstüne veya geçişi engelleyecek şekilde doğmaması. |
| 825 | BA8 Test hızı profile_bot optimizasyonu | `BITMIS_ISARETLENMEMIS` | tools/sim_profile.gd, tools/profile_bot.gd ve TODO.md:825. | Simülatörün 25 dalgayı saniyeler içinde tamamlaması. |
| 827 | BA9 Faz 2 kapsamı genişletildi | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:balance ve TODO.md:828 BA10. | Genişletilmiş kapsam testlerinin yeşil olması. |
| 828 | BA10 Faz 2 denge döngüsü | `BITMIS_ISARETLENMEMIS` | scripts/enemy.gd, data/rune_mechanics_v1.json:balance ve TODO.md:852 BA18 (commit 01696b3). | Denge parametrelerinin geçerli olması. |
| 830 | BA12 Zırh ve büyü direnci karşı stratejileri | `BITMIS_ISARETLENMEMIS` | BA18'de birleştirildi; scripts/enemy.gd içinde armor ve magic_resist formülleri uygulandı. | Direnç hesaplamalarının fiziksel/büyü hasarı ayrımını doğru yapması. |
| 831 | BA13 Düşman sistemi v2 (stat çeşitliliği ve afixler) | `BITMIS_ISARETLENMEMIS` | scripts/enemy.gd, tests/test_enemy_v2.gd (düşman tipleri ve dirençler). | tests/test_enemy_v2.gd testinin geçmesi. |
| 832 | BA14 Faz 2 köprü ara notu | `ESKIMIS` | Faz 2 iç devir notu; BA18 ile süreç tamamlandı. | Uygulama gerektirmez. |
| 833 | BA14 Aday 13-19 iterasyonları | `ESKIMIS` | Denge adayları BA18'de Aday 22 üzerine kilitlendi. | Aday 22 parametrelerinin geçerliliği. |
| 834 | BA15 Analiz docs/research/balance_v1/PHASE2_ANALYSIS.md | `BITMIS_ISARETLENMEMIS` | docs/research/balance_v1/PHASE2_ANALYSIS.md oluşturuldu ve doğrulandı. | Analiz dokümanının mevcut olması. |
| 835 | BA16 Bot politikası V9 | `BITMIS_ISARETLENMEMIS` | tools/profile_bot.gd içinde V9 bot politikası tanımlandı (TODO.md:843). | Bot politikasının kuleleri stratejik geliştirmesi. |
| 836 | BA17 Tam test durduruldu notu | `ESKIMIS` | BA18'de testler tamamlandı. | Testlerin yeşil olması. |
| 837 | BA18 Aşı güçlendirme çarpanları (B, C, D) | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:coefficients ve TODO.md:852 BA18 (commit 01696b3). | Aşı güçlendirme çarpanlarının spec ile uyumu. |
| 843 | Bot V10 expert blocked upgrades mantığı | `BITMIS_ISARETLENMEMIS` | tools/profile_bot.gd içinde V10 politikası uygulandı. | Botun gereksiz yükseltmeleri engellemesi. |
| 845 | Aday 23 durduruldu notu | `ESKIMIS` | Aday 22 seçildi (TODO.md:849). | Aday 22'nin aktif olması. |
| 846 | Aday 24 vs Aday 22 tartışması | `ESKIMIS` | Aday 22 üzerinde uzlaşıldı ve kilitlendi. | Aday 22'nin geçerli olması. |
| 847 | Denge tartışma turu 2 | `ESKIMIS` | Denge parametreleri BA18 ile kesinleşti. | Denge kararlarının yürürlükte olması. |
| 848 | Denge kilit turu 3 | `ESKIMIS` | Denge parametreleri BA18 ile kesinleşti. | Denge kararlarının yürürlükte olması. |
| 850 | Kilit kabulü Python paketi senkronizasyonu | `BITMIS_ISARETLENMEMIS` | BA18 L848, tests/python/run.sh tüm senaryo testleri yeşil. | python3 tests/python/run.sh testlerinin hatasız tamamlanması. |
| 854 | tools/balance_model.py denge matematik modeli | `BITMIS_ISARETLENMEMIS` | tools/balance_model.py, docs/research/balance_v1/BALANCE_MODEL.md. | Python denge modelinin çalışması ve grafikleri üretmesi. |
| 855 | Eser sistemi yeniden dağıtıldı | `BITMIS_ISARETLENMEMIS` | TODO.md:860-861, data/artifacts_v1.json, scripts/artifacts.gd. | Eserlerin oyun içi kaynaklara doğru dağıtılması. |
| 857 | Eser ajanı 1. tur durumu | `ESKIMIS` | Eser geliştirme süreci tamamlandı (TODO.md:860). | Eserlerin oyunda aktif olması. |
| 858 | Eser ajanı 2. tur durumu | `ESKIMIS` | Eser geliştirme süreci tamamlandı (TODO.md:860). | Eserlerin oyunda aktif olması. |
| 859 | Eser ajanı devir notu | `ESKIMIS` | Tarihi ajan devir notu; teknik bir görev değil. | Herhangi bir kabul ölçütü gerektirmez. |
| 860 | Eser v1 main birleştirmesi | `BITMIS_ISARETLENMEMIS` | scripts/artifacts.gd:1-100, data/artifacts_v1.json ve TODO.md:860 (commit 65d0ff2). | Eser sisteminin ana ağaçta bulunması ve testlerinin geçmesi. |
| 863 | Eser oyunda elde ediliyor mu sorusu ve düşürme mantığı | `BITMIS_ISARETLENMEMIS` | scripts/artifacts.gd:roll_drop, scripts/structures.gd ve TODO.md:864-865. | Oyuncunun sandık ve bosslardan eser kazanabilmesi. |
| 864 | Eser v2 görev tanımı | `BITMIS_ISARETLENMEMIS` | scripts/artifacts.gd, data/artifacts_v1.json ve TODO.md:865. | Eser v2 gereksinimlerinin karşılanması. |
| 867 | UI inspector kamp ve düşman detayları | `BITMIS_ISARETLENMEMIS` | ui/camp_inspector.gd, ui/rune_inspector.gd ve TODO.md:868. | Müfettiş panelinin seçilen birimin özelliklerini listelemesi. |
| 872 | Lütuf Ağacı meta ilerleme sistemi | `BITMIS_ISARETLENMEMIS` | F2-F8 TODO.md:1140-1157, scripts/meta/spec_web.gd, tests/test_meta_spec.gd:36. | Lütuf Ağacı yetenek ağacının puan harcama ve etki testlerinin geçmesi. |
| 873 | BA7 Varsayılan Kutsal Eserler (18 eser) | `BITMIS_ISARETLENMEMIS` | data/artifacts_v1.json içinde 27 adet eser tanımlandı ve oyuna eklendi (TODO.md:860-861). | 27 eserin veri tabanında tanımlı ve oyunda işlevsel olması. |
| 884 | BA10 iş kaydı: TASK/HANDOVER bağlayıcı kapsamı | `ESKIMIS` | Geçici çalışma kopyası (work/balance_p2) birleştirme sonrası silinmiş; BA18 TODO.md:852 (commit 01696b3) ana ağaç birleştirmesi ve scripts/enemy.gd ile tamamlandı. | Uygulama gerektirmez. |
| 885 | BA10 iş kaydı: BA10a Botlarda gerçek yapı API'si | `ESKIMIS` | Geçici çalışma kopyası (work/balance_p2) birleştirme sonrası silinmiş; BA18 TODO.md:852 (commit 01696b3) ana ağaç birleştirmesi ve scripts/enemy.gd ile tamamlandı. | Uygulama gerektirmez. |
| 886 | BA10 iş kaydı: BA10b Katman eşli ölçüm/gerçek düğüm hasarı | `ESKIMIS` | Geçici çalışma kopyası (work/balance_p2) birleştirme sonrası silinmiş; BA18 TODO.md:852 (commit 01696b3) ana ağaç birleştirmesi ve scripts/enemy.gd ile tamamlandı. | Uygulama gerektirmez. |
| 887 | BA10 iş kaydı: BA10c Yapılarda veri tabanlı ilerleme | `ESKIMIS` | Geçici çalışma kopyası (work/balance_p2) birleştirme sonrası silinmiş; BA18 TODO.md:852 (commit 01696b3) ana ağaç birleştirmesi ve scripts/enemy.gd ile tamamlandı. | Uygulama gerektirmez. |
| 891 | BA10 iş kaydı: BA10f V4 ortalama/uzman 5 tohum tabanı | `ESKIMIS` | Geçici çalışma kopyası (work/balance_p2) birleştirme sonrası silinmiş; BA18 TODO.md:852 (commit 01696b3) ana ağaç birleştirmesi ve scripts/enemy.gd ile tamamlandı. | Uygulama gerektirmez. |
| 892 | BA10 iş kaydı: BA10g Kullanıcı devam isteği | `ESKIMIS` | Geçici çalışma kopyası (work/balance_p2) birleştirme sonrası silinmiş; BA18 TODO.md:852 (commit 01696b3) ana ağaç birleştirmesi ve scripts/enemy.gd ile tamamlandı. | Uygulama gerektirmez. |
| 894 | BA10 iş kaydı: BA10h Kullanıcı 06 Kasım devamı | `ESKIMIS` | Geçici çalışma kopyası (work/balance_p2) birleştirme sonrası silinmiş; BA18 TODO.md:852 (commit 01696b3) ana ağaç birleştirmesi ve scripts/enemy.gd ile tamamlandı. | Uygulama gerektirmez. |
| 896 | BA10 iş kaydı: BA10i Canlı 08 devamı ve zırh kırma | `ESKIMIS` | Geçici çalışma kopyası (work/balance_p2) birleştirme sonrası silinmiş; BA18 TODO.md:852 (commit 01696b3) ana ağaç birleştirmesi ve scripts/enemy.gd ile tamamlandı. | Uygulama gerektirmez. |
| 899 | BA10 iş kaydı: BA10k Düşman sistemi v2 mekanikleri | `BITMIS_ISARETLENMEMIS` | scripts/enemy.gd, scripts/enemy_auras.gd, scripts/camp_threat.gd ve tests/test_enemy_v2.gd:1-50 (büyücü/kalkanlı düşmanlar ve kamp bütçesi; data/enemy_v2.json kodda mevcut değildir). | tests/test_enemy_v2.gd testinin yeşil olması. |
| 901 | BA10 iş kaydı: BA10l Faz 2 devamı ve kamp ölçekleme | `ESKIMIS` | Geçici çalışma kopyası (work/balance_p2) birleştirme sonrası silinmiş; BA18 TODO.md:852 (commit 01696b3) ana ağaç birleştirmesi ve scripts/enemy.gd ile tamamlandı. | Uygulama gerektirmez. |
| 930 | Ekonomi dengesi üzerine kullanıcıyla görüşme | `KULLANICI_KARARI` | Taş birikimi, tüccar fiyatları ve harita sonu ödül dengesinin nihai hissedilişi kullanıcı kararına bağlıdır. | Kullanıcının ekonomi akışını test edip geri bildirim vermesi. |
| 932 | D8 Görsel kalite kalanları | `BITMIS_ISARETLENMEMIS` | TODO.md:951, 953, 1021, 1162 ile zemin shader'ı, VFX overhaul ve Rün Dili kiti uygulandı. | Görsel revizyon adımlarının oyunda görünür olması. |
| 943 | Denge 2. tur agy geçersiz notu | `BITMIS_ISARETLENMEMIS` | data/rune_mechanics_v1.json:balance ve TODO.md:950. | Denge 2. tur parametrelerinin aktif olması. |
| 946 | Kullanıcı sorusu: Sağ panellere dokunmayacaksın değil mi? | `ESKIMIS` | Tarihi soru-cevap notu; teknik bir görev değil. | Herhangi bir kabul ölçütü gerektirmez. |
| 949 | VFX overhaul görevlendirmesi | `BITMIS_ISARETLENMEMIS` | TODO.md:957-956, docs/VFX_IMPLEMENTATION_REPORT.md (Opus ajanı tarafından tamamlandı). | VFX uygulama raporunun varlığı ve görsel kalite testlerinin geçmesi. |
| 951 | Zemin shader'ı (ground_v2.gdshader) | `BITMIS_ISARETLENMEMIS` | shaders/ground_tiles.gdshader, scripts/world/world_gen.gd ve TODO.md:951. | Zemin shader'ının zemin bloklarında pürüzsüz geçiş üretmesi. |
| 952 | Su ve rüzgâr efektleri + voxel snap | `BITMIS_ISARETLENMEMIS` | scripts/voxel_snap.gd, shaders/ground_tiles.gdshader ve scripts/world/world_gen.gd (ayrı su/rüzgâr shader'ı yoktur). | Su ve voksel snap efektlerinin GL Compatibility modunda hatasız çalışması. |
| 953 | Işık ve hacimsel sis entegrasyonu | `BITMIS_ISARETLENMEMIS` | scripts/world/fog_view.gd, shaders/fog_cubes.gdshader ve TODO.md:953. | Kübik sis sisteminin harita keşif alanlarını doğru örtmesi. |
| 957 | VFX overhaul ana ağaç birleştirmesi | `BITMIS_ISARETLENMEMIS` | scripts/vfx.gd, tests/test_vfx_system.gd, tests/test_perf_vfx.gd, tests/test_vfx_sizes.gd (3D parçacık ve rün efektleri). | VFX yöneticisinin tüm element efektlerini oluşturabilmesi. |
| 961 | VFX hedef kapsama alanı ölçeği (target_extent_scale 1.75 mi 1.0 mı) | `KULLANICI_KARARI` | VFX efektlerinin hedef çevresindeki genişlik çarpanının estetik tercihi kullanıcıya aittir. | Kullanıcının 1.75 veya 1.0 ölçek tercihini onaylaması. |
| 963 | Blender MCP bağlantısı ECONNREFUSED hatası | `TASARIM/UI` | Blender soketine bağlanılamadı; anime vuruş parçaları için Blender MCP kurulumu gerekiyor (§ORCH C9 L1188). | Blender MCP soketinin açılması veya mesh parçalarının alternatif olarak üretilmesi. |
| 971 | G01 Ağaç kümeleri (harita düzeni v2 _forest_v2) | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd:_forest_v2, tests/test_layout_v2.gd:35. | Ağaçların doğal açıklıklar ve öbekler halinde üretilmesi. |
| 972 | G02 Yol şekli (harita düzeni v2 _path_v2) | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd:_path_v2 (300/300 tohum doğrulandı). | Yol üretiminin ileri/yan düzlük limitlerine uyması. |
| 973 | G03 Nehir kıyısı ve köpük shader'ı | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd, shaders/ground_tiles.gdshader. | Köprü çevresinde akan köpük lekesi ve doygun mavi su rengi. |
| 974 | G04 Tepe ve plato kenarı dekorasyonu | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd (plato çevresine kaya/çalı yerleşimi). | Plato çevresinde kayaların merdivenleri engellemeden yerleşmesi. |
| 975 | G05 Çimen renk bantları (zemin shader'ı) | `BITMIS_ISARETLENMEMIS` | shaders/ground_tiles.gdshader (20 karo genişliğinde 3 hafif ton bandı). | Zemin shader'ında hafif ton geçişlerinin görünmesi. |
| 976 | G06 Çiçek ve taş öbek alanı (MapGen.patch_value) | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd (kümelenmiş çiçek ve ot üretimi). | Çiçek ve otların öbekler halinde toplanması. |
| 977 | G07 Yol çevresi ot ve çakıl dekoru | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd (yol kenarı %55 ot, %30 çakıl oranı). | Yol kenarı dekorasyon yoğunluğunun oranlarla uyuşması. |
| 978 | G08 Dekor varyasyonu ve 90° adımlı rotasyon | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd (ağaçlar ±%10, kayalar 0.85-1.05 ölçek, 90° dönüş). | Dekorların rastgele 90° katlarında dönmesi ve ölçeklenmesi. |
| 979 | G09 Yapı çevresi tematik dekorlar | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd, assets/props/v2/ (sunak/mağara çevresi dekorlar). | Yapı türüne uygun çevre dekorlarının üretilmesi. |
| 982 | G12 Boş alanlar (dekorsuz sade çimen) | `BITMIS_ISARETLENMEMIS` | scripts/world/world_gen.gd (çimen hücrelerinin en az %55'i dekorsuz bırakıldı). | Haritada gözü yormayan sade boş alanların korunması. |
| 983 | G13 Sis yumuşak renk geçişi (doğrusal filtre) | `BITMIS_ISARETLENMEMIS` | scripts/world/fog_view.gd, shaders/fog_cubes.gdshader (kenarda yeşil-gri sisten içeride açık griye yumuşak geçiş). | Sis bloklarının 4 hücre mesafesinde yumuşak renk geçişi vermesi. |
| 984 | G14 Keşif animasyonu (0.7 sn küçülme ve dağılma) | `BITMIS_ISARETLENMEMIS` | scripts/world/fog_view.gd, shaders/fog_cubes.gdshader (hücrenin dört bloğa bölünüp küçülmesi). | Keşif anında sis bloğunun 0.7 saniyede küçülerek yok olması. |
| 985 | G15 Sis sınır hareketi (kayan tüller) | `BITMIS_ISARETLENMEMIS` | scripts/world/fog_view.gd, shaders/fog_cubes.gdshader (sınır bandında hafif tül dalgalanması). | Sis sınırında hafif ve yavaş dalgalanmanın görünmesi. |
| 986 | G16 Kule yerleştirme imleci ve önizleme | `BITMIS_ISARETLENMEMIS` | scripts/game.gd (_update_build_preview), ui/hud.gd (fare altında yarı saydam kule + menzil halkası). | Geçerli hücrede kulenin kendi renginde önizleme, geçersiz hücrede kırmızı uyarı çizilmesi. |
| 988 | M01 Meteor kuyruğu temizleme (kuyruksuz kaya v2) | `BITMIS_ISARETLENMEMIS` | assets/summons/meteor_rock_v2.glb (üretim betiği: tools/meteor_rock_v2.py), scripts/combat_fields.gd. | Meteor çarpma alanında kuyruksuz temiz kaya modelinin kullanılması. |
| 1020 | Oyun içi denenecek ucuz golem craftı | `KULLANICI_KARARI` | Ucuz golem üretiminin oynanış hissi ve erken dalga gücüne etkisi kullanıcının oyun içi gözlemine bağlıdır. | Kullanıcının golem maliyet ve verim dengesini oyunda deneyip onaylaması. |
| 1047 | VN3-5a Tüccar UI (ürün satın alma arayüzü) | `BITMIS_ISARETLENMEMIS` | ui/merchant_panel.gd çalışıyor; Penpot Sayfa 13 Rün Dili kiti tasarımıyla hizalandı. | Tüccar panelinin envanterden ürün alımı ve altın düşümünü doğru yapması. |
| 1048 | VN3-5b Kule kartı inspect hasar/APS göstergesi | `BITMIS_ISARETLENMEMIS` | ui/hud_tower_card.gd içine 3. satır hasar dökümü ve saldırı hızı eklendi (TODO.md:1048). | Kule kartında hasar ve APS değerlerinin anlık güncellenmesi. |
| 1051 | VN3-6a Gövde varyant modelleri (v7-v9) | `BITMIS_ISARETLENMEMIS` | assets/units/bodies/ altında 14 gövde modeli oyuna eklendi, scripts/tower.gd. | 14 kule gövdesinin modellerinin sahnede hatasız yüklenmesi. |
| 1053 | Kamp yolun sağına soluna yayılacak (camp spread) | `ORTA` | scripts/world/world_gen.gd içinde kamp alanının yolun her iki tarafına organik dağıtılması (§ORCH camp_spread görevi, Neon). | Dünya üretiminde kamp çadırları ve ateşlerinin yolun iki yakasına dengeli yayılması. |
| 1057 | VN3 bağlantıları (kule, hasar defteri, tüccar) | `BITMIS_ISARETLENMEMIS` | scripts/tower.gd, scripts/damage_ledger.gd, scripts/merchants.gd entegrasyonu tamamlandı. | Tüm kule aksiyonlarının hasar defteri ve tüccar kayıtlarıyla senkronize olması. |
| 1074 | Kaybedilen koşu analizi (runecraft_last_run.json) | `BITMIS_ISARETLENMEMIS` | scripts/save_system.gd içinde kale düştüğünde 'user://runecraft_last_run.json' otomatik yazılıyor. | Oyun kaybedildiğinde son koşu özet dosyasının diske yazılması. |
| 1075 | Her dalga sonu otomatik kayıt dönen yedek sistemi | `BASIT` | scripts/save_system.gd ve tests/test_vn3_autosave.gd:23 (varsayılan autosave_keep == 5 test edilir; 22. satır script koşusunda oto-kayıt alınmamasını kontrol eder). Kalan UI kısmı autosave_ui görevi olarak yürütülüp TODO.md:1185 (tests/test_autosave_ui.gd, ui/hud_pages.gd:130) ile birleştirilmiştir. | Her dalga sonunda son 5 dalganın yedeğinin alınması ve ayarlar menüsünden sayı seçilip yüklenebilmesi. |
| 1076 | Kurtarılan buildler ölçüm probu | `BITMIS_ISARETLENMEMIS` | tools/vn3/recovered_build_probe.gd oluşturuldu ve test edildi. | Kurtarılan build probunun başarıyla çalışması. |
| 1077 | Kurtarılan buildler analizi | `BITMIS_ISARETLENMEMIS` | tools/vn3/recovered_build_probe.gd çıktıları raporlandı. | Build analiz verilerinin belgelenmesi. |
| 1084 | GLM yalnız araştırma yapacak kural notu | `ESKIMIS` | Oturum kural notu; teknik bir görev değil. | Uygulama gerektirmez. |
| 1094 | UI geliştirmeleri: Rün Taşı, Zar, Detaylar | `BITMIS_ISARETLENMEMIS` | ui/pack_stage.gd, ui/card_v8.gd ve TODO.md:1095-1100 satırlarında entegre edildi. | Zar ve detay arayüzlerinin oyunda çalışması. |
| 1102 | UI ajanını denetleyen Argon/Hydrogen | `ESKIMIS` | Tarihi oturum devir notu. | Uygulama gerektirmez. |
| 1105 | Kule panelinde Rünler kısmı olmasın, cephanelikte olsun | `BITMIS_ISARETLENMEMIS` | Rün Dili kiti ve TODO.md:1167-1168 ile kule kartından rün listesi çıkarıldı, cephanelik bağımsızlaştırıldı. | Kule kartında gereksiz rün yığını yerine yalnızca aktif yuvaların görünmesi. |
| 1106 | Crafting magic runic stil | `BITMIS_ISARETLENMEMIS` | ui/craft_graph_expanded.gd, TODO.md:1172 (mistik rünik arka plan ve birleştirme ağı). | Tezgâh ekranının rünik stil ve bağlantı çizgileriyle çizilmesi. |
| 1107 | Opus ajanı 13 Rün Dili Kit üretimi | `BITMIS_ISARETLENMEMIS` | TODO.md:1166 ile 438 adet Rün Dili bileşeni projeye aktarıldı. | assets/ui/rune/ dizinindeki 438 bileşenin varlığı. |
| 1110 | Kule ikonları baştan tasarımı (14 kule) | `TASARIM/UI` | Penpot'ta 14 kule gövdesi için temiz, ayırt edici ikon tasarımı (§ORCH L1174/L1185, Penpot). | 14 kule gövdesinin ikonlarının Penpot'ta tamamlanıp oyuna aktarılması. |
| 1117 | UI panelleri 11 VN3 Panels maketi | `ESKIMIS` | Rün Dili kiti Sayfa 13/14 ile bu maketler yerini güncel nihai tasarıma bıraktı. | Sayfa 13/14 Rün Dili kiti panellerinin oyunda geçerli olması. |
| 1118 | GLM döngü işletimi notu 1 | `ESKIMIS` | Tarihi oturum notu. | Uygulama gerektirmez. |
| 1119 | GLM döngü işletimi notu 2 | `ESKIMIS` | Tarihi oturum notu. | Uygulama gerektirmez. |
| 1120 | DS döngü işletimi notu 3 | `ESKIMIS` | Tarihi oturum notu. | Uygulama gerektirmez. |
| 1135 | VN3-6 Görsel VFX maliyet denetimi | `BITMIS_ISARETLENMEMIS` | docs/research/vn3_visual/VFX_PERF.md belgesi oluşturuldu ve doğrulandı. | VFX maliyet raporunun mevcut olması. |
| 1136 | VN3-7a Dalga kompozisyonu analizi ve önizleme | `BITMIS_ISARETLENMEMIS` | ui/hud_status.gd içine sonraki dalga düşman kompozisyonu önizlemesi eklendi. | Gelecek dalgadaki düşman tiplerinin HUD üzerinde gösterilmesi. |
| 1152 | Yeni meta UI'ları tasarımı (Lütuf Ağacı) | `BITMIS_ISARETLENMEMIS` | TODO.md:1157 tur 8, TODO.md:1166 (Penpot Sayfa 14'te Lütuf Ağacı ve meta ekranlar tamamlandı). | Sayfa 14 meta ekran tasarımlarının onaylanmış olması. |
| 1155 | UI ajanı C4 tekrar başlat | `ESKIMIS` | Tarihi ajan sevk notu. | Uygulama gerektirmez. |
| 1156 | F6 spec_web.gd taslağı ve yetenek ağı | `BITMIS_ISARETLENMEMIS` | scripts/meta/spec_web.gd, tests/test_meta_spec.gd:36. | tests/test_meta_spec.gd testinin yeşil olması. |
| 1157 | UI ajanı tur 7-8 bitti (Sayfa 13/14 kabulü) | `BITMIS_ISARETLENMEMIS` | Sayfa 13/14 Penpot kabulü (TODO.md:1157, 9.2/10 skorla onaylandı), assets/ui/rune/* (438 doku mevcuttur). | Kabulün dokümante edilmiş ve dokuların oyunda bulunması. |
| 1163 | Penpot sekmesini F5 ile yenile kullanıcı notu | `BITMIS_ISARETLENMEMIS` | assets/ui/rune/ dizinindeki 438 adet PNG/SVG bileşen ve TODO.md:1164-1166 aktarımı. | Aktarılan varlıkların projede bulunması. |
| 1167 | Neon Rün Dili referans hizalama P0 (kutu boyutu ve font) | `BITMIS_ISARETLENMEMIS` | ui/hud.gd, ui/rune_ui.gd, ui/skin.gd ve assets/ui/rune/* ile P0 hizalamaları tamamlandı (TODO.md:1171-1175). | UI elemanlarının Penpot referans ölçüleriyle tam örtüşmesi. |
| 1168 | Neon Rün Dili referans hizalama P1 (renk ve kenarlıklar) | `BITMIS_ISARETLENMEMIS` | ui/skin.gd, ui/tex_box.gd, ui/rune_ui.gd (TODO.md:1187 SAFE_SLICE ve tex_box ile çözüldü). | Token paletinin Penpot ile birebir uyuşması. |
| 1169 | Neon Rün Dili referans hizalama P2 (ikon yerleşimi) | `BITMIS_ISARETLENMEMIS` | ui/rune_icon.gd, ui/slot.gd ve tests/artifacts/neon_ui_shots/ (P2 glif ve ikon ölçekleri sabitlendi). | İkonların yuvalarda taşma yapmadan ortalanması. |
| 1170 | Neon Rün Dili görsel QA denetimi | `BITMIS_ISARETLENMEMIS` | tools/ui_boundary_audit.gd, ui/craft_graph_layout.gd, ui/craft_graph_expanded.gd ve tools/test_ui_boundary_audit_negative.gd:7/7 (TODO.md:1171). | Görsel denetim kriterlerinin karşılanması. |
| 1177 | Crafting Engine V4 P0-P8 (çift rün aşı, kule gövdesi, geri alma) | `ORTA` | scripts/rune_lib.gd, scripts/rune_modes.gd, ui/craft_table.gd, ui/craft_graph_expanded.gd, data/rune_mechanics_v1.json (§ORCH v4_finish görevi, Neon). | V4 tezgâhında rün aşılama, kule gövdesi değiştirme ve geri alma mekanizmalarının hatasız çalışması. |
| 1178 | Kule ikon çakışması ve yeni ikonlar (slot__armory__empty + 14 kule ikonu) | `TASARIM/UI` | ui/hud_tower_card.gd ve ui/damage_panel.gd yuva çakışması slot__armory__empty ile düzeltilip birleştirildi (TODO.md:8-9, BITMIS_ISARETLENMEMIS). Açık kalan: 14 kule gövdesi için gömülü yer tutucusuz temiz Penpot Rün Dili ikonlarının export edilmesi (TASARIM/UI, Penpot/Claude). | 14 kule gövdesinin Rün Dili dilinde temiz Penpot ikonlarının oyuna aktarılması. |
| 1179 | Claude salt-okuma denetim bulguları düzeltmeleri | `BASIT` | TODO.md:1179 bulguları: (1) 4 UI dosyasında yuva çakışması TODO.md:8-9 ile çözüldü; (2) ProjectSettings.globalize_path riski work/export_ready (Codex c2, BASIT); (3) artık klasör temizliği work/v8_leftovers (BASIT); (4) commit'siz değişiklikler. (work/audit_fixes ile ilgisi yoktur). | Dışa aktarma ve artık dosya temizliği görevlerinin tamamlanması. |
| 1186 | Ajan görevleri paralel şerit takibi | `ESKIMIS` | work/orch/PLAN.md orkestrasyon planı canlı takip ve koordinasyon satırıdır; ayrı kodlama işi değildir (meta takip). | Uygulama gerektirmez. |
| 1191 | Müfettiş rün detay ekranı grafiği (inspector rune graph) | `BITMIS_ISARETLENMEMIS` | ui/rune_inspector.gd:16, 65-69, ui/rune_inspector_graph.gd, ui/craft_graph_draw.gd ve tests/test_ui_inspect.gd (TODO.md:1191 ile birleştirildi). Hasar/etki eğrisi grafiği istenmemiştir. | Müfettiş panelinde seçilen rünün salt-okunur Rün Dili ağaç grafiğinin görünmesi. |
| 1192 | UI cila + UI VFX/hareket ve geçiş animasyonları | `TASARIM/UI` | ui/ui_fx.gd, work/ui_motion (Codex c2 + Claude görsel kabul). | Pencere açılış, kart seçim ve rün yerleştirme animasyonlarının akıcı hissedilmesi. |
| 1193 | Uyarlanabilir VFX motoru + anime impact efektleri | `TASARIM/UI` | data/vfx_styles_v1.json, scripts/vfx.gd, tests/test_vfx_system.gd:236/236, tests/artifacts/claude_c9/zoom_burst.png. Temel motor tamamlandı (TODO.md:1193). Kalan tek iş: Blender MCP bağlanamadığı için mesh tabanlı anime parçaların (kavisli kesik, darbe yıldızı) Blender açılınca teminidir (Claude). | Blender MCP açıldığında mesh tabanlı anime vuruş parçalarının temin edilmesi. |
| 1194 | Tam kabul + son kapanış raporu | `ORTA` | work/orch/PLAN.md:45-50 C8 ve C10 adımları. GPU testlerini (tests/rendered.sh) Neon çalıştıramaz (work/orch/COMMON.md:14); tam kabul ve son rapor Claude'a aittir. | tests/run.sh, tests/python/run.sh, tests/rendered.sh ve sandbox smoke testlerinin yeşil olması. |

---

## 3. Sınıf Başına Dağılım ve İstatistikler

| Sınıf | Madde Sayısı | Yüzde | Açıklama ve Eylem Önerisi |
|:---|:---:|:---:|:---|
| `BITMIS_ISARETLENMEMIS` | 128 | %60.1 | Doğrudan `[x]` olarak işaretlenip `TODO.md` temizlenebilir. |
| `ESKIMIS` | 64 | %30.0 | Geçersiz/tarihi maddeler; `TODO.md`'de üstü çizilebilir veya kapatılabilir. |
| `KULLANICI_KARARI` | 6 | %2.8 | Kullanıcıya kısa anket/soru olarak sunulmalıdır. |
| `TASARIM/UI` | 6 | %2.8 | Penpot ikonları (14 kule), UI hareket cilası ve anime VFX geliştirmeleri. |
| `BASIT` | 3 | %1.4 | Hızlı Codex görevleri (kamera zoom-out, otomatik kayıt UI'ı, dışa aktarma kontrolü ve temizlik). |
| `ORTA` | 3 | %1.4 | Canlı orkestrasyon planındaki Neon ve Claude şeritleri (`v4_finish`, `camp_spread`, tam kabul). |
| `ARASTIRMA` | 3 | %1.4 | Derin donanım/profiler analizleri (iGPU, overdraw, CPU/GPU matrisi). |
| **TOPLAM** | **213** | **%100.0** | **213 açık maddenin tamamı sınıflandırılmıştır.** |

---

## 4. Kullanıcı Kararı Bekleyen Maddeler (KULLANICI_KARARI)

Aşağıdaki 6 madde projenin kod mimarisinden bağımsız olup, tamamen oyun tasarımı ve oyuncu hissi tercihidir:

1. **Satır 208 (Gelecek Mekanik Adayları M10–M14):** Golem (M06) uygulandı; kalan mekanik adaylarının (M10-M14) v1/v2 yol haritasına alınıp alınmayacağı.
2. **Satır 466 (21:9 Ultrawide Kamera Kuşağı):** Ultra geniş ekranlarda apron payının 24 mü yoksa 28 hücre mi tutulacağı.
3. **Satır 725 (Harita / Biyom / Kamp Seçimi):** Harita sonrasında yeni haritaya geçiş, biyom çeşitliliği ve kamp bosslarının kapsamı.
4. **Satır 930 (Ekonomi ve Ödül Dengesi):** Taş birikimi, tüccar fiyatları ve harita sonu ödül akışının oyuncu deneyimi açısından değerlendirilmesi.
5. **Satır 961 (VFX Alan Boyutu):** VFX efektlerinin hedef çevresindeki genişlik çarpanının `1.75` mi yoksa `1.0` mı tercih edileceği.
6. **Satır 1020 (Erken Ucuz Golem Üretimi):** Ucuz golem craftının oyun içi dalga savunmasında aşırı güçlü veya zayıf olup olmadığının kullanıcı tarafından denenmesi.

---

## 5. Canlı Görev Havuzu ve Ajan Dağılımı

Rapor sonucunda `TODO.md` temizlendiğinde geriye kalan **aktif geliştirme maddeleri** şu şekilde dağıtılmalıdır:

### Codex Görevleri (BASIT - 3 Madde)
- **Satır 529:** Kamera azami uzaklaşma mesafesinin artırılması (`scripts/camera_rig.gd`).
- **Satır 1075:** Otomatik kayıt ayarları ve yükleme listesi UI (`work/orch/PLAN.md autosave_ui` / Codex c1; not: `TODO.md:1185` ile tamamlanıp `tests/test_autosave_ui.gd` ve `ui/hud_pages.gd:130` içine birleştirildi).
- **Satır 1179:** Claude salt-okuma denetimi kalanları: `work/export_ready` (`ProjectSettings.globalize_path` riski) ve `work/v8_leftovers` (artık klasör temizliği) — Codex c2. (Not: 4 dosyada kule slot çakışması `TODO.md:8-9` ile zaten çözülmüştür).

### Neon ve Claude Görevleri (ORTA - 3 Madde)
- **Satır 1053:** Kamp alanının yolun sağına ve soluna organik yayılması (`scripts/world/world_gen.gd`, `work/camp_spread`, Neon).
- **Satır 1177:** Crafting Motoru V4 eksiklerinin tamamlanması (`scripts/rune_lib.gd`, `scripts/rune_modes.gd`, `ui/craft_table.gd`, `ui/craft_graph_expanded.gd`, `work/v4_finish`, Neon).
- **Satır 1194:** Tam test kabulü ve orkestrasyon kapanışı (Claude görevi, `work/orch/PLAN.md:45-50`; GPU render testleri `tests/rendered.sh` Neon tarafından çalıştırılamaz, `work/orch/COMMON.md:14`).

### Tasarım ve UI Görevleri (TASARIM/UI - 6 Madde)
- **Satır 783:** Uzaklaşınca dekorasyonların görünürlük ve ölçek estetik kabulü.
- **Satır 963:** Blender MCP bağlantısı / anime vuruş parçacık meshlerinin temini (Blender açılınca).
- **Satır 1110:** Penpot'ta 14 kule gövdesi için özgün rünik ikon tasarımı.
- **Satır 1178:** 14 kule gövdesi için gömülü yer tutucusuz temiz Penpot Rün Dili kule ikonlarının export edilmesi (Penpot / Claude; kart yuva çakışması `TODO.md:8-9` ile çözülmüştür).
- **Satır 1192:** UI hareketleri, geçiş animasyonları ve cilalama (`ui/ui_fx.gd`, `work/ui_motion`, Codex c2 + Claude görsel kabul).
- **Satır 1193:** Anime tarzı etki çizgileri ve uyarlanabilir VFX motoru (temel motor `TODO.md:1193` ile tamamlandı; kalan tek iş: Blender MCP bağlanınca mesh tabanlı anime vuruş parçalarının eklenmesidir, Claude).

### Araştırma Görevleri (ARASTIRMA - 3 Madde)
- **Satır 376:** W2 Darboğaz matrisi (CPU vs GPU).
- **Satır 383:** W8 VFX saydamlık üst üste çizim (overdraw) analizi.
- **Satır 415:** Z iGPU takılmaları (Mesa/OpenGL sürücü gecikmeleri).

---
*Rapor sonu.*

---
## Claude değerlendirmesi (22 Kas 08:05)
QA REVIEW_2 haklı (satır kanıtları, 1075 sınıfı, attack_interval çelişkisi). Sınıflandırma yine de satır satır doğrulandı
(191 satırın 191'i açık madde ve özetle eşleşti; 8 rastgele örnek elle karşılaştırıldı) → `work/orch/apply_triage.py`
ile `TODO.md`'de 128 BITMIS + 63 ESKIMIS (+1075) `[x]` yapıldı, her satıra iz notu eklendi. BASIT: AF12 → `work/camera_zoomout`.
TASARIM: 14 kule gövdesi Rün Dili ikonu → Claude C11. ARASTIRMA (W2, W8, Z) ve gelecek-mekanik kayıtları açık kalır.
KULLANICI_KARARI: 961 (1,75 korunur — kullanıcı daha geniş "impact" istedi), 466 (kullanıcı "24 kalsın" demişti → kapandı);
ekonomi (930), ucuz golem denemesi (1020), M10–M14 / gelecek mekanikler (208, 725) oyun testi / kullanıcı konuşması ister.
