> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/PROGRESSION_SIM_C1_PHASE1.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# RuneCraft kalıcı ilerleme simülasyonu

Yeni Generalist, üç saklı tohumda taze ve gelişen hesaplarla yapılan altı eşli karşılaştırmanın tamamında biyom 2'ye ulaştı. Kazanç 9–10 tamamlanan dalgaydı. Aynı dünyada kalıcı harcama yönleri daha küçük bir fark üretti. Hızlı kayıp XP verdi ve iki zaman ölçüsünde de gerçek oyunun altında kaldı.

Tablolarda **[M]** ölçümü, **[D]** kod ve veriden hesabı, **[H]** hipotezi gösterir. Tanı hesapları ve gerçek hesap serileri ayrı tablolardadır.

## Faz 1 teslimi

- Altı hesap düzeyi ve sekiz harcama yönü için 48 tekrar oynatılabilir satın alma makbuzu üretildi. Grace bütçeleri 0/4/12/25/46/84, Kutsal Rün Parçası bütçeleri 0/3/9/20/38/60. Kontrollü gelişmiş profillerin XP, HRP ve başarı geçmişi açıkça tanımlanmış deney girdileridir. Her düğüm kendi önkoşulları, maliyeti ve profil kurallarıyla oyun API'sinden satın alınır.
- Kalıcı seri sıfır bütçeyle başlar. Gerçek savaş, sefer geçişi, ölümde hesap kapatma, XP ve HRP ödülleri çalışır. Yeni koşu önceki koşunun diskten yüklenen hesap dosyasını kullanır. Oyun üç biyom sonrasında yolculuğu sürdürebildiği için araç üçüncü biyom temizliğini sefer tamamlama sınırı sayar. Bu sınırda oyunun mevcut nihai kapatma nedeni kullanılır. Oyun kayıt şeması değişikliği gerekmiyor.
- Sekiz politika mevcut eğilimlerini koruyan bir ortak aday planlayıcı kullanır. Açık cephe, gövde edinimi ve birleştirme, destek kapsaması, görünür keşif, tüccar ve eser seçimi birlikte puanlanır. Rün adayları eldeki rünü, gerçek birleştirme ücretini, soketli eş dereceyle birleşimi, doğrudan alış ve Mode C'yi karşılaştırır. Aşı adayları yürürlükteki kökü, kütüphane kontrolünü, derinliği ve geri dönecek öğelerin sığmasını kullanır.
- Karar kayıtları adayı, maliyetleri, puanı, reddedilme nedenini ve uygulamanın sonucunu içerir. Eski sürümün boş geçtiği hazırlıkta yeni planlayıcı aynı durum üzerinde eylemsiz bir karşıt değerlendirme yapar. Görünür kapı bilgisi, geçmiş savaş ve açık teklifler kullanılır. Satın alma öncesi paket sonuçları ve gelecekteki dalgalar karar görünümüne girmez.
- Dalga ve biyom hesapları kaynakları, alış/yükseltme işlemlerini, rün derecelerini, tahtanın dağılımını, satın alma gücünü, cepheye erişme dalgasını ve eser kararlarını kaydeder. Bir oyun çağrısında karşı yönlü aynı para birimi akışları netleşebilir. Cephe kurulumu, rünlü saldırganın görünen yola erişimidir. Ölçümler mevcut başsız 20 Hz simülasyon adımını kullanır.
- Mevcut veri katmanı iç içe JSON anahtarları için yeniden kullanıldı. Yalnızca başsız betik süreçlerinde etkin. Denge verileri aynı kaldı. Faz 2'de fiyat modelleri, sayaçlar ve eser varyantları bir etiketli JSON ile aynı matrisin girdisi olabilir. Çalıştırma komutları `repo/tools/progression/README.md` dosyasındadır.

## Eski davranışın yeniden üretimi

Tam açık tanı hesapları ve eski politika ile kayıtlar `repo/tests/artifacts/progression/baseline/` altında. Bu satırlar taze hesap matrisine katılmadı.

