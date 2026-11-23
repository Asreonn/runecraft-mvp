# VN3-2b Raporu — Pasif sisteminin kaldırılması, canlı oyunda gövde V2 (opencode GLM 5.3, 2026-11-19)

Görev: `TASK.md` (VN3-2b). Kapsam: rastgele kule pasif sisteminin canlı oyundan tamamen kaldırılması,
kule kimliğinin gövde V2'ye geçirilmesi, eski kayıt uyumluluğunun korunması ve testlerin güncellenmesi.
Çalışma kopyası: `work/vn3_passives/repo/` (temel: `repo_base/` = VN3-2a sonrası durum).

## 1. Sonuç özeti

- Godot tam paketi (`bash tests/run.sh`, slot betiğiyle, başsız): **14522/14522 checks passed** — FAIL yok.
- Python paketi (`bash tests/python/run.sh`, doğrudan): **exit 0 — 324 unittest (322 ok, 2 koşullu skip),
  0 failure**; mekanik 200/200, parite 2683+204+29, gövde paket MC 33/33. Paketin motor çağrıları paylaşılan
  `godot.lock`'u kendisi alır (dış `godot_sim_slot.sh` sarmalayıcısı kilitlenme yaratır; doğrudan koşuldu).
- `grep -rn -i passive repo/scripts repo/ui`: yalnız kayıt göçü/doğrulaması, bilinçli tutulan nötr/sim
  yolları, kaldırmayı açıklayan yorumlar ve Penpot sanat dosya adları (tam liste §6).
- GPU/rendered/gamescope paketleri bu görevde koşulmadı (görev metni: başsız yalnız); görsel kabul
  Claude'a aittir.

## 2. Değişen dosyalar (repo/)

