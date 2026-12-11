> ARCHIVED 2026-12-11: moved from `docs/reports/agents/QOL_R_C1_REPORT.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# QOL-R · C1 incelemesi

Durum: C2 anlık görüntüsünde kırmızı koşu ve ilk tam Godot koşusu tamamlandı. Son düzeltmeler uygulandı. Sandbox doğrulandı. Tam Python ve son hedefli Godot tekrarı sürüyor. İnceleme, `repo_base/` ile 16:15 C2 anlık görüntüsünü karşılaştırır. N8 C2 kapsamındadır.

## Bulgular ve düzeltmeler

| Madde | Bulgu, tekrar ve sonuç |
| --- | --- |
| N2 | `scripts/locale/en.json:1330` ve Türkçe karşılığı, C02 için hangi tüccar ürünlerinin istisna olduğunu söylemiyordu. Bir Eser Bekçisi teklifi ile diğer stokları karşılaştırınca istisna `scripts/merchants.gd:510` satırında açık. İki dilde bekçi istisnası yazıldı. |
| N2 | `scripts/artifacts.gd:263` ilk kuleyi eser edinilmeden önce kurunca C03 bonusunun o haritada alınamadığını gösteriyor. Satınca başka kuleye de geçmez. İki metin ve iki dil bu koşulu söylüyor. `scripts/artifacts.gd:282` yalnız R01 eldeyken patronu sayıyor, kısa metinler de bu koşulu söylüyor. C2'nin 126 satırlık eski/yeni metin tablosu `C2_REPORT_SNAPSHOT.md#n2--eser-metinleri` içinde. |
| N2 | `scripts/locale/en.json:1358,1764` ve Türkçe karşılıkları, R07 kısa metninde aynı hedef şartını, XUP06 kısa metninde tekrar yayılmama şartını ve XUC07 için aramanın mesafesini eksik bırakıyordu. İki kısa açıklama tamamlandı. XUC07'nin mevcut 1,5 kare değeri kayıt defterinde parametreye taşındı ve iki çalıştırıcı aynı değeri okuyor. Özel küçük yarıçap testi eski Python kodunda hedefi yine değiştiriyordu. Yamadan sonra hedef aralığın dışında kalıyor. |
| N2 | `ui/i18n.gd:44` C2 kataloğu mekanikten bağımsız önbelleğe alıyordu. `tests/test_d3_tooltips.gd:46` canlı C04 ödülünü 17 yapınca hem EN hem TR açıklama eski sayıyı yazdı. Çözüm, bütün eser yer tutucularını canlı katalogdan okumak. Açıklama ve kısa metin için iki dilli regresyon eklendi. |
| N4 | `ui/hud.gd:139,554`, `ui/hud_status.gd:417`, `ui/hud_run_meta.gd:160`, `ui/hud_tooltip.gd:113`. SceneTree duraklatılıp motor 0,05× yapılınca HUD kıvılcımları, bildirim kapanışı ve diğer geçişler donuyor veya yavaşlıyor. HUD gerçek zamanla ilerliyor, tween'ler duraklamadan ve hızdan bağımsız çalışıyor. Toast süresi `scripts/game.gd:139` içinde monoton saatten geliyor. Oyun adımı ve savaş VFX saati mevcut duraklama koşullarını kullanıyor. |
| N4/N13 | `scripts/tower.gd:135` gövde inşa sırasında değiştirildiğinde önceki küme ağaçta bir kare daha kalıyor ve yeni küme `VoxelBuild` adını alamıyordu. Önceki küme hemen ayrılıyor. `tests/test_voxel_build.gd:42` yeni görsel kökteki doğru kümeyi ve eski kümenin ayrılmasını denetliyor. |
| N5 | `scripts/combat.gd:842`, `scripts/enemy.gd:440,639`. Vuruş önce kalkanı tüketir, fazlası cana geçer. Kalkanı kıran teslimatın durum ve itiş engeli devam eder. Kalkan kendiliğinden dolmaz ve destek şifası yalnız cana gider. Başlangıç kalkanı 2,4× can ölçeğindedir. C2'nin barı, 80 ms parlaması, tek kırılma yolu ve bağımsız inceleme satırı korunuyor. Gerçek shader/görsel sonuç host kontrolünde. |
| N6 | `data/vfx_styles_v1.json:4844`, `tests/test_vfx_round10.gd:266`. Heal stili 0,26 → 0,156 boyut, 0,40 alfa, toplamsal karışım ve tek yumuşak katman kullanıyor. C2 değişikliği korunuyor. Görsel sonuç host kontrolünde. |
| N9 | `ui/relic_reward.gd:113`. 2 ile kartı aç, aynı teklifi kaydet/yükle veya kayış değişince görünümü yenile. C2 görüntüyü yeniden kurduğunda bütün yüzler kapanıyordu. Tamamlanmış açılışlar `scripts/structures.gd:180` içinde isteğe bağlı `revealed_ids` alanıyla aynı teklif üzerinde tutuluyor. Kaydetme sonrası seçim yeniden yapılır, diğer kartlar kapalı kalır. Eski kayıt alanı olmadan yüklenir. |
| N10 | `ui/reward_fly.gd:382`. Bekleyen ödülün simgesini iniş callback'inden önce kaldır. Canlı ödül HUD'da gizli kalıyordu. Simge ağaçtan ayrılınca teslim kaydı kapatılıp HUD yenileniyor. `scripts/save_system.gd:479` geçici uçuşları yükleme öncesi kapatıyor. |
| N10 | `ui/reward_fly.gd:96`. Aynı rüne armada arka arkaya iki kutsama uygula ve yeni uçuşu önce bitir. Eski uçuş yeni simgeyi gizlemeye devam ediyordu. Yeni teslim, aynı nesnenin eski bekleyen kayıtlarını kapatıyor. |
| N10 | `scripts/structures.gd:649`. Mağaranın son katına önceki kattan ganimet taşı. Torbanın tümü hesaba yazılırken uçuş fişinde yalnızca son katın ganimeti vardı. Son kat fişi teslim edilen bütün torbayı içeriyor. |
| N10 | `scripts/structures.gd:421`, `ui/reward_fly.gd:71`, `ui/hud_armory.gd:147`. Eski kayıttaki gövdeyi mağara torbasından çıkar. Teslimat V2 gövde veriyor fakat rozet eski kimliği aradığı için yuva erken doluyordu. Eşleme ve teslim aynı dönüşümü kullanıyor. Cephanelik sayaçları da gösterilen yuvaları sayıyor. |
| N11 | `scripts/economy.gd:on_wave_cleared`, `tests/test_shop.gd:_wave_rune_prices`. Aynı rünü dört kez al. Dalga başında sayaç 4, bitince 2. Bir alım %50 aşağı yuvarlamada sıfıra iner. Bu davranış `docs/DECISIONS.md` ile uyumlu. |
| N13 | `ui/hud_tower_card.gd:427`. Seçilen kule başlıkta bireysel adı yerine gövdeyi gösteriyordu. Mevcut başlık ve alt satır sırasıyla kule ve gövde adını kullanıyor. Hasar tablosundaki ad ve yalnız görsel kökteki 1,06× hover korunuyor. Kayıtlardaki indeks isteğe bağlı, 60 benzersiz ad iki dilde aynı indekslerle eşleniyor. |
| N13 | Tam Godot koşusunda `tests/test_final_polish.gd:28` kaldırılan altın işareti arıyordu. Test, onaylı 1,06× görsel ölçeği, kule dönüşümünün korunmasını ve hover bittiğinde görsel ölçeğin düzelmesini denetliyor. |
| N14 | `scripts/tower.gd:283,454`. Ana taşa eklenen her görünür donörün %35 boyutlu, 1,6× yarıçaplı, 2,5× hızlı ve %20 koyu bir uydusu var. Kaynak voxel geometrisi ve sürekli yörünge korunuyor. Ekrandaki görünüm ve kalabalık sahne maliyeti Claude'un host incelemesinde. |
| N15 | `scripts/combat.gd:1061,1173`, `rules/python/sim.py:1966,1977`. İki çalışma zamanı da mevcut yığına göre 0,6 üssünü uygulayıp sonra yığın ekliyor. 1,5 saniye simülasyon saatiyle düşüyor. Kalkanlı ve sıfır mesafeli itiş yığın eklemiyor. Dalga arası kayıt canlı düşman tutmuyor. Yarıda alınan teşhis anlık görüntüsü dalgayı baştan başlatıyor. Python iletken iz + su + ateş senaryosu geçti. |

