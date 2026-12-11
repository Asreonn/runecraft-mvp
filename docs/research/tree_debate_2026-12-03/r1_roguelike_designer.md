<!-- openrouter/openrouter/free -->
**S1:** PoE2 ağacı, kökünden kısa bir başlangıç halkası ile her kategoriye 2‑3 çember (wheel) ve içine giren tek‑çocuk taş zincirleri ile çevreleyerek dalgalı, çemberli bir yapı oluşturur; bu yapıyı kopyalamak gerekir.  
‑ Neden: `layout_wheels` yorumunda ve `trees_v3.py` açıklamasında PoE2 tarzı çemberli, orbit‑bağlı yapı belirtilmiştir.  
‑ Kopyalanmamalı: PoE2’de yüzlerce node var; 155 taş için çok sıkı olabilir ve node‑boyut/etiket oranları değişmelidir.  

**S2:** Kök noktası ortada, üst yarımda Uzmanlık (Specialization) ve alt yarımda Lütuf (Grace) çemberleri; her kategori 2‑3 çember alır, çemberin ortasında bir öneki (notable/keystone) ve çevresinde 4‑6 küçük taş zinciri bulunur, keşkene dış çevrede büyük octagon taş olur.  
‑ Neden: `layout_wheels` fonksiyonu ve tasarım notlarında “anchor stone” ve “wheel” mantığı açıkça tanımlanmıştır.  
‑ Risk: Çok fazla küçük taş eklemek, çemberleri kalınlaştırır ve UI çarpmaya yol açabilir.  

**S3:** 10inci kategorileri 2‑3 çember haline getirerek, her çemberin ortasında mevcut önekiyi (notable/keystone) koruyup, `spec_effects.gd`/`build_mods.gd` içinde zaten tanımlı olan `+x%` statları kullanarak yeni küçük taşları ekleyin; aynı node ID ve migration anahtarlarını koruyarak save geçerliliğini sağlamak.  
‑ Neden: `trees_v3.py` wheel mantığı ve present data’da mevcut small‑stone değerleri doğrudan kullanılabilir.  
‑ Risk: Yanlış prereq‑bağlantı yaratılırsa tree bozulabilir; `keep_authored_positions` ile eski konumları koruyarak geçerlilik sağlanır.  

**S4:** Notables ve keşkene etiketleri her zaman dışarıdaki granit yuvarlakta görünsün; küçük taşlar sadece hover’da gösterilsin, node boyutları 26 px (küçük), 44 px (notable), 64 px (keşkene) olmalı, çizgi tipleri orbit akışları (króşak) ve düğme bağlantıları (düz) olmalı; uzak zoom’da sadece halka gösterilsin, orta zoom’da simgeler ve metinler, yakın zoom’da tam metin ve isimler görünsün.  
‑ Neden: `SKILL_TREE_V4.md` ve `trees_v3.py` içinde label‑placement, node‑size ve zoom davranışı açıkça tanımlanmıştır.  
‑ Risk: Yanlış boyut/etiket ayarı, okuyucuya bilgi veremediği ve UI çarpmasına neden olabilir.  

**S5:** 1) Node‑node aralığı ≥10 px; 2) Etiket‑node, etiket‑etiket, etiket‑çizgi çakışma yok; 3) Çizgi yalnızca uç noktasında node’a ulaşır; 4) Çizgi içinde çember geçmez; 5) Tüm metinler kendi yuvarlak pill’ine sığar; 6) Node card metni (başlık, maliyet, etkiler, sayılar) bir satırda sığar; 7) Çubuk başlıklar viewport içinde; 8) Save dosyalarındaki node sayısı ve ID değişmiyorsa geçerlidir.  
‑ Neden: `tests/test_skill_tree_layout.gd` dosyasındaki hard‑check listesi bu kriterleri doğrudan içerir.  
‑ Risk: BirConstraint’i ihlal etmek test otomatik olarak fail eder ve oyunda oynanamaz hâle gelir.  

**S6:** `python3 tools/meta/trees_v3.py` çalıştırıp `tests/test_skill_tree_layout.gd` 0 kodla bitip bitmediğini kontrol edin, ardından 1920×1080 fit zoom’da ekran görüntüsü alın, far‑mid‑close zoom’da manuel olarak çakışma, etiket ve boyut kurallarını gözlemleyin; `ds` ya da `tools/bg.sh` ile test sürecini izleyin.  
‑ Neden: Otomatik test tüm layout kısıtlarını doğrular, manuel görüntü kontrolü zoom davranışını doğrular.  
‑ Risk: Test süresi uzarsa ve hata çıkarsa, oyunun oynanabilir hâle gelmemesi engellenir.
