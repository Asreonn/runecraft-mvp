# Supporter sistemi v1 — mimari fark raporu (24 Kasım 2026)

Kullanıcı isteği: mevcut bütün kuleler Attacker olarak etiketlenecek; hedefsiz, çevresine etki eden Supporter kuleleri
gelecek. VFX şimdilik yer tutucu, model standart kule. Varsa ağaçtaki ilgili yerlerle birleştirilecek, rün crafting bu
sistemi destekleyecek. Şimdilik **yalnız backend**, oynanabilir test için. Plan: `RuneCraft_Supporter_Sistemi_14_Kule_Uygulama_Plani.md`
(bu klasör). Kararlar: `docs/DECISIONS.md` › “Supporter sistemi v1”. Gövde kataloğu + 70 yetenek × 2 mod matrisi:
`SUPPORTER_MATRIX.md` (`python3 tools/support_report.py` ile üretilir).

## Eklenenler

| Parça | Dosya | Ne yapar |
|---|---|---|
| Rol kaydı | `data/tower_bodies_v2.json` (`role: attacker` ×14), `scripts/bodies.gd` (`role()`, `attacker_ids()`, `supporter_ids()`, `_merge_supporters`) | Tek gövde kaydı, iki rol; Supporter gövdeleri yüklemede eklenir |
| 14 gövde | `data/supporter_bodies_v1.json` | nadirlik, kapsama sağlayıcısı + parametre, saat, etkinlik, hedef politikası |
| Projeksiyon | `data/support_projections_v1.json` | roller, modlar, taban yüzdeleri, graft penceresi, grant/dönüşüm, yığılma C, Sarsıntı, **operatör → dost/düşman** tablosu |
| Derleyici + doğrulayıcı | `scripts/support/support_data.gd` | rün düğümü → SupportProgram (dal ağacı, ebeveyn kapsamı); `validate()` → `UNRESOLVED_SUPPORT_PROJECTION` |
| Kapsama + seçim | `scripts/support/support_coverage.gd` | circle/annulus/cone/attacker_area/overlap/graph/triangle; kapasite, kararlı sıralama, tutma, saatler |
| Çalışma zamanı | `scripts/support/support_runtime.gd` (`combat.support`) | 5 Hz yenileme, kule/düşman başına toplama, combat sorguları, Sarsıntı |
| Combat kancaları | `combat.gd` (`deal`, `run_event`, `mods_status_params`, `control_dur`), `combat_propagators.gd` (parametre, zincir hakkı, dönüşüm yuvası), `combat_fields.gd` (alan uzatma), `bodies.gd` (gövde mekaniği +1) | mevcut saldırı yolu kopyalanmadı; her kanca Supporter yokken tek bir `active` kontrolü |
| Düşman | `enemy.gd` (`sup_*` alanları, `jolt_factor`), `enemy_support.gd` (iyileşme kesme) | yavaşlatma/zırh/iyileşme/kontrol görünümü, Sarsıntı |
| Kule | `tower.gd` (`role()`, `support_mode`, `support_program`, `set_support_mode`) | Supporter saldırmaz; rün değişince program derlenir |
| Oyun / UI | `game.gd` (`set_support_mode`, sim adımı, yapı/satış invalidate), `ui/hud_tower_card.gd` | kule kartındaki hedef düğmesi Supporter'da Dost/Düşman değiştirir |
| Kayıt | `save_system.gd` | `support_mode` (yoksa dost); gövde/derece/rün mevcut alanlarla |
| Ağaçlar | `tools/meta/trees_v3.py` → `data/meta/grace_v3.json`, `spec_v3.json`; `level_sim.py --write` | 14 Lütuf açılımı, ST11/ST12 |
| Metin | `scripts/locale/{en,tr}.json` | mod adları/ipucu, roller, Sarsıntı, ağaç adları, etki metinleri |
| Sandbox | `tools/sandbox.gd` (`mode`), `docs/sandbox/support_demo*.json` | oynanabilir ölçüm |
| Test | `tests/test_support_system.gd`, `tests/python/test_trees_v3.py` | plan §9 senaryoları |

## Oynanabilir test

- **Oyunda:** Geliştirici Laboratuvarı'nda (Dev Lab) gövde listesinde `support_*` gövdeleri var: “gövde ver” ile
  envantere alın ya da doğrudan kuleye takın. Kuleye rün takın. Kule kartındaki hedef düğmesi Supporter'da
  **Dost / Düşman** arasında geçiş yapar. Normal oyunda Çekirdek Lütuf'tan 1 puanla açılır ve mağaza havuzuna girer.
- **Ölçüm:** `bash tools/sandbox.sh docs/sandbox/support_demo.json tests/artifacts/support_demo.json` (dost) ve
  `support_demo_enemy.json` (düşman). Kontrol için `support_demo_base.json` kullanılır (aynı yer, eşleşmeyen rün).
  Sayaçlar: `support.<tid>` (eklenen pay), `support.grant.*`, `support.extend.*`, `support.transform`,
  `support.hop_refund`, `support.jolt`, `support.amp`, `support.vuln`.

## Referans tarif `poison3{poison_tick:[electric2:chain{chain:[meteor2:meteor_area]}]}`

| Mod | Derinlik 0 (Zehir) | Derinlik 1 (Sekme) | Derinlik 2 (Krater) |
|---|---|---|---|
| Dost | zehir etiketli hasar ×(1+%16·etkinlik), üretmeyen kuleye zehir yok | zehir üreten Attacker: sekme +1 (0→1 hafif grant, 3→4 uzatma) | sekme isabeti küçük alan (olay gücünün %35'i, yarıçap ×0,6) |
| Düşman | alandaki herkes zehirden %12·etkinlik fazla alır, geçmiş şartı yok | son 3 sn'de zehir almış düşmandan çıkan sekme hak harcamaz (yeni sekme vermez) | o korunmuş sekmenin hedefine Sarsıntı |
