<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
# S1 — PoE2 Ağaç Yapısının Gerçek Okunması

**Öneri:** PoE2'nin ağacı **tek bir merkezden (Class Start) yola çıkıp 3 ana dalga halinde (Inner/Middle/Outer) dairesel yaylar** oluşturur; her sınıf başlangıcı kendi "wedge" diliminde başlar, önemli notable/keystone'lar **tekerlek (wheel) merkezleri** olur, aralarına **yay (arc) kenarları** yerleştirilir, uzun çapraz bağlantılar **bridge** yerine **shared orbit** üzerinden olur; etiketler **sadece hover/zoom'da** görünür, uzakta yalnız sembol/renk kalır.

**Gerekçe (dosya:satır):** `tools/meta/trees_v3.py:398-502` zaten `layout_wheels` ile bunu taklit ediyor ama **anchor tanımı (satır 420)** yalnız `tier in ("notable","keystone") or len(kids)!=1` — yani **her notable bir tekerlek merkezi** oluyor; PoE2'de ise **her 2-3 notable'da bir ana tekerlek** var, arada 4-6 küçük stone **aynı yayı** paylaşır. `meta_trees_view.gd:696-704` tekerlekleri **discs** gibi çiziyor (halka değil), `SEC_COL` renkleri sektör bazlı ama **yayın rengi/kalınlığı state'e bağlı değil** (satır 731-757). `spec_v3.json` 10 sektor × ~8 node = **ince zincirler** (ör. `dot`: SD1→SD2→SD3→SD4→SD5→SD6/SD7), PoE2'de her sektör **2-3 tekerlek + keystone rim** olur.

