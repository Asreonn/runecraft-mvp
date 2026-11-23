# Lütuf Ağacı + Uzmanlık Ağı — uygulama planı (v1.2)

Kaynak tasarım: `docs/design/meta/GDD_Lutuf_Uzmanlik_v1.md` (v1.1 revizyonu işlendi). Plan: Claude, 20 Kas 2026.
**v1.1 (kullanıcı kararları, 20 Kas):** para birimi KRP / `hrp`; gelecek içerik silinmez, `planned` olarak ayrılır;
G1–G3 başlangıçta açık; 202 düğümlü Uzmanlık Ağı tam korunur; uygulama sırası kullanıcının 8 adımı. Bu aşamada yalnız
tasarım, veri ve plan revizyonu yapıldı; oyun kodu yazılmadı.
**v1.2 (kullanıcı onayı, 20 Kas):** plan ve GDD onaylandı; merkezi geliştirme muafiyeti, deneyim şartlı G4/G5, POI'de
eklenen KRP kartı ve proje geneli İngilizce kod adları işlendi. **F2 ve F3 uygulandı** (§8); kullanıcı isteğiyle geçici
ana menü + hesap/profil ekranı eklendi (F5'in bir parçası, Penpot tasarımı yine UI kitinden sonra). **F4 uygulandı**
(kullanıcı “Devam”, 20 Kas): koşunun kilitleri hesaptaki Lütuf düğümlerinden kurulur; F5'ten önce durulur.

**v1.3 (20 Kas, kullanıcı: "sormadan devam et, tüm görevleri bitir"):** **F6** (Uzmanlık motoru + profiller), **F7**
(hedefleme politikası + 64 düğümün hepsi; 58 etki + 6 yapısal, her birinin testi) ve **F8** (KRP ekonomisi simülasyonu +
ödül tablosu ayarı) uygulandı; Uzmanlık Ağı düzeni veride (`data/meta/specialization_layout_v1.json`) ve 10 hibrit komşu
sektörlere yeniden bağlandı (GDD v1.2 notu). Ayrıntı: §8 ve DECISIONS.

## 0. Özet

- **Para birimi:** Türkçe **Kutsal Rün Parçası (KRP)**, İngilizce *Holy Rune Piece (HRP)*, kod kimliği **`hrp`**
  (dosya/alan adları İngilizce: `hrp`, `cost_hrp`, `wallet.hrp`). Kamp bossu + yapı ödül havuzlarından gelir; iki
  ağacın ortak kaynağı. Kutsal Rün Taşı (yapı) ayrı içerik, adı aynı.
- **Ağaçlar tam korunur:** Lütuf **143 düğüm** (GDD v1'in 139'u + gerçek içerik için eklenen 4), Uzmanlık **202
  düğüm**, tüm konumlar ve bağlar veride (`data/meta/grace_tree_v1.json`, `data/meta/specialization_v1.json`, GDD
  tablolarından `tools/meta/import_gdd.py` ile üretilir — UI çizgileri de aynı veriden).
- **Registry:** `data/meta/meta_registry_v1.json` — her düğüm için `node_id → content_id → implementation_status →
  dependencies → effect_id` (+ maliyet, not; uzmanlıkta parametre/tetik/sınır/test). Kaynak:
  `tools/meta/registry_src.py`, üretici + doğrulayıcı: `tools/meta/build_registry.py`, test:
  `tests/python/test_meta_trees.py` (85/85, Python setine eklendi).
- **Altyapının yarısı hazır:** `scripts/unlocks.gd` + `data/unlocks_v1.json` (VN3-1b) tam bu ağaç için yazılmış
  merkezi kilit filtresi; tüm üreticiler ondan geçiyor, koşu kendi anlık görüntüsünü kaydediyor.

## 1. Durum modeli (v1.1)

| Durum | Anlamı | Satın alınabilir mi? |
|---|---|---|
| `available` | İçerik oyunda var; etki mevcut kilit kategorisi/özelliği | Meta kabuğu (F1–F5) çalışınca evet |
| `start_open` | Başlangıçtan açık temel (G2/G3, rare/epic gövde) | Bedelsiz, otomatik sahip |
| `scheduled` | Bu planın fazlarında yapılacak sistem/efekt; sayıları ve testi tanımlı | Fazı + testi geçince |
| `planned` | Oyunda olmayan içerik/mekanik | **Hayır**; kilitli/“Yakında” görünür, sahte işlev yok |

- **Merkezi önkoşul kuralı (v1.2, `data/meta/meta_rules_v1.json` → `policy`, kod `scripts/meta/grace_tree.gd`):**
  `channel = development` iken uygulanmamış (`planned` / yayımlanmamış `scheduled`) ara önkoşul atlanır — canlı
  hesaplanır, nedeniyle loglanır (`[grace] DR10 reachable: parent DR07 is planned …`), ebeveyni sahip olunmuş yazmaz,
  bedeli düşürmez. `channel = release` her önkoşulu denetler; doğrulayıcı bugün release'te bekleyen 24 düğümü
  listeler. Bugün atlanan önkoşullar: D03, D07, DA10, DA11, DF14, DM04, DR07, DT01 (DF18 artık şart değil, bağ).
- **Geliştirici katmanı:** Developer Mode / testler hazır bir düğümü deneyim şartı, bedel ve önkoşul olmadan yalnız o
  oturumda etkinleştirir (`dev_activate`), nedenleri loglar; hesaba yazmaz. `planned` düğümü bu katman da açamaz.
- **Grade (v1.2):** G4/G5 = KRP + hesap genelinde deneyim şartı (`grade_gates`): DR13 başlangıç dışı ≥1 aile savaşta;
  DR14 ≥3 aile savaşta + ≥1 aileler arası craft; DT10 ≥3 gövde + ≥3 kamp bossu; DT11 ≥5 gövde + ≥8 kamp bossu. Eski
  içerik ebeveynleri (DR06, DF18, DT04, DT07) `links_visual` olarak çizimde kalır.
- **Uzmanlıkta atlama yok:** ağ fiziksel yoldur; `scheduled` düğümler kendi aralarında köke bağlı seçildi (doğrulandı).

## 2. Oyun ↔ GDD uyumu (v1.1)

| Sistem | Oyunda | v1.1 kararı |
|---|---|---|
| Kilit filtresi | Var (`unlocks.gd`) | Yeni kategoriler: `max_rune_grade`, `max_body_grade`, `artifact_slots`, `artifact_rarity`, `flags` |
| Başlangıç | 4 rün, 4 gövde, 1 aşı, eser yok | + rün ve gövdede **G1–G3**; rare/epic gövde açık (mevcut oynanış korunur) |
| Grade | Bugün G1–G5 açık | **G4/G5 Lütuf'tan** (DR13 2, DR14 3; DT10 2, DT11 3) — tek davranış değişikliği bu |
| Aşı derinliği | `max_graft_depth` 1 | DF03 → 2, DF04 → 3 (birebir) |
| Eserler | 27 eser, 8 yuva, başlangıçta kapalı | DA01 (Common), DA02–DA08 yuva sayısı, DA14–DA16 rare/epic/legendary |
| Tüccarlar | 4 V2 türü + kale tezgâhı, hepsi açık | Türler açık kalır; DM08 = Eser Sahafı (eser de açıksa); diğer ürün düğümleri `planned` |
| Yapılar | 5 POI birebir | Alternatif kartlar (DS02–06) ve yeni POI'ler `planned`; KRP kartı düğümsüz, baştan havuzda |
| Kamp bossu | 6 kamp × 5 dalga / harita | KRP'nin ana kaynağı (biyom = harita sırası 1/2/≥3) |
| Hücum Et | Yok | ×2 kuralı (KRP dahil) tasarımda; mekanik sonraki aşama |
| M09 alan giriş/çıkış | Altyapı var | Tarifler (DF16/17) `planned` |
| Hedefleme | Yapışkan hedef / en öndeki | DT15 (`scheduled`, F7) politika seçici: önde, arkada, en güçlü, en zayıf |
| Kalıcı hesap, meta ekranı, yeni koşu akışı | Yok | F2, F5 |

## 3. Gerçek içerik eşlemesi (registry özeti)

- **13 rün ailesi:** başlangıç fire/water/electric/ice; DR02 poison, DR03 stone, DR05 blood, DR06 meteor, DR09 light,
  DR10 golem+hive, **DR23 mana (yeni düğüm)**, **DR24 volcano (yeni düğüm)**. `planned`: DR04 Rüzgâr, DR07 Alan
  Mühürleri (yeni alan ailesi), DR08 Gölge — başka aileyle ikame edilmez (Mana ≠ Gölge, Volkan ≠ Alan Mühürleri).
- **14 gövde:** başlangıç hunter/ricochet/prism/sentinel; DT02 piercer, DT03 trapper+current, DT04 rhythm, DT05
  marker, DT06 resonance, DT07 bell, **DT20 harvest (yeni)**, **DT21 disruptor (yeni)**, DT14 executioner
  (legendary). DT18/DT19 `planned`.
- **27 eser:** 7 common (DA01), 10 rare (DA14), 5 epic (DA15), 5 legendary (DA16); yuvalar DA02–DA08. Eser aileleri
  (savunma/simya/ticaret/keşif) oyunda yok (eserlerde yalnız combat/economy/simple türü) → DA09–DA13 `planned`.
- **5 yapı:** tribe, altar, caravan, cave, runestone; seraph kapalı. **4 tüccar:** rune_trader, tower_architect,
  relic_dealer, gambler (+ kale tezgâhı).
- Tam liste ve notlar: `data/meta/meta_registry_v1.json`.

## 4. Sayılar (v1.1, doğrulayıcının çıktısı)

| Ölçü | Değer |
|---|---|
| Lütuf tasarlanan düğüm | **143** (139 + 4 eklendi) |
| — oynanabilir (`available`) | **41** (53 KRP) |
| — başlangıçtan açık (`start_open`) | **6** (bedelsiz) |
| — bu planda yapılacak (`scheduled`) | **7** (5 KRP: meta menü, profiller, yeminler, Hazırlık Masası, şablonlar, hedefleme) |
| — geleceğe ayrılmış (`planned`) | **89** (120 KRP) |
| Lütuf tam tamamlanma maliyeti | **178 KRP** (v1: 183; −9 başlangıç temelleri, +4 eklenen düğüm) |
| Uzmanlık tasarlanan düğüm / toplam puan | **202 / 357** |
| — ilk uygulanacak (`scheduled`) | **64** (88 puan) |
| — geleceğe ayrılmış | **138** |
| Uzmanlık puan kapasitesi | **48** (1 KRP = +1, tüm profillerde ortak) |
| Oyuncunun **şu an** harcayabileceği toplam KRP | **101** (53 Lütuf + 48 kapasite); plan fazları bitince **106** |
| Her şey tamamlandığında toplam KRP | **226** (178 + 48) |

**F8 sonucu (20 Kas):** pity 3/4 ile ortalama oyuncu ≈6,6 KRP/koşu toplayıp her şeyi ≈35 koşuda bitiriyordu (her 4.
boss garanti tek başına ≥4,5 KRP/koşu). Tablo `hrp_v2`: boss şansı harita 1/2/≥3 %14/%16/%24 (harita ≥3'te %10 iki
KRP), boss pity 8, POI kartı %5–7, POI pity 10 → ortalama oyuncu ilk düğüm 1. koşu, 15 KRP ≈6., 40 KRP ≈13., tamamı (226)
≈57. koşu; uzman ≈46; acemi (modelde hiç gelişmeyen) ≈155. Varsayımlar raporda.

**Hedef:** 45–70 koşuda tam keşif hedefi korunur. Kaba hesap (ilk koşu ≈ dalga 21 ≈ 4 boss ≈ 1,6 + POI ≈ 1 → ≈ 2,5
KRP/koşu): bugün harcanabilir 101 KRP ≈ 40 koşu, tamamı 226 KRP ≈ 90 koşu. Drop oranları **ölçülmeden değiştirilmez**;
F8'de bot koşularıyla (yeni / orta / deneyimli oyuncu) ölçülür, sonra ayarlanır.

## 5. KRP ekonomisi (GDD §1, oyuna uyarlanmış)

- **Boss:** kamp bossu ölüp kamp tamamlanınca biyom tablosu (harita 1: %40×1, harita 2: %55×1, harita ≥3: %70 →
  %80 1 / %20 2). İlk hesap bossu garanti 1; art arda 3 boşta sonra 4. garanti (boss pity). Talep anahtarı
  `run_id:map:camp:boss:v1`, bir kez.
- **POI (v1.2):** beş yapıda KRP kartı yapının kendi seçeneklerinin **yanına eklenen** alternatiftir (Kabile %12, Sunak
  %16, Kervan %20, Mağara %18 — 2. kattan itibaren, Kutsal Rün Taşı %18); hiçbir mevcut seçenek kalkmaz, gizli ek para
  yok. Kartı almak yapının kendi seçiminin tükettiğini tüketir (Kabile: taş bedeli + hak; Sunak/Taş: hak; Kervan:
  kervan; Mağara: çanta ile çıkış). 4 kartsız POI'den sonra POI pity; görülen kartı reddetmek kaçırma sayılmaz.
- **Ödeme anı:** kazanıldığı anda hesaba atomik yazılır (`grant_once(txn_id, n)`); ölüm/kapanış/kaydet-yükle
  tekrar ödetmez; aynı boss/POI ikinci kez ödemez; tohum `run_id + instance_id + table_version`.
- **Harcama:** Lütuf düğümü `cost_hrp` kadar; Uzmanlık kapasitesi 1 KRP = +1 puan (tavan 48); profil değiştirmek,
  respec ve düğüm seçmek bedelsiz. KRP mana/taşa çevrilmez. Hücum Et ×2 (KRP dahil) mekanik gelince uygulanır.

## 6. Mimari (değişmedi, ad güncellendi)

| GDD servisi | Dosya | Not |
|---|---|---|
| MetaWallet | `scripts/meta/account.gd` | `user://runecraft_account.json`; `wallet.hrp {earned, spent, balance}`; idempotent defter |
| DiscoveryCatalog | `scripts/meta/grace_tree.gd` | veri + registry; atlama kuralı; `can_unlock` / `purchase` |
| SpecializationCatalog | `scripts/meta/spec_web.gd` | graf, maliyet, exclusive, hibrit `+`, kapılar, `validate_profile` |
| BuildProfileStore | `account.gd` | ≥6 profil, yemin, aktif/planlanan düğümler, kopyala/adlandır |
| MetaRewardResolver | `scripts/meta/meta_rewards.gd` | boss/POI KRP, pity, deterministik tohum |
| LootEligibilityFilter | mevcut `scripts/unlocks.gd` | yeni kategoriler (§2) |
| ModifierPipeline | `scripts/meta/spec_effects.gd` | registry'deki `effect_id` → tipli etki; savaşa dokunanlar Godot + Python |

Koşu başında Lütuf + profil anlık görüntüsü koşu kaydına yazılır (kayıt v12 → v13; eski kayıt kayıpsız yüklenir).
Developer Mode her şeyi açar ve hesaba yazmaz; Dev Lab'a KRP ver / hesabı sıfırla (yalnız dev). Meta ekonomisi ve
kilitler yalnız Godot (DECISIONS'a yazılacak); savaş kuralını değiştiren uzmanlık efektleri Godot + Python.

## 7. Uzmanlık — ilk uygulanacak 64 düğüm (`scheduled`)

Hepsinin efekt kimliği, sayıları, tetiği, sınırı ve testi registry'de (`params`, `trigger`, `limit`, `test`).
Sayılar geçici; F8'de ölçülür. Kalan 138 düğüm GDD metniyle `planned` (amacı `intent_tr` alanında).

| Tarz | Düğümler | Örnek tanımlar |
|---|---|---|
| Merkez + yeminler | U00, U01–U05 | U00 1 puan sektör geçişi; seçili yemin kökü bedelsiz |
| Hedefleme | U06, U09, U11, UT01, UT06, UT10, UT13 | U09: kaleye ≤4 karo kuleler “önde”, diğerleri “arkada”; UT06: menzilden çıkan hedefin mermisi yeni hedefe döner; UT13: dalganın ilk elit/bossuna 2 sn odak |
| Element + DoT (Ateş) | UF01, UF02, UF03, UF04, UF05, UF07, UF09, **UF10** | UF05: 5 sn yanmamış hedefe ilk yanma +%40 süre; UF10 (keystone): yanmayla ölen 1 karo kül alanı (2 sn, yanma dps'inin %40'ı), karşılığında hedefe ilk doğrudan ateş vuruşu ×0,8 |
| Element + DoT (Zehir) | UP01, UP03, UP05, UP06, UP07, UP08, UP09, **UP10** | UP06: zehirli ölüm yığınların yarısını (en az 1) 1,5 karo içindeki en yakına geçirir, kopya tekrar yayılmaz; UP10 (keystone, zehir doktrini): tam yığın 2 düşmana, tikler ×0,8 |
| Elektrik zinciri | UE01–UE08, **UE10** | UE06: sekme +1, sekme gücü ×0,9; UE07: sekme −1, sekme düşüşü +0,10; UE10 (keystone, elektrik doktrini): sekme +2, 2. sekmeden sonra her sekme −%15, aynı hedefe iki kez yok |
| Mekanik fusion / crafting | UC01, UC03, UC05, UC07, UC09 | UC03: iki host olayından tetiklenebilen aşı tek kez (en erken) ×1,15; UC09: aynı aşı aynı hedefte 0,2 sn içinde birleşir (güç toplamı, en çok ×2) |
| Kule sayısı / tek güçlü kule | UT02, UT04, UT08, UT11, UT14, UT15, UT16, UT17, UT19, UT20, **UT22**, **UT23** | UT22 Tek Taç: kule tavanı ×0,6 (en az 3), rün çarpanı ×1,35; UT23 Dağıtık Krallık: diğer her kuleden ≥5 karo uzak kule +%15, ≤2 karo komşu −%10 (ikisi aynı profilde olamaz) |
| Tüccar ekonomisi | UM01, UM02, UM06, UM10, UM14 | UM02: her tüccarın ilk ziyaretinde bir teklif yeniden çekilir; UM14: seçilen iki etiket ×1,6 ağırlık (diğerleri sıfırlanmaz) |
| Eser uzmanlığı | UA01, UA03, UA05, UA07 | UA05 Odak Eseri: seçilen baş eserin sayıları ×1,2, diğerleri ×0,95 |

En ucuz yollar (doğrulayıcı): UE10 9 puan, UF10 10, UP10 11, UT22 13, UT23 9, UM14 6, UA05 4, UC09 5 — hepsi 48'in
altında, birkaç doktrin bir profilde birleşebilir. **UM01 GDD v1.1'de uyarlandı:** oyunda tekrar alımda fiyat artışı
olmadığı için ziyaret başına ilk alım 1 Mana Taşı ucuz. Profiller kalıcıdır; koşular arası respec bedelsiz.

## 8. Uygulama sırası (kullanıcının önceliği)

| # | Faz | İş | Kabul |
|---|---|---|---|
| 1 | **F1 Ağaç verisi + doğrulama** | ✅ bu revizyonda: importer, registry, doğrulayıcı, Python testi. Kalan: Godot tarafı yükleyici + aynı doğrulama Godot testinde | DAG, erişilebilirlik, toplamlar, durum eşlemesi |
| 2 | **F2 Kalıcı hesap + KRP cüzdanı** ✅ | `scripts/meta/account.gd` (atomik yazım, `.bak`/`.tmp` kurtarma, defterden cüzdan onarımı, kapasite satın alma, profiller), `scripts/meta/grace_tree.gd` (merkezi kural, satın alma), Dev Lab sandbox araçları, geçici ana menü + hesap/profil (`ui/meta_menu.gd`) | çift ödeme yok, `earned − spent = balance` — `tests/test_meta_account.gd` |
| 3 | **F3 KRP ödülleri** ✅ | `scripts/meta/meta_rewards.gd`: boss (harita tablosu, ilk garanti, pity, Hücum ×2 alanı), 5 POI kartı, POI pity, deneyim istatistikleri | kaydet/yükle dahil tek ödeme; POI'de gizli ek para yok |
| 4 | **F4 Lütuf → kilitler** ✅ | `scripts/unlocks.gd` `from_account` (başlangıç + sahip olunan düğümlerin `effect_id`'si), yeni kategoriler `max_rune_grade`, `max_body_grade`, `artifact_slots`, `artifact_rarity`, bayraklar (`merchant_relic_dealer`); tavanlar içeriğin üretildiği yerde (tüccar havuz/paket/zar, castle paketi, yapı ödülü, eser C01, rün/gövde birleştirme, kulede gövde yükseltme); eser yuvası ve rarity filtresi; Eser Sahafı = DM08; ana menüde geçici Lütuf sayfası (açılabilir düğümler, satın alma) | kilitli içerik hiçbir kaynaktan çıkmaz; eski kayıt kayıpsız — `tests/test_meta_unlocks.gd` |
| 5 | **F5 Meta ekranı + yeni koşu akışı** ✅ (geçici görünüm) | ana menü (Devam / Yeni Koşu / Hesap ve Profil / Lütuf Ağacı / Çıkış, pencereye ölçeklenir), koşu sonu paneli `ui/run_end.gd` (harita/dalga, bu koşunun KRP'si boss/yapı ayrımıyla, kamp bossları; Ana menü / Yeni Koşu / Tekrar Oyna = aynı tohum, yeni koşu kimliği), oyun içi “Ana menü”. Tasarlanmış ekranlar UI ajanında (Penpot sayfa 14) | 5 ekran boyutu, EN/TR eşliği — `tests/test_meta_run_end.gd` + `tests/ui/run_ui.gd` `_meta_checks` |
| 6 | **F6 Uzmanlık motoru + profiller** ✅ | `scripts/meta/spec_web.gd`: graf, kapasite, yeminler, ≥6 profil, hayalet rota + tek tık yatırım, ücretsiz sıfırla/onar, `needs_review`; etkisi olmayan düğüm yalnız planlanır | GDD §5.2 — `tests/test_meta_spec.gd` |
| 7 | **F7 İlk uzmanlık efektleri** ✅ | `scripts/targeting.gd` (DT15: önde/arkada/en güçlü/en zayıf + UP01 zehir kuralları), `scripts/meta/spec_effects.gd`, combat/Python ikizleri; kule/eser düğümleri `spec_towers.gd` / `spec_artifacts.gd` | her düğümün kendi testi — `tests/test_meta_{targeting,chain,fire,poison,craft,towers,merchant,artifacts}.gd` + Python ikizleri |
| 8 | **F8 Denge + ekonomi** ✅ (simülasyon) | `tools/meta/hrp_sim.py` (ölçülmüş ölüm dalgalarıyla oyuncu modelleri); ödül tablosu `hrp_v2` | `docs/research/meta_economy/HRP_SIM.md`; bot koşuları **koşulmadı** |
| — | Sonra | Hücum Et, katalizörler, yeni POI/aile/gövde, eser aileleri, Lanet Atlası | ayrı onay |

Her faz sonunda tam test seti (Godot, Python, render) ve TODO/DECISIONS güncellemesi. Yeni rün/kule/eser/yapı
modeli veya mekaniği bu planın kapsamında **üretilmez**.

## 9. Riskler / kurallarla uyum

- Tek oynanış değişikliği G4/G5'in kilitlenmesi (bugün açık); ilk koşudaki dalga 21 dengesi G1–G3 ile ölçülecek.
- “Kumarda oran gizli” kuralı: US07/US04/US11 (mağara riski/ödül sınıfı) `planned`; uygulanırken oran değil yalnız kat
  sınırı gösterilecek.
- DF14 (craft önizlemesi) kullanıcının “craft önizlemesi yok” kararıyla çelişiyor → `planned`, karar gelmeden açılmaz.
- “Açıklama/yardımcı alt yazı yok”: düğüm ipucu yalnız “ne açar + bedel + önkoşul”.
- DA01 tek başına yuva açmaz (GDD); eser teklifleri ilk yuva (DA02) gelince başlar (DA01+DA02 = 3 KRP).
- Penpot meta ekranları UI ajanı mevcut kiti bitirdikten sonra; kaydedilmemiş Penpot içeriği kontrolsüz silinmez/yenilenmez.
- PC yükü: bot ölçümleri ve render'lar tek tek, paylaşılan kilitle.

## 10. Açık noktalar (kararı beklemeden plana işlenmedi)

- UT22 bir kule tavanı getiriyor (oyunda tavan yok) — keystone'un bedeli olarak tasarlandı; ölçümde gözden geçirilecek.
- DM08: eser sahafı bugün eser açılınca geliyor; v1.1'de ayrıca DM08 ister (eserler başlangıçta kapalı olduğundan
  mevcut ilk koşu etkilenmez).
