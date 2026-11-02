# Pasif v1 — Yankı zinciri ve uygun koşullarda pasif etkileri

Tarih: 2026-11-02. Çalışma alanı: `repo/`; karşılaştırma kaynağı: dokunulmamış `repo_base/`.
Godot: 4.7.2, GL Compatibility/headless. Karar kaynağı: `repo/docs/DECISIONS.md`.

## Sonuç

Yankı edinilebilir ve geçerli yuvası olan kuleye takılabilir. Önceki bot çalışmasındaki
sıfır kullanımın nedeni edinim engeli değil, **hiç kuşanılmaması**: 341 toplam paketin
11'i Yankı; 5 birleştirme, 460 mana ve 0 takma olayı. 341 sayısı Yankı paketi sayısı değildir.
Mevcut botun uygunluk filtresi ve farklı pasifle dolmuş yuvaları değiştirmemesi bu sonuca
uygundur; eski tekil karar zaman çizelgeleri bu kopyada bulunmadığı için her başarısız takma
anının kesin nedeni yeniden oynatılmış sayılmaz.

Yeni uygun tariflerde dört pasifin de doğrudan etkisi ölçüldü. Sızı tikleri/hareket aşılarını,
Yayılma alan/zemin/parça hedeflerini, Çatlak eşik olaylarını artırıyor. Çatlak zehirde daha erken
eşik karşılığında daha düşük azami yığın taşıyor; bu deneyde toplam hasarı düşürdü.

**Bir çalışma zamanı hatası düzeltildi:** Yankı çoğaltması mini/off-carrier ICD kontrolünden
sonra yapılıyor, aynı düğümden iki mini çağrı kabul edilebiliyordu. Çoğaltma ICD kabulünden
önceye taşındı. Regresyon: önce 2 mini Golem, sonra 1. Paket fiyatı, nadirlik/tier dağılımı,
pasif sayıları ve mekanik spec byte olarak değişmedi (`runs/unchanged-contracts.json`).

## Yöntem ve kanıt kapsamı

- **Kontrollü:** gerçek oyun sahnesi, derleyici ve combat; simülasyon duraklatılmışken elle
  verilen eşit tikler/mesafeler/uygulamalar ve hedef konumları. Sahte hasar tarifleri yerine
  katalog tarifleri kullanıldı. Salt taşıyıcıyı ayırmak için derlenmiş statü/propagator seçildi.
  Sonuçlar: `runs/controlled.json`; test: `repo/tests/test_passive_v1.gd`.
- **Akış:** klasik harita, seed 3, tek epic Sharpshooter, `at=6`, 40 saniye; 1.5 saniyede üç
  normal düşman, paket içi aralık 0.15 s, HP girdisi 800 (gerçek runtime HP scale uygulanır),
  hız ×0.5. Bu kol çoğu düşmanı öldürmeden etkiyi gözler.
- **Gerçek dalga:** aynı harita/kule/tohum, `enemies.mode="waves"`, `from=12`, 100 saniye,
  warmup 0; HP, türler ve paket zamanlaması gerçek oyun kodundan gelir, spec override yok.
  Her kolda 45 düşman doğdu ve ölçüm dalga 12 içindeydi. Süre sonunda bazı düşmanlar hâlâ
  yaşıyor: tablolar tamamlanmış bir dalga/oyun kazanımı iddiası değildir.
- Her A/B kolunda **yalnız pasif listesi** farklıdır: boş ↔ ilgili pasif T5. Konum, rune,
  sınıf, rarity, birebir rolled stats ve ölçüm süresi otomatik karşılaştırıldı.
- 80 ham koşu = 40 eşlenik çift; 80/80 geçerli JSON, 0 script/parse hatası. 4 bağımsız
  pasifsiz tekrarın bütün sonuç JSON'ları birebir aynı. `runs/analysis.json` ve iki manifest.
- Sandbox gerçek combat/spawner kullanır; ekonomi ücretsiz, kale yenilmez. Sızma savunma
  açığını gösterir; mana verimliliği, rarity edinme maliyeti veya tüm oyun dengesi ölçülmedi.
  Tek seed ve T5 senaryoları, bütün tier'ler için denge kanıtı değildir. Yankı'nın beş tier
  saldırı sınırları ayrıca kontrollü test edildi.

