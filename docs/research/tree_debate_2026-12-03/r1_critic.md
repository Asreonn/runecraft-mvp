<!-- openrouter/openrouter/free -->
I'll verify the key source files for accurate file:line evidence before writing the S1–S6 answers. Let me read the design doc and grep the structure/zoom logic in parallel.
# S1: PoE2 okunabilirlik (shape, start, branching, wheels/orbits, sizes, labels, category identity, zoom)  
**Öneri:** PoE2 tarzı orbsallık (wheels) ve merkez odaklı katlanma (branching) yapısını benimleyin, 155 taşın 10 kategoride (SECTORS) 2-3 wheel'ından oluşan ve dışarıda keşme (keystone) medalliyon artık her kategorinin dış çerçevesinde olsun.  
**Gerekçen:** SKILL_TREE_V4.md (60-62) önerir PoE2 wheels, 3 Dec revision; trees_v3.py (313) 10 kategoriyi tanımlar ve 403'de v6_wheels layout'ı belirler.  
**Riskler:** 10 ince zincirlerin (84 stone) yapıyı bozmaya risk; mevcut 60 HRP puan sınırı değişmemelidir.  
**Test:** `tests/test_skill_tree_layout.gd` (42-46) ile 1920x1080 fit zoom'da orbsallık ve katlanma düzeni doğrulanmalı; 10px boşluk, 1.3+ zoom'da etiket okunabilirliği, 64px keystone medalliyon artıgı görülmelidir.  

# S2: Toplam ağ yapısı (kök/bıyık/çim vs PoE web vs hibrid)  
**Öneri:** Kök (S00) üstünde bir kök kökü (trunk) ile 10 kategorinin her birine ayrı bir girdi düğümü (entry node) bağlayın; üst yarıda Spec (uzmanlık), alt yarıda Grace (lütuf) bölünsün, bu da PoE2 hibrid yapısıdır.  
**Gerekçen:** SKILL_TREE_V4.md (12-17) iki ağın ayrı kurallarını korur; ui/meta_trees_view.gd (255-256) "spec" ve "grace" kavramlarını tanımlar, aynı görsel alan içinde.  
**Riskler:** Kök kökü eksik ya da Grace/ Spec ayrımı bozulursa ağ çok karmaşık olur; 60 HRP puan limiti değişmemelidir.  
**Test:** `ui/meta_trees_view.gd` (255-256) içinde "spec" (üst yarımda) ve "grace" (alt yarımda) görünürlük kontrolü, kök kökü sadece bir trunk edge ile her kategoriye bağlanmalıdır.  

# S3: 10 ince kategoriye zinciri yeniden düzenleme (kopyalar birleştir, küçük taş ekle)  
**Öneri:** 10 kategoride (SECTORS) 84 stone ve 5 branch'ın 71 stone'ını 2-3 wheel'ından oluşan 10 temalı klastera (örn: dot, area, control, crit, towers, chain, graft, mana, merchant, artifacts) yeniden düzenleyin; her klasterin merkezinde 1 notable, çevresinde 4-6 küçük taş ve dışarıda keşme medalliyonu olsun.  
**Gerekçen:** SKILL_TREE_V4.md (56-62) kullanıcı 3 Dec revizyonu PoE2 wheels'ını önerir; trees_v3.py (313) SECTORS 10 kategoriyi tanımlar ve 507-515'de build fonksiyonu ile wheel'lar oluşturulur.  
**Riskler:** 10 kategoride kopyalar var ise toplam stone sayısı değişmez; save migration refund mekanizması (55) sayesinde eski tahliyetler korunur.  
**Test:** `tests/test_skill_tree_layout.gd` (42-46) ile orbsallık düzeni, 10 kategoride her biri ayrı wheel'lerden oluşmalı ve 155 stone (84 spec + 71 grace) korunmalı; `progression_v1.json` (1-225) ile toplam stone sayısı doğrulanmalı.  

# S4: Okunabilirlik kuralları (etiket, boyut, renk, hat stil, uzak/orta/close zoom görünürlüğü)  
**Öneri:** Notables ve keystones her zaman etiketli, 44px/64px büyüklükte, Eczar (44px) ve Nunito bold (16px) yazı kullanın; hatlar düz veya hafif eğimli, 1.3+ zoom'da etiketler okunmalı, 0.7+ zoom'da keystone'lar büyük, 0.4+ zoom'da orbsallık renkleri hafif.  
**Gerekçen:** SKILL_TREE_V4.md (36-38) etiket ve yazı kurallarını, meta_trees_view.gd (646-674) görsel düzen ve zoom mantığını açıklar.  
**Riskler:** Etiketler orbsallık çizgilerinde görünürse okunmaz; büyük etiketler küçük taşların üzerine çökebilir.  
**Test:** `tests/test_skill_tree_layout.gd` (42-46) ile 1920x1080 fit zoom'da etiketler orbsallık çizgilerinde çökmaz, 0.7+ zoom'da keystone etiketleri okunmalı, 0.4+ zoom'da orbsallık renkleri hafif görünmeli.  

# S5: Uygulayıcı için konkrète test listesi (karşılamalar, çakışma yok)  
**Öneri:** 1) Orbsallık çizgileri birbirini geçmez, 2) Etiketler orbsallık çizgilerinde, node/etiket çakışmaz, 3) Keystone'lar 64px medalliyon, 4) 1.3+ zoom'da etiketler okunabilir, 5) 0.7+ zoom'da keystone'lar büyük, 6) 0.4+ zoom'da orbsallık renkleri hafif, 7) 10px boşluk, 8) 155 stone korunur, 9) 60 HRP puan limiti değişmez.  
**Gerekçen:** SKILL_TREE_V4.md (42-46) test kriterlerini açıklar, meta_trees_view.gd (646-674) görsel düzen kurallarını tanımlar.  
**Riskler:** 10px boşluk ihlal ederse node çakışması olur; 64px keystone artıgı yoksa görsel kalitesi düşer.  
**Test:** `tests/test_skill_tree_layout.gd` (42-46) ile 1920x1080 fit zoom'da tüm kriterler doğrulanmalı; 155 stone (84+71) ve 60 HRP puan sayısı korunmalı, 10px boşluk, 1.3+ zoom okunabilirlik, 0.7+ zoom keystone büyük görünmeli.  

# S6: Genel karar ve uygulama  
**Öneri:** Dosya değişikliği yapılmaz; sadece `tools/meta/trees_v3.py` ve `ui/meta_trees_view.gd` içinde PoE2 wheels ve hibrid yapıyı yeniden tanımlayın, 10 kategoride 2-3 wheel'ından oluşan ve dışarıda keşme medalliyonu olan yapıyı benimleyin.  
**Gerekçen:** SKILL_TREE_V4.md (56-62) kullanıcı 3 Dec revizyonu ve PoE2 wheels önerisi doğrudan uygulanabilir; trees_v3.py (313, 403) ve meta_trees_view.gd (255-256) yapıyı destekler.  
**Riskler:** 10 ince zincirlerin yapıyı bozmaya riski var ancak 60 HRP sınırı ve save migration refund mekanizması (55) koruma sağlar.  
**Test:** `tests/test_skill_tree_layout.gd` (42-46) ile 1920x1080 fit zoom'da 10px boşluk, 1.3+ zoom okunabilirlik, 0.7+ zoom keystone büyük, 0.4+ zoom orbsallık renkleri hafif görünmeli ve 155 stone korunmalıdır.
