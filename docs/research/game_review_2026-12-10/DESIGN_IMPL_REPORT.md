# RuneCraft · 11 Aralık tasarım kararları

Uygulama `work/design_impl/repo` çalışma kopyasında hazırlandı. Yama tabanı `repo_base`. Karar kaynağı `docs/DECISIONS.md` belgesindeki «İnceleme sonrası açık tasarım kararları» bölümü. Bulguların izleri `docs/research/game_review_2026-12-10/` altında.

## Uygulama ve kanıt

| Karar | Oyun davranışı | Uygulama |
|---|---|---|
| E03 · Şampiyon | V3 şampiyonunun doğan canı ve önizlemedeki canı `run_v3.json` tablosu ve v3 dalga canından hesaplanır. Kasaba iki iri, kale iki elit iri eskort açar. Elit eskortlar sıradan dalga elit kotasından bağımsız. | `scripts/enemy_camps.gd:265`, `scripts/enemy_camps.gd:362`, `scripts/enemy_info.gd:31` |
| E06 · Temas | On yeni tür goleme temas hasarı verir. Çamur yavruları, kemik ve yağcı koşucu tabanını, bölünen ve zırhlı tür iri tabanını, kalan dört tür normal tabanı kullanır. Tabanlar sırasıyla 0,7 / 1,8 / 1,0 DPS. | `data/rune_mechanics_v1.json:5947`, `scripts/enemy.gd:382` |
| E11 · Yavrular | Çamur yavruları ve nekromant kemikleri için öldürme manası 0. Ebeveynin ödülü tür ve kademe kuralıyla ödenir. Python referansı aynı düşman tablosundan okur. | `scripts/game.gd:2247`, `data/rune_mechanics_v1.json:5983`, `rules/python/sim.py:2288` |
| L-09 · Mektuptan seçim | «Birini seç» gövde ve rün teklifleri, başlangıç eseri seçimiyle aynı kart bileşenini açar. Seçilen aday ikinci onayda teslim edilir. | `scripts/events.gd:1232`, `scripts/structures.gd:322`, `ui/structure_decision.gd:1423` |
| L-10 · Eser kurbanı | Kartlarda sahip olunan eserler görünür. Bedel ve ödül, seçilen eser ikinci kez onaylandığında işlenir. | `scripts/events.gd:1237`, `scripts/structures.gd:973` |
| AE-07 / TLC-04 · Lanetli kart | Sol üstte mevcut kafatası sigili, adın altında tek satır lanet adı ve kırmızı kenar. | `ui/card_v8.gd:195` |
| TXT-02 · Destekçi | Takılı rünün ipucu etkin Ally/Enemy modundaki derlenmiş SupportProgram'ı gösterir. Etki yüzdelerinde gövde gücü ve donör derecesi hesaba katılır. | `ui/hud_tooltip.gd:96`, `scripts/support/support_data.gd:246` |
| TF-04 · Defter | Şampiyon canı, yükseltilen rünün kule hızı, simya takası, katalog satırı ve tüketicisiz kristal etkisi canlı mektup kataloğundan çıkarıldı. Öncü Raporu yalnız işleyen çift dalga bonusunu gösterir. Tek seçeneğe düşen dört mektubun canlı kartı eski bekleyen mektuplar için saklanır. Katalog satırı laneti yeni paket havuzundan çıkarıldı. | `data/events_v1.json:656`, `data/merchants_v3.json:281`, `scripts/events.gd:843` |
| TLC-02 · Hacı Adağı | Sonraki haritada +2 azami kale canı. Bonus o haritada etkinleşir ve harita bitince düşer. | `data/events_v1.json:2302`, `scripts/events.gd:368`, `scripts/v3_artifacts.gd:188` |
| TF-06 · Hız | V3'te 5× herkese açık. | `scripts/game.gd:3017` |
| ND-6 · Dört tezgâh | Yerleşikler ve ziyaretçiler aynı dört tezgâhı paylaşır. Sığmayan ziyaretçi sırası sonraki haritaya taşınır. Eski kayıtlarda dördün üzerindeki yerleşikler sahipliklerini korur ve harita sırasıyla dönüşümlü açılır. | `scripts/bazaar_v3.gd:784`, `scripts/bazaar_v3.gd:1136` |
| Structure T05 · Tıklama | Şampiyon eser ödülü panelinin ekranı kaplayan katmanı, arka plan ve yan panel üzerindeki fare tıklamalarını tüketir. | `ui/relic_reward.gd:82` |
| S04 · Gözcü | Büyük dünyada gözcü korunur. V3 şeridinde gözcü ve gözcü kulesi bulunmaz. | `tests/test_design_decisions.gd:16` |
| Skill T08 · Rekor | Profil, seçilebilir başlangıç kademesi başına ulaşılan en ileri haritayı saklar. Aynı veya daha yüksek başlangıç kademelerindeki sınırı aşan haritanın ilk tamamlanan dalgasına, o dalganın işlenen İnancı üzerinden veri tablosundaki %20 eklenir. Harita 1 başlangıç sınırı. Aynı rekor tekrar ödenmez. | `scripts/run_v3.gd:308`, `scripts/enemy_camps.gd:370`, `scripts/game.gd:1292` |

