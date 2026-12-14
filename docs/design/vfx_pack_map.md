# VFX paket eşlemesi — tur 12
> **SUPERSEDED — 13 Aralık 2026: VFX V4** (`docs/design/vfx/VFX_V4.md`, Astra). Bu belgedeki sprite/flipbook, paket (Binbun, Vefects, Gatekeeper), `vfx_styles_v1`, packfx ve uber parçacık hattı oyundan kaldırıldı; yalnız tarih için duruyor.

> Scope note (2026-12-11): pack-layer map only; ability shapes are governed by `docs/design/vfx/VFX_V3_3D.md`. This table reads runtime recipes; it is not visibility/quality evidence by itself.

Uygulama adayıdır. Bu tablo runtime tariflerini okur; görüntüde görünme ve kalite kanıtı değildir.
Hedef ≥30 farklı Binbun sahnesi ve ≥45 flipbook. Sayım testi açık pack/flip katmanlarını sayar;
bu harita ayrıca alan yüzey dokularını (area_surface) ve durum döngü kartlarını da kapsar. GPU kanıtı
Claude çekimi ve bağımsız eleştirmen kapısıdır.

## Element × aile

Durum ve ölüm renkleri runtime bağlamından taşınır (vuruşun taşıdığı element gövdeyi boyar);
durum sütunu yazarılan doku/siluet eşlemesidir, ölüm sütunu o elementin neden seçtiği geçiş türüdür.
Kule/çağrı aileleri olay tarifesidir ve kule/rün elementiyle boyanır (her satır aynı sahne setini oynar).

| Element | Vuruş | Burst | Alan | Mermi | Kule | Çağrı | Durum | Ölüm |
|---|---|---|---|---|---|---|---|---|
| fire | bb_hit_01, bb_swing, fire_burst, flames, hit_star | bb_big_impact_02, bb_fire, bb_swing, flames, hit_star, splash_ring | bb_fire_area, fire_burst, flames | bb_mprojectile_basic_01, bb_proj_basic_1 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | burn(flames), trailing(bb_swing) | ash |
| ice | bb_shatter, bb_status_shatter, hit_spike, hit_star, shrapnel | bb_shatter, bb_status_shatter, hit_spike, hit_star, shrapnel, splash_ring | hit_spike | bb_mprojectile_javelin_02, bb_proj_javelin_2 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | cold(bb_shatter), slow(bb_swing) | shatter |
| electric | bb_zap, bb_zap_lightning_01, elec_bolt, elec_impact, hit_star | bb_ball_lightning, bb_ball_lightning_01, bb_zap, elec_bolt, hit_star, splash_ring | elec_impact | bb_mprojectile_basic_02, bb_proj_basic_2 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | charge(elec_bolt) | spark |
| poison | bb_hit_02, drops, hit_star, splash_up | bb_ball_evil_01, drops, hit_star, splash_ring, splash_up | bb_dark_area, smoke, splash | bb_mprojectile_basic_04, bb_proj_basic_4 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | poison(splash_up) | melt |
| water | bb_impact_02, hit_star, splash, splash_ring | bb_impact_02, hit_star, splash, splash_ring | splash_ring, splash_up | bb_mprojectile_wave_01, bb_proj_wave_1 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | wet(drops) | poof (bağlam) |
| physical | bb_hit_a, bb_impact_01, bb_impact_a, dust_dir, hit_star | bb_big_impact_01, bb_big_impact_a, bb_hit_a, bb_impact_a, dust_dir, hit_star, splash_ring | cracks, dust_dir, shrapnel | bb_mprojectile_javelin_03, bb_proj_javelin_3 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | shred(bb_claw) | poof (bağlam) |
| light | bb_blank_slash, bb_slash, hit_arrow, hit_star, spark_impact | bb_impact_01, bb_slash, hit_arrow, hit_star, spark_impact, splash_ring | hit_star, radial | bb_mprojectile_javelin_01, bb_proj_javelin_1 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | lit(hit_arrow), blind(smoke), stun(hit_star) | poof (bağlam) |
| blood | bb_blank_claw, bb_claw, drops, hit_star | bb_blank_claw, bb_claw, drops, hit_star, splash_ring | hit_spike, splash | bb_claw, bb_evil_projectile_01 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | bleed(drops) | blood |
| arcane | bb_blank_swing, bb_swing, hit_star, rune_ring | bb_ball_dark, bb_evil_area_01, bb_swing, hit_star, rune_ring, splash_ring | bb_dark_area, fire_swirl, rune_ring | bb_mprojectile_basic_03, bb_proj_basic_3 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | mana_mark(rune_ring), imprint(rune_ring), prime(hit_arrow), support_buff(rune_ring), haste(hit_arrow) | crystal |
| impact | bb_big_impact_01, bb_hit_b, hit_spike, hit_star, shrapnel | bb_big_impact_02, bb_big_impact_b, bb_hit_b, hit_spike, hit_star, shrapnel, splash_ring | cracks, hit_star | bb_fire_projectile_01, bb_proj_wave_4 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | taşınan element | poof (bağlam) |
| lava | bb_fire_cast_01, cracks, fire_burst, hit_star | bb_fire_area_01, cracks, explosion, fire_burst, hit_star, splash_ring | cracks, flames | bb_mprojectile_javelin_04, bb_proj_javelin_4 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | taşınan element | poof (bağlam) |
| shield | bb_blank_shield_01, bb_hit_02, bb_shield, hit_star, spark_impact | bb_shield, bb_status_shatter, hit_star, spark_impact, splash_ring | rune_ring | bb_mprojectile_wave_04, bb_proj_wave_3 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | taşınan element | poof (bağlam) |
| wind | bb_blank_swing, bb_swing, dust_dir, hit_slash, hit_star | bb_blank_swing, bb_swing, dust_dir, hit_slash, hit_star, splash_ring | dust_dir, fire_swirl | bb_mprojectile_wave_03, bb_proj_wave_2 | bb_blank_charge, bb_fire_cast_01, hit_spike, hit_star, magic_circle, rune_ring | bb_cast, bb_charge, bb_portal, bb_simple_portal, dust_dir | taşınan element | poof (bağlam) |

