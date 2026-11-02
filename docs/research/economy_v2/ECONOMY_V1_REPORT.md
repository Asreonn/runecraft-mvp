# RuneCraft MVP — Mana rünü ekonomi araştırması

## Kısa özet

Yeni hız ayarında, harcama yapmadan ölçülen altı G5 kule savunması 7. dalgada **1.378 mana**, 25. dalgada **9.694 mana ve 779 taş** üretti. Bu, eski çalışmadaki “7. dalgaya kadar yaklaşık 1.400 mana” gözlemiyle uyumlu. Mana yatırımı olmadan 10.000 mana eşiği 25 dalgaya kadar aşılmıyor.

Mevcut Mana G5’in rota başındaki gerçek savaş verimi yüksek: bir Mana G5 kulesi 25 dalgada **20.017 rün manası**; bir Mana G5 kulesi + Fire G5’e aşılı Mana G5 toplam **35.157**; iki Mana G5 kulesi + aynı aşı toplam **50.944** üretti. Harcama yok sayılan brüt gelir eğrisinde 10.000 mana eşiği sırasıyla **14., 12. ve 11. dalgada** aşılır. Dolayısıyla rün yatırımının geri dönüşü kısa, ama mevcut sayılar uzun oyunda Mana yatırımını fiilen zorunlu kılıyor.

**Önerim:** pasif regen’i 3’ten 1,5 mana/sn’ye indir; Mana sifon/işaret paylarını yaklaşık yarıya çek; G5 kristalini +2’den +1 taşa indir. Normal öldürme ödülünü 2’de tut. Bu, yatırım yapmayan oyuncunun 25. dalgada harcama öncesi yaklaşık **5.844 mana** görmesini sağlar; Mana’ya yatırım yapan oyuncu için aynı model, gelir düşürülse bile geç oyun gücünü mümkün kılar. Bu son değerler öneri hesabıdır, oyun içinde yeniden koşturulmuş denge sonucu değildir.

## Ölçüm yöntemi ve kapsamı

`data/rune_mechanics_v1.json` içindeki yeni tempo kullanıldı: saldırı hızı ×2, vuruş gücü ×0,40, düşman sayısı ×1,5, düşman HP ×0,67. `--econ` probu yalnızca ölçüm kodu olarak genişletildi: kale HP’si 1 milyara çıkarıldı; altı sabit G5 Fire/Ice/Electric/Volcano/Hive/Blood kulesi ücretsiz yerleştirildi; Mana kuleleri ayrıca ilk rota temaslarına kondu. Savaş, dalga, ekonomi ve satın alma kuralları değişmedi. Koşular 3× simülasyon hızında, seed 3 ile 25. dalgaya kadar çalıştı.

Probe başlangıçta 80 mana ile başlıyor. Taş sayacı 999 ofsetle ölçülüyor; aşağıdaki taş sayısı **normal 6 başlangıç taşı + probe taş toplamından 999 çıkarılarak** hesaplandı. Hiçbir kaynak harcanmadı. Bu yüzden alınabilirlik dalgaları, kaynağın harcanmadığı brüt eşiklerdir; yatırım maliyetini düşen net eşikler ayrıca belirtiliyor. İlk dalganın başlangıç geri sayımı +20 “erken çağrı” manası içeriyor. Sonraki dalgalarda 15 saniyelik normal bekleme ve bu sıradaki regen ölçüme dahil. Temizlenen dalgaya ayrıca mana ödülü yok.

Savunma ve Mana kuleleri maliyet ödemeden yerleştirildiğinden sonuçlar oyuncunun gerçek satın alma sırasını değil, gelir kapasitesini ölçer. İki/üç Mana yatırımı şu şekilde tanımlandı: **1:** bir G5 Mana kulesi; **2:** bu kule ve Fire G5 vuruşuna aşılı G5 Mana; **3:** iki G5 Mana kulesi ve aynı aşı. Hasat koşusunda altı kuleye de nötr savaş istatistikleriyle Epic pasif yuvası ve Hasat T5 verildi.