S04 için mevcut uygulama regresyonla doğrulandı. Arayüzde yapı kararı kartları, mevcut eser yuvası, sigil ve renk token'ları kullanıldı. Görseller mevcut fabrika varlıklarından karşılandı.

## Denge ölçümü

`tools/balance_calc/model.py` ile tohum 1–32, başlangıç kademesi eklemesiz, mühürsüz, bütün başlangıç birlikleri öldürülmüş kabulü. Şampiyon canı zırh öncesi HP, şampiyon manası kampı yıkma bonusu. Dalga birliklerinin manası şampiyonun normal öldürme ödemesini içerir. Savaşta doğan yavrular ayrıca gösterildi. Önceki şampiyon hesabı `legacy_champions=True` seçeneğiyle yeniden üretildi ve altı haritada `repo_base` verisine karşı doğrulandı. Tam sayılar `repo/tests/artifacts/champion-mana-comparison.json` dosyasında.

| Harita | Kademe | Şampiyon HP, dalga bazında önce → sonra | Şampiyon bonus manası | Başlangıç birliklerinin öldürme manası | Dalga sonu manası | Bir bölünen ve 6 yavrusu | Bir kemik |
|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | 1 | D4 95,63 → 71,15 · D5 150,55 → 121,67 | 100,00 → 100,00 | 437,03 → 439,38 | 375,00 → 375,00 | 35,00 → 5,00 | 5,00 → 0,00 |
| 2 | 2 | D4 172,13 → 144,08 · D6 337,05 → 332,89 | 207,00 → 207,00 | 698,45 → 701,68 | 552,00 → 552,00 | 40,25 → 5,75 | 5,75 → 0,00 |
| 3 | 3 | D4 232,38 → 194,51 · D5 342,96 → 246,38 | 182,00 → 182,00 | 597,59 → 607,14 | 487,50 → 487,50 | 45,50 → 6,50 | 6,50 → 0,00 |
| 4 | 4 | D4 313,71 → 262,59 · D6 614,27 → 606,69 | 261,00 → 261,00 | 1.069,60 → 1.057,59 | 696,00 → 696,00 | 50,75 → 7,25 | 7,25 → 0,00 |
| 5 | 6 | D4 714,67 → 531,75 · D5 843,82 → 606,19 | 280,00 → 280,00 | 1.063,12 → 1.052,19 | 656,25 → 656,25 | 61,25 → 8,75 | 8,75 → 0,00 |
| 6 | 7 | D4 771,84 → 646,07 · D6 1.511,34 → 1.492,69 | 342,00 → 342,00 | 1.794,31 → 1.800,55 | 912,00 → 912,00 | 66,50 → 9,50 | 9,50 → 0,00 |