Hasar sütunları **gerçek kaldırılan HP**; overkill dahil istenen hasar değildir.
Tüm oklar pasifsiz → T5 anlamındadır; kontrollü eşik tablolarında uygulama sayısı sabittir.

## Yankı: edinim → yuva → uygunluk → saldırı → yürütme

| Bağlantı | Kod ve kanıt | Sonuç |
|---|---|---|
| Paket kimliği | `scripts/towers.gd::roll_pack`, tüm 10 kimlikten uniform `randi_range` | Yankı teorik %10; seed 3, serial 0..99999 ölçümü 9902/100000 = %9.902 |
| Tier | `data/towers_v1.json::passive_tier_weights` | 70/22/6/1.5/0.5%; kimlikten sonra ayrı RNG çekimi |
| Gerçek satın alma | `game.gd::buy_passive_pack` + testte gerçek envanter | 40 mana; yer yoksa para ve serial ilerlemez; satın alınan Yankı takıldı |
| Yuva/rarity | `rune_store.gd::equip_passive` | common 0, uncommon/rare 1, epic/legendary 2; sınır dışı yuva ve geçersiz tier reddedilir |
| Etkisiz eşya | `towers.gd::has_effect` / UI uyarısı | Aşısız tarifte false, aşılıda depth>0 ile true; false olsa bile oyun takmayı engellemez |
| Bot seçimi | `tools/persona_bot.gd::_equip_passives` | Uygun olmayanı atlar; dolu yuvada sadece aynı pasifin daha üst tier'ini takar |
| Saldırı saati | `tower.gd::_begin_attack`, `root_ctx` | Pozitif N'nin katları: T1..T5 için 6/5/5/4/3; hedef yoksa sayaç ilerlemez |
| Teslim | `combat.gd::_echo_ops` | Host depth 0 tek; depth>0 alt ağaç iki kez, iç içe katlanarak dört/sekiz kez değil |
| Sınırlar | `minis.gd::gate`, combat budget/generation | Aynı UID/tower ICD korunur; uygulama bütçesi paylaşılır; yayılım nesil sınırı değişmez |

Yankı tier ölçümü: T1..T5 için N−1/N/N+1 saldırıları; gerçek `light1{light_beam:[fire1]}`
aşı hasarı **2.88 / 5.76 / 2.88**, ana Işık hasarı her seferinde **3.20**.
T2 ile T3'ün ikisinin de N=5 olması veridir; değiştirilmedi. Aynı pasifler yığılmaz,
en yüksek tier seçilir (`Towers.effective`; mevcut testlerle de kapsanır).

Yaylım/Nova tek saldırıda sırasıyla 3/8 kök hedef olayı çıkarır; üçüncü saldırıda aşı yürütme
sayısı 6/16'dır. Keskin Nişancı, Odak ve Kapan için 2'dir. Kapan ve kaydedilmiş kök bağlam
saldırı anındaki bayrağı taşır; sonraki saldırının sayacını sonradan okumaz. Meteor/lavabolt da
kendi callback'lerinde yakalanmış bağlamı kullanır. `echo.requested_event` ve
`echo.eligible_event` **saldırı sayısı değil**, teslim edilen kök olayındaki bayrak ve yapısal
aşı varlığı sayılarıdır; yaşayan hedef, ICD ve bütçe sonrası fazladan hasar garantisi değildir.
Gerçek etki, aşı yürütme ve element HP hasarıyla ayrıca doğrulandı.

Önceki araştırmanın özeti `runs/bot-v2-echo-evidence.json` içinde ayrıştırıldı. İlk aşamada
aşısız/uygunsuz tarifler, sonrasında dolu rarity yuvaları ve botun farklı pasifi değiştirmeyen
kuralı makul açıklamadır. Bot toplam yuva sayısına bakarak dolu yuvalar varken de paket
almaya devam edebilir. Bu bir seçim/harcama politikası zayıflığıdır; oyun drop/equip hatası
olarak düzeltilmedi. Eski `passive-manifest.json` removal koşularının manifestidir;
Echo hiç takılmadığı için orada Echo ablation olmaması çalışma zamanı testi sayılmaz.

