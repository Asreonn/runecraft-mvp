# Oynanış tasarımı tartışması (ücretsiz modeller, 30 Kas)

<!-- moderatör: openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->

# RuneCraft — Yetenek Ağacı Yeniden Tasarımı: 4 Kişilik 2 Tur Tartışma Özeti ve Karar Raporu

## 6 Satırlık Yönetici Özeti

| Konu | Karar |
|------|-------|
| **PoE2 ne kopyalanır?** | Tek bağlı web, yörünge yayları, boyut hiyerarşisi, hover/zoom etiket; 1300 düğüm seyrekliği ve bölge diskleri **kopyalanmaz**. |
| **Genel yapı** | **Hibrit**: ortada tek kök (S00/G00 paylaşımlı), üst yarımda Spec (3 bough: Saldırı / Mimari / Ekonomi), alt yarımda Grace (3 bough: Rünler / Gövdeler / Zenginlik); her bough 2–3 wheel, keystone'lar dış rim'de. |
| **İçerik (155 taş)** | 10 ince zincir → 7 temalı kümeye birleştir; duplicate small stone'ları **merge et** (yeni stat yok), mevcut statları **bölerek** 4–6 small/wheel dolgu üret; toplam maliyet 145→~185, HRP cap 60 sabit; `migration_key` ile save refund. |
| **Okunabilirlik** | Tek boyut kaynağı (veri/çizim uyumu), etiket **radyal dışarı** (asla aşağı-sabit), far/mid/close zoom eşikleri (fit≥0.68: kategori+keystone; ≥1.0: notable; ≥1.3: hepsi), opak pill, renk çakışması gider. |
| **Test listesi** | 11 maddelik otomatik kontrol (gap≥10px, 0 çakışma, 0 kesişme, wheel≥25, bridge gizli, rozet, formatter, save refund, `--check` yeşil, GPU/render PASS). |
| **Uygulama sırası** | 1) `trees_v3.py`: anchor kuralı, wheel sayısı, pozisyon (r0/step), bridge sil / orbit paylaşım; 2) `meta_trees_view.gd`: boyut tek kaynak, etiket radyal, zoom eşikleri, bridge/rozet çizim; 3) `test_skill_tree_layout.gd`: 11 madde + EN/TR + far/mid/close. |

---

## S1 — PoE2 Ağacı Nasıl Okunur, Ne Kopyalanır/Kopyalanmaz?

| Seçenek | Artı | Eksi |
|---------|------|------|
| **A. PoE2 web'i birebir kopyala** (bölge diskleri, isim plakaları, 360° simetri) | Görkemli "uzaktan harita" hissı | 155 taşla **seyrek/kırık** görünür; V5 bölge diskleri kullanıcıya "çok kötü" bulundu (`SKILL_TREE_V4.md:53-56`) |
| **B. Sadece iskeleti al** (tek merkez, kısa spoke, yörünge yayları, wheel merkezi notable/keystone/dallanma, boyut hiyerarşisi, hover/zoom etiket) | 155 taş için **ölçeklenebilir**, "ağaç gibi dallanır", kullanıcı "görkemli ama yakınında düzenli" istediği yönünde | PoE2'nin 1300 düğüm yoğunluğu yok; "bölge kimliği" (disk/isim) için alternatif gerekir |
| **C. Mevcut v6_wheels'i aynen koru, sadece boyut/etiket düzelt** | Kod değişikliği minimum | **Anchor kuralı yanlış** (`trees_v3.py:420`: her notable wheel merkezi → 37 wheel, PoE2'de 20-25), **r0 büyüyerek 505 px boş kuyu** yaratıyor (fit zoom 0.34), etiketler uzakta hiç görünmüyor |

**Uzlaşı:** B (iskelet) — 4 persona da **katıldı**. `poe2_veteran`/`critic` V5'in reddedildiğini, `layout_wheels`'ın donut ürettiğini (r0 40×1.08), `critic` fit zoom 0.34'te isim **hiç yok** olduğunu kanıtladı.

