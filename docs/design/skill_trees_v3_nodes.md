# İki ağaç v3 — düğüm listesi (veriden üretildi: tools/meta/trees_v3_doc.py)
> **SUPERSEDED ROWS:** `GA_first` artık yuva vermez ve `GA_slot3`–`GA_slot6` silindi — 6 yuva baştan açık (`DECISIONS.md`, eser yuvaları bölümü). Bu üretilmiş liste o karardan öncedir; `tools/meta/trees_v3_doc.py` ile yeniden üretilmelidir, elle düzeltilmez.

Lütuf: 75 düğüm (65 satın alınabilir, 90 puan). Uzmanlık: 84 düğüm, 145 KRP toplam, tahsis tavanı 60.

## Uzmanlık (yukarı)

### Çürüme ve Tik (13 düğüm, 22 puan)
- **Kor Bilgisi** `SD1` · small · 1 puan · önkoşul: S00 — +8 % hasar (süreli hasar)
- **Uzun Yanış** `SD2` · small · 1 puan · önkoşul: SD1 — +12 % süreli hasar süresi
- **Tick Ustalığı** `SD3` · notable · 2 puan · önkoşul: SD2 — +25 % (çarpan) tik hızı
- **Süren Acı** `SD4` · small · 1 puan · önkoşul: SD3 — +8 % hasar (süreli hasar)
- **Derin Yara** `SD5` · notable · 2 puan · önkoşul: SD4 — +1 en çok yığın
- **Hızlı Çürüme** `SD6` · keystone · 3 puan · önkoşul: SD5 · dışlama: dot_tempo — +100 % (çarpan) tik hızı; -40 % (çarpan) hasar (süreli hasar)
- **Ağır Çürüme** `SD7` · keystone · 3 puan · önkoşul: SD5 · dışlama: dot_tempo — -34 % (çarpan) tik hızı; +60 % (çarpan) hasar (süreli hasar)
- **Ateş Dili** `SDF1` · small · 1 puan · önkoşul: SD2 — +12 % hasar (Yanma)
- **Kor Yatağı** `SDF2` · notable · 2 puan · önkoşul: SDF1 — +25 % süreli hasar süresi (Yanma)
- **Sinsi Zehir** `SDP1` · small · 1 puan · önkoşul: SD4 — +12 % hasar (Zehir)
- **Zehir Baskısı** `SDP2` · notable · 2 puan · önkoşul: SDP1 — +1 en çok yığın (Zehir)
- **Kan Bağı** `SDB1` · small · 1 puan · önkoşul: SD3 — +12 % hasar (Kanama)
- **Açık Damar** `SDB2` · notable · 2 puan · önkoşul: SDB1 — +25 % süreli hasar süresi (Kanama)

### Alan ve Zemin (8 düğüm, 12 puan)
- **Geniş Adım** `SA1` · small · 1 puan · önkoşul: S00 — +6 % alan yarıçapı
- **Zemin Bilgisi** `SA2` · small · 1 puan · önkoşul: SA1 — +12 % zemin alanı süresi
- **Alan Mimarisi** `SA3` · notable · 2 puan · önkoşul: SA2 — +15 % alan yarıçapı; +10 % zemin alanı yarıçapı
- **Uzun İz** `SA4` · notable · 2 puan · önkoşul: SA3 — +30 % zemin alanı süresi
- **Yayılan Zemin** `SA5` · small · 1 puan · önkoşul: SA4 — +10 % zemin alanı yarıçapı
- **Geniş Yıkım** `SA6` · keystone · 3 puan · önkoşul: SA5 — +30 % (çarpan) alan yarıçapı; -12 % (çarpan) hasar
- **Gök Taşı Yazıtı** `SAM1` · small · 1 puan · önkoşul: SA2 — +12 % hasar (Meteor)
- **Lav Damarı** `SAV1` · small · 1 puan · önkoşul: SA3 — +12 % hasar (Volkan)