**Riskler:** Mevcut 84 node / 10 sektor verisi **tek başına PoE2 yoğunluğunu vermez**; ya node sayısı artırılmalı (yeni small stone'lar) ya da sektörler birleştirilip **her sektör 2-3 tekerlek** olacak şekilde yeniden yazılmalı. `migration_key` sayesinde save geçişi mümkün ama **node id değişirse refund/migration kodu (tree_engine.gd)** test edilmeli.

**Nasıl deneriz:** `python3 tools/meta/trees_v3.py --check` → `tests/artifacts/tree_shot_now/` capture → **visual diff** (PoE2 screenshot ile yan yana). `tests/test_skill_tree_layout.gd` (SKILL_TREE_V4.md:42-46) **overlap/label/edge crossing** testlerini çalıştır; geçerse "okunabilirlik" ölçülmüş sayılır.

---

# S2 — Genel Yapı: Trunk/Boughs/Twigs vs Web vs Hybrid

**Öneri:** **Hybrid — tek kök (S00/G00 paylaşımlı), yukarı Specialization "kollar" (boughs), aşağı Grace "kökler" (roots); her koldan 2-3 **ana tekerlek (bough-wheel)** çıkar, tekerlekler **orbit yayları** ile birbirine bağlanır, keystone'lar **dış rim**'de (büyük oktagon), küçük stone'lar **iç orbit**'ta; bridge'ler **komsu tekerleklerin paylaştığı orbit slotları** olur (uzun çizgi yok).

**Gerekçe (dosya:satır):** `trees_v3.py:552-553` zaten `up=True` (Spec yukarı) / `up=False` (Grace aşağı) ve `span=(6,174)` / `(8,172)` — **yarım düzlem** paylaşıyor. `meta_trees_view.gd:257-277` `focus_half` ile yarım ağaç kadr ediliyor. `spec_v3.json:310-311` `BRIDGES` listesi **sektörler arası 10 bağlantı** ama hepsi **uzun dashed** (satır 621-625). PoE2'de **bridge yok**, komşu tekerlekler **aynı yayda** komşu slotlarda oturur (ör. `SD3` wheel ↔ `SA3` wheel **paylaşılan 56° slot**).

**Konkret yerleşim:**
- **Kök (0,0)** tek石; **başlangıç halkası** (r0≈420px) 10 entry stone (her sektör 1 small) — `layout_wheels` zaten `r0=420, step=215` (satır 408).
- **1. tekerlek katmanı** (depth 1): her sektör **1 notable merkez** (ör. `SD3`, `SA3`, `SK3`, `SC4`, `ST4/ST5`, `SZ2/SZ3`, `SG3`, `SN3`, `SM5`, `SE3`) — **orbit 92px**, 4-6 small stone yayında.
- **2. tekerlek katmanı** (depth 2): sectör içi ikinci notable/keystone (ör. `SD5`, `SA6`, `SK5`, `SC8/SC9`, `ST9/ST10`, `SZ5`, `SG4/SG5`, `SN4`, `SM9`, `SE5/SE6`) — **orbit 92px** aynı merkez etrafında dış yay.
- **Keystone rim** (depth 3): `SD6/SD7`, `SA6`, `SK5`, `SC8/SC9`, `ST9/ST10`, `SZ5`, `SG4/SG5`, `SN4`, `SM9`, `SE5/SE6` **büyük (64px)** dış halka.
- **Grace** aynen aşağıya: `runes` (3 tekerlek: elements→nature/spirit/ruin/summon→grades), `towers` (4 tekerlek: start→precision/control/support→rarity→grades+supporter), `features/merchants/artifacts` (her biri 1-2 tekerlek).

**Riskler:** Mevcut `BRIDGES` silinirse **alternatif rota** kaybolur; `any-of prerequisite` (tree_engine.gd) zaten destekliyor — **paylaşılan orbit slotu** hem görsel hem mantıksal any-of olur. Grace `supporter` branch'i (13 node) **ayrı 3 tekerlek** (core→horizon/director/pulse→twins/annulus/accumulator→constellation/sacrifice/threshold) yapılır.

**Nasıl deneriz:** `layout_wheels` çıktısındaki `wheels` array'ini **PoE2 wheel sayısıyla** karşılaştır (Spec 10 sektör × 2-3 = 20-30 wheel, Grace 5 branch × 2-3 = 10-15 wheel). `tests/test_skill_tree_layout.gd` **wheel sayısı ≥ 25** assert'i ekle.

---

# S3 — İçerik: 10 İnce Zincirin Yeniden Yapılandırılması

**Öneri:** **10 sektör → 7 "temalı küme" (cluster)** birleştirilir; her küme **2-3 tekerlek + 1 keystone rim** alır; **duplicate small stone'lar merge** edilir, boşluk **yeni small stone (mevcut stat'lerden)** ile doldurulur; **toplam node 84 → ~95** (PoE2 yoğunluğu için), **HRP cap (60) ve maliyetler** korunur; `migration_key` ile **save refund** yapılır.

**Gerekçe (dosya:satır):** `trees_v3.py:191-308` sektör tanımları; `spec_v3.json:313-316` `SECTORS` listesi. Mevcut **duplicate'lar**: `SD1/SD4` (her ikisi `damage inc 0.08 dot=True`), `SC1/SC3` (her ikisi `crit_chance flat 0.03`), `ST1/ST6` (attack_speed inc 0.05/0.06), `SK1/SK2` (status_duration inc 0.08×2). `trees_v3.py:21-22` **merge kuralı** yazılı ama uygulanmamış. `SKILL_TREE_V4.md:21-22` "decision-free duplicates disappear into the small-stone budget".

