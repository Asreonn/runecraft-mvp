# M09 — alan giriş / çıkış altyapısı

2026-11-02. Çalışma yalnız `work/m09/` içinde; Git işlemi ve commit yapılmadı.

## Kısa özet

Godot ve Python'da alan örneği başına canlı düşman üyeliği, `field_enter` ve
`field_exit` taşıyıcıları eklendi. Yeni rün, UI, yerelleştirme veya mevcut yetenek
bağlantısı eklenmedi. Şartnamedeki bütün mevcut rünler, taşıyıcı ayarları ve bütçe
sayıları öncekiyle aynı; yalnız yeni altyapı tanımları eklendi.

## Tasarım

- Üyelik ilk alan oluşturulmasında, her alan adımında ve hareket/itiş sırasında
  karşılaştırılır. Aynı alanın süre yenilemesi yeni giriş üretmez. Alan sonu,
  ölüm, kaçış ve kaldırma kayıtları temizler; serbest bırakılmış nesneler Godot'ta
  zayıf referanslarla güvenle ayıklanır. Tam oyun sıfırlaması kuyruğu sessizce siler.
- Godot hareket sorgusu hücre kovalarını ve düşmandan alanlara ters indeksi
  kullanır. Normal adımda düşman hücreleri bir kez gruplanır; her alan yalnız kendi
  hücresinin adaylarını ve mevcut üyelerini inceler. Genişletilmiş alanlar mevcut
  yarıçap kontrolünü korur. Python hareketi alan başına yalnız taşınan düşmanı
  inceler; tam üyelik farkı normal alan adımında alınır.
- Gelecekte `CreateGroundField` üreten yeteneğin slotu taşıyıcıyı bildirebilir;
  slot adı serbesttir. Aynı taşıyıcıdaki ayrı slotların `exit_reasons` ve
  `allow_dead` filtreleri birbirini ezmez. Test yetenekleri yalnız testlerdeki
  spec kopyalarında oluşturulur; dağıtılan spec'te yeni yetenek yoktur.
- `budgets.field_reentry_icd_s=1.0`: alan+düşman başına kabul edilmiş girişten
  itibaren ICD. Süre dolmadan yeniden girilen ziyaretin hem giriş hem çıkış yükü
  bastırılır; gerçek üyelik ve gözlem sayacı güncellenir. Alanlar arası ICD yoktur.
- Geri çağrılar oluşturma/itiş/ölümün uygulama bütçesini paylaşır. İç içe alanlar
  bütçeyi yenilemez. Alan olayı `field.gen+1` ile çalışır; sert nesil sınırı ve
  mevcut yayıcı sınırları korunur. Gözlem sayaçları mevcut savaş istatistiğinden
  ayrıdır; mevcut tick yüklerine dokunulmaz.
- Godot hücre hedeflemesi / runtime scale ve Python sürekli yarıçap / ölçeklenmemiş
  referans ayrımı korunur. Karar 19 ve RUNE_MECHANICS taşıyıcı listesi güncellendi.

## Olay / neden tablosu

| Olay / neden | Varsayılan yük |
|---|---|
| `field_enter` | Kabul edilen canlı ziyaret için bir kez |
| `field_exit.walked_out` | Normal çıkışta bir kez |
| `field_exit.pushed_out` | Zorla hareket çıkışında bir kez |
| `field_exit.died` | Kapalı |
| `field_exit.field_expired` | Canlı üyede bir kez |
| `field_exit.despawned` | Kapalı |
| `field_exit.leaked` | Kapalı |
| `field_exit.field_replaced` | Kule başına alan sınırında kaldırma; kapalı |

Varsayılan neden filtresi spec'tedir. Terminal yük için slot hem nedeni seçmeli
hem `allow_dead:true` bildirmelidir. Ceset doğrudan hasar/durum almaz; açık izinli
sekme cesetten başlayabilir. Canlı kaçan/kaldırılan aktör hedef olarak verilmez;
yalnız konumdan çalışan yayılım mümkündür. Hiçbir yol cesedi diriltmez.

## Testler

`timeout 180 bash tests/run.sh`: **2942/2942**, yeni alan dosyası **37/37**.
`timeout 180 bash tests/python/run.sh`: mekanikler **202/202**, v3 **10/10**,
alan **12/12**, monotonluk **403 ekleme / 0 düşüş > %2**,
derleyici **2185/2185**, yalnız test spec'iyle taşıyıcı paritesi **27/27**.
Sonuç satırları değiştirilmeden `TEST_RESULTS.txt` içinde; tam kayıtlar
`runs/godot-final.log`, `runs/python-final.log`.