| Tohum ve politika | Son dalganın hazırlığı | Sonuç |
| --- | --- | --- |
| 7, Advanced Generalist | D12 öncesi 583,5 mana / 53 taş, 0 işlem | D12 ölüm, 544,8 mana / 63 taş |
| 11, Concentrated Builder | D12 öncesi 1.080,5 mana / 55 taş, 0 işlem | D12 ölüm, 1.034,5 mana / 63 taş |
| 11, Artifact Adapter | D12 öncesi 501,1 mana / 23 taş, 0 işlem | D12 ölüm, 0 keşif, 0 eser |

Üç son hazırlıkta da ilk seçilen aşı uygulamada reddedildi. Generalist önce Taş G2 için 102 mana, Concentrated Builder Elektrik G2 için 94 mana, Artifact Adapter Su G2 için 94 mana harcadı. Eski döngü bu reddin ardından hazırlığı bitirdi. Bu yüzden bu üç örnekte pahalı G4 alımı tek başına açıklama değil. Eski uygulayıcı ana rünü çıkardıktan sonra kuledeki artık boş rünü okuyordu ve çantadan başka bir öğeyi ana rün seçebiliyordu. Yeni uygulayıcı ilk gerçek boş yuvayı kaydeder, hazırlıkta reddedilen adayı yeniden seçmez ve başka adayları değerlendirmeyi sürdürür.

Son sürümle eşli tanı koşusunda, tohum 7'de motorun gerçek ret mesajı fire_trail yuvasının bulunamadığıydı. Reddedilen eylemin ardından eldeki Ateş G3 ile Taş [stone_hit] aşısı 20 mana, 0 taş ve 452,67 puanla seçilebiliyordu. Bu, aynı tahta ve cüzdanda hesaplanan karşıt adaydır. Yeni politikayla ayrı gerçek koşu 11 yerine 18 dalga tamamladı, ikinci biyoma geçti ve 22,4 mana / 30 taşla bitti. Son hazırlık 16,39 mana / 27 taşta yasal aday vermedi. Kaynak repo/tests/artifacts/progression/diagnostic_cases altındaki karar izleri.

Concentrated Builder'ın ilk eğitim denemesi 6 dalgaya geriledi. Karar izinde ilk dalgada yapılan 8 taşlık gövde birleşimi üçüncü cephe açıldığında botu 12 taşlık gövdeye karşı 11 taşta bıraktı. Son politika öncelikli ilk üç cepheyi kurana kadar açılıştaki ücretli yoğunlaşmayı bekletiyor. Aynı tohumda üçüncü kule D3'te kuruldu ve 19 dalga tamamlandı. Eski sürüm 11 dalga tamamlamıştı. Son sürüm 24,4 mana / 26 taş ve üç eserle bitti.

Artifact Adapter'ın ilk eğitim denemesi aynı 8 taşlık birleşimi seçti, üçüncü cephe için D3'te 12 taş yerine 11 taşı vardı ve 6 dalgayı tamamladı. Beş keşif yaptı, eser teklifi görmedi. Ücretli birleşimi erteleyen son politika tohum 11'de 19 dalga, 14 keşif ve üç eser edinimi gördü. Tohum 7'de 18 dalga, 16 keşif ve iki eser edinimi ölçüldü. İki tohum da açık hesap tanısıdır. Kaynak `repo/tests/artifacts/progression/artifact_retest/`.

D11/D12 gibi etiketler biyomun yerel dalga numarasıdır. Matrislerde başarı ölçüsü tamamlanan dalga sayısıdır. Ölümün gerçekleştiği dalga tamamlanmış sayılmaz.
## Yalıtılmış kopyada kalıcı seri [M]

Sabit dünya tohumu 91129. Her hücre biyom/toplam tamamlanan dalgayı gösterir.

| Harcama yönü | Koşu | K1 | K3 | K5 | Toplam XP | Grace | HRP | En uzun duraklama | XP/oyun saati | XP/duvar saati |
| --- | ---: | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| families | 5 | 2/19 | 2/19 | 2/19 | 825 | 6 | 8 | 3 | 1.026,6 | 18.131,6 |
| economy | 5 | 2/19 | 2/19 | 2/19 | 800 | 6 | 10 | 4 | 991,3 | 18.439,2 |