## Eklenen regresyonlar

- `tests/test_artifact_texts.gd` · EN/TR açıklama ve kısa metin yer tutucularının bire bir karşılaştırılması, sayısal şema değerleri ve C02/C03/R01 koşulları.
- `tests/test_vn3_pause.gd` · SceneTree duraklatması ve 0,05× motor ölçeğinde HUD kıvılcımı, bildirim giriş/çıkışı, toast ömrü ve donmuş simülasyon saati.
- `tests/test_boss_relic_reward.gd` · Viewport klavye yolu, flip tamamlanmadan Enter engeli, kısmi açılmış ve eski kayıt yükleme, uçuş düğümü kaldırma, ters bitiş sırası, eski gövde ve atlama.
- `tests/test_meta_craft.gd` ve `tests/python/test_meta_craft.py` · XUC07 arama yarıçapı ayarı, mevcut oyun varsayılanı korunarak.
- `tests/test_shop.gd` · Tek alımın dalga sonunda aşağı yuvarlanması.
- `tests/test_structures.gd` · Son mağara katının fişinde önceki katın taşıdığı ganimet.
- `tests/test_vn3_damage_ui.gd` · Kule başlığı/alt satırı, uydu boyutu/hızı ve rün sökülünce uydu temizliği.
- `tests/test_save.gd` · Ad indeksi bulunmayan seri numarası boşluklu kayıtlar ve yarıda kalan dalgada geçici itiş yığınları.
- `tests/test_phase2_shield_events.gd` · Godot itiş yığını, sınır zamanı, boş itiş/kalkan; kalkan barı oranı, konumu ve parlama süresi.

