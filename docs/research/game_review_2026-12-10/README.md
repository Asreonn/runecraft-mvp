# Tüm oyun incelemesi — bedava modeller + Claude doğrulaması (10 Aralık 2026)

The user asked (10 Dec):

> "Sistemi beleş modellere okut: oyunun işleyişi, structure'lar, skill tree, kale harfleri, düşmanlar, run, crafting,
> mekanikler — açıklamalarda eksik var mı, her şey planlandığı gibi çalışıyor mu, sorunlu çalışan var mı, istenenle
> kodlar uyuşuyor mu, karışık mı; refactor seçenekleri de; kapsamlı, detaylı raporlar."

## Nasıl yapıldı

Sürücü `tools/game_review.py` 12 alanı ayrı oturumlarda inceletti. Alanlar:

- run akışı
- kale harfleri / avlu
- düşmanlar
- crafting / rünler
- kuleler / destekçiler
- dünya yapıları
- skill tree / meta
- eser / ekonomi
- oyuncu metinleri
- mimari / refactor
- DECISIONS ↔ kod
- test kalitesi

Her oturum izole bir kafeste çalıştı (`tools/oc_cage.sh`, `--standalone`, MCP ve anahtar yok). Modeller oyunun salt okunur metin kopyasını okudu ve her iddia için dosya:satır göstermek zorundaydı.

### Modeller

**Muse Ember 1.1 (opencode-go).** 12 raporun 12'si tamam, toplam yaklaşık 550 KB. Raporlar bu klasörde: `<alan>__muse.md`, İngilizce.

**Subq Savant 1.4.** 6 oturumda 70'er dakika boyunca 0,4–1,8 milyon token okudu, hiç rapor yazmadı. Zaman aşımına düştü; kalan oturumları durduruldu.

**Iceman.** 2 dakika sonra durduruldu, rapor yok. TODO'daki 9 Ara notuna göre kullanıcı bu model için eğitim iznini açmış, yani kullanılabilirdi.

### Muse'un iddia sayıları

- **P0** (çökme / kilitlenme / kayıt kaybı): 5
- **P1** (yanlış oynanış): 94
- **P2** (küçük): 251

Bunlar modelin kendi iddialarıdır. Bedava modeller bazen uydurur. Claude'un kodda kontrol ettikleri aşağıda.

## Claude'un kodda doğruladıkları

Açıklamalar:

- **Düzeltildi:** bu oturumda düzeltildi ve test edildi.
- **Doğru:** kodda okunarak doğrulandı, henüz düzeltilmedi.
- **Olası:** okumayla tutarlı, ama oyun çalıştırılarak doğrulanmadı.

### P0 iddiaları (5)

| # | Bulgu (rapor:id) | Durum |
|---|---|---|
| 1 | Kazanılan koşu (6. harita) hiç kapanmıyor. İnanç ağacı kilitli kalıyor, öldürmeler XP'ye geçmiyor (run_flow RUN-01). | **Düzeltildi.** `complete_map` artık `settle_run("won")` çağırıyor, `final_reasons` içine `won` eklendi. Test: `test_meta_account`. |
| 2 | Mühür eskortu (`shield_escort`) kalkanlı sınırı 0 olan bir kamp profiline eklenirse dalga akışı kalıcı olarak takılabilir (enemies E01). | **Doğru** (statik okuma). `_v3_apply_champion_seals` çekilişten sonra ekliyor. `special_spawn_room` 0 döndürünce `count = 0`; akış başı hiç çıkmıyor ve akış o noktada kalıyor. |
| 3 | Klasik koşuda kemer yalnız lanetlerle doluysa `curse_replace` paneli seçeneksiz kalıyor, kapatılamıyor (structures S01). | **Doğru.** `_replacement_options` yalnız eserleri listeliyor. Sadece klasik koşu. |
| 4 | Eğitimdeki `enemy_intro` adımı, tanıtım iptal edilirse ilerlemiyor (texts TX-06). | **Doğru, olasılığı düşük.** `_abort()` `intro_finished` kaydı yazmıyor. |
| 5 | v3 öncesi bir kayıtla "Devam" edilince v3 geçiş ekranı kapanmayabilir (architecture A-01). | **Olası.** Menü kaydın kendi bayrağına değil, süreç bayrağı `new_runs_v3`'e bakıyor. |

### Seçilmiş P1'ler