Tek G1 kule ile hızlı kayıp denetimi 4 dalga, 2 XP, 74,8 XP/oyun saati ve 1.367,6 XP/duvar saati verdi. İki yöndeki ilk taze kontrol aynı hesap ve dünya girdisini kullanır.

Aktif oynama koşuları medyan 32,1 saniye sürdü. Kilit kuyruğu süreye dahil değildir. XP/oyun saati, savaş ve keşif uçuşu süresinden hesaplanmıştır.

## Tutulan tohumlarda politika ve hesap kıyası [M]

| Tohum | Hesap | Kademe | Politikalar eski → yeni tamamlanan dalga | Biyom eski → yeni | XP eski → yeni |
| ---: | --- | --- | --- | --- | --- |
| 73121 | fresh/balanced | advanced | 12 → 21 | 1 → 2 | 114 → 189 |
| 73121 | developing/grades | advanced | 11 → 21 | 1 → 2 | 94 → 192 |
| 73177 | fresh/balanced | advanced | 11 → 21 | 1 → 2 | 93 → 175 |
| 73177 | developing/grades | advanced | 12 → 21 | 1 → 2 | 107 → 189 |
| 73237 | fresh/balanced | advanced | 11 → 20 | 1 → 2 | 80 → 146 |
| 73237 | developing/grades | advanced | 11 → 21 | 1 → 2 | 81 → 161 |

Taze hesapta yeni politikayla tamamlanan dalga sayısı (acemi / yetkin / ileri).

- 73121 için 10 / 22 / 21.
- 73177 için 8 / 21 / 21.
- 73237 için 11 / 21 / 20.

Hazırlığı durdurma anında en az 120 mana veya 16 taş olan kararların sınıfları. Bir kayıt bir hazırlık kararını temsil eder.

- `improved` / `available_below_policy_threshold` — 8.
- `improved` / `no_legal_candidate` — 56.
- `legacy` / `legacy_action_rejected_aborted_prep` — 7.
- `legacy` / `legacy_skipped_positive_candidate` — 19.
- `legacy` / `no_legal_candidate` — 7.

Tam açık tanı hesabında aynı vaka tekrarları [M].

| Tohum | Politika | Sürüm | Dalga | Mana | Taş | Keşif | Eser teklifi | Eser edinimi |
| ---: | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 7 | adaptive_generalist | legacy | 11 | 544,8 | 63 | 0 | 0 | 0 |
| 7 | adaptive_generalist | improved | 18 | 22,4 | 30 | 12 | 2 | 2 |
| 11 | concentrated_builder | legacy | 11 | 1.034,5 | 63 | 0 | 0 | 0 |
| 11 | concentrated_builder | improved-training-trial | 6 | 105,4 | 17 | 5 | 0 | 0 |
| 11 | artifact_adapter | legacy | 11 | 517,8 | 34 | 0 | 0 | 0 |
| 11 | artifact_adapter | improved-training-trial | 6 | 119,0 | 17 | 5 | 0 | 0 |
| 11 | concentrated_builder | improved-final | 19 | 24,4 | 26 | 9 | 3 | 3 |
| 11 | artifact_adapter | improved-final | 19 | 44,4 | 10 | 14 | 3 | 3 |
| 7 | artifact_adapter | improved-final | 18 | 9,8 | 4 | 16 | 2 | 2 |

## Birleştirilmiş ağaç kuyruğu [M]

Bu kayıtlar yerel son revizyondan önceki botu ve birleştirilmiş ağacın yeni oyun verilerini kullanır. Seri yönleri aynı dünya dizisini paylaşır. Ardışık koşuların dünyaları değiştiği için ilk ve son koşu farkı dünya etkisini de içerir.

- `q1_persistent20` — 171 tamamlanmış satır.
- `q4_economy` — 31 tamamlanmış satır.

İlk seri tohumu 73013, yetkin generalist. Biyom/toplam tamamlanan dalga.