**Ayrışma:** `poe2_veteran` "her 2-3 notable'da bir wheel" dedi ama **kanıt yok**; `critic` "PoE2 etiketler zoom'la açılmaz, sadece hover" diye **kanıtsız kural** koydu. **İkisi de işaretlendi.**

**ÖNERİ:** PoE2 **web iskeletini** kopyala (tek merkez, yörünge yayları, wheel merkezi = keystone + dallanma noktası, boyut hiyerarşisi, hover/zoom etiket). 1300 düğüm seyrekliği, bölge diskleri, isim plakaları, kesintisiz 360° simetri **kopyalama**.

**Oyunda test:** `python3 tools/meta/trees_v3.py --check` yeşil; `tests/artifacts/tree_shot_now/` capture → fit zoom ≥0.68 (bugün 0.34), merkez dolu, 10 kategori başlığı + 15 keystone adı görünür.

---

## S2 — Genel Yapı: Trunk/Bough/Twig vs Web vs Hibrit

| Seçenek | Artı | Eksi |
|---------|------|------|
| **A. Saf Web** (PoE2 gibi tek kütle, kategori ayrımı sadece renk) | En "PoE2" hissı | İki ağaç (Spec/Grace) ve iki ekonomi (HRP/Grace) **tek düzlemde karışır**, kullanıcı "yarım disk ayrımı koru" istedi |
| **B. Saf Ağaç** (kök → trunk → 10 bough → twig) | "Ağaç gibi dallanır" hissı net | PoE2'nin **yörünge yayları / wheel** geometrisi kaybolur; 10 bough 10 zincir = "ince zincir" sorunu çözmez |
| **C. Hibrit** (tek kök, Spec yukarı / Grace aşağı yarım disk; 3+3 bough, her bough 2-3 wheel + keystone rim; bridge'ler sil, komşu wheel orbit paylaşır) | İki ekonomi **görsel ayrı**, yörünge yayları **korunur**, bridge yerine **paylaşılan slot** (any-of prerequisite zaten var: `tree_engine.gd:147`) | Bough sayısı (3+3) ve wheel/bough (2-3) **veriyle dengelenmeli** (Grace towers 31 taş tek bough'ta şişkin) |

**Uzlaşı:** C (hibrit) — 4 persona **katıldı**. `meta_trees_view.gd:257-277` `focus_half` zaten yarım disk kadreliyor; `trees_v3.py:552-553` `up=True/False` + `span` zaten yarım düzlem.

**Ayrışma:** `poe2_veteran` "Spec 20-30 wheel, Grace 10-15" → **155 taşla çakışır, kanıtsız**. `critic` "tek trunk edge" dedi ama **10 bridge zaten var** (`spec_v3.json:310-311`). `roguelike_designer` "çemberin ortasında bir öneki" dedi ama `layout_wheels` zaten `len(kids)!=1` dallanma noktasını wheel yapıyor.

**ÖNERİ:** Hibrit: ortada tek kök (S00/G00 paylaşımlı), **3 Spec bough** (Saldırı: dot+area+crit / Mimari: towers+chain+graft / Ekonomi: mana+merchant+artifacts) + **3 Grace bough** (Rünler / Gövdeler: towers+supporters / Zenginlik: merchants+artifacts+features); her bough **2–3 wheel** (merkez notable/keystone/dallanma, 4–6 small orbitta), keystone'lar **dış rim** (büyük oktagon). Bridge'ler **silinir**; komşu wheel çiftleri **aynı yörünge slotunu paylaşır** (any-of prerequisite motorunda zaten var).

**Oyunda test:** Her bough'un subtree açısı **ayrık** (kesişme 0); bridge sayısı 0; wheel sayısı ≥25 (bugün 37 ama dağılım düzensiz); Spec/Grace yarım disk ayrımı `focus_half` ile korunur.

---

## S3 — 10 İnce Zincirin Yeniden Yapılandırması (Yalnız Mevcut Stat)