**Konkret değişiklikler (sadece mevcut stat'ler):**

| Eski Sektör | Yeni Küme | Tekerlek Merkezleri (Notable) | Keystone Rim | Eklenecek Small Stone (mevcut stat) |
|---|---|---|---|---|
| `dot` + `area` (fire/poison/blood/meteor/volcano) | **Decay & Ground** | `SD3` (Tick Mastery), `SA3` (Area Arch), `SDF2/SDP2/SDB2` (rune-specific) | `SD6/SD7` (Rapid/Heavy Decay), `SA6` (Wide Ruin) | `dot_duration inc 0.06`, `field_radius inc 0.05`, `area_radius inc 0.05` |
| `control` + `crit` (ice/water) | **Control & Precision** | `SK3` (Lasting Pressure), `SK4` (Threshold Master), `SC4` (Keen Eye), `SC5` (Crushing Blow) | `SK5` (Control Master), `SC8/SC9` (Total Crit / Steady Hand) | `status_duration inc 0.05`, `crit_chance flat 0.02`, `threshold_reduce flat 1` (split) |
| `towers` + `chain` + `graft` | **Architecture & Projectiles** | `ST4` (Long Aim), `ST5` (No Wasted Shot), `ST12` (Wide Coverage), `SZ2` (Extra Link), `SZ3` (Ricochet Route), `SG3` (Graft Depth) | `ST9/ST10` (Single Crown / Swarm Doctrine), `SZ5` (Storm Web), `SG4/SG5` (Graft Master / Elemental Purity) | `range flat 0.1`, `chain_range inc 0.05`, `support_potency inc 0.05`, `damage inc 0.05 native=False` |
| `mana` + `merchant` + `artifacts` | **Economy & Relics** | `SN3` (Mana Spring), `SM5` (Body Quality), `SM6` (Spot Gap), `SE3` (Select Archive), `SE4` (Focus Relic) | `SN4` (Mana Economy), `SM9` (Wholesaler), `SE5/SE6` (Legend Bearer / Full Collection) | `mana_income inc 0.05`, `shop_quality flat 1`, `artifact_power inc 0.05`, `artifact_luck flat 0.25` |

**Save geçerliliği:** `migration_key` her node'da var (ör. `SD1`→`["U01"]`); **yeni node id'ler** (`SD1m`, `SD4m` merge sonrası) **eski id'yi migration_key'e ekler**; `tree_engine.gd:refund_all_on_migration()` zaten **eski node sahibi ise puanı iade ediyor** (test: `tests/test_migration.gd`).

**Nasıl deneriz:** `python3 tools/meta/trees_v3.py --check` → `spec_v3.json` **node sayısı 95±5**, **sektör sayısı 7**, **wheel sayısı ≥ 25**; `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json` → **HRP total 60, hiçbir build kırılmamış**.

---

# S4 — Okunabilirlik Kuralları: Etiket, Boyut, Renk, Çizgi, Zoom Seviyeleri

**Öneri:** **3 zoom bandı** (fit≈0.6, mid≈1.0, close≥1.3) + **4 tier görseli** (small/notable/keystone/root) + **renk=kategori, şekil=tier, çizgi=state**; **isimler sadece hover/seçim/close zoom'da**, uzakta **sembol+halka**.

**Gerekçe (dosya:satır):** `meta_trees_view.gd:284-296` `_radius` **floor** koymuş (keystone 15px, notable 11px, small 8px @ zoom≤1.6) ama **label çakışma kontrolü** (satır 663-684) **sadece drawn rect**
# S1 — PoE2 Ağaç Nasıl Okunur? (Şekil, Başlangıç, Dallanma, Tekerlekler, Düğüm Boyutları, Etiketler, Kategori Kimliği, Zoom)

**Öneri:** PoE2'nin "uzaktan bir takımdan yıldızlar, yakından da düzenli tekerlekler" hissini kopyalayın; ama 155 düğüm için **tek merkez + 20–25 tekerlek** ölçeğine indirin, 3 sınıf başlangıcı ve 1300+ düğümü kopyalamayın.

**Gerekçe:**  
- PoE2: Tek merkez (veya 3 sınıf kökü), her kategori **2–3 yoğun tekerlek** (orbit 92 px, yarıçap artışı ~215 px/halka). Tekerlek merkezinde **bir notable/keystone**, orbit üzerinde **4–6 küçük taş** (yaylarla birleşik), keystone'lar dış halka, büyüklükte 64 px sekizgen.  
- RuneCraft (`tools/meta/trees_v3.py:397–502`): `layout_wheels()` zaten bu geometriyi üretir (ORBIT=92, step=215, XS=1.35), **ama içerik 10 ince zincir** (84 Spec + 71 Grace). `spec_v3.json` her sektörde 1–2 tekerlek veriyor (ör. `dot`: SD2, SDF2, SDP2, SDB2 — 4 tekerlek ama 10 düğüm; `crit`: SC1–SC9 — 9 tekerlek ama 17 düğüm).  
- Görünen sorun: `meta_trees_view.gd:692–704` tekerlek halkalarını çizer ama **düğümler orbitte ardışık değil**, etiketler (`_draw_canvas:662–684`) zoom ≥0.95'te notable, ≥0.7'de keystone çıkıyor — PoE2'de **haritada hiç isim yok**, sadece hover/seçim.

**Kopyalanacak:** Tekerlek geometrisi (orbit yayları, merkez notable, dış keystone), kategori renkleri (SECT_COL), yakın zoomda sadece büyük düğümlerin isimlenmesi, hiç uzun çizgi çaprazlaması yok.  
**Kopyalanmayacak:** 3 sınıf kökü, 1300+ düğüm, çoklu ana dallar, très büyük zoom aralığı (0.12–2.8 → 0.3–1.8 yeterli).

**Risk:** Mevcut 10 ince zincir "tekerlek" sayfasına zorlandığında boşluklar ve çakışmalar doğar.  
**Nasıl deneriz:** `tools/meta/trees_v3.py` içindeki `layout_wheels` çıktısını `tests/artifacts/tree_shot_now/` ile karşılaştır; 1920×1080 fit zoomda **hiç düğüm–düğüm örtüşme ≥10 px**, **hiç etiket–kenar örtüşme**, **her kategori en az 2 tekerlek** olmalı.

---

# S2 — Genel Yapı: Gövde/Dal/Yaprak vs PoE Ağ vs Hibrit

**Öneri:** **Hibrit "İkili Yıldız"**: Tek paylaşılan merkez (S00/G00 aynı taş), Spec **yukarı** (6 saat–12 saat), Grace **aşağı** (6 saat–12 saat). Her yarımda **kategori = 2–3 tekerlek halka**, komşu kategorilerin dış halkaları **kısa köprülerle** birbirine bağlı (BRIDGES zaten var: `trees_v3.py:310`).

**Gerekçe:**  
- `meta_trees_view.gd:257–277` `focus_half("spec"/"grace")` zaten iki yarımı ayrı çerçeveleyerek gösteriyor; merkez `c0` (satır 592) ortak.  
- `trees_v3.py:325–394` `layout()` radyal yayılım yapıyor; `layout_wheels()` (397–502) tekerlek ağacına çeviriyor ama **kök halka (start ring) yok** — kullanıcı "start ring around the root (short spokes), one entry per category" istemiş (SKILL_TREE_V4.md:58–60).  
- Spec 10 sektör, Grace 5 dal; her biri kökten **tek giriş taşı** (entry stone) alır, oradan 2–3 tekerlek halka zincirlenir. Keystone'lar her kategorinin **en dış halkasında**, tek başına, dev (64 px).  
- İki ağaç **aynı view**, aynı zoom/pan; üst bar (satır 108–159) zaten iki ekonomi gösteriyor.

**Risk:** Grace'un "unlock" düğümleri (start_open) zaten 4 element rün + 4 gövde = 8 serbest taş; bunlar **kök halkasında** durmalı, tekerlek sayısını şişirmemeli.  
**Nasıl deneriz:** `fit_view()` (225–245) her yarım için `focus_half` çağırır; 1920×1080'de **Spec yarımı tam ekranın üst %55'i**, Grace alt %55'i; merkez çizgi (satır 596) keskin olmalı.

---

# S3 — İçerik: 10 İnce Zincir Yeniden Yapılandırılmalı mı?

**Öneri:** **Evet — 10 sektörün her birini 2–3 tekerlek halka olacak şekilde yeniden yazın**; çoğaltma yok, sadece mevcut statleri taşıyın, "kararsızlık yaratmayan" yinelenen +% satırlarını tek küçük taşa birleştirin, her halka merkezine **bir notable**, dış halka **keystone** koyun. Save geçerliliği `migration_key` ile korunur.

**Kesin Değişiklikler (sadece `trees_v3.py` SPEC bloğu):**  

| Sektör | Mevcut | Yeni Tekerlekler (merkez → dış) | Not |
|--------|--------|--------------------------------|-----|
| **dot** | 17 düğüm, 1 halka (SD2) | 1) SD2 merkez (notable: Tick Mastery) + SD1/SDF1/SDB1 orbit; 2) SD5 merkez (notable: Deep Wound) + SD4/SDP1 orbit; 3) SD6/SD7 keystone dış halka | SD3/SD4 birleştir → 1 küçük; SDF2/SDP2/SDB2 notable kalır |
| **area** | 10 düğüm, 1 halka (SA2) | 1) SA2 merkez + SA1/SAM1 orbit; 2) SA3/SA4 notable çift merkez (çift halka); 3) SA6 keystone dış halka | SAV1 SA3'e bağlı küçük taş |
| **control** | 9 düğüm, 1 halka (SK2) | 1) SK2 merkez + SK1/SKI1 orbit; 2) SK3/SK4 çift notable merkez; 3) SK5 keystone dış halka | SKW1 SK3'e bağlı |
| **crit** | 17 düğüm, 2 halka (SC3, SC4/SC5) | 1) SC3 merkez + SC1/SC2 orbit; 2) SC4/SC5 çift notable merkez; 3) SC8/SC9 keystone çifti dış halka (excludes="crit_way") | SC6/SC7 notable → 2. halka orbit |
| **towers** | 11 düğüm, 2 halka (ST2, ST12) | 1) ST2 merkez + ST1/ST11 orbit; 2) ST4/ST5/ST7 çift/üçlü notable merkez; 3) ST9/ST10 keystone çifti dış halka (excludes="tower_doctrine") | ST3/ST6 küçük taş orbitlara dağıt |
| **chain** | 7 düğüm, 1 halka (SZ5) | 1) SZ2 merkez + SZ1/SZE1 orbit; 2) SZ3/SZ4 notable merkez; 3) SZ5 keystone dış halka | SZE2 notable 2. halka |
| **graft** | 7 düğüm, 1 halka (SG2) | 1) SG2 merkez + SG1 orbit; 2) SG3 notable merkez; 3) SG4/SG5 keystone çifti dış halka (excludes="graft_way" — **yeni ekle**) | SGG1/SGH1 rune-spesifik notable 2. halka |
| **mana** | 4 düğüm, 1 halka (SN3) | 1) SN3 merkez + SN1/SN2 orbit; 2) SN4 keystone dış halka | Tek 2 halka yeterli (küçük sektör) |
| **merchant** | 9 düğüm, 1 halka (SM5) | 1) SM2 merkez + SM1/SM4 orbit; 2) SM3/SM6/SM7/SM8 notable grubu; 3) SM9 keystone dış halka | feature-gated düğümler (SM2, SM3, SM8)Grace'tan gelir |
| **artifacts** | 8 düğüm, 1 halka (SE3) | 1) SE2 merkez + SE1/SE7 orbit; 2) SE3/SE4 notable çift; 3) SE5/SE6 keystone çifti dış halka | SE6 `requires_derived: artifact_slots=8` korur |