## Zincir / ışın gövde ve temas eşlemesi

R9: zincir GÖVDESİ bb_zap_lightning_01 sahnede (6 birimlik silindir hop üzerine ölçeklenir,

taban sıçrama parçaları ZapImpact/ZapSphere/ZapGlow gizli) ve atlas bolt kartı a→b akar;

ışın GÖVDESİ bb_base_beam sahnede beam_length özelliğiyle kaynaktan hedefe gerilir

(vfx._beam_body / vfx._chain_body). R10 (REVIEW_9-1): yerel beam_length kökün kalınlık

ölçeğine bölünür, böylece native uç her ramp/uzunlukta TAM hedefe oturur (test dünyada ölçer);

ışın delme teması (link_impact) artık kesik + kısa flaştır — yönsüz ışın silindiri yok.

Ribbon yalnız çekirdek çizgiyi ve yönü tutar; temas tarifleri (link_impact) element başına aşağıdadır.

| Element | Gövde | Bağ teması (link_impact) |
|---|---|---|
| fire | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| ice | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| electric | zincir: bb_zap_lightning_01 + bolt akışı | bb_zap, bb_zap_lightning_01 |
| poison | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| water | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| physical | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| light | ışın: bb_base_beam (beam_length) | bb_beam, bb_slash |
| blood | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| arcane | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| impact | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| lava | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| shield | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |
| wind | zincir: bb_zap_lightning_01 + bolt akışı | hit_star |

## Durum / ölüm / olay aileleri

Element bu tariflerde runtime bağlamından taşınır; durum adı rengi zorlamaz.

