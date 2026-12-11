# RuneCraft inceleme düzeltmeleri

Yama, `repo_base` kopyasına göre hazırlanmıştır. Çalışma ve test çıktıları görev kopyasındadır.

## Bulgular

Aynı kimlik farklı raporlarda kullanıldığında rapor adı tabloda belirtilmiştir. Aynı hatayı gösteren kimlikler tek satırda yer alır.

| Kimlik | Sonuç | Kod ve regresyon |
|---|---|---|
| E01 | Gerçek | `scripts/enemy_camps.gd:329`, `scripts/camp_threat.gd:162`, `scripts/game.gd:1213`. Sınırı sıfır olan mühür eskortu normal birlik olur. Kayıtlı kuyrukta kalan eski geçersiz birlik de çıkışta çevrilir. `test_review_fixes.gd`, `test_v3_seals.gd`. |
| Yapılar S01 | Gerçek | `scripts/structures.gd:671`, `scripts/save_codec.gd:170`. Kemer yalnız lanetlerden oluşuyorsa oyuncu mevcut bir laneti değiştirebilir. `test_review_fixes.gd`. |
| TX-06 | Gerçek | `scripts/intro_director.gd:228`. Yarım kesilen etkin tanıtım, eğitimin dinlediği `intro_finished` olayını bir defa gönderir. `test_review_fixes.gd`. |
| A-01, A-04 | Gerçek | `ui/meta_menu.gd:1393`, `scripts/run_v3.gd:24`. Devam geçişi gerçek yükleme yükünün `run.modifiers` alanını kullanır. `test_review_fixes.gd`. Ana menünün yeni koşu menü bölümleri yeni koşu ayarına bağlı kalır. |
| L-01 | Gerçek | `scripts/structures.gd:134`. Mektup teklifi mevcut eser seçimini açar. Mektup kapanış kodu yeni açılan seçimin üzerine yazmaz. `test_review_fixes.gd`, `test_events_v3.gd`. |
| L-02, AE-05, L-06 | Gerçek | `scripts/events.gd:547`, `scripts/bazaar_v3.gd:1126`. Mektup sandıkları ikinci ücret olmadan raf ve paket akışına girer, alınmamış mektup sandığı sonraki haritaya geçer. Uygun kart üretemeyen sandık için mektup ücreti alınmaz. `test_events_v3.gd`. |
| F05, RUN-13 | Gerçek | `scripts/run_v3.gd:273`, `scripts/meta/account.gd:119`, `scripts/save_system.gd:263`, `scripts/game.gd:597`. İnanç değişiklikleri dalga çözümünde, başarılı koşu kaydında ve normal sahne çıkışında diske yazılır. `test_review_fixes.gd`. |
| RUN-02, F06 | Gerçek | `scripts/run_v3.gd:282`, `scripts/enemy_camps.gd:365`, `scripts/game.gd:3039`. Hesap, koşu başına ödüllendirilmiş öldürme sayısının tepe değerini korur. Eski bir anlık görüntüden tekrar oynatılan sayı aralığı yeniden İnanç ödemez. Sonlandırılmış koşu duraklatma menüsünden yeniden yüklenemez. `test_review_fixes.gd`. İnanç ağacının etkin parametrelerini hesapla tamamen ayırma açık. |
| AE-01, RUN-03 | Gerçek | `scripts/game.gd:1682`, `scripts/game.gd:2194`, `tools/balance_calc/model.py:256`. Canlı öldürme ve dalga manası v3 değerlerini, öldürme taşı veri çarpanını okur. `test_review_fixes.gd`, `test_balance_calc.py`. |
| F01 | Gerçek | `scripts/meta/spec_combat.gd:13`, `scripts/combat.gd:1229`. `poison.plague` İnanç ağacı etkilerinden okunur ve eski uzmanlık profili olmadan ölümde yayılır. `test_review_fixes.gd`. |
| F02, F03 | Gerçek | `scripts/meta/faith_tree.gd:164`, `scripts/save_system.gd:619`. Efsanevi gövde kendi mekanik düğümünü gerektirir. Yeni v3 gövde birleştirme tavanı G2, CRAFT_R3 ile G3 olur. Eski anlık görüntüler kendi tavanını korur. `test_review_fixes.gd`. |
| F04 | Gerçek | `ui/meta_trees_view.gd:448`. Eski ağaç ekranının koşuyu sonlandırma işlemi seçili profilin koşu ve arşiv yolunu kullanır. |
| Kuleler BUG-01, BUG-02, BUG-03, BUG-08, BUG-11 | Gerçek | `scripts/bodies.gd:217`, `scripts/tower.gd:458`, `scripts/support/support_runtime.gd:254`, `scripts/combat_statuses.gd:257`, `scripts/enemy_support.gd:68`. Gövde atış süresinde canlı hız ve hedef eşiği kullanılır. Durum yaması, verilmiş DoT kaydının ölüm/iyileşme/yoğunluk okumalarına taşınır. İç sersemletme ve dondurma aynı kontrol kapısından geçer. Sarsıntı alt kolları kabul edilen olayda çalışır. `test_review_fixes.gd`, `test_support_system.gd`. |
| Kuleler BUG-04 | Gerçek | `scripts/combat_propagators.gd:59`. Delme, meteor, yol, çağrılan doğal saldırı ve çoklu darbe dönüşümleri işleyicinin kullandığı alt olaya eklenir. `test_support_system.gd` ortak destek akışını sınar. Beş taşıyıcının her biri için ayrı senaryo açık. |
| Kuleler BUG-05, BUG-07, BUG-10 | Gerçek | `scripts/merchants.gd:890`, `scripts/merchants.gd:977`, `scripts/game.gd:2408`, `scripts/bazaar_v3.gd:864`, `scripts/bodies.gd:294`. Tek gövde fişi ödenen tutarı saklar. Pakette tutar alma haklarına bir kez bölünür. Gövde fiyatı özel indirimle hesaplanır. Prizma, seçilen hedefi ilk sıraya alır. `test_review_fixes.gd`, `test_tower_price_model.gd`. |
| Üretim S01, G01 | Gerçek | `scripts/combat.gd:143` canlı vNext'i genişlik öncelikli teslimat dalına alır. DECISIONS §12 ve M01 ile Python sırası esas alındı. `test_review_fixes.gd`, `test_crafting_v4.gd`, Python derleyici eşliği. |
| Üretim S02 | Gerçek | `ui/graft_ring.gd:297`. Bağlama uymayan doğal metin satırı çıkarıldı. Seçicide mevcut aşı sonucu metni gösterilir. `test_tips_v2.gd` Türkçe ve İngilizce önizlemeyi denetler. |
| T-01, T-03, T-05, T-18 | Gerçek | `test_v3_artifacts.gd`, `test_crit_v3.gd`, `test_spec_v3_effects.gd`, `run_all.gd`, `test_review_fixes.gd`. Eski eser yolu, soğuk, alan ölçeği, gerçek v3 başlangıcı ve kayıt doğrulayıcısı için çalışan kontroller eklendi. |
| E02, RUN-10, E12 | Gerçek | `scripts/enemy_camps.gd:187`, `scripts/game.gd:2087`. Her kol kendi dalgasının ölçeğini ve elit kotasını kullanır. Sonradan doğan birlikler elit kotası harcamaz. `test_review_fixes.gd`. |
| E04, RUN-07 | Gerçek | `scripts/game.gd:2111`, `scripts/enemy_info.gd:25`. Kademenin tanımlı ek zırhı v3 birliğine ve önizlemesine uygulanır. `test_review_fixes.gd`. |
| RUN-06, E09, L-04 | Gerçek | `scripts/structures.gd:273`, `scripts/game.gd:1556`. Mühür önizlemesi yalnız seçeneğin yeni adımını kullanır. Mektubun ek seçimi seçenek listesine yansır. `test_review_fixes.gd`, `test_run_v3_flow.gd`. |
| A-02, L-03 | Gerçek | `events.gd`, `game.gd`, `enemy_camps.gd`, `combat.gd`, `bazaar_v3.gd`. Mana, taş, öldürme manası, İnanç, rün, yanma ve kule fiyatı büyümesi okumaları bağlandı. Harita öğesi, simya takası ve dalga önizlemesi açık. |
| A-03, AE-06, L-05, L-08 | Gerçek | `events.gd`, `v3_artifacts.gd`, `game.gd`, `enemy_camps.gd`, `tower.gd`. Kale azami canı, aşı ücreti, dalga manası, şampiyon ödülü, menzil ve şampiyon sızıntı eksenleri okunur. Eski katalog satırı ekseni için v4’te doğrudan eşdeğer yok. `test_events_v3.gd`, `test_review_fixes.gd`. |
| L-07, L-14, L-25 | Gerçek | `bazaar_v3.gd`, `game.gd`, `events_v2_build.py`. Adı olan tüccarın mesleği değiştirilmez. Kapalı Çarşı giriş ve kasa işlemini keser. Eski üretici, güncel tüccar kataloğunun üzerine yazmayı reddeder. |
| AE-04 | Gerçek | `game.gd`, `save_system.gd`, `artifacts.gd`. Harita açılış kancası dünya yeniden kurulduktan ve yükleme sonrası eserler geri geldikten sonra çalışır. |
| AE-09, AE-17, TX-02, TX-03, TX-04, TX-05, E10 | Gerçek | `artifacts.gd`, EN/TR locale, `rune_describe.gd`, `enemy_info.gd`. V3 eser değerleri, yolların kısa metinleri, kalan sürenin tamamını taşıyan Bulaşma, birleştirilmiş Aşındırma değeri ve şampiyon canlı/öngörülen canı gösterilir. `test_v3_artifacts.gd`, `test_enemy_info.gd`. |
| AE-36 | Gerçek | `ui/pack_stage.gd:273`. Kazanılan zar kartı yüzü kapalıyken tıklama kartı çevirir. Yüzü açıkken alma işlemi çalışır. İşlevsel değişikliğin görsel kabulü bekliyor. |
| Kararlar BUG-2, AE-13 | Gerçek | `scripts/bazaar_v3.gd:1102`. Desteklenmeyen mega rün sandığı yerine desteklenen büyük rün sandığı eklenir. |
| Yapılar S02, S03, S05, S06, S07 | Gerçek | `scripts/structures.gd:774`, `scripts/structures.gd:1641`, `ui/structure_decision.gd:2365`. Mağara çantası teslimden önce tekrar denetlenir, lanet çantayla birlikte taşınır, boş ödüllü sonuç mevcut bildirime geçer, v3 karar türleri kayıtta kabul edilir, ertelenmiş lanet kararı açılınca varsayılan seçim planlanır. |
| TX-07, TX-08, TX-09, E18 | Gerçek | `scripts/intro_director.gd:44`, `scripts/intro_director.gd:221`. Harita değişiminde etiketler temizlenir. Şampiyon tanıtımı hesapta hatırlanır. Alt türler birinci tanıtımı yeniden durdurmaz. `test_review_fixes.gd`. |
| RUN-08, RUN-20, RUN-21 | Gerçek | `game.gd`, `save_codec.gd`, `events.gd`. Harita bonusu canlı kademeyi kullanır, v3 kamp kaydı doğrulayıcıya girer, olay okuması yazılan mühür alanını kullanır. |
| T-14, T-15 | Gerçek | `rules/python/v3_mods.py:13`, `rules/python/enemy_support.py:10`. Ortak tavanlar, liste statları ve en güçlü iyileştirme azaltması referansa taşındı. `test_v3_stats.py`, `test_enemy_support.py`. |
| RUN-01, AE-02, AE-03, AE-08, AE-18, RUN-05, E05, L-16, TX-01, Kuleler BUG-06, Kararlar BUG-1 | Zaten düzeltilmiş | Başlangıç kopyasında `settle_run("won")`, mühürlü öldürme ödemesi, yükleme sonrası `sync_build`, tek kale gövde fiyatı ve kesilmemiş İngilizce eser metinleri mevcut. |
| T-30 | Uydurma | İnceleyicinin kopyasına ilişkin eksiklik bu görev kopyasında geçerli değil. Üç test komut dosyası mevcut. |
| RUN-11 | Gerçek | `strip_gen.gd` güncel şablon havuzunu kullanıyor. Nehir için `gen` ayrımı var. Şablon kimliğinin geçmişini sabitleme bu görevin yasaklı harita üreticisi alanında. |
| E03, RUN-09, E06, E07, E11 | Gerçek | Şampiyon canı eski kamp faktöründen geliyor, yeni birliklerin bir bölümü için temas hasarı tanımlı değil. Şampiyon eskortu, temas hasarı ve yavru mana ağırlığı denge kararı gerektiriyor. |
| Yapılar S04 | Gerçek | Gözcü disk açıyor. Aynı yolu yeğleme DECISIONS’ta beklemede. Sis yerine yalnız kamp keşfi ve boş aday telafisi Claude’un kararı. |
| L-09, L-10, AE-07, TXT-02, Kuleler BUG-09 | Gerçek | Sırasıyla eşya seçicisi, kurban seçicisi, lanet kartı, destekçi açıklaması ve Akıntı’nın karo alanı. Görsel/etkileşim veya denge tasarımı gerekiyor. |
| AE-15 | Gerçek | Eski R08 V2 paket kolunda uygulanmıyor. R08 zaten v3 eser havuzunun parçası değil. V2 paket boyutu ve kart sınırları için uyumluluk çalışması açık. |
| F07 | Gerçek | `scripts/meta/faith_tree.gd:201`. Eski derece/aşı tavanları korunur ve eski meslekler güncel karşılıklarına çevrilir. Önceden göçmüş hesap yalnız yetki onarımı alır. `test_faith_tree_v3.gd`. |
| Üretim S16 | Gerçek | Kayıt şeması dolaşımı iteratif, derleme özyinelemeli. Eski derin tarifleri düşürmeden sert bir sınır koyma veya derleyici dönüşümü bu yamada yok. |
| T-02, T-04, T-08, T-09, T-11, T-12, T-13, T-16, T-19, T-20, T-21, T-22, T-24, T-27 | Gerçek | Test atlamaları, GPU paket akışı, duvar saati eşiği, atomiklik kapsamı, sabit kilit yolu, RNG eşliği, savaş senaryosu kapsamı ve test keşfi ayrı iş olarak açık. T-05 ve T-18 için eklenen açılış/kayıt kontrolleri bu açıkların tamamını kapsamıyor. |
| Kuleler TAN-01, Mimari öneriler, Mektuplar R-1, Yapılar R1 | Gerçek gözlem | Birden çok fiyat otoritesi ve uyumluluk yolları var. Genel yeniden düzenleme ya da yeni tasarım kararı verilmedi. |

