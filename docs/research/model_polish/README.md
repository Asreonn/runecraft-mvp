# Model polish — 2026-11-03, Codex c2

164 sevk edilen GLB Python/CPU ile denetlendi. Üç üretici kusuru düzeltildi:
kale köşe mazgalındaki yarım bloklar, golem omuzlarının eksik açık tonu ve
meteorun kapalı 2×2×2 iç oyuğu. Runtime üçgen toplamı **116900 → 116824**.
Ölçek, pivot ve model sınırları korundu; onaylı kule ve kaynaklara dokunulmadı.

| Model | Düzeltme ve yakın plan |
|---|---|
| castle | [Önce/sonra ve köşe mazgalı](before_after_units.png) |
| golem | [Önce/sonra ve omuz plakası](before_after_summons.png) |
| meteor_rock | [Aynı dış görünüm, kesitte kapalı boşluğun giderilmesi](before_after_meteor.png) |

Denetim: [önce](audit_before.json), [sonra](audit.json),
[korunan dosyalar ve SHA-256 envanteri](scope.json), [ikili dosya listesi](binary_changes.md).
Açıklanmamış bayrak **0**; bilerek korunan 184 uyarı `tools/model_audit_review.json`
içinde değerleriyle eşleştirilir. Yeni değerler otomatik aklanmaz.

Tüm modeller için pitch 45°, yaw 45°/225° CPU yüz boyama sayfaları:
[karolar](before_tiles.png), [dekorlar](before_props.png), [rünler](before_runes.png),
[birimler önce](before_units.png) / [sonra](after_units.png),
[çağrılar önce](before_summons.png) / [sonra](after_summons.png).
Değişmeyen karolar/dekorlar/rünler için önce sayfası güncel geometriyle aynıdır.

Dört köşe yönünün yakın planları:
[kale önce](before_detail_castle.png) / [sonra](after_detail_castle.png),
[golem önce](before_detail_golem.png) / [sonra](after_detail_golem.png),
[meteor](before_detail_meteor_rock.png), [onaylı kule](before_detail_tower.png),
[tüccar sandığı](before_detail_deco_crate.png), [küp ağaç](before_detail_deco_tree_cubes_b.png),
[rün G3](before_detail_ates_g3.png), [rün G5](before_detail_ates_g5.png).

`tools/model_audit.py` motor kullanmaz. Kaynak sahne dönüşümlerini ve boş katmanları
okur, her GLB yüzünü 0.04 birim hücrelerde VOX ile karşılaştırır; bileşen, kapalı
boşluk, palet, normal/yön, dikiş, pivot ve derece ailesini ölçer. CPU resimleri
ışıklandırma, animasyon veya gerçek oyun kabulü değildir.

Son varlıklarla headless testler **5214/5214** geçti; Python paketleri de geçti.
`tools/import_check.sh` sandbox editor TCP soketi (`ERR_CANT_CREATE`) nedeniyle
**exit 1**: host kapısı açıktır. GPU/gamescope/rendered çalıştırılmadı.
Godot yüz denetimi 164 dosya / 0 iç çakışma bildirdi, 23 eski yüzeyi atladı;
Python karşılaştırması 164/164 dosyayı atlamadan tamamladı.

Üretim: `production/exports/model_polish_manifest.json` nihai v3 kale / v8
çağrı kaynaklarını ve hash makbuzlarını gösterir. v6, bu görevde daha önce
üretilmiş golem makbuzudur; runtime manifesti v8'i kullanır. Eski exportların
üzerine yazılmadı. Yeniden üretim için `tools/model_polish_generate.py` başlığını
izleyip yeni sürüm adları seçin. Motor komutları ortak kilit + timeout + nice
ile tek tek çalıştırılmalıdır. `--best-cover`, mevcut optimizer'ın isteğe bağlı
sekiz tarama yönünü karşılaştırmasıdır; varsayılan davranış korunur.
