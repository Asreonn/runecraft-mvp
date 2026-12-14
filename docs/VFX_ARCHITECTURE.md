> VFX 4 ile görsel uygulama değişti. Oyun sözleşmesi geçerlidir. Güncel geometri, malzeme ve olay akışı için [VFX 4 tasarımına](design/vfx/VFX_V4.md) bakın. Aşağıdaki önceki görsel bileşen açıklamaları arşivdir.

# VFX mimarisi (VFX overhaul, 2026-11-08)
> **SUPERSEDED head:** Dated 8 Nov work-copy status below. Current VFX rebuilt 22 Nov–3 Dec (user-pack rebuild + Gatekeeper v3; DECISIONS). This file is the layer record; do not implement from its status line.

Durum: **uygulandı (çalışma kopyası `work/vfx_overhaul`), Claude incelemesi ve kullanıcı görsel onayı bekliyor.**
Her şey yalnız görüntüdür: savaş, zamanlama, hedef, hasar, denge ve kayıt değişmez (kanıt: `tests/test_vfx_system.gd`
`vfx_system/mechanics` — kozmetik kapalı / low / ultra ile aynı savaş izi; `tools/vfx_bench.gd` — dört ön ayarda aynı W25 izi).

## Katmanlar

```
combat.gd / tower.gd / minis.gd / golem_defense.gd / game.gd     (oyun mantığı — değişmedi)
        │  aynı genel API: projectile, beam, link, area, burst, tick, freeze, stun, mark, push, shard,
        │  meteor, mini_meteor, summon, unsummon, punch, eruption, lava_blob, focus, field_start/end,
        │  damage_number, death, puff, summon_health …
        ▼
scripts/vfx.gd  (cephe)      mover'lar + geri çağrılar (oyun sözleşmesi), şeritler (ImmediateMesh),
        │                    kompozisyon vurguları, ölüm nedeni seçimi, kalite senkronu
        ├── scripts/vfx/vfx_kit.gd      paylaşılan makine: 4 GPU toplu çizim (batch), malzeme önbellekleri,
        │                               havuzlanan mesh efektleri, katman yorumlayıcı, kalite/LOD/bütçe, boyut sınırları
        ├── scripts/vfx/vfx_batch.gd    MultiMesh halka tamponu: durumsuz GPU parçacıkları / zemin desenleri
        ├── scripts/vfx/vfx_monitor.gd  salt-okur gözlemci: durum auraları, kalkan, büyücü aurası, destek darbesi,
        │                               doğuş, kale vuruşu, kule şarjı, nova halkası, tuzak, alan ortamı
        └── scripts/vfx/vfx_styles.gd   data/vfx_styles_v1.json yükleyici (palet, katman tarifleri, kalite)
data/vfx_styles_v1.json      element başına görsel dil (palet + projectile/impact/area/status/onset/… tarifleri)
data/vfx_coverage_v1.json    mekanik → VFX yolu haritası (kapsam testi + docs/VFX_COVERAGE_MATRIX.md)
shaders/vfx/*                parçacık, zemin, şerit, enerji, parıltı, aura shader'ları (+ _mix varyantları)
assets/vfx/                  vfx_noise.png (Python), meshes/*.glb (Blender CLI)
```

