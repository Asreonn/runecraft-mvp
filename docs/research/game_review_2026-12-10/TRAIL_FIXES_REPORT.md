# RuneCraft ikinci tur inceleme düzeltmeleri

`TRAIL_VERIFIED.md` satırları görev kopyasındaki kod ve `repo_base` ile yeniden karşılaştırıldı. Aşağıdaki dosya yolları `repo/` köküne göredir. `[D]`, `[P]`, `[C]` ve `[M]` sırasıyla `tests/test_review_fixes2.gd`, `tests/test_review_fixes2_bazaar.gd`, `tests/test_review_fixes2_combat.gd` ve `tests/test_review_fixes2_meta.gd` dosyalarındaki regresyonları gösterir. `[R1]` ilk turdaki `tests/test_review_fixes.gd` kontrollerini gösterir.

## Mimari ve ekonomi

| Bulgu | Durum | Kod ve regresyon |
|---|---|---|
| architecture N-01 | Zaten düzeltildi | `scripts/game.gd:1647` etkin kademeyi kullanıyor. `[D]` başlangıç kademesi ve mühür artısıyla ödemeyi ölçüyor. |
| architecture N-02 | Düzeltildi | `scripts/run_v3.gd:145`, `scripts/game.gd:3262`, `scripts/bazaar_v3.gd`, `scripts/rune_store.gd:281`, `scripts/save_codec.gd:410`. Ödenmiş mana, birleştirme ve kayıt dönüşü `[D]`. |
| architecture N-03 | Düzeltildi | `scripts/game.gd:1629`, `scripts/rune_store.gd:194`. İşlik tabanı, bekleyen aşı, kök değişimi, çıktı ve kurtarma envanteri aynı sahiplik listesinden okunuyor. `[D]` gerçek söküm ödemesi. |
| architecture N-04 | Düzeltildi | `scripts/game.gd:1929,2050`. Klasik sayı ve aralıklar gerçek dalga zamanlamasından geliyor. `[D]` çarpana girmeyen türleri içeriyor. |
| architecture N-05 | Düzeltildi | `scripts/meta/slots.gd:112`. Hesap bağımlılığı yuvanın ters `preload` kenarından çıkarıldı. `[M]` bağımlılık ve yuva kontrolü. |
| architecture N-06 | Kapsam içi bölüm düzeltildi | `ui/hud.gd`, `scripts/vfx.gd:433`, `scripts/events.gd`, `scripts/artifacts.gd`, `scripts/unlocks.gd`. Üç çağrısız API ve üç boş HUD üyesi kaldırıldı. Tohumlu RNG çekişi korundu. `tests/test_qol.gd`, `tests/test_v8.gd` ve iz deneyi. `terrain_view.set_zoom` ve `world_builder.prop_position` görev dışındaki dünya dosyalarında kaldı. |
| architecture N-07 | Düzeltildi | `tools/perf_v2_sandbox_trace.gd:50`. Geçersiz düşman üyesi çıkarıldı. Gerçek sandbox üzerinde iz çalıştırıldı. |

## Eserler, paketler ve ekonomi

