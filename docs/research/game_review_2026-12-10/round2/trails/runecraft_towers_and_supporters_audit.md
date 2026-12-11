# Trail: RuneCraft towers and supporters audit
session `ses_d9fc4072affeWxprRHhfnlemEw`, about 68.7 M tokens read; no report was written.


**REASONING:**

Let me start by reading the required files.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303

**REASONING:**

Let me read the key files. Start with bodies.gd, supporter data, support/ scripts, design docs, DECISIONS, TODO. This is a big task. Let me systematically read.

First, let me look at directory structure.

- READ `game/docs/DECISIONS.md` lines 1-200
- GLOB `{"pattern": "game/scripts/support/*"}`

```
game/scripts/support/support_runtime.gd
game/scripts/support/support_coverage.gd
game/scripts/support/support_data.gd
```
- GLOB `{"pattern": "game/docs/design/supporter/*"}`

```
game/docs/design/supporter/SUPPORTER_V1.md
game/docs/design/supporter/SUPPORTER_MATRIX.md
game/docs/design/supporter/RuneCraft_Supporter_Sistemi_14_Kule_Uygulama_Plani.md
```

**REASONING:**

Let me read the supporter design doc, DECISIONS sections about supporter, TODO.md, and the code files.

- READ `game/docs/design/supporter/SUPPORTER_V1.md` lines 1-44
- GREP `{"pattern": "Supporter|supporter|VN3|QOL-N", "path": "game/docs/DECISIONS.md"}`

