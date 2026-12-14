# Duet teslim: zemin karoları geri bildirimi (14 Aralık 2026)

İstek: kullanıcının 14 Aralık oyun testi notları, `production/duet/TODO_DUET.md` "Yeni: oyun testi 14 Aralık"
bölümü ve `production/duet/feedback_2026-12-14/01..04_*.png`. Dal: `duet-feedback-2026-12-14`
(`design-decisions-2026-12-11` ucundan). Oyun kodu değişmedi.

## Önce / sonra

`production/duet/feedback_2026-12-14/once_sonra/` — her biyom için geniş ve yakın görünüm (sol önce, sağ sonra):
`<biyom>_once_sonra.jpg`, `<biyom>_close_once_sonra.jpg`. Oyun kamerası açısı (eğim 45°, sapma 45°), ortografik;
Blender Cycles ile `production/duet/feedback_2026-12-14/preview_map.py` çiziyor (oyunun zemin gölgelendiricisi ve
sis yok, yalnız modellerin rengi ve biçimi). Yeniden çizmek için:
`python3 production/duet/feedback_2026-12-14/preview_map.py <assets kökü> <çıktı klasörü> [biyomlar] [--close]`.

## Ne değişti

**Zemin (5 biyom × grass, grass_b, plateau, plateau_high, pond, path/river/bridge karoları):**
- Üst yüzey tek ana ton (%84–97). İkinci ton 1–2 büyük leke (en az 16 voksel, iki üst üste disk), üçüncü ton en çok
  bir leke; lekeler kenardan uzak, `grass` ile `grass_b` farklı yerde. Ton farkı ana tona göre %10'un altında, aynı
  sıcaklık. Tek voksellik dağınık kareler, gri yamalar (`mt_patch`, `mt_rock`, `md_rock`), çatlak/bazalt yamaları
  zeminden kalktı.
- Vurgu yalnız `grass_b`'de, bir küme 5–7 tek voksel (toplam ≈%1): çayır sarı/beyaz, dağ beyaz/soluk sarı, çöl
  turuncu/krem, buzul açık mavi kırağı, volkan kor/çatlak/kül.
- Yükselti yan yüzü artık toprak (yeni `_earth_side` stili, `tilegen.py`): üst kenarda 1–2 voksel sarkan çimen/kum/kar
  saçağı, aşağı doğru 3–4 bantta koyulaşan biyom toprağı, dalgalı bant sınırı, üst bantta kökler, alt bantlarda 2×2×2
  sıcak taşlar, en altta koyu taban. Düz gri levha yok (`md_cliff`/`mt_cliff` griler artık zeminde kullanılmıyor).
- Volkan külü bir tık ısındı ve aydınlandı (`vc_ash 625852`), kanyon katmanları toprak bantlarına dönüştü.

**Pembe/mor kaldırıldı:** `md_fl_pink` → krem `F6E7BE`; `mt_heather` mor → beyaz/soluk sarı (`mountain_heather.glb`);
kaktüs çiçeği `cn_cact_fl` → turuncu `FFB05A` (`canyon_cactus_arms/cluster/single.glb`); `canyon_desert_flowers.glb`
pembe → turuncu. Çayırdaki kırmızı/mavi yonca süsleri notlarda geçmediği için kaldı.

**Yol/nehir/köprü/kamp karoları (`production/duet/roads/roadgen.py`, oyunun asıl kullandığı yollar):** yol kenarındaki
zemin ve kenar şeridi rengi yeni Duet ana ton ve saçak tonuyla birebir aynı (köşe kesimi görünmesin diye); dağda
soğuk gri çakıl ve kıyı taşları sıcak taş grisine döndü. Biçim (yükseklik) değişmedi.

Değişen dosyalar: `assets/tiles/duet/<biyom>/` altında 89 GLB (5×16 karo + 9 süs: `meadow_flower_pair`,
`mountain_heather`, `canyon_cactus_arms/cluster/single`, `canyon_desert_flowers`, `volcanic_ash_mound/ash_tuft/
steam_vent`), `assets/tiles/` ve `assets/tiles/biomes/<biyom>/` altında 75 yol/nehir/köprü/kamp GLB'si (5
`camp_ground_inner` aynı kaldı). Dosya adları, kimlikler, boyutlar (24×24 voksel × 0,125 m = 50×50 × 0,04 oyunda,
4 voksel zemin kalınlığı) ve `data/duet_models.json` eşlemesi aynı. Üreticiler: `production/duet/tiles/tilegen.py`,
`production/duet/tiles/<biyom>/<biyom>.py`, `production/duet/roads/roadgen.py` (+ `seams.py` artık çıktı klasörü alıyor).
`DUET_NO_RENDER=1 python3 <biyom>.py` önizleme çizimini atlar.

## Ölçüm (bu oturumda)

- Kural denetimi (üstten görünen yüz, `tests/artifacts/duetfb/validate.py`, oyun dışı yardımcı): 25/25 zemin karosu
  uyuyor; önceki modellerde 20/25 uymuyordu (ana ton %40–50, gri yama, pembe/mor, volkanda ±%11 ton farkı).
  Örnek: `meadow_grass` ana %84, ikinci %11, üçüncü %4; `*_grass_b` %91 / %8 / vurgular ≈%1; `*_plateau_high` %86 / %11 / %4.
- Dikiş denetimi: Duet karoları her biyomda 16 karo × 4 dönüş, 2.416 kenar çifti, 0 uyumsuzluk
  (`production/duet/tiles/<biyom>/<biyom>_report.txt`). Yol karoları `roads/seams.py`: 0 sorun.
- Üreticiler belirleyici: değiştirilmemiş üreticinin çıktısı `production/model_perf/originals` ve mevcut yol
  karolarıyla birebir aynı çıktı (karşılaştırma yalnız benim değişikliğimin farkını gösteriyor).

## PC'de yapılacak (uygulama)

Buradaki GLB'ler azaltılmamış üretici çıktısı. Godot ve GPU bu ortamda yok, oyun testleri çalıştırılmadı.

1. `git fetch && git checkout duet-feedback-2026-12-14` (veya kendi dalına birleştir).
2. `bash tools/model_perf/run.sh` — değişen 164 GLB'yi yeni teslim olarak alır, kayıpsız azaltır, gölge izlerini ve
   piksel karşılaştırmasını yeniden yapar. Not: `assets/tiles/biomes/<biyom>/` altındaki yol/kamp karoları kapsamda ama
   `production/model_perf/manifest.json`'da hiç yoktu; ilk kez anlık görüntüye alınacaklar (68 dosya "yeni").
3. Kabul: `bash tests/run.sh`, `bash tests/rendered.sh` (özellikle dünya çekimleri), `bash tools/import_check.sh`.
4. Oyunda 45°, yakınlaştırma 8 ve 24'te bak: zemin sakin, kule/düşman/yol öne çıkıyor mu.

## Açık bırakılanlar (notlarda yoktu, karar senin)

- Volkandaki obsidyen sivri kayalar hâlâ koyu mor (`vc_obs_2/3`) ve çayır/dağ süs kayaları soğuk gri; zemin değiller,
  istenirse ayrıca ısıtılır.
- Önizlemelerde oyunun zemin gölgelendiricisi (akış, gölge izleri) yok; son karar oyun içi çekimle.
