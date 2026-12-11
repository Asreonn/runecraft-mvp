<!-- openrouter/openrouter/free -->
**Q1 – PoE2 okunması ve kopyalanacak/kopyalanmayacak**  
Katılıyorum: PoE2’nin tek merkez (S00) → kısa giriş halkası → her kategoride 2‑3 **wheel** (çember) → 4‑6 küçük taş **orbit yayı** → keystone dış çerçevesinde büyük octagon yapısı, `layout_wheels` (satır 398‑502) zaten taklit ediyor. Bu orbsal/katlanma geometrisini kopyamalıyız.  
İtiraz: S1 “her kategoriye 2‑3 çember” diyor ama **mevcut spec wheel dağıtımı**: dot 4, area/control/towers/chain 2, **crit/graft/mana/merchant/artifacts 1** (data/meta/spec_v3.json). 5 kategori tek wheel → “ince zincir” kalıyor. Kopyalanmamalı: PoE2’nin 1300+ nodu; 155 taş için **wheel sayısını 20‑30’a çıkarıp (2‑3/kat)** node‑boyut/etiket oranlarını yeniden dengeliyoruz.  

**Q2 – Genel yapı (trunk/bough/twig vs web vs hibrit)**  
Katılıyorum: Kök (S00) ortada, üst yarım Spec / alt yarım Grace, her kategori bir **bough** (trunk spoke) + 2‑3 wheel + keystone rim. Bu hibrit zaten uygulandı (`meta_trees_view.gd:257‑277`, `trees_v3.py:552‑553`).  
İtiraz: S2 “her kategori 2‑3 çember alır” iddiası **spec için yanlış** (yukarıdaki dağıtım). Çözüm: `trees_v3.py` içindeki chain gruplarını bölerek wheel sayısını 2‑3/kat’e çıkar. Risk: Çok küçük taş eklemek orbitleri kalınlaştırır → `ORBIT=92` ve `gap=34` sabit tutarak UI çakışmasını engelle.

**Q3 – 10 ince zincirin yeniden yapılandırması (yalnız mevcut stat)**  
Katılıyorum: Aynı statlı küçük taşları **tek “bütçe” düğümüne birleştir** (örn. `crit_chance +0.03` iki kez: SC1/SC3; `field_radius` tekrarı SA3/SA5; `status_duration +0.08` iki kez SK1/SK2; `attack_speed` ST1/ST6). Yeni stat yok; `spec_effects.gd` / `build_mods.gd` içinde tanımlı `+x%` değerleriyle boşlukları doldur. `migration_key` korunarak save refund çalışır (`tree_engine.gd:refund_all_on_migration`).  
İtiraz: S3 “notable/keystone koruyup” diyor ama **keystone sayısını 15’ten 10’a indirmek** (kategori başına ≤1) build kimliğini güçlendirir; fazladan keystone’ları notable’a indirip wheel merkezine taşırız. Risk: Yanlış prereq oluşturulursa tree bozulur; `keep_authored_positions` (satır 531‑545) ile eski layout korunduğu sürece geçerlilik sağlanır.

**Q4 – Okunabilirlik kuralları (etiket, boyut, renk, çizgi, zoom)**  
Katılıyorum:  
- **Etiket**: Notable/keystone her zaman (far zoom ≥0.7 / ≥0.95), küçük taş sadece hover (`meta_trees_view.gd:663‑665`).  
- **Boyut**: small 26 px, notable 44 px, keystone 64 px octagon (çizimde `R_TIER` 15/21/28 + `floor_r`; veri tarafında `RADIUS` 17/25/40 — **tek kaynağa indir**, örn. çizim boyutlarını kullan).  
- **Renk**: `SEC_COL` 15 kategoriye ayrık ama `dot`/`runes` aynı turuncu, `towers`/`towers_g` aynı gri → **her wheel için benzersiz hue** ver (erişilebilirlik için pattern/badge ekle).  
- **Çizgi**: Aynı wheel içi **orbit yayı** (satır 744‑755), dış bağlantılar **düz spoke**; bridge’ler **uzak zoom’da gizli**, hover/aktifte **kesikli** (satır 621‑625). Exclusive çiftler **kesikli çizgi değil, rozet** (satır 848‑856).  
- **Zoom**: far (<0.12) yalnız halka; mid (0.12‑2.5) simge+metin; close (>2.5) tam metin+isim.  

**Q5 – Uygulayıcı için test edilebilir kontrol listesi**  
Tüm maddeler `tests/test_skill_tree_layout.gd` (satır 13‑60) ile 1920×1080 fit + varsayılan zoomlarda, EN/TR, iki ağaç için otomatik fail/pass:  
1. `node–node ≥ 10 px` (rad + rad + 10)  
2. `label–node / label–label / label–edge` çakışma 0 (pill rect `taken` listesiyle)  
3. Kenar **yalnız uç noktasında** node’a temas eder; **ara node’dan geçmez**  
4. **Cluster içinde kenar kesişme 0**; bough subtree açıları ayrık  
5. **10 bridge** sadece hover/aktifte görünür; far-zoom gizli  
6. Exclusive çiftler **rozete düşürülmüş**, kesikli çizgi yok  
7. Her etiket **pill’e sığar** (≤190 px @14 px; satır 53)  
8. Node card metni **tek satırda** (başlık, maliyet, etki, sayı) sığar (CARD_W 380)  
9. **Wheel sayısı ≥ 25** (mevcut 37; spec 20‑30 hedef)  
10. Toplam maliyet 145, cap 60 **değişmez**; `migration_key` dolu → save refund çalışır  
11. `python3 tools/meta/trees_v3.py --check` yeşil + Python paritesi + GPU/render suite PASS  

**Kanıtsız iddialar işaretlendi:** S1/S2 “2‑3 wheel/kat” iddiası mevcut veriyle uyuşmuyor (spec 5 kategori 1 wheel); S3 keystone indirimi build kimliğini zayıflatabilir (test edilmedi).