### Kontrol ve Eşik (8 düğüm, 13 puan)
- **Sıkı Tutuş** `SK1` · small · 1 puan · önkoşul: S00 — +8 % durum süresi
- **Ağır Adım** `SK2` · small · 1 puan · önkoşul: SK1 — +8 % durum süresi
- **Kalıcı Baskı** `SK3` · notable · 2 puan · önkoşul: SK2 — +15 % durum süresi
- **Eşik Ustası** `SK4` · notable · 2 puan · önkoşul: SK3 — Eşik +1 adım (en az 2, tek vuruşla asla)
- **Kontrol Ustası** `SK5` · keystone · 3 puan · önkoşul: SK4 — +25 % (çarpan) durum süresi; -10 % (çarpan) hasar
- **Soğuk Nefes** `SKI1` · small · 1 puan · önkoşul: SK2 — +20 % durum süresi (Buz)
- **Buz Zorlayıcısı** `SKI2` · notable · 2 puan · önkoşul: SKI1 — Eşik +1 adım (en az 2, tek vuruşla asla) (Üşüme)
- **Islak Zemin** `SKW1` · small · 1 puan · önkoşul: SK3 — +25 % durum süresi (Islaklık)

### Kritik (9 düğüm, 17 puan)
- **Keskin Uç** `SC1` · small · 1 puan · önkoşul: S00 — +3 % kritik şansı
- **Ağır El** `SC2` · small · 1 puan · önkoşul: SC1 — +0.15 kritik çarpanı
- **Zayıf Nokta** `SC3` · small · 1 puan · önkoşul: SC2 — +3 % kritik şansı
- **Keskin Göz** `SC4` · notable · 2 puan · önkoşul: SC3 — +6 % kritik şansı
- **Ağır Darbe** `SC5` · notable · 2 puan · önkoşul: SC3 — +0.35 kritik çarpanı
- **Kanayan Kritik** `SC6` · notable · 2 puan · önkoşul: SC5 — +0.25 kritik yığın çarpanı (süreli hasar)
- **Ürperti** `SC7` · notable · 2 puan · önkoşul: SC4 — +15 % kritik durum süresi bonusu
- **Tam Kritik** `SC8` · keystone · 3 puan · önkoşul: SC4 / SC5 · dışlama: crit_way — Aşı (ikincil) hasarı da saldırının kritik anlık görüntüsünü kullanır; -20 % (çarpan) kritik çarpanı
- **Sabit El** `SC9` · keystone · 3 puan · önkoşul: SC1 · dışlama: crit_way — Kritik şansı 0.0 (kritik yok); +12 % (çarpan) hasar

### Kule Mimarisi (11 düğüm, 19 puan)
- **Kule Gücü** `ST1` · small · 1 puan · önkoşul: S00 — +6 % hasar
- **Hızlı Mekanizma** `ST2` · small · 1 puan · önkoşul: ST1 — +5 % saldırı hızı
- **Yüksek Gözcü** `ST3` · small · 1 puan · önkoşul: ST2 — +0.25 menzil (kare)
- **Uzun Nişan** `ST4` · notable · 2 puan · önkoşul: ST3 — Hedefi uçarken ölen mermi menzildeki yeni hedefe bir kez yönelir
- **Boş Atış Yasağı** `ST5` · notable · 2 puan · önkoşul: ST3 — Varışta menzilden çıkacak hedef yerine kalacak bir hedefe atış
- **Sabırlı Nişancı** `ST6` · small · 1 puan · önkoşul: ST4 / ST5 — +6 % saldırı hızı
- **İlk Tehdit** `ST7` · notable · 2 puan · önkoşul: ST2 — İlk elit görünce bir kule ona kilitlenir
- **Destek Yoğunluğu** `ST11` · small · 1 puan · önkoşul: ST2 — st3_fx_support_potency
- **Geniş Kapsama** `ST12` · notable · 2 puan · önkoşul: ST11 — st3_fx_support_radius
- **Tek Taç** `ST9` · keystone · 3 puan · önkoşul: ST6 · dışlama: tower_doctrine — En çok 4 kule; +75 % (çarpan) rün gücü; +10 % saldırı hızı
- **Sürü Doktrini** `ST10` · keystone · 3 puan · önkoşul: ST6 · dışlama: tower_doctrine — -30 % (çarpan) kule maliyeti; -12 % (çarpan) rün gücü