**scripts/**: `towers.gd` (pasif çalışma-zamanı katmanı silindi; `is_passive`/`passive_ok` yalnız kayıt
doğrulaması), `tower.gd` (`passives` alanı yalnız v12-öncesi göç taşıyıcısı; `blood_oath` alanı ve momentum/
kan yemini/hasat/yankı kancaları kalktı; derleme artık `rl.compile_recipe` sonucu olduğu gibi), `combat.gd`
(swift_decay tik çarpanı, `ctx.echo` op ikilemesi, ertelenmiş yankı hakları, `echo_canon`, pasifle inen eşik
parametreleri kalktı; `tick_rate` yalnız işlemin kendi `tick_rate`'ini okur; `kill` artık `owner.on_kill`
çağırmaz), `rune_store.gd` (equip/remove_passive ve pasif birleştirme kolu silindi; cephanelik yalnız gövde;
`put`/`set_base`/`graft` reddi gövdeye göre), `game.gd` (equip/remove_passive, `buy_passive_pack`,
`passive_pack_cost`, `buy_base_tower` kalktı; `armory_limit`/göstergeler gövde-tek; `body_range` v2 gövdeyi
destekler; pasif sürükleme göstergesi kalktı), `packs.gd` (yeniden yazıldı: `roll_body`, `removed_value`,
`removed_kinds`, `kind_type`; üretim v2 gövde çıktısı; `generate` imzası `game` alır), `merchant_pools.gd`
(pasif teklif kolu kalktı; gövde teklifi v2 + eski konsinyasyon fiyatı; `section_for` pasifsiz),
`merchants.gd` (yol rafı v2 gövde; restock v2/v3 derece okuma; emanet çözümü `confirm_pack` + `restore`;
satılmamış pasif teklif stoktan düşer; `check_blob` eski blobları doğrular), `structures.gd` (`stones_quote`
ödülü; `passive` çanta ödülü teslimde değer öder; v2 gövde ödülü; `_room`/`_grant`/`expected_rewards`
güncel), `save_system.gd` (serialize pasifsız/blood'suz; v12 gövde kulesi boş pasif listesi taşır;
`_tower_ok` boş pasif listesini kabul eder; `migrate_bodies_v12` HER yüklemede çalışır; `blood_oath`
yalnız eski blobda doğrulanır), `economy.gd` (yorum: pasif→durağan gelir).

**ui/**: `tower_ring.gd` **silindi** (dünya pasif yuvası şeridi), `effect_explain.gd` **silindi** (pasif
bağlam sunumu), `hud_armory.gd` (tek "Kuleler" kategorisi; raf döngüsü `buy_body`), `hud_towers.gd`
(pasif ipucu makineleri silindi; gövde adı `tower_bodies_v2.json` EN/TR'sinden; `open_bodies`),
`hud_tower_card.gd` (gövde kimliği: ad, renk, G, hasar/APS; pasif satırları kalktı), `card_v8.gd` (pasif
kart yüzü ve `passive_rows` silindi; v2 gövde kartı: ikon+ad+G+hasar/APS/mekanik; engel plakası kule
merkezine (66, 54) — eski (88, 54) 132 px'lik kartın dışına taşıyordu), `merchant_panel.gd` (pasif ızgara
silindi; kale rafı açık gövdeleri satar), `merchant_skin.gd` (`body_tip` v2 gövde tanımı; `body_passive_slots`
satırı kalktı), `rune_icon.gd` (v2 gövde çizimi: veri ikonu + G ışığı), `pack_stage.gd` (seçenek adı gövde
adı; `_fits` basitleşti), `slot.gd`, `world_input.gd`, `drag_preview.gd`, `hud_tooltip.gd`, `offer_card.gd`,
`graft_ring.gd`, `craft_table.gd`, `hud.gd`, `hud_refresh.gd` (pasif sürükleme/tip kancaları kalktı),
`dev_lab.gd` (pasif verme kalktı; gövde verme + gövde inşaatçısı v2), `structure_decision.gd` (pasif ödül
ikonu → taş ikonu; `passive15_*` yalnız eser kart çerçevesi sanatı olarak kalır).

**data/**: `shop_v1.json` (6 pasif türü kalktı → `removed_kinds`; `quality_weights` yalız kule ailesi;
`passive_mult` iade teklifi için veride kalır), `merchants_v1.json` (tılsımcı `{pack:4, rune:2}`,
`pack_kinds: all`; ikon `icon_shop`), `structures_v1.json` (12 pasif havuz girdisi → `stones_quote`;
ödül/ilerleme tablosu aynı sayılarla), `tower_bodies_v2.json` (görüntü `icon` alanı: mevcut Penpot
glifleri), `artifacts_v1.json` (S02 `armory_kind: tower` + not), `towers_v1.json` (yalnız doğrulama notu).

**tools/**: `player_session.gd` (CLI: `buy_tower {body, grade}`; `socket_passive`/`unsocket_passive`
kalktı; `combine_body` eklendi, `combine_passive` takma ad), `econ_bot.gd` (`--passives` reddedilir),
`persona_bot.gd`/`persona_fork.gd`/`ui_repair_probe.gd`/`sandbox.gd` (pasif davranışları kaldırıldı veya
sese bağlandı), `terrain_gpu_audit.gd` (dekor sayımı test koşucusunun unlock kuralıyla hizalandı),
`graft_control.gd` (silinmiş dosya listeden çıktı).

**docs/**: `DECISIONS.md` (VN3-2b bölümü), `TODO.md` (VN3-2b kaydı `[~]` → kanıt bu rapor),
`PLAYER_GUIDE.md` (CLI tablosu), `CODEMAP.md` (yeniden üretildi).

**tests/**: ayrıntı §4.

## 3. Kaldırılan davranışlar ve değer yerine koymalar

| Kaldırılan | Yerine geçen | Değer kuralı |
|---|---|---|
| Tüccar pasif tekleri (`roll_offer "passive"`) | v2 gövde tekleri (aynı karışım ağırlıkları gövdeye kaymaz; tılsımcı paket+rün satar) | fiyat eski konsinyasyon teklifi (`taban × kalite çarpanı`) — AM8 kota sözleşmesi korunur |
| 6 pasif paket türü (`passive_*`) | kule paketleri v2 gövde çıktısı üretir | paket fiyatı değişmedi (`Packs.price`) |
| Kale `buy_base_tower` sınıf rafı | açık gövdeler G1 `buy_body` | `game.body_price` (nadirlik × derece çarpanı) |
| Yapı/kervan `passive` ödülü | `stones_quote` ödülü | **aynı beklenen taş değeri**: `taban kule bedeli × kademe kalite çarpanı` (eski pasif çarpanı 1,0), derinlik ölçeklemesi eski pasif kademe ilerlemesiyle aynı |
| `equip_passive`/`remove_passive`, pasif yuvaları, cephanelik pasif hücreleri | — (gövde eşyası `use_tower_body`: yerleştir/birleştir/takas) | — |
| Pasif savaş etkileri (momentum, yankı, kan yemini, hasat, sekme zinciri, yayılma, sızı, eşik, çağrı ömrü) | — (gövde mekanikleri `scripts/bodies.gd`'de zaten vardı, VN3-2a) | — |
| Ödenmiş pasif paket emaneti (eski kayıt) | yüklemede taş değerine çözülür | emanet `kept` sayısı kadar EN İYİ seçeneğin dükkân değeri; `confirm_pack` tek başına da pasif seçeneği değere çözer |
| Satılmamış pasif tüccar teklifi (eski kayıt) | stoktan çıkar | ödeme yoktu, kayıp yok; satılmış yuva kaydı kalır |
| Eski kaydın çantasındaki pasif ödül | teslimde taş değeri öder | `Packs.removed_value` |
| Eski kaydın soketli pasifleri | `migrate_bodies_v12` taş iadesi (HER yüklemede) | iade = eski dükkân teklifi (k5) |
| Dev lab pasif verme | gövde verme (body + derece) | — |
| `Towers.apply/effective/value/echo_due/has_effect/roll_pack/echo_cycle` | — (derleyici çıktısı olduğu gibi çalışır) | — |

## 4. Test değişiklikleri

**Silinen dosyalar** (kaldırılan davranışı doğruluyorlardı):
- `tests/test_passive_v1.gd` — 32 kontrol: pasif paket üretimi/dağılımı, takma, yankı çoğaltması ve taşıyıcı
  hakları, Agony/Bloom/Fracture pasif savaş etkileri.
- `tests/test_passive_v2.gd` — yankı ritim tabloları (T3 5/4), yankı-DoT ertelenmiş hakları, Breaking Point
  eşik/kademe sözleşmeleri, pasifli kayıt ritmi.
- `tests/test_spread_v2.gd` — Expanse/Chain Master yayılma dönüşümleri (`Towers.apply`/`has_effect` ile).
- `ui/tower_ring.gd`, `ui/effect_explain.gd` (kaynak dosyaları, test değil).

**Yeniden yazılan/yenilenen kontroller** (gerekçe: doğruladıkları davranış kaldırıldı; eşdeğer yeni davranış
kapsandı):
- `run_all.gd`: `fill_armory` gövde dolgusu (eski: pasif+sınıf gövdeleri); `census` kule pasiflerini saymaz.
- `test_towers.gd`: `_data_and_passives` (pasif veri/dönüşüm kontrolleri) → `_data` (sınıf sayısı, roll
  determinizmi, gövde veri şekli); `_runtime` (pasif savaş etkileri) silindi; `_items` pasif birleştirme/
  takma/paket → gövde birleştirme ve `buy_body` reddi; `_saves`: pasifli güncel kayıt yerine v4 göç fikstürü
  (iade toplamı + gövde dönüşümü) + eski pasif bloblarının reddi.
- `test_armory.gd`: `buy_base_tower` döngüsü → `buy_body` açık gövde döngüsü; pasif çanta → gövde çantası;
  escrow/satın alma akışı gövdelerle.
- `test_tower_bodies.gd`: eski sınıf eşyası merdiveni → v2 gövde akışı (yerleştir/birleştir G2→G5/takas,
  dolu cephanelikte takas). Not: tabandaki `try_build` sonrası `tower_class == cls` kontrolü zaten tutarsızdı
  (VN3-2a `configure_body`'ye geçmişti); v2 gövde beklentisiyle düzeltildi.
- `test_packs.gd`: pasif tür ailesi → kule türleri + `removed_kinds` doğrulaması + bot paket akışı gerçek
  tüccar teklifiyle.
- `test_save.gd` `_armory_saves`: güncel kayıttaki pasif gidiş-dönüşü → göç/iade beklentileri; v6 göç
  (taşma) → taşma pasiflere değil gövdeye özgü; ödenmiş pasif emaneti → çözüm (settle) testi.
- `test_v8.gd`: cephanelik düzeni tek kategori; pasif kart yüzleri → v2 gövde kart yüzü kontrolleri; ritüel
  fikstürü `tower_any`; `card_ui.passive_slots` kontrolü kalktı (kart pasifsiz).
- `run_ui.gd` (GPU paketi, bu görevde koşulmadı): `_passive_checks` → `_body_drag_checks` (gövde sürükleme);
  paket fikstürleri `tower_any`; `tower_ring` atıfları kalktı.
- `test_merchants.gd`: paket fikstür türü `tower_any`; "paid pack invalid passive" mutasyonu → "invalid body".
- `test_merchant_pools.gd`: gövde teklif derecesi v2'den (grade-1); `Packs.generate` imzası.
- `test_merchant_categories.gd`: pasif tür/pool iddiaları kalktı; `_migration` tılsımcı kolu: eski pasifli
  stok → düşürme + emanet çözümü beklentileri.
- `tests/fixtures/phase2_quote_probe.gd` + `phase2_policy_v5/v6/v7_probe.gd` (Python paketi): VN3-1b'nin
  rün ailesi kilidi bu araştırma problarını tabanda da kırıyordu (temel kopyada aynı `BOT_INVALID_PURCHASE:
  buy volcano` imzası doğrulandı, geçici `repo_probe_tmp` kopyasıyla — kopya silindi). Problara
  `run_all.gd`'nin eski fikstür kuralı (`new_runs_all_unlocked = true`) eklendi — ölçtükleri teklif/ilan
  mekaniği, unlock ilkesi değil; hiçbir iddia zayıflatılmadı. v5'in tek bayat iddiası ("same-class
  socket/rarity upgrade" için `right.tower="volley"`) gövde dünyasına göre `"sharpshooter"` yaptı
  (VN3-2a'dan beri `try_build` sınıf alanını gövdeye eşlemiyor; sınıf alanı varsayılan kalıyor).
- `test_qol.gd`: pasif tek satın alma → gövde teki; paket fikstürleri `tower_any`; kapasite `tower` türüyle.
- `test_artifacts_transactions.gd`: C02 pasif paket teklifi → gerçek paket teklifi; R08 `buy_passive_pack`
  → tüccar paketi; paket fikstürü `tower_any`.
- `test_artifacts_v2.gd`: S02 pasif yuva → kule yuvası (+8 toplam S01+S02).
- `test_structure_scale.gd`: pasif kademe ölçeklemesi → `stones_quote` ölçeklemesi + beklenen taş değeri.
- `test_structures_qa.gd`: kervan escrow pasif satırı → teslimde değer ödemesi; gövde ödülü v2 dönüşümü.
- `test_d3_tooltips.gd`: pasif ipucu tabloları → v2 gövde tanım tabloları; yerleştirilmiş kule karşılaştırması
  nötr sınıf kimliğiyle (göç sonrası gövdeye dönen kayıt aktörü yeniden nötrleştirilir).
- `test_explanations.gd`: Expanse dönüşüm/yankı bağlamı kontrolleri kalktı (derleyici kendi değerleriyle).
- `test_camp_spacing.gd`, `test_hud_al.gd`, `test_crafting_v3_ui.gd`: pasif fikstür/dolgu → gövde/`tower_any`.
- `test_player_turn.gd`: `socket_passive` reddi (yuvasız kule) → kaldırılan eylemin bilinmeyen olarak reddi;
  `buy_tower` gövdeyle.
- `test_perf_v2.gd`: `equip_passive`/`remove_passive` senaryoları → `put_armory`/`combine_armory`;
  `tower_ring` atıfları kalktı.
- `test_api.gd`: `buy_base_tower` → `buy_body`/`body_price`.
- `player_smoke.gd`: `buy_tower {body}`.
- `tests/fixtures/decor_baseline.json`: **yalnız** 3 büyük-dünya satırının `merchants_hash`'i yenilendi
  (ölçüm `tools/terrain_gpu_audit.gd --decor-counts` ile; arazi/ağaç/kamp/dekor karmaları kopyalamadan
  önce bayt-bayt eşitliği doğrulandı — yol tüccarı stoğu artık v2 gövde eşyası). Fikstürün kendisi kasıtlı
  davranış değişikliğini kaydeder; gerileme gizlemedik.
- `tests/artifacts/visual_v1/baseline/vfx.gd` (git-yoksaymış ölçüm malzemesi) ana projeden kopyalandı —
  bu kopya başlangıçta eksikti; eksikliği `visual_coverage`/`visual_qa` 10 FAIL olarak görünüyordu (yaptığım
  değişiklikle ilgisi yok).

**Dokunulmayan (güçlendirilmemiş) testler:** `test_vn3_body_items.gd` (v12 göçünün kanonik gerileme testi,
aynen geçer), `test_shop.gd`, `test_save_robust.gd`, dünya/görsel paketleri, Python testlerinin tümü
(modelledikleri pasif yalnız TARİHSEL fikstürlerde: `pre_ba18`).

## 5. Kabul ölçümleri

- `bash tests/run.sh` (slot betiğiyle, başsız, tam paket): **14522/14522 checks passed**, FAIL yok, SCRIPT
  ERROR yok (kapanıştaki `RID allocations ... leaked at exit` / `Pages in use ...` satırları `tests/run.sh`'in
  bilinen ve istisna tutulan iki kapanış tanı ailesidir). 94 test dosyasının tümü kendi içinde 0 FAIL.
  Kilit dosyalar: test_towers 704/704, test_save 184/184, test_armory 70/70, test_packs 257/257,
  test_tower_bodies 55/55, test_merchants 85/85, test_v8 275/275, test_structures 156/156,
  test_structures_qa 285/285, test_vn3_body_items 29/29 (v12 göç gerilemesi aynen geçer).
- `bash tests/python/run.sh`: **SUITE_EXIT=0** (tam paket). 38 log dosyası, **324 unittest**:
  **322 ok, 2 skipped, 0 failure, 0 error**. İki skip kanıt-varlığı koşulludur (`real-engine smoke evidence`
  ve craft15 içinde bir `s` koşullu atlaması — ikisi de tabanda aynı). Ek paket çıktıları:
  `test_mechanics` **200/200** senaryo; derleyici paritesi **2683/2683** + seçili **204/204** + alan
  **29/29** tarif; `graft modes` **590** parite tarifi, 0 hata; monoton vnext **429 ekleme, %2 üzeri düşüş 0**;
  eser paritesi **13/13** eser / 39 karşılaştırma; altar monotonisite 16 tarif, 0 hasar düşüşü;
  `test_vn3_odds` (gövde paket MC) **33/33**, `test_balance_tools` **10/10**, `test_structure_value`
  **15/15** — üçü de bu görevin veri değişiklikleriyle yeşil.
- Kalan kısıtlar: GPU/rendered/gamescope paketleri koşulmadı (görev kapsamı dışı, Claude'un host kapısı).
  `tools/econ_bot.gd --passives`, `persona_fork --remove-passive` artık bilinçli olarak reddediyor
  (pasif araştırma botlarının pasif kolları kaldırıldı).

## 6. `grep -rn -i passive repo/scripts repo/ui` sınıflandırması (143 satır)

1. **Kayıt göçü / blob doğrulaması** (bilinçli): `towers.gd` `is_passive`/`passive_ok`/`same_item` (yalnız
   kayıt); `save_system.gd` (serialize/restore taşıyıcıları, `passive_pack_serial` kayıt anahtarı,
   `unlocked.passive` alanı, `_tower_ok`/`_node_ok`, `migrate_bodies_v12` + iade teklifi `passive_mult`
   okuması); `merchants.gd` (emanet çözümü, satılmamış pasif teklif düşürme, `check_blob` eski blob
   doğrulaması); `packs.gd` `removed_kinds`/`kind_type`; `structures.gd` eski çanta `passive` ödül
   doğrulaması + teslimde değer ödemesi; `game.gd` `passive_pack_serial` (kayıt alanı) ve
   `armory_unlocked` varsayılan sözlüğü (veri anahtarı).
2. **Bilinçli tutulan nötr/sim yolları**: `tower.gd` `passives` alanı (yalnız v12-öncesi göç taşıyıcısı,
   canlıda hep boş); `game.gd`/`rune_store.gd`'deki eski eşya şekli kontrolleri (`item.has("passive")`
   doğrulaması — eski bloblar için).
3. **Kaldırmayı açıklayan yorumlar** (VN3-2b etiketli): combat/towers/tower/game/rune_store/packs/
   merchant_pools/merchants/structures/save_system/ui dosyalarındaki açıklama satırları.
4. **Penpot sanat dosya adları** (davranış değil): `structure_decision.gd` içindeki `passive15_*`
   (mevcut eser/kutsal kart çerçevesi ihracatları; yeni sanat yasak).
5. **Locale** (`scripts/locale/*.json`, 3 satır): `bodies_migrated` göç raporu (EN/TR — pasifler iade
   edildi der) ve `artifact_S02_desc` (eski pasif hücrelerin kule hücresine döndüğü notu).

## 7. Açık sorular (kullanıcı kararı bekler)

1. **Tüccar tek gövde fiyatı:** v2 gövde eşyası eski konsinyasyon fiyatıyla satılıyor (AM8 kota sözleşmesini
   korumak için). G1 Hunter ~8 taş iken G5 nadir gövde ~32 taş — gövde `body_price` ölçeğiyle (×3,75'e kadar)
   arası açık; kalibrasyon VN3-4b ölçümüne bırakıldı.
2. **S02 eseri:** pasif yuvaları kule yuvalarına çevrildi (+4 kule hücresi; S01+S02 birlikte +8). Denge
   ölçümü VN3-8'de.
3. **Emanet çözüm kuralı:** ödenmiş pasif paketi `kept` sayısı kadar EN İYİ seçeneğin değerini öder.
   Alternatif yorumlar (tamamen hepsini ödemek / yalnız en iyi 1'i) kasıtlı olarak seçilmedi; kayıp
   olmaması garanti, cömertlik ölçülü.
4. **Kart çerçevesi sanatı:** eser/kutsal kart `passive15_*` ihracatlarını dosya adıyla kullanmaya devam
   ediyor (yeni sanat üretmek yasak). Dosya adları bir gün yeniden adlandırılırsa yalnız metin değişir.
5. **Pasif araştırma botları:** `persona_fork` pasif müdahalesi, `econ_bot --passives`, `profile_bot`'un
   pasif satın alma ölçümleri geçersizdir (sese bağlandı / kalktı); pasif konulu tarihsel raporlar
   (`docs/research/passive_v2/`) ve `tools/passive_v2_*.gd` arşiv kaydı olarak duruyor. `test_phase2_policy`'nin
   4 probl testi tabanda da kırmızıydı (VN3-1b unlock kapısı; yukarıdaki onarım) — taban kusuru, bu görevin
   gerilemesi değil.
6. **`test_tower_bodies.gd` taban kusuru:** taban kopyada `try_build` sonrası `tower_class == cls` kontrolü
   VN3-2a'dan beri tutarsızdı (görev raporuna not; v2 beklentisiyle düzeltildi, zayıflatma değil).
7. **Tüccar V2 (sonraki faz):** charm_seller karışımı `{pack:4, rune:2}` geçici seçimdir (pasif ağırlıkları
   kaldırmanın en az invaziv yolu); L1–L5 arketip tasarımı VN3-4'te spec'e göre yeniden ele alınacak.

DONE