### Yankı: gerçek dalga ve yerel kontrollü karşılığı

| Tarif / taşıyıcı | Doğrudan sayaç: pasifsiz → T5 | Gerçek HP hasarı | Öldürme | Sızma |
|---|---|---:|---:|---:|
| Işık → Ateş vuruş | uygun kök 0 → 46; aşı 145 → 180 | 866.50 → 956 | 4 → 5 | 33 → 33 |
| Volkan lava_blob → Ateş | uygun kök 0 → 30; aşı 289 → 373 | 2692.40 → 2777.50 | 18 → 21 | 18 → 15 |
| Golem yumruk → Ateş | bayrak 0 → 135; uygun kök 0 → 20; aşı 76 → 96 | 1302.30 → 1354.20 | 5 → 5 | 31 → 31 |
| Kovan ısırık → Ateş | uygun kök 0 → 198; aşı 570 → 745 | 2770.20 → 3235.50 | 24 → 29 | 16 → 12 |
| Meteor isabet → Ateş | uygun kök 0 → 21; aşı 294 → 371 | 2683.30 → 2756.40 | 18 → 19 | 19 → 18 |
| Işık → mini Golem | uygun kök 0 → 46; ICD ret 133 → 175 | 963.20 → 1040.10 | 4 → 5 | 33 → 32 |
| Golem slam → Ateş | uygun kök 0 → 111; aşı 164 → 266 | 1386.50 → 1549.70 | 5 → 7 | 31 → 29 |
| Yanma tik → Işık | uygun kök 0 → 38; aşı 91 → 113 | 1002.60 → 1015.90 | 4 → 5 | 32 → 32 |
| Zehir tik → Işık | uygun kök 0 → 38; aşı 108 → 140 | 856.60 → 892.30 | 3 → 3 | 33 → 33 |
| Kanama hareket → Işık | uygun kök 0 → 39; aşı 102 → 133 | 745.30 → 787.40 | 3 → 3 | 33 → 33 |

Kontrollü mini ICD testi aynı anda **2 → 1** çağrı düzeltmesini ve sonraki olayda yeniden
çağrılmamasını kanıtlar. Ayrı gerçek off-carrier itme aşısında bir itme yürür, ikinci tekrar
ICD'ye takılır. Bütçesi 1 olan olayda ilk hedef işlenir, ikinci hedefe yayılma olmaz.
Akış mini örneğinde düzeltme sonrası her iki kolda 6 Golem ve 38 mini saldırı vardır;
Yankı ana olayda derlenmiş mini düğümünün eşlik eden izinli payload'ını yine artırabilir.
Mini'nin kendi saldırıları `minis.attack_ctx` ile çalışır; kule saldırı sayacını ilerletmez.

**Taşıyıcı/koşul ayrımı:** Golem normal yumruk yerine her üçüncü birim saldırısında slam
payload'ını seçer. Kule Yankı sayacı ile birim slam sayacının fazı aynı olmayabilir. Yalnız
`golem_punch` aşısı seçilen slam kökünde yoktur: 135 bayraklı kökün yalnız 20'si bu örnekte
aşı içerir. `ground_slam` aşısı ayrı koşuda çalışır. Volkanın her blob'u ve Nova/Yaylımın her
hedefi ayrı kök olabilir; “bir saldırı = bir bayraklı kök” varsayımı yanlıştır.

**Karar gerektiren eski zamanlama belirsizliği:** DoT/hareket statüsü ilk uygulamadaki
`op` kopyasını tutar. Sıradan ilk isabetten sonra Yankı ile yenilemek mevcut tik aşısını
ikiye çıkarmaz; statü ilk defa Yankı isabetinde kurulursa iki kat aşı sonraki tiklerde de
kalır. Aynı statüye üçüncü saldırıda yenileme, ardından eşit iki tik / iki tile deneyinde:

| İlk kurulum saldırısı | Yanma aşıları | Zehir aşıları | Kanama hareket aşıları |
|---|---:|---:|---:|
| 1 (normal), sonra 3'te yenileme | 2 | 2 | 2 |
| 3 (Yankı), sonra 3'te yenileme | 4 | 4 | 4 |

Kaynak: `combat.apply_status` mevcut statünün `op` alanını yenilemez; `tick_statuses` / `move`
kayıtlı op'nun slotlarını kullanır. Bu “hiç uygun değil” değildir; aşı taşıyıcısına ve ilk
kurulum sırasına bağlıdır. Mevcut sözleşme gelecekteki tiklerden hangisinin N'nci saldırıya
ait sayılacağını belirtmiyor. Tek seferlik hak, son yenilemenin programı veya statü ömrü boyunca
kopya seçeneklerinden biri seçilmeden semantiği değiştirmek güç değişikliği olur. Değiştirilmedi;
kontrollü kanıt ve gerçek dalga karşılıkları saklandı. Bu açık karar gereksinimi, düzeltilen
mini ICD ihlalinden ayrıdır.

## Sızı / Agony (`swift_decay`)

Kontrollü burn/poison: tek statü, eşit 2 s, 0.01 s adımlar, ilgili tikte Işık aşısı.
Kanama: eşit 2 tile, 0.01 tile hareket adımları; süre parametresi iki kolda aynıdır.

| Taşıyıcı | Hız | Doğrudan tik / hareket aşı sayısı | Gerçek hasar | Süre |
|---|---|---|---:|---|
| `fire3{burn:[light1]}` | 1 → 1.6 | 2 → 3 | 8.052 → 12.078 | 3 s → 3 s |
| `poison3{poison_tick:[light1]}` | 1 → 1.6 | 2 → 3 | 10.292 → 15.438 | 4 s → 4 s |
| `blood3{bleed:[light1]}` | 1 → 1.6 | 2 → 3 | 12.148 → 18.976 | 4 s → 4 s |

Gerçek dalga:

| Tarif / taşıyıcı | Doğrudan sayaç: pasifsiz → T5 | Gerçek HP hasarı | Öldürme | Sızma |
|---|---|---:|---:|---:|
| Yanma tik → Işık | tik 93 → 132; aşı 91 → 131 | 1002.60 → 1113 | 4 → 5 | 32 → 32 |
| Zehir tik → Işık | tik 111 → 148; aşı 108 → 146 | 856.60 → 1116.10 | 3 → 8 | 33 → 30 |
| Kanama G4 hareket → Işık | hareket eşiği 89 → 134; aşı 89 → 134 | 1137.50 → 1362.30 | 8 → 11 | 29 → 27 |

Sızı açıklamadaki süreyi değiştirmeyen hızlandırmayı yapıyor. Kanama zamana değil mesafeye
bağlıdır: native hasar/tile ×1.6 ve hareket aşısı aralığı ÷1.6. Sabit duran hedefin native
kanaması sırf zaman geçiyor diye işlemez. Kısa “tik hızı” UI cümlesi bunu tam anlatmıyor;
kod gücü korunup tasarım belgesine açıklama eklendi. Akışta native yanma tikleri 59→92,
zehir 69→112, kanama hareket eşiği 34→62. Hedef erken ölürse dalgadaki toplam tik kazancı
teorik ×1.6'dan düşük olabilir.

## Yayılma / Bloom (`expanse`)

Kontrollü meteor alanında altı hedef r=0.55 dışında, r+0.5 içinde; zemin hedefleri kendi
hücresi dışında ama genişletilmiş 0.8 yarıçap içinde; parçalarda yeterli farklı hedef vardır.

| Mekanik | Derlenmiş parametre | Gerçek hedef/vuruş | Gerçek hasar |
|---|---|---:|---:|
| Meteor G3 `AreaImpact` | r 0.55 → 1.05 | 0 → 6 | 0 → 100.8 |
| Volkan G4 `CreateGroundField` | r 0.30 → 0.80 | 1 → 7 | 3 → 21 |
| Meteor G3 `SpawnFragments` | n 2 → 4 | 2 → 4 | 28 → 56 |

Gerçek dalga:

