# RuneCraft — rün ve dalga araştırması

2026-11-01 · **338 saklanmış koşu**, toplam 8.46 saat oyun zamanı. Önceden bulunan `e000` de arşiv sayısına dahildir; yeni koşular bunun dışındadır. Çalışma yalnız bu araştırma kopyasında yapıldı; commit yok.

<!-- runecraft-mechanics-support-v1 -->

**Oyuncunun takip sorusuna ek:** İlk 22 kombo ve önceki ölçümler korundu. Aşağıdaki tablolar C01–C49 için mekanik desteği açıkça ayırır; önceki taramadaki diğer tarifler/kule düzenleri ve yeni niyetler de dahildir. Takipte sekiz yeni, 90 sn / 10 sn ısınma / speed3 koşusu eklendi; bunlarda bütün davranış prototipleri kapalıdır. Tam ifade edilemeyen yeni niyetler için oynanmış sonuç uydurulmadı. [Takip girdileri](experiments/plan_support_followup.py), [sınıflandırma verisi](experiments/followup/combo_support.json), [kaynak denetimi](experiments/followup/source_inspection.json).

## 1. Kısa özet

- **Önce paketle, düşman/sn değerini artırma.** Normal akıştaki 0,85 sn tekli düzen yerine 6 düşman / 5,1 sn, paket içinde 0,18 sn: aynı ortalama giriş yükünde Meteor alan isabeti **10→65**, Ateş izi teması **169→491**. Elektrik G3 zaten 62 etkinleşmede 124 sekme yapıyordu; onun sorunu genel olarak menzil değil. [d_area_current](experiments/d_area_current.out.json), [d_area_pack6](experiments/d_area_pack6.out.json), [d_field_current](experiments/d_field_current.out.json), [d_field_pack6](experiments/d_field_pack6.out.json), [d_electric_current](experiments/d_electric_current.out.json).
- **Canı topluca artırma.** Soğuk hasardan sonra işlendiği için öldürücü isabet eşikten düşüyor; ayrıca mevcut donma bir sonraki atıştan kısa. Tek başına daha fazla can bu olay sırasını düzeltmiyor. Denenen `18×1,20^(n−1)` eğrisi erken düzeni zorlaştırdı. [q_ice5_60](experiments/q_ice5_60.out.json), [q_ice5_84](experiments/q_ice5_84.out.json), [v_curve_w1_old](experiments/v_curve_w1_old.out.json), [v_curve_w1_candidate](experiments/v_curve_w1_candidate.out.json).
- **Önerilen aday: isabet soğuğunu hasardan önce işle + G3–G5 soğuk eşiğini 3→2 yap + donmayı 1,0/1,1/1,2→1,6/1,7/1,8 sn yap.** Sadece sayı çözümü 84–120 canda parçalanmayı açmadı; son öneri bu yüzden P1 prototipini de içeriyor. Sonuçlar aşağıdaki tohum ve can tablolarında. [v_hp_numbers_84](experiments/v_hp_numbers_84.out.json), [v_hp_numbers_120](experiments/v_hp_numbers_120.out.json), [a_final_hp84_s3](experiments/a_final_hp84_s3.out.json), [a_final_hp120_s3](experiments/a_final_hp120_s3.out.json).
- **Oyuncunun tarifini değiştirmeden iç Buzun yeniden donmasını doğruladım.** Temel aday iç Buzun yeniden dondurmasını sağlar. Daha katı “her donmuş ölüm yine kırık üretsin” niyeti için P5 kökte zaten açık ölüm olayını iç Buzdan da çağırır: s3 19 donmuş ölüm / 57 kırık denemesi / 114 sekme; bu ayrı semantik adaydır. [bub_hp60_s3](experiments/bub_hp60_s3.out.json), [bub_root_locked](experiments/bub_root_locked.out.json). [a_final_hp60_s3](experiments/a_final_hp60_s3.out.json), [a_final_hp60_s17](experiments/a_final_hp60_s17.out.json), [a_final_hp60_s42](experiments/a_final_hp60_s42.out.json).
- **Mini çağrılar çalışıyor; yüksek güç çoğu zaman birleşik yükün yayılmasından geliyor.** Ateş+Meteor'da mini gücünü sıfırlamak gerçek DPS'i 70,41→70,19 yaptı; alan/parça katsayılarını düşürmek 59,46'ya indirdi. Önce mini çağrıyı zayıflatmak yanlış hedef olur. [f_meteor_control](experiments/f_meteor_control.out.json), [f_meteor_no_mini](experiments/f_meteor_no_mini.out.json), [f_meteor_lower_propagator](experiments/f_meteor_lower_propagator.out.json).
- **Olayı erişilebilir kıl:** Kovan doğuş aşısını yeni böceğin ilk geçerli saldırısında teslim eden prototip üç tohumda 0→5–6 donma üretti. Golem'in savunma yuvası şu düşmanlarla olay almıyor; mevcut geleceğe dönük yeteneği kaldırma, çalışır saldırı yuvasını oyuncuya anlat. [m_birth_control_s3](experiments/m_birth_control_s3.out.json), [m_birth_s3](experiments/m_birth_s3.out.json), [m_birth_s17](experiments/m_birth_s17.out.json), [m_birth_s42](experiments/m_birth_s42.out.json), [c16_defense_chain](experiments/c16_defense_chain.out.json), [f_defense_alternative](experiments/f_defense_alternative.out.json).
- **Sonsuz yoğunluk çözüm değil.** 12'li / 4 sn stres akışında komşu sayısı yaklaşık 11'e çıkarken tek kontrol kulesi öldürme kapasitesine yetişemedi. Derin tarif ise az hasarlı Buzdan çok sayıda donma üretebiliyor; sayaçları hasar kadar izlemek gerekiyor. [x_stress_player](experiments/x_stress_player.out.json), [x_stress_deep](experiments/x_stress_deep.out.json), [a_final_stress](experiments/a_final_stress.out.json).

### Ölçüm yöntemi ve sınırlar

Bütün oyun koşuları `bash repo/tools/sandbox.sh GİRDİ ÇIKTI` ile, `speed:3` çalıştı. Genel düzen 90 sn, 10 sn ısınma, **80 sn ölçüm**; ilk yeniden üretim 60/8→52 sn, stres 120/10→110 sn. Harita classic; ayrıca üç large tohumu kullanıldı. Bağlantılar çıktı JSON'una gider; her çıktıda tam deney girdisi ve spec bulunur. [Tüm sonuçlar](experiments/results.csv), [dosya/hash dizini](experiments/manifest.json), [yeniden çalıştırma](experiments/README.md).

`freeze` eşik kaynaklı donma uygulaması, `freeze_nova` çevre uygulaması; bunlar farklı düşman sayısı veya donma süresi yüzdesi değildir. `shard` hedef bulamayan atışları da sayar; bu rapor **shard_hit** kullanır. `prop.*.payload_hit` bütçe varken canlı hedefe yük uygulanmasını sayar. `mini_summons` tüm koşuyu kapsar; tabloda ısınma sonrası `mini_spawn.*` sayacını kullanıyorum. `spawned` tüm koşuya, kill/leak/damage ise ölçüm penceresine aittir; bunlardan doğrudan temizleme yüzdesi hesaplanamaz. [e002_telemetry_equivalence](experiments/e002_telemetry_equivalence.out.json), [m_birth_s3](experiments/m_birth_s3.out.json), [x_stress_deep](experiments/x_stress_deep.out.json).

Mevcut sandbox `damage.dps` fazla vuruşu da içeriyor; örneğin Ateş+Meteor'da 72,85 raporlanırken gerçek can kaybı 70,41 DPS. Bu raporda **gerçek DPS**, eklenen `real_damage_dps` sayacıdır. Ölçüm yaması ilk koşunun eski olaylarını, yoğunluğunu, hasarını ve düşman sonuçlarını aynen korudu: [eşdeğerlik](experiments/telemetry_equivalence.json), [e001_user_baseline_s3](experiments/e001_user_baseline_s3.out.json), [e002_telemetry_equivalence](experiments/e002_telemetry_equivalence.out.json), [c14_mini_meteor](experiments/c14_mini_meteor.out.json).

İki önemli sonuç aynı girdilerle tekrar çalıştırıldığında bütün çıktı JSON'ları birebir eşleşti: [tekrar denetimi](experiments/replay_audit.json), [temel aday tekrarı](experiments/y_replay_final_hp84_s3.out.json), [P5 tekrarı](experiments/y_replay_bub_hp60_s3.out.json).

Bu, aynı savaş kodunu kullanan başsız oyun araştırmasıdır. Ekonomi/yeniden yatırım, görsel okunabilirlik, oyuncu hissi, grafik FPS veya tüm dalgaların kazanılabilirliği kanıtı değildir. Large koşularının sıfır leak sonucu, uzun yolun bu kısa ölçümde bitmemesinden de etkilenir; başarı ölçütü olarak kullanılmadı. [v_large_old_s3](experiments/v_large_old_s3.out.json), [v_large_numbers_s3](experiments/v_large_numbers_s3.out.json).

## 2. Yoğunluk: sayıdan önce komşuluk

Aşağıdaki karşılaştırma normal düşman, 100 taban can, tohum 3, aynı kule konumu ile yapıldı. Paket3 ve Paket6, mevcut düzenle aynı **1/0,85 = 1,176 düşman/sn** akışındadır. Sık tekli ve sık paket yükü ayrıca artırır. Komşuluk, tüm canlı düşmanlar üzerinden öklid uzaklığıyla ölçülür; tek başına kulenin vurduğu noktadaki yoğunluk değildir.

| Akış | Komşu (Elektrik) | Sekme | Meteor alan | Meteor parça | Delme | Ateş izi | Bulaşma | Nova¹ | Ateş G1 DPS |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Seyrek: 1/1,8 sn | 0.47 | [49](experiments/d_electric_sparse.out.json) | [4](experiments/d_area_sparse.out.json) | [4](experiments/d_area_sparse.out.json) | [0](experiments/d_pierce_sparse.out.json) | [116](experiments/d_field_sparse.out.json) | [0](experiments/d_contagion_sparse.out.json) | [0](experiments/d_nova_sparse.out.json) | [5.96](experiments/d_single_sparse.out.json) |
| Mevcut: 1/0,85 sn | 2.50 | [124](experiments/d_electric_current.out.json) | [10](experiments/d_area_current.out.json) | [34](experiments/d_area_current.out.json) | [127](experiments/d_pierce_current.out.json) | [169](experiments/d_field_current.out.json) | [2](experiments/d_contagion_current.out.json) | [4](experiments/d_nova_current.out.json) | [5.96](experiments/d_single_current.out.json) |
| 3/2,55 sn; iç 0,18 | 1.99 | [124](experiments/d_electric_pack3.out.json) | [39](experiments/d_area_pack3.out.json) | [52](experiments/d_area_pack3.out.json) | [132](experiments/d_pierce_pack3.out.json) | [305](experiments/d_field_pack3.out.json) | [2](experiments/d_contagion_pack3.out.json) | [21](experiments/d_nova_pack3.out.json) | [5.96](experiments/d_single_pack3.out.json) |
| 6/5,1 sn; iç 0,18 | 4.97 | [124](experiments/d_electric_pack6.out.json) | [65](experiments/d_area_pack6.out.json) | [52](experiments/d_area_pack6.out.json) | [134](experiments/d_pierce_pack6.out.json) | [491](experiments/d_field_pack6.out.json) | [4](experiments/d_contagion_pack6.out.json) | [76](experiments/d_nova_pack6.out.json) | [5.96](experiments/d_single_pack6.out.json) |
| Sık tekli: 1/0,35 sn | 8.44 | [124](experiments/d_electric_uniform.out.json) | [55](experiments/d_area_uniform.out.json) | [52](experiments/d_area_uniform.out.json) | [134](experiments/d_pierce_uniform.out.json) | [356](experiments/d_field_uniform.out.json) | [1](experiments/d_contagion_uniform.out.json) | [5](experiments/d_nova_uniform.out.json) | [5.96](experiments/d_single_uniform.out.json) |
| Sık paket: 6/4 sn; iç 0,18 | 4.97 | [124](experiments/d_electric_dense6.out.json) | [76](experiments/d_area_dense6.out.json) | [52](experiments/d_area_dense6.out.json) | [134](experiments/d_pierce_dense6.out.json) | [507](experiments/d_field_dense6.out.json) | [7](experiments/d_contagion_dense6.out.json) | [63](experiments/d_nova_dense6.out.json) | [5.96](experiments/d_single_dense6.out.json) |

¹ Nova sütununda `ice5{ice_hit:[water2]}` kullanıldı; yalnız saf Buz ile aynı deney değildir. Her hücre kendi deneyine bağlıdır. Elektrik'in mevcut düzende zaten iki sekmesinin tamamını bulması, oyuncunun sıfır sekmesinin önce **başlangıç olayının yokluğu** ile açıklanması gerektiğini gösteriyor. Çok sık tekli akış komşuyu 8,44'e çıkardı ama sekmeyi 124'ün üzerine çıkaramadı; atış ve hop sınırı doymuştu. [Mevcut Elektrik](experiments/d_electric_current.out.json), [sık Elektrik](experiments/d_electric_uniform.out.json).

Üç tohumlu önemli tekrarlar:

| Tohum | Komşu, tekli→paket | Sekme | Alan isabeti | Ateş G1 gerçek DPS |
| --- | --- | --- | --- | --- |
| 3 | [2.50](experiments/d_electric_current.out.json) → [4.97](experiments/d_electric_pack6.out.json) | [124](experiments/d_electric_current.out.json) → [124](experiments/d_electric_pack6.out.json) | [10](experiments/d_area_current.out.json) → [65](experiments/d_area_pack6.out.json) | [5.96](experiments/d_single_current.out.json) → [5.96](experiments/d_single_pack6.out.json) |
| 17 | [2.57](experiments/v_density_electric_current_s17.out.json) → [4.97](experiments/v_density_electric_pack6_s17.out.json) | [122](experiments/v_density_electric_current_s17.out.json) → [124](experiments/v_density_electric_pack6_s17.out.json) | [8](experiments/v_density_area_current_s17.out.json) → [57](experiments/v_density_area_pack6_s17.out.json) | [5.96](experiments/v_density_single_current_s17.out.json) → [6.07](experiments/v_density_single_pack6_s17.out.json) |
| 42 | [2.39](experiments/v_density_electric_current_s42.out.json) → [4.97](experiments/v_density_electric_pack6_s42.out.json) | [108](experiments/v_density_electric_current_s42.out.json) → [108](experiments/v_density_electric_pack6_s42.out.json) | [11](experiments/v_density_area_current_s42.out.json) → [75](experiments/v_density_area_pack6_s42.out.json) | [5.17](experiments/v_density_single_current_s42.out.json) → [5.28](experiments/v_density_single_pack6_s42.out.json) |

### Donma engeli açıldıktan sonra kırıklar

Bu tabloda sadece eşik/süre sayıları değiştirilmiştir; P1 kapalıdır. HP 60. Saf Buz'un kırık araması 0,6 karo; kırık yuvasında Elektrik varsa 1,5 karo. Sonuçlar yoğunluğun **olay oluştuktan sonra** ne kazandırdığını gösterir.

