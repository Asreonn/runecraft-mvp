> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/SUMMON_DECAY_C1.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# SUMMON-DECAY — C1 teslim raporu

Tarih: 4 Aralık 2026. **STATUS: DONE.** Tasarım kaynağı: `TASK.md` (Claude).
Çalışma yalnız `repo/` kopyasında yapıldı; `repo_base/` kaynakları değiştirilmedi. Commit/push yok.

## Uygulanan kararlar

- Golem/kovan sabit `left` ömrü yerine tek HP havuzundan yıpranır: saniyede
  `max_hp / (life × summon_decay.stretch)`. Tek spec `data/rune_mechanics_v1.json`:
  `stretch = 1.6`, `hive_hp = 100`. Spec üreticisi de güncellendi.
- Golem mevcut dalga/harita ölçekli savunma canını korur; düşman teması aynı havuzdan düşer.
  Zırh ve koruma pasif yıpranmayı azaltmaz; yıpranma savunma aşılarını veya hasar flaşını tetiklemez.
- Yerli çağrı 0 HP'de mevcut unsummon/ended temizliğiyle kalkar; kule mevcut menzil ve
  bekleme kuralıyla 1,5 sn sonra tam canla yeniden çağırabilir. Hedef yokken veya kule durdurulmuşken
  de HP yıpranır. Kovan ölünce bütün böcekleri kaldırılır.
- Olayla doğan çağrılar aynı HP modelini kullanır; kendiliğinden yeniden doğmaz.
  Olay başına çağrı, basınç katsayıları, kotalar, böcek sayıları ve bütün kovan yetenekleri korunur.
  Volkan/meteor ve yardımcı böceğin mevcut yaşam döngüsü korunur.
- Her golem/kovan mevcut `vfx.summon_health` görünümünü kullanır. Kalabalık kademesinin model
  düğümü bulunmadığından bu kademede yalnız mevcut HP göstergesini taşıyan bir Node3D eklenir;
  birimle taşınır ve ölüm/sahip temizliğinde serbest bırakılır. Tam model bütçesini tüketmez.
- Python referansı aynı HP, ölüm, yerli yeniden doğuş modelini uygular. Mevcut Godot hücre geometrisi /
  tempo katmanı ile Python'ın 1-B referansı arasındaki belgeli farklar korunur.
- EN/TR yetenek ve kısa açıklamalar, mini metinleri ve op metinleri `{decay_s}` kullanır;
  değer çalışma anında `life × stretch` ile hesaplanır. Locale üreticisi eşlenmiştir.

Hesaplanan hasarsız G5 süreleri: golem **15 → 24 sn**, kovan **16 → 25,6 sn**.
Bunlar hasar altındaki yaşam garantisi veya ölçülmüş ortalama değildir.

## Kabul sonuçları

| Kontrol | Durum | Sonuç / kanıt |
| --- | --- | --- |
| İstenen Godot alt kümesi | PASS | **562/562**; `repo/tests/artifacts/bg/summon-decay-godot-final.log` |
| Yeni yaşam döngüsü testleri | PASS | **146/146**, `test_summon_decay.gd` |
| Kalabalık gösterge/temizlik testleri | PASS | **52/52**, `test_summon_crowd.gd` |
| Python paketi | PASS | **602 test: 597 PASS, 5 SKIP, 0 FAIL**, 52 unittest grubu; `repo/tests/artifacts/bg/summon-decay-python-accept.log` |
| Yeni Python yıpranma testleri | PASS | **7/7**; `repo/tests/artifacts/python-summon-decay.log` |
| Godot ↔ Python çalışma zamanı | PASS | **15/15 örnek**: yerli G1–G5, mini seçilmiş/eski paket, temas + yıpranma; `repo/tests/artifacts/summon_decay/runtime-parity.json` |
| Derleyici paritesi | PASS | **3.098 + 219 + 31 + 650 = 3.998/3.998** |
| Seçilmiş aşı modları | PASS | **635/635**, 0 hata |
| Mekanik kontroller | PASS | **203/203** |
| Monotonluk | PASS | **462 ekleme**, %2'yi aşan 0 düşüş |
| Python'ın çağırdığı eser Godot kontrolleri | PASS | **1.291/1.291**, yeni HP sözleşmesi dahil; `repo/tests/artifacts/artifact-parity-refresh.log` |
| Spec / EN–TR üretici kontrolü | PASS | `build_spec.py --check`, `locale_vnext.py --check` |
| GDScript statik denetimi | PASS | **0 hata**, 53 uyarı (başlangıçta 56); `repo/tests/artifacts/summon_decay/lint-after.json` |
| Sandbox | PASS | Aşağıdaki tek A/B turu, **6/6** geçerli gerçek oyun sonucu |
| Diff kuru uygulama | PASS | `patch --dry-run --reverse -p1`; `repo/tests/artifacts/summon_decay/patch-check.log` |
| Yerleşim doğrulaması | NOT TESTED | `verify_layout.py` doğrulama başlamadan durdu: `production/specs/asset_manifest.json` hem repo hem repo_base içinde yok |
| GPU / rendered / ekran görüntüsü denetimi | NOT TESTED | Görev gereği GPU kullanılmadı; Claude birleştirme kapısı |
| Tam Godot / editor import kabulü | NOT TESTED | TASK.md gereği tam kabul Claude'un birleştirme aşamasında |

