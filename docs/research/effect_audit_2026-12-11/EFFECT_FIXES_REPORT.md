# RuneCraft eser ve İnanç ağacı etki denetimi

## Kabul

- Godot ve Python son tam paketleri çalışıyor. [Godot](repo/tests/artifacts/bg/effect_godot_clean.log) · [Python](repo/tests/artifacts/bg/effect_python_clean.log)
- Gen 1 ve 2: 24 tohum × 2 gen × 2 harita türü × 2 istek. repo_base ile 192 var_to_str çıktısının uzunluğu ve SHA-256 özeti eşleşti. [Kanıt](repo/tests/artifacts/accept-map-legacy.log)
- Sandbox: 52,0 sn, 71 doğum, 60 ölüm, 0 kaçış ve 1.608 gerçek hasar (30,92 DPS). [Sonuç](repo/tests/artifacts/sandbox-smoke.json)
- Başsız içe aktarma ve depo düzeni geçti. Çalışma kopyasında eksik olan, ana projedeki onaylı model ve test girdileri yerel kabul için kopyalandı. Yama görev değişikliklerini içerir. Erken bir Python komutu taban kopyasına geçici test çıktısı yazdı. Bu çıktılar çalışma kopyasına taşındı ve taban kaynakları korundu. [İçe aktarma](repo/tests/artifacts/accept-import.log) · [Düzen](repo/tests/artifacts/accept-layout.log)
- COMMON.md nedeniyle GPU ve gamescope kabulü Claude'un ana makine adımı.

## Uygulanan kararlar

- Zincir ve gövde sekmeleri ortak ek hedefi ve elektrik düşüşünü kullanır. Delme hedef sayısı gövdeyle rün arasında ortaktır.
- Dalga ölçüleri, meteor hedefi ve uyarı halkası ile zemin ve rota alanlarının yarıçapı aynı değiştiricileri kullanır.
- Kül Toprağı, İnanç ağacından açılan dört bitişik yol karosudur. Üzerindeki ve komşu hücrelerdeki alanlar ×1,5 sürer. Var olan volkanik kül ve kor dekoru kullanıldı.
- Yanma, Zehir, Kanama, Donma ve Sersemletme süreleri hesaplanırken durum bonusu uygulanır. Yığın eşiği ve Yük zaman aşımı eski kuralı izler.
- Her iki dilde eser sayıları katalog parametrelerinden, İnanç düğümü değerleri derece verisinden gelir. Satın alınan mühür, olay sona erse bile gösterildiği biçimde uygulanır.

## Karar 3 ölçümü

Aynı hedefe 10 taban hasarıyla doğrudan isabet, Yanma tiki ve Yük patlaması ayrı ayrı uygulandı. Yükselti ve su konumu kule hücresine, Kızgın Toprak alanı düşman konumuna uygulandı. Sonuçlar HP farkıdır.

| Etki | Doğrudan önce → sonra | Yanma tiki önce → sonra | Yük patlaması önce → sonra |
|---|---:|---:|---:|
| Kontrol | 10 → 10 | 10 → 10 | 10 → 10 |
| Çıplak Hedef | 12,5 → 12,5 | 10 → 12,5 | 10 → 12,5 |
| Kızgın Toprak | 12 → 12 | 10 → 12 | 10 → 12 |
| Yüksek Kule | 12 → 12 | 10 → 12 | 10 → 12 |
| Rıhtım Ustası | 11 → 11 | 10 → 11 | 10 → 11 |
| Av İşareti | 11,5 → 11,5 | 11,5 → 11,5 | 11,5 → 11,5 |

[Godot önce](repo/tests/artifacts/accept-decision3-base.log) · [Godot sonra](repo/tests/artifacts/accept-decision3-current.log). Her iki çalıştırmada aynı Dummy Renderer kapanış tanıları görüldü.

tools/balance_calc ile 48 düşmanlı referans senaryosunda Çıplak Hedef takılıyken Ateş G3 68,675 → 71,942 DPS (+%4,76), Elektrik G4 91,171 → 96,347 DPS (+%5,68). Esersiz değerler sırasıyla 57,554 ve 77,078 DPS. Savaş taban sayıları korundu. [Önce](repo/tests/artifacts/decision3-balance-base.json) · [Sonra](repo/tests/artifacts/decision3-balance-current.json)

Yerel ve Python farkı: kale ve gövde yerleşimi, Kül Toprağı, su üstü ve yükselti Godot'a özgü. Python tek boyutlu rota üyeliğini kullanır. Kayıt sürümü aynı. Yeni isteğe bağlı derece alanları geçici kule yükseltmesinin asıl eşya derecesini taşır. Eski kayıt dereceleri korunur. Kül Toprağı gen 3 eşiğine bağlıdır. Kristal Kalbi yedek hücresini, bekleyen mühür seçiminin görüntülenen kaydı ise mühür verisini taşır.

## A. Etki izleri

