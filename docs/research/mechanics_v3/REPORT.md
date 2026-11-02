# Mechanics v3 — teslim raporu

## Kısa sonuç

M01 olay fazları, aşı tetik cümleleri ve havuzlu işaret, M03 ilk temas teslimi ve M08 mini saldırı yükleri Godot/Python eşleriyle uygulandı. Son aktarım yaması iki tarafta da doğrulandı; C23 iç sekmesinin öldürücü darbesi ayrıca test edildi. Mevcut **459 sayısal şartname değeri değişmedi**; ekonomi şartnamesi ve `scripts/economy.gd` aynı kaldı. Yeni rün çifti koşulu yoktur.

**Kabul:** Godot **2608/2608**, yeni Godot dosyası **45/45**, Python mekanik/senaryo **182/182**, yeni regresyon **10/10**, monotonluk **403 eklemede 0 düşüş**, derleyici eşliği **2185/2185**. Yedi önce/sonra sandbox çifti aynı deney girdilerini kullandı ve gerçek sonuç JSON'ları üretti. GPU görünüm/FPS kabulü, editor import ve bu kopyanın yerleşim denetimi açık host kapılarıdır; geçiş sayılmadılar.

## Ne yapıldı

- **M01:** `event_phases` aile/durum/taşıyıcı metadata'sı derleyicide `event_phase` ve kararlı `event_order` olarak çözülür. Soğuk öldürücü isabette de katkı verir. Islaklık yalnız aynı olayda elektrik hasarı veya soğuk besliyorsa öne alınır; normal Ateş+Su sırası korunur. Tik soğuğu `pre_tick_damage`, itiş yuvasındaki kanama `before_force_move` olur. Öteki durumlar topluca öne taşınmadı. Donma tepkisi, isabet hasarı sonuçlandıktan sonra bir kez çalışır; öldürücü vuruşun gerçekten eksilttiği HP, donma yuvasındaki sifona aktarılır. Ekonomi hesap gövdesi değiştirilmedi.
- **C23 aktarımı:** Sekme/delme/alan/parça/çoklu darbenin yeni hedefinde derlenmiş ön faz ile taşınan yük birleştirilir; **tek hedef uygulaması** kullanılır. Kalan alt olaylar yüzeyden derine sırasını korur. Böylece iç Buz soğuğu, öldürücü elektrik sekmesinden sonra kaybolmaz. Hedef bütçesi ve kuşak tavanı korundu; fazların iki bölümü aynı op'u tekrar oynatmaz.
- **Okunabilirlik:** 47 yuvanın EN/TR cümlesi metadata veya taşıyıcıdan seçilir. Craft yuvası, rune ipucu, inceleyici ve düz/iç içe açıklamalarda gösterilir. Mini saldırı kopyaları aynı yazılmış op UID'sini ikinci kez açıklamaya sokmasın diye yalnız sunumda tekrarlar kaldırıldı.
- **İşaret:** `depth > 0` işlemler hedefte donor rengindeki mevcut **Penpot `vfx_ring`** varlığını kullanır. En çok **8** mesh/materyal yeniden kullanılır; küresel **0,08 sn**, hedef başına **0,25 sn**, ömür **0,22 sn**. Havuz gerektiğinde ayrılır; öğeler her tetikte yeniden oluşturulmaz, tween/particle kullanılmaz. Havuz sınırı, hız sınırlaması ve sona erme test edildi; GPU görüntüsü/FPS ölçülmedi.
- **M03:** Doğuşta hedef varsa bir kez teslim edilir; hedef yoksa birimde tek `pending_birth` kaydı tutulur. İlk geçerli temasta dispatch'ten önce tüketilir; geçersiz/ölü hedef tüketmez. Birim ölür/ömrü biter/kaldırılırsa kayıt düşer. Ana Kovan böcekleri ve mini çağrılar aynı teslim yardımcılarını kullanır.
- **M08:** Miniler `params.native` özeti yerine `slots.attack` derlenmiş izinli yükünü ve alt yuvalarını çalıştırır. Mevcut mini güç/ömür katsayıları kullanılır. Çağrı aileleri bu saldırı ağacından **her derinlikte** çıkarılır; savunma işlemleri saldırı yüküne alınmaz. Node ICD, kule sahipliği, uygulama bütçesi ve kuşak sınırı korunur. `mini_payload.attack` ve `mini_payload.status.*` kaynağı ayırır.

## Tetik cümleleri — EN/TR

Her yuva tek cümle alır; aynı olay sözleşmesini paylaşan yuvalar burada birlikte listelenmiştir. Kaynak: `scripts/locale/en.json`, `tr.json`; özel seçim: yetenek `trigger_key` metadata'sı.

