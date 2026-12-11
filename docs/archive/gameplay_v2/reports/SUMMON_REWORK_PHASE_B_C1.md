> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/SUMMON_REWORK_PHASE_B_C1.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# SUMMON-REWORK · Faz B teslim raporu

**Durum: DONE — Claude incelemesi/birleştirmesi için hazır.** `DECISION.md` onayı
uygulandı; önceki hesabın kısmi kodu `repo_base` ile karşılaştırılarak incelendi,
düzeltildi ve tamamlandı. Güncel kaynak yaması [summon_rework.diff](summon_rework.diff),
kural kaydı `repo/docs/DECISIONS.md` son bölümüdür. Bu rapor yalnız bu Faz B'nin
sonuçlarını kabul sayar; eski Faz A raporu/yaması `results/phase_b/previous/` altında korunur.

## Karar, uygulama ve düzeltmeler

- **Golem:** doğal ve aşılı yumruk/slam/deprem gövde konumundan teslim edilir.
  `quake` artık kendi aşı dalını taşır ve her gerçek teması ayrı UID alır.
  Başarılı Intercept tutması ve gerçek HP kaybı savunma dalını çalıştırır;
  aynı gövde/saldırgan için 1 sn temas döngüsü paylaşılır. Kısa çıkış/yeniden giriş
  süreyi sıfırlamaz; ölü/sona eren sahip kayıtları temizlenir. Guard'ın dost
  gövde önceliği ve en güçlü azaltma kuralı korunur. Relay aynı kulenin yaşayan
  gövdesinden çıkar; aynı düğüm aynı soyda tekrar çalışmaz, alt aşılar taşınır.
- **Kovan:** `initial_beetles=2`; ilk ikili aynı anda doğar, kalanlar mevcut
  1,5 sn doğuş aralığında gelir. G1–G4 ısırık aralığı 1 sn kalır. G5 `bite_s=0.5`
  ve mevcut Ana Kovan ×0,85 birlikte çalışır. Mode B tam doğal derece paketini
  koruduğu için bu güç artışını o da alır; ordu/sürü adedi veya ömrü kısılmadı.
- **Volkan:** `lava_pool` yetenek/yuva kimliği korunarak taşıyıcı `field_enter`
  oldu. Aynı tür/sahip/hücredeki alanlar tek örnekte birleşir; farklı kaynak ve
  yuva filtreleri kaybolmaz. Sahibinin o hücredeki kabul edilmiş temasları depoyu
  (`field_charge_cap=3`) besler; aynı temas UID'si bir kez sayılır. İlk uygun giriş
  veya depo eşiği seçili aşı yükünü örnek başına bir kez boşaltır. Yenileme depoyu
  veya boşalma durumunu sıfırlamaz. Alan tikleri ve geri çağrı alt olayları alanı
  beslemez. Doğal tik hasarı/süresi ve giriş/çıkış, terminal opt-in, yeniden giriş
  ICD'si korunur. Eşik dolduğunda uygun hedef yoksa dolu depo sonraki uygun teması
  bekler; hayalî hedefe hasar verilmez.
- **Meteor:** şarapnel, artçı halka, doğal küçük inişler ve Mode A yağmuru ayrı
  `impact_group_uid` taşır. Dal/hedef tekilliği taşınan hasar, doğal yük ve alt
  aşı tesliminden önce gerçek taşıyıcı temasında kabul edilir. Aynı dal/hedef
  tekrarları elenir; farklı dallar ve kabul edilmiş temasın iç içe durum/aşıları
  bağımsız çalışır. Mevcut gecikme, sahip/epoch iptali ve geometri korunur.

Önceki kısmi uygulamada lav deposu sahibinin olayları yerine düşman
üyelik geçişlerini sayıyordu; bu yol değiştirildi. Meteor tekilliği yalnız
`run_event` içinde kontrol edildiği için taşınan hasarı geç engelliyor, geçerli
aynı-hedef alt aşılarını ise engelleyebiliyordu; kontrol taşıyıcı teslimine taşındı.
Savunma sayacı Python'da iç içe doğal saldırıyı ikinci bir kök tepki sayıyordu;
Godot'taki gibi yalnız gerçek savunma kökü sayılır.

**Güç sözleşmesi:** Golem/Volkan/Meteor hasar, ömür ve tempo skalerleri
azaltılmadı; ortak golem ömrü 15→10 gibi reddedilen öneriler uygulanmadı.
Güçlü aşılar ve mevcut basınç sistemi korunur. Yeni 1 sn/3 temas alanları ve
Kovan 0,5 sn aralığı bu onaylı yönün veriyle değiştirilebilir uygulama
parametreleridir; geniş denge kanıtı değildir. Aşağıdaki farklar tek son koşunun
ölçümüdür; fark nedenlerini ayrıştıran ek deney yapılmadı.