## Dalga başına gelir ve kümülatif kaynaklar

Hücre biçimi **dalga manası / kümülatif mana / kümülatif taş**. Sütun 0 yatırım yapmayan, 1–3 yukarıdaki Mana yatırımlarıdır. Mana ve taşlar dalga sonunda, harcama öncesi gösterilir.

| Dalga | 0 yatırım | 1 yatırım | 2 yatırım | 3 yatırım |
|---:|---:|---:|---:|---:|
| 1 | 95 / 175 / 18 | 185 / 265 / 36 | 172 / 252 / 18 | 215 / 295 / 42 |
| 2 | 133 / 308 / 33 | 223 / 489 / 61 | 228 / 480 / 33 | 274 / 568 / 73 |
| 3 | 157 / 465 / 57 | 366 / 855 / 101 | 371 / 851 / 79 | 439 / 1.008 / 123 |
| 4 | 173 / 638 / 86 | 416 / 1.271 / 154 | 477 / 1.327 / 142 | 563 / 1.570 / 192 |
| 5 | 262 / 901 / 128 | 659 / 1.930 / 230 | 788 / 2.115 / 224 | 978 / 2.548 / 280 |
| 6 | 221 / 1.122 / 165 | 511 / 2.442 / 303 | 754 / 2.869 / 315 | 918 / 3.466 / 371 |
| 7 | 256 / 1.378 / 207 | 599 / 3.041 / 377 | 879 / 3.748 / 411 | 1.068 / 4.534 / 465 |
| 8 | 262 / 1.640 / 252 | 672 / 3.713 / 454 | 922 / 4.670 / 510 | 1.173 / 5.707 / 566 |
| 9 | 307 / 1.948 / 302 | 811 / 4.524 / 542 | 1.105 / 5.775 / 610 | 1.444 / 7.151 / 682 |
| 10 | 458 / 2.406 / 365 | 1.276 / 5.800 / 639 | 1.660 / 7.435 / 729 | 2.124 / 9.275 / 819 |
| 11 | 387 / 2.792 / 423 | 1.072 / 6.872 / 735 | 1.385 / 8.820 / 853 | 1.904 / 11.179 / 949 |
| 12 | 371 / 3.163 / 486 | 1.106 / 7.978 / 828 | 1.654 / 10.474 / 974 | 2.242 / 13.421 / 1.090 |
| 13 | 466 / 3.629 / 543 | 1.285 / 9.263 / 909 | 1.953 / 12.427 / 1.102 | 2.610 / 16.031 / 1.232 |
| 14 | 466 / 4.094 / 599 | 1.494 / 10.757 / 994 | 2.205 / 14.632 / 1.226 | 3.038 / 19.069 / 1.379 |
| 15 | 683 / 4.778 / 662 | 2.043 / 12.800 / 1.075 | 3.053 / 17.685 / 1.342 | 4.045 / 23.115 / 1.511 |
| 16 | 465 / 5.243 / 709 | 1.535 / 14.334 / 1.130 | 2.488 / 20.172 / 1.430 | 3.199 / 26.314 / 1.608 |
| 17 | 449 / 5.692 / 740 | 1.538 / 15.873 / 1.167 | 2.440 / 22.612 / 1.488 | 3.308 / 29.622 / 1.676 |
| 18 | 464 / 6.156 / 756 | 1.524 / 17.397 / 1.198 | 2.524 / 25.136 / 1.532 | 3.436 / 33.058 / 1.726 |
| 19 | 460 / 6.616 / 768 | 1.562 / 18.959 / 1.219 | 2.522 / 27.658 / 1.565 | 3.460 / 36.517 / 1.762 |
| 20 | 549 / 7.165 / 775 | 1.878 / 20.837 / 1.232 | 3.217 / 30.875 / 1.588 | 4.662 / 41.179 / 1.787 |
| 21 | 497 / 7.662 / 777 | 1.638 / 22.475 / 1.244 | 2.668 / 33.544 / 1.607 | 3.632 / 44.811 / 1.807 |
| 22 | 497 / 8.159 / 779 | 1.566 / 24.041 / 1.252 | 2.742 / 36.286 / 1.621 | 3.780 / 48.591 / 1.825 |
| 23 | 493 / 8.652 / 779 | 1.684 / 25.725 / 1.256 | 2.561 / 38.846 / 1.630 | 3.704 / 52.295 / 1.833 |
| 24 | 493 / 9.146 / 779 | 1.721 / 27.446 / 1.259 | 2.493 / 41.339 / 1.638 | 3.559 / 55.854 / 1.841 |
| 25 | 548 / 9.694 / 779 | 2.042 / 29.488 / 1.262 | 2.956 / 44.295 / 1.641 | 4.222 / 60.077 / 1.847 |