| Bulgu | Durum | Kod ve regresyon |
|---|---|---|
| TE-01 | Zaten düzeltildi | `scripts/merchants.gd:1303`. V3 eser ve kumar sandığı escrow doğrulaması var. `[P]` JSON dönüşü ve teslim. |
| TE-02 | Zaten düzeltildi | `scripts/bazaar_v3.gd:1384`. Ücretsiz vitrin sandığı tahsilat yolunda da sıfır. `[P]` bakiye ve kayıt. |
| TE-03 / ND-7 | Düzeltildi | `scripts/economy.gd:51`. V3 rün teklifi ve tahsilatı aynı `shop_price` çarpanını kullanıyor. `[P]` değiştiriciyle teklif ve ödeme. |
| TE-04 | Zaten düzeltildi | `scripts/merchants.gd:1003`. Ödenen taş payı teslim edilen gövdede tutuluyor. `[P]` teslim ve fiyat. |
| TE-05 | Düzeltildi | `scripts/bazaar_v3.gd:336,1204`. Kumar açılışı teslim edilebilir havuzu ve gereken seçenek sayısını denetliyor. `[P]` dolu çanta ve boş havuz. |
| TE-06 | Düzeltildi | `scripts/v3_artifacts.gd:746`. Şampiyon seçkisi efsanevi taşıma sınırını uyguluyor. `[P]` sınırdaki hesap. |
| TE-07 | Düzeltildi | `scripts/bazaar_v3.gd:336`. Eski eser satırındaki eksik nadirlik katalogdan geliyor. `[P]` efsanevi kart verisi. |
| TE-08 / NT-03 | Düzeltildi | `scripts/packs.gd:41`, `data/shop_v1.json:7`. Adlandırılmış paketler etiketli gövde havuzundan çekiyor. `[P]` Deadeye ve Barrage. |
| TE-09 | Düzeltildi | `scripts/locale/en.json`, `scripts/locale/tr.json` `C04` yol kısa metni. `[M]` ve `test_roads_relic_texts.gd`. |
| TE-10 | Zaten düzeltildi | `tests/test_v3_artifacts.gd:18`. R02 artık gerçek çarpanı karşılaştırıyor. Mevcut süit çalıştırıldı. |

## Crafting ve rün simülasyonu

| Bulgu | Durum | Kod ve regresyon |
|---|---|---|
| crafting N01 | Düzeltildi | `scripts/combat_statuses.gd:1017`, `scripts/combat.gd:1770`. Aura canlı çapayı izliyor ve çapa ölünce bitiyor. `[C]`, `tests/python/test_v3_stats.py:437`. |
| crafting N02 | Düzeltildi | `rules/python/sim.py:3249`. Referans mevcut zincir menzil değiştiricisini okuyor. `tests/python/test_v3_stats.py:407`. |
| crafting N03 | Düzeltildi | `rules/python/sim.py:3275`, `rules/python/sim_geometry.py:224`. Adım katsayısı geometrik düşüşün yalnız bir kez dışına uygulanıyor. `[C]` ve `tests/python/test_v3_stats.py:414` üç adımı ölçüyor. |
| crafting N04 | Düzeltildi | `rules/python/sim_statuses.py:487`. Patlama sayacı önce düz azaltma, ardından mevcut yuvarlama ve ölçek adımlarını uyguluyor. `[C]`, `tests/python/test_v3_stats.py:428`. |
| crafting N05 | Düzeltildi | `scripts/combat_statuses.gd:128,510`. Donma reddinde bağlı nova yükü tetiklenmiyor. `[C]` birincil ve komşu retleri. |
| crafting N06 | Düzeltildi | `scripts/minis.gd:54`, `rules/python/sim.py:1343`. Kovan kabulü ve böcek üretimi toplam kotayı koruyor. `[C]`, `tests/python/test_v3_stats.py:448`. |
| crafting N07 | Düzeltildi | `scripts/tower.gd:1015`. İlave böcekler ilk doğuş sayısını değiştirmiyor. `[C]` ve `tests/python/test_v3_stats.py:456` ilk ve sonraki dalgaları izliyor. |
| crafting N08 | Düzeltildi | `scripts/economy.gd:236`, `rules/python/sim.py:2044`. Mana kotası etkin kökü ve ona taşınan dalları izleyecek şekilde eşitlendi. `[C]`, `tests/python/test_v3_stats.py:468`. |
| crafting N09 | Düzeltildi | `docs/RUNES_REPORT.md`, `tools/rune_report.py:72`. Güncel 14 rün yeniden üretildi. `--check` ve `tests/python/test_v3_stats.py:506`. |
| crafting N10 | Düzeltildi | `data/rune_mechanics_v1.json:558` açıklaması klasik para verisine bağlandı. `tests/python/test_v3_stats.py:506`. |
| crafting N11 | Düzeltildi | `[C]` ve Python karşılıkları zincir, delme, kota, eşik, aura ve kovan sonuçlarını sayısal olarak ölçüyor. |
| D01 disagreement | Eski iddia gerçek değil, referans farkı düzeltildi | Canlı yol `scripts/tower.gd:663`; `rules/python/sim.py:1372` gecikmeli meteor teslimini modeller. `tests/python/test_v3_stats.py:477,495`, eski S15 notu düzeltildi. |