| Yuvalar | EN | TR |
|---|---|---|
| `fire.fire_hit`, `ice.ice_hit`, `electric.electric_hit`, `water.water_hit`, `stone.stone_hit`, `light.light_beam`, `mana.mana_siphon` | Grafts trigger on every hit, on the enemy hit. | Aşılar, her isabette vurulan düşmanda tetiklenir. |
| `fire.burn` | Grafts trigger on the burning enemy on every burn tick. | Aşılar, yanmanın her tikinde yanan düşmanda tetiklenir. |
| `fire.fire_trail`, `volcano.lava_pool` | Grafts trigger on enemies affected by each ground-field tick. | Aşılar, zemin alanının her tikinde etkilenen düşmanlarda tetiklenir. |
| `ice.chill`, `water.wet`, `stone.armor_shred`, `light.dazzle`, `light.illuminate`, `mana.mana_mark` | Grafts trigger on the enemy when this status is applied. | Aşılar, bu durum uygulandığında etkilenen düşmanda tetiklenir. |
| `ice.freeze` | Grafts trigger on the enemy when it freezes. | Aşılar, düşman donduğu anda o düşmanda tetiklenir. |
| `ice.ice_shards` | When a frozen enemy dies, grafts trigger on enemies hit by its shards. | Donmuş bir düşman öldüğünde aşılar, parçalarının vurduğu düşmanlarda tetiklenir. |
| `ice.frost_nova`, `water.wave`, `meteor.meteor_area`, `volcano.splash`, `golem.ground_slam` | Grafts trigger on every enemy hit by this area effect. | Aşılar, bu alan etkisinin vurduğu her düşmanda tetiklenir. |
| `electric.chain`, `stone.fragments`, `light.pierce`, `meteor.meteor_fragments` | Grafts trigger on each new enemy reached by this effect. | Aşılar, bu etkinin ulaştığı her yeni düşmanda tetiklenir. |
| `electric.overload` | Grafts trigger on the charged enemy when its charge discharges. | Aşılar, yük boşaldığında yüklü düşmanda tetiklenir. |
| `poison.poison_tick` | Grafts trigger on the poisoned enemy on every poison tick. | Aşılar, zehrin her tikinde zehirli düşmanda tetiklenir. |
| `poison.toxic_stack` | Grafts trigger on the poisoned enemy when its poison stacks reach the cap. | Aşılar, zehir yığınları sınıra ulaştığında zehirli düşmanda tetiklenir. |
| `poison.heal_suppression` | Grafts trigger on the affected enemy when it receives healing. | Aşılar, etkilenen düşman iyileşme aldığında o düşmanda tetiklenir. |
| `poison.contagion` | Grafts trigger when an enemy affected by this ability dies. | Aşılar, bu yeteneğin etkilediği düşman öldüğünde tetiklenir. |
| `water.push` | Grafts trigger on the enemy when this ability pushes it. | Aşılar, bu yetenek düşmanı ittiğinde o düşmanda tetiklenir. |
| `stone.concussion` | Grafts trigger on the enemy when this ability stuns it. | Aşılar, bu yetenek düşmanı sersemlettiğinde o düşmanda tetiklenir. |
| `blood.bleed` | Grafts trigger on the bleeding enemy whenever it moves one tile. | Aşılar, kanayan düşman her bir karo ilerlediğinde o düşmanda tetiklenir. |
| `blood.intensity` | Grafts trigger on the bleeding enemy when its bleed intensity reaches the cap. | Aşılar, kanama yoğunluğu sınıra ulaştığında kanayan düşmanda tetiklenir. |
| `blood.rupture`, `meteor.meteor_strike`, `meteor.meteor_shower` | Grafts trigger on each enemy hit by this impact. | Aşılar, bu darbenin vurduğu her düşmanda tetiklenir. |
| `volcano.lava_blob`, `volcano.wide_eruption`, `golem.golem_punch`, `hive.beetle_bite` | Grafts trigger on the enemy hit by each summon attack. | Aşılar, çağrılanın her saldırısında vurulan düşmanda tetiklenir. |
| `golem.stone_skin` | Grafts trigger on the attacking enemy when the summon takes a hit. | Aşılar, çağrılan darbe aldığında saldıran düşmanda tetiklenir. |
| `hive.brood` | Grafts trigger on the target when a summon is born, or on its first attack if no target exists at birth. | Aşılar, çağrılan doğduğunda hedefte; doğumda hedef yoksa ilk saldırısında tetiklenir. |
| `hive.swarm_focus` | Grafts trigger on the enemy when the swarm selects its focus target. | Aşılar, sürü odak hedefini seçtiğinde o düşmanda tetiklenir. |
| `mana.crystallize` | When the marked enemy dies and crystallizes, grafts trigger on a nearby enemy. | İşaretli düşman ölüp kristalleştiğinde aşılar yakındaki bir düşmanda tetiklenir. |