| Yön | Koşu | 1 | 3 | 5 | 10 | 15 | 20 | Grace | HRP | XP/oyun saati |
| --- | ---: | --- | --- | --- | --- | --- | --- | ---: | ---: | ---: |
| artifacts | 20 | 1/5 | 2/19 | 1/14 | 1/12 | 2/22 | 2/20 | 12 | 28 | 1.049,7 |
| balanced | 20 | 1/5 | 2/19 | 2/21 | 1/14 | 2/23 | 2/21 | 13 | 31 | 1.051,0 |
| bodies | 20 | 1/5 | 2/19 | 2/21 | 2/20 | 2/23 | 2/20 | 12 | 31 | 1.066,5 |
| economy | 20 | 1/5 | 2/19 | 2/20 | 1/13 | 2/21 | 2/19 | 12 | 25 | 1.041,1 |
| families | 20 | 1/5 | 2/20 | 2/21 | 2/20 | 2/23 | 2/19 | 13 | 33 | 1.046,7 |
| grades | 20 | 1/5 | 2/19 | 2/22 | 2/20 | 2/21 | 2/20 | 12 | 33 | 1.034,1 |
| mechanics | 20 | 1/5 | 2/20 | 1/12 | 1/11 | 2/23 | 2/21 | 12 | 28 | 1.046,9 |
| supporters | 20 | 1/5 | 2/19 | 2/21 | 2/21 | 2/22 | 2/20 | 13 | 28 | 1.059,0 |

73013 ilk-dünya hızlı kayıp kontrolü 4 XP ve 173,5 XP/oyun saati üretti. Aynı kontrol harcama yönleri arasında tekrarlanır, tek dünya örneğidir.

Aktif q1 koşularında 163 satır, 129 × biyom 2+, 0 × biyom 3 ve 0 tamamlama var. İlk koşu XP medyanı 10, tüm aktif q1 XP medyanı 172. 153/163 koşu en az bir eser teklifi gördü.

İlk eser teklifinin medyanı 12. küresel dalga. 493 teklif satırı ve 488 edinim kaydı var. En erken edinim biyom/dalga `1/6`.
Teklif kaynakları ve adetleri `boss` 360, `boss_final` 119, `caravan` 14. `boss` kart görünümünü, `boss_final` açılmış seçenek kümesini kaydeder. Bu iki kayıt tek bir karşılaşmada oluşabilir.

Seçilmiş dalgalarda medyan kazanç ve harcama. Örnek sayısı o dalgaya ulaşan koşulardır.

| Biyom/dalga | n | Mana giriş/çıkış | Taş giriş/çıkış |
| --- | ---: | --- | --- |
| 1/1 | 163 | 184,3 / 100,0 | 5,0 / 14,0 |
| 1/5 | 163 | 219,5 / 188,0 | 10,0 / 0,0 |
| 1/10 | 155 | 278,0 / 6,3 | 17,0 / 24,0 |
| 1/15 | 143 | 333,0 / 42,4 | 64,0 / 48,0 |
| 2/1 | 129 | 180,4 / 1.230,2 | 6,0 / 103,0 |
| 2/5 | 116 | 200,4 / 157,8 | 6,0 / 0,0 |

Gövde kaynakları ve kule işlemleri, biyoma ulaşan gerçek koşuların toplamı.

| Biyom | n | Dükkân / tüccar / kraliyet / demirhane / paket | Yerleştirilen | Aynı tip / Kadim Temel | Kök yükseltme |
| ---: | ---: | --- | ---: | --- | ---: |
| 1 | 163 | 1637 / 1 / 0 / 0 / 0 | 860 | 799 / 0 | 1686 |
| 2 | 129 | 1022 / 1 / 0 / 0 / 0 | 516 | 518 / 0 | 1030 |

202 koşuda başlangıç + kazanç − harcama − bitiş kontrolünün en büyük mutlak farkı 0,1 mana ve 0 taştı. Mana bakiyesi sonuç dosyasında onda bir birime yuvarlanır.

### Ana ağaç fiyat, sayaç ve eser varyantları [M]