```
Found 38 matches
game/docs/DECISIONS.md:
  Line 1373: ## VN3 — Kule gövdeleri V2, unlock, ortak kalite roll'u (18 Kasım, Claude)

  Line 1375: Kaynak: kullanıcının VN3 görevi + `docs/design/vn3/*_V2.md`; plan ve kararlar `docs/design/vn3/VN3_PLAN.md` (K1–K8).

  Line 1385:   eser yok, Legendary gövde yok. Tüm üreticiler filtreden geçer; kilit yalnız yeni içeriği keser. VN3 öncesi kayıtlar

  Line 1390:   kalibrasyon VN3-4b'de.

  Line 1393: - **V1 tüccar taş kotası (VN3-2b sonrası):** gövde tekleri yerli gövde fiyatıyla (`game.body_price`, nadirlik ×

  Line 1397: - **Yapılar, kamplar, tüccar tezgâhları (VN3-6b, 19 Kas):** kullanıcı referans setine göre `assets/props/v2/`

  Line 1400: - **Tüccar V2 yalnız yeni koşularda (VN3-4, 19 Kas):** `merchants.v2` bayrağı yeni koşuda açılır ve kayıtta

  Line 1408: - **Hasar defteri (VN3-5c/5d):** yalnız gösterim; `combat.deal`'in zaten saydığı uygulamayı kaydeder. Kuleler haritalar

  Line 1411: - **Gövde modeli görünümü (VN3-6a):** simülasyon `SIM_RUNE_Y` ile aynı kalır; yalnız görünen rün yüksekliği ve

  Line 1413: - **Kulenin kendi vuruşu yok (kullanıcı, 19 Kas — VN3 K1'i değiştirir):** "kulelerin base vuruşları olmamalı, rün vuruşu

  Line 1559: - **VN3-2e erken crafting (20 Kas; `tools/vn3/early_craft_probe.gd`, `docs/research/vn3_early_craft/REPORT.md`):** başlangıç

  Line 1562: - **VN3-5a tüccar risk yüzdesi gösterilmez (20 Kas):** spec "risk % ödeme öncesi görünür" diyor; kullanıcının kalıcı tercihi

  Line 1564: - **VN3-5b kule kartı (20 Kas):** üçüncü satır bu dalganın hasarı ve gerçek can kısmı (`damage_ledger`); döküm Ekstra Detaylar'da.

  Line 1565: - **VN3-8 denge simi belirlenimciliği (20 Kas):** VN2'deki "alt küme ≠ tam koşu" sapmasının beş kök nedeni bulundu,

… (47 more lines)
```

**REASONING:**

Let me read DECISIONS around lines 1373-1420 (VN3), 2169-2240 (Supporter), and 2419+ (QOL-N), 2800-2860 (economy details).

- READ `game/docs/DECISIONS.md` lines 1373-1422
- READ `game/docs/DECISIONS.md` lines 2169-2243
- READ `game/docs/DECISIONS.md` lines 2419-2463

**REASONING:**

Now let me read TODO.md for player's words about this area. It's Turkish. Search for support/tower related entries.

- GREP `{"path": "game/TODO.md", "pattern": "[Ss]upporter|destek|Destek|gövde|Gövde|kule|Kule|Sarsıntı", "limit": 120}`

```
Found 120 matches
game/TODO.md:
  Line 10: - [x] **Oyun kıran hata — kale kuleleri SATILDI:** kök neden işaret uyuşmazlığı: backend sınırsızı `stock: -1` gönderir, UI `stock <= 0`'ı satıldı sayardı → hepsi kilitli görünürdü. Düzeltme: yalnız `stock == 0` satıldı (`ui/merchant_panel.gd`, sandık + döviz satırları dahil). Backend alımı zaten çalışıyordu.

  Line 25:     - Kale: duvarlardaki üç sahte "kapı" sancaklı payandaya döndü (tek kapı = kapı kulesi), kale çatısındaki 4 altın küp gitti, kristalin altına basamaklı mavi kaide; mor kapı ve iç kapı mavi + altın bant; avluda mermer yol.

  Line 34:     - Tüccar tezgâhları: arka yüze tezgâh renginde asılı tabela (rün / kule / mücevher / zar); rün malları koyu taş; mimarın mavi tepsisi çizimli plan; kopuk tente basamakları birleşti; tabela braketi; çimdeki kırıntılar silindi. Kale tezgâhı: pencere ahşap pervazı, mallar (mavi kumaş, sandık, altın), üç duvara mavi-altın sancak.

  Line 35:     - Maden (Claude, sıfırdan, aynı ayak izi): krem taş zemin, basamaklı kaya, krem kemer + ağır ahşap çerçeveli karanlık ağız, raylar, kristal + altın dolu vagon, makaralı ahşap kule + mavi çatı, kristal kümeleri, fener; havada parça yok.

  Line 37:     - Açık: kale kulelerini yükseltme ve tezgâh çatı üstü süsleri (oyun kodunun eklediği parçalar) bu turda değişmedi.

  Line 41:   - [x] Tüccar v4 oyun içi çekim: `tests/artifacts/merchant_v4_shot/03_bazaar.png` (8 rün, kale kuleleri 5/8, SATILDI yok).

  Line 47: - [x] **P1 Kullanıcı:** "Paketler şu anda nasıl, nadirlik dengesi?" → ölçüldü: ekonomi tersti (küçük 1,8–2,5×, mega 1,0–1,6× değer), kart garantisi zorlanmıyordu (büyükte %30 common, başta megada %100 alt nadirlik), derece nadirliğe yapışıktı. Kullanıcı: "common ile rare aynı paketten çıkmasın, karar zorlaşsın" → `merchants_v3.json packs.*.rarity_weights` (küçük common/uncommon, büyük uncommon/rare, mega rare/epic/legendary) + ayrı `grade_weights`; bandında açık gövde yoksa sandık satılmaz, şampiyon ödülü bir küçüğe iner. Ölçüm: değer küçük 1,28×, büyük 1,43×, mega 1,65× (orta oyun). Test: test_pack_bands (11), tüccar/paket 1338 yeşil.

  Line 48: - [x] **P3 Kullanıcı:** "Paketlerden eser paketleri de olacak, ayarla ve uygula; paket açılışını cilala, açılışı ve seçimi GIF olarak at" + "kule/rün paketi G5'e kadar; eser paketi normalden ucuz, nadirliğe göre ve seçenek sayısına göre artsın (biraz kumar)" → eser sandıkları (`artifact_packs`: küçük common, büyük rare, mega epic/legendary; 2–4 kart, fiyat = tek eser × 0,6/0,75/0,9; Eser Bekçisi getirir; eser yuvası doluysa satılmaz), altıgen kabartmalı Fabrika sandığı, `card_v8` eser yüzü, `merchants.confirm_pack` eser teslimi; kule/rün sandıkları G5'e kadar ve ağaç derece sınırını aşabilir; açılış cilası (yelpaze dağıtım + dönüş, kenardan açılan kart, süzülme, üstüne gelince kalkıp eğilme, seçili kart havada); GIF'ler `tools/pack_gif.gd` + `tools/pack_gif.py` ile çekilip gönderildi. Testler: test_pack_bands 13, tüccar/paket 1337.

  Line 49: - [x] **P4 Kullanıcı:** "'Tüm rünlerle uyumlu' yazısı ve ilk ikisinin baştan açık olması iyi değil; 9 sandık (kule/rün/eser × 3) 3D render; sandıklar birbirinin üst seviyesi gibi hissettirmiyor; kapak ve gövde hareketli 3D açılış; otomatik seçim olmasın, Tut biri seçilene kadar pasif; GIF olarak birkaç varyant" → etiket kalktı, bütün kartlar kapalı gelir (oyuncu açar, Boşluk hepsini), tıklama yalnız seçer + Tut düğmesi alır, ön seçim yok; `chests_v4.py` tek parametrik sandık (aile = biçim + renk, kademe = boy + süs: küçük sade, büyük köşe kaplaması/çerçeveli amblem, mega altın bant/taç/köşe taşı); render 56/72/128 (boyut farkı görünür), tüccar kartlarında 3D render; `ui/chest3d.gd` + paket ritüelinde menteşeli kapakla 3D açılış; 5 GIF varyantı gönderildi. Testler 1339 yeşil.

  Line 50: - [x] **P4 Kullanıcı (nadirlik + derece, son karar):** "nadirlik için renkli halka yeterli; derece Roma rakamı + G2/G3 birleşimi (çerçeve malzemesi); II ve III daha belirgin; noktalar güzel değil; iki kulenin glifi neden farklı boyda" → `ui/rune_icon.gd`: kulede ışınsız yuva + taştaki halkanın üstüne tam oturan renkli halka; derece = alt dudakta I–V şeridi + çerçeve: II ince çelik köşe bantları, III kalın koyu demir köşeler, IV çelik köşe + iç kenar, V gümüş köşe + tepe taşı + yan çiviler; rün ışığı yalnız rünün arkasında, kendi renginde; glifler sanat alanına göre aynı kutuya oturuyor. Önizleme `tools/grade_preview.gd`, seçenek sayfası `tools/rarity_grade_alts.gd`.

  Line 56: - [~] **P4 Kullanıcı (tüccar sistemi v4):** tasarım `docs/design/MERCHANTS_V4.md`; Codex hesap 1 sınıra takıldı, hesap 2 modeli desteklemedi → Claude bitirdi ve birleştirdi: kale rünleri (8 + kategori mektubu), kale kuleleri (4 + harita başı 1, en çok 8), 7 meslek (özellikleri: kur, iyileştirme, havuz), kaleye yerleşme/değiştirme, harita içi fiyat düşüşü yok + gelir ölçeği, kumarbaz sandığı, rahip onarımı, demirci sökmesi (seçili kule), meslek olayları (14) + koşul `resident`, ağaç (Kale Konağı, M4–M6), eski kayıt dönüşümü, arayüz (kale kuleleri, tüccar başı "Kaleye ekle", dolu kalede değiştirme). Hedefli testler 2326/2326; tam koşu sürüyor. — kale tüccarı başta 4 kule + 8 rün; kategori seçimi (8'den fazla rün açılınca); kule/rün/dövizci/paketçi/kumarbaz/rahip/demirci meslekleri, kaleye ekleme (azami sayı ağaçtan); fiyat artışı düşmesin, gelire göre; dövizci kuru rastgele aralık; rahip harita başı mana ile kale canı; eser bekçisi kalkar (eser: boss + paketçi); kumarbaz sandığı her şey çıkabilir; meslek havuzları kale mektuplarına; demirci pahalı kule sökme; çelişen ağaç açıklamaları düzeltilecek.

  Line 61: - [x] Açık görsel kararlar (kullanıcı, 9 Ara akşam): mektup kartları kısalmasın (sabit 304 px kalır), tezgâhta kuleler glif kalsın (3D görüntü yok). Deneme değişiklikleri geri alındı.

  Line 64: - K2 bitti: Aşındırma değerleri dengelendi (yığın başına G3 %2, G4 %2,5, G5 %3 → tam yığında %8/12,5/24; Taş G5 zırh kırma %30 en güçlü kalır); zehir iyileşme kesmesi G1 %20 → G5 %40. Eski "İyileşme Baskısı" yuvasına takılı aşılar artık Aşındırma yuvasında çalışıyor (önce "bu yuvada çalışmaz"dı). craft-explain altınları yenilendi, test_craft_explain yalnız kullanılan taşıyıcıları arıyor; destek izdüşümü StatusArmorCorrode. Godot 735 + 388, Python yeşil.

  Line 66: - Durum (kullanım sınırında kesildi, 9 Ara): K2 yapıldı — `build_spec.py` (zehir her derecede heal_supp; G3 = `corrosion` Aşındırma, `acid_shred` yığın başına zırh eritir, her DoT barındırıcısında; `ability_migrations.poison.heal_suppression→corrosion`), Godot `combat_statuses/enemy/rune_describe` + Python `sim/sim_statuses/resolver` eşli, TR/EN metinler + `locale_vnext.py` kaynağı, fabrika sigili `corrosion`, ses olayı yeniden adlandırıldı, destek izdüşümü `StatusArmorCorrode`. K1: Su "Hidrostatik Baş" → "Su Basıncı" (TR/EN, şablonlar, ağaç, üreticiler). KALAN: `craft/add` testi (eski "heal" yuvası?) incelenecek; craft-explain altın kayıtları yeniden üretilecek (su/zehir metinleri bilerek değişti); tam Godot+Python takımı tekrar; `tools/desc_audit.py` raporu (docs/research/desc_audit/report.json) doğrulanıp uygulanacak; L1 model döngüsü deneme turu sonucu (work/model_loop/) incelenip uzun koşu başlatılacak.

… (214 more lines)
```

**REASONING:**

TODO is huge. I have context on the area. Now let me read the actual code. Start with bodies.gd, supporter_bodies_v1.json, support_data.gd, support_coverage.gd, support_runtime.gd, tower.gd relevant parts, and the economy tower pricing.

Let me read bodies.gd fully (659 lines).

- READ `game/scripts/bodies.gd` lines 1-658

**REASONING:**

Now let's read support_data.gd, support_coverage.gd, support_runtime.gd.

- READ `game/scripts/support/support_data.gd` lines 1-249
- READ `game/scripts/support/support_coverage.gd` lines 1-239
- READ `game/scripts/support/support_runtime.gd` lines 1-664

**REASONING:**

Now read the data files: supporter_bodies_v1.json, support_projections_v1.json.

- READ `game/data/supporter_bodies_v1.json` lines 1-106
- READ `game/data/support_projections_v1.json` lines 1-1228
- READ `game/scripts/tower.gd` lines 1-1133
- READ `game/scripts/economy.gd` lines 1-271
- GREP `{"path": "game/scripts/game.gd", "pattern": "func (place|sell|try_build|buy_body|set_support_mode|build_tower|armory|_tower|remove_tower|move_tower)"}`

```
Found 9 matches
game/scripts/game.gd:
  Line 2384: func buy_body_reason(body_id: String, grade := 1) -> String:

  Line 2394: func buy_body(body_id: String, grade := 1) -> bool:

  Line 2433: func try_build(c: Vector2i) -> bool:

  Line 2474: func set_support_mode(t, mode: String) -> bool:

  Line 2483: func place_tower(c: Vector2i, paid: int):

  Line 2799: func sell_tower(t) -> bool:

  Line 3141: func armory_put(item) -> bool:

  Line 3145: func armory_free_slots(kind: String = "") -> int:

  Line 3176: func armory_limit(kind: String = "tower") -> int:
```
- GREP `{"path": "game/scripts/game.gd", "pattern": "armory|tower_cost|tower_refund|paid|note_body_bought"}`

```
Found 86 matches
game/scripts/game.gd:
  Line 48: var ARMORY_SIZE: int = int(Packs.data().get("armory", {}).get("size", 12))

  Line 52: var armory_unlocked: Dictionary = (Packs.data().get("armory", {}).get("unlocked", {"tower": 99, "passive": 99}) as Dictionary).duplicate()

  Line 53: var ARMORY_PER_KIND: int = int(Packs.data().get("armory", {}).get("per_kind", 99))

  Line 112: var spawn_paid: Array = []               # per entry: its cadence slot was already spent while it was held

  Line 144: var armory: Array = []                 # body items only (VN3-2b); legacy migration overflow is retained

  Line 292: 	armory.resize(ARMORY_SIZE)

  Line 1150: 					"gaps": spawn_gaps, "release": spawn_release, "paid": spawn_paid, "timer": spawn_timer}

  Line 1214: 	var paid: Array = stream.paid

  Line 1227: 			if i < paid.size() and not bool(paid[i]):

  Line 1228: 				paid[i] = true

  Line 1242: 				var was_paid: bool = head < paid.size() and bool(paid[head])

  Line 1243: 				if head < paid.size(): paid.remove_at(head)

  Line 1262: 				if not was_paid: delay += gap

  Line 1567: ## Run v3 graft coupon (bazaar / events ledger): the next graft costs half. Consumed by do_craft when a fee was paid.

… (143 more lines)
```
- READ `game/scripts/game.gd` lines 2260-2519
- READ `game/scripts/game.gd` lines 2770-2889
- READ `game/scripts/game.gd` lines 3130-3209
- READ `game/scripts/game.gd` lines 3440-3569
- GREP `{"path": "game/scripts/combat.gd", "pattern": "support"}`

```
Found 25 matches
game/scripts/combat.gd:
  Line 80: var support = null               # Supporter runtime (scripts/support/support_runtime.gd, 2026-11-24)

  Line 81: var support_src: Dictionary = {} # VN3 K3: tower id -> [resonance tower id, aura pct] (support credit, not damage)

  Line 148: 	support = preload("res://scripts/support/support_runtime.gd").new(self)

  Line 168: 		pressure_window, support_src, auras, active_waves, active_bolts, route_streams, threshold_counters,

  Line 176: 	support.reset()

  Line 276: 		return support.status_params(o, p, ctx) if support.active else p

  Line 314: 	return support.status_params(o, q, ctx) if support.active else q

  Line 445: 	if support.active:

  Line 446: 		ops = support.with_grants(ops, ctx)        # supporter 0→1 grants on an attacker's root attack event

  Line 448: 			support.on_direct_hit(target, ctx)

  Line 962: 	if support.active and support.sup_tids.has(int(ctx.get("tower", -1))):

  Line 963: 		count("support.invariant.blocked_damage", amount)       # a supporter never deals damage (plan §1.2)

  Line 966: 	if support.active:

  Line 967: 		amount *= support.damage_factor(e, amount, element, ctx)   # ally amp × enemy vulnerability; share credited support.<tid>

… (21 more lines)
```
- GREP `{"path": "game/scripts/combat_propagators.gd", "pattern": "support|hop_free|run_event_kids"}`

```
Found 8 matches
game/scripts/combat_propagators.gd:
  Line 30: 	if cb.support != null and cb.support.active:

  Line 31: 		P = cb.support.patch_params(p, P, ctx, target)   # supporter extensions (+1 hop / fork / pierce, ×radius…)

  Line 61: 	var tx: Array = cb.support.transform_ops(p, ctx) if cb.support != null and cb.support.active else []

  Line 63: 		subs = subs + tx                                  # supporter deep graft inside this event (chain / pierce: their slot)

  Line 153: 	var tx: Array = cb.support.transform_ops(p, ctx) if reaction.is_empty() and cb.support != null and cb.support.active else []

  Line 178: 		# enemy-mode supporter Bounce: a hop leaving an eligible enemy keeps its right (2 in → 2 out); never a new hop

  Line 179: 		var free: Dictionary = cb.support.hop_free(cur, ctx) if reaction.is_empty() and cb.support != null and cb.support.active and refunds < int(cb.support.P.stack.refund_cap_per_chain) else {}

  Line 196: 			cb.support.run_event_kids(free, n, c)
```
- GREP `{"path": "game/scripts/combat_fields.gd", "pattern": "support"}`

```
Found 2 matches
game/scripts/combat_fields.gd:
  Line 132: 	if cb.get("support") != null and cb.support.active:

  Line 133: 		p = cb.support.patch_params(o, p, ctx)          # supporter field extension (×duration / ×radius)
```
- READ `game/scripts/combat.gd` lines 255-334
- READ `game/scripts/combat.gd` lines 425-484
- READ `game/scripts/combat.gd` lines 930-1049
- GREP `{"path": "game/scripts/v3_artifacts.gd", "pattern": "support_cap_reached|SUPPORT_RING|support"}`

```
Found 6 matches
game/scripts/v3_artifacts.gd:
  Line 187: ## V3S_SUPPORT_RING: at most 2 supporter towers placed on the map.

  Line 188: static func support_cap_reached(game, body_id: String, target_tower = null) -> bool:

  Line 189: 	if not has(game, "V3S_SUPPORT_RING"):

  Line 192: 	if Bodies.role(body_id) != "supporter":

  Line 194: 	if target_tower != null and is_instance_valid(target_tower) and target_tower.role() == "supporter":

  Line 198: 		if is_instance_valid(t) and t.role() == "supporter":
```
- GLOB `{"pattern": "game/tests/*support*"}`

```
game/tests/test_enemy_support.gd
game/tests/test_support_system.gd
```
- GREP `{"path": "game/scripts/towers.gd", "pattern": "func (body_ok|is_v2_body|is_body|is_passive|passive_ok|roll_rarity|roll_stats)"}`

```
Found 7 matches
game/scripts/towers.gd:
  Line 34: static func roll_rarity(run_seed: int, serial: int) -> String:

  Line 38: static func roll_stats(run_seed: int, serial: int, rarity: String) -> Dictionary:

  Line 53: static func is_passive(item) -> bool:

  Line 58: static func passive_ok(item) -> bool:

  Line 89: static func is_body(item) -> bool:

  Line 95: static func is_v2_body(item) -> bool:

  Line 112: static func body_ok(item) -> bool:
```
- READ `game/scripts/v3_artifacts.gd` lines 180-209
- READ `game/scripts/towers.gd` lines 1-131
- READ `game/tests/test_support_system.gd` lines 1-529
- GREP `{"path": "game/scripts/rune_store.gd", "pattern": "armory|func put|func free_|invalidate"}`

```
Found 37 matches
game/scripts/rune_store.gd:
  Line 11: # Monotonic UI revisions. Only successful mutations invalidate their consumers.

  Line 14: var armory_version := 0

  Line 29: func invalidate_armory() -> void:

  Line 30: 	armory_version += 1

  Line 33: func invalidate(inventory_changed := true, craft_changed := true) -> void:

  Line 41: 	invalidate(inventory_changed, craft_changed)

  Line 60: 	invalidate(true, false)

  Line 82: func free_slots(source := -1) -> int:

  Line 99: func put(node) -> bool:

  Line 109: ## Free usable armory cells (bodies only, VN3-2b: the per-kind split lost its second kind with the passive

  Line 111: func free_armory_slots(_kind: String = "") -> int:

  Line 113: 	for x in game.armory:

  Line 117: 	var room: int = game.armory_limit("tower") - used

  Line 118: 	return maxi(0, mini(room, game.armory.count(null)) - reserved)   # never more than the physically empty cells

… (45 more lines)
```
- GREP `{"path": "game/scripts/save_system.gd", "pattern": "support_mode|paid|tower_buys|supporter|armory"}`

```
Found 42 matches
game/scripts/save_system.gd:
  Line 18: ## Format version 7 separates rune inventory and armory; migrated overflow is preserved.

  Line 19: ## Format version 6 adds merchant stock, lifetime, paid pack escrow and tower body inventory.

  Line 42: 			"paid": int(t.get_meta("paid", 0)), "serial": t.tid, "name_index": t.name_index, "class": t.tower_class,

  Line 47: 		if t.role() == "supporter": tw.back()["support_mode"] = t.support_mode   # Supporter (absent = default ally)

  Line 55: 		"inventory": game.inventory.duplicate(true), "armory": game.armory.duplicate(true), "towers": tw,

  Line 56: 		"unlocked": {"inv": game.inv_unlocked, "tower": int(game.armory_unlocked.tower), "passive": int(game.armory_unlocked.passive)}, "craft": game.craft.duplicate(true),

  Line 73: 		"check_support_mode": preload("res://scripts/support/support_data.gd").valid_mode,

  Line 532: 	game.armory = decoded.armory

  Line 533: 	while game.armory.size() < game.ARMORY_SIZE:

  Line 534: 		game.armory.append(null)

  Line 538: 			_restore_armory_item(item)

  Line 551: 			_restore_armory_item(item)

  Line 575: 					_restore_armory_item(item)

  Line 576: 			var paid := maxi(0, int(t.get("paid", 0)))

… (55 more lines)
```
- READ `game/scripts/rune_store.gd` lines 80-189
- READ `game/scripts/save_system.gd` lines 30-99
- READ `game/scripts/save_system.gd` lines 520-639
- GREP `{"path": "game/data/artifacts_v3.json", "pattern": "V3S_SUPPORT_RING"}`

```
Found 1 matches
game/data/artifacts_v3.json:
  Line 869:     "V3S_SUPPORT_RING": {
```
- GREP `{"path": "game", "pattern": "V3S_SUPPORT_RING", "include": "*.json"}`

```
Found 7 matches
game/scripts/locale/tr.json:
  Line 1596:     "artifact_V3S_SUPPORT_RING_name": "Destek Çemberi",

  Line 1597:     "artifact_V3S_SUPPORT_RING_desc": "Destek gövdeleri taş tutmaz; en çok 2 destek.",

  Line 1598:     "artifact_V3S_SUPPORT_RING_short": "Destek gövdeleri taş tutmaz",


game/scripts/locale/en.json:
  Line 1596:     "artifact_V3S_SUPPORT_RING_name": "Support Ring",

  Line 1597:     "artifact_V3S_SUPPORT_RING_desc": "Support bodies cost no stones; at most 2 supports.",

  Line 1598:     "artifact_V3S_SUPPORT_RING_short": "Support bodies cost no stones",


game/data/artifacts_v3.json:
  Line 869:     "V3S_SUPPORT_RING": {
```
- GREP `{"path": "game/scripts/locale/en.json", "pattern": "SUPPORT_RING|support_ring"}`

```
Found 3 matches
game/scripts/locale/en.json:
  Line 1596:     "artifact_V3S_SUPPORT_RING_name": "Support Ring",

  Line 1597:     "artifact_V3S_SUPPORT_RING_desc": "Support bodies cost no stones; at most 2 supports.",

  Line 1598:     "artifact_V3S_SUPPORT_RING_short": "Support bodies cost no stones",
```
- READ `game/data/artifacts_v3.json` lines 862-886
- GREP `{"path": "game/docs/DECISIONS.md", "pattern": "supporters_v1|Destek Çemberi|V3S_SUPPORT_RING"}`

```
Found 1 matches
game/docs/DECISIONS.md:
  Line 2219:   her iki rolden olabilir (Supporter yalnız `supporters_v1` koşularında). Açık common Attacker 2'den azsa Attacker
```
- GREP `{"path": "game", "pattern": "supporters_v1", "include": "*.gd"}`

```
Found 10 matches
game/scripts/bodies.gd:
  Line 113: ## the supporters_v1 modifier, so old saves and frozen fixtures regenerate the same offers.

  Line 115: 	var on: bool = game != null and game.get("campaign") != null and bool(game.campaign.run.get("modifiers", {}).get("supporters_v1", false))


game/scripts/game.gd:
  Line 216: ## Supporter system (2026-11-24): new runs draw supporter bodies into merchant / pack pools (modifier supporters_v1);

  Line 345: 		campaign.run.modifiers["supporters_v1"] = true   # supporter bodies in random body pools (new runs only)


game/tests/test_bot_front_coverage.gd:
  Line 18: 	g.campaign.run.modifiers["supporters_v1"] = true


game/tests/test_support_system.gd:
  Line 494: 	var mod_was: bool = bool(g.campaign.run.modifiers.get("supporters_v1", false))

  Line 496: 	g.campaign.run.modifiers["supporters_v1"] = true

  Line 508: 	g.campaign.run.modifiers["supporters_v1"] = false

  Line 509: 	t.check(Bodies.castle_shelf(g).all(func(id): return Bodies.role(id) == "attacker"), "runs without supporters_v1 shelve Attackers only")

  Line 515: 	g.campaign.run.modifiers["supporters_v1"] = mod_was
```
- GREP `{"path": "game", "pattern": "supporters_v1", "include": "*.json"}`

```
Found 1 matches
game/data/tower_bodies_v2.json:
  Line 21:     "note": "User 2026-11-24: the castle sells a few random COMMON bodies only, at least 2 of them Attackers; the other slots may be either role. Per run (seed), from the run's open bodies (supporters only on supporters_v1 runs). If fewer than min_attackers common Attackers are open, the Attacker slots fall back to the lowest open Attacker rarity so the guarantee holds."
```
- READ `game/scripts/game.gd` lines 200-374
- GREP `{"path": "game", "pattern": "castle_shelf", "include": "*.gd"}`

```
Found 20 matches
game/scripts/bodies.gd:
  Line 70: ## Castle shelf (user 2026-11-24, data castle_shelf): `slots` random COMMON bodies of this run, at least

  Line 73: static func castle_shelf(game) -> Array:

  Line 76: 	var cfg: Dictionary = data().get("castle_shelf", {"slots": 4, "rarity": "common", "min_attackers": 2})

  Line 80: 	rng.seed = hash([int(game.get("seed_value")) if game != null and game.get("seed_value") != null else 0, "castle_shelf"])


game/tools/progression/policy.gd:
  Line 104: 	for bid in obs.castle_shelf:


game/tools/craft_advisor.gd:
  Line 509: 		if bid not in obs.get("castle_shelf", []):


game/tools/progression/ledger.gd:
  Line 138: 	var bodies_open: Array = preload("res://scripts/bodies.gd").castle_shelf(g)


game/tests/test_bot_front_coverage.gd:
  Line 124: 	var shelf_has_sup := Bodies.castle_shelf(g).any(func(bid): return Bodies.role(str(bid)) == "supporter")

  Line 193: 	custom_obs.castle_shelf = ["rhythm", "marker", "support_pulse"]


game/tools/player_obs.gd:
… (29 more lines)
```
- GREP `{"path": "game/scripts/unlocks.gd", "pattern": "func (filter|body_open|body_grade_cap)"}`

```
Found 3 matches
game/scripts/unlocks.gd:
  Line 221: func body_open(body_id: String, body_rarity: String = "") -> bool:

  Line 236: func body_grade_cap() -> int:

  Line 279: func filter(kind: String, ids: Array, body_rarity_of: Callable = Callable()) -> Array:
```
- READ `game/scripts/unlocks.gd` lines 210-299
- READ `game/data/tower_bodies_v2.json` lines 1-80
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"operator\"", "limit": 200}`

```
Found 70 matches
game/data/rune_mechanics_v1.json:
  Line 891:       "operator": "InvokeNativeAttack",

  Line 934:       "operator": "AddPeriodicPayload",

  Line 981:       "operator": "CreateField",

  Line 1034:       "operator": "ShortFork",

  Line 1088:       "operator": "ExpandingRing",

  Line 1213:       "operator": "InvokeNativeAttack",

  Line 1256:       "operator": "ApplySlow",

  Line 1300:       "operator": "CountControl",

  Line 1346:       "operator": "OnDeathFragments",

  Line 1405:       "operator": "ExpandingRing",

  Line 1538:       "operator": "InvokeNativeAttack",

  Line 1581:       "operator": "SerialChain",

  Line 1624:       "operator": "TargetLinkGraph",

  Line 1669:       "operator": "CountDischarge",

… (111 more lines)
```
- GREP `{"path": "game/scripts", "pattern": "source_effect", "include": "*.gd"}`

```
Found 10 matches
game/scripts/v3_artifacts.gd:
  Line 511: 			if cb._attributed(str(k), e.st[k], ctx) or str(ctx.get("source_effect", "")).begins_with("burn|"):


game/scripts/damage_ledger.gd:
  Line 75: 	var dot := str(ctx.get("source_effect", "")) != ""


game/scripts/support/support_runtime.gd:
  Line 420: 	var se := str(ctx.get("source_effect", ""))

  Line 536: 	if not active or not ally.has(tid) or ally[tid].grants.is_empty() or int(ctx.get("gen", 0)) != 0 or not bool(ctx.get("direct_hit", false)) or str(ctx.get("source_effect", "")) != "" or ctx.has("support_granted"):


game/scripts/combat_statuses.gd:
  Line 259: 	if str(ctx.get("source_effect", "")) == key and (int(ctx.get("source_target_eid", -1)) == int(e.eid) or (cur != null and not ctx.get("propagation_lineage", {}).is_empty())):

  Line 684: 	root["source_effect"] = key


game/scripts/combat.gd:
  Line 215: 	return {"gen": gen, "budget": ctx.budget, "non_decompressive": ctx.get("non_decompressive", false), "power": power, "carried": [], "tower": ctx.tower, "event_damage": 0.0, "element": ctx.get("element", "physical"), "mini_attack": ctx.get("mini_attack", false), "intent_origin": ctx.get("intent_origin", "direct"), "intent_uid": ctx.get("intent_uid", "unattributed"), "artifact_repeat": ctx.get("artifact_repeat", false), "artifact_child": ctx.get("artifact_child", false), "artifact_status_mult": ctx.get("artifact_status_mult", 1.0), "lineage": ctx.get("lineage", {}), "propagation_lineage": ctx.get("propagation_lineage", {}), "impact_group_uid": ctx.get("impact_group_uid", ""), "impact_group_seen": ctx.get("impact_group_seen", {}), "field_id": ctx.get("field_id", -1), "dir": ctx.get("dir", Vector2.ZERO), "source_effect": ctx.get("source_effect", ""), "source_target_eid": ctx.get("source_target_eid", -1), "intent_via": ctx.get("intent_via", ""), "delivery": ctx.get("delivery", -1), "hit_uid": ctx.get("hit_uid", ""), "valid_hit_uid": ctx.get("valid_hit_uid", ""), "path_s": ctx.get("path_s", null), "route_id": ctx.get("route_id", ""), "route_curve": ctx.get("route_curve"), "route_seed_eid": ctx.get("route_seed_eid", -1), "route_payload": ctx.get("route_payload", []), "route_defer_membership": ctx.get("route_defer_membership", false), "crit": ctx.get("crit", {}), "summon_attack": ctx.get("summon_attack", false)}

  Line 1467: 			c["source_effect"] = key

  Line 1811: 	if str(ctx.get("source_effect", "")) == key:


game/scripts/combat_propagators.gd:
… (1 more lines)
```
- READ `game/scripts/combat_statuses.gd` lines 650-709
- READ `game/scripts/combat.gd` lines 1440-1489
- READ `game/scripts/combat_propagators.gd` lines 1-220
- GREP `{"path": "game/scripts/enemy.gd", "pattern": "sup_slow|sup_armor|sup_heal|sup_control|jolt_factor|jolt_t0|jolt_stop|jolt_rec|sup_seen"}`

```
Found 15 matches
game/scripts/enemy.gd:
  Line 177: var sup_slow := 0.0                  # Supporter enemy mode (scripts/support/support_runtime.gd): aura slow / armor down /

  Line 178: var sup_armor := 0.0                 # heal cut / longer control, rewritten every support refresh (view of the aggregate)

  Line 179: var sup_heal := 0.0

  Line 180: var sup_control := 0.0

  Line 181: var jolt_t0 := -INF                  # Sarsıntı (Jolt): stop at jolt_t0 for jolt_stop s, then ease back over jolt_rec s

  Line 182: var jolt_stop := 0.0

  Line 183: var jolt_rec := 0.0

  Line 724: 	return clampf(armor + _strongest_status_value("armor_up") - maxf(reduction, sup_armor) - acid, 0.0, armor_cap)

  Line 741: 	slow = maxf(slow, sup_slow)

  Line 743: 	var final_speed_factor := slow_mult * (1.0 + haste + _strongest_status_value("speed_up")) * jolt_factor(now)

  Line 752: func jolt_factor(now: float) -> float:

  Line 753: 	var t := now - jolt_t0

  Line 754: 	if t < 0.0 or t >= jolt_stop + jolt_rec:

  Line 756: 	if t < jolt_stop:

… (1 more lines)
```
- READ `game/scripts/enemy.gd` lines 700-819
- GREP `{"path": "game/scripts", "pattern": "sup_heal|sup_control|sup_armor|sup_slow", "include": "*.gd"}`

```
Found 20 matches
game/scripts/enemy.gd:
  Line 177: var sup_slow := 0.0                  # Supporter enemy mode (scripts/support/support_runtime.gd): aura slow / armor down /

  Line 178: var sup_armor := 0.0                 # heal cut / longer control, rewritten every support refresh (view of the aggregate)

  Line 179: var sup_heal := 0.0

  Line 180: var sup_control := 0.0

  Line 724: 	return clampf(armor + _strongest_status_value("armor_up") - maxf(reduction, sup_armor) - acid, 0.0, armor_cap)

  Line 741: 	slow = maxf(slow, sup_slow)


game/scripts/combat.gd:
  Line 1381: 	if "sup_control" in e and float(e.sup_control) > 0.0 and d > 0.0:

  Line 1382: 		d *= 1.0 + float(e.sup_control)              # enemy-mode supporter: control lasts longer on it (before resistance)


game/scripts/enemy_support.gd:
  Line 80: 	if "sup_heal" in ally:

  Line 81: 		suppression = maxf(suppression, float(ally.sup_heal))      # enemy-mode supporter heal cut (strongest wins)


game/scripts/support/support_runtime.gd:
  Line 142: 		if is_instance_valid(e) and "sup_slow" in e:

… (17 more lines)
```
- READ `game/scripts/combat.gd` lines 1330-1399
- READ `game/docs/design/supporter/RuneCraft_Supporter_Sistemi_14_Kule_Uygulama_Plani.md` lines 1-80
- READ `game/docs/design/supporter/RuneCraft_Supporter_Sistemi_14_Kule_Uygulama_Plani.md` lines 80-258
- GREP `{"path": "game/scripts/combat_fields.gd", "pattern": "\"pos\"|pos =|pos:"}`

```
Found 14 matches
game/scripts/combat_fields.gd:
  Line 32: 		var p: Vector2 = f.get("pos", Vector2.ZERO)

  Line 47: 	f["pos"] = cellv(pts[-1].pos)

  Line 77: static func drop_strip(cb, strip_key: String, pos: Vector2, r: float, dur: float, template: Dictionary, event_budget = null) -> Dictionary:

  Line 85: 				pts.append({"pos": pos, "t": now, "exp": now + eff_dur})

  Line 100: 	f["pos"] = cellv(pos)

  Line 107: 	f["points"] = [{"pos": pos, "t": now, "exp": now + dur}]

  Line 130: static func make_field(cb, pos: Vector2, o: Dictionary, ctx: Dictionary) -> void:

  Line 158: 	add_field(cb, {"pos": pos, "r": float(p.r) * rm, "left": fdur, "dur": fdur, "native": nat,

  Line 185: 		f.pos = cellv(f.pos)

  Line 189: 			var same_owner_cell: bool = x.tower == f.tower and x.kind == f.kind and x.pos == f.pos and bool(x.get("artifact_child", false)) == bool(f.get("artifact_child", false)) and x.get("route_id", "") == f.get("route_id", "")

  Line 243: static func feed_fields(cb, target, pos: Vector2, ctx: Dictionary) -> void:

  Line 264: static func ash_field(cb, pos: Vector2, r: float, dur: float, dps: float, tower: int, expand: float, why: String) -> void:

  Line 266: 	add_field(cb, {"pos": pos, "r": r, "left": dur, "dur": dur, "native": nat, "subs": [], "gen": 0, "kind": "ash",

  Line 331: 			var f_pos: Vector2 = f.pos
```
- READ `game/scripts/combat_fields.gd` lines 1-120
- GREP `{"path": "game/scripts/rune_modes.gd", "pattern": "func (effective_root|collect_replacement_grafts|resolve_craft_mode)|MODE_"}`

```
Found 13 matches
game/scripts/rune_modes.gd:
  Line 5: const MODE_NATIVE_ROOT := "native_root"

  Line 6: const MODE_MECHANIC_FUSION := "mechanic_fusion"

  Line 7: const MODE_NATIVE_ATTACK := "native_attack"

  Line 8: const MODE_ROOT_REPLACEMENT := "root_replacement"

  Line 9: const MODE_LEGACY_BUNDLE := "legacy_bundle"

  Line 30: static func resolve_craft_mode(spec: Dictionary, node: Dictionary, depth: int) -> String:

  Line 33: 			return MODE_ROOT_REPLACEMENT

  Line 34: 		return MODE_NATIVE_ROOT

  Line 36: 		return MODE_LEGACY_BUNDLE

  Line 38: 		return MODE_NATIVE_ATTACK

  Line 39: 	return MODE_MECHANIC_FUSION

  Line 66: static func effective_root(node: Dictionary) -> Dictionary:

  Line 78: static func collect_replacement_grafts(node: Dictionary, outer_only_ability := "") -> Dictionary:
```
- READ `game/scripts/rune_modes.gd` lines 20-129
- GREP `{"path": "game/scripts/locale/en.json", "pattern": "support|jolt|Sarsıntı|supporter|Attacker|Saldırgan", "limit": 120}`

```
Found 104 matches
game/scripts/locale/en.json:
  Line 1005:     "inspect_enemy_support": "Sister Agnes",

  Line 1021:     "inspect_support": "Support  every {period} s · {radius} tiles\nHeal {heal}% + {flat} · cleanse {cleanse}%",

  Line 1022:     "inspect_support_buff": "Allies: armor +{armor}%, resistance +{resist}% · {seconds} s",

  Line 1026:     "inspect_status_support_buff": "Support buff",

  Line 1062:     "camp_kind_support": "Support",

  Line 1597:     "artifact_V3S_SUPPORT_RING_desc": "Support bodies cost no stones; at most 2 supports.",

  Line 1842:     "details_support": "Support given to others",

  Line 2478:     "support_mode_ally": "Ally",

  Line 2479:     "support_mode_enemy": "Enemy",

  Line 2480:     "support_mode_tip": "Support: {p}\nClick: switch Ally/Enemy (targets are automatic)",

  Line 2481:     "role_attacker": "Attacker",

  Line 2482:     "role_supporter": "Supporter",

  Line 2483:     "status_jolt": "Jolt",

  Line 2484:     "status_jolt_tip": "Stops briefly, then eases back to its current effective speed over about 1 second.",

… (179 more lines)
```
- GREP `{"path": "game/scripts/locale/tr.json", "pattern": "support_mode_|role_attacker|role_supporter|status_jolt|support_missing_link|body_stats_support|support_coverage_|support_clock_|details_body_support|st3_x_GT_support_sacrifice|intro_support_"}`

```
Found 41 matches
game/scripts/locale/tr.json:
  Line 2478:     "support_mode_ally": "Dost",

  Line 2479:     "support_mode_enemy": "Düşman",

  Line 2480:     "support_mode_tip": "Destek: {p}\nTıkla: Dost/Düşman değiştir (hedefler otomatik)",

  Line 2481:     "role_attacker": "Saldırgan",

  Line 2482:     "role_supporter": "Destekçi",

  Line 2483:     "status_jolt": "Sarsıntı",

  Line 2484:     "status_jolt_tip": "Kısa süre durur; yaklaşık 1 saniyede mevcut etkin hızına yumuşak biçimde döner.",

  Line 2485:     "support_missing_link": "Eksik bağlantı",

  Line 2531:     "inspect_status_jolt": "sarsıntı",

  Line 2532:     "body_stats_support": "Destek gücü ×{p}",

  Line 2533:     "support_coverage_circle": "Kapsama: daire · {r} karo",

  Line 2534:     "support_coverage_annulus": "Kapsama: halka · {inner}–{outer} karo",

  Line 2535:     "support_coverage_cone": "Kapsama: otomatik koni · {r} karo",

  Line 2536:     "support_coverage_attacker_area": "Kapsama: yakındaki saldırganların yer alanları · {r} karoluk bağlantı menzili",

… (53 more lines)
```
- GREP `{"path": "game/ui/hud_tower_card.gd", "pattern": "support|role|potency|reach|body_stats|mode"}`

```
Found 22 matches
game/ui/hud_tower_card.gd:
  Line 172: 		leader.stretch_mode = TextureRect.STRETCH_TILE      # the dotted leader repeats at 1:1, never scaled

  Line 191: 	policy_btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS

  Line 270: 	b.focus_mode = Control.FOCUS_NONE

  Line 297: 	if t.body_id != "" and Bodies.role(t.body_id) == "supporter":

  Line 298: 		var reach: float = preload("res://scripts/support/support_data.gd").reach(t.body_id)

  Line 299: 		var potency: float = hud.game.combat.support.potency(t) if hud.game.combat != null and hud.game.combat.get("support") != null else float(Bodies.def(t.body_id).get("potency", 1.0)) * preload("res://scripts/support/support_data.gd").grade_potency(t.body_grade)

  Line 300: 		var power_text := "×" + RU.fmt_dec(potency, 2)

  Line 301: 		var reach_text := T.t("v8_support_reach", {"n": RU.fmt_dec(reach, 1)})

  Line 302: 		_stat_rows[0][0].text = T.t("v8_stat_support_power")

  Line 305: 		_stat_rows[1][1].text = reach_text

  Line 306: 		_stat_rows[2][0].text = T.t("v8_stat_role")

  Line 307: 		_stat_rows[2][1].text = T.t("role_supporter")

  Line 309: 			T.t("v8_stat_support_power"), power_text,

  Line 310: 			T.t("v8_stat_coverage"), reach_text,

… (15 more lines)
```
- GLOB `{"pattern": "game/ui/*tower*"}`

```
game/ui/tower_details.gd
game/ui/hud_towers.gd
game/ui/hud_tower_card.gd
```
- READ `game/ui/hud_tower_card.gd` lines 280-409
- GREP `{"path": "game/ui/merchant_skin.gd", "pattern": "func body_stats|func body_tip|supporter|role"}`

```
Found 5 matches
game/ui/merchant_skin.gd:
  Line 48: 	if Bodies.role(id) == "supporter":

  Line 63: 	if Bodies.role(id) == "supporter":

  Line 106: static func body_stats(item: Dictionary) -> String:

  Line 110: 		if Bodies.role(id) == "supporter":

  Line 118: static func body_tip(item: Dictionary, legacy := false) -> String:
```
- READ `game/ui/merchant_skin.gd` lines 30-149
- READ `game/ui/merchant_skin.gd` lines 150-181
- GREP `{"path": "game/data/unlocks_v1.json", "pattern": "support_"}`

```
No matches found
```
- GREP `{"path": "game/data/meta/grace_v3.json", "pattern": "support_", "limit": 40}`

```
Found 40 matches
game/data/meta/grace_v3.json:
  Line 1570:    "id": "GT_support_core",

  Line 1589:      "value": "support_core"

  Line 1595:     "name_key": "st3_GT_support_core",

  Line 1596:     "icon": "body:support_core",

  Line 1621:    "id": "GT_support_horizon",

  Line 1629:     "GT_support_core"

  Line 1640:      "value": "support_horizon"

  Line 1646:     "name_key": "st3_GT_support_horizon",

  Line 1647:     "icon": "body:support_horizon",

  Line 1658:    "id": "GT_support_director",

  Line 1666:     "GT_support_core"

  Line 1677:      "value": "support_director"

  Line 1683:     "name_key": "st3_GT_support_director",

  Line 1684:     "icon": "body:support_director",

… (54 more lines)
```
- READ `game/scripts/unlocks.gd` lines 1-140
- GREP `{"path": "game/scripts", "pattern": "Bodies\\.(pool_ids|supporter_ids|attacker_ids|role|castle_shelf|ids)", "include": "*.gd"}`

```
Found 21 matches
game/scripts/packs.gd:
  Line 43: 	var open: Array = game.unlocks.filter("body", Bodies.pool_ids(game), Bodies.rarity) if game.unlocks != null else Bodies.pool_ids(game)


game/scripts/v3_artifacts.gd:
  Line 192: 	if Bodies.role(body_id) != "supporter":


game/scripts/damage_ledger.gd:
  Line 222: 		for bid in Bodies.ids():


game/scripts/merchants.gd:
  Line 398: 	var open_bodies: Array = game.unlocks.filter("body", Bodies.pool_ids(game), Bodies.rarity) if game.unlocks != null else Bodies.pool_ids(game)

  Line 492: 	var open_bodies: Array = game.unlocks.filter("body", Bodies.pool_ids(game), Bodies.rarity) if game.unlocks != null else Bodies.pool_ids(game)


game/scripts/tower.gd:
  Line 264: 	return Bodies.role(body_id)


game/scripts/game.gd:
  Line 2351: 	if Bodies.role(str(item.get("tower", ""))) == "supporter":     # supporter: its coverage reach (build preview)

  Line 2373: 	var undiscounted: int = economy.tower_cost(-1, true, false, Bodies.role(body_id))

  Line 2407: 	economy.note_body_bought(Bodies.role(body_id))

… (29 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 255-299
- READ `game/scripts/bazaar_v3.gd` lines 665-709
- READ `game/scripts/bazaar_v3.gd` lines 845-899
- READ `game/scripts/bazaar_v3.gd` lines 1270-1320
- GREP `{"path": "game/scripts/bazaar_v3.gd", "pattern": "func _open_bodies|func body_open|unlocks"}`

```
Found 13 matches
game/scripts/bazaar_v3.gd:
  Line 362: 	var gcap: int = int(game.unlocks.rune_grade_cap()) if (game != null and game.get("unlocks") != null) else 5

  Line 606: 	if game != null and game.get("unlocks") != null:

  Line 607: 		if bool(game.unlocks.flag("old_friend", false)) or bool(game.unlocks.flag("extra_merchant", false)):

  Line 931: func _open_bodies() -> Array:

  Line 934: 	return game.unlocks.filter("body", pool, Bodies.rarity) if game.get("unlocks") != null else pool

  Line 940: 	return game.unlocks.filter("rune", pool) if game.get("unlocks") != null else pool

  Line 945: 	if game.get("unlocks") == null or game.unlocks.all_open:

  Line 953: 		if type == "tower_merchant" or type in declared or game.unlocks.merchant_open(type) \

  Line 954: 				or (legacy.has(type) and game.unlocks.merchant_open(str(legacy[type]))):

  Line 1286: 	if game != null and game.get("unlocks") != null:

  Line 1287: 		var open: Array = game.unlocks.filter("body", all_sup, Bodies.rarity)

  Line 1306: 	if game != null and game.get("unlocks") != null:

  Line 1307: 		grade = game.unlocks.cap_body(grade)
```
- READ `game/scripts/bazaar_v3.gd` lines 925-964
- GREP `{"path": "game/scripts/bazaar_v3.gd", "pattern": "_band_bodies|_pack_band|_roll_pack|role"}`

```
Found 28 matches
game/scripts/bazaar_v3.gd:
  Line 82: 	var item := {"kind": str(entry.get("kind", "body")), "size": str(entry.size), "role": "any"}

  Line 147: 	rng.seed = hash([_run_seed(), _map_index, _pack_serial, "bz3_pack", kind, size, str(item.get("role", "")), str(item.get("family", ""))])

  Line 243: 	var role := str(item.get("role", "any"))

  Line 247: 		var band := _pack_band(pdef, role)

  Line 253: 			var pool := _band_bodies(rar, role)

  Line 264: 		var body := _roll_body_with_role(rng, rank, role)

  Line 271: ## Open bodies of one rarity for a pack role ("any" = attackers and supporters alike).

  Line 274: func _band_bodies(rarity: String, role: String) -> Array:

  Line 275: 	var open := _open_bodies() + (_open_supporters() if role in ["any", "supporter"] else [])

  Line 276: 	if role == "attacker" or role == "supporter":

  Line 277: 		open = open.filter(func(id): return Bodies.role(str(id)) == role)

  Line 287: ## The pack's rarity band restricted to rarities that have an open body for the role ({} = the pack cannot roll).

  Line 290: func _pack_band(pdef: Dictionary, role: String) -> Dictionary:

  Line 293: 		if float(pdef.rarity_weights[r]) > 0.0 and not _band_bodies(str(r), role).is_empty():

… (27 more lines)
```
- READ `game/scripts/events.gd` lines 1205-1234
- GREP `{"path": "game/scripts", "pattern": "support\\.step|support\\.reset|support\\.invalidate|support\\.refresh", "include": "*.gd"}`

```
Found 8 matches
game/scripts/tower.gd:
  Line 286: 			game.combat.support.invalidate()


game/scripts/structures.gd:
  Line 1076: 					game.combat.support.invalidate()


game/scripts/combat.gd:
  Line 176: 	support.reset()


game/scripts/game.gd:
  Line 1058: 	combat.support.step(dt)                    # supporters: coverage + automatic targets + aggregated support (5 Hz)

  Line 2493: 	combat.support.invalidate()

  Line 2818: 	combat.support.invalidate()                # coverage / partners / bond graph re-solve without the sold tower

  Line 3260: 	combat.support.invalidate()


game/scripts/support/support_runtime.gd:
  Line 222: 		cb.count("support.refresh.%s" % s.support_mode)
```
- READ `game/scripts/game.gd` lines 1020-1079
- GREP `{"path": "game/scripts/structures.gd", "pattern": "take_cell|buildable|release_cell"}`

```
Found 1 matches
game/scripts/structures.gd:
  Line 1077: 					game.wb.release_cell(target_tower.cell)
```
- GREP `{"path": "game/scripts/game.gd", "pattern": "func cell_visible|func in_map|func range_cells|func tower_range"}`

```
Found 4 matches
game/scripts/game.gd:
  Line 800: func in_map(c: Vector2i) -> bool:

  Line 805: func range_cells(c: Vector2i, r: float) -> Array:

  Line 818: func cell_visible(c: Vector2i) -> bool:

  Line 822: func tower_range(level: int) -> float:
```
- GREP `{"path": "game/scripts/world/world_gen.gd", "pattern": "buildable.erase|buildable\\[|content|reserved|reservation", "limit": 60}`

```
Found 29 matches
game/scripts/world/world_gen.gd:
  Line 66: 		var content_cfg := RoadNet.content_config(revision)

  Line 70: 			content_cfg = {"kinds": {"runestone": content_cfg.kinds.runestone}, "merchant": content_cfg.merchant}

  Line 71: 			for entry: Dictionary in [content_cfg.kinds.runestone, content_cfg.merchant]:

  Line 108: 			road_pois = Spread.place_content(net, content_cfg, unavailable, Vector2i(w, h), seed, structures_enabled) if v5 else RoadNet.place_content(net, content_cfg, unavailable, Vector2i(w, h), seed, structures_enabled)

  Line 113: 			if tutorial.is_empty() and not interim and not RoadNet.content_complete(net, content_cfg, road_pois, structures_enabled):

  Line 277: 	var reserved: Dictionary = {}

  Line 279: 		MapGen._place(cell, "deco_rock_mountain_a" if rng.randf() < 0.5 else "deco_rock_mountain_b", true, 0, props, reserved, rng)

  Line 312: 			MapGen._forest(cell, depths[cell], lookup[cell].level, output, reserved, frng)

  Line 316: 		_plateau_dressing_v4(plateaus, w, h, path_set, hazards, blocked_set, large, clearing, stairs, upper_stairs, mountain_set, lookup, props, reserved, frng)

  Line 325: 			MapGen._forest(cell, depths[cell], lookup[cell].level, output, reserved, frng)

  Line 329: 		_hill_dressing_v3(plateaus, w, h, hazards, blocked_set, large, clearing, stairs, mountain_set, lookup, props, reserved, frng)

  Line 338: 			MapGen._forest(cell, depths[cell], lookup[cell].level, output, reserved, frng)

  Line 342: 		_hill_dressing(plateaus, w, h, hazards, blocked_set, large, clearing, stairs, lookup, props, reserved, frng)

  Line 351: 			MapGen._forest(cell, depths[cell], lookup[cell].level, output, reserved, rng)

… (29 more lines)
```
- READ `game/scripts/world/world_gen.gd` lines 388-407
- READ `game/scripts/world/world_gen.gd` lines 2018-2032
- GREP `{"path": "game/scripts/save_codec.gd", "pattern": "support_mode|body|grade"}`

```
Found 27 matches
game/scripts/save_codec.gd:
  Line 14: ## towers.*.{serial,paid,name_index,grade,attacks,     | Absent: generated identity/price/name, grade 1,

  Line 18: ## unlocks.{max_rune_grade,max_body_grade,             | Absent unlocks mean all open. Missing fields use domain defaults.

  Line 21: ## item.{grade,tier,paid}, item.rolls.*                | Grades/tiers/prices integral, known rolls snapped to 0.01.

  Line 152: 			if item != null and not (ctx.check_body.call(item) if Towers.is_body(item) else ctx.check_passive.call(item)):

  Line 155: 			if Towers.is_body(item) or Towers.is_passive(item):

  Line 195: 		if t.has("grade") and (not _integer(t.grade, 1) or t.grade > 5):

  Line 196: 			return "bad tower body grade"

  Line 204: 			if t.has("body") and (not t.body is String or (t.body != "" and not ctx.bodies.has(t.body))):

  Line 205: 				return "unknown tower body"

  Line 208: 			if t.has("support_mode") and (not t.support_mode is String or not ctx.check_support_mode.call(t.support_mode)):

  Line 221: 			if Towers.is_body(item) or Towers.is_passive(item):

  Line 224: 		if Towers.is_body(item):

  Line 225: 			if v < 6 or not ctx.check_body.call(item):

  Line 226: 				return "unknown tower body data"

… (25 more lines)
```
- GREP `{"path": "game/ui/dev_lab.gd", "pattern": "support|body|Bodies", "limit": 50}`

```
Found 23 matches
game/ui/dev_lab.gd:
  Line 24: 	"grant": "Grant", "grant_all": "Grant all 13 runes (G5)", "grant_body": "Grant tower body", "grant_grade": "Body grade",

  Line 61: var body: VBoxContainer

  Line 100: 	body = VBoxContainer.new()

  Line 101: 	body.custom_minimum_size = Vector2(430, 0)

  Line 102: 	body.add_theme_constant_override("separation", 4)

  Line 103: 	scroll.add_child(body)

  Line 175: 	body.add_child(head)

  Line 176: 	body.add_child(box)

  Line 203: 	body.add_child(dyn.head)

  Line 204: 	body.add_child(_row([_btn(TXT.exit, func(): game.exit_dev_map()), _btn(TXT.reset, _reset_sandbox), _btn(TXT.hide, _toggle_panel)]))

  Line 222: 	var Bodies := preload("res://scripts/bodies.gd")

  Line 224: 	it.add_child(_row([_opt("b_body", Bodies.ids()), _spin_inline("b_grade", 1, 5, 5), _btn(TXT.grant_body, _grant_body)]))

  Line 261: 	b.add_child(_row([_opt("t_body", Bodies.ids()), _spin_inline("t_grade", 1, 5, 5)]))

  Line 429: func _grant_body() -> void:

… (17 more lines)
```
- GREP `{"path": "game/data/camps_v2.json", "pattern": "tower_price|tower_cost|supporter_growth|counters|tower_body_price_mult|tower_sell_refund"}`

```
Found 6 matches
game/data/camps_v2.json:
  Line 300:     "tower_cost_base": 7,

  Line 301:     "tower_cost_growth": 1.26,

  Line 302:     "tower_price_max_mult": 12.0,

  Line 303:     "tower_price": {

  Line 306:       "counters": "split",

  Line 309:     "tower_body_price_mult": 0.85,
```
- READ `game/data/camps_v2.json` lines 292-321
- GREP `{"path": "game/data/packs_v1.json", "pattern": "armory"}`

```

```
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"shop\"|tower_cost|tower_sell_refund|tower_price|rune_price"}`

```
Found 9 matches
game/data/rune_mechanics_v1.json:
  Line 590:   "tower_cost_stones": {

  Line 627:   "shop": {

  Line 628:    "rune_price_growth": 1.09,

  Line 629:    "rune_price_max_mult": 2.5,

  Line 630:    "rune_price_decay_keep": 0.5,

  Line 631:    "tower_cost_base": 8,

  Line 633:    "tower_cost_growth": 1.5,

  Line 634:    "tower_sell_refund": 0.5,

  Line 637:    "tower_price_max_mult": 80.0
```
- READ `game/data/rune_mechanics_v1.json` lines 585-644
- GREP `{"path": "game/scripts/run_v3.gd", "pattern": "tower|economy|price", "limit": 60}`

```
Found 10 matches
game/scripts/run_v3.gd:
  Line 2: ## Run v3 rules (Claude, 2026-12-07; docs/design/RUN_V3_MASTER_PLAN.md): six small maps, tiers, seals, the v3 economy.

  Line 86: 	var e: Dictionary = cfg().economy.wave_clear

  Line 91: 	return float(cfg().economy.kill_mana) * money_mult(k)

  Line 103: static func tower_price(bought_this_map: int) -> int:

  Line 104: 	var t: Dictionary = cfg().economy.tower

  Line 108: ## Mana/stones returned when the map ends (towers and their runes dissolve; only mana and stones carry, K13).

  Line 110: 	var s := float(cfg().economy.salvage)

  Line 145: ## Castle-shop mana value of a whole rune tree (each node at its grade's assembly price; graft fees are not counted).

  Line 146: static func rune_value(node, economy) -> float:

  Line 151: 		total += float(economy.rune_grade_cost(str(n.rune), int(n.get("grade", 1))))
```
- GREP `{"path": "game/data/run_v3.json", "pattern": "\"tower\"|\"economy\"|growth|base", "limit": 40}`

```
Found 15 matches
game/data/run_v3.json:
  Line 59:     "biome_base": [

  Line 65:     "hp_growth": 1.55,

  Line 68:     "count_growth": 1.1,

  Line 69:     "money_growth": 0.15,

  Line 70:     "faith_growth": 0.25

  Line 73:     "hp_growth_in_map": 1.14,

  Line 239:       "leak_base": 2,

  Line 248:       "leak_base": 3,

  Line 260:       "leak_base": 4,

  Line 272:       "leak_base": 5,

  Line 278:   "economy": {

  Line 286:       "base": 45,

  Line 295:     "tower": {

  Line 296:       "base": 6,

… (1 more lines)
```
- READ `game/scripts/run_v3.gd` lines 80-169
- READ `game/data/run_v3.json` lines 276-335
- GREP `{"path": "game/scripts", "pattern": "tower_price\\(|sell_refund", "include": "*.gd"}`

```
Found 3 matches
game/scripts/artifacts.gd:
  Line 456: 	return clampf(maxf(base, float(param("R05", "tower_sell_refund", base))), 0.0, 1.0)


game/scripts/run_v3.gd:
  Line 103: static func tower_price(bought_this_map: int) -> int:


game/scripts/economy.gd:
  Line 174: 	return int(floor(mini(paid, rebuild) * game.artifacts.refund_rate(float(_shop().get("tower_sell_refund", 0.5)))))
```
- GREP `{"path": "game/scripts", "pattern": "tower_buys\\s*=|supporter_buys\\s*=|rune_buys\\.clear|economy\\.reset", "include": "*.gd"}`

```
Found 9 matches
game/scripts/save_system.gd:
  Line 622: 		game.economy.tower_buys = game.towers.size()


game/scripts/economy.gd:
  Line 155: 		supporter_buys = maxi(0, supporter_buys) + 1

  Line 267: 	tower_buys = int(d.get("tower_buys", -1))      # -1: older save, set from its tower count after the towers load

  Line 268: 	supporter_buys = int(d.get("supporter_buys", 0))   # older saves: every purchase counted as an attacker body


game/scripts/bazaar_v3.gd:
  Line 1049: 	game.economy.rune_buys.clear()

  Line 1050: 	game.economy.tower_buys = 0

  Line 1051: 	game.economy.supporter_buys = 0


game/scripts/game.gd:
  Line 1358: 		economy.tower_buys = 0                         # tower prices start from the base on every map

  Line 1360: 		economy.supporter_buys = 0
```
- READ `game/scripts/game.gd` lines 1325-1384
- GLOB `{"pattern": "game/data/*pack*"}`

```
game/data/vfx_packfx_v1.json
```
- GREP `{"path": "game/scripts/packs.gd", "pattern": "armory|data\\(\\)"}`

```
Found 16 matches
game/scripts/packs.gd:
  Line 9: static func data() -> Dictionary:

  Line 18: 	return (data().get("removed_kinds", []) as Array).duplicate()

  Line 24: 	if data().kinds.has(kind):

  Line 25: 		return str(data().kinds[kind].type)

  Line 33: 	var known: bool = data().kinds.has(kind) or removed_kinds().has(kind)

  Line 34: 	return known and data().sizes.has(str(pack.get("size", ""))) and data().quality_weights.has(str(pack.get("quality", "")))

  Line 42: 	var rarities: Array = Towers.data().rarities.keys()

  Line 44: 	var grade := clampi(rank + 1, 1, int(Bodies.data().max_grade))

  Line 63: 	var rarities: Array = Towers.data().rarities.keys()

  Line 66: 	return maxi(1, roundi(float(base_cost) * float(data().prices.quality_mult.get(quality, 1.0))))

  Line 72: 	if not valid(pack) or not data().kinds.has(str(pack.kind)):

  Line 74: 	var def: Dictionary = data().kinds[pack.kind]

  Line 76: 	var weights: Array = data().quality_weights[pack.quality][def.type]

  Line 78: 	for i in int(data().sizes[pack.size].shown) + maxi(0, extra_options):

… (3 more lines)
```
- READ `game/scripts/packs.gd` lines 1-20
- GREP `{"path": "game/data/shop_v1.json", "pattern": "armory"}`

```
Found 1 matches
game/data/shop_v1.json:
  Line 175:   "armory": {
```
- READ `game/data/shop_v1.json` lines 170-190
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "SpawnSummon|CreateSummon|\"mini\"|SpawnGolem|SpawnVolcano|SpawnHive"}`

```
Found 1 matches
game/data/rune_mechanics_v1.json:
  Line 3463:      "slot": "mini",
```
- GREP `{"path": "game/scripts/rune_lib.gd", "pattern": "SUMMONS"}`

```
Found 7 matches
game/scripts/rune_lib.gd:
  Line 19: const SUMMONS := ["SummonVolcano", "SummonGolem", "SummonHive", "MeteorCall"]

  Line 118: 			if family not in SUMMONS and not Combat.has_family(family):

  Line 645: 		n0 += pressure_contacts(str(d.family), d, native) if not str(d.family) in SUMMONS else float(native.get("rate", 0.0))

  Line 768: 		if int(o.depth) == depth and o.family in SUMMONS and (family.is_empty() or o.family == family):

  Line 826: 	if owner != null and owner.family in SUMMONS:

  Line 954: 		if str(op.family) in SUMMONS:

  Line 1182: 			if op.family in SUMMONS:
```
- READ `game/data/rune_mechanics_v1.json` lines 3450-3469
- GREP `{"path": "game", "pattern": "SupportData\\.describe|SupportData\\.validate|support_data\\.gd\"\\)\\.describe", "include": "*.gd"}`

```
No matches found
```
- GREP `{"path": "game", "pattern": "support\\.view|missing_link|support_program", "include": "*.gd"}`

```
Found 30 matches
game/scripts/tower.gd:
  Line 91: var support_program: Dictionary = {}   # compiled SupportProgram of a supporter's rune (scripts/support/support_data.gd)

  Line 277: func _support_program() -> void:

  Line 278: 	support_program = SupportData.compile(game.spec, game.rl, rune) if role() == "supporter" and rune != null else {}

  Line 319: 		support_program = {}

  Line 325: 	_support_program()

  Line 393: 	_support_program()


game/scripts/support/support_runtime.gd:
  Line 27: var view: Dictionary = {}        # supporter tid -> {region, targets: [ids], mode, missing_link}

  Line 89: 		if is_instance_valid(t) and t.role() == "supporter" and not t.support_program.is_empty():

  Line 220: 		view[s.tid] = {"region": reg, "mode": s.support_mode, "missing_link": bool(reg.get("missing_link", false)),

  Line 255: 	var prog: Dictionary = s.support_program

  Line 351: 	var prog: Dictionary = s.support_program


game/scripts/support/support_coverage.gd:
  Line 71: 			return {"kind": "circle", "c": c, "r": float(cv.fallback_r), "missing_link": true, "factor": float(cv.fallback_potency)}

… (37 more lines)
```
- GREP `{"path": "game", "pattern": "support_missing_link|support_coverage_|support_clock_", "include": "*.gd"}`

```
Found 2 matches
game/ui/merchant_skin.gd:
  Line 158: 	var text := T.t("support_coverage_" + provider, v)

  Line 169: 		text += "\n" + T.t("support_clock_" + kind, v)
```
- READ `game/ui/hud_towers.gd` lines 1-55
- GREP `{"path": "game/ui", "pattern": "armory", "include": "*.gd"}`

```
Found 100 matches
game/ui/world_input.gd:
  Line 27: 	if not (data is Dictionary and data.get("src", "") in ["inv", "output", "armory"]):

  Line 33: 		var valid: bool = data.src == "armory" and cell != null and game.can_use_tower_body(int(data.idx), cell)

  Line 36: 	if data.src == "armory":


game/ui/structure_decision.gd:
  Line 1832: 				_pic(slot, "rune/slot__armory__empty", Vector2.ZERO, Vector2(48, 48))

  Line 1835: 			var empty_slot := _pic(slot, "rune/slot__armory__empty", Vector2.ZERO, Vector2(48, 48))


game/ui/hud_refresh.gd:
  Line 8: var armory_version := -1

  Line 34: 	return (g.store.armory_version != armory_version or g.selected_body != selected_body or g.ui_money_version != money_version or g.ui_settings_version != settings_version

  Line 54: 	armory_version = g.store.armory_version

  Line 133: 	preload("res://ui/hud_armory.gd").refresh(hud)


game/ui/slot.gd:
  Line 64: ## reward cards' sockets) instead of the plain armory well, so a relic's tier reads at a glance.

  Line 98: 	var version: int = game.store.inventory_version + game.store.craft_version + game.store.armory_version if game and game.store else 0

… (206 more lines)
```
- READ `game/ui/hud_armory.gd` lines 1-319
- READ `game/ui/slot.gd` lines 270-339
- READ `game/scripts/enemy_support.gd` lines 1-82
- READ `game/scripts/body_view.gd` lines 1-188
- GREP `{"path": "game/data/meta/spec_v3.json", "pattern": "support_potency|support_radius"}`

```
Found 2 matches
game/data/meta/spec_v3.json:
  Line 1880:      "stat": "support_potency",

  Line 1916:      "stat": "support_radius",
```
- GREP `{"path": "game/data/meta/grace_v3.json", "pattern": "\"category\": \"body\"|support_core", "limit": 20}`

```
Found 20 matches
game/data/meta/grace_v3.json:
  Line 851:      "category": "body",

  Line 902:      "category": "body",

  Line 953:      "category": "body",

  Line 1004:      "category": "body",

  Line 1055:      "category": "body",

  Line 1094:      "category": "body",

  Line 1133:      "category": "body",

  Line 1172:      "category": "body",

  Line 1211:      "category": "body",

  Line 1250:      "category": "body",

  Line 1289:      "category": "body",

  Line 1328:      "category": "body",

  Line 1367:      "category": "body",

  Line 1448:      "category": "body",

… (14 more lines)
```
- READ `game/docs/design/supporter/SUPPORTER_MATRIX.md` lines 1-102
- GREP `{"path": "game/scripts", "pattern": "patch_params|status_params", "include": "*.gd"}`

```
Found 11 matches
game/scripts/combat_statuses.gd:
  Line 23: 	var p: Dictionary = cb.mods_status_params(o, cb.effects.status_params(o), ctx)     # ST3 build modifiers + crit duration


game/scripts/combat_propagators.gd:
  Line 31: 		P = cb.support.patch_params(p, P, ctx, target)   # supporter extensions (+1 hop / fork / pierce, ×radius…)


game/scripts/combat_fields.gd:
  Line 133: 		p = cb.support.patch_params(o, p, ctx)          # supporter field extension (×duration / ×radius)


game/scripts/combat.gd:
  Line 271: func mods_status_params(o: Dictionary, p: Dictionary, ctx: Dictionary) -> Dictionary:

  Line 276: 		return support.status_params(o, p, ctx) if support.active else p

  Line 314: 	return support.status_params(o, q, ctx) if support.active else q

  Line 1342: 		p = support.patch_params(o, p, ctx)


game/scripts/artifact_effects.gd:
  Line 56: func status_params(o: Dictionary) -> Dictionary:


game/scripts/support/support_runtime.gd:
  Line 7: ## - patch_params() / status_params(): integer and multiplicative extensions of the attacker's own ops (+1 bounce…);

… (3 more lines)
```
- READ `game/scripts/combat_statuses.gd` lines 1-80
- GREP `{"path": "game/scripts/combat_statuses.gd", "pattern": "static func (apply_status|apply_dot)"}`

```
Found 2 matches
game/scripts/combat_statuses.gd:
  Line 18: static func apply_status(cb, e, o: Dictionary, ctx: Dictionary, stacks := 1) -> void:

  Line 257: static func apply_dot(cb, e, key: String, cur, o: Dictionary, p: Dictionary, ctx: Dictionary, stacks: int) -> float:
```
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"id\": \"burn\"|\"id\": \"poison_tick\"|\"family\": \"ApplyDot\"|\"family\": \"ApplyStatus\"", "limit": 30}`

```
Found 30 matches
game/data/rune_mechanics_v1.json:
  Line 814:      "family": "ApplyStatus",

  Line 908:      "id": "burn",

  Line 943:         "family": "ApplyStatus",

  Line 1169:      "family": "ApplyStatus",

  Line 1175:      "family": "ApplyStatus",

  Line 1265:         "family": "ApplyStatus",

  Line 1309:         "family": "ApplyStatus",

  Line 1487:      "family": "ApplyStatus",

  Line 1492:      "family": "ApplyStatus",

  Line 1633:         "family": "ApplyStatus",

  Line 1678:         "family": "ApplyStatus",

  Line 1790:      "family": "ApplyStatus",

  Line 1808:      "id": "poison_tick",

  Line 1843:         "family": "ApplyStatus",

… (34 more lines)
```
- READ `game/data/rune_mechanics_v1.json` lines 900-959
- GREP `{"path": "game/scripts", "pattern": "heal_supp|contagion_n|persist|max_int|wound_ext|rupture|echo_n|crystal_chance", "include": "*.gd"}`

```
Found 100 matches
game/scripts/vfx.gd:
  Line 858: ## Threshold releases (overload discharge, rupture, shield break): the element's impact, louder.

  Line 1421: 	# R13: a single pooled mesh of separated tapered flames persists for the whole


game/scripts/combat_statuses.gd:
  Line 222: 	if str(p.get("counter_kind", "")) == "rupture" and bm_tc != null and bm_tc.any("v3_rupture_threshold_mult"):

  Line 223: 		var rmult: float = float(bm_tc.value("v3_rupture_threshold_mult", 1.0, {"rune": str(o.get("rune", "blood"))}))

  Line 230: 		if str(p.get("counter_kind", "")) == "rupture":

  Line 231: 			cb.count("rupture")

  Line 233: 				cb.count("intent.rupture")

  Line 239: 		var rs: Array = o.slots.get("rupture", [])

  Line 343: 		elif float(p.get("persist", 0.0)) > 0.0:

  Line 348: 			cur.stack_left[oldest] = minf(dur, float(cur.stack_left[oldest]) + float(p.persist) * dur)

  Line 350: 			cb.count("dot.persist")

  Line 449: static func bleed_max_int(cb, v: Dictionary) -> int:

  Line 451: 	var mi := int(p.get("max_int", 1))

… (210 more lines)
```
- READ `game/scripts/combat_statuses.gd` lines 257-386
- GREP `{"path": "game/scripts/combat.gd", "pattern": "func event_power|func ctx_new|func child_ctx"}`

```
Found 3 matches
game/scripts/combat.gd:
  Line 199: func ctx_new(tower_id: int, gen := 0, budget = null, power := 1.0, element := "") -> Dictionary:

  Line 214: func child_ctx(ctx: Dictionary, gen: int, power: float) -> Dictionary:

  Line 1908: func event_power(tower: int) -> float:
```
- READ `game/scripts/combat.gd` lines 1900-1910
- READ `game/scripts/merchants.gd` lines 380-509
- READ `game/scripts/packs.gd` lines 36-75
- GREP `{"path": "game/data/events_v1.json", "pattern": "supporter"}`

```
No matches found
```
- READ `game/scripts/merchant_offers.gd` lines 20-79
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"ops\": \\{\\}"}`

```
No matches found
```
- READ `game/scripts/combat_fields.gd` lines 118-157
- READ `game/ui/world_input.gd` lines 1-76
- READ `game/data/unlocks_v1.json` lines 1-53
- GREP `{"path": "game/tests", "pattern": "tower_refund|sell_tower|refund", "limit": 60}`

```
Found 60 matches
game/tests/test_artifacts.gd:
  Line 92: 	t.context = "artifacts/prices-refunds"

  Line 107: 	var baseline_refund: int = g.economy.tower_refund(tower)

  Line 110: 	t.check(g.economy.tower_refund(tower) == expected and expected >= baseline_refund, "R05 boosts real refund on min(paid,rebuild)")

  Line 112: 	t.check(g.sell_tower(tower) and g.stones == wallet + expected and expected <= 100, "R05 actual sale pays bounded stones")

  Line 121: 	g.sell_tower(tower)

  Line 128: 	g.sell_tower(tower)

  Line 131: 	g.sell_tower(tower)


game/tests/ui/run_ui.gd:
  Line 324: 	g.sell_tower(t)

  Line 479: 		g.sell_tower(t)

  Line 571: 	g.sell_tower(t)


game/tests/test_decor.gd:
  Line 203: 	t.check(g.sell_tower(tw), "real tower sells")


game/tests/test_api.gd:
… (128 more lines)
```
- GREP `{"path": "game/scripts/meta/spec_towers.gd", "pattern": "func cap|func support_extra|func aura_add"}`

```
Found 3 matches
game/scripts/meta/spec_towers.gd:
  Line 201: static func cap(game) -> int:

  Line 207: static func aura_add(game) -> float:

  Line 211: static func support_extra(game) -> float:
```
- READ `game/scripts/meta/spec_towers.gd` lines 190-212
- GREP `{"path": "game/docs", "pattern": "1\\.85|BODY_RARITY_PRICE|body_grade_mult|body_rarity_mult|gövde fiyat", "limit": 30}`

```
Found 30 matches
game/docs/PERF.md:
  Line 165: | NVIDIA RTX 4060 | empty_paused | 506.1 | 1.85 | 2.86 | 3.39 | 4.67 | 0 | 0 | 3037 |


game/docs/DECISIONS.md:
  Line 1393: - **V1 tüccar taş kotası (VN3-2b sonrası):** gövde tekleri yerli gövde fiyatıyla (`game.body_price`, nadirlik ×

  Line 2421: - N8: Doğrudan inşa ve yerel cephanelik gövde fiyatı, mevcut fiyat eğrisi üzerine


game/docs/reports/parity/PARITY_REPORT.md:
  Line 162: | damage | 331.853121 | 296.753121 | -10.577% | 296.753121 | -10.577% | (a) model/numerical difference: E2, E1; (a) model/numerical difference: E2 |

  Line 163: | damage_capped | 331.853121 | 296.753121 | -10.577% | 296.753121 | -10.577% | (a) model/numerical difference: E2, E1; (a) model/numerical difference: E2 |

  Line 1451: | by_element.impact | 77.115924 | 115.71338 | +50.051% | 78.54786 | +1.857% | (a) model/numerical difference: E2, E1, E4; (a) model/numerical difference: E2 |


game/docs/research/BALANCE_CALC_V1.md:
  Line 438: > **Öneri 5:** `merchants_v3 body_rarity_mult` legendary 3,75→**1,9** (harita-1 fiyatı 22→11 taş),


game/docs/research/vnext_balance/BALANCE_SIMS.md:
  Line 152: | `mana5` | crowd25 | 0 | 25 | 0.0 | 0 | 0 | 0 | 0 | 1.85 |

  Line 182: | `deep volcano` | wave_m1_w6 | 18 | 5 | 2.9 | 13 | 0 | 0 | 0 | 1.85 |


game/docs/gameplay_v2/PROGRESSION_BALANCE.md:
… (74 more lines)
```
- READ `game/scripts/game.gd` lines 3230-3299
- GREP `{"path": "game/scripts/meta/build_mods.gd", "pattern": "func flat|func value|func any|func has_entry"}`

```
Found 5 matches
game/scripts/meta/build_mods.gd:
  Line 55: func any(stat: String) -> bool:

  Line 84: func value(stat: String, base: float, ctx: Dictionary = {}) -> float:

  Line 111: func flat(stat: String, ctx: Dictionary = {}) -> float:

  Line 129: func has_entry(stat: String, ctx: Dictionary = {}) -> bool:

  Line 152: func values(stat: String) -> Array:
```
- READ `game/scripts/meta/build_mods.gd` lines 50-129
- READ `game/data/meta/spec_v3.json` lines 1895-1924
- GREP `{"path": "game/scripts/locale/tr.json", "pattern": "v8_stat_support_power|v8_stat_coverage|v8_stat_role|v8_support_reach|details_body_support|body_stats_v2|body_stat_range|body_stat_tiles"}`

```
Found 8 matches
game/scripts/locale/tr.json:
  Line 1775:     "body_stats_v2": "Rün gücü ×{d} · Saldırı {a}/s",

  Line 2543:     "v8_stat_support_power": "Güç",

  Line 2544:     "v8_stat_coverage": "Kapsama",

  Line 2545:     "v8_stat_role": "Rol",

  Line 2546:     "v8_support_reach": "{n} karo",

  Line 2547:     "details_body_support": "{rarity} · destek gücü ×{p}",

  Line 3714:     "body_stat_range": "Menzil",

  Line 3715:     "body_stat_tiles": "{n} karo",
```
- GREP `{"path": "game/scripts/locale/en.json", "pattern": "v8_stat_support_power|v8_stat_coverage|v8_stat_role|v8_support_reach|details_body_support"}`

```
Found 5 matches
game/scripts/locale/en.json:
  Line 2543:     "v8_stat_support_power": "Potency",

  Line 2544:     "v8_stat_coverage": "Coverage",

  Line 2545:     "v8_stat_role": "Role",

  Line 2546:     "v8_support_reach": "{n} tiles",

  Line 2547:     "details_body_support": "{rarity} · support power ×{p}",
```
- GREP `{"path": "game/scripts/locale/tr.json", "pattern": "st3_x_GT_support_|st3_w_body_support_|st3_GT_support_"}`

```
Found 42 matches
game/scripts/locale/tr.json:
  Line 2486:     "st3_w_body_support_core": "Çekirdek",

  Line 2487:     "st3_GT_support_core": "Çekirdek Gövdesi",

  Line 2488:     "st3_w_body_support_horizon": "Ufuk",

  Line 2489:     "st3_GT_support_horizon": "Ufuk Gövdesi",

  Line 2490:     "st3_w_body_support_director": "Yön Taşı",

  Line 2491:     "st3_GT_support_director": "Yön Taşı Gövdesi",

  Line 2492:     "st3_w_body_support_pulse": "Nabız",

  Line 2493:     "st3_GT_support_pulse": "Nabız Gövdesi",

  Line 2494:     "st3_w_body_support_resonator": "Alan Rezonatörü",

  Line 2495:     "st3_GT_support_resonator": "Alan Rezonatörü Gövdesi",

  Line 2496:     "st3_w_body_support_annulus": "Çember Mührü",

  Line 2497:     "st3_GT_support_annulus": "Çember Mührü Gövdesi",

  Line 2498:     "st3_w_body_support_twins": "İkiz",

  Line 2499:     "st3_GT_support_twins": "İkiz Gövdesi",

… (55 more lines)
```
- GREP `{"path": "game", "pattern": "intro_support_|intro_role_supporter", "include": "*.gd"}`

```
No matches found
```
- GREP `{"path": "game/scripts/intro_director.gd", "pattern": "intro_|line|key"}`

```
Found 11 matches
game/scripts/intro_director.gd:
  Line 3: ## 4 Dec (user: "the intros pass far too fast, I cannot read them — wait for a key and pause the game"): an enemy /

  Line 6: const Card := preload("res://ui/intro_card.gd")

  Line 27: var normal_enabled := not "--script" in OS.get_cmdline_args()

  Line 114: 	var title := T.t("intro_name_" + kind.trim_prefix("merchant_")) if merchant else T.t("structure_" + kind)

  Line 118: 	tag.setup(game.hud, kind, title, T.t("intro_" + kind + "_line"), pos)

  Line 124: 		game.runlog.add("intro_finished", {"group": "structures", "id": id}))

  Line 126: 	game.runlog.add("intro_started", {"group": "structures", "id": kind})

  Line 260: 	game.hud.close_intro_panels()

  Line 263: 	game.runlog.add("intro_started", {"group": row.group, "id": row.id})

  Line 292: 	game.runlog.add("intro_finished", {"group": row.group, "id": row.id})

  Line 299: 	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ESCAPE]:
```
- GREP `{"path": "game", "pattern": "intro_.*_line|_line\" %|intro_line", "include": "*.gd"}`

```
Found 2 matches
game/scripts/intro_director.gd:
  Line 118: 	tag.setup(game.hud, kind, title, T.t("intro_" + kind + "_line"), pos)


game/ui/intro_card.gd:
  Line 129: 	description.text = preload("res://scripts/enemy_info.gd").info(id, hud.game).desc if enemy else T.t("intro_" + id + "_line")
```
- READ `game/scripts/intro_director.gd` lines 80-199
- READ `game/ui/intro_card.gd` lines 105-154
- GREP `{"path": "game/ui/tower_details.gd", "pattern": "support|details_body|role|potency"}`

```
Found 11 matches
game/ui/tower_details.gd:
  Line 7: ## branch, and support given to other towers (Marker / Resonance) listed apart, never added to the tower's own damage.

  Line 252: 		if Bodies.role(t.body_id) == "supporter":

  Line 253: 			var potency: float = g.combat.support.potency(t) if g.combat != null and g.combat.get("support") != null else float(d.get("potency", 1.0)) * preload("res://scripts/support/support_data.gd").grade_potency(t.body_grade)

  Line 254: 			subtitle.text = "%s · G%d · %s · %s" % [bname, t.body_grade, T.t("details_body_support", {"rarity": T.t("rarity_" + rarity), "p": M.exact_number(potency)}), range_txt]

  Line 256: 			subtitle.text = "%s · G%d · %s · %s" % [bname, t.body_grade, T.t("details_body_line", {"rarity": T.t("rarity_" + rarity), "dmg": M.number(Bodies.rune_mult(t.body_id, t.body_grade)),

  Line 290: 	var support := float(r.get("support", 0.0))

  Line 291: 	# A pure support or control tower (a Marker, an ice rune that only slowed) has no damage of its own: its

  Line 294: 			and cc.is_empty() and cc_by_rune.is_empty() and support <= 0.0):

  Line 357: 	if support > 0.0:

  Line 358: 		var sb := _section(body, T.t("details_support"))

  Line 359: 		sb.add_child(S.label(_n(support), 26, S.GOLD, "head"))
```
- GREP `{"path": "game/tests", "pattern": "CadenceRamp|speed_mult|AllySupportAura|support.speed|support_speed"}`

```
Found 21 matches
game/tests/test_artifacts.gd:
  Line 120: 	t.check(a.attack_speed_mult(tower) == 1.0, "C03 does not move first-placement right to a later tower")

  Line 130: 	t.check(a.attack_speed_mult(tower) == 1.0, "C03 sale does not transfer bonus")

  Line 195: 	t.check(a.serialize() == artifact_state and a.attack_speed_mult(g.towers[0]) == 1.1, "save keeps ownership counters supply first tower and merchant use")


game/tests/test_crafting_v4_130_matrix.gd:
  Line 104: 		return _family(op) == expected or (expected == "CadenceRamp" and _family(op) == "Transform:cadence_ramp"))

  Line 106: 	if expected.begins_with("Transform:") or expected == "CadenceRamp":

  Line 107: 		var transform := "cadence_ramp" if expected == "CadenceRamp" else expected.get_slice(":", 1)

  Line 300: 		"CadenceRamp":


game/tests/test_crafting_v4.gd:
  Line 22: 	["fire1{fire_hit:[volcano5:heating_crater]}", "CadenceRamp", {"adapter": "cadence_ramp"}, "op_cadence_ramp"],

  Line 632: 	# 5. K-V4-08 Ally-only support: Guard -> castle ward, Intercept -> ward (no field), Aura -> uid-deduped, CadenceRamp -> tower speed.


game/tests/test_meta_artifacts.gd:
  Line 15: 	var asm := float(AE.param(g, "C03", "attack_speed_mult", 1.0))

  Line 18: 	t.check(absf(float(AE.param(g, "C03", "attack_speed_mult", 1.0)) - (1.0 + (asm - 1.0) * 1.2)) < 1e-6, "UA05: the head (first acquired) bonus ×1.2 (attack speed ×%.3f)" % float(AE.param(g, "C03", "attack_speed_mult", 1.0)))

… (31 more lines)
```
- GREP `{"path": "game/scripts/locale/en.json", "pattern": "v8_stat_aps|attack speed"}`

```
Found 11 matches
game/scripts/locale/en.json:
  Line 724:     "v4_fallback_cadence": "Builds up the host’s attack speed.",

  Line 738:     "op_cadence_ramp": "Adds {pct}% attack speed every {step} s, up to {cap}%.",

  Line 740:     "op_tf_cadence": "Adds {pct}% attack speed every {step} s, up to {cap}%.",

  Line 1720:     "body_class_stats": "Class: attack speed ×{a}, power ×{p}; range = (base {r}) ×{m}.",

  Line 1722:     "body_total_stats": "Combined: attack speed ×{a}, power ×{p}; range = (base {r}) ×{m}.",

  Line 1777:     "v8_stat_aps": "Attacks/s",

  Line 1785:     "body_mechanic_aura": "Boosts attack speed of towers within {r} tiles by +{pct}%; only the strongest aura applies.",

  Line 2332:     "st3_fx_attack_speed": "{v} attack speed",

  Line 3456:     "ev3_axis_upgraded_rune_tower_speed": "that rune's tower attack speed {p}",

  Line 3643:     "ft_TW_MULTI_K1_desc": "Multi-shot towers (Ricochet, Prism, Current) attack speed +1.6⁠%.",

  Line 3646:     "ft_TW_MULTI_K2_desc": "Multi-shot towers (Ricochet, Prism, Current) attack speed +1.6⁠%.",
```
- READ `game/data/meta/spec_v3.json` lines 1860-1884
- GREP `{"path": "game/scripts/save_codec.gd", "pattern": "func check_map|buildable|tower"}`

```
Found 64 matches
game/scripts/save_codec.gd:
  Line 2: ## Stateless save decoding. The caller supplies the mechanics spec, indexed rune and tower

  Line 8: ## next_tid, passive_pack_serial, base_tower_serial   | Optional counters default to 0 (required by their schema version).

  Line 9: ## run.{seed,map_index,first_tower_tid,kills,carry.stones}   | v1–7: same seed, map 1, no modifiers, carry the existing wallet.

  Line 13: ## towers.*.cell.*                                    | Integer pair. Obsolete cells are relocated or items recovered.

  Line 14: ## towers.*.{serial,paid,name_index,grade,attacks,     | Absent: generated identity/price/name, grade 1,

  Line 16: ## towers.*.rolls.{attack,power,range_add}             | Snap to 0.01; empty rolls allowed for the default common class.

  Line 17: ## unlocked.{inv,tower,passive}, economy.tower_buys    | Catalog capacities; absent purchases infer from placed towers.

  Line 25: ## towers.*.{rune,passives.*}                         | Pre-v12 classes/passives migrate to bodies / stone refunds.

  Line 26: ## artifacts.{roll_serial,graft_bosses,reward_progress,| v1–9: no artifacts, first placed inferred from tower serial.

  Line 42: ## damage.{wave_index,past.kills,run.*.{hits,kills}}          | Absent: clear per-tower rows, keep the legacy summary.

  Line 49: const Towers := preload("res://scripts/towers.gd")

  Line 53: const REQUIRED := ["seed", "wave", "mana", "stones", "castle_hp", "inventory", "towers"]

  Line 74: 	for k in ["next_tid", "passive_pack_serial", "base_tower_serial"]:

  Line 78: 	if not cls is String or not ctx.towers.classes.has(cls):

… (99 more lines)
```
- GREP `{"path": "game", "pattern": "try_build\\(", "include": "*.gd"}`

```
Found 57 matches
game/scripts/game.gd:
  Line 2433: func try_build(c: Vector2i) -> bool:


game/tools/econ_bot.gd:
  Line 284: 			_require(game.try_build(c))


game/tools/crafting_v3_example.gd:
  Line 44: 			if built == null and game.wb.buildable.has(c) and game.cell_visible(c) and game.try_build(c):


game/tools/craft_value_v2.gd:
  Line 216: 		if not _ok(cell!=null and game.try_build(cell),"legal paid map placement"):return row


game/tools/craft_value_ab.gd:
  Line 141: 			if not _ok(best != null and game.try_build(best), "paid tower placement"): return {"id":c.id,"error":"placement"}

  Line 182: 			if not _ok(extra_cell != null and game.try_build(extra_cell) and game.socket(game.towers.back(), extra_index), "marginal extra tower"): return {}


game/tools/clean_world_shot.gd:
  Line 32: 		if built < 3 and g.try_build(cell):


game/tools/craft_target.gd:
  Line 203: 		if not _ok(cell != null and game.try_build(cell), "legal paid map placement"): return row

… (179 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 750-839
- GREP `{"path": "game/scripts/bazaar_v3.gd", "pattern": "\"role\""}`

```
Found 4 matches
game/scripts/bazaar_v3.gd:
  Line 82: 	var item := {"kind": str(entry.get("kind", "body")), "size": str(entry.size), "role": "any"}

  Line 147: 	rng.seed = hash([_run_seed(), _map_index, _pack_serial, "bz3_pack", kind, size, str(item.get("role", "")), str(item.get("family", ""))])

  Line 243: 	var role := str(item.get("role", "any"))

  Line 323: 	return not _pack_band(pdef, str(item.get("role", "any"))).is_empty()
```
- GREP `{"path": "game/data/merchants_v4.json", "pattern": "\"role\""}`

```
No matches found
```
- READ `game/scripts/combat.gd` lines 120-179
- GREP `{"path": "game/scripts/damage_ledger.gd", "pattern": "func support|support\\[|support"}`

```
Found 4 matches
game/scripts/damage_ledger.gd:
  Line 11: ## Support (Marker's mark, Resonance's aura) is credited with support() and never added to a tower's own damage.

  Line 25: 		"spread": 0.0, "support": 0.0, "kills": 0, "hits": 0, "by_rune": {}, "by_node": {}, "by_element": {},

  Line 137: func support(tid: int, amount: float) -> void:

  Line 140: 		row.support += amount
```
- GREP `{"path": "game/scripts/merchants.gd", "pattern": "func reserved_slots"}`

```
Found 1 matches
game/scripts/merchants.gd:
  Line 624: func reserved_slots() -> int:
```
- READ `game/scripts/merchants.gd` lines 610-649
- GREP `{"path": "game", "pattern": "unregister_body|register_body|unregister_mechanic|register_mechanic", "include": "*.gd"}`

```
Found 12 matches
game/scripts/bodies.gd:
  Line 119: static func register_body(body_id: String, body_def: Dictionary) -> void:

  Line 127: static func unregister_body(body_id: String) -> void:

  Line 132: static func register_mechanic(mech_id: String, hooks: Dictionary) -> void:

  Line 136: static func unregister_mechanic(mech_id: String) -> void:


game/tests/test_extensibility.gd:
  Line 125: 	Bodies.register_body("prism_lance", {

  Line 154: 	Bodies.register_body("soul_bell", {

  Line 172: 	Bodies.register_mechanic("overcharge", {

  Line 176: 	Bodies.register_body("tesla_coil", {

  Line 199: 	Bodies.unregister_body("prism_lance")

  Line 200: 	Bodies.unregister_body("soul_bell")

  Line 201: 	Bodies.unregister_body("tesla_coil")

  Line 202: 	Bodies.unregister_mechanic("overcharge")
```
- GREP `{"path": "game/scripts", "pattern": "func .*sell|sell_body|body_sell|sat", "include": "*.gd", "limit": 40}`

```
Found 40 matches
game/scripts/enemy_lanes.gd:
  Line 382: 			# A saturated cell is conservatively occupied. No sampled body can hide

  Line 644: 	# Contact cascade uses local core cells. An invalid saturated cell is

  Line 648: 	var saturated_seen := {}

  Line 661: 				var saturated := actors.size()>CORE_BUCKET_LIMIT

  Line 663: 					saturated = false

  Line 664: 				if saturated and saturated_seen.has(key): continue

  Line 665: 				if saturated: saturated_seen[key] = true

  Line 668: 					if not saturated and not _body_blocks(actor,other,Vector2(a.x,a.z),Vector2(b.x,b.z)): continue

  Line 779: 	# an invalid pile (three or more cores already interpenetrating this one) is conservatively solid, like a saturated


game/scripts/merchants.gd:
  Line 469: func _royal_charm_seller_offer(key: String, m: Dictionary, rng: RandomNumberGenerator) -> Dictionary:


game/scripts/combat_statuses.gd:
  Line 555: 		# K-V4-06: once CC resistance saturates, guarantee a brief unstoppable recovery window after current CC ends.


game/scripts/tower.gd:
… (78 more lines)
```
- GREP `{"path": "game/scripts/support", "pattern": "TODO|FIXME|HACK|XXX|provisional"}`

```
No matches found
```
- GREP `{"path": "game/scripts/bodies.gd", "pattern": "TODO|FIXME|HACK"}`

```
No matches found
```
- GREP `{"path": "game/scripts/tower.gd", "pattern": "TODO|FIXME|HACK"}`

```
No matches found
```
- GREP `{"path": "game/data/vfx_styles_v1.json", "pattern": "support_jolt"}`

```
No matches found
```
- GREP `{"path": "game/scripts", "pattern": "jolt", "include": "*.gd"}`

```
Found 39 matches
game/scripts/enemy.gd:
  Line 181: var jolt_t0 := -INF                  # Sarsıntı (Jolt): stop at jolt_t0 for jolt_stop s, then ease back over jolt_rec s

  Line 182: var jolt_stop := 0.0

  Line 183: var jolt_rec := 0.0

  Line 743: 	var final_speed_factor := slow_mult * (1.0 + haste + _strongest_status_value("speed_up")) * jolt_factor(now)

  Line 752: func jolt_factor(now: float) -> float:

  Line 753: 	var t := now - jolt_t0

  Line 754: 	if t < 0.0 or t >= jolt_stop + jolt_rec:

  Line 756: 	if t < jolt_stop:

  Line 758: 	return smoothstep(0.0, 1.0, (t - jolt_stop) / maxf(0.001, jolt_rec))


game/scripts/support/support_data.gd:
  Line 16: const ENEMY_KINDS := ["vuln", "slow", "armor_down", "heal_cut", "control_taken", "hop_refund", "jolt"]

  Line 17: const ENEMY_EVENT_KINDS := ["hop_refund", "jolt"]


game/scripts/support/support_runtime.gd:
  Line 11: ## - on_direct_hit() / jolt(): event control (Sarsıntı) with merge + combat.control_dur resistance.

… (53 more lines)
```
- GREP `{"path": "game/scripts/combat_statuses.gd", "pattern": "static func control_dur"}`

```
Found 1 matches
game/scripts/combat_statuses.gd:
  Line 538: static func control_dur(cb, e, d: float) -> float:
```
- READ `game/scripts/combat_statuses.gd` lines 538-582
- GREP `{"path": "game/scripts/rune_lib.gd", "pattern": "func _make_op|func _bind"}`

```
Found 2 matches
game/scripts/rune_lib.gd:
  Line 660: func _bind(v: Variant, stats: Dictionary, element: String) -> Variant:

  Line 679: func _make_op(d: Dictionary, uid: String, n: Dictionary, depth: int, carrier: String, verb: String, node_path: String) -> Dictionary:
```
- READ `game/scripts/rune_lib.gd` lines 650-724
- GREP `{"path": "game/scripts/tutorial_world.gd", "pattern": "body_shelf"}`

```
No matches found
```
- READ `game/scripts/tutorial_world.gd` lines 1-56
- GREP `{"path": "game/data/tutorial_v1.json", "pattern": "body_shelf|shelf"}`

```
Found 1 matches
game/data/tutorial_v1.json:
  Line 327:   "body_shelf": [
```
- READ `game/data/tutorial_v1.json` lines 320-335
- GREP `{"path": "game/scripts/bazaar_v3.gd", "pattern": "func _open_v3_pack"}`

```
Found 1 matches
game/scripts/bazaar_v3.gd:
  Line 133: func _open_v3_pack(item: Dictionary, source_merchant: String, source_offer: String, paid_price: int) -> Dictionary:
```
- READ `game/scripts/bazaar_v3.gd` lines 133-222
- GREP `{"path": "game/scripts/bazaar_v3.gd", "pattern": "pending|kept|put_armory|choose"}`

```
Found 24 matches
game/scripts/bazaar_v3.gd:
  Line 79: 	if m != null and not m.pending.is_empty():

  Line 80: 		return {"ok": false, "reason": "merchant_pending"}

  Line 98: 		"kept": int(opened.kept),

  Line 135: 	if m == null or not m.pending.is_empty():

  Line 144: 	var kept := int(pdef.get("kept", 1))

  Line 168: 	var pending_pack := {

  Line 171: 		"kept": kept,

  Line 177: 	m.pending = pending_pack

  Line 178: 	return pending_pack

  Line 481: 	var kept := int(pdef.get("kept", 1))

  Line 487: 		"kept": kept,

  Line 488: 		"picks": kept,

  Line 504: 		"kept": int(meta.kept),

  Line 633: func choose_category(category: String) -> bool:

… (19 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 1140-1249
- READ `game/scripts/bazaar_v3.gd` lines 1250-1320
- GREP `{"path": "game", "pattern": "pending\\.options|pending\\[.options.\\]|\\.options\\[", "include": "*.gd", "limit": 40}`

```
Found 40 matches
game/scripts/structures.gd:
  Line 960: 	if index < 0 or index >= view.options.size() or bool(view.options[index].get("disabled", false)): return false

  Line 961: 	if d.mode == "structure" and bool(view.options[index].get("hrp", false)):

  Line 1035: 			var opt: Dictionary = view.options[index]

  Line 1091: 				var opt_action := str(view.options[index].get("action", ""))

  Line 1138: 			var option: Dictionary = view.options[index]


game/scripts/save_codec.gd:
  Line 33: ##   item,v2.seed}, merchants.pending.options.*       |


game/ui/pack_stage.gd:
  Line 198: 	_place_frame(pending.options)

  Line 210: 	var options: Array = pending.options

  Line 400: 	var options: Array = pending.options

  Line 504: 	var item: Dictionary = hud.game.merchants.pending.options[i] if i < hud.game.merchants.pending.get("options", []).size() else {}

  Line 530: 	var item: Dictionary = hud.game.merchants.pending.options[i]

  Line 576: 	var r := _rank(hud.game.merchants.pending.options[i])

… (80 more lines)
```
- READ `game/scripts/merchants.gd` lines 960-1039
- READ `game/scripts/merchants.gd` lines 860-959
- GREP `{"path": "game/scripts/merchants.gd", "pattern": "func _v2_item"}`

```
Found 1 matches
game/scripts/merchants.gd:
  Line 288: static func _v2_item(unit: String, c: Dictionary) -> Dictionary:
```
- READ `game/scripts/merchants.gd` lines 282-306
- READ `game/scripts/merchant_offers.gd` lines 80-178
- GREP `{"path": "game/tests/test_towers.gd", "pattern": "paid|refund|body_price|sell"}`

```
Found 8 matches
game/tests/test_towers.gd:
  Line 31: 	# VN3-2b: the passive tables stay only as validation/migration data (passive_ok, refund quote); no

  Line 125: 	g.sell_tower(tower)

  Line 155: 	# a full rune inventory keeps selling atomic (the tower's rune must come back somewhere)

  Line 160: 	t.check(not g.sell_tower(tower) and g.serialize() == before, "full rune inventory sale is atomic")

  Line 163: 	g.sell_tower(tower)

  Line 198: 	# pre-v12 migration: socketed + armory passives refund in Mana Stones, the class tower becomes a body.

  Line 215: 	var refund: int = int(g.bodies_migration.passives)

  Line 219: 	t.check(refund == 3 and g.stones == stones + expect_stones, "three passives refund at their shop value", str(g.stones - stones))
```
- GREP `{"path": "game/tests/test_vn3_bodies.gd", "pattern": "paid|refund|body_price|sell|price"}`

```
No matches found
```
- GREP `{"path": "game/data/support_projections_v1.json", "pattern": "\"kind\": \"range\"|\"kind\": \"speed\"|\"kind\": \"status_patch\"|\"kind\": \"extend\"|\"kind\": \"amp\""}`

```
Found 57 matches
game/data/support_projections_v1.json:
  Line 107:     "kind": "amp",

  Line 129:     "kind": "extend",

  Line 151:     "kind": "extend",

  Line 170:     "kind": "extend",

  Line 191:     "kind": "extend",

  Line 211:     "kind": "extend",

  Line 231:     "kind": "extend",

  Line 252:     "kind": "extend",

  Line 273:     "kind": "extend",

  Line 291:     "kind": "extend",

  Line 311:     "kind": "extend",

  Line 330:     "kind": "extend",

  Line 349:     "kind": "extend",

  Line 368:     "kind": "extend",

… (85 more lines)
```
- READ `game/ui/hud_tower_card.gd` lines 80-159
- READ `game/scripts/game.gd` lines 2640-2689
- READ `game/scripts/game.gd` lines 1575-1619
- GREP `{"path": "game/scripts/combat.gd", "pattern": "func tower_owner|func alive\\("}`

```
Found 2 matches
game/scripts/combat.gd:
  Line 236: func tower_owner(id: int):

  Line 352: func alive() -> Array:
```
- READ `game/scripts/combat.gd` lines 230-264
- READ `game/scripts/combat.gd` lines 348-372
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"volcano\": \\{|\"element\": \"lava\"|\"element\": \"poison\"|\"element\": \"blood\""}`

```
Found 11 matches
game/data/rune_mechanics_v1.json:
  Line 1740:    "element": "poison",

  Line 1792:      "element": "poison",

  Line 1845:         "element": "poison",

  Line 2906:    "element": "blood",

  Line 2950:      "element": "blood",

  Line 3000:         "element": "blood",

  Line 3507:   "volcano": {

  Line 3511:    "element": "lava",

  Line 3568:      "element": "lava",

  Line 3588:        "element": "lava",

  Line 3641:           "element": "lava",
```
- GREP `{"path": "game/data/meta/spec_v3.json", "pattern": "support"}`

```
Found 2 matches
game/data/meta/spec_v3.json:
  Line 1880:      "stat": "support_potency",

  Line 1916:      "stat": "support_radius",
```
- GREP `{"path": "game", "pattern": "confirm_pack", "include": "*.gd"}`

```
Found 36 matches
game/tools/craft_value_v2.gd:
  Line 167: 			if not _ok(game.merchants.confirm_pack(picks),"paid rarity pack"):return


game/tools/vn3/vn3_ui_shot.gd:
  Line 151: 		ms.confirm_pack([0])                  # settle the escrow: later purchases stay unblocked


game/tools/player_session.gd:
  Line 148: 			ok = game.merchants.confirm_pack(picks)


game/tools/strategy_telemetry.gd:
  Line 854: 	if g.merchants.confirm_pack(order):


game/tools/profile_bot.gd:
  Line 459: 			_require(game.merchants.confirm_pack(picks),"confirm paid traveler passive pack")

  Line 517: 			_require(game.merchants.confirm_pack(picks),"confirm paid tower pack")


game/tests/test_vn3_merchants_v2.gd:
  Line 61: 	t.check(ms.confirm_pack([0]) and ms.pending.is_empty() and g.store.free_slots() == bag - 1, "keeping a rune from the pack fills the bag")

  Line 111: 		var delivered: bool = ms.confirm_pack([0])


game/tests/test_bazaar_v3.gd:
… (75 more lines)
```
- GREP `{"path": "game/data/artifacts_v3.json", "pattern": "support|Supporter|destek"}`

```
Found 5 matches
game/data/artifacts_v3.json:
  Line 870:       "axis": "support",

  Line 871:       "hook": "support_ring",

  Line 874:         "Destek gövdeleri taş tutmaz; en çok 2 destek."

  Line 878:         "Support bodies cost no stones; at most 2 supports."

  Line 880:       "icon": "f2d:artifact.v3s_support_ring"
```
- GREP `{"path": "game/ui", "pattern": "supporter|role\\(\\)|role_", "include": "*.gd"}`

```
Found 19 matches
game/ui/hud_tooltip.gd:
  Line 164: 			if Bodies.role(id) == "supporter":


game/ui/tower_details.gd:
  Line 252: 		if Bodies.role(t.body_id) == "supporter":


game/ui/tokens.gd:
  Line 30: 	var id: String = _role_id(role)

  Line 35: 	return _size(_typography(_role_id(role)))

  Line 39: 	var id: String = _role_id(role)

  Line 62: static func _role_id(role: String) -> String:


game/ui/merchant_skin.gd:
  Line 48: 	if Bodies.role(id) == "supporter":

  Line 63: 	if Bodies.role(id) == "supporter":

  Line 110: 		if Bodies.role(id) == "supporter":


game/ui/intro_card.gd:
  Line 111: 		role.text = T.t("intro_role_" + id) if T.has("intro_role_" + id) else preload("res://scripts/enemy_info.gd").info(id, hud.game).role

… (19 more lines)
```
- READ `game/ui/hud_tooltip.gd` lines 145-184
- READ `game/tests/test_vn3_bodies.gd` lines 1-120
- READ `game/data/meta/grace_v3.json` lines 1565-1619
- GREP `{"path": "game/scripts/combat_geometry.gd", "pattern": "transform_ops|support"}`

```
No matches found
```
- GREP `{"path": "game/scripts/combat_geometry.gd", "pattern": "static func pierce_v4"}`

```
Found 1 matches
game/scripts/combat_geometry.gd:
  Line 193: static func pierce_v4(cb, p: Dictionary, P: Dictionary, carry: Array, target, pos: Vector2,
```
- READ `game/scripts/combat_geometry.gd` lines 193-267
- GREP `{"path": "game/scripts/artifacts.gd", "pattern": "func armory_bonus|armory"}`

```
Found 4 matches
game/scripts/artifacts.gd:
  Line 169: ## this run, nothing is refunded. UI: ui/hud_armory.gd (click a relic → trash, second click confirms).

  Line 296: func armory_bonus(kind: String) -> int:

  Line 300: 		if params.get("armory_kind", "") == kind: n += int(params.get("unlock_slots", 0))

  Line 514: ## S02 Charm Bag (2026-11-27, was a duplicate of S01's armory slots): a camp boss drops one random rune from the
```
- READ `game/scripts/world/campaign.gd` lines 1-90
- READ `game/docs/DECISIONS.md` lines 2800-2849
- READ `game/tests/test_tower_price_model.gd` lines 1-64
- GREP `{"path": "game/tests/test_support_system.gd", "pattern": "root_replacement|pick|blessed"}`

```
Found 1 matches
game/tests/test_support_system.gd:
  Line 403: 	t.check(near.size() == 3 and tv.size() == 2 and tv == [near[0].tid, near[1].tid], "Twins: exactly the two nearest attackers, no player pick", str([tv, near.map(func(x): return x.tid)]))
```
- GREP `{"path": "game/tests", "pattern": "support_program|SupportData.compile|SD.compile"}`

```
Found 7 matches
game/tests/test_support_system.gd:
  Line 175: 		var prog := SD.compile(g.spec, g.rl, g.rl.parse(rid + "3"))

  Line 191: 	var a := SD.compile(g.spec, g.rl, g.rl.parse("poison3{poison_tick:[electric2:chain{chain:[meteor2:meteor_area]}]}"))

  Line 192: 	var b := SD.compile(g.spec, g.rl, g.rl.parse("poison3{poison_tick:[meteor2:meteor_area{meteor_area:[electric2:chain]}]}"))

  Line 193: 	var s2 := SD.compile(g.spec, g.rl, g.rl.parse("poison3{poison_tick:[electric2:chain,meteor2:meteor_area]}"))

  Line 197: 	var full := SD.compile(g.spec, g.rl, g.rl.parse("poison3{poison_tick:[electric2:chain{chain:[meteor2:meteor_area{meteor_area:[stone5:concussion{concussion:[ice2:chill]}]}]}]}"))

  Line 206: 	t.check(S != null and S.role() == "supporter" and not S.support_program.is_empty(), "a supporter takes a rune like any tower and compiles a SupportProgram",

  Line 207: 		str([c_s, p0, g.wb.buildable.size(), S.role() if S != null else "-", S.support_program.keys() if S != null else []]))
```
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"family\": \"TravelingWave\"|\"family\": \"PathStream\"|\"family\": \"Line\"|\"family\": \"Replay\"|\"family\": \"Relay\"|\"family\": \"Volley\"|\"family\": \"OnKill\"|\"family\": \"Link\"", "limit": 30}`

```
Found 9 matches
game/data/rune_mechanics_v1.json:
  Line 2364:      "family": "Line",

  Line 2543:         "family": "Line",

  Line 3170:         "family": "Link",

  Line 3733:         "family": "Volley",

  Line 4189:         "family": "TravelingWave",

  Line 4371:         "family": "OnKill",

  Line 4470:         "family": "Relay",

  Line 4925:      "family": "PathStream",

  Line 5140:         "family": "PathStream",
```
- READ `game/data/rune_mechanics_v1.json` lines 4183-4207
- READ `game/data/rune_mechanics_v1.json` lines 4918-4942
- READ `game/data/rune_mechanics_v1.json` lines 2356-2375
- READ `game/data/rune_mechanics_v1.json` lines 4464-4477
- READ `game/data/rune_mechanics_v1.json` lines 3164-3177
- READ `game/data/rune_mechanics_v1.json` lines 4365-4378
- READ `game/data/rune_mechanics_v1.json` lines 3727-3740
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "prime_bonus|mark_pct|head_rate"}`

```
Found 11 matches
game/data/rune_mechanics_v1.json:
  Line 55:    "mark_pct",

  Line 141:    "mark_pct"

  Line 2072:      "head_rate": "$head_dmg"

  Line 2165:         "prime_bonus": 0.25,

  Line 2209:         "head_rate": "$head_dmg"

  Line 4567:      "mark_pct": 0.1,

  Line 4574:      "mark_pct": 0.15,

  Line 4581:      "mark_pct": 0.2,

  Line 4605:      "mark_pct": "$mark_pct",

  Line 4740:         "mark_pct": "$mark_pct",

  Line 6327:     "mark_pct": 0.05,
```
- READ `game/data/rune_mechanics_v1.json` lines 4688-4705
- READ `game/data/rune_mechanics_v1.json` lines 4734-4751
- READ `game/ui/tower_details.gd` lines 215-284
- GREP `{"path": "game/scripts/save_codec.gd", "pattern": "merchants|pending"}`

```
Found 24 matches
game/scripts/save_codec.gd:
  Line 24: ## craft.{base,output,root_replacement,pending.*.*},   | Absent craft is empty; absent staged replacement is null.

  Line 28: ## merchants.serial, .pending.{kept,extra_options}     | v1–5: regenerate stock; v6: move paid reservation to armory.

  Line 29: ## merchants.{castle,traveling.*}.{cell.*,wave,        | Missing flags/archetype keep legacy stock migration.

  Line 32: ## merchants.{castle,traveling.*}.offers.*.{price,     | Offer/escrow items use item rules.

  Line 33: ##   item,v2.seed}, merchants.pending.options.*       |

  Line 34: ## merchants.{castle,traveling.*}.royal_offer.{price,  | Optional Stage E Royal Offer and sold receipt.

  Line 39: ## world.content.*.{pending.*,bag.*,history.*.rewards.*}, | Integer reward amount and item fields.

  Line 164: 		var why: String = ctx.check_merchants.call(d.get("merchants"), d.armory if v >= 7 else d.inventory)

  Line 171: 			var m: Dictionary = d.merchants.traveling.get(str(decision.merchant), {})

  Line 178: 			for reward in state.pending + state.get("bag", []):

  Line 351: 	if not c is Dictionary or not c.get("pending") is Dictionary:

  Line 355: 	var pending: Dictionary = c.pending

  Line 360: 		return prepared == null and pending.is_empty()

  Line 368: 	for key in pending:

… (19 more lines)
```
- READ `game/scripts/save_codec.gd` lines 135-214
- GREP `{"path": "game/scripts/merchants.gd", "pattern": "func check_blob|pending"}`

```
Found 25 matches
game/scripts/merchants.gd:
  Line 23: var pending: Dictionary = {}

  Line 149: 	if not pending.is_empty():

  Line 150: 		return "merchant_pending"

  Line 625: 	return int(pending.get("kept", 0))

  Line 849: 	if not pending.is_empty():

  Line 850: 		return "merchant_pending"

  Line 909: 		pending = {"pack": o.pack.duplicate(true), "options": options, "kept": int(Packs.data().sizes[o.pack.size].kept), "merchant": id, "offer": offer_id}

  Line 910: 		if extra > 0: pending["extra_options"] = extra

  Line 942: 		pending = {"pack": o.pack.duplicate(true), "options": items, "kept": maxi(1, Offers.picks(v)),

  Line 975: 	if pending.is_empty() or indices.size() > int(pending.kept):

  Line 979: 		if not (i is int) or i < 0 or i >= pending.options.size() or seen.has(i):

  Line 988: 		if pending.options[i].has("artifact"):

  Line 990: 		elif pending.options[i].has("rune"):

  Line 992: 		elif not Towers.is_passive(pending.options[i]):

… (21 more lines)
```
- READ `game/scripts/merchants.gd` lines 1183-1252
- READ `game/scripts/merchants.gd` lines 1253-1312
- GLOB `{"pattern": "game/docs/sandbox/support_demo*"}`

```
game/docs/sandbox/support_demo_enemy.json
game/docs/sandbox/support_demo_base.json
game/docs/sandbox/support_demo.json
```
- GREP `{"path": "game/tools/sandbox.gd", "pattern": "support|mode"}`

```
Found 15 matches
game/tools/sandbox.gd:
  Line 16: ## a negative "at" counts back from the castle end (real-wave mode on large maps spawns at the camps).

  Line 21: const SupportData := preload("res://scripts/support/support_data.gd")

  Line 100: 	if not en is Dictionary or not en.get("mode", "stream") in ["stream", "waves"]:

  Line 101: 		_fail("enemies.mode must be stream or waves")

  Line 143: 	# "waves" mode: the game's real waves (packs, kinds, HP curve, bosses) back to back from wave `from`;

  Line 145: 	var waves_mode: bool = str(en.get("mode", "stream")) == "waves"

  Line 146: 	game.sandbox_hp = float(en.get("hp", -1.0 if waves_mode else 60.0))

  Line 148: 	if waves_mode:

  Line 180: 		if waves_mode:

  Line 258: 		"enemies": {"spawned": spawned if not waves_mode else game.next_eid, "killed": int(delta.get("kill", 0)), "leaked": int(delta.get("leak", 0)),

  Line 382: 		var mode = request.get("mode", "ally")

  Line 383: 		if request.has("mode") and (not mode is String or not SupportData.valid_mode(mode) or Bodies.role(body) != "supporter"):

  Line 384: 			return _reject_placement("%s.mode must be ally or enemy on a supporter body" % prefix)

  Line 404: 		if request.has("mode") and mode != t.support_mode and not game.set_support_mode(t, mode):

… (1 more lines)
```
- GREP `{"path": "game/scripts", "pattern": "Bodies\\.ids\\(\\)|\\.ids\\(\\)\\.filter", "include": "*.gd"}`

```
Found 2 matches
game/scripts/damage_ledger.gd:
  Line 222: 		for bid in Bodies.ids():


game/scripts/bazaar_v3.gd:
  Line 932: 	var pool := Bodies.ids()
```
- READ `game/scripts/damage_ledger.gd` lines 125-164
- READ `game/scripts/damage_ledger.gd` lines 205-244
- READ `game/scripts/damage_ledger.gd` lines 40-109
- READ `game/scripts/damage_ledger.gd` lines 164-208
- GREP `{"path": "game/ui/damage_panel.gd", "pattern": "support|total|top\\("}`

```
Found 11 matches
game/ui/damage_panel.gd:
  Line 140: 	var top: Array = g.damage_ledger.top(ROWS, "wave", alive)

  Line 142: 	# towers (then the run totals after a load), and the header says which

  Line 145: 		top = g.damage_ledger.top(ROWS, "last", alive)

  Line 148: 		top = g.damage_ledger.top(ROWS, "run", alive)

  Line 153: 	var sig := scope + str(top.map(func(r): return [r[0], roundi(float(r[1].total))]))

  Line 160: 		var best_u := float(top[0][1].total)

  Line 168: 				_row_bars[i].ratio = float(top[i][1].total) / maxf(1.0, best_u)

  Line 169: 				_row_vals[i].text = _num(float(top[i][1].total))

  Line 187: 	var best := float(top[0][1].total)

  Line 227: 		var bar := RU.segmented_bar(float(r[1].total) / maxf(1.0, best), RU.GOLD, 5, Vector2(160, 10))

  Line 241: 		var val := S.label(_num(float(r[1].total)), 17, Color("#F2C14E"), "bold")
```
- GREP `{"path": "game/ui/damage_report.gd", "pattern": "support|total|top\\(|row"}`

```
Found 51 matches
game/ui/damage_report.gd:
  Line 5: ## (past waves + this one), plus kills; earlier maps fold into one closing line. A row click selects that tower.

  Line 17: const W := 760.0                   # width; the height hugs the rows

  Line 24: var rows_box: VBoxContainer

  Line 44: 	card.grow_horizontal = Control.GROW_DIRECTION_BOTH

  Line 45: 	card.grow_vertical = Control.GROW_DIRECTION_BOTH

  Line 93: 	rows_box = VBoxContainer.new()

  Line 94: 	rows_box.add_theme_constant_override("separation", 6)

  Line 95: 	v.add_child(rows_box)

  Line 120: ## Exactly in the screen centre; narrower when the right panel is open so it never overlaps it.

  Line 122: ## an anchor-point + grow trick would leave the card growing right/down from the centre instead.

  Line 167: 	var rows: Array = []

  Line 169: 		rows.append([t, g.damage_ledger.row(t.tid, "wave"), g.damage_ledger.row(t.tid, "run")])

  Line 170: 	rows.sort_custom(func(a, b): return float(a[2].total) > float(b[2].total))

  Line 172: 	var sig := str(rows.map(func(r): return [r[0].tid, roundi(float(r[1].total)), roundi(float(r[2].total)), int(r[2].kills)])) + str([roundi(float(past.total)), int(past.kills)])

… (73 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 1030-1074
- GLOB `{"pattern": "game/tools/support_report.py"}`

```
game/tools/support_report.py
```
- GREP `{"path": "game/tests/test_bazaar_v3.gd", "pattern": "support|pool|unlock|band"}`

```
Found 4 matches
game/tests/test_bazaar_v3.gd:
  Line 21: 	g.economy.supporter_buys = 0

  Line 176: 	var has_sup: bool = bz._open_bodies().any(func(b): return Bodies.role(str(b)) == "supporter")

  Line 177: 	t.check(not has_sup or towers.any(func(b): return Bodies.role(str(b)) == "supporter"), "one supporter among them")

  Line 203: 				t.check(m.pool.all(func(r): return r not in bz._castle_runes), "rune merchant: runes the castle does not sell", str(m.pool))
```
- GREP `{"path": "game/tests", "pattern": "body_price|castle_body_price|tower_refund|paid", "limit": 80}`

```
Found 80 matches
game/tests/test_camp_spacing.gd:
  Line 61: 		g.armory[0] = {"tower": "hunter", "grade": 2, "paid": 6}


game/tests/test_bot_front_coverage.gd:
  Line 48: 	var paid_merge_before_all_covered := false

  Line 70: 			paid_merge_before_all_covered = true

  Line 83: 	t.check(not paid_merge_before_all_covered, "no paid body merge runs before every active hostile front is covered")

  Line 126: 		g.store.put_armory({"tower": "support_pulse", "grade": 1, "paid": 6})


game/tests/test_mana_v2.gd:
  Line 70: 	var paid: float = game.economy.total_rune_income - before

  Line 71: 	t.check(paid > 0 and paid <= float(mark.params.mark_pct), "lethal mark converts real HP only", str(paid))

  Line 79: 	paid = game.economy.total_rune_income - before

  Line 80: 	t.check(paid <= float(game.spec.runes.mana.grades["5"].income_cap) + 1e-7, "eight damaging towers share marked node limit", str(paid))


game/tests/test_artifacts_v2b.gd:
  Line 8: ## 6. Abandoned Forge Melt option (unused armory body only, 50% undiscounted body_price, single-use Recover OR Melt)

  Line 99: 	# Tower Smith: Royal Body +1 grade above normal roll, undiscounted body_price

… (168 more lines)
```
- READ `game/tests/test_artifacts.gd` lines 88-122
- READ `game/tests/test_armory.gd` lines 58-87
- GREP `{"path": "game/tests/test_save.gd", "pattern": "support|body|armory"}`

```
Found 30 matches
game/tests/test_save.gd:
  Line 20: 		await _armory_saves(t)

  Line 166: func _armory_saves(t) -> void:

  Line 169: 	t.context = "save/armory-v7"

  Line 171: 	var body := {"tower": "sharpshooter", "rarity": "common", "rolls": Towers.roll_stats(42, 9, "common"), "paid": 27}

  Line 173: 	game.armory[1] = body.duplicate(true)

  Line 174: 	game.armory[3] = passive.duplicate(true)

  Line 181: 	t.check(game.restore(JSON.parse_string(JSON.stringify(raw))), "v7 armory JSON restore")

  Line 182: 	# VN3-2b: the load migration converts the legacy class item to its v2 body and refunds the passive.

  Line 183: 	t.check(game.armory[1] == {"tower": "hunter", "grade": 1, "paid": 27}, "legacy class item loads as its v2 body")

  Line 184: 	t.check(game.armory[3] == null, "a socket-era passive refunds at load, never stores")

  Line 186: 	t.check(game.base_tower_serial == 19, "v7 base body serial persists")

  Line 189: 	bad.armory[0] = {"passive": "unknown", "tier": 1}

  Line 190: 	t.check(not game.restore(bad), "invalid armory rejected")

  Line 191: 	t.check(game.serialize() == before, "invalid armory restore is atomic")

… (31 more lines)
```
- GREP `{"path": "game/ui/card_v8.gd", "pattern": "rune_mult|aps|potency|supporter|body_stats"}`

```
No matches found
```
- READ `game/scripts/save_codec.gd` lines 390-444
- READ `game/scripts/game.gd` lines 795-824
- GREP `{"path": "game/scripts/world/world_runtime.gd", "pattern": "func cell_visible"}`

```
Found 1 matches
game/scripts/world/world_runtime.gd:
  Line 131: func cell_visible(c: Vector2i) -> bool:
```
- READ `game/scripts/world/world_runtime.gd` lines 128-142
- READ `game/scripts/structures.gd` lines 1060-1084
- READ `game/scripts/combat.gd` lines 1190-1269
- READ `game/scripts/artifact_effects.gd` lines 40-79
- READ `game/scripts/combat_statuses.gd` lines 445-479
- GREP `{"path": "game", "pattern": "support_program\\.main|support_program\\.grade|\\.main\\b.*support|prog\\.get\\(\"main\"", "include": "*.gd"}`

```
No matches found
```