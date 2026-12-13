# RuneCraft — Ses Efektleri V2 (sıfırdan)

Claude'un tasarımı, 13 Aralık 2026. Kullanıcı: "Mevcut sesleri beğenmiyorum, hepsi yeniden yapılacak; öncekileri
referans göstermeden, sıfırdan. Elektronik olmasın, doğa olsun; VFX'e, animasyona ve durumun görünümüne uyumlu olsun."

Bu belge sesin **kimliğini**, **kurallarını** ve oyundaki **her ses olayının** nasıl duyulması gerektiğini tanımlar.
Eski ses dosyaları, eski tarifler ve eski ses kılavuzu bu işte kullanılmaz ve açılmaz. Yalnız oyunun sesi çalan
teknik altyapısı (`scripts/audio/audio_director.gd`, `data/audio/audio_events_v1.json` biçimi) korunur.

---

## 1. Kimlik

**Masa üstünde canlanan küçük bir diorama: gerçek malzemelerin yakından kaydedilmiş sesi.** Oyun 45° kameradan
görülen, tıknaz, voksel bir dünya. Büyü efektleri (VFX v4, `docs/design/vfx/VFX_V4.md`) sert kenarlı, katı,
kristal kesitli şekillerden oluşuyor. Ses de aynı şeyi yapar: her efekt **bir malzemedir** ve o malzemenin gerçek
sesiyle duyulur. Buz kristali gerçek buz gibi çatlar, taş blok gerçek taş gibi oturur, alev gerçek alev gibi
nefes alır. Büyünün "sihirli" tınısı elektronikten değil, **akustik çalgıların doğal tınısından** gelir (cam
armonika, kalimba, el çanı, ahşap marimba, kaval nefesi, yaylı pizzicato, deri davul).

Ölçek: sesler **minyatür ve dokunsal**, sinematik değil. Yakın, kuru, sıcak. Dev patlama yerine avuçta kırılan
bir kaya.

## 2. Altın kurallar

### 2.1 Görüntü = ses (VFX ve animasyon eşlemesi)

1. **Her ses bir görsel olaya bağlıdır.** Görseli olmayan ses yoktur (UI ve ortam hariç).
2. **Başlangıç karesi:** sesin vuruşu, görseldeki ilk temasla ya da en parlak kareyle aynı karededir
   (±1 kare, 16 ms). Mermi sesi atışta değil çarpmada patlar; uçuşta yalnız hafif bir hava sesi olabilir.
3. **Süre = görselin ömrü.** Ses, efekt söndükçe söner. Halka 0,5 sn yaşıyorsa ses kuyruğu da 0,5 sn'de biter.
   Alan efektleri (lav havuzu, rüzgar tüneli) alan yaşadığı sürece kısık bir döngü yatağı çalar, alan kapanınca
   yumuşakça kapanır.
4. **Büyüklük = ağırlık.** Küçük mermi hafif ve tiz; meteor, boss ve kule kurma gövdeli ve alçak. Ekrandaki boyut
   ile sesin alt frekans gövdesi orantılıdır.
5. **Malzeme = görüntüdeki malzeme.** Şekil buz kristaliyse buz, beyaz parçalar taşsa taş, altın taramaysa metal
   sürtünmesi. Renk değişirse (graft ile ikinci element) ses de ikinci elementin imzasını küçük bir katman olarak
   alır (ör. ateş izine ıslanma: alev hışırtısının üstünde kısa buhar tıslaması).
6. **Animasyon eşlemesi:** düşman ve boss sesleri klip olaylarına bağlanır (`spawn`, `roar`, `hit`, `death`,
   faz geçişi). Kükreme ağzın açıldığı karede, ölüm sesi yere düştüğü karede.

### 2.2 Durumun görünümüyle uyum

- Ağır düşman ağır, hafif düşman hafif duyulur; zırhlı düşmanın vuruşu zırh malzemesiyle duyulur.
- Ölüm, ölüm görseline uyar (VFX v4): **donmuş** düşman buz gibi kırılır, **yanan** düşman kül olup savrulur,
  **zehirli/kanayan** düşman yumuşakça çöker.
- Kalkanlı düşmanda vuruş kalkan malzemesine gelir; kalkan kırılınca kırılma sesi ayrıdır.
- Güçlendirilmiş (şampiyon, can çarpanlı) düşman aynı sesin daha alçak ve gövdeli hâlidir; ayrı bir ses değildir.
- Boss fazı değişince boss sesleri bir kademe ağırlaşır.