**Grace** zaten unlock düğümleri; aynı tekerlek şablonuna sokun (her sub-branch = 1 halka). `migration_key` dizileri (`spec_v3.json:200–202`, `grace_v3.json:222–224`) **değişmez** — sadece `ui.pos` ve `ui.wheel/orbit` yeniden yazılır. `keep_authored_positions()` (satır 531–544) yeni layout versiyonunda atlanır (`LAYOUT_VERSION == "v6_wheels"`), bu yüzden pozisyonlar tamamen yeniden üretilir; save migration `tree_engine.gd` zaten `migration_key` ile eski id → yeni id eşleştirir.

**Risk:** 60 HRP cap değişmez; toplam maliyet (small=1, notable=2, keystone=3) korunmalı. `trees_v3.py:184–186` `s()` fonksiyonu bunu garanti eder.  
**Nasıl deneriz:** `python3 tools/meta/trees_v3.py --check` → `tests/test_skill_tree_layout.gd` (SKILL_TREE_V4.md:42–46) çalıştır: **0 overlap, 0 crossing, her kategori ≥2 halka, keystone sayısı korundu**.

---

# S4 — Okunabilirlik Kuralları: Etiketler, Boyutlar, Renkler, Çizgi Stilleri, Zoom Seviyeleri

**Öneri:** **3 zoom bandı + katmanlı çizim**; PoE2 gibi "uzakta isim yok, yakında sadece büyüklер".

