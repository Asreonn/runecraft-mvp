<!-- opencode/big-pickle -->
## Q1 — PoE2 gerçekten nasıl okunuyor

**Katıldığım:** `ui_ux_designer` — kopyalanacak olan *web'in iskeleti* (tek bağlı kütle, yörünge yayları, boyut hiyerarşisi, haritada isim yok), kopyalanmayacak olan *yoğunluk*. `poe2_veteran`'ın "wheel + orbit yayı" tarifi de doğru.

**İtirazım:** `poe2_veteran`'ın "`layout_wheels` zaten bunu taklit ediyor" cümlesi yanlış. `layout_wheels` bugün **donut** üretiyor: `trees_v3.py:463-467` r0'ı 40 kez ×1.08 büyütüyor, sonuç r0 ≈ **1481 birim** (`spec_v3.json`: kökten en yakın taş SD1 = 1481; en uzak 2818). Fit zoom ≈ **0.34** (world 4967×2818). Yani 1080p'de kökün üstünde **~505 px yarıçaplı boş kuyu**, taşlar 505–970 px arası bir kuşakta. "PoE2 böyle mi görünüyor?" sorusunun cevabı: hayır, PoE'de merkez dolu.

**Doğrulanmamış iddialar (işaretliyorum):** PoE2 düğüm piksel çapları (ben ~13/28/44 diyorum, kaynak yok); "etiketler yalnız hover'da" — PoE2'de zoom ile isim açılmıyor, bunu ekran görüntüsüyle doğrulamadan kural yazmayın.

**155 taş için:** web + yay + boyut hiyerarşisi + hover/zoom etiket. Kopyalanmayacak: 1300 düğüm seyrekliği, bölge diskleri/isim plakaları (V5 bunun için reddedildi, `SKILL_TREE_V4.md:53-56`), kesintisiz 360° simetri (bizde iki ağaç var).

## Q2 — Yapı

**İtirazım (kendime de):** 10 kategoriyi tek kökten 10 huzme olarak çıkarmak **ağaç değil, şemsiye**. Bugünkü görüntünün sebebi bu: `gkids[root]` = 10 giriş, hepsi aynı yarıçapta. Turn-1'de ben de bunu önerdim; yanlıştı.

**Yeni önerim — 3 seviye dallanma, sayılarla:**
- Kök (0,0) → **3 bough** (Spec: Offense / Architecture / Economy; Grace: Runes / Bodies / Fortune), her bough **56°** dilim.
- Her bough → **3–4 twig** (10 kategori), her twig **1–2 wheel** (merkez notable + 4–5 küçük taş + çıkış kapısı).
- **15 keystone = rim**: 10 kategori tacı + 5'i komşu twig'lerin birleşim noktası. Böylece `BRIDGES` (10 uzun kesikli çizgi, `spec_v3.json`) tamamen silinir; alternatif rota keystone üzerinden geçer — motor zaten `prerequisites.any(...)` destekliyor (`tree_engine.gd:147`), kod değişmez.
- Geometri: **r0 = 480, step = 260**, en derin yarıçap ~1352 → world ~2704 → **fit zoom ≈ 0.68–0.70**. Bu tek sayı Q4'ü de çözer.

**Grace:** `grace_v3.json` dağılımı 31 towers / 18 runes / 12 artifacts / 6 merchants / 3 features. Towers'ı 2 twig'e bölünmezse alt yarı tek şişkin dal + üç çubuk olur. `ui_ux_designer` bunu doğru gördü.

**Kanıt:** bugünkü topoloji zaten dallanmıyor — dot: 13 taş, derinlik **6**, yaprak **5**, çatal **4**, yani 6'lık omurga + 1-2 taşlık çubuklar. 10 kategorinin hepsi böyle (chain: derinlik 4, yaprak 2). Hangi layout gelirse gelsin bu veri "dallı" okunmaz.

## Q3 — İçerik

**Rakam:** Spec 84 = **37 small + 32 notable + 15 keystone** → %56'sı çapa. 17 wheel → wheel başına **2.2 küçük taş**. PoE wheel'i 4–6 ister. `SKILL_TREE_V4.md:59` "4–6 small on its orbit" diyor ama veri bunu taşımıyor.

**İtiraz:** `poe2_veteran`'ın "84 → ~95" hedefi de yetmez (95'te çapa oranı hâlâ %49). `ui_ux_designer`'ın "duplicate'leri birleştir" önerisi de yanlış yöne: birleştirmek taş **azaltır**, wheel daha da boşalır ve satın alınmış düğüm silindiği için migration/refund riski doğar.