Savunma/iyileşme cümleleri bu olayların sözleşmesini açıklar. Golem'e saldıran düşmanlar ve iyileştirici düşmanlar bu görevin kapsamı değildir; karar 7'deki gelecek durumu korunur.

## Sandbox önce / sonra

Önce: `repo_base`; sonra: son `repo`. Üretim şartnamesine deney override'ı uygulanmadı (`spec: {}`). Her iki tarafta aynı `inputs/*.json` kullanıldı: classic, tohum 3, kule `at: 8`, hız 3. C23: 60 sn / 8 sn ısınma, HP60, 0,85 sn aralık. C31: 90/10 sn, HP60, 8 sn aralık. Diğerleri: 90/10 sn, HP84, 6'lı paket, 5,1 sn dönem, 0,18 sn paket içi aralık. Bunlar ölçüm girdileridir; oyun istatistiği değişikliği değildir.

| Deney | Öldürme/kaçış önce → sonra | Gerçek DPS önce → sonra | Sayaçlar önce → sonra |
|---|---|---|---|
| [C17](inputs/C17.json) | 7/37 → 12/36 | 7.57 → 8.76 | `status.cold` 2→29; `freeze` 0→0; `birth.pending` —→26; `birth.delivered_first_contact` —→25 |
| [C19](inputs/C19.json) | 6/39 → 15/35 | 14.79 → 14.94 | `push` 106→106; `status.bleed` 106→106; `phase.before_force_move` —→106; `push.with_bleed` —→106; `push.without_bleed` —→0 |
| [C23](inputs/C23.json) | 8/0 → 8/0 | 13.47 → 13.64 | `status.cold` 67→75; `freeze` 2→1; `kill_frozen` 1→1; `shard` 3→3; `prop.ChainTransfer.hit` 6→6 |
| [C31](inputs/C31.json) | 10/0 → 10/0 | 5.02 → 5.02 | `status.cold` 40→40; `freeze` 10→10; `kill_frozen` 10→10; `shard` 30→30 |
| [C40](inputs/C40.json) | 11/36 → 11/36 | 18.04 → 18.04 | `status.cold` 166→175; `freeze` 14→14; `phase.pre_tick_damage` —→175 |
| [C41](inputs/C41.json) | 29/22 → 34/20 | 39.47 → 41.62 | `status.wet` 413→439; `prop.ChainTransfer.hit` 328→325 |
| [C45](inputs/C45.json) | 16/33 → 17/32 | 17.97 → 20.89 | `status.cold` 92→158; `freeze` 16→24; `mini_payload.attack` —→53; `mini_payload.status.cold` —→53 |

`—`: önceki kodda bu sayaç yoktu; sıfır ölçüldüğü anlamına gelmez. Sayılar yalnız ısınma sonrası pencereye aittir; doğan düşmanların bir kısmı ölçüm sonunda hâlâ hayattadır.

- **C17:** Ölçüm penceresinde 26 bekletme ve 25 ilk temas teslimi; ayrıca doğuşta 4 doğrudan teslim ölçüldü. Bir kez teslim ve teslimden önce ölüm ayrı regresyonlarla doğrulandı.
- **C19:** 106 itişin hepsinde kanama hareket başlamadan mevcuttu. Önceki toplam `status.bleed=106` tek başına bunu kanıtlamıyordu.
- **C23:** 6 sekme ve 3 parça iki tarafta da oluştu; toplam donma 2→1 oldu. Bu görev T01 sayı değişimini veya M02 kaynak soyundan ölüm devrini uygulamaz; sınırsız ölüm döngüsü iddiası yoktur. Ayrı HP1/son soğuk yükü testi, iç sekmenin öldürücü hasarından önce tek soğuk uygulamasını ve tek hedef bütçesini doğrular.
- **C31:** Bu güncel ölçek/girdi penceresinde toplamlar değişmedi. Ayrı HP1/eşik−1 testi, öldürücü isabetin donmayı ve Mana sifonunu bir kez ürettiğini doğrular. Sandbox çıktısı sifon gelir sayacı sunmadığından gelir artışı bu tablodan çıkarılmadı.
- **C40/C41:** Toplam donma veya DPS tek başına öldürücü tik/same-hit ıslaklık kanıtı değildir. Ayrı olay testleri C40'ta HP1 üzerinde tik öncesi soğuğu, C41'de şartnamedeki elektrik çarpanını doğrular.
- **C45:** Kök darbe oynatılmadan mini doğurup gerçek mini adımlarını çalıştıran testte soğuk geldi. Sandbox'taki **53** `mini_payload.status.cold` toplam kök soğuğundan bağımsız kaynak kanıtıdır; saldırı sayacı da 53'tür.