| Varyant | Eş | Dalga farkı medyanı | XP farkı medyanı | Eser edinimi farkı medyanı | Destekçi farkı medyanı |
| --- | ---: | ---: | ---: | ---: | ---: |
| default → g110 | 3 | 17,0 | 179,0 | 4,0 | 0,0 |
| default → g115 | 3 | 14,0 | 139,0 | 4,0 | 0,0 |
| default → g118 | 3 | 16,0 | 154,0 | 4,0 | 0,0 |
| default → g118_split | 2 | 15,5 | 149,0 | 4,0 | 0,0 |
| default → g118_split_sup110 | 2 | 15,5 | 149,0 | 4,0 | 0,0 |
| default → g120 | 3 | 16,0 | 150,0 | 4,0 | 0,0 |
| default → g122 | 3 | 9,0 | 112,0 | 3,0 | 0,0 |
| default → lin15 | 2 | 16,5 | 175,0 | 4,0 | 0,0 |
| default → outpost_relic15 | 2 | 0,0 | 0,0 | 0,0 | 0,0 |
| default → outpost_relic25 | 2 | 0,0 | 0,0 | 0,0 | 0,0 |
| default → pw120_108k6 | 3 | 15,0 | 142,0 | 4,0 | 0,0 |
| g118 → g118_split | 2 | 0,0 | 0,0 | 0,0 | 0,0 |
| g118 → g118_split_sup110 | 2 | 0,0 | 0,0 | 0,0 | 0,0 |

Deltalar yalnız aynı tohum, hesap, yetkinlik ve stratejiyle tamamlanmış karşıt koşul çiftlerini kapsar.

## Yorum ve açık sorular

**[D] G3 → G4 maliyet yolu.** Yeni bir G4 kökü almak, fiyat sayacı sıfırken normal aile için 552 mana ve tipik Mode C ücretiyle yaklaşık 582 mana. Mevcut G3'e ikinci G3 alıp birleştirmenin aynı sayaçtaki bedeli 224 + 30 = 254 mana. İki G3 zaten eldeyse yalnız 30 mana ücret kalır. Yeni politika iki aşılı G3'ü de geçerli yuvalar ve Mode C koşulları sağlandığında birleştirebilir.

**[M] G4 alımları.** Tam açık 7 numaralı tanı koşusunda yeni politika biyom 1, dalga 8'de 289 manaya G4 kök yükseltti. İleri düzey, gelişen/derece profili ve 73121 tohumu biyom 1, dalga 9'da 270 manaya G4 yaptı. Aynı koşunun sonraki üç G4 yükseltmesi 254'er mana tuttu. Her birinin 30 manası motor birleştirme ücretidir. Kaynak yerel eşli koşular ve tanı koşularının ekonomi olay kayıtları.

**[M] Tarihsel insan ölçümü.** Önceki tek yol ve pasif mana düzenindeki 66425 koşusu D8'de G4, 24562 koşusu D20 ve D23'te G5 gördü. Yerel botun D8–9 G4 ölçümü yeni savaş ekonomisinde benzer bir dalgaya denk geldi. Haritalar, gelir düzeni ve oyuncu farklı olduğu için bu değerler bir eşli deney oluşturmaz. Kaynak `docs/gameplay_v2/PROGRESSION_BALANCE.md` §2.

**[M] G4 kilidi ve puan biriktirme.** Ana ağacın ilk 73013 serilerinde G4 erişiminin kendisi ilerlemeyi sınırladı. Derece planının ilk 20 koşusunda Zehir gerçek savaşta kullanıldı, fakat plan birer Grace puanını yan dallarda harcayarak G4 için gerekli iki puanı biriktiremedi. Yalıtılmış kopyadaki güncel derece planı, motor st3_err_points döndürdüğünde ve diğer önkoşullar sağlandığında puanı taşır. Bu düzeltmeden önceki ana ağaç eğrisi, önceki harcama planının ölçümüdür.

**[M] İlk on Grace puanı.** 73013 kuyruğunda sekiz yön de toplam 10 kazanılmış Grace puanına K13–K14'te ulaştı. Bu, denge belgesindeki sabit 100 XP/koşu hesabında tahmin edilen yaklaşık 21 koşudan hızlı. Her yönde ilk koşu 10 XP verdi. İzleyen koşular ilerledikçe XP yükseldi ve aynı 20 koşuluk dizide yönlere göre 6–16 koşuluk duraklamalar görüldü. İnsanlar için ilerleme hızı bu bot serilerinden doğrudan çıkarılamaz.