Oyun mantığına **tek bir yeni çağrı eklenmedi**. `combat.gd` dokunulmadı; durumlar, kalkanlar, aura, destek
darbesi, doğuş ve kale vuruşu `vfx_monitor` tarafından oyun durumundan okunur (yazma yok, oyun RNG'si yok).

## Oyun sözleşmesi (değişmeyen)

- Mermi / lav topu / parça / meteor uçuşu `movers` kaydıdır; `dur` ve `cb` aynen korunur, geri çağrı yetkili
  zamanda **bir kez** çalışır (`test_visual_v1` bütçe baskısı, `test_vfx_sizes`, `test_vfx_system/events`).
- Kozmetik kabul sınırları (havuz, halka tamponu, kare bütçesi) hiçbir geri çağrıyı düşürmez/geciktirmez.
- `flash()` içindeki eski global `randf()` çağrısı korunur (eski tekrar araçları için); yeni sistem yalnız kendi
  `RandomNumberGenerator`'larını kullanır.
- Görsel kapalıyken (`vfx.set_quality("off")` / başsız sürücü) bütün mover ve geri çağrılar çalışmaya devam eder.

## Bileşen kütüphanesi (brief'teki adlarla eşleşme)

| Brief bileşeni | Uygulama |
|---|---|
| VFXProjectile | `vfx.projectile` + `_make_head` (element çekirdeği: enerji küresi / kristal / kaya, hale, G3+ yörünge parıltıları) |
| VFXTrail | `_strip` şeritleri: renkli `mix` gövde + `add` sıcak çekirdek, element modu (alev, buz, elektrik, zehir, su, arcane, kan, toz, ışık) + `_wake` parçacık izi |
| VFXImpact / VFXBurst | katman tarifi `impact` (gövde flaşı + sıcak çekirdek + yönlü parçacık + duman/desen) |
| VFXExplosion / VFXShockwave | Anlık disk: `area` tarifi, tam yarıçaplı sabit `area_edge` + dairesel kesimli paket yüzeyi + yükselen siluetler. İlerleyen halka: `vfx_waves` salt-okur gözlemcisi, gerçek hasar bandında zemin teması + paket dokulu yükselen omuz. |
| VFXBeam | `beam` (rampa genişliği odak sınıfında kilit süresine bağlı) |
| VFXChain | `link` şimşek: çok iplik + çatallar, temas flaşı; durum sekmesi/bulaşma için organik yay |
| VFXAura / VFXStatus | `vfx_monitor._statuses` (öncelik + kalite sınırı), kalkan baloncuğu, büyücü aurası, buz kabuğu |
| VFXGroundArea | zemin batch desenleri (`frost`, `splash`, `ripples`, `cracks`, `runes`, `hexagram`, `telegraph` …) + `field_blob` |
| VFXSummon / VFXSpawn | `events.summon` (rün çemberi + toz), `events.spawn` / `boss_spawn` |
| VFXDeath / VFXDissolve | `deaths.*` nedene göre (kül, parçalanma, erime, kıvılcım, kan, kristal, şampiyon) |
| VFXCast | kule şarjı (atış öncesi 0,22 sn içe akan parıltılar), namlu flaşı, nova döküm halkası |

## Veri odaklı katman yorumlayıcı

Her efekt bir katman listesidir (`kit.play(layers, at, element, opts)`). Katman türleri:
`flash` (tek billboard), `burst` (N parçacık), `soft` (duman/toz/balçık/sis), `decal` / `soft_decal` (yatay zemin
deseni), `mesh` (`dome`, `band`, `swirl`, `spikes`, `rocks`), `arcs` (alan şimşekleri),
`pack` (havuzlanan Binbun sahnesi), `flip` (Vefects/TinyLantern flipbook kartı),
`flow` (gözlenen gerçek rota örnekleri boyunca hareket eden paket kartları). Parametreler: `shape`,
`size`, `life`, `n`, `speed`, `up`, `gravity`, `drag`, `wobble`, `spread`, `end`, `color` (palet anahtarı veya
`#RRGGBB`), `hdr`, `alpha`, `blend: "mix"` (parlak zeminde okunur renkli gövde), `world` / `radius`.

Üç birim sistemi: `target` (vurulan gövdenin çizili yarıçapı b; zarf sınırı), `area` (gerçek alan yarıçapı R =
r × 2 dünya birimi; halka tam R'de biter), `world` (mutlak dünya birimi: çağrılar, kale, meteor).

## Performans mimarisi

Tur 1 alan kompozisyonları (`tools/vfx_packs/area_recipes.py`): `flip` katmanında
`placement: disk|rim` gerçek R ile dağıtır; `reach` yerleşim yarıçapı, `drift` toplam
yatay hareket/R, `delay_step` kopyalar arası saniyedir. `area_layout` kartın köşe
zarfını (√2 × yarı boyut) ve toplam hareketi yerleşimden çıkarır. Merkez motifleri
de köşe zarfıyla R'ye sınırlanır. `tone: duo` yalnız paletin body/mid tonlarını
kullanır; `erosion` simülasyon `progress`'iyle maskeyi aşındırır (varsayılan 0 diğer
grupları korur). `area_edge` mevcut zemin batch'inde çizilir; yeni tam ekran geçiş
veya yeni çizim batch'i yoktur. Kalite/LOD dağıtılmış kart sayısını azaltır; yükte
iç katmanlar atılsa bile sınır korunur. Yakın alan birleştirmesi aynı R ve en çok
0,04 birim merkez farkıyla sınırlıdır. Bunlar görsel politikadır, hedefleme değildir.

Tur 3 `area_surface` katmanı kare kartlardan bağımsızdır: gerçek çapta bir
PlaneMesh, fragment shader'da daireye kesilir; kullanıcı paketi flipbook'u tüm
yüzeye yayılır. Alçak opaklıklı taban ve geniş iki tonlu akışlar araziyi
saklamadan anlık etki diskini anlatır. Zaman `kit.step` ile ilerleyen örnek
`progress` uniform'udur; global TIME kullanılmaz. Malzemeler element/doku/akış
başına önbelleğe alınır; düğümler mevcut plane havuzuna döner. Aynı darbe
birleşmesi ve sekiz ayrıntılı alan kabul sınırı bu katmanı da kapsar. Yükte
zemin batch sınırı kalır. Bunlar uygulama adayıdır; GPU kabulü bekler.

Halkalar `vfx_monitor.waves` üzerinden ayrı havuzlanır: anlık disk tarifi
çağrılmaz. Gözlemci `active_waves` sözlük kimliğini izler; `cur_r × 2`,
`front_width × 2` ve `center_exclude × 2` dünya birimine çevrilir. Cephe hasar
merkezinin iki yanında yarım kalınlıktadır. Tur 3'te küçük kartların yerine
UV.x açı / UV.y hasar bandı boyunca konum olan ortak annular mesh gelir.
Paket siluetleri yükselen omuza sarılır; zemin teması aynı bandı gösterir.
Shader'ın yatay köşeleri gerçek iç/dış yarıçaptadır; yükselme yalnız Y'dedir.
Yer değiştiren geometri için culling kutusu her gerçek dalga adımında güncellenir.
Bağımsız görsel ömür yoktur: gecikmede kayıt yok, duraklamada konum aynı, gerçek
dalga silinince düğümler havuza döner. `kit.clear_all()` gözlemciyi de temizler.
Üst sınır 24 cephe ve cephe başına 2 havuz düğümüdür (temas + omuz).
Ortak omuz mesh'i 768 üçgen; kalite/LOD gerçek hasar sınırını değiştirmez. Sahne kataloğu gerçek
derleyiciden Frost Ring / Heat Wave / Aftershock parametrelerini alır ve gerçek
geometri işleyicisini boş yükle sürer; ayrı `1_wavefronts.jpg` üç yaşı karşılaştırır.

GPU çekimini güncel TASK.md gereği Claude hostta alır:
`bash tools/vfx_stage.sh claude_r3 area`. Araç ortak Godot kilidini kendi alır;
çıktı `tests/artifacts/vfx_stage/claude_r3/`, tüm XDG dizinleri proje içindedir.
Alan temas sayfaları tüm görüntüyü içerir; merkez kırpması sınırı saklamaz.
İşçi kum havuzunda gamescope yeniden denenmez. Başsız test GPU kabulü değildir.

- **Durumsuz GPU parçacıkları**: her parçacık doğduğunda bir kez yazılır (konum, hız, ivme, sürtünme, ömür,
  boyut, şekil, renk); hareket/renk/boyut vertex/fragment shader'da `vfx_time`'dan hesaplanır. CPU canlı
  parçacığa bir daha dokunmaz → kare maliyeti canlı parçacık sayısından bağımsız. Dört batch = dört çizim çağrısı.
- Halka tamponu dolunca en eski parçacığın üzerine yazılır (kontrollü bozulma, asla takılma).
- Havuzlanan mesh düğümleri (`kit.take/release`), malzeme önbellekleri (element × mod), örnek uniform'ları
  (`instance uniform fade/progress`) → kopya malzeme yok.
- Kare bütçesi (`budget.particles_per_frame`), kalite çarpanı, yakınlaştırma LOD'u (`far_zoom`), ekran dışı
  ayıklama (durum auraları kamera frustumu dışında yayılmaz), sis altındaki düşmanlar için efekt yok.
- Durum tekilleştirme: düşman başına tek gözlem, en fazla 1/2/3 durum türü (kalite), başlangıç vurgusu bir kez.
- Kompozisyon birleştirme: aynı düşman + element hasar vurguları 0,09 sn içinde tek vurgu.

## Kalite ön ayarları

`scripts/graphics.gd` ön ayarı (`settings.graphics`) VFX kalitesini de belirler (yeni ayar/locale yok):
`low/medium/high/ultra` → parçacık çarpanı 0,45/0,70/1,00/1,35; durum periyodu 0,30/0,18/0,12/0,09 sn; durum türü
1/2/2/3; iz yoğunluğu; batch kapasitesi 1536/2560/4096/6144. Mekanik davranış kaliteye bağlı değildir.

## Boyut disiplini (AN10 kuralının yeniden tabanlanması — **öneri, onay bekliyor**)

AN10'un "tek hedef kozmetiği ≤ gövde yarıçapı + 0,03" ölçümü ×1,0 gövdeye göreydi; Visual v1 düşmanları ×1,6
çizdi. Yeni ölçüm çizili gövdeyle yapılır ve iki sınır vardır (`scripts/vfx/vfx_kit.gd`):
- **Durum görselleri** (aura, kabuk, kalkan, nişangâh): çizili gövde + 0,03 (sıkı kural korunur).
- **Vuruş geri bildirimi**: çizili gövde × `budget.target_extent_scale` (1,75) + 0,03. Bu değer brief'in "okunur,
  tatmin edici vuruş" isteği için seçildi; 1,0 yapılırsa eski sıkı sınır tamamen geri gelir (tek veri değeri).
- Çağrı/meteor/alan hücresi kozmetiği: yarım karo (1,0 dünya birimi). Gerçek alanlar: tam yarıçap, aşma yok.
`tools/vfx_size_probe.gd` bunları parçacık yörünge zarfı (sürtünme + yerçekimi + salınım + uç boyut) ve gerçek
şerit köşe noktalarıyla ölçer; `tests/test_vfx_sizes.gd` 146 kontrol.

## Genişletme

Yeni bir rün/element: `data/vfx_styles_v1.json`'a element bloğu (palet + tarifler) ve
`data/vfx_coverage_v1.json`'a yetenek satırları. Yeni bir durum: `statuses` satırı (öncelik + element). Kod
değişikliği gerekmez; kapsam testi eksik satırı yakalar.


## V4 element akışı (22 Kasım 2026, Tur 1)

`ctx.element` yalnız sunum verisidir; hasar, direnç, durum ve denge hesabı derlenmiş
operatör parametrelerini okumayı sürdürür. Derleyici op şeması, ortak mekanik spec ve
Python kuralları değişmez. Çocuk bağlamlar elementi korur. Yeni kök açan DoT, kanama,
bulaşma/yankı, trailing/alan tick ve giriş/çıkış, ölüm/hasat, cadence/intercept, artifact
tekrarı ve çağrı doğum/ilk temas yolları kayıttaki elementi yeniden taşır.

Mode A konağın rengini kullanır; Mode B doğal donör saldırısı ve MeteorFall alt bağlamı
donör rengini açıkça yazar. Mini/yardımcı/kovan çocuğu/meteor çağrısı elementi doğumda
kaydeder. Mode C aynı rün ailesinde kalır: kule rün modeli ve mermi yoğunluğu
`effective_root.grade` kullanır. Yayılımda gerçek Damage parametresi, açık status elementi,
sonra bağlam elementi önceliklidir; eski status-adı paleti yalnız bilgisiz eski çağrılar
için geri dönüştür. `mana_mark` element kaydeder, `imprint` görünür durum olarak izlenir.

`families.link_impact`, kullanıcının mevcut `hit_star` flipbook kartını küçük ve hedef
gövde sınırında çalar. Güncel kullanıcı-paketi kararı korunur; eski prosedürel impact
kartı yeniden açılmaz. `tools/vfx_packs/author_from_packs.py` yeniden üretimde bu aileyi
ve imprint satırını korur. Yeni Penpot sanatı gerekmez.

Başsız kanıt: `tests/test_vfx_element_flow.gd`; 13 donör rün × A/B/C, tüm element
paletleri, hasarsız taşıyıcılar, alanın tüm tick dalları ve membership, durum yayılımı,
mini doğumu/ilk teması, meteor alt bağlamı ve kozmetik açık/kapalı savaş izi. VFX
`last_*` kayıtları ve kitin element sayaçları gerçek çağrı rengini denetler. GPU görsel
onayı ortak orkestrasyon kuralı gereği Claude'a kalır.


### Tur 4 — aday kompozisyon ve kanıt saati

`tools/vfx_packs/action_recipes.py` temas/durum/ölüm/eylem tariflerinin tek
kaynağıdır. `author_from_packs.py` yalnız bu modülü ve `area_recipes.py`'yi
birleştirir; tarihsel düzeltme zinciri çalıştırmaz. Yeni `stones` mesh katmanı
kit havuzundaki taşları yerleştirir, içe çökertir, saçar veya sokete taşır;
kayıt ve oynanış nesnesi üretmez. İki ton `Styles.duo()` ile mevcut paletten
seçilir. `vfx_sculpt.gd` + `vfx_area_sculpt.gdshader` gerçek disk içindeki
paket siluetlerine elemente özgü dik geometri ekler; yük sınırı mevcut alan
kabulüyle ortaktır. Alan ve dalga yarıçapları salt okunur.

`tests/visual/vfx_showcase.gd` yakını/oyun görünüşünü ayrı örnekler olarak
oynatır. Motor `--fixed-fps 60` olmadan çekim reddedilir; tek karede bütün
ömür ilerletilmez. Alanlar gerçek combat.fields kaydı ve update_fields bitişi
kullanır; clear-fields kendi fixture'ını kurar. Ateşin mekanik kül artığı da
geç karede görülebilir, son çekim külün ömründen sonradır. İndeks tabanlı
`make_sheets.py` bütün kareleri 12'lik sayfalara sığdırır ve manifest yazar;
resim ortasını kırpmaz. Tur 4 GPU kalite/onay kapısı Claude ve eleştirmendedir.


## Tur 5: hareket uçları ve GPU kanıt kapısı

`vfx.event` rün takma/çıkarma için açık `socket_y` değerini korur. Verilmezse
`opts.tower` veya eski oyun çağrısının kule konumu üzerinden gerçek
`orbit.position.y` okunur; sabit `RUNE_Y` yalnız bağlamsız eski araç çağrısının
yedeğidir. Bu salt-okur sunum bilgisidir, oyun/kayıt API'si değişmez.
`area_sculpt` ve `area_surface` aynı animasyon güncellemesinde `progress` alır.

Vitrin her kamera için kalkan/destek başlangıç durumunu kurar; sonra zamanlı
vuruş/kırılma/atım üretir. `index.json` her yaşta `fixture_events` altında
gerçek katman sayısı, olay yaşı ve aktör kimliğini taşır. `game_age` ve
`kit_age`, istenen yaşdan ayrı ölçülür. Saat farkı veya eksik fixture emisyonu
çekimi başarısız yapar. `validate_capture.py` gerçek dosya, iki kamera, en az
üç yaş, motor karesi ve üç saat eşliğini sayfa üretmeden yeniden kontrol eder.

Claude, çalışma kopyasının kökünde şunu çalıştırır (araç kilidi kendisi alır;
dışarıdan aynı kilitle sarmalanmaz):

```bash
bash tools/vfx_stage.sh claude_r5 area burst status death projectile chain beam tower summon field tick enemy
```

`--fixed-fps 60` koruması kaldırılmadı. Eski
`tests/artifacts/claude_merge/stage.sh` bu kopyada yoktur ve eski bayraklarla
çağrılmamalıdır. Çıktı `tests/artifacts/vfx_stage/claude_r5/<grup>/`, doğrulama
özeti `capture_validation.json`, sayfalar `sheets/` altındadır. GPU çekimini
işçi çalıştırmaz; görsel kaliteyi bağımsız eleştirmen gerçek sayfaları açarak
puanlar. Başsız fixture kontrolleri shader/piksel kabulü sayılmaz.


## Tur 6 — işlev ve teslim sözleşmesi

Destek atımı `area` modunda R = radius ×2 kullanır: `area_edge` dış sınırı
ve `area_surface` içi aynı gerçek disktir; hedef müttefik vurguları gövde
sınırındadır. Baskılanma, gerçek destek atım saatinde gözlenen zehir/body
iyileşme kesintisini okur. Konum, yarıçap ve gerçek katman sayısı çekim
indeksindeki `support_contacts` ile denetlenebilir.

`push` cephesi eski imzasını korur. Monitör çağrıdaki ilerlemeyi kaydeder
ve oyun hareketinden sonra yolu örnekler. `route_gather`, son gözlenen
ilerleme→yeni ilerleme izidir; `route_stream`, canlı akış yönü boyunca
rota teğetidir. `flow` kartları dünya koordinatlarında ilerler; kamera
köşesi yönü değiştirmez. Boyut probu hareketi gerçekten tetikler ve
kartın enine zarfını ölçer. Bu bir hasar patlaması değildir.

`tests/visual/vfx_inventory.json`, 12 grupta 104 örneğin bağımsız beklenen
envanteridir; tüm 18 tanımlı durum da katalogda bulunmak zorundadır.
Bir örneği bütünüyle silmek, kamerayı/yaşı silmek, emisyonu veya yönlü
yolu atlamak doğrulamayı düşürür. Yakınsama/akış/itme iki zıt yönde ve
iki kamera köşesinde çekilir; her biri yakın ve oyun zoom'unda gösterilir.
Tuzakta gerçek Body handler'ı hedef gerçek tuzak hücresine girince
tetiklenir. Rota alanları gerçek oluşturma/tik/sonlanma yolundan geçer.

Claude için tek tam çekim çağrısı: `bash tools/vfx_stage.sh claude_r6`.
İsmin ardından grup verilmezse 12 grubun tamamı kullanılır. Araç kilidi
kendi alır. Sabit 60 kare koruması, argüman aramak yerine sekiz gerçek
`_process` deltasının her birinin 1/60 saniye olduğunu ölçer; sapmada çıkış 2
üretir. `index.json.clock_deltas` aynı ölçümü taşır; doğrulayıcı ölçüm eksikse
veya sapmışsa başarısızdır. `--clock-check-only`, aynı stage girişinde bu
korumayı başsız sınar ve görüntü üretmez. Godot motor seçeneklerini argüman
listesinden tükettiği için eski `--fixed-fps` araması doğru komutta bile
`claude_r5` çekimini reddetmiştir. Araç oturumun `XDG_RUNTIME_DIR` değerini
korur; uzun proje yolu altında Wayland soketi dayatmaz. Yeni görüntüler ve
bağımsız grup başına ≥9/10 değerlendirme halen host kapısıdır.

Teslim: `python3 -B tools/agents/vfx_delivery.py --base BASE --out tests/artifacts/DELIVERY`
CODEMAP ve UID yan dosyalarını içeren diff'i üretir, yalnız proje içindeki
ayrı replay klasörüne uygular ve her dosyanın SHA-256 eşliğini kaydeder.
Tabana yazmaz; Git kullanmaz. Gerçek teslim makbuzu tur raporundadır.
Yakın çekim, yalnız izole vitrin kamerasının minimum zoom sınırını
`capture_zoom` değerine indirir; indekste istenen zoom ile gerçek
`game.cam.size` ayrı kaydedilir. Oyun kamerasının kaynağı değişmez.


## Tur 12 — güncel dört öncelikli grup (REVIEW_11)

`status_skin` tek overlay materyalini korur; `st_time = kit.time` desen saatidir.
Tikler `st_tick` rengi + `st_tick_mode` deseni taşır; geçici tik glifi sona erince
kalıcı önceliğin glifi geri gelir. `set_cosmetics(false)` ve monitor `clear()`
carrier/pulse/loop kayıtlarını temizler. Açılış yalnız canlı durumları tekrar kurar.

Ateş alanı opak koyu kabuk/parlak çatlak ve ayrık dar paket alevleridir. Arcane'de
üç gerçek yatay mesh yüksekliği ters yönlerde döner; light merkezde dar çapraz sütun
mesh'i kullanır. Alan yatay görünür ayak izi gerçek R içinde kalır. Girdap kökünde
süre boyunca `VortexEye` ve `VortexFunnel` bulunur; lavda opak kabuk ve kabarcık
hacimleri ayrıdır. `vfx_field_volume.gdshader` alanın simülasyon saati ve son-aşınma
katsayısını alır. Mesh'ler kit havuzundan gelir; lav kapları alanla birlikte kalkar.

Native durum ölçümü `status_bounds` ile alt ağaç mesh köşelerini ve sınırlı parçacık
ömür zarfını kapsar; `packfx_radius` istek değeri kanıt sayılmaz. GPU shader pikseli,
24 zoom okunurluğu ve kalabalık overlay maliyeti başsız testlerden çıkarılamaz.

İki karışık tik örneği (`burn + poison tick`, `stun + bleed tick`) envantere eklendi;
her biri tek gerçek düşmanda, normal 6 yaş × close=8/game=24 çekilir. Eski tur 6
katalog sayısı tarihîdir. `test_vfx_cli_selection.py` bütün 12 grubun gerçek motor
argümanlarını `--headless --selection-check-only` ile sınar; görüntü üretmez.
Bu işçi GPU çekimi çalıştırmaz. Güncel görsel puan ve GL Compatibility kabulü host
orkestratörün yeni çekimiyle verilir; iç replay makbuzu dış diff'i doğrulamaz.

## VFX motoru v2

Mevcut tarifler, `uber_mesh`, `uber_embers` ve `distort_ring` katmanlarıyla genişler.
Kit’in beşinci MultiMesh’i ember’ları ortak bir çizimde taşır. Ömür, boyut ve tohum
`INSTANCE_CUSTOM` içinde, doğum zamanı ve parlaklık tam duyarlıklı dönüşüm
alanlarında tutulur. Pooled mesh animasyonlarının ve batch’lerin saati
simülasyondan gelir. Derinlik okuması yalnız derinlik geçişi kullanan shader
varyantında açılır. Ekran deformasyonu yüksek ve ultra kalitede en çok dört
eşzamanlı diskle sınırlıdır.

Savaş kodu VFX'e uygulanmış kritik çarpanının sonucunu ve derlenmiş alan işleminin
derecesini iletir. Normal hasar vurgusu mevcut kısa katman dizisini ve ember
katmanını kullanır. Aynı hedefin kritik vurgusu kısa birleştirme penceresini
elementler arasında paylaşır. Doğuş gözlemcisi görünür düşmanların girişini
aynı VFX çağrısıyla oynatır.

`tools/vfx/mesh_kit.py` ve `tools/vfx/texture_kit.py` varlıkları prosedürel üretir.
Tohum ve SHA-256 kayıtları ilgili varlık klasörlerindedir. Claude,
`tools/vfx/vfx_v2_shot.gd` ile zoom 24 ve 8'de çekim alabilir. Başsız
`--dry-run`, tetikleme ve çekim saatini denetler.
