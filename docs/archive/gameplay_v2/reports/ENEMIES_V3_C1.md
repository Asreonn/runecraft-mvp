> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/ENEMIES_V3_C1.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# ENEMIES-V3 — devam ve inceleme raporu

Tarih: 4 Aralık 2026. Kapsam: `TASK.md` ve 4 Aralık NOTE. Karşılaştırma tabanı değiştirilmemiş `repo_base/`; uygulama yalnız `repo/` içinde. Birleştirme ve commit yapılmadı.

## Uygulanan kapsam

- Onaylı §8 tablosunun 10 yeni türü (çocuklar/çağrılar dahil), GLB bağlantıları ve güç değerleri Godot ve Python'a bağlandı. Tüm mevcut ANIM profilleri ve MultiMesh çizim hattı korundu. Dört kamp komutanı kendi modelini ve EN/TR adını kullanır; klasik boss Baron Blackthorn olarak kalır.
- Veri anahtarlı ölüm çocukları, süreli çağırma/durma, ölüm alanı, kule saldırı yavaşlatma, kule durdurma, ilk gerçek hasarda tek hızlanma ve ölüm portalı tamamlandı. Tür adına özel davranış dalları kaldırıldı. Davranış alt parametreleri mevcut `scaling` sözleşmesiyle ölçeklenebilir.
- Çocuklar ebeveynin rotasını/kampını kullanır; can ve hız çarpanları ölüm davranışının verisinden gelir. Yeni aktörler devam eden şerit indeksine kaydolur. İki ölüm nesli 2 Mudling + 4 Mudlet üretir; yinelenen ölüm bildirimi tekrar üretmez. Çocuklar ve Rattle taş vermez.
- Mortimer her 6 saniyede çağırmaya başlar, 1 saniye durup 2 Rattle üretir. Donma/sersemleme sırasında etkin çağrı ilerlemez; kaçırılan dönemler topluca boşaltılmaz. Ölüm/kaçış sonrasında çağrı yapılmaz.
- Agnes `blessed`, Tobias `marching`: 2 karo sürekli aura, kaynak başına 0,5 saniye sürme; her parametrenin en güçlüsü uygulanır. Yenilenme de sürme süresince çalışır, zehir ve oyuncu Supporter iyileşme kesintisini dikkate alır. Eski pulse ve eski mage haste aurası canlı tür verisinden kaldırıldı; özel/legacy aura test sözleşmesi korundu.
- Piper saldırı ve şarj saatlerini yavaşlatır; yavaşlama golem hareketini, çağrı ömrünü veya tuzak ömrünü uzatmaz. Clockwright durma süresince kule saldırısı/şarjını durdurur. Oyuncu Supporter gövdeleri bu iki saldırı debuff'ından etkilenmez; mevcut Supporter hesaplamaları korunur.
- Portal, sıradan yürüyüşü IN'de keser ve aynı rotadaki OUT'a tam yerleştirir. Şerit/çekirdek indeksleri ve uç nokta alan üyeliği güncellenir. Aradaki yol yürünmüş sayılmaz: kanama, yol yenilenmesi, ara alan geçişleri ve komşuları itme oluşturmaz. Her portal her aktörü bir kez taşır. OUT kale kaçış sınırından önce tutulur; portalın kendisi hasar/kaçış üretmez. Hedef alandaki olağan üyelik olayları korunur.
- Director: S sınırı **farklı tür** sayısıdır; biyom 1'de bir, sonraki biyomlarda iki. Çoklu kamplar aynı dalga için bu kümeyi paylaşır. S/A gücü, komutan ve zorunlu eskortlar dahil gerçek dalga gücünün en çok %35'idir. İlk dalga/biyom kapıları, zorunlu öğretme satırlarına da uygulanır.
- EN/TR adları ve mekanik açıklamalarının veri parametreleri tamamlandı. Kamp/düşman kartları ve boss HUD'u doğru komutan adını okur; ilk karşılaşma kartı güncel mekanik açıklamasını kullanır. Yerleşim, malzeme, font veya yeni görsel tasarım üretilmedi.