| Akış | Saf Buz komşu | Saf donmuş ölüm | Saf kırık isabet/kaçan | Oyuncu kırık isabet/kaçan | Oyuncu sekme | İç Buz donma |
| --- | --- | --- | --- | --- | --- | --- |
| sparse | [0.49](experiments/x_shards_native_sparse.out.json) | [6](experiments/x_shards_native_sparse.out.json) | [7](experiments/x_shards_native_sparse.out.json) / [11](experiments/x_shards_native_sparse.out.json) | [13](experiments/x_shards_user_sparse.out.json) / [5](experiments/x_shards_user_sparse.out.json) | [12](experiments/x_shards_user_sparse.out.json) | [2](experiments/x_shards_user_sparse.out.json) |
| current | [2.52](experiments/x_shards_native_current.out.json) | [0](experiments/x_shards_native_current.out.json) | [0](experiments/x_shards_native_current.out.json) / [0](experiments/x_shards_native_current.out.json) | [0](experiments/x_shards_user_current.out.json) / [0](experiments/x_shards_user_current.out.json) | [0](experiments/x_shards_user_current.out.json) | [0](experiments/x_shards_user_current.out.json) |
| pack3 | [2.69](experiments/x_shards_native_pack3.out.json) | [8](experiments/x_shards_native_pack3.out.json) | [9](experiments/x_shards_native_pack3.out.json) / [15](experiments/x_shards_native_pack3.out.json) | [27](experiments/x_shards_user_pack3.out.json) / [0](experiments/x_shards_user_pack3.out.json) | [52](experiments/x_shards_user_pack3.out.json) | [21](experiments/x_shards_user_pack3.out.json) |
| pack6 | [4.43](experiments/x_shards_native_pack6.out.json) | [10](experiments/x_shards_native_pack6.out.json) | [19](experiments/x_shards_native_pack6.out.json) / [11](experiments/x_shards_native_pack6.out.json) | [27](experiments/x_shards_user_pack6.out.json) / [0](experiments/x_shards_user_pack6.out.json) | [54](experiments/x_shards_user_pack6.out.json) | [18](experiments/x_shards_user_pack6.out.json) |
| dense6 | [5.09](experiments/x_shards_native_dense6.out.json) | [7](experiments/x_shards_native_dense6.out.json) | [12](experiments/x_shards_native_dense6.out.json) / [9](experiments/x_shards_native_dense6.out.json) | [21](experiments/x_shards_user_dense6.out.json) / [0](experiments/x_shards_user_dense6.out.json) | [42](experiments/x_shards_user_dense6.out.json) | [13](experiments/x_shards_user_dense6.out.json) |

Saf kırığın 6'lı pakette bile boşa giden kısmı var: 19 isabet / 11 kaçan; diğer tohumlarda 13/8 ve 23/13. Bu, “paket yaptık, tüm parça mekaniği çözüldü” demeyi engelliyor. İlk yama için kırık menzilini ve zincir menzilini artırmıyorum; Elektrik aşısının hedef arama farkı zaten ölçülebilir bir tercih sağlıyor. [Saf s3](experiments/x_shards_native_pack6.out.json), [s17](experiments/x_shards_native_pack6_s17.out.json), [s42](experiments/x_shards_native_pack6_s42.out.json).

### Önerilen dalga yapısı

Mevcut dalganın düşman sayısını ve boss eklenen dalgaları koru; yalnız aşağıdaki gibi zamanla. `interval`, paket başlangıçları arasındadır; gerçek boşluk `interval − (pack−1)×pack_gap`. Hızlılar ve iriler aynı hızdaki küçük gruplar halinde gelsin; normal-hızlı-normal şeklinde her düşmanı değiştirerek paketi sürekli parçalama. Bunlar aşağıdaki **tekrarlanan karma akışların geometri sonuçlarına** dayanan aday yapılardır; sonlu dalga/ekonomi kabulü değildir.

| Aşama | Paket/başlangıç | İç aralık sn | Paketler arası boşluk sn | Tür çevrimi | Ölçülen komşu | Sekme | Alan |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1–3 | 3 / 2.55 sn | 0.22 | 2.11 | 3 normal paket + 1 hızlı paket | [2.93](experiments/w_w1_3_chain.out.json) | [124](experiments/w_w1_3_chain.out.json) | [52](experiments/w_w1_3_area.out.json) |
| 4–6 | 4 / 3.4 sn | 0.2 | 2.80 | 2 normal + 1 hızlı + 1 iri paket | [5.23](experiments/w_w4_6_chain.out.json) | [124](experiments/w_w4_6_chain.out.json) | [92](experiments/w_w4_6_area.out.json) |
| 7–10 | 6 / 5.1 sn | 0.18 | 4.20 | 3 normal + 1 hızlı + 1 iri paket | [6.92](experiments/w_w7_10_chain.out.json) | [122](experiments/w_w7_10_chain.out.json) | [85](experiments/w_w7_10_area.out.json) |
| 11+ | 8 / 6.8 sn | 0.15 | 5.75 | 3 normal + 1 hızlı + 1 iri paket | [8.99](experiments/w_w11plus_chain.out.json) | [122](experiments/w_w11plus_chain.out.json) | [84](experiments/w_w11plus_area.out.json) |

Karma hızlı/iri akışı geç aşamada komşuluğu yaklaşık 9'a çıkarabiliyor; bu yüzden geç aşamada ayrıca giriş hızını artırmayı önermiyorum. Boss için mevcut her beş dalgada bir son düşman kuralı ilk yamada korunmalı; bu çalışmada sonlu boss dalgası ve ekonomi dengesi ölçülmedi. [Geç aşama](experiments/w_w11plus_chain.out.json).

“Tek hedefli rünler iyi kalır” ifadesinin sınırı: HP100 doygunluk testinde Ateş G1 DPS'i korundu ama zaten hiç öldürmüyordu. HP14 kontrolünde paketleme öldürmeyi artırdı, gerçek DPS ise fazla vuruş/zamanlama yüzünden azaldı. Bu nedenle doğrudan tek hedef hasarı zayıflatmak için veri yok:

| Rün, HP14 | Öldürme tekli→paket | Gerçek DPS | Kaçan |
| --- | --- | --- | --- |
| fire1 | [5](experiments/v_single_fire1_current.out.json) → [17](experiments/v_single_fire1_pack6.out.json) | [5.71](experiments/v_single_fire1_current.out.json) → [5.11](experiments/v_single_fire1_pack6.out.json) | 33 → 32 |
| stone1 | [3](experiments/v_single_stone1_current.out.json) → [11](experiments/v_single_stone1_pack6.out.json) | [5.25](experiments/v_single_stone1_current.out.json) → [4.13](experiments/v_single_stone1_pack6.out.json) | 36 → 35 |
| mana1 | [1](experiments/v_single_mana1_current.out.json) → [6](experiments/v_single_mana1_pack6.out.json) | [2.86](experiments/v_single_mana1_current.out.json) → [2.72](experiments/v_single_mana1_pack6.out.json) | 38 → 38 |

## 3. Can, hasar ve eşikler

### Eşik gerçekten erişiliyor mu?

Seyrek kontrol: her 8 sn bir normal düşman; 80 sn ölçüm. Donma/deşarj/yığın/yırtılma yuvasına Mana1 tanık aşısı bağlıdır. Tanık eşik gerçekleştikten sonra ek hasar verebilir; bu yüzden tablo saf kule DPS karşılaştırması değildir. Sayılar eşik olayının gerçekten oluştuğunu gösterir. Buz hücreleri **donma / donmuş ölüm**, diğerleri ilgili eşik sayısıdır.

| Eşik, seyrek hedef | 14 HP | 31 HP | 60 HP | 84 HP | 120 HP | 160 HP | 228 HP |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Buz G3 | [0 / 0](experiments/q_ice3_14.out.json) | [0 / 0](experiments/q_ice3_31.out.json) | [9 / 0](experiments/q_ice3_60.out.json) | [13 / 0](experiments/q_ice3_84.out.json) | [13 / 0](experiments/q_ice3_120.out.json) | [13 / 0](experiments/q_ice3_160.out.json) | [13 / 0](experiments/q_ice3_228.out.json) |
| Buz G5 | [0 / 0](experiments/q_ice5_14.out.json) | [0 / 0](experiments/q_ice5_31.out.json) | [0 / 0](experiments/q_ice5_60.out.json) | [10 / 0](experiments/q_ice5_84.out.json) | [9 / 0](experiments/q_ice5_120.out.json) | [13 / 0](experiments/q_ice5_160.out.json) | [15 / 0](experiments/q_ice5_228.out.json) |
| Elektrik G5 deşarj | [0](experiments/q_electric5_14.out.json) | [0](experiments/q_electric5_31.out.json) | [10](experiments/q_electric5_60.out.json) | [20](experiments/q_electric5_84.out.json) | [18](experiments/q_electric5_120.out.json) | [18](experiments/q_electric5_160.out.json) | [18](experiments/q_electric5_228.out.json) |
| Zehir G5 tavan | [0](experiments/q_poison5_14.out.json) | [0](experiments/q_poison5_31.out.json) | [0](experiments/q_poison5_60.out.json) | [0](experiments/q_poison5_84.out.json) | [10](experiments/q_poison5_120.out.json) | [10](experiments/q_poison5_160.out.json) | [10](experiments/q_poison5_228.out.json) |
| Kan G4 yırtılma | [0](experiments/q_blood4_14.out.json) | [10](experiments/q_blood4_31.out.json) | [10](experiments/q_blood4_60.out.json) | [10](experiments/q_blood4_84.out.json) | [20](experiments/q_blood4_120.out.json) | [20](experiments/q_blood4_160.out.json) | [20](experiments/q_blood4_228.out.json) |

- Normal düşmanın %10 zırhıyla Buz G5'in 26 hasarı **23,4** olur. Eski sırada üç soğuk için hedefin **70,2'den fazla canla** üçüncü hasarı da yaşaması gerekir. 60 HP'de üçüncü isabet öldürür, soğuk uygulanmaz. 84 HP'de üçüncü vuruş dondurur ama dördüncü atışa kadar 1,2 sn donma biter. Bu iki farklı hata sadece HP artırarak giderilemiyor. [60 HP](experiments/q_ice5_60.out.json), [84 HP](experiments/q_ice5_84.out.json), [P1 yaması](prototypes/01_cold_before_damage.diff).
- Buz G3'te 12×0,9=10,8; 31 HP üçüncü vuruşta yine eşikten önce biter. Buz için G3 seviyesinde yaklaşık **40–80**, G5'te **60–120** HP hedefler kontrol etkileşimini incelemek için kullanışlı aralıklardır; bunlar dalgayı tek kuleye kazandırma hedefi değildir. [G3 31](experiments/q_ice3_31.out.json), [G3 60](experiments/q_ice3_60.out.json), [G3 84](experiments/q_ice3_84.out.json), [G5 60](experiments/q_ice5_60.out.json), [G5 120](experiments/q_ice5_120.out.json).
- Elektrik ve Kan eşikleri ölü değil. Elektrik G5 seyrek 60 HP'de 10 deşarj, Kan G4 31 HP'de 10 yırtılma yaptı. Sürekli 31 HP akışında zincirin zayıflatılmış isabetleri Elektrik'e 66 deşarj fırsatı verirken seyrek 31 HP kontrolü 0 verdi. Küçük hasarlı çoklu temas, yüksek tek hedef hasarından farklı bir eşik alanı yaratıyor. [Elektrik 60](experiments/q_electric5_60.out.json), [Kan 31](experiments/q_blood4_31.out.json), [zincirli 31](experiments/h_electric5_31.out.json), [seyrek 31](experiments/q_electric5_31.out.json).
- Zehir G5'in 5 uygulamalık tavanı ilk isabetten yaklaşık 6 sn ister. 84 HP'de hedefler tavanı görmeden biterken 120 HP'de 10 tavan görüldü. G5 tavanı 5→3 alternatifi 84 HP paketinde 0→7 tavan ve 0→14 sekme üretti; öldürme 28→28 kaldı. **Ayrı dengeleme adayı**, ilk Buz yamasının parçası değil. [Eski](experiments/f_poisoncontrol_84.out.json), [3 yığın](experiments/f_poisoncap3_84.out.json), [120 HP kontrol](experiments/q_poison5_120.out.json).

### Önerilen sayılar ve test edilen alternatifler

| Parametre | Eski → aday | Karar ve kanıt |
| --- | --- | --- |
| Buz G3/G4/G5 soğuk eşiği | 3/3/3 → 2/2/2 | P1 ile birlikte öner; öldürücü uygulama korunmalı. [a_final_hp84_s3](experiments/a_final_hp84_s3.out.json) |
| Buz G3/G4/G5 donma sn | 1,0/1,1/1,2 → 1,6/1,7/1,8 | 1,5 sn atış aralığını aşar; daha güçlü çevre kontrolü riskini izle. [a_final_hp60_s3](experiments/a_final_hp60_s3.out.json) |
| Zincir menzili | 1,5 → 1,5 karo | Artırma; mevcut Elektrik zaten 124/62 hop doygun. 2,5 karo tek başına oyuncu döngüsünü açmadı. [d_electric_current](experiments/d_electric_current.out.json) [p_chain25](experiments/p_chain25.out.json) |
| Soğuk/isabet | 1 → 1 | Global 2 soğuk tek başına donmuş ölüm üretmedi. [p_cold2](experiments/p_cold2.out.json) |
| Donma sonrası kırılganlık | 0 → 0,65 sn | P2 alternatif; hareketi durdurmaz, yalnız son ölüm penceresi. Sayı çözümünün yerine otomatik alınmamalı. [v_player_grace_s3](experiments/v_player_grace_s3.out.json) |
| Zehir G5 max_stacks | 5 → 3 | İsteğe bağlı eşik erişilebilirliği adayı; azalan tavan DPS ve artan graft olayı birlikte ölçülmeli. [f_poisoncap3_84](experiments/f_poisoncap3_84.out.json) |
| Meteor donor alan/parça oranı | 0,60/0,50 → 0,35/0,30 | Üç tohumda güç kısılıyor; ana Meteor da aynı op kullandığı için genel nerf olarak yayınlama. [f_meteor_lower_propagator](experiments/f_meteor_lower_propagator.out.json) [x_meteor_lower_s17](experiments/x_meteor_lower_s17.out.json) [x_meteor_lower_s42](experiments/x_meteor_lower_s42.out.json) |
| Ana kule hasarı / HP eğrisi | İlk yamada koru | Eşik teslimini düzeltmeden global hasar/HP değişimi yapma. [v_curve_w1_candidate](experiments/v_curve_w1_candidate.out.json) [v_hp_numbers_120](experiments/v_hp_numbers_120.out.json) |

### HP eğrisi adayı neden ilk öneri değil?

Aynı üç kule, aynı paketler; grade düzeni deney JSON'unda. Her iki kolda da G3+ Buz için aynı sayı adayı var, P1 kapalı. `18×1,20^(n−1)` sınandı ve kabul edilmedi. Dalga adı sadece HP/grade örneğidir; sandbox hâlâ sonsuz akış üretir.

| Dalga örneği | HP eski→aday | Öldürme | Kaçan |
| --- | --- | --- | --- |
| 1 | 14 → 18 | [62](experiments/v_curve_w1_old.out.json) → [46](experiments/v_curve_w1_candidate.out.json) | 8 → 15 |
| 5 | 31.01 → 37.32 | [54](experiments/v_curve_w5_old.out.json) → [40](experiments/v_curve_w5_candidate.out.json) | 9 → 18 |
| 10 | 83.82 → 92.88 | [20](experiments/v_curve_w10_old.out.json) → [18](experiments/v_curve_w10_candidate.out.json) | 27 → 29 |
| 15 | 226.55 → 231.11 | [3](experiments/v_curve_w15_old.out.json) → [3](experiments/v_curve_w15_candidate.out.json) | 40 → 40 |

Öneri: ilk sürümde **14×1,22^(n−1)** kalsın; Buz olay sırası, eşikleri ve paketler değişsin. Üst grade'leri düşük HP'ye karşı test ederken tek vuruşla öldürmenin kontrolü göstermemesi normaldir. Aynı şekilde çok yüksek HP'yi tek kuleye vermek temas süresi ve servis kapasitesini karıştırır; sürekli ve seyrek tablolar bu yüzden ayrıdır. [Sürekli G3 60](experiments/h_ice3_60.out.json), [seyrek G3 60](experiments/q_ice3_60.out.json), [son tek vuruş kontrolü](experiments/a_final_hp14_s3.out.json).

## 4. Oyuncunun kombosu

Tarif bütün ana karşılaştırmalarda aynı:

`ice5{ice_shards:[electric3{chain:[ice3]}]}`

Niyet: kök Buz dondursun → donmuş ölüm kırık çıkarsın → Elektrik komşulara ulaşsın → iç Buz en az yavaşlatsın, tekrar donma da mümkün olsun.

### Önce neden çalışmadı?

İlk koşu aynen yeniden üretildi: 52 sn ölçüm, **32 soğuk, 0 donma, 0 donmuş ölüm, 0 kırık, 0 sekme, 2 öldürme, sonda 66 canlı**. Ortalama 2,48 komşu zaten vardı. İç Elektrik yalnız `ice_shards` olayıyla çağrılıyor; olay yoksa zincir menzilini büyütmek işe yaramaz. [İlk girdi](experiments/e001_user_baseline_s3.json), [ilk sonuç](experiments/e001_user_baseline_s3.out.json), [2,5 menzil denemesi](experiments/p_chain25.out.json).

Tek değişken denemeleri, 80 sn:

| Deneme | Öldürme | Donma | Donmuş ölüm | Kırık isabet | Sekme | İç Buz donma | Kanıt |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Mevcut | 2 | 0 | 0 | 0 | 0 | 0 | [p_baseline](experiments/p_baseline.out.json) |
| Yalnız 6/4 sn yoğunluk | 2 | 0 | 0 | 0 | 0 | 0 | [p_dense](experiments/p_dense.out.json) |
| Yalnız HP100 | 1 | 1 | 0 | 0 | 0 | 0 | [p_hp100](experiments/p_hp100.out.json) |
| Yalnız HP160 | 1 | 1 | 0 | 0 | 0 | 0 | [p_hp160](experiments/p_hp160.out.json) |
| Yalnız G5 eşik2 | 3 | 3 | 0 | 0 | 0 | 0 | [p_threshold2](experiments/p_threshold2.out.json) |
| Yalnız süre2,4 | 2 | 0 | 0 | 0 | 0 | 0 | [p_freeze24](experiments/p_freeze24.out.json) |
| Yalnız soğuk/isabet2 | 3 | 3 | 0 | 0 | 0 | 0 | [p_cold2](experiments/p_cold2.out.json) |
| Yoğunluk+eşik2+süre2,4 | 10 | 12 | 6 | 18 | 36 | 0 | [p_dense_thr2_freeze24](experiments/p_dense_thr2_freeze24.out.json) |
| P1+6/5,1; diğer sayılar eski | 12 | 6 | 6 | 18 | 36 | 0 | [m_pre_pack](experiments/m_pre_pack.out.json) |

Sadece sayılarla 60 HP'de bir sonuç almak yeterli değildi: HP84 ve HP120 sayı kolunda **0 kırık/0 sekme** kaldı. Son öneriye P1 bu nedenle eklendi; P1 öldürücü soğuk isabetini sayar, eşik2 daha erişilebilir etkinleşme sağlar, 1,6–1,8 sn süre sonraki vuruşa küçük bir pencere bırakır. [HP84](experiments/v_hp_numbers_84.out.json), [HP120](experiments/v_hp_numbers_120.out.json).

### Son aday: paket + P1 + eşik2 + 1,6/1,7/1,8 sn

Her satır 80 sn, 6/5,1 sn paket, iç aralık 0,18 sn; tohumlar 3/17/42. `İç Buz` derinlik2 donma sayacıdır; kökün novasından ayrıdır.

| HP | Tohum | Komşu | Öldürme | Donma | Donmuş ölüm | Kırık isabet | Sekme | İç Buz | Gerçek DPS | Kanıt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 | 3 | 4.88 | 15 | 28 | 11 | 27 | 54 | 18 | 21.75 | [a_final_hp60_s3](experiments/a_final_hp60_s3.out.json) |
| 60 | 17 | 4.40 | 12 | 28 | 10 | 30 | 60 | 16 | 23.39 | [a_final_hp60_s17](experiments/a_final_hp60_s17.out.json) |
| 60 | 42 | 4.64 | 13 | 22 | 9 | 24 | 48 | 13 | 19.03 | [a_final_hp60_s42](experiments/a_final_hp60_s42.out.json) |
| 84 | 3 | 4.58 | 7 | 28 | 7 | 19 | 38 | 10 | 20.38 | [a_final_hp84_s3](experiments/a_final_hp84_s3.out.json) |
| 84 | 17 | 4.03 | 4 | 23 | 4 | 9 | 18 | 4 | 17.71 | [a_final_hp84_s17](experiments/a_final_hp84_s17.out.json) |
| 84 | 42 | 4.82 | 6 | 17 | 5 | 15 | 30 | 6 | 17.53 | [a_final_hp84_s42](experiments/a_final_hp84_s42.out.json) |
| 120 | 3 | 4.73 | 2 | 21 | 2 | 6 | 12 | 2 | 16.79 | [a_final_hp120_s3](experiments/a_final_hp120_s3.out.json) |
| 120 | 17 | 4.43 | 3 | 23 | 3 | 9 | 18 | 3 | 17.74 | [a_final_hp120_s17](experiments/a_final_hp120_s17.out.json) |
| 120 | 42 | 4.75 | 4 | 21 | 4 | 12 | 24 | 5 | 16.34 | [a_final_hp120_s42](experiments/a_final_hp120_s42.out.json) |

HP hassasiyeti ve uzun harita kontrolleri:

| Harita | HP | Tohum | Öldürme | Donma | Donmuş ölüm | Kırık isabet | Sekme | İç Buz | Kanıt |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| classic | 14 | 3 | 53 | 0 | 0 | 0 | 0 | 0 | [a_final_hp14_s3](experiments/a_final_hp14_s3.out.json) |
| classic | 31 | 3 | 54 | 40 | 50 | 74 | 89 | 20 | [a_final_hp31_s3](experiments/a_final_hp31_s3.out.json) |
| classic | 100 | 3 | 3 | 22 | 3 | 9 | 18 | 4 | [a_final_hp100_s3](experiments/a_final_hp100_s3.out.json) |
| classic | 160 | 3 | 2 | 21 | 2 | 6 | 12 | 2 | [a_final_hp160_s3](experiments/a_final_hp160_s3.out.json) |
| classic | 228 | 3 | 1 | 21 | 1 | 3 | 6 | 1 | [a_final_hp228_s3](experiments/a_final_hp228_s3.out.json) |
| large | 84 | 3 | 9 | 37 | 9 | 26 | 52 | 13 | [a_final_large_hp84_s3](experiments/a_final_large_hp84_s3.out.json) |
| large | 84 | 17 | 5 | 18 | 5 | 11 | 22 | 3 | [a_final_large_hp84_s17](experiments/a_final_large_hp84_s17.out.json) |
| large | 84 | 42 | 10 | 32 | 10 | 27 | 54 | 11 | [a_final_large_hp84_s42](experiments/a_final_large_hp84_s42.out.json) |

**Garanti edilen şey, her düşmanın veya her frozen ölümün sonsuz kırık üretmesi değil.** İç Buz G3'ün kırığı yok; son donduran kaynak o olduğunda `kill_frozen` ile kırık sahibi ölümlerin sayısı eşit olmayabilir. İstenen “yakını en az yavaşlasın / tekrar donabilsin” hattı sayaçlarla doğrulandı; kendiliğinden sonsuz soy üretimi özellikle vaat edilmiyor. İlk uygulamada sahiplik kuralını ve nesil/hedef bütçelerini koru. [İç kaynak ve kırık ayrımı](experiments/a_final_hp60_s3.out.json), [P1](prototypes/01_cold_before_damage.diff).

### Daha katı niyet: iç Buzun her donmuş ölümü de tekrar kırık üretsin

Temel aday G3 vericisine G4 yeteneği vermez; bu yüzden ikinci kuşağın bazı ölümleri kırık üretmez. P5 bunun yerine donma olayını kule köküne bildirir: kökte zaten açık `ice_shards` varsa onun ölüm alt olayı kullanılır. Kökte kırık yeteneği yoksa yeni bir yetenek oluşmaz. İç kaynaktan devralınan kırık hasarı kaynak derinliğine göre ayrıca ×0,72^d öder; iç Buz derinlik2 için ×0,5184. Bu, verici grade kuralını değiştiren otomatik bir kilit açma değildir; mevcut kök olayının kapsamını genişleten açık bir semantik değişikliktir. [Diff](prototypes/05_root_frozen_death_hook.diff).

Aşağıda 80 sn ölçümde aynı son sayı/P1 adayıyla P5 karşılaştırması var. `Kırık denemesi` hedef bulunmasa da sayılır; boş çevrede isabet garantisi yoktur.

| HP | Tohum | Öldürme temel→P5 | Donmuş ölüm P5 | Kırık denemesi | Kırık isabet | Sekme | İç Buz donma |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 60 | 3 | [15](experiments/a_final_hp60_s3.out.json) → [23](experiments/bub_hp60_s3.out.json) | [19](experiments/bub_hp60_s3.out.json) | [57](experiments/bub_hp60_s3.out.json) | [57](experiments/bub_hp60_s3.out.json) | [114](experiments/bub_hp60_s3.out.json) | [41](experiments/bub_hp60_s3.out.json) |
| 60 | 17 | [12](experiments/a_final_hp60_s17.out.json) → [12](experiments/bub_hp60_s17.out.json) | [10](experiments/bub_hp60_s17.out.json) | [30](experiments/bub_hp60_s17.out.json) | [30](experiments/bub_hp60_s17.out.json) | [60](experiments/bub_hp60_s17.out.json) | [16](experiments/bub_hp60_s17.out.json) |
| 60 | 42 | [13](experiments/a_final_hp60_s42.out.json) → [17](experiments/bub_hp60_s42.out.json) | [14](experiments/bub_hp60_s42.out.json) | [42](experiments/bub_hp60_s42.out.json) | [41](experiments/bub_hp60_s42.out.json) | [80](experiments/bub_hp60_s42.out.json) | [26](experiments/bub_hp60_s42.out.json) |
| 84 | 3 | [7](experiments/a_final_hp84_s3.out.json) → [7](experiments/bub_hp84_s3.out.json) | [7](experiments/bub_hp84_s3.out.json) | [21](experiments/bub_hp84_s3.out.json) | [19](experiments/bub_hp84_s3.out.json) | [38](experiments/bub_hp84_s3.out.json) | [10](experiments/bub_hp84_s3.out.json) |
| 84 | 17 | [4](experiments/a_final_hp84_s17.out.json) → [4](experiments/bub_hp84_s17.out.json) | [4](experiments/bub_hp84_s17.out.json) | [12](experiments/bub_hp84_s17.out.json) | [9](experiments/bub_hp84_s17.out.json) | [18](experiments/bub_hp84_s17.out.json) | [4](experiments/bub_hp84_s17.out.json) |
| 84 | 42 | [6](experiments/a_final_hp84_s42.out.json) → [6](experiments/bub_hp84_s42.out.json) | [5](experiments/bub_hp84_s42.out.json) | [15](experiments/bub_hp84_s42.out.json) | [15](experiments/bub_hp84_s42.out.json) | [30](experiments/bub_hp84_s42.out.json) | [6](experiments/bub_hp84_s42.out.json) |
| 120 | 3 | [2](experiments/a_final_hp120_s3.out.json) → [2](experiments/bub_hp120_s3.out.json) | [2](experiments/bub_hp120_s3.out.json) | [6](experiments/bub_hp120_s3.out.json) | [6](experiments/bub_hp120_s3.out.json) | [12](experiments/bub_hp120_s3.out.json) | [2](experiments/bub_hp120_s3.out.json) |
| 120 | 17 | [3](experiments/a_final_hp120_s17.out.json) → [3](experiments/bub_hp120_s17.out.json) | [3](experiments/bub_hp120_s17.out.json) | [9](experiments/bub_hp120_s17.out.json) | [9](experiments/bub_hp120_s17.out.json) | [18](experiments/bub_hp120_s17.out.json) | [3](experiments/bub_hp120_s17.out.json) |
| 120 | 42 | [4](experiments/a_final_hp120_s42.out.json) → [4](experiments/bub_hp120_s42.out.json) | [4](experiments/bub_hp120_s42.out.json) | [12](experiments/bub_hp120_s42.out.json) | [12](experiments/bub_hp120_s42.out.json) | [24](experiments/bub_hp120_s42.out.json) | [5](experiments/bub_hp120_s42.out.json) |

**Katı ölüm döngüsü P5 ile doğrulandı:** her satırda kırık denemesi donmuş ölümün üç katı. Ateş köklü ve Buz G3 köklü negatif kontrollerde iç donma olmasına rağmen **0 devralınan hook, 0 kırık** kaldı. [Ateş kök](experiments/bub_no_root_hook.out.json), [kilitli Buz kök](experiments/bub_root_locked.out.json).

**Öneri:** oyuncunun her donmuş ölümden devam eden zincir beklentisi korunacaksa P5'i ayrı, açıklaması güncellenen mekanik olarak değerlendir. P1+Buz sayı çözümü için zorunlu değildir. S3/60 HP öldürmesini 15→23'e çıkarması önemli bir güç artışıdır; tüm kombo ve ekonomi matrisini bu seçenekle doğrulamadan genel varsayılan yapma. 120 sn yoğun stres de bitti, ancak bu tek kule yine yalnız 1 öldürme üretti; sonsuz kapasite kazandırmadı. [Temel](experiments/a_final_hp60_s3.out.json), [P5](experiments/bub_hp60_s3.out.json), [stres](experiments/bub_stress.out.json).

## 5. Kombo tablosu — 22 niyet, 13 rünün tamamı

Ortak kontrol: classic tohum3, 84 HP, 6/5,1 sn, iç 0,18 sn, 80 sn ölçüm; **ilk oyun mekaniği**, önerilen P1/Buz sayıları kapalı. `DPS` gerçek can kaybıdır. Tablodaki öneri, ayrıca deney bağlantısı yoksa tasarım hipotezi veya mevcut davranışı koruma kararıdır; yapılmış bir kod değişikliği gibi okunmamalı.

**Destek etiketi, prototipler kapalı bugünkü mekanik içindir.** **evet:** yazılan niyet, o tarif/yuva ile çalışıyor; düşük öldürme veya mevcut cooldown başarısızlık sayılmaz. **kısmen:** ilgili etkiler/slotlar var, fakat belirtilen niyette bir tetik, hedef, faz, eşik veya taşıyıcı halkası kırılıyor; verilen alternatif yuvaya taşımak yeni mekanik gerektirmeyebilir. **hayır:** tam niyeti temsil eden etki/olay operatörü yok; yalnız sayı değiştirmek yetmez. “Aşı kabul edildi” bu sınıfların yerine geçmez. Prototip sonucu etiketin kendisini **evet** yapmaz; öneri/kanıt ayrıca gösterilir.

T01/T02/W01 sayı veya dalga ayarıdır; yeni etki ailesi değildir. M01–M14 yeni/değişen mekanik sözleşmeleridir. P1–P5 ise önceki dar prototip adlarıdır; özellikle P1 ≠ genel M01’in tamamı.

