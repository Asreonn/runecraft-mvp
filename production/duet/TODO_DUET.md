# Duet — yeniden çizilecekler (kullanıcı oyun testi, 13 Ara 2026)

Duet'in bir sonraki `duet-*` gönderiminde yapılacak görsel işler. Claude yalnız bağlar; tasarım kararları
`docs/UI_RULES.md` ve `docs/prompts/DUET_UI_POLISH_PROMPT.md` kurallarına uyar. Her teslim 1× ve 2× PNG, manifest
girdisi, boyut ve özetle gelir.

Önceki entegrasyon turlarında Duet gönderimlerinde bulunamayan 25 istek (fiyat glifleri, 48 px rün render'ları,
derece şeritleri, yapı render'ları, ikonlar…) ayrıca açık: [`DUET_REQUESTS.md`](DUET_REQUESTS.md).

## Paneller

- [x] **"Bir kamp düştü" eser seçim paneli** baştan tasarlanacak. Kartların altındaki boncuk/nokta sırası (◆◆◆◆)
  kötü duruyor; yerine yeni bir derece/nadirlik işareti ya da hiç işaret yok. Kaynak: `ui/relic_reward.gd`,
  `ui/structure_decision.gd` `_relic_card`.
- [~] **Yükleme ekranı** yeniden tasarlanacak (arka plan, başlık, ilerleme göstergesi). Ekran önceden render
  edilmiş bir video döngüsü olarak oynatılacak; Duet sahneyi/görseli verir, Claude videoyu çekip donmayı çözer.
- [x] **Kale mektubu ikonları:** her mektup kaynağı için ayrı ikon (nereden geldiğine göre). Renk dili mektubun
  riskli mi sıradan mı olduğunu göstersin. Liste satırı boyutunda (HUD sol üst, `Kale mektubu` satırı).
- [x] **Üst bar: sonraki dalga düşmanları.** Her düşman türü için küçük ikon (mevcut 164 portreden küçültülmüş
  olabilir) ve sağ alt köşede sayı rozeti ("5" gibi) için rozet plakası.
- [x] **37 yeni rün eseri ikonu** (Duet 14 Ara: `icon.artifact.v3_<id>`, veride `f2d:artifact.v3_<id>`) (`artifact.<id küçük harf>`, mevcut eser ikonlarıyla aynı boyut ve dil). Şimdilik aynı rünün
  mevcut ikonunu kullanıyorlar (`data/artifacts_v3.json` `new`): `V3_GLACIER_EDGE`, `V3_TIDE_CALLER`, `V3_DEEP_CURRENT`, `V3_SPRING_RAIN`, `V3_GRANITE_FIST`, `V3_QUARRY`, `V3_SLINGSTONE`, `V3_SHATTERED_ARMOR`, `V3_SUNSTONE`, `V3_LONG_RAY`, `V3_GLARE`, `V3_DAWN_PRAYER`, `V3_OPEN_VEIN`, `V3_BLOOD_PACT`, `V3_HEAVY_STAR`, `V3_CRATER`, `V3_FAR_SKY`, `V3_EMBER_FALL`, `V3_MAGMA_HEART`, `V3_WIDE_CALDERA`, `V3_RESTLESS_PEAK`, `V3_SCORCH`, `V3_BEDROCK`, `V3_QUAKE_LINE`, `V3_TIRELESS`, `V3_STINGER`, `V3_SWARM_SKY`, `V3_BUSY_HIVE`, `V3_CRYSTAL_LENS`, `V3_DEEP_MARK`, `V3_LONG_HARVEST`, `V3_MANA_SPRING`, `V3_WIDE_SIGHT`, `V3_GALE`, `V3_HIGH_WIND`, `V3_EYE_OF_STORM`, `V3_TAILWIND`.
- [x] **İnanç ağacı baştan çizilecek.** Projede Duet'in yeni ağaç tasarımı bulunmuyor (oyunda eski
  `ui/faith_tree_view.gd` görünümü); düğümler, kenarlar, rütbe işaretleri ve arka plan yeniden tasarlanacak.
- [x] **İnanç ağacına "Koşuyu bitir" düğmesi** görseli.