## Dalgalar, kamplar ve mühürler

| Bulgu | Durum | Kod ve regresyon |
|---|---|---|
| ND-1 | V3 zaten düzeltildi, klasik çağrı tamamlandı | `scripts/enemy_camps.gd:187`, `scripts/game.gd:1247,2113`. Her akış kendi dalga numarasını kullanıyor. `[D]`, `tests/test_run_v3_live.gd`. |
| ND-2 / TF-02 / structure T02 | Düzeltildi | `scripts/game.gd:939` mevcut kapı. `scripts/merchants.gd:341`, `scripts/bazaar_v3.gd:815` uygulama girişleri de mühürü denetliyor. `[P]`, `[R1]`. |
| ND-3 / TLC-08 | Düzeltildi | `scripts/enemy_camps.gd:407`, `scripts/game.gd:1686`, `scripts/v3_artifacts.gd:746`, `scripts/artifacts.gd:222`. Para ve nadirlik kapsamı tamamlandı. `[D]` ödeme, `tests/test_v3_seals.gd` tek ödeme. |
| ND-4 | Zaten düzeltildi | `scripts/structures.gd:273`. Teklif önizlemesi gelecek mühür ve başlangıç kademesini kullanan hesapla aynı. `[M]`. |
| ND-5 | Düzeltildi | `scripts/bazaar_v3.gd:133,1204`. Yetersiz üretim teklif durumunu, cüzdanı ve RNG sayacını değiştirmiyor. `[P]`. |
| ND-6 | Atlandı | `scripts/castle_court.gd:28,166`. Dört fiziksel yuva 9 Aralık tasarımında sabit. Taşan ziyaretçiler için erişim düzeni Claude kararı. |
| ND-8 / enemies T04 | Zaten düzeltildi | architecture N-01 ile aynı. `[D]`. |
| ND-9 | Düzeltildi | `scripts/events.gd:1086`. Eski `tier` alanı güncel kademe hesabını gölgelemiyor. `[D]` ve `tests/test_events_v3.gd`. |
| ND-10 | Düzeltildi | `scripts/bazaar_v3.gd` kart yükseltme yolu. Lanet, gerçekten yükseltilebilen ve yükseltilen kartlara bağlanıyor. `[P]` derece ve nadirlik sınırı. |
| ND-11 | Düzeltildi | `[D]`, `tests/test_v3_seals.gd`. Çift dalganın dalga başına canı ile mühürlü öldürme, dalga ve şampiyon ödemeleri. |
| enemies T01 | Zaten düzeltildi | `scripts/game.gd:1686,2201`, `scripts/run_v3.gd:89`. V3 tablosu canlı yolda. `[D]` taş yuvarlama ve ardışık çarpanlar. |
| enemies T02 | Düzeltildi | `scripts/run_v3.gd:220`, `scripts/game.gd:1521`. Çift dalga veriden okunuyor. Harita başına tasarımdaki tek tanıtım korunuyor ve 0 sınırı tanıtımı kapatıyor. `[D]`. |
| enemies T03 | Ödeme düzeltildi, önizleme atlandı | `scripts/game.gd:1521` mektuptaki ek çift dalga ödülünü uyguluyor. `[D]`. İki dalga önizlemesinin gösterimi Claude tasarımı gerektiriyor. |
| enemies T05 | Zaten düzeltildi | `scripts/save_codec.gd:135`. Geçerli V3 kamp kaydı ve hasarlı durum listesi `[M]`, `[R1]`. |
| enemies T06 | Düzeltildi | `scripts/enemy_info.gd:8`, `ui/hud_status.gd:571`. Hazırlık ipucu gösterilen gelecek dalganın istatistiğini veriyor. `[M]`, `[D]`, `tests/test_enemy_info.gd`. |
| enemies T07 | Gerçek değil | `docs/DECISIONS.md` 10 Aralık can ölçeği kararı kamp ve dalga tür çarpanlarını açıkça koruyor. `scripts/enemy.gd:342` bunu uyguluyor. |
| enemies T08 | Başlık yorumu düzeltildi, önizleme atlandı | `ui/camp_inspector.gd:4,316`, `scripts/enemy_camps.gd:575`. Kod yorumu görülen türlerle eski kamp sayımlarını ayrıştırıyor. Yollu kampta planlanan ya da kalan birlik sayılarını açma kararı Claude'a ait. |
| enemies T09 | Düzeltildi | `scripts/enemy_v3_runtime.gd:181`. Ayrı eğrilerdeki ortak yol kanıtlandı. `tests/test_v3_seals.gd` ortak kolda geçişi ve ayrık kolda yerel kalmayı ölçüyor. |