| Tarif / taşıyıcı | Doğrudan sayaç: pasifsiz → T5 | Gerçek HP hasarı | Öldürme | Sızma |
|---|---|---:|---:|---:|
| Meteor G3 | ek alan hedefi 172 → 299; parça 88 → 55 | 2213 → 2777 | 11 → 13 | 25 → 23 |
| Volkan G4 | alan hedefi 183 → 285; zemin 150 → 183 | 3087.60 → 3334.70 | 20 → 36 | 16 → 0 |
| Ateş G3 iz | zemin 256 → 402 | 862.50 → 945.80 | 3 → 4 | 33 → 32 |

Yayılma alan/zemin/parça sözleşmesini karşılıyor. Parça arama mesafesi hâlâ 1 tile, her parça
farklı hedef ister; n artışı hedef yoksa vuruş üretmez. Dalga Meteor kolunda parçalar 88→55
düşerken alan hedefleri 172→299 ve öldürmeler 11→13 artmıştır: alanın önce öldürdüğü
hedefler sonraki parçalara kalmaz. Sadece parça sayacına bakmak toplam faydayı gizler.
Ateş izi aynı tür/tower/hücrede yığılmaz; örtüşen alanlar bir tick'te tek vuruş verir.
Akış iz kolunda zemin vuruşu 111→111 ve hasar 536.5→536.5: o geometrinin ek hedefi yoktur;
dalga kolu 256→402 zemin vuruşuyla farkı gösterir. Bu bir etkinleşme koşuludur, kod hatası değil.

## Çatlak / Fracture (`breaking_point`)

Kontrollü sabit uygulama sayısı: normal eşiğin bir eksiği. Her tarifin eşik slotunda Işık;
kanama ayrıca rupture slotunda Işık taşır. T5 eşik olay hasar katsayısı ×1.4 ayrıca iki kolun
da tam bir kez eşik ürettiği ayrı testle dört statüde doğrulandı; alt ağaç tekrar tekrar ölçeklenmez.

| Statü / tarif | Eşik | Eşit uygulama | Olay / aşı | Gerçek hasar |
|---|---|---:|---|---:|
| `ice3{freeze:[light1]}` | 4 → 3 | 3 | freeze 0→1; aşı 0→1 | 0 → 8.064 |
| `electric4{overload:[light1]}` | 5 → 4 | 4 | discharge 0→1 | 0 → 18.564 |
| `poison3{toxic_stack:[light1]}` | 5 → 4 | 4 | eşik 0→1 | 0 → 8.064 |
| `blood4{intensity:[light1],rupture:[light1]}` | 5 → 4 | 4 | eşik 0→1; iki aşı | 0 → 52.528 |

Donma süresi artırılmıyor; bu Ice G3'te her gerçekleşen donma 1.0 s. Çatlak daha erken/sık
donma üretir. Sıfırdan kurulmuş eşit HP hedefler kullanıldığı için önceden kalan yığın veya
ıslaklığın eşik indirimi bu sonuca karışmaz. Mevcut testler min-1 sınırını ve ilk uygulamada
azaltılmış zehir/kanama eşiği olayını da kapsar.

Gerçek dalga:

| Tarif / taşıyıcı | Doğrudan sayaç: pasifsiz → T5 | Gerçek HP hasarı | Öldürme | Sızma |
|---|---|---:|---:|---:|
| Soğuk → donma Işık | donma 30 → 38; aşı 30 → 34 | 777.60 → 784.60 | 4 → 6 | 32 → 32 |
| Elektrik overload → Işık | discharge 56 → 71 | 1715.10 → 2147 | 7 → 12 | 31 → 26 |
| Zehir toxic_stack → Işık | eşik 7 → 9; tik 112 → 107 | 711.40 → 633 | 3 → 3 | 33 → 33 |
| Kanama intensity+rupture → Işık | eşik 21 → 27 | 1098.50 → 1379.80 | 8 → 9 | 30 → 29 |

