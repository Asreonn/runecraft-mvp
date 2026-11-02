# Ekonomi v2 — uygulama ve ölçüm raporu

## Kısa özet

Mana mekaniği Godot ve Python'da birlikte değiştirildi; gerçek satın alma botu eklendi. 80 mana / 6 taş / 20 HP ile başlayan 12 ana koşunun tamamı (seed 3/17/42 × 0/1/2/3 yatırım), ücretsiz kaynak veya kale bağışıklığı olmadan 25 dalgayı 20 HP ile tamamladı. Mana'sız geç oyun kurulumu mümkün.

Mana'sız brüt mana aralığı **13 996–15 209**. Üç tohumdaki eşleşmiş gelir çarpanlarının ortalaması **×1.642 / ×1.890 / ×2.046**; hedef ×1,7 / ×2,1 / ×2,5. **Tam hedef uyumu sağlanmadı: özellikle üçüncü yatırım düşük kalıyor.** Bu değerler ölçülmüş geçici denge sayılarıdır; hedefin tutturulduğu iddia edilmiyor.

## Uygulanan kurallar ve eski → yeni sayılar

| Konu | Eski | Uygulanan |
|---|---|---|
| Pasif mana | 3/sn | 1,5/sn |
| Öldürme | 2 mana | 8 mana |
| Dalga temizleme | Yok | 40 + 5 × tamamlanan dalga, bir kez |
| Erken çağrı | round(kalan saniye), son ≤1 sn'de yok | Kalan saniye × 1,5; kesirler dahil |
| Hazırlık | 20 sn ilk, sonra 15 sn otomatik sayaç | Aynı sayaç; regen yalnız kalan süre için |
| Kule taşı fiyatı | 4 × 1,25^n; tavan yok | round(4 × min(1,15^n, 3)); en çok 12 taş |
| Rün dükkân artışı | ×1,15, tavan ×3 | ×1,08, tavan ×2; dalga sonrası floor(k×0,5) korunur |
| Sifon G1–G5 | %60/70/75/85/100 | %25/30/35/40/50 |
| İşaret G3–G5 | %20/25/30, çevredeki hasar | %15/20/25, yalnız kendi hedefinin gerçek HP kaybı |
| Düğüm sınırı G1–G5 | 2,5/4/6/8/11; aşanın %25'i sınırsız | 2/3/4/5,5/7 mana/sn, aşağıdaki sınırlı integral |
| Ortak Mana bütçesi | Yok | en_büyük_cap × (toplam_cap/en_büyük_cap)^0,7 |
| G5 kristali | +2 taş | +1 taş; çoklu işaret yine tek kristal |
| Normal G1 / pasif paketi | 40 / 40 | 40 / 40 korunur; 50 ve 80 ayrı denenmiştir |
| Aşı ücreti | 20 × 1,3^(N−2) | Aynı; ilk iki ücret 20 ve 26 |

- Her gerçek HP çıkarma işlemi, uygun sifonlar ve **o düşmanın** işaretleri içinden tek en güçlü dönüştürücüyü seçer. Diğerleri aynı HP'yi tekrar gelire çeviremez. En güçlü seçimi daha değerli yatırımı korur; yüzdeleri toplamak aynı hasarı yeniden sayacağı için kullanılmadı.
- Eşit güçte, o saniyedeki ham kullanım/cap oranı en düşük düğüm; sonra alfabetik kaynak anahtarı seçilir. Mana işareti kule + tarif düğümü sahibini korur. Önceki aynı-tarif anahtarı başka kulenin sahibini eziyordu; bu düzeltme ikinci yatırımın keyfi biçimde gelirsiz kalmasını önler. Diğer yardımcı durumların sahiplik/istif kuralları değişmedi.
- Ham gelir a, o düğümün saniyedeki önceki ham kullanımı u ve derece sınırı c için ödeme `c × (exp(-u/c) − exp(-(u+a)/c))`. Toplam ödeme c'yi aşmaz; aynı hasarı küçük parçalara bölmek getiriyi artırmaz. Ardından ortak sert bütçe uygulanır. Sifon ve işaret aynı düğüm bütçesini paylaşır; kullanılmayan bütçe birikmez.
- Eşit G5 düğümlerde ortak tavan 1/2/3/8 yatırım için yaklaşık **7 / 11,37 / 15,10 / 30,01 mana/sn**. Tek işareti besleyen sekiz saldırgan aynı düğümün en çok 7 mana/sn bütçesini paylaşır; sekiz kat gelir yoktur.
- Ölümcül vuruş ve DoT gelir verir; overkill vermez. İşaretin eski yarıçap değeri gelir alanı değildir; görsel işaret verisi olarak korunmuştur. Mana'nın isabet hasarı, saldırı periyodu ve süreleri değiştirilmedi.
- İngilizce/Türkçe işaret açıklamaları ve dalga ödülü bildirimi birlikte güncellendi. `graft_fee` parametreleri tek şartnameden okunur; Python maliyet hesabı da aynı parametreleri kullanır.