| Zoom | Neler Görünür | Çizim Kuralları |
|------|---------------|-----------------|
| **Uzak (fit, zoom ≤0.5)** | Sadece **tekerlek halkaları** (incik 1.6 px, renkli 0.22 alpha), kategori **başlık plakaları** (dış kenarda, gölgelu outline), merkez taş (S00/G00). Hiç düğüm ismi, hiç kenar. | `_regions()` (692–704) halo + halka; `_titles()` (767–805) dış plaka; `_stone()` çizmez (radius < floor). |
| **Orta (0.5 < zoom < 1.1)** | **Keystone** (64 px sekizgen, her zaman isimli), **Notable** (44 px, isimli), küçük taşlar **sadece halo + ikon** (isimsiz). Kenarlar: **aynı halka içi = yay (orbit arc)**, **halka arası = kısa düz çizgi**, **köprü/bridge = kesikli**. Exclusives = sol üst köşe "kılıç" rozeti (848–856), çizgi yok. | `_stone()` (808–860): keystone/notable her zaman çizilir; `show` mantığı (662–666) zoom≥0.7 keystone, ≥0.95 notable. `_edge()` (723–757): `na.wheel == nb.wheel && orbit==1` → `draw_arc`. |
| **Yakın (zoom ≥ 1.1)** | **Tüm düğümler isimli** (12/14 px), tooltip/card açılır. Kenarlar aynı. Etiket **dışarıya doğru granite pil** (`chip.label` — `RU.draw_oct_poly` 682–684) üzerine çizilir; pil `taken[]` rect listesine eklenir (648–680), **hiç kenar/taş/başlık altına girmez**. | `_draw_canvas` sırası: 1) bölgeler/halo, 2) kenarlar, 3) taşlar, 4) başlıklar, 5) isimler (priority sırası: hover/sel → keystone → notable → diğer). |