### Zincir ve Sekme (7 düğüm, 12 puan)
- **Uzun Kol** `SZ1` · small · 1 puan · önkoşul: S00 — +10 % zincir menzili
- **Ek Halka** `SZ2` · notable · 2 puan · önkoşul: SZ1 — +1 zincir sekmesi
- **Sekme Rotası** `SZ3` · notable · 2 puan · önkoşul: SZ1 — +1 sekme / delme / bölünme hedefi (Sekme, Delme, Bölünme)
- **İletken Hava** `SZ4` · small · 1 puan · önkoşul: SZ2 / SZ3 — +10 % zincir menzili
- **Fırtına Ağı** `SZ5` · keystone · 3 puan · önkoşul: SZ4 — +2 zincir sekmesi; -15 % (çarpan) saldırı hızı
- **Yük Taşıyıcı** `SZE1` · small · 1 puan · önkoşul: SZ2 — +12 % hasar (Elektrik)
- **Aşırı Yük** `SZE2` · notable · 2 puan · önkoşul: SZE1 — Eşik +1 adım (en az 2, tek vuruşla asla) (Yük)

### Çağrı ve Aşı (7 düğüm, 14 puan)
- **Çağrı Sesi** `SG1` · small · 1 puan · önkoşul: S00 · şart: {"requires_pool_tag": "summon"} — +10 % hasar (çağrı)
- **Sürü Bağı** `SG2` · small · 1 puan · önkoşul: SG1 · şart: {"requires_pool_tag": "summon"} — +10 % hasar (çağrı)
- **Aşı Derinliği** `SG3` · notable · 2 puan · önkoşul: S00 — +15 % hasar (aşı)
- **Aşı Ustası** `SG4` · keystone · 3 puan · önkoşul: SG3 — +30 % (çarpan) hasar (aşı); -15 % (çarpan) hasar (doğal rün)
- **Element Saflığı** `SG5` · keystone · 3 puan · önkoşul: SG3 — çağrı (Volkan, Golem, Kovan) rünleri bu yapıda hiçbir havuzda çıkmaz (Lütuf kilidi kalır); +12 % (çarpan) hasar (doğal rün)
- **Taş Muhafız** `SGG1` · notable · 2 puan · önkoşul: SG2 · şart: {"requires_rune": "golem"} — +15 % hasar (Golem)
- **Kovan Kraliçesi** `SGH1` · notable · 2 puan · önkoşul: SG2 · şart: {"requires_rune": "hive"} — +15 % hasar (Kovan)

### Mana (4 düğüm, 7 puan)
- **Mana Akışı** `SN1` · small · 1 puan · önkoşul: S00 — +6 % rün manası
- **Av Payı** `SN2` · small · 1 puan · önkoşul: SN1 — +6 % öldürme manası
- **Mana Kaynağı** `SN3` · notable · 2 puan · önkoşul: SN2 — +15 % rün manası
- **Mana Ekonomisi** `SN4` · keystone · 3 puan · önkoşul: SN3 — +30 % (çarpan) rün manası; +15 % (çarpan) öldürme manası; -8 % (çarpan) hasar