**Gelir bileşenleri:** başlangıçtan sonra regen 3 mana/sn; öldürme başına +2 mana; düşman türüne göre +1 taş (normal/hızlı), +3 (iri), +10 (boss). Mana rünü hasar sifonu ve işaret gelirini ekler. G5 Mana, işaretli düşman ölünce +2 taş kristali verir. 25. dalga toplam doğrudan rün manası 1/2/3 yatırımla sırasıyla **20.017 / 35.157 / 50.944** oldu. Taş toplamı 0/1/2/3 yatırımla **779 / 1.262 / 1.641 / 1.847**.

Pasif Hasat T5, ölçümde 582 kule öldürmesine karşı **1.455 ek mana** verdi (öldürme başına 2,5). Aynı öldürme sayısında T1 teorik karşılığı +291 manadır. Hasat, yalnızca o pasifi takan kulenin öldürmelerini ödüllendirir; ölçümde altı kuleye de takılması yüksek sınır senaryosudur.

## Neler alınabilir?

Mevcut `rune_lib` temel tarif maliyetleri kullanıldı; tabloda dükkânın 1,15× fiyat artışı yoktur. Son satırlarda ayrıca, aynı dalga içinde 16 adet G1 malzemeyi arka arkaya alıp her birini 1,15^k ve en çok 3× fiyatlayan pahalı alışveriş sınırı gösterilir. Dalga başına fiyat sayacı yarıya indiği için oyuncu alımları dalgalara yaydığında gerçek ek maliyet genellikle bu sınırdan düşük olur.

| Hedef | Mana maliyeti | 0 yatırım | 1 yatırım | 2 yatırım | 3 yatırım |
|---|---:|---:|---:|---:|---:|
| Fire G3 rün | 200 | 2 | 1 | 1 | 1 |
| 3 düğümlü örnek aşı (`fire3{burn:[mana1,water1]}`) | 326 | 3 | 2 | 2 | 2 |
| Normal G5 rün | 900 | 6 | 4 | 4 | 3 |
| G5 Mana rünü | 900 | 6 | 4 | 4 | 3 |
| G5 summon rünü (Volcano/Golem/Hive/Meteor) | 1.220 | 7 | 4 | 4 | 4 |
| Üç çıplak G5 summon rünü, temel fiyat | 3.660 | 14 | 8 | 7 | 7 |
| Üç farklı G5 summon rünü, tek dalgada şişmiş G1 alışverişi | ~7.572 | 21 | 12 | 11 | 10 |
| Önceki çalışmadaki ~10.000 mana güç kurulumu | 10.000 | 25’e kadar yok | 14 | 12 | 11 |
| Pasif paketi (mevcut) | 40 | başlangıç 80 ile dalga 0 | dalga 0 | dalga 0 | dalga 0 |
| Pasif birleştirme (mevcut, K1→K2 / K2→K3 / K3→K4 / K4→K5) | 4 / 8 / 12 / 16 | başlangıçla alınabilir | başlangıçla alınabilir | başlangıçla alınabilir | başlangıçla alınabilir |

