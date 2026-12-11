> ARCHIVED 2026-12-11: moved from `docs/PLAN_BALANCE_V1.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# RuneCraft — Denge + Overhaul v1 iş planı (manifest)

**Tarih:** 2026-11-05 · **Sahibi:** Claude (inceleme / birleştirme), Codex c1 / c2 (sınırlı işler)
**Kaynak:** kullanıcı mesajı 2026-11-05 05:2x + kullanıcının yapıştırdığı crafting değerlendirmesi +
`docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v1.md` (önce v1; v2 ekleri sonra).

Bu belge sıranın ve kabul ölçütlerinin tek kaynağıdır. Durumlar `TODO.md` BA bölümünde tutulur.

---

## 0. Zorluk hedefi (kullanıcı kararı)

Eserler (artefakt) yokken, ilk haritada (seed rastgele, aynı kurallar):

| Oyuncu profili | Hedef sonuç |
|---|---|
| **Beceriksiz** (az okur, rastgele kurar, aşı yok / yanlış aşı) | 1. haritanın **2.–3. kampında** düşer |
| **Ortalama** (kuralları okur, makul kule + 1 katlı aşı) | 1. haritayı **tek seferde bitiremez** (son kamp / boss civarında düşer) |
| **Çok iyi** (derin aşı, sinerji, ekonomi yönetimi) | 1. haritayı **bitirir**, **2. haritada çuvallar** |

Ekonomi notu (kullanıcı): keşif gelecekte mana ve mana taşı harcatacak (keşif ışığı zaten mana yiyor;
v1 POI'leri taş da harcatacak). Bu yüzden şu an **biraz fazla mana / taş kalması sorun değil**; amaç
"443 taş hiç harcanmadan birikti" gibi tamamen ölü kaynak olmaması. Öldürme başına taş geliri sabit
(AZ5), harcama tarafı ayarlanır.

## 1. Tasarım hedefi: crafting gerçekten ödüllendirsin (kullanıcının yapıştırdığı değerlendirme)

Değiştirilmeyecekler: sınırsız iç içe aşı; farklı rün mekaniklerinin beklenmedik birleşmesi; nadir, çok
emekli kombinasyonların aşırı güçlü olabilmesi (iki ucuz Buz kulesi bütün orduyu kilitliyorsa sorun;
yüzlerce mana + birkaç Legendary eserle kilitliyorsa **sorun değil**).

Hedef güç basamakları (aynı bütçe):

| Kurulum | Beklenen |
|---|---|
| Çok sayıda basit kule | güvenilir, anlaşılır, makul güç |
| Az sayıda iyi aşılı kule (1 kat) | aynı bütçeyle rekabetçi, doğru yerleşimle daha verimli |
| Derin ve akıllı crafting (2–3 kat) | belirli düşman/dalga koşullarında **açıkça** daha avantajlı |
| Legendary eser + özel graft | nadir koşullarda aşırı güçlü, oyunu kırabilir |

Derin tarif yalnız derin olduğu için güçlü olmak zorunda değil (yanlış aşı zayıf kalabilir), ama doğru
kurulan derin tarifin avantajı **görünür** olmalı ve **yeni bir davranış** getirmeli (yalnız DPS değil).
Öğrenme eğrisi: tek rün → tek aşı → iki destek mekanik → derin dallanan ağaç. Basit rünlerle ilk
kamplar geçilebilmeli.

**Üç denge kuralı (kullanıcı, 2026-11-05 15:4x — BA2.6 sonuçlarından sonra):**
1. **Yanlış kombinasyon zayıf kalabilsin.** Sırf dört rün aşılandı diye bonus hasar, otomatik
   sinerji veya gizli güçlendirme yok.
2. **Doğru kombinasyon yeni davranış üretsin** (ör. elektrik zincirinin buz etkisini yayması); bu
   keşifler güçlü olabilir.
3. **Her ek katmanın gerçek bedeli olsun** (mana, tetik koşulu, azalan katsayı, fırsat maliyeti);
   ama derin yetenek gerçekten tetiklendiğinde etkisi fark edilsin.

İlke: **iyi tasarım yüksek yatırımın önüne geçebilsin; yüksek yatırım kötü tasarımı otomatik
kurtarmasın.** Hedef: iyi kurulmuş 4 kule × 3 katman belirli durumlarda 12 sıradan kuleyi geçsin,
ama üç kat derine indi diye otomatik kazanmasın (BA2.6 ölçümü buna yakın:
`docs/research/balance_v1/CRAFT_TARGET.md`). Kötü tasarımın güçsüz olması doğru; oyuncunun
**neden** güçsüz olduğunu anlayamaması yanlış (tetiklenmeyen yetenek ve koşulu görünmeli —
arayüz kapalı olduğu için bu ayrı bir kullanıcı kararıdır).

## 2. Faz sırası

### Faz 0 — Açık hatalar, eski işler, arayüz kapanışı (Claude, şimdi)
- AY5 pasif takma reddi gerçek nedeni söylesin; AU6 alt bildirim çift çizim / panele taşma.
- Eski `work/` kopyaları: birleştirilmiş olanlar silindi (2026-11-05); `cpu_crowd` (c1) ve `deco_v2`
  (c2) incelenip birleştirilecek.
- UI v15 (`work/ui_v15`) kalanları: moss15 bağlantısı, grade boncuğu kesikliği, armory sayacı /
  craft yeniden çizim kontrolü, GPU arayüz takımı HUD tasarım uzayına (AU5), testler, 5 çözünürlük
  GPU kabulü → birleştir. **Bundan sonra arayüz işi kapalı** (yalnız hata).

### Faz 1 — Ölçüm araçları (Codex c1)
Mevcut araçların (`tools/econ_bot.gd`, `persona_bot.gd`, `army_econ_bot.gd`, `intent_combo_probe`,
`sandbox.sh`, `play_turn.sh --serve`) üstüne, yeniden yazmadan:
1. **Sayı denetimi (number audit):** spec + koddaki her oyun sayısının tek tablo dökümü — düşman
   türü başına can / hız / zırh / taş / mana, dalga ordu boyutu ve can eğrisi (harita 1–3, kamp,
   boss), kule sınıfı başına atış aralığı / menzil / güç / hedef sayısı / nadirlik zarları, rün G1–G5
   hasar / süre / yarıçap / sayılar, pasifler, aşı katsayıları, maliyetler (rün, aşı, birleştirme,
   kule, paket, tüccar katılımı, keşif uçuşu). Kaynak dosya + satırıyla. Spec ↔ kod sapmalarını
   listeler (ör. `enemy.gd` sabit taş değerleri ↔ `economy.stones_per_kill`).
2. **Türev metrik tablosu:** her rün/grade × kule sınıfı için tek hedef DPS, kalabalık DPS (3'lü saf),
   kontrol payı, öldürme süresi (wave N normal / brute / boss), mana başına güç, taş başına güç.
3. **Eşit bütçe crafting değer testi** (kullanıcı değerlendirmesi §5): aynı mana + taş + harita +
   dalga, kurulumlar **A** çok kule aşısız · **B** az kule 1 kat aşı · **C** az kule 2–3 kat aşı ·
   **D** Buz + yayılma kontrol kilidi (+ niyet komboları A–F). Ölçülen: dayanılan dalga, kaçak,
   kale canı, donmuş pay ve süre, tetiklenen graft düğümü oranı, derin ↔ sığ gerçek fark, crafting'e
   harcanan kaynağın "bir kule daha" almaya göre getirisi. G5 birleştirme maliyeti bütçeye dahil.
4. **Profil botları:** beceriksiz / ortalama / çok iyi davranış politikaları (deterministik tohum,
   paralel değil sırayla çalışır, başsız, kilitli). Çıktı: harita/kamp/dalga ilerlemesi, ölüm noktası,
   kaynak akışı (kazanılan / harcanan / biriken mana ve taş, dalga başına), tüccar bulma maliyeti,
   keşif harcaması.
5. **Tek komut koşucu + karşılaştırma:** `tools/balance_suite.sh` (veya mevcut eşdeğeri): spec'e
   geçici yama (ör. JSON üzerine override dosyası) uygula → bütün ölçümler → eski ↔ yeni tablo.
   Kalıcı dosya yazmadan A/B. Godot + Python eşdeğerliği korunur.
Kabul: araçlar mevcut durumda çalışıp temel tabloyu üretir (`docs/research/balance_v1/BASELINE.md`),
tam testler yeşil.

### Faz 2.0 — Ön doğrulamalar ve hazırlık (Faz 2'den önce, küçük)
Faz 1.5 + BA2.6 büyük ölçüde görevini yaptı; binlerce vakalık yeni araştırma yok. Yalnız:
1. **Katman katkısı ayrımı** (`tools/craft_target`): aynı 4 kulede 2 ↔ 3 katman, aynı 3 kulede
   3 ↔ 4 katman; yerleşim ve ana rün grade'leri sabit. Düğüm başına **gerçek hasar / kontrol
   katkısı** ölçülsün (yalnız "en az bir kez tetiklendi" değil): tetiklenmiyor mu, tetikleniyor ama
   önemsiz mi, yoksa düşman zaten öldüğü için fırsat mı bulamıyor? (BA2.6 ham verisi: derin düğüm
   tetiklenme payı can arttıkça %25 → %100 çıkıyor; yani bozuk değil, fırsat sorunu olabilir.
   Bu ayrım yapılmadan derin katman **güçlendirilmez**.)
2. **Erken oyun erişimi:** W6–10 ve W11–15 için gerçekten alınabilen küçük crafting kurulumları
   (ör. toplam 4–6 aşı düğümü) ↔ aynı bütçeyle basit kuleler. Oyuncunun W16'dan önce crafting'e
   yönelmek için nedeni var mı?
3. **Düşman türleri:** aynı 16 vaka hızlı / zırhlı / boss ağırlıklı karışımda (yalnız can çarpanı
   değil). Hangi mekanik hangi tehdide karşı kazanıyor?
4. **Ölçüm açıklaması:** DPS, temizleme süresi, hedef seçimi ve tetik sıklığı ayrı raporlansın.
   (BA2.6'da 4×3 sinerji 6×2 sinerjiden daha az kontrolle çok daha hızlı temizledi: 223 ↔
   369–410 sn. Avantajı "yalnız davranış" diye açıklamak eksik.)
5. **Hazırlık (Claude):** Faz 1.5 kopyasının (`work/balance_v15`) düzeltilmiş uzman botu ve
   ölçüm araçları ana kopyaya birleştirilir. Ayrıca **uzman politikası ölçülen iyi derin tarifi
   (ör. 4×3 sinerji) gerçekten kullanmalı**: bugünkü uzman bot 12–16 kule ve en çok 3 aşıyla
   kazanıyor. Yoksa zorluk derin crafting yapmayan bir "uzmana" göre ayarlanır.
   `work/balance_final` (durdurulmuş eski Faz 2 adayı) yeni sonuçlarla karşılaştırılıp ya
   aday olarak kullanılır ya silinir (kullanıcı kararı).
6. **Hız:** ölçümler `--jobs 3–4` paralel; keşif 1/20 sn adımla **en az 5 tohumun ortalaması**
   (tek koşu kaotik), kabul ve rapor sayıları 1/60.

### Faz 2 — Nihai kapsamlı denge (Codex c2, Faz 1 araçlarıyla)
- Düşman statları, kule statları, rün statları, süreler, büyüklükler, maliyetler — hepsi.
- Sorular: kule çoğaltmak mı rün aşılamak mı mantıklı; keşif / tüccar bulmak çok mu pahalı;
  hangi rün / sınıf / pasif hiç kâr getirmiyor; ekonomi (mana / taş akışı, harcama sinkleri).
- Hedef: §0 zorluk tablosu + §1 güç basamakları ve üç kural. Her değişiklik eski → yeni ve ölçümle.
- **Zorluk nasıl artırılır:** düşman canını doğrudan 6× / 12× yapmak yok (bunlar yalnız test
  eşikleri). Önce anlamlı düşman özellikleri, zor kamp bileşimleri ve farklı karşı-stratejiler
  (hızlı akın, zırhlı ön saf, kontrol direnci olan boss, dağınık / yoğun ordu). Ekonomik ilerleme
  eğrisi birlikte ayarlanır. Rün güç katsayıları **topluca yükseltilmez**, derinlik cezası
  kaldırılmaz; yeni zorlukla test edilip yalnız aşırı güçlü / zayıf / hatalı mekanik hedefli düzeltilir.
- **Kabul ölçütleri (öneri):** normal zorlukta iyi 4×3 sinerji ile 12 basit kule arasındaki fark
  oyuncunun göreceği ölçüde (ör. aynı bantta kaçak ya da kale canı farkı) ortaya çıksın; kötü derin
  tarif basit düzenden güçlü olmasın; simple rünlerle ilk iki kamp hâlâ geçilsin.
- **Keşif yapıları (Overhaul v1, BB) bu dengeye dahil.** `data/structures_v1.json`'daki bütün sayılar
  yer tutucu; Faz 2 bunları ölçümle bağlar:
  - **Ödül büyüklüğü ilerlemeye göre ölçeklensin.** Bugün sabit +100 mana / +8 taş / G1 rün / T1
    pasif: W16'da oyuncu ~9,7 bin mana yatırmışken önemsiz. Öneri: ödül = o noktadaki beklenen gelirin
    bir payı (ör. N dalgalık gelir), harita / kamp indeksine bağlı rün grade'i ve pasif kademesi.
  - **Maliyetler gerçek karar olsun ve taş fazlasını emsin.** Kabile 8 taş, mağara 30–435 mana
    (geç oyunda önemsiz; taş 1.000+ birikiyor). Yapılar taş için ana harcama yeri adayı; Faz 2'nin
    "harita 1 sonunda kazanılan taşın ≥ %50'si harcansın" öneri hedefi yapılarla birlikte ölçülür.
  - **Sunak:** ×1,5 kutsamanın gerçek değeri `craft_target` ile (en iyi rün kutsanmış ↔ değil) ve
    dört lanetin bedeli (tüccar ×1,2, aşı ücreti ×1,25, 4 kilitli yuva, kale canı ×0,8) aynı ölçekte;
    kutsama + lanet net pozitif ama bedava olmasın.
  - **Kervan / mağara havuzları:** Godot'suz beklenen değer hesabı (ağırlık × ödül − tuzak), mağara
    derinliği başına risk ↔ getiri; "her zaman en dibe in" ya da "hiç girme" baskın strateji olmasın.
  - **Yoğunluk ve keşif:** harita başına yapı sayısı / tür ağırlıkları, keşif ışığı mana maliyeti ↔
    beklenen yapı getirisi ("keşif değer mi?" sorusunun cevabı).
  - **Seraph / boss bilgisi** eser sistemine bağlı (kapalı); oranları eserlerle birlikte ayarlanır.
  - **Araç:** profil botları yapıları kullanmalı (`player_session` `interact_poi` / `choose`); ortalama
    ve uzman politikaları basit bir yapı politikası alır, acemi rastgele. Yoksa yapı ekonomisi
    profil tablosuna hiç girmez.
- **Oyun hızı ×2 / ×3:** büyük adım ateş izi / çağrı / kalabalıkta küçük sapma yaratıyor; alt adım
  (≤ 1/60) ↔ kalabalık CPU bütçesi kararı (BA8, `docs/DECISIONS.md`).
- Teslim: `docs/research/balance_v1/REPORT.md` (Türkçe, kapsamlı: her sayı, gerekçe, ölçüm,
  bilinen sınırlar), spec yaması, testler yeşil, Python paritesi.

### Faz 3 — Kör oyuncu, 3 profil (Codex c1 + ücretsiz modeller)
- 3 kör profil (beceriksiz / ortalama / çok iyi istem kişilikleri), `play_turn.sh --serve`,
  yalnız `docs/PLAYER_GUIDE.md` + gözlem. Mümkünse paralel (her biri kendi `--out` klasörü;
  Godot kilidi simülasyonu sıralar), yoksa sırayla.
- Claude sonuçları değerlendirir, §0 tablosuyla karşılaştırır, kullanıcıya gönderir.

### Faz 4 — Overhaul v1 (denge sonrası; rakamlar yeni dengeye göre uyarlanır)
Durum: beş yapı + ortak karar ekranı **uygulandı ve birleştirildi** (BB, 2026-11-05); sayıları Faz 2'de.
Kullanıcı sırası: **önce yapılar (structure)**. v1 §8 beş keşif yapısı (Göçebe Kabile, Kadim Sunak,
Terk Edilmiş Kervan, Gizemli Mağara, Kutsal Rün Taşı) + Seraph varyantı, v1 §2.2 kamp sonrası POI
seçimi. Yapı arayüzleri **ekranın ortasında** açılır (sağ/sol panel değil) ve **oyunu durdurur**
(karar ekranı). Sonra v1 §13 sırası: yığın yaşam döngüsü → alan tikleri → eser motoru → himayeler.

**Claude, faz 0–3 sürerken:** yapıların voxel modelleri — kamp parçaları gibi basit, haritada
1×1 / 1×3 / 2×2 / 2×3 / 3×3 boyutlarda (aşırı büyük değil), `production/tileset/pipeline/generator/
decorations.py` ile, palet uyumlu, Seraph varyantı için sade işaret. Önizleme kullanıcıya.

### Varsayılan (kullanıcı bir şey demezse ve kullanım hakkı kalırsa)
Bütün fazlar bittiğinde c1 / c2 v1 belgesine göre **Kutsal Eser (artefakt) sistemine** geçer:
eser motoru, mekanikleri ve v1 §4'teki 18 eser (önce Common / Rare, sonra Epic, en son Legendary).

## 3. Kurallar
- PC yükü: aynı anda tek ağır iş; Godot `flock work/locks/godot.lock`, başsız, `nice`, zaman aşımı.
- Commit yalnız yerel; `.mcp.json`, `.cursor/mcp.json`, `opencode.json` commit edilmez.
- Tek spec (`data/rune_mechanics_v1.json`), Godot ↔ Python birlikte.
- Codex işleri `work/<görev>/`; birleştirince kopya silinir.
