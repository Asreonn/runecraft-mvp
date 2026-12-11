> ARCHIVED 2026-12-11: moved from `docs/reports/agents/TEXT_V2_C1_REPORT.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# TEXT-V2

**DONE** · Uygulama ile başsız Godot ve Python kabulü tamamlandı.

## Teslim

- 63 eserin İngilizce adı, kart satırı ve tam kuralı elden geçirildi. Türkçe karşılıkları aynı yer tutucularla yazıldı. Değerler eser kataloğu ve uzmanlık etki kayıtlarına bağlanıyor. En uzun doldurulmuş kart satırı İngilizcede 54, Türkçede 61 karakter.
- 14 rünün kimliği, 70 yeteneğin adı ve açıklaması ve mevcut aşı, inceleme ve bilgi balonu metinleri güncellendi. Konak ve donör için derece açılışları gösteriliyor. İç içe aşılar, tetikleyen olay ve eklenen davranışla katman katman okunuyor.
- `scripts/enemy_info.gd`, yedi düşman türü için yerelleştirilmiş ad, rol, açıklama, karşı hamle ve direnç metni döndürüyor. Can ve kalkan azami değer, hız karo/sn, zırh ve kontrol direnci 0–1 oranıdır. Özellik verileri geçerli dalga ve haritaya göre ölçeklenir. Oyun verilmezse ilk haritanın ilk dalgası kullanılır. Kamp şampiyonu `boss` türündedir. Kamp üretiminde ayrı affiks bulunmadı.
- `TEXT_REVIEW.md`, iki dilde 63 eser, 14 rün kimliği, 70 yetenek ve gerçek açıklayıcıdan 12 tarif için önceki ve yeni metinleri içeriyor. `text_v2.diff`, `repo_base` üzerine uygulanabilir yama.
- Mekanik, eser ve ağaç veri dosyaları tabanla bayt düzeyinde eşleşiyor. Kayıt şeması ve göç gereksinimi aynı. Yeni sanat varlığı veya görsel karar gerekmiyor.

## Aşı kuralları

| Kural | Metinde gösterilen sonuç |
| --- | --- |
| G2–G5 yetenek seçimi | Seçilen davranış ve ona bağlı alt aşılar taşınır. Doğrudan hasar ve taşınan vuruş yükleri konak elementini kullanır. Hedef ve kule sahipliği tetikleyen olaydan gelir. `scripts/rune_lib.gd:1039` |
| Durum ve dönüşüm | Bağımsız `ApplyStatus` kendi durum ailesini ve donör elementini korur. Bir dönüşüm konak durumunu veya çağrısını değiştirir, gerektiğinde derleyicinin belirlediği uyum etkisini üretir. `scripts/rune_lib.gd:1039` |
| G1 yetenek seçimi | Donör eşyanın derecesinde açık doğal saldırı, kendi elementiyle çalışır. Donörün doğal çağrısı olay yerinde mini birim, Meteor gecikmeli düşüş üretir. Bir çağrıyı düzenleyen yüksek derece yeteneği tek başına donörün çağrısını üretmez. `scripts/rune_lib.gd:873`, `scripts/combat_propagators.gd`, `scripts/minis.gd` |
| Konak durumunu yayma | Etki taşıyan bir olaydaki yayıcı, eldeki konak durumunu veya itişi iletebilir. Yanma tikindeki Zincir, Yanma’yı yayar. Ayaz Halkası gibi etkilerde biçim, erişim ve aralık da açıklanır. `scripts/combat.gd:691`, `scripts/combat_statuses.gd:552` |
| İç içe güç aktarımı | Metin, önceki olaydan gelen gücü ve derleyicinin temas başına ayarını ayrı gösterir. Temas oranı `R = max(1, N/N0)`, hasar çarpanı `R^-0,3 × 1,35^(d−1) × derece katsayısı`. Gerçek temas tahmini aşarsa savaşta ek azaltma olabilir. Derinlik katsayısı tek başına zayıflatmadığı için zayıflama yalnız ilgili adımda belirtilir. `scripts/rune_lib.gd:594`, `scripts/combat.gd:1337` |

Oyuncunun tarifinde Zincir’in her isabet eden sekmesi Köz Sıçraması için tetik sağlar. Köz Elektrik hasarı verir ve kendi temas çarpanı ×0,71’dir. Her Zincir sekmesi öncekinin gücünün %78’ini taşır. Üçüncü katmandaki Çarpma elementli Meteor, Köz Sıçraması’nın gücünün %35,7’sini devralır ve kendi temas çarpanı ×0,99’dur. Çatal Ark’a bağlı G1 Zehir Tiki, donörün Zehir elementindeki doğal saldırısını çalıştırır. Kullanıcının kayıt analizindeki %1,2 Meteor ve %85 Zehir payları o koşuya aittir. `repo/docs/reports/BUILD_ANALYSIS_2026-11-30.md`

Şifacı’nın iyileştirmesi, durum sürelerini kısaltması ve güçlendirmeleri veriden açıklanıyor. Donma ve Sersemletme şifa dalgasını geciktirir. Zehir şifa alacak hedefte iyileşmeyi baskılar. İyileşme Baskısı yuvasının aşı tetiği çalışma zamanında bağlanmadığı için açıklayıcı bu yuvayı etkin göstermiyor. `scripts/enemy_support.gd:25`, `scripts/enemy_support.gd:68`

## Kabul

| Denetim | Sonuç |
| --- | --- |
| `bash tests/run.sh` | **32.003/32.003**, 167 dosya, çıkış 0 |
| Odaklı metin ve API | 5.842/5.842. Eser 1.165/1.165, aşı açıklayıcısı 50/50, derlenmiş örnekler 304/304, düşman bilgisi 100/100, EN/TR sözleşmesi 2.543/2.543 |
| `bash tests/python/run.sh` | Çıkış 0. 48 unittest grubunda 546 vaka, 543 başarılı, 3 atlanan |
| Python ek denetimler | ST3 1.299/1.299. Derleyici eşliği 3.098/3.098 temel ve iç içe, 219/219 seçili donör, 31/31 alan, 650/650 Rüzgâr, 635/635 aşı kipi. Eser eşliği 13/13 ve 39/39 değer. Her iki monotonluk geçişinde 462 ekleme, %2’nin üzerinde düşüş yok |
| 130 QA senaryosu | Üretilmiş fikstür 130/130 aynı. Godot savaş matrisi 1.293/1.293 |
| Sandbox | Gerçek sonuç dosyası çıktı ve çıkış 0. 52 ölçüm saniyesi, 71 çıkan düşman, 60 öldürme, 0 kaçak, 1.846,7 gerçek hasar, 190 aşı tetiği |

Son koşu günlükleri `repo/tests/artifacts/bg/text-v2-accept-godot.log` ve `repo/tests/artifacts/bg/text-v2-accept-python.log` altında. Sandbox sonucu `repo/tests/artifacts/text-v2-sandbox.json`.

## Değişen test beklentileri ve kabul altyapısı

- `tests/test_artifact_texts.gd` yönlendirme yarıçapı, Eser Bekçisi istisnası, ilk kule ve şampiyon koşullarını tam kuralda arıyor. Kart satırı için ad, yer tutucu ve 70 karakter sınırı ayrıca denetleniyor.
- `tests/test_craft_explain.gd` ve `tests/fixtures/craft_explain/golden.json`, önceki sözcük kalıplarının yerine gerçek olay zincirini ve doğal tetiklenmeye göre ölçeği denetliyor. Yük taşıyan Gök Parçaları, donör ve alt yetenek metninde Yük yayılımıyla doğrulanıyor. 19 tarif ve kayıt örneğinin iki dildeki özetleri yeniden üretildi.
- `tests/test_describe.gd` ve `tests/test_enemy_info.gd`, Elektrik mirasını, durum ailesini, mini çağrının donör elementini, zayıflayan üçüncü katmanı, derece satırlarını ve yedi düşmanın bilgi sözleşmesini sınar.
- `tests/test_meta_level_ui.gd` ve `tests/test_toast.gd` 1920×1080 masaüstü penceresini kurup geri yükler. Tabanda fiziksel 64×64 başsız pencere mantıksal 1080×1080 yüzey oluşturuyordu. Bu koşulda yeniden üretilen üç eski yerleşim hatası, amaçlanan masaüstü boyutunda mevcut beklentilerle geçti. Üretim yerleşimine dokunulmadı.
- `tools/crafting_v4/build_130_fixtures.py` arşivdeki yetenek adlarını aynı QA dosyasındaki kimliklerden çözüyor. `rules/python/resolver.py` kilit notlarını Godot ile aynı Türkçe anahtar ve yetenek adıyla derliyor.
- `tools/meta/trees_v3.py` ve `tools/meta/trees_v3_locale.py` kabul sırasında topolojisi aynı ağaçların onaylı düğüm konumlarını ve değerleri aynı yerelleştirme dosyalarını koruyor. ST3 testinin beklentileri aynı.

## Ana makine denetimleri ve çalışma kaydı

- Son `tools/import_check.sh` çıkış 1. Başsız editör içe aktarmayı bitirdi. Dört hata satırı sandbox’ın TCP dinleme engeline ait iki `ERR_CANT_CREATE` çiftidir. Görüntülü UI/world denetimi ana makine adımıdır.
- `tools/verify_layout.py` taban ve çalışma kopyasında aynı 10 bulguyu veriyor. Paketlenmemiş üretim kaynakları, kanonik beceri dosyası, kaynak bağları ve `.gdignore` işaretleri bu kopyanın ana makine doğrulamasına kalıyor.
- İlk envanterde `COMMON.md` okunmadan önce bir kez salt okunur `git status` çalıştı. Teslim yaması `repo_base` ile doğrudan dosya karşılaştırmasından üretildi.