**[D] Fiyat seçenekleri.** Birleştirilmiş ağacın ortak gövde ve sıfır sayaç hesabında ilk 8 G1 gövdenin toplamı büyüme 1,10 / 1,15 / 1,18 / 1,20 / 1,22 / 1,26 için sırasıyla 70 / 85 / 95 / 101 / 110 / 125 taş. 4 G3 saldırgan + 2 G2 destekçi örneğinde ortak → ayrık sayaç, 1,26 için 920 → 668 ve 1,18 için 730 → 475. Bunlar maliyet hesabıdır. Gerçek alternatiflerin dalga, destekçi ve eser kazanımına etkisi eşli koşuların sonucundan çıkarılır. Kaynak docs/gameplay_v2/PROGRESSION_BALANCE.md §1.

**[M] Yerel fiyat müdahalesi.** 73121 taze/ileri generalist eşinde 1,26 → 1,18 düz büyüme geçersiz kılmasıyla iki koşu da 21 dalga tamamladı ve biyom 2'ye ulaştı. Biyom 1'de 11 alışa 297 taş → 13 alışa 309 taş ve koşuda 189 → 193 XP ölçüldü. Daha düşük tekil teklifler bu örnekte daha çok satın alıma dönüştü. Bu eş, ayrık sayaç veya eser erişimi etkisini ölçmez. Kaynak repo/tests/artifacts/progression/phase1_overlay.

**[M] Hesap etkisinin sınırı.** Yalıtılmış sabit dünyada iki harcama yolu da ilk koşuda biyom 2'ye ulaştı. Aile odağı ikinci koşuda bir dalga ilerledi ve ardından üç koşu bu sonucu aşamadı. Ekonomi odağı, yeni alımlarına rağmen ilk koşunun sonucuna beş kez ulaştı. Üç saklı tohumda gelişen/derece hesabı yeni botla taze hesaba göre 0 / 0 / 1 tamamlanan dalga kazandırdı. Bu örneklerde politika farkı hesap farkından büyük.

**[H]** Erken açılışta üçüncü cephe için bir gövdelik rezerv, taş kilidiyle ölen bazı botları kurtarabilir. İleri kademe ve daha zengin hesap her tohumda daha uzun sefer garantilemez. Rün puanlama ve cephe yerleşimi açılan seçeneklerden yararlanabildiği ölçüde etki yaratır. Sabit dünya örneği tekrarlı oynama kanıtı verir. Denge kararı için daha çok tohum ve insan oynama verisi gerekir.

**[H]** Kayıp koşusundan XP gelmesi ve hızlı kayıp yolunun bu ölçümde daha verimsiz çıkması ayrı bulgulardır. Tek G1 karşılaştırması, olası XP farm stratejilerinin bir örneğini kapsar.

**[H]** Daha çok eser seçeneğinin nedeni keşif, daha fazla canlı kalma, kamp zaferleri veya açık eser havuzu olabilir. Eşleştirilen karakol varyantları bu etkenlerden ödül olasılığını ölçer.

Motor ve ekonomi sayıları düzenlenmedi. Görsel çalışma ve yeni sanat varlığı gerekmiyor. GPU kabulü ortak görev kuralı gereği ana makineye ait. Eski render fixture'ı ile üç onaylı üretim dosyası yerel kabul için, kaynaklarına dokunmadan kopyalandı. Yama kaynak değişikliklerini içerir.

## Kanıt dosyaları

