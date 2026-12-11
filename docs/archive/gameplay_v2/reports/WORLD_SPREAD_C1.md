> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/WORLD_SPREAD_C1.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# WORLD-SPREAD — C1 uygulama raporu

Durum: **DONE**. Kod ve başsız kabul tamamlandı. Görüntü üretimi, `COMMON.md` gereğince Claude ana makine kapısıdır.

## Yapılan iş

Claude'un 4 Aralık `TASK.md` tasarımı uygulandı. Yeni normal dört-yol koşuları `layout_v5` değiştiricisini
kaydeder. Eğitim kendi değiştiricilerini kullanır; eski kayıtların ve testlerin v1/v2/v3/v4 yolları korunur.
Yeni tasarım/denge önerisi yapılmadı; Python'da dünya üreteci bulunmadığından başvuru mekanikleri değişmedi.

`scripts/world/world_spread.gd`, eski yol iskeletinin kale dışındaki uzantılarını ×1,5 açar. Kale bileşiği,
dört kapı ve kaleye yaklaşım yolları korunur. Kamp sayıları ve saldırı/profil kuralları değiştirilmez.
İnsan yapıları (kabile, kervan, ocak, gözetleme kulesi ve tüccarlar) yoldan 1–2 hücre uzakta yerleşir;
vahşi yapılar (mağara, rün taşı, sunak, eser alanları) en az 3 hücre uzaktadır. İnsan yapılarına önce
iki hücre uzaklık denenir; böylece yolun hemen yanındaki mevcut inşa hücreleri korunur. Vahşi yapıların
çevresinde açık alan ayrılır. Yapılar ve tezgâhlar yola bakar; yalnız mevcut çeyrek dönüşler kullanılır.
Modellerin, kaynakların, sanatın ve kamera açısının boyutları değiştirilmez.

Kale bileşiğinin dışındaki dört hücrelik halka düz, kuru ve dekorsuz kalır; dört yol geçişi dışındaki hücreler
inşa edilebilir. Irmak, yükselti, büyük/küçük dekor, kamp ve yapı yerleşimi bu alanı kullanamaz.

Alan yetmezse içerik silinmez: her tohum için 64×64'ten başlayarak en küçük iki hücrelik büyüme adımı denenir
(üst sınır 128×128, her boyutta 12 sınırlı yerleşim denemesi). Tam içerik yerleşen ilk aday kullanılır.
Aday boyut da tohumlanmış akışın parçasıdır; böylece büyüme aynı başarısız yol adaylarını tekrar etmez.
Aynı tohum + bayraklar aynı sınırlı aday sırasını izler.

## Aralıklar: önce / sonra

Aşağıdakiler kaynak koddan türetilmiş sınırlar ve uygulanan kurallardır; görsel kalite ölçümü değildir.
Hücreler arası uzaklık, belirtilmedikçe en yakın ayak izi hücreleri arasındaki Chebyshev uzaklığıdır.

| Kural | Önce | V5 |
|---|---|---|
| Yapı ↔ yapı | Örtüşmeme; komşu hücreler mümkün (1) | En az 2 (`ceil(1×1,5)`), arada bir boş hücre |
| Yapı ↔ kamp | Örtüşmeme; komşu hücreler mümkün (1) | En az 2, kamp yol hücresi dahil |
| Kamp ayak izi ↔ kamp ayak izi | Örtüşen parça hücreleri kırpılıyordu; bağımsız boşluk şartı yok | En az 2 |
| Kamp merkezleri | En kısa dal 6 adım; merkezler arasında bağımsız alt sınır yok | Kuş uçuşu ve aynı yol ağacı boyunca en az 9 (`6×1,5`) |
| Dış yol iskeleti | Başlangıç üretecinin ölçüleri | Kale dışındaki boyuna ve yanal uzantılar ×1,5, hücreye yuvarlanır |
| Kale suru dışı açık inşa halkası | 5 hücre yarıçaplı bileşik dışında ayrı halka yok | Bileşik dışında 4 hücre (merkezden 6–9), yollar hariç tümü inşa edilebilir |
| İnsan yapısının yola uzaklığı | Bitişik: 1 | 1–2, önce 2 denenir |
| Vahşi yapının yola uzaklığı | Bitişik: 1; kavşak / yol sonu | En az 3; açık arazi cepleri |
| Yol haritası boyutu | Yalnız 64×64 | 64'ten itibaren 2 hücre adım; tam içerik sığan ilk boyut |

`data/structures_v1.json` içerik adetleri ve ayak izi boyutları korunur: 12 POI (iki kabile, iki kervan,
birer sunak/mağara/rün taşı/gözetleme kulesi/ocak, üç tüccar). Kamplar harita 1/2/3'te 8/9/10 olarak kalır.

## Kayıt uyumluluğu

Kayıt sürümü değişmez. Var olan değiştirici sözlüğündeki yeni boolean bayrak yeterlidir. Büyümüş boyut sis,
dünya sınırları ve kayda aktarılır. Yükleme ve harita geçişinde üreteç en küçük boyutu yeniden tohumdan hesaplar;
kayıtlı büyük boyuttan bir kez daha büyütmez. Eski bayraksız ve `layout_v5=false` çağrıları eski RNG akışını kullanır.

## Kabul sonuçları