## Mektuplar ve koşu akışı

| Bulgu | Durum | Kod ve regresyon |
|---|---|---|
| TLC-01 / TG-N1 | Düzeltildi | `scripts/game.gd:412,482`. İlk çarşı yenilenmeden önce olay sistemi kuruluyor. `[D]` normal `_ready` akışı ve kategori mektubu. |
| TLC-02 | Atlandı | `scripts/bazaar_v3.gd:1100`, `scripts/game.gd:1428`. Harita sıfırlaması iyileştirmeyi etkisiz bırakıyor. Etkinin yeni zamanı ya da kart içeriği Claude kararı. |
| TLC-03 | Düzeltildi | `scripts/bazaar_v3.gd:815`. Tek seferlik döviz alışverişi satın alındı olarak kaydediliyor. `[P]` dalga ve kayıt dönüşü. |
| TLC-04 | Atlandı | `scripts/bazaar_v3.gd`, `ui/card_v8.gd`, `ui/pack_stage.gd`. Lanet kartı için onaylı görsel durum sözleşmesi gerekiyor. |
| TLC-05 | Düzeltildi | `scripts/castle_court.gd:77`. Sabit avlu hücresi gerçek nehir verisiyle denetleniyor. `[D]` eş seviyede kuru/nehir hücresi. |
| TLC-06 | Düzeltildi | `scripts/bazaar_v3.gd:669`. Kategori seçimi satışları yenilemeden gezgin ve yerleşik rün havuzunu güncelliyor. `[P]`. |
| TLC-07 | Düzeltildi | `scripts/events.gd:591`. Mektup cevaplanırken bağlı meslek hâlâ kalede olmalı. `[D]` mektup ve cüzdan korunuyor. |
| TF-01 | Zaten düzeltildi | `scripts/enemy_camps.gd:329`, `scripts/game.gd:1242`. Sıfır kapasiteli refakat ve eski kuyruk yasal türe düşüyor. `[R1]`. |
| TF-03 | Zaten düzeltildi | `scripts/v3_artifacts.gd:159`, `scripts/events.gd:712`. Koşu boyunca kale canı ledger'dan yeniden kuruluyor. `[R1]`. |
| TF-04 / structure T01 | Atlandı | `scripts/events.gd:334`, `data/events_v1.json:304` ve devamı. Çalışan para eksenleri korundu. Tüketicisi olmayan eksenlerin oyuna bağlanması ya da metinden çıkarılması Claude kararı. |
| TF-05 | Düzeltildi | `scripts/game.gd:476`, `scripts/meta/progression.gd:145`, `ui/meta_menu.gd:523`. İlk kontrol noktası ve karşılığı kalmamış koşu kilidi toparlanıyor. `[D]` profil yeniden açılışı, ayrıca ilk kare deneyi. |
| TF-06 | Atlandı | `scripts/game.gd:2973`, `data/meta/faith_tree_v1.json`. İnanç düğümü ya da hız sınırı değişikliği için ürün kararı gerekiyor. |
| TF-07 | Düzeltildi | `scripts/game.gd:1974`, `scripts/enemy.gd:342`, `scripts/enemy_info.gd:8`, `tools/balance_calc/model.py:94`. Onaylı hızlı tür `0,60` katsayısı uygulanıyor. `[D]` ve Python denge modeli testi. |
| TF-08 | Kapsam içi kontroller tamamlandı | `[D]`, `[P]`, `[R1]`, `tests/test_v3_seals.gd`. Çarşı, kale, ödül ve kayıt yolları sınandı. Hız için TF-06 kararı bekliyor. |