**Boyutlar (ekran pikseli, fit zoom×1):** small 26 px, notable 44 px, keystone 64 px sekizgen (SKILL_TREE_V4.md:35). `meta_trees_view.gd:28` `R_TIER` {small:15, notable:21, keystone:28} **yarım çap** — `_radius()` (284–296) `maxf(floor_r, r*min(zoom,1.6))` ile zoomda büyür ama **floor_r** {keystone:15, notable:11, small:8} altına inmez.

**Renkler:** `SEC_COL` (29–32) kategori başına bir; keystone altın (`#C9A35A`), available rune mavisi, owned altın, blocked kırmızı. Exclusive rozeti `#7A2A26`/`#E07A6E`.

**Risk:** `XS=1.35` yatay germe (26, 281) **sadece görüntüde**, data dairesel kalır; `_to_screen()` (280–281) `w.x * XS` uygular — halka çizimi (`_regions` 699) `orbit * zoom` dairesel, ama taş pozisyonları gerilmiş. Bu **PoE2'de de var** (elips halka). Testte `fit_view` (225–245) `r.size.x` içinde XS'hesabı yapıyor.

**Nasıl deneriz:** `tests/rendered.sh` 5 viewport (1280×720, 1920×1080, 2560×1440, 3840×2160, 720×1280) — her bandda **0 overlap, 0 label-edge collision, keystone isimleri her zaman okunur**.