### 2.3 Elektronik değil, doğa

**Yasak:** synth pad, testere/kare dalga, FM zil, chiptune, lazer "piyuv", bip/blup, bilim kurgu whoosh'u,
yükselen riser, tremolo vızıltı, bitcrush, vocoder, autotune, robotik ses, hazır "oyun UI" ses paketleri.
Elektrik bile elektronik değildir: gerçek kıvılcım, kuru dal kırılması, kâğıt yırtılması ve statik çıtırtı
kayıtlarından kurulur.

**İzinli kaynaklar:**
- CC0 alan kayıtları ve foley (Freesound CC0, FSD50K CC0, BBC/Sonniss gibi açık lisanslar yalnız lisansı CC0 veya
  eşdeğer serbestse). Her dosyanın kaynağı ve lisansı kayda geçer.
- Akustik çalgı örnekleri (VCSL CC0, VSCO 2 CE CC0): cam armonika, kalimba, el çanı, marimba, ksilofon, kaval,
  flüt nefesi, yaylılar (pizzicato, col legno), deri davul, def, kastanyet, tahta blok.
- Sentez yalnız iki iş için: düşen sinüsle alçak gövde (darbe ağırlığı) ve şekillendirilmiş gürültü (hava,
  toz). Sentez katmanı hiçbir seste tek başına duyulmaz.

### 2.4 Tonal dil

Tonal her şey (UI, ödül, büyü tınısı) **mi minör pentatonik** içindedir: E G A B D. Kazanç, onay, açılış
yukarı giden; kayıp, iptal, kapanış aşağı inen figürlerle. Elementlerin tınıları aynı gamda olduğu için çok sayıda
efekt aynı anda çaldığında akort bozulmaz.

### 2.5 Kulak yorgunluğu (yoğun dalga)

- **Katmanlar:** T1 nadir ve önemli (boss, kale düşmesi, zafer), T2 olaylar (kule kurma, kamp çöküşü), T3 sık
  tekrarlar (vuruş, durum uygulaması, UI üzerine gelme). T3 kısa (≤250 ms), kısık ve yumuşak başlangıçlıdır.
- Her sık ses en az **4 çeşit** (vuruşlar 6); çalarken ±60 cent ve ±2 dB rastgele.
- Aynı olay 60–90 ms içinde birleşir; çok sayıda ölüm tek bir toplu "ölüm dalgası" sesine dönüşür.
- Hiçbir sık ses 4 kHz üstünde sivri olmaz; 30 kez arka arkaya dinlendiğinde rahatsız etmemelidir.
- Önemli an gelince (boss, kale) savaş sesleri 300 ms boyunca 4 dB kısılır.

### 2.6 Teknik hedefler

| Özellik | Değer |
|---|---|
| Biçim | Ogg Vorbis, 48 kHz; dünya sesleri mono (konumlu), UI ve ortam stereo |
| Tepe | ≤ −1 dBTP |
| Ses yüksekliği (kısa olay, tek çeşit) | T1 −14, T2 −18, T3 −24 LUFS (kısa süreli) |
| Ortam yatağı | −30 LUFS, kesintisiz döngü (başı ve sonu dalga biçiminde birleşir) |
| Süre | T3 ≤ 250 ms, T2 ≤ 1,2 sn, T1 ≤ 3 sn (kükreme ve zafer hariç) |
| Baş/son | 2 ms giriş, sona doğal sönüm; tıklama ve kesik yok |

---

## 3. Ses listesi

Biçim: **kimlik** — tetik / görsel → nasıl duyulmalı. `[T#]` katman, `×n` çeşit sayısı, `⟳` döngü yatağı.

### 3.1 Rün yetenekleri (70; her yeteneğe bir ses, derece farkı yok)

Her yetenek host da olsa graft da olsa aynı sesi çalar. Graft ikinci element ekliyorsa 2.1/5 kuralı geçerli.