Dalgalar brüt eşiktir: yatırım rünlerinin, savunma rünlerinin ve kulelerin kendisi bu tutarlardan düşülmemiştir. Bir G3 kule için rün manası ve kule taşı ayrı kaynaklardır: ilk G3 Fire rünü 200 mana, ilk kule 4 taş ister. Kule taşı fiyatı kule sayısıyla artar: ilk kule 4, ikincisi 5, üçüncüsü 6, dördüncüsü 8, beşincisi 10, altıncısı 12 taş. Mevcut probda ilk üç kulelik 15 taş toplamına 0 yatırımda 1. dalga sonunda ulaşılır; dördüncü kulelik 23 taş toplamına 0 yatırımda 2. dalga, 1 ve 3 yatırımda 1. dalga sonunda ulaşılır. 2 yatırım koşulu 2. dalgada ulaşır.

Kule nadirliği için ayrı fiyat yok; her sınıf/nadirlik aynı taş tarifesini kullanıyor. Rarity ağırlıkları Common/Uncommon/Rare/Epic/Legendary için **%60/%25/%10/%4/%1**; pasif yuvası sırasıyla **0/1/1/2/2**. Legendary ortalama 100 kulelik bir örnekleme karşılığıdır, garantili bir dalga eşiği yoktur.

Yatırım maliyetini de düşersek, Mana ekonomisi için temel tarifle 1/2/3 Mana yatırımı sırasıyla 900 / 2.720 / 3.620 mana tutar. Aynı dalgada şişmiş alışverişte yaklaşık 1.769 / 5.738 / 7.918’e çıkar. Böylece üç farklı şişmiş fiyatlı G5 summon kurulumu için yatırım bedelini ayrıca biriktiren 1/2/3 yatırım koşulları yaklaşık **14./14./13. dalgada** net eşiği geçer; sıfır yatırım koşulu 21. dalgadır. Bunlar da savunma ve diğer tariflere hiç para harcanmadığı varsayımıdır.

## Mana rünü geri ödemesi

Mevcut Mana rünü G1’den başlayarak hasarının **%60 / %70 / %75 / %85 / %100**’ünü manaya çeviriyor. Mana G3’te 4 saniyelik, 1 karo yarıçaplı ve %20 paylı işaret açılıyor; G4 %25/1,2 karo/4 saniye, G5 %30/1,4 karo/5 saniyeye yükseliyor. İşaretli düşmanın çevresindeki tüm kule hasarı bu payla manaya dönüşüyor. Gelir her Mana düğümünde saniyede G1–G5 **2,5/4/6/8/11** mana normal hız sınırına tabi; sınır aşımının %25’i yine kazanılıyor. G5 ayrıca işaretli ölüm başına +2 mana taşı veriyor.

Mevcut değerlerde, rota başında çalışan koşulda doğrudan rün manası, temel yatırım maliyetini 1/2/3 yatırım için **5./8./8. dalgada** geri ödedi. Mana bileşenlerini bir dalgada arka arkaya almak varsayımında, aynı Mana rününün ortak dükkân fiyat sayacını ve 3× tavanı hesaba katınca yaklaşık **9./11./11. dalga** olur. Yatırım maliyeti, kombine Fire G5 + Mana G5 aşısında Fire G5 gövdesi ve graft ücreti dahil edilmiştir. Şişmiş alışveriş toplamları Mana bileşenlerinin aynı `rune_buys` sayacını kullandığını varsayar. Bu, G5’i dalga 1’de bedelsiz takan teorik ROI ölçüsüdür; oyuncunun önce materyal toplayıp G5’e yükseltme süresi bu sayılara dahil değildir.

