# TERRAIN-REBUILD — C1 teslim raporu

Tarih: 4 Aralık 2026. Durum: **DONE**. İnceleme/birleştirme Claude’da.

## Sonuç ve kapsam

**PASS:** Ölçülen keşif koşusunda tek 16×16 parça yeniden kurulumunun tamamı 2 ms hedefinin altında:
en yüksek süre **4,499 → 1,514 ms**, p95 **3,361 → 0,995 ms**. Eski/yeni çizim verisi eşitliği ve
istenen hedefli testler geçti. Görsel tasarım, oyun mekaniği, kamera, harita üretimi ve kayıt biçimi değiştirilmedi.

Görev yalnız bu `repo/` kopyasında uygulandı. Commit/push veya ana ağaca birleştirme yapılmadı.

## Uygulama tercihleri

- `scripts/world/terrain_draw_cache.gd`: her parçanın model/parti anahtarları, son dünya dönüşümleri,
  hücre başına bitiş ofsetleri, temas gölgeleri ve yerel yüz yönleri dünya kurulurken bir kez hazırlanır.
  Aynı hücrenin aynı partiye ait ardışık örnekleri tek aralıktır; sıralama eski yoldaki satır/hücre/örnek sırasıdır.
- Yeniden kurulum, görünürlük katmanının güncel `PackedByteArray` verisinden 20×20 yerel alan okur;
  bir hücrelik sis sınırını ve komşu yüz maskelerini çıkarır. `Visibility` içinde ikinci bir keşif durumu tutulmaz.
  Negatif apron koordinatları ve görünürlük dikdörtgeninin kenarları korunur.
- Seçilen ardışık aralıklar `PackedFloat32Array.slice/append_array` ile birleştirilir.
  Model dolaşımı, dönüşüm çarpımı ve örnek başına 12 float yazımı keşif döngüsünden çıkarıldı.
  Geometri ve temas gölgeleri parti başına bir `multimesh.buffer` atamasıyla gönderilir.
- Malzeme, sıcak/soğuk ağaç parti ayrımı, yüz varyantı, gölge düşürme, küçük dekor grupları ve
  etkin geometri sayaçları korunur. `remove_small` / `clear_decor` güncel hücre bayraklarıyla filtrelenir;
  mevcut toplu silme kuyruğu ve komşu parça zaman bütçesi aynı kalır.
- Normal kurulum bütün parçaları (derin sistekiler dahil) önceden hazırlar. Aşamalı kurulum, önbellek
  hazırlığını satırlara bölerek mevcut 3 ms yükleme bütçesinde karelere dağıtır. `_add` ilgili parça
  önbelleğini, karo geometrisi değişikliği bütün yüz/çizim önbelleğini geçersiz kılar.
  İkinci `setup` eski dünya kuyruklarını da temizler.
- Özgün yeniden kurulum `test_legacy_rebuild` bayrağı arkasında kaldı; varsayılan kapalıdır,
  oyun ayarı/arayüzü yoktur. Tampon yakalama ve süre toplama da yalnız test/probun açtığı tanılama bayraklarıdır.

**Bedel:** probun tohum 3 dünyasında ek paketli önbellek **2.283.120 bayt ≈ 2,18 MiB**.
Bu sayı dönüşüm/indeks/yön/hücre dizileridir; Dictionary/RefCounted nesne yükünü ve toplam RSS’yi içermez.
Sabit hesaplar açılış/harita yükleme aşamasına taşındı; açılış CPU süresi ayrıca ölçülmedi.

## Eşitlik kanıtı

`tests/test_terrain_rebuild.gd`, test koşucusunun `seed(3)` ile sabitlediği dünyada **64 parçanın tamamını**
bağımsız iki terrain görünümünde eski ve yeni yolla yeniden kurar. Dokuz durum:
boş sis, kale çevresi, seyrek/çapraz keşif ve parça/apron sınırları, dekor silme, aynı durumun tekrarı,
tam keşif, serileştirilmiş görünürlüğü geri yükleme, `_add` ile dekor ekleme ve aynı nesnede ikinci `setup`.
Toplam **576 parça/durum karşılaştırması** vardır.

Her karşılaştırmada float32 gönderim tamponları, örnek sırası, parti anahtarları, instance sayıları,
malzeme ve mesh kaynak kimlikleri, yüz maskeleri, görünürlük, caster/grup bayrakları ve toplam sayaçlar karşılaştırılır.
Tam keşifte **337.728 float** karşılaştırıldı; boş tamponlarla sınırlı bir doğrulama değildir.

**Headless sınırı:** Godot’un dummy renderer’ı eski temas-gölgesi yolundaki `set_instance_transform`
yazımlarını `multimesh.buffer` üzerinden geri vermiyor (`[]`). İlk denemede yalnız bu API farkı testte
başarısızlık üretti. Bu kontrol düzeltildi: eski gölge dönüşümleri bağımsız paketlenerek yeni gölge
tamponuyla birebir karşılaştırılıyor; yeni gölge tamponunun MultiMesh’e atanması ayrıca kontrol ediliyor.
Geometri partilerinin doğrudan MultiMesh tamponları da karşılaştırılıyor. GPU piksel eşitliği ölçülmedi.

## Son kontrol seti

Godot **4.7.2 stable**, Intel **Core i7-14700HX**, headless; GPU/gamescope kullanılmadı.
Bütün Godot çağrıları ortak `work/locks/godot.lock` altında, `nice -n 10` ve kesin timeout ile sıralı çalıştı.
XDG/veri/önbellek/log çıktıları bu projenin `tests/artifacts/` dizinindedir.

