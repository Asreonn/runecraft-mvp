# RuneCraft — Özel Kule Gövdeleri Kodeksi V2
> **SUPERSEDED IN PART — 19 Kas.** "Kulelerin temel atışı vardır" ilkesi tersine çevrildi: kulenin kendi temel atışı yoktur, gövde hasarı `rune_mult`tur ve rünsüz kule ateş etmez (`DECISIONS.md`, VN3 K1 değişikliği; `scripts/bodies.gd` başlığı K1–K4 as amended 19 Nov). Gövde kataloğu tarih olarak kalır.
**Durum:** tasarım spesifikasyonu; henüz kodla doğrulanmadı veya uygulanmadı. 2026-11-18.
**V1'e göre değişiklik:** her gövdeye sabit Common–Legendary `base_rarity`, ayrı G1 taban hasarı ve saldırı hızı, **her kule için farklı** G1–G5 çarpanları eklendi. V1'in ortak büyüme tablosu geçersiz. Tüccar V2 ile birlikte okunmalı.

## 0. Kesin tasarım ilkeleri
- Mevcut **rastgele/atanan kule pasif sistemi, pasif slotları ve pasif roll UI** tamamen kaldırılacak. Yerini kule gövdesinin doğal mekanik kimliği alacak; bu mekanik ayrıca sökülüp başka kuleye takılan pasif değildir.
- **Kule gövdesi türü (`body_id`), gövdenin sabit nadirliği (`base_rarity`) ve gövde derecesi (`grade`: G1–G5) farklı kavramlardır.** Örneğin G1 Legendary Cellat ve G5 Common Nöbetçi mümkündür. Nadirlik aynı kule türünün içinde rastgele değişmez.
- Rünlerin mevcut G dereceleri korunur; kule gövdesinin G derecesi rün G'sini veya graft derinliğini değiştirmez. Yeni mekanikler **G ile açılmaz**; bir gövdenin mevcut mekaniğinin sayısal yoğunluğu artabilir.
- Kulelerin temel atışı vardır; destek işlevi olan kuleler de tek başına çalışır. Bir kuleyi çok sayıda kurmak yasak değildir, ancak karma yerleşim ve rün kombinasyonları doğru durumda üstün olabilir.
- Ana/destek rün soketleri, Crafting V3'ün tek seçili dal/ağaç aktarımı, gerçek mekanik füzyon, recursion/pressure korumaları, save atomikliği korunur.
- Dört başlangıç rünü **Ateş, Su, Elektrik, Buz**; diğer aileler ileride Lütuf Ağacı ile açılır. Başta yalnız **bir aşı katmanı** erişilebilir, kutsal eserler tamamen kilitlidir. Skill tree UI henüz yapılmaz; unlock flag altyapısı hazırlanır.
- Mana Taşı ticaret parasıdır; mana şişesi büyü/craft kaynağıdır. Kule satın alma = taş, birleşim craft bedeli = varsa mana. Eski oyuncu kayıtlarının pasifleri ve gövdeleri sessizce kaybolmamalı.

## 1. Gövde nadirliği (Pokemon benzeri, ama güç garantisi değil)
| `base_rarity` | Renk/algı | Tasarım alanı | Sayı |
|---|---|---|---:|
| **Common** | Sade, başlangıç için anlaşılır | Güvenilir, daha az koşul isteyen etkiler | 4 |
| **Uncommon** | Biraz özel | Konum, hedefleme, süreklilik ödünleşimi | 4 |
| **Rare** | Daha belirgin kimlik | Çoklu hedef, debuff veya hasar yayma | 3 |
| **Epic** | Özel mekanik değeri yüksek | Yankı ve takım çarpanları; dikkatli cap | 2 |
| **Legendary** | Çok nadir, güçlü kimlik | Yüksek potansiyelli tekil strateji odağı | 1 |