## Kabul

- Yerleşim denetimi çalıştırıldı. C1 kopyasında 8 hata. `repo_base` ham kopyasında aynı sekize ek olarak oluşturulmamış `tests/artifacts/` dizininden kaynaklanan iki denetim girdisi var. Ortak sekiz hata `work` ve `_build` için eksik `.gdignore`, üç onaylı varlık manifesti uyuşmazlığı, iki eksik VOX kaynak yolu ve eksik kanonik voxel becerisi. C1 çıktısı `repo/tests/artifacts/qol-r/layout.log`, baseline çıktısı `repo/tests/artifacts/qol-r/layout-baseline.json`.
- Hedefli Python kontrolü 6/6. İletken iz senaryosunda 0,6 çarpanı başlangıç noktasını ilk 4,00 s örneğinde geçti ve 12 s sonunda x=10,932 oldu. Dirençsiz 1,0 denetimi başlangıcı geçemedi, x=3,125 konumunda bitti.
- XUC07 Python prova koşusu anlık görüntüde 4/5 (beklenen yarıçap hatası), düzeltmede 5/5.
- Tam Python sırasının Godot çağrısından önceki 13 grubu tamamlandı: 157 vaka, 156 geçti, 1 atlandı. `repo/tests/artifacts/qol-r/python-prefix.log`. Beş ek Python mekanik grubunda 30/30 geçti. Tam Python paketi başladı.
- C2 kaynakları ve C1 regresyonlarıyla Godot kırmızı koşusu: `1392/1418 checks passed`, çıkış 1. 26 beklenen başarısız kontrol yerelleştirme, patron kartı, ödül, HUD saati ve kule kartı açıklarını yeniden üretti. Günlük `repo/tests/artifacts/qol-r/red.log`.
- Yamayla tam Godot koşusu sürerken `test_artifact_texts.gd` 1089/1089 ve `test_boss_relic_reward.gd` 76/76 geçti.
- Godot hedefleri sırasında `test_meta_craft.gd` 51/51, `test_phase2_shield_events.gd` 66/66, `test_save.gd` 213/213 ve `test_shop.gd` 519/519 geçti.
- İlk tam Godot koşusunda N8 kapsamına giren dört kontrol başarısız oldu. `tests/test_economy_v2.gd:31` eski 640 taş tavanını bekliyor. Mevcut 0,85 çarpanı 544 taş veriyor. `tests/test_decor.gd:51` eski fiyatları da içeren tüccar durumunun karmasını üç tohumda bekliyor. QOL-R görev sınırı gereği bu beklentilere ve fiyatlara müdahale edilmedi.
- Tam Godot, ilk koşu: `29841/29863 checks passed`, 165 dosya, çıkış 1. 22 başarısız kontrol: C04 (2), N8 fiyat/karma beklentileri (4), eski spotlight (1), eski inşa düğümü yolu (3) ve eksik görsel baseline (12). İlk sonuç `repo/tests/artifacts/qol-r/godot-full.log`.
- Görsel fixture için ana projenin saklanan `tests/artifacts/visual_v1/baseline/vfx.gd` dosyası kopyaya aynı SHA-256 ile alındı (`c9001119327b52267baf570ff0d464d4c2213938e8ff4424333cd9c5b138161f`). Bu kabul girdisi `tests/artifacts/` altında kalır.
- Sandbox: çıkış 0 ve `SANDBOX_RESULT_OK`. Gerçek JSON ölçümü 52,0 s, 71 doğum, 60 öldürme, 0 kaçış ve 1846,7 gerçek hasar. `repo/tests/artifacts/sandbox-smoke.json`. Dummy renderer kapanışında RID sızıntı tanıları kayıtta, GDScript çalışma hatası yok.
- Editör içe aktarımı taramayı tamamladı, çıkış 1. Sandbox TCP dinleyicisi `_sock == -1` ve `ERR_CANT_CREATE` hataları verdi. `repo/tests/artifacts/import.log` içinde parse hatası yok. Tam içe aktarım ve rendered/GPU kabulü Claude tarafından host üzerinde doğrulanacak.