### Tüccar (9 düğüm, 16 puan)
- **Pazarlık** `SM1` · small · 1 puan · önkoşul: S00 — +15 % indirim: her tüccarda dalganın ilk alımı
- **Ek Yenileme** `SM2` · notable · 2 puan · önkoşul: SM1 · şart: {"requires_feature": "shop_reroll"} — +1 yenileme hakkı (tüccar başına, dalga başına)
- **Teklif Sabitleme** `SM3` · notable · 2 puan · önkoşul: SM2 · şart: {"requires_feature": "shop_reroll"} — +1 teklif yenilemede sabitlenebilir
- **Rün Kalitesi** `SM4` · small · 1 puan · önkoşul: SM1 — +1 tüccar seviyesi kalite zarında (rün ürünleri)
- **Gövde Kalitesi** `SM5` · small · 1 puan · önkoşul: SM4 — +1 tüccar seviyesi kalite zarında (kule gövdesi ürünleri)
- **Eksiği Gör** `SM6` · notable · 2 puan · önkoşul: SM5 · dışlama: inventory_focus — Sahip olunmayan rünler tekliflerde öne çıkar
- **Dar Uzmanlık** `SM7` · notable · 2 puan · önkoşul: SM5 · dışlama: inventory_focus — En çok sahip olduğun iki rün ailesi öne çıkar
- **Etiketli Teklif** `SM8` · notable · 2 puan · önkoşul: SM2 · şart: {"requires_feature": "shop_reroll"} — Yenilemede iki rün ailesinden biri seçilebilir
- **Toptancı** `SM9` · keystone · 3 puan · önkoşul: SM3 / SM8 — -20 % (çarpan) tüccar fiyatı; -1 eser yuvası

### Eser (7 düğüm, 13 puan)
- **Eser Sevgisi** `SE1` · small · 1 puan · önkoşul: S00 — +5 % eser etkisi
- **Şanslı Kazı** `SE2` · small · 1 puan · önkoşul: SE1 — +0.50 eser nadirlik şansı
- **Seçkin Arşiv** `SE3` · notable · 2 puan · önkoşul: SE2 — -50 % (çarpan) sıradan eser ağırlığı; +0.50 eser nadirlik şansı
- **Odak Eseri** `SE4` · notable · 2 puan · önkoşul: SE1 — Odak eserin etkisi ×1,2; diğerleri ×0,95
- **Efsane Taşıyıcısı** `SE5` · keystone · 3 puan · önkoşul: SE3 — +1 efsanevi eser sınırı; -1 eser yuvası
- **Tam Koleksiyon** `SE6` · keystone · 3 puan · önkoşul: SE4 · şart: {"requires_derived": {"artifact_slots": 8}} — +15 % (çarpan) eser etkisi
- **Eser Bakımı** `SE7` · small · 1 puan · önkoşul: SE4 — +5 % eser etkisi

Köprüler (iki yönlü alternatif yollar): SD3↔SA3, SA4↔SK3, SK4↔SC4, SC7↔ST7, ST3↔SZ1, SZ4↔SG2, SG3↔SN2, SN3↔SM4, SM5↔SE2, SDF1↔SAM1

## Lütuf (aşağı)