- `repo/tests/artifacts/progression/phase1_series/persistent.{csv,json}` ardışık hesap anlık görüntülerini, kazançları, alımları, strateji değişikliklerini ve duraklamayı içerir. Her etkin seride koşu 2–5'in başlangıç hesabı önceki bitiş hesabıyla birebir eşleşti. `--resume` bütün kayıtları ve son hesapları yeniden kullanarak aynı JSON'u üretti.
- `repo/tests/artifacts/progression/phase1_pairs/` ve `phase1_tiers/` saklı tohumların hesap ve yetkinlik ölçümleridir. `matched_policy_comparison.{csv,json}` eşli farkları içerir. Aynı ileri düzey Generalist eşlerinde 9,5 dalga medyan kazanç ölçüldü. Taze hesapta yetkin düzey, üç tohumun ikisinde ileri düzeyden bir dalga daha uzun dayandı ve birinde eşitlendi.
- `repo/tests/artifacts/progression/analysis_local/` ve `analysis_main/` içinde `trajectories`, `controlled`, `matched_policy`, `matched_variants`, `idle_currency`, `wave_economy`, `biome_economy`, `economy_actions`, `rune_grade_timing`, `artifact_timing`, `artifact_acquisitions` ve `wallet_reconciliation` tabloları yer alır. `inputs.json` hangi kaynaklardan kaçar tamamlanmış satır okunduğunu gösterir. Ana ağaç kaynakları salt okunur kullanıldı.
- Koşu klasörlerindeki `decisions.jsonl` aday, fiyat, puan, izin koşulu, uygulama sonucu ve boşta kalma gerekçesini içerir. `result.json` taş ve mana hareketlerini, harcama anındaki gövde fiyatını, destekçi ve saldırgan sayısını ve cephe kurulum dalgasını tutar. `acceptance.json` dosya düzeyindeki kontrol toplamlarını bağlar.

## Ana ağaç örnekleminin sınırı

73013 taze/ileri Generalist örneğinde 1,18 ortak sayaç, 1,18 ayrık sayaç ve ayrık 1,10 destekçi büyümesi biyom 2 ve 21 dalgada eşitlendi. Bu üç koşuda hiç destekçi yerleştirilmedi. 1,26 varsayılanı ve iki karakol ödül varyantı beş dalga tamamladı. Üçünde de sıfır kamp yıkıldı, bu yüzden değiştirilen ödül tetiklenmedi. Her iki testte de değiştirilen mekanizmanın devreye girdiği koşullar Faz 2 kapsamındadır.

Ana ağaç tablosu yalnız rapor anına kadar bitmiş koşuları içerir. Tam hesap ve politika matrisi, gelişmiş destekçi profilleri ve biyom 3'ü tamamlayan ölçümler için kaynak kuyruk sürüyordu. Su aşılarına ilişkin bağımsız denge ölçümleri bu Faz 1 çalışmasının dışındadır.

Ölçüm kuyruğu anlık görüntüsü 2026-12-03 01:59 +03.

## Kabul

- **Godot geçti.** 186 dosyanın 33.380/33.380 dosya içi denetimi geçti. Liste keşfi hariç. Tek `bash tests/run.sh` çağrısı ortak 1.200 saniye sınırına ulaştı. Kalan dosyalar aynı komutun `--only` bölümleriyle, 130 tariflik ağır dosya ayrı çalıştırıldı. Son araç kabulünde `test_progression_sim.gd` 74/74, `test_policy_validate.gd` 19/19. Kapanışta bilinen başsız çizici RID kayıtları görüldü.
- **Python geçti.** `bash tests/python/run.sh` çıkış 0. 547 geçen, 3 atlanan, toplam 550 birim test. Derleyici paritesi 3.098/3.098, seçili 219/219, alan 31/31, yönlü Rüzgâr 650/650, seçili aşı modu paritesi 635/635. V4 matris 130/130 sözleşme ve simülasyon, mekanik 204/204, eser 13/13, monotonluk 462 ekleme ve 0 düşüş. Önceki denemede üç VFX saati kontrolü ortak kilidi beklerken zaman aşımına uğramıştı. Tekrarda VFX saati ve 12 grup seçimi geçti.
- **Sandbox ve ağaç yapısı geçti.** `SANDBOX_RESULT_OK` çıktısı 60 öldürme, 0 sızıntı ve 35,51 gerçek DPS içeriyor. `verify_layout.py` 0 hata ve 3 onaylı varlık kaydetti. Eksik geçersiz kılma dosyası verilerek normal oyun başlatıldı, çıkış 0.
- **Ana makine denetimleri.** Başsız editör varlık ve sınıf taramasını bitirdi, ortam editörün TCP soketi açmasını engelledi. Ortak çalışma kuralı uyarınca GPU kabulü ana makineye ait.
- **Yama doğrulandı.** 20 kaynak dosyasının birleşik yaması `repo_base` üzerinde kuru çalıştırmayla uygulandı. `data/` tabanla birebir aynı. Kayıt, önbellek ve test çıktıları yamaya alınmadı.