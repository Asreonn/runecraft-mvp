# Trail bulguları doğrulaması

`round2/trail_*__muse.md` içindeki yeni bulgular kontrol edildi; her satırdaki kanıt için canlı dosya/satır açıldı. Raporların “Overlap” bölümleri aktarılmadı. Ortak bulgu farklı raporlarda geçiyorsa tekrarını belirttim; tekrar, bağımsız bulgu olarak sayılmıyor. `Zaten düzeltildi` yalnız mevcut kod veya 10 Aralık README bunu kanıtladığında kullanıldı. Bu okuma statiktir; Godot/Python/UI çalıştırması yapılmadı. “Belirsiz” bulguların altında öneri ürün niyetini belirleyebilir, bu yüzden yalnız doğrulanması isteniyor.

Durum anlamları: **Gerçek** = mevcut kod yolu/eksik test doğrulandı; **Uydurma** = rapor iddiası mevcut kodca çürütüldü; **Zaten düzeltildi** = fix'in kendisi kodda ve/veya README'de kayıtlı; **Belirsiz** = statik kanıt reachability/tasarım niyetini çözmüyor.

## Mimari ve ekonomi

| ID | Durum | Kanıt (canlı dosya:satır) | Öneri / önem |
|---|---|---|---|
| architecture N-01 | Gerçek | `scripts/game.gd:1610-1613` salvage `RunV3.tier(map_index)` kullanıyor, seal/start tier eklerini almıyor. | `v3_tier()` kullan; testte tier_add + start tier. P1 |
| architecture N-02 | Gerçek | `scripts/run_v3.gd:146` rune salvage değeri yeniden hesaplıyor; “60% paid” için saklanan fiyatı kullanmıyor. | Kaynakta ödenen ücret/serialized paid değeri üzerinden yüzdeyi hesapla; eski save davranışı için migration testi ekle. P1 |
| architecture N-03 | Gerçek | `scripts/game.gd:1591` salvage inventory yolunu başlatıyor; table/output/unplaced kaynakları bu işlemin girdisinde yok (raporun `:1591-1605` yolu). | Salvage listesine crafting input/output ve unplaced rune kaynaklarını ekle; tam round-trip testi. P1 |
| architecture N-04 | Gerçek | `scripts/game.gd:2018+` classic `wave_plan_count` dalı wave-gap listesini ayrı hesaplıyor. | `campaign.schedule` / `wave_gaps()` sonucunu tek kaynak yap; unmultiplied türler testi. P2 |
| architecture N-05 | Gerçek | `scripts/meta/slots.gd:101` inline `preload(account.gd)`; account/slot bağlantısı döngüyü kırmıyor. | Dinamik yüklemeleri ve preload kenarlarını tek-yönlü meta registry/DI'ye taşı; preload grafı testi. P2 |
| architecture N-06 | Gerçek | `scripts/world/terrain_view.gd:580` boş `set_zoom`; raporun kalan sıfır çağrılı wrapper/üye/reset listesi için kod araması da sıfır üretici gösteriyor. | Çağrısız wrapper, null üyeler ve randf binding'ini tek tek ref taramasıyla çıkar; gerçek ihtiyaç varsa keep. P2 |
| architecture N-07 | Gerçek | `tools/perf_v2_sandbox_trace.gd:50` `enemy.stun_icd` serialize ediyor; bu enemy üyesi yok. | Alanı serializer'dan çıkar veya mevcut cooldown alanını yaz; bu probe ayrıca T-09 altında arşivlenebilir. P2 |

## Eserler, paketler ve ekonomi