| Seçenek | Artı | Eksi |
|---------|------|------|
| **A. Duplicate merge + yeni small stone ekle** (84→~95, `poe2_veteran`) | Wheel dolu, PoE2 yoğunluğuna yakın | **Yeni stat / yeni ID** = migration/refund riski (`tree_engine.gd` test edilmeli), `SKILL_TREE_V4.md:24` "maliyet sabit" ile çelişir (small=1, notable=2, keystone=3 → maliyet 145→~185) |
| **B. Sadece duplicate merge, boşlukta yeni stat yok** (`ui_ux_designer`) | Save güvenli, maliyet sabit | 37 small → wheel başına **~2 small** (PoE2 4-6 ister), wheel yine boş kalır |
| **C. Duplicate merge + mevcut statları **bölerek** dolgu üret** (`critic`) | Yeni mekanik/yeni ID yok, migration/refund **yok**, PoE2'nin %5'lik adımları gibi; 37 small → ~80-90 small (değer bölme + ikinci kopyalar) | Toplam maliyet **145→~185** çıkar; "maliyet sabit" kuralı **bırakılmalı** (HRP cap 60 sabit kalsın) |

**Uzlaşı:** Duplicate **merge** (kanıtlı: `SD1/SD4` her ikisi `damage inc 0.08 dot=True` `trees_v3.py:192,330`; `SC1/SC3` her ikisi `crit_chance flat 0.03` `229,417`; `SK1/SK2` her ikisi `status_duration inc 0.08` `1039,1075`; `ST1/ST6` aynı zincirde tekrarlı). `migration_key` **korunur** (eski ID'ler yeni node'un `migration_key` dizisine eklenir → `refund_all_on_migration` çalışır).

**Ayrışma:** `poe2_veteran` "84→~95 yeni small" → **yeni stat/ID riski, kanıtsız**. `critic` "maliyet 145→~185, 'maliyet sabit' kuralı bırak" → **tek iç tutarlı çözüm** (HRP cap 60 zaten build seçimini zorlar, toplam maliyet artışı sadece "daha çok seçim" demek).

**ÖNERİ:** 10 sektör → **7 temalı küme** (Decay&Ground, Control&Precision, Critical, Tower Architecture, Chain&Bounce, Summon&Graft, Mana/Artifact/Merchant). Her küme **2–3 wheel**: merkez = notable/keystone/dallanma, yörünge = 4–6 small (duplicate **merge** + mevcut stat **bölme**: örn. `SD1 0.08` → `SD1a 0.04` + `SD1b 0.04`). **Yeni stat / yeni ID yok**; `migration_key` eski ID'leri taşır. **Toplam maliyet 145→~185** (HRP cap 60 sabit); "maliyet sabit" kuralı **kaldırılır** (`SKILL_TREE_V4.md:24` güncellenir).

**Oyunda test:** `python3 tools/meta/trees_v3.py --check` yeşil; toplam maliyet ~185, cap 60; etkilenen ID'ler için `migration_key` dolu; Python derleyici paritesi (`tests/python/run.sh`) düşüşsüz; `tree_engine.gd` refund testi PASS.

---

## S4 — Okunabilirlik Kuralları (Etiket, Boyut, Renk, Çizgi, Zoom)