### Rünler (18 düğüm, 21 puan)
- **Ateş Rünü** `GR_fire` · kademe 1 · 0 puan · önkoşul: G00 · başlangıçta açık — Ateş rünü açılır (dükkan, paket, ödül)
- **Su Rünü** `GR_water` · kademe 1 · 0 puan · önkoşul: G00 · başlangıçta açık — Su rünü açılır (dükkan, paket, ödül)
- **Elektrik Rünü** `GR_electric` · kademe 1 · 0 puan · önkoşul: G00 · başlangıçta açık — Elektrik rünü açılır (dükkan, paket, ödül)
- **Buz Rünü** `GR_ice` · kademe 1 · 0 puan · önkoşul: G00 · başlangıçta açık — Buz rünü açılır (dükkan, paket, ödül)
- **Zehir Rünü** `GR_poison` · kademe 2 · 1 puan · önkoşul: GR_water — Zehir rünü açılır (dükkan, paket, ödül)
- **Taş Rünü** `GR_stone` · kademe 2 · 1 puan · önkoşul: GR_poison — Taş rünü açılır (dükkan, paket, ödül)
- **Rüzgâr Rünü** `GR_wind` · kademe 2 · 1 puan · önkoşul: GR_stone — Rüzgâr rünü açılır (dükkan, paket, ödül)
- **Işık Rünü** `GR_light` · kademe 2 · 1 puan · önkoşul: GR_electric — Işık rünü açılır (dükkan, paket, ödül)
- **Kan Rünü** `GR_blood` · kademe 2 · 1 puan · önkoşul: GR_light — Kan rünü açılır (dükkan, paket, ödül)
- **Mana Rünü** `GR_mana` · kademe 2 · 2 puan · önkoşul: GR_blood — Mana rünü açılır (dükkan, paket, ödül)
- **Meteor Rünü** `GR_meteor` · kademe 2 · 1 puan · önkoşul: GR_fire — Meteor rünü açılır (dükkan, paket, ödül)
- **Volkan Rünü** `GR_volcano` · kademe 2 · 2 puan · önkoşul: GR_meteor — Volkan rünü açılır (dükkan, paket, ödül)
- **Golem Rünü** `GR_golem` · kademe 2 · 1 puan · önkoşul: GR_ice — Golem rünü açılır (dükkan, paket, ödül)
- **Kovan Rünü** `GR_hive` · kademe 2 · 2 puan · önkoşul: GR_golem — Kovan rünü açılır (dükkan, paket, ödül)
- **Rün Derecesi IV** `GR_G4` · kademe 3 · 2 puan · önkoşul: GR_poison / GR_light / GR_meteor / GR_golem · deneyim: new_families_used_in_combat ≥ 1 — Rün derecesi en çok 4
- **Rün Derecesi V** `GR_G5` · kademe 4 · 3 puan · önkoşul: GR_G4 · deneyim: families_used_in_combat ≥ 3, cross_family_crafts ≥ 1 — Rün derecesi en çok 5
- **İkinci Aşı Katmanı** `GR_D2` · kademe 3 · 1 puan · önkoşul: GR_fire / GR_water / GR_electric / GR_ice — Aşı derinliği 2
- **Derin Aşı Katmanı** `GR_D3` · kademe 4 · 2 puan · önkoşul: GR_D2 — Aşı derinliği 3