Zehir örneğinde eşik 7→9 kez gerçekleşirken gerçek hasar **711.4→633.0**, öldürme/sızma
**3/33→3/33** kaldı. Akışta da hasar 407.6→370.9. Azami stack bir azaldığı için native DoT
üst sınırı düşer; slot kazancı bunu karşılamaz. Bu açıkça tarif edilmiş bir tasarım takasıdır;
“fayda yok” ile “eşik kodu çalışmıyor” ayrılmalıdır. Yığın tavanı, bonus veya açıklamanın
oyuncuya bu bedeli nasıl anlatacağı hakkında yeni karar uygulanmadı.

## Diğer pasiflerin açıklama–kod kısa denetimi

Bu bölüm yeni dalga denge çalışması değil; tablo, locale ve handler karşılaştırmasıdır.
Yeni dört pasif deneyi ve mevcut `tests/test_towers.gd` kapsamı ayrı tutuldu.

| Kimlik / görünen ad | Kodun yaptığı | Uyum / sınır |
|---|---|---|
| `chain_master` / Sekme | `ChainTransfer.hops`, `Pierce.n` +hedef; power çarpanı | Uyumlu; yeterli farklı hedef ve olay bütçesi gerekir |
| `lingering` / Mühür | slow pct+dur, freeze/stun süreleri, ForceMove mesafesi | Uyumlu; charge stun dahil; stun ICD süresini değiştirmez |
| `soul_tether` / Dirim | `life` parametresi; ana ve mini çağrı; mini ICD life farkı kadar uzar | Uyumlu; tek düğüm çağrısını üst üste bindirmez |
| `blood_oath` / Kan Yemini | kill kredisiyle kalıcı root power artışı, cap; serialize edilir | Uyumlu; root power ifadesi her taşıyıcının sabit DoT'sine genel DPS çarpanı demek değildir |
| `momentum` / Hararet | aynı hedef lock_time boyunca 4 s hız rampı, hedef/null değişiminde reset | Ana saldırı yolu uyumlu; çağrılar kendi hedef/lock teslimini korur |
| `harvest` / Ruh Hasadı | `on_kill` doğru kuleye ek mana verir | Uyumlu; yalnız hasar vermek veya başka kule öldürmesi mana vermez |

Sızı/Yayılma/Çatlak/Yankı için yukarıdaki özel koşullar geçerlidir. Görünen kısa UI
cümleleri Sızı'nın mesafe saati, Çatlak'ın poison cap bedeli ve Yankı'nın gecikmiş taşıyıcı
ömrünü açıklamakta zayıftır. Yeni UI veya sanat üretilmedi; sözleşme belgesi mevcut kodu
açıklayacak biçimde güncellendi. Sınıfın kendi Siege alanı recipe `AreaImpact`'ına sonradan
eklenir; pasif dönüşümü recipe programı üzerinde olduğundan o sınıf alanı Yayılma'nın
etki tespitine dahil değildir. Bu kapsam kararı değiştirilmedi.

## Düzeltmeler, değişmeyenler ve açık kararlar

1. **Düzeltildi — Yankı ICD kabul sırası.** `scripts/combat.gd::run_event` içinde expand →
   gate. `scripts/minis.gd` sadece kabul edilmeyen mini/off-carrier sayacını ekler.
   Önceki bağımsız kontrollü koşu 53/54, yalnız bu regresyon başarısız (2 çağrı);
   düzeltmeden sonra aynı çekirdek 54/54. Son genişletilmiş pasif test dosyası 71/71.
2. **Gözlem altyapısı.** Tikler, alan/parça vuruşları, zemin vuruşları, yük/zehir/kanama
   eşikleri ve Yankı bayrak/uygunluk sayaçları eklendi. Bunlar sadece stats dictionary'ye
   yazar; hedefler, zamanlar, RNG veya gameplay kararı bu sayaçları okumaz.
3. **Belgelendi.** Sızı'nın distance-based kanaması, Çatlak poison tradeoff'u, Yankı ICD
   ve koşul sınırları. `DECISIONS.md` notu yeni bir balance kararı değildir.
4. **Değiştirilmedi / karar bekler.** Rastgele paket/slot fırsat maliyeti; botun farklı
   pasifi değiştirmemesi; T2/T3 Yankı eşitliği; poison cap takası; ilk statü op'suna bağlı
   gecikmiş Yankı semantiği. Bunların güç veya drop revizyonu onay olmadan yapılmadı.