| ID | Durum | Kanıt (canlı dosya:satır) | Öneri / önem |
|---|---|---|---|
| TE-01 | Gerçek | `scripts/merchants.gd:1290` save validator pending artifact/gamble pack şekillerini mevcut şema doğrulamasına almıyor. | Pending escrow için codec kabul listesi + save/load testi ekle. P2 |
| TE-02 | Gerçek | `scripts/bazaar_v3.gd:1321` showcase fiyatı yeniden hesaplanıyor; `scripts/locale/en.json:3797` Free chest vaadiyle çelişiyor. | Ücretsiz card state'ini charge path'e geçir veya metni/etkiyi düzelt; ödeme assert'i. P1 |
| TE-03 | Gerçek | `scripts/bazaar_v3.gd:878`, `scripts/economy.gd:51` rune fiyat yolunda `shop_price` uygulanmıyor. Aynı bulgu ND-7 ve towers NEW notlarında tekrarlandı. | Modifier'ı rune quote'a uygula veya kapsam metnini daralt; rank 0/1 fiyat testi. P2 |
| TE-04 | Gerçek | `scripts/merchants.gd:1017` delivered body armory'ye eklenirken paid alanı taşınmıyor. | Original paid value body item'e geçir; satıp/söküp iade test et. P2 |
| TE-05 | Gerçek | `scripts/bazaar_v3.gd:1155+` gamble erişim kontrolü boş olmayan herhangi bir free bag'le geçiyor, uygun offer sayısını garanti etmiyor. | Rol/kind bazında teslim edilebilir havuz büyüklüğünü gate et; boş-havuz seed testi. P2 |
| TE-06 | Gerçek | `scripts/v3_artifacts.gd:741+` champion roll path'i carry cap kontrolünü sonuç filtresi olarak kullanmıyor. | Kart sayısını cap kadar açık relic'e sınırla; cap'teki profile test. P2 |
| TE-07 | Gerçek | `scripts/bazaar_v3.gd:352` gamble card rarity'yi sabit `common` yazıyor. | Kept-pool entry'nin gerçek rarity alanını/çerçevesini kullan; legendary card render testi. P2 |
| TE-08 | Gerçek | `scripts/packs.gd:71`, `data/shop_v1.json:7` authored kind pool ile generation havuzu uyuşmuyor. | Pack'in `pool` alanını body filtrelemesine aktar; Deadeye/Barrage fixture. P2 |
| TE-09 | Gerçek | `scripts/locale/en.json:1619` C04 `_short` classic düz payout diyor; roads variant yok. | Roads bağlamı için kısa metin ekle veya dinamik miktar parametresi kullan; EN/TR roads metin testi. P2 |
| TE-10 | Gerçek | `tests/test_v3_artifacts.gd:18` canlı sonuç yerine `or true` ile geçen assert içeriyor. | Boş assert'i gerçek input/output oracle ile değiştir; bu ve ilgili sonuç testlerini ekle. P2 |

## Crafting ve rune simülasyonu

| ID | Durum | Kanıt (canlı dosya:satır) | Öneri / önem |
|---|---|---|---|
| crafting N01 | Gerçek | `scripts/combat_statuses.gd:1000-1007` aura'ya yalnız çözümlenmiş başlangıç pozisyonu kaydediliyor; tick path `combat.gd:1762-1773` onu kullanıyor. | Anchor UID sakla, her tick canlı pozisyonu çöz ve ölü anchor'ı durdur; Godot/Python hareketli ally testi. P2 |
| N02 | Gerçek | `rules/python/sim.py:3221` chain range base+wet ile sınırlı; `chain_range` Python ağacında tüketilmiyor. | Python chain hop range'e modifier'ı uygula; SZ1/SZ4 parity testi. P2 |
| N03 | Gerçek | `scripts/combat_propagators.gd:148` Godot `cp_mult`'ı hop çarpımı olarak kullanıyor; Python `sim.py:3206-3237` onu azalan base'e katıyor. | Python'da Godot semantics: `base**k * cp_mult`; chain/pierce hop>1 parity. P2 |
| N04 | Gerçek | `scripts/combat_statuses.gd:219-224` `threshold_reduce` uygular; Python `sim_statuses.py:478-489` yalnız rupture multiplier uygular. | Python counter'da aynı sıralı flat reduction + modifier; SK4/V3S artifact parity. P2 |
| N05 | Gerçek | `scripts/combat_statuses.gd:126-137` freeze gate sonucu almadan neighbor nova subs çalıştırıyor; `freeze()` erken çıkışları `:501-514`. | `freeze()` admission döndürsün; primary denied olunca stop, neighbour nova'yı admitted olana bağla. P2 |
| N06 | Gerçek | `scripts/minis.gd:50-61,143-157` quota 3 hives sayıyor fakat hive child beetle'ları da `active_units` içinde. | Quota'yı tam child count ile rezerve et veya her spawn'dan önce yeniden kontrol et; 18/24 L03 hive testi. P2 |
| N07 | Gerçek | `scripts/tower.gd:1014` initial beetles hesabına bonus ekliyor; report'un karşılaştırdığı Python path bonusları sonraki dalgaya koyuyor. | İlk dalga sabit kalsın, bonus beetle'ları sonradan spawn et; Godot/Python timeline testi. P2 |
| N08 | Gerçek | `scripts/economy.gd:235+` mana cap walker node subtree geziyor ancak `root_replacement` chain'i çözmüyor; Python eşdeğer de raporda aynı. | Root replacement'ı terminal efektif köke kadar izle; cycle guard + nested node Godot/Python parity. P2 |
| N09 | Gerçek | `docs/RUNES_REPORT.md:125` report eski rune setini listeliyor, generator `tools/rune_report.py` mevcut spec'ten üretir. | `python3 tools/rune_report.py` ile raporu yenile; rapor generator check'i ekle. P2 |
| N10 | Gerçek | `data/rune_mechanics_v1.json:558` mana prose 8 kill/65+7 ile aynı spec'teki live numeric values'tan ayrışıyor. | Prose'yi JSON değerlerine göre düzelt; data-description parity testi. P2 |
| N11 | Gerçek | `tests/test_v3_stats.gd:330` hop-1 yön kontrolü; hop>1 ve modifiers coverage yok. | N01–N08'de belirtilen sonuç testlerini ekle; yalnız “direction-only” testi yeterli değil. P2 |
| D01 disagreement | Gerçek; eski rapor iddiası uydurma | `scripts/tower.gd:663` L03 native meteor tower summon yoluna erişiyor; Python MeteorCall latent denmesi yanlış. | Existing S15'te “latent” kelimesini düzelt; code path reachable, P1 reference parity. |