| ID | Niyet | Sonuç | Neden | Öneri / sınırı | Deney | Mekanik destekliyor mu? | Gereken mekanik |
| --- | --- | --- | --- | --- | --- | --- | --- |
| <a id="c01"></a>**C01** | Ateş isabetine Elektrik3+Buz2; yanları yak/yavaşlat | 106 sekme, 157 yavaş; DPS45,38 | Kardeş yükler birleşir; Buz2 donma açmaz | Çalışıyor; önce paketleri düzelt, hasarı artırma. | [c01_sibling](experiments/c01_sibling.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c02"></a>**C02** | Yanma→Elektrik zinciri→Buz3 | 192 sekme, 8 derinlik2 donma; DPS47,86 | Tik soyları ilk tikte yayılır; zincir hedefleri iç Buzu alır | Birinci tik yayılım kuralını koru; c20 ile kontrol sıklığını karşılaştır. | [c02_nested_tick](experiments/c02_nested_tick.out.json) | **evet** — İlk tikten yayılma ve iç Buz çalışıyor; bütün tiklerin yeniden sekmesi bu satırın niyeti değil. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c03"></a>**C03** | Ateş izi→Buz2; izde tut | 455 alan teması, 454 yavaş; DPS22,54 | Tek hücrelik izi paketler paylaşır; öldüren tikte durum atlanabilir | Çalışıyor; daha çok DPS yerine paket geometrisini kullan. | [c03_field_slow](experiments/c03_field_slow.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c04"></a>**C04** | Su isabeti→Kan3; aynı itişi kanat | 53 itişin 53'ünde kanama vardı; zorla kanama117,18 | Kanama ana itişten önce uygulanır | Bu niyet için doğru yuva. [x_push_pre](experiments/x_push_pre.out.json) | [c04_push_bleed](experiments/c04_push_bleed.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c05"></a>**C05** | Kan4 hareket tikine Su3; kanama/itiş | 33 itiş, 4 yırtılma; DPS28,89 | Taşıyıcı dışı itiş 2 sn kapısıyla sınırlı | Şimdilik kapıyı koru; 80 sn içinde kontrolsüz döngü gözlenmedi. | [c05_offcarrier_push](experiments/c05_offcarrier_push.out.json) | **evet** — 33 itiş ve 4 yırtılma; taşıyıcı dışı 2 sn kapısı niyetin mevcut sınırı, kayıp tetik değil. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c06"></a>**C06** | Elektrik5 isabetine Su2; iletken paket | 180 sekme, 12 öldürme; DPS46,70 | Islak hedef sonraki elektrik hasarını güçlendirir; hedef seçimini etkiler | Çalışıyor; ilk hasarın ıslatmadan önce geldiğini açıklamada belirt. | [c06_wet_chain](experiments/c06_wet_chain.out.json) | **evet** — Islak paket sonraki elektrik hasarını güçlendiriyor; aynı isabeti önce ıslatma niyeti ayrıca C41. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c07"></a>**C07** | Taş3 parçalarına Zehir4; bulaştır | 72 parça hedefi, 12 bulaşma, 15 öldürme | Graft yeni parça hedefinde zehir uygular; ölüm ikinci yayılım açar | Çalışıyor; bulaşmayı sadece hasardan ölçme. | [c07_fragment_poison](experiments/c07_fragment_poison.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c08"></a>**C08** | Işık4 delmesine Buz3 | 129 delme, 11 donma, 1 öldürme | Derinlik hasarı azaltır; cold/isabet ve süre aynı kalır | Kontrol rolü çalışıyor; öldürme ile donmayı ayrı puanla. | [c08_pierce_ice](experiments/c08_pierce_ice.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c09"></a>**C09** | Meteor3 alanına Buz3 | 76 çevre alan isabeti, 94 cold, 2 donma | Alan yuvası ana hedefe de alt olay verir; cold yalnız çevre isabeti sayısı değildir | Paketle; 2 donmayı 94 donma diye raporlama. | [c09_area_ice](experiments/c09_area_ice.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c10"></a>**C10** | Volkan4 lav alanına Zehir3 | 135 alan teması, 13 zehir tavanı, 41 öldürme; DPS69,53 | Alan tikleri zehri tazeler/yığar; temel Volkan da güçlüdür | Önce sınıf bazında ölç; saf Volkan kontrolü DPS53,29. [b_volcano](experiments/b_volcano.out.json) | [c10_pool_poison](experiments/c10_pool_poison.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c11"></a>**C11** | Ateş3 isabetine Golem3 | 9 mini golem, 4 öldürme; DPS21,52 | Mini kendi hasarıyla dövüşür; ömür+cooldown korunur | Çağrı yok sanma; saf Ateş DPS14,87. [b_fire](experiments/b_fire.out.json) | [c11_mini_golem](experiments/c11_mini_golem.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c12"></a>**C12** | Yanma tikine Volkan3 | 13 mini volkan, 10 öldürme; DPS23,14 | Doğuş kapısı var; donorun diğer açık etkileri de taşınır | Çalışıyor; kazancı sadece mini hasarı sanma. | [c12_mini_volcano](experiments/c12_mini_volcano.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c13"></a>**C13** | Buz3 donmasına Kovan3 | 5 donma, 3 mini kovan; DPS7,69 | Seyrek eşik + mini cooldown; her donma yeni kovan doğurmaz | Önce Buz erişilebilirliği; mini cooldown'ı kaldırma. | [c13_mini_hive](experiments/c13_mini_hive.out.json) | **evet** — 5 donma, 3 mini kovan: mini cooldown sırasında her donmada yeni kovan garantisi yok; çağırma niyeti gerçekleşiyor. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c14"></a>**C14** | Ateş3 isabetine Meteor3 | 12 mini, 148 alan +104 parça hedefi; DPS70,41 | Ateşin birleşik yükü iki yayıcıyla taşınıyor; mini tek başına açıklamıyor | Donor yayılım gücü ayrı incelensin; mini0 kolu DPS70,19. [f_meteor_no_mini](experiments/f_meteor_no_mini.out.json) | [c14_mini_meteor](experiments/c14_mini_meteor.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c15"></a>**C15** | Mana5 isabetine Elektrik3; gelir yay | 114 sekme, 905,57 sifon +287,08 işaret manası | Zincir ek hedeflere gerçek hasar ve işaret taşır | Düğüm cap/overkill kuralını koru; sandbox geliri uzun dönem yatırım geri dönüşü değildir. | [c15_mana_chain](experiments/c15_mana_chain.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c16"></a>**C16** | Golem3 taş derisine Elektrik3 | 0 sekme; DPS16,81, saf Golem ile aynı | Bu savaşta goleme hasar veren düşman yok; savunma olayı yok | Gelecek yeteneği kalsın; bugünkü alternatif yumruk: 96 sekme. [f_defense_alternative](experiments/f_defense_alternative.out.json) | [c16_defense_chain](experiments/c16_defense_chain.out.json) | **kısmen** — Derleyici savunma aşısını saklıyor; düşmanlar golemi vurmadığından defense olayı üretilmiyor. | [M06](#m06): dost çağrı HP/hasar alma olayları ve defense alt olayına gerçek gelen darbenin teslimi. Hemen kullanılabilir alternatif C27; savunma yerine yumruk yuvasına taşı. |
| <a id="c17"></a>**C17** | Kovan3 doğuşuna Buz3 | 2 cold, 0 donma; DPS11,21 | Doğuş yuvası yol dışındaki yuvanın 0,3 karosuna bakıyor | P3 ilk saldırıda bir kez teslim: s3 6 donma. [m_birth_s3](experiments/m_birth_s3.out.json) | [c17_birth_ice](experiments/c17_birth_ice.out.json) | **kısmen** — Doğuş olayı var; yol dışındaki yuvanın 0,3 karosuna hedef arandığı için 2 cold, 0 donma. | [M03](#m03): doğuş yükünü yeni birimin ilk geçerli temasında bir kez teslim et; P3 bu dar durumu prototipledi. |
| <a id="c18"></a>**C18** | Golem3 zemin darbesine Kan3 | 79 kanama, 18 tavan, 24 öldürme; DPS30,79 | Yakın dövüş alanı kanamayı doğrudan hedef grubuna verir | Çalışıyor; taşıyıcı alan hedef sayısını izle. | [c18_slam_bleed](experiments/c18_slam_bleed.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c19"></a>**C19** | Su3 itiş yuvasına Kan3; ilk itişi kanat | 53 itiş; 27'si kanamasız; zorla kanama53,86 | İtiş alt olayı hareketten sonra gelir; sonraki itişler önceki kanamayı kullanır | İlk hareket için water_hit yuvasına taşı; c04. [x_push_post](experiments/x_push_post.out.json) | [c19_push_slot](experiments/c19_push_slot.out.json) | **kısmen** — İtiş alt olayı hareketten sonra geliyor; 53 itişin 27’sinde henüz kanama yok. | Yeni mekanik zorunlu değil: C04 gibi water_hit yuvasını kullan. Aynı push yuvası korunacaksa [M01](#m01) before_force_move fazı gerekir. |
| <a id="c20"></a>**C20** | Yanma→Elektrik→Elektrik→Buz3 | 546 sekme, 79 derinlik3 donma; DPS46,53 | Derinlik hasarı azaltır; etkinleşme/süre küçülmez; authored nesil izni var | Hasar düşük diye kontrolü bedelsiz sayma; 120 sn stres de çalıştı. [x_stress_deep](experiments/x_stress_deep.out.json) | [c20_deep](experiments/c20_deep.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c21"></a>**C21** | Zehir3 tavanına Elektrik3 | 3 tavan, 6 sekme, 3 öldürme; DPS15,28 | Tek kule öncelikli hedefi yeterince uzun tutamıyor; eşik yuvası dar | G5 için max5→3 testi umut verici ama ayrı aday. [f_poisoncap3_84](experiments/f_poisoncap3_84.out.json) | [c21_poison_threshold](experiments/c21_poison_threshold.out.json) | **evet** — 3 zehir tavanı ve 6 sekme gerçekleşti; seyrek eşik bir kapasite sorunu. G5/84 HP’de erişilemeyen tavan C29’da ayrı. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |
| <a id="c22"></a>**C22** | Işık5 aydınlatmasına Mana5 | 544,10 sifon +437,83 işaret manası; 36 kristal taşı; DPS51,04 | Delme aydınlatma olayını çok hedefe taşır; mark sahibine gelir yazar | Çalışıyor; tam yatırım/yeniden satın alma ekonomisinde ayrıca sınanmalı. | [c22_lit_mana](experiments/c22_lit_mana.out.json) | **evet** — Önceki deneyde tarif edilen olay zinciri gerçekleşti; düşük verim tek başına mekanik eksikliği değildir. | Yeni mekanik gerekmiyor; mevcut olay, grade, cooldown ve bütçe sınırlarıyla niyet gerçekleşiyor. |

Tam tarifler her çıktının `experiment.towers[].recipe` alanında ve girdi JSON'unda saklı. Saf kontroller: [fire](experiments/b_fire.out.json), [ice](experiments/b_ice.out.json), [electric](experiments/b_electric.out.json), [poison](experiments/b_poison.out.json), [water](experiments/b_water.out.json), [stone](experiments/b_stone.out.json), [blood](experiments/b_blood.out.json), [meteor](experiments/b_meteor.out.json), [volcano](experiments/b_volcano.out.json), [golem](experiments/b_golem.out.json), [hive](experiments/b_hive.out.json), [mana](experiments/b_mana.out.json), [Işık4](experiments/b_light4.out.json), [Işık5](experiments/b_light5.out.json).

### 5.1. Önceki yardımcı tarifler ve ek mekanik niyetleri

C23 oyuncunun tarifini ana destek tablosuna taşır. C24–C39, önceki rapordaki diğer bütün benzersiz graft tariflerini ve çok kuleli yük kontrollerini tamamlar; saf tek rünler kombo sayılmadı. C40–C49 yeni niyetlerdir: mevcut tarifi kurulabilenler için altı yeni davranış denemesi ve iki gelecek-karşı-mekanik kontrolü yapıldı. C42/C43/C49 yalnız tasarım incelemesidir. Kaynak denetimi, örneğin toplam `freeze` sayacının **öldürücü tikte** veya **mini yumruğunda** donmayı tek başına ispatlamadığını ayırır.

| ID | Niyet / tarif | Sonuç | Neden | Öneri / sınırı | Deney / kanıt | Mekanik destekliyor mu? | Gereken mekanik |
| --- | --- | --- | --- | --- | --- | --- | --- |
| <a id="c23"></a>**C23** | Oyuncu: donma → donmuş ölüm → kırık → elektrik → iç Buz; bütün donmuş ölümler döngüyü sürdürsün; `ice5{ice_shards:[electric3{chain:[ice3]}]}` | status.cold=32; freeze=0; kill_frozen=0; shard=0; prop.ChainTransfer.hit=0 | Öldürücü isabet cold eklemiyor; donma sonraki atıştan kısa; iç G3’ün kendi kırık yeteneği yok. | Önce M01+T01+W01; her iç donmuş ölüm de kökte açık kırığı çağırsın deniyorsa M02. | [e001_user_baseline_s3](experiments/e001_user_baseline_s3.out.json), [a_final_hp60_s3](experiments/a_final_hp60_s3.out.json), [bub_hp60_s3](experiments/bub_hp60_s3.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — Başlangıç donma/ölüm halkası ve sonraki kuşağın ölüm olayının sahipliği kırılıyor. | [M01](#m01) + T01 + W01 ilk hattı açar; katı tekrar ölüm niyeti için [M02](#m02) (P5) de gerekir. |
| <a id="c24"></a>**C24** | Buz3 isabeti → Elektrik3 zinciri → iç Buz3; iç donma, G4 kırık kilidini açmadan çalışsın; `ice3{ice_hit:[electric3{chain:[ice3]}]}` | freeze=20; prop.ChainTransfer.hit=106; shard=0 | Kök G3’te kırık yok; bu bir hata veya eksik mekanik değil. | Grade kilidini koru. | [fu_c24_root_ice3](experiments/fu_c24_root_ice3.out.json), [bub_root_locked](experiments/bub_root_locked.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — İç Buz donma ve zincir mevcut; kilitli kırık bilerek üretilmiyor. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c25"></a>**C25** | Zehir4 bulaşması → Buz2; bulaşan komşu yavaşlasın; `poison4{contagion:[ice2]}` | contagion=4; status.slow=4 | infect alt olayı yeni hedefte Buz2 uygular; donma G2’de açık değil. | Mevcut mekanik yeterli; yeni aile ekleme. | [d_contagion_pack6](experiments/d_contagion_pack6.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — İstenen olay/etki mevcut ve sayaçta gerçekleşiyor. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c26"></a>**C26** | Buz5 isabetinde Su2; ıslak hedef daha erken donup nova üretsin; `ice5{ice_hit:[water2]}` | freeze=16; freeze_nova=76; status.wet=47 | wet sonraki cold eşiğini bir azaltır; kökün nova yeteneği açık. | Mevcut mekanik yeterli; yeni aile ekleme. | [d_nova_pack6](experiments/d_nova_pack6.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — İstenen olay/etki mevcut ve sayaçta gerçekleşiyor. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c27"></a>**C27** | Golem3 yumruğu → Elektrik3; mevcut düşmanlara sekme; `golem3{golem_punch:[electric3]}` | prop.ChainTransfer.hit=96; kill=13 | entity_attack olayı gerçekten üretiliyor; C16’nın bugün kullanılabilir yuva alternatifi. | Mevcut mekanik yeterli; yeni aile ekleme. | [f_defense_alternative](experiments/f_defense_alternative.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — İstenen olay/etki mevcut ve sayaçta gerçekleşiyor. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c28"></a>**C28** | Ateş3 ve Meteor3 iki ayrı kulede aynı paketi hasarlasın; `fire3; meteor3` | kill=15; gerçek DPS=40.12 | İki bağımsız saldırı hattı aynı canlı hedef kümesini kullanır; graft birleşik yükü kadar güçlü olmak ayrı niyet değil. | Mevcut düzen; ekonomi testi ayrıca gerekir. | [f_meteor_two_towers](experiments/f_meteor_two_towers.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — İki kule de kendi kurallarıyla hasar veriyor. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c29"></a>**C29** | Zehir5 tavanı → Elektrik3; 84 HP paketinde tavan yayılımı erişilebilir olsun; `poison5{toxic_stack:[electric3]}` | poison_max=0; prop.ChainTransfer.hit=0 | Düşmanlar max_stacks5’e varamadan ölebiliyor; aynı tarif max3 kolunda çalışıyor. | T02: mevcut max_stacks5→3 erişilebilirlik ayarı; yeni mekanik zorunlu değil. Aynı tarifte 0→7 tavan, 0→14 sekme. | [f_poisoncontrol_84](experiments/f_poisoncontrol_84.out.json), [f_poisoncap3_84](experiments/f_poisoncap3_84.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — Eşik hedef ölmeden erişilemiyor. | T02: mevcut max_stacks5→3 erişilebilirlik ayarı; yeni mekanik zorunlu değil. Aynı tarifte 0→7 tavan, 0→14 sekme. |
| <a id="c30"></a>**C30** | Buz3 donması → Mana1; donma olayının hasarı mana üretsin; `ice3{freeze:[mana1]}` | freeze=9; mana_income.siphon=11.34 | Mana1 tanık hasarı ve sifonu yalnız freeze alt olayında çalışır. | Mevcut mekanik yeterli; yeni aile ekleme. | [q_ice3_60](experiments/q_ice3_60.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — İstenen olay/etki mevcut ve sayaçta gerçekleşiyor. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c31"></a>**C31** | Buz5 donması → Mana1; 60 HP hedefte donma ödülü de alınsın; `ice5{freeze:[mana1]}` | freeze=0; mana_income.siphon=0 | G5’in üçüncü isabeti cold eklenmeden öldürüyor; donma alt olayı yok. | M01 öldürücü isabet katkısı + T01 eşik/süre ayarı. Salt hasar veya gelir katsayısını artırmak tetik üretmez. | [q_ice5_60](experiments/q_ice5_60.out.json), [a_final_hp60_s3](experiments/a_final_hp60_s3.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — Eşik hedef ölmeden erişilemiyor. | [M01](#m01) öldürücü isabet katkısı + T01 eşik/süre ayarı. Salt hasar veya gelir katsayısını artırmak tetik üretmez. |
| <a id="c32"></a>**C32** | Elektrik5 aşırı yük → Mana1; deşarjda mana kazan; `electric5{overload:[mana1]}` | discharge=10; mana_income.siphon=12.6 | discharge alt olayı erişiliyor; sifon gerçek hasarı esas alıyor. | Mevcut mekanik yeterli; yeni aile ekleme. | [q_electric5_60](experiments/q_electric5_60.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — İstenen olay/etki mevcut ve sayaçta gerçekleşiyor. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c33"></a>**C33** | Zehir5 tavanı → Mana1; 84 HP hedefte tavan ödülü alınsın; `poison5{toxic_stack:[mana1]}` | poison_max=0; mana_income.siphon=0 | Tavan 5 uygulama istiyor; hedef daha önce ölüyor. HP120 kontrolünde erişiliyor. | T02 sayı ayarı veya daha dayanıklı hedef; tavan yuvası zaten var. Elektrik vericili tavan3 testi ölçüldü, Mana1+tavan3 ayrıca ölçülmedi. | [q_poison5_84](experiments/q_poison5_84.out.json), [q_poison5_120](experiments/q_poison5_120.out.json), [f_poisoncap3_84](experiments/f_poisoncap3_84.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — Eşik hedef ölmeden erişilemiyor. | T02 sayı ayarı veya daha dayanıklı hedef; tavan yuvası zaten var. Elektrik vericili tavan3 testi ölçüldü, Mana1+tavan3 ayrıca ölçülmedi. |
| <a id="c34"></a>**C34** | Kan4 yırtılma → Mana1; yırtılma alt olayında mana kazan; `blood4{rupture:[mana1]}` | rupture=10; mana_income.siphon=12.6 | rupture olayı ve kendi tanık hasarı mevcut; aşırı vuruş gelir yazılmaz. | Mevcut mekanik yeterli; yeni aile ekleme. | [q_blood4_60](experiments/q_blood4_60.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — İstenen olay/etki mevcut ve sayaçta gerçekleşiyor. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c35"></a>**C35** | HP eğrisi örneği W1: Buz+Ateş+Elektrik üç kule birlikte savunsun; `ice1; fire1; electric1` | kill=62; freeze=0; prop.ChainTransfer.hit=0 | Bunlar üç kuleli yük kontrolleridir; bir kule diğerine yeni yetenek vermez. | Kazanılabilir dalga/ekonomi kabulü olarak kullanma. | [v_curve_w1_old](experiments/v_curve_w1_old.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — Temel saldırı ve mevcut durumlar çalışıyor; yüksek kaçan sayısı ifade eksikliği değil. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c36"></a>**C36** | HP eğrisi örneği W5: Buz+Ateş+Elektrik üç kule birlikte savunsun; `ice3; fire3; electric3` | kill=54; freeze=15; prop.ChainTransfer.hit=105 | Bunlar üç kuleli yük kontrolleridir; bir kule diğerine yeni yetenek vermez. | Kazanılabilir dalga/ekonomi kabulü olarak kullanma. | [v_curve_w5_old](experiments/v_curve_w5_old.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — Temel saldırı ve mevcut durumlar çalışıyor; yüksek kaçan sayısı ifade eksikliği değil. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c37"></a>**C37** | HP eğrisi örneği W10: Buz+Ateş+Elektrik üç kule birlikte savunsun; `ice4; fire4; electric4` | kill=20; freeze=16; prop.ChainTransfer.hit=115 | Bunlar üç kuleli yük kontrolleridir; bir kule diğerine yeni yetenek vermez. | Kazanılabilir dalga/ekonomi kabulü olarak kullanma. | [v_curve_w10_old](experiments/v_curve_w10_old.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — Temel saldırı ve mevcut durumlar çalışıyor; yüksek kaçan sayısı ifade eksikliği değil. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c38"></a>**C38** | HP eğrisi örneği W15: Buz+Ateş+Elektrik üç kule birlikte savunsun; `ice5; fire5; electric5` | kill=3; freeze=19; prop.ChainTransfer.hit=180 | Bunlar üç kuleli yük kontrolleridir; bir kule diğerine yeni yetenek vermez. | Kazanılabilir dalga/ekonomi kabulü olarak kullanma. | [v_curve_w15_old](experiments/v_curve_w15_old.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — Temel saldırı ve mevcut durumlar çalışıyor; yüksek kaçan sayısı ifade eksikliği değil. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c39"></a>**C39** | Ateş3 isabetine altı Elektrik3 ve altı Zehir4; geniş tarif bütçe içinde yayılsın; `fire3{fire_hit:[electric3,electric3,electric3,electric3,electric3,electric3,poison4,poison4,poison4,poison4,poison4,poison4]}` | kill=248; prop.ChainTransfer.hit=576; status.poison=5214 | Genişlik azalması ve kök olay bütçesi var; hasarın yüksek olması bunların eksik olduğu anlamına gelmez. | M07 denge için düşünülebilir; bu niyeti açmak için zorunlu değil. | [x_stress_wide](experiments/x_stress_wide.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **evet** — Tarif çalışıyor; daha fazla katkının her birine sınırsız hedef garantisi verilmez. | Yeni mekanik gerekmiyor; mevcut kurallarla ifade ediliyor. |
| <a id="c40"></a>**C40** | Öldürücü yanma tikine Buz3: o tik de soğuğunu ekleyip donma olayını doğurabilsin; `fire3{burn:[ice3]}` | freeze=36; kill_frozen=1; özel olayın varlığı kaynak incelemesiyle ayrıldı | tick_statuses önce DoT hasarını verir; hedef ölürse tick alt olayını atlar. Toplam donma, öldürücü tikte çalıştığını kanıtlamaz. | M01: pre_tick_damage fazında eşik katkısını teslim et. Mevcut P1 yalnız apply_payload içindeki soğuğu öne alır; bu DoT yolu ayrıca değiştirilmelidir. | [fu_c40_lethal_tick](experiments/fu_c40_lethal_tick.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — tick_statuses önce DoT hasarını verir; hedef ölürse tick alt olayını atlar. Toplam donma, öldürücü tikte çalıştığını kanıtlamaz. | [M01](#m01): pre_tick_damage fazında eşik katkısını teslim et. Mevcut P1 yalnız apply_payload içindeki soğuğu öne alır; bu DoT yolu ayrıca değiştirilmelidir. |
| <a id="c41"></a>**C41** | Elektrik5 isabetine Su2: ilk elektrik darbesi aynı isabetin ıslaklığından güçlensin; `electric5{electric_hit:[water2]}` | status.wet=230; prop.ChainTransfer.hit=180; özel olayın varlığı kaynak incelemesiyle ayrıldı | Damage, ApplyStatus öncesinde; önceden ıslak hedefler zaten güçlenebilir. Toplam elektrik DPS’i ilk isabetin ıslaklandığını ayırmaz. | M01: wet için veriyle seçilen pre_damage fazı; her durumu körlemesine hasar önüne taşıma. | [fu_c41_same_hit_wet](experiments/fu_c41_same_hit_wet.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — Damage, ApplyStatus öncesinde; önceden ıslak hedefler zaten güçlenebilir. Toplam elektrik DPS’i ilk isabetin ıslaklandığını ayırmaz. | [M01](#m01): wet için veriyle seçilen pre_damage fazı; her durumu körlemesine hasar önüne taşıma. |
| <a id="c42"></a>**C42** | Mana sifonu → en yakın dost mini golemin kaybettiği canı geri doldur | Tasarım adayı; tam niyetin çalıştırılabilir tarifi yok. Uydurma sıfır sayaç veya geçersiz tarif koşusu üretilmedi. | ManaSiphon mana üretir; dost hedef seçip HP aktaran Heal/ResourceTransfer ailesi ve mini HP hasar döngüsü yok. | M11 dost hedefe sınırlandırılmış gerçek hasar→HP aktarımı; M06 dost çağrı HP/hasar modeli önkoşul. | **Ölçülmedi — tasarım/kaynak incelemesi.** [Operatör ve kaynak denetimi](experiments/followup/source_inspection.json) | **hayır** — ManaSiphon mana üretir; dost hedef seçip HP aktaran Heal/ResourceTransfer ailesi ve mini HP hasar döngüsü yok. | [M11](#m11) dost hedefe sınırlandırılmış gerçek hasar→HP aktarımı; [M06](#m06) dost çağrı HP/hasar modeli önkoşul. |
| <a id="c43"></a>**C43** | Zehir tavanında kuleye güç depola; aynı kulenin sonraki Meteor darbesinde harca | Tasarım adayı; tam niyetin çalıştırılabilir tarifi yok. Uydurma sıfır sayaç veya geçersiz tarif koşusu üretilmedi. | Düşman charge durumu var; tarif düğümünde olaylar arasında saklanan ve sonraki saldırıda tüketilen genel güç deposu yok. | M12: tower+node anahtarlı sınırlı EventAccumulator ve ConsumeStoredPower; rune değişiminde/bitiminde sıfırla. | **Ölçülmedi — tasarım/kaynak incelemesi.** [Operatör ve kaynak denetimi](experiments/followup/source_inspection.json) | **hayır** — Düşman charge durumu var; tarif düğümünde olaylar arasında saklanan ve sonraki saldırıda tüketilen genel güç deposu yok. | [M12](#m12): tower+node anahtarlı sınırlı EventAccumulator ve ConsumeStoredPower; rune değişiminde/bitiminde sıfırla. |
| <a id="c44"></a>**C44** | Volkan4 lav alanına Elektrik4: çıkışta bir elektrik yükü uygula; eşik dolarsa boşalsın; `volcano4{lava_pool:[electric4]}` | field_hit.lava_pool=188; discharge=156; prop.ChainTransfer.hit=373; özel olayın varlığı kaynak incelemesiyle ayrıldı | Alan tikleri elektrik uygular; update_fields içinde üyelikten çıkış olayı yok. | M09: field_enter/field_exit üyelik olayları ve çıkış yuvasına bağlanan yük; ölüm/despawn çıkış sayılmamalı. | [fu_c44_exit_field](experiments/fu_c44_exit_field.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — Alan tikleri elektrik uygular; update_fields içinde üyelikten çıkış olayı yok. | [M09](#m09): field_enter/field_exit üyelik olayları ve çıkış yuvasına bağlanan yük; ölüm/despawn çıkış sayılmamalı. |
| <a id="c45"></a>**C45** | Ateş isabetine mini Golem3, onun yumruğuna Buz3: mini her yumrukta Buzu taşısın; `fire3{fire_hit:[golem3{golem_punch:[ice3]}]}` | mini_spawn.golem=9; status.cold=49; freeze=8; özel olayın varlığı kaynak incelemesiyle ayrıldı | İç aşı kök olayda çalışabilir, fakat mini saldırıları yalnız nat Damage listesini oynatır; toplam cold, mini yumruğundan geldiğinin kanıtı değil. | M08: mini saldırıya derlenmiş saldırı yükü/alt olaylarını aktar; kendi çağrısını tekrar doğurma ve ortak node ICD kurallarını koru. | [fu_c45_mini_payload](experiments/fu_c45_mini_payload.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — İç aşı kök olayda çalışabilir, fakat mini saldırıları yalnız nat Damage listesini oynatır; toplam cold, mini yumruğundan geldiğinin kanıtı değil. | [M08](#m08): mini saldırıya derlenmiş saldırı yükü/alt olaylarını aktar; kendi çağrısını tekrar doğurma ve ortak node ICD kurallarını koru. |
| <a id="c46"></a>**C46** | Yanma tikine Elektrik3: her yanma tiki yeniden komşuya sekebilsin; `fire3{burn:[electric3]}` | prop.ChainTransfer.hit=200; status.burn=252; özel olayın varlığı kaynak incelemesiyle ayrıldı | Her durum örneği yalnız ilk tikinde yayılabilir; sonraki tiklere no_spread_gen atanır. Birçok durum örneği toplamda çok sekebilir. | M10: açık spread_policy=each_tick, yaşam süresi boyunca sınırlı hedef/olay sayacı; varsayılan once korunmalı. | [fu_c46_repeat_tick](experiments/fu_c46_repeat_tick.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — Her durum örneği yalnız ilk tikinde yayılabilir; sonraki tiklere no_spread_gen atanır. Birçok durum örneği toplamda çok sekebilir. | [M10](#m10): açık spread_policy=each_tick, yaşam süresi boyunca sınırlı hedef/olay sayacı; varsayılan once korunmalı. |
| <a id="c47"></a>**C47** | Zehir3 iyileşme baskısına Elektrik3: düşman iyileşmeye çalışınca sekme tetiklensin; `poison3{heal_suppression:[electric3]}` | dmg.electric=0; prop.ChainTransfer.hit=0; özel olayın varlığı kaynak incelemesiyle ayrıldı | heal_supp ve heal yuvası derleniyor; düşman iyileşmesi ve before_heal teslimi bu oyunda yok. | M13: gerçek iyileşme girişimi ve before_heal olayı; baskı oranını uygula, olayın sahibinin alt yükünü bir kez çalıştır. | [fu_c47_heal_interrupt](experiments/fu_c47_heal_interrupt.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — heal_supp ve heal yuvası derleniyor; düşman iyileşmesi ve before_heal teslimi bu oyunda yok. | [M13](#m13): gerçek iyileşme girişimi ve before_heal olayı; baskı oranını uygula, olayın sahibinin alt yükünü bir kez çalıştır. |
| <a id="c48"></a>**C48** | Işık2 kamaşmasına Buz3: düşman golemi ıskaladıkça cold/yavaş biriksin; tekrarla donabilsin; `light2{dazzle:[ice3]}` | status.blind=62; status.cold=62; freeze=8; özel olayın varlığı kaynak incelemesiyle ayrıldı | Mevcut dazzle graftı status_apply anında Buz uygular; düşman saldırı/isabet/ıskalama döngüsü yok. | M06: düşman saldırı çözümü, blind etkili isabet ve on_attack_missed olayı; Buz yükünü status_apply yerine bu olaya veriyle bağla. | [fu_c48_blind_miss](experiments/fu_c48_blind_miss.out.json); [kaynak semantiği](experiments/followup/source_inspection.json) | **kısmen** — Mevcut dazzle graftı status_apply anında Buz uygular; düşman saldırı/isabet/ıskalama döngüsü yok. | [M06](#m06): düşman saldırı çözümü, blind etkili isabet ve on_attack_missed olayı; Buz yükünü status_apply yerine bu olaya veriyle bağla. |
| <a id="c49"></a>**C49** | Işık aydınlatmasına alan aşılama: sis altındaki hedefleri kulelerin görmesine aç | Tasarım adayı; tam niyetin çalıştırılabilir tarifi yok. Uydurma sıfır sayaç veya geçersiz tarif koşusu üretilmedi. | lit ek hasar durumudur; dünya keşfi var ama derlenebilir RevealArea/SightEmitter etki ailesi yok. | M14: genel görünürlük yayıcı etki ailesi ve world visibility bağlantısı; keşif ile geçici görüş veriyle ayrılmalı. | **Ölçülmedi — tasarım/kaynak incelemesi.** [Operatör ve kaynak denetimi](experiments/followup/source_inspection.json) | **hayır** — lit ek hasar durumudur; dünya keşfi var ama derlenebilir RevealArea/SightEmitter etki ailesi yok. | [M14](#m14): genel görünürlük yayıcı etki ailesi ve world visibility bağlantısı; keşif ile geçici görüş veriyle ayrılmalı. |

## 6. Sayı dışı mekanik önerileri ve prototipler

Tüm davranış prototipleri spec bayrağıyla açılır; **varsayılanları kapalıdır**. Araştırma kopyasında bulunmaları, oyuna yayınlandıkları anlamına gelmez. [Diff ve uygulama sırası](prototypes/README.md).

### P1 — isabet, öldürse de soğuk katkısını yapar

`apply_payload` içinde soğuk işlemleri ayrı bir hazırlık geçişinde çalışır; sonra eski hasar/durum sırası sürer. Yalnız soğuk taşınır; ıslaklık, zırh kırma veya bütün durumlar hasarın önüne alınmaz. Soğuk ikinci kez uygulanmaz. Kural her taşıyıcı ve derinliğe aynıdır; özel bir Buz+Elektrik eşlemesi yoktur. Bayrak `budgets.cold_before_damage:1`. [Diff](prototypes/01_cold_before_damage.diff), [sayıları eski P1 kontrolü](experiments/m_pre_pack.out.json), [son aday](experiments/a_final_hp84_s3.out.json).

**Karar:** son adayın mekanik parçası. Donma yuvasına takılı ek hasarın kök darbeden önce gelmesi olay sırasını değiştirir; yeni sıra açıklama ve referans simülatörde ayrıca eşlenmeli. Mevcut testlerin aktif P1 sonucu aşağıda; bu, referans Python eşdeğerliği ispatı değildir.

### P2 — çözülmeden sonra kısa kırılgan ölüm penceresi

`budgets.frozen_death_grace_s:0.65`: donma bitince hareket başlar; ölüm 0,65 sn içinde olursa kaynak kırıkları yine çıkarabilir. `kill_frozen` tanımını değiştirmedim; bu ölümler ayrıca `kill_brittle` sayılır. [Diff](prototypes/02_brittle_window.diff).

| Tohum | Gerçek donmuş ölüm | Çözülme sonrası kırılgan ölüm | Kırık isabet | Sekme | İç Buz donma |
| --- | --- | --- | --- | --- | --- |
| 3 | [1](experiments/v_player_grace_s3.out.json) | [11](experiments/v_player_grace_s3.out.json) | [33](experiments/v_player_grace_s3.out.json) | [66](experiments/v_player_grace_s3.out.json) | [16](experiments/v_player_grace_s3.out.json) |
| 17 | [1](experiments/v_player_grace_s17.out.json) | [11](experiments/v_player_grace_s17.out.json) | [33](experiments/v_player_grace_s17.out.json) | [66](experiments/v_player_grace_s17.out.json) | [13](experiments/v_player_grace_s17.out.json) |
| 42 | [0](experiments/v_player_grace_s42.out.json) | [9](experiments/v_player_grace_s42.out.json) | [27](experiments/v_player_grace_s42.out.json) | [54](experiments/v_player_grace_s42.out.json) | [12](experiments/v_player_grace_s42.out.json) |

**Karar:** çalışır alternatif, ilk öneriye eklemiyorum. “Donmuş ölüm”ü sessizce yeniden tanımlamak yerine ayrı “çatlak buz” durumu/görseli ister. HP60 sonuçları tek başına bütün HP aralığına genellenemez; son aday P1 ve süre değişikliğiyle ayrıca sınandı. [HP84 sayı sınırı](experiments/v_hp_numbers_84.out.json), [son HP84](experiments/a_final_hp84_s3.out.json).

### P3 — Kovan doğuş aşısını doğan böceğin ilk saldırısında teslim et

Doğuşta `birth_pending` işaretlenir. İlk geçerli saldırı hedefinde birth alt olayı bir kere çalışır, sonra bayrak kapanır. Boş yuvanın etrafına etki atıp hedef beklemeyi bırakır; sonraki ısırıklarda birth yeniden çalışmaz. Bayrak `budgets.birth_on_first_attack:1`. [Diff](prototypes/03_birth_first_attack.diff).

| Tohum | Cold eski→P3 | Donma | Öldürme | İlk saldırı teslimi | Gerçek DPS |
| --- | --- | --- | --- | --- | --- |
| 3 | [2](experiments/m_birth_control_s3.out.json) → [30](experiments/m_birth_s3.out.json) | [0](experiments/m_birth_control_s3.out.json) → [6](experiments/m_birth_s3.out.json) | [7](experiments/m_birth_control_s3.out.json) → [12](experiments/m_birth_s3.out.json) | [30](experiments/m_birth_s3.out.json) | [11.21](experiments/m_birth_control_s3.out.json) → [14.81](experiments/m_birth_s3.out.json) |
| 17 | [7](experiments/m_birth_control_s17.out.json) → [28](experiments/m_birth_s17.out.json) | [0](experiments/m_birth_control_s17.out.json) → [6](experiments/m_birth_s17.out.json) | [6](experiments/m_birth_control_s17.out.json) → [12](experiments/m_birth_s17.out.json) | [28](experiments/m_birth_s17.out.json) | [10.52](experiments/m_birth_control_s17.out.json) → [14.10](experiments/m_birth_s17.out.json) |
| 42 | [0](experiments/m_birth_control_s42.out.json) → [25](experiments/m_birth_s42.out.json) | [0](experiments/m_birth_control_s42.out.json) → [5](experiments/m_birth_s42.out.json) | [5](experiments/m_birth_control_s42.out.json) → [10](experiments/m_birth_s42.out.json) | [25](experiments/m_birth_s42.out.json) | [8.84](experiments/m_birth_control_s42.out.json) → [12.10](experiments/m_birth_s42.out.json) |

**Karar:** öner. Arayüzde adı “yeni doğan böceğin ilk teması” gibi açık olmalı; eski “doğuşta 0,3 karo” sözünü koruyarak yayımlanamaz. Mini kovanın üremesi bu prototiple açılmıyor. [s3](experiments/m_birth_s3.out.json), [kod farkı](prototypes/03_birth_first_attack.diff).

### P5 — iç donmadan kökün ölüm olayına bildirim

Bölüm4 sonunda P5'in üç HP ve üç tohum karşılaştırması var. Kaynak tower kimliği korunur; yalnız kökte açık ölüm olayı devralınır ve kırık hasarı ek derinlik azalması öder. `budgets.inherit_root_frozen_death:1`; varsayılan kapalı. [Diff](prototypes/05_root_frozen_death_hook.diff), [negatif kontrol](experiments/bub_root_locked.out.json).

### P4 — ortak soğuk havuzu: denendi, seçilmedi

`budgets.shared_cold_stacks:1` bütün Buz düğümlerini düşmanın tek soğuk havuzuna toplar; eşiği geçen kaynak donmanın sahibi olur. Yeni özel çift kuralı yoktur. Fakat P1'li 60 HP paketinde ayrı havuz 18 kırık / 36 sekmeyken ortak havuz 15 / 30 oldu; iç Buz donması ikisinde de 0. Eşik2/süre çözümü iç donmayı havuz birleştirmeden açtı. Sahiplik ve üst grade kırıklarının daha düşük grade kaynağa geçmesi de tasarım riski. [Diff](prototypes/04_shared_cold.diff), [ayrı](experiments/m_pre_pack.out.json), [ortak](experiments/r_pre_pool.out.json), [seçilen son çözüm](experiments/a_final_hp60_s3.out.json).

### Yayıcı gücü, mini gücünden ayrı değerlendirilmeli

Ateş3+Meteor3, aynı iki rünün ayrı iki kulede durmasından bu konumda daha güçlüydü: **70,41→40,12 gerçek DPS**, 49→15 öldürme. Mini gücü0 kolu yine 70,19 DPS verdi. Alan/parça `frac` değerlerinin 0,35/0,30 kolu s3/s17/s42'de ayrı ölçüldü. Bu, donor taşıdığı ana yükün ağırlığını ayrı kontrol eden bir tasarım gereğine işaret eder; evrensel hedef tekilleştirme gibi daha büyük bir mekanik bu çalışmada prototiplenmedi. İlk yama olarak ana Meteor'un kendi yayılımını da düşüren global katsayı nerfi önerilmiyor. [Birleşik](experiments/f_meteor_control.out.json), [iki kule](experiments/f_meteor_two_towers.out.json), [mini0](experiments/f_meteor_no_mini.out.json), [s3 azaltılmış](experiments/f_meteor_lower_propagator.out.json), [s17](experiments/x_meteor_lower_s17.out.json), [s42](experiments/x_meteor_lower_s42.out.json).

## 7. Riskler, testler ve uygulama sırası

- **Kontrol gücü:** süre uzatma G5 novasının yarım süreli donmasını da uzatır. Derin tarifte 79 derinlik3 donma ve stres koşusunda 100 donma görüldü; sayı adayı tüm derin tarifler için otomatik güvenli sayılmaz. Hasar düşüşü kontrol sayısının düşmesi değildir. [c20](experiments/c20_deep.out.json), [stres](experiments/x_stress_deep.out.json), [son aday stres](experiments/a_final_stress.out.json).
- **Düşük HP sıçraması:** G5'in 31 HP paketine karşı öldürmesi eski sayı/sıra kolunda 20 iken son adayda 54 oldu. Erken oyunda üst grade maliyeti/erişimi bilinmeden bunu dengeli diye adlandırma. [Eski31](experiments/v_hp_old_31.out.json), [son31](experiments/a_final_hp31_s3.out.json).
- **HP/yoğunluk fazlalığı:** çok yüksek komşuluk tek kulenin öldürme kapasitesini çözmez. Stres, ekonomi veya kazanılabilirlik kabulü değil, 120 sn sınırlı çalışma kanıtıdır. Normal geç aşamayı sürekli 0,35 sn tekli akışa çevirmeyi önermiyorum. [Yoğun tekli](experiments/d_electric_uniform.out.json), [yoğun oyuncu](experiments/x_stress_player.out.json).
- **Tek hedef:** paketli giriş öldürmeyi artırırken gerçek DPS düşebilir; fazla vuruş ve hedefe tekrar erişme değişir. İlk sürümde tek hedef temel hasarını azaltma. [Ateş14](experiments/v_single_fire1_pack6.out.json), [Taş14](experiments/v_single_stone1_pack6.out.json), [Mana14](experiments/v_single_mana1_pack6.out.json).
- **Ekonomi:** aynı sayıda düşman aynı teorik taş arzını korur, fakat daha çok ve daha erken öldürme gerçekleşen geliri artırabilir. Mana zinciri ve Işık+Mana deneylerindeki gelirler, ücretsiz rün/kule sandbox'ının ölçümüdür; alış, yatırım geri dönüşü ve uzun run ekonomisini kanıtlamaz. Mevcut cap ve overkill kurallarını koru. [Mana zinciri](experiments/c15_mana_chain.out.json), [Işık+Mana](experiments/c22_lit_mana.out.json).
- **Performans:** paketler alan/komşu aramalarını ve aynı karede alt olay sayısını artırır. 120 sn deep/wide/player koşuları tamamlandı; grafik FPS, GPU veya frame-time ölçülmedi. Mevcut 16 hedef/olay ve nesil sınırlarını kaldırma. Wide stresin yüksek DPS'i rün maliyeti içermez. [Deep](experiments/x_stress_deep.out.json), [wide](experiments/x_stress_wide.out.json), [player](experiments/a_final_stress.out.json).
- **Gelecekte anlam kazanacak yuvalar:** Golem savunması, Zehir iyileşme baskısı ve Işık kamaşması için gerekli düşman saldırısı/iyileşmesi bu koşulda yok. “Şu an gözlenmeyen karşı etki” ile “graft derlenmiyor” ayrılmalı; yetenekleri kaldırmak önerilmiyor. Golem kontrol/alternatif doğrudan ölçüldü; diğer ikisi için karşı mekanik içeren kabul testi bu sandbox'ta yapılmadı. [Savunma](experiments/c16_defense_chain.out.json), [saldırı alternatifi](experiments/f_defense_alternative.out.json), [Zehir örneği](experiments/c21_poison_threshold.out.json), [Işık örneği](experiments/c08_pierce_ice.out.json).

### Test sonuçları

`bash repo/tests/run.sh` mevcut sürümde ve prototiplerden sonra çalıştırıldı. Assertion'lar değiştirilmedi. Test logları ve aktif spec durumları:

| Durum | Assertion özeti | Çıkış | Kanıt |
| --- | --- | --- | --- |
| İlk kopya | 1570/1570 checks passed | 1 (engine kaynak kapanışı) | [log](experiments/tests_original.log) |
| Yalnız ölçüm | 1570/1570 checks passed | 1 (engine kaynak kapanışı) | [log](experiments/tests_00_telemetry.log) |
| P1/P2/P3 kodu, bayraklar kapalı | 1570/1570 checks passed | 1 (engine kaynak kapanışı) | [log](experiments/tests_01_02_03.log) |
| P4 dahil, bayraklar kapalı | 1570/1570 checks passed | 1 (engine kaynak kapanışı) | [log](experiments/tests_04.log) |
| Aktif cold_before_damage | 1570/1570 checks passed | 1 | [log](experiments/tests_active_cold_before_damage.log) / [spec](experiments/tests_active_cold_before_damage.spec.json) |
| Aktif birth_first_attack | 1570/1570 checks passed | 1 | [log](experiments/tests_active_birth_first_attack.log) / [spec](experiments/tests_active_birth_first_attack.spec.json) |
| Aktif shared_cold | 1570/1570 checks passed | 1 | [log](experiments/tests_active_shared_cold.log) / [spec](experiments/tests_active_shared_cold.spec.json) |
| Aktif brittle_window | 1570/1570 checks passed | 1 | [log](experiments/tests_active_brittle_window.log) / [spec](experiments/tests_active_brittle_window.spec.json) |
| Aktif numbers | 1570/1570 checks passed | 1 | [log](experiments/tests_active_numbers.log) / [spec](experiments/tests_active_numbers.spec.json) |
| Aktif son aday | 1570/1570 checks passed | 1 | [log](experiments/tests_active_final.log) / [spec](experiments/tests_active_final.spec.json) |
| Aktif P5 + son aday | 1570/1570 checks passed | 1 | [log](experiments/tests_active_death_hook.log) / [spec](experiments/tests_active_death_hook.spec.json) |

İlk kopyanın 1570/1570 assertion'ına rağmen test kabuğu `resources still in use` kapanış hatası nedeniyle 1 döndü; bu, prototipe ait yeni bir assertion hatası olarak sunulmamalı. Aktif seçeneklerin gerçek sonuçları tabloda ayrı verildi. Kapanış hatasını gizlemek için testler değiştirilmedi. Aktif test sırasında spec geçici değiştirildi ve byte düzeyinde eski haline getirildi. [İlk log](experiments/tests_original.log), [aktif sonuçlar](experiments/tests_active_results.json), [sonuç özeti](experiments/tests_final_results.json).

### Önerilen uygulama sırası

1. Önce ölçüm sayaçları ve paketli üretim; aynı dalga düşman sayısını koru. Yoğunluk/alan bulgularını tekrar et.
2. P1 + Buz eşik2 + süre1,6/1,7/1,8 adayını birlikte ele al; yalnız sayı kolunu tam çözüm diye çıkarma. 60/84/120 HP ve üç tohum sonuçları kabul başlangıcıdır.
3. Kovan P3'ü ayrı değişiklik olarak değerlendir. Katı “her donmuş ölüm” beklentisi için P5'i ayrı semantik değişiklik olarak ele al; güç artışı ayrıca kabul edilmeli. Ortak soğuk havuzunu ve genel HP artışını ekleme.
4. Daha sonra ücretli rün/kule ve sonlu dalgalarla uzun run ekonomisi; özellikle Meteor vericili yayılım ve derin kontrol tarifleri için grafik oynanış kabulü yap.

Bu sıralama için kanıt: [yoğunluk](experiments/d_area_pack6.out.json), [nihai Buz](experiments/a_final_hp84_s3.out.json), [Kovan](experiments/m_birth_s3.out.json), [reddedilen havuz](experiments/r_pre_pool.out.json), [HP adayı](experiments/v_curve_w1_candidate.out.json), [yayılım riski](experiments/f_meteor_control.out.json).

## 8. Yeni mekanik kataloğu

**Kapsam:** 14 mekanik adayı; P1–P5’in beşi de karşılıklarıyla listelendi. “Genel” yeni rune-çift kodu yazmadan bütün rünlerin açık yetenek/carrier kayıtları üzerinden kullanılabilir sözleşme demektir; her rüne yeni yetenek veya kilitli grade vermek değildir. Rune/aileye özgü mevcut prototipler açıkça ayrıldı. Bunları genel schema/derleyici sözleşmesine çevirmeden “bütün rünlerde hazır” saymıyorum.

**Boyut tahmini:** S=yerel küçük değişiklik, M=compiler+runtime sözleşmesi ve eş testler, L=yeni actor/world alt sistemi. Bunlar efor tahmini, ölçülmüş iş günü değildir. Dosya adları `repo/` köküne göredir. `runes/mechanics/*.py` Python eşleri bu araştırma kopyasında **yok**; `sim.py` kaynak yorumlarında anılır, `compiler.py` eş adı burada bir uygulama önerisidir ve ana projede teyit edilmelidir. Bu dosyalar varmış veya değiştirilmiş gibi sunulmuyor. Gelecekte Godot ve Python aynı örnek olay sırasını/sonuçları vermeden mekanik tamamlanmış sayılmamalı. [Kaynak envanteri](experiments/followup/source_inspection.json).

Katalogdaki **açtığı** listesi bugünkü kısmen/hayır niyetlerini, **ilgili** listesi zaten çalışan veya yalnız dengesi etkilenen niyetleri gösterir. Aynı kombo farklı alternatiflerle açılabilir; toplamlar bağımsız kazanç diye toplanamaz.

<a id="m01"></a>
### M01 — Veriyle seçilen olay fazları

- **Tek cümle kural:** Açık yetenek yükünü pre_damage / pre_tick_damage / before_force_move / after_effect fazına derle; eşik katkısı öldürücü vuruşta kaybolmasın, aynı op iki kez çalışmasın.
- **Dokunduğu rün / yetenek / taşıyıcı:** cold, wet, bleed ve gelecekte faz seçen her durum; projectile_hit, dot_tick, forced_move; C19 mevcut push yuvası korunursa.
- **Açtığı kombo:** [C19](#c19), [C23](#c23), [C31](#c31), [C40](#c40), [C41](#c41) **İlgili/denge:** [C04](#c04), [C06](#c06), [C13](#c13), [C21](#c21)
- **Genellik:** Öneri GENEL: faz/carrier metadata derleyicide çözülür; rune çifti kontrolü yok. P1 yalnız cold aile işleyicisinde pre_damage sağlar; wet, öldürücü DoT ve before_force_move henüz genellenmedi.
- **Risk:** Güç: wet/shred aynı darbenin hasarını artırabilir. Okunabilirlik: önce/sonra sözü açık olmalı. Performans: ek alt olay; mevcut bütçe korunmalı.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** KISMİ PROTOTİP: P1; genel sözleşme ve DoT yolu prototiplenmedi. [Diff](prototypes/01_cold_before_damage.diff). [m_pre_pack](experiments/m_pre_pack.out.json), [a_final_hp84_s3](experiments/a_final_hp84_s3.out.json), [x_push_post](experiments/x_push_post.out.json), [fu_c40_lethal_tick](experiments/fu_c40_lethal_tick.out.json), [fu_c41_same_hit_wet](experiments/fu_c41_same_hit_wet.out.json).

**Bağımlılık / sınır:** C23/C31 için T01; C23 için W01; tam tekrar ölüm için M02.

<a id="m02"></a>
### M02 — Kaynak soyundan kökün açık ölüm olayına bildirim

- **Tek cümle kural:** İç kaynak statüsü ölüm koşulunu sağlarsa yalnız aynı kule kökünde zaten açık ölüm hook’unu çağır; sahipliği koru, devralınan güce kaynak derinlik azalmasını uygula.
- **Dokunduğu rün / yetenek / taşıyıcı:** Prototip cold→ice_shards; genel sözleşmede koşullu death hook’ları, threshold/death/retarget taşıyıcıları.
- **Açtığı kombo:** [C23](#c23) **İlgili/denge:** [C07](#c07), [C15](#c15), [C22](#c22)
- **Genellik:** Öneri GENEL: derleyici owner_scope=root_lineage ve açık-hook kaydı üretmeli. P5 runtime’da yalnız frozen-death/cold arıyor; başka ölüm türlerine hazır genel çözüm değildir.
- **Risk:** Güç: ölümden ölüm kaskadı; s3/60 HP 15→23 öldürme. Okunabilirlik: iç G3’e yeni grade açılmış sanılabilir. Performans: aynı karede çok ölüm; kaynak/nesil bütçesi korunmalı.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** KISMİ PROTOTİP: P5 cold-kök bağlantısı üç HP×üç tohumda ölçüldü; diğer hook türleri tasarım. [Diff](prototypes/05_root_frozen_death_hook.diff). [a_final_hp60_s3](experiments/a_final_hp60_s3.out.json), [bub_hp60_s3](experiments/bub_hp60_s3.out.json), [bub_hp84_s17](experiments/bub_hp84_s17.out.json), [bub_hp120_s42](experiments/bub_hp120_s42.out.json), [bub_root_locked](experiments/bub_root_locked.out.json).

**Bağımlılık / sınır:** C23 için M01+T01+W01.

<a id="m03"></a>
### M03 — Hedefsiz doğuş yükünün ilk temasta teslimi

- **Tek cümle kural:** Doğuşta açık alt yükü beklet; yeni birimin ilk geçerli saldırı/temasında bir kez teslim et, teslim edilmeden ölürse sil.
- **Dokunduğu rün / yetenek / taşıyıcı:** brood/birth; SummonHive ve ileride aynı teslim politikasını seçen çağrılar; spawn→entity_attack.
- **Açtığı kombo:** [C17](#c17) **İlgili/denge:** [C11](#c11), [C12](#c12), [C13](#c13), [C45](#c45)
- **Genellik:** Öneri GENEL: target_policy=first_contact, once_per_entity kaydı derleyiciden gelir. P3 yalnız ana Kovan böceğinde uygulanmış; mini çağrılara ve diğer türlere otomatik yayılmaz.
- **Risk:** Güç: daha önce boşa giden yük erişilir. Okunabilirlik: doğuş anı ile ilk temas farklıdır. Performans: birim başına tek bekleyen kayıt, sınırsız kuyruk değil.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/tower.gd](repo/scripts/tower.gd), [scripts/minis.gd](repo/scripts/minis.gd), [scripts/combat.gd](repo/scripts/combat.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** KISMİ PROTOTİP: P3 ana Kovan; diğer çağrı/carrier genellemesi yok. [Diff](prototypes/03_birth_first_attack.diff). [m_birth_control_s3](experiments/m_birth_control_s3.out.json), [m_birth_s3](experiments/m_birth_s3.out.json), [m_birth_s17](experiments/m_birth_s17.out.json), [m_birth_s42](experiments/m_birth_s42.out.json).

<a id="m04"></a>
### M04 — Statü bittikten sonra kısa ölüm uygunluğu

- **Tek cümle kural:** Statünün hareket/durum etkisi sona ererken ölüm hook’unun uygunluk süresini ayrı ve sınırlı death_grace kadar koru.
- **Dokunduğu rün / yetenek / taşıyıcı:** Örnekte donma/kırık; genel status lifecycle ve death taşıyıcısı.
- **Açtığı kombo:** [C23](#c23) **İlgili/denge:** Yeni kombo açtığı gösterilmedi.
- **Genellik:** Öneri GENEL: durum etki süresi ile death_hook_expiry ayrı metadata. P2 yalnız frozen death için 0,65 sn uygular; tüm statülere uygulanmış değil.
- **Risk:** Güç: kontrolü uzatmadan kırık sayısını artırır. Okunabilirlik: artık donmamış hedef patlar; ayrı çatlak-buz anlatımı gerekir. Performans: sınırlı expiry kaydı.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** KISMİ PROTOTİP: P2; seçilen çözümde kapalı. HP60 alternatifi, her HP için kanıt değil. [Diff](prototypes/02_brittle_window.diff). [v_player_grace_s3](experiments/v_player_grace_s3.out.json), [v_player_grace_s17](experiments/v_player_grace_s17.out.json), [v_hp_numbers_84](experiments/v_hp_numbers_84.out.json).

**Bağımlılık / sınır:** Eşik erişimi T01/W01; M01’e alternatif yalnız ölçülen dar HP penceresinde.

<a id="m05"></a>
### M05 — Yığın havuzunun kapsamını veriyle seçme

- **Tek cümle kural:** Bir statünün yüklerini node / tower / enemy kapsamında biriktir; mevcut DoT sahipliği varsayılanlarını koru ve eşiği geçen kaynak sahibini kaydet.
- **Dokunduğu rün / yetenek / taşıyıcı:** Örnek cold; genel ApplyStatus stack_scope. Poison/bleed kule başına kalmalı, otomatik globalleştirilmemeli.
- **Açtığı kombo:** Yeni kombo açtığı gösterilmedi. **İlgili/denge:** [C23](#c23), [C30](#c30), [C31](#c31)
- **Genellik:** Öneri GENEL: kapsam schema alanı, rune çifti yok. P4 yalnız cold için ortak anahtar kullanıyor; genel schema prototiplenmedi.
- **Risk:** Güç: ucuz kuleler eşik besleyebilir. Okunabilirlik: son yükü veren ile güçlü hook sahibi ayrılır. Performans: az kayıt ama daha çok eşik tetiklemesi.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** PROTOTİP VAR; ÖNERİLMİYOR. Tek başına yeni kombo açtığı gösterilmedi. [Diff](prototypes/04_shared_cold.diff). [m_pre_pack](experiments/m_pre_pack.out.json), [r_pre_pool](experiments/r_pre_pool.out.json), [r_pre_pool_grace](experiments/r_pre_pool_grace.out.json).

<a id="m06"></a>
### M06 — Çağrılar için gerçek gelen saldırı ve sonuç olayları

- **Tek cümle kural:** Düşman saldırısını dost çağrı HP’sinde çöz; zırh/kamaşma sonrası damage_received ve attack_missed olaylarını durum/çağrı sahibinin açık slotlarına teslim et.
- **Dokunduğu rün / yetenek / taşıyıcı:** stone_skin/defense, dazzle/blind; enemy saldırısı, defense ve yeni miss taşıyıcısı; dost actor hedefleme.
- **Açtığı kombo:** [C16](#c16), [C48](#c48) **İlgili/denge:** [C42](#c42)
- **Genellik:** GENEL TASARIM: actor türü, hedef filtresi ve saldırı-sonuç carrier’ı; Golem+Elektrik veya Işık+Buz özel kodu yok.
- **Risk:** Güç: yeni aggro/tank ve ıskalama döngüleri oyunun zorluğunu değiştirir. Okunabilirlik: savunma ne zaman vurur? Performans: düşman saldırı hedeflemesi ve actor güncellemesi.
- **Boyut ve dosyalar:** **L** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), [scripts/tower.gd](repo/scripts/tower.gd), [scripts/minis.gd](repo/scripts/minis.gd), [scripts/enemy.gd](repo/scripts/enemy.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** PROTOTİPLENMEDİ; mevcut savunma karşılaştırması yokluğu gösterir, gelecekteki saldırı hasarı ölçülmedi. [c16_defense_chain](experiments/c16_defense_chain.out.json), [f_defense_alternative](experiments/f_defense_alternative.out.json), [fu_c48_blind_miss](experiments/fu_c48_blind_miss.out.json).

<a id="m07"></a>
### M07 — Donor yayılımı için ayrı yük gücü ve hedef tekilleştirme

- **Tek cümle kural:** Donorun yaydığı ana yük katsayısını native yayıcıdan ayrı tut; aynı olayın kardeş yayıcıları aynı hedefe aynı ana yükü tekrar yazmasın, farklı iç yükleri silmesin.
- **Dokunduğu rün / yetenek / taşıyıcı:** ChainTransfer, Pierce, AreaImpact, SpawnFragments, MultiImpact; her rune ve carrier; host_payload_group / event kimliği.
- **Açtığı kombo:** Yeni kombo açtığı gösterilmedi. **İlgili/denge:** [C01](#c01), [C07](#c07), [C09](#c09), [C14](#c14), [C20](#c20), [C39](#c39)
- **Genellik:** GENEL TASARIM: family/UID/yük grubu bazlı derleyici metadata; Meteor’a özel nerf değil.
- **Risk:** Güç: beklenen çift isabet azalabilir veya daha çok ayrı hedefe gidilebilir; kazancın yönü ölçülmeli. Okunabilirlik: yayıcıların tekilleştirmesi açıklanmalı. Performans: olay başına küçük visited kümesi; global kalıcı set değil.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** MEKANİK PROTOTİPLENMEDİ. Sadece global frac sayı alternatifi test edildi; bu, donor ayrımı veya tekilleştirme kanıtı değildir. [f_meteor_control](experiments/f_meteor_control.out.json), [f_meteor_no_mini](experiments/f_meteor_no_mini.out.json), [f_meteor_lower_propagator](experiments/f_meteor_lower_propagator.out.json), [x_stress_wide](experiments/x_stress_wide.out.json).

<a id="m08"></a>
### M08 — Mini çağrıya derlenmiş saldırı yükünü taşıma

- **Tek cümle kural:** Mini saldırıları yalnız native Damage yerine o donor düğümünün izinli derlenmiş saldırı yükünü/alt slotlarını çalıştırsın; kendi çağrısını özyinelemeyle doğurmasın.
- **Dokunduğu rün / yetenek / taşıyıcı:** Golem punch, Hive bite, Volcano blob, Meteor impact iç aşıları; entity_attack/impact_hit; mini saldırı taşıyıcısı.
- **Açtığı kombo:** [C45](#c45) **İlgili/denge:** [C11](#c11), [C12](#c12), [C13](#c13), [C14](#c14), [C17](#c17)
- **Genellik:** GENEL TASARIM: dört summon ailesi aynı payload sözleşmesiyle; her rune vericisi korunur, rune çifti kodu yok.
- **Risk:** Güç: miniler durum/alan/yayılım da taşır, ucuz kontrol büyür. Okunabilirlik: iç aşı kök darbe mi mini darbesi mi? Performans: her mini saldırıda ek olay; node ICD, hedef ve nesil tavanları şart.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/minis.gd](repo/scripts/minis.gd), [scripts/tower.gd](repo/scripts/tower.gd), [scripts/combat.gd](repo/scripts/combat.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** PROTOTİPLENMEDİ; mevcut .nat yolunun sınırlaması kaynakta doğrulandı; 8 toplam donma mini yumruğunun Buz taşıdığını ispatlamaz. [fu_c45_mini_payload](experiments/fu_c45_mini_payload.out.json), [c11_mini_golem](experiments/c11_mini_golem.out.json).

<a id="m09"></a>
### M09 — Alan üyeliği: giriş ve çıkış alt olayları

- **Tek cümle kural:** Alan hedef kümesine eklenen/çıkan canlı hedefte bir kez enter/exit olayı üret; ölüm, despawn ve alanın bitişini ayrı nedenler olarak etiketle.
- **Dokunduğu rün / yetenek / taşıyıcı:** CreateGroundField, fire_trail/lava_pool; field ve yeni field_enter/field_exit taşıyıcıları.
- **Açtığı kombo:** [C44](#c44) **İlgili/denge:** [C03](#c03), [C10](#c10)
- **Genellik:** GENEL TASARIM: her alan türünün üyelik diff’i ve compiler slot metadata; Volkan+Elektrik özel durumu yok.
- **Risk:** Güç: kenarda ileri-geri itiş olay çiftçiliği; aynı actor/alan için ICD gerekir. Okunabilirlik: alan sınırı görülmeli. Performans: aktif alan×aday hedef üyelik setleri; ölüm kayıtları temizlenmeli.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** PROTOTİPLENMEDİ; mevcut alan tikleri ölçüldü, çıkış olayı oynanmadı. [fu_c44_exit_field](experiments/fu_c44_exit_field.out.json), [c10_pool_poison](experiments/c10_pool_poison.out.json).

<a id="m10"></a>
### M10 — Durum başına açık yayılım politikası

- **Tek cümle kural:** Durum tiki yükü her tikte çalışırken yayılma politikasını once veya each_tick olarak derle; each_tick için durum ömrü boyunca sınırlı uygulama sayacı tut.
- **Dokunduğu rün / yetenek / taşıyıcı:** burn/poison tick, ChainTransfer ve diğer yayıcılar; dot_tick; varsa bleed movement için ayrı açık politika.
- **Açtığı kombo:** [C46](#c46) **İlgili/denge:** [C02](#c02), [C05](#c05), [C20](#c20)
- **Genellik:** GENEL TASARIM: spread_policy aile/slot metadata; Electric veya Fire rune kimliğiyle dallanma yok.
- **Risk:** Güç: mevcut anti-kaskad kuralını gevşetir, DoT ağları büyüyebilir. Okunabilirlik: ilk tik/tekrar tik farkı görünür olmalı. Performans: durumlar arası yayılan DoT sayısı ve ömür boyu tavan birlikte sınanmalı.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** PROTOTİPLENMEDİ; mevcut once kuralı bilinçli koruma. Top5 dışında, otomatik önermiyorum. [fu_c46_repeat_tick](experiments/fu_c46_repeat_tick.out.json), [c02_nested_tick](experiments/c02_nested_tick.out.json), [c20_deep](experiments/c20_deep.out.json).

<a id="m11"></a>
### M11 — Dost hedefe sınırlı kaynak aktarımı

- **Tek cümle kural:** Gerçek event hasarının veriyle seçilen oranını izinli dost actor HP kaynağına aktar; overkill, kayıp üst sınırı ve hedef yokluğunu ayrı çöz.
- **Dokunduğu rün / yetenek / taşıyıcı:** Yeni ResourceTransfer/Heal ailesi; Mana siphon kökenli veya her Damage taşıyıcısı; friendly target_filter ve HP.
- **Açtığı kombo:** [C42](#c42) **İlgili/denge:** [C15](#c15), [C22](#c22)
- **Genellik:** GENEL TASARIM: para/HP birbirinin yerine sessizce geçmez; kaynak türü ve target_filter açık schema. Her rune aynı family ile bağlanabilir.
- **Risk:** Güç: tank/heal sonsuz döngüsü, hasar→mana→heal çevrimi. Okunabilirlik: mana geliri ile can iyileşmesi ayrılmalı. Performans: yakın dost arama ve cap muhasebesi.
- **Boyut ve dosyalar:** **L** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), [scripts/minis.gd](repo/scripts/minis.gd), [scripts/tower.gd](repo/scripts/tower.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** PROTOTİPLENMEDİ; bu niyet için çalıştırılabilir mevcut tarif yok. [c15_mana_chain](experiments/c15_mana_chain.out.json).

**Bağımlılık / sınır:** M06 dost actor HP/hasar modeli.

<a id="m12"></a>
### M12 — Olaylar arasında düğüm gücü deposu

- **Tek cümle kural:** tower+node anahtarında sınırlı yük biriktir; sonraki izinli saldırıda tanımlı miktarı bir kez tüket, rune değişiminde/ömrü bitince temizle.
- **Dokunduğu rün / yetenek / taşıyıcı:** Yeni EventAccumulator / ConsumeStoredPower; poison threshold, Meteor impact ve tüm threshold/hit taşıyıcıları.
- **Açtığı kombo:** [C43](#c43) **İlgili/denge:** [C21](#c21), [C29](#c29), [C32](#c32), [C33](#c33)
- **Genellik:** GENEL TASARIM: düşman charge statüsünün kopyası değil, tarif düğümü kaynağı; aynı kule kapsamı, rune çifti yok.
- **Risk:** Güç: sınırsız stoklama ve tek atış boss öldürme; tavan ve harcama oranı şart. Okunabilirlik: depolanan güç gösterilmeli. Performans: node başına sınırlı state; save/load semantiği açık olmalı.
- **Boyut ve dosyalar:** **M** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), [scripts/tower.gd](repo/scripts/tower.gd), [scripts/save_system.gd](repo/scripts/save_system.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** PROTOTİPLENMEDİ; örnek güç miktarı veya hasar sonucu uydurulmadı. [c21_poison_threshold](experiments/c21_poison_threshold.out.json), [q_electric5_60](experiments/q_electric5_60.out.json).

<a id="m13"></a>
### M13 — İyileşme girişimi ve baskı olayı

- **Tek cümle kural:** Bir actor iyileşmeye çalışırken before_heal olayını üret; baskıyı gerçek iyileşmeye uygula, açık heal slotunu kaynak sahibi başına bir kez çalıştır.
- **Dokunduğu rün / yetenek / taşıyıcı:** heal_suppression/heal; yeni iyileşen düşman/iyileştirici saldırı; ApplyStatus poison ve heal carrier.
- **Açtığı kombo:** [C47](#c47) **İlgili/denge:** [C42](#c42)
- **Genellik:** GENEL TASARIM: iyileşme yaşam döngüsü tüm etkilere açık; poison+electric çift kodu yok.
- **Risk:** Güç: iyileşme denemeleri aşı motoru olabilir; girişim ICD’si ve gerçek heal koşulu gerekir. Okunabilirlik: engellenen heal ve graft ayrı okunmalı. Performans: healer hedeflemesi, sürekli boşa heal denemesi olmamalı.
- **Boyut ve dosyalar:** **L** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), [scripts/enemy.gd](repo/scripts/enemy.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** PROTOTİPLENMEDİ; bugünkü heal parametresi ve slot, karşı davranış olmadan olay üretmiyor. [fu_c47_heal_interrupt](experiments/fu_c47_heal_interrupt.out.json), [c21_poison_threshold](experiments/c21_poison_threshold.out.json).

<a id="m14"></a>
### M14 — Derlenebilir görüş/keşif etkisi

- **Tek cümle kural:** RevealArea veya SightEmitter family’si mevcut world visibility katmanına süreli görüş ya da kalıcı keşif isteği göndersin; fog hedefleme kuralını açık uygulasın.
- **Dokunduğu rün / yetenek / taşıyıcı:** Işık illuminate ilk örnek; her alan/status carrier; world visibility, sight/exploration ayrımı.
- **Açtığı kombo:** [C49](#c49) **İlgili/denge:** [C22](#c22)
- **Genellik:** GENEL TASARIM: world etkisi family olarak derlenir; rune kimliğine veya light+donor çiftine özel görünürlük kodu yok.
- **Risk:** Güç: sis keşfi ve kule menzil ekonomisi değişir. Okunabilirlik: lit hasar debuff’ı görüşle karıştırılmamalı. Performans: görünür hücre diff’i ve sis çizim güncellemesi.
- **Boyut ve dosyalar:** **L** — [data/rune_mechanics_v1.json](repo/data/rune_mechanics_v1.json), [scripts/rune_lib.gd](repo/scripts/rune_lib.gd), [scripts/combat.gd](repo/scripts/combat.gd), [scripts/world/visibility.gd](repo/scripts/world/visibility.gd), [scripts/world/world_runtime.gd](repo/scripts/world/world_runtime.gd), [scripts/world/fog_view.gd](repo/scripts/world/fog_view.gd), `runes/mechanics/sim.py (eş; bu kopyada yok)`, `runes/mechanics/compiler.py (önerilen eş adı; ana projede teyit)`.
- **Durum / kanıt:** PROTOTİPLENMEDİ; world keşfi var, rune compiler family’si yok. Headless sandbox her yeri açtığından bu yeteneği doğrulayamaz. [c22_lit_mana](experiments/c22_lit_mana.out.json), [v_large_old_s3](experiments/v_large_old_s3.out.json).

### 8.1. Yeni mekanikle karıştırılmaması gereken ayarlar

| ID | Ayar / mevcut sınır | Neye yarar, hangi niyeti tek başına çözmez? | Kanıt |
| --- | --- | --- | --- |
| T01 | Buz G3–G5 eşik 3→2, donma 1,0/1,1/1,2→1,6/1,7/1,8 sn | C23/C31 erişimi; P1 olmadan HP84–120 kırık hattı yine açılmadı. G3 donma yeteneğinin varlığı eksik değil. | [Sayı kolu](experiments/v_hp_numbers_84.out.json), [P1+sayısal](experiments/a_final_hp84_s3.out.json) |
| T02 | Zehir G5 tavan 5→3 | C29/C33 erişimi. Tavan olayı zaten var; yeni status ailesi gerekmez. Elektrik kolunda test var, Mana1+tavan3 ayrı test edilmedi. | [5 yığın](experiments/f_poisoncontrol_84.out.json), [3 yığın](experiments/f_poisoncap3_84.out.json) |
| W01 | Eşit giriş yükünde paketleme: 6/5,1 sn, iç0,18 sn | Komşu gerektiren C01/C03/C07/C09/C23’ü görünür kılar; eksik death/exit/heal operatörü yaratmaz. | [Alan tekli](experiments/d_area_current.out.json), [paket](experiments/d_area_pack6.out.json) |
| T03 | Global Meteor alan/parça frac 0,60/0,50→0,35/0,30 | Gücü kısar; M07’de istenen donor/native ayrımını ve hedef tekilleştirmesini uygulamaz. | [Katsayı deneyi](experiments/f_meteor_lower_propagator.out.json) |
| Mevcut güvenlik | Root hedef bütçesi16, nesil tavanı8; once yayılma ve mini ICD | C20/C39’un her ek dalına sınırsız tetik garantisi yok. Daha çok tetik istemek mevcut niyetten farklı niyet; örnek C46/M10. Bu sınırları körlemesine kaldırmak çözüm değil. | [Geniş stres](experiments/x_stress_wide.out.json), [deep stres](experiments/x_stress_deep.out.json), [runtime](repo/scripts/combat.gd) |

## 9. Yeni/değişen mekanik önceliği: açılan kombo / karmaşıklık

Sıralama **tasarım kapsamı tahminidir**; henüz prototiplenmemiş genel kuralların çalıştığı iddiası değildir. Pay, aşağıda açıkça listelenen bugünkü **kısmen/hayır** satırlarıdır; zaten **evet** olanlar veya “bütün rünler kullanabilir” varsayımsal çeşitler sayılmadı. Payda S=1, M=2, L=4 efor puanıdır. Bağımlı açılımlar ayrıca belirtilir; puanlar tek başına uygulanınca kazanılacak bağımsız kombo sayısı değildir. Aynı skorda mevcut prototip kanıtı, oyuncunun raporuyla doğrudan ilişki ve daha düşük altyapı/risk gereksinimi bağlayıcı ölçüttür.

| Önerilen sıra | Mekanik | Açılacak mevcut niyetler | Sayı | Karmaşıklık | Oran | Koşul / gerekçe |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | [M01](#m01) Veriyle seçilen olay fazları | [C19](#c19), [C23](#c23), [C31](#c31), [C40](#c40), [C41](#c41) | 5 | M=2 | 2.5 | 5 aday niyet; P1’in doğrudan kanıtı cold yolu ile sınırlı. C23’te T01/W01; aynı push yuvası istenmiyorsa C19 için C04 zaten yeterli. |
| 2 | [M03](#m03) Hedefsiz doğuş yükünün ilk temasta teslimi | [C17](#c17) | 1 | M=2 | 0.5 | Önce mevcut Kovan kırığını düzelt: P3 üç tohumda çalıştı; genel first_contact sözleşmesi ayrıca gerekir. |
| 3 | [M02](#m02) Kaynak soyundan kökün açık ölüm olayına bildirim | [C23](#c23) | 1 | M=2 | 0.5 | Oyuncu her iç donmuş ölümün de döngüye girmesini istiyorsa; M01/T01/W01 sonrası. P5 var ama genel death kayıt sözleşmesi henüz yok. |
| 4 | [M08](#m08) Mini çağrıya derlenmiş saldırı yükünü taşıma | [C45](#c45) | 1 | M=2 | 0.5 | Mini donor iç aşılarının gerçek saldırıda korunması; temel Damage taşıyan mevcut mini tasarımından daha güçlü, sıkı bütçe şart. |
| 5 | [M09](#m09) Alan üyeliği: giriş ve çıkış alt olayları | [C44](#c44) | 1 | M=2 | 0.5 | Alan kenarında yeni niyet açar. M06/M11/M13/M14 gibi actor/world sistemi gerektirmez; enter/exit ICD tasarımı şart. |

**Diğer adaylar neden ilk beşte değil?** M06 (C16/C48), M10 (C46) ve M12 (C43) de kullanılan kaba modelde 0,5 puana ulaşır; bu yüzden sayısal olarak kesin geride değiller. M06 yeni düşman/dost savaş sistemi, M10 bilinçli anti-kaskad kuralını gevşetme, M12 ise yeni düğüm state’i ve kayıt semantiği gerektirir; eşitlikte bugünkü doğrudan sorunlara daha yakın, daha sınırlı kapsam seçildi. M11, M13 ve M14 0,25; M05 ve M07 için yeni niyet açılımı gösterilmedi (0). M04, C23’ün dar HP60 alternatifini açabilir (0,5) fakat tüm HP aralığı için aynı kanıt yok ve seçilen çözümle örtüşüyor. Bu katsayılar performans veya denge ölçümü değildir; [katalog verisinden](experiments/followup/mechanics_catalogue.json) türetilir.

**Kabul sınırı:** M01 için öldürücü isabet/öldürücü DoT/ön-itiş testleri ayrı; M03 için birimin ilk temasının yalnız bir kez teslimi; M02 için kökte kilitli yeteneğin açılmaması ve kaynak kredisi; M08 için mini saldırı kaynağına özel durum sayacı; M09 için canlı alan çıkışı/ölüm/despawn ayrımı gerekir. Aksi halde bir toplam donma veya hasar sayacı yeni mekaniği doğrulamaz. Mevcut genel graft, sahiplik, grade ve bütçe kuralları her aday için ortak kabul koşuludur.

**Etiket özeti:** 49 niyet: **32 evet**, **14 kısmen**, **3 hayır**. Bu sayılar tasarım niyetlerinin sınıflandırmasıdır; 14 yeni mekanik eklemek gerektiği anlamına gelmez: örneğin C19 yuva değişimi, C29/C33 sayı/HP ayarıyla çözülebilir. [Sınıflandırma verisi](experiments/followup/combo_support.json).
