> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/VFX_ENGINE_REVIEW_C1.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Neon VFX incelemesi

Satırlar incelemeye gelen ilk yamayı gösterir. Bulgular etki sırasına göre verilmiştir.

| Önem | Konum | Hata senaryosu |
| --- | --- | --- |
| P0 | `../apply.log:1–21`, `scripts/vfx/vfx_kit.gd:47–48` | Teslim yaması GLB ve PNG dosyalarını taşımıyor. Temiz kopyada ember dokuları, rampalar ve mesh'ler yüklenemiyor. |
| P1 | `scripts/vfx/vfx_batch.gd:96`, `shaders/vfx/uber_particle_body.gdshaderinc:110–115` | GL Compatibility, MultiMesh özel verisini 16 bitte saklıyor. Mutlak doğum zamanı büyüdükçe kısa ömürlü ember'lar erken sönüyor veya geç başlıyor. |
| P1 | `scripts/vfx.gd:1386–1411`, `tools/vfx/vfx_v2_shot.gd:151–157` | Gerçek hasar vurgusu yalnız ilk ve üçüncü katmanı çalıyor. Tarifin sonuna eklenen normal vuruş ember'ı çekimde çalışıyor, bu vuruş yolunda ise atlanıyor. Aynı hedefe farklı elementlerden gelen ardışık kritikler ortak birleştirme penceresini de atlıyor. |
| P1 | `scripts/vfx/vfx_kit.gd`, `shaders/vfx/uber_particle_body.gdshaderinc:137–143` | Ember'ın bildirilen ayak izi shader'ın gerçek gerilmiş köşe zarfından küçük olabiliyor. Küçük alanlarda bırakılan hareket payı sıfıra inse bile kartın kendi boyutu alanı aşabiliyor. |
| P1 | `tools/vfx/vfx_v2_shot.gd:84–106,192–208` | Geçersiz seçim, başarısız dosya yazımı ve sıfır emisyon çıkış 0 alıyor. Nominal yaşlar adım adım yuvarlandığı için manifestteki zaman gerçek zamanı göstermiyor. |
| P1 | `scripts/combat.gd:905,934,960` | Atışın kritik anlık kaydı doğrudan VFX bayrağı olarak kullanılıyor. Kritik çarpanına uygun olmayan graft, aynı atış bağlamını taşıdığı için kritik gibi yanıyor. Kalkanın tamamen emdiği bir gerçek kritik ise işaretsiz kalıyor. |
| P1 | `scripts/vfx/vfx_kit.gd:909–943,959–966` | Materyal anahtarı tint, dissolve miktarı, ramp kayması ve rim glow gibi değerleri kapsamıyor. Ortak ramp kullanan iki element veya iki ayrı tarif ilk yaratılan materyalin görünüşünü paylaşabiliyor. Kritik yıldızın beyaz ramp'ı ayrıca elementin sıcak tonuyla çarpılıyor. |
| P1 | `scripts/vfx/vfx_kit.gd:230–241,380–412` | Low/medium'a geçiş mevcut distortion düğümlerini bırakıyor. G1'in hemen ardından aynı noktaya gelen G5 etki birleşmesinde üst katmanları kaybediyor. |
| P1 | `tests/visual/vfx_showcase.gd:99–106` | Taban vitrin sahnesi sandbox kipini ilk iki kareden sonra açıyor. İlk karşılaşma girişi arada eylem kilidini alınca kuleler kurulamadı, katalogdan dört socket vakası düştü ve assert başsız süreci zaman aşımına bıraktı. |
| P2 | `scripts/vfx.gd:1359–1365,1477–1480` | Birleştirilmiş hasar sayılarında kritik işareti, renk ve boyut değişikliği görevin görsel tasarımında yok. Karışık hasarın tamamı kritik görünür. |
| P2 | `shaders/vfx/uber_particle_body.gdshaderinc:23,217–229`, `scripts/vfx/vfx_kit.gd:270–273` | Her uber materyali derinlik örnekleyicisini taşıyor ve sona eren bütün önbellek materyallerine de simülasyon saati yazılıyor. Yalnız etkin ve derinlik isteyen materyaller bu işi yapmalı. |
| P2 | `scripts/vfx/vfx_kit.gd:1294–1302,1406–1410` | Yoğun efekt havuzunda her sona eren animasyon için kayıt dizi içinde yeniden aranıp siliniyor. Daha fazla katman aynı karede sona erdiğinde bu tarama yükü büyüyor. |
| P2 | `shaders/vfx/screen_distort_ring.gdshader:45–48` | Yer diskindeki radyal yön doğrudan ekran UV'sine ekleniyor. Kamera Q/E ile döndüğünde yön ekrandaki halkayla birlikte dönmüyor. Opak ekran örneği saydam darbe katmanlarından sonra çizilince bu katmanları yeniden örtebiliyor. |
| P2 | `scripts/vfx/vfx_monitor.gd:157–158`, `tools/vfx/vfx_v2_shot.gd:164–174` | Doğuş için iki aynı uygulama var. Ölüm ve boss doğuşu çekimleri gerçek boss modeli ve ölüm cephesini kullanmadığından üretim davranışıyla sapabiliyor. |
| P2 | `scripts/combat_statuses.gd:124`, `scripts/summon_runtime.gd:98` | Buz novasının ve Golem Slam'in gerçek alanı var ancak görünüm her seviyede varsayılan G1 olarak çalışıyor. |
| P2 | `tests/fixtures/phase2_interactions.gd:116`, `tests/test_phase2_shield_events.gd:129,147` | Yeni kritik VFX parametresini gerçek melee/alan tespitiyle bağlarken test sahteleri de uyumlu olmalı. Faz 2 kalkan testindeki Combat alt sınıfı farklı imzayla derlenemiyor. |
| P2 | `tests/test_skill_tree_layout.gd:57` | Taban kopyasındaki Türkçe test açıklaması yüzde işaretlerini format karakteri olarak yorumlatıyor. Koşul geçmesine rağmen motor hata kaydı yazıyor ve kabul sarmalayıcısı grup çıkışını 1 yapıyor. |
| P3 | `tests/artifacts/visual_v1/baseline/`, `production/specs/voxel_scale.json` | Kopyalama başlangıcında kabulün beklediği proje referansları yok. Kaynak ağaçtaki aynılar yerel kabul için geri kondu. |

## Lisans sınırı

Yamaya eklenen 7 GLB ve 35 PNG, bu işin Python üreticilerinden yeniden oluşturuldu. Üreticiler, PNG renk rampaları için RuneCraft stil verisini okuyor. Gatekeeper derleme veya export dosyalarından bir mesh, doku veya shader aktarımı tespit edilmedi. Daha önce mevcut Unity mesh dönüştürücüsü teslim kapsamına girmedi.

## Claude incelemesine açık görsel noktalar

- Shader çıktısının stüdyo ve oyun yakınlaştırmasında okunabilirliği, HDR/tonemapping, G5 distortion yoğunluğu ve opak ekran örneğinin saydam efektler üzerindeki etkisi renderer çekimiyle değerlendirilmeli.
- Şampiyon ölümü mevcut durum temalı ölüm katmanlarına dissolve bulutunu ekliyor. Efekt katmanlarının yeniden düzenlenmesi ve motion-vector atlası ile ayrı efekt tasarımı, Claude kararı gerektirir.