**Önemli:** Rarity doğrudan `damage *= legendary_bonus` şeklinde ikinci bir otomatik çarpan değildir. Üst raritelerde tasarım olarak daha yüksek potansiyel (ve seçilmiş baz istatistikler) bulunabilir. Nadirlik ayrıca edinim olasılığı, maliyet ve Lütuf Ağacı erişiminde kullanılır. Common türler G5 ve doğru rünle güçlü kalabilmelidir. Kilitli Legendary hiçbir paketten sızmamalıdır.

## 2. Kule baz istatistikleri (G1) ve 14 kimlik
`base_attack_damage` = bir temel normal saldırının gövde hasar katkısı; `base_attack_speed` = saniyedeki temel saldırı sayısı (APS). Bunlar **prototip denge değerleri** ve rün hasar formülüne körlemesine eklenen ikinci hasar katsayısı değildir; gerçek entegrasyon için Godot/Python resolver'da tek hasar kredisi ve tek saldırı zamanlayıcısı doğrulanmalı. `Baz DPS` yalnız hasar×APS olup rün, statü, pierce, yankı, aura ve hedef sayılarını içermez.

| Gövde | Nadirlik | G1 hasar | G1 APS | G1 baz DPS | G1 → G5 aynı mekanik skalası |
|---|---|---:|---:|---:|---|
| Avcı | **Uncommon** | 9 | 1.15 | 10.35 | 1 / 2 / 3 / 4 / 5 / 6 |
| Sekme | **Rare** | 6 | 1.10 | 6.60 | 1 / 2 / 3 / 4 / 5 ek sekme |
| Prizma | **Rare** | 8 | 0.95 | 7.60 | 2 / 2 / 3 / 3 / 4 hedef |
| Çan | **Epic** | 13 | 0.90 | 11.70 | 6 / 5 / 4 / 3 / 2 atışta yankı |
| Delici | **Uncommon** | 9 | 0.90 | 8.10 | 2 / 3 / 4 / 5 / 6 hedef |
| İşaretçi | **Common** | 7 | 1.20 | 8.40 | +%4 / %6 / %8 / %10 / %12 alınan hasar |
| Rezonans | **Epic** | 5 | 1.30 | 6.50 | +%4 / %5 / %6 / %7 / %8 atak hızı |
| Hasat | **Uncommon** | 8 | 1.05 | 8.40 | %15 / %20 / %25 / %30 / %35 ölüm dalgası |
| Tuzakçı | **Uncommon** | 6 | 0.80 | 4.80 | 1 / 1 / 2 / 2 / 3 etkin tuzak |
| Nöbetçi | **Common** | 11 | 1.00 | 11.00 | +%10 / %15 / %20 / %25 / %30 yakınlık hasarı |
| Ritim | **Common** | 9 | 1.10 | 9.90 | 4. saldırıda 1.6× / 1.8× / 2.0× / 2.2× / 2.4× |
| Akıntı | **Common** | 7 | 1.20 | 8.40 | %5 / %7 / %9 / %11 / %13 yavaşlatma |
| Bozucu | **Rare** | 6 | 1.35 | 8.10 | %15 / %20 / %25 / %30 / %35 iyileşme kırma |
| Cellat | **Legendary** | 14 | 1.00 | 14.00 | <%40 HP: 1.15× / 1.25× / 1.35× / 1.45× / 1.55× |