**Karar:** kısa ROI nedeniyle Mana G5 trap değil; yatırım dalga başında çalışır ve temel tarifte dalga 5–8 civarı kendini öder. Ancak işaretin başka kulelerin hasarını da manaya çevirmesi ve kristalin taş vermesi, 25. dalgada manayı 9,7 binden 29–60 bine, taşı 779’dan 1.262–1.847’ye çıkarıyor. Yatırım yapmayanın 10k eşiğine erişemediği aynı probda Mana yatırımıyla bu eşiğin 11–14. dalgada aşılması, mevcut ayarları uzun oyun için **zorunlu yatırım** yapıyor. Mana tower’ı rotanın önüne koyma koşulu ideal değer; kötü yerleşim bu verimi geciktirir.

## Önerilen sayılar — mevcut → öneri

| Parametre | Mevcut | Öneri | Neden |
|---|---:|---:|---|
| Pasif mana regen | 3/sn | **1,5/sn** | 25. dalgada yalnız regen yaklaşık 8.430 mana ediyor; harcamadan oynayanı güç kurulumuna yaklaştırıyor. Öneri, regen katkısını yarıya indirir. |
| Öldürme ödülü | +2 mana | **+2 mana** | Düşman öldürmeyi ödüllendirsin; ana enflasyon kaynağı regen ve çarpanlı Mana işaretidir. |
| Dalga temizleme ödülü | yok | **+15 mana temizleme başına** | Tempo değişiminde tutarlı bir dalga kilometre taşı ekler. |
| Erken çağrı | kalan geri sayımın her saniyesi +1 mana | **+10 ek çağrı ödülü**, temizleme ödülüne ek | Mevcut erken çağrı, bekleyerek alınan 3 mana/sn regen’den daha az verir; zaman tercihi ödül olarak anlaşılır hale gelir. |
| Normal G1 rün / summon G1 | 40 / 60 mana | **50 / 75 mana** | Başlangıç 80 mana bir ilk G1 ve küçük bir tercih alanı sağlar; erken G5 tarifleri de ucuzlamaz. |
| Birleştirme ücreti | hedef grade başına 10 mana (G5’e kadar toplam 260) | **aynı** | Yükseltme maliyetleri tarifin anlamlı kısmını zaten oluşturuyor; ana ekonomi kolu değil. |
| Graft ücreti | `20 × 1,3^(N−2)` | **`40 × 1,25^(N−2)`** | Üç düğümlü örnek tarif 326’dan yaklaşık **430** manaya çıkar; orta oyunda 2–3 graft için 860–1.290 mana gerekir. |
| Pasif paket / birleştirme | 40 / 4, 8, 12, 16 | **80 / aynı** | Pasif paketini ücretsiz yan tercih olmaktan çıkarır; K2–K5 birleştirmesi erişilebilir kalır. |
| Kule fiyatı | 4 taş × 1,25^sahip olunan kule | **4 taş × 1,15^sahip**, çarpan en çok 3× | Çok kuleli geç oyunda stone fiyatının aşırı yükselmesini sınırlar; en yüksek fiyat 12 taş olur. |
| Rün dükkân artışı / tavan | 1,15^k / 3×; dalgada k yarıya iner | **1,08^k / 2×**, dalgada k yarıya iner | Aynı ründen art arda 16 bileşen alımının tek dalgada maliyetini yumuşatır; dalgalara yayma yine avantajlıdır. |
| Mana sifon (G1→G5) | %60 / 70 / 75 / 85 / 100 | **%25 / 30 / 35 / 40 / 45** | Mana’nın rota başındaki 5–8 dalgalık ROI’sini yaklaşık 10+ dalgaya iter; graft hâlâ birden fazla kuleyi destekler. |
| İşaret payı G3/G4/G5 | %20 / 25 / 30 | **%8 / 12 / 16** | Başka kulelerin bütün hasarını manaya çevirme etkisinin ölçeklenmesini sınırlar. |
| Mana düğümü gelir sınırı G1→G5 | 2,5 / 4 / 6 / 8 / 11 mana/sn | **1,5 / 2,5 / 3,5 / 4,5 / 5,5 mana/sn** | Her kule/graft başına sürdürülebilir çıktıyı yaklaşık yarıya indirir. |
| Tavan aşımı verimi | %25 | **%10** | Çoklu işaret ve çok hedefli sınıflarda yumuşak tavanın aşılmasını daha pahalı yapar. |
| G5 kristali | işaretli ölümde +2 taş | **+1 taş** | Mana yatırımı taş ekonomisini de 2,4×’e kadar büyütüyor; G5 hâlâ ayırt edici kalır. |
| Hasat pasifi | öldürme başına +0,5…+2,5 mana | **aynı** | Pasif yuvaları ve kule başına öldürme payı getiriyi sınırlar; paketin fiyatı artıyor. |