| Kural | Mevcut Sorun | Karar |
|-------|--------------|-------|
| **Boyut tek kaynak** | Veri `RADIUS 17/25/40` (`trees_v3.py:340`) vs çizim `R_TIER 15/21/28` + `floor_r` (`meta_trees_view.gd:28,293-296`) | **Veri tarafı yetkili**: small 17, notable 25, keystone 40; çizim buna göre ölçekler (`floor_r` kalkar). |
| **Etiket yönü** | `meta_trees_view.gd:666` her etiketi `c.y + r + 14` ile **aşağı** koyuyor → Spec yarısında etiketler **köke doğru (içeri)** yığılıyor | Etiket **wheel merkezinden radyal dışarı** (aşağı-sabit **yasak**). |
| **Etiket–çizgi çakışması** | `taken` dizisine kenarlar **girmiyor** (647-676); çizgi önce çiziliyor, pill üstünü kapatıyor | Kenar rect'leri de `taken`'a eklenir; pill **opak**, çizgi pill'in **altından geçmez**. |
| **Zoom eşikleri** | Fit 0.34 → **hiç isim yok** (keystone ≥0.7, notable ≥0.95, hepsi ≥1.3) | **r0=480, step=260** → en derin ~1352 → world ~2704 → **fit zoom ≈ 0.68-0.70**. Eşikler: fit≥0.68 kategori+keystone; ≥1.0 notable; ≥1.3 hepsi; far (<0.12) yalnız halka. |
| **Renk kimliği** | `SEC_COL`: `dot`/`runes` aynı turuncu, `towers`/`towers_g` aynı gri (`meta_trees_view.gd:29-32`) | Her wheel/klüster için **benzersiz hue**; erişilebilirlik için pattern/badge (rozet zaten var: `meta_trees_view.gd:848-856`). |
| **Çizgi stilleri** | Aynı wheel içi **orbit yayı** (744-755), dış bağlantılar düz spoke; bridge kesikli (621-625), exclusive rozet (848-856) | **Koru**: wheel içi yay, dış spoke, bridge **gizli** (hover/aktifte kesikli), exclusive **rozet** (kesikli çizgi yok). |
| **Formatter** | Çoklu biçimler, TR ondalık virgül | **Tek formatter**: yüzde `+25 %` / `-20 %`, çarpan `×1,25`, saniye `2,5 sn` (TR) / `2.5 s` (EN). |

**Uzlaşı:** Tüm persona **boyut tek kaynak**, **radyal etiket**, **zoom eşikleri**, **tek formatter** üzerinde katıldı. `critic` fit zoom 0.34→0.68 hesapını **kanıtladı** (r0/step değişimiyle). `poe2_veteran`/`roguelike_designer` 26/44/64 px **kanıtsız** — veri 17/25/40.

**ÖNERİ:** Boyut tek kaynak (veri 17/25/40), etiket radyal dışarı (asla aşağı-sabit), kenar rect `taken`'a, opak pill; r0=480/step=260 → fit≥0.68; eşikler fit≥0.68 (kategori+keystone) / ≥1.0 (notable) / ≥1.3 (hepsi); her wheel benzersiz hue + pattern; bridge gizli/hover kesikli; exclusive rozet; tek formatter.

**Oyunda test:** `test_skill_tree_layout.gd` far/mid/close × iki ağaç × EN/TR: node-node ≥10px, etiket-node/etiket/kenar çakışması 0, her etiket pill'e sığar (≤190px@14px), formatter TR/EN doğru, zoom eşikleri isim görünürlüğü eşleşir.

---

## S5 — Uygulayıcı İçin Somut, Test Edilebilir Kontrol Listesi

| # | Kontrol | Otomatik / Manuel | Başarı Kriteri |
|---|---------|-------------------|----------------|
| 1 | **Node–node gap** | Otomatik (`test_skill_tree_layout.gd`) | ≥10 px (rad+rad+10) her zoom, iki ağaç |
| 2 | **Etiket çakışması** | Otomatik | Etiket–node, etiket–etiket, etiket–kenar = 0 (pill rect `taken` listesiyle) |
| 3 | **Kenar uç noktası** | Otomatik | Kenar **yalnız uç noktasında** node'a temas; ara node'dan geçmez |
| 4 | **Cluster içi kesişme** | Otomatik | Bough subtree açıları ayrık; cluster içinde kenar kesişme 0 |
| 5 | **Bridge görünürlüğü** | Otomatik | 10 bridge (veya 0 bridge) sadece hover/aktifte görünür; far-zoom gizli |
| 6 | **Exclusive rozet** | Otomatik | Exclusive çiftler **rozete düşürülmüş**; kesikli çizgi yok |
| 7 | **Etiket sığdırma** | Otomatik | Her etiket pill'e sığar (≤190 px @14 px; `test_skill_tree_layout.gd:53`) |
| 8 | **Node card metni** | Otomatik | Başlık, maliyet, etki, sayılar **tek satırda** sığar (CARD_W 380) |
| 9 | **Wheel sayısı** | Otomatik | ≥25 (mevcut 37; Spec 20-30 hedef, Grace 10-15) |
| 10 | **Maliyet / cap / save** | Otomatik | Toplam maliyet ~185, cap 60 **değişmez**; `migration_key` dolu → save refund çalışır |
| 11 | **Tam paket** | Manuel + Otomatik | `python3 tools/meta/trees_v3.py --check` yeşil + Python paritesi + GPU/render suite PASS |

