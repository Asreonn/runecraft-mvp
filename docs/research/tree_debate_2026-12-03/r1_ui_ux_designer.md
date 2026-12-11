<!-- openrouter/baidu/ernie-5.5-flash-preview:free -->
Aşağıda her soru ayrı başlıkla; öneri tek cümle, gerekçe gerçek sayı/dosya ile, risk ve ölçüm. (Not: metinde "S1–S6" diyor ama 5 soru var; Q1–Q5'i cevaplıyorum.)

## Q1 — PoE2 pasif ağacı nasıl okunur, neyi kopyalamalı/ne kopyalamamalı

**Öneri:** PoE2'nin tek kesintisiz *web*'ini (ortada başlangıç, kısa açılım, yörünge yayları, yalnız büyük düğüm etiketli) kopyala; yoğun ~1300 düğümlü seyrekliği ve isimli bölge disklerini kopyalama.

**Gerekçe:** Bizde toplam 155 taş var (84 Spec + 71 Grace; `data/meta/spec_v3.json`, `grace_v3.json`), PoE'nin ~1300'ü yanında çok seyrek — bu yüzden V5 "region disk" denemesi "çok kötü" bulundu ve V6'ya dönüldü (`SKILL_TREE_V4.md:53-66`). Şu an Spec 10 kategoriye bölünmüş ama kategori başına yalnız 4–13 taş (`spec_v3.json`: dot 13, towers 11, …, mana 4) — ince zincirler, PoE "wheel" yoğunluğu yok. Kopyalanacaklar: orta başlangıç + kısa spoke, aynı wheel'de yörünge yayı (`meta_trees_view.gd:744-755`), yalnız notable/keystone etiketli, boyut hiyerarşisi, zoom'da etiket açımı. Kopyalanmayacaklar: binlerce küçük etiketsiz düğüm, harita üstünde isimli bölge/titulo (V5 reddi), uzun kesişen köprüler.

**Riskler:** 155 taşı PoE-web'e yayarsak seyrek ve "rastgele" görünür (kullanıcının ilk şikayeti); kopyalamazsak "ağaç gibi dallanmaz" der.

**Nasıl deneriz:** Uzak zoom'da (fit) ekranı kaplayan tek bağlı bileşen + boşluk oranı; kategori başına görsel "wheel" sayısı ≥2; `tests/test_skill_tree_layout.gd` 0 çakışma.

## Q2 — Genel yapı: trunk/bough/twig vs web vs hibrit

**Öneri:** Hibrit: ortada tek kök, Spec yukarı / Grace aşağı yarım-disk; her kategori bir **bough** (kısa trunk spoke ile köke bağlanır), içinde 2–3 **wheel** (notable merkez + 4–6 küçük taş yörüngede), keystone'lar bough'un ucunda tek başına büyük.

**Gerekçe:** Kök zaten Spec `S00` ortada, Grace `G00` paylaşımlı merkez (`meta_trees_view.gd:303-304`, `trees_v3.py:189,72`); Spec yukarı/Grace aşağı ayrımı çizimde var (`meta_trees_view.gd:596-599`). V6 zaten wheel üretiyor (`layout_wheels`, `trees_v3.py:408`; 17 Spec + 20 Grace wheel) ama wheel'ler `ORBIT=92` ile birbirine çok yakın ve trunk yerine yıldız gibi açılıyor — kullanıcının "no real branching" demesi bundan. Çözüm: wheel'leri kategori başına 2–3'e topla, komşu bough'ları yalnız kısa linkle bağla (10 köprü zaten var, `trees_v3.py:310-311`), uzun köprüleri far-zoom'da gizle (mevcut davranış `meta_trees_view.gd:618-625`).

**Riskler:** Çok wheel → tekrar "kalabalık web"; az wheel → "ince zincir" geri gelir. Grace 31 taşla `towers` tek bough'ta şişkin (`grace_v3.json`), denge gerekir.

**Nasıl deneriz:** Her bough'un subtree açısı ayrık (kesişme yok); köprü sayısı ≤10 ve yalnız hover/aktif'te görünür; bough başına wheel 2–3; Spec/Grace yarım-disk ayrımı korunur.

## Q3 — İçerik: 10 ince zinciri yeniden yapılandırma (yalnız mevcut stat)

**Öneri:** Aynı stat'lı küçük taşları tek "bütçe" düğümünde birleştir, kategori başına 1–2 notable'ı wheel merkezi yap, her wheel'e 4–6 küçük taş doldur; yeni stat ekleme, puan tabanı (60 HRP) ve toplam maliyet (145) sabit.

**Gerekçe:** Spec'te 37 small + 32 notable + 15 keystone var (`spec_v3.json`); birçok small aynı stat'ı tekrarlıyor (örn. crit `crit_chance +0.03` iki kez: `SC1`,`SC3` `trees_v3.py:229,231`; area `field_radius`/`area_radius` tekrarları `SA3,SA5`). Bunları "kararsız" tekrar olarak küçük bütçeye katmak V4 §1 kuralına uygun (`SKILL_TREE_V4.md:21-22`). Keystone başına zaten 1 kuralı var; 15 keystone 10 kategoride — kategori başına ≤1 hedefi için 5 keystone notable'a indirilebilir veya wheel sonuna taşınır. Grace zaten unlock (anlamlı), yalnız wheel düzenine girer (`SKILL_TREE_V4.md:22,65`).

**Riskler:** Stat silme/migration kayıtları bozabilir; `migration_key` alanı korunmalı (`trees_v3.py:521`). Keystone→notable indirimi build kimliğini zayıflatır.

**Nasıl deneriz:** `python3 tools/meta/trees_v3.py --check` yeşil; toplam maliyet 145, cap 60 sabit; etkilenen id'ler için `migration_key` dolu; Python derleyici paritesi (`tests/python/run.sh`) düşüşsüz.

## Q4 — Okunabilirlik kuralları (etiket, boyut, renk, çizgi, zoom)

**Öneri:** Boyut hiyerarşisi + zoom'a bağlı etiket: uzakta yalnız şekil/renk, ortada notable+keystone etiket, yakında tümü; her etiket opak pill üstünde, çizgi metnin altına girmez.

**Gerekçe:** Şu an far-zoom'da hiç isim yok, etiket eşikleri keystone≥0.7 / notable≥0.95 / hepsi≥1.3 (`meta_trees_view.gd:663-665`) — makul ama notable eşiği düşük; 15 Spec keystone + 32 notable var, hepsi etiketlenince kalabalık. Boyutlar iki yerde çelişkili: veri `RADIUS 17/25/40` (`trees_v3.py:340`) vs çizim `R_TIER 15/21/28` + `floor_r` (`meta_trees_view.gd:28,293-296`) — tek kaynağa indir. Renk 15 kategoriye ayrık ama `dot`/`runes` aynı turuncu, `towers`/`towers_g` aynı gri (`meta_trees_view.gd:29-32`) → kategori kimliği zayıf. Çizgi: köprü kesikli, wheel yayı düz, exclusive rozetle (mevcut `meta_trees_view.gd:848-856`) — koru.

**Riskler:** Çok etiket → çakışma; az → "etiketsiz rastgele". Renkleri netleştirince erişilebilirlik (renk körlüğü) gerekir.

**Nasıl deneriz:** `test_skill_tree_layout.gd` far/mid/close üç zoom'da: node-node ≥10px, etiket-etiket/kenar çakışması 0, her etiket pill'e sığar (ölçülü metin genişliği), sayı biçimi tek formatter ("+25 %","×1,25","2,5 sn").

## Q5 — Uygulayıcının geçmesi gereken somut, test edilebilir kontrol listesi

**Öneri:** Aşağıdaki maddeler `tests/test_skill_tree_layout.gd`'de 1920×1080 fit + varsayılan zoom'larda, EN/TR, iki ağaç için otomatik fail-pass.

**Gerekçe:** Mevcut test 61 satır ve V5 için yazıldı (`tests/test_skill_tree_layout.gd`); V6 wheel + hibrit trunk için genişletilmeli. Çakışma eşikleri zaten V4 §3'te tanımlı (`SKILL_TREE_V4.md:41-46`).

**Riskler:** Test yalnız fit'te bakarsa yakın zoom'da taşan etiket kaçar; tek dil (TR) test EN'de kırılır.

**Nasıl deneriz (kontrol listesi):**
- [ ] node–node gap ≥10px (her zoom, iki ağaç)
- [ ] etiket–node, etiket–etiket, etiket–kenar çakışması = 0
- [ ] hiçbir kenar (endpoint değilse) node içinden geçmez
- [ ] kategori içi kenar kesişmesi = 0; bough subtree açıları ayrık
- [ ] köprü (10) yalnız hover/aktif'te görünür, far-zoom'da gizli
- [ ] exclusive çiftler kesikli çizgi değil, rozet; hover partneri vurgular
- [ ] her etiket pill'e sığar (ölçülü genişlik); her kart metni (başlık, maliyet, etki, sayı) sığar
- [ ] sayı biçimi tek formatter: TR "+25 %","×1,25","2,5 sn" / EN "2.5 s"
- [ ] bough başına wheel 2–3; toplam maliyet 145, cap 60 sabit
- [ ] `trees_v3.py --check` yeşil + Python paritesi düşüşsüz + GPU/render suite PASS