### 2.1 Gövdelerin mekanik tanımları (V1 ile aynı çekirdek)
- **Avcı:** Aynı hedefe ardışık atışlarla odaklanır; hedef değişince odak sıfırlanır. Tek hedef/boss.
- **Sekme:** Her atış yeni hedeflere seker, aynı saldırı aynı hedefi yeniden vurmaz. İkincil isabetler hasar azaltmalı; G1 +1, G5 +5 sıçrama.
- **Prizma:** Normal atışı 2–4 hedef arasında **paylaştırır**; dört tam güçlü atış üretmez.
- **Çan:** Her N normal atışta gecikmeli kısmi echo üretir; echo başka echo/ölüm zinciri başlatmaz. Echo gücü G1 %35, G5 %55 (ara değerler interpolasyon).
- **Delici:** Koridor boyunca 2–6 hedefi delerek vurur; hizalama ve ikincil isabet düşüşü önemli.
- **İşaretçi:** İşaretlenen hedef diğer kulelerden de bir miktar fazla hasar alır; aynı hedefte yalnız en güçlü işaret geçerli.
- **Rezonans:** Kendi APS'si dahil yakındaki kulelere sınırlı APS aurası verir; birden fazla aura istiflenmez, en güçlü aura geçerli.
- **Hasat:** Kendi etki alanında ölen düşmanlar tek seferlik küçük ölüm dalgası üretir; dalga başka ölüm dalgası doğurmaz.
- **Tuzakçı:** Normal atışın yanında yol karolarına otomatik tuzak bırakır; tuzak sayısı ve yenileme sınırlıdır.
- **Nöbetçi:** Kaleye yaklaşıldıkça daha yüksek hasar; uzaktayken de normal vurur.
- **Ritim:** Her 4. normal saldırı belirli çarpanla güçlenir; mekanik G boyunca aynı, sadece çarpan büyür.
- **Akıntı:** Vurduğu yol karosunda kısa, sınırlı yavaşlatma bırakır; diğer Akıntılarla kontrol istifi tavanlı.
- **Bozucu:** İyileşme/kalkan etkisini zayıflatır, küçük savunma kırma da uygular (G1 %3 → G5 %7); tek hedefte debufflar istiflenmez.
- **Cellat:** <%40 HP hedefe öncelik verir, bu eşikte hasarı büyür. Bosslarda yumuşak hasar sınırı olabilir; G artışı yeni execute yeteneği açmaz.

## 3. HER kuleye özel G1–G5 büyümesi
**Evrensel 1.60/2.60/4.15/6.60 büyüme tablosu kaldırıldı.** Her tür için `damage_multiplier[5]` ve `attack_speed_multiplier[5]` ayrıdır; `G1=1.0`. Rün mekanikleriyle ilgili bonuslar ayrıca tekil resolver ölçümünden gelir.

`actual_body_damage = base_attack_damage[body_id] × damage_multiplier[body_id][G]`  
`actual_APS = base_attack_speed[body_id] × attack_speed_multiplier[body_id][G]`  
`mechanic_strength = mechanic_values[body_id][G]` (aynı mekanik, farklı rakamlar).

| Gövde | Hasar çarpanı G1 / G2 / G3 / G4 / G5 | APS çarpanı G1 / G2 / G3 / G4 / G5 |
|---|---|---|
| Avcı | 1.00× / 1.48× / 2.35× / 3.75× / 5.90× | 1.00× / 1.07× / 1.15× / 1.23× / 1.31× |
| Sekme | 1.00× / 1.38× / 2.18× / 3.42× / 5.15× | 1.00× / 1.04× / 1.08× / 1.13× / 1.18× |
| Prizma | 1.00× / 1.43× / 2.25× / 3.55× / 5.55× | 1.00× / 1.05× / 1.11× / 1.17× / 1.23× |
| Çan | 1.00× / 1.60× / 2.50× / 4.00× / 6.35× | 1.00× / 1.03× / 1.07× / 1.11× / 1.16× |
| Delici | 1.00× / 1.52× / 2.42× / 3.85× / 6.10× | 1.00× / 1.06× / 1.13× / 1.20× / 1.28× |
| İşaretçi | 1.00× / 1.55× / 2.50× / 4.10× / 6.70× | 1.00× / 1.06× / 1.12× / 1.18× / 1.26× |
| Rezonans | 1.00× / 1.48× / 2.32× / 3.70× / 5.85× | 1.00× / 1.08× / 1.16× / 1.24× / 1.33× |
| Hasat | 1.00× / 1.50× / 2.35× / 3.72× / 5.90× | 1.00× / 1.05× / 1.10× / 1.16× / 1.22× |
| Tuzakçı | 1.00× / 1.65× / 2.75× / 4.45× / 7.10× | 1.00× / 1.02× / 1.05× / 1.08× / 1.12× |
| Nöbetçi | 1.00× / 1.60× / 2.55× / 4.00× / 6.20× | 1.00× / 1.04× / 1.08× / 1.13× / 1.19× |
| Ritim | 1.00× / 1.51× / 2.41× / 3.83× / 6.05× | 1.00× / 1.07× / 1.14× / 1.21× / 1.29× |
| Akıntı | 1.00× / 1.45× / 2.25× / 3.50× / 5.40× | 1.00× / 1.08× / 1.17× / 1.26× / 1.36× |
| Bozucu | 1.00× / 1.49× / 2.37× / 3.77× / 5.95× | 1.00× / 1.09× / 1.18× / 1.27× / 1.36× |
| Cellat | 1.00× / 1.58× / 2.51× / 4.02× / 6.44× | 1.00× / 1.05× / 1.10× / 1.15× / 1.21× |