**Kanıtsız iddialar işaretlendi:** `critic` "155 taş/60 HRP testte" — bunlar **veri değişmezleri**, layout testi değil; `poe2_veteran` "visual diff PoE2 ile" — **PoE2 screenshot yok**; `roguelike_designer` eksik (crossings, zoom).

**ÖNERİ:** Yukarıdaki 11 madde `tests/test_skill_tree_layout.gd`'ye eklenir; 1920×1080 fit + varsayılan zoomlarda, EN/TR, iki ağaç için **otomatik fail/pass**.

**Oyunda test:** `bash tests/run.sh` + `bash tests/rendered.sh` (5 viewport) PASS; `tests/artifacts/` capture'larda far/mid/close zoom'da manuel gözlem: çakışma yok, etiket okunur, wheel dallanması net.

---

## S6 — Genel Uygulama Sırası ve Kabul Kapıları

| Aşama | Dosya | Değişim | Kabul Kapısı |
|-------|-------|---------|--------------|
| 1 | `tools/meta/trees_v3.py` | Anchor kuralı: `anchor = tier=="keystone" or len(kids)!=1` (notable **wheel merkezi değil**); wheel sayısı ~25-30; r0=480, step=260; bridge sil, komşu wheel `face` açısı paylaşım; 7 küme + wheel merkezi tanımı; small stone değer bölme + merge; `migration_key` güncelleme. | `python3 tools/meta/trees_v3.py --check` yeşil; `spec_v3.json`/`grace_v3.json` wheel sayısı ≥25; fit zoom ≥0.68. |
| 2 | `ui/meta_trees_view.gd` | Boyut tek kaynak (veri `RADIUS`); etiket radyal dışarı; kenar rect `taken`; zoom eşikleri (0.68/1.0/1.3); renk hue benzersiz; bridge gizli/hover kesikli; exclusive rozet; formatter tek. | `test_skill_tree_layout.gd` 11 madde PASS; 5 viewport GPU capture'da çakışma/taşma yok. |
| 3 | `tests/test_skill_tree_layout.gd` | V6 hibrit + wheel layout için 11 maddeye genişlet; EN/TR + far/mid/close; `layout` alanı `v6_wheels` kontrolü. | CI'de otomatik yeşil. |
| 4 | `docs/DECISIONS.md` | Yeni karar satırı: "Skill tree V6 hibrit wheel layout; maliyet ~185, cap 60; bridge sil, orbit paylaşım; migration_key ile save refund." | Kullanıcı onayı (TODO.md `[x]`). |

**Kanıtsız iddialar listesi (yazımda kullanılmamış, ayrı not):**
- PoE2 düğüm piksel çapları (~13/28/44) — kaynak yok.
- PoE2 "etiketler yalnız hover'da" — zoom'la isim açılmıyor kanıtı yok.
- "Her 2-3 notable'da bir wheel" — PoE2 veri yok.
- "Spec 20-30 wheel, Grace 10-15" — 155 taşla çakışır.
- "26/44/64 px" — hiçbir dosyada yok.
- "Eczar/Nunito bold 16px" — kodda `S.font("medium")` var, isim yok.

---

**Son durum:** Rapor hazır. Uygulama başladığında `tools/meta/trees_v3.py` anchor kuralı ve r0/step değişikliğiyle başlanır; `test_skill_tree_layout.gd` 11 maddeye genişletilir; `meta_trees_view.gd` boyut/etiket/zoom/renk düzeltmeleri yapılır. Tüm kabul kapıları yukarıdaki tabloda net.