Tekrar üretme: `python3 runs/measure.py repo runs/after` (önce ölçümü için `repo_base runs/before`). Tam çıktılar ve motor günlükleri `runs/before/`, `runs/after/`; özetler `runs/before-summary.json`, `runs/after-summary.json`. Girdilerin birebir eşliği doğrulandı.

## Testler ve değişen beklentiler

Mevcut test beklentileri değiştirilmedi. Normal Ateş+Su için eski kararlı durum sırası testleri de geçiyor. Yedi senaryo eklendi; `test_mechanics.stat()` nokta içeren yeni düz sayaç anahtarlarını okuyabiliyor. Derleyici paritesine iç içe mini ve yedi kombo tarifleri eklendi. Python koşucusu yeni regresyonların stderr çıktısını da günlükte tutuyor.

Kesin son sonuç satırları (`test-results.txt` ve `runs/godot-final.log`, `runs/python-final.log`):

```text
FILE_RESULT test_mechanics_v3.gd 45/45
2608/2608 checks passed
182/182 passed
Ran 10 tests in 0.011s
OK
monotone (v2): 403 additions, 0 drops > 2%, worst 0.00%
compiler parity: 2185/2185 recipes passed
SLOT_TRIGGER_PASS 94 localized ability sentences; 2 birth fallback checks; 3 UI scripts loaded
```

Ayrı regresyonlar: öldürücü isabet; öldürücü DoT; itiş öncesi kanama; öldürücü iç sekme; aynı isabette ıslaklık; öne alınmayan shred; tek doğuş teslimi/ölümde bırakma; gerçek mini saldırısından durum/kule kredisi; iç çağrı dışlama; ICD/bütçe/kuşak; sunum tekrarı; VFX havuzu.

## Açık kapılar ve riskler

- `bash tests/run.sh` ve `bash tests/python/run.sh` **exit 0**. Son Godot koşusunda script/parse hatası yok. Başlangıçta da görülen Dummy renderer kapanış tanıları kalır: 1 PagedAllocator, 4 RID hata satırı; test koşucusu bu bilinen kapanış ailelerini ayrı tutar. Sandbox çiftleri de ObjectDB/allocator/RID kapanış uyarıları üretir; bu günlükler saklandı, temiz motor kapanışı iddia edilmedi.
- `bash tools/import_check.sh` **exit 1**: sandbox TCP soketi oluşturamadı (`_sock == -1`, `ERR_CANT_CREATE`). Scriptler oyun/test koşularında derlendi; editor import'un host kapısı geçilmedi.
- `python3 tools/verify_layout.py` **exit 1**: görev kopyasında `repo/work/` yok; `FileNotFoundError` ile biter. `repo_base/work/` da yoktur. İlgisiz klasör/yerleşim onarımı yapılmadı. Günlük: `runs/layout.log`.
- `bash tests/rendered.sh` **çalıştırılmadı**: bu sandbox'ta GPU yok; kullanıcının belirttiği üzere gamescope UI/dünya ve gerçek iGPU FPS kabulünü Claude host'ta tamamlayacak.
- Teslim/sıra değişiklikleri kontrolün ve hasarın erişimini artırabilir; DPS sonuçları bir denge onayı değildir. Sayılar değişmedi; özellikle C19 ve C45'in etkisi oyun içi playtest ister.
- Godot'un hücre hedeflemesi ve `scale` katmanı ile Python'un sürekli mesafe/ölçeksiz referansı arasındaki mevcut farklar `DECISIONS.md` içinde tutuldu. Eşlik kabulü derleyici çıktısını ve olay sözleşmelerini kapsar; tüm simülasyon toplamlarının birebir eşitliği iddia edilmez.

`mechanics_v3.diff`: `repo_base → repo`, `.godot`, `tests/artifacts`, `*.uid` hariç birleşik metin diff'i. Uygulama: `patch -p1 -d repo < mechanics_v3.diff`. Commit veya Git işlemi yapılmadı. Ekonomiyle birleştirmede `combat.gd` çevresindeki olay dispatch değişiklikleri gözden geçirilmeli; gelir hesaplama gövdesi ve ekonomi verisi korunmuştur.