## İnanç ağacı, yapılar, metinler ve destek

| Bulgu | Durum | Kod ve regresyon |
|---|---|---|
| skill T01 | Claude'a devredildi | `scripts/meta/faith_tree.gd:164`, `scripts/unlocks.gd:196`. Kullanıcının takip talimatıyla tüccar düğümü kapıları ana ağaçtaki etki incelemesine ait. |
| skill T02 | Atlandı | `data/meta/faith_tree_v1.json:4563`, `data/map_v3.json:95`. Desteklenen yeni ödülü seçmek ürün kararı. Üretici görev dışında. |
| skill T03 | Zaten düzeltildi | `rules/python/v3_mods.py` değer tavanları mevcut. `tests/python/test_v3_stats.py:397` sınır kontrolü. |
| skill T04 | Düzeltildi | `rules/python/crit.py:24,51,68,77`, `rules/python/v3_mods.py:167`. Referans, mevcut kritik bağlamını okuyor. `tests/python/test_crit_v3.py:98,116`. |
| skill T05 | Düzeltildi | `scripts/meta/faith_tree.gd:201`. Başlangıçta açık gövdeler göç sırasında hak tüketmiyor. `[M]`. |
| skill T06 | Düzeltildi | `data/meta/meta_rules_v1.json:9`. Tüketicisi olmayan policy bloğu kaldırıldı. `[M]` şema kontrolü. |
| skill T07 | Atlandı | Tam EV_M5 testi skill T02'nin onaylı ödül kümesine bağlı. Tüccar kapısı testi kullanıcı talimatıyla Claude'un kapsamında. |
| skill T08 | Atlandı | `data/run_v3.json:306`. Rekor ödemesinin hangi kademe/harita geçmişiyle karşılaştırılacağı için kalıcı sözleşme gerekiyor. |
| skill T09 | Düzeltildi | `scripts/meta/slots.gd:45,112,125`. Başarısız dosya yazımı başarı bildirmiyor ve etkin seçimi geri alıyor. `[M]` yazılamayan dizin. |
| structure T03 | Düzeltildi | `scripts/structures.gd:151,1652`, `scripts/save_codec.gd:509`. Paket arkasındaki ertelenmiş karar kayda giriyor. `[M]` JSON ve tekrar açılma. |
| structure T04 | Zaten düzeltildi | `scripts/intro_director.gd:217`. Harita değişimi etiketleri serbest bırakıyor. `[M]`, `[R1]`. |
| structure T05 | Atlandı | `ui/relic_reward.gd:328`. Modalın boşluk alanından tıklama geçip geçmeyeceği Claude kararı. |
| structure T06 | Düzeltildi | `scripts/events.gd:480,542`. Deterministik çekiliş dalında teslim uygunluğu ödeme öncesi kontrol ediliyor. `[D]` başarısız teslim, `tests/test_events_v3.gd` başarılı akış. |
| NT-01 | Kısmen zaten düzeltilmişti, C04 düzeltildi | C02, C03 ve S05 yol kısa metinleri kopyada vardı. TE-09 kalan C04 açığını kapattı. `[M]`. |
| NT-02 | Zaten düzeltildi | EN/TR Model A yol varyantı pasif sayaç yerine canlı etkiyi anlatıyor. `[M]`, `tests/test_roads_relic_texts.gd`. |
| NT-04 | Düzeltildi | `scripts/locale/en.json`, `scripts/locale/tr.json` `pack_kind_gamble_any`. `[M]` EN/TR çözümleme. |
| NT-05 | Düzeltildi | EN/TR kısa Steam metni tam sözcüklerle sığıyor. `[M]` metin kontrolü. |
| NT-06 | Düzeltildi | Doğrulama tablosundaki etikete rağmen gerçek `templates.op_mana_mark` eskiydi. EN/TR ve `tools/vnext/locale_vnext.py` güncellendi. `[M]` derleyici yolu ve üretici kontrolü. |
| NT-07 | Düzeltildi | `scripts/structures.gd:1367`. Yerelleştirme sayı biçimleyicisi kullanılıyor. `[M]` Türkçe ondalık. |
| NT-08 | Düzeltildi | EN/TR `enemy_portal_desc` gerçek süreyi alıyor. `[M]` iki dilde 5 saniye. |
| NT-09 | Düzeltildi | `scripts/rune_lib.gd:1338`, `rules/python/resolver.py`. `0,45` ve `1,25` hassasiyeti korunuyor. Rün kataloğundaki en çok üç ondalık basamak gösteriliyor. `[M]`, `tests/test_craft_explain.gd` ve `tests/python/test_playtest_1209.py`. |
| NT-10 | Düzeltildi | EN/TR'den tüketicisi bulunmayan 14 `body_mechanic_short_` anahtarı çıkarıldı. Dinamik erişimi dışlanamayan D6 anahtarları korundu. `[M]`. |
| towers NEW-01 | Düzeltildi | `scripts/bazaar_v3.gd:1352`. Açık destekçi havuzu boşsa kilitli gövde teklif edilmiyor. `[P]`. |
| towers NEW-02 | Düzeltildi | `scripts/support/support_runtime.gd:318`. Durum etkisi donör rünün elementini koruyor. `[D]` ateş donörü ve zehir taşıyıcısı. |
| towers NEW-03 | Düzeltildi | `scripts/support/support_coverage.gd:40,140`. Destek bölgesi gerçek iz şeridini ölçüyor. `[D]` iki nokta arası ve şerit dışı. |
| towers NEW-04 | Düzeltildi | `scripts/game.gd:3294,3589`, `scripts/rune_store.gd:182`. Sökülen destekçi yerleştirme ve değişimde modunu geri alıyor. `[D]`. |
| towers NEW-05 | Düzeltildi | `scripts/run_v3.gd` çağrısız fiyat kaynağı kaldırıldı. `tests/test_run_v3_flow.gd` canlı kale gövde fiyatını ölçüyor. |
| TG-01 | Düzeltildi | `[P]` kilitli destekçi ve `[D]` donör elementi, iz kapsamı, sök ve tekrar kur. |