| Runtime yolu | Binbun / flipbook |
|---|---|
| `statuses.frozen` | — |
| `statuses.stun` | bb_hit_a, hit_star |
| `statuses.burn` | bb_basic_fire_01, flames |
| `statuses.poison` | bb_ball_evil_01, drops, splash_up |
| `statuses.bleed` | drops |
| `statuses.charge` | bb_ball_lightning_01, elec_bolt |
| `statuses.cold` | bb_shatter |
| `statuses.slow` | bb_swing |
| `statuses.wet` | drops |
| `statuses.prime` | hit_arrow |
| `statuses.lit` | hit_arrow |
| `statuses.blind` | bb_slash, dust |
| `statuses.shred` | bb_claw |
| `statuses.mana_mark` | bb_blank_charge, rune_ring |
| `statuses.trailing` | bb_swing |
| `statuses.support_buff` | rune_ring |
| `statuses.haste` | hit_arrow |
| `statuses.imprint` | magic_circle, rune_ring |
| `deaths.poof` | bb_impact_02, dust, dust_dir |
| `deaths.ash` | bb_basic_fire_01, bb_fire, dust, dust_dir, flames, smoke |
| `deaths.shatter` | bb_shatter, bb_status_shatter, shrapnel |
| `deaths.melt` | bb_ball_evil_01, drops, splash, splash_ring, splash_up |
| `deaths.spark` | bb_zap_lightning_01, elec_bolt, elec_impact |
| `deaths.blood` | bb_blank_claw, bb_claw, drops, splash_ring |
| `deaths.crystal` | bb_status_shatter, spark_impact |
| `deaths.boss` | bb_big_impact_01, dust |
| `events.tower_build` | dust_dir, hit_star |
| `events.tower_sell` | bb_ground_loot_common, bb_ground_loot_uncommon, dust |
| `events.rune_socket` | bb_blank_charge, hit_star, magic_circle, rune_ring |
| `events.rune_unsocket` | bb_blank_swing, bb_swing, hit_star, rune_ring |
| `events.camp_cleared` | bb_ground_loot_common, bb_ground_loot_epic, bb_ground_loot_legendary, bb_ground_loot_mythic, bb_ground_loot_rare, bb_ground_loot_uncommon, bb_hit_02, bb_loot, bb_loot_common, bb_loot_epic, bb_loot_ground, bb_loot_legendary, bb_loot_mythic, bb_loot_rare, bb_loot_uncommon, spark_impact, splash_ring |
| `events.summon` | bb_cast, bb_portal, bb_simple_portal, dust_dir |
| `events.unsummon` | bb_charge, bb_portal, dust_dir |
| `events.support_heal` | hit_star, spark_impact |
| `events.punch` | bb_impact_a, hit_star |
| `events.golem_hurt` | shrapnel |
| `events.camp_collapse` | dust |
| `events.castle_leak` | bb_impact_02, bb_impact_b, dust_dir |
| `events.castle_hit` | bb_impact_a, hit_star |
| `events.spawn` | dust_dir |
| `events.boss_spawn` | bb_impact_b |
| `events.field_fire_trail` | flames |
| `events.field_fire_field` | flames |
| `events.field_lava_pool` | splash_up |
| `events.field_crater` | cracks |
| `events.support_cast` | bb_swing, rune_ring |
| `events.support_suppressed` | bb_shatter, elec_bolt |
| `events.trap_set` | rune_ring |
| `events.trap_fire` | hit_spike, hit_star |
| `events.cast_ring` | bb_fire_cast_01, magic_circle |
| `events.charge` | bb_blank_charge |
| `events.death_wave` | splash |
| `events.steam` | smoke |
| `events.field_ash` | smoke |
| `events.field_ash_crown` | smoke |
| `events.tornado` | bb_swing, dust_dir |
| `events.route_gather` | bb_swing |
| `events.route_stream` | hit_arrow |
| `events.field_route_current` | splash_ring |

## Ölçek ve düzenleme sözleşmesi

- Yeni vuruş: Binbun doğal hareketi + anime yıldızı + element kesiti + aşınan artık; hedef birimi 0,72, tavan 0,9 dünya yarıçapı.
- Burst: doğal Binbun kompozisyonu 1,25 yarıçap; paket silueti, erken yıldız ve geç element artığı. Dünya kartının tüm köşegeni 1,8 sınırında.
- Paketler body/mid/body doygun renklerle oynar. Hide/params sahneye özeldir: ateş burst dolgusu ImpactSphere/MeshInstance3D3, kül Core, ışık temas Particles çıkarılır; kaynak sahneler korunur.
- Kalkan kırılması yeni küre kurmaz; eski kabuk havuza döner, kısa shatter ve ayrılan kıvılcımlar aura sınırında söner.
- Alanlar gerçek mekanik R içindedir. Kalıcı rota UV.x rota teğetidir: akım geriye taşır, girdap gerçek anchor çevresinde iki yandan toplar.
- R9: mermi başları element başına farklı native sahne (basic/javelin/wave ailesi + evil/fire projectile), hepsi >=0,25 dünya yarıçapı; lava_blob ve mermi bağları aynı tabanı ölçülür (vfx_size_probe).
- R9: zincir/ışın GÖVDESİ paket omurgalı (bb_zap_lightning_01 + bolt akışı / bb_base_beam + beam_length); ribbon çekirdek çizgiyi tutar. R10: ışın ucu dünyada tam hedefe oturur, alan içleri (akım/girdap) paket kartlarıyla sürekli eylemli, tam matris (impact/burst per element) ölçülüdür.
- R10 (REVIEW_9-4): rün tak/çıkar hava beatleri GERÇEK soket yüksekliğine bağlanır (current/prism G1 = 0,864/1,9008 dünya; socket_y = tower.orbit.position.y); zemin sigili zeminde kalır, çıkarma halkası soketten yukarı AYRILIR (rise).
- R10 (REVIEW_9-5): çağrı portali zeminde açılır (bb_portal ground halkası + yan kesitler), modeli örtmez; golem çekimi unsummon penceresinin (1,60-2,05 s) İÇİNDE kare taşır ve doğrulayıcı bunu şart koşar.
- R8 durum/ölüm adayı aşağıda gerçek tetik, ömür ve bütün kart/pack ayarlarıyla gösterilir. R10 durum silüetleri (blind baş üstü AÇIK çapraz, burn gövdeyi örtmeyen yükselen diller + alçak titreme, stun ayrı dönen hit_star yıldızları, imprint okunur rune taç sigili, poison sarma+damla tek birim) aynı 1,5-2,5 H zarfındadır.

