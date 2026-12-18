# Duet teslim: mühür görünümleri (18 Aralık 2026)

Kaynak liste: `production/duet/TODO_DUET.md`, bölüm "Yeni: mühür görünümleri" (PC dalı `duet-todo-2026-12-18`, b31daa99).
Bu dal: `duet-seals-2026-12-18`, `design-decisions-2026-12-11` 662da3a6 üstüne o TODO commit'i + bu iş.
Hepsi yalnız görüntü: oynanışa, dalga sayılarına ya da kaydedilen haritaya dokunmaz. Mühür kapalıysa hiçbir şey değişmez.

## Kısaca

| Mühür | Yapılan | Oyunda bağlı mı |
| --- | --- | --- |
| `night` | Kale5 gece ışıkları (pencere camı + korniş mangalları + kapı mangalları), hasarlı kalenin gece ışıkları, kamp kapısı gece fenerleri (a/b/c), çayırda ateşböceği | Bağlı |
| `hp30` | Zırh askısı, kalkan yığını, kırmızı savaş sancağı (kamp parçası değişimi), kapıda kırmızı sancak, kapı önünde ezilmiş toprak halkası | Bağlı |
| `shield_escort` | Paves (kalkan duvarı) sırası barikatların yerine, kapının kalkanlı hâli (a/b/c) | Bağlı |
| `double_champion` | Şampiyon totemi, kapıda iki kurukafa sancağı (a/b/c), büyük süslü komutan çadırı | Bağlı |
| `two_entries` | Kale arkasında yıkılmış ikinci duvar kapısı, iki yolun buluştuğu hücrede kırık barikat | Bağlı (boss haritası) |
| `castle15` | Hasarlı kale5 (5 biyom kaidesi): ısırılmış kule tepeleri, çatlak, yırtık sancak, çatı deliği, eksik mazgal, moloz, iskele; çatıdan duman | Bağlı |
| `bazaar_expensive` | 7 tüccar tezgâhına altın yığını + fiyat levhası + muhafız katmanı, kale tüccarı için kilitli sandıklı zengin tezgâh, kale avlusu 4 tezgâhına zengin katman | Bağlı |
| Genel | Mühür başına dikili taş (9 simge), kale avlusunda seçilen mühür sayısı kadar | Bağlı |
| `fast_swarm` | Mühür taşı var; **biyom taş yol setleri yapılmadı** | Taş bağlı, yollar bekliyor |
| `no_terrain` | Mühür taşı var; **kuru ova zemini ve kuru dekorlar yapılmadı** | Taş bağlı, zemin bekliyor |
| `night` su | **Ay yansıması su karosu yapılmadı** | Bekliyor |

Bekleyen üç zemin maddesi bilerek bırakıldı: asrin 18 Ara'da karoları ve dekorları baştan, yeni bir stille istedi
(ayrı iş). Taş yol, kuru ova ve gece suyu o stil onaylanınca aynı dille yapılmalı.

## Modeller

Kaynak kod `production/duet/structures/seals/` (`seallib.py`, `castle_seals.py`, `camp_seals.py`, `market_seals.py`).
Her betik onaylı modelin (`castle5`, `camp_gate*`, `camp_*`, `stall_*`) voksel ızgarasını `capture()` ile alır ve
üstüne çalışır; onaylı kaynaklar değişmez. Çıktı `seals/out/` (git dışı) ve `assets/props/duet/structures/` (49 GLB,
toplam 46 480 üçgen). Çoğu x ekseninde ayna simetrik; kale hasarı da sol/sağ simetrik.

- Katmanlar (`*_ov_*`, `*_night_lights`) taban modelin kök düğümüne kimlik dönüşümlü çocuk olarak eklenir; aynı
  ölçek ve dönüşle voksel voksel oturur (`scripts/duet_models.gd` structure modu, `_strip_pad` kamp kırpması dahil).
- Kale hasarı ve gece ışıkları kapı yüzünde yoğun; kale5'in arkası zaten kapı tarafı kadar ayrıntılı değil, orada yalnız
  ortak çatlaklar var. Duman her yönden okunur.
- 2B partikül kartı yapılmadı. Ateşböceği ve duman, VFX V4 diliyle aynı küçük emissive küplerden `CPUParticles3D`.