| Kontrol | Durum | Sonuç |
|---|---|---|
| V5 dünya üreteci / deterministik tekrar / tüm yerleşim değişmezleri | PASS | 300/300 tohum; 299 harita 86×86, 1 harita 88×88; hata 0 |
| V2 mevcut dünya değişmezleri | PASS | 300/300 tohum; hata 0 |
| Her doğrulayıcıdaki eski 22×14 üreteç kontrolleri | PASS | Üç çalıştırmanın her birinde 20/20 tohum |
| V4 mevcut dünya değişmezleri | PASS | 300/300 tohum; hata 0 |
| İstenen hedefli test grubu | PASS | 18 dosyada 3077/3077 kontrol; çıkış 0 |
| V5 regresyon / canlı boyut / kayıt / Devam et önyükleme | PASS | Hedefli gruba dahil 37/37 kontrol |
| Gerçek eski kayıtlar ve donmuş harita özetleri | PASS | Hedefli gruba dahil 48/48 kontrol |
| Diff bellek içi uygulama kontrolü | PASS | 12/12 dosya güncel kopyayı aynen yeniden üretir; repo_base değişmedi |
| Tek istenen harita görüntüsü | NOT TESTED — ana makine kapısı | Başsız deneme: motor 0, PNG 0, deneme sarmalayıcı çıkışı 3 |

Hedefli günlükte script/parse hatası ve `ERROR:` satırı yoktur. Kapanışta 1217 ObjectDB örneği için
bir sızıntı uyarısı vardır; günlükte saklandı. Başsız kabul bir bellek sızıntısı temizliği iddiası değildir.

Güncel günlükler: `repo/tests/artifacts/world_spread/`. JSON sonuçları:
`repo/tests/artifacts/world-validation-roads-rev3-layout5.json`,
`repo/tests/artifacts/world-validation-layout2.json`, `repo/tests/artifacts/world-validation-layout4.json`.

Kabul sırasında düzeltilen iki hata: ilk başlatmada yeni testin desteklenmeyen `Vector2i.dot()` çağrısı
bileşen çarpımına çevrildi. Sonraki 300 tohum kontrolü 299/300 verdi (216 üretilmedi); büyüyen adaylar
boyuta bağlı akış kullanacak şekilde düzeltildi. Son v5 sonucu 300/300 ve bütün değişmezler temizdir.
İlk 299/300 sonucu `repo/tests/artifacts/world_spread/layout5-before-growth-fix.json` içinde korunur.
216 ayrıca hedefli test grubunda ayrı bir regresyon kontrolüdür.

İstenen son küme: v5 300 tohum; v2 ve v4'ün mevcut 300'er tohum değişmezleri; ardından
`bash tests/run.sh -- --only world,layout,roads,director,structure`. Tüm Godot işlemleri ortak
`work/locks/godot.lock` kilidi, `nice -n 10`, başsız kip ve sert zaman aşımı altında çalışır.

Tam Godot/Python/GPU/ithalat ve savaş sandbox takımları görevin son kısa kümesine dahil değildir;
birleştirmede Claude çalıştırır. Savaş veya rün kuralları değişmedi.

## Görüntü ve sınırlar

Görev tek `map_overview_shot.gd -- --seed 3 --reveal all` çalıştırması istiyor. Görevle birlikte gelen
`work/locks/COMMON.md`, makine çöküşleri nedeniyle “Godot runs only headless” ve “No GPU, no gamescope” diyor;
GPU/render kontrollerini DONE'u engellemeyen ana makine kapısı olarak tanımlıyor. GPU açılmadı.
Tek `tools/map_overview_shot.gd -- --out tests/artifacts/world_spread/overview --seed 3 --reveal all`
denemesi `--headless --audio-driver Dummy --quit-after 90` ile çalıştırıldı. Motor çıkışı **0**, PNG sayısı **0**;
sarmalayıcı doğru biçimde **3 / HOST_GATE** döndürdü. Bekleyen `frame_post_draw` başsız Dummy kipinde görüntü vermedi.
Gerçek capture yolu oluşmadı; hedef klasör `repo/tests/artifacts/world_spread/overview/` boş.
Kanıt günlüğü `repo/tests/artifacts/bg/world-spread-capture.log`, sonuç dosyası
`repo/tests/artifacts/world_spread/capture.rc` içindedir.

Görüntü denemesinde script/parse hatası yoktur. Erken kapanışın Dummy tanıları: 7 `ERROR:` satırı
(PagedAllocator, 1 kaynak ve 5 RID türü), 131 bağımlılık uyarısı ve 423 ObjectDB örneği uyarısı.
Bu deneme görsel PASS değildir. Yeni sanat ihtiyacı yok. Açık görsel konu: büyümüş haritanın mevcut
far/mid/near kadrajı ve yol cepheleri Claude tarafından GPU üzerinde görülmeli; bu çalışmada kadraj tasarlanmadı.

Claude'un ana proje kökünde, proje içi XDG dizinlerini ayarladıktan sonra çalıştıracağı tek capture komutu:

```bash
flock work/locks/godot.lock timeout 1200 nice -n 10 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --audio-driver Dummy --script res://tools/map_overview_shot.gd -- --out tests/artifacts/world_spread/overview --seed 3 --reveal all
```

Beklenen gerçek görüntüler: `tests/artifacts/world_spread/overview/3_far.png`, `3_mid.png`, `3_near.png`.
Bu dosyalar bu işte üretilmedi; varmış gibi teslim edilmez.

## Teslimatlar

- `work/world_spread/world_spread.diff`: yalnız kod/veri/testler; `a/` / `b/` başlıkları, zaman damgasız.
- `work/world_spread/REPORT.md`: bu rapor.
- `work/world_spread/STATUS`: `DONE`.
- İstek ve durum Türkçe `repo/TODO.md` içinde; uygulama notu `repo/docs/DECISIONS.md` içinde.
  Bu belgeler kod/veri/test sınırı nedeniyle diff'e dahil edilmez; birleştirmede ilgili kayıtlar ayrıca taşınmalıdır.