**Ateş** — kuru odun ve alev; sıcak, nefesli, çıtırtılı.
- `ab.fire.fire_hit` — ateş mermisi çarpar → kısa alev "fuf" + iki üç kıvılcım çıtırtısı. [T3] ×6
- `ab.fire.burn` — yanma tutar → kibrit çakılıp tutuşma, kuru dal çıtırtısı; tekrarda çok kısık. [T3] ×4
- `ab.fire.fire_trail` — yerde alev izi → kuru otun alev alma hışırtısı iz boyunca ilerler; iz yaşadıkça kısık çıtırtı ⟳. [T2]
- `ab.fire.ember_splash` — köz sıçraması → avuçla köz savrulması, dağınık küçük çıtırtılar. [T2] ×4
- `ab.fire.heat_wave` — sıcak dalga halkası → geniş alev nefesi "vuuf", halkayla birlikte açılıp söner. [T2] ×3

**Buz** — gerçek buz, kar, donmuş göl; parlak, kırılgan, temiz.
- `ab.ice.ice_hit` — buz parçası çarpar → buz küpünün taşa düşmesi: tık + ince çatlak. [T3] ×6
- `ab.ice.chill` — soğutma → avuç karın yere bırakılması, yumuşak sıkışma. [T3] ×4
- `ab.ice.freeze` — dondurma → göl buzunun gerilme çatırtısı, kristal büyümesi; hedef donunca kısa "tink". [T2] ×4
- `ab.ice.ice_shards` — buz kıymıkları → kırılan buz saçağının şarapnel gibi dağılması. [T2] ×4
- `ab.ice.frost_nova` — buz halkası → buz tabakasının hızla yayılan çatırtısı + kar savrulması. [T2] ×3

**Elektrik** — doğal statik, kıvılcım, yakın gök gürültüsü; kuru ve çıtırtılı, asla synth.
- `ab.electric.electric_hit` — kıvılcım çarpar → gerçek statik deşarj çıtırtısı + kuru dal kırılması. [T3] ×6
- `ab.electric.chain` — zincir hedefler arası sekiyor → her sekmede kısa çıtırtı, sekme sırasıyla hafif tiz. [T3] ×6
- `ab.electric.conductive` — iletken işareti → kumaş üstünde statik hışırtı, çok kısa. [T3] ×4
- `ab.electric.overload` — aşırı yük patlaması → yakın gök gürültüsü çatırtısı (uzak gümleme yok), kuru. [T2] ×3
- `ab.electric.fork_arc` — çatal ark → iki kısa çıtırtı aynı anda, stereo ayrık. [T3] ×4

**Zehir** — balçık, kabarcık, asit köpüğü; ıslak, yapışkan, alçak.
- `ab.poison.poison_tick` — zehir tiki → tek kabarcık "blup", çok kısık. [T3] ×6
- `ab.poison.toxic_stack` — yığın artar → balçık kabarcığı büyür, yığınla hafif alçalır. [T3] ×4
- `ab.poison.corrosion` — aşınma → sirke-karbonat köpürmesi cızırtısı. [T3] ×4
- `ab.poison.contagion` — bulaşma → yapışkan "şlop" + spor savrulması. [T2] ×4
- `ab.poison.resistant_toxin` — dirençli zehir → kalın balçığın yavaş akışı, alçak. [T3] ×4

**Su** — kova suyu, dalga, damla; serin, yuvarlak.
- `ab.water.water_hit` — su topu çarpar → kısa sıçrama "şlap". [T3] ×6
- `ab.water.wet` — ıslanma → damla serpintisi. [T3] ×4
- `ab.water.push` — itme → dalganın vurup çekilmesi, itme mesafesince. [T2] ×4
- `ab.water.backflow` — geri akış (çekme) → suyun emilmesi, gider sesi değil kıyı çekilmesi. [T2] ×4
- `ab.water.wave` — dalga → kıyıya vuran gövdeli dalga. [T2] ×3

**Taş** — çakıl, kaya, kırılma; tok, kuru.
- `ab.stone.stone_hit` — taş çarpar → çakılın taşa tok vuruşu. [T3] ×6
- `ab.stone.armor_shred` — zırh yırtma → taşın metal levhaya sürtünmesi + pul dökülmesi. [T3] ×4
- `ab.stone.fragments` — parçalar → taşın kırılıp çakıl yağması. [T2] ×4
- `ab.stone.fracture_line` — yer çatlağı → kayanın çizgi boyunca yarılması, görselle aynı hızda ilerler. [T2] ×3
- `ab.stone.concussion` — sarsıntı → boğuk tok darbe, kısa. [T2] ×4