| Öğe | Durum | Kod / denetim | Kontrol / gerekçe |
|---|---|---|---|
| V3S_FLAME_CHAIN | Gerçek hata değil | [effects_01.md](effects_01.md#L26) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3S_WET_GROUND | Düzeltildi (taban / Claude) | [effects_01.md](effects_01.md#L33) | harita sonrası alan |
| V3S_EARLY_MASTER | Düzeltildi | [scripts/tower.gd:307](repo/scripts/tower.gd#L307) | effect_fixes: asıl dereceler envantere döner |
| V3S_THREE_OATH | Gerçek hata değil | [effects_01.md](effects_01.md#L47) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3S_CROWD | Gerçek hata değil | [effects_01.md](effects_01.md#L54) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3S_ICE_HEART | Düzeltildi | [scripts/combat_statuses.gd:125](repo/scripts/combat_statuses.gd#L125) | effect_fixes: Soğuk süresi |
| V3S_POISON_MASTER | Gerçek hata değil | [effects_01.md](effects_01.md#L68) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3S_STORM_SEED | Gerçek hata değil | [effects_01.md](effects_01.md#L75) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3S_METEOR_CALLER | Düzeltildi (taban / Claude) | [effects_01.md](effects_01.md#L82) | harita sonrası rün |
| V3S_BLOOD_OATH | Gerçek hata değil | [effects_01.md](effects_01.md#L89) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3S_TRADER | Gerçek hata değil | [effects_01.md](effects_01.md#L96) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3S_CRYSTAL_HEART | Düzeltildi | [scripts/world/world_gen.gd:23](repo/scripts/world/world_gen.gd#L23) | effect_fixes: yer ayıran yedek kristal, tekrar uygulama ve eski kayıt bayrağı |
| V3S_HEIGHTS | Düzeltildi (taban / Claude) | [effects_01.md](effects_01.md#L110) | önizleme menzili. Düz yedek yükselti görünümü incelemeye açık |
| V3S_SUPPORT_RING | Gerçek hata değil | [effects_01.md](effects_01.md#L117) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3S_ASH_RITE | Gerçek hata değil | [effects_01.md](effects_01.md#L124) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3S_DEEP_ROOT | Gerçek hata değil | [effects_01.md](effects_01.md#L131) | Denetim çağrı yolu ve etkiyi doğruladı |
| L01 | Düzeltildi | [scripts/artifact_effects.gd:108](repo/scripts/artifact_effects.gd#L108) | effect_fixes: üç Zehir yığını üç Soğuk yığını |
| L02 | Gerçek hata değil | [effects_01.md](effects_01.md#L145) | Denetim çağrı yolu ve etkiyi doğruladı |
| L03 | Düzeltildi | [scripts/minis.gd:54](repo/scripts/minis.gd#L54) | effect_fixes, artifact_combat: grup kotası, böcek yavrusu ölçeği |
| L04 | Düzeltildi | [scripts/artifact_effects.gd:66](repo/scripts/artifact_effects.gd#L66) | effect_fixes: ekstra Kanama yoğunluğu |
| L05 | Düzeltildi | [scripts/artifact_effects.gd:268](repo/scripts/artifact_effects.gd#L268) | effect_fixes: yarıçap ve kalan süre |
| E02 | Düzeltildi | [scripts/artifact_effects.gd:140](repo/scripts/artifact_effects.gd#L140) | effect_fixes: yerli ve bütçesi bitmiş işlem |
| E05 | Düzeltildi | [scripts/artifact_effects.gd:125](repo/scripts/artifact_effects.gd#L125) | effect_fixes: iki saldırı saati |
| R02 | Metin düzeltildi | [effects_02.md](effects_02.md#L45) | etkin değer |
| R04 | Metin düzeltildi | [effects_02.md](effects_02.md#L52) | etkin değer |
| R07 | Metin düzeltildi | [effects_02.md](effects_02.md#L59) | etkin değer |
| N25 | Gerçek hata değil | [effects_02.md](effects_02.md#L66) | Denetim çağrı yolu ve etkiyi doğruladı |
| XUE10 | Gerçek hata değil | [effects_02.md](effects_02.md#L73) | Denetim çağrı yolu ve etkiyi doğruladı |
| XUF10 | Gerçek hata değil | [effects_02.md](effects_02.md#L80) | Denetim çağrı yolu ve etkiyi doğruladı |
| XUP10 | Gerçek hata değil | [effects_02.md](effects_02.md#L87) | Denetim çağrı yolu ve etkiyi doğruladı |
| XUT04 | Düzeltildi | [scripts/meta/spec_towers.gd:128](repo/scripts/meta/spec_towers.gd#L128) | menzil değişiminde yol aralığı yeniden hesaplanır |
| XUT15 | Düzeltildi | [scripts/support/support_runtime.gd:101](repo/scripts/support/support_runtime.gd#L101) | destek gücü konumsal bonusları alır |
| XUT20 | Düzeltildi | [scripts/combat_fields.gd:163](repo/scripts/combat_fields.gd#L163) | effect_fixes: alan ortak oluşturma yolu |
| XUT23 | Düzeltildi | [scripts/support/support_runtime.gd:101](repo/scripts/support/support_runtime.gd#L101) | destek gücü konumsal bonusları alır |
| V3_FAST_TICK | Gerçek hata değil | [effects_02.md](effects_02.md#L122) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_DEEP_WOUND | Gerçek hata değil | [effects_02.md](effects_02.md#L129) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_POISON_TRAIL | Gerçek hata değil | [effects_02.md](effects_02.md#L136) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_BLOOD_MOON | Düzeltildi | [scripts/combat_statuses.gd:498](repo/scripts/combat_statuses.gd#L498) | effect_fixes: yırtılma 20 → 25 |
| V3_WIDE_RINGS | Düzeltildi | [scripts/combat.gd:340](repo/scripts/combat.gd#L340) | effect_fixes: alan, yol ve dalga ölçüleri |
| V3_GROWING_FIELD | Düzeltildi | [scripts/combat_fields.gd:294](repo/scripts/combat_fields.gd#L294) | effect_fixes: yol alanı 1,40 → 1,61 karo |
| V3_HOT_GROUND | Düzeltildi | [scripts/v3_artifacts.gd:107](repo/scripts/v3_artifacts.gd#L107) | effect_fixes ve Karar 3 önce/sonra |
| V3_BRITTLE_ICE | Gerçek hata değil | [effects_03.md](effects_03.md#L35) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_BLIND_AIM | Gerçek hata değil | [effects_03.md](effects_03.md#L42) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_GROUNDING | Gerçek hata değil | [effects_03.md](effects_03.md#L49) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_FLOOD_BED | Gerçek hata değil | [effects_03.md](effects_03.md#L56) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_STEAM | Gerçek hata değil | [effects_03.md](effects_03.md#L63) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_STORM_CLOUD | Gerçek hata değil | [effects_03.md](effects_03.md#L70) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_BOUNCE_MASTER | Düzeltildi | [scripts/bodies.gd:285](repo/scripts/bodies.gd#L285) | v3_stats: sekme aileleri, adet ve güç aktarımı |
| V3_PIERCING_LIGHT | Düzeltildi | [scripts/combat_geometry.gd:219](repo/scripts/combat_geometry.gd#L219) | v3_stats: delme; tek katkı |
| V3_ECHO_ARC | Gerçek hata değil | [effects_03.md](effects_03.md#L91) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_STAR_RAIN | Bildirildi | [effects_03.md](effects_03.md#L98) | graft meteor bağımsız atış saati taşımaz |
| V3_BOILING_LAVA | Gerçek hata değil | [effects_03.md](effects_03.md#L105) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_STONE_GIANT | Gerçek hata değil | [effects_03.md](effects_03.md#L112) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_QUEEN_BEE | Gerçek hata değil | [effects_03.md](effects_03.md#L119) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_ROCK_BREAKER | Gerçek hata değil | [effects_03.md](effects_03.md#L126) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_BARE_TARGET | Düzeltildi | [scripts/combat.gd:987](repo/scripts/combat.gd#L987) | effect_fixes, balance_calc ve Karar 3 ölçümü |
| V3_HEAVY_HAMMER | Düzeltildi | [scripts/bodies.gd:366](repo/scripts/bodies.gd#L366) | kuşatma vuruşunda fırlatma anındaki sayaç |
| V3_HIGH_TOWER | Düzeltildi | [scripts/v3_artifacts.gd:117](repo/scripts/v3_artifacts.gd#L117) | Karar 3 önce/sonra |
| V3_DOCK_MASTER | Düzeltildi | [scripts/v3_artifacts.gd:117](repo/scripts/v3_artifacts.gd#L117) | Karar 3 önce/sonra |
| V3_MASTER_GRAFTER | Gerçek hata değil | [effects_03.md](effects_03.md#L161) | Denetim çağrı yolu ve etkiyi doğruladı |
| V3_SPOILS | Gerçek hata değil | [effects_04.md](effects_04.md#L27) | Denetim çağrı yolu ve etkiyi doğruladı |
| ROOT | Bildirildi | [effects_04.md](effects_04.md#L34) | başlangıç kökü, alım harcamaz |
| CRAFT_L1 | Gerçek hata değil | [effects_04.md](effects_04.md#L41) | Denetim çağrı yolu ve etkiyi doğruladı |
| CRAFT_L2 | Gerçek hata değil | [effects_04.md](effects_04.md#L48) | Denetim çağrı yolu ve etkiyi doğruladı |
| CRAFT_L3 | Gerçek hata değil | [effects_04.md](effects_04.md#L55) | Denetim çağrı yolu ve etkiyi doğruladı |
| CRAFT_L4 | Gerçek hata değil | [effects_04.md](effects_04.md#L62) | Denetim çağrı yolu ve etkiyi doğruladı |
| CRAFT_R1 | Gerçek hata değil | [effects_04.md](effects_04.md#L69) | Denetim çağrı yolu ve etkiyi doğruladı |
| CRAFT_R2 | Gerçek hata değil | [effects_04.md](effects_04.md#L76) | Denetim çağrı yolu ve etkiyi doğruladı |
| CRAFT_R3 | Düzeltildi (taban / Claude) | [effects_04.md](effects_04.md#L83) | kilit tavanı |
| CRAFT_R4 | Gerçek hata değil | [effects_04.md](effects_04.md#L90) | Denetim çağrı yolu ve etkiyi doğruladı |
| FIRE_ROOT | Bildirildi | [effects_04.md](effects_04.md#L97) | başlangıç kökü |
| FIRE_K1 | Gerçek hata değil | [effects_04.md](effects_04.md#L104) | Denetim çağrı yolu ve etkiyi doğruladı |
| FIRE_K2 | Gerçek hata değil | [effects_04.md](effects_04.md#L111) | Denetim çağrı yolu ve etkiyi doğruladı |
| FIRE_K3 | Gerçek hata değil | [effects_04.md](effects_04.md#L118) | Denetim çağrı yolu ve etkiyi doğruladı |
| FIRE_N1 | Düzeltildi (taban / Claude) | [effects_04.md](effects_04.md#L125) | sıçrama VFX. Metin yığın tavanını hesaba katar |
| FIRE_KEY | Gerçek hata değil | [effects_04.md](effects_04.md#L132) | Denetim çağrı yolu ve etkiyi doğruladı |
| ICE_ROOT | Bildirildi | [effects_04.md](effects_04.md#L139) | başlangıç kökü |
| ICE_K1 | Gerçek hata değil | [effects_04.md](effects_04.md#L146) | Denetim çağrı yolu ve etkiyi doğruladı |
| ICE_K2 | Gerçek hata değil | [effects_04.md](effects_04.md#L153) | Denetim çağrı yolu ve etkiyi doğruladı |
| ICE_K3 | Gerçek hata değil | [effects_04.md](effects_04.md#L160) | Denetim çağrı yolu ve etkiyi doğruladı |
| ICE_N1 | Düzeltildi (taban / Claude) | [effects_05.md](effects_05.md#L28) | tek parçalanma |
| ICE_KEY | Bildirildi | [effects_05.md](effects_05.md#L35) | tasarım tabanı 2 korunur. Metin üst sınırı belirtir |
| WATER_ROOT | Gerçek hata değil | [effects_05.md](effects_05.md#L42) | Denetim çağrı yolu ve etkiyi doğruladı |
| WATER_K1 | Gerçek hata değil | [effects_05.md](effects_05.md#L49) | Denetim çağrı yolu ve etkiyi doğruladı |
| WATER_K2 | Gerçek hata değil | [effects_05.md](effects_05.md#L56) | Denetim çağrı yolu ve etkiyi doğruladı |
| WATER_K3 | Gerçek hata değil | [effects_05.md](effects_05.md#L63) | Denetim çağrı yolu ve etkiyi doğruladı |
| WATER_N1 | Gerçek hata değil | [effects_05.md](effects_05.md#L70) | Denetim çağrı yolu ve etkiyi doğruladı |
| WATER_KEY | Gerçek hata değil | [effects_05.md](effects_05.md#L77) | Denetim çağrı yolu ve etkiyi doğruladı |
| ELECTRIC_ROOT | Gerçek hata değil | [effects_05.md](effects_05.md#L84) | Denetim çağrı yolu ve etkiyi doğruladı |
| ELECTRIC_K1 | Gerçek hata değil | [effects_05.md](effects_05.md#L91) | Denetim çağrı yolu ve etkiyi doğruladı |
| ELECTRIC_K2 | Gerçek hata değil | [effects_05.md](effects_05.md#L98) | Denetim çağrı yolu ve etkiyi doğruladı |
| ELECTRIC_K3 | Düzeltildi | [scripts/bodies.gd:285](repo/scripts/bodies.gd#L285) | v3_stats: sekme aileleri, adet ve güç aktarımı |
| ELECTRIC_N1 | Gerçek hata değil | [effects_05.md](effects_05.md#L112) | Denetim çağrı yolu ve etkiyi doğruladı |
| ELECTRIC_KEY | Düzeltildi | [scripts/bodies.gd:285](repo/scripts/bodies.gd#L285) | v3_stats: sekme aileleri, adet ve güç aktarımı |
| AXIS_TICK_E1 | Gerçek hata değil | [effects_05.md](effects_05.md#L126) | Denetim çağrı yolu ve etkiyi doğruladı |
| AXIS_TICK_E2 | Gerçek hata değil | [effects_05.md](effects_05.md#L133) | Denetim çağrı yolu ve etkiyi doğruladı |
| AXIS_AREA_E1 | Düzeltildi | [scripts/combat_fields.gd:154](repo/scripts/combat_fields.gd#L154) | effect_fixes: yarıçap, dalga, görsel taban |
| AXIS_AREA_E2 | Düzeltildi | [scripts/combat_routes.gd:348](repo/scripts/combat_routes.gd#L348) | effect_fixes: yol alanı süresi |
| AXIS_CONTROL_E1 | Düzeltildi | [scripts/combat.gd:325](repo/scripts/combat.gd#L325) | effect_fixes: DoT, donma ve sersemletme |
| AXIS_CONTROL_E2 | Gerçek hata değil | [effects_05.md](effects_05.md#L161) | Denetim çağrı yolu ve etkiyi doğruladı |
| AXIS_CONDUCT_E1 | Gerçek hata değil | [effects_06.md](effects_06.md#L28) | Denetim çağrı yolu ve etkiyi doğruladı |
| AXIS_CONDUCT_E2 | Gerçek hata değil | [effects_06.md](effects_06.md#L35) | Denetim çağrı yolu ve etkiyi doğruladı |
| AXIS_CHAIN_E1 | Gerçek hata değil | [effects_06.md](effects_06.md#L42) | Denetim çağrı yolu ve etkiyi doğruladı |
| AXIS_CHAIN_E2 | Düzeltildi | [scripts/combat_geometry.gd:219](repo/scripts/combat_geometry.gd#L219) | v3_stats: delme; tek katkı |
| BLOOD_M | Gerçek hata değil | [effects_06.md](effects_06.md#L56) | Denetim çağrı yolu ve etkiyi doğruladı |
| BLOOD_K1 | Gerçek hata değil | [effects_06.md](effects_06.md#L63) | Denetim çağrı yolu ve etkiyi doğruladı |
| BLOOD_K2 | Gerçek hata değil | [effects_06.md](effects_06.md#L70) | Denetim çağrı yolu ve etkiyi doğruladı |
| BLOOD_N1 | Gerçek hata değil | [effects_06.md](effects_06.md#L77) | Denetim çağrı yolu ve etkiyi doğruladı |
| BLOOD_KEY | Gerçek hata değil | [effects_06.md](effects_06.md#L84) | Denetim çağrı yolu ve etkiyi doğruladı |
| POISON_M | Gerçek hata değil | [effects_06.md](effects_06.md#L91) | Denetim çağrı yolu ve etkiyi doğruladı |
| POISON_K1 | Gerçek hata değil | [effects_06.md](effects_06.md#L98) | Denetim çağrı yolu ve etkiyi doğruladı |
| POISON_K2 | Gerçek hata değil | [effects_06.md](effects_06.md#L105) | Denetim çağrı yolu ve etkiyi doğruladı |
| POISON_N1 | Düzeltildi (taban / Claude) | [effects_06.md](effects_06.md#L112) | yayılma ve tik kesintisi |
| POISON_KEY | Düzeltildi | [scripts/enemy.gd:722](repo/scripts/enemy.gd#L722) | yerli zırh aşındırmasına ek katkı |
| VOLCANO_M | Gerçek hata değil | [effects_06.md](effects_06.md#L126) | Denetim çağrı yolu ve etkiyi doğruladı |
| VOLCANO_K1 | Gerçek hata değil | [effects_06.md](effects_06.md#L133) | Denetim çağrı yolu ve etkiyi doğruladı |
| VOLCANO_K2 | Düzeltildi | [scripts/combat_fields.gd:150](repo/scripts/combat_fields.gd#L150) | alan iç işlemlerinde rün kimliği |
| VOLCANO_N1 | Gerçek hata değil | [effects_06.md](effects_06.md#L147) | Denetim çağrı yolu ve etkiyi doğruladı |
| VOLCANO_KEY | Düzeltildi | [scripts/minis.gd:216](repo/scripts/minis.gd#L216) | graft yanardağı ömrü ve periyodu |
| METEOR_M | Gerçek hata değil | [effects_06.md](effects_06.md#L161) | Denetim çağrı yolu ve etkiyi doğruladı |
| METEOR_K1 | Gerçek hata değil | [effects_07.md](effects_07.md#L32) | Denetim çağrı yolu ve etkiyi doğruladı |
| METEOR_K2 | Düzeltildi | [scripts/combat_propagators.gd:480](repo/scripts/combat_propagators.gd#L480) | effect_fixes ve meteor_graft |
| METEOR_N1 | Düzeltildi | [scripts/v3_artifacts.gd:689](repo/scripts/v3_artifacts.gd#L689) | graft ve Lejyon sonrası halka |
| METEOR_KEY | Düzeltildi | [scripts/v3_artifacts.gd:667](repo/scripts/v3_artifacts.gd#L667) | yerli, graft ve Lejyon yoğunluk hedefi |
| GOLEM_M | Gerçek hata değil | [effects_07.md](effects_07.md#L90) | Denetim çağrı yolu ve etkiyi doğruladı |
| GOLEM_K1 | Gerçek hata değil | [effects_07.md](effects_07.md#L105) | Denetim çağrı yolu ve etkiyi doğruladı |
| GOLEM_K2 | Gerçek hata değil | [effects_07.md](effects_07.md#L116) | Denetim çağrı yolu ve etkiyi doğruladı |
| GOLEM_N1 | Düzeltildi | [scripts/tower.gd:962](repo/scripts/tower.gd#L962) | v3_stats: duran darbe sayılmaz, yürüyüş sayılır |
| GOLEM_KEY | Gerçek hata değil | [effects_07.md](effects_07.md#L141) | Denetim çağrı yolu ve etkiyi doğruladı |
| STONE_M | Gerçek hata değil | [effects_07.md](effects_07.md#L153) | Denetim çağrı yolu ve etkiyi doğruladı |
| STONE_K1 | Gerçek hata değil | [effects_07.md](effects_07.md#L163) | Denetim çağrı yolu ve etkiyi doğruladı |
| STONE_K2 | Gerçek hata değil | [effects_07.md](effects_07.md#L178) | Denetim çağrı yolu ve etkiyi doğruladı |
| STONE_N1 | Gerçek hata değil | [effects_07.md](effects_07.md#L190) | Denetim çağrı yolu ve etkiyi doğruladı |
| STONE_KEY | Düzeltildi (taban / Claude) | [effects_07.md](effects_07.md#L203) | gövde saldırı aralığı |
| HIVE_M | Gerçek hata değil | [effects_07.md](effects_07.md#L222) | Denetim çağrı yolu ve etkiyi doğruladı |
| HIVE_K1 | Gerçek hata değil | [effects_07.md](effects_07.md#L232) | Denetim çağrı yolu ve etkiyi doğruladı |
| HIVE_K2 | Gerçek hata değil | [effects_07.md](effects_07.md#L243) | Denetim çağrı yolu ve etkiyi doğruladı |
| HIVE_N1 | Gerçek hata değil | [effects_07.md](effects_07.md#L254) | Denetim çağrı yolu ve etkiyi doğruladı |
| HIVE_KEY | Düzeltildi | [scripts/minis.gd:389](repo/scripts/minis.gd#L389) | dev kovan yavru çıkarmaz |
| WIND_M | Gerçek hata değil | [effects_07.md](effects_07.md#L282) | Denetim çağrı yolu ve etkiyi doğruladı |
| WIND_K1 | Gerçek hata değil | [effects_08.md](effects_08.md#L24) | Çekiş VFX'i gerçek düşman hareketini gösterir |
| WIND_K2 | Gerçek hata değil | [effects_08.md](effects_08.md#L31) | Denetim çağrı yolu ve etkiyi doğruladı |
| WIND_N1 | Gerçek hata değil | [effects_08.md](effects_08.md#L38) | Denetim çağrı yolu ve etkiyi doğruladı |
| WIND_KEY | Gerçek hata değil | [effects_08.md](effects_08.md#L45) | Denetim çağrı yolu ve etkiyi doğruladı |
| MANA_M | Metin düzeltildi | [effects_08.md](effects_08.md#L52) | satış havuzuna katılır |
| MANA_K1 | Metin düzeltildi | [effects_08.md](effects_08.md#L59) | rün dönüşümü mana geliri |
| MANA_K2 | Gerçek hata değil | [effects_08.md](effects_08.md#L66) | Denetim çağrı yolu ve etkiyi doğruladı |
| MANA_N1 | Gerçek hata değil | [effects_08.md](effects_08.md#L73) | Denetim çağrı yolu ve etkiyi doğruladı |
| MANA_KEY | Metin düzeltildi | [effects_08.md](effects_08.md#L80) | yalnız yeterli mana varsa ×2 |
| LIGHT_M | Metin düzeltildi | [effects_08.md](effects_08.md#L87) | satış havuzuna katılır |
| LIGHT_K1 | Gerçek hata değil | [effects_08.md](effects_08.md#L94) | Denetim çağrı yolu ve etkiyi doğruladı |
| LIGHT_K2 | Gerçek hata değil | [effects_08.md](effects_08.md#L101) | Denetim çağrı yolu ve etkiyi doğruladı |
| LIGHT_N1 | Gerçek hata değil | [effects_08.md](effects_08.md#L108) | Denetim çağrı yolu ve etkiyi doğruladı |
| LIGHT_KEY | Bildirildi | [effects_08.md](effects_08.md#L115) | G3 Delme yeteneği ve menzil sınırı korunur |
| MERCHANT_ROOT | Bildirildi | [effects_08.md](effects_08.md#L122) | varsayılan Kule Tüccarı tasarım kuralı |
| MERCH_K1 | Gerçek hata değil | [effects_08.md](effects_08.md#L129) | Denetim çağrı yolu ve etkiyi doğruladı |
| MERCH_M1 | Düzeltildi (taban / Claude) | [effects_08.md](effects_08.md#L136) | effect_fixes: ziyaretçi kilidi |
| MERCH_K2 | Gerçek hata değil | [effects_08.md](effects_08.md#L143) | Denetim çağrı yolu ve etkiyi doğruladı |
| MERCH_M2 | Düzeltildi (taban / Claude) | [effects_08.md](effects_08.md#L150) | effect_fixes: ziyaretçi kilidi |
| MERCH_K3 | Düzeltildi (taban / Claude) | [effects_08.md](effects_08.md#L157) | sandık havuzu |
| MERCH_K4 | Gerçek hata değil | [effects_09.md](effects_09.md#L26) | Denetim çağrı yolu ve etkiyi doğruladı |
| MERCH_M3 | Düzeltildi (taban / Claude) | [effects_09.md](effects_09.md#L33) | effect_fixes: ziyaretçi kilidi |
| MERCH_N1 | Gerçek hata değil | [effects_09.md](effects_09.md#L40) | Denetim çağrı yolu ve etkiyi doğruladı |
| MERCH_K5 | Düzeltildi | [scripts/bazaar_v3.gd:908](repo/scripts/bazaar_v3.gd#L908) | effect_fixes: dövizde indirim, ründe mevcut bağlantı |
| MERCH_K6 | Gerçek hata değil | [effects_09.md](effects_09.md#L54) | Denetim çağrı yolu ve etkiyi doğruladı |
| TOWER_ROOT | Gerçek hata değil | [effects_09.md](effects_09.md#L61) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_MARK_K1 | Gerçek hata değil | [effects_09.md](effects_09.md#L68) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_MARK_M1 | Gerçek hata değil | [effects_09.md](effects_09.md#L75) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_MARK_K2 | Gerçek hata değil | [effects_09.md](effects_09.md#L82) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_MARK_N1 | Düzeltildi (taban / Claude) | [effects_09.md](effects_09.md#L89) | av işareti yalnız ilk uygulamada VFX verir |
| TW_MARK_M2 | Düzeltildi (taban / Claude) | [effects_09.md](effects_09.md#L96) | nadirlik erişimi |
| TW_MULTI_K1 | Düzeltildi (taban / Claude) | [effects_09.md](effects_09.md#L103) | gövde periyodu |
| TW_MULTI_M1 | Gerçek hata değil | [effects_09.md](effects_09.md#L110) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_MULTI_M2 | Gerçek hata değil | [effects_09.md](effects_09.md#L117) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_MULTI_K2 | Düzeltildi (taban / Claude) | [effects_09.md](effects_09.md#L124) | gövde periyodu |
| TW_MULTI_M3 | Gerçek hata değil | [effects_09.md](effects_09.md#L131) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_MULTI_N1 | Gerçek hata değil | [effects_09.md](effects_09.md#L138) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SIEGE_K1 | Gerçek hata değil | [effects_09.md](effects_09.md#L145) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SIEGE_M1 | Gerçek hata değil | [effects_09.md](effects_09.md#L152) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SIEGE_M2 | Gerçek hata değil | [effects_09.md](effects_09.md#L159) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SIEGE_K2 | Gerçek hata değil | [effects_10.md](effects_10.md#L28) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SIEGE_M3 | Bildirildi | [effects_10.md](effects_10.md#L35) | Kale tezgâhı Sıradan kalır. Gövde havuzu açıklaması düzeltildi |
| TW_SIEGE_N1 | Düzeltildi | [scripts/v3_artifacts.gd:748](repo/scripts/v3_artifacts.gd#L748) | v3_stats: kuşatma isabeti |
| TW_SPEC_K1 | Düzeltildi (taban / Claude) | [effects_10.md](effects_10.md#L49) | önizleme menzili |
| TW_SPEC_M1 | Gerçek hata değil | [effects_10.md](effects_10.md#L56) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SPEC_M2 | Gerçek hata değil | [effects_10.md](effects_10.md#L63) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SPEC_K2 | Gerçek hata değil | [effects_10.md](effects_10.md#L70) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SPEC_M3 | Bildirildi | [effects_10.md](effects_10.md#L77) | Kale tezgâhı Sıradan kalır. Gövde havuzu açıklaması düzeltildi |
| TW_SPEC_M4 | Bildirildi | [effects_10.md](effects_10.md#L84) | Kale tezgâhı Sıradan kalır. Gövde havuzu açıklaması düzeltildi |
| TW_SUP_M1 | Düzeltildi (taban) | [effects_10.md](effects_10.md#L91) | Açık destekçi filtresi zaten uygulandı |
| TW_SUP_K1 | Gerçek hata değil | [effects_10.md](effects_10.md#L98) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SUP_M2 | Bildirildi | [effects_10.md](effects_10.md#L105) | Kale tezgâhı Sıradan kalır. Gövde havuzu açıklaması düzeltildi |
| TW_SUP_K2 | Gerçek hata değil | [effects_10.md](effects_10.md#L112) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SUP_M3 | Bildirildi | [effects_10.md](effects_10.md#L119) | Kale tezgâhı Sıradan kalır. Gövde havuzu açıklaması düzeltildi |
| TW_SUP_N1 | Gerçek hata değil | [effects_10.md](effects_10.md#L126) | Denetim çağrı yolu ve etkiyi doğruladı |
| TW_SUP_M4 | Bildirildi | [effects_10.md](effects_10.md#L133) | Kale tezgâhı Sıradan kalır. Gövde havuzu açıklaması düzeltildi |
| TW_SUP_M5 | Düzeltildi (taban / Claude) | [effects_10.md](effects_10.md#L140) | nadirlik erişimi |
| EVENT_ROOT | Gerçek hata değil | [effects_10.md](effects_10.md#L147) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_K1 | Gerçek hata değil | [effects_10.md](effects_10.md#L154) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_K2 | Gerçek hata değil | [effects_10.md](effects_10.md#L161) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_M1 | Gerçek hata değil | [effects_11.md](effects_11.md#L19) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_K3 | Gerçek hata değil | [effects_11.md](effects_11.md#L26) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_M2 | Gerçek hata değil | [effects_11.md](effects_11.md#L33) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_K4 | Gerçek hata değil | [effects_11.md](effects_11.md#L40) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_M3 | Gerçek hata değil | [effects_11.md](effects_11.md#L47) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_K5 | Gerçek hata değil | [effects_11.md](effects_11.md#L54) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_M4 | Gerçek hata değil | [effects_11.md](effects_11.md#L61) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_N1 | Düzeltildi | [ui/relic_reward.gd:307](repo/ui/relic_reward.gd#L307) | seçimde dördüncü kartın tuşu |
| EV_M5 | Düzeltildi | [scripts/world/strip_gen.gd:1470](repo/scripts/world/strip_gen.gd#L1470) | effect_fixes: dört yol karosu, dekor ve ×1,5 |
| EV_K6 | Gerçek hata değil | [effects_11.md](effects_11.md#L82) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_K7 | Gerçek hata değil | [effects_11.md](effects_11.md#L89) | Denetim çağrı yolu ve etkiyi doğruladı |
| EV_N2 | Düzeltildi (taban / Claude) | [effects_11.md](effects_11.md#L96) | önizleme menzili |
| MERCH_M4 | Düzeltildi (taban / Claude) | [effects_11.md](effects_11.md#L103) | effect_fixes: ziyaretçi kilidi |
| MERCH_M5 | Düzeltildi (taban / Claude) | [effects_11.md](effects_11.md#L110) | effect_fixes: ziyaretçi kilidi |
| MERCH_M6 | Düzeltildi (taban / Claude) | [effects_11.md](effects_11.md#L117) | effect_fixes: ziyaretçi kilidi |

## Üçüncü tur

| Öğe | Durum | Kod | Kontrol / gerekçe |
|---|---|---|---|
| Kod 1 F-01 | Düzeltildi | ui/meta_menu.gd, scripts/run_v3.gd | effect_fixes: biçimsiz run ve modifiers değerleri |
| Kod 1 F-02 | Düzeltildi | scripts/combat_propagators.gd, scripts/combat_geometry.gd, scripts/combat_routes.gd | effect_fixes: destek koşulu iniş hedefinden okunur |
| Kod 2 F-01 | Düzeltildi | scripts/game.gd, scripts/structures.gd | effect_fixes: süresi dolan ek mühür seçimi korunur |
| R3-01 | Gerçek hata değil | scripts/structures.gd:760, :779, :1238 | Ara derinlik laneti çantaya koyar. Çıkış veya son kat tek kez işler |
| R3-02 | Düzeltildi | scripts/structures.gd:147 | effect_fixes: dispose bağlantıyı kaldırır |
| R3-03 / Kod 4 F01 | Düzeltildi | scripts/combat_statuses.gd:106, scripts/combat.gd:1245 | effect_fixes: destekli Mana İşareti kristal kazandırır |
| R3-04 | Düzeltildi | scripts/combat.gd:1538 | effect_fixes: hareket Kanamayı 0,5 sn uzatır |
| R-01 | Düzeltildi (Claude) | scripts/bazaar_v3.gd, _migrate_v3 | Eski kayıt tüccar erişimini korur |
| R-05 | Düzeltildi | scripts/minis.gd, _strike | effect_fixes: dev kovan öldürünce yavru üretmez |
| R-06, R-07 | Düzeltildi | scripts/game.gd, body_range | effect_fixes: destek menzili ve takılı rün filtresi |
| R-09 | Düzeltildi | scripts/combat_fields.gd, scripts/vfx.gd | effect_fixes: taban yarıçapı; açılış ve rota ölçeğini kullanan VFX kodu |
| R-10 | Düzeltildi (Claude) | scripts/combat.gd, deal | Aktif işarete her kritik isabette yeni VFX eklenmez |

P2 ve Claude R-02/03/04/08/11 maddeleri bu görevde istenen P0/P1 ve seçili düzeltmelerin dışında. Boş hücredeki önizleme sonradan takılacak rünü gösteremez. Gövde değişiminde aynı kulenin takılı rünü hesaba katılır. Yeni destek ilişkilerini önceden simüle etme ve Kül Toprağı VFX görünümü ana makine incelemesine açık.

V3 eserlerindeki çarpan ve adetler data/artifacts_v3.json parametrelerinden gelir. value_param, aynı parametreyi oyun moduna taşır. İnanç açıklamalarındaki değerler faith_tree_v1.json rank ve bayrak parametrelerinden biçimlenir.

## B. Metin bulgularının durumu

| Öğe | Durum | Kod / kontrol |
|---|---|---|
| SYS-1 | Düzeltildi | data/artifacts_v3.json ve tools/vnext/locale_vnext.py. 43 V3/V3S metni parametreden gelir |
| SYS-2 | Düzeltildi | scripts/artifacts.gd ve ui/i18n.gd. Elde tutulan eserlerde etkin değer kullanılır |
| İnanç sıraları | Düzeltildi | scripts/meta/faith_tree.gd ve ui/faith_tree_view.gd. Derece başına değer ile alım öncesi/sonrası değeri ayrılır |
| Dünya S1/S2/S8 | Düzeltildi | ui/structure_decision.gd ve scripts/structures.gd. Kutsama sayısı, sunak lanet adayı ve derinlik eylemi |
| Dünya E2 | Kısmen düzeltildi | scripts/game.gd, scripts/rune_store.gd. Kupon ertesi haritada etkinleşir, bedelsiz işlemde tüketilir. Aile/etiket kısıtının hangi donöre uygulanacağı onaya açık |
| Dünya M1/M2/M3/M7/M9 ve P1/P2 | Düzeltildi | scripts/merchants.gd, scripts/bazaar_v3.gd, ui/merchant_panel.gd. Süre, kapasite, sandık adı, nadirlik bandı ve lanet oranı canlı denetimden gelir |
| Rün Destekçi birikimi ve Kademe | Düzeltildi | ui/merchant_skin.gd ve ui/keyword_text.gd. Çarpan, artış süresi ve kademe oranları veriden gelir |
| Dünya P5 | Gerçek hata değil | pack_kind_gamble_any çalışma tabanında mevcuttu. Onaylı Kumarbaz Sandığı adı korundu |
| Meta portalı | Düzeltildi | scripts/enemy_info.gd, EN/TR metni. Giriş/çıkış çifti ile veri kaynaklı süre birlikte gösterilir |
| Retired/legacy UI anahtarları | Bildirildi | Geri sayım, eski kamp ve ayar anahtarlarından kullanım dışı olduğu kesinleşmeyenler korundu |
| Yeni sunum istekleri | Bildirildi | Özel ses davranışı, destekçi kartına yeni dal satırları ve yeni öğretici anlatım onaylı tasarım ister |

## B. EN/TR metin değişiklikleri

Yer tutucular, veriyle bağı olan değerleri gösterir.

| Dil | Anahtar | Önce | Sonra |
|---|---|---|---|
| EN | runes.hive.abilities.mother_hive.desc | While the hive stands, its beetles bite {mother_speed_pct}% faster. | While the hive stands, beetles wait {mother_speed_pct}% less between bites. |
| EN | runes.light.abilities.dazzle.desc | Blinds the enemy for {blind_dur} s. Its control resistance drops by {op_blind_control_resist_down_pct} points and its movement speed by up to {op_blind_slow_pct}%. | Light hits Blind enemies for {blind_dur} s, lowering control resistance and slowing them by up to {op_blind_slow_pct_pct}%. |
| EN | runes.poison.abilities.corrosion.desc | Each stack of this Poison melts {acid_shred_pct}% off the target's armor; the armor returns as the stacks expire. | Each Poison stack removes {acid_shred_pct} percentage points of armor until it expires. |
| EN | runes.poison.abilities.corrosion.short | Each Poison stack melts {acid_shred_pct}% armor | Armor −{acid_shred_pct} percentage points per Poison stack |
| EN | templates.op_aura | Opens a {radius}-tile command area for {dur} s: this tower's units inside attack {pct}% faster. | Opens a {radius}-tile command area for {dur} s: this tower's units inside wait {pct}% less between attacks. |
| EN | templates.op_mother |  Beetles bite {pct}% faster. |  Beetles wait {pct}% less between bites. |
| EN | templates.op_shred | Reduces armor by {pct}% for {dur} s. | Reduces armor by {pct} percentage points for {dur} s. |
| EN | templates.op_tf_rupture | it ruptures for {damage} {element} damage at full intensity or every {n} valid host events | it ruptures for {damage} {element} damage at full intensity |
| EN | templates.op_trailing | For {dur} s, the target leaves a continuous burning strip while it walks, refreshed beneath it while standing or frozen. Each piece lasts {dur} s. Each second: {effects} | Leaves a trail while walking. Refreshes it while standing or frozen. Each piece lasts {dur} s. {effects} |
| EN | templates.story_charge | Discharge at {n} electric contacts on one enemy | Discharge at {n} Charge stacks on one enemy |
| EN | ui.artifact_E02_desc | For each tower, every {echo_every}th eligible graft activation repeats once if the target survives and the event budget allows it. Each graft counts once per event context, and a repeat cannot trigger another repeat. | Every {echo_every} eligible graft activations, the last repeats once if its target is still alive. |
| EN | ui.artifact_E02_short | Every {echo_every}th eligible graft activation repeats | Repeats every {echo_every} eligible graft activations |
| EN | ui.artifact_L01_desc | Every new Poison stack also adds {poison_chill} Cold; the base threshold is {cold_threshold} and Freeze lasts {cold_freeze_s} s. Poison can hold {poison_cap_bonus} more stacks, and all Freeze thresholds rise by {freeze_threshold_bonus}. | Each Poison stack gained adds {poison_chill} Cold (base threshold {cold_threshold}, Freeze {cold_freeze_s} s). Poison holds {poison_cap_bonus} more stacks. Cold thresholds +{freeze_threshold_bonus}. |
| EN | ui.artifact_L02_desc | Cold effects add ×{chill_cold_mult} as many stacks. The only exception is a transfer that carries a fixed number of stacks. | Cold applications add ×{chill_cold_mult} stacks. Copied Cold keeps its stack count. |
| EN | ui.artifact_L04_desc | Burn, Poison, Cold, Charge and Bleed count the target’s other active stacks, and Bleed intensity, when they check damage or thresholds. An effect still needs at least one stack of its own, and still uses its own cap where there is one. | Burn, Poison, Cold, Charge and Bleed use the target’s combined active stacks and extra Bleed intensity. Each still needs its own stack. Damage keeps its cap. |
| EN | ui.artifact_L05_desc | When an enemy dies with an eligible active status, it leaves a {garden_radius}-tile-radius field for {garden_dur} s that applies one of those statuses again, without its grafts. A death with a relic-copied status makes no field. | An enemy that dies with an active status can leave a {garden_radius}-tile field for {garden_dur} s. It applies a random status from that enemy without grafts. Relic-copied statuses prevent the field. |
| EN | ui.artifact_V3S_ASH_RITE_desc | Enemies killed by burn give + 2 mana. | Burn kills give +{mana} mana. |
| EN | ui.artifact_V3S_ASH_RITE_short | Enemies killed by burn give + 2 mana | Burn kills give +{mana} mana |
| EN | ui.artifact_V3S_BLOOD_OATH_desc | Castle 12 HP; all damage × 1.3. | Castle base HP {castle_hp}. Tower damage ×{damage_mult}. |
| EN | ui.artifact_V3S_BLOOD_OATH_short | Castle 12 HP | Castle base HP {castle_hp}. Tower damage ×{damage_mult} |
| EN | ui.artifact_V3S_CROWD_desc | Tower prices grow × 1.08; towers deal × 0.85. | Body prices grow ×{growth} per buy. Towers deal ×{damage_mult} damage. |
| EN | ui.artifact_V3S_CROWD_short | Tower prices grow × 1.08; towers deal × 0.85 | Body prices grow ×{growth} per buy. Towers deal ×{damage_mult} damage |
| EN | ui.artifact_V3S_CRYSTAL_HEART_desc | One extra mana crystal on every map. | {extra_crystals} extra mana crystal on each map. |
| EN | ui.artifact_V3S_CRYSTAL_HEART_short | One extra mana crystal on every map | {extra_crystals} extra mana crystal on each map |
| EN | ui.artifact_V3S_DEEP_ROOT_desc | This run, graft depth goes 1 above your cap. | Graft depth can exceed your limit by {depth_add}. |
| EN | ui.artifact_V3S_DEEP_ROOT_short | This run, graft depth goes 1 above your cap | Graft depth can exceed your limit by {depth_add} |
| EN | ui.artifact_V3S_EARLY_MASTER_desc | Each map, your first tower starts with a G2 body and rune. | Your first tower each map brings its body and rune up to G{grade} while equipped. |
| EN | ui.artifact_V3S_EARLY_MASTER_short | Each map, your first tower starts with a G2 body and rune | First tower: equipped body and rune up to G{grade} |
| EN | ui.artifact_V3S_FLAME_CHAIN_desc | Chain hits apply 1 burn stack. | Chain hits apply {burn_stacks} Burn stack. |
| EN | ui.artifact_V3S_FLAME_CHAIN_short | Chain hits apply 1 burn stack | Chain hits apply {burn_stacks} Burn stack |
| EN | ui.artifact_V3S_HEIGHTS_desc | + 2 high-ground cells per map; + 2 range on high ground. | {high_cells} extra high-ground cells each map. Range +{range_add} on high ground. |
| EN | ui.artifact_V3S_HEIGHTS_short | + 2 high-ground cells per map | {high_cells} extra high-ground cells each map. Range +{range_add} on high ground |
| EN | ui.artifact_V3S_ICE_HEART_desc | Freeze threshold − 2; cold lasts twice as long. | Cold and Charge thresholds fall by up to {threshold_reduction}. Cold lasts ×{cold_duration_mult} as long. |
| EN | ui.artifact_V3S_ICE_HEART_short | Freeze threshold − 2 | Thresholds −{threshold_reduction} at most. Cold lasts ×{cold_duration_mult} |
| EN | ui.artifact_V3S_METEOR_CALLER_desc | Each map starts with a G2 meteor rune; meteors fall every × 0.8. | Get a G{grade} Meteor rune on each map. Meteor towers attack ×{attack_speed_mult} as fast. |
| EN | ui.artifact_V3S_METEOR_CALLER_short | Each map starts with a G2 meteor rune | G{grade} Meteor per map. Meteor speed ×{attack_speed_mult} |
| EN | ui.artifact_V3S_POISON_MASTER_desc | Poison + 4 stacks; poison ticks × 0.8. | Poison holds {extra_stacks} more stacks. Poison ticks deal ×{damage_mult} damage. |
| EN | ui.artifact_V3S_POISON_MASTER_short | Poison + 4 stacks | Poison holds {extra_stacks} more stacks. Poison ticks deal ×{damage_mult} damage |
| EN | ui.artifact_V3S_STORM_SEED_desc | Electric + 3 bounces; bounce power loss × 1.2. | Chains and ricochets gain {extra_bounces} jumps. Chain power loss ×{loss_mult} per jump. |
| EN | ui.artifact_V3S_STORM_SEED_short | Electric + 3 bounces | +{extra_bounces} jumps. Chain power loss ×{loss_mult} |
| EN | ui.artifact_V3S_SUPPORT_RING_desc | Support bodies cost no stones; at most 2 supports. | Support bodies cost no stones. Place at most {support_limit} supporter towers. |
| EN | ui.artifact_V3S_SUPPORT_RING_short | Support bodies cost no stones | Support bodies cost no stones. Place at most {support_limit} supporter towers |
| EN | ui.artifact_V3S_THREE_OATH_desc | At most 3 towers; each deals × 1.8. | At most {tower_limit} towers. Each deals ×{damage_mult} damage. |
| EN | ui.artifact_V3S_THREE_OATH_short | At most 3 towers | At most {tower_limit} towers. Each deals ×{damage_mult} damage |
| EN | ui.artifact_V3S_TRADER_desc | +1 merchant can live in the castle; adding the first 3 merchants is free. | Castle merchant capacity +{capacity}. The first {free_recruits} recruits are free. |
| EN | ui.artifact_V3S_TRADER_short | +1 castle merchant, 3 free invites | Castle merchant capacity +{capacity}. The first {free_recruits} recruits are free |
| EN | ui.artifact_V3S_WET_GROUND_desc | The first 8 road tiles are a permanent wet field. | The first {tiles} tiles of each camp road stay wet. |
| EN | ui.artifact_V3S_WET_GROUND_short | The first 8 road tiles are a permanent wet field | The first {tiles} tiles of each camp road stay wet |
| EN | ui.artifact_V3_BARE_TARGET_desc | Enemies with no armour left take × 1.25. | Unarmored enemies take ×{mult} damage. |
| EN | ui.artifact_V3_BARE_TARGET_short | Enemies with no armour left take × 1.25 | Unarmored enemies take ×{mult} damage |
| EN | ui.artifact_V3_BLIND_AIM_desc | Blinded enemies take × 1.25 damage. | Direct hits deal ×{mult} damage to blinded enemies. |
| EN | ui.artifact_V3_BLIND_AIM_short | Blinded enemies take × 1.25 damage | Direct hits deal ×{mult} damage to blinded enemies |
| EN | ui.artifact_V3_BLOOD_MOON_desc | Bleed damage × 1.25. | Bleed ticks deal ×{damage_mult} damage. |
| EN | ui.artifact_V3_BLOOD_MOON_short | Bleed damage × 1.25 | Bleed ticks deal ×{damage_mult} damage |
| EN | ui.artifact_V3_BOILING_LAVA_desc | Lava pools last × 1.5. | Lava pools last ×{duration_mult} as long. |
| EN | ui.artifact_V3_BOILING_LAVA_short | Lava pools last × 1.5 | Lava pools last ×{duration_mult} as long |
| EN | ui.artifact_V3_BOUNCE_MASTER_desc | Every chain bounces 2 more times. | Rune chains and ricochets gain {extra_bounces} jumps. |
| EN | ui.artifact_V3_BOUNCE_MASTER_short | Every chain bounces 2 more times | Rune chains and ricochets gain {extra_bounces} jumps |
| EN | ui.artifact_V3_BRITTLE_ICE_desc | A frozen enemy takes × 2 from the first hit and thaws. | The first direct hit on a frozen enemy deals ×{mult} damage and thaws it. |
| EN | ui.artifact_V3_BRITTLE_ICE_short | A frozen enemy takes × 2 from the first hit and thaws | The first direct hit on a frozen enemy deals ×{mult} damage and thaws it |
| EN | ui.artifact_V3_DEEP_WOUND_desc | Burn, poison and bleed hold 2 more stacks. | Damage-over-time effects hold {extra_stacks} more stacks. |
| EN | ui.artifact_V3_DEEP_WOUND_short | Burn, poison and bleed hold 2 more stacks | Damage-over-time effects hold {extra_stacks} more stacks |
| EN | ui.artifact_V3_DOCK_MASTER_desc | Towers on water deal + 10 % and wet for twice as long. | Towers on water deal ×{mult} damage. Their Wet lasts ×{wet_mult} as long. |
| EN | ui.artifact_V3_DOCK_MASTER_short | Towers on water deal + 10 % and wet for twice as long | On water: damage ×{mult}, Wet duration ×{wet_mult} |
| EN | ui.artifact_V3_ECHO_ARC_desc | The last bounce returns to the first target. | The last jump also hits the first target at the next jump’s power. |
| EN | ui.artifact_V3_ECHO_ARC_short | The last bounce returns to the first target | The last jump also hits the first target at the next jump’s power |
| EN | ui.artifact_V3_FAST_TICK_desc | Every damage-over-time ticks 1.5× as often. | Damage-over-time ticks ×{tick_rate_mult} as often. |
| EN | ui.artifact_V3_FAST_TICK_short | Every damage-over-time ticks 1.5× as often | Damage-over-time ticks ×{tick_rate_mult} as often |
| EN | ui.artifact_V3_FLOOD_BED_desc | Wet lasts twice as long. | Wet lasts ×{duration_mult} as long. |
| EN | ui.artifact_V3_FLOOD_BED_short | Wet lasts twice as long | Wet lasts ×{duration_mult} as long |
| EN | ui.artifact_V3_GROUNDING_desc | Electric hits on wet enemies × 1.5. | Direct Electric hits deal ×{mult} damage to wet enemies. |
| EN | ui.artifact_V3_GROUNDING_short | Electric hits on wet enemies × 1.5 | Direct Electric hits deal ×{mult} damage to wet enemies |
| EN | ui.artifact_V3_GROWING_FIELD_desc | Ground fields grow 15 % per second (up to × 1.6). | Ground fields grow by {per_s_pct}% of their starting radius each second, up to ×{cap}. |
| EN | ui.artifact_V3_GROWING_FIELD_short | Ground fields grow 15 % per second (up to × 1.6) | Field radius +{per_s_pct}% per second, up to ×{cap} |
| EN | ui.artifact_V3_HEAVY_HAMMER_desc | Every 3rd siege-body attack stuns 1 tile for 0.5 s. | Every {every} siege attacks, stun enemies within {radius} tile for {stun_s} s. |
| EN | ui.artifact_V3_HEAVY_HAMMER_short | Every 3rd siege-body attack stuns 1 tile for 0.5 s | Every {every} siege attacks: {stun_s} s stun within {radius} tile |
| EN | ui.artifact_V3_HIGH_TOWER_desc | Towers on high ground deal + 20 % damage. | Towers on high ground deal ×{mult} damage. |
| EN | ui.artifact_V3_HIGH_TOWER_short | Towers on high ground deal + 20 % damage | Towers on high ground deal ×{mult} damage |
| EN | ui.artifact_V3_HOT_GROUND_desc | Enemies standing in a ground field take × 1.2 damage. | Enemies in a ground field take ×{mult} damage. |
| EN | ui.artifact_V3_HOT_GROUND_short | Enemies standing in a ground field take × 1.2 damage | Enemies in a ground field take ×{mult} damage |
| EN | ui.artifact_V3_MASTER_GRAFTER_desc | Graft and combine fees − 30 %. | Graft, rune and body combine fees ×{mult}. |
| EN | ui.artifact_V3_MASTER_GRAFTER_short | Graft and combine fees − 30 % | Graft, rune and body combine fees ×{mult} |
| EN | ui.artifact_V3_PIERCING_LIGHT_desc | Beams and pierces reach 1 more target. | Piercing rune hits and tower shots pierce {extra_targets} more target. |
| EN | ui.artifact_V3_PIERCING_LIGHT_short | Beams and pierces reach 1 more target | Piercing rune hits and tower shots pierce {extra_targets} more target |
| EN | ui.artifact_V3_POISON_TRAIL_desc | Poisoned enemies leave a poison trail for 2 s. | Poisoned enemies leave a {trail_s} s trail that reapplies their Poison. |
| EN | ui.artifact_V3_POISON_TRAIL_short | Poisoned enemies leave a poison trail for 2 s | Poisoned enemies leave a {trail_s} s trail that reapplies their Poison |
| EN | ui.artifact_V3_QUEEN_BEE_desc | Hives hold 2 more beetles. | Hives hold up to {add} more beetles. |
| EN | ui.artifact_V3_QUEEN_BEE_short | Hives hold 2 more beetles | Hives hold up to {add} more beetles |
| EN | ui.artifact_V3_ROCK_BREAKER_desc | Armour shred × 1.5. | Armor shred ×{potency_mult}. |
| EN | ui.artifact_V3_ROCK_BREAKER_short | Armour shred × 1.5 | Armor shred ×{potency_mult} |
| EN | ui.artifact_V3_SPOILS_desc | Champion money rewards × 2. | Champion mana and stone rewards ×{mult}. |
| EN | ui.artifact_V3_SPOILS_short | Champion money rewards × 2 | Champion mana and stone rewards ×{mult} |
| EN | ui.artifact_V3_STAR_RAIN_desc | Meteors fall every × 0.75 of the time. | Meteor towers attack ×{attack_speed_mult} as fast. |
| EN | ui.artifact_V3_STAR_RAIN_short | Meteors fall every × 0.75 of the time | Meteor towers attack ×{attack_speed_mult} as fast |
| EN | ui.artifact_V3_STEAM_desc | A fire hit on a wet enemy consumes wet: a 1-tile steam burst + 1 burn. | Fire hits consume Wet, repeat their damage within {radius} tile, and apply {burn_stacks} Burn stack. |
| EN | ui.artifact_V3_STEAM_short | Fire on wet consumes wet for a 1-tile steam burst and burn | Fire on Wet: {radius}-tile burst + {burn_stacks} Burn |
| EN | ui.artifact_V3_STONE_GIANT_desc | Golem HP × 1.5, punch × 1.25. | Golem HP ×{hp_mult}, punch damage ×{damage_mult}. |
| EN | ui.artifact_V3_STONE_GIANT_short | Golem HP × 1.5, punch × 1.25 | Golem HP ×{hp_mult}, punch damage ×{damage_mult} |
| EN | ui.artifact_V3_STORM_CLOUD_desc | Enemies gathered by wind count as conductive for 2 s. | Enemies pulled by Wind become Wet and Conductive for {s} s. |
| EN | ui.artifact_V3_STORM_CLOUD_short | Enemies gathered by wind count as conductive for 2 s | Enemies pulled by Wind become Wet and Conductive for {s} s |
| EN | ui.artifact_V3_WIDE_RINGS_desc | Every field and blast is 1.4× wider. | Areas and ground fields are ×{radius_mult} wider. |
| EN | ui.artifact_V3_WIDE_RINGS_short | Every field and blast is 1.4× wider | Areas and ground fields are ×{radius_mult} wider |
| EN | ui.artifact_XUT04_desc | A tower covering separate sections of the route marks enemies it hits in the first section. Its hits on those enemies in subsequent covered sections deal ×{hit} damage. | A tower covering separate sections of the road deals ×{hit} damage in later sections to enemies it hit in the first. |
| EN | ui.artifact_XUT23_desc | A tower has ×{far} rune power if every other tower is at least {far_tiles} tiles away, or ×{near} power if any is within {near_tiles} tiles. | Power ×{far} if every other tower is at least {far_tiles} tiles away, or ×{near} if any is within {near_tiles} tiles. |
| EN | ui.artifact_XUT23_short | Isolated towers gain power, close towers lose power | Isolated towers gain power. Close neighbors reduce it |
| EN | ui.bz3_chest_curse | {pct}% cursed card chance | {pct}% chance one card is cursed |
| EN | ui.bz3_chest_min_rarity | At least {rarity} | Rarity band: {band} |
| EN | ui.bz3_merchant_packer | Packer | Pack Merchant |
| EN | ui.bz3_remove_badge_tip | Remove from stall | — |
| EN | ui.bz3_replace_banner | Pick a card to replace with {name} | Make room for {name}: send a merchant away |
| EN | ui.bz4_castle_towers | Castle Towers | Castle Stall |
| EN | ui.bz4_dismantle_name | Dismantle a tower | Dismantle tower and recover body and rune |
| EN | ui.bz4_exchange_name | {n} mana → 1 stone | {n} mana → 1 mana stone |
| EN | ui.bz4_heal_name | Repair castle +{n} | Repair castle +{n} HP |
| EN | ui.bz4_merchant_packer | Packer | Pack Merchant |
| EN | ui.bz4_rate | Rate {n} | Rate {n} mana → 1 mana stone |
| EN | ui.camp_attacking | Attacking | Sending now |
| EN | ui.camp_waiting | Waiting | Not sent yet |
| EN | ui.camp_waves_n | {n} waves | {n} waves left |
| EN | ui.campaign_boss | Boss | Champion |
| EN | ui.campaign_boss_retry | Champion escaped. Defeat it and finish the wave to clear the camp. | Champion escaped. Replay the wave and defeat the champion to clear the camp. |
| EN | ui.details_tab_run | Whole run | This map |
| EN | ui.director_attacks_left | {n} attacks remaining | {n} waves left |
| EN | ui.dmg_report_run | Whole run | This map |
| EN | ui.enemy_mage_role | Drum · Hastens allies | Drummer · Hastens allies |
| EN | ui.enemy_portal_desc | When killed, opens two portals: enemies that reach the first one come out {ahead} tiles further along the road. The portals last {duration} s. | On death, opens a portal pair for {duration} s. Enemies that reach the entrance emerge {ahead} tiles farther along the road. |
| EN | ui.enemy_shielded_desc | Carries a shield with {shield} HP. Until it breaks her health does not drop and statuses do not stick. | Carries a shield with {shield} HP. While it holds, her health does not drop and harmful statuses do not stick. |
| EN | ui.enemy_support_desc | Heals enemies within {radius} tiles by {regen}% of their max HP per second and gives them {armor}% armor. | Heals enemies within {radius} tiles by {regen}% of their max HP per second and adds {armor} percentage points of armor. |
| EN | ui.ev3_ev_thief_c0 | Punish him | Seize his loot |
| EN | ui.ev3_ev_thief_debt_c1 | Count the coins | Take the mana stones |
| EN | ui.ev3_fx_castle_temp | Castle HP +{n} this map | Castle max HP +{n} this map |
| EN | ui.ev3_fx_curse | Curse: {name} — {what} ({n} maps) | Curse: {name} — {what} ({n}-map duration) |
| EN | ui.ev3_fx_exchange_rate | Money changer rate {n} mana | Money changer rate change {n} mana |
| EN | ui.ev3_fx_merchant_chest | Free {what} | {what} |
| EN | ui.ev3_fx_resident_capacity | +{n} merchant can live in the castle | Castle merchant capacity +{n} this run |
| EN | ui.ev3_maybe | Possible: {what} | Possible later: {what} |
| EN | ui.ev3_out_cursed_treasure_1_1 | Only the curse | Only a curse (2 maps) |
| EN | ui.ft_AXIS_AREA_E1_desc | All area radius +4⁠%. All ground-field radius +4⁠%. | All area radius {e0_pct} per rank. All ground-field radius {e1_pct} per rank. |
| EN | ui.ft_AXIS_AREA_E2 | Field Duration | Ground Field Duration |
| EN | ui.ft_AXIS_AREA_E2_desc | All ground-field duration +5⁠%. | All ground-field duration {e0_pct} per rank. |
| EN | ui.ft_AXIS_CHAIN_E1_desc | All bounce and pierce power +4⁠%. | All bounce and pierce power {e0_pct} per rank. |
| EN | ui.ft_AXIS_CHAIN_E2_desc | Piercing towers' bolt pierced targets +1. Piercing rune hits pierce +1 more target. | Rune and body shots’ pierced targets {e0_flat} per rank. |
| EN | ui.ft_AXIS_CONDUCT_E1_desc | Electric hits' damage to wet enemies +6⁠%. | Electric hits' damage to wet enemies {e0_pct} per rank. |
| EN | ui.ft_AXIS_CONDUCT_E2_desc | Conductive duration +8⁠%. | Conductive duration {e0_pct} per rank. |
| EN | ui.ft_AXIS_CONTROL_E1_desc | All status durations +4⁠%. | Timed status duration {e0_pct} per rank. |
| EN | ui.ft_AXIS_CONTROL_E2_desc | Slow strength +3⁠%. | Slow strength {e0_pct} per rank. |
| EN | ui.ft_AXIS_TICK_E1_desc | All ticks (burn, poison, bleed) damage +4⁠%. | All ticks (burn, poison, bleed) damage {e0_pct} per rank. |
| EN | ui.ft_AXIS_TICK_E2_desc | All tick durations +5⁠%. | All tick durations {e0_pct} per rank. |
| EN | ui.ft_BLOOD_K1_desc | Bleed tick damage +6⁠%. | Bleed tick damage {e0_pct} per rank. |
| EN | ui.ft_BLOOD_K2_desc | Bleed intensity +1. | Bleed intensity {e0_flat} per rank. |
| EN | ui.ft_BLOOD_KEY_desc | Bleed only ticks while the enemy walks, but deals ×2 damage. | Bleed ticks on natural movement and deals ×{e1_factor} damage. |
| EN | ui.ft_BLOOD_M_desc | Unlocks the Blood rune: sold at the stall, usable in crafting. | Unlocks the Blood rune: joins stall and merchant pools. |
| EN | ui.ft_BLOOD_N1_desc | Rupture threshold −25%. | Rupture threshold ×{e0_factor}. |
| EN | ui.ft_CRAFT_L1 | Combine Fee | Rune Combine Fee |
| EN | ui.ft_CRAFT_L1_desc | Rune combine fee −4⁠%. | Rune combine fee {e0_pct} per rank. |
| EN | ui.ft_CRAFT_L3_desc | Graft fee −3⁠%. | Graft fee {e0_pct} per rank. |
| EN | ui.ft_CRAFT_R2_desc | Tower body combine fee −4⁠%. | Tower body combine fee {e0_pct} per rank. |
| EN | ui.ft_ELECTRIC_K1_desc | Electric hits' damage +6⁠%. | Electric hits' damage {e0_pct} per rank. |
| EN | ui.ft_ELECTRIC_K2_desc | Electric hits' bounce power +4⁠%. | Electric hits' bounce power {e0_pct} per rank. |
| EN | ui.ft_ELECTRIC_K3_desc | All bounces +1. | All bounces {e0_flat} per rank. |
| EN | ui.ft_ELECTRIC_KEY_desc | Bounces ×2; each bounce loses 30% power. | Jumps ×{e0_factor}. Power passed on per jump ×{e1_factor}. |
| EN | ui.ft_ELECTRIC_N1_desc | Electricity's first bounce forks into two targets. | The first Electric chain jump forks to {e0_targets} targets. |
| EN | ui.ft_ELECTRIC_ROOT_desc | Unlocks the Electric rune: sold at the stall, usable in crafting. | Unlocks the Electric rune: joins stall and merchant pools. |
| EN | ui.ft_EV_K1_desc | Start every run with +25 mana. | Start every run with {e0_flat} mana. |
| EN | ui.ft_EV_K2_desc | The castle starts every run with +1 HP. | The castle starts every run with {e0_flat} HP per rank. |
| EN | ui.ft_EV_K3_desc | Start every run with +2 stones. | Start every run with {e0_flat} stones per rank. |
| EN | ui.ft_EV_K4_desc | +1 extra choice in castle letters: gather resources. | {e0_flat} extra choice in castle letters: gather resources. |
| EN | ui.ft_EV_K5_desc | Start every run with +25 mana. | Start every run with {e0_flat} mana. |
| EN | ui.ft_EV_K6_desc | The castle starts every run with +1 HP. | The castle starts every run with {e0_flat} HP per rank. |
| EN | ui.ft_EV_K7_desc | +1 reroll at the starting-artifact pick. | {e0_flat} reroll at the starting-artifact pick. |
| EN | ui.ft_EV_M5 | Elemental Terrain | Ash Ground |
| EN | ui.ft_EV_M5_desc | Can appear on maps: ash ground, elemental terrain. | Unlocks Ash Ground. Nearby ground fields last ×{ash_duration} as long. |
| EN | ui.ft_EV_N1_desc | One more card in the champion's artifact offer. | {e0_value} more card in the champion’s artifact offer. |
| EN | ui.ft_EV_N2_desc | Towers on high ground gain +1 range. | Towers on high ground gain +{e0_value} tiles of range. |
| EN | ui.ft_FIRE_K1_desc | Burn tick damage +6⁠%. | Burn tick damage {e0_pct} per rank. |
| EN | ui.ft_FIRE_K2_desc | Burn duration +6⁠%. | Burn duration {e0_pct} per rank. |
| EN | ui.ft_FIRE_K3_desc | Burn max stacks +1. | Burn max stacks {e0_flat} per rank. |
| EN | ui.ft_FIRE_KEY_desc | Burn no longer stacks: a single stack deals ×2.5 damage. | Burn holds {e0_max_stacks} stack and deals ×{e1_factor} damage. |
| EN | ui.ft_FIRE_N1_desc | A burning enemy that dies spreads 2 Burn stacks to enemies within 1 tile. | A burning enemy that dies spreads up to {e0_stacks} Burn stacks within {e0_radius_tiles} tile. |
| EN | ui.ft_FIRE_ROOT_desc | Unlocks the Fire rune: sold at the stall, usable in crafting. | Unlocks the Fire rune: joins stall and merchant pools. |
| EN | ui.ft_GOLEM_K1_desc | Golem runes' golem HP +10⁠%. | Golem runes' golem HP {e0_pct} per rank. |
| EN | ui.ft_GOLEM_K2_desc | Golem runes' damage +6⁠%. | Golem runes' damage {e0_pct} per rank. |
| EN | ui.ft_GOLEM_KEY_desc | Golems block the road; HP ×3, damage ×0.4. | Golems stop enemies advancing past them. HP ×{e1_factor}, damage ×{e2_factor}. |
| EN | ui.ft_GOLEM_M_desc | Unlocks the Golem rune: sold at the stall, usable in crafting. | Unlocks the Golem rune: joins stall and merchant pools. |
| EN | ui.ft_GOLEM_N1_desc | Every 3rd golem step Slows everything within 1.2 tiles. | Every {e0_every_steps} tiles a golem walks, it Slows enemies within {e0_radius_tiles} tiles. |
| EN | ui.ft_HIVE_K1_desc | Hive runes' damage +6⁠%. | Hive runes' damage {e0_pct} per rank. |
| EN | ui.ft_HIVE_K2_desc | Hives release +1 more beetle. | Hives release {e0_flat} more beetle per rank. |
| EN | ui.ft_HIVE_KEY_desc | Hives release one giant beetle: HP and bite ×4. | Hives release {e0_count} giant beetle. HP ×{e0_hp_mult}, bite ×{e0_dmg_mult}. |
| EN | ui.ft_HIVE_M_desc | Unlocks the Hive rune: sold at the stall, usable in crafting. | Unlocks the Hive rune: joins stall and merchant pools. |
| EN | ui.ft_HIVE_N1_desc | Beetles focus one target and deal ×1.3 damage. | Hive beetles focus one target and deal ×{e0_dmg_mult} damage. |
| EN | ui.ft_ICE_K1_desc | Slow strength +3⁠%. | Slow strength {e0_pct} per rank. |
| EN | ui.ft_ICE_K2_desc | Ice hits' freeze duration +8⁠%. | Ice hits' freeze duration {e0_pct} per rank. |
| EN | ui.ft_ICE_K3_desc | Each ice hit adds +1 Cold stack. | Each ice hit adds {e0_flat} Cold stack. |
| EN | ui.ft_ICE_KEY_desc | Freeze needs 3 fewer Cold stacks; freezes last half as long. | Freeze needs up to {e0_value} fewer Cold stacks. Freeze duration ×{e1_factor}. |
| EN | ui.ft_ICE_N1_desc | A frozen enemy that dies bursts into 3 shards, each hitting for half. | An enemy frozen by Ice releases {e0_count} shards on death, each at ×{e0_hit_mult} damage. |
| EN | ui.ft_ICE_ROOT_desc | Unlocks the Ice rune: sold at the stall, usable in crafting. | Unlocks the Ice rune: joins stall and merchant pools. |
| EN | ui.ft_LIGHT_K1_desc | Light runes' damage +6⁠%. | Light runes' damage {e0_pct} per rank. |
| EN | ui.ft_LIGHT_K2_desc | Blind duration +10⁠%. | Blind duration {e0_pct} per rank. |
| EN | ui.ft_LIGHT_KEY_desc | The beam pierces endlessly through one line; no more Blind. | Light pierces any number of targets within its pierce range. Removes Blind. |
| EN | ui.ft_LIGHT_M_desc | Unlocks the Light rune: sold at the stall, usable in crafting. | Unlocks the Light rune: joins stall and merchant pools. |
| EN | ui.ft_LIGHT_N1_desc | Every 4th attack the beam splits into 3. | Fire {e0_beams} beams every {e0_every} Light attacks. |
| EN | ui.ft_MANA_K1_desc | Mana income +8⁠%. | Mana rune conversion income {e0_pct} per rank. |
| EN | ui.ft_MANA_K2_desc | Mana runes' damage +6⁠%. | Mana runes' damage {e0_pct} per rank. |
| EN | ui.ft_MANA_KEY_desc | Mana runes spend 5 mana per hit and deal ×2 damage. | Mana rune hits deal ×{e1_factor} damage when they can spend {e0_mana_per_hit} mana. |
| EN | ui.ft_MANA_M_desc | Unlocks the Mana rune: sold at the stall, usable in crafting. | Unlocks the Mana rune: joins stall and merchant pools. |
| EN | ui.ft_MANA_N1_desc | +3 mana when a Mana Marked enemy dies. | +{e0_value} mana when a Mana Marked enemy dies. |
| EN | ui.ft_MERCHANT_ROOT_desc | The Tower Merchant can visit on maps. | The tower_merchant travelling merchant can visit. |
| EN | ui.ft_MERCH_K1_desc | +1 merchant can live in the castle. | All resident_capacity {e0_flat}. |
| EN | ui.ft_MERCH_K2_desc | Adding a merchant to the castle costs −5%. | Price of adding a travelling product to your stall {e0_pct} per rank. |
| EN | ui.ft_MERCH_K3_desc | Champions leave +1 chest. | {e0_flat} chest in the merchant's showcase. |
| EN | ui.ft_MERCH_K4_desc | +1 merchant can live in the castle. | All resident_capacity {e0_flat}. |
| EN | ui.ft_MERCH_K5_desc | All merchant prices −2⁠%. | All merchant prices {e0_pct} per rank. |
| EN | ui.ft_MERCH_K6_desc | +1 merchant can live in the castle. | All resident_capacity {e0_flat}. |
| EN | ui.ft_MERCH_M1_desc | The Rune Merchant can visit on maps. | The rune_merchant travelling merchant can visit. |
| EN | ui.ft_MERCH_M3_desc | The Money Changer can visit on maps. | The money_changer travelling merchant can visit. |
| EN | ui.ft_MERCH_M4_desc | The Gambler can visit on maps. | The gambler travelling merchant can visit. |
| EN | ui.ft_MERCH_M5_desc | The Priest can visit on maps. | The priest travelling merchant can visit. |
| EN | ui.ft_MERCH_M6_desc | The Blacksmith can visit on maps. | The blacksmith travelling merchant can visit. |
| EN | ui.ft_MERCH_N1_desc | One more travelling merchant comes every map. | {e0_value} more travelling merchant visits each map. |
| EN | ui.ft_METEOR_K1 | Meteor Period | Meteor Interval |
| EN | ui.ft_METEOR_K1_desc | Meteor runes' strike interval −4⁠%. | Meteor runes' strike interval {e0_pct} per rank. |
| EN | ui.ft_METEOR_K2_desc | Meteor runes' area radius +5⁠%. | Meteor runes' area radius {e0_pct} per rank. |
| EN | ui.ft_METEOR_KEY_desc | Meteors land on the densest spot and deal ×1.6 damage. | Meteors target the densest group and deal ×{e1_factor} damage. |
| EN | ui.ft_METEOR_M_desc | Unlocks the Meteor rune: sold at the stall, usable in crafting. | Unlocks the Meteor rune: joins stall and merchant pools. |
| EN | ui.ft_METEOR_N1_desc | 1 s after a meteor lands, a second ring bursts for half damage. | {e0_delay_s} s after impact, a second ring deals ×{e0_dmg_mult} damage. |
| EN | ui.ft_POISON_K1_desc | Poison tick damage +6⁠%. | Poison tick damage {e0_pct} per rank. |
| EN | ui.ft_POISON_K2_desc | Poison max stacks +1. | Poison max stacks {e0_flat} per rank. |
| EN | ui.ft_POISON_KEY_desc | Poison Shreds armour by 0.02 per stack; Poison damage ×0.7. | Poison shreds an extra {e0_pp} of armor per stack. Poison damage ×{e1_factor}. |
| EN | ui.ft_POISON_M_desc | Unlocks the Poison rune: sold at the stall, usable in crafting. | Unlocks the Poison rune: joins stall and merchant pools. |
| EN | ui.ft_POISON_N1_desc | A poisoned enemy that dies passes its Poison stacks to 2 nearby enemies. | Poisoned enemies spread their stacks to up to {e0_targets} nearby enemies on death. Poison tick damage ×{e0_tick_mult}. |
| EN | ui.ft_ROOT_desc | Runes combine up to G3, graft depth 1. The tree's root: everything grows from here. | Runes combine up to G3, graft depth 1. |
| EN | ui.ft_STONE_K1_desc | Shred strength +8⁠%. | Shred strength {e0_pct} per rank. |
| EN | ui.ft_STONE_K2_desc | Stone hits throw +1 more fragment. | Stone hits throw {e0_flat} more fragment per rank. |
| EN | ui.ft_STONE_KEY_desc | Stone hits Stun for 0.4 s; stone towers attack ×0.7 as fast. | Stone hits Stun for {e0_stun_s} s. Stone towers attack ×{e1_factor} as fast. |
| EN | ui.ft_STONE_M_desc | Unlocks the Stone rune: sold at the stall, usable in crafting. | Unlocks the Stone rune: joins stall and merchant pools. |
| EN | ui.ft_STONE_N1_desc | Cracks open between Shredded enemies, hitting for half. | Cracks between Shredded enemies deal ×{e0_hit_mult} of the triggering hit. |
| EN | ui.ft_TW_MARK_K1_desc | Marksman towers (Hunter, Piercer, Executioner) crit chance +1⁠%. | Marksman towers (Hunter, Piercer, Executioner) crit chance {e0_pp} per rank. |
| EN | ui.ft_TW_MARK_K2_desc | Marksman towers (Hunter, Piercer, Executioner) crit damage +5⁠%. | Marksman towers (Hunter, Piercer, Executioner) crit damage {e0_flat} per rank. |
| EN | ui.ft_TW_MARK_M1_desc | Unlocks the Piercer tower: it appears at the stall and merchants. | Unlocks the Piercer tower: it joins the body pools. |
| EN | ui.ft_TW_MARK_M2_desc | Unlocks the Executioner tower: it appears at the stall and merchants. | Unlocks the Executioner tower: it joins the body pools. |
| EN | ui.ft_TW_MARK_N1_desc | Marksman crits mark the target for 2 s; marked enemies take ×1.15 damage. | Marksman crits mark for {e0_dur_s} s. Marked enemies take ×{e0_dmg_mult} damage. |
| EN | ui.ft_TW_MULTI_K1_desc | Multi-shot towers (Ricochet, Prism, Current) attack speed +1.6⁠%. | Multi-shot towers (Ricochet, Prism, Current) attack speed {e0_pct} per rank. |
| EN | ui.ft_TW_MULTI_K2_desc | Multi-shot towers (Ricochet, Prism, Current) attack speed +1.6⁠%. | Multi-shot towers (Ricochet, Prism, Current) attack speed {e0_pct} per rank. |
| EN | ui.ft_TW_MULTI_M1_desc | Unlocks the Ricochet tower: it appears at the stall and merchants. | Unlocks the Ricochet tower: it joins the body pools. |
| EN | ui.ft_TW_MULTI_M2_desc | Unlocks the Prism tower: it appears at the stall and merchants. | Unlocks the Prism tower: it joins the body pools. |
| EN | ui.ft_TW_MULTI_M3_desc | Unlocks the Current tower: it appears at the stall and merchants. | Unlocks the Current tower: it joins the body pools. |
| EN | ui.ft_TW_MULTI_N1_desc | Multi-shot towers gain 5% speed per hit chain (up to 5 times). | Multi-shot towers gain +{e0_per_stack_pct}% attack speed per hit, up to {e0_max_stacks} stacks. |
| EN | ui.ft_TW_SIEGE_K1_desc | Siege towers (Sentinel, Bell, Trapper, Resonance) rune power +2⁠%. | Siege towers (Sentinel, Bell, Trapper, Resonance) rune power {e0_pct} per rank. |
| EN | ui.ft_TW_SIEGE_K2_desc | Siege towers (Sentinel, Bell, Trapper, Resonance) rune power +2⁠%. | Siege towers (Sentinel, Bell, Trapper, Resonance) rune power {e0_pct} per rank. |
| EN | ui.ft_TW_SIEGE_M1_desc | Unlocks the Bell tower: it appears at the stall and merchants. | Unlocks the Bell tower: it joins the body pools. |
| EN | ui.ft_TW_SIEGE_M2_desc | Unlocks the Trapper tower: it appears at the stall and merchants. | Unlocks the Trapper tower: it joins the body pools. |
| EN | ui.ft_TW_SIEGE_M3_desc | Unlocks the Resonance tower: it appears at the stall and merchants. | Unlocks the Resonance tower: it joins the body pools. |
| EN | ui.ft_TW_SIEGE_N1_desc | Siege tower hits Slow for 0.3 s. | Siege tower hits Slow for {e0_dur_s} s. |
| EN | ui.ft_TW_SPEC_K1_desc | Special towers (Marker, Rhythm, Harvest, Disruptor) range +0.5. | Special towers (Marker, Rhythm, Harvest, Disruptor) range {e0_flat}. |
| EN | ui.ft_TW_SPEC_K2_desc | Special towers (Marker, Rhythm, Harvest, Disruptor) rune power +2⁠%. | Special towers (Marker, Rhythm, Harvest, Disruptor) rune power {e0_pct} per rank. |
| EN | ui.ft_TW_SPEC_M1_desc | Unlocks the Marker tower: it appears at the stall and merchants. | Unlocks the Marker tower: it joins the body pools. |
| EN | ui.ft_TW_SPEC_M2_desc | Unlocks the Rhythm tower: it appears at the stall and merchants. | Unlocks the Rhythm tower: it joins the body pools. |
| EN | ui.ft_TW_SPEC_M3_desc | Unlocks the Harvest tower: it appears at the stall and merchants. | Unlocks the Harvest tower: it joins the body pools. |
| EN | ui.ft_TW_SPEC_M4_desc | Unlocks the Disruptor tower: it appears at the stall and merchants. | Unlocks the Disruptor tower: it joins the body pools. |
| EN | ui.ft_TW_SUP_K1_desc | Support tower potency +2⁠%. | Support tower potency {e0_pct} per rank. |
| EN | ui.ft_TW_SUP_K2_desc | Support tower potency +2⁠%. | Support tower potency {e0_pct} per rank. |
| EN | ui.ft_TW_SUP_M5 | Legendary Supports | Advanced Supporters |
| EN | ui.ft_TW_SUP_N1_desc | An attacker fed by two Support towers deals ×1.15 damage. | An attacker fed by two Support towers deals ×{e0_dmg_mult} damage. |
| EN | ui.ft_VOLCANO_K1 | Volcano Field Duration | Lava Pool Duration |
| EN | ui.ft_VOLCANO_K1_desc | Volcano runes' ground-field duration +6⁠%. | Volcano runes' ground-field duration {e0_pct} per rank. |
| EN | ui.ft_VOLCANO_K2_desc | Volcano runes' damage +6⁠%. | Volcano runes' damage {e0_pct} per rank. |
| EN | ui.ft_VOLCANO_KEY_desc | Volcanoes become permanent; call interval ×2. | Volcanoes become permanent. Eruption interval ×{e0_period_mult}. |
| EN | ui.ft_VOLCANO_M_desc | Unlocks the Volcano rune: sold at the stall, usable in crafting. | Unlocks the Volcano rune: joins stall and merchant pools. |
| EN | ui.ft_VOLCANO_N1 | Double Eruption | Extra Lava Splash |
| EN | ui.ft_VOLCANO_N1_desc | Volcanoes throw 1 more lava splash per call. | Volcanoes throw {e0_value} more lava splash per eruption. |
| EN | ui.ft_WATER_K1_desc | Wet duration +8⁠%. | Wet duration {e0_pct} per rank. |
| EN | ui.ft_WATER_K2_desc | Water runes' damage +6⁠%. | Water runes' damage {e0_pct} per rank. |
| EN | ui.ft_WATER_K3_desc | Water runes' Water Pressure damage +15⁠%. | Water runes' Water Pressure damage {e0_pct} per rank. |
| EN | ui.ft_WATER_KEY_desc | Every water hit soaks and leaves a Conductive trail; water damage ×0.6. | Water hits apply Wet and leave a Conductive trail. Water damage ×{e1_factor}. |
| EN | ui.ft_WATER_N1_desc | Water discharge radius ×1.4. | Water decompression radius ×{e0_factor}. |
| EN | ui.ft_WATER_ROOT_desc | Unlocks the Water rune: sold at the stall, usable in crafting. | Unlocks the Water rune: joins stall and merchant pools. |
| EN | ui.ft_WIND_K1_desc | Wind runes' gather radius +6⁠%. | Wind runes' gather radius {e0_pct} per rank. |
| EN | ui.ft_WIND_K2_desc | Wind runes' damage +6⁠%. | Wind runes' damage {e0_pct} per rank. |
| EN | ui.ft_WIND_KEY_desc | Gather strength ×2; wind damage ×0.5. | Gather strength ×{e0_factor}. Wind damage ×{e1_factor}. |
| EN | ui.ft_WIND_M_desc | Unlocks the Wind rune: sold at the stall, usable in crafting. | Unlocks the Wind rune: joins stall and merchant pools. |
| EN | ui.ft_WIND_N1_desc | Enemies gathered by wind count as Wet for 1 s. | Enemies pulled by Wind become Wet for {e0_wet_s} s. |
| EN | ui.ft_kind_keystone | Keystone — one per arm | Keystone |
| EN | ui.ft_one_per_run | One new mechanic between runs | Unlock one new mechanic between runs |
| EN | ui.ft_percentage_points | — | {n} percentage points |
| EN | ui.ft_reset | Reset | Refund Power Ranks |
| EN | ui.inspect_l_speed | Speed | Speed (tiles/s) |
| EN | ui.inspect_status_haste | — | haste |
| EN | ui.key_speed5 | Speed 5× | Speed 5× (when unlocked) |
| EN | ui.ledger_poi_cave | Mystery Cave | Mysterious Cave |
| EN | ui.ledger_poi_runestone | Holy Rune Stone | Sacred Rune Stone |
| EN | ui.merchant_charm_seller | Charm Seller | Rune Seller |
| EN | ui.merchant_join_full | The castle has room for two merchants | The castle has room for {n} merchants |
| EN | ui.merchant_keeper_line | Buy only one artifact. The Keeper leaves after a purchase or when you leave. | Buy one artifact. The Keeper leaves after a purchase, when you leave, or in {n} waves. |
| EN | ui.merchant_mint_title | Mint | Mint · {left} left |
| EN | ui.merchant_v2_relic_dealer | Relic Dealer | Artifact Dealer |
| EN | ui.msg_load_failed | Cannot load: {why}. | Could not load the saved game. |
| EN | ui.msg_nothing_to_save | The castle has fallen — nothing to save. | This run has ended. Nothing to save. |
| EN | ui.msg_saved | Game saved (wave {n} cleared). | Game saved. |
| EN | ui.msg_tower_cap | Single Crown: at most {n} towers this run | Tower limit reached: {n} this run. |
| EN | ui.pack_discard_question | Keep nothing from this paid pack? The purchase will not be refunded. | Keep nothing from this pack? |
| EN | ui.pending_effect_after_craft | Pending — its effect is shown after crafting. | Pending |
| EN | ui.probe_no_mana | Wisp stopped — not enough mana. | Scout wisp stopped. Not enough mana. |
| EN | ui.run_end_victory | Map completed | Run completed |
| EN | ui.set_defaults | Restore defaults | Restore this tab’s defaults |
| EN | ui.set_game_log | Game log and telemetry | Game log and play data |
| EN | ui.set_introductions | Introductions | First-sighting introductions |
| EN | ui.set_pause_unfocused | Pause when the window loses focus | Pause the wave when the window loses focus |
| EN | ui.set_reset_profile_confirm | Click again to erase all progress | Click again to erase this profile |
| EN | ui.set_upscale | Upscaling | Upscaling (FSR) |
| EN | ui.structure_cave_collapse | The cave collapsed. The bag is lost. | The cave collapsed. The bag is gone. |
| EN | ui.structure_chest_merchant | Merchant Case | Mystery Chest |
| EN | ui.structure_chest_sealed | Sealed Coffer | Mystery Chest |
| EN | ui.structure_chest_supply | Supply Chest | Mystery Chest |
| EN | ui.structure_curse_risk | May give a curse | — |
| EN | ui.structure_descend_risk | — | Descend to depth {n} · curse risk |
| EN | ui.structure_forge_dismantled | Recovered {body} G{grade} intact into the armory. | Recovered {body} G{grade} into the armory. Any socketed rune returned to your bag. |
| EN | ui.structure_no_targets | No eligible targets | Nothing to use here |
| EN | ui.structure_pick_rune | A normal rune | Rune |
| EN | ui.structure_reward_artifact_token | Ancient relic | Ancient relic offer |
| EN | ui.support_clock_dwell | Build-up: starts after {start} s, peaks after {max} s | Build-up from ×{start} to ×{max} over {ramp} s |
| EN | ui.support_clock_threshold | Active below {pct}% health | Active only on enemies below {pct}% HP |
| EN | ui.tut_buy_rune_body | Buy the marked grade-one Fire rune with Mana. | Buy the marked G1 Fire rune with Mana. |
| EN | ui.tut_graft_body | Place Fire II in the center. Drop Ice I on Burn, pick its ability, then press Craft. | Place the G2 Fire rune in the center. Drop G1 Ice on Burn, choose its ability, then Craft. |
| EN | ui.v3_seal_desc_castle15 | Fragile Castle: the castle starts this map with 15 HP. | Sets castle base max HP to 15 for this map. |
| EN | ui.v3_seal_desc_double_champion | Double Champion: 2 champions march from every camp. | Each camp sends 2 champions on its final attack. Linked camps send 1 each. |
| EN | ui.v3_seal_desc_fast_swarm | Fast Swarm: runners appear at 2× weight in opening waves. | Fast Swarm doubles runner weight. |
| EN | ui.v3_seal_desc_shield_escort | Shielded Escort: 2 shielded soldiers beside each champion. | Champions get 2 shielded escorts. Camps that lack shielded soldiers send regular escorts. |
| TR | runes.hive.abilities.mother_hive.desc | Kovan ayakta kaldıkça böcekler %{mother_speed_pct} daha hızlı ısırır. | Kovan ayaktayken böcekler ısırıklar arasında %{mother_speed_pct} daha az bekler. |
| TR | runes.light.abilities.dazzle.desc | Düşmana {blind_dur} sn Kamaşma uygular. Kontrol direncini {op_blind_control_resist_down_pct} puan, hareket hızını en çok %{op_blind_slow_pct} düşürür. | Işık isabetleri {blind_dur} sn Kamaşma uygular, kontrol direncini düşürür ve düşmanı en çok %{op_blind_slow_pct_pct} yavaşlatır. |
| TR | runes.poison.abilities.corrosion.desc | Bu Zehir’in her yığını düşmanın zırhından %{acid_shred_pct} eritir; yığınların süresi doldukça zırh geri gelir. | Her Zehir yığını, süresi dolana kadar zırhı {acid_shred_pct} yüzde puan azaltır. |
| TR | runes.poison.abilities.corrosion.short | Her Zehir yığını zırhtan %{acid_shred_pct} eritir | Her Zehir yığını zırhı {acid_shred_pct} yüzde puan azaltır |
| TR | status_ops.frozen | frozen | donma |
| TR | status_ops.ramp | ramp | kızışma |
| TR | templates.op_area_status | {radius} kare içindeki düşmanlara {status} uygular. | {radius} karo içindeki düşmanlara {status} uygular. |
| TR | templates.op_aura | {dur} sn'lik {radius} karoluk komuta alanı: içindeki birimler %{pct} hızlı saldırır. | {dur} sn'lik {radius} karoluk komuta alanı: içindeki birimler saldırılar arasında %{pct} daha az bekler. |
| TR | templates.op_mother |  Böcekler %{pct} hızlı ısırır. |  Böcekler ısırıklar arasında %{pct} daha az bekler. |
| TR | templates.op_scattered_impacts | {spread} kare içinde gücün %{pct} kadarıyla {count} gecikmeli darbe saçar. | {spread} karo içinde gücün %{pct} kadarıyla {count} gecikmeli darbe saçar. |
| TR | templates.op_shred | Zırhı {dur} sn boyunca %{pct} azaltır. | Zırhı {dur} sn boyunca {pct} yüzde puan azaltır. |
| TR | templates.op_tf_echo | Ölümde {range} kare içinde en çok {n} hedefe taze durum uygular. | Ölümde {range} karo içinde en çok {n} hedefe taze durum uygular. |
| TR | templates.op_tf_rupture | tam yoğunlukta ya da her {n} geçerli konak olayında {damage} {element} hasarıyla yırtılır | tam yoğunlukta {damage} {element} hasarıyla yırtılır |
| TR | templates.op_trailing | Hedef {dur} sn boyunca yürüdükçe kesintisiz yanan şerit bırakır; dururken veya donmuşken altındaki ateş yenilenir. Her parça {dur} sn sürer. Her saniye: {effects} | Yürüdükçe iz bırakır, dururken veya donmuşken izi yeniler. Her parça {dur} sn sürer. {effects} |
| TR | templates.op_traveling_wave | Yönlü dalga {length} kare ilerler ve gücün %{pct} kadarını taşır. | Yönlü dalga {length} karo ilerler ve gücün %{pct} kadarını taşır. |
| TR | templates.story_charge | Tek düşmanda {n} Elektrik temasında boşalma | Tek düşmanda {n} Yük yığınında boşalma |
| TR | ui.artifact_E02_desc | Her kulede uygun aşı tetiklemelerinden her {echo_every}. olanı, hedef hayatta kalırsa ve olay bütçesi izin verirse bir kez tekrarlanır. Her aşı olay bağlamı başına bir kez sayılır ve bir tekrar yeni bir tekrar başlatamaz. | Her {echo_every} uygun aşı tetiklemesinde sonuncusu, hedef hâlâ hayattaysa bir kez tekrarlanır. |
| TR | ui.artifact_E02_short | Her {echo_every}. uygun aşı tetiklemesi tekrarlanır | Her {echo_every} uygun aşı tetiklemesinde bir tekrar |
| TR | ui.artifact_L01_desc | Her yeni Zehir yığını ayrıca {poison_chill} Soğuk ekler; temel eşik {cold_threshold}, Donma süresi {cold_freeze_s} sn’dir. Zehir {poison_cap_bonus} yığın daha taşır ve tüm Donma eşikleri {freeze_threshold_bonus} artar. | Kazanılan her Zehir yığını {poison_chill} Soğuk ekler (temel eşik {cold_threshold}, Donma {cold_freeze_s} sn). Zehir {poison_cap_bonus} yığın fazla taşır. Soğuk eşikleri +{freeze_threshold_bonus}. |
| TR | ui.artifact_L02_desc | Soğuk uygulamaları ×{chill_cold_mult} katı yığın ekler. Tek istisna, sabit yığın sayısı taşıyan aktarımlardır. | Soğuk uygulamaları ×{chill_cold_mult} yığın ekler. Kopyalanan Soğuk yığın sayısını korur. |
| TR | ui.artifact_L04_desc | Yanma, Zehir, Soğuk, Yük ve Kanama, hasar ya da eşik hesabında hedefteki etkin yığınları ve Kanama yoğunluğunu birlikte sayar. Bir etkinin yine de kendi yığını olmalıdır ve varsa kendi sınırı geçerlidir. | Yanma, Zehir, Soğuk, Yük ve Kanama hedefin etkin yığınlarını ve ek Kanama yoğunluğunu ortak sayar. Her biri kendi yığınını gerektirir. Hasar sınırı korunur. |
| TR | ui.artifact_L05_desc | Uygun etkin bir durumla ölen düşman, {garden_dur} sn boyunca {garden_radius} karo yarıçapında bir alan bırakır; alan bu durumlardan birini aşıları olmadan yeniden uygular. Eserle kopyalanmış bir durumla ölen düşman alan bırakmaz. | Etkin durumla ölen düşman {garden_radius} karo yarıçapında, {garden_dur} sn süren bir alan bırakabilir. Alan düşmanın rastgele bir durumunu aşısız uygular. Eserle kopyalanan durumlar alanı engeller. |
| TR | ui.artifact_V3S_ASH_RITE_desc | Yanmayla ölen düşman + 2 mana. | Yanmayla ölen düşmanlar +{mana} mana verir. |
| TR | ui.artifact_V3S_ASH_RITE_short | Yanmayla ölen düşman + 2 mana | Yanmayla ölen düşmanlar +{mana} mana verir |
| TR | ui.artifact_V3S_BLOOD_OATH_desc | Kale 12 can; bütün hasar × 1,3. | Kalenin temel canı {castle_hp}. Kule hasarı ×{damage_mult}. |
| TR | ui.artifact_V3S_BLOOD_OATH_short | Kale 12 can | Kalenin temel canı {castle_hp}. Kule hasarı ×{damage_mult} |
| TR | ui.artifact_V3S_CROWD_desc | Kule fiyatı × 1,08 büyür; kuleler × 0,85 hasar. | Gövde fiyatı her alımda ×{growth} büyür. Kuleler ×{damage_mult} hasar verir. |
| TR | ui.artifact_V3S_CROWD_short | Kule fiyatı × 1,08 büyür | Gövde fiyatı her alımda ×{growth} büyür. Kuleler ×{damage_mult} hasar verir |
| TR | ui.artifact_V3S_CRYSTAL_HEART_desc | Her haritada bir ek mana kristali. | Her haritada {extra_crystals} ek mana kristali. |
| TR | ui.artifact_V3S_CRYSTAL_HEART_short | Her haritada bir ek mana kristali | Her haritada {extra_crystals} ek mana kristali |
| TR | ui.artifact_V3S_DEEP_ROOT_desc | Bu koşu aşı derinliği tavanın + 1 üstüne çıkar. | Aşı derinliği sınırını {depth_add} aşabilir. |
| TR | ui.artifact_V3S_DEEP_ROOT_short | Bu koşu aşı derinliği tavanın + 1 üstüne çıkar | Aşı derinliği sınırını {depth_add} aşabilir |
| TR | ui.artifact_V3S_EARLY_MASTER_desc | Her haritada ilk kulen G2 gövde ve G2 rünle başlar. | Her haritadaki ilk kulenin gövdesi ve rünü takılıyken G{grade}’ye yükselir. |
| TR | ui.artifact_V3S_EARLY_MASTER_short | Her haritada ilk kulen G2 gövde ve G2 rünle başlar | İlk kule: takılı gövde ve rün G{grade}’ye kadar |
| TR | ui.artifact_V3S_FLAME_CHAIN_desc | Sekme isabetleri 1 yanma yığını uygular. | Sekme isabetleri {burn_stacks} Yanma yığını ekler. |
| TR | ui.artifact_V3S_FLAME_CHAIN_short | Sekme isabetleri 1 yanma yığını uygular | Sekme isabetleri {burn_stacks} Yanma yığını ekler |
| TR | ui.artifact_V3S_HEIGHTS_desc | Her haritada + 2 yükselti hücresi; yükseltide + 2 menzil. | Her haritada {high_cells} ek yükselti karosu. Yükseltide menzil +{range_add}. |
| TR | ui.artifact_V3S_HEIGHTS_short | Her haritada + 2 yükselti hücresi | Her haritada {high_cells} ek yükselti karosu. Yükseltide menzil +{range_add} |
| TR | ui.artifact_V3S_ICE_HEART_desc | Donma eşiği − 2; soğuk × 2 sürer. | Soğuk ve Yük eşikleri en çok {threshold_reduction} düşer. Soğuk ×{cold_duration_mult} uzun sürer. |
| TR | ui.artifact_V3S_ICE_HEART_short | Donma eşiği − 2 | Eşikler en çok −{threshold_reduction}. Soğuk süresi ×{cold_duration_mult} |
| TR | ui.artifact_V3S_METEOR_CALLER_desc | Her harita bir G2 meteor rünüyle başlar; meteor × 0,8 sürede düşer. | Her haritada bir G{grade} Meteor rünü al. Meteor kuleleri ×{attack_speed_mult} hızla saldırır. |
| TR | ui.artifact_V3S_METEOR_CALLER_short | Her harita bir G2 meteor rünüyle başlar | Harita başına G{grade} Meteor. Meteor hızı ×{attack_speed_mult} |
| TR | ui.artifact_V3S_POISON_MASTER_desc | Zehir + 4 yığın; zehir tiki × 0,8. | Zehir {extra_stacks} yığın fazla taşır. Zehir tikleri ×{damage_mult} hasar verir. |
| TR | ui.artifact_V3S_POISON_MASTER_short | Zehir + 4 yığın | Zehir {extra_stacks} yığın fazla taşır. Zehir tikleri ×{damage_mult} hasar verir |
| TR | ui.artifact_V3S_STORM_SEED_desc | Elektrik + 3 sekme; sekme gücü kaybı × 1,2. | Zincir ve gövde sekmeleri {extra_bounces} artar. Zincirin sekme başına güç kaybı ×{loss_mult}. |
| TR | ui.artifact_V3S_STORM_SEED_short | Elektrik + 3 sekme | +{extra_bounces} sekme. Zincir güç kaybı ×{loss_mult} |
| TR | ui.artifact_V3S_SUPPORT_RING_desc | Destek gövdeleri taş tutmaz; en çok 2 destek. | Destek gövdeleri taş tutmaz. En çok {support_limit} destek kulesi yerleştir. |
| TR | ui.artifact_V3S_SUPPORT_RING_short | Destek gövdeleri taş tutmaz | Destek gövdeleri taş tutmaz. En çok {support_limit} destek kulesi yerleştir |
| TR | ui.artifact_V3S_THREE_OATH_desc | En çok 3 kule; her biri × 1,8 hasar. | En çok {tower_limit} kule. Her biri ×{damage_mult} hasar verir. |
| TR | ui.artifact_V3S_THREE_OATH_short | En çok 3 kule | En çok {tower_limit} kule. Her biri ×{damage_mult} hasar verir |
| TR | ui.artifact_V3S_TRADER_desc | Kaleye +1 tüccar yerleşebilir; ilk 3 tüccarı kaleye eklemek ücretsiz. | Kale tüccar kapasitesi +{capacity}. İlk {free_recruits} yerleştirme ücretsiz. |
| TR | ui.artifact_V3S_TRADER_short | Kaleye +1 tüccar, 3 ücretsiz davet | Kale tüccar kapasitesi +{capacity}. İlk {free_recruits} yerleştirme ücretsiz |
| TR | ui.artifact_V3S_WET_GROUND_desc | Yolun ilk 8 karosu kalıcı ıslak alandır. | Her kamp yolunun ilk {tiles} karosu ıslak kalır. |
| TR | ui.artifact_V3S_WET_GROUND_short | Yolun ilk 8 karosu kalıcı ıslak alandır | Her kamp yolunun ilk {tiles} karosu ıslak kalır |
| TR | ui.artifact_V3_BARE_TARGET_desc | Zırhı 0'a inen düşman × 1,25 alır. | Zırhsız düşmanlar ×{mult} hasar alır. |
| TR | ui.artifact_V3_BARE_TARGET_short | Zırhı 0'a inen düşman × 1,25 alır | Zırhsız düşmanlar ×{mult} hasar alır |
| TR | ui.artifact_V3_BLIND_AIM_desc | Kamaşmış düşman × 1,25 hasar alır. | Doğrudan isabetler kamaşmış düşmanlara ×{mult} hasar verir. |
| TR | ui.artifact_V3_BLIND_AIM_short | Kamaşmış düşman × 1,25 hasar alır | Doğrudan isabetler kamaşmış düşmanlara ×{mult} hasar verir |
| TR | ui.artifact_V3_BLOOD_MOON_desc | Kanama hasarı × 1,25. | Kanama tikleri ×{damage_mult} hasar verir. |
| TR | ui.artifact_V3_BLOOD_MOON_short | Kanama hasarı × 1,25 | Kanama tikleri ×{damage_mult} hasar verir |
| TR | ui.artifact_V3_BOILING_LAVA_desc | Lav birikintisi × 1,5 sürer. | Lav havuzları ×{duration_mult} uzun sürer. |
| TR | ui.artifact_V3_BOILING_LAVA_short | Lav birikintisi × 1,5 sürer | Lav havuzları ×{duration_mult} uzun sürer |
| TR | ui.artifact_V3_BOUNCE_MASTER_desc | Bütün sekmeler + 2. | Rün zincirleri ve gövde sekmeleri {extra_bounces} kez daha seker. |
| TR | ui.artifact_V3_BOUNCE_MASTER_short | Bütün sekmeler + 2 | Rün zincirleri ve gövde sekmeleri {extra_bounces} kez daha seker |
| TR | ui.artifact_V3_BRITTLE_ICE_desc | Donmuş düşman ilk isabetten × 2 alır, donma biter. | Donmuş düşmana ilk doğrudan isabet ×{mult} hasar verir ve donmayı çözer. |
| TR | ui.artifact_V3_BRITTLE_ICE_short | Donmuş düşman ilk isabetten × 2 alır, donma biter | Donmuş düşmana ilk doğrudan isabet ×{mult} hasar verir ve donmayı çözer |
| TR | ui.artifact_V3_DEEP_WOUND_desc | Yanma, zehir ve kanama + 2 yığın taşır. | Zamanla hasar etkileri {extra_stacks} yığın fazla taşır. |
| TR | ui.artifact_V3_DEEP_WOUND_short | Yanma, zehir ve kanama + 2 yığın taşır | Zamanla hasar etkileri {extra_stacks} yığın fazla taşır |
| TR | ui.artifact_V3_DOCK_MASTER_desc | Su üstündeki kuleler + % 10 hasar, ıslatma × 2 sürer. | Su üstündeki kuleler ×{mult} hasar verir. Uyguladıkları Islaklık ×{wet_mult} uzun sürer. |
| TR | ui.artifact_V3_DOCK_MASTER_short | Su üstündeki kuleler + % 10 hasar, ıslatma × 2 sürer | Su üstünde: hasar ×{mult}, Islaklık süresi ×{wet_mult} |
| TR | ui.artifact_V3_ECHO_ARC_desc | Son sekme ilk hedefe geri seker. | Son sekme ilk hedefi bir sonraki sekmenin gücüyle tekrar vurur. |
| TR | ui.artifact_V3_ECHO_ARC_short | Son sekme ilk hedefe geri seker | Son sekme ilk hedefi bir sonraki sekmenin gücüyle tekrar vurur |
| TR | ui.artifact_V3_FAST_TICK_desc | Bütün tikler × 1,5 sık işler. | Zamanla hasar tikleri ×{tick_rate_mult} sık işler. |
| TR | ui.artifact_V3_FAST_TICK_short | Bütün tikler × 1,5 sık işler | Zamanla hasar tikleri ×{tick_rate_mult} sık işler |
| TR | ui.artifact_V3_FLOOD_BED_desc | Islaklık × 2 sürer. | Islaklık ×{duration_mult} uzun sürer. |
| TR | ui.artifact_V3_FLOOD_BED_short | Islaklık × 2 sürer | Islaklık ×{duration_mult} uzun sürer |
| TR | ui.artifact_V3_GROUNDING_desc | Islak düşmana elektrik isabeti × 1,5. | Doğrudan Elektrik isabetleri ıslak düşmanlara ×{mult} hasar verir. |
| TR | ui.artifact_V3_GROUNDING_short | Islak düşmana elektrik isabeti × 1,5 | Doğrudan Elektrik isabetleri ıslak düşmanlara ×{mult} hasar verir |
| TR | ui.artifact_V3_GROWING_FIELD_desc | Zemin alanları her saniye % 15 büyür (en çok × 1,6). | Zemin alanları saniyede ilk yarıçapının %{per_s_pct} kadarıyla, en çok ×{cap} büyür. |
| TR | ui.artifact_V3_GROWING_FIELD_short | Zemin alanları her saniye % 15 büyür (en çok × 1,6) | Alan yarıçapı saniyede +%{per_s_pct}, en çok ×{cap} |
| TR | ui.artifact_V3_HEAVY_HAMMER_desc | Kuşatma gövdelerinin her 3. saldırısı 1 karoda 0,5 sn sersemletir. | Her {every} kuşatma saldırısında {radius} karo içindeki düşmanları {stun_s} sn sersemlet. |
| TR | ui.artifact_V3_HEAVY_HAMMER_short | Kuşatma gövdelerinin her 3 | Her {every} kuşatma saldırısında: {radius} karoda {stun_s} sn sersemletme |
| TR | ui.artifact_V3_HIGH_TOWER_desc | Yükseltideki kuleler + % 20 hasar. | Yükseltideki kuleler ×{mult} hasar verir. |
| TR | ui.artifact_V3_HIGH_TOWER_name | Yüksek Burç | Yüksek Kule |
| TR | ui.artifact_V3_HIGH_TOWER_short | Yükseltideki kuleler + % 20 hasar | Yükseltideki kuleler ×{mult} hasar verir |
| TR | ui.artifact_V3_HOT_GROUND_desc | Zemin alanındaki düşman × 1,2 hasar alır. | Zemin alanındaki düşmanlar ×{mult} hasar alır. |
| TR | ui.artifact_V3_HOT_GROUND_short | Zemin alanındaki düşman × 1,2 hasar alır | Zemin alanındaki düşmanlar ×{mult} hasar alır |
| TR | ui.artifact_V3_MASTER_GRAFTER_desc | Aşı ve birleştirme ücretleri − % 30. | Aşı, rün ve gövde birleştirme ücretleri ×{mult}. |
| TR | ui.artifact_V3_MASTER_GRAFTER_short | Aşı ve birleştirme ücretleri − % 30 | Aşı, rün ve gövde birleştirme ücretleri ×{mult} |
| TR | ui.artifact_V3_PIERCING_LIGHT_desc | Işın ve delme + 1 hedef. | Delen rün isabetleri ve kule atışları {extra_targets} hedef daha deler. |
| TR | ui.artifact_V3_PIERCING_LIGHT_short | Işın ve delme + 1 hedef | Delen rün isabetleri ve kule atışları {extra_targets} hedef daha deler |
| TR | ui.artifact_V3_POISON_TRAIL_desc | Zehirli düşman 2 sn arkasında zehir izi bırakır. | Zehirli düşmanlar Zehri yeniden uygulayan, {trail_s} sn süren bir iz bırakır. |
| TR | ui.artifact_V3_POISON_TRAIL_short | Zehirli düşman 2 sn arkasında zehir izi bırakır | Zehirli düşmanlar Zehri yeniden uygulayan, {trail_s} sn süren bir iz bırakır |
| TR | ui.artifact_V3_QUEEN_BEE_desc | Kovan + 2 böcek. | Kovanlar en çok {add} böcek fazla taşır. |
| TR | ui.artifact_V3_QUEEN_BEE_short | Kovan + 2 böcek | Kovanlar en çok {add} böcek fazla taşır |
| TR | ui.artifact_V3_ROCK_BREAKER_desc | Zırh aşındırma × 1,5. | Zırh aşınması ×{potency_mult}. |
| TR | ui.artifact_V3_ROCK_BREAKER_short | Zırh aşındırma × 1,5 | Zırh aşınması ×{potency_mult} |
| TR | ui.artifact_V3_SPOILS_desc | Şampiyon para ödülü × 2. | Şampiyon mana ve taş ödülleri ×{mult}. |
| TR | ui.artifact_V3_SPOILS_short | Şampiyon para ödülü × 2 | Şampiyon mana ve taş ödülleri ×{mult} |
| TR | ui.artifact_V3_STAR_RAIN_desc | Meteor × 0,75 sürede düşer. | Meteor kuleleri ×{attack_speed_mult} hızla saldırır. |
| TR | ui.artifact_V3_STAR_RAIN_short | Meteor × 0,75 sürede düşer | Meteor kuleleri ×{attack_speed_mult} hızla saldırır |
| TR | ui.artifact_V3_STEAM_desc | Islak düşmana ateş isabeti ıslaklığı tüketir: 1 karo buhar patlaması + 1 yanma. | Ateş isabeti Islaklığı tüketir, {radius} karo içinde aynı hasarı verir ve {burn_stacks} Yanma yığını ekler. |
| TR | ui.artifact_V3_STEAM_name | Buharlaşma | Buhar |
| TR | ui.artifact_V3_STEAM_short | Ateş, Islaklığı tüketip 1 karo buhar patlaması ve Yanma verir | Islaklığa Ateş: {radius} karoda patlama + {burn_stacks} Yanma |
| TR | ui.artifact_V3_STONE_GIANT_desc | Golem canı × 1,5, darbesi × 1,25. | Golem canı ×{hp_mult}, darbe hasarı ×{damage_mult}. |
| TR | ui.artifact_V3_STONE_GIANT_short | Golem canı × 1,5, darbesi × 1,25 | Golem canı ×{hp_mult}, darbe hasarı ×{damage_mult} |
| TR | ui.artifact_V3_STORM_CLOUD_desc | Rüzgârın topladığı düşmanlar 2 sn iletken sayılır. | Rüzgârın çektiği düşmanlar {s} sn Islak ve İletken olur. |
| TR | ui.artifact_V3_STORM_CLOUD_short | Rüzgârın topladığı düşmanlar 2 sn iletken sayılır | Rüzgârın çektiği düşmanlar {s} sn Islak ve İletken olur |
| TR | ui.artifact_V3_WIDE_RINGS_desc | Bütün alanlar ve patlamalar × 1,4 büyük. | Alan ve zemin alanı yarıçapları ×{radius_mult} genişler. |
| TR | ui.artifact_V3_WIDE_RINGS_short | Bütün alanlar ve patlamalar × 1,4 büyük | Alan ve zemin alanı yarıçapları ×{radius_mult} genişler |
| TR | ui.artifact_XUT04_desc | Menzili yolun ayrı kesimlerine değen kule, ilk kesimde vurduğu düşmanları işaretler. Kule, aynı düşmanlara menzilindeki sonraki kesimlerde ×{hit} hasar verir. | Menzili yolun ayrı kesimlerine değen kule, ilk kesimde vurduğu düşmanlara sonraki kesimlerde ×{hit} hasar verir. |
| TR | ui.artifact_XUT23_desc | Diğer tüm kuleler en az {far_tiles} karo uzaktaysa kulenin rün gücü ×{far}, {near_tiles} karo içinde bir kule varsa ×{near} olur. | Diğer tüm kuleler en az {far_tiles} karo uzaktaysa güç ×{far}, biri {near_tiles} karo içindeyse ×{near}. |
| TR | ui.artifact_XUT23_short | Yalnız kule güçlenir, komşulu kule zayıflar | Uzak kuleler güçlenir. Yakın komşular gücü düşürür |
| TR | ui.bz3_chest_curse | %{pct} lanetli kart olasılığı | %{pct} olasılıkla bir kart lanetli çıkar |
| TR | ui.bz3_chest_min_rarity | En az {rarity} | Nadirlik aralığı: {band} |
| TR | ui.bz3_merchant_packer | Paketçi | Paket Tüccarı |
| TR | ui.bz3_remove_badge_tip | Tezgâhtan kaldır | — |
| TR | ui.bz3_replace_banner | Değiştirilecek kartı seç: {name} | {name} için yer aç: bir tüccarı çıkar |
| TR | ui.bz4_castle_towers | Kale Kuleleri | Kale Tezgâhı |
| TR | ui.bz4_dismantle_name | Kule sök | Kuleyi sök, gövdeyi ve rünü geri al |
| TR | ui.bz4_exchange_name | {n} mana → 1 taş | {n} mana → 1 mana taşı |
| TR | ui.bz4_heal_name | Kaleyi onar +{n} | Kaleyi onar +{n} can |
| TR | ui.bz4_merchant_packer | Paketçi | Paket Tüccarı |
| TR | ui.bz4_rate | Kur {n} | Kur {n} mana → 1 mana taşı |
| TR | ui.camp_attacking | Saldırıyor | Şimdi gönderiyor |
| TR | ui.camp_waiting | Bekliyor | Henüz gönderilmedi |
| TR | ui.camp_waves_n | {n} dalga | {n} dalga kaldı |
| TR | ui.campaign_boss | Boss | Şampiyon |
| TR | ui.campaign_boss_retry | Şampiyon kaçtı. Kampı temizlemek için onu yen ve dalgayı tamamla. | Şampiyon kaçtı. Kampı temizlemek için dalgayı tekrar oyna ve şampiyonu yen. |
| TR | ui.details_tab_run | Koşu boyunca | Bu haritada |
| TR | ui.director_attacks_left | {n} saldırı kaldı | {n} dalga kaldı |
| TR | ui.dmg_report_run | Koşu boyunca | Bu haritada |
| TR | ui.enemy_mage_role | Davul · Yandaşları hızlandırır | Davulcu · Yandaşları hızlandırır |
| TR | ui.enemy_portal_desc | Ölünce iki geçit açar: ilk geçide gelen düşmanlar yolda {ahead} karo ileriden çıkar. Geçitler {duration} sn sürer. | Ölünce {duration} sn süren bir geçit çifti açar. Girişe gelen düşmanlar yolun {ahead} karo ilerisinden çıkar. |
| TR | ui.enemy_shielded_desc | {shield} canlı bir kalkan taşır. Kalkan kırılana kadar canı azalmaz ve durum etkileri tutmaz. | {shield} canlı kalkan taşır. Kalkan ayaktayken canı azalmaz ve olumsuz durumlar tutmaz. |
| TR | ui.enemy_support_desc | {radius} karo içindeki düşmanları saniyede canlarının %{regen} kadarı iyileştirir ve onlara %{armor} zırh verir. | {radius} karo içindeki düşmanları saniyede azami canlarının %{regen} kadarıyla iyileştirir ve zırhlarına {armor} yüzde puan ekler. |
| TR | ui.ev3_ev_thief_c0 | Cezalandır | Ganimetini al |
| TR | ui.ev3_ev_thief_debt_c1 | Altınları say | Mana taşlarını al |
| TR | ui.ev3_fx_castle_temp | Bu harita kale canı +{n} | Bu harita kale azami canı +{n} |
| TR | ui.ev3_fx_cursed_card | içinden lanetli kart | lanetli bir kart |
| TR | ui.ev3_fx_exchange_rate | Dövizci kuru {n} mana | Dövizci kuru değişimi {n} mana |
| TR | ui.ev3_fx_merchant_chest | Bedava {what} | {what} |
| TR | ui.ev3_fx_resident_capacity | Kaleye +{n} tüccar yerleşebilir | Bu koşuda kale tüccar kapasitesi +{n} |
| TR | ui.ev3_maybe | Olası: {what} | Sonra olası: {what} |
| TR | ui.ev3_out_cursed_treasure_1_1 | Yalnız lanet | Yalnız bir lanet (2 harita) |
| TR | ui.ft_AXIS_AREA_E1_desc | Bütün alan yarıçapı +⁠%⁠4. Bütün zemin alanı yarıçapı +⁠%⁠4. | Bütün alan yarıçapı {e0_pct} derece başına. Bütün zemin alanı yarıçapı {e1_pct} derece başına. |
| TR | ui.ft_AXIS_AREA_E2 | Alan Süresi | Zemin Alanı Süresi |
| TR | ui.ft_AXIS_AREA_E2_desc | Bütün zemin alanı süresi +⁠%⁠5. | Bütün zemin alanı süresi {e0_pct} derece başına. |
| TR | ui.ft_AXIS_CHAIN_E1_desc | Bütün sekme ve delme gücü +⁠%⁠4. | Bütün sekme ve delme gücü {e0_pct} derece başına. |
| TR | ui.ft_AXIS_CHAIN_E2_desc | Delici kulelerin mermisi delip geçtiği hedef sayısı +1. Delen rün vuruşları +1 hedefi daha deler. | Rünlerin ve gövdelerin delip geçtiği hedef sayısı {e0_flat} derece başına. |
| TR | ui.ft_AXIS_CONDUCT_E1_desc | Elektrik vuruşlarının ıslak düşmanlara hasarı +⁠%⁠6. | Elektrik vuruşlarının ıslak düşmanlara hasarı {e0_pct} derece başına. |
| TR | ui.ft_AXIS_CONDUCT_E2_desc | İletkenlik süresi +⁠%⁠8. | İletkenlik süresi {e0_pct} derece başına. |
| TR | ui.ft_AXIS_CONTROL_E1_desc | Bütün durum süreleri +⁠%⁠4. | Süreli durum etkilerinin süresi {e0_pct} derece başına. |
| TR | ui.ft_AXIS_CONTROL_E2_desc | Yavaşlatma gücü +⁠%⁠3. | Yavaşlatma gücü {e0_pct} derece başına. |
| TR | ui.ft_AXIS_TICK_E1_desc | Bütün tiklerin (yanma, zehir, kanama) hasarı +⁠%⁠4. | Bütün tiklerin (yanma, zehir, kanama) hasarı {e0_pct} derece başına. |
| TR | ui.ft_AXIS_TICK_E2_desc | Bütün tik süreleri +⁠%⁠5. | Bütün tik süreleri {e0_pct} derece başına. |
| TR | ui.ft_BLOOD_K1_desc | Kanama tikinin hasarı +⁠%⁠6. | Kanama tikinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_BLOOD_K2_desc | Kanama yoğunluğu +1. | Kanama yoğunluğu {e0_flat} derece başına. |
| TR | ui.ft_BLOOD_KEY_desc | Kanama yalnız düşman yürürken işler ama ×2 hasar verir. | Kanama doğal yürüyüşte işler ve ×{e1_factor} hasar verir. |
| TR | ui.ft_BLOOD_M_desc | Kan rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Kan rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_BLOOD_N1_desc | Yırtılma eşiği %25 düşer. | Yırtılma eşiği ×{e0_factor}. |
| TR | ui.ft_CRAFT_L1 | Birleştirme Ücreti | Rün Birleştirme Ücreti |
| TR | ui.ft_CRAFT_L1_desc | Rün birleştirme ücreti −⁠%⁠4. | Rün birleştirme ücreti {e0_pct} derece başına. |
| TR | ui.ft_CRAFT_L3_desc | Aşı ücreti −⁠%⁠3. | Aşı ücreti {e0_pct} derece başına. |
| TR | ui.ft_CRAFT_R2_desc | Kule gövdesi birleştirme ücreti −⁠%⁠4. | Kule gövdesi birleştirme ücreti {e0_pct} derece başına. |
| TR | ui.ft_ELECTRIC_K1_desc | Elektrik vuruşlarının hasarı +⁠%⁠6. | Elektrik vuruşlarının hasarı {e0_pct} derece başına. |
| TR | ui.ft_ELECTRIC_K2_desc | Elektrik vuruşlarının sekme gücü +⁠%⁠4. | Elektrik vuruşlarının sekme gücü {e0_pct} derece başına. |
| TR | ui.ft_ELECTRIC_K3_desc | Bütün sekme sayısı +1. | Bütün sekme sayısı {e0_flat} derece başına. |
| TR | ui.ft_ELECTRIC_KEY_desc | Sekme sayısı ×2; her sekmenin gücü %30 düşer. | Sekme sayısı ×{e0_factor}. Sekme başına aktarılan güç ×{e1_factor}. |
| TR | ui.ft_ELECTRIC_N1_desc | Elektriğin ilk sekmesi iki hedefe çatallanır. | Elektrik zincirinin ilk sekmesi {e0_targets} hedefe çatallanır. |
| TR | ui.ft_ELECTRIC_ROOT_desc | Elektrik rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Elektrik rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_EV_K1_desc | Her koşuya +25 mana fazla başlarsın. | Her koşuya {e0_flat} mana fazla başlarsın. |
| TR | ui.ft_EV_K2_desc | Kale her koşuya +1 canla fazla başlar. | Kale her koşuya {e0_flat} canla fazla başlar derece başına. |
| TR | ui.ft_EV_K3_desc | Her koşuya +2 taş fazla başlarsın. | Her koşuya {e0_flat} taş fazla başlarsın derece başına. |
| TR | ui.ft_EV_K4_desc | Kale mektuplarında +1 ek seçenek: kaynak topla. | Kale mektuplarında {e0_flat} ek seçenek: kaynak topla. |
| TR | ui.ft_EV_K5_desc | Her koşuya +25 mana fazla başlarsın. | Her koşuya {e0_flat} mana fazla başlarsın. |
| TR | ui.ft_EV_K6_desc | Kale her koşuya +1 canla fazla başlar. | Kale her koşuya {e0_flat} canla fazla başlar derece başına. |
| TR | ui.ft_EV_K7_desc | Başlangıç eseri seçiminde +1 yenileme. | Başlangıç eseri seçiminde {e0_flat} yenileme. |
| TR | ui.ft_EV_M5 | Elemental Araziler | Kül Toprağı |
| TR | ui.ft_EV_M5_desc | Haritalarda çıkabilir: kül toprağı, elemental araziler. | Kül toprağı açılır. Yanındaki zemin alanları ×{ash_duration} uzun sürer. |
| TR | ui.ft_EV_N1_desc | Şampiyonun eser teklifinde 1 kart daha. | Şampiyonun eser teklifinde {e0_value} kart daha. |
| TR | ui.ft_EV_N2_desc | Yükseltideki kuleler +1 menzil kazanır. | Yükseltideki kuleler +{e0_value} karo menzil kazanır. |
| TR | ui.ft_FIRE_K1_desc | Yanma tikinin hasarı +⁠%⁠6. | Yanma tikinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_FIRE_K2_desc | Yanma süresi +⁠%⁠6. | Yanma süresi {e0_pct} derece başına. |
| TR | ui.ft_FIRE_K3_desc | Yanma en çok yığın sayısı +1. | Yanma en çok yığın sayısı {e0_flat} derece başına. |
| TR | ui.ft_FIRE_KEY_desc | Yanma artık yığılmaz: tek yığın ×2,5 hasar verir. | Yanma en çok {e0_max_stacks} yığın tutar ve ×{e1_factor} hasar verir. |
| TR | ui.ft_FIRE_N1_desc | Yanan düşman ölünce 1 karo içindeki düşmanlara 2 yığın Yanma bulaşır. | Yanan düşman ölünce {e0_radius_tiles} karo içindeki düşmanlara {e0_stacks} Yanma yığınına kadar bulaştırır. |
| TR | ui.ft_FIRE_ROOT_desc | Ateş rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Ateş rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_GOLEM_K1_desc | Golem rünlerinin golem canı +⁠%⁠10. | Golem rünlerinin golem canı {e0_pct} derece başına. |
| TR | ui.ft_GOLEM_K2_desc | Golem rünlerinin hasarı +⁠%⁠6. | Golem rünlerinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_GOLEM_KEY_desc | Golem yolu tıkar; canı ×3, hasarı ×0,4. | Golemler düşmanların ilerleyişini engeller. Can ×{e1_factor}, hasar ×{e2_factor}. |
| TR | ui.ft_GOLEM_M_desc | Golem rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Golem rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_GOLEM_N1_desc | Golemin her 3. adımı 1,2 karo içini Yavaşlatır. | Golem yürüdüğü her {e0_every_steps} karoda {e0_radius_tiles} karo içini Yavaşlatır. |
| TR | ui.ft_HIVE_K1_desc | Kovan rünlerinin hasarı +⁠%⁠6. | Kovan rünlerinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_HIVE_K2_desc | Kovan +1 böcek daha çıkarır. | Kovan {e0_flat} böcek daha çıkarır derece başına. |
| TR | ui.ft_HIVE_KEY_desc | Kovan tek bir dev böcek çıkarır: canı ve ısırığı ×4. | Kovan {e0_count} dev böcek çıkarır. Can ×{e0_hp_mult}, ısırık ×{e0_dmg_mult}. |
| TR | ui.ft_HIVE_M_desc | Kovan rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Kovan rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_HIVE_N1_desc | Böcekler aynı hedefe saldırır ve ×1,3 hasar verir. | Kovan böcekleri aynı hedefe saldırır ve ×{e0_dmg_mult} hasar verir. |
| TR | ui.ft_ICE_K1_desc | Yavaşlatma gücü +⁠%⁠3. | Yavaşlatma gücü {e0_pct} derece başına. |
| TR | ui.ft_ICE_K2_desc | Buz vuruşlarının donma süresi +⁠%⁠8. | Buz vuruşlarının donma süresi {e0_pct} derece başına. |
| TR | ui.ft_ICE_K3_desc | Her buz isabeti +1 Soğuk yığını ekler. | Her buz isabeti {e0_flat} Soğuk yığını ekler. |
| TR | ui.ft_ICE_KEY_desc | Donma eşiği 3 Soğuk yığını düşer; donma süresi yarıya iner. | Donma eşiği en çok {e0_value} düşer. Donma süresi ×{e1_factor}. |
| TR | ui.ft_ICE_N1_desc | Donmuş düşman ölünce 3 buz parçası saçar; her biri isabetin yarısı kadar vurur. | Buz rününün dondurduğu düşman ölünce {e0_count} parça saçar. Her parça ×{e0_hit_mult} hasar verir. |
| TR | ui.ft_ICE_ROOT_desc | Buz rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Buz rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_LIGHT_K1_desc | Işık rünlerinin hasarı +⁠%⁠6. | Işık rünlerinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_LIGHT_K2_desc | Kamaşma süresi +⁠%⁠10. | Kamaşma süresi {e0_pct} derece başına. |
| TR | ui.ft_LIGHT_KEY_desc | Işın tek hedefi sonsuz deler; Kamaşma kalkar. | Işık delmesi, menzilinde hedef sayısıyla sınırlanmaz. Kamaşma kalkar. |
| TR | ui.ft_LIGHT_M_desc | Işık rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Işık rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_LIGHT_N1_desc | Işın her 4. saldırıda 3 ışına bölünür. | Her {e0_every} Işık saldırısında {e0_beams} ışın çıkar. |
| TR | ui.ft_MANA_K1_desc | Mana geliri +⁠%⁠8. | Rün dönüşümünden mana {e0_pct} derece başına. |
| TR | ui.ft_MANA_K2_desc | Mana rünlerinin hasarı +⁠%⁠6. | Mana rünlerinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_MANA_KEY_desc | Mana rünü her vuruşta 5 mana harcar ve ×2 hasar verir. | Mana rünü, {e0_mana_per_hit} mana harcayabildiği isabetlerde ×{e1_factor} hasar verir. |
| TR | ui.ft_MANA_M_desc | Mana rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Mana rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_MANA_N1_desc | Mana İşareti taşıyan düşman ölünce +3 mana. | Mana İşaretli düşman ölünce +{e0_value} mana. |
| TR | ui.ft_MERCHANT_ROOT_desc | Kule Tüccarı haritalarda gelebilir. | tower_merchant gezgin tüccarı haritalarda gelebilir. |
| TR | ui.ft_MERCH_K1_desc | Kaleye +1 tüccar yerleşebilir. | Bütün resident_capacity {e0_flat}. |
| TR | ui.ft_MERCH_K2_desc | Tüccarı kaleye ekleme fiyatı −⁠%⁠5. | Gezgin tüccar ürününü tezgâha ekleme fiyatı {e0_pct} derece başına. |
| TR | ui.ft_MERCH_K3_desc | Şampiyonlar +1 sandık bırakır. | Tüccarın vitrinine {e0_flat} sandık. |
| TR | ui.ft_MERCH_K4_desc | Kaleye +1 tüccar yerleşebilir. | Bütün resident_capacity {e0_flat}. |
| TR | ui.ft_MERCH_K5_desc | Bütün tüccar fiyatları −⁠%⁠2. | Bütün tüccar fiyatları {e0_pct} derece başına. |
| TR | ui.ft_MERCH_K6_desc | Kaleye +1 tüccar yerleşebilir. | Bütün resident_capacity {e0_flat}. |
| TR | ui.ft_MERCH_M1_desc | Rün Tüccarı haritalarda gelebilir. | rune_merchant gezgin tüccarı haritalarda gelebilir. |
| TR | ui.ft_MERCH_M3_desc | Dövizci haritalarda gelebilir. | money_changer gezgin tüccarı haritalarda gelebilir. |
| TR | ui.ft_MERCH_M4_desc | Kumarbaz haritalarda gelebilir. | gambler gezgin tüccarı haritalarda gelebilir. |
| TR | ui.ft_MERCH_M5_desc | Rahip haritalarda gelebilir. | priest gezgin tüccarı haritalarda gelebilir. |
| TR | ui.ft_MERCH_M6_desc | Demirci haritalarda gelebilir. | blacksmith gezgin tüccarı haritalarda gelebilir. |
| TR | ui.ft_MERCH_N1_desc | Her haritada bir gezgin tüccar daha gelir. | Her haritaya {e0_value} gezgin tüccar daha gelir. |
| TR | ui.ft_METEOR_K1 | Meteor Sıklığı | Meteor Aralığı |
| TR | ui.ft_METEOR_K1_desc | Meteor rünlerinin düşüş aralığı −⁠%⁠4. | Meteor rünlerinin düşüş aralığı {e0_pct} derece başına. |
| TR | ui.ft_METEOR_K2_desc | Meteor rünlerinin alan yarıçapı +⁠%⁠5. | Meteor rünlerinin alan yarıçapı {e0_pct} derece başına. |
| TR | ui.ft_METEOR_KEY_desc | Meteor en kalabalık noktaya düşer ve ×1,6 hasar verir. | Meteor en kalabalık noktayı hedefler ve ×{e1_factor} hasar verir. |
| TR | ui.ft_METEOR_M_desc | Meteor rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Meteor rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_METEOR_N1_desc | Meteor düştükten 1 sn sonra yarım hasarlı ikinci bir halka patlar. | Meteor düştükten {e0_delay_s} sn sonra ×{e0_dmg_mult} hasarlı bir halka patlar. |
| TR | ui.ft_POISON_K1_desc | Zehir tikinin hasarı +⁠%⁠6. | Zehir tikinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_POISON_K2_desc | Zehir en çok yığın sayısı +1. | Zehir en çok yığın sayısı {e0_flat} derece başına. |
| TR | ui.ft_POISON_KEY_desc | Zehir her yığında zırhı 0,02 Aşındırır; Zehir hasarı ×0,7. | Zehir yığın başına zırhı ek {e0_pp} aşındırır. Zehir hasarı ×{e1_factor}. |
| TR | ui.ft_POISON_M_desc | Zehir rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Zehir rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_POISON_N1_desc | Zehirli düşman ölünce Zehir yığınları yakındaki 2 düşmana geçer. | Zehirli düşman ölünce yığınları yakındaki {e0_targets} düşmana kadar geçer. Zehir tik hasarı ×{e0_tick_mult}. |
| TR | ui.ft_ROOT_desc | Rünler G3'e kadar birleşir, aşı derinliği 1 kat. Ağacın kökü: her şey buradan büyür. | Rünler G3'e kadar birleşir, aşı derinliği 1 kat. |
| TR | ui.ft_STONE_K1_desc | Aşındırma gücü +⁠%⁠8. | Aşındırma gücü {e0_pct} derece başına. |
| TR | ui.ft_STONE_K2 | Taş Kaya Parçası | Kaya Parçaları |
| TR | ui.ft_STONE_K2_desc | Taş isabeti +1 kaya parçası saçar. | Taş isabeti {e0_flat} kaya parçası saçar derece başına. |
| TR | ui.ft_STONE_KEY_desc | Taş isabeti 0,4 sn Sersemletir; taş kulesinin saldırı hızı ×0,7. | Taş isabeti {e0_stun_s} sn Sersemletir. Taş kuleleri ×{e1_factor} hızla saldırır. |
| TR | ui.ft_STONE_M_desc | Taş rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Taş rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_STONE_N1_desc | Aşınmış düşmanlar arasında çatlak açılır; isabetin yarısı kadar vurur. | Aşınmış düşmanlar arasındaki çatlak, isabet hasarının ×{e0_hit_mult} kadarını verir. |
| TR | ui.ft_TW_MARK_K1_desc | Nişancı kuleleri (Avcı, Delici, Cellat) kritik şansı +⁠%⁠1. | Nişancı kuleleri (Avcı, Delici, Cellat) kritik şansı {e0_pp} derece başına. |
| TR | ui.ft_TW_MARK_K2_desc | Nişancı kuleleri (Avcı, Delici, Cellat) kritik hasarı +⁠%⁠5. | Nişancı kuleleri (Avcı, Delici, Cellat) kritik hasarı {e0_flat} derece başına. |
| TR | ui.ft_TW_MARK_M1_desc | Delici kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Delici kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_MARK_M2_desc | Cellat kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Cellat kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_MARK_N1_desc | Nişancı kulelerinin kritik isabeti hedefi 2 sn işaretler; işaretliye ×1,15 hasar. | Nişancı kritikleri hedefi {e0_dur_s} sn işaretler. İşaretli düşman ×{e0_dmg_mult} hasar alır. |
| TR | ui.ft_TW_MULTI_K1_desc | Çoklu atış kuleleri (Sekme, Prizma, Akım) saldırı hızı +⁠%⁠1,6. | Çoklu atış kuleleri (Sekme, Prizma, Akıntı) saldırı hızı {e0_pct} derece başına. |
| TR | ui.ft_TW_MULTI_K2_desc | Çoklu atış kuleleri (Sekme, Prizma, Akım) saldırı hızı +⁠%⁠1,6. | Çoklu atış kuleleri (Sekme, Prizma, Akıntı) saldırı hızı {e0_pct} derece başına. |
| TR | ui.ft_TW_MULTI_M1 | Sekme Gövdesi | Sekme |
| TR | ui.ft_TW_MULTI_M1_desc | Sekme kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Sekme kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_MULTI_M2 | Prizma Gövdesi | Prizma |
| TR | ui.ft_TW_MULTI_M2_desc | Prizma kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Prizma kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_MULTI_M3 | Akım | Akıntı |
| TR | ui.ft_TW_MULTI_M3_desc | Akım kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Akıntı kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_MULTI_N1_desc | Çoklu atış kuleleri her isabet zincirinde %5 hızlanır (en çok 5 kez). | Çoklu atış kuleleri isabet başına +%{e0_per_stack_pct} hız kazanır. En çok {e0_max_stacks} yığın. |
| TR | ui.ft_TW_SIEGE_K1_desc | Kuşatma kuleleri (Nöbetçi, Çan, Kapan, Rezonans) rün gücü +⁠%⁠2. | Kuşatma kuleleri (Nöbetçi, Çan, Tuzakçı, Rezonans) rün gücü {e0_pct} derece başına. |
| TR | ui.ft_TW_SIEGE_K2_desc | Kuşatma kuleleri (Nöbetçi, Çan, Kapan, Rezonans) rün gücü +⁠%⁠2. | Kuşatma kuleleri (Nöbetçi, Çan, Tuzakçı, Rezonans) rün gücü {e0_pct} derece başına. |
| TR | ui.ft_TW_SIEGE_M1_desc | Çan kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Çan kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_SIEGE_M2 | Kapan | Tuzakçı |
| TR | ui.ft_TW_SIEGE_M2_desc | Kapan kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Tuzakçı kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_SIEGE_M3_desc | Rezonans kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Rezonans kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_SIEGE_N1_desc | Kuşatma kulelerinin isabeti 0,3 sn Yavaşlatır. | Kuşatma kulesi isabetleri {e0_dur_s} sn Yavaşlatır. |
| TR | ui.ft_TW_SPEC_K1_desc | Özel kuleler (İşaretçi, Ritim, Hasat, Bozucu) menzili +0,5. | Özel kuleler (İşaretçi, Ritim, Hasat, Bozucu) menzili {e0_flat}. |
| TR | ui.ft_TW_SPEC_K2_desc | Özel kuleler (İşaretçi, Ritim, Hasat, Bozucu) rün gücü +⁠%⁠2. | Özel kuleler (İşaretçi, Ritim, Hasat, Bozucu) rün gücü {e0_pct} derece başına. |
| TR | ui.ft_TW_SPEC_M1_desc | İşaretçi kulesi açılır: tezgâhta ve tüccarlarda çıkar. | İşaretçi kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_SPEC_M2_desc | Ritim kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Ritim kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_SPEC_M3_desc | Hasat kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Hasat kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_SPEC_M4_desc | Bozucu kulesi açılır: tezgâhta ve tüccarlarda çıkar. | Bozucu kulesi açılır: gövde havuzlarına katılır. |
| TR | ui.ft_TW_SUP_K1_desc | Destek kulelerinin gücü +⁠%⁠2. | Destek kulelerinin gücü {e0_pct} derece başına. |
| TR | ui.ft_TW_SUP_K2_desc | Destek kulelerinin gücü +⁠%⁠2. | Destek kulelerinin gücü {e0_pct} derece başına. |
| TR | ui.ft_TW_SUP_M5 | Efsane Destekler | İleri Destekçiler |
| TR | ui.ft_TW_SUP_N1_desc | İki Destek kulesi aynı saldırganı besliyorsa o saldırgan ×1,15 hasar verir. | İki Destek kulesinin beslediği saldırgan ×{e0_dmg_mult} hasar verir. |
| TR | ui.ft_VOLCANO_K1 | Volkan Alan Süresi | Lav Havuzu Süresi |
| TR | ui.ft_VOLCANO_K1_desc | Volkan rünlerinin zemin alanı süresi +⁠%⁠6. | Volkan rünlerinin zemin alanı süresi {e0_pct} derece başına. |
| TR | ui.ft_VOLCANO_K2_desc | Volkan rünlerinin hasarı +⁠%⁠6. | Volkan rünlerinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_VOLCANO_KEY_desc | Volkan kalıcı olur; çağrı aralığı ×2. | Volkanlar kalıcı olur. Püskürme aralığı ×{e0_period_mult}. |
| TR | ui.ft_VOLCANO_M_desc | Volkan rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Volkan rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_VOLCANO_N1 | Çift Püskürme | Ek Lav Sıçraması |
| TR | ui.ft_VOLCANO_N1_desc | Volkan her çağrıda 1 lav sıçraması daha atar. | Volkan her püskürmede {e0_value} lav sıçraması daha atar. |
| TR | ui.ft_WATER_K1_desc | Islaklık süresi +⁠%⁠8. | Islaklık süresi {e0_pct} derece başına. |
| TR | ui.ft_WATER_K2_desc | Su rünlerinin hasarı +⁠%⁠6. | Su rünlerinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_WATER_K3_desc | Su rünlerinin Su Basıncı hasarı +⁠%⁠15. | Su rünlerinin Su Basıncı hasarı {e0_pct} derece başına. |
| TR | ui.ft_WATER_KEY_desc | Her su isabeti ıslatır ve İletken iz bırakır; su hasarı ×0,6. | Su isabetleri ıslatır ve İletken iz bırakır. Su hasarı ×{e1_factor}. |
| TR | ui.ft_WATER_N1_desc | Su boşalmasının yarıçapı ×1,4. | Su boşalmasının yarıçapı ×{e0_factor}. |
| TR | ui.ft_WATER_ROOT_desc | Su rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Su rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_WIND_K1_desc | Rüzgâr rünlerinin toplama yarıçapı +⁠%⁠6. | Rüzgâr rünlerinin toplama yarıçapı {e0_pct} derece başına. |
| TR | ui.ft_WIND_K2_desc | Rüzgâr rünlerinin hasarı +⁠%⁠6. | Rüzgâr rünlerinin hasarı {e0_pct} derece başına. |
| TR | ui.ft_WIND_KEY_desc | Toplama gücü ×2; rüzgâr hasarı ×0,5. | Toplama gücü ×{e0_factor}. Rüzgâr hasarı ×{e1_factor}. |
| TR | ui.ft_WIND_M_desc | Rüzgâr rünü açılır: tezgâhta satılır, zanaatta kullanılır. | Rüzgâr rünü açılır: tezgâh ve tüccar havuzlarına katılır. |
| TR | ui.ft_WIND_N1_desc | Rüzgârın topladığı düşmanlar 1 sn Islak sayılır. | Rüzgârın çektiği düşmanlar {e0_wet_s} sn Islak olur. |
| TR | ui.ft_kind_keystone | Anahtar taş — kolunda yalnız bir tane | Anahtar taş |
| TR | ui.ft_one_per_run | İki koşu arasında bir yeni mekanik | Koşular arasında bir mekanik açabilirsin |
| TR | ui.ft_percentage_points | — | {n} yüzde puan |
| TR | ui.ft_reset | Sıfırla | Güç Derecelerini İade Et |
| TR | ui.inspect_l_speed | Hız | Hız (karo/sn) |
| TR | ui.inspect_status_conductive | iletkenlik | iletken |
| TR | ui.inspect_status_haste | — | hız artışı |
| TR | ui.key_speed5 | Hız 5× | Hız 5× (açılınca) |
| TR | ui.merchant_charm_seller | Tılsımcı | Rün Satıcısı |
| TR | ui.merchant_join_full | Kalede en fazla iki tüccar kalabilir | Kalede en fazla {n} tüccar kalabilir |
| TR | ui.merchant_keeper_line | Yalnız bir eser satın alabilirsin. Alışverişten veya ayrıldıktan sonra Bekçi gider. | Bir eser al. Bekçi alışverişten sonra, ayrıldığında veya {n} dalga sonra gider. |
| TR | ui.merchant_mint_title | Darphane | Darphane · {left} kaldı |
| TR | ui.merchant_v2_relic_dealer | Eser Sahafı | Eser Tüccarı |
| TR | ui.merchant_v2_rune_trader | Rün Taciri | Rün Tüccarı |
| TR | ui.msg_load_failed | Yüklenemiyor: {why}. | Kayıtlı oyun yüklenemedi. |
| TR | ui.msg_nothing_to_save | Kale düştü — kaydedilecek bir şey yok. | Bu koşu bitti. Kaydedilecek bir şey yok. |
| TR | ui.msg_saved | Oyun kaydedildi ({n}. dalga temizlendi). | Oyun kaydedildi. |
| TR | ui.msg_tower_cap | Tek Taç: bu koşuda en fazla {n} kule | Kule sınırına ulaşıldı: bu koşuda {n} kule. |
| TR | ui.pack_discard_question | Bedeli ödenmiş bu paketten hiçbir şey tutma? Satın alma bedeli iade edilmez. | Bu paketten hiçbir şey tutma? |
| TR | ui.pending_effect_after_craft | Bekliyor — etkisi üretimden sonra gösterilir. | Bekliyor |
| TR | ui.probe_no_mana | Işık durdu — mana yetmedi. | Keşif ışığı durdu. Mana yetmedi. |
| TR | ui.run_end_victory | Harita tamamlandı | Koşu tamamlandı |
| TR | ui.set_defaults | Varsayılanlara dön | Bu sekmenin varsayılanlarını geri yükle |
| TR | ui.set_game_log | Oyun günlüğü ve telemetri | Oyun günlüğü ve oyun verileri |
| TR | ui.set_pause_unfocused | Pencereden çıkınca duraklat | Pencere odağı kaybolunca dalgayı duraklat |
| TR | ui.set_reset_profile_confirm | Tüm ilerlemeyi silmek için tekrar tıkla | Bu profili silmek için tekrar tıkla |
| TR | ui.set_upscale | Ölçekleme | FSR ile yükseltme |
| TR | ui.st3_fx_range | {v} menzil (kare) | {v} menzil (karo) |
| TR | ui.st3_fx_support_radius | {v} destek kapsaması (kare) | {v} destek kapsaması (karo) |
| TR | ui.structure_cave_collapse | Mağara çöktü. Çanta yandı. | Mağara çöktü. Çanta yok oldu. |
| TR | ui.structure_chest_merchant | Tüccar Kasası | Gizemli Sandık |
| TR | ui.structure_chest_sealed | Mühürlü Sandık | Gizemli Sandık |
| TR | ui.structure_chest_supply | Erzak Sandığı | Gizemli Sandık |
| TR | ui.structure_curse_risk | Lanet verebilir | — |
| TR | ui.structure_curse_sealed_bag_effect | {n} rün yuvası kilitli | {n} rün envanteri yuvası kilitli |
| TR | ui.structure_descend_risk | — | {n}. derinliğe in · lanet riski |
| TR | ui.structure_forge_dismantled | {body} G{grade} gövdesi bozulmadan cephaneliğe alındı. | {body} G{grade} gövdesi cephaneliğe alındı. Takılı rün varsa çantana döndü. |
| TR | ui.structure_no_targets | Uygun hedef yok | Burada kullanılacak bir şey yok |
| TR | ui.structure_pick_rune | Normal rün | Rün |
| TR | ui.structure_reveal | Yeni bir iz | Keşfedilmiş bir patika |
| TR | ui.structure_reward_artifact_token | Kadim eser | Kadim eser teklifi |
| TR | ui.support_clock_dwell | Birikim: {start} sn sonra başlar, {max} sn’de dolar | Birikim {ramp} sn içinde ×{start} değerinden ×{max} değerine çıkar |
| TR | ui.support_clock_threshold | %{pct} canın altında etkin | Yalnız %{pct} canın altındaki düşmanlarda etkin |
| TR | ui.tut_buy_rune_body | İşaretli birinci derece Ateş rününü Mana ile al. | İşaretli G1 Ateş rününü Mana ile al. |
| TR | ui.tut_graft_body | Ateş II’yi ortaya koy. Buz I’i Yanma’ya bırak, yeteneğini seç ve Üret’e bas. | G2 Ateş rününü ortaya koy. G1 Buz rününü Yanma’ya bırak, yeteneğini seç ve Üret’e bas. |
| TR | ui.v3_seal_desc_castle15 | Kırılgan Kale: kale bu haritada 15 canla başlar. | Bu haritada kalenin taban azami canını 15 yapar. |
| TR | ui.v3_seal_desc_double_champion | Çifte Şampiyon: her kamptan 2 şampiyon çıkar. | Her kamp son saldırısında 2 şampiyon gönderir. Bağlı kamplar birer şampiyon gönderir. |
| TR | ui.v3_seal_desc_fast_swarm | Hızlı Sürü: açılış dalgalarında koşucular 2 kat. | Hızlı Sürü koşucu ağırlığını ikiye katlar. |
| TR | ui.v3_seal_desc_shield_escort | Kalkanlı Muhafız: şampiyonun yanında 2 kalkanlı asker. | Şampiyonlara 2 kalkanlı asker eşlik eder. Kalkanlı askeri olmayan kamp normal asker gönderir. |
| EN | data/artifacts_v3.json → new.V3_BARE_TARGET (açıklama) | Enemies with no armour left take × 1.25. | Unarmored enemies take ×{mult} damage. |
| TR | data/artifacts_v3.json → new.V3_BARE_TARGET (açıklama) | Zırhı 0'a inen düşman × 1,25 alır. | Zırhsız düşmanlar ×{mult} hasar alır. |
| EN | data/artifacts_v3.json → new.V3_BLIND_AIM (açıklama) | Blinded enemies take × 1.25 damage. | Direct hits deal ×{mult} damage to blinded enemies. |
| TR | data/artifacts_v3.json → new.V3_BLIND_AIM (açıklama) | Kamaşmış düşman × 1,25 hasar alır. | Doğrudan isabetler kamaşmış düşmanlara ×{mult} hasar verir. |
| EN | data/artifacts_v3.json → new.V3_BLOOD_MOON (açıklama) | Bleed damage × 1.25. | Bleed ticks deal ×{damage_mult} damage. |
| TR | data/artifacts_v3.json → new.V3_BLOOD_MOON (açıklama) | Kanama hasarı × 1,25. | Kanama tikleri ×{damage_mult} hasar verir. |
| EN | data/artifacts_v3.json → new.V3_BOILING_LAVA (açıklama) | Lava pools last × 1.5. | Lava pools last ×{duration_mult} as long. |
| TR | data/artifacts_v3.json → new.V3_BOILING_LAVA (açıklama) | Lav birikintisi × 1,5 sürer. | Lav havuzları ×{duration_mult} uzun sürer. |
| EN | data/artifacts_v3.json → new.V3_BOUNCE_MASTER (açıklama) | Every chain bounces 2 more times. | Rune chains and ricochets gain {extra_bounces} jumps. |
| TR | data/artifacts_v3.json → new.V3_BOUNCE_MASTER (açıklama) | Bütün sekmeler + 2. | Rün zincirleri ve gövde sekmeleri {extra_bounces} kez daha seker. |
| EN | data/artifacts_v3.json → new.V3_BRITTLE_ICE (açıklama) | A frozen enemy takes × 2 from the first hit and thaws. | The first direct hit on a frozen enemy deals ×{mult} damage and thaws it. |
| TR | data/artifacts_v3.json → new.V3_BRITTLE_ICE (açıklama) | Donmuş düşman ilk isabetten × 2 alır, donma biter. | Donmuş düşmana ilk doğrudan isabet ×{mult} hasar verir ve donmayı çözer. |
| EN | data/artifacts_v3.json → new.V3_DEEP_WOUND (açıklama) | Burn, poison and bleed hold 2 more stacks. | Damage-over-time effects hold {extra_stacks} more stacks. |
| TR | data/artifacts_v3.json → new.V3_DEEP_WOUND (açıklama) | Yanma, zehir ve kanama + 2 yığın taşır. | Zamanla hasar etkileri {extra_stacks} yığın fazla taşır. |
| EN | data/artifacts_v3.json → new.V3_DOCK_MASTER (açıklama) | Towers on water deal + 10 % and wet for twice as long. | Towers on water deal ×{mult} damage. Their Wet lasts ×{wet_mult} as long. |
| TR | data/artifacts_v3.json → new.V3_DOCK_MASTER (açıklama) | Su üstündeki kuleler + % 10 hasar, ıslatma × 2 sürer. | Su üstündeki kuleler ×{mult} hasar verir. Uyguladıkları Islaklık ×{wet_mult} uzun sürer. |
| EN | data/artifacts_v3.json → new.V3_ECHO_ARC (açıklama) | The last bounce returns to the first target. | The last jump also hits the first target at the next jump’s power. |
| TR | data/artifacts_v3.json → new.V3_ECHO_ARC (açıklama) | Son sekme ilk hedefe geri seker. | Son sekme ilk hedefi bir sonraki sekmenin gücüyle tekrar vurur. |
| EN | data/artifacts_v3.json → new.V3_FAST_TICK (açıklama) | Every damage-over-time ticks 1.5× as often. | Damage-over-time ticks ×{tick_rate_mult} as often. |
| TR | data/artifacts_v3.json → new.V3_FAST_TICK (açıklama) | Bütün tikler × 1,5 sık işler. | Zamanla hasar tikleri ×{tick_rate_mult} sık işler. |
| EN | data/artifacts_v3.json → new.V3_FLOOD_BED (açıklama) | Wet lasts twice as long. | Wet lasts ×{duration_mult} as long. |
| TR | data/artifacts_v3.json → new.V3_FLOOD_BED (açıklama) | Islaklık × 2 sürer. | Islaklık ×{duration_mult} uzun sürer. |
| EN | data/artifacts_v3.json → new.V3_GROUNDING (açıklama) | Electric hits on wet enemies × 1.5. | Direct Electric hits deal ×{mult} damage to wet enemies. |
| TR | data/artifacts_v3.json → new.V3_GROUNDING (açıklama) | Islak düşmana elektrik isabeti × 1,5. | Doğrudan Elektrik isabetleri ıslak düşmanlara ×{mult} hasar verir. |
| EN | data/artifacts_v3.json → new.V3_GROWING_FIELD (açıklama) | Ground fields grow 15 % per second (up to × 1.6). | Ground fields grow by {per_s_pct}% of their starting radius each second, up to ×{cap}. |
| TR | data/artifacts_v3.json → new.V3_GROWING_FIELD (açıklama) | Zemin alanları her saniye % 15 büyür (en çok × 1,6). | Zemin alanları saniyede ilk yarıçapının %{per_s_pct} kadarıyla, en çok ×{cap} büyür. |
| EN | data/artifacts_v3.json → new.V3_HEAVY_HAMMER (açıklama) | Every 3rd siege-body attack stuns 1 tile for 0.5 s. | Every {every} siege attacks, stun enemies within {radius} tile for {stun_s} s. |
| TR | data/artifacts_v3.json → new.V3_HEAVY_HAMMER (açıklama) | Kuşatma gövdelerinin her 3. saldırısı 1 karoda 0,5 sn sersemletir. | Her {every} kuşatma saldırısında {radius} karo içindeki düşmanları {stun_s} sn sersemlet. |
| EN | data/artifacts_v3.json → new.V3_HIGH_TOWER (açıklama) | Towers on high ground deal + 20 % damage. | Towers on high ground deal ×{mult} damage. |
| TR | data/artifacts_v3.json → new.V3_HIGH_TOWER (ad) | Yüksek Burç | Yüksek Kule |
| TR | data/artifacts_v3.json → new.V3_HIGH_TOWER (açıklama) | Yükseltideki kuleler + % 20 hasar. | Yükseltideki kuleler ×{mult} hasar verir. |
| EN | data/artifacts_v3.json → new.V3_HOT_GROUND (açıklama) | Enemies standing in a ground field take × 1.2 damage. | Enemies in a ground field take ×{mult} damage. |
| TR | data/artifacts_v3.json → new.V3_HOT_GROUND (açıklama) | Zemin alanındaki düşman × 1,2 hasar alır. | Zemin alanındaki düşmanlar ×{mult} hasar alır. |
| EN | data/artifacts_v3.json → new.V3_MASTER_GRAFTER (açıklama) | Graft and combine fees − 30 %. | Graft, rune and body combine fees ×{mult}. |
| TR | data/artifacts_v3.json → new.V3_MASTER_GRAFTER (açıklama) | Aşı ve birleştirme ücretleri − % 30. | Aşı, rün ve gövde birleştirme ücretleri ×{mult}. |
| EN | data/artifacts_v3.json → new.V3_PIERCING_LIGHT (açıklama) | Beams and pierces reach 1 more target. | Piercing rune hits and tower shots pierce {extra_targets} more target. |
| TR | data/artifacts_v3.json → new.V3_PIERCING_LIGHT (açıklama) | Işın ve delme + 1 hedef. | Delen rün isabetleri ve kule atışları {extra_targets} hedef daha deler. |
| EN | data/artifacts_v3.json → new.V3_POISON_TRAIL (açıklama) | Poisoned enemies leave a poison trail for 2 s. | Poisoned enemies leave a {trail_s} s trail that reapplies their Poison. |
| TR | data/artifacts_v3.json → new.V3_POISON_TRAIL (açıklama) | Zehirli düşman 2 sn arkasında zehir izi bırakır. | Zehirli düşmanlar Zehri yeniden uygulayan, {trail_s} sn süren bir iz bırakır. |
| EN | data/artifacts_v3.json → new.V3_QUEEN_BEE (açıklama) | Hives hold 2 more beetles. | Hives hold up to {add} more beetles. |
| TR | data/artifacts_v3.json → new.V3_QUEEN_BEE (açıklama) | Kovan + 2 böcek. | Kovanlar en çok {add} böcek fazla taşır. |
| EN | data/artifacts_v3.json → new.V3_ROCK_BREAKER (açıklama) | Armour shred × 1.5. | Armor shred ×{potency_mult}. |
| TR | data/artifacts_v3.json → new.V3_ROCK_BREAKER (açıklama) | Zırh aşındırma × 1,5. | Zırh aşınması ×{potency_mult}. |
| EN | data/artifacts_v3.json → new.V3_SPOILS (açıklama) | Champion money rewards × 2. | Champion mana and stone rewards ×{mult}. |
| TR | data/artifacts_v3.json → new.V3_SPOILS (açıklama) | Şampiyon para ödülü × 2. | Şampiyon mana ve taş ödülleri ×{mult}. |
| EN | data/artifacts_v3.json → new.V3_STAR_RAIN (açıklama) | Meteors fall every × 0.75 of the time. | Meteor towers attack ×{attack_speed_mult} as fast. |
| TR | data/artifacts_v3.json → new.V3_STAR_RAIN (açıklama) | Meteor × 0,75 sürede düşer. | Meteor kuleleri ×{attack_speed_mult} hızla saldırır. |
| EN | data/artifacts_v3.json → new.V3_STEAM (açıklama) | A fire hit on a wet enemy consumes wet: a 1-tile steam burst + 1 burn. | Fire hits consume Wet, repeat their damage within {radius} tile, and apply {burn_stacks} Burn stack. |
| TR | data/artifacts_v3.json → new.V3_STEAM (ad) | Buharlaşma | Buhar |
| TR | data/artifacts_v3.json → new.V3_STEAM (açıklama) | Islak düşmana ateş isabeti ıslaklığı tüketir: 1 karo buhar patlaması + 1 yanma. | Ateş isabeti Islaklığı tüketir, {radius} karo içinde aynı hasarı verir ve {burn_stacks} Yanma yığını ekler. |
| EN | data/artifacts_v3.json → new.V3_STONE_GIANT (açıklama) | Golem HP × 1.5, punch × 1.25. | Golem HP ×{hp_mult}, punch damage ×{damage_mult}. |
| TR | data/artifacts_v3.json → new.V3_STONE_GIANT (açıklama) | Golem canı × 1,5, darbesi × 1,25. | Golem canı ×{hp_mult}, darbe hasarı ×{damage_mult}. |
| EN | data/artifacts_v3.json → new.V3_STORM_CLOUD (açıklama) | Enemies gathered by wind count as conductive for 2 s. | Enemies pulled by Wind become Wet and Conductive for {s} s. |
| TR | data/artifacts_v3.json → new.V3_STORM_CLOUD (açıklama) | Rüzgârın topladığı düşmanlar 2 sn iletken sayılır. | Rüzgârın çektiği düşmanlar {s} sn Islak ve İletken olur. |
| EN | data/artifacts_v3.json → new.V3_WIDE_RINGS (açıklama) | Every field and blast is 1.4× wider. | Areas and ground fields are ×{radius_mult} wider. |
| TR | data/artifacts_v3.json → new.V3_WIDE_RINGS (açıklama) | Bütün alanlar ve patlamalar × 1,4 büyük. | Alan ve zemin alanı yarıçapları ×{radius_mult} genişler. |
| EN | data/artifacts_v3.json → start.V3S_ASH_RITE (açıklama) | Enemies killed by burn give + 2 mana. | Burn kills give +{mana} mana. |
| TR | data/artifacts_v3.json → start.V3S_ASH_RITE (açıklama) | Yanmayla ölen düşman + 2 mana. | Yanmayla ölen düşmanlar +{mana} mana verir. |
| EN | data/artifacts_v3.json → start.V3S_BLOOD_OATH (açıklama) | Castle 12 HP; all damage × 1.3. | Castle base HP {castle_hp}. Tower damage ×{damage_mult}. |
| TR | data/artifacts_v3.json → start.V3S_BLOOD_OATH (açıklama) | Kale 12 can; bütün hasar × 1,3. | Kalenin temel canı {castle_hp}. Kule hasarı ×{damage_mult}. |
| EN | data/artifacts_v3.json → start.V3S_CROWD (açıklama) | Tower prices grow × 1.08; towers deal × 0.85. | Body prices grow ×{growth} per buy. Towers deal ×{damage_mult} damage. |
| TR | data/artifacts_v3.json → start.V3S_CROWD (açıklama) | Kule fiyatı × 1,08 büyür; kuleler × 0,85 hasar. | Gövde fiyatı her alımda ×{growth} büyür. Kuleler ×{damage_mult} hasar verir. |
| EN | data/artifacts_v3.json → start.V3S_CRYSTAL_HEART (açıklama) | One extra mana crystal on every map. | {extra_crystals} extra mana crystal on each map. |
| TR | data/artifacts_v3.json → start.V3S_CRYSTAL_HEART (açıklama) | Her haritada bir ek mana kristali. | Her haritada {extra_crystals} ek mana kristali. |
| EN | data/artifacts_v3.json → start.V3S_DEEP_ROOT (açıklama) | This run, graft depth goes 1 above your cap. | Graft depth can exceed your limit by {depth_add}. |
| TR | data/artifacts_v3.json → start.V3S_DEEP_ROOT (açıklama) | Bu koşu aşı derinliği tavanın + 1 üstüne çıkar. | Aşı derinliği sınırını {depth_add} aşabilir. |
| EN | data/artifacts_v3.json → start.V3S_EARLY_MASTER (açıklama) | Each map, your first tower starts with a G2 body and rune. | Your first tower each map brings its body and rune up to G{grade} while equipped. |
| TR | data/artifacts_v3.json → start.V3S_EARLY_MASTER (açıklama) | Her haritada ilk kulen G2 gövde ve G2 rünle başlar. | Her haritadaki ilk kulenin gövdesi ve rünü takılıyken G{grade}’ye yükselir. |
| EN | data/artifacts_v3.json → start.V3S_FLAME_CHAIN (açıklama) | Chain hits apply 1 burn stack. | Chain hits apply {burn_stacks} Burn stack. |
| TR | data/artifacts_v3.json → start.V3S_FLAME_CHAIN (açıklama) | Sekme isabetleri 1 yanma yığını uygular. | Sekme isabetleri {burn_stacks} Yanma yığını ekler. |
| EN | data/artifacts_v3.json → start.V3S_HEIGHTS (açıklama) | + 2 high-ground cells per map; + 2 range on high ground. | {high_cells} extra high-ground cells each map. Range +{range_add} on high ground. |
| TR | data/artifacts_v3.json → start.V3S_HEIGHTS (açıklama) | Her haritada + 2 yükselti hücresi; yükseltide + 2 menzil. | Her haritada {high_cells} ek yükselti karosu. Yükseltide menzil +{range_add}. |
| EN | data/artifacts_v3.json → start.V3S_ICE_HEART (açıklama) | Freeze threshold − 2; cold lasts twice as long. | Cold and Charge thresholds fall by up to {threshold_reduction}. Cold lasts ×{cold_duration_mult} as long. |
| TR | data/artifacts_v3.json → start.V3S_ICE_HEART (açıklama) | Donma eşiği − 2; soğuk × 2 sürer. | Soğuk ve Yük eşikleri en çok {threshold_reduction} düşer. Soğuk ×{cold_duration_mult} uzun sürer. |
| EN | data/artifacts_v3.json → start.V3S_METEOR_CALLER (açıklama) | Each map starts with a G2 meteor rune; meteors fall every × 0.8. | Get a G{grade} Meteor rune on each map. Meteor towers attack ×{attack_speed_mult} as fast. |
| TR | data/artifacts_v3.json → start.V3S_METEOR_CALLER (açıklama) | Her harita bir G2 meteor rünüyle başlar; meteor × 0,8 sürede düşer. | Her haritada bir G{grade} Meteor rünü al. Meteor kuleleri ×{attack_speed_mult} hızla saldırır. |
| EN | data/artifacts_v3.json → start.V3S_POISON_MASTER (açıklama) | Poison + 4 stacks; poison ticks × 0.8. | Poison holds {extra_stacks} more stacks. Poison ticks deal ×{damage_mult} damage. |
| TR | data/artifacts_v3.json → start.V3S_POISON_MASTER (açıklama) | Zehir + 4 yığın; zehir tiki × 0,8. | Zehir {extra_stacks} yığın fazla taşır. Zehir tikleri ×{damage_mult} hasar verir. |
| EN | data/artifacts_v3.json → start.V3S_STORM_SEED (açıklama) | Electric + 3 bounces; bounce power loss × 1.2. | Chains and ricochets gain {extra_bounces} jumps. Chain power loss ×{loss_mult} per jump. |
| TR | data/artifacts_v3.json → start.V3S_STORM_SEED (açıklama) | Elektrik + 3 sekme; sekme gücü kaybı × 1,2. | Zincir ve gövde sekmeleri {extra_bounces} artar. Zincirin sekme başına güç kaybı ×{loss_mult}. |
| EN | data/artifacts_v3.json → start.V3S_SUPPORT_RING (açıklama) | Support bodies cost no stones; at most 2 supports. | Support bodies cost no stones. Place at most {support_limit} supporter towers. |
| TR | data/artifacts_v3.json → start.V3S_SUPPORT_RING (açıklama) | Destek gövdeleri taş tutmaz; en çok 2 destek. | Destek gövdeleri taş tutmaz. En çok {support_limit} destek kulesi yerleştir. |
| EN | data/artifacts_v3.json → start.V3S_THREE_OATH (açıklama) | At most 3 towers; each deals × 1.8. | At most {tower_limit} towers. Each deals ×{damage_mult} damage. |
| TR | data/artifacts_v3.json → start.V3S_THREE_OATH (açıklama) | En çok 3 kule; her biri × 1,8 hasar. | En çok {tower_limit} kule. Her biri ×{damage_mult} hasar verir. |
| EN | data/artifacts_v3.json → start.V3S_TRADER (açıklama) | +1 merchant can live in the castle; adding the first 3 merchants is free. | Castle merchant capacity +{capacity}. The first {free_recruits} recruits are free. |
| TR | data/artifacts_v3.json → start.V3S_TRADER (açıklama) | Kaleye +1 tüccar yerleşebilir; ilk 3 tüccarı kaleye eklemek ücretsiz. | Kale tüccar kapasitesi +{capacity}. İlk {free_recruits} yerleştirme ücretsiz. |
| EN | data/artifacts_v3.json → start.V3S_WET_GROUND (açıklama) | The first 8 road tiles are a permanent wet field. | The first {tiles} tiles of each camp road stay wet. |
| TR | data/artifacts_v3.json → start.V3S_WET_GROUND (açıklama) | Yolun ilk 8 karosu kalıcı ıslak alandır. | Her kamp yolunun ilk {tiles} karosu ıslak kalır. |
| EN | ui/keyword_text.gd → tier.definition | Enemy power step. Each Tier multiplies enemy HP by ×1.55 and count by ×1.10; Mana and Faith rewards grow too. | Each Tier multiplies enemy HP by ×{hp} and enemy count by ×{count}. Mana and Faith rewards also grow. |
| TR | ui/keyword_text.gd → tier.definition | Düşmanların güç basamağı. Her Kademe düşman canını ×1,55, sayısını ×1,10 yapar; Mana ve İnanç ödülleri de artar. | Her Kademe düşman canını ×{hp}, sayısını ×{count} yapar. Mana ve İnanç ödülleri de artar. |

STATUS: IN PROGRESS