## Kayıt, denge ve kabul

- Kayıt sürümü aynı. Rün `paid_mana`, gövde `support_mode` ve ertelenmiş yapı kararı opsiyonel. Eski rünlerin bilinmeyen ödemesi mevcut montaj fiyatı hesabını kullanıyor. Ödeme makbuzu olan ründe gerçek ödeme kullanılıyor. Ödeme bilgisi bulunmayan ödül rünleri de montaj değeriyle ele alınıyor. Aşı ücretinin geri ödemeye girmemesi mevcut kural. Kök değişimi ve birleştirme makbuzları tutuyor.
- Şampiyon nadirliği için mühür ödülünün 1 üzerindeki bölümü mevcut eser şansı aktarım hesabına girdi oldu. Ağırlık, açık nadirlik bantlarına aktarılıyor. Yeni denge sabiti eklenmedi. Hızlı tür oranı ve çift dalga bonosu mevcut V3 verisinden geliyor. Denge modelinde ilk haritanın ilk dalgası için etkin hızlı tür taban canı 4,79856 → 5,23479. Mühürlü şampiyon testinde %40 bonus, 40 mana ve 4 taştan 56 mana ve 6 taşa çıkıyor.
- Godot ortak yolun hücre geometrisini kullanıyor. Sürekli Python referansında birleşen harita eğrileri bulunmadığı için portal tek rota üzerinde sınanıyor. Model A sahne ve harita geçişi ödemelerinin denge hesabı `tools/balance_calc` içinde izleniyor.
- Kullanıcının ana ağaçtaki etki incelemesine bıraktığı tüccar kapıları, gövde/rün zincir ayrımı, yol akışı alanları, DoT `hit_mult`, `status_duration`, VFX boyutları ve inşa menzili önizlemesi bu yamanın konusu dışında. Yeni sanat gerekmedi. TLC-04 için lanet göstergesi tasarlanırsa görsel varlık gereksinimini Claude belirler.