**Işık** — cam armonika, el çanı, sabah havası; parlak ama yumuşak.
- `ab.light.light_beam` — ışın → cam armonika uzun notası + hava, ışın yaşadıkça ⟳, kapanınca kuyruk. [T2]
- `ab.light.dazzle` — kamaştırma → el çanı parıltısı, kısa. [T3] ×4
- `ab.light.pierce` — delici atış → ince hava yarma + cam tını, delip geçtiği her hedefte daha kısık. [T3] ×4
- `ab.light.prism` — prizma → üç cam tını ayrışarak çalar (gam içinde). [T2] ×3
- `ab.light.illuminate` — aydınlatma → yumuşak çan + nefes. [T3] ×4

**Kan** — nabız, deri davul, ıslak kumaş; alçak, sıcak, gore yok.
- `ab.blood.bleed` — kanama → ıslak kısa damla "tıp", kısık. [T3] ×6
- `ab.blood.intensity` — yoğunluk → kalp atışı gibi iki tok deri davul vuruşu. [T3] ×4
- `ab.blood.open_wound` — açık yara → ıslak kumaş yırtılması. [T3] ×4
- `ab.blood.rupture` — patlama → dolu kesenin/ezilen meyvenin ıslak patlaması. [T2] ×4
- `ab.blood.arterial_link` — iki hedef arası bağ → gergin yayın pizzicato titreşimi, bağ boyunca nabız. [T2] ×3

**Meteor** — yanan kaya, uğultu, gümleme; en gövdeli element.
- `ab.meteor.meteor_strike` — gökten düşüş → bekleme işareti sırasında uzaktan yaklaşan uğultu, iniş karesinde tok gümleme + çakıl. [T1] ×3
- `ab.meteor.meteor_area` — çarpma alanı → çarpma sonrası yayılan sıcak toz ve taş çıtırtısı. [T2] ×3
- `ab.meteor.meteor_fragments` — küçük kaya yağmuru → dağınık küçük taş düşmeleri. [T2] ×4
- `ab.meteor.aftershock` — artçı → kısa yer gürlemesi. [T2] ×3
- `ab.meteor.meteor_shower` — meteor yağmuru → farklı uzaklıklarda gümlemeler; tek tek değil, tek toplu ses. [T1] ×2

**Volkan** — lav, magma, tıslama; kalın ve yavaş.
- `ab.volcano.lava_blob` — lav topu → fırlatmada kalın lav fokurtusu, inişte ıslak ağır "şlap" + tıslama. [T2] ×4
- `ab.volcano.splash` — lav sıçraması → küçük lav damlaları + taşta tıslama. [T3] ×4
- `ab.volcano.wide_eruption` — geniş püskürme → derin gürleme + fırlayan taşlar. [T1] ×2
- `ab.volcano.lava_pool` — lav havuzu → yavaş fokurdama yatağı ⟳ alan süresince, kısık. [T2]
- `ab.volcano.heating_crater` — ısınan krater → taş çatlaması + buhar tıslaması. [T2] ×3

**Golem** — kaya gövde, ağır adım; en tok element.
- `ab.golem.golem_punch` — yumruk → kayanın kayaya gövdeli darbesi. [T2] ×4
- `ab.golem.stone_skin` — taş deri → çakılın gövdeye kaplanma sürtünmesi. [T2] ×3
- `ab.golem.ground_slam` — yere vuruş → ağır tok darbe + toz. [T2] ×3
- `ab.golem.intercept` — araya girme → kaya bloğun yere oturması. [T2] ×3
- `ab.golem.quake_step` — deprem adımı → ağır adım + kısa yer titremesi. [T2] ×4

**Kovan** — böcek, kitin, petek; canlı ama yumuşak (gerçek böcek kayıtları, yüksek uğultu kesilmiş).
- `ab.hive.beetle_bite` — böcek ısırığı → kitin klik + çıtırtı. [T3] ×6
- `ab.hive.brood` — kuluçka (böcek çağırma) → yumuşak kanat vızıltısı, kısa. [T2] ×4
- `ab.hive.swarm_focus` — sürü odaklanır → vızıltı tek hedefe yoğunlaşır. [T2] ×3
- `ab.hive.swarm_relay` — sürü aktarılır → vızıltı bir hedeften ötekine kayar (stereo hareket). [T2] ×3
- `ab.hive.mother_hive` — ana kovan → derin kovan uğultusu + petek tıkırtısı. [T2] ×3