## Mevcut kullanım ve eksikler

- Tarif ağacında 47 farklı Binbun kimliği (ışın/zincir GÖVDE sahneri dâhil); doku referansları (durum döngüleri dahil) 61.
- Kesin katman sayımı: `bash tests/run.sh -- --only vfx_pack_usage`; eksikler testte başarısızdır, kayıtlı paket sayısı kullanılmış sayılmaz.
- Bütün element/family burst ve contact örnekleri katalogdadır. Steam, cast_ring, fire_field, ash, ash_crown ve crater için ayrı runtime girişleri eklendi.
- R10 matris kapanışı (REVIEW_9-9 / GLM-9-1): vfx_size_probe artık 13 elementin HER birinin impact ve burst girişini ölçer (impact_<el>, burst_<el>), tick_fire/poison/blood ve support_heal dâhil; test_vfx_sizes otomatik sınar.
- R10 (GLM-9-3): boş families.hit/area anahtarları ve "*" yedek satırı kaldırıldı; Vuruş/Alan sütunu doğrudan elements.X.impact ve elements.X.area üzerinden gelir. Unutulan bir element satırı artık sessizce hiçbir şey çizmez, testte düşer.
- Bilinçli istisnalar: focus nişangâhı prosedürel hedefleme UI ipucudur, VFX paket sözleşmesi dışıdır (GLM-9-4 kararı); punch (0,467) ve golem_hurt (0,399) küçük vuruş ipuçlarıdır — tabansız, bilinçli (GLM-9-6).
- Bilinçli istisna: events.camp_cleared bb_hit_02 primary=hot (poison bağlamı #F4FFB8 sol yeşil-beyaz) — görevin "yeşil/beyaz ödül anı" tercihi (enemy_camps.gd:143), beyaz yıkama değil (GLM-9-5).
- Bilinçli taban kararları (GLM-10-2): tick = durumla bağlı KÜÇÜK aksandır; asıl okumayı gövde skin nabzı + üstteki glif pop'u taşır (TASK Ek-17:10), ölçülü değerler tick_fire/tick_poison 0,576, tick_blood 0,5184 — tabansız, bilinçli. support_heal = müttefik üzerinde tek net onarım işareti (R11: 0,42 tarif yıldızı + yükselen kıvılcım sütunu; ölçülen zarf 0,3024), tabansız, bilinçli.
- Katalog eşliği tek başına tüm shipped girişlerin tetik/ömür kabulü değildir; tam runtime kapsam matrisi ve bütün karelerin bağımsız görsel kabulü açıktır.


## R8 durum: gerçek tetik ve ömür fixture matrisi

`tests/test_vfx_round8.gd` altı gerçek modelde bütün aktif durumları .30/1.20/1.39 saniyede korur, ardından e.st silinince loop/kart/native havuz dönüşünü sınar. GPU: status/<ad>, close=8 / game=24, .05/.20/.50/.80/1.30/1.70 s; left=1.4 s, son kare gerçek bitiştir.

| Durum | Native sahne / ayarlar | Gövde + baş üstü kart ayarları | Element |
|---|---|---|---|
| stun | `{}` | `[{"layer": "flip", "tex": "hit_star", "first": 0, "last": 5, "center": 1.3, "height": 0.45, "width": 0.45, "n": 3, "spread": 0.3, "crop": [0.020833333333333332, 0.265625, 0.9479166666666666, 0.703125]}, {"layer": "flip", "tex": "bb_hit_a", "first": 2, "last": 6, "center": 1.9, "height": 0.4, "width": 0.5, "n": 1, "spread": 0.0, "crop": [0.16145833333333334, 0.1875, 0.6510416666666666, 0.640625], "roll": 0.5}, {"layer": "flip", "tex": "hit_star", "first": 0, "last": 5, "center": 0.35, "height": 0.5, "width": 0.45, "n": 1, "spread": 0.0, "crop": [0.020833333333333332, 0.265625, 0.9479166666666666, 0.703125]}]` | light |
| burn | `{"layer": "pack", "fx": "bb_basic_fire_01", "radius_height": 0.26, "hide": ["Core", "Glow"], "params": {"emission": 1.0, "edge_hardness": 1.0, "flame_density": 0.25, "proximity_fade": false}}` | `[{"layer": "flip", "tex": "flames", "first": 2, "last": 6, "center": 0.9, "height": 0.85, "width": 0.22, "n": 3, "spread": 0.34, "crop": [0.3541666666666667, 0.4791666666666667, 0.296875, 0.515625]}, {"layer": "flip", "tex": "flames", "first": 2, "last": 6, "center": 1.9, "height": 0.35, "width": 0.4, "n": 1, "spread": 0.0, "crop": [0.3541666666666667, 0.4791666666666667, 0.296875, 0.515625]}]` | fire |
| poison | `{"layer": "pack", "fx": "bb_ball_evil_01", "radius_height": 0.22, "hide": ["Core", "Glow", "Aura", "Ball"], "params": {"emission": 1.0, "edge_hardness": 1.0, "flame_density": 0.25, "proximity_fade": false}}` | `[{"layer": "flip", "tex": "splash_up", "first": 3, "last": 6, "center": 0.7, "height": 1.0, "width": 0.3, "n": 2, "spread": 0.3, "crop": [0.125, 0.171875, 0.7291666666666666, 0.703125]}, {"layer": "flip", "tex": "drops", "first": 0, "last": 2, "center": 1.6, "height": 0.4, "width": 0.45, "n": 2, "spread": 0.0, "crop": [0.28125, 0.08854166666666667, 0.4479166666666667, 0.8645833333333334], "roll": 0.4}]` | poison |
| bleed | `{}` | `[{"layer": "flip", "tex": "drops", "first": 0, "last": 2, "center": 0.85, "height": 1.5, "width": 0.5, "n": 3, "spread": 0.32, "crop": [0.28125, 0.08854166666666667, 0.4479166666666667, 0.8645833333333334]}, {"layer": "flip", "tex": "drops", "first": 0, "last": 2, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.28125, 0.08854166666666667, 0.4479166666666667, 0.8645833333333334]}]` | blood |
| charge | `{"layer": "pack", "fx": "bb_ball_lightning_01", "radius_height": 0.22, "hide": ["Core", "Glow", "Aura", "Ball"], "params": {"emission": 1.0, "edge_hardness": 1.0, "flame_density": 0.25, "proximity_fade": false}}` | `[{"layer": "flip", "tex": "elec_bolt", "first": 0, "last": 15, "center": 0.85, "height": 1.5, "width": 0.85, "n": 3, "spread": 0.22, "crop": [0.0, 0.125, 1.0, 0.6927083333333334]}, {"layer": "flip", "tex": "elec_bolt", "first": 0, "last": 15, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.0, 0.125, 1.0, 0.6927083333333334]}]` | electric |
| cold | `{}` | `[{"layer": "flip", "tex": "bb_shatter", "first": 0, "last": 6, "center": 0.85, "height": 1.5, "width": 0.85, "n": 3, "spread": 0.22, "crop": [0.15625, 0.07291666666666667, 0.6875, 0.8541666666666666]}, {"layer": "flip", "tex": "bb_shatter", "first": 0, "last": 6, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.15625, 0.07291666666666667, 0.6875, 0.8541666666666666]}]` | ice |
| slow | `{}` | `[{"layer": "flip", "tex": "bb_swing", "first": 0, "last": 1, "center": 0.04, "height": 1.2, "width": 1.2, "n": 1, "spread": 0.0, "crop": [0.1875, 0.19791666666666666, 0.7395833333333334, 0.5989583333333334], "ground": true}, {"layer": "flip", "tex": "bb_swing", "first": 0, "last": 1, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.1875, 0.19791666666666666, 0.7395833333333334, 0.5989583333333334]}]` | ice |
| wet | `{}` | `[{"layer": "flip", "tex": "drops", "first": 0, "last": 2, "center": 0.85, "height": 1.5, "width": 0.5, "n": 3, "spread": 0.32, "crop": [0.28125, 0.08854166666666667, 0.4479166666666667, 0.8645833333333334]}, {"layer": "flip", "tex": "drops", "first": 0, "last": 2, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.28125, 0.08854166666666667, 0.4479166666666667, 0.8645833333333334]}]` | water |
| prime | `{}` | `[{"layer": "flip", "tex": "hit_arrow", "first": 1, "last": 4, "center": 0.85, "height": 1.5, "width": 0.85, "n": 3, "spread": 0.22, "crop": [0.046875, 0.1875, 0.8645833333333334, 0.5]}, {"layer": "flip", "tex": "hit_arrow", "first": 1, "last": 4, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.046875, 0.1875, 0.8645833333333334, 0.5]}]` | water |
| lit | `{}` | `[{"layer": "flip", "tex": "hit_arrow", "first": 1, "last": 4, "center": 0.85, "height": 1.5, "width": 0.85, "n": 3, "spread": 0.22, "crop": [0.046875, 0.1875, 0.8645833333333334, 0.5]}, {"layer": "flip", "tex": "hit_arrow", "first": 1, "last": 4, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.046875, 0.1875, 0.8645833333333334, 0.5]}]` | light |
| blind | `{}` | `[{"layer": "flip", "tex": "bb_slash", "first": 2, "last": 8, "center": 1.55, "height": 0.72, "width": 0.68, "n": 1, "spread": 0.0, "crop": [0.21354166666666666, 0.296875, 0.7239583333333334, 0.5052083333333334], "roll": 0.785}, {"layer": "flip", "tex": "bb_slash", "first": 2, "last": 8, "center": 1.55, "height": 0.72, "width": 0.68, "n": 1, "spread": 0.0, "crop": [0.21354166666666666, 0.296875, 0.7239583333333334, 0.5052083333333334], "roll": -0.785}, {"layer": "flip", "tex": "dust", "first": 2, "last": 6, "center": 0.35, "height": 0.38, "width": 0.55, "n": 1, "spread": 0.0, "crop": [0.140625, 0.052083333333333336, 0.65625, 0.921875]}]` | light |
| shred | `{}` | `[{"layer": "flip", "tex": "bb_claw", "first": 1, "last": 2, "center": 0.85, "height": 1.5, "width": 0.85, "n": 3, "spread": 0.22, "crop": [0.20833333333333334, 0.078125, 0.59375, 0.8541666666666666]}, {"layer": "flip", "tex": "bb_claw", "first": 1, "last": 2, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.20833333333333334, 0.078125, 0.59375, 0.8541666666666666]}]` | physical |
| mana_mark | `{"layer": "pack", "fx": "bb_blank_charge", "radius_height": 0.22, "hide": ["Core", "Glow", "Aura", "Ball"], "params": {"emission": 1.0, "edge_hardness": 1.0, "flame_density": 0.25, "proximity_fade": false}}` | `[{"layer": "flip", "tex": "rune_ring", "first": 0, "last": 0, "center": 0.04, "height": 1.2, "width": 1.2, "n": 1, "spread": 0.0, "crop": [0.0026041666666666665, 0.0026041666666666665, 0.9947916666666666, 0.9947916666666666], "ground": true}, {"layer": "flip", "tex": "rune_ring", "first": 0, "last": 0, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.0026041666666666665, 0.0026041666666666665, 0.9947916666666666, 0.9947916666666666]}]` | arcane |
| trailing | `{}` | `[{"layer": "flip", "tex": "bb_swing", "first": 0, "last": 1, "center": 0.85, "height": 1.5, "width": 0.85, "n": 3, "spread": 0.22, "crop": [0.1875, 0.19791666666666666, 0.7395833333333334, 0.5989583333333334]}, {"layer": "flip", "tex": "bb_swing", "first": 0, "last": 1, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.1875, 0.19791666666666666, 0.7395833333333334, 0.5989583333333334]}]` | fire |
| support_buff | `{}` | `[{"layer": "flip", "tex": "rune_ring", "first": 0, "last": 0, "center": 0.04, "height": 1.2, "width": 1.2, "n": 1, "spread": 0.0, "crop": [0.0026041666666666665, 0.0026041666666666665, 0.9947916666666666, 0.9947916666666666], "ground": true}, {"layer": "flip", "tex": "rune_ring", "first": 0, "last": 0, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.0026041666666666665, 0.0026041666666666665, 0.9947916666666666, 0.9947916666666666]}]` | shield |
| haste | `{}` | `[{"layer": "flip", "tex": "hit_arrow", "first": 1, "last": 4, "center": 0.85, "height": 1.5, "width": 0.85, "n": 3, "spread": 0.22, "crop": [0.046875, 0.1875, 0.8645833333333334, 0.5]}, {"layer": "flip", "tex": "hit_arrow", "first": 1, "last": 4, "center": 1.8, "height": 0.48, "width": 0.62, "n": 1, "spread": 0.0, "crop": [0.046875, 0.1875, 0.8645833333333334, 0.5]}]` | arcane |
| imprint | `{}` | `[{"layer": "flip", "tex": "magic_circle", "first": 0, "last": 0, "center": 0.04, "height": 1.2, "width": 1.2, "n": 1, "spread": 0.0, "crop": [0.0078125, 0.0078125, 0.984375, 0.984375], "ground": true}, {"layer": "flip", "tex": "rune_ring", "first": 0, "last": 0, "center": 1.7, "height": 0.6, "width": 0.6, "n": 1, "spread": 0.0, "crop": [0.0026041666666666665, 0.0026041666666666665, 0.9947916666666666, 0.9947916666666666]}]` | arcane |

Kart center/height/width/spread değerleri gerçek model yüksekliğinin oranıdır; toplam zarf 1,5-2,5 H sözleşmesi test_vfx_round8 ile ölçülür (R9: burn .18-2.06, blind .25-2.05, poison .15-2.03, stun 0-2.10, imprint .04-2.05 H). Ground kartı baş üstü siluetiyle birlikte ölçülür. Native radius_height aynı gerçek H ile çarpılır. first/last/crop dolu atlas aralığı ve saydam kenar penceresidir; loop_phase bağımsızdır; take() havuz kartını varsayılan pencereye döndürür (REVIEW_8-1). Modeller boyanmaz.

## R8 ölüm: erken eylem → geç artık

Gerçek giriş `vfx.death(e)`; vitrin death/<neden> yanma/donma/zehir/kan/şarj/mana_mark durumunu kurar. Model gerçek ölümdeki gibi kaldırılır. .017/.06/.22/.40/.65/1.10 s; `tests/test_vfx_sizes.gd` gerçek neden ve >=0.8 yarıçapı doğrular.

| Neden | Katmanlar (sahne/atlas, ölçek, renk, hide/params, gecikme/ömür) |
|---|---|
| poof | `[{"layer": "pack", "fx": "bb_impact_02", "size": 0.85, "life": 0.18, "colors": {"primary_color": "body", "secondary_color": "mid", "tertiary_color": "body"}, "params": {"edge_hardness": 1.0, "emission": 1.0}, "hide": ["Glow", "ImpactSphere"], "world": true}, {"layer": "flip", "tex": "dust_dir", "size": 0.65, "life": 0.32, "hdr": 1.0, "tone": "smoke", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "n": 3, "scatter": 0.65}, {"layer": "flip", "tex": "dust", "size": 0.64, "life": 0.65, "hdr": 1.0, "tone": "smoke", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "grow": 0.35}]` |
| ash | `[{"layer": "pack", "fx": "bb_basic_fire_01", "size": 0.55, "life": 0.14, "colors": {"primary_color": "body", "secondary_color": "mid", "tertiary_color": "body"}, "params": {"emission": 1.0, "flame_density": 0.1, "edge_hardness": 1.0, "proximity_fade": false}, "hide": ["Core", "Glow"], "world": true}, {"layer": "flip", "tex": "bb_fire", "size": 0.38, "life": 0.16, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.85, "world": true, "n": 3, "scatter": 0.6, "roll": false}, {"layer": "flip", "tex": "flames", "size": 0.4, "life": 0.18, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "n": 2, "scatter": 0.55, "roll": false, "delay": 0.05}, {"layer": "mesh", "mesh": "stones", "motion": "collapse", "n": 10, "size": 0.075, "life": 0.8, "rock_dark": "body", "spread": 0.65, "height": 0.6, "tone": "smoke", "world": true}, {"layer": "flip", "tex": "smoke", "size": 0.4, "life": 0.9, "hdr": 1.0, "tone": "smoke", "blend": "mix", "ink": 0.0, "erosion": 0.75, "world": true, "delay": 0.22, "lift": 0.85, "n": 2, "scatter": 1.0, "delay_step": 0.18, "alpha": 0.5, "grow": 0.45, "rise": 0.55}, {"layer": "flip", "tex": "dust_dir", "size": 0.42, "life": 0.7, "hdr": 1.0, "tone": "smoke", "blend": "mix", "ink": 0.0, "erosion": 0.6, "world": true, "n": 3, "scatter": 1.1, "delay_step": 0.1, "delay": 0.28, "lift": 0.35, "alpha": 0.55, "rise": 0.3}, {"layer": "flip", "tex": "dust", "size": 0.5, "life": 0.8, "hdr": 1.0, "tone": "smoke", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "ground": true, "delay": 0.34, "alpha": 0.5, "grow": 0.35}]` |
| shatter | `[{"layer": "pack", "fx": "bb_status_shatter", "size": 0.9, "life": 0.28, "colors": {"primary_color": "body", "secondary_color": "mid", "tertiary_color": "body"}, "params": {"edge_hardness": 1.0, "emission": 1.0}, "hide": ["Glow"], "world": true}, {"layer": "flip", "tex": "bb_shatter", "size": 0.65, "life": 0.22, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true}, {"layer": "mesh", "mesh": "stones", "motion": "scatter", "n": 10, "size": 0.13, "life": 0.95, "rock_dark": "body", "spread": 0.85, "height": 0.5, "world": true}, {"layer": "flip", "tex": "shrapnel", "size": 0.4, "life": 0.55, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "n": 4, "scatter": 1.0, "delay": 0.1}]` |
| melt | `[{"layer": "pack", "fx": "bb_ball_evil_01", "size": 0.6, "life": 0.14, "colors": {"primary_color": "body", "secondary_color": "mid", "tertiary_color": "body"}, "params": {"edge_hardness": 1.0, "emission": 1.0}, "hide": ["Glow"], "world": true}, {"layer": "flip", "tex": "splash_up", "size": 0.5, "life": 0.2, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "grow": -0.7}, {"layer": "flip", "tex": "drops", "size": 0.28, "life": 0.4, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "n": 4, "scatter": 1.0, "delay": 0.06}, {"layer": "flip", "tex": "splash_ring", "size": 0.7, "life": 0.95, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "ground": true, "delay": 0.12, "grow": 0.6}, {"layer": "flip", "tex": "splash", "size": 0.45, "life": 0.8, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "ground": true, "delay": 0.2, "grow": 0.5}]` |
| spark | `[{"layer": "pack", "fx": "bb_zap_lightning_01", "size": 0.9, "life": 0.2, "colors": {"primary_color": "body", "secondary_color": "mid", "tertiary_color": "body"}, "params": {"edge_hardness": 1.0, "emission": 1.0}, "hide": ["Glow"], "world": true}, {"layer": "flip", "tex": "elec_impact", "size": 0.65, "life": 0.2, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true}, {"layer": "flip", "tex": "elec_bolt", "size": 0.38, "life": 0.5, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "n": 3, "scatter": 1.0, "delay_step": 0.06}]` |
| blood | `[{"layer": "pack", "fx": "bb_blank_claw", "size": 0.85, "life": 0.18, "colors": {"primary_color": "body", "secondary_color": "mid", "tertiary_color": "body"}, "params": {"edge_hardness": 1.0, "emission": 1.0}, "hide": ["Glow"], "world": true}, {"layer": "flip", "tex": "bb_claw", "size": 0.65, "life": 0.18, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true}, {"layer": "flip", "tex": "drops", "size": 0.45, "life": 0.5, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "n": 4, "scatter": 1.0}, {"layer": "flip", "tex": "splash_ring", "size": 0.7, "life": 0.9, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "ground": true, "delay": 0.1}]` |
| crystal | `[{"layer": "pack", "fx": "bb_status_shatter", "size": 0.85, "life": 0.23, "colors": {"primary_color": "body", "secondary_color": "mid", "tertiary_color": "body"}, "params": {"edge_hardness": 1.0, "emission": 1.0}, "hide": ["Glow"], "world": true}, {"layer": "mesh", "mesh": "stones", "motion": "scatter", "n": 7, "size": 0.13, "life": 0.8, "rock_dark": "body", "spread": 0.85, "height": 0.45, "world": true}, {"layer": "flip", "tex": "spark_impact", "size": 0.35, "life": 0.5, "hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "n": 3, "scatter": 1.0}]` |
| boss | `[{"layer": "pack", "fx": "bb_big_impact_01", "size": 1.2, "life": 0.26, "colors": {"primary_color": "body", "secondary_color": "mid", "tertiary_color": "body"}, "params": {"edge_hardness": 1.0, "emission": 1.0}, "hide": ["Glow", "ImpactSphere"], "world": true}, {"layer": "mesh", "mesh": "stones", "motion": "collapse", "n": 12, "size": 0.16, "life": 1.0, "rock_dark": "body", "spread": 1.0, "height": 1.0, "world": true}, {"layer": "flip", "tex": "dust", "size": 0.8, "life": 0.9, "hdr": 1.0, "tone": "smoke", "blend": "mix", "ink": 0.0, "erosion": 0.65, "world": true, "n": 3, "scatter": 0.8, "delay": 0.1}]` |

Renk: durum element/carried bağlamının body/mid tonları; kül/duman `tone=smoke` ile aynı paletin smoke/dark tonlarına dönüşür. ash .20 s yanmadan sonra collapse + .22 s gecikmeli İNCE duman (n=2, alpha .5, ayrık saatler) + .28 s yönlü kül + .34 s zemin artığı — koyu kart yığını değil (REVIEW_8-3); shatter ayrılan parçalara, melt yere yayılan halkaya dönüşür.

## Saat ve teslim kapıları

Native AnimationPlayer manual advance(dt), GPUParticles speed_scale ve kopyalanmış shader pack_time aynı kit/simülasyon saatindedir. 1×/3×/pause/resume/havuz reuse `tests/test_vfx_round8.gd` ile sınanır; GPU parçacık zaman çizgisi için host çekimi hâlâ gereklidir.
Gerçek motor argüman sınırı `tests/python/test_vfx_cli_selection.py` ile legacy --only ve --group için doğrulanır. Eski kirli indeksler yeni GPU kanıtı sayılmaz.