Python tarafında tower rarity/passive runtime yok; bunlar saf Godot katmanıdır.
Paylaşılan rune compiler/spec ve Python kuralları değişmedi. Compiler parity korunmuştur.
Bağımsız salt-okuma incelemesi de expand → gate düzeltmesinin aynı tower|uid ICD'yi koruduğunu
ve sayaçların gameplay tüketicisi olmadığını doğruladı. Git komutu/commit/push yapılmadı.

## Testler ve kabul kapıları

Proje kökünden çalıştırılan tam satırlar:

```bash
bash tests/run.sh
bash tests/python/run.sh
bash tests/rendered.sh
bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json
bash tools/import_check.sh
python3 tools/verify_layout.py
```

Hepsi `tools/bg.sh start NAME SECONDS -- ...` altında hard timeout ile çalıştırıldı;
`wait NAME MAX` somut `.pid/.rc` üzerinden izlendi. Deneylerin her Godot prosesi ayrıca
`timeout --kill-after=5 80` altında, gerçek PID ve tam komutla manifestlere yazıldı.
Final test PID kaydı `runs/process-records.json`; `pgrep -f` ve sınırsız bekleme yoktur.

| Kontrol | Gerçek sonuç | Ham kayıt |
|---|---|---|
| Başlangıç Godot | 2943/2943, rc=0 | `runs/tests-godot-baseline.log` |
| Son Godot | **3014/3014**, yeni dosya 71/71, rc=0, 0 script error | `runs/tests-godot-final.log`, `runs/controlled-after.log` |
| Python mekanikler | **202/202** | `runs/tests-python.log` |
| Python mekanik v3 / field lifecycle | **10/10 + 13/13 unittest** | aynı kayıt |
| Monotonluk | **403 ekleme, %2 üstü 0 düşüş, en kötü %0.00** | aynı kayıt |
| Derleyici eşliği | **2185/2185** + test-only field **29/29** | aynı kayıt |
| Pasif A/B JSON doğrulama | **80/80**, eşit koşullu **40 çift**, **4 birebir tekrar** | `runs/manifest.json`, `carrier-manifest.json`, `analysis.json` |
| Sandbox smoke | rc=0, gerçek JSON ve `SANDBOX_RESULT_OK` | `runs/acceptance-sandbox.log`, `sandbox-smoke.json` |
| Statik lint | 0 error, 3 warning (öncesi 0 error, 4 warning) | `runs/lint-before.json`, `lint-after.json` |
| Rendered beş boyut UI/world | **GEÇMEDİ:** ilk gamescope Vulkan physical device bulamadı; 10 suite'in hiçbiri tamamlanmadı | `runs/rendered-1920x1080.log` |
| Editör import | **GEÇMEDİ:** rc=1, soket açma/listen hataları; 4 engine ERROR | `runs/acceptance-import.log` |
| Layout | **GEÇMEDİ:** `production/specs/asset_manifest.json` bu çalışma kopyasında ve base'de yok | `runs/acceptance-layout.log` |

Godot rc=0 kayıtları hatasız kapanış anlamına gelmez: başlangıçta 5 engine ERROR / 68 WARNING,
sonda 5 engine ERROR / 70 WARNING vardır; script error iki koşuda da 0. Ortak kapanış
PagedAllocator/RID/ObjectDB sızıntısı aileleri test harness'inin mevcut istisnalarıdır. ObjectDB
266→274, dummy mesh/instance RID 66→68; ek testler farklı asset prototype'larını cache'e yükler.
Bunlar giderildi diye sunulmadı; tüm tanılar `runs/diagnostics.json` ve ham loglarda.
Statik lint uyarıları mevcut `res://` dinamik yol/fixture uyarılarıdır. Host GPU/import
kabulü ve eksik layout girdisi giderilmeden tam proje kabulü / klasör swap'ı tamamlandı denemez.

## Yeniden üretim ve teslim

