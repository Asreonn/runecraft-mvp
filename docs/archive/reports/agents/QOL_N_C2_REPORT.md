> ARCHIVED 2026-12-11: moved from `docs/reports/agents/QOL_N_C2_REPORT.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# QOL-N · C2 uygulama raporu

QOL-N, C2 çalışma kopyasında uygulanıyor. Doğrulama çalışmaları sürüyor.

| Madde | Durum | Dosya ve kanıt |
| --- | --- | --- |
| N2 | Metinler uygulandı | `scripts/locale/{en,tr}.json`, `ui/i18n.gd`, `scripts/artifacts.gd`, `tests/test_artifact_texts.gd`. İlk koşu 730/730 kontrol verdi ve yerelleştirme şeması hata üretti. Şema düzeltildi; hedefli Godot 730/730 ve i18n 223/223 geçti. |
| N4 | İlgili saatler uygulandı, C1 HUD bağlantısı bekliyor | `ui/ui_motion.gd`, ritüel, paket, yuva, ödül ve yapı animasyonları, `scripts/{game,tower,vfx}.gd`, `scripts/vfx/vfx_kit.gd`. Duraklatılmış gerçek craft testi `test_vn3_pause.gd` içinde 18/18 geçti. |
| N5 | Gösterimler uygulandı | `scripts/{enemy,enemy_lanes,combat,vfx}.gd`, `scripts/vfx/vfx_monitor.gd`, `shaders/vfx/shield_bar.gdshader`, EN/TR metinleri. Düşman incelemesinde bağımsız kalkan satırı mevcut; teslimat testi 57/57. |
| N6 | Heal stili uygulandı | `data/vfx_styles_v1.json` içindeki `events.support_heal`. Parçacık boyu 0,26 → 0,156, opaklık 0,40, toplamsal. Katı merkez katmanı çıkarıldı. |
| N8 | Gövde indirimi uygulandı, kur ölçümde | `data/rune_mechanics_v1.json`, `scripts/{economy,game}.gd`. Expert profil pilotu gerçek dalga kayıtları üretti. `scripts/merchants.gd` ve `test_vn3_merchant_offers.gd` V2 rün kuru ve yerel fiyattan türetilen tüccar gövdesi hesabını içeriyor. 20 tohum ölçümü sürüyor. |
| N9 | Elle açma uygulandı | `ui/relic_reward.gd`, `tests/test_boss_relic_reward.gd`. 1–3 ve tıklama seçili kartı açıyor. Al, 0,33 sn dönüş tamamlanana dek kapalı; Godot 55/55. |
| N10 | Görünüme gecikme uygulandı | `ui/{reward_fly,structure_decision,relic_reward,hud_refresh,hud_armory,slot}.gd`. İşlem hemen kaydediliyor, teslim edilen yuva inişte veya animasyon atlandığında güncelleniyor. Gerçek envanter yuvası hedefli testte doğrulandı. |
| N11 | Belgelenmiş soğuma korundu | `data/rune_mechanics_v1.json` ve `economy.gd:on_wave_cleared` sayaçları `floor(k × 0.5)` yapıyor. Başlangıç ve tamamlanma davranışını ayıran sınama `test_shop.gd` içinde; Godot 518/518. |
| N13 | Ad ve hover uygulandı, C1 kartı bekliyor | `scripts/{tower,save_system}.gd`, `ui/{damage_panel,damage_report,i18n}.gd`, EN/TR listeleri. 60 eşlenik ad, tohum ve kule seri numarasıyla seçiliyor. Hasar tablosu, hover ve detay alt satırı 73/73, kayıt 209/209. |
| N14 | Yörünge uygulandı | `scripts/tower.gd`. Uydu %35 boyut, 1,6× yarıçap, 2,5× hız, %20 koyulaştırılmış kaynak malzemesi. |
| N15 | Godot ve Python kuralı uygulandı | `scripts/{enemy,combat}.gd`, `rules/python/sim.py`, `data/rune_mechanics_v1.json`. `test_phase2_control.py` 6/6 geçti. Altı iletken izli kuleye karşı düşman başlangıç konumunu 4,00 sn'de geçti. Eski çarpanla 12 sn'de geçemedi. |

## Kalkan mekaniği

`combat.gd` hasarı önce kalkandan düşürür, fazlayı gerçek cana taşır ve kırılmayı bir kez kaydeder. Kalkanla başlayan vuruş, kırılsa bile aynı teslimatta olumsuz durum ve itiş uygulamaz. Kalkan yenilenmez. `rune_mechanics_v1.json` kalkanlı düşmanı ölçekleme öncesi azami canın 2,4 katı kalkanla başlatır. Destek düşmanının şifası canı hedefler.

## Needs C1 files

R-2 kapsamında C1'e devredildi.

- N4, `ui/hud.gd`: HUD nesnesini `PROCESS_MODE_ALWAYS` ile çalıştır. Toast tween'ine `set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)` zincirini ekle ve UI kıvılcım yaşını `ui/ui_motion.gd:real_delta(self)` ile ilerlet.
- N4, `ui/hud_status.gd` dalga bildirimi, `ui/hud_run_meta.gd` ödül vurgusu ve `ui/hud_tooltip.gd` rün ipucu. Aynı tween zincirini kullan. `hud_run_meta` ve ipucu animasyonuna oyun saniyeleri yerine HUD'un gerçek zaman deltasını ilet.

- N13, `ui/hud_tower_card.gd`. Alt-sol kartın görünür başlığı `t.display_name()` olmalı. Alt satır, şu an `class_label` tarafından üretilen yerelleştirilmiş gövde adını göstermeli (`HT.body_name(t.body_id)`, eski tipte `T.t("class_" + t.tower_class)`). Yeni satırın yerleşimini C1/Claude belirler.

## Kayıt uyumluluğu

Kayıt biçimi sürümü aynı. Yeni kuleler `name_index` saklar. Alanı taşımayan
kayıtlarda sistem adı kayıtlı koşu tohumu ve kule seri numarasından üretir. Ödenmiş tüccar bedelleri ve
eski emanet tutarları kaynak kayıttan okunur. Eski sınıf teklifleri fiyat
için kayıt geçişindeki gövde eşlemesini kullanır.

## Claude kararları

- N8 kuru yalnız rünler kullanır. Tüccar gövdeleri güncel yerel gövde
  fiyatının 1,25 katından fiyatlanır. Paket, zar ve eser baz etiketleri korunur.
  V1 kaydındaki mana bedelli rün teklifi kendi para birimini korur.
- N14 uydular serbest, kesintisiz yörüngede hareket eder. GPU incelemesi
  Claude'a ait.
- Korumalı dosya maddeleri R-2 kapsamında C1'e devredildi.

## Kabul kayıtları

- Yerelleştirme statik kontrolünde iki dildeki 126'şar eser metninin tamamı
  yeniden yazılmış ve parametreleri doğrulanmıştır. Her dilde 60 farklı kule
  adı var. İlk Godot koşusu 730/730 kontrolden sonra yerelleştirme şeması
  hatası verdi. Dizili şema desteği ve teslimat değişkeninin açık türü eklendikten sonra Godot derleme denetimi geçti. Eser metni 730/730, i18n 223/223, dükkân 518/518, patron eseri ve ödül görünümü 55/55, kalkan teslimatı 57/57, Claude fiyat kuralı dahil V2 tüccar teklifleri 26/26, duraklatılmış craft 18/18, VFX R4/R5 124/124, VFX R10 108/108, hasar tablosu 73/73 ve kayıt 209/209. Canlı eser kataloğu ve tarihsel tüccar kayıtları 868/868 (D3 593/593, decor 274/274).
- Ayrı Python koşuları: mekanik 204/204, itiş ve kontrol 6/6, alan olayları
  13/13, vNext simülasyonu yeşil, monotonluk 462 eklemede %2 üstü 0 düşüş.
  Son derleyici paritesi 3098/3098, seçili tarif 219/219, alan 31/31 ve
  yönlü Wind 650/650.
- `python3 tools/verify_layout.py`: iki kopyada aynı 8 eksik. `work` ve
  `_build` altında `.gdignore`, üç onaylı kaynağın manifest doğrulaması,
  iki onaylı VOX kaynağı ve kanonik voxel iş akışı becerisi. Ölçüm fişleri
  `tests/artifacts/layout.json` ve `tests/artifacts/qol-n/layout-baseline.json`.
- İlk tamamlanan tam Godot koşusu, `godot-full-accept.log` içinde
  `29461/29467 checks passed` verdi (çıkış 1). Eski altın hover işareti,
  gövde etiketinin sabit 80 taş olduğu varsayımı ve inşa parçacığı düğüm
  yolu için sınamalar yeni davranışı doğrulayacak şekilde güncellendi.
  Eski sınıf teklifi için yeni sınama koşunun ortasında diske yazıldığı
  için o koşuda önceden yüklenmiş tüccar kodu ile uyuşmadı. Yeniden
  başlatılan hedefli Godot koşuları `126/126 checks passed` (hover, yerel
  alım, tüccar) ve `22/22 checks passed` (voxel inşa) verdi.
- Tam Python koşusu `Phase2Policy` grubunda 18 sınamadan 17'sini
  tamamladı. Bir Godot alt koşusu paylaşılan kilidi beklerken çıktı.
  Daha uzun sıra bütçeli tekrar `Phase2Policy` grubunu 18/18 geçti.
  Tam paket `qol-python-resume.log` içinde sürüyor.
  Editör içe aktarımında sandbox TCP dinleyicisi engeli
  kaydedildi (`tests/artifacts/qol-n/import-baseline.log`).
- Son sandbox çıktısı `qol-sandbox-accept.log` içinde `SANDBOX_RESULT_OK`
  verdi. 52,0 sn ölçümde 60 öldürme, 0 kaçış, 1846,7 gerçek hasar ve
  hasar tablosunda 2869,5 kule hasarı kaydetti.
- Tam yama `qol_notes_c2.diff`; `patch --dry-run -p1` ile `repo_base` üzerinde
  uygulanabilirlik kontrolü yapıldı.

## N2 — Eser metinleri

| Kimlik | Eski EN | Yeni EN | Davranışı belirleyen kod |
| --- | --- | --- | --- |
| C01 desc | Once per map choose {mana} mana, {stones} Mana Stones, or one G{rune_grade} rune. | Once per map, choose {mana} mana, {stones} Mana Stones, or a random G{rune_grade} rune. | `scripts/artifacts.gd:supply_options, choose_supply` |
| C01 short | Choose {mana} Mana, Mana stone ×{stones}, or 1 G{rune_grade} rune once per map | Once per map, choose {mana} mana, {stones} Mana Stones, or a random G{rune_grade} rune. | `scripts/artifacts.gd:supply_options, choose_supply` |
| C02 desc | Merchant prices are reduced by {merchant_discount_pct}% (minimum price {min_price}). The Artifact Keeper is excluded. | Discounts shop runes, towers, and eligible merchant stock by {merchant_discount_pct}%, with a minimum price of {min_price}. | `scripts/artifacts.gd:merchant_price; economy.gd:rune_cost, tower_cost; merchants.gd:_raw_price` |
| C02 short | Merchant prices -{merchant_discount_pct}% (min {min_price}); Artifact Keeper excluded | Shop runes, towers, and eligible stock cost {merchant_discount_pct}% less, minimum {min_price}. | `scripts/artifacts.gd:merchant_price; economy.gd:rune_cost, tower_cost; merchants.gd:_raw_price` |
| C03 desc | The first tower placed on each map gains attack speed ×{attack_speed_mult}. Selling it does not restore the bonus for that map. | Multiplies the attack speed of the first tower placed on each map by {attack_speed_mult}. | `scripts/artifacts.gd:tower_placed, attack_speed_mult` |
| C03 short | First tower per map gains ×{attack_speed_mult} attack speed; selling does not restore it | Multiplies the attack speed of the first tower placed on each map by {attack_speed_mult}. | `scripts/artifacts.gd:tower_placed, attack_speed_mult` |
| C04 desc | Each camp boss grants +{boss_stones} Mana Stones. | Grants {boss_stones} extra Mana Stones per defeated camp boss. | `scripts/artifacts.gd:on_boss_defeated` |
| C04 short | Each camp boss grants Mana stone +{boss_stones} | Grants {boss_stones} extra Mana Stones per defeated camp boss. | `scripts/artifacts.gd:on_boss_defeated` |
| R01 desc | Each camp boss defeated adds a {graft_discount_per_boss_pct}% graft discount for this run (up to {max_discount_pct}%, minimum fee {min_fee} mana). | Each camp boss defeated while held adds a {graft_discount_per_boss_pct}% graft discount, up to {max_discount_pct}%, with a minimum fee of {min_fee} mana. | `scripts/artifacts.gd:graft_price, on_boss_defeated` |
| R01 short | Each camp boss kill adds +{graft_discount_per_boss_pct}% Graft discount for this run (max {max_discount_pct}%, min {min_fee} Mana) | Each camp boss adds {graft_discount_per_boss_pct}% graft discount, up to {max_discount_pct}%, minimum {min_fee} mana. | `scripts/artifacts.gd:graft_price, on_boss_defeated` |
| R02 desc | Timed enemy statuses, freezes, and stuns last ×{status_duration_mult} as long. | Multiplies timed status, freeze, and stun durations by {status_duration_mult}. | `scripts/artifact_effects.gd:duration, status_params; combat.gd:freeze` |
| R02 short | Enemy timed statuses, Freeze and Stun last ×{status_duration_mult} as long | Multiplies timed status, freeze, and stun durations by {status_duration_mult}. | `scripts/artifact_effects.gd:duration, status_params; combat.gd:freeze` |
| R03 desc | Ground fields extend {field_cells_add} extra path tile forward along the route, stopping at the end of the path. | Copies eligible ground fields onto the next {field_cells_add} path tiles where available. | `scripts/artifact_effects.gd:extend_field, next_path_cell` |
| R03 short | Each Field extends {field_cells_add} extra tile along the path, stopping at its end | Copies eligible ground fields onto the next {field_cells_add} path tiles where available. | `scripts/artifact_effects.gd:extend_field, next_path_cell` |
| R04 desc | Ground fields last ×{field_duration_mult} as long. | Multiplies ground field duration by {field_duration_mult}. | `scripts/artifact_effects.gd:prepare_field` |
| R04 short | Field duration ×{field_duration_mult} | Multiplies ground field duration by {field_duration_mult}. | `scripts/artifact_effects.gd:prepare_field` |
| R05 desc | Selling a tower refunds {tower_sell_refund_pct}% of the lower of its paid price and current rebuild price, rounded down. | A tower sale returns {tower_sell_refund_pct}% of the smaller of its original price and today’s rebuild price, rounded down. | `scripts/artifacts.gd:refund_rate; economy.gd:tower_refund` |
| R05 short | Selling a tower refunds {tower_sell_refund_pct}% of its paid or current price, whichever is lower | Selling a tower refunds {tower_sell_refund_pct}% of the lower of its paid price and current rebuild price, rounded down. | `scripts/artifacts.gd:refund_rate; economy.gd:tower_refund` |
| R06 desc | Each camp boss restores {castle_heal} castle HP, up to maximum health. | Defeating a camp boss restores up to {castle_heal} missing castle HP. | `scripts/artifacts.gd:on_boss_defeated` |
| R06 short | Camp bosses restore {castle_heal} castle HP each, capped at max HP | Defeating a camp boss restores up to {castle_heal} missing castle HP. | `scripts/artifacts.gd:on_boss_defeated` |
| R07 desc | A direct hit within {shared_target_window_s} s of another tower's hit on the same enemy deals +{shared_target_bonus_pct}% damage. Cooldown: {shared_target_icd_s} s per tower; graft repeats and mini summons are excluded. | A root direct hit within {shared_target_window_s} s of another tower's hit on the same enemy deals {shared_target_bonus_pct}% more damage, with a {shared_target_icd_s} s cooldown per tower. | `scripts/artifact_effects.gd:hit_bonus` |
| R07 short | A direct hit within {shared_target_window_s} s of another tower hitting the same enemy deals +{shared_target_bonus_pct}% (cooldown {shared_target_icd_s} s per tower) | Root direct hits deal {shared_target_bonus_pct}% more within {shared_target_window_s} s of another tower’s hit, with a {shared_target_icd_s} s tower cooldown. | `scripts/artifact_effects.gd:hit_bonus` |
| R08 desc | The first pack bought at each merchant offers +{extra_options} choices (the number of items kept is unchanged). | The first pack bought from each merchant on each map shows {extra_options} extra choices with the same pick limit. | `scripts/artifacts.gd:pack_extra_options, pack_bought; merchants.gd:buy_pack` |
| R08 short | First pack bought per merchant offers +{extra_options} choices; kept count unchanged | The first pack bought from each merchant on each map shows {extra_options} extra choices with the same pick limit. | `scripts/artifacts.gd:pack_extra_options, pack_bought; merchants.gd:buy_pack` |
| E01 desc | When an enemy dies with at least 2 active statuses, transfers a random status to the nearest unshielded enemy within {mirage_radius} tiles at {mirage_frac_pct}% remaining duration and stacks (rounded up). Transferred statuses cannot transfer again. | An enemy dying with multiple statuses copies one to the nearest unshielded enemy within {mirage_radius} tiles at {mirage_frac_pct}% of the remaining time and stacks, rounding stacks up. Copies cannot spread again. | `scripts/artifact_effects.gd:snapshot, death` |
| E01 short | An enemy dying with 2+ statuses passes one to the nearest unshielded enemy within {mirage_radius} tiles at {mirage_frac_pct}%; passed statuses stop there | Death with multiple statuses copies one to an unshielded enemy within {mirage_radius} tiles at {mirage_frac_pct}% time and stacks. | `scripts/artifact_effects.gd:snapshot, death` |
| E02 desc | Each tower repeats every {echo_every}rd graft activation once. Repeats cannot trigger another echo. | Each tower repeats a graft activation once every {echo_every} activations, within the event budget. | `scripts/artifact_effects.gd:graft, flush` |
| E02 short | Each tower repeats every {echo_every}rd Graft activation once; repeats cannot echo | Each tower repeats a graft activation once every {echo_every} activations, within the event budget. | `scripts/artifact_effects.gd:graft, flush` |
| E03 desc | When a ground field expires, it creates a copy on the next path tile with ×{echo_dur_mult} duration and ×{echo_power_mult} power. Copies cannot repeat. | When an original ground field expires on the path, it copies itself to the next tile at ×{echo_dur_mult} duration and ×{echo_power_mult} power. | `scripts/artifact_effects.gd:field_expired` |
| E03 short | Next path tile copy on Field end: ×{echo_dur_mult} time/×{echo_power_mult} power; no repeat | When an original ground field expires on the path, it copies itself to the next tile at ×{echo_dur_mult} duration and ×{echo_power_mult} power. | `scripts/artifact_effects.gd:field_expired` |
| E04 desc | Every {bosses_per_reward} camp bosses defeated, choose an extra artifact from {offer_count} offers. | Every {bosses_per_reward} camp bosses defeated while held queues an extra artifact choice with up to {offer_count} offers. | `scripts/artifacts.gd:on_boss_defeated, request_extra_reward` |
| E04 short | Every {bosses_per_reward} camp bosses, choose an extra relic from {offer_count} | Every {bosses_per_reward} camp bosses defeated while held queues an extra artifact choice with up to {offer_count} offers. | `scripts/artifacts.gd:on_boss_defeated, request_extra_reward` |
| E05 desc | When an enemy's last stack of a status wears off naturally, the tower that last applied it can attack again immediately. At most once per {spark_icd_s} s per tower; consumed stacks do not trigger this. | When the last stack of a status expires naturally, it resets the last applying tower's attack timer, with a {spark_icd_s} s cooldown per tower. | `scripts/artifact_effects.gd:expiring` |
| E05 short | When a status runs out on its own, the tower that applied it attacks again at once (cooldown {spark_icd_s} s) | When the last stack of a status expires naturally, it resets the last applying tower's attack timer, with a {spark_icd_s} s cooldown per tower. | `scripts/artifact_effects.gd:expiring` |
| L01 desc | Each new poison stack adds {poison_chill} cold. Poison holds {poison_cap_bonus} extra stacks, but freezing requires {freeze_threshold_bonus} extra cold. The added cold freezes for {cold_freeze_s} s at a base threshold of {cold_threshold}, before that increase. | Each new Poison stack applies {poison_chill} Cold, with a base threshold of {cold_threshold} and a {cold_freeze_s} s Freeze. Poison holds {poison_cap_bonus} more stacks and Freeze requires {freeze_threshold_bonus} more Cold. | `scripts/artifact_effects.gd:status_params, applied` |
| L01 short | Each new poison stack adds {poison_chill} cold; poison holds +{poison_cap_bonus} stacks, but freeze needs +{freeze_threshold_bonus} cold | Poison stacks add {poison_chill} Cold, raise Poison capacity by {poison_cap_bonus}, and raise the Freeze threshold by {freeze_threshold_bonus}. | `scripts/artifact_effects.gd:status_params, applied` |
| L02 desc | All cold applied to enemies is multiplied by ×{chill_cold_mult}, including cold supplied by artifacts. | Multiplies Cold per application by {chill_cold_mult}, except when copying a fixed stack count. | `scripts/artifact_effects.gd:status_params` |
| L02 short | All enemy Cold ×{chill_cold_mult}, including Cold from artifacts | Multiplies Cold per application by {chill_cold_mult}, except when copying a fixed stack count. | `scripts/artifact_effects.gd:status_params` |
| L03 desc | Summons produce {summon_units} smaller units (size ×{summon_scale_mult}) dealing ×{summon_damage_mult} damage each. A tower can have at most {active_units_per_tower} active summoned units. | Summons spawn {summon_units} units at ×{summon_scale_mult} size and ×{summon_damage_mult} damage each, up to {active_units_per_tower} active units per tower. | `scripts/artifact_effects.gd:summon_units, summon_damage, summon_scale; summon_runtime.gd` |
| L03 short | Summon: {summon_units} smaller units, ×{summon_scale_mult} size/×{summon_damage_mult} damage each; max {active_units_per_tower} active/tower | Summons spawn {summon_units} units at ×{summon_scale_mult} size and ×{summon_damage_mult} damage each, up to {active_units_per_tower} active units per tower. | `scripts/artifact_effects.gd:summon_units, summon_damage, summon_scale; summon_runtime.gd` |
| L04 desc | Poison, cold, charge, and bleed share their total stacks for damage and threshold triggers, up to each status cap. A new application is required to trigger an effect. | Poison, Cold, Charge, and Bleed use pooled stacks for damage and threshold checks, subject to their own caps. | `scripts/artifact_effects.gd:shared_total, effective; combat_statuses.gd` |
| L04 short | Poison/Cold/Charge/Bleed share damage/Threshold stacks; each cap, reapply to trigger | Poison, Cold, Charge, and Bleed use pooled stacks for damage and threshold checks, subject to their own caps. | `scripts/artifact_effects.gd:shared_total, effective; combat_statuses.gd` |
| L05 desc | When an enemy with active statuses dies, it leaves a ground field of radius {garden_radius} tiles for {garden_dur} s that applies one of those statuses. Copied statuses cannot create another garden. | Enemies dying with active statuses leave a {garden_radius}-tile-radius field for {garden_dur} s that applies one of those statuses. A copied status prevents another garden. | `scripts/artifact_effects.gd:snapshot, death` |
| L05 short | An enemy dying with statuses leaves a {garden_radius}-tile field for {garden_dur} s that applies one of them | Death with statuses leaves a {garden_radius}-tile-radius field for {garden_dur} s that applies one status. | `scripts/artifact_effects.gd:snapshot, death` |
| S01 desc | Unlocks {unlock_slots} tower armory slots. | Opens up to {unlock_slots} additional tower armory slots. | `scripts/artifacts.gd:armory_bonus; game.gd:armory_limit` |
| S01 short | Unlocks {unlock_slots} tower armory slots | Opens up to {unlock_slots} additional tower armory slots. | `scripts/artifacts.gd:armory_bonus; game.gd:armory_limit` |
| S02 desc | Each camp boss drops a random G{boss_rune_grade} rune into your rune bag; if the bag is full you get {full_bag_mana} mana instead. | Each defeated camp boss drops a random G{boss_rune_grade} rune, or grants {full_bag_mana} mana if it cannot fit in the inventory. | `scripts/artifacts.gd:on_boss_defeated, _charm_bag_rune` |
| S02 short | Each camp boss drops a random G{boss_rune_grade} rune ({full_bag_mana} mana if the bag is full) | Each defeated camp boss drops a random G{boss_rune_grade} rune, or grants {full_bag_mana} mana if it cannot fit in the inventory. | `scripts/artifacts.gd:on_boss_defeated, _charm_bag_rune` |
| S03 desc | Unlocks {inventory_unlock} curse-locked inventory slots without removing the curse. If no inventory slots are locked, each camp boss grants +{boss_stones_unlocked} Mana Stone. | Offsets up to {inventory_unlock} inventory locks from curses. If no curse locks slots, each defeated camp boss grants {boss_stones_unlocked} extra Mana Stone. | `scripts/structures.gd:locked_slots, raw_locked_slots; artifacts.gd:on_boss_defeated` |
| S03 short | Unlock {inventory_unlock} curse-locked slots, curse stays; if 0 were locked, +{boss_stones_unlocked} Mana stone/camp boss | Offsets up to {inventory_unlock} inventory locks from curses. If no curse locks slots, each defeated camp boss grants {boss_stones_unlocked} extra Mana Stone. | `scripts/structures.gd:locked_slots, raw_locked_slots; artifacts.gd:on_boss_defeated` |
| S04 desc | Increases maximum castle HP by {castle_hp_add} and restores {castle_hp_add} castle HP. | Adds {castle_hp_add} maximum castle HP and restores that much HP on acquisition. | `scripts/artifacts.gd:add, _sync_castle` |
| S04 short | Castle max HP +{castle_hp_add}; restore {castle_hp_add} HP | Adds {castle_hp_add} maximum castle HP and restores that much HP on acquisition. | `scripts/artifacts.gd:add, _sync_castle` |
| S05 desc | Passive mana income ×{mana_regen_mult}; the same multiplier applies to the remaining countdown mana paid when starting a wave early. | Multiplies passive mana and the payout for unused preparation time by {mana_regen_mult}. | `scripts/artifacts.gd:mana_regen_mult; game.gd:effective_mana_regen, start_wave` |
| S05 short | Passive mana income ×{mana_regen_mult}, also on early-wave countdown mana | Multiplies passive mana and the payout for unused preparation time by {mana_regen_mult}. | `scripts/artifacts.gd:mana_regen_mult; game.gd:effective_mana_regen, start_wave` |
| XUF07 desc | Burning deaths leave a 1-tile ash crown for 2 s; enemies inside take +10% fire damage. Crown deaths create no further crown. | Burning enemies that die outside an ash crown leave a {radius_tiles}-tile-radius crown for {dur_s} s that multiplies fire damage taken by {fire_taken}. | `scripts/meta/spec_combat.gd:fire_death; combat.gd:deal` |
| XUF07 short | 1-tile ash crown for 2s on Burn death, +10% Fire damage inside; no repeat crowns | Burning enemies that die outside an ash crown leave a {radius_tiles}-tile-radius crown for {dur_s} s that multiplies fire damage taken by {fire_taken}. | `scripts/meta/spec_combat.gd:fire_death; combat.gd:deal` |
| XUF10 desc | Enemies killed by Burn leave a brief ash field; their first direct fire hit is 20% weaker. | Burn kills leave ash for {dur_s} s in a {radius_tiles}-tile radius at ×{dps_frac} of the killing Burn's DPS. The first direct Fire hit per enemy deals ×{first_fire_hit} damage. | `scripts/meta/spec_combat.gd:fire_death, fire_hit_mult` |
| XUF10 short | Burn kills leave a brief ash Field; their first direct Fire hit is 20% weaker | Burn kills leave ash at ×{dps_frac} DPS for {dur_s} s, while each enemy’s first direct Fire hit deals ×{first_fire_hit} damage. | `scripts/meta/spec_combat.gd:fire_death, fire_hit_mult` |
| XUF04 desc | When Fire Trail expires, it leaves a brief ash trace. Other fire fields are unchanged. | An expiring Fire Trail leaves ash of the same radius for {dur_s} s at ×{dps_frac} of the trail's native damage. | `scripts/combat_fields.gd:update_fields` |
| XUF04 short | Fire Trail expiry leaves brief ash trace; other Fire Field effects unchanged | An expiring Fire Trail leaves ash of the same radius for {dur_s} s at ×{dps_frac} of the trail's native damage. | `scripts/combat_fields.gd:update_fields` |
| XUF02 desc | Fire hits on a burning target deal +15% damage and do not refresh that hit’s Burn. | Fire hits against burning enemies deal ×{hit} damage and skip refreshing that hit's existing Burn. | `scripts/meta/spec_combat.gd:fire_hit_mult, burn_fx` |
| XUF02 short | Fire hits on targets with Burn deal +15% damage without refreshing Burn | Fire hits against burning enemies deal ×{hit} damage and skip refreshing that hit's existing Burn. | `scripts/meta/spec_combat.gd:fire_hit_mult, burn_fx` |
| XUF05 desc | The first Burn on a target that has not burned for 5 s lasts ×1.4 longer. | A new Burn after at least {fresh_s} s without a Burn application lasts ×{dur} as long. | `scripts/meta/spec_combat.gd:burn_fx` |
| XUF05 short | First Burn on a target after 5s without Burn lasts ×1.4 longer | A new Burn after at least {fresh_s} s without a Burn application lasts ×{dur} as long. | `scripts/meta/spec_combat.gd:burn_fx` |
| XUF09 desc | Igniting 4 new targets within 3 s makes the next Fire Trail piece 50% wider; 6 s cooldown. | A tower's {ignites} new Burns within {window_s} s give its next Fire Trail ×{trail_radius} radius, with a {cd_s} s cooldown. | `scripts/meta/spec_combat.gd:burn_fx; combat_fields.gd:make_field` |
| XUF09 short | Next Fire Trail piece +50% width: ignite 4 new targets in 3s; cooldown 6s | A tower's {ignites} new Burns within {window_s} s give its next Fire Trail ×{trail_radius} radius, with a {cd_s} s cooldown. | `scripts/meta/spec_combat.gd:burn_fx; combat_fields.gd:make_field` |
| XUF01 desc | A burning enemy inside a ground field gains a 2 s Heat Mark; its next fire hit deals +10% damage. 4 s cooldown per target. | A burning enemy in a ground field gets a {mark_s} s mark that gives its next Fire hit ×{fire_hit} damage, with a {per_target_cd_s} s cooldown per enemy. | `scripts/meta/spec_combat.gd:heat_mark, fire_hit_mult` |
| XUF01 short | Burn foe in Field gains 2s Heat Mark, next Fire hit +10%; cooldown 4s/target | A burning enemy in a ground field gets a {mark_s} s mark that gives its next Fire hit ×{fire_hit} damage, with a {per_target_cd_s} s cooldown per enemy. | `scripts/meta/spec_combat.gd:heat_mark, fire_hit_mult` |
| XUF03 desc | When Burn sources overlap, only the strongest active Burn remains. | New Burn sources replace weaker active Burns and are blocked by an equally strong or stronger Burn. | `scripts/meta/spec_combat.gd:burn_fx` |
| XUF03 short | Only strongest active Burn remains when Burn sources overlap | New Burn sources replace weaker active Burns and are blocked by an equally strong or stronger Burn. | `scripts/meta/spec_combat.gd:burn_fx` |
| XUE04 desc | If a chain has no next target, it makes one nearby bridge search at 1.5× range. | When a chain runs out of targets, it can search once at ×{range_mult} range. | `scripts/meta/spec_combat.gd:chain_pick` |
| XUE04 short | Bounce makes 1 nearby bridge search at 1.5× range if no next target | When a chain runs out of targets, it can search once at ×{range_mult} range. | `scripts/meta/spec_combat.gd:chain_pick` |
| XUE02 desc | The first chain bounce deals +10% damage. | Multiplies the first chain hop's power by {power}. | `scripts/meta/spec_combat.gd:chain_mods; combat_propagators.gd:chain` |
| XUE02 short | First Bounce deals +10% damage | Multiplies the first chain hop's power by {power}. | `scripts/meta/spec_combat.gd:chain_mods; combat_propagators.gd:chain` |
| XUE07 desc | Chains have 1 fewer hop (minimum 1); each hop keeps 10 percentage points more power. | Changes chain hop count by {hops_add}, down to {min_hops}, and adds {hop_power_add_pct} percentage points to hop power retention. | `scripts/meta/spec_combat.gd:chain_mods; combat_propagators.gd:chain` |
| XUE07 short | Each Bounce hop keeps +10 percentage points power, but Bounce has 1 fewer hop (min 1) | Changes chain hop count by {hops_add}, down to {min_hops}, and adds {hop_power_add_pct} percentage points to hop power retention. | `scripts/meta/spec_combat.gd:chain_mods; combat_propagators.gd:chain` |
| XUE08 desc | Grafts on the chain slot trigger once per chain at ×1.25 power; their payload continues along the chain. | Applies the chain's graft payload once at ×{power} power and carries it along subsequent hops. | `scripts/combat_propagators.gd:chain` |
| XUE08 short | Bounce-slot Graft triggers once per sequence at ×1.25 power; payload travels along it | Applies the chain's graft payload once at ×{power} power and carries it along subsequent hops. | `scripts/combat_propagators.gd:chain` |
| XUE03 desc | Chains skip targets this tower chained to in the last 0.5 s. | Chains skip enemies this tower chained to during the last {window_s} s. | `scripts/meta/spec_combat.gd:chain_pick` |
| XUE03 short | Bounce skips targets hit by this tower's Bounce in the last 0.5s | Chains skip enemies this tower chained to during the last {window_s} s. | `scripts/meta/spec_combat.gd:chain_pick` |
| XUE01 desc | For 1.5 s, chains prefer enemies this tower has not hit, from the second hop onward. | After the first hop, chains prefer enemies this tower has not hit in the last {window_s} s. | `scripts/meta/spec_combat.gd:chain_pick; combat.gd:deal` |
| XUE01 short | Bounce prefers enemies not hit by this tower from hop 2 for 1.5s | After the first hop, chains prefer enemies this tower has not hit in the last {window_s} s. | `scripts/meta/spec_combat.gd:chain_pick; combat.gd:deal` |
| XUE06 desc | Chains gain 1 hop; each hop keeps ×0.9 power. | Adds {hops_add} chain hop and multiplies the power kept per hop by {hop_power_mult}. | `scripts/meta/spec_combat.gd:chain_mods; combat_propagators.gd:chain` |
| XUE06 short | Bounce gains 1 hop; each keeps ×0.9 power | Adds {hops_add} chain hop and multiplies the power kept per hop by {hop_power_mult}. | `scripts/meta/spec_combat.gd:chain_mods; combat_propagators.gd:chain` |
| XUE10 desc | Chains gain 2 hops; after the second hop, each further hop keeps 15% less power. | Adds {hops_add} chain hops and reduces power on hops after the second by {decay_after_2_pct}% per additional hop. | `scripts/meta/spec_combat.gd:chain_mods; combat_propagators.gd:chain` |
| XUE10 short | Bounce gains 2 hops; after hop 2, each further hop keeps 15% less power | Adds {hops_add} chain hops and reduces power on hops after the second by {decay_after_2_pct}% per additional hop. | `scripts/meta/spec_combat.gd:chain_mods; combat_propagators.gd:chain` |
| XUE05 desc | For 3 s, chains prefer enemies this tower has not hit, from the first hop onward. | From the first hop, chains prefer enemies this tower has not hit in the last {window_s} s. | `scripts/meta/spec_combat.gd:chain_pick; combat.gd:deal` |
| XUE05 short | Bounce prefers enemies not hit by this tower from hop 1 for 3s | From the first hop, chains prefer enemies this tower has not hit in the last {window_s} s. | `scripts/meta/spec_combat.gd:chain_pick; combat.gd:deal` |
| XUP09 desc | Poison-tick grafts trigger at most once per 0.5 s per target, at ×1.2 power; intervening ticks are skipped. | Poison-tick grafts fire at ×{power} power, no more than once per target every {cd_s} s. | `scripts/combat_statuses.gd:tick` |
| XUP09 short | Poison-tick Graft: max 1/0.5s per target at ×1.2 power; intervening ticks skipped | Poison-tick grafts fire at ×{power} power, no more than once per target every {cd_s} s. | `scripts/combat_statuses.gd:tick` |
| XUP06 desc | Poisoned deaths copy half the stacks (at least 1) to the nearest enemy. Copies cannot spread again. | Death copies {frac_pct}% of each active Poison stack count to the nearest enemy within {range_tiles} tiles, rounding down with a minimum of one. Copies cannot spread again. | `scripts/meta/spec_combat.gd:poison_death` |
| XUP06 short | Poison death: half the stacks (min 1)→nearest enemy; copies can't spread again | Death copies {frac_pct}% of Poison stacks to the nearest enemy within {range_tiles} tiles, at least one. | `scripts/meta/spec_combat.gd:poison_death` |
| XUP07 desc | At the poison stack cap, new applications add +1 intensity instead of losing a stack (up to +2 per status record). | Applications at the Poison cap raise intensity up to {max_add} times per status record. | `scripts/combat_statuses.gd:apply_status` |
| XUP07 short | At Poison stack cap, applications add +1 intensity, no stack loss (max +2 per record) | Applications at the Poison cap raise intensity up to {max_add} times per status record. | `scripts/combat_statuses.gd:apply_status` |
| XUP10 desc | Poisoned deaths copy all stacks to the nearest 2 enemies within 1.5 tiles; copies cannot spread again. In exchange, all poison deals 20% less damage. | Death copies active Poison stacks to up to {targets} nearby enemies, and Poison ticks deal ×{tick_mult} damage. Copies cannot spread again. | `scripts/meta/spec_combat.gd:poison_death; combat_statuses.gd:tick` |
| XUP10 short | Poison death: all stacks→nearest 2 foes ≤1.5 tiles, no re-spread; Poison damage -20% | Death copies active Poison stacks to up to {targets} nearby enemies, and Poison ticks deal ×{tick_mult} damage. Copies cannot spread again. | `scripts/meta/spec_combat.gd:poison_death; combat_statuses.gd:tick` |
| XUP05 desc | Marks enemies one stack below the poison threshold without changing the stack cap. | Marks enemies within {before} stack of the Poison cap while still below it. | `scripts/meta/spec_combat.gd:poison_mark` |
| XUP05 short | Enemies 1 stack below Poison Threshold are marked; stack cap unchanged | Marks enemies within {before} stack of the Poison cap while still below it. | `scripts/meta/spec_combat.gd:poison_mark` |
| XUC03 desc | Each graft node triggers only once per delivery (its earliest chance), at ×1.15 power. | Each targeted tower graft triggers at its first opportunity per delivery at ×{power} power. | `scripts/meta/spec_combat.gd:graft_gate` |
| XUC03 short | Each Graft node triggers once per delivery at its first chance, ×1.15 power | Each targeted tower graft triggers at its first opportunity per delivery at ×{power} power. | `scripts/meta/spec_combat.gd:graft_gate` |
| XUC09 desc | Repeated hits from the same graft on one target within 0.2 s merge into its next trigger, up to ×2 power. | Same-tower, same-graft hits on a target within {window_s} s are folded into its next activation at up to ×{cap} power. | `scripts/meta/spec_combat.gd:graft_gate` |
| XUC09 short | Same-Graft hits on one target within 0.2s merge into the next trigger, up to ×2 power | Same-tower, same-graft hits on a target within {window_s} s are folded into its next activation at up to ×{cap} power. | `scripts/meta/spec_combat.gd:graft_gate` |
| XUC07 desc | A graft that would hit the same enemy again within 1 s is redirected to the nearest other enemy within 1.5 tiles. | A repeat from the same tower and graft on the same enemy within {window_s} s redirects to the nearest other enemy within reach when available. | `scripts/meta/spec_combat.gd:graft_gate` |
| XUC07 short | Graft repeat on same enemy within 1s redirects to nearest other within 1.5 tiles | A repeat from the same tower and graft on the same enemy within {window_s} s redirects to the nearest other enemy within reach when available. | `scripts/meta/spec_combat.gd:graft_gate` |
| XUC05 desc | Delayed graft effects (meteor, ring, replay) last 0.25 s longer and deal ×1.15 damage. | Delayed grafts wait {delay_s} s longer and activate with ×{power} power. | `scripts/meta/spec_combat.gd:late_graft` |
| XUC05 short | Delayed Graft effects (meteor, ring, replay) last 0.25s longer and deal ×1.15 damage | Delayed grafts wait {delay_s} s longer and activate with ×{power} power. | `scripts/meta/spec_combat.gd:late_graft` |
| XUT15 desc | A different tower body within 2 tiles gives ×1.08 damage; does not stack. | A different tower body within {tiles} tiles grants ×{power} rune power once. | `scripts/meta/spec_towers.gd:power` |
| XUT15 short | Another tower body within 2 tiles grants ×1.08 damage; no stacking | A different tower body within {tiles} tiles grants ×{power} rune power once. | `scripts/meta/spec_towers.gd:power` |
| XUT08 desc | When two different towers hit the same enemy within 1 s, the hit deals +10% damage; 2 s cooldown per target. | A hit within {window_s} s of another tower's hit on the same enemy deals ×{hit} damage, with a {cd_s} s cooldown per target. | `scripts/meta/spec_towers.gd:hit_mult` |
| XUT08 short | Two towers hitting the same enemy within 1 s: +10% damage (cooldown 2 s per target) | A hit within {window_s} s of another tower's hit on the same enemy deals ×{hit} damage, with a {cd_s} s cooldown per target. | `scripts/meta/spec_towers.gd:hit_mult` |
| XUT23 desc | Towers at least 5 tiles from every other tower deal ×1.15 damage; towers with a neighbor within 2 tiles deal ×0.9. | Towers at least {far_tiles} tiles from all others gain ×{far} rune power, and those within {near_tiles} tiles of another tower use ×{near} power. | `scripts/meta/spec_towers.gd:power` |
| XUT23 short | Towers ≥5 tiles from all others: ×1.15 damage; neighbor within 2 tiles: ×0.9 | Rune power is ×{far} at least {far_tiles} tiles from others, and ×{near} within {near_tiles} tiles of another tower. | `scripts/meta/spec_towers.gd:power` |
| XUT20 desc | Ground fields are 15% larger when another tower is within 2 tiles. | A tower's fields gain ×{radius} radius if another tower is within {tiles} tiles. | `scripts/meta/spec_towers.gd:field_radius` |
| XUT20 short | Field size +15% with another tower within 2 tiles | A tower's fields gain ×{radius} radius if another tower is within {tiles} tiles. | `scripts/meta/spec_towers.gd:field_radius` |
| XUT02 desc | Towers at least 6 tiles from the castle gain +1 range against enemies in the first half of the path. | Towers at least {min_tiles} tiles from the castle gain {range_add} range against enemies in the first half of the route. | `scripts/meta/spec_towers.gd:range_bonus; tower.gd:in_range` |
| XUT02 short | Towers ≥6 tiles from castle gain +1 range vs enemies in the first half of the path | Towers at least {min_tiles} tiles from the castle gain {range_add} range against enemies in the first half of the route. | `scripts/meta/spec_towers.gd:range_bonus; tower.gd:in_range` |
| XUT04 desc | A tower whose range covers two path segments marks an enemy in the first segment and deals +15% damage to it in the next. | If a tower covers multiple route sections, its hits mark enemies in the first and deal ×{hit} damage to those enemies in later sections. | `scripts/meta/spec_towers.gd:hit_mult, segments` |
| XUT04 short | Tower range covering 2 path segments: mark enemy in first, deal +15% damage in next | If a tower covers multiple route sections, its hits mark enemies in the first and deal ×{hit} damage to those enemies in later sections. | `scripts/meta/spec_towers.gd:hit_mult, segments` |
| XUT11 desc | Different tower bodies within 2 tiles share their target. | Towers prefer the in-range target of a different tower body within {tiles} tiles. | `scripts/meta/spec_towers.gd:sibling_target` |
| XUT11 short | Different tower bodies within 2 tiles share their target | Towers prefer the in-range target of a different tower body within {tiles} tiles. | `scripts/meta/spec_towers.gd:sibling_target` |
| XUT16 desc | Towers avoid a target at least 4 tiles from them when another target is available. | A tower picks an alternative target when another tower at least {min_tiles} tiles away already aims at its candidate and an alternative is available. | `scripts/meta/spec_towers.gd:avoid; tower.gd:_acquire` |
| XUT16 short | Towers skip targets ≥4 tiles away if another target is available | A tower picks an alternative target when another tower at least {min_tiles} tiles away already aims at its candidate and an alternative is available. | `scripts/meta/spec_towers.gd:avoid; tower.gd:_acquire` |
| XUT17 desc | Marker’s illumination lasts 1 s longer. | Marker illumination lasts {extra_s} s longer. | `scripts/meta/spec_towers.gd:support_extra; tower.gd:apply_body` |
| XUT17 short | Marker illumination lasts 1s longer | Marker illumination lasts {extra_s} s longer. | `scripts/meta/spec_towers.gd:support_extra; tower.gd:apply_body` |
| XUT19 desc | Towers deal +6% damage to enemies in their own third of the path. | A tower deals ×{power} damage to enemies in the route third nearest its position along the path. | `scripts/meta/spec_towers.gd:hit_mult, _own_s` |
| XUT19 short | Towers deal +6% damage to enemies in their own third of the path | A tower deals ×{power} damage to enemies in the route third nearest its position along the path. | `scripts/meta/spec_towers.gd:hit_mult, _own_s` |

## N8 — Ön ölçüm ve fiyatlar

Standart açılış kaynaklarıyla, Expert profili ve ilk haritada, `dt=0,05`
kullanılıyor. Mevcut araştırma botu açılabilir içerikleri açık tutuyor. Önceki dengeyi yeniden kuran ölçüm ayarı, gövde çarpanını 1'e,
itiş mesafesi çarpanını 1'e ve tüccar dönüşümünü sıfıra getiriyor. Brüt
gelir başlangıç cüzdanını içermiyor. Her kontrol noktasına yalnızca dalgayı
bitirmiş tohumlar giriyor. Patron kaçıp dalga yinelenirse, başarıyla
ilerleten denemeye kadarki brüt gelir toplanıyor. Gelir defteri her dalga ve para birimi için
cüzdan dengesini doğruluyor.

| Dalga | Tohum | Brüt mana | Brüt taş | Mana / taş |
| --- | ---: | ---: | ---: | ---: |
| 5 | 3 | 813,40 | 38 | 21,405 |
| 10 | 3 | 2799,50 | 227 | 12,333 |
| 20 | 3 | 11028,00 | 1141 | 9,665 |
| 5 | 4 | 815,40 | 38 | 21,458 |
| 10 | 4 | 2827,30 | 222 | 12,736 |
| 20 | 4 | 11294,50 | 1242 | 9,094 |

İlk iki tamamlanmış Expert profili `tests/artifacts/qol-n/income/expert-3.json` ve
`expert-4.json`.
V2 tüccar paketi ve seçeneksiz ödeme makbuzunu bot bağdaştırıcısı artık
yerel işlemle tamamlıyor. Beş tohumlu Novice ölüm eğrisi de aynı başlangıç
dengesiyle çalışıyor. Ortak örneklem on bir geçerli tohuma ulaştı. Oran, üç kontrol noktasında
20 geçerli örnek elde edilince kesinleştirilecek.

| Satın alma | Önceki taş | Yeni taş |
| --- | ---: | ---: |
| 1. doğrudan inşa | 8 | 7 |
| 2. doğrudan inşa | 12 | 10 |
| 3. doğrudan inşa | 18 | 15 |
| 4. doğrudan inşa | 27 | 23 |
| 5. doğrudan inşa | 41 | 34 |
| İlk fiyat, sıradan K1 gövde | 8 | 7 |
| İlk fiyat, sıra dışı K1 gövde | 10 | 9 |
| İlk fiyat, nadir K1 gövde | 14 | 12 |
| İlk fiyat, destansı K1 gövde | 20 | 17 |
| İlk fiyat, efsanevi K1 gövde | 30 | 26 |

Dalga, uzmanlık, lanet ve eser indirimi yok. V2 rün satıcısının mevcut taş etiketi, kur girilince doğal alım ve birleştirme
maliyetinden türetilir. Sınamada kur 10 enjekte edilince 400 mana örneği 50
taş verir. Üretim kuru, canlı tüccar fiyatları ve önce/sonra ölüm eğrisi bekliyor.

### Yerel cephanelik, ilk alım (taş, önce → sonra)

| Nadirlik | K1 | K2 | K3 | K4 | K5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Sıradan | 8 → 7 | 15 → 13 | 28 → 24 | 52 → 44 | 96 → 82 |
| Sıra dışı | 10 → 9 | 19 → 16 | 34 → 29 | 64 → 55 | 120 → 102 |
| Nadir | 14 → 12 | 25 → 21 | 45 → 39 | 85 → 72 | 159 → 135 |
| Destansı | 20 → 17 | 36 → 31 | 66 → 56 | 123 → 105 | 231 → 196 |
| Efsanevi | 30 → 26 | 56 → 48 | 102 → 87 | 192 → 164 | 360 → 306 |

### V2 tüccar gövdesi (taş, önce → sonra)

| Nadirlik | K1 | K2 | K3 | K4 | K5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Sıradan | 100 → 9 | 185 → 17 | 340 → 30 | 640 → 55 | 1200 → 103 |
| Sıra dışı | 125 → 12 | 232 → 20 | 425 → 37 | 800 → 69 | 1500 → 128 |
| Nadir | 165 → 15 | 306 → 27 | 561 → 49 | 1056 → 90 | 1980 → 169 |
| Destansı | 240 → 22 | 444 → 39 | 816 → 70 | 1536 → 132 | 2880 → 245 |
| Efsanevi | 375 → 33 | 694 → 60 | 1275 → 109 | 2400 → 205 | 4500 → 383 |

### V2 tüccar rünü (taş, önce → sonra)

| Rün derecesi | Normal mana karşılığı | Normal taş | Çağırma mana karşılığı | Çağırma taş |
| --- | ---: | ---: | ---: | ---: |
| K1 | 40 | 60 → ölçümde | 60 | 60 → ölçümde |
| K2 | 94 | 111 → ölçümde | 135 | 111 → ölçümde |
| K3 | 224 | 204 → ölçümde | 314 | 204 → ölçümde |
| K4 | 552 | 384 → ölçümde | 772 | 384 → ölçümde |
| K5 | 1464 | 720 → ölçümde | 2064 | 720 → ölçümde |

Örnekler alış sayacı sıfırken baz fiyatı gösterir. Yerel K1 rünleri 40 mana,
çağırma rünleri 60 mana olarak kalır. Eski taş paket, zar ve eser etiketleri
veri ve üretim formüllerini korur.

`tests/artifacts/qol-n/income-summary.json`, üç dalgayı da bitiren ortak
tohumların dalga medyanlarını ve ortak örnek havuzunun medyanını üretir.
Bu medyan, en yakın tam sayıya yuvarlanarak üretim kuru olur.

### Korunan tüccar etiketleri (taş)

| Teklif | Önce | Sonra |
| --- | ---: | ---: |
| V2 sıradan rün paketi, 2→1 | 66 | 66 |
| V2 tek rün zarı | 45 | 45 |
| V2 tek gövde zarı | 75 | 75 |
| Destansı eser | 150 | 150 |
| Efsanevi eser | 300 | 300 |

Paket ve zar fiyat kaynağı `data/quality_v1.json`. Eser fiyat kaynağı
`data/merchants_v1.json` içindeki `artifact_keeper.prices`.

### BA18 ölüm eğrisi

Mevcut `tools/balance_model.py`, beş Novice koşusunun ilk harita
sonuçlarıyla ve aynı tohumların yerel dalga tablolarıyla çalıştı.
İlk fitin girdileri ve sonucu `tests/artifacts/qol-n/death-baseline.json`.
76 sızıntısız dalgada gerçek hasar / tablo canı medyanı 1,000.

| Tohum | Önce, ilk harita ölüm dalgası | Sonra |
| ---: | ---: | --- |
| 3 | 22 | Ölçüm bekliyor |
| 7 | 22 | Ölçüm bekliyor |
| 11 | 5 | Ölçüm bekliyor |
| 19 | 22 | Ölçüm bekliyor |
| 23 | 21 | Ölçüm bekliyor |

Önceki denge ölüm medyanı 22. Tohum 11'in D5 ölümü başlangıç
dengesinde kaydedilmiştir. Diğer dört tohum D21–22'ye ulaştı.