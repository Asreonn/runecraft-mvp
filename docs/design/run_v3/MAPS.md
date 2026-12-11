# Koşu v3 — harita sistemi, arazi, harita öğeleri, yükleme (Claude, 7 Aralık 2026)

Ana plan: `docs/design/RUN_V3_MASTER_PLAN.md`. Tartışma: `docs/research/map_debate_2026-12-06/REPORT.md`.

## Kullanıcı kararları

| Kod | Karar |
|---|---|
| K11 | Slay the Spire gibi savaş savaş, küçük haritalar |
| K12 | İnşa serbest |
| K15 | Sis yalnız çevrede "dünya devam ediyor" görüntüsü; sis açma kalkar |
| K17 | Harita öğeleri |
| K29 | Harita sistemini yapıyoruz |

K39 (kullanıcının sözleri, özet):
- Haritalarda özel yerler olsun: kuleleri oraya dikmek için, çeşitlilik için.
- Dağlar ve yükseltiler gerçekten etkili olsun (menzil).
- Suya ve nehre kule konabilsin. Kule modelleri aynı kalsın; su ile birleşim noktası için ayrı bir yerleştirme görseli
  ya da model olsun. Su ekstra elemental etki verebilir.
- Başka çeşitler de eklenebilir; 3D model hattı hazır.

K38:
- Güzel bir yükleme ekranı tasarlanacak.
- Çok harita geçişi olacağı için yüklemeler hızlandırılacak.

---

## 1. Harita biçimi

| Tür | Ölçü | Yol | Kamp |
|---|---|---|---|
| Normal | ≈ 44 × 18 karo şerit | 2 giriş → yolun ≈ % 40'ında birleşme → kaleye tek koridor | A, B |
| Boss | ≈ 36 × 17 karo şerit | Tek giriş, kaleyi saran U | Ön kamp + kale (2 kamp; `data/run_v3.json` run.maps[].camps) |

**Geometri kuralları** (menzil 4 karo, hız 1 karo/sn, ıslaklık 3–4 sn):
- Paralel iki yol kesiti arası ≥ 9 karo. Tek kule iki kolu birden göremez.
- Birleşme noktası kale alanının (yarıçap 5) ≥ 12 karo dışında.
- En az bir U viraj; içteki hücre iki kesiti görür.
- En/boy oranı ≥ 2,2.
- **Yol şablonları:** yılan, sarmal, uzun düzlük + keskin viraj, çatal. Tohum seçer; aynı koşuda iki harita aynı
  şablonu almaz.
- **İnşa:** yol dışı, engelsiz, kale alanı dışındaki her hücre serbest (K12). Nehir hücrelerine de kurulabilir
  (§ 2.2).

### Sis (K15)
- Harita sınırının dışında 6–10 karoluk kuşakta sis, bugünkü görünümle (`world/fog_view.gd`). Altında arazi ve dekor
  sürer; dünya devam ediyor görüntüsü verir.
- Oyunda etkisi yok. Sis açma, keşif ışığı ve keşif ödülü kalkar. Kamplar ve yol baştan görünür.

### Biyomlar (K44, K45: sonraya)
- **Şimdilik tek karo seti** (bugünkü çayır). Harita kimliği yol şablonundan, arazi yerlerinden ve öğelerden gelir.
- **Kule yerleştirme yerleri biyomdan bağımsızdır;** her haritada çıkar (§ 2–3).
- **Biyomlar en son gelir:** her şey oturduktan sonra. Biyom sayısı 3'ün üstüne çıkar, her biyomun etkileşimli kendi
  karoları olur:
  - Yeşil çayır platosu.
  - Dağ.
  - Buzul.
  - Belki çöl.
- O zaman üreteç büyütülür. Elemental araziler (§ 2.3) o aşamaya kadar bekler.

---

## 2. Arazi: kule yerleştirmenin yeri (K39)

Arazi haritanın kendisidir, öğeler (§ 3) haritaya konan nesnelerdir. İkisi de baştan görünür. İkisi de yalnız bonus
verir; kilit-anahtar yoktur.

### 2.1 Yükselti (bütün biyomlar)
- **Biçim:** 2–4 plato, 2 × 2 – 4 × 3 hücre, 1 kat yüksek. Bugünkü plato modelleri kullanılır.
- **Etki:** üstteki kule + 1 menzil (bugünkü kural) ve + % 10 kritik şansı.
  - Ağaç (Yükseklik Bilgisi) ile + 1 menzil daha.
  - Yükseklerin Efendisi başlangıç eseriyle + 2 menzil.