## DECISIONS ve düşmanlar

| ID | Durum | Kanıt (canlı dosya:satır) | Öneri / önem |
|---|---|---|---|
| ND-1 | Gerçek | `scripts/game.gd:1690-1697` double-wave tek `step` ile iki dalgayı başlatıyor; spawn/elite scaling de aynı aktif wave'i okuyor. | Her dalga için kendi `wave` bağlamını/ölçeklemesini sakla; HP/quota dalga başına test. P1 |
| ND-2 | Gerçek | `data/run_v3.json:365-368` bazaar_closed flag tanımlı; live bazaar/court guard yok (report'un full `rg` sweep'i). | Bazaar/visitor girişlerini kapat ve kapalı UI metni ekle ya da seal ve ödülünü çıkar. P1 |
| ND-3 | Gerçek (kısmi fix kapsamı dışında) | `scripts/enemy_camps.gd:405-407` champion money `money_mult × spoils_mult` kullanıyor, seal multiplier yok; `scripts/v3_artifacts.gd:741-742` relic rarity roll de seal ödül çarpanını uygulamıyor. README `:68` yalnız kill mana/stone düzeltmesini kapsıyor. | Seal reward multiplier'i champion money/artifact rarity'ye bağla veya bu ödül metninden çıkar; payout + rarity test. P1 |
| ND-4 | Gerçek | `scripts/structures.gd:281` `cur_add + t_add` ile next tier; `scripts/game.gd:1563` actual map step farklı. | Panelden current seal'in tier add'ini çıkar. P2 |
| ND-5 | Gerçek | `scripts/bazaar_v3.gd:211-212,435-444,1036-1037` gösterilen N ile başarılı teslim sayısı ayrılabiliyor, ücret roll'dan önce. | Havuza göre gerçek teslim sayısını fiyatla veya reserve/rollback uygula; empty/ineligible offer testi. P2 |
| ND-6 | Belirsiz | `scripts/castle_court.gd:28` dört booth slotu; `bazaar_v3.gd:698-700,738` offer count daha fazla olabilir, hangi late merchant'ların hiç gelmeyeceği içerik/UX niyeti. | Claude, booth cap'in bilinçli seçim mi olduğunu belirlesin; overflow için açık queue/selection UX kararı. P2 |
| ND-7 | Gerçek | `scripts/bazaar_v3.gd:878,892`, `scripts/economy.gd:51-59` rune quote'da shop price modifier yok. | TE-03 ile aynı; modifier uygula veya “merchant” kapsamını belirginleştir. P2 |
| ND-8 | Gerçek; ND-4 ile tekrar | `scripts/game.gd:1610-1613` map-only tier salvage. | architecture N-01 fix'iyle birleştir; farklı PR açma. P2 |
| ND-9 | Gerçek (latent) | `scripts/events.gd:1030-1034` fallback `tier`/`seal_tier_add` eski keys'i okuyor; canlı data bu keys'i taşımıyor. | Eski fallback'i kaldır veya canonical seal resolver'a bağla; schema test. P2 |
| ND-10 | Gerçek | `scripts/bazaar_v3.gd:371-405` option curse ekliyor; maxed/no-op option filtrelemesi yok. | Curse eligibility'yi successful upgrade predicate'ine bağla; her candidate type için test. P2 |
| ND-11 | Gerçek | `tests/test_run_v3_live.gd:84-93`, `tests/test_v3_seals.gd:29-53` test kapsamı double-wave scaling/reward seals'i assert etmiyor. | ND-1…3 payout davranışı için oracle test ekle. P2 |
| enemies T01 | Gerçek | `scripts/game.gd:1664-1671,2177-2182`, `data/run_v3.json:283-288`: live kill/wave/stone yolları classic spec kullanıyor; `RunV3` helper definitions'i callersiz. | V3 branch'i `RunV3` table/helper'a bağla, seal/artifact modifiers sırasını koru; rounding boundary tests. P1 |
| T02 | Gerçek | `data/run_v3.json:136,161` keys var; `scripts/game.gd:1500-1503` hard-coded 1.25, `max_new_per_map` reader yok. | İkisini `RunV3.cfg()`'den oku veya alanları kaldır; all config keys consumption test. P2 |
| T03 | Gerçek | `scripts/events.gd:774-780` wave_preview/double bonus ledger yazıyor; payout/HUD reader yok, `game.gd:1502` sabit multiplier. | Ledger effect'lerini uygulama veya karta ait bedelsiz etkileri/texti kaldır. P2 |
| T04 | Gerçek; architecture N-01 ile tekrar | `scripts/game.gd:1610` bare `RunV3.tier(map_index)`. | `v3_tier()`; N-01 row ile birleştir. P2 |
| T05 | Gerçek | `scripts/save_codec.gd:134,600` roads/v3 gate director-camp validator'ı atlattırıyor; `game.gd:358` save restore. | v3 camp validator'ı load path'te çağır; valid/invalid double wave round-trip test. P2 |
| T06 | Gerçek | `scripts/enemy_info.gd:14` `game.wave`; `ui/hud.gd:853` build phase preview next wave. | Tooltip builder'ı `preview_wave` alsın. P2 |
| T07 | Belirsiz | `scripts/enemy.gd:346`, `data/rune_mechanics_v1.json:5741` wave-6 camp axis HP vs armor/resist/speed scaling gösteriyor; intended design kararı yok. | Balance niyetini DECISIONS/data testten önce Claude onaylasın. P2 |
| T08 | Gerçek | `ui/camp_inspector.gd:4,316`, `scripts/enemy_camps.gd:574` header count vaadi varken road inspector'a army detail verilmediği durum var. | Road camp için upcoming/active count view ekle veya başlık/empty state'i düzelt. P2 |
| T09 | Belirsiz | `scripts/enemy_v3_runtime.gd:170,183` portal route object identity'ye göre gate; linked entry same merged curve olmayabilir. | İki entry'nin ortak yol senaryosunun reachability'sini controlled fixture'da sınayıp, gerekiyorsa route identity yerine merged route coordinate kullan. P2 |