```bash
cd repo
# Kontrollü deney, standart suite tarafından da keşfedilir:
# XDG_* dizinleri tests/run.sh ile proje içinde ayarlanır.
bash tests/run.sh
bash tests/python/run.sh
# Tam 80 koşu matrisi; varsayılan sonuçlar proje içinde tests/artifacts/passive-v1'e gider.
# İncelenen teslimin ham girdileri/dökümleri ../runs içindedir.
bash tools/bg.sh start passive-reproduce 900 -- python3 tools/passive_v1_experiments.py --out-dir ../runs/reproduction --jobs 2
bash tools/bg.sh wait passive-reproduce 900
python3 tools/passive_v1_analyze.py --runs ../runs/reproduction
```

Teslimde ana 64 koşu ve ek 16 taşıyıcı koşusu iki ayrı manifesttedir. Tekrar için yukarıdaki
komut yeni `runs/reproduction` dizinini kullanır; orijinal ham kanıtı korur. Analyzer aynı adı
iki manifestte görürse bilerek reddeder. Tekrarda
`--cases ... --manifest ...` ile alt matris de seçilebilir. Bu çalışma için PID'ler ve komutlar
sadece kendi koşuları bağlamında geçerlidir.

- `REPORT.md`: bu rapor.
- `passive_v1.diff`: repo_base → repo; `.godot`, `tests/artifacts`, `*.uid`, `__pycache__`
  ve Git metadata hariç unified diff; üretim scripti `runs/make_diff.py`.
- `runs/`: deney başına `.exp.json`, `.json`, stdout `.log`, `.engine.log`; PID/timeout/sonuç
  manifestleri; kontrollü önce/sonra, test/host kapıları, kaynak hash'leri ve eşlenik analiz.
- `_build` sync/swap/merge yapılmadı; Claude'un host üzerinde son kabulüne bırakıldı.

## Ek: 40 saniyelik yüksek-HP akış tablosu

| Senaryo | Doğrudan sayaç (pasifsiz → T5) | Gerçek HP hasarı |
|---|---|---:|
| Sızı yanma | tik 59 → 92 | 643.60 → 763.20 |
| Sızı zehir | tik 69 → 112 | 522.40 → 849.70 |
| Sızı kanama | hareket eşiği 34 → 62 | 603.40 → 798.70 |
| Yayılma meteor | alan 94 → 189; parça 78 → 118 | 1480.50 → 2375.70 |
| Yayılma volkan | zemin 208 → 324 | 3857.60 → 5510.30 |
| Yayılma ateş izi | zemin 111 → 111 | 536.50 → 536.50 |
| Çatlak soğuk | donma 17 → 23 | 456.20 → 535 |
| Çatlak elektrik | deşarj 37 → 54 | 1336.50 → 1797.20 |
| Çatlak zehir | eşik 2 → 2 | 407.60 → 370.90 |
| Çatlak kanama | eşik 13 → 16 | 658.70 → 953.80 |
| Işık → Ateş vuruş | uygun kök 0 → 29; aşı 87 → 116 | 571.30 → 661.50 |
| Volkan lava_blob → Ateş | uygun kök 0 → 24; aşı 216 → 288 | 2066.60 → 2230.80 |
| Golem yumruk → Ateş | bayrak 0 → 35; uygun kök 0 → 22; aşı 52 → 74 | 1012.40 → 1080.80 |
| Kovan ısırık → Ateş | uygun kök 0 → 88; aşı 298 → 348 | 1567.40 → 1651.10 |
| Meteor isabet → Ateş | uygun kök 0 → 13; aşı 199 → 257 | 1861.30 → 1969.30 |
| Işık → mini Golem | uygun kök 0 → 29; ICD ret 81 → 110 | 635.40 → 707.50 |
| Golem slam → Ateş | uygun kök 0 → 13; aşı 127 → 140 | 1087.60 → 1111.90 |
| Yanma tik → Işık | uygun kök 0 → 23; aşı 59 → 78 | 643.60 → 678.10 |
| Zehir tik → Işık | uygun kök 0 → 23; aşı 69 → 92 | 522.40 → 564.10 |
| Kanama hareket → Işık | uygun kök 0 → 23; aşı 34 → 45 | 255.50 → 278.30 |