**Örnek:** Sekme'nin G1 baz hasarı 6 ve APS'si 1.10'dur. G5'te baz atış hasarı `6 × 5.15 = 30.90`, APS `1.10 × 1.18 = 1.298/s`; ayrıca normal sekme özelliği +5 hedefe kadar sayısal olarak büyür. G5 her zaman G1'in 16 kopyasından daha yüksek toplam DPS vermek zorunda değildir; avantajı alan/slot yoğunluğu ve mekanik odaklanmadır. Farklı gövdeler arasındaki Grade G artışı bu nedenle kendi optimizasyon eğrisiyle test edilir.

### 3.1 Birleşim kuralı ve istismar önlemi
- İlk tasarım varsayımı: **2× aynı `body_id` ve aynı G → 1× sonraki G**; G5 sınır. Rün combine koduyla çakışma varsa simülasyon öncesi uyarlanır.
- Aynı body_id'nin nadirliği sabit olduğu için ayrı `rarity` eşleştirmesine gerek yok; fakat item kimliği/grade/sahiplik doğrulanır.
- Tüketilen gövdedeki rünler, graftlar ve kilitli içerik durumu atomik olarak iade/aktarılır. Envanter doluysa işleme başlanmaz; başarısız işlem geri alınır. Aktif oyuncu kuleleri gizlice silinmez.
- G yükselince yeni mekanik, ek slot, pasif veya daha derin graft açılmaz. G görseli silüetin kademeli gelişimidir; low-poly yoğunluğu korunur.
- Nadirlik ile Grade birbirine çarpıp kontrolsüz hasar üretmesin: rarity **yalnız gövde tipinin doğal istatistiğinde** temsil edilir. Üzerine gizli %Epic/%Legendary güç çarpanı eklenmez.

## 4. Sinerji örüntüleri (zorunlu reçeteler değil)
| Takım düzeni | Nasıl çalışır? | Denge freni / alternatif |
|---|---|---|
| İşaretçi + Avcı + Cellat | İşaretli yüksek canlı hedef Avcı ile eritilir; Cellat bitirir | İşaret tek kaynak; hedef değişimi Avcı'nın odağını resetler |
| Sekme + Bozucu + Hasat | Çok hedefe debuff dağıt, ilk ölümlerle Hasat dalgası çıkar | Her sıçrama azaltılmış hasar; ceset bir kez patlar |
| Akıntı + Delici + Tuzakçı | Yol üzerinde düşmanları toplar, dar doğrultuya dizer, tuzağa sokar | Yavaşlatma tavanlı; tuzak şarj sınırlı |
| Rezonans + Ritim + Çan | Yakın yerleşim sayesinde periyodik güçlü atışlar sıklaşır | Aura istifsiz, yankı kendi kendini tetiklemez |
| Prizma + İşaretçi + Cellat | Birçok hedefe yayılan hasar, zayıf düşenlerin temizlenmesi | İşaret tek, bölünmüş saldırılar tam güç çarpan değil |
| Nöbetçi + Tuzakçı + Bozucu | Kaleye yakın savunma hattı, şifacı kaçaklarına karşı güvence | Erken dalga öldürmesi nispeten zayıf |
| Tek tür Avcı / Sekme / Tuzakçı vb. | Tek gövde türünü G yükselterek ve ona uygun rün aşılarıyla uzmanlaştırma | Her dalga profili için mutlak optimum olmamalı; yasak veya gizli ceza yok |