- [ ] **Zanaat masasının runik diski (istek 24'ün kendisi):** kullanıcı 13 Aralık: "runik çerçeve görünmüyor". Eski
  `craft_circle.png` (600 px, kenarında rün harfleri, ortada altıgen yıldız) geri kondu ve çark yarıçapına küçültülüyor.
  Aynı runik dili koruyan, çarkın gerçek çizim boyutunda (yarıçap ≈ 128 px) fabrika parçası gerekiyor; `hudv3.altar`
  sade halka, rün harfi yok.

## Dünya

- [x] **Bütün yollar** yeniden tasarlanacak (yalnız karlı biyom değil; yol kenarlarında parlak sarı/mavi çizgiler
  görünüyor, Claude ışık hatasını ayrıca inceliyor). Nehir, lav ve buz yolları akış efektine uygun olmalı (Claude
  gölgelendiriciyle akıtıyor).
- [x] **Düşman kampı zemini:** kamp yapılarının tek tek altlıkları kalkacak. Kampın tamamının altına, bütün kamp
  bölgesini belli eden ayrı bir zemin karosu seti (kenar, köşe, iç).
- [x] **Düşman yolu göstergesi** ve **hangi kamptan çıkacağı ikonları** Duet tarafından henüz yeniden
  tasarlanmadı: yol işaretleri ve kamp çıkış ikonları gösterge varlığı olarak teslim edilecek.

## Metinler (kullanıcı 13 Aralık: "oyundaki tüm açıklamalar Duet'in tek dosyada düzenleyebileceği şekilde elden geçsin")

- [x] **Metin kitabı:** `production/text/RUNECRAFT_TEXTS.json` — oyundaki 3.791 metnin hepsi tek dosyada (rünler ve yetenekler,
  mekanikler ve durumlar, inanç ağacı, eserler, düşmanlar, kuleler, tüccarlar, yapılar, kale mektupları, mühürler, tanıtımlar,
  arayüz). Kurallar `production/text/README.md`: yalnız `tr` / `en` değişir; `keep` listesindeki `{yer tutucu}` ve
  `[bbcode]` aynen kalır; `max` karakteri aşılmaz; kimlik eklenmez, silinmez. Amaç: anlaşılır, kısa, oyun terimleri her
  yerde aynı, TR ve EN birebir aynı anlam; taşan açıklamaları kısalt (oyun testinde tanıtım kartları ve ipuçları taştı).
  Kontrol: `python3 tools/text_book.py check`. Teslim: düzenlenmiş dosya bir `duet-*` dalında; Claude `import` ile oyuna alır.

## Notlar

- Kaledeki kafatası ikonu ile eski ikon üst üste biniyor; Claude eski ikonu kaldırır, gerekirse tek yeni ikon
  istenir.

## Durum ve kalanlar (Claude, 14 Aralık 2026)

Teslim edilip oyuna bağlananlar [x]. Kullanıcı 14 Aralık: "Duet'e verilecek, cilalanmamış bir şey kaldı mı?"

**Açık kalan Duet işleri:**
- [x] **Zanaat masası runik diski** (istek 24, Duet 14 Ara: `hudv3.runic_disc` 256/250/220 ve beyaz `glyphs` ışık katmanı): gerçek çizim boyutunda (yarıçap ≈128 px) fabrika parçası. Şimdi eski 600 px
  `craft_circle` küçültülerek çiziliyor (1:1 kuralına aykırı): `ui/craft_table.gd`, `ui/graft_ring.gd`, `ui/rune_inspector_graph.gd`.
- [x] **37 yeni rün eseri ikonu** (yukarıdaki liste; hâlâ aynı rünün eski ikonunu kullanıyorlar). Duet 14 Ara: `icon.artifact.v3_<id>`; bu 37 kimlik `data/artifacts_v3.json`'da yok, yalnız yerelleştirme metinlerinde var.
- [x] **Yükleme ekranı videosu** (Duet 14 Ara: `assets/ui/loading/loading_loop.ogv`, 7 sn, 30 fps, kesintisiz; betik `production/duet/loading/loop_render.py`): `production/duet/loading/loading_diorama.blend` var; 1920×1080 döngü (6–8 sn, kesintisiz
  dönüş) render ayarları ve kamera hareketi Duet'ten, Claude `.ogv`'ye çevirip bağlar.
- [x] **Sonraki dalga sayı rozeti** (Duet 14 Ara: `hudv3.count_badge` `default_tall`/`elite_tall`/`boss_tall`, 22×18): yerli plaka 22×16; 11 px rakam plakaya sıkı oturuyor. Rakam için 1–2 px daha yüksek
  bir plaka (22×18) daha rahat okunur.

**Claude 14 Ara, bağlama:** runik disk (zanaat masası, rün inceleyici, aşı halkası, ritüel ışığı `glyphs_250`), 37 eser ikonu
(`data/artifacts_v3.json`), yükleme döngüsü (`ui/v3_transition.gd`, uzun karede video bir kare duraklar: Theora'nın kaçırılan
kareleri çözerek yetişmesi yüklemeyi 5 → 16 sn yapıyordu) ve eski parçaların fabrika karşılıkları (`ui/skin.gd`
`LEGACY_PART` / `LEGACY_BOX`) oyunda. Sayı plakasının 22×18 hâli bağlanmadı: kullanıcı üst bar rozetlerini büyük buldu, yerli
22×16 kalıyor. Meta menü panelleri zaten `hudv3.band` çiziyor (eski kutudan yalnız iç boşluk okunuyor).

**Hâlâ eski (Penpot dönemi) görsel kullanan yerler** — `ui/skin.gd` `UISkin.*` çağrıları; her biri fabrika parçasıyla değişmeli:
- [x] Duet 14 Ara: karşılığı olmayanlar çizildi (`hudv3.tree_ring`, `hudv3.groove`, `hudv3.tree_node`, `hudv3.value_badge`,
  `hudv3.fx_glow`, `hudv3.fx_spark`, `hudv3.die`). Her eski anahtarın hangi fabrika parçasıyla değişeceği `docs/reports/DUET_HANDOFF_TODO_2026-12-14.md`
  5. bölümde (yuvalar, çipler, boncuklar, yapı ve düşman resimleri için parça zaten vardı). Bağlama Claude'da.
- Meta menü ve koşu sonu panelleri: `hud8_meta_panel`, `hud8_resources`, `badge8` (`ui/meta_menu.gd`, `ui/run_end.gd`).
- Rün ağacı (koşu içi yükseltme ağacı): `node_*`, `tree_ring`, `groove_lit`, `badge_dark`, `vfx_spark`, `rune/slot__inventory__empty`
  (`ui/rune_tree.gd`).
- Boş/kilitli yuvalar: `rune/slot__armory__empty`, `rune/slot__locked`, `icon_lock` (`ui/slot.gd`, `ui/rune_icon.gd`,
  `ui/craft_graph_draw.gd`) — kule yuvası artık sekizgen; cephanelik boş/kilitli hâli de aynı sekizgen dile gelmeli.
- Yapı kararı ekranı: `structure_*` yapı resimleri, `rune/pack__die__idle` (zar), `rune/meta__emblem`,
  `rune/resource__icon__relic` (`ui/structure_decision.gd`, `ui/meta_trees_view.gd`).
- Kamp incelemesi: `enemy_*` portreleri ve `icon_enemy` (`ui/camp_inspector.gd`).
- Aşı halkası yetenek ikonları `icon_ab_*` (`ui/graft_ring.gd`), kule kartı sınıf ikonları `icon_cl_*` (`ui/hud_tower_card.gd`),
  kule detayı `icon_tower` (`ui/tower_details.gd`), HUD küçük ikonları `icon_*` (`ui/hud_widgets.gd`), tüccar mana ikonu
  `rune/resource__icon__mana` (`ui/merchant_panel.gd`).
- HUD rün çipi `chip_rune` (`ui/hud.gd`) ve HUD/cephe parıltıları `vfx_glow`, `vfx8_spark` (`ui/hud.gd`,
  `scripts/world/front_markers.gd`).

## Yeni: oyun testi 14 Aralık (kullanıcı)

Kullanıcı: "Duet tile'ları baştan tasarlasın, daha cozy dursunlar"; "bu pembelikler kötü duruyor".

- [ ] **Bütün zemin karoları baştan, daha sıcak ve "cozy".** Beş biyomun düz zemini, `_b` çeşidi ve yükselti
  karoları (`tiles/duet/<biyom>/<biyom>_grass*.glb`, `<biyom>_plateau*.glb`; eşleme `data/duet_models.json`).
  Şimdiki hâl soğuk ve gürültülü okunuyor. Hedef: yumuşak, birbirine yakın tonlar; seyrek ve büyük lekeler (her
  karede onlarca küçük kare yerine). Oyun kamerasından (45°, yakınlaştırma 8 ve 24) bakıldığında sakin bir zemin
  olsun, kuleler, düşmanlar ve yol öne çıksın. 4 voksellik zemin kalınlığı ve 50×50 voksel/karo kuralı aynı kalır.
- [ ] **Çayır zeminindeki gri taş kareleri** (`meadow_grass`, `meadow_grass_b`): çimenin üstünde dağınık gri kareler
  beton yaması gibi duruyor. Kaldır ya da çok seyrek, yumuşak, çimenle kaynaşan toprak/çakıl lekesine çevir.
- [ ] **Yükselti bloğunun gri yan yüzleri** (`meadow_plateau`): çimenli yükselti, düz gri bir plaka gibi okunuyor
  (kullanıcı "bu plaka ne" diye sordu). Yan yüzler toprak + kök + birkaç taş olsun, üst kenarda çimen saçağı; yerden
  yükselen bir tepe olduğu anlaşılsın. Diğer biyomların yükseltileri de aynı mantıkla.
- [ ] **Pembe / mor benekler:** çayır zeminindeki mor-pembe benekler ve çöldeki pembe kaktüs çiçekleri
  (`canyon_cactus_*`) kötü duruyor. Çiçek gerekiyorsa biyomun kendi sıcak paletinden (sarı, beyaz, turuncu); pembe
  ve mor yok. Kaynak zemin dokusunun içindeyse karoyla, süs modeliyse (`deco_flower_*`) modelle düzelt.
- Not (Claude yaptı): yol üstündeki düşman yolu okları (`world.path_arrow`) senin çizimin, ama onları pembe yapan kod
  tonlamasıydı (`#F06A5A`); koyu kırmızıya çevrildi, senden iş gerekmiyor.