| Bulgu | Durum |
|---|---|
| Kale kulesi fiyatı: kartta gösterilen ≠ tahsil edilen. Üç rapor ve Codex aynı şeyi buldu (towers BUG-06, artifacts AE-08, decisions BUG-1). | **Düzeltildi.** Tek kaynak: pazar fiyatı. |
| v3 eser etkileri kayıt yüklenince kayboluyor (artifacts AE-03). `sync_build` eserler geri yüklenmeden çağrılıyordu. | **Düzeltildi.** `save_system.gd`: geri yüklemeden sonra `sync_build()`. |
| Mühür ödülü yalnız İnanç'a uygulanıyor; kart "+% mana, taş ve İnanç" diyor (run_flow RUN-05, artifacts AE-02, enemies E05). | **Düzeltildi.** Öldürme manası ve taşı da `seal_mult` alıyor (BALANCE §8). |
| İngilizce v3 eser kısa metinleri ondalık noktada kesik: "ticks 1", "× 1" (texts TX-01). | **Düzeltildi.** 14 metin. |
| Mektuplardaki `artifact_offer` hiçbir şey vermiyor. `artifacts.offer_requested` sinyalinin dinleyicisi yok (letters L-01). | **Doğru.** |
| Mektup/olay `pack` etkileri yalnız deftere yazılıyor, paket teslim edilmiyor, ama bedel alınıyor (letters L-02, artifacts AE-05). | Rapordaki kanıtla tutarlı, açık. |
| İnanç yalnız harita sonunda ya da başka bir hesap kaydında diske yazılıyor; harita ortasında çıkınca o haritanın İnancı kaybolabilir (skill_tree F05, run_flow RUN-13). | **Doğru.** `earn_faith` kaydetmiyor. |
| Kayıtlı v3 haritaları güncel şablon listesinden yeniden üretiliyor; `proc` eklenmesi eski haritaları değiştirdi (run_flow RUN-11). | **Doğru.** Bugünkü harita cilası bu yüzden `v3_map.gen = 2` ile yalnız yeni haritalara açık. |
| `run_v3.json` ekonomi sayıları (dalga temizleme, öldürme manası) canlı ödemeye bağlı değil, eski sayılar ödeniyor (artifacts AE-01, run_flow RUN-03). | **Doğru** (Codex denge denetimi de aynı sonuca vardı). |

Diğer P1'ler raporlarda. Öne çıkanlar:

- **İnanç ağacı:** `POISON_N1` savaşa ulaşmıyor. Efsanevi gövdeler v3'te hiç açılamıyor. `CRAFT_R3` etkisiz (skill_tree F01–F03).
- **Destek sistemi:** `status_patch` dalları ve eşik desteğinin bazı kolları kayboluyor (towers BUG-02/03).
- **Satıştan iade:** tüccar/paket gövdeleri `paid` alanını kaybediyor, satış iadesi 0 oluyor (towers BUG-05).
- **Godot/Python eşliği:** Godot alt olayları derinlik öncelikli çalıştırıyor, Python ve DECISIONS genişlik öncelikli diyor (crafting S01).
- **Testler:** `or true` gibi hiç başarısız olamayan kontroller. Varsayılan test koşusu v3'ü değil eski profili sınıyor (tests T-01/T-05).

## Refactor seçenekleri (raporların ortak önerileri)

1. **Tek koşu modu bilgisi.** Bugün süreç düzeyindeki ayarlar (`new_runs_v3` vb.) ile kaydın kendi bayrakları karışık okunuyor. Öneri: hepsini kaydın kendi bayraklarından okuyan tek bir bayrak nesnesi (architecture R2). Bu A-01/A-04'ü kapatır.
2. **Olay/mektup etkilerinin bağlanması.** Tüketicisi olmayan defter eksenleri ya oyuna bağlanmalı ya da silinmeli (letters R-1, architecture A-02/A-03). Üç ayrı lanet sistemi tek sisteme indirilmeli.
3. **Kale canı için tek otorite.** `v3_artifacts.castle_max_hp()` tek yetkili olmalı (letters R-2).
4. **`game.gd` tanrı nesnesi.** Kurulum (`_ready` 212 satır) ve alt sistem bağımlılıkları adım adım ayrılmalı; her adım testle korunmalı (architecture §6).
5. **Testler.** Varsayılan koşuda v3 profili sınanmalı. `or true` / `>= 0` gibi boş kontroller temizlenmeli. Kayıt doğrulayıcı `save_codec.gd` için doğrudan test eklenmeli (tests_quality).

## Sıradaki iş önerisi

Doğrulanmış açık P0/P1'ler (madde 2–5 ve "Doğru" P1'ler) tek bir düzeltme paketi olarak bitirilmeli. Her biri için bir regresyon testi eklenmeli. Ardından bu rapor yeniden üretilmeli. Kalan P2'ler sonra elden geçirilebilir.