| Kontrol | Sonuç | Kanıt |
|---|---|---|
| Son hedef Godot biçim / Trail | **2333/2333** | `tests/artifacts/bg/trail-final-formats.log`. Yeni dört inceleme süiti **158/158**. Ayrı geniş odak turu **1850/1850**. |
| Godot tam süit | **42.146/42.176**, 237/237 dosya tamamlandı | `tests/artifacts/bg/trail-godot-final.log`, çıkış 1. 18 dekor ve 9 bayraksız yol hatası `repo_base` ile çıktı satırı düzeyinde eşleşti. İki kalkan ipucu ve bir kaydırma beklentisi tur sırasında güncellendi. Üçü de son odak turunda geçti. Tam süit çıkışında 2347 ObjectDB nesnesi kapanış uyarısı yazıldı. |
| Godot son dosyalarla odak turu | **1607/1607** | `tests/artifacts/bg/trail-cleanup-final.log`. Düzeltme sonrası düşman ipucu **256/256**, QoL **88/88**, V8 **252/252**, dört Trail süiti **158/158**. Ardından sandbox karşılaştırması ve başsız import da geçti. |
| `repo_base` Godot karşılaştırması | **1636/1654** dünya/dekor ve **145/154** yol süiti | `tests/artifacts/bg/trail-baseline-decor.log`, `tests/artifacts/bg/trail-baseline-roads.log`. Yirmi yedi başarısızlık adayla aynı. |
| Python tam komut ve kalan komutlar | **660 başarılı, 1 bilinen başarısız, 6 atlanan** | 667 `unittest` vakası. `tests/python/run.sh` `test_no_artifact_matches_original` testinde durdu. Sonraki komutlar ayrı tamamlandı. Başlangıçta 659 başarılı ve 7 atlanan vardı. Kovan dayanıklılığının Godot çıktısı üretildikten sonra önceki atlama da geçti (**7/7**). Aynı eşitlik farkı `repo_base` üzerinde aynı satırda ve aynı 9.058 karakterlik farkla tekrarlandı. `trail-python-full.log`, `trail-baseline-historical-only.log`, `python-*.log`. |
| Python ek İnanç Ağacı kontrolü | **11/13**, iki eski hata | `test_schema_and_name_keys` ve `test_unlock_coverage_matches_game_catalogues` iki kopyada da aynı. Bu dosya standart Python komutunda yer almıyor. |
| Python derleyici ve motor eşliği | **3098/3098** standart, **219/219** seçili, **31/31** alan, **650/650** rüzgâr, **635/635** seçili mod, **13/13** eser | `tests/artifacts/bg/trail-python-full.log`. Eserlerde 39 değer karşılaştırıldı. Ek olarak mekanik **203/203**, İnanç Ağacı motoru **1299/1299**, monotonlukta 462 ekleme ve %2 üstünde sıfır düşüş. |
| Sandbox ölçümü | **PASS**, referansla bayt düzeyinde eşit | `tests/artifacts/sandbox-smoke.json`. 52,0 s, 1 kule, 71 doğuş, 60 öldürme, 0 sızıntı, 1608,0 gerçek hasar, 30,92 gerçek DPS. İz aracı 1201 kare yazdı. |
| İlk kare kayıt deneyi | **PASS** | Seed 31417 başsız oyun açılışı ardından `map1_wave000.json` ve hesap kilidi aynı koşu kimliğini taşıyor. Şema sürümü 14. İlk kapatmada Dummy çizicinin kaynak kapanış tanıları kayda alındı. |
| İçe aktarma ve proje yerleşimi | **PASS** | `tools/import_check.sh` sıfır hata. `tools/verify_layout.py` üç onaylı varlık ve sıfır hata. Görev kopyasında eksik doğrulama fixture'ları proje kaynaklarının mevcut baytlarıyla geçici sağlandı. Bunlar yamaya girmedi. |
| GPU ve ekran görüntüsü | Ana makine kabulü | Ortak kural yalnız başsız çalışmaya izin veriyor. Görsel kabul ölçülmedi. |


STATUS: DONE
