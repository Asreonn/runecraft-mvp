> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/DIRECTOR_V1_REPORT.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# DIRECTOR-V1 — Gameplay V2 Aşama C

Uygulama çalışma kopyasında. 2 Aralık düzeltmeleriyle kabul ölçümleri yeniden çalışıyor.

## Uygulama

- `data/camps_v2.json` altı savaş profili, dört arketip, şampiyon çarpanları, ödüller ve planlayıcı katsayılarını tanımlar. Harita 1–3 sırasıyla 8, 9 ve 10 kamp üretir. Üç düşman yolunun dışındaki yol için mevcut yapı yerleşim kurallarıyla bir yapı ayrılır. Aynı yoldaki kamplar farklı profilleri kullanır. Harita 2’de mağaranın sığmadığı üç aday ayrıntılı olarak doğrulandı. Üreteç gereken yapı adedi sığmazsa yerleşimi arazi oluşturmadan yeniden dener.
- Saf GDScript planlayıcısı tohum, kamp durumu ve son iki dalganın cephe geçmişiyle çalışır. İlk iki dalga en öndeki kamplara ayrılır. Sonraki dalgalarda ana yol sınırları, profil eşikleri, şampiyon kuralı ve kalan saldırı kapasitesi uygulanır. Tekrar bekleyen şampiyon sıradaki uygun saldırının yerini alır. İkinci kaçış kampı ödülsüz dağıtır. 5. dalgadan itibaren uygun dalgalarda %15 olasılıkla bir saldırı aynı yoldan ikinci bir kampla değiştirilir. İlk %65 içinde son saldırısı kalan cephenin önceliği 0,20 ile çarpılır.
- Ana yolun tehdit payı kamp tehdit sınıflarıyla ağırlıklandırılır. Aynı yoldaki kamplar tek cephe payını bölüşür ve aynı hareket alanını paylaşır. Her kamp kendi asker akışını, öldürme ve kaçış kaydını ve şampiyon sonucunu taşır.
- Çözümlemede kamp sonuçları kimlik sırasıyla işlenir, dalga manası bir kez ödenir, yapı ve eser kararları sırayla açılır. Otomatik kayıt son karar kapandıktan sonra çalışır. Son kampın durumu kesinleşince harita boş dalga üretmeden biter.
- Kayıt biçimi v14, kamp durumlarını, görülen türleri ve son iki saldırı grubunu saklar. Aşama B kayıtları kendi haritalarını aynı yerleşim üreteciyle yeniden açar ve tamamlanan tekli saldırı sayısını kamp durumlarına dağıtır. Klasik harita ve yol ağı bayrağı olmayan kayıtlar eski zamanlayıcıyı kullanır. Güncel kayıt testleri `SAVE_VERSION` üzerinden doğrulanır. v13'ün kaynak baytları `.pre_v14.json` dosyasına alınır, v12 ve öncesine ait `.pre_v13.json` yedekleri korunur.
- Hazırlıkta mevcut bayrak modeli ve mevcut yol vurgusu yalnız bir sonraki saldırının kapılarını gösterir. HUD'daki 28 px fabrika okları kamera yönüyle döner ve tıklanınca kapıya odaklanır. Savaşta mevcut üç yuvalı düşman şeridi son görünen türlerle güncellenir. Kamp kartı keşiften sonra arketipi, görülen türleri, ayakta/yenildi/dağıldı durumunu ve kalan saldırı sayısını gösterir. Oyuncu gözlem aracında aynı keşif sınırı geçerlidir.
- Dev Mode, park edilen yol ağı kampanyasının kalan dalgalarını mevcut teşhis panelinde gösterir.

## Sayısal seçimler

D18 başlangıç bütçesi güncel ilk kampın ilk dalgasından **1,9**, son dalga çapa bütçesi bugünkü 25. dalgadan **227** ve harita çarpanı mevcut kampanya verisinden **1,08** olarak alındı. Hedef dalga sayıları **15 / 15 / 16**. Kasabanın iki refakatçisi mevcut `brute` birimini kullanıyor. Eser ağırlıkları mevcut patron tablolarından kamp arketipine göre seçiliyor. Rün mekaniği verisi ve Python referansı bu aşamada değişmedi.

## Kabul kanıtı