## Önceki çalışanda bulunan ve düzeltilen hatalar

1. Ana oyun hareket döngüsünde bozuk girinti vardı.
2. Davranışlar `scaled_stats` sonucundan okunuyordu fakat o sonuçta davranış alanları yoktu; yeni mekanikler hiç çalışmıyordu.
3. `data/rune_mechanics_v1.json`, yeni DEFAULT_TYPES değerlerini eski can/zırh/kalkan/taş/aura değerleriyle eziyordu. Onaylı temel değerler canlı spec'e de işlendi. Mevcut türlerin ölçek eğrileri ve komutanların eski gerçek değerleri korundu; boss'un canlı %25 zırhı değiştirilmedi. Bu bir denge araştırması/tuning turu değildir.
4. Portalın `force_advance`/hareket-sonrası yolu atlanan mesafeye kanama hasarı uyguluyordu. Artık uç nokta yerleştirmesi kullanır.
5. Çocuklar ebeveyn şeridini körlemesine kopyalıyor, devam eden indekslere girmiyordu; kalabalıkta yeni aktör kaydı düzeltildi.
6. Aura sürmesinde yenilenme kayboluyor, aura anahtarları testlerle uyuşmuyor ve güç/sürme kaynağı doğru izlenmiyordu.
7. Director S birimlerini sayıyor, sınırı yalnız kamp başına ve hedef bütçeye göre ölçüyordu. Farklı tür/ortak dalga/gerçek güç kuralları düzeltildi.
8. Kayıt doğrulayıcısı yedi eski tür dışındaki görülen türleri reddediyordu; yeni türler ve önceden üretilmiş ordu önbelleği desteklendi.
9. NOTE ikonları bu kopyanın manifestinde/dosyalarında yoktu. Ana ağaçtaki Claude 2D Factory çıktıları ve onaylı status_skin bağlantısı aynen alındı; yeni ikon çizilmedi.
10. `blessed`/`marching` görsel test envanteri ve genel showcase fixtürüne de eklendi; katı yakalama doğrulayıcısı yeni durumları artık kataloğun parçası olarak ister.
11. Python gerçek poison kayıtları string anahtar taşırken eski yardımcı yalnız tuple anahtar okuyordu; zehir iyileşme baskısı her iki biçimde çalışır.

## Kayıt uyumluluğu

Kayıt sürümü artırılmadı. Eski tür kimlikleri, kuleler, eşyalar, para ve kamp ilerlemesi korunur. Yeni/önceden oluşturulmamış dalgalar yeni bileşimleri kullanır. Oluşturulmuş gelecek dalgalar `camps.wave_armies` içinde saklanır; JSON anahtarları yüklenirken normalleştirilir, aynı kamp salımı sürüyorsa kompozisyon değişikliğinde yeniden çekilmez. Bu isteğe bağlı alanı olmayan eski kayıtlar yüklenir. Görülen yeni türler doğrulanır. Dalga içi geçici düşmanlar, alanlar ve portallar mevcut dalgalar-arası kayıt sözleşmesi gereği saklanmaz; run temizliğinde kaldırılır.

## NOTE / görsel kaynaklar

Düşman durum kimlikleri tam olarak `blessed`, `marching`; onaylı ikonlar `icon.ui.st_blessed`, `icon.ui.st_marching`. Kule durum sorgusunun ikon kimlikleri `icon.ui.st_stopped`, `icon.ui.st_slowed_fire`. 1× ve 2× dosyalar kaynak manifest SHA-256 değerleriyle doğrulandı: `docs/reports/ENEMIES_V3_ASSET_RECEIPT.json`.