### Öneri hesabı ve hedef uyumu

Yeni regen ile 25. dalga sıfır yatırımlı brüt mana tahmini: `80 başlangıç + 1,5 × 2.810 sim saniyesi + 2 × 582 öldürme + 10 ilk çağrı + 15 × 25 temizleme ≈ 5.844`. Bu, 7.572 mana olarak hesaplanan üç G5 summon tek-dalga alışveriş sınırının ve 10.000 mana güç kurulumu eşiğinin altında. Herhangi bir savunma/graft harcaması bunu daha aşağı çeker.

Yeni Mana sayıları için tam savaş simülasyonu yapılmadı. Yalnızca bu koşulun ölçülen doğrudan Mana gelirini yaklaşık %45’e ölçekleyen kaba üst sınır hesabında, 25. dalga brüt kaynak yaklaşık 1/2/3 yatırımda **14,9k / 21,7k / 28,8k** olur; yatırım tarifleri düşüldükten sonra da ~10k geç oyun hedefi için yer kalır. Bu bir doğrulanmış oyun sonucu değildir; önerilen sayılar sonraki denge koşusunda doğrulanmalıdır.

## Riskler ve okunması gereken sınırlar

- “25. dalgada kazanılan mana” tabloları kaynak harcamaz ve altı G5 savunma kulesini ücretsiz verir. Gerçek oyuncu bir yandan kule ve rün satın aldığı için alınabilirlik dalgaları iyimser üst sınırlardır.
- Mana yatırımları ilk temas rotasına yerleştirildi. İşaret için hasar yoğunluğu ve doğru menzil önemlidir; kötü yerleşimde aynı gelire ulaşılmayabilir.
- G5 işaret, global hasar katsayısı ×0,40 olsa da, saldırı sıklığı ×2 ve düşman sayısı ×1,5 ile çok sayıda hasar olayı üretiyor. Yeni tempo ayarları Mana’yı otomatik dengelemedi.
- G5 Mana kristali, mana gelirinden bağımsız biçimde kule taşı veriyor; bu yüzden Mana’yı dengelemek için yalnızca mana sifonunu azaltmak yetmez.
- Harvest T5 koşulu altı kulede de maksimum tier kullanıyor; gerçek pasif paketleri rastgele tier verir ve kule başına öldürme oranı değişir.
- Önerilen değerler raporda senaryo hesabı olarak verildi; `data/rune_mechanics_v1.json` ve `data/towers_v1.json` değiştirilmedi. Yeni dengeyi doğrulamak ayrı bir koşu gerektirir.

## Koşu dosyaları

Komutlar, seed, varyant tanımları ve probe değişiklikleri [`runs/economy_mana_2026-11-02/manifest.json`](runs/economy_mana_2026-11-02/manifest.json) içinde. Birincil ham çıktılar aynı dizinde: `none_verified.log`, `mana5_front_v2.log`, `mana5+graft_front_v2.log`, `2mana5+graft_front_v2.log`, `harvest5_front_v3.log`. İlk kısa smoke/iterasyon logları da sonuçlarla karışmaması için ayrıca saklandı. Ölçüm probu [`repo/scripts/dev/session_modes.gd`](repo/scripts/dev/session_modes.gd) içinde.
