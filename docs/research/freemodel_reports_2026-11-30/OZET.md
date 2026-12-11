# Ücretsiz model raporları — Claude doğrulama özeti (30 Kas)

Beş rapor (nemotron-ultra + openrouter/free, salt okunur kopya): `economy.md`, `runes.md`, `artifacts.md`,
`enemies.md`, `structures.md`. Modeller hata yapıyor; aşağıda her önemli bulgu koda/veriye karşı kontrol edildi.
**Hiçbiri henüz uygulanmadı** — öneriler senin kararın.

## Doğrulanan, değerli bulgular

| Alan | Bulgu | Kanıt |
|---|---|---|
| Yetenek ağacı | **SD7 ölü seçenek:** SD6 (DoT tik hızı ×2, DoT hasarı −%40) = ×1,2 DoT DPS; SD7 (tik −%34, hasar +%60) = ×1,06. SD6 ayrıca aşıları daha sık tetikler. | `data/meta/spec_v3.json` SD6/SD7 |
| Yetenek ağacı | **SN4 bedeli çok hafif:** +%30 mana geliri, +%15 öldürme manası karşılığında yalnız −%8 hasar. | `spec_v3.json` SN4 |
| Eserler | **C02 Tüccar Mührü zayıf:** yalnız %5 indirim (40 manalık rün → 2 mana). | `artifacts_v1.json` C02 |
| Eserler | **S05 Mana Pınarı zayıf (nadir):** pasif mana ×1,1; aynı nadirlikteki diğerlerinin gerisinde. | S05 |
| Eserler | **C01 Yolculuk Kesesi sıradan için güçlü:** her haritada 50 mana / 3 taş / G1 rün seçimi. | C01 |
| Eserler | **Alan eserleri çakışıyor:** R03, R04, E03, L05 aynı "zemin alanı" eksenine yatırım; biri olmadan diğerleri boş. | params |
| Ekonomi | **Gezgin tüccar katılımı 48 taş** (= 576 mana) — 3 dalga kalan bir tüccar için pahalı görünüyor (oyun günlüğüyle ölç). | `merchants_v1.json recruitment.stones` |
| Ekonomi | **Çağrı rünleri 60 mana, diğerleri 40:** başlangıç 80 manayla ilk dalgada çağrı + başka rün alınamıyor. | `rune_buy_g1_mana` |
| Ekonomi | **Kule satışı her döngüde kaybettirir** (ödenen ile yeniden kurma fiyatının küçüğünün %50'si) ama arayüz yeniden kurma fiyatını göstermiyor. | `economy.gd:76` |
| Ekonomi | Derin aşı ücretleri artıyor (20·1,3^(N−2)) ve 3. derinlik aşılar çok az hasar getiriyor (kendi build analizin: Meteor %1). | `graft_fee`, BUILD_ANALYSIS |
| Düşmanlar | Şifacı ilk kez kamp 4'te (dalga ~16) geliyor; İyileşme Baskısı yalnız Zehir rününde → Zehirsiz build'in şifacıya cevabı yok. | camp tablosu, `poison.heal_suppression` |
| Yapılar | **Sunak kutsaması ×1,5** güçlü; mevcut 4 lanet hafif (lanet tasarımı v1 bunu ağırlaştırıyor). | `structures_v1.json blessing` |

## Yanlış (modelin uydurduğu / yanlış okuduğu)

- "Pasif mana 2,5/sn, öldürme 8, dalga ödülü 65+7n" — **gerçek: 2,0 / 6 / 50+5n.**
- "Kule fiyat tavanı ×5, 6. dalgadan sonra fiyat duruyor" — **tavan ×80**; fiyat pratikte sınırsız artıyor.
- "Erken çağrı bedava %69 fazla mana" — **yanlış:** erken çağrı geri sayımın kalan manasını öder, toplam aynı; yalnız zaman kazandırır.
- "36 uzmanlık eserinin etkisi yok" — **yanlış:** etkiyi `grants_effect` ile uzmanlık sisteminden alıyorlar (ör. XUF07 Kül Tacı).
- "R02 yalnız Donma/Sersemletme" — açıklama ve kod süreli rün durumlarını da kapsıyor.
- "artifact_token ölü ödül" — **yanlış:** mağara/kervan/sunak eser seçimi açıyor.

## Ölçülmesi gereken (iddia makul, kanıt yok)

Mağara derinlik beklenen değeri, kabile maliyetinin geç haritalarda artışı, kalkanlıların geç dalgalarda "duvar"
olması, boss + muhafız dalgası sıçraması. **Oyun günlüğün** (`tools/run_log_report.py`) bunları gerçek koşudan
ölçebilir — bir iki tur oynadıktan sonra bakarız.
