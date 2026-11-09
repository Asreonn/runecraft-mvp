# VFX mimarisi (VFX overhaul, 2026-11-08)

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
| VFXExplosion / VFXShockwave | `area` tarifi: `dome` mesh (aşınan kabuk), `shock` zemin halkası, kraterde `scorch`, moloz `rocks` |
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
deseni), `mesh` (`dome`, `band`, `swirl`, `spikes`, `rocks`), `arcs` (alan şimşekleri). Parametreler: `shape`,
`size`, `life`, `n`, `speed`, `up`, `gravity`, `drag`, `wobble`, `spread`, `end`, `color` (palet anahtarı veya
`#RRGGBB`), `hdr`, `alpha`, `blend: "mix"` (parlak zeminde okunur renkli gövde), `world` / `radius`.

Üç birim sistemi: `target` (vurulan gövdenin çizili yarıçapı b; zarf sınırı), `area` (gerçek alan yarıçapı R =
r × 2 dünya birimi; halka tam R'de biter), `world` (mutlak dünya birimi: çağrılar, kale, meteor).

## Performans mimarisi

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