| Kontrol | Durum | Kanıt |
|---|---|---|
| Yerleşim denetimi | PASS | `repo/tests/artifacts/director-layout.log` |
| Kısa Godot doğrulaması | PASS | 1.480/1.480. Yönetmen 51/51, Crafting v4 860/860, kayıt 213/213 ve kayıt işlemi 28/28. |
| Godot tam testleri | BEKLİYOR | `repo/tests/artifacts/director-full.log` |
| Python tam testleri | BEKLİYOR | `repo/tests/artifacts/director-python.log` |
| Üç haritada 300'er tohum | BEKLİYOR | Harita 1 ve 2 yeni üreteçte 300/300. Harita 3 sürüyor. |
| Yönetmen simülasyonu | PASS | Harita başına 10.000, toplam 30.000 tohum, 131,701 sn. Sıfır kilitlenme, kayıp saldırı, kural ihlali ve %25 altı cephe. |
| Klasik savaş sandbox karşılaştırması | PASS | Başlangıç ve son JSON baytları aynı. 52 sn, 71 doğan, 60 ölen, 0 kaçan, 1.846,7 gerçek hasar ve 35,51 gerçek DPS. |
| Godot varlık içe aktarma | HOST | İçe aktarma gerçekleşti. Sandbox editör TCP soketini açamadı. |
| GPU ve UI görüntüleri | HOST | COMMON.md uyarınca Claude'un makinesinde koşulacak. |


## Yönetmen ölçümleri

| Harita | Dalga / saldırı | Planlı ortak saldırı / uygun dalga | En erken cephe tükenişi medyan / p10 / min | En uzun sessizlik medyan / p95 | Son üç dalgada en yoğun cephenin medyan payı | Tekrarlı koşu süresi medyan / p95 / maks. |
|---|---:|---:|---:|---:|---:|---:|
| 1 | 15 / 25 | 11.785 / 78.697 (%14,98) | 14 / 13 / 11 | 3 / 6 | %50 | 16 / 17 / 19 |
| 2 | 15 / 28 | 14.193 / 94.805 (%14,97) | 14 / 13 / 11 | 3 / 4 | %43 | 16 / 17 / 19 |
| 3 | 16 / 31 | 15.172 / 101.558 (%14,94) | 15 / 15 / 12 | 3 / 4 | %43 | 17 / 18 / 20 |

Sessizlik ölçümü, bir cephe tamamen tükenene kadarki boş dalgaları sayar. En düşük yol etkinliği harita 1–3 için sırasıyla %26,67, %40 ve %37,50. Ardışık dalgalarda en az bir ortak yön sayıları
82.655/140.000, 105.975/140.000, 120.442/150.000. Yön kümelerinin tamamen aynı olduğu çiftler sırasıyla 18.149, 13.351 ve
16.654. Aynı kampın arka arkaya çıktığı dalga oranları %0,825, %0,243 ve %0,052. Kaçınılabilir tekrar sayısı sıfır.

Planlayıcı, arazi ve savaş sahnesi kurmadan gerçek yol ve kamp üreteciyle çalıştırıldı. Harita başına 20.000 hedefli
yeniden saldırı ve ikinci kaçış denemesi geçti. Süre dağılımı için ayrıca her tohumda ilk şampiyon kaçışı %20,
tekrar kaçışı %50 olarak örneklendi. Bu ölçüm kale canı ve oyuncu başarısı varsaymıyor. Her dalganın cephe dağılımı,
tekrar sayısı ve dağılan kamp histogramları `repo/tests/artifacts/director_sim/summary.json` ve `histograms.csv` içinde.

## Görsel devir

Mevcut `camp4_banner.glb` ve `icon.ui.arrow` kullanılıyor. Tasarım belgesindeki `icon.ui.front` çapraz kılıç glifi sonraki fabrika çıktısı olarak bekliyor. GPU incelemesinde bayrağın duvarla hizası, yolun kamera köşelerindeki okunurluğu ve 1920×1080 ile 2560×1440 HUD yerleşimi doğrulanacak. Mevcut düşman şeridi üç portre taşıyor. Savaşta üçten fazla tür görüldüğünde şerit son üç türü gösteriyor. Tüm türlerin aynı anda görünmesi istenirse bunun yerleşimi Claude'a açık.