**Mana** — cam ve kuvars; berrak, uçucu (buzdan ayrı: buz kırılır, mana çınlar).
- `ab.mana.mana_siphon` — emme → ıslak parmağın cam kenarında sürtünmesi (cam armonika), yükselen. [T2] ×3
- `ab.mana.harvest` — hasat → kristal toplama tıkırtısı. [T3] ×4
- `ab.mana.mana_mark` — işaret → tek cam tını. [T3] ×4
- `ab.mana.mana_echo` — yankı → aynı tının yumuşak, gecikmeli tekrarı. [T3] ×4
- `ab.mana.crystallize` — kristalleşme → kuvars büyüme tıkırtıları + cam tını. [T2] ×3

**Rüzgar** — gerçek rüzgar, nefes, yaprak; havadar, sessiz başlangıçlı.
- `ab.wind.wind_hit` — rüzgar vuruşu → kısa nefes "fuu" + yaprak. [T3] ×6
- `ab.wind.confluence` — akım birleşmesi → iki esintinin birleşip güçlenmesi. [T2] ×3
- `ab.wind.countercurrent` — karşı akıntı → havanın geri çekilmesi. [T2] ×3
- `ab.wind.wind_tunnel` — rüzgar tüneli → ıslıklı esinti ⟳ alan süresince. [T2]
- `ab.wind.vortex` — girdap → dönen hava + yaprak hışırtısı, dönme yönünde stereo. [T2] ×3

### 3.2 Durum etkileri (uygulandığı anda; yalnız önemli olanların bitişi var)

Hepsi [T3], ×4, çok kısa ve kısık. Element durumu kendi elementinin imzasını küçük ölçekte taşır.
- `st.burn` → tutuşma çıtırtısı. `st.cold` → kar sıkışması. `st.slow` → kalın balçığa basma.
- `st.frozen` → buz kabuğu kapanması; **bitişi** `st.frozen_end`: buzun çatlayıp dökülmesi.
- `st.stun` → tok tahta vuruş + kısa kastanyet tıkırtısı (çizgi film kuş cıvıltısı yok).
- `st.charge` → statik birikme hışırtısı. `st.static` → kumaş statiği. `st.conductive` → ince kıvılcım.
- `st.poison` → tek kabarcık. `st.wet` → damla. `st.bleed` → ıslak damla.
- `st.prime` → kibrit kutusu sarsılması (patlamaya hazır). `st.shred` → zırh pulu dökülmesi.
- `st.blind` → kum serpilmesi. `st.lit` → kısa çan. `st.mana_mark` → cam tını.
- `st.ramp` → artan tahta blok vuruşu (her yığında bir ses yukarı). `st.trailing` → hafif hava izi.
- `st.support_buff` → yumuşak marimba notası (yukarı). `st.haste` → hızlı yaprak hışırtısı. `st.guard` → ahşap kalkan tıkı.
- `st.focus` → kaval kısa nefesi. `st.harvest` → kristal tık. `st.imprint` → mühür bastırma (balmumu).
- `st.held` → halat gerilmesi. `st.death_watch` → tek alçak deri davul. `st.heal_suppression` → boğuk bez sarma.

### 3.3 Düşmanlar

Konuşma ve insan sesi yok. Her düşman **malzemesiyle** duyulur (kumaş, tahta kalkan, metal, kemik, çamur). Ses,
animasyon klibine bağlanır. Her tür için: `spawn` (kamptan çıkış, kısık), `hit` (vurulma: malzemeye gelen darbe),
`death` (yere düşüş + toz), varsa `ability`. Ölüm görsele göre değişir (2.2): donmuşsa buz kırılması, yanıyorsa kül
savrulması, zehir/kanamada yumuşak çöküş; bu üç çeşit **ortak** sestir, türe göre ağırlığı değişir.