Aura halkaları, altın mote, yağ zemini, portal çifti, saat halkası, cast cue ve split burst TASK §7 uyarınca Neon'un VFX işidir. Bu rapor bunları yapılmış/izlenmiş saymaz. Yeni düşmanların ve komutanların kart portreleri için mevcut Factory yayınlarının tamamlanması ve Claude'un görsel kabulü gerekebilir; ad hoc portre üretilmedi. Aynı anda birden fazla komutan varken tek boss-tür ipucunun hangi komutanı göstermesi gerektiği açık sunum sorusudur; bireysel düşman kartı gerçek aktör adını kullanır.

## Son doğrulama

| Kontrol | Sonuç | Kanıt / sınır |
| --- | --- | --- |
| Yeni Godot testleri | **PASS: 55/55 kontrol** | `test_enemies_v3.gd` 37/37, `test_enemies_v3_director.gd` 17/17, keşif kontrolü 1/1. `repo/tests/artifacts/bg/enemies-v3-acceptance.log`. |
| Tam `bash tests/python/run.sh` | **580 PASS, 4 SKIP, 0 FAIL** | Unittest toplamı 584; yeni Enemies V3 testleri 23/23 ve atlama yok. Son komut akışı başarıyla `STAGE_SANDBOX` aşamasına geçti. `repo/tests/artifacts/bg/enemies-v3-rest-acceptance.log`. |
| Gerçek Godot → Python eşliği | **PASS** | 17 tür × 3 dalga × 2 harita = 102 canlı stat/davranış verisi; 48 director ordu çıktısı. `repo/tests/artifacts/enemies-v3-parity.json`. |
| Derleyici eşliği | **PASS: 3998/3998** | 3098 normal + 219 picked + 31 test-field + 650 Wind directed. Ek picked graft-mode: 635 tarif, 0 hata. |
| Monotonluk | **PASS** | 462 ekleme; %2 üzeri düşüş 0, en kötü %0,00. |
| Import önbelleği | **PASS, rc=0** | `bash tools/import_check.sh`, başsız ve kilitli. Eksik üçüncü taraf `VFXEmitterBB` sınıf önbelleği hazırlandı. `repo/tests/artifacts/bg/enemies-v3-import-cache.log`. |
| Tek geçerli karma sandbox sonucu | **PASS, rc=0** | `SANDBOX_RESULT_OK`; gerçek veri aşağıda. `repo/tests/artifacts/enemies-v3-sandbox.json`, `repo/tests/artifacts/bg/enemies-v3-sandbox-final.log`. |
| GPU / rendered / tam Godot paketi | **NOT TESTED** | TASK uyarınca Claude'un birleştirme kapısı. |

Python'daki dört atlama mevcut kanıt fixtürleriyle ilgilidir: native camp contract, gerçek CLI craft replay (`RUNECRAFT_CRAFT15_EVIDENCE`), gerçek terminal-metrics smoke kanıtı ve Claude round6 GPU kanıtı. Bunlar PASS diye sayılmadı. Python loglarında taban kopyada da bulunan `meta_registry_v1.json` dosyasının kapatılmamasına ilişkin `ResourceWarning` var; Enemies V3 davranış hatası değil.

Sandbox tanımı: `repo/tests/fixtures/enemies_v3_mixed.json`; aynı tanım, 24 saniyelik süre, 24 temel can, hız çarpanı 0,5; Stone G3 + Blood G2. Ölçülen süre **23,95 s**, ana akıştan kabul edilen düşman **7**, ölümden üretilen çocuk **6**, öldürme **12**, kaçak **0**, sonda canlı **1**. `spawned` alanı yalnız ana akış salımlarını sayar; çocuklar bu sayıya dahil değildir. Gerçek çıkarılan can **106,3**, gerçek DPS **4,44**; brüt hasar **153,3**, brüt DPS **6,40**. Ortalama canlı **2,73**, ortalama açıklık **0,24 karo**. Ölüm portalı **1**, portal aktarımı **4**, yağ ölüm alanı **1**, bölünme çocuğu **6**, kule durdurma nabzı **1**.