Tablodaki birlik manası farkları değişen şampiyon tehdit payı ve eskort bileşiminden geliyor. Nekromantın kendi öldürme ödemesi haritanın normal kademe ödemesiyle sürüyor. Hesap analitik. Godot regresyonu elit eskort doğumunu ve goleme temas hasarını, sandbox da çalışan savaş ve hasar kaydını doğruladı.

## Kayıt uyumu

- Var olan kayıt şeması kullanılır. Eski bekleyen mektuplar aynı olay kimliğiyle açılır. Önceki otomatik seçim çağrısı geçerli. Yeni kart seçiminin açık aşaması ve adayları gerçek oyun kaydet/yükle testinde korundu.
- Eski şampiyon önizlemesi şampiyon dalgası başladığında v3 tablosuna göre yeniden hazırlanır. Eski katalog satırı laneti yüklemede ayıklanır. Daha önce üretilmiş paketlerdeki eşya ödülü ve derecesi korunur.
- Rekorlar profil hesabına yazılır. Eski profilin kademe başına geçmiş harita verisi bulunmadığında bu ilerleme ulaşılacak haritalardan başlayarak kaydedilir. Rekor ödeme işareti, eski bir koşu anlık görüntüsünden aynı bonusun tekrar tahsil edilmesini önler.

## Kabul

- **Godot 4.7.2 · PASS (iki kilitli çağrıda tam kapsam).** `bash tests/run.sh` tek çağrıda 1.200 saniye sınırına ulaştı. O çağrıda tamamlanan 226 dosya 41.984/41.984 kontrol geçti. Kalan 13 dosya aynı koşucuda `--only` ile tamamlandı ve dosya içi 567/567 kontrol geçti. Birleşik sonuç **239/239 dosya, 42.551/42.551 kontrol**. Yeni karar dosyası 62/62, şampiyon önizlemesini de içeren odaklı tekrar 443/443. Makine sınırı nedeniyle tam tekrar ve son parça CPU 8 ve 10 üzerinde çalıştı. Kanıt `tests/artifacts/bg/design-full-confirmed.log` ve `tests/artifacts/bg/design-headless-tail.log`.
- **Sandbox · PASS.** `tools/sandbox.sh` gerçek sonuç üretti. 52,0 simülasyon saniyesinde 60 öldürme, 0 kaçak ve 1.608 gerçek hasar kaydedildi. Kanıt `tests/artifacts/sandbox-smoke.json`.
- **İçe aktarma ve düzen · PASS.** Kilitli `tools/import_check.sh` ve `tools/verify_layout.py` geçti. Düzen denetimi üç onaylı kaynak varlığın hash'ini doğruladı. Çalışma kopyasında eksik olan orijinal doğrulama girdileri ana projeden alındı. Bu kopyalar `tests/artifacts/validation-inputs/` altında saklanıyor. Kanıt `tests/artifacts/bg/design-import-final.log` ve `tests/artifacts/design-layout-final.log`.
- **Görsel kabul · Claude aşaması.** 1920×1080 ve 2560×1440 GPU yakalamaları ve `docs/UI_RULES.md` görsel denetimi.
- **Python · PASS.** Tam `bash tests/python/run.sh` çıkışı 0. 55 unittest grubunda 667 test, 663 geçti ve 4 kayıtlı atlama. Derleyici eşliği 3.098/3.098 temel tarif, 219/219 seçili tarif, 31/31 alan tarifi, 650/650 yönlü Rüzgâr ve 635/635 seçili aşı vakası. Eser eşliği 13/13 ve 39 karşılaştırılan değer. Ek Godot kontrolleri 1.299/1.299. Kanıt `tests/artifacts/bg/design-python-confirmed.log`.