| Kontrol | Sonuç | Kanıt |
|---|---:|---|
| `bash tests/run.sh -- --only terrain_rebuild` | **PASS 1177/1177**, exit 0 | `repo/tests/artifacts/terrain_rebuild/equality.log` |
| `bash tests/run.sh -- --only terrain,fog,decor,world,visib` | **PASS 2268/2268**, exit 0 | `repo/tests/artifacts/terrain_rebuild/targeted.log` |
| Eski/yeni keşif probu | **PASS**, 69 / 69 parça yeniden kurulumu | `repo/tests/artifacts/terrain_rebuild/reveal-before.log`, `reveal-after.log` |
| Statik Godot lint, önce/sonra | **PASS**, 0 hata; mevcut uyarı sayısı 56 → 55 | `repo/tests/artifacts/terrain_rebuild/lint-before.json`, `lint-after.json` |
| Diff uygulama ön kontrolü | **PASS**, 6 dosya | `patch --dry-run --batch -p1 -d repo_base` |

Hedefli takımın dosya toplamları (koşucu keşif kontrolü ayrıca +1):
`decor` 274/274; `decor_rebuild_batch` 11/11; `structure_world` 614/614;
`terrain_gpu` 69/69 (**adı GPU, bu koşusu headless geometri doğrulaması**);
`terrain_rebuild` 1176/1176; `world_spread` 37/37; `world_v4` 86/86.
Bu filtreyle eşleşen ayrı `fog` / `visib` adlı test dosyası yoktur; görünürlük/sis durumları yeni testte ve
terrain geometri testinde kapsanır. Son set içinde script/parse/engine hatası yoktur. Lintte yeni uyarı yoktur; üretilen test çıktısı
artık var olduğu için mevcut bir kaynak-yolu uyarısı kalktı.

### Keşif probu: aynı tohum 3, sekiz keşif, keşif başına 12 kare

Ana ağaçtaki `tests/artifacts/probe/reveal_cost.gd` kopyalanıp tekrar kullanılabilir
`tools/terrain_reveal_probe.gd` haline getirildi. Özgün `REVEAL` satırları korunur; ek özetler her
`_rebuild` çağrısını ve 96 karenin `w.terrain` CPU süresini toplar. İki süreç de aynı tohum 3 ile
çalıştı ve aynı hücre dizisini açtı: **0, 7, 17, 17, 17, 17, 17, 17**.

| CPU ölçümü | Eski | Yeni |
|---|---:|---:|
| Keşif, tek parça p50 | 0,867 ms | **0,364 ms** |
| Keşif, tek parça p95 | 3,361 ms | **0,995 ms** |
| Keşif, tek parça en yüksek | 4,499 ms | **1,514 ms** |
| Karedeki `w.terrain` p95 | 5,426 ms | **3,122 ms** |
| Karedeki `w.terrain` en yüksek | 8,727 ms | **4,576 ms** |
| Tam keşif, 64 parça × 3 tur, tek parça p50 | 1,510 ms | **0,413 ms** |
| Tam keşif, tek parça p95 | 2,069 ms | **0,594 ms** |
| Tam keşif, tek parça en yüksek | 2,144 ms | **0,692 ms** |

Bu ölçümde keşif p95 yaklaşık **%70,4**, en yüksek tek parça süresi **%66,3** azaldı.
`w.terrain` birden çok parçayı ve mevcut komşu bütçesini içerdiği için tek parça 2 ms hedefiyle
aynı metrik değildir. Sis/VFX/HUD maliyeti ayrıca sürer. Bunlar tek önce/sonra headless CPU ölçümleridir;
FPS/GPU sonucu veya bütün donanımlar için bir üst süre garantisi değildir. Görevde aktarılan 6–10 ms
önceki ölçümü bu ortamda birebir tekrarlanmadı; buradaki gerçek eski/yeni sayılar yukarıdadır.

## Yeniden çalıştırma

Proje kökünden (eşzamanlı GPU işi başlatmadan):

```bash
bash tools/bg.sh start terrain-rebuild-review 1200 -- \
  flock -w 900 /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock \
  timeout 900 nice -n 10 bash tools/terrain_rebuild_check.sh
bash tools/bg.sh wait terrain-rebuild-review 60
```

Son koşunun süreç kaydı: `repo/tests/artifacts/bg/terrain-rebuild-checks3.{pid,log,rc}`, sonuç `rc=0`.

## Kayıt, sınırlar ve teslimler

- **Kayıt geçişi:** gerekmez; kayıt sürümü/formatı ve görünürlük serileştirmesi aynı.
- **Mekanik/Python:** savaş, spec ve referans kodu değişmedi. Görevin “sonda tek kısa kontrol seti”
  talimatı gereği tam Godot/Python takımları, sandbox, import ve düzen denetimi bu turda çalıştırılmadı.
- **Host kapısı:** GPU/rendered görüntü doğrulaması Claude’a aittir; PASS sayılmadı.
- **Açık tasarım sorusu / yeni sanat ihtiyacı:** yok.
- `TODO.md` isteği Türkçe ve tamamlanmış durumla kaydeder.
- `terrain_rebuild.diff`: `repo_base` → `repo`, `diff -ruN --no-dereference`; `--- a/` / `+++ b/`
  başlıkları zaman damgasızdır; `.godot`, `tests/artifacts`, `__pycache__` dışarıdadır.
  `--no-dereference`, kopyalarda aynı duran kırık beceri sembolik bağlarını izlememek içindir.
- Diff SHA-256: `df259ff5b2f30b1e0b40a52d1df0b79f194432d974275684eea274c931bd2ed5`.
- `STATUS`: **DONE**.
