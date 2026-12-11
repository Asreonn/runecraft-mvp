> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/ROADS_V1_REPORT.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# ROADS-V1 · Gameplay V2 Aşama B

- [~] Görev, D7–D13 ve ortak çalışma kuralları okundu. Çalışma kopyası üzerinden ilerleniyor.
- [~] 1. Dört ana yol, dal ve kapı grafiği eklendi. Nehir geçişi mevcut üretici üzerinden çözülüyor.
- [~] 2. Tohuma bağlı 2/2/3 kamp dağılımı, arketip verisi ve mevcut kamp dekorlarının ayak izleri eklendi.
- [~] 3. Yapı ve tüccarlar için mesafe, düğüm türü ve adet kuralları genel yerleştiriciye bağlandı.
- [~] 4. Düşman hareketi, itme/çekme, rota alanları ve çağrı hedefleri düşmanın eğrisine bağlandı. Ortak gövde için kapıya kalan mesafe eşitleniyor. Rota alanı aynı fiziksel kenarı arıyor, çarpışma gerçek konumla çözülüyor.
- [~] 5. Ara dalga takvimi, en yakın kamptan başlayarak yolları sırayla dolaşıyor. Bir kampın son saldırısı şampiyonla geliyor ve kaçan şampiyonun saldırısı tekrar ediliyor.
- [~] 6. Keşfedilen geçerli hücreler yerleşime açık. Kale alanı ve kamp ayak izleri kalıcı olarak ayrıldı.
- [~] 7. Kapsama aracı eklendi. Yarıçap önerisi 7 karo, 100 tohumluk ölçüm sırada.
- [~] 8. `validate_worlds --roads` aynı adımdaki rota maskelerini, dört ağaç, ayak izleri, köprüler ve tohum tekrarıyla denetliyor. 300 tohumluk koşu sırada.
- [~] 9. Test dosyasına üç kapıda kaçış, ortak gövde trafiği, ayrı dalda itiş, şampiyon tekrarı ve kayıt devamı eklendi. Dondurulmuş klasik ve büyük harita özetleri de denetleniyor.

### Kapsama ölçümü

- [x] 7. Tohum 1–100, 64×64, kale alanı yarıçapı 7, kule menzili 4. Üretim 100/100. Geçerli 246.738 inşa hücresinden **0** hücre, en az üçer karo ile iki ana yolu birden kapsadı.
- Kale çevresindeki 19.967 geçerli hücrenin **0** tanesi iki yolda birer karo bile gördü. Bu kontrol kale alanı sınırının dört karo dışına kadar yapıldı.
- Kuzey, doğu, güney ve batıda en az üç karo gören hücre sayıları sırasıyla **15.733 (%6,38)**, **15.323 (%6,21)**, **15.807 (%6,41)** ve **15.199 (%6,16)**.
- En yüksek tek-yol kapsaması tohum 2'de `(46, 34)` hücresinde 17 karo. Bu hücre doğu yolunu kapsıyor. Tohum başına ölçüler `repo/tests/artifacts/road-coverage.json` dosyasında.

### Claude için görsel galeri

- [x] 10. Aşağıdaki sekiz komut çalışma kopyasının kökünden çalıştırılabilir. Tohum 2, iki nehir ve 17 karoluk sıra dışı tek-yol kapsaması için seçildi. Uzak, orta ve yakın çekimler `tests/artifacts/roads-gallery/` altına yazılır.

```bash
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
timeout 180 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/map_overview_shot.gd -- --roads 1 --seed 1 --reveal all --out "$PWD/tests/artifacts/roads-gallery"
timeout 180 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/map_overview_shot.gd -- --roads 1 --seed 2 --reveal all --out "$PWD/tests/artifacts/roads-gallery"
timeout 180 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/map_overview_shot.gd -- --roads 1 --seed 3 --reveal all --out "$PWD/tests/artifacts/roads-gallery"
timeout 180 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/map_overview_shot.gd -- --roads 1 --seed 5 --reveal all --out "$PWD/tests/artifacts/roads-gallery"
timeout 180 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/map_overview_shot.gd -- --roads 1 --seed 7 --reveal all --out "$PWD/tests/artifacts/roads-gallery"
timeout 180 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/map_overview_shot.gd -- --roads 1 --seed 11 --reveal all --out "$PWD/tests/artifacts/roads-gallery"
timeout 180 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/map_overview_shot.gd -- --roads 1 --seed 17 --reveal all --out "$PWD/tests/artifacts/roads-gallery"
timeout 180 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/map_overview_shot.gd -- --roads 1 --seed 23 --reveal all --out "$PWD/tests/artifacts/roads-gallery"
```

- Var olan `path_t` modeli kavşakları yeterince okunaklı gösteriyor mu? Galeride dere geçişine komşu ve bağımsız kavşaklar incelenebilir.
- Kale alanının duvar, köşe ve dört kapı modülü hangi onaylı parçalarla gösterilecek? Kapı hücreleri ve alan sınırı bu parçaların yerleştirileceği konumları sağlıyor.

### İlk doğrulamalar

- [x] 1–3. Geometri ayarı sonrasında ilk 12 tohumun 12'si yol, kamp, yapı ve nehir değişmezlerini sağladı. Geniş örneklem 300 tohum.
- [x] 4–6 ve 9. Hedefli koşu **169/169**. Üç kapı, ortak gövde, dal itişi, şampiyonlu dalga ve kayıt yükleme geçti. Dondurulmuş klasik ve büyük harita bileşenlerinin özetleri eşleşti.
- [!] İçe aktarım önbelleği üretildi. `tools/import_check.sh` korumalı ortamda editor TCP soketini açamadı. Görsel kabul Claude'un makinesinde.
- [!] `tools/verify_layout.py` çalışma kopyasında on eksik üretim dosyası/dizin kaydı bildirdi. Aynı rapor olduğu gibi `repo_base` kopyasında da üretildi.