---

# S5 — Uygulayıcının Geçmesi Gereken Test Checklist'i

**Öneri:** Aşağıdaki **otomatik + manuel** kapıları sırayla geç; bir tanesi bile başarısız olursa merge edilmez.

| # | Kontrol | Araç / Komut | Geçme Kriteri |
|---|---------|--------------|---------------|
| 1 | **Düğüm–düğüm örtüşme yok** | `tests/test_skill_tree_layout.gd` (fit zoom, 1920×1080, TR/EN) | Her çift ≥10 px boşluk (bounding box) |
| 2 | **Etiket–düğüm / etiket–kenar / etiket–etiket örtüşme yok** | Aynı test | `taken[]` rect listesi boş kesişim |
| 3 | **Kenar hiçbir ara düğümden geçmez** | Aynı test | Her edge segmenti sadece iki uçta `distance_to(node) ≤ radius+2` |
| 4 | **Kategori içi kenar çakışması yok** | Aynı test | Aynı halka içi yaylar `dt` açılı olarak çizilir, kesişmez |
| 5 | **Her etiket piline sığar** | Aynı test | `font.get_string_size(txt).x + 14 ≤ pill.width` |
| 6 | **Her düğüm kart metni sığar** (başlık, maliyet, etki satırları, sayı formatı: +%25 / ×1,25 / 2,5 sn) | `_fill()` + `TT.lines()` + `BuildMods` format | `CARD_W-32` genişliğinde `autowrap` taşma yok |
| 7 | **Kategori başlıkları viewport içinde** | `fit_view()` + `_titles()` | `Rect2(4,4, cs-8).encloses(title_rect)` |
| 8 | **Her sektör ≥2 tekerlek halka** | `spec_v3.json` + `grace_v3.json` `wheels` dizisi | `len(wheels[branch]) ≥ 2` her branch için |
| 9 | **Keystone sayısı korundu** (Spec 10, Grace 0 — unlock keystone yok) | `trees_v3.py` sayım | `sum(1 for n in nodes if n.tier=="keystone") == 10` |
| 10 | **Toplam maliyet ve HRP cap değişmedi** | `python3 tools/meta/trees_v3.py` çıktısı | `spec: 84 nodes, 155 points total, 10 keystones` (mevcut çıktı satır 596–597) |
| 11 | **Save migration çalışır** (eski id → yeni pos) | `scripts/meta/tree_engine.gd` `migrate_tree()` + `tests/test_save_migration.gd` | v2/v3 save yüklendiğinde **hiç düğüm kaybolmaz, HRP iadesi doğru** |
| 12 | **GPU görsel kabul** (5 viewport, gamescope) | `bash tests/rendered.sh` | **0 pixel diff** referans görsellerle (Claude host onayı) |
| 13 | **Zoom bandları doğru davranır** (fit/orta/yakın) | Manuel: F tuşu → fit, scroll → 0.5/0.8/1.3 | Keystone isimleri 0.7'de, notable 0.95'te, küçük taşlar 1.3'te çıkar |
| 14 | **Exclusive rozetleri doğru, çizgi yok** | Hover keystone çifti (ör. SD6/SD7) | Sol üst rozet, hoverda partner highlight, map çizgi yok |
| 15 | **Performans**: 60 fps @ 1920×1080, 155 düğüm, zoom/pan | `tools/perf_probe.gd` (varsa) | Frame time < 16 ms, GC spike yok |

**Sıra:** 1–10 CI'de otomatik; 11–12 yerel GPU; 13–15 manuel smoke. **Hepsi yeşil → merge.**
