# balance_tools — c1 → c2 teslim raporu

Güncelleme: 2026-11-05T05:02:22.362385+00:00. Durum: **Faz 1 teslimi tamamlandı; import host kapısı açık.** Oyun sayıları değişmedi. Godot **9.533/9.533**, Python **65 birim + 203 mekanik + 3.858 parite + 1.612 monotonluk** PASS; quick **606,5sn**. Dokuz profil tamamlandı.

## Yapılanlar

- c1’in aynı kopyadaki araçları, logları ve dört tamamlanmış profil sonucu korundu; yarım average/7 sonucu dışlandı.
- Sayı denetimi; gerçek Godot metrik matrisi; bütçe ile native alış/compose/yerleştirme crafting testi; deterministik kampanya politikaları ve tek komut A/B koşucusu mevcut.
- Godot ve Python aynı salt okunur recursive overlay sözleşmesini kullanır. Runtime temasları yalnız altı JSON yükleyicisinin `data_override` kullanmasıdır; mekanik formül/sayı değişmedi.
- Kalede paket bulunmayan sürümlerde bot yalnız aktif gezgin stoğundan alır; native onay kapasiteyi denetler. Bu kopyadaki eski politikanın sonuçları korunur. Main üzerinde bu dalın ve tür başına kapasitenin yeniden kabulü gerekir.
- Profil deltası düzeltildi: farklı motor süre bütçeleri eşleşmez, wall_time_cap sayısal deltadan çıkarılır. Ham sonuç korunur; regresyon eklendi.
- Türkçe `BASELINE.md`, makine temel snapshotı ve kaynak diffi hazırlanır. Geçmeyen/bitmeyen ölçüm PASS diye yazılmaz.

## Ölçümler ve kabul

- Kaynak veri kimliği: 8/8 JSON başlangıçla aynı.
- Gerçek metrik: 780 satır; 551 TTK sansürlü. Güncel prob özeti eşleşti.
- Profil: 9/9 tamamlandı, crafting: 26 güncel satır.
- Saf Python regresyonu: 13/13 PASS. Tam testler, koşu süreleri ve hatalar aşağıdaki kayıtlarla raporlanır.

| İş | Son çıkış | Kanıt |
|---|---|---|
| profiles-average | 0 | `repo/tests/artifacts/balance_v1/c2/profiles-average.log` |
| profiles-expert | 0 | `repo/tests/artifacts/balance_v1/c2/profiles-expert.log` |
| quick | 0 | `repo/tests/artifacts/balance_v1/c2/quick.log` |
| invariants | 0 | `repo/tests/artifacts/balance_v1/c2/invariants.log` |
| python | 0 | `repo/tests/artifacts/balance_v1/c2/python.log` |
| sandbox | 0 | `repo/tests/artifacts/balance_v1/c2/sandbox.log` |
| import | 1 | `repo/tests/artifacts/balance_v1/c2/import.log` |
| layout | 0 | `repo/tests/artifacts/balance_v1/c2/layout.log` |

c1’in önceki günlükleri korundu; yukarıdaki ve aşağıdaki nihai toplamlar c2 tekrarından gelir. Advanced tanısal tarama üç modda 403’er vakada 23/5/7 düşüş raporlar; bu tarama geçme şartı değildir.

## Tasarım tercihleri

- Formül DPS yerine native combat; sınırlı stratified örnekleme, aynı dt/ufukla karşılaştırma; sansürlü TTK null.
- Craft cüzdanları eşit üst sınır; gerçek harcama/artık para ayrı. Alınamayan build/ek kule, sıfır verim diye yorumlanmaz.
- Profil sunucusunun eylem/gözlem şeması değiştirilmez; persona/econ altyapısı ve native kampanya kullanılır. Hızlı dt=0,05 gerçek çalışma zamanı araştırmasıdır; 60Hz oyuncu zorluk kabulü değildir.
- Suite aşama hatasında eski çıktıdan başarı türetmez; snapshot delta karşılığı olmayan koşulları ayrıca sayar. Quick için ayrı `baseline_quick.json` yalnız geçerli quick koşu biterse kaydedilir.

## Kayıt ve sanat

Kayıt biçimi/sürümü ve migrasyon yok. UI/sanat dosyasına dokunulmadı; Penpot veya voxel varlığı ihtiyacı yok.

## Sınırlar ve açık işler

Başlangıçta ortak Godot kilidi doluydu; sandbox sahibini göremedi ve kullanıcıya aktif iş soruldu. Kilit açılınca aynı sıralı iş ilerledi. Kilit dosyası silinmedi/değiştirilmedi. Dokuz profil, quick, tam Godot/Python ve gerçek sandbox doğrulandı. Import rc=1: yalnız `_sock == -1` / `ERR_CANT_CREATE` editör TCP soket hataları; script/parse hatası yok. Host üzerinde tekrar gerekir. Son birleşimden sonra Claude GPU/rendered ve main snapshotı kabulünü çalıştırır. Bu kopyanın legacy stok ölçümü main’in gezgin paketleri/tür başına cephanelik ekonomisini doğrulamaz. Dokuz profilde tüccar bulunmadığı için bulma/katılım maliyetinin uygunluğu ölçülmedi. `balance_suite.sh --full` ve 60Hz tam kampanyalar çalıştırılmadı; yeni kullanıcı kararı veya sanat varlığı gerekmiyor.

Ham veri ve ayrıntı: `repo/docs/research/balance_v1/BASELINE.md`; tekrar komutları `TOOLS.md`. İnceleme/birleştirme Claude’a aittir. Commit/push yapılmadı.

c2 tam Godot: **9533/9533 PASS**, rc=0.

c2 tam Python: **65 unittest PASS**, dağılım `[10, 5, 4, 4, 3, 12, 10, 13, 4]`; mechanics/parite/monotonluk toplamları BASELINE sonundadır; rc=0.

Novice hedef bandı: 0/3; gerçekleşen ölümler tabloda.
Average M1 kazanımı: 3/3. M1 bitiremesin hedefiyle karşılaştırma budur; üç harita kazanımı zorluk kabulü değildir.
Expert M1 kazanıp M2 ölümü: 2/3. Sansürlü/ufuk sonu sonuç ölüm hedefi yerine geçmez.

c2 quick: **PASS**, 606.5sn; kaynak değişmedi=True.

Son teslim kanıtı: `repo/tests/artifacts/balance_v1/c2/acceptance.json`. Quick özeti son ufuk karşılaştırıcısıyla yeniden üretildi; ham snapshot ve ölçüm SHA256 değerleri değişmedi (`summary-provenance.json`). 780 metrik satırı c1 ile birebir eşleşti (`metrics-repeat.json`).

Yama: 46 dosya, 11,414,074 byte; büyük bölümü sayı envanteri ve saklı ölçüm JSON’larıdır. `patch --dry-run` başlangıç kopyasında rc=0; data/UI/assets/fonts değişikliği yok. Importun ürettiği 15 ilgisiz UID yan dosyası teslimden çıkarıldı.