### Uygulama kararları

- Kamp eğrisi kamp hücresinden başlayıp kapı merkezinde biter. Hareket, ileri/geri kontrol ve çağrıların hedef öngörüsü bu eğride hesaplanır. Gövde yolundaki ilerleme kapıya kalan mesafeye göre karşılaştırılır. Yol alanları hedefi kaynak eğriye ancak aynı ana yolun aynı fiziksel kenarındaysa yansıtır. Yakınlık aramasında kapıya göre hizalanan kovalar, gövde temasında dünya konumuna dayalı tarama kullanılır. Zincir sırası mevcut konum, durum önceliği ve düşman kimliği sözleşmesini kullanır.
- Geçici takvim en kısa kamp rotasından başlar, pusula sırasıyla düşmanlı yolları dolaşır ve her yolda kapıya en yakın bitmemiş kampı seçer. Mevcut küresel tehdit bütçesi ve seçilen kampın bileşimi kullanılır. Hafif şampiyon, eskort ve savaş beyi etiketleri ile arketip tehdit çarpanları Aşama C verisi olarak kayıtlıdır.
- Kayıt sürümü değişmedi. Harita, kamp ayak izi ve takvim tohum ile `roads_v1` bayrağından üretilir. Tamamlanan dalga, tekrar yüklemede kamp durumunu ve bir sonraki saldırıyı belirler. Kalıcı kamp ayak izleri kayıt yükleme sırasında da yapılaşmaya kapalıdır.
- Yapı mesafeleri bağlı oldukları kapıdan yol boyunca sayılır. `dead_end` her terminali, `branch_end` yalnız dal uçlarını kabul eder. Tüccarlar aynı genel yerleştiriciyi kullanır.

### Başsız ölçüm komutları

```bash
export XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data"
export XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config"
export XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
flock ../../locks/godot.lock timeout 1200 nice -n 10 bash tests/run.sh
timeout 1200 nice -n 10 bash tests/python/run.sh
flock ../../locks/godot.lock timeout 1200 nice -n 10 bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/roads-classic-after.json
flock ../../locks/godot.lock timeout 1200 nice -n 10 godot --headless --path . --script res://tests/world/validate_worlds.gd -- --roads --seeds 300
flock ../../locks/godot.lock timeout 1200 nice -n 10 godot --headless --path . --script res://tools/road_coverage.gd -- --seeds 100
python3 tools/road_coverage.py
```

### 300 tohumluk doğrulama

- [x] 8. **300/300 (%100)** geçerli, 64×64, tohumlar 1–300. Tüm tohumlarda harita tekrar üretildi ve baytları eşleşti. Dört yol, üç düşmanlı yol, 2/2/3 kamp, kapıya bağlı rotalar, yapı ayak izleri, ayrık yol kenarları ve nehir/köprü kurallarında sıfır hata. Klasik üretici ek kontrolü **20/20**.
- Tek nehir 217 haritada, iki nehir 83 haritada. Sakin yol kuzey/doğu/güney/batı sırasıyla 85/71/80/64 defa seçildi. Ana yollar 30–38 karo, ortalama 33,66. İlk üretim ortalaması 337,00 ms, tepe 427,23 ms. Ham sonuç `repo/tests/artifacts/world-validation-roads.json`.

### Klasik harita karşılaştırması

- [x] `tools/sandbox.sh docs/sandbox/user_combo.json` gerçek savaş ölçümü üretti. İki sonuç dosyası bayt düzeyinde aynı (SHA-256 `afbbc06dac2960391e5839d4bc4849442715502df8cb54d9817d64828952fc7d`). 52 saniye, 71 doğuş, 60 öldürme, 0 kaçış, 1.846,7 gerçek hasar ve 35,51 gerçek DPS. Dosyalar `repo/tests/artifacts/roads-classic-{before,after}.json`.
- [x] Tohumlar 3, 7 ve 54776 ile üç klasik ve üç bayraksız büyük haritanın tam harita bayt özetleri `repo_base` ile **6/6** aynı. Özetler `repo/tests/artifacts/roads-legacy-{before,after}.json`.
- [~] Tek komutlu Godot koşusu 650 saniyelik dış sınıra zanaat matrisinde ulaştı. Biten 29 dosyadaki 5.857 kontrol geçti. Kalan dosyalar aynı çalıştırıcıyla gruplara alındı. V3 kamp testi önceden tamsayı isteyen metoda düğüm veriyordu. Kamp indeksini geçecek şekilde düzeltildi ve yeniden koşuya eklendi.
- [x] Zanaat matrisi **1.293/1.293**, düzeltilen v3 kamp testi **31/31**.
- [~] Yapı kaydı ve v4 kamp testlerine eski girdi biçimi düzeltmeleri uygulandı. Ortak kilit doluyken ilk yeniden denemeler bekleme sınırına ulaştı. Birleşik yeniden deneme ve tam Python paketi sırada.
- [x] Python'un kilit gerektirmeyen 28 ek grubunda **318** unittest vakasından **315** geçti, **3** koşullu olarak atlandı. Spec ve 130 zanaat senaryosu doğrulaması da geçti.
- [x] Son yeniden koşu **244/244**. Yapı kaydı **157/157**, v4 kamp/harita **86/86**.
- [x] Godot dosya toplamı **174/174** ve **32.696/32.696** kontrol. Toplam, ilk koşudaki tamamlanmış dosyalar ile kalan grupların ve düzeltilen üç testin son geçerli sonuçlarından oluşur. Tek süreçli koşunun çıkışı 124. Koşu kapanışında bilinen Dummy renderer RID kayıtları kaldı.