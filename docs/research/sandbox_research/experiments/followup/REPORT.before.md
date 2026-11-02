# RuneCraft — rün ve dalga araştırması

2026-11-01 · **330 saklanmış koşu**, toplam 8.26 saat oyun zamanı. Önceden bulunan `e000` de arşiv sayısına dahildir; yeni koşular bunun dışındadır. Çalışma yalnız bu araştırma kopyasında yapıldı; commit yok.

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

| Niyet | Sonuç | Neden | Öneri / sınırı | Deney |
| --- | --- | --- | --- | --- |
| Ateş isabetine Elektrik3+Buz2; yanları yak/yavaşlat | 106 sekme, 157 yavaş; DPS45,38 | Kardeş yükler birleşir; Buz2 donma açmaz | Çalışıyor; önce paketleri düzelt, hasarı artırma. | [c01_sibling](experiments/c01_sibling.out.json) |
| Yanma→Elektrik zinciri→Buz3 | 192 sekme, 8 derinlik2 donma; DPS47,86 | Tik soyları ilk tikte yayılır; zincir hedefleri iç Buzu alır | Birinci tik yayılım kuralını koru; c20 ile kontrol sıklığını karşılaştır. | [c02_nested_tick](experiments/c02_nested_tick.out.json) |
| Ateş izi→Buz2; izde tut | 455 alan teması, 454 yavaş; DPS22,54 | Tek hücrelik izi paketler paylaşır; öldüren tikte durum atlanabilir | Çalışıyor; daha çok DPS yerine paket geometrisini kullan. | [c03_field_slow](experiments/c03_field_slow.out.json) |
| Su isabeti→Kan3; aynı itişi kanat | 53 itişin 53'ünde kanama vardı; zorla kanama117,18 | Kanama ana itişten önce uygulanır | Bu niyet için doğru yuva. [x_push_pre](experiments/x_push_pre.out.json) | [c04_push_bleed](experiments/c04_push_bleed.out.json) |
| Kan4 hareket tikine Su3; kanama/itiş | 33 itiş, 4 yırtılma; DPS28,89 | Taşıyıcı dışı itiş 2 sn kapısıyla sınırlı | Şimdilik kapıyı koru; 80 sn içinde kontrolsüz döngü gözlenmedi. | [c05_offcarrier_push](experiments/c05_offcarrier_push.out.json) |
| Elektrik5 isabetine Su2; iletken paket | 180 sekme, 12 öldürme; DPS46,70 | Islak hedef sonraki elektrik hasarını güçlendirir; hedef seçimini etkiler | Çalışıyor; ilk hasarın ıslatmadan önce geldiğini açıklamada belirt. | [c06_wet_chain](experiments/c06_wet_chain.out.json) |
| Taş3 parçalarına Zehir4; bulaştır | 72 parça hedefi, 12 bulaşma, 15 öldürme | Graft yeni parça hedefinde zehir uygular; ölüm ikinci yayılım açar | Çalışıyor; bulaşmayı sadece hasardan ölçme. | [c07_fragment_poison](experiments/c07_fragment_poison.out.json) |
| Işık4 delmesine Buz3 | 129 delme, 11 donma, 1 öldürme | Derinlik hasarı azaltır; cold/isabet ve süre aynı kalır | Kontrol rolü çalışıyor; öldürme ile donmayı ayrı puanla. | [c08_pierce_ice](experiments/c08_pierce_ice.out.json) |
| Meteor3 alanına Buz3 | 76 çevre alan isabeti, 94 cold, 2 donma | Alan yuvası ana hedefe de alt olay verir; cold yalnız çevre isabeti sayısı değildir | Paketle; 2 donmayı 94 donma diye raporlama. | [c09_area_ice](experiments/c09_area_ice.out.json) |
| Volkan4 lav alanına Zehir3 | 135 alan teması, 13 zehir tavanı, 41 öldürme; DPS69,53 | Alan tikleri zehri tazeler/yığar; temel Volkan da güçlüdür | Önce sınıf bazında ölç; saf Volkan kontrolü DPS53,29. [b_volcano](experiments/b_volcano.out.json) | [c10_pool_poison](experiments/c10_pool_poison.out.json) |
| Ateş3 isabetine Golem3 | 9 mini golem, 4 öldürme; DPS21,52 | Mini kendi hasarıyla dövüşür; ömür+cooldown korunur | Çağrı yok sanma; saf Ateş DPS14,87. [b_fire](experiments/b_fire.out.json) | [c11_mini_golem](experiments/c11_mini_golem.out.json) |
| Yanma tikine Volkan3 | 13 mini volkan, 10 öldürme; DPS23,14 | Doğuş kapısı var; donorun diğer açık etkileri de taşınır | Çalışıyor; kazancı sadece mini hasarı sanma. | [c12_mini_volcano](experiments/c12_mini_volcano.out.json) |
| Buz3 donmasına Kovan3 | 5 donma, 3 mini kovan; DPS7,69 | Seyrek eşik + mini cooldown; her donma yeni kovan doğurmaz | Önce Buz erişilebilirliği; mini cooldown'ı kaldırma. | [c13_mini_hive](experiments/c13_mini_hive.out.json) |
| Ateş3 isabetine Meteor3 | 12 mini, 148 alan +104 parça hedefi; DPS70,41 | Ateşin birleşik yükü iki yayıcıyla taşınıyor; mini tek başına açıklamıyor | Donor yayılım gücü ayrı incelensin; mini0 kolu DPS70,19. [f_meteor_no_mini](experiments/f_meteor_no_mini.out.json) | [c14_mini_meteor](experiments/c14_mini_meteor.out.json) |
| Mana5 isabetine Elektrik3; gelir yay | 114 sekme, 905,57 sifon +287,08 işaret manası | Zincir ek hedeflere gerçek hasar ve işaret taşır | Düğüm cap/overkill kuralını koru; sandbox geliri uzun dönem yatırım geri dönüşü değildir. | [c15_mana_chain](experiments/c15_mana_chain.out.json) |
| Golem3 taş derisine Elektrik3 | 0 sekme; DPS16,81, saf Golem ile aynı | Bu savaşta goleme hasar veren düşman yok; savunma olayı yok | Gelecek yeteneği kalsın; bugünkü alternatif yumruk: 96 sekme. [f_defense_alternative](experiments/f_defense_alternative.out.json) | [c16_defense_chain](experiments/c16_defense_chain.out.json) |
| Kovan3 doğuşuna Buz3 | 2 cold, 0 donma; DPS11,21 | Doğuş yuvası yol dışındaki yuvanın 0,3 karosuna bakıyor | P3 ilk saldırıda bir kez teslim: s3 6 donma. [m_birth_s3](experiments/m_birth_s3.out.json) | [c17_birth_ice](experiments/c17_birth_ice.out.json) |
| Golem3 zemin darbesine Kan3 | 79 kanama, 18 tavan, 24 öldürme; DPS30,79 | Yakın dövüş alanı kanamayı doğrudan hedef grubuna verir | Çalışıyor; taşıyıcı alan hedef sayısını izle. | [c18_slam_bleed](experiments/c18_slam_bleed.out.json) |
| Su3 itiş yuvasına Kan3; ilk itişi kanat | 53 itiş; 27'si kanamasız; zorla kanama53,86 | İtiş alt olayı hareketten sonra gelir; sonraki itişler önceki kanamayı kullanır | İlk hareket için water_hit yuvasına taşı; c04. [x_push_post](experiments/x_push_post.out.json) | [c19_push_slot](experiments/c19_push_slot.out.json) |
| Yanma→Elektrik→Elektrik→Buz3 | 546 sekme, 79 derinlik3 donma; DPS46,53 | Derinlik hasarı azaltır; etkinleşme/süre küçülmez; authored nesil izni var | Hasar düşük diye kontrolü bedelsiz sayma; 120 sn stres de çalıştı. [x_stress_deep](experiments/x_stress_deep.out.json) | [c20_deep](experiments/c20_deep.out.json) |
| Zehir3 tavanına Elektrik3 | 3 tavan, 6 sekme, 3 öldürme; DPS15,28 | Tek kule öncelikli hedefi yeterince uzun tutamıyor; eşik yuvası dar | G5 için max5→3 testi umut verici ama ayrı aday. [f_poisoncap3_84](experiments/f_poisoncap3_84.out.json) | [c21_poison_threshold](experiments/c21_poison_threshold.out.json) |
| Işık5 aydınlatmasına Mana5 | 544,10 sifon +437,83 işaret manası; 36 kristal taşı; DPS51,04 | Delme aydınlatma olayını çok hedefe taşır; mark sahibine gelir yazar | Çalışıyor; tam yatırım/yeniden satın alma ekonomisinde ayrıca sınanmalı. | [c22_lit_mana](experiments/c22_lit_mana.out.json) |

Tam tarifler her çıktının `experiment.towers[].recipe` alanında ve girdi JSON'unda saklı. Saf kontroller: [fire](experiments/b_fire.out.json), [ice](experiments/b_ice.out.json), [electric](experiments/b_electric.out.json), [poison](experiments/b_poison.out.json), [water](experiments/b_water.out.json), [stone](experiments/b_stone.out.json), [blood](experiments/b_blood.out.json), [meteor](experiments/b_meteor.out.json), [volcano](experiments/b_volcano.out.json), [golem](experiments/b_golem.out.json), [hive](experiments/b_hive.out.json), [mana](experiments/b_mana.out.json), [Işık4](experiments/b_light4.out.json), [Işık5](experiments/b_light5.out.json).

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