### Kuleler (31 düğüm, 38 puan)
- **Avcı Gövdesi** `GT_hunter` · kademe 1 · 0 puan · önkoşul: G00 · başlangıçta açık — Avcı kule gövdesi açılır
- **Sekme Gövdesi** `GT_ricochet` · kademe 1 · 0 puan · önkoşul: G00 · başlangıçta açık — Sekme kule gövdesi açılır
- **Prizma Gövdesi** `GT_prism` · kademe 1 · 0 puan · önkoşul: G00 · başlangıçta açık — Prizma kule gövdesi açılır
- **Nöbetçi Gövdesi** `GT_sentinel` · kademe 1 · 0 puan · önkoşul: G00 · başlangıçta açık — Nöbetçi kule gövdesi açılır
- **Delici Gövdesi** `GT_piercer` · kademe 2 · 1 puan · önkoşul: GT_hunter — Delici kule gövdesi açılır
- **Ritim Gövdesi** `GT_rhythm` · kademe 2 · 1 puan · önkoşul: GT_piercer — Ritim kule gövdesi açılır
- **Tuzakçı Gövdesi** `GT_trapper` · kademe 2 · 1 puan · önkoşul: GT_sentinel — Tuzakçı kule gövdesi açılır
- **Akıntı Gövdesi** `GT_current` · kademe 2 · 1 puan · önkoşul: GT_trapper — Akıntı kule gövdesi açılır
- **Bozucu Gövdesi** `GT_disruptor` · kademe 2 · 2 puan · önkoşul: GT_current — Bozucu kule gövdesi açılır
- **İşaretçi Gövdesi** `GT_marker` · kademe 2 · 1 puan · önkoşul: GT_prism — İşaretçi kule gövdesi açılır
- **Rezonans Gövdesi** `GT_resonance` · kademe 2 · 2 puan · önkoşul: GT_marker — Rezonans kule gövdesi açılır
- **Çan Gövdesi** `GT_bell` · kademe 2 · 2 puan · önkoşul: GT_resonance — Çan kule gövdesi açılır
- **Hasat Gövdesi** `GT_harvest` · kademe 2 · 1 puan · önkoşul: GT_ricochet — Hasat kule gövdesi açılır
- **Efsanevi Mimari** `GT_LEG` · kademe 3 · 2 puan · önkoşul: GT_rhythm / GT_disruptor / GT_bell / GT_harvest — Efsanevi kule gövdeleri düşebilir
- **Cellat Gövdesi** `GT_executioner` · kademe 4 · 2 puan · önkoşul: GT_LEG — Cellat kule gövdesi açılır
- **Kule Derecesi IV** `GT_B4` · kademe 3 · 2 puan · önkoşul: GT_piercer / GT_trapper / GT_marker / GT_harvest · deneyim: bodies_used_in_combat ≥ 3, camp_bosses_defeated ≥ 3 — Kule derecesi en çok 4
- **Kule Derecesi V** `GT_B5` · kademe 4 · 3 puan · önkoşul: GT_B4 · deneyim: bodies_used_in_combat ≥ 5, camp_bosses_defeated ≥ 8 — Kule derecesi en çok 5
- **Çekirdek Gövdesi** `GT_support_core` · kademe 1 · 1 puan · önkoşul: G00 — Çekirdek kule gövdesi açılır
- **Ufuk Gövdesi** `GT_support_horizon` · kademe 2 · 1 puan · önkoşul: GT_support_core — Ufuk kule gövdesi açılır
- **Yön Taşı Gövdesi** `GT_support_director` · kademe 2 · 1 puan · önkoşul: GT_support_core — Yön Taşı kule gövdesi açılır
- **Nabız Gövdesi** `GT_support_pulse` · kademe 2 · 1 puan · önkoşul: GT_support_core — Nabız kule gövdesi açılır
- **Çember Mührü Gövdesi** `GT_support_annulus` · kademe 2 · 1 puan · önkoşul: GT_support_horizon — Çember Mührü kule gövdesi açılır
- **İkiz Gövdesi** `GT_support_twins` · kademe 2 · 1 puan · önkoşul: GT_support_director — İkiz kule gövdesi açılır
- **Biriktirici Gövdesi** `GT_support_accumulator` · kademe 2 · 1 puan · önkoşul: GT_support_pulse — Biriktirici kule gövdesi açılır
- **Alan Rezonatörü Gövdesi** `GT_support_resonator` · kademe 2 · 1 puan · önkoşul: GT_support_pulse / GT_resonance — Alan Rezonatörü kule gövdesi açılır
- **Kavşak Gövdesi** `GT_support_crossing` · kademe 2 · 1 puan · önkoşul: GT_support_annulus — Kavşak kule gövdesi açılır
- **İz Sürücü Gövdesi** `GT_support_tracker` · kademe 2 · 1 puan · önkoşul: GT_support_twins — İz Sürücü kule gövdesi açılır
- **Bağ Dokuyucu Gövdesi** `GT_support_weaver` · kademe 2 · 1 puan · önkoşul: GT_support_twins — Bağ Dokuyucu kule gövdesi açılır
- **Fedakârlık Monoliti Gövdesi** `GT_support_sacrifice` · kademe 2 · 2 puan · önkoşul: GT_support_tracker — Fedakârlık Monoliti kule gövdesi açılır
- **Eşik Gövdesi** `GT_support_threshold` · kademe 2 · 2 puan · önkoşul: GT_support_accumulator — Eşik kule gövdesi açılır
- **Takımyıldız Gövdesi** `GT_support_constellation` · kademe 2 · 2 puan · önkoşul: GT_support_crossing / GT_support_weaver — Takımyıldız kule gövdesi açılır

### Özellikler (3 düğüm, 3 puan)
- **Nişan Talimatları** `GF_targeting` · kademe 1 · 1 puan · önkoşul: G00 — Özellik: Nişan Talimatları; Kule başına hedef önceliği (ilk / son / en güçlü / en zayıf); Koşu için varsayılan hedef önceliği; Dalga öncesi tüm kulelerin önceliğini birlikte değiştir; Zehir kulelerine eşik / taze hedef seçimi
- **Pazar Yenileme** `GF_reroll` · kademe 2 · 1 puan · önkoşul: GF_targeting / GM_tower_architect — Özellik: Pazar Yenileme
- **Beşli Hız** `GF_speed5` · kademe 2 · 1 puan · önkoşul: GF_targeting — Özellik: Beşli Hız (5×)