**Kapsam dışı:** Kovan durum/yığın aktarımı ve Meteor etiket tüketimi yapılmadı.
Yeni sanat, UI yerleşimi, materyal, animasyon veya kamera kararı yok. EN/TR yetenek
ve operatör metinleri gerçek erken sürüyü/ısırık temposunu ve tek alan boşalmasını
anlatır; yeni açıklama satırı veya ekran eklenmedi. Görsel tasarım Claude'a aittir.

## [M] Tek son sandbox turu

Gerçek `tools/sandbox.sh` motoru; klasik harita, tohum 3, tek nötr kule, rota
konumu 8, x3, 60 sn; ilk 8 sn ısınma, **52 sn ölçüm**. Her 0,35 sn normal düşman,
baz HP 1.500; oyunun mevcut HP/tempo ölçeği yine uygulanır. Ekonomisiz, L03 kapalı.
Aşılar Elektrik G5'in Zincir yuvasında G5 eşyanın seçili G1 saldırısıdır.

**Önce** sütunu Faz A'nın aynı girdili eski makbuzudur; yeniden ölçülmedi.
**Sonra** bu turdaki gerçek azaltılmış-can DPS'idir. Son/tepe, kovan gövdesi ve
her böceği ayrı sayar; tepe ~0,25 sn örneklemelidir. Meteor düşüşleri ayakta gövde
sayılmaz. Son kaçaklar hâlâ yolda olanları kapsamaz.

| Tarif | Önce DPS | Sonra DPS | Öldürme/kaçak | Son/tepe gövde |
| --- | ---: | ---: | ---: | ---: |
| `golem5` | 259,97 | 260,51 | 2/8 | 1/1 |
| `electric5{chain:[golem5:golem_punch]}` | 1.297,73 | 1.282,53 | 69/0 | 115/120 |
| `hive5` | 44,07 | 89,27 | 6/10 | 4/8 |
| `electric5{chain:[hive5:beetle_bite]}` | 621,64 | 839,50 | 29/0 | 750/757 |
| `volcano5` | 171,90 | 174,41 | 0/12 | 1/1 |
| `electric5{chain:[volcano5:lava_blob]}` | 636,84 | 641,55 | 4/4 | 95/95 |
| `meteor5` | 231,12 | 231,90 | 0/12 | 0/0 |
| `electric5{chain:[meteor5:meteor_strike]}` | 339,00 | 339,35 | 6/3 | 0/0 |

**[M] Yerli hedef bantları:** Golem 260,51 ∈ 215–285; Kovan 89,27 ∈ 80–135;
Volkan 174,41 ∈ 150–220; Meteor 231,90 ∈ 190–270. Dördü bu tek senaryoda **bandın içindedir**. Kovan'ın önceki 44,07 DPS açığı
bu ölçümde kapandı. Aşılı Golem hâlâ güçlü ordu kuruyor (120 örneklenen tepe);
Kovan aşısı 757 gövde tepesine ulaştı. Bu sonuçlar 1.000 gövde performans kabulü
veya bütün taşıyıcılar için denge kanıtı değildir.

## Kabul ve makbuzlar

| Denetim | Durum ve kesin sonuç |
| --- | --- |
| Değişen Godot testleri | **PASS — 336/336**, çıkış 0. `field_events` 47/47, `golem_defense` 61/61, `meteor_graft` 36/36, `summons` 191/191; ayrıca 1 keşif kontrolü. |
| `bash tests/python/run.sh` | **PASS — çıkış 0**; 50 unittest grubu, **572 test: 569 geçti, 3 atlandı, 0 hata**. |
| Mekanik senaryolar | **PASS — 203/203**. |
| V4 QA | **PASS — 130/130 derleyici sözleşmesi, 130/130 referans simülasyonu, 6/6 ayrışma grubu**. |
| Monotonluk | **PASS — 462 ekleme, %2'den büyük 0 düşüş**. |
| Godot/Python derleyici paritesi | **PASS — 4.633/4.633**: 3.098 temel + 219 seçili + 31 alan + 650 Rüzgâr + 635 aşı modu. |
| Eser motoru paritesi | **PASS — 13/13 eser, 39 karşılaştırılan değer**. |
| Gerçek sandbox | **PASS — 8/8**, her biri tam JSON + canlı sayımı + `SANDBOX_RESULT_OK`; son tur çıkış 0. |
| Spec/locale/130 fixture üretimi | **PASS** — üreticilerle güncel; spec ve fixture check Python takımında, locale `--check` ayrıca geçti. |
| Yama uygulaması | **PASS — `repo_base` üzerinde `patch --dry-run -p1`**; kaynaklar değiştirilmez. |
| Tam bağımsız Godot takımı | **NOT TESTED** — `DECISION.md` gereği Claude birleştirmede çalıştırır; Python takımının kendi gömülü motor kontrolleri çalıştı. |
| GPU, çoklu viewport/locale çekimleri, 1.000 gövde stresi | **NOT TESTED** — bu görevde GPU yasak; Claude'un host/görsel kabulü. |
| İçe aktarma, genel yerleşim, eski gerçek kayıt yükleme | **NOT TESTED bu turda** — kararın kısa kabul kapsamı dışında; Claude'un tam birleştirme kapısı. |