**Yapılacak (yalnız mevcut statlar, katkısal):**
1. Her wheel'de yörünge taşlarının **tek prereq'i kapı** olsun; aralarında zincir olmasın → 5 paralel seçim = görünür dallanma, motor değişmez.
2. Eksik dolgu **değer bölerek** üretilsin: `SD1 damage 0.08` → `SD1a 0.04` + `SD1b 0.04`. Yeni mekanik yok, PoE'nin %5'lik adımları gibi.
3. Sıra: 10 kategori × 2 wheel = 20 wheel × 4,5 küçük ≈ **90 small** gerekir; elimizde 37 → **+40–50 small** (değer bölme + mevcut small'ların ikinci kopyası).
4. **ID'leri değiştirme.** Yeni taşlar yeni ID (`SD1b`), eski ID'ler aynı kalır → kayıtlar bozulmaz, refund gerekmez (`tree_engine.gd:429`, `SKILL_TREE_V4.md:64`).

**Çelişkiyi işaretliyorum:** `SKILL_TREE_V4.md:24` "Totals of points and costs stay the same" ↔ `:59` "4–6 small stones". 37 small'ı 90'a çıkarmak **maliyeti 145'ten yukarı taşır** (small=1, notable=2, keystone=3). İkisi aynı anda olamaz. Karar: **puan tavanı 60 sabit, toplam maliyet 145 → ~185**; "maliyet sabit" kuralı bırakılmalı, yoksa yörüngeler yarı boş kalır.

## Q4 — Okunabilirlik

- **Etiket yönü hatalı:** `meta_trees_view.gd:666` her etiketi `c.y + r + 14` ile **aşağı** koyuyor. Spec yarısında "aşağı" = köke doğru; etiketler içeri, yani komşu taşların üstüne yığılıyor. Kural: etiket **wheel merkezinden dışa** (radyal), asla aşağı-sabit.
- **Etiket–çizgi testi yok:** `taken` dizisine yalnız taş ve etiket dikdörtgenleri giriyor (647-676); kenarlar hiç girmiyor. "Pill'in altından çizgi geçmez" iddiası yanlış — çizgi önce çiziliyor, pill üstünü kapatıyor, iki yandan geri çıkıyor. Kullanıcının gördüğü tam bu.
- **Zoom:** bugün fit 0.34 → Spec'te **hiç isim yok** (keystone ≥0.7, notable ≥0.95). Uzaktan "görkemli" olmaz. Hedef: fit ≥0.68 → 10 kategori başlığı + 15 keystone adı; ≥1.0 → +32 notable; ≥1.3 → hepsi.
- **Boyut tek kaynak:** veri 17/25/40 (`trees_v3.py:340`), çizim 15/21/28 (`meta_trees_view.gd:28`), test 17/25/40. Test geçerken ekran başka şey gösteriyor. Tek kaynak: 17/25/40, zoom ile çarp, taban 6/9/14.
- **Renk:** 10 kategori = 10 ton. Bugün `dot`/`runes` aynı turuncu, `towers`/`towers_g` aynı gri (view:29-32) → kategori kimliği yok.

## Q5 — Geçme listesi (hepsi ekran-uzayında, render edilerek)

Mevcut `tests/test_skill_tree_layout.gd` **bugün kırmızı**: `layout == "v5_regions"` assert ediyor, veri `v6_wheels`. Ayrıca hiç render etmiyor, etiket/kenar/zoom ölçmüyor. Yani "test var, geçiyor" diyen hiçbir liste kanıt değil.

1. `layout` = güncel sürüm string'i (bayat assert düzeltilir).
2. **r0 ≤ 200 birim** (donut regresyonu; bugün 1481).
3. Fit zoom ≥ **0.68**; 1920×1080'de 10 kategori + 15 keystone adı okunur.
4. Her wheel'de **3–6** yörünge taşı; yörünge taşının tek prereq'i kapı; kategori içi omurga derinliği ≤ 3.
5. Kenar–kenar kesişmesi = 0 (paylaşılan uç hariç); kenar, uç noktası olmayan taşın merkezine `r+4`'ten yakın geçmez.
6. Etiket ↔ taş / etiket ↔ etiket / **etiket ↔ kenar** = 0 (kenarlar da `taken`'a girer).
7. Her etiket pill'ine sığar (ölçülmüş genişlik); kart metni 3 satırı geçmez.
8. 3 viewport (1280×720, 1920×1080, 2560×1440) × 3 zoom × 2 dil.
9. Toplamlar: taş sayısı farkı gerekçeli, cap **60**, maliyet 145 (veya ilan edilen yeni toplam), tüm eski ID'ler duruyor.
10. Boşluk: gövde içinde yarıçapı 250 birimden büyük boş disk yok (uzaktan "tek kütle" testi).

**Turn-1'de yanlışım:** PoE wheel'lerini "yeni" öneri gibi sundum; wheel zaten vardı ve kötü görünüyordu. Sorun layout değil, **üç sayı** (r0 1481, wheel başına 2.2 taş, %56 çapa) ve **etiket yönü**.