| Tür (model) | Malzeme ve karakter | Özel ses |
|---|---|---|
| normal (Bob) | kumaş + tahta kalkan, orta | — |
| fast (Pip) | hafif, hızlı adım tıpırtısı | — |
| brute (Gorm) | deri + zincir, ağır | ölümde gövdeli gümleme |
| shielded (Hilda) | metal kenarlı ahşap kalkan | `enemy.shield_hit` tahta kalkana tok vuruş; `enemy.shield_break` tahta kırılması + metal halka düşmesi |
| support (Agnes) | yünlü kumaş, bitki | `enemy.support_heal` yaprak hışırtısı + küçük tahta çan |
| mage (Tobias) | kitap, cübbe | `enemy.mage_haste` sayfa çevirme + kuru esinti |
| splitter (Mudlark) | çamur | `enemy.split` çamurun ikiye ayrılması "şlurp" |
| mudling / mudlet | küçük çamur | ölümde çamur sıçraması |
| necromancer (Mortimer) | kemik, toprak | `enemy.raise` toprak eşelenmesi + kemik tıkırtısı |
| rattle | kemik çıngırak | yürürken değil, vurulunca kemik tıkırtısı |
| portal (Wanda) | taş halka | `enemy.portal` rüzgar emişi + taş halka dönmesi |
| clockwright (Otto) | saat mekanizması | `enemy.clock` yay kurma + tik-tak; kuleyi durdurursa `tower.stopped` |
| piper (Fergus) | kaval | `enemy.pipe` kavalda kısa akustik ezgi (gamda) |
| armadillo (Rollo) | kabuk | `enemy.curl` kabuk kapanma tok sesi; yuvarlanırken taş sürtünmesi |
| oiler (Ollie) | yağ fıçısı | `enemy.oil` kalın sıvı dökülmesi "gluk" |

Toplu ölüm: `enemy.death_batch` — 4+ ölüm 150 ms içinde → tek toplu ses (toz bulutu, dağınık düşüşler). [T2]

**Bosslar** — `boss.<ad>.arrive` (giriş, kükreme klibiyle), `boss.<ad>.phase` (faz geçişi), `boss.<ad>.death`.
Kükreme hayvan kayıtlarından (ayı, yaban domuzu, deve, geyik böğürmesi) işlenir; insan çığlığı yok. [T1]
- **Fenwick** (yaşlı, ağır vurur): kalın baston yere vuruşu, öksürüklü homurtu yerine eski tahta gıcırtısı.
- **Morwen** (leydi): kumaş hışırtısı + cam çınlaması; kükreme yerine buz gibi uzun nefes.
- **Grimbald** (eskortlu): zırh şıngırtısı + akustik boru (borazan) çağrısı.
- **Gruk** (savaş beyi): savaş davulu + ağır hayvan kükremesi.
- **Baron**: ağır zırh + kalın deri davul.
- `boss.death` ortak katman: VFX'teki dört köşe kapanıp taç yükseldiği anda yükselen cam/çan figürü (gamda),
  beyaz parçalar dağılırken taş yağmuru. [T1]

### 3.4 Kuleler

- `tower.build` — VFX: taban köşeleri, altın yukarı tarama, bloklar köşelerden kayıp yerine oturur → blok sayısı
  kadar sırayla taş blok oturma tıkırtısı (giderek tok), altın tarama boyunca yumuşak pirinç sürtünmesi, son blokta
  tok oturma. Görselin süresince (yaklaşık 1,5 sn). [T2] ×3
- `tower.sell` — tarama tersine döner → blokların sökülmesi tersten + sikke kesesi. [T2] ×3
- `tower.rune_socket` — rün yuvaya takılır → taşın taşa oturma tıkı + rünün elementinden kısa tını. [T2] ×4
- `tower.rune_unsocket` — rün sökülür → taşın çekilip çıkması, tını aşağı iner. [T2] ×4
- `tower.merge` — iki kule/rün birleşir → iki taşın kenetlenmesi + yukarı giden tını. [T2] ×3
- `tower.grade_up` — derece artışı → derece kadar ardışık el çanı (I–V; tek ses, nota sayısı değişir). [T2]
- `tower.select` — kule seçilir → tahta tok tık. [T3] ×4
- `tower.support_link` — destek kulesi bağlanır → gerilen yayın kısa pizzicato'su. [T3] ×4
- `tower.stopped` / `tower.slowed` — düşman kuleyi durdurur/yavaşlatır → saat mekanizmasının takılması / ağırlaşan
  dişli. [T2] ×3

### 3.5 Dalga, kale, sonuç

- `wave.countdown_tick` — geri sayım → tahta blok tıkı, son 3 sn daha tok. [T3]
- `wave.start` — dalga başlar (görünen girişte VFX) → akustik boru (borazan/boynuz) kısa çağrısı + deri davul. [T1]
- `wave.cleared` — dalga temizlendi → yukarı giden marimba figürü + yumuşak def. [T2]
- `castle.hit` — düşman kaleye ulaşır → kale kapısına tok tahta darbe + taş tozu. [T2] ×4
- `castle.fell` — kale düştü → büyük tahta kapının çöküşü, taş yığılması. [T1]
- `run.victory` — zafer → çanlar + davul + boru, gamda yükselen kısa figür (3 sn). [T1]
- `run.defeat` — yenilgi → tek alçak çan, sönen davul. [T1]
- `boss.arrive_banner` — boss uyarı bandı → alçak deri davul gürlemesi. [T1]

### 3.6 Dünya

- `world.camp_collapse` — kamp çöker → çadır direklerinin kırılması, kumaş çökmesi. [T2]
- `world.camp_cleared` — kamp temizlendi → zafer davulu kısa + yukarı marimba. [T2]
- `world.fog_reveal` — sis açılır → yumuşak rüzgar savrulması. [T3]
- `world.map_transition` — yeni haritaya geçiş → rüzgar + uzak boru. [T2]
- `world.loot_drop` — ganimet düşer → taş sıçraması (VFX v4: ayrı taş sıçraması) + küçük sikke. [T2] ×4
- `world.loot_pickup` — ganimet alınır → keseye dolan sikkeler / kristaller. [T2] ×4
- Yapılar (etkileşim açılınca, malzemelerine göre) [T2]:
  `world.structure_runestone` taş sürtünmesi + derin tını; `world.structure_altar` mum alevi + taş;
  `world.structure_cave` mağara yankısı + damla; `world.structure_caravan` tekerlek gıcırtısı + at koşumu zili;
  `world.structure_tribe` tahta tokmak + ateş; `world.structure_seraph` kanat hışırtısı (kumaş) + el çanı.
- Sandıklar (açılma; boyut ağırlığı belirler, s/m/l aynı sesin üç ağırlığı) [T2]:
  `chest.rune` taş kapak + cam tını; `chest.tower` tahta kapak + taş blok; `chest.artifact` pirinç menteşe +
  çan; `chest.mystery` kilit + kısa merak figürü (kaval). Kapanış: `chest.close`.
- Tüccarlar (`merchant.hello.<tür>`, panel açılınca, 1 sn) [T2]: demirci örs; kale tüccarı tahta tezgah + sikke;
  kumarbaz zar sallaması; sarraf terazi + sikke; rahip tütsü kabı zinciri + çan; eser tüccarı pirinç kutu; rün
  tüccarı taş tokenlar; kule mimarı cetvel/tebeşir ve taş.
- `castle.letter_arrive` — kale mektubu gelir: sıradan → kâğıt + mühür; riskli → balmumu mühür kırılması + alçak
  davul. [T2]
- `castle.letter_open` — mektup açılır → kâğıt açılması. [T3]

### 3.7 Ekonomi

- `eco.buy` — satın alma → keseden sikke + tezgaha konma. [T2] ×4
- `eco.sell` — satış → sikkelerin keseye dolması. [T2] ×4
- `eco.mana_gain` — mana kazancı → küçük cam tını, miktara göre kısa figür. [T3] ×4
- `eco.stone_gain` — mana taşı kazancı → taş tokenın kaseye düşmesi. [T3] ×4
- `eco.cannot_afford` — para yetmez → boş kesenin yumuşak sallanması (alçak). [T3]
- `eco.restock` — stok yenilenir → tahta tezgahın düzenlenmesi. [T2]

### 3.8 Zanaat

- `craft.ritual` — zanaat animasyonunun **tamamı** boyunca: taş masanın uyanması (sürtünme) → rünlerin dönüşüyle
  cam armonika katmanları → birleşme anında tok taş kenetlenmesi → sonuç derecesiyle el çanları. Animasyon
  karelerine bağlı tek zaman çizgisi. [T1]
- `craft.combine` — iki rün birleşir → iki taşın kenetlenmesi. [T2]
- `craft.graft_socket` — graft takılır → küçük taşın yuvaya oturması + elementin kısa imzası. [T2] ×4
- `craft.result.<nadirlik>` — sonuç nadirliği (sıradan → efsanevi) → aynı figürün artan zenginliği (1 → 4 çan). [T2]