Akışa giren ilk yedi kök tür yeni ana düşmanlardır. Çağrı ve ilk-hit hızlanma olayı bu kısa savaşın sayaçlarında görülmedi; bu davranışların kabulü birim testlerine dayanır. Agnes/Tobias'ın akıştaki sonraki salımları bu kısa koşuda kabul edilmedi; aura kabulü de birim testlerindedir. Sonuca göre hiçbir sayı ayarlanmadı.

İlk sandbox denemesi VFX paketinin global sınıf önbelleği olmadığı için parse hatası verdi; sonucu geçerli sayılmadı. Import sonrası **aynı deney** yeniden çalıştırıldı ve tek geçerli sonuç alındı. Son sandbox'ta **0 script/engine hatası**, üçüncü taraf projectile sahnesinin eski UID'leri yerine doğru metin yollarını kullanan **5 uyarı** var. Vendor sahneleri değiştirilmedi; bu uyarılar rapordan saklanmadı.


Çalışırken bot/ölçüm/capture turu yapılmadı. Son kabul aşamasında ilk Godot çağrısı önceki testlerdeki tür çıkarım hatalarını yakaladı; düzeltildi. Sonraki kontrol Godot JSON fixtürünün varsayılan anahtar sıralamasının ağırlık sırasını değiştirip Python karşılaştırmasını bozduğunu gösterdi; fixtür özgün sıralamayla yazılıyor. Üretim RNG'si bunun için değiştirilmedi. Önceki başarısız loglar `tests/artifacts/enemies-v3-initial-check.log`, `enemies-v3-fixture-order-check.log` ve `enemies-v3-vfx-catalog-check.log` içinde saklandı. Tam Python koşusunun yakaladığı VFX envanter eksiği de düzeltildi; yakalama doğrulayıcısı gevşetilmedi. Bu test düzeltmeleri sırasında sandbox başlatılmadı; daha sonra önbellek hatası veren teknik deneme ve import sonrası geçerli koşu yukarıda ayrı raporlandı.

## Sınırlar ve devir

- Python 1B rota eksenini modeller; Godot fiziksel şeritleri, dünya uzaklığını ve oyuncu Supporter motorunu ayrıca uygular. Python'da render/animasyon yoktur. Classic ve network Godot rotalarının kaçış marjları farklıdır; Python kendi rota sonunu kullanır. Bu mevcut runtime/reference ayrımıdır.
- §8 güç/istatistik değerleri tasarımın denenmemiş başlangıç değerleridir. Bu çalışma, zorluk/biyom dengesi veya FPS kabulü iddia etmez; sandbox raporlama amaçlıdır.
- Tam Godot paketi, rendered/GPU, layout kontrolü ve klasör değişimi yapılmadı. Import kontrolü yalnız eksik yerel sınıf önbelleğini hazırlamak için çalıştırıldı ve geçti. TASK'ın son kısa kontrol seti ve ortak başsız/kilit kuralı uygulandı. Claude birleştirmede tam kabulü ve UI_RULES §6 yakalama denetimini yapmalıdır. Bu görev için GPU kapısı DONE'u engellemez.
- Diff, `repo_base` → `repo` farkının tamamıdır; `.godot`, `artifacts` ve `__pycache__` dışarıda. Önceki çalışanın doğru değişiklikleri de dahildir. PNG'ler yeniden üretim gerektirmeyen binary patch olarak dahildir. Kullanıcı/approved voxel kaynaklarına dokunulmadı.

## Teslim

`REPORT.md`, `enemies_v3.diff`, `STATUS` (`DONE`) task klasöründedir. Diff yeni üç Godot scriptinin motorca üretilen UID dosyalarını da içerir. PNG binary payloadları dahil bütün yama bağımsız olarak taban dosyalara uygulanıp sonuçların repo dosyalarıyla bayt eşliği doğrulanır; doğrulama fişi `repo/tests/artifacts/enemies-v3-diff-verification.json` içindedir.