- **Yerleşim kuralı:** platolardan en az biri U virajın içinde ya da birleşme noktasına 5–7 karo mesafede durur.
  Böylece güçlü bir yer olur ama iki kolu birden görmez.
- **Görsel:** kule platoda bir kat yukarıda durur. Menzil halkası yükseltide altın kenarlı gösterilir.

### 2.2 Su: nehir (her haritada olabilir; buz gölü biyomlarla sonra)
- **Biçim:** haritayı bir kez kesen nehir. Yol köprüyle geçer (bugünkü köprü modelleri).
- **Su hücresine kule kurulabilir.** Kule modeli aynı kalır (K39). Altına bir **rıhtım tabanı** gelir: voksel taş
  ayaklı ahşap sal, suyla birleştiği yerde köpük halkası.
- **Etki:** su üstündeki kulenin isabetleri 1,5 sn ıslatır (G1 ıslaklık).
  - Su rünü takılıysa ıslaklık süresi + % 50.
  - Elektrik ile doğal kombo: ıslak hedefe iletkenlik kuralı.
- **Buz gölü (B3):** donmuş göl, aynı rıhtım yerine buz kaidesi. Etki: isabetler 1 soğuk yığını ekler; buz rünü
  takılıysa + 1 daha.

### 2.3 Elemental araziler (biyoma göre) — SONRAYA (K45)

Biyom karoları gelene kadar uygulanmaz; şimdilik yalnız orman kenarı (bugünkü karo setinde var) ve kristal sırtı
(prop olarak, biyomdan bağımsız özel yer) uygulanır.
| Arazi | Biyom | Biçim | Etki (üstündeki ya da 1 karo komşusundaki kule) |
|---|---|---|---|
| Orman | B1 | Bugünkü ormanlık; kenar hücreler inşa edilebilir | Orman kenarındaki kule × 1,1 saldırı hızı (gölge ve gizlenme) |
| Lav çatlağı | B2 | Yol kenarında 3–5 hücrelik kızgın çatlak hattı | Ateş rünlü kulenin yanma süresi + % 50; çatlak üstünden geçen düşman 1 yanma yığını alır |
| Kül toprağı | B2 | Yolun 4 karoluk kesimi | O kesimdeki zemin alanları × 1,5 süre |
| Kristal sırtı | B3 | 2–3 kristal kayalık | Elektrik ve ışık rünlü kule + 1 sekme / + 1 delme |
| Buz gölü | B3 | § 2.2 | — |

---

## 3. Harita öğeleri (K17)

Haritaya konan, baştan görünen nesneler. Normal haritada 1–2, boss haritasında 1. Tohumla seçilir; ağaçta açık
olanlardan gelir (`TREE.md` olay ve harita kolu).

| Öğe | Etki | Karar | Başta açık |
|---|---|---|---|
| Rün pınarı | 2 karo içindeki kulelere rün gücü × 1,2 | Kuleyi oraya kur | ✓ |
| Mana kristali | 2,5 karo içinde ölen düşman × 1,5 mana | Öldürme bölgesini oraya kur | ✓ |
| Eski temel (3 hücre) | Üstüne kurulan kule % 50 daha az taş tutar | Ucuz yuva mı, iyi yer mi | — |
| Kaya sırtı | Üstündeki kule + 1 menzil (yükselti gibi, tek hücre) | Ek yükselti | — |
| Geçit | Hazırlıkta 6 taş: sonraki dalga boyunca yolda 2 karoluk yavaşlatma (× 0,6) | Taşı kuleye mi, geçide mi | — |
| Akım taşı | 2 karo içinde ıslak düşmana vuran elektrik × 1,3 | Su + elektriği buraya kur | — |
| Kül toprağı (öğe) | B2 dışında da çıkabilen küçük kül kesimi | Alan kulesini buraya bak | — |

---

## 4. Modeller (3D hat, K39)

Bütün modeller voksel kurallarıyla yapılır: 0,04 birim ızgara, çeyrek dönüş (`production/specs/voxel_scale.json`).
Mevcut model hattıyla üretilir ve makbuzlu sürümlenir. Tasarım Claude'da.