### 3.9 Arayüz

Hepsi kuru, yakın, tahta-taş-kumaş. [T3] (aksi yazmadıkça)
- `ui.hover` — neredeyse duyulmaz kumaş fırçası; 30 kez arka arkaya rahatsız etmez. ×4
- `ui.click` — tahta düğme tıkı. ×4 · `ui.confirm` — iki notalı yukarı marimba. · `ui.cancel` — iki notalı aşağı.
- `ui.open` / `ui.close` — panel: kalın kâğıt/deri açılma ve kapanma. · `ui.tab` — sayfa çevirme.
- `ui.error` — tok tahta "tunk", alçak. · `ui.tooltip` — çok kısa kâğıt hışırtısı.
- `ui.notice_gain` — yukarı el çanı. · `ui.notice_warning` — alçak deri davul tek vuruş.
- `ui.drag_pick` / `ui.drag_drop` — taş tokenı kaldırma / bırakma.
- `ui.slider_tick` — ayar kaydırıcısı: çok küçük tahta tık. · `ui.toggle` — tahta anahtar.
- `ui.speed_change` — oyun hızı (1×/2×/3×): kum saati çevirme. · `ui.pause` / `ui.resume` — davulun susturulması / tek vuruş.
- `ui.modifier_pick` — zorluk/risk seçimi: riskli seçim alçak davul + gergin yay. [T2]
- `ui.artifact_pick` — eser seçimi ("Bir kamp düştü"): pirinç kutu kapanması + çan. [T2]
- `ui.coach_step` — öğretici adımı: kısa kaval notası.
- `meta.faith_unlock` — inanç ağacı düğümü açılır: taş düğümün yerine oturması + çan. [T2]
- `meta.faith_rank` — düğüm rütbesi artar: rütbe kadar çan.
- `meta.end_run` — koşuyu bitir: alçak çan + kapı kapanması. [T2]
- `meta.level_up` — seviye atlama: yükselen çan figürü + def. [T1]
- `ui.loading_loop` — yükleme ekranı videosu altında hafif ortam (rüzgar + uzak kamp ateşi) ⟳.

### 3.10 Ortam yatakları (⟳, konumlu olanlar haritada kaynağına bağlı)

| Kimlik | Ne | Not |
|---|---|---|
| `amb.meadow` | çayır: çok hafif rüzgar, uzak kuş, ot hışırtısı | kuşlar seyrek, yorucu değil |
| `amb.forest` | orman kenarı: yaprak, ağaçkakan uzaktan | ağaç yoğunluğuna göre ses düzeyi |
| `amb.glacier` | buzul: soğuk rüzgar, kar savrulması, uzak buz çatırtısı | |
| `amb.canyon` | kanyon/çöl: kuru sıcak rüzgar, kum savrulması, ağustos böceği yok | |
| `amb.volcanic` | volkanik: uzak gürleme, tıslayan çatlaklar | çok alçak düzey |
| `amb.mountain` | dağ: yüksek rüzgar, taş düşmesi seyrek | |
| `amb.river` | nehir: akan su (konumlu) | nehir karolarından |
| `amb.lava_flow` | lav yolu: yavaş fokurdama (konumlu) | |
| `amb.ice_flow` | buz yolu: çok hafif buz gerilmesi (konumlu) | |
| `amb.campfire` | kamp ateşi (düşman kampı, kabile) | konumlu |
| `amb.castle_town` | kale çevresi: uzak çekiç, tahta kapı, kalabalık uğultusu (kelimesiz) | |

Müzik bu listenin dışındadır (ayrı iş).

---

## 4. Teslim ve onay

- Her kimlik için: kaynak listesi (dosya, lisans, URL), işleme adımları, çeşitler (`<kimlik>_01.ogg` …), ölçümler
  (LUFS, dBTP, süre).
- Dinleme sayfası: kategori kategori bütün sesler, her birinin yanında eşlendiği VFX/animasyon karesinin görüntüsü
  ve bu belgedeki tarifi. Kullanıcı buradan onaylar; yalnız onaylanan ses oyuna girer.
- Oyunda yalnız `scripts/audio/audio_director.gd` ve `data/audio/audio_events_v1.json` biçimi kullanılır; yeni
  olaylar bu kayda eklenir, bağlanacakları kod yeri (`hook`) yazılır.