**Önemli ayrım:** Aynı gövdenin G artırımı, yeni bir mekanik kazandırmaz; tek mekanik sayısal olarak kuvvetlenir. Çoklu tür kombinasyonları ise farklı kuralların etkileşimiyle ortaya çıkar. Bu, RuneCraft'taki gerçek rün graft/crafting fusion davranışını **ikame etmez**.

## 5. Basit/güçlü görsel dil
G1 temel 2–3 kütleden oluşan silüet. G2 küçük katman, G3 genişlemiş başlık, G4 ek çerçeve/işaret, G5 belirgin fakat sade tepe parçası. Her gövdeyi 10 metreden ayırt eden tek form korunur. Gövde büyüdükçe efekt **sonsuz parçacık** üretmez; sabit geometriler, hafif ton/parlama ve saldırı telegraph'ı artar. Rune ve grade renklerini karıştırmayacak görsel hiyerarşi oluşturulur.

## 6. Kule kodeksi (UI)
- Sonlu 14 gövdenin her biri için ikon, 3D silüet, kısa sabit mekanik, G1–G5 skalası, edinme/açılma durumu, keşfedilmiş/oynanmış sayacı.
- Rünlerle **sonsuz graft tarifini toplatma yok**; tercih edilirse oyuncunun kendi tarif kaydı ayrı ve isteğe bağlı.
- Başlangıçta öneri: 4 gövde (Avcı, Sekme, Prizma, Nöbetçi) erişilebilir; diğerleri gelecekte Lütuf Ağacı üzerinden açılır. **Bu, kulelere dair henüz onaylanmamış öneridir**; kullanıcının kesin belirttiği kural dört başlangıç rünüdür.
- Kodeks keşfi, kule satın almak/elde etmek ve kullanmakla olur; tarif koleksiyonu zorunluluğu yoktur.

## 7. Gelecekteki skill tree uyumluluğu
- Başlangıç rün havuzu: **Ateş, Su, Elektrik, Buz**. Diğer rün aileleri **kilitli**, Lütuf Ağacı ile açılacak. Kilitli rünler normal/tüccar/gambler paketine gizlice giremez.
- İlk aşamada **en fazla bir aşı katmanı** açık olacak; derin craft kapasitesi gelecekteki Lütuf Ağacı'nda açılacak. Buradaki kısıt G derecesini değil, graft derinliğini hedefler; kesin kod karşılığı mevcut ağacın veri yapısından doğrulanır.
- **Kutsal eserler ilk koşuda kilitli**. Eser tüccarı ilgili açılım olmadan ürün veremez; etkin tüccar havuzunda gösterilmemesi önerilir.
- İlk sürümde skill tree UI yazılmayacaksa `unlocks` / `progression_flags` gibi tek bir doğrulanabilir servis ve veri tanımı hazırlanmalı. Kalıcı ağaç ayrı iş olarak ileride uygulanır. Testler kilitli içeriğin hiçbir drop/pack/merchant yolundan kaçmamasını doğrulamalı.