## Satın alma botu ve stratejiler

Ana ölçüm: `--mana-mode hybrid`, `--early`, sabit 0,05 sn adım. Gerçek `main.tscn`, kule sınıfları/nadirlik çekilişi, dükkân artışı, birleştirme, aşı, takma ve taş harcamaları kullanılır. Başarısız işlem çıkış 2 üretir. Kalenin ölebilirliği ayrıca `runs/loss-proof-s3-i0.json` ile doğrulandı: alımı engelleyen test fiyatında **2. dalgada HP 0**, sonuç `lost_wave=2`; bu koşu denge tablolarına dahil değildir.

- **0 yatırım:** Electric / Fire / Ice / Poison / Electric / Water / Light / Hive / Electric / Ice / Fire / Volcano. Kontrol yaymak için 0/2/3/5/8/9 kuleleri volley, kalanlar sharpshooter. Önce altı kule; 8. dalgadan dokuz, 13. dalgadan on iki. Uygun fiyatla en düşük derece yükseltilir. Tüm gövdeler G3 olduğunda ücretli Electric G3 aşıları, sonra G4/G5 alınır.
- **1 yatırım:** Aynı sıra; ilk Electric gövdesi yerine satın alınmış volley Mana G1 kurulur, normal ücretli G2→G5 yükseltmelerinden geçer. Yolun erken kesimindeki kapsama tercih edilir. İlk rün 0. dalgada (hazırlık), 40 mana ve kule için 4 taşla alınır.
- **2 yatırım:** Birinciye ek olarak altı G2 savunucudan sonra 4. indeksli Electric gövdenin hit yeteneğine satın alınmış Mana G5 aşısı. Para yetene kadar birikir; düşük HP'de savunma önceliği geri gelir.
- **3 yatırım:** İkinciye ek olarak tüm gövdeler en az G3 olduktan sonra 3. indeksli Poison'un tick yeteneğine ücretli Mana G5 aşısı. Aynı hasar hâlâ tek dönüştürülür.

`root` (1/2/3 ayrı Mana gövdesi, varsayılan araştırma modu) ve `graft` (yalnız G5 aşılar) alternatifleri de araçta bulunur. Raporun ana tabloları açıkça `hybrid` modudur. Farklı modların sonuçları birleştirilmedi.

Brüt gelir başlangıç 80'i **içermez**: `cüzdan − 80 + toplam harcama`. Net dalga geliri dalga başına cüzdan farkıdır. Taş başka para birimi olarak tutulur. Gerçek DPS, o dalgada çıkarılan HP / geçen simülasyon süresidir; hazırlık süresi dahil olabilir. Son düşman temizlendiğindeki kısa DPS penceresi tek başına kurulum gücü sayılmaz. Her dalganın tarif/sınıf/nadirlik listesi, gerçek hasar, öldürme, kaçış, gelir bileşenleri ve harcama JSON'dadır.

## 5 / 10 / 15 / 20 / 25 anlık görüntüleri — seed 3

Brüt ve harcama sütunları birikimlidir; net yalnız o dalgadır. Taş cüzdanı elde kalan taştır. Öldürme/kaçış/DPS yalnız gösterilen dalganın ölçümüdür. Tam dalga 1–25 kayıtları `runs/accepted-s3-i{0,1,2,3}.json` içindedir.

### 0 Mana yatırımı

