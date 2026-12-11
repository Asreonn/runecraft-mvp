<!-- oyuncu_gozu · openrouter/particle-ai/particle-1:free -->
# R1 — Oyuncu araştırmacısı pozisyonu (bağımsız)

**Tek cümlelik duruş:** Harita "küçük" olmalı ama **kare değil şerit** olmalı; birleşme kaleye yakın değil, yolun ~%40'ında olmalı; pahalı kule sorunu kule sayısıyla değil **inşa yuvası kıtlığı + sıralı kesit** ile çözülmeli. Bu oyunda konum stratejisinin doğal kaynağı zaten var: menzil 4 karo, hız 1 karo/sn, ıslaklık 3–4 sn (`data/rune_mechanics_v1.json` → `reference.tower_range_tiles`, `reference.wave.speed_tiles_s`, `runes.water.grades.*.wet_dur`). Yani **bir kule bir düşmanı düz yolda 8 sn görür; ıslatıcı ile patlatıcı arası 4 karodan fazla açılırsa zincir kopar.** Harita bu iki sayının etrafında çizilmeli.

---

## H1. HARİTA BİRİMİ VE GEOMETRİ

**Oyuncu kanıtı:** "Tek noktaya tüm ekonomiyi yığmak tek şeritli modda geçerli bir strateji" şikâyeti Rogue Tower'ın en çok oy alan olumsuz yorumlarından biri ([Steam](https://steamcommunity.com/app/1843760/reviews/?browsefilter=toprated)). Bu tam olarak sizin "tek canavar kule + 2 destek" döngüsü. "Tek kule ile tüm oyunu bitirebiliyorsun" da bağımsız bir TD'de aynı şikâyet ([Steam](https://steamcommunity.com/app/3653600/reviews/?browsefilter=toprated)). Yani kule sayısı az + tek yol = yığma; **kule sayısı az + yuva kıtlığı = konum kararı.**

**Bu oyunda ölçüm:** Bugün 64×64 karo, 4 yol, 246.738 geçerli hücrenin hiçbiri iki ana yolu görmüyor. Harita büyük olduğu için *hücre bol, karar yok*: her kule kendi yolunda tek başına kalıyor. Sorun "4 yol" değil, **kollar arası mesafenin menzilden büyük olması**. Tersini yapın: kolları birbirine yak **9 karo mesafeye indirin ki bir platform iki kolu görebilsin/bölüşsün; ama bu kez de yuva sayısını sınırlayın.

### Türetilmiş üç geometri kuralı (sayılardan çıkıyor)

| Kural | Neden | Sonuç |
|---|---|---|
| Paralel iki kol arası **≥ 9 karo** | Menzil 4 ⇒ 8 karo çap; 9'dan yakın olursa tek hücre iki kolu birden görür | Aynı kule iki cepheyi birden vuramaz; "tek süper kule" fiziksel olarak imkânsız |
| Zincir penceresi **≤ 4 karo** (yol boyu) | `wet_dur` 3.0–4.0 sn, hız 1 karo/sn | Islatıcı → patlatıcı platform arası 5–7 karo; sıra kararı gerçek bir karar |
| **İnşa platformu 5–8** (serbest zemin yok) | Menzil 4 + yoğun haritada serbest yerleşim her zaman tek blob'a yakınsar | "Neyi feda ediyorum" sorusu doğar; tava süretici değil, **yuva** kıt |

Platform sayısı önerisi: **normal harita 8, boss haritasında 5** platform; her platforma **tam 1 kule**. `world_gen.generate` zaten `buildable` maskesi döndürüyor (`scripts/world/world_gen.gd:408-412`); platform = yeni sistem değil, maskenin daraltılması.

### Şablon A — "Çatal" (44×18 karo, 2 kamal aynı 4 dalga, biyom 1–2)

`1 karakter = 1 karo` · `.` yol · `o` platform · `B` burç (dönemeç, yak. 2× bekleme) · `M` birleşme · `C` kamal · `K` kale · boşluk = inşa dışı

```
  +--------------------------------------------+
 1|    C                          C            |
 4|    ..............             .            |
 5|                 .        o    .            |
 6|             o   .             .            |
 8|          .......M..............            |
11|       o  .           ...........           |
12|          .   B    o  .         .           |
13|          .           .    o    .   o       |
14|          .............         . o         |
16|                                .........K  |
  +--------------------------------------------+
```
- **Yol 94 karo ≈ 94 sn yürüyüş**; kamplardan biri 17. karoda, diye 35. karoda birleşiyor (≈ %40). Kaleden uzak, doğum noktasına yakın değil.
- **2 kamal, 2 kol.** Üçüncü kol yok; üçüncü kol yalnızca **Mühür değiştiricisi** ("Üçüncü Kol") olisex.
- **8 platform, ölçülen kapsam = %64.** Yolun %36'sı **hiçbir kule görmez**. Bu bilinçli: 3–4 kuleyle oynayan oyuncu "bu haritada hangi iki pencereyi ölü bölge yapmayım" diye düşünür.
- **B noktası (14,12) tek burç**: dönemeçte olduğu için düşman menzilde ~16 sn kalır (düz platformda 8 sn). Harita başına **en fazla 1 burç**; burç tur: "her şeyi oraya yığ"ın tek adayı, ve tek yuva olduğu için tavanlı.
- **M noktasının çevresine platform koymadım.** Birleşme "yığma"yı kendiliğinden doğurmaz; yığmayı doğran şey **birleşme çevresine 3–4 yuva koymak**. Koridorda iki yuva (27,13 ve 34,14) var; ikisi de koridorun tamamını görmüyor.

**Pahalı kule nasıl konum stratejisine dönüşür?** Üç karar kalıyor, hepsi görünür maliyetli:
1. **Erken mi öldüreyim, geç mi?** Çatal platformu (13,6) iki kolu birden görür ama oyu artık koridoru görmez.
2. **Zinciri nereye kurayım?** Islatıcı (13,6) + ateş (19,12) arası 7 karo → ıslaklık 4 sn'de biter, zincir **tam sınırda**; bir karo kayarsa verim düşer. Bu, "iyi konum"un ölçülebilir karşılığı.
3. **Neyi feda ediyorum?** 8 yuvadan 4'ü boş kalır; şampiyon iki pencereden geçer, ikincisinde patlamazsa kale hasar alır.

### Şablon B — "Tek U" (36×17, boss haritası, 1 kamal, 5 platform)

```
  +------------------------------------+
 2|   C                                |
 4|   ...............................  |
 6|         o             o         .  |
 8|                                 . B|
11|         o             o         .  |
13|  K...............................  |
  +------------------------------------+
```
- **Yol 73 karo, 73 sn**; boss bu koridorda neredeyse bir buçuk dakika kalır → "burst" kuleleri işe yarar.
- **Kapsam %48.** Beş yuva, beş kule; boss haritasında "her yeri kapatalım" mümkün değil. Kollar 9 karo aralı (y=4 / y=13), yani **tek kule iki kolu birden vuramaz**; iki yuva üstte, iki yuva altta = iki ayrı yatırım kararı.
- Bu şablon aynı zamanda biyom 3'te "son kale" olarak kullanılabilir; U'nun içi görsel olarak da okunur (kalenin etrafında dönen yol).

**Neden kare değil şerit?** 44×18 = 792 karo (bugünkü 4096'nın %19'u). Küçük harita "küçük kare" olsaydı menzil 4 ile her yuva her yolu görürdü; şerit formu **yerleşimi zorunlu kılıyor**.

---

## H2. KAMP VE DALGA

**Eşzamanlık: evet ama kademeli.** Aynı anda saldırı, tek kule stratejisinin gerçek panzehiri: bir kule iki kolu görse bile iki kolun **hacmini** vuramaz. Ama 1. dalgadan itibaren tam eşzamanlılık, Model A'da oyuncunun cevap veremediği bir kayıp üretir. Yorumlarda "her şeyi bir anda kaybediyorsun, nedenini bilmiyorsun" şikâyeti tam bu ([Nordhold, Steam](https://steamcommunity.com/app/3028310/negativereviews/?browsefilter=toprated)).

- **4 dalga/harita**, dizilim: `1. dalga: A kampı` → `2. dalga: B kampı` → `3. dalga: A+B eşzamanlı` → `4. dalga: A+B + şampiyon`.
- Mevcut `parallel_cap` yapısı bunu zaten destekliyor (`data/camps_v2.json` → `director.parallel_cap`); harita başına 1→2 yeter.
- **Bitiş koşulu: kamplar tükenir.** Her kampın sabit bir dalga bütçesi var (A: 4, B: 3). HUD'da "kalan tehdit" listesi görünür. "N. dalgaya kadar dayan" gibi soyut bir koşul yerine "şu iki kamp biterse harita biter" oyuncunun anlayacağı bir söz.
- **Şampiyon yalnızca son dalgada.** Haritaya girerken ismi ve sınıfı görünür ("bu haritanın şampiyonu: Zırhlı"). Dalga ortasında sürpriz şampiyon yok. **Kaçış hasarı 4/6/8/10 → 2/3/4** (boss haritasında 3/4/5): kale 20 can, koşu 6 harita; tek kaçak canın %50'sini götürememeli. Bugünkü uçurumun kaynağı bu (`docs/research/balance_playtest_2026-12-06.md`).
- **Hesap düzeyi tanıtım:** her haritanın **2. dalgası "tanıtım dalgası"**. Yeni tür ilk kez çıktığında yalnız 1 tane, tek başına, rampada değil. Aynı haritanın **3–4. dalgaları o türün cevabını sınar** (3–5 tane). Tanıtım hesap düzeyinde işaretlenir (`kind_first_wave` alanı zaten var) → ikinci koşuda 2. dalga normal kompozisyona döner. **Harita başına en fazla 1 yeni tür**; 17 türü bir koşuda açmayın.
- **Çift dalga:** küçük haritada en anlamlı risk butonu bu. "Sonraki iki dalgayı birlikte gönder: Faith +%25" → hem 4 dalgalık haritayı 3 dalgaya indirir hem de Model A'nın eksik "bahis"ini verir. Mühür'süz, bedava risk; oyuncu "hazır mıyım" kararını **sonucu görmeden** verir.

---

## H3. KOŞU İSKELETİ

**Oyuncu kanıtı:** StS tarzı dallı harita, oyuncunun risk bütçesini önceden planlamasını sağlıyor; 20.000 koşuluk bir analizde kazanan koşuların yol entropisi daha yüksek, yani **risk alan oyuncu kazanıyor** ([FDG '25](https://dl.acm.org/doi/full/10.1145/3723498.3723846)). StS haritası tam da "zorunlu dinlenme → boss" gibi kurallarla adil tutuluyor ([wiki](https://slaythespire.wiki.gg/wiki/Map_Generation)). Bizde de aynı işi **Mühür** yapacak.

**Öneri: 6 savaş, 3 biyom × 2 harita.** Tam StS düğüm grafiği değil (oyun 6 savaştan oluşuyor; 15 düğümlük grafik boş kalır), ama dallanma korunur:

```
BİYOM 1                    KARARGÂH            BİYOM 2   ...
 Çatal (A)  ─┐
             ├─ seç ─────  tüccar + 1 yapı  ─┬─ boss (B)
 S-şerit (A')┘            Mühür uygula        └─ Mühürlü savaş (A)
```

- **Dallanma = harita varyantı seçimi** (aynı şablonun farklı kamp/düşman teması + farklı ödül). Her savaşta 2 seçenek → gerçek fırsat maliyeti, sıfır yeni UI.
- **Mühür tam burada:** savaş düğümüne girmeden önce takılır. Kademe biyoma sabit (B1: 1–2, B2: 3–4, B3: 5–6), değiştiriciler Mühür eşyasından gelir, ödül çarpanı Faith + taş + rün derecesi. PoE 2'de de mantık aynı: kademe düşman seviyesini, değiştiriciler hem zorluğu hem ödülü belirliyor ([PoE2 wiki](https://www.poe2wiki.net/wiki/Waystone)). Bizde ekstra bonus: **değiştirici sayısı arttıkça "geri dönüş yok"** (PoE'de portal sayısı azalır; bizde kale canı zaten tek).
- **Süre:** harita 5–7 dk (4 dalga × ~50 sn + 60–90 sn hazırlık + 30 sn geçiş), koşu **40–50 dk**, biyom 1 **12–14 dk**. Bugünkü 3×15 dalga ~45 dalga; bu yapı 24 dalga.
- **İlk 2 saat savunması:** Steam iadesi 2 saatte kapanıyor ([Valve](https://store.steampowered.com/steam_refunds/)). 40 dakikalık koşuyla oyuncu ilk 2 saatte **3 tam koşu** yaşar; biyom 1 kaybı 12. dakikada gelir, 50. dakikada değil. Bugünkü yapıda biyom 1 tek başına 25–30 dk sürdüğü için oyuncu iade penceresi kapanmadan **tek bir tam döngü** görüyor. İlk 2 saatte garanti edilmesi gerekenler: (1) 10. dakikada aşılı bir rün, (2) 12–15. dakikada ilk harita zaferi, (3) 35. dakikada biyom 2 boss kaybı, (4) ilk 5 dakikada Mühür ekranı.

---

## H4. YATIRIM TAŞINMASI

Kullanıcı aşılı rün taşımayı istemedi; bu doğru karar, çünkü taşınan **güç** her haritayı aynı cevaba indirger. Ama taşınmayan **emek** de 6 kez aynı alışverişi yaptırır — "her koşunun ilk zamanları aynı" şikâyetinin harita içi versiyonu. Nordhold yorumcusu bunu birebir anlatıyor: "ilk dalgalar hep aynı, aynı buff'ı alana kadar reroll ediyorsun... sonra midgame'de değişiyor ama o tekrar kısmına katlanmak lazım" ([Steam](https://steamcommunity.com/app/3028310/negativereviews/?browsefilter=toprated)).

| | Ne taşınır | Artı | Eksi | Oyuncu hissi |
|---|---|---|---|---|
| **(a)** Her şey taşınır, kuleler yeniden yerleştirilir | kule + aşı | güç sürekliliği | 6 harita aynı cevabı tekrar sürer; kullanıcı istemedi | "Aynı kuleyi taşıyorum" |
| **(b) ✅** Kuleler sökülür, **%100 iade**, her harita **1 bedava gövde**, reçete "kart" olarak listede | mana/taş/eser + rün **temel** hali | konum her harita yeni; güç birikmez; yeniden kurma 60–90 sn | yeniden kurma yine de var | "Aynı tarifi biliyorum, yeni yere kuruyorum" |
| **(c)** Hiçbir şey taşınmaz (bugün) | mana/taş/eser | basit | 6 kez sıfırdan alışveriş; erken oyun tekrarı | "Yine aynı dükkân" |
| **(d)** Tek harita genişler | — | tek harita, süreklilik | 24 dalga tek harita = bugünkü 15 dalga sorununun büyüğü; Mühür kademesi anlamsızlaşır | "Bitmeyen harita" |

**(b)'nin ayrıntısı — "az ama verimli" psikolojisiyle uyumlu olan kısım:**
- Kule sökümünde **%100 iade** (bugünkü satış %50 iadesi `GAMEPLAY_V2_DESIGN.md` D22). Ceza değil, taşınma.
- Her harita başında **1 bedava gövde + 1 G1 rün seçimi**. Oyuncu asla "sıfır"dan başlamaz; 60–90 sn'lik boş kurulum ritüeli kalkar.
- **Reçete kartı:** geçen haritada kurduğun aşı tarifi dükkânda "plan" olarak görünür, liste fiyatıyla tek tıkla yeniden alınır (indirim yok). Bu **güç taşımak değil, hatırlamak**.
- `tower_price` sayaçları harita başında **taban fiyata döner** (7 taş, ×1.18). Aksi hâlde 6 harita boyunca fiyat şişer ve 5. haritada 3 kule kuramazsınız. Mana birikimi kule sayısına değil **aşı derinliğine** gider — oyunun kimliği zaten bu.
- Taşınan mana için üst sınır koymayın; sınırı **platform sayısı** koyuyor.

---

## H5. SİS, KEŞİF, YAPILAR, TÜCCARLAR

**Oyuncu kanıtı:** "Ne seçtiğimi ve ne çıkabileceğini anlamıyorum" (kullanıcı) + "düzinelerce ayar var ama etkisini anlamıyorsun, sonra bir dalgada her şeyi kaybediyorsun" ([Nordhold](https://steamcommunity.com/app/3028310/negativereviews/?browsefilter=toprated)). Model A'da gizli bilgi, oyuncunun **cevaplayamayacağı** bir kayıp üretir: savaş ekranında sis varsa kamplar görünmez, oyuncu hazırlıkta yanlış cepheye yatırım yapar ve izler.

- **Sis savaş haritasından çıkar.** Görsel atmosfer olarak kalabilir (uzak zemin), ama **kampları, yolu veya menzili gizlemesin**. Küçük haritada saklanacak yer de yok.
- **Tüm yapılar (rün taşı, sunak, mağara, kervan, kabile, gözcü kulesi, demirhane, yankı taşı) harita arası "Karargâh" ekranına taşınır.** Orada **2–3 seçenek, her birinin altında net sonuç** ("+1 G2 rün / 40 mana", "ücretsiz aşı: Ateş→Buz"). Bu tek değişiklik "ne seçtiğimi anlamıyorum" şikâyetini doğrudan kapatır — çünkü seçenek sayısı 8'den 3'e iner ve sonuç **seçimden önce** yazılı olur.
- **Tüccar:** tek "Kervan" düğümü, stok **tamamen görünür** (bugünkü "gezgin tüccar" rastgeleliği kalkar). Kale dükkânı rün için kalır.
- **Keşif ödülü** = Karargâh'taki yapı seçimi; ekstra "sis açma" katmanı yok. Bu, karmaşıklık bütçesini de korur (sistem sayısı zaten fazla: 14 gövde + 14 destek + 14 aile + 68 eser).

---

## H6. RİSK VE ÖLÇÜM

**Gri kutu protokolü (tek harita dikey dilim):**
1. `tools/sandbox.sh` + `tools/opening_wave_probe.gd` ile **şablon A**, 2 kamp, 4 dalga, 8 platform; 100 tohum.
2. **İki varyant aynı tohumda:** (V1) platformlu, (V2) bugünkü serbest inşa (buildable maskesi açık). Aradaki farkı ölçün; başka hiçbir değişken oynatmayın.
3. 8 ilk-kez oyuncu, 25 dk, sesli düşünme + 5 soru: "neden buraya kurdun", "ikinci kuleyi neden oraya", "bu haritada neyi koruyamıyorsun", "sıradaki haritada neyi farklı yapacaksın", "Mühür'ü neden aldın/al madın".

| Metrik | Bugün | Hedef | Neden |
|---|---|---|---|
| **Boşta kule oranı** (hasar vermeyen kule-dalga / toplam) | yüksek (1–3 kule hasar veriyor) | **< %20** | "Süs kulesi" hissini ölçer |
| **En çok vuran kulenin payı** | bir logda **%82** (2 kule) | **< %45** | Tek süper kule döngüsünün sayısı |
| **İlk 3 kulenin payı** | — | **%70–85** | Kalan kuleler gerçekten katkı veriyor mu |
| **Ölüm noktası** (yolun % kaçında ölüyor) | **%14–45** | medyan **%45–70**, kaleye yakın ölüm **> %15** | Kuleler doğuma yığılmış mı |
| **"İkinci kuleyi kaldır" testi** | — | herhangi bir ilk-3 kuleden biri çıkınca kazanma **≥ 25 puan** düşmeli | Dekoratif kule yok |
| **"Tek kule" testi** | geçiyor (sorun bu) | tek kule + 2 destek **3. dalgada kaybetmeli** | Eşzamanlılık + kol ayrımı çalışıyor mu |
| Hazırlık süresi / dalga | — | medyan **≤ 90 sn** | Sınırsız hazırlık sıkıcılığa dönüşmesin |
| Harita başında yeniden kurma | — | **≤ 90 sn** | (b) taşıma modelinin maliyeti |
| Mühür alma oranı | — | **%50–70** | Risk katmanı anlaşıldı mı |
| "Neden buraya kurdun" cevabı | — | 8/8 oyuncu **konum + rol** diyebilmeli | Anlaşılırlık |

**Kesinlikle YAPMAYIN:**
1. **Sis + yapı + tüccar + Mühür'ü aynı savaş ekranına koymak.** Dördü birden = bugünkü "anlamıyorum" şikâyetinin büyütülmüş hâli; küçük harita bunu taşımaz.
2. **Geniş simetrik haritaya veya "her şeyi ortada birleştiren" tek dev U-dönemecine dönmek.** Tek hücrenin iki kolu gördüğü yer = yığma; 9 karo kuralını bozan her şablon aynı soruna geri döner.
3. **Bedava kule serpmek.** Başka TD'lerde çalışıyor çünkü kule = birim; burada kule = **rün taşıyıcı + aşı gövdesi**. Bedava kule, rünsüz çöp kule üretir ve "tek güçlü kule + 8 süs" tablosunu büyütür.

---

## H7. SONUÇ — önerdiğim tek yapı

**Koşu 3 biyom × 2 harita = 6 savaş (40–50 dk).** Her harita 44×18'lik bir **şerit**: 1–2 kamptan gelen 2 kol, yolun ~%40'ında birleşir, kaleye tek koridor kalır; haritada **8 sabit inşa platformu** (boss'ta 5), her platforma 1 kule, en fazla 1 "burç". Harita 4 dalga: `A → B → A+B → A+B+şampiyon`; kamp bütçeleri tükenince harita biter; her haritanın 2. dalgası hesap düzeyi tanıtım dalgasıdır. Haritalar arası **Karargâh**'ta tüccar + 2–3 yapı seçeneği (sonuçları yazılı) + **Mühür** takma; kuleler **%100 iadeyle sökülür**, her harita 1 bedava gövde verir, reçete kart olarak hatırlanır. Konum stratejisi kule sayısından değil **yuva kıtlığı + 4 karoluk zincir penceresi + %60 kapsam tavanından** doğar.

```
KOŞU  (≈45 dk)
┌─ BİYOM 1 ──────────────┐┌─ BİYOM 2 ──────────────┐┌─ BİYOM 3 ──────────────┐
│ Çatal ──┐              ││ ...                    ││ ...                    │
│ S-şerit ┘→ KARARGÂH →  ││ → KARARGÂH → boss(B) → ││ → KARARGÂH → boss(B) → ⚑│
│           boss(B)      ││                        ││                        │
└────────────────────────┘└────────────────────────┘└────────────────────────┘
  4 dalga/harita · 2 kamp · 8 platform · 1 burç · şampiyon son dalgada

HARİTA (Şablon A, 44×18 karo — 1 karo = 2 birim)
  C──────────┐                    ┌── C
             └──── M ────┐        │            M = birleşme (~%40)
  [o]  [o]        [B]    └──[o]───┘            B = burç (2× bekleme)
                    [o]      [o]               o = platform (1 kule)
                              └──── K          menzil 4 · hız 1 karo/sn
```

**Riskler (açıkça):** platform modeli serbest inşa seven oyuncuya kısıtlayıcı gelebilir → ilk prototipte **6 platform + 2 serbest yuva** karışımıyla test edin; ve 8 platformun 8'inin de dolu olduğu bir denge (mana bolluğu) "her yeri kapat" hissine döner — kapsam tavanını (%65) testte ölçün.

**Kaynaklar:** [Steam iade politikası (2 saat)](https://store.steampowered.com/steam_refunds/) · [StS harita üretimi](https://slaythespire.wiki.gg/wiki/Map_Generation) · [StS yol entropisi / risk analizi, FDG '25](https://dl.acm.org/doi/full/10.1145/3723498.3723846) · [PoE2 Waystone](https://www.poe2wiki.net/wiki/Waystone) · [Rogue Tower yorumları (tek noktaya yığma)](https://steamcommunity.com/app/1843760/reviews/?browsefilter=toprated) · [Nordhold olumsuz yorumlar (sabit açılış, geri bildirim yok)](https://steamcommunity.com/app/3028310/negativereviews/?browsefilter=toprated) · [Emberward yorumları ("biyom 2–3 iyi seviye olabilirdi")](https://steamcommunity.com/app/2459550/negativereviews/?browsefilter=mostrecent&l=english) · [Towerful Defense (tek geçerli build)](https://steamcommunity.com/app/2453610/reviews/?browsefilter=toprated) · [This Isn't Just Tower Defense ("tek kule ile bitiyor")](https://steamcommunity.com/app/3653600/reviews/?browsefilter=toprated)

**Proje içi dayanaklar:** `data/rune_mechanics_v1.json` (menzil 4, hız 1, `wet_dur` 3–4, `tower_offset_from_path_tiles` 2) · `data/camps_v2.json` (`economy.tower_price` 7/×1.18, `director.waves_per_map` 15/15/16, `camps_per_map` 8/9/10, `parallel_cap`, `director.opening`) · `scripts/game.gd:1221-1260` (`_next_map`, taşınanlar) · `scripts/world/world_gen.gd:408-412` (`buildable` maskesi) · `docs/research/balance_playtest_2026-12-06.md` (ölüm %14–45, 2 kule %82) · `docs/gameplay_v2/PROGRESSION_BALANCE.md` (0/57 bot — *tüm kilitler açık*, taze hesap verisi değil).