Kapsam: bir kez giriş/çıkış, sabit üyede tekrar olmaması, yürüyüş, itişle giriş ve
çıkış, ICD'nin iki yükü de bastırması, ölüm, süre bitimi, kaçış, açık ve dünya
listesinden kaldırma, serbest bırakılmış hedef, alan sınırı, eski ICD temizliği,
terminal izinli yayılım, farklı slot filtreleri, bütçe/nesil ve özyineleme sınırı.
Derleyici paritesi test override'ını destekleyecek şekilde genişletildi; yeni
slot metadata'sı da bu paritede karşılaştırılır.

## Önce / sonra sandbox eşitliği

Her iki tarafta `tools/sandbox.sh`, aynı girdiler ve fixed-fps 60 kullanıldı.
Aşağıdaki **5/5 tam JSON byte-birebir**; yalnız seçili istatistikler karşılaştırılmadı.

| Girdi | Sonuç |
|---|---|
| `docs/sandbox/user_combo.json` | Aynı |
| `fire4{fire_trail:[ice2]}` | Aynı |
| `fire5{fire_trail:[electric3]}` | Aynı |
| `volcano5{lava_pool:[blood3]}` | Aynı |
| `blood5` | Aynı |

Önce/sonra JSON ve girdiler `repo/tests/artifacts/m09/`; SHA256 ve byte sayıları
`runs/sandbox-equality.json`. Son durum yeniden çalıştırıldı. Bu kopyanın gerçek
kataloğunda alanlar Ateş izi ve lav havuzudur; ayrı burning-ground, frost-ground veya
blood-trail yeteneği yoktur. Blood G5 negatif kontroldür; olmayan alanlar eklenmedi.

## Performans

`tools/stress_probe.gd --headless`, seed 3, 14 G5 kule, tarif başına 7 düğüm,
dalga 14, hız ×3; 4 sn ısınma + 10 sn örnek. `repo_base` kaynaklarının
`runs/stress_baseline/` kopyası ve son sürüm sırayla üçer kez çalıştırıldı.
Orijinal `repo_base` değiştirilmedi. Her süreç `timeout 30` altında ve somut alt
süreç üzerinden beklendi. Komutlar `runs/measure_cpu.py` içinde.

| Koşu | Önce process ms | Sonra process ms |
|---|---:|---:|
| 1 | 7,85 | 8,00 |
| 2 | 6,80 | 7,86 |
| 3 | 7,69 | 6,82 |
| Ortalama | **7,447** | **7,560** |

Fark **+0,113 ms / +%1,52**; medyan 7,69 → 7,86 ms. Koşular arası dalgalanma
farktan büyüktür; bunu kesin bir hızlanma veya gerileme kanıtı saymıyorum.
Araç FPS sınırında ~145 fps verir; bu GPU FPS ölçümü değildir. Araç duvar saatiyle
örneklediği için en fazla canlı düşman 21–25 arasında değişir; aynı savaş izinin
mikro benchmark'ı değildir. Yalnız üyelik fonksiyonunun izole maliyetini ölçmez.
Ham veriler `runs/stress-serial-*.json`, özet `runs/performance-summary.json`.
İlk, eşzamanlı işler varken alınan ölçümler `repo/tests/artifacts/m09/stress-*.json`
içinde tutuldu; yukarıdaki karşılaştırmada kullanılmadı.

## Riskler ve host kapıları

- GPU yok: `tests/rendered.sh` çalıştırılmadı; Claude host üzerinde çalıştırmalı.
- `tools/import_check.sh` hata döndü: editör TCP soketi sandbox'ta açılamıyor
  (`ERR_CANT_CREATE`). Kayıtta parse/yükleme hatası yok; import kabulü host'ta açık.
- `tools/verify_layout.py` çalıştırıldı fakat verilen kopyada
  `production/specs/asset_manifest.json` yok (repo_base'de de yok); başarılı sayılmadı.
- Linter: 0 hata, 3 mevcut yol uyarısı; başlangıçta 0 hata / 4 uyarı vardı
  (test fixture dizini oluşunca biri kalktı). Görevle yeni uyarı eklenmedi.
- Godot suite ve sandbox kapanışlarında eski Dummy renderer RID/ObjectDB
  tanıları var; değişiklik öncesi sandbox/stres kayıtlarında da görülüyor.
  Suite'in mevcut harness'i yalnız bu hata ailelerini ayırır; beklenmeyen script
  veya motor hatası yok. Save fixture'ındaki bilinen yerleştirme uyarısı korunur.
- Gelecekte çok sayıda genişletilmiş alan, her alanın yarıçap adaylarını tarar;
  ölçülen stres senaryosu bütün olası gelecek içerik yüklerini kapsamaz.
- Birleşim öncesi Claude kodu incelemeli ve host kabulünü tekrarlamalı.

Teslim: `m09.diff` (repo_base → repo, 15 kaynak/belge dosyası), bu rapor ve
`TEST_RESULTS.txt`. `.godot`, `tests/artifacts`, `*.uid`, `__pycache__` yamaya alınmadı.