### Tüccarlar (6 düğüm, 6 puan)
- **Rün Taciri** `GM_rune_trader` · kademe 1 · 0 puan · önkoşul: G00 · başlangıçta açık — Tüccar: Rün Taciri haritada çıkar
- **Kule Mimarı** `GM_tower_architect` · kademe 2 · 1 puan · önkoşul: GM_rune_trader — Tüccar: Kule Mimarı haritada çıkar
- **Kumarbaz** `GM_gambler` · kademe 2 · 1 puan · önkoşul: GM_rune_trader — Tüccar: Kumarbaz haritada çıkar
- **Eser Sahafı** `GM_relic_dealer` · kademe 3 · 1 puan · önkoşul: GM_tower_architect / GM_gambler · şart: {"requires_grace": "GA_first"} — Tüccar: Eser Sahafı haritada çıkar; Eser Sahafı haritada çıkabilir
- **Kale Konukluğu** `GM_host1` · kademe 2 · 1 puan · önkoşul: GM_rune_trader — Kaleye katılabilen tüccar: 1
- **İkinci Konuk Tüccar** `GM_host2` · kademe 3 · 2 puan · önkoşul: GM_host1 — Kaleye katılabilen tüccar: 2

### Eserler (16 düğüm, 22 puan)
- **İlk Kutsal Eser** `GA_first` · kademe 1 · 1 puan · önkoşul: G00 — Kutsal eserler açılır (sıradan); Eser yuvası: 2; Eser ailesi: temel (basit + ekonomi)
- **3. Eser Yuvası** `GA_slot3` · kademe 2 · 1 puan · önkoşul: GA_first — Eser yuvası: 3
- **4. Eser Yuvası** `GA_slot4` · kademe 2 · 1 puan · önkoşul: GA_slot3 — Eser yuvası: 4
- **5. Eser Yuvası** `GA_slot5` · kademe 3 · 1 puan · önkoşul: GA_slot4 — Eser yuvası: 5
- **6. Eser Yuvası** `GA_slot6` · kademe 3 · 2 puan · önkoşul: GA_slot5 — Eser yuvası: 6
- **7. Eser Yuvası** `GA_slot7` · kademe 4 · 2 puan · önkoşul: GA_slot6 — Eser yuvası: 7
- **8. Eser Yuvası** `GA_slot8` · kademe 4 · 2 puan · önkoşul: GA_slot7 — Eser yuvası: 8
- **Nadir Eser Arşivi** `GA_rare` · kademe 2 · 1 puan · önkoşul: GA_first — Nadir eserler düşebilir
- **Destansı Eser Arşivi** `GA_epic` · kademe 3 · 2 puan · önkoşul: GA_rare — Destansı eserler düşebilir
- **Efsanevi Eser Arşivi** `GA_legendary` · kademe 4 · 3 puan · önkoşul: GA_epic — Efsanevi eserler düşebilir
- **Savaş Eserleri** `GA_combat` · kademe 2 · 1 puan · önkoşul: GA_first — Eser ailesi: savaş
- **Kor Ustalığı Eserleri** `GA_fire` · kademe 3 · 1 puan · önkoşul: GA_combat — Eser ailesi: kor ustalığı
- **Zincir Ustalığı Eserleri** `GA_chain` · kademe 3 · 1 puan · önkoşul: GA_combat — Eser ailesi: zincir ustalığı
- **Zehir Ustalığı Eserleri** `GA_poison` · kademe 3 · 1 puan · önkoşul: GA_combat — Eser ailesi: zehir ustalığı
- **Aşı Ustalığı Eserleri** `GA_graft` · kademe 3 · 1 puan · önkoşul: GA_combat — Eser ailesi: aşı ustalığı
- **Kule Ustalığı Eserleri** `GA_tower` · kademe 3 · 1 puan · önkoşul: GA_combat — Eser ailesi: kule ustalığı