## 8. Kalibrasyon ve kabul ölçütleri
- 14 türün tamamına G1–G5 yükselme testi; hiçbir yükselme yeni mekanik/slot kazandırmaz.
- Karşılaştırmalar yalnız **aynı senaryo için aynı şartlarda** yapılır: tek tip spam, 2'li ve 3'lü karma, dört başlangıç rünü, sonra tüm açılmış rünler, farklı harita koridorları ve düşman profilleri. Tek tür spam yasaklanmaz.
- Metrikler: öldürme, dalga hasarı, gerçek HP hasarı, DoT, fazla hasar, sızan düşman, maliyet başına başarı, slot başına etkinlik, sim süresi, frame cost. Tüm hasarlar kaynak gövde, rün ve aşı dalına ayrıştırılabilir.
- 14 türün güçlü bir **kullanım alanı** bulunmalı, fakat hiçbir kule her haritada ve her dalga profilinde sürekli en iyi olmamalı. Sadece nominal DPS ile karar verilmez.
- Rün kaynaklı chain/DoT/echo ve kule kaynaklı sekme/yankı bileşimleri mevcut pressure/anti-recursion kurallarına uyar; performans testlerinde tetik patlaması olmaz.
- Pasif yuvasının kaldırılmasında eski kayıtlara migrasyon/uyumluluk ve satın alınmış pasif karşılığının kaybını önleyen açık politika uygulanır; *sessiz veri kaybı yok*.


## 9. Nadirlik/Grade teklif sistemi bağlantısı
- **Tek ortak `roll_quality()` matematiği** Rün Taciri, Kule Mimarı, Kumarbaz, düşürme ve paket sistemi tarafından kullanılır: tüccarın **seviyesi (L1–L5)**, tüccarın **arka plan nadirliği (Common–Legendary)**, paket kalite/fiyat seviyesi, biome erişimi ve kalıcı unlock flagleri ağırlıkları belirler.
- **Rün teklifinde** roll sonucu mevcut G1–G5 derecesine eşlenir; rünlere ek, yeni bir kalıcı Common–Legendary stat katsayısı eklenmez.
- **Kule teklifinde** önce `base_rarity` için aynı formül ailesi kullanılır, uygun/tamamen açılmış gövdeler arasından seçilir; gövdenin G1–G5 derecesi için **aynı fonksiyonun Grade baz ağırlıklarıyla ikinci roll'u** yapılır. Böylece G5 Legendary kule ile G1 Legendary kule birbirinden ayrılır.
- Kule nadirliği bir gövde türünün sabit tasarım özelliği; **paket nadirliği/kalitesi**, teklif üreticinin olasılık bütçesidir. Legendary paket etiketi "kesin Legendary kule" vaadi değildir; UI'da aday ve G olasılık aralığı gösterilir.
- Ortak matematik, başlangıç ağırlıkları, merchant seviyesine göre paket biçimleri, fiyatlar ve Kumarbazın **tek seçenekli bahis + tamamen boş paket** kuralları için `RuneCraft_Tuccar_Ekonomi_Tasarimi_V2.md` esas alınır.

## 10. Hazır kod işi değil, doğrulanacak parametreler
1. 14 gövdenin rarity ataması, ilk 4 gövde açılışı (V1 önerisi: Avcı/Sekme/Prizma/Nöbetçi), G istatistikleri ve fiyat bantları **tasarım başlangıcı**, henüz ölçümle onaylanmış oyun dengesi değil.
2. Baz atış+takılı rün formülünün nasıl birleştirileceği mevcut koddan doğrulanmadan sayıları körlemesine yazma; buff/mark/recast hasar kredilerini çift sayma.
3. Legendary gövde oyunu tek başına otomatik kazandırmamalı; elde etme zorluğu, maliyet ve karşı-düşman profili ile gücü birlikte değerlendirilmeli.
4. VN2-A GLM denge oturumlarıyla çakışan değişiklikler, sonuçlar alınmadan aynı simülasyon baseline'ına eklenmemeli.
5. Aktif yeni yetenek sistemi, evrensel yeni rün nadirliği veya otomatik G ile mekanik açma **bu kapsama dahil değil**.
6. Kullanıcı açıkça “prompt yaz” dediğinde V2 kule + tüccar dökümanlarının tamamı tek uygulama TODO/promptuna çevrilecek; şimdilik tasarım dosyasıdır.