| Dalga | Brüt mana | Dalga neti | Harcama | Cüzdan | Taş | Kule | HP | Gerçek DPS | Öldürme/kaçış |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | 1 401 | 143 | 1 245 | 236 | 93 | 6 | 20 | 13.8 | 25/0 |
| 10 | 3 658 | 205 | 3 517 | 221 | 298 | 9 | 20 | 40.7 | 40/0 |
| 15 | 6 736 | -6 | 6 626 | 190 | 601 | 12 | 20 | 113.6 | 52/0 |
| 20 | 10 196 | 185 | 9 990 | 286 | 966 | 12 | 20 | 226.5 | 52/0 |
| 25 | 13 996 | 358 | 13 542 | 534 | 1331 | 12 | 20 | 367.2 | 52/0 |

### 1 Mana yatırımı

| Dalga | Brüt mana | Dalga neti | Harcama | Cüzdan | Taş | Kule | HP | Gerçek DPS | Öldürme/kaçış |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | 1 578 | 88 | 1 489 | 169 | 93 | 6 | 20 | 14.1 | 25/0 |
| 10 | 4 535 | 126 | 4 168 | 447 | 298 | 9 | 20 | 40.3 | 40/0 |
| 15 | 8 786 | -109 | 8 654 | 212 | 601 | 12 | 20 | 96.5 | 52/0 |
| 20 | 15 070 | 414 | 14 305 | 845 | 1120 | 12 | 20 | 127.5 | 52/0 |
| 25 | 25 464 | 4 034 | 17 776 | 7 768 | 1705 | 12 | 20 | 165.4 | 52/0 |

### 2 Mana yatırımı

| Dalga | Brüt mana | Dalga neti | Harcama | Cüzdan | Taş | Kule | HP | Gerçek DPS | Öldürme/kaçış |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | 1 486 | 402 | 543 | 1 023 | 93 | 6 | 20 | 14.0 | 25/0 |
| 10 | 4 733 | -85 | 4 678 | 135 | 404 | 9 | 20 | 40.4 | 40/0 |
| 15 | 9 660 | 156 | 9 354 | 386 | 897 | 12 | 20 | 102.8 | 52/0 |
| 20 | 16 610 | 523 | 15 926 | 764 | 1494 | 12 | 20 | 127.4 | 52/0 |
| 25 | 28 192 | 4 468 | 19 431 | 8 841 | 2093 | 12 | 20 | 160.3 | 52/0 |

### 3 Mana yatırımı

| Dalga | Brüt mana | Dalga neti | Harcama | Cüzdan | Taş | Kule | HP | Gerçek DPS | Öldürme/kaçış |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | 1 486 | 402 | 543 | 1 023 | 93 | 6 | 20 | 14.0 | 25/0 |
| 10 | 4 699 | -430 | 4 717 | 62 | 405 | 9 | 20 | 39.6 | 40/0 |
| 15 | 10 177 | -17 | 10 081 | 176 | 929 | 12 | 20 | 104.2 | 52/0 |
| 20 | 17 762 | 122 | 17 504 | 338 | 1542 | 12 | 20 | 129.0 | 52/0 |
| 25 | 30 118 | 4 572 | 21 009 | 9 189 | 2152 | 12 | 20 | 163.8 | 52/0 |

## Üç tohum ve hedef uyumu

| Seed | Mana'sız brüt | 1 yatırım / çarpan | 2 yatırım / çarpan | 3 yatırım / çarpan | Tamamlanan / kayıp | Son HP |
|---:|---:|---:|---:|---:|---|---|
| 3 | 13 996 | 25 464 / ×1.819 | 28 192 / ×2.014 | 30 118 / ×2.152 | Her strateji 25 / yok | Her strateji 20 |
| 17 | 15 209 | 23 529 / ×1.547 | 27 103 / ×1.782 | 29 703 / ×1.953 | Her strateji 25 / yok | Her strateji 20 |
| 42 | 14 892 | 23 246 / ×1.561 | 27 883 / ×1.872 | 30 279 / ×2.033 | Her strateji 25 / yok | Her strateji 20 |

Mana'sız seed 3 sonunda 12 gövdenin **6'sı G5, 6'sı G4** ve hepsinde ücretli Electric G3 aşısı bulunuyor. Harcanan mana 13 542; taş darboğazı yok. Başlangıç hedefi büyük ölçüde karşılandı; seed 17 üst sınırı yaklaşık %1,4 aşıyor.

| Gelir bileşeni, seed 3 | Mana’sız | 1 yatırım | 2 yatırım | 3 yatırım |
|---|---:|---:|---:|---:|
| Pasif zaman geliri | 2 745 | 3 670 | 3 678 | 3 700 |
| Erken çağrı | 570 | 570 | 570 | 570 |
| Öldürme | 8 056 | 8 056 | 8 056 | 8 056 |
| Dalga tamamlama | 2 625 | 2 625 | 2 625 | 2 625 |
| Mana rünü | 0 | 10 543 | 13 263 | 15 167 |