## Birleştirme

Aşağıdaki liste yalnızca C1 değişikliklerini içerir. Kabul günlükleri ve geçici test dosyaları `repo/tests/artifacts/qol-r/` altında.

- `repo/TODO.md`
- `repo/data/meta/meta_registry_v1.json`
- `repo/rules/python/sim.py`
- `repo/scripts/game.gd`
- `repo/scripts/locale/en.json`
- `repo/scripts/locale/tr.json`
- `repo/scripts/meta/spec_combat.gd`
- `repo/scripts/save_system.gd`
- `repo/scripts/structures.gd`
- `repo/scripts/tower.gd`
- `repo/tests/python/test_meta_craft.py`
- `repo/tests/test_artifact_texts.gd`
- `repo/tests/test_boss_relic_reward.gd`
- `repo/tests/test_final_polish.gd`
- `repo/tests/test_meta_craft.gd`
- `repo/tests/test_phase2_shield_events.gd`
- `repo/tests/test_save.gd`
- `repo/tests/test_shop.gd`
- `repo/tests/test_structures.gd`
- `repo/tests/test_vn3_damage_ui.gd`
- `repo/tests/test_vn3_pause.gd`
- `repo/tests/test_voxel_build.gd`
- `repo/tools/meta/registry_src.py`
- `repo/ui/hud.gd`
- `repo/ui/hud_armory.gd`
- `repo/ui/hud_run_meta.gd`
- `repo/ui/hud_status.gd`
- `repo/ui/hud_tooltip.gd`
- `repo/ui/hud_tower_card.gd`
- `repo/ui/i18n.gd`
- `repo/ui/relic_reward.gd`
- `repo/ui/reward_fly.gd`