## Ölçülen mana

`tools/balance_calc/model.py` ile aynı 32 örnek ve 33 dalga kullanıldı. Tablo, her haritanın tüm öldürme, dalga bitişi ve şampiyon manasını gösterir. Başlangıç cüzdanı, mühürler, çift dalga, eserler, Mana rünü ve söküm/harita geçişi gelirleri bu karşılaştırmanın dışında. Canlı oyun süresi veya kazanma oranı ölçümü yapılmış sayılmaz.

| Harita | Kademe | Eski öldürme | Yeni öldürme | Eski dalga | Yeni dalga | Eski toplam | Yeni toplam | Fark |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1 | 524,44 | 437,03 | 825,00 | 375,00 | 1.449,44 | 912,03 | −537,41 |
| 2 | 2 | 728,81 | 698,45 | 1.005,00 | 552,00 | 1.940,81 | 1.457,45 | −483,37 |
| 3 | 3 | 551,63 | 597,59 | 825,00 | 487,50 | 1.558,63 | 1.267,09 | −291,53 |
| 4 | 4 | 885,19 | 1.069,60 | 1.005,00 | 696,00 | 2.151,19 | 2.026,60 | −124,59 |
| 5 | 6 | 729,00 | 1.063,13 | 825,00 | 656,25 | 1.834,00 | 1.999,38 | +165,38 |
| 6 | 7 | 1.133,25 | 1.794,31 | 1.005,00 | 912,00 | 2.480,25 | 3.048,31 | +568,06 |

Ham veri `repo/tests/artifacts/review-mana-by-map.json`. Hazine taşları tam sayı olduğundan v3 taş katsayısı her öldürme ödemesinde diğer çarpanlarla birlikte uygulanıp bir kez yuvarlanır.

## Claude’a kalan tasarım kararları

- Kemer ve sandık kartında lanetin gösterimi, mektupta eşya/kurban seçiminin açılması ve destekçi kartında etki özeti.
- Gözcünün yalnız kamp bilgisini açması, aynı yol tercihinin uygulanması ve hedef kalmadığında verilecek karşılık.
- V3 şampiyon can tablosunun hangi kaynağı izleyeceği, eksik temas hasarı sayıları ve yavruların öldürme manası.
- Mevcut v4 çarşısında eski katalog satırı lanetinin ve mektupların simya takasının neyi değiştireceği.

## Kayıt ve kabul

- Kayıt sürümü 14. Yeni paket fişlerinde `paid` saklanır. Eski fişte kaynak teklifi korunmuşsa ödenen tutar oradan okunur. Eski oyun kayıtlarının koşu türü ve gövde tavanı kendi anlık görüntüsünden gelir.
- Mühür eskortunda kampın çıkaramadığı türün yerine aynı sayıda normal birlik gönderilir. Kemer tamamen doluyken mevcut lanetlerden birini değiştirmek slot sayısını korur. İnanç mükerrer ödeme eşiği hesapta koşu kimliğine bağlıdır. Aynı koşuda eski kayıttan farklı bir rota seçildiğinde toplam öldürme sayısı önceki rekoru geçene kadar ikinci ödeme yapılmaz.
- Yeni sanat ihtiyacı uygulanmadı. Lanet işareti, seçim ekranları ve destek açıklamaları için mevcut bileşenlerin nasıl kullanılacağı Claude’un tasarım kararıdır.
- İlk tam Godot denemesi 1.200 saniyelik sınırda durdu. Tamamlanan 167 dosyada 29.071/29.109 kontrol vardı. 11 eski beklenti yeni maliyet/lanet davranışına göre düzeltildi. Dünya ve dekorla ilgili öteki 27 hata temel kopyada aynı hata metinleriyle yeniden üretildi (`review-baseline-world.log`, 412/439).
- Düzeltmelerden sonraki odak koşusu **662/662**. Mağara laneti 92/92, tüccarlar 85/85, paket 257/257, QoL 88/88, inceleme 55/55, canlı v3 44/44, V2 tüccar 40/40 ve keşif 1/1. İnanç ağacının da sınandığı diğer odak koşusu **126/126**, İnanç ağacı 26/26.
- Kilit altındaki son tam `bash tests/run.sh` koşusu yaklaşık 18 dakika 7 saniyede 233 dosyayı tamamladı. **41.964/42.009** kontrol geçti, **226/233** dosya hatasız, çıkış kodu 1. Sonuç `repo/tests/artifacts/bg/review-acceptance-final.log`. Çıkışta 2.347 ObjectDB örneği için temizlik uyarısı kaydedildi. Betik veya test sürücüsü hatası görülmedi.
- Tam koşudan sonra aşı önizlemesi, paket bedeli ve sıfır limitli mühür eskortu için toplam 6 eski test beklentisi düzeltildi. Çalışma kopyasında eksik VFX referansı 12 dosya-varlığı hatasına neden oldu. Ana projedeki `tests/artifacts/visual_v1/baseline/vfx.gd` aynı SHA-256 ile çalışma kopyasına alındı. Bu test girdisi yama dışında.
- Etkilenen beş dosyanın kilitli tekrarı **1.796/1.796**, çıkış kodu 0. İpuçları 1.269/1.269, arayüz hareketi 66/66, mühürler 65/65, görsel kapsam 261/261, görsel QA 134/134 ve keşif 1/1. Kaynak `repo/tests/artifacts/bg/review-final-tail-regressions.log`. Beş dosyanın son sonuçlarıyla güncellenen Godot toplamı **41.994/42.021**, **231/233** dosya hatasız. Kalan 27 hata temel kopyada eşleşen 18 dekor ve 9 yol kontrolü. Tam koşudan sonra ikinci bir tam koşu başlatılmadı.
- Sandbox gerçek sonuç üretti. 52,0 saniye, 71 çıkış, 60 öldürme, 0 kaçak, 1.608 gerçek hasar, 30,92 gerçek DPS. Sonuç `repo/tests/artifacts/review-sandbox-smoke.json`.
- Denge hesaplayıcısı 39/39. İlk fabrika çalışması 84/92, on eksik karşılaştırma dosyası ana proje kaynaklarından test kopyasına alındıktan sonra 92/92. Fabrika referansları ve VFX için gereken mevcut voksel ölçeği yalnız test kopyasına alındı. Bu girdiler yamaya dahil edilmedi.
- `bash tests/python/run.sh` **546 geçti, 1 başarısız, 2 atlandı** (549 unittest). Standart koşu esersiz tarihsel örneğin eşitlik kontrolünde durdu. Aynı kontrol temel kopyada da ilk örnek ve fark boyutu dahil aynı sonucu verdi. Başarısız testten sonraki komutlar ayrıca tamamlandı. 53/53 ve VFX bölümünde 50 geçti, 1 atlandı. Tekilleştirilmiş toplam **649 geçti, 1 başarısız, 3 atlandı** (653 unittest). Mekanik senaryoları 203/203, diğer eşlik kontrolleri 1.299/1.299.
- Derleyici eşliği 3.098/3.098 genel, 219/219 seçili, 31/31 alan, 650/650 Rüzgâr. Eser çalışma zamanı eşliği 13/13 eser ve 39 değer. Monotonluk 462 eklemede %2'yi aşan düşüş bulmadı.
- Aşı fixture üreticisi başlangıç kopyasında `F035: 'ops'` hatası veriyordu. `tools/crafting_v4/build_130_fixtures.py` yeni Aşındırma dönüşümünü ve güncel Su operatör adlarını tanır. Sabit fixture değişmeden 130/130 karşılaştırma geçti.
- L-25 kontrolünde v2 üreticisi güncel kataloğa yazmayı reddetti. Olay verisi ile EN/TR dosyalarının üç SHA-256 değeri eşleşti.
- Godot statik tip taraması 0 hata ve 2 mevcut uyarı verdi. Uyarılar `enemy.gd:1001` ve `vfx.gd:1242` satırlarındaki `get_node` tür çıkarımıyla ilgili.
- Başsız içe aktarma tamamlandı ve günlükte Godot betik hatası yok. Yama temel dosyaların ayrı kopyalarına uygulandığında değişen 56 dosya çalışma kopyasıyla bayt düzeyinde eşleşti.
- Donanım kilidi nedeniyle Godot başsız çalıştırılır. GPU ve görsel kabul Claude’un host aşamasında kalır. Yerleşim denetimi çalışma kopyasında bulunmayan `production/specs/asset_manifest.json` nedeniyle çalışmadı.

STATUS: PARTIAL — temel kopyada da görülen 27 Godot ve 1 Python kabul hatası ile tabloda belirtilen açık bulgular.