Atlanan üç eski test: Craft15 için `RUNECRAFT_CRAFT15_EVIDENCE` makbuzu yok;
terminal-metrik gerçek-motor smoke makbuzu yok; Claude round6 GPU makbuzu yok.
Geçmişte de bulunan `ResourceWarning` (meta_registry dosyasını açık okuma) Python
logunda kayıtlıdır; test hatası sayılmadı. Son hedefli Godot ve sandbox günlüklerinde
script/parse hatası bulunmadı.

İlk kısa kabul denemeleri yeni testlerdeki eski taşıyıcı/tempo/basınç varsayımlarını,
Python savunma sayaç sorununu ve iki eski fixture beklentisini yakaladı; giderildi.
C17 artık belirli akışta anlık doğuş zorlamaz; yakın hedefte anlık teslim ve uzakta
ilk temas teslimi ayrı deterministik testlerle doğrulanır. Eser yokluğu sabit
fixture'ında yalnız `hive3` satırı erken ikiliye göre güncellendi; diğer beş satır
birebir korundu. İki ayrı gövdeyi taklit eden test artık tepki sözlüğünü paylaşmaz.
Hata sonrası yalnız kabul testleri tekrarlandı; hiçbir denge taraması/kalibrasyon
veya ilave sandbox turu yapılmadı.

Godot son komutu:

```bash
flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1100 nice -n 10 bash tests/run.sh -- --only test_field_events,test_golem_defense,test_meteor_graft,test_summons
```

Uzun işler `tools/bg.sh` ile somut PID ve sert zaman sınırı altında izlendi.
Sandbox yalnız `godot_sim2.lock` altında, sırayla ve GPU olmadan çalıştı.

## Kayıt, sınırlar ve teslim

Yetenek/yuva kimlikleri değişmedi. Geçici çağrı/alan/temas durumu kaydedilmediği
ve yeni kalıcı alan eklenmediği için save sürümü artırılmadı, göç gerekmedi.
Envanter/para koduna dokunulmadı. Derleyici eşliği ve mevcut V4 roundtrip testleri
yeşil; bütün gerçek eski kayıtları yükleme iddiası yoktur.

Godot hücre/3B hedefleme ve runtime pace, Python sürekli 1B mesafe ve ölçeklenmemiş
referans farkları `repo/docs/DECISIONS.md`'de korunmuştur. Yeni sahip-hücre
birleşmesi/beslemesi Python'da da hücre anahtarı kullanır; referans alan üyeliği
sürekli yarıçapını korur. Bir harita/tohum, tek normal akış ve 52 sn ölçümdür;
220 HP/boss/eşit bütçe/oynanış turu yeniden koşulmadı. Bunlar fazın DONE durumunu
engellemeyen, geniş kabulde açık sınırlardır.

Yeni sanat ihtiyacı ve kullanıcıya bırakılan yeni mekanik kararı yoktur. Alanın
ve dal ayrımının görsel okunabilirliği, uzun yeni açıklamaların ekran taşması ve
kalabalık performansı Claude tarafından host üzerinde denetlenmelidir.

[Ham ölçümler, tekrar betikleri ve kabul günlükleri](results/phase_b/README.md)
· [8 sonuç özeti](results/phase_b/summary.json)
· [Kaynak yaması](summon_rework.diff)

Commit/push veya ana ağaca birleştirme yapılmadı. `repo_base` ve onaylı kullanıcı
varlıkları korunur; Claude inceleyip birleştirdikten sonra görev kopyası temizlenir.