`data/duet_models.json` 50 yeni anahtar (yalnız ekleme). Ölçek/dönüş taban modelle aynı: kamp kapısı katmanları 0.32 t1,
tezgâh katmanları 0.8 t1, kale avlusu tezgâh katmanları 0.64 t-1, `castle5_damaged*` kale5 ile aynı, taşlar 0.32 t0.

## Bağlama

Hepsi yeni `scripts/seal_looks.gd` üzerinden (yalnız görüntü). Mühürler `campaign.run.v3.seal_mods`'tan, yoksa
`modifiers.v3_map.seal_mods`'tan okunur; `bazaar_closed` eski adı `bazaar_expensive` sayılır. Bir model Duet
eşlemesinde yoksa o süs atlanır (eski görünümle çalışır).

- `scripts/camp_dressing.gd`: kamp kapısına katman (`dress_gate`, sıra: şampiyon > kalkan > hp30 > gece, tek katman),
  kamp parçası değişimi (`camp_rel`, "rel" meta'sı taban anahtarda kalır, harabe akışı bozulmaz), hp30 halkası ve
  çayırda gece ateşböceği (`dress_camp`).
- `scripts/world_builder.gd` `_build_castle5`: castle15'te hasarlı kale anahtarı, gece ışıkları, duman, ateşböceği;
  yeni `_build_seal_court`: mühür taşları kale avlusunun pazar olmayan yanında sıra hâlinde (boş hücrelerde),
  two_entries'te kale arkasına yıkık kapı ve birleşme hücresine kırık barikat. Bu düğümler `castle_modules`'e girmez.
- `scripts/merchants.gd` `_stall` ve `scripts/castle_court.gd` `arrive`: pahalı pazar katmanları.
- `scripts/game.gd`: yalnız geliştirme/render argümanları `--seals a,b,c` ve `--v3_map N` (yeni `--run_v3` koşusunda
  mühürleri ve harita sırasını zorlar). Normal oyunda etkisiz.

## Render

`tools/duet_render/run.sh` yeni seçenekler: `--seals LIST`, `--v3-map N`. Mühür verilince yakın plan çekimler
(kale, avlu, kamp kapıları, birleşme hücresi, tezgâhlar) alınır ve savaş kapanır; `--compare` "önce"yi aynı Duet
modelleriyle mühürsüz çizer.

```bash
bash tools/duet_render/run.sh --biomes meadow --seeds 7 --seals two_entries,night,castle15 --v3-map 2 --compare
```

Önce/sonra görüntüleri: proje klasörü `runecraft/seals_2026-12-18/` (a: gece+hp30+pahalı pazar, b: castle15+kalkan+
şampiyon, c: boss haritası iki giriş+gece+castle15, d: volkanik castle15+gece+şampiyon). Bulut: Godot 4.7.2, lavapipe.

## Testler

- Tam Godot paketi (bulut, Godot 4.7.2): 44 655/44 668. 12 hata yalnız bulutta (`visual_qa`/coverage: eski VFX kaynağı yok), 1 hata gerçekti: `model_perf` yeni 50 modelin önceden çizilmiş gölge izini bulamadı.
- Düzeltme: `tools/model_perf` 3. ve 4. aşama (çalışma anı geometri dökümü + gölge izleri) çalıştırıldı; `assets/shadows/footprints.{json,png}` 584 → 634 kayıt, eski kayıtların hiçbiri düşmedi. Yüzey azaltma (2. aşama) çalıştırılmadı, GLB'ler küçültülmemiş hâlde.
- Sonra hedefli tekrar (model_perf, terrain_gpu, duet_rigs, v3_models, baked_shadow, planar, castle5, castle_court, camp, v3_biomes, merchant): 2 388/2 388.
- Python paketi bu bulutta 2B fabrika testlerinde duruyor (`resvg` yok, 54 hata, bu işle ilgisiz); kural/çözücü değişmedi.

## PC'de kalan

1. `tools/model_perf/run.sh`: 49 yeni GLB manifestte yok, "yeni" görünür; yüzey azaltma ve GPU piksel kontrolü orada.
2. `bash tests/rendered.sh` (GPU, altı çözünürlük) ve gece ışığının gerçek GPU'da görünüşü (gece aydınlatması PC'deki
   geçici ay ışığı; ona dokunulmadı).
3. Bekleyen üç zemin maddesi (taş yol setleri, kuru ova + dekor, gece suyu) yeni karo stili onaylanınca.