| Model | Not |
|---|---|
| Rıhtım tabanı (sal) | 1 karo, kule altına; suyla birleşimde köpük halkası (görüntü katmanı) |
| Buz kaidesi | 1 karo, buz gölü için |
| Lav çatlağı karoları | 3 varyant, ışıklı çizgi, tek malzeme |
| Kül toprağı | Zemin tonu + küçük kor parçaları (dekor katmanı) |
| Kristal kayalık | 2 boy |
| Rün pınarı | Taş çanak + rün ışığı |
| Mana kristali | Kristal küme |
| Eski temel | Yıkık taş temel, 3 hücre |
| Geçit | Ahşap barikat, açık / kapalı iki hâl |
| Akım taşı | Yarık taş + küçük ark |
| Kamp kapısı (normal ve boss) | Bugünkü kamp modelleri yeniden kullanılır |

---

## 5. Üreteç

**Modül:** `scripts/world/strip_gen.gd`, saf veri.
- Dönüş: `world_gen.generate` ile aynı sözlük şeması: `path`, `buildable`, `blocked`, `props`, `castle`,
  `road_masks`, `apron_tiles`…
- Ek alanlar: `terrain` (yükselti / su / elemental hücreler), `elements` (öğe listesi), `camps` (A, B ya da kale).
- `world_builder.gd` ve `terrain_view.gd` değişmeden çizer. Yeni modeller dekor katmanından gelir.

**Bayrak:** `campaign.run.modifiers.run_v3`. Eski `world_gen` yolları değişmez; bayraksız kayıtlar eski haritayı
üretir.

**Doğrulama:** `tests/world/validate_strip.gd`, 300 tohum × 2 tür × 3 biyom.
- Geometri kuralları (§ 1).
- Yolların bağlı olması.
- İnşa alanı ≥ 120 hücre.
- Öğeler yol dışında; platolardan biri kurala uygun.
- Su hücrelerinin inşa edilebilir olması.

**Galeri:** `tools/map_overview_shot.gd`, her biyomdan 3 tohum.

---

## 6. Yükleme ekranı ve hız (K38)

### 6.1 Ekran (tasarım Claude'da, Rün Dili kiti)

Gösterilenler:
- **Ortada:** sonraki haritanın siluet önizlemesi (yol şekli, kamplar, öğe ve arazi ikonları), haritanın biyom
  renginde.
- **Üstte:** biyom adı + "Harita 3 / 6" + kademe ve Mühür değiştiricileri (ikon).
- **Varsa:** yeni düşman portresi ("Yeni düşman" mührü).
- **Altta:** ilerleme çubuğu. Taş oluk içinde rün ışığı dolar.

Gösterilmeyenler: ipucu ya da açıklama satırı (kullanıcı kuralı).

**Hareket:** siluet çizgisi çiziliyormuş gibi açılır (0,6 sn), sonra hafif nabız. Ölçek değişimi yok (1:1 kuralı).

**Kullanım:**
- Koşu başında ve her harita geçişinde gösterilir.
- Ana menüden ilk girişteki bugünkü yükleme ekranı (`ui/loading_screen.gd`) bu tasarıma taşınır.

### 6.2 Hız
**Hedef:** harita geçişi ≤ 1,5 sn (ilk giriş hariç).

1. **Ölç.** Bugünkü `campaign.generation_ms`, `rebuild_ms`, `terrain_ms` değerleri `run_v3` şerit haritada ölçülür.
   Önce sayı, sonra iş.
2. **Küçük harita.** 44 × 18 = 792 karo, bugünkü 4096'nın ≈ % 19'u. Üretim ve çizim kendiliğinden kısalır.
3. **Önden üretim.**
   - Geçiş panelinde Mühür seçilir seçilmez sonraki haritanın saf verisi bir iş parçacığında üretilir.
     `strip_gen` saf veri üretir, sahneye dokunmaz.
   - Yükleme ekranı yalnız çizimi bekler.
4. **Havuzlar canlı kalır.** MultiMesh, dekor ve malzeme nesneleri haritalar arası yeniden kullanılır.
   - Malzeme varyantları kapatılmaz. Gerekçe: render takılması dersi, `project-render-hitch-variants` hafıza notu.
   - Düşman ve VFX ısınması yalnız koşu başında bir kez yapılır (`_loading_warmup`).
5. **Gölge pişirme** küçük haritada artımlı yapılır; ölçümle karar verilir.