## Mektuplar ve run akışı

| ID | Durum | Kanıt (canlı dosya:satır) | Öneri / önem |
|---|---|---|---|
| TLC-01 | Gerçek | `scripts/game.gd:412` fresh-run `v3_on_map_start` call'i events setup'tan önce; normal init'te category offer pending olmuyor. | Setup sonrası offer'i çağır; gerçek `_ready` fresh-profile test. P1 |
| TLC-02 | Gerçek | `data/events_v1.json:2397` heal-at-next-map choice; map reset full HP-ye geçiriyor (event application + rebuild sırası raporda açılmış). | Heal'in before-reset order'ını değiştir ya da card effect'i meaningful/retire et. P2 |
| TLC-03 | Gerçek | `scripts/bazaar_v3.gd:815` exchange purchase state set edilmeyen path; once-only gate wave transition'da tekrarlanabiliyor. | `exchange_bought=true` atomik olarak set et, save/load + second-wave rejection. P2 |
| TLC-04 | Gerçek | `scripts/bazaar_v3.gd:404` cursed option metadata'sı; `ui/card_v8.gd`/`ui/pack_stage.gd` render contract'ta curse indicator yok. | Curse state-ini option card'da görünür yap, UI capture + inspect test. P2 |
| TLC-05 | Gerçek (fail-closed feature) | `scripts/castle_court.gd:79` `game.has_method("is_water")` false olduğunda water guard hiç çalışmıyor; `game` API'sinde `is_water` bulunmuyor. | `WorldBuilder`/terrain API'sinden water predicate çağır; water/non-water placement test. P2 |
| TLC-06 | Gerçek (TLC-01'e bağlı) | `scripts/bazaar_v3.gd:639+` category seçimi ziyaretçi stoklarını yeniliyor ve resident pool snapshot'ını güncellemiyor. | Stock reset'i yalnız map-start'a bağla ve resident pool'u seçilen kategori ile invalidate et. P2 |
| TLC-07 | Gerçek (reachability koşullu) | `scripts/bazaar_v3.gd:1127+` profession condition draw-time'da evaluate ediliyor; answer-time resident identity tekrar valid edilmiyor. | Card answer anında owner/condition'i tekrar kontrol et; false ise ücret alma/letter'ı koru. P2 |
| TLC-08 | Gerçek (kısmi fix kapsamında değil) | `scripts/enemy_camps.gd:405-407` champion money'de `seal_mult` yok; `scripts/game.gd:1664-1671` wave-clear payout'da da seal multiplier yok. README `:68` kill reward düzeltmesi bu iki payout'a dokunmaz. | `seal_mult`'i champion money ve wave-clear'a uygula; ND-3/TF-04 payout tests ile birleştir. P2 |
| TG-N1 | Gerçek | `tests/test_bazaar_v3.gd:158-159` category testi elle map start çağırıyor, `_ready` gerçek sıra yok. | Fresh `Game._ready` path'te pending letter assert et. P2 |
| TF-01 | Gerçek | `scripts/enemy_camps.gd:334` escort count cap 0 olunca zero shield spawn capacity; wave logic has camp queue stall. | Zero-cap escort selection'i reddet veya min capacity'yi hesapla; forced seal profile test. P0 |
| TF-02 | Gerçek; ND-2 / TLC-02-deki bazaar flag ile tekrar | `data/run_v3.json:365`; live merchant UI gates yok. | ND-2 çözümüyle tek change. P1 |
| TF-03 | Gerçek | `scripts/events.gd:701+` castle max HP delta ledger'e yazılıyor; live `v3_artifacts` base max HP hesabı o ledger entry'yi okumuyor. | Load/rebuild'de delta apply/serialize; event+save+map travel test. P1 |
| TF-04 | Gerçek | `data/events_v1.json:304+` paid axes var; `events.gd`/payout callsitesin consumer sweep çoğunu bulmuyor. | Her axis consumer ekle ya da karta göre effect/text sil; data-to-consumer test. P1 |
| TF-05 | Gerçek | `scripts/meta/progression.gd:129` `begin_run` active_run set ederken ilk save tamamlanmamış; quit öncesi settle/rollback yok. | Begin-run autosave transaction/abandon cleanup; first-frame quit/relaunch test. P1 |
| TF-06 | Gerçek | `scripts/game.gd:2935` speed5 feature gate; faith unlock data profile `speed5` vermiyor. | Feature flag unlock node'a bağla ya da v3 cap'i UI'da 4× göster; profile test. P2 |
| TF-07 | Gerçek | `data/run_v3.json:230` `hp_override` alanı; enemy scaling resolver onu okumuyor. | Data reader ekle veya alanı sil; fast enemy v3 hp expectation. P2 |
| TF-08 | Gerçek | `tests/test_v3_seals.gd:170` seal test troop count'e odaklı; bazaar/castle/save/speed5 acceptance yok. | TF-01…06 davranış testleri ekle. P2 |

## Skill tree, yapılar, UI metinleri, kule/destek

| ID | Durum | Kanıt (canlı dosya:satır) | Öneri / önem |
|---|---|---|---|
| skill T01 | Gerçek | `scripts/meta/faith_tree.gd:164-180` `build_unlocks` v3 state set etmiyor; `scripts/unlocks.gd:196-197`, `bazaar_v3.gd:945-958` gating sonucu shop profession'ları yanlış açıyor. | `v3=true` contract'ini geçir; M1–M6 profile shop test. P1 |
| T02 | Gerçek | `data/meta/faith_tree_v1.json:4563-4588` ash_ground/elemental_terrain; `data/map_v3.json:95-150`, `strip_gen.gd:1337-1352` map elements set'inde yok. | EV_M5 rewards-ийг supported IDs-ээс seç veya generator'a elements ekle. P1 |
| T03 | Gerçek | `rules/python/v3_mods.py:114-138` value caps clamp yok; Godot `scripts/meta/build_mods.gd:84-107,159-163` clamp uygular. | Python cap rules aynen yansıt, boundary parity. P2 |
| T04 | Gerçek | `rules/python/crit.py:24-30,46-48,62-66` build/faith crit mods yok; sim tarafında `crit_mods` doldurulmuyor. | Crit context'e build mods geçir; Godot/Python crit parity. P2 |
| T05 | Gerçek | `scripts/meta/faith_tree.gd:207-219` migration mechanic rights sayıyor; Grace başlangıç açık ricochet/prism için duplicate grant varsayımı. | Open bodies'leri migration'da skip et; old-save migration fixture. P2 |
| T06 | Gerçek | `data/meta/meta_rules_v1.json:9-29` `policy.channel` kuralları var fakat runtime tree implementations'ında tüketici yok; ST3 implementation_status yok. | Tek canonical policy reader veya dead schema alanlarını kaldır; JSON schema test. P2 |
| T07 | Gerçek | `tests/python/test_faith_tree.py:212-223` subset check, Godot `test_faith_tree_v3.gd:39-41` `merchant_open` assert yok. | EV_M5 exact set + merchant gating tests. P2 |
| T08 | Gerçek | `data/run_v3.json:306` `faith.record_bonus` no code reader. | `record_bonus` payout consumer ekle veya setting kaldır; reward test. P2 |
| T09 | Gerçek | `scripts/meta/slots.gd:45-53,96-117` write failure sonrası `select/create` success raporlayabiliyor. | Save result'i propagate et; unwritable destination fixture. P2 |
| structure T01 | Gerçek; TF-04 ile örtüşen axes | `scripts/events.gd:334-345` `ledger_mult` no live caller, bazaar duplicate reader yalnız shop/travel price axes'i okuyor. | Payout ledger integration veya inactive curse/card data + copy rewrite; `Dry Spring` live payout test. P1 |
| T02 | Gerçek; repeated seal flag | `data/run_v3.json:365-368`, bazaar consumer yok, reward `run_v3.gd:316-320` mevcut. | Seal bazaar close/UI veya modifier+reward'i kaldır. P1 |
| T03 | Gerçek | `scripts/structures.gd:15,186-202` deferred decision instance memory; autosave meta shape `:145-149` alanı içermiyor. | `meta().deferred` persist/validate et, pack-open save/load test. P2 |
| T04 | Gerçek | `scripts/intro_director.gd:217-219` `cancel_all` queue/card temizliyor, tags'i temizlemiyor. | Map setup'ta tag nodes free + dictionary clear; map rebuild test. P2 |
| T05 | Gerçek (test gap + dead helper) | `ui/relic_reward.gd:328-340` `_has_point` test-only; prod modal full-rect blocker `:332-333`. | Ya actual hit-testing hole'i implement et/test et ya helper/comment silip full blocking behavior test et. UX intent Claude. P2 |
| T06 | Gerçek, latent | `scripts/events.gd:488-508,523-536` cost önce, effect bool'ları ignore, decision resolve unconditional. | Effect failure-ında atomic rollback/reject; failing card fixture. P2 |
| NT-01 | Gerçek | `scripts/locale/en.json:1611+` `_short` key pre-roads text; `_short_roads` absent. | C02/C03/C04/S05 roads strings en/tr; locale parity test. P1 |
| NT-02 | Gerçek | `scripts/locale/en.json:1693+` S05 passive-mana prose ve Dry Spring/Short Fuse countdown references current Model A semantics'ten eski. | Current payout model'e göre rewrite both locales; text contract test. P1 |
| NT-03 | Gerçek | `data/shop_v1.json:7+`, `scripts/packs.gd:71+` named pool metadata generation'da kullanılamıyor. | `pool` filtrelemesi uygula veya advertised pack names/general pool data'yı değiştir. P1 |
| NT-04 | Gerçek | `scripts/bazaar_v3.gd:169` `gamble` raw fallback key `pack_kind_gamble_any` produce ediyor. | Locale key ekle/lookup map ekle; rendered locale test. P2 |
| NT-05 | Gerçek | `scripts/locale/en.json:1511` ve TR karşılığı `steam bu…` mid-word ellipsis. | EN/TR `_short` cümleyi tam anlamlı biçimde kısalt; locale lint. P2 |
| NT-06 | Zaten düzeltildi | Current `scripts/locale/en.json:804` still appears “income budget”; however current run2 trail itself notes text override `tools/vnext/text_overrides.json:2,252-272` should replace it with “tower's mana gain limit” while the printed runtime line remains stale in this checkout. | Finding live in current locale: override generator etkisini fiili locale output'a bağla; compile-description output test. P2 |
| NT-07 | Gerçek | `scripts/structures.gd:1367` passes raw float to text, TR locale receives dot decimal. | locale format helper `%.1f`/localized decimal use; TR capture. P2 |
| NT-08 | Gerçek | `scripts/locale/en.json:2806` portal desc omits lifetime; runtime info layer already exposes 5 s (`rune_mechanics`/enemy info). | Add duration placeholder to EN/TR; exact text parity test. P2 |
| NT-09 | Gerçek | `scripts/rune_lib.gd:1338+` `_f()` one-decimal rounding changes values 0.45/1.25. | Preserve authored precision or use deterministic minimal decimals; 0.45/1.25 golden text tests. P2 |
| NT-10 | Gerçek | `scripts/locale/en.json:1254+` stale D6 helper locale keys and body mechanic short keys; runtime consumer grep in trail is empty. | Remove only confirmed orphan EN/TR keys; retain keys with live consumer. P2 |
| towers NEW-01 | Gerçek | `scripts/bazaar_v3.gd:1285-1293` supporter fallback returns locked common supporters when unlock-filtered pool empty. | Return filtered empty pool, make empty-band handling explicit; fresh account common pack excludes locked supporters. P1 |
| NEW-02 | Gerçek | `scripts/support/support_runtime.gd:322-325` `_lite_op` binds all graft ops to host rune element; attacker compiler uses donor element for ApplyStatus (`scripts/rune_lib.gd:1165-1168`). | Bind donor element for status ops, host for other payloads; supporter fire-status applied to poison tower test. P1 |
| NEW-03 | Gerçek | `scripts/support/support_coverage.gd:39-49` maps field to single `f.pos`; strip point polyline is `scripts/combat_fields.gd:50-71`. | Carry strip geometry and segment distance into coverage query; enemy-mode strip coverage test. P2 |
| NEW-04 | Gerçek | `scripts/game.gd:3256-3272` recovered body row omits `support_mode`; placement creates default Ally mode at `:3536-3543`. | Include mode in recovered item and restore on place; dismantle/re-place test. P2 |
| NEW-05 | Gerçek | `scripts/run_v3.gd:103-105`; script search finds definition only, live formula is `scripts/bazaar_v3.gd:862-876`. | Delete dead `RunV3.tower_price`; assert no calls. P2 |
| TG-01 | Gerçek | `tests/test_bazaar_v3.gd:176` only confirms some supporter presence; no assertions for unlock filter, grant element, strip coverage or dismantle roundtrip. | Add the four outcome tests with fixes above. P2 |

## Claude'a bırakılan anlam/ürün kararları

- **Belirsiz:** castle court dört booth slotu ile yedi merchant (ND-6); wave 6 camp axis scaling (enemy T07); Wanda portalın merged-road reachability'si (T09). Fixture/ürün niyeti netleşmeden behavior değiştirme.
- **Gerçek ama seçim gerektirir:** blocker hole'i gerçekten istiyor muyuz (structure T05)? v3 curse/effect axes'leri oyuna bağlanacak mı yoksa kartlardan çıkarılacak mı (structure T01/TF-04)? Claude mevcut design authority olarak seçim yapmalı.
- **README round-1 düzeltmeleri:** winning run settlement, castle body display/charge price, artifact restore order, kill mana/stone seal multiplier, EN V3 decimal shorts README `:56,:66-69` ile kodda düzeltildi; bu tabloda bunlar yeniden açık bug olarak listelenmedi. `ND-3` / `TLC-08` kalan residual payout yolları için ayrıca test istiyor.

STATUS: DONE