Son Godot alt kümesi: crafting_v3_minis 28/28, field_events 47/47, golem_defense 61/61,
meteor_graft 36/36, summon_crowd 52/52, summon_decay 146/146, summons 191/191;
ayrıca 1 koşucu keşif kontrolü = 562/562.

Python'ın 5 SKIP nedeni: yerli kamp sözleşmesi kanıtı, Enemies V3 Godot örneği,
Craft15 gerçek tekrar kanıtı, Phase15 gerçek smoke kanıtı ve Claude round6 GPU kanıtı yokluğu.
Bunlar yeni summon çalışma zamanı paritesini kapsamıyor; o kontrol bu koşuda gerçekten geçti.
Mevcut Python `meta_registry_v1.json` açık dosya ResourceWarning uyarıları korundu.

İlk Python kabul denemelerinde kaldırılmış `left` alanını kullanan iki eski test tespit edildi:
mini kovanı sona erdirme ve L03 yerli çağrı ömrü. Testler HP sözleşmesine çevrildi;
golemin hasarsız yaşam beklentisi 1,6 kat süreye güncellendi. Son tam Python koşusu yeşil.

## Tek son A/B sandbox turu

Araç: `python3 tools/summon_decay_bench.py --baseline ../repo_base`.
Başlangıç kaynakları salt okunur kopyalanıp `repo/tests/artifacts/summon_decay/bench/baseline_project/`
içinde çalıştırıldı; yeni kaynaklara geçici yama uygulanmadı. Tarifler birbirinden bağımsız;
her tarif için önce/sonra birer koşu, toplam 6 koşu. Çalışma sırasında ölçüm veya ayar turları yapılmadı.

Koşullar: classic, tohum 3, tek kule (yol mesafesi 6), 60 sn simülasyon, 8 sn ısınma,
**52 sn ölçüm penceresi**, hız 1, her 0,35 sn normal düşman, 1.500 HP. Gerçek DPS
`damage.real_dps`: overkill hariç gerçekten eksilen HP / ölçüm süresi.
Bütün Godot çağrıları headless, ortak kilit ve sert zaman aşımı altında çalıştı.

| Tarif | Önce gerçek DPS | Sonra gerçek DPS | Değişim | Öldürme önce → sonra |
| --- | ---: | ---: | ---: | ---: |
| `golem5` | 253,07 | 241,49 | -4.58% | 3 → 3 |
| `hive5` | 110,85 | 135,23 | +21.99% | 7 → 10 |
| `electric5{chain:[golem5:golem_punch]}` | 1231,60 | 1289,95 | +4.74% | 52 → 57 |

Ham sonuçlar, girişler ve kaynak SHA-256'ları:
[`repo/tests/artifacts/summon_decay/bench/summary.json`](repo/tests/artifacts/summon_decay/bench/summary.json).
Altı sonuç da `SANDBOX_RESULT_OK`, 52 sn ölçüm ve pozitif gerçek hasar içerir;
0 script/engine hatası. Elektrik tarifinin iki koşusunda mevcut VFX UID → metin yolu
uyarıları vardır; paket veya kaynak görsel değiştirilmedi.

Bu tek tohum/pencere ölçümüdür; genel denge kanıtı değildir. Golem DPS'i bir miktar düşmüş,
kovan ve elektrik–golem DPS'i artmıştır; istenmeyen ek denge ayarı yapılmadı.

## Kayıt, sanat ve birleştirme sınırları

Kayıt sürümü değişmedi: çağrılar geçici; tarifler ve eşyalar mevcut biçimde kalır,
yüklemede yeni çağrı tam HP ile doğar. Mevcut golem kayıt/yükleme kontrolü geçti.
Yeni sanat gerekmiyor; onaylı modeller, fabrika kaynakları ve kullanıcı voxel dosyaları değiştirilmedi.
Açık mekanik/tasarım sorusu yok. Mevcut barın GPU'daki okunurluğu, kalabalık HP taşıyıcılarının
render maliyeti ve UI kurallarıyla görsel kabulü Claude'a bırakıldı; bu görev bunları ölçmedi.

Teslim: `REPORT.md`, `summon_decay.diff` (24 kaynak/veri/test/araç/belge dosyası;
`a/`–`b/` başlıkları, zaman damgası yok; `.godot`, `tests/artifacts`, `__pycache__` hariç), `STATUS`.
Claude inceleyip birleştirmeden çalışma kopyası silinmedi.