Mana'sız pasif zaman payı seed 3'te **%19.6**; eski ücretsiz-kule araştırmasındaki yaklaşık %87'den belirgin biçimde düşük (farklı deney düzenleri, doğrudan eşdeğer koşular değildir).

Ek yatırımların seed 3 marjinal brüt kazancı yaklaşık +11.469, +2.728, +1.927 manadır: azalan getiri ölçüldü. Ancak hedeflenen üçüncü yatırım çarpanı tutmadı. Sonuçları hedefe uyuyor gibi göstermek için düşman, tempo veya diğer rün hasarları değiştirilmedi. Sayılar geçici tutulmalı; ek Mana'nın yerleşimi, satın alma zamanı ve temas ettiği hasar bu farkı etkiliyor.

## Mana'nın satın alındığı andan geri ödeme

Maliyet, gerçek Mana malzemeleri + birleştirme + varsa Mana aşı ücretidir. Zaten savunma için alınmış gövde/diğer aşılar bu Mana maliyetine ikinci kez eklenmez. İlk Mana gövdesinin 4 taş bedeli ayrı; taş için mana cinsinden geri ödeme uydurulmaz. Bir gövde yükseldikçe ek ödemeler kaydedilir; aşağıdaki son geri ödeme, **son toplam maliyetin** karşılandığı dalgadır. İlk G1 alımının eşiği ayrıca verilir.

| Strateji | Düğüm | İlk alım dalgası | Son dereceye kadar mana maliyeti | 25'te kazanılan | Son maliyet geri ödeme | İlk G1 eşiği |
|---|---|---:|---:|---:|---:|---:|
| 1 yatırım | 1: kule 0 | 0 | 1 035 | 10 543 | 18 | 3 |
| 2 yatırım | 1: kule 0 | 0 | 1 129 | 10 001 | 18 | 4 |
| 2 yatırım | 2: kule 4 | 6 | 1 339 | 3 262 | 16 | — |
| 3 yatırım | 1: kule 0 | 0 | 1 233 | 9 844 | 19 | 4 |
| 3 yatırım | 2: kule 4 | 6 | 1 339 | 3 416 | 15 | — |
| 3 yatırım | 3: kule 3 | 10 | 1 339 | 1 907 | 23 | — |

Aşıların alındığı dalga 6 / 10; bunlara baştan ücretsiz Mana verilmedi. Kaynak defteri satın alma anından çıkarılarak hesaplanır; G1→G5 ve tarifteki düğüm yolu değişiklikleri kaynak bazında JSON’da korunur. Geri ödeme hassasiyeti dalgadır.

## Sayı ve strateji iterasyonları

- İlk satın alma stratejisinde tüm kuleleri sharpshooter seçmek ve eski gelir modeli 21. dalgada kaleyi kaybetti (`bot_seed3_0.json`). Bu durum ekonomi için ölümsüz kale kullanılarak gizlenmedi.
- Volley kontrolü + ücretli Electric aşılarıyla, hazırlık 1,5/sn / öldürme 8 / dalga 40+12n başlangıç denemesi: Mana'sız 16.258, bir Mana G5 aşısıyla 18.618 brüt; çarpan yalnız ×1,145 (`bot_mixed_seed3_0/1.json`).
- Dalga 40+9n ve daha yüksek G5 cap 10 denemesinde Mana gövdeleri seed 3'te 30.150 / 26.688 / 35.159 brüt üretti. Yan yana işaret sahipliği ve temas yüzünden 2 yatırım 1'den düşük çıktı (`bot_root_seed3_*.json`). Yolun aşağısına koymak da bazı Mana kulelerini gelirsiz bıraktı (`bot_spread_seed3_*.json`).
- Bunun üzerine aynı-tarif işaret sahibinin ezilmesi giderildi, eşit güçlü kaynak bütçe seçimi eklendi; ek yatırımlar için savunma gövdesini değiştirmeyen hybrid sırası seçildi. Son cap 7 ve dalga 40+5n ile yukarıdaki 12 koşu yeniden üretildi.
- Yalnız ortak bütçe üssünü 0,7→0,9 yapan son kontrollü deneyde seed 3, 2/3 yatırım **28 856 / 31 121** brüt verdi (`exponent-experiment.json`, `exponent09-*.json`). Bu küçük artış da hedefi sağlamadı; daha belirgin azalan bütçe için nihai tablolar 0,7 şartnamesiyle kalır. Deney sonuçları ana koşularla karıştırılmadı.

## R3 fiyat deneyleri — seed 3, Mana’sız, 25 dalga

Paket deneylerinde `--passives` açıktır: her fiyatla gerçekten 8 paket satın alınıp gerçek nadirlik yuvalarına takılmıştır. Her deney tek değişkeni sınar; toplam harcama, zamanlama ve alınabilen son yükseltmeler de değişebilir.

| Deney | Brüt mana | Toplam harcama | Son cüzdan | Paket adedi / paket harcaması | HP |
|---|---:|---:|---:|---|---:|
| Temel G1=40, aşı20×1,3 | 13 996 | 13 542 | 534 | 0 / 0 | 20 |
| Pasif paket40 | 13 946 | 13 814 | 212 | 8 / 320 | 20 |
| Pasif paket80 | 13 946 | 13 612 | 414 | 8 / 640 | 20 |
| G1=50 | 13 966 | 13 635 | 411 | 0 / 0 | 20 |
| Aşı20×1,25 | 13 996 | 13 542 | 534 | 0 / 0 | 20 |
| Aşı40×1,25 | 13 989 | 13 748 | 321 | 0 / 0 | 20 |

**Uygulama tercihi:** onaylı kule/dükkân büyümesi uygulandı. G1 **40** korunur: 50 de hayatta kalıyor ama aynı bütçeyle daha az yükseltme alıyor; artırmak için yeterli gerekçe yok. Pasif **40** korunur: 80'in tek seed'de hayatta kalması iki kat fiyatı haklı çıkarmaz, paketlere 320 ek mana gider ve bir yükseltme ertelenir. Aşı **20×1,3** korunur: 20×1,25 bu sığ tariflerde yalnız küçük fark yaratır; 40×1,25 ilk aşıyı pahalandırdığı için kullanıcı kararına aykırı, uygulanmadı. Deneyde fiyat değiştirebilmek için ücret parametreleri şartnameden okunur; varsayılan ücret değişmedi.

## Bekleme / erken çağrı / belirlenim

Yedi kesirli/tam geri sayım sınırında erken çağrının kalan regen'i tam ödediği test edildi; sıfırda otomatik çağrı ve sayaç dışı gelir olmaması test edildi. Seed 3 tam satın alma koşusunda erken çağrı 13.995,55, otomatik sayacı beklemek 13.990,37 brüt verdi. Dövüş/alışveriş zamanlaması değiştiği için toplamlar bire bir olmak zorunda değildir; **erken çağrının vazgeçilen hazırlık geliri tam ödenir**, bu cebirsel garanti kaynak farkından ayrıdır. Sınırsız dalga arası bekleme yolu yoktur.

Seed 3, hybrid 1/2/3 tekrarlarında dalga dizileri, satın alma defterleri ve yatırım geri ödeme kayıtları bire bir aynı çıktı (`resume-hybrid-*` ile `accepted-*`). Her JSON dosya/spec/runtime betik hashlerini, etkin fiyat override'larını ve güncel `scale` değerini taşır. İlerlemiş ama JSON sonucu oluşmamış eski kesinti logları tamamlanmış koşu sayılmadı.

## Testler ve değişen beklentiler

```text
bash tests/run.sh
2660/2660 checks passed
GODOT_EXIT=0

bash tests/python/run.sh
178/178 passed
monotone (v2): 403 additions, 0 drops > 2%, worst 0.00%
compiler parity: 2174/2174 recipes passed
PYTHON_EXIT=0

SANDBOX_RESULT_OK: /home/asreonn/uwu/Scripts/games/godot/project-TD/work/economy_v2/repo/tests/artifacts/sandbox-smoke.json
SANDBOX_EXIT=0
IMPORT_EXIT=1
LAYOUT_EXIT=1
tests/rendered.sh: SKIPPED (TASK.md: no GPU; Claude host gate)
```

Değişen beklenen sonuçlar yalnız kasıtlı Mana kurallarıdır:

1. Eski `cap + aşan×0,25` beklentisi, sınırlı üstel integral ve ortak kapasite ile değişti.
2. G5 kristali artık 1 taş; bir ölüm yine bir kere kristalleşir.
3. İşaret komşu düşmanın hasarını ödemez; kendi hedefinin overkill hariç HP kaybını öder.
4. Yinelenen sifon/işaret yüzdeleri toplanmaz; en güçlü tek kaynak seçilir. Eşit güçte sahipler korunur ve yüklerine göre sırayla kredi alır; toplam ham HP dönüşümü yine birdir.
5. Ölümcül DoT da sifon öder. 1/2/3/8 düğüm için iki motorda aynı elle hesaplanan kapasite, integral/parçalama/saniye sıfırlama ve sahiplik regressions eklendi. Mana dışı combat beklentileri ve derleyici parite eşikleri gevşetilmedi.
6. Yeni ekonomi testleri kesirli erken çağrı telafisi, tek seferlik/artarak büyüyen dalga ödülü, fiyat tavanları ve ilk iki aşı ücretinin korunmasını kapsar.

## Riskler ve açık doğrulama kapıları

- **Denge hedefi açık:** ortalama ikinci ve özellikle üçüncü yatırım hedef çarpanının altında. Bu teslim mekanik + araç + ölçüm teslimidir; tüm denge hedefleri gerçekleşmiş sayılmaz. Ayrıca alternatif root modu bazı yerleşimlerde ek yatırımı verimsiz kılıyor.
- Yalnız classic harita, üç seed, bir belgeli ana politika ve 25 dalga test edildi. Büyük dünya/fog, tüm sınıf kombinasyonları ve insan oynanışı için genelleme yapılamaz. Uzun kontrol dövüşleri ek pasif gelir sağlar; dalga arası bekleme açığı çözülmüş olsa da dövüş temposu ayrı oyun testi ister.
- Godot invariant komutu exit 0; fakat log **66 WARNING ve 5 ERROR** içeriyor: save-robustness uyarısı ve dummy renderer/ObjectDB/RID kapanış tanıları. Betik/parse hatası 0. Harness'in mevcut dar kapanış istisnaları kullanıldı; sessiz/tertemiz motor kapanışı iddia edilmiyor.
- Sandbox gerçek JSON üretti: 52 sn ölçüm, 71 doğan / 8 öldürülen / 0 kaçan, gerçek DPS 13,47. Bu test satın alma ekonomisi testi değil, genel sandbox smoke kontrolüdür.
- Editör import exit 1: sandbox TCP sunucu soketi oluşturamıyor (`_sock == -1`, `ERR_CANT_CREATE`); hostta tekrar çalıştırılmalı. GPU yok: `tests/rendered.sh` TASK talimatıyla atlandı; Claude host UI/world kabulünü yapmalı.
- `verify_layout.py` exit 1: verilen `repo` **ve** `repo_base` kopyalarında `production/`, `work/`, `_build/` yok; ilk ölümcül hata `repo/work` bulunamaması. Üretim manifesti/voxel kaynakları bu görev kopyasından doğrulanamadı. Ekonomi kapsamında bu eksik üretim ağacı uydurulmadı.
- Başka ajanların çalışma alanlarına dokunulmadı. `repo_base` değiştirilmedi, Git işlemi/commit yapılmadı. `economy_v2.diff`, `.godot`, `tests/artifacts`, `*.uid` ve üretilmiş `__pycache__` hariç kaynak farkıdır. Ham koşular bu görev klasörünün `runs/` dizinindedir.

## Tekrar çalıştırma ve dosyalar

```bash
# work/economy_v2/ içinden, tüm çıktılar burada kalır:
python3 runs/run_matrix.py --tag tekrar --seeds 3,17,42 --investments 0,1,2,3 --jobs 3 -- --mana-mode hybrid
# repo/ içinden:
bash tests/run.sh
bash tests/python/run.sh
```

Ana araç `repo/tools/econ_bot.gd`, açıklama `repo/tools/econ_bot.md`; mekanik karar özeti `repo/docs/DECISIONS.md`. Kesin test satırları ayrıca `TEST_RESULTS.txt` dosyasındadır. Tam sayısal ham veriler `runs/accepted-*.json`; rapordaki yuvarlama yalnız sunum içindir.

Nihai mekanik şartname SHA256: `09a85e1b45d7a0961cabcb748e3be6e695159b297a9787f42ca817f38c51e22e`.
