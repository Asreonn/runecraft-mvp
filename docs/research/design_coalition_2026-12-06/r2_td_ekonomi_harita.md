<!-- td_ekonomi_harita · opencode/deepseek-v4.1-flash-free -->
## Tur 2 — çapraz sorgu

**Kapsam:** 3 zayıf fikir, 3 alınan fikir, 10 yanlış/doğrulanamayan iddia, 6 maddelik revize plan. Sayılar `work/design_coalition/repo` kopyasından; dış kaynaklar en sonda.

---

## 1. En zayıf üç fikir

### 1.1 "Destek tek vurucuyu güçlendiriyor; alan aurasına çevirelim" — Claude / "Kavşak'ı aktif edelim" — Nemotron

- **Neden yanlış:** `support_coverage.gd:200` satırında `cap = capacity`; `capacity: 0` ise tüm satırlar dönüyor. 14 destek gövdesinin **11'inde** `capacity: 0` (`supporter_bodies_v1.json`) → destek zaten menzildeki **tüm** saldırganları bufflıyor. Twins 2, tracker/sacrifice 1 ile sınırlı.
- **"Kavşak" zaten öyle çalışmıyor:** `support_crossing.coverage = {provider: overlap, r: 3.0, min_overlap: 2}`. Tetikleyen şey iki **yol** değil, iki **destek menzilinin** kesişimi. Yani "Kavşak'ı aç" mevcut davranışı değiştirmiyor.
- **Harita duvarı:** paralel kollar arası ≥3 boş karo; "hiçbir hücre iki ana yolu ≥3 karo görmüyor" (`BRIEF.md:40`). İki ana yolu tek destek menziline almak kural değil, **harita** kararı.
- **Neden sıkıcı:** Oyuncunun hissettiği "destek koyacak yer yok" sorununu değil, zaten çalışan mekaniği yeniden adlandırıyor. Destek katkısı görünmediği için "tek kule her şeyi yapıyor" hissi sürüyor.
- **Alternatif:** destek katkısını kule kartında yüzde olarak göster (`damage_ledger.gd` `support` satırı var); destek menzilini yol içinde +%20; iki yolu paylaşılan bir hatta sokan harita prototipini test et (S4).

### 1.2 "Kule fiyat eğrisi 1.26; düşürelim" — Nemotron

- **Taban yanlış:** `camps_v2.json economy.tower_price.growth = 1.18`. `1.26` sadece eski `tower_cost_growth` anahtarı; `economy.gd price_model()` onu override ediyor. Önerilen lever **zaten çekilmiş**.
- **Ölçüm:** aynı dosyanın notu — 1.18 ile 18 koşunun **16'sı** biyom 2'ye ulaşıyor; 1.26 kontrolünde 12/18. Yani "fiyatı düşür" demek, 1.18'i 1.26'ya çıkarmadıkça bir şey değiştirmiyor.
- **Asıl sorun fiyat değil, harcanmayan arz:** 24849 w13 kaybında **706 mana / 181 taş**; 96332 w15 temizliğinde **785 mana / 150 taş**. Para var, anlamlı sink yok.
- **Alternatif:** fiyatı büyütmek yerine arzı kapsama çeviren bir sink (S5).

### 1.3 "İlk koşu kaybı tasarım hedefi olmalı; 0/57 kanıt" — şeytanın avukatı

- **Kanıt yanlış:** `PROGRESSION_BALANCE.md:6`, 0/57'nin `new_runs_all_unlocked = true` ile **tam açık** hesaplarla alındığını söylüyor. Taze hesap kanıtı değil, bot politikası kalite sinyali.
- **İnsan kanıtı:** 96332 koşusu harita 1'i **5/20 kale** ile bitirdi; kayıp kaçınılmaz değil.
- **Brief çelişkisi:** kullanıcı 6 Ara'da "hardcore olmayan, kafa yormayan" istedi (`BRIEF.md:12–13, 32–33`). İlk koşuyu *kasıtlı* kaybettirmek "her koşuda biraz daha ileri" hissini ilk temasta keser.
- **Hades karşı-örneği:** God Mode her an açık, her ölümde direnç artıyor (Supergiant FAQ) — kayıp ceza değil, ayarlanabilir eğim.
- **Alternatif:** kayıp *olası* ama *hedef değil*; ölçüt "ilk 3 koşuda map 2'yi gören oyuncu oranı". Kayıp sonrası garanti KRP + "neden kaybettim" kartı.

---

## 2. Alınan üç fikir

### 2.1 Şeytanın avukatı — "hangi cepheyi bilerek zayıf bırakıyorum" + harita geçişinde reçete kaybı

- **Neden:** `_next_map` (`game.gd:1221`) yalnızca `{mana, stones, artifacts}` taşıyor; `_clear_run` (`:2695`) `inventory[i] = null` + `armory.clear()` (`:2725–2726`). 96332 logu map 2 başında **12 `buy_rune` (40–52), 6 `combine`, 1 `craft`, 2 `build`** gösteriyor — oyuncu aynı reçeteyi yeniden kuruyor.
- **Çözüm:** reçeteyi tamamen taşımak değil, **1 reçeteyi bedava yeniden kurma** veya armory'de 1 slot koruma. Böylece "her harita yeni deneyim" olur, "her harita aynı vergi" olmaz.
- **Ölçüm:** map 2 ilk 3 dalgada işlem sayısı; hedef <5.

### 2.2 Sistem tasarımcısı — garantili meta ödeme

- **Neden:** `spec_v3` 84 taş / 145 KRP; KRP boss/yapı ödülünde şansa bağlı; tek genel hasar taşı ST1 **+%6**. Kullanıcı "güçlenmiyoruz" diyor (`BRIEF.md:30–31`). İlerleme tasarımcısının "meta çeşitlilik değil güç vermeli" tezi bunun gerekçesi.
- **Çözüm:** her haritada ilk şampiyon **+3 KRP**, harita temizliği **+5 KRP**; rastgeleliği ikinci ödüle bırak. Hades'te kalıcı ilerleme + God Mode ayarı var (FAQ).
- **Fark:** Gemini'nin "garantili güç merdiveni" gibi soyut değil; para birimi, kaynak ve miktar belli, üstelik **genel güç düğümleri** hedefleniyor (filtreli +%8 DoT değil).
- **Ölçüm:** ilk 5 koşuda açılan anlamlı güç düğümü ≥1; 10 koşuda KRP eğrisi.

### 2.3 Claude — counterplay görünürlüğü (yeni armor sistemi değil)

- **Düzeltme:** armor zaten var: `combat.gd:881` `amount *= 1 - effective_armor*(1-bypass)`; normal 0.10, brute/boss 0.25, armadillo 0.30. Stone G2 `armor_shred`, Light G3 `pierce` de var. Eksik olan **görünürlük**.
- **Çözüm:** dalga önizlemesine `armor / shield / control-resistant` etiketi; rün kartında "bu rün zırhı aşar/kırar" satırı. Tam kompozisyon gösterilmez (D16).
- **Ölçüm:** oyuncunun o dalgada seçtiği rün ailesi çeşitliliği; 5 oyuncu "neden bu rünü seçtim" açıklaması.

---

## 3. Yanlış / doğrulanamayan iddialar

| İddia | Gerçek | Kaynak |
|---|---|---|
| "Kule fiyat artışı 1.26" | 1.18; 1.26 legacy anahtar, override ediliyor | `data/camps_v2.json`; `scripts/economy.gd` |
| "Dalga temizleme 50+5n+100" | `base 50 + per_wave 5`; 100 = 50 sn × 2.0 mana/sn | `data/rune_mechanics_v1.json:639–643`; log 155/160/165 |
| "Destek tek vurucuyu bufflıyor" | 11/14 gövdede `capacity: 0` = menzildeki tüm saldırganlar | `scripts/support/support_coverage.gd:200` |
| "Kavşak iki yolu birleştirir" | `provider: overlap`, `min_overlap: 2`; iki destek menzili | `data/supporter_bodies_v1.json` |
| "Sentinel tek mevcut gövde" | Başlangıç: hunter/ricochet/prism/sentinel; Sentinel tek **common**; raf `rarity: common`; 11 hasar + proximity %10–30 vs 7–9 | `data/unlocks_v1.json`; `data/tower_bodies_v2.json` |
| "Armor counterplay yok" | Var: normal 0.10 / brute-boss 0.25 / armadillo 0.30 | `scripts/combat.gd:881` |
| "Harita başına 2–3 yeni tip" | Map 1'de 8 tanıtım tipi (w3–w12); sonra yalnızca necromancer/clockwright (biyom 2) | `data/camps_v2.json kind_first_wave/kind_first_biome` |
| "Targeting derin kilitli" | `GF_targeting` tier 1, cost 1, prereq G00 | `data/meta/grace_v3.json` |
| "Rünler haritalar arası taşınıyor" | `_next_map` yalnızca mana/stones/artifacts; `_clear_run` envanter/armory temizler | `scripts/game.gd:1221, 2695, 2725–2726` |
| "0/57 taze hesap" | `new_runs_all_unlocked = true` | `docs/gameplay_v2/PROGRESSION_BALANCE.md:6` |

**Ölçüm uyarısı:** 3 gerçek koşunun 48 dalga-harita satırının **34'ünde kullanılan yapı 0**; en yüksek keşif **%18.2**. 68 eser ve onlarca yapı var ama koşu haritanın küçük bir kısmını görüyor. "Keşif içeriği zaten yeterli" diyen her plan bu sayıyla yüzleşmeli.

---

## 4. Revize plan (S1–S7)

### S1 teşhis (tek paragraf)

Oyun iki modlu: normal dalgalar formalite, boss tek gerçek test. 96332'de boss dalgaları dışında kale hasarı **0–1**; boss dalgaları **−4, −5, −5**. 4–6 kulenin yalnızca **1–3'ü** hasar veriyor (`balance_playtest_2026-12-06.md:19`). Yani sorun "kule azlığı" değil; **kapsama geometrisi** + **görünmez katkı** + **harita geçişinde reçete kaybı** + **harcanmayan geç oyun arzı**.

### S2 kimlik (tek cümle)

**RuneCraft = 3 dış kapı, 1 iç kapı, 1 kale halkası; 2–3 gövdeyle halkayı tut, dış yollarda "hangi cepheyi zayıf bırakıyorum" triyajını yap.** Slay the Spire değil; kule kompozisyonu ve konumlandırma oyunu. Planlama var, execution yok; kayıp telafi edilebilir.

### 1. S1+S2 — Teşhis ve kimlik

- **Karar:** Yeni içerik eklemeden önce kapsama ve görünürlüğü düzelt.
- **Ölçüm:** 10 insan koşusu; hasar veren kule / kurulan kule; w8 kale HP; map 2'ye ulaşma oranı.
- **Risk:** düşük; sadece ölçüm ve UI.

### 2. S3 — "Tek canavar kule" → "iki gövde, bir halka"

- **Karar:** Graft cap'i birincil lever yapmıyorum. G3 elektrik zaten 3 yetenek taşıyor (`hit/chain/conduct`); logdaki `electric3` 2 donor kullanıyor. Kapasite değil, **yanlış yoldaki kule** sorun.
- **Rol:** Her gövdeye net rol/zayıflık: Sentinel yavaş APS/kısa menzil, Marker düşük hasar/yüksek mark, Rhythm ramp. İkinci gövde "stat-stick" değil, farklı cevap.
- **Görünürlük:** Kule kartında "bu dalga hasarının %X'i destekten, %Y'si aşıdan; bu aşı tetiklenmedi" (`damage_ledger` `support`, `by_node`).
- **Ölçüm:** `intent.real.tower.<tid>` payı; tek kule ≤%60, en az 2 kule ≥%20; `DOMINANT` flag oranı.

### 3. S4 — Harita/koşu yapısı

- **Prototip:** **3 dış kapı + 1 iç kapı + 1 halka.** Dış yollar kamplarla dolu; hepsi kale çevresindeki **halkada** birleşir; tek iç kapıya halka üzerinden gidilir. Halkada 6–8 inşa hücresi; bir kule iki kapı ağzını, bir destek iki kuleyi görebilir.
- **Neden:** Bugün 4 kapı doğrudan ve bağımsız; bir yola yatırım diğerini etkilemiyor (`BRIEF.md:19–20, 40`). Halka **ortak son hat** yaratır; dış yollar triyajı korur. Halka, Gemini'nin "tek noktada birleşen yol"undan farklı: 3 girişi tek chokepoint'e sıkıştırmaz, **hangi yayı tutacağını** seçtirir.
- **Dış destek:** Kingdom Rush'ın sınırlı stratejik noktaları "az sayıda iyi nokta" ilkesini; Monster Train'in 3 katı "çok cephe + ortak sonuç" ilkesini doğruluyor (kaynaklar sonda).
- **Ölçüm:** aktif kule oranı, destek uptime, dalga başına ≥2 aktif cephe, yay başına sızıntı.
- **Risk:** yüksek; `roads_v1` sözleşmesi (`roads[0..3]`, kamp rotaları) değişir. `roads_v2` flag'i + eski save korunur.

### 4. S5 — Ekonomi/ilerleme

- **Karar (i):** Garantili KRP (2.2).
- **Karar (ii):** Gezgin tüccara **"kamp rüşveti"** paketi: bir kampın sıradaki **şampiyon olmayan** saldırısını iptal eder; 60–80 taş, tüccar başına 1. Boss satın alınamaz.
- **Neden:** 50–180 taş harcanmadan kalıyor; boss sızıntısı 4–10 kale HP. Rüşvet, boss'u nerflemeden oyuncuya "hangi cepheyi satın alarak rahatlatayım" dedirtir. Tüccar UI'si ve `attacks_left` (D16) zaten var.
- **Fark:** Gemini'nin "erken boss sızıntısını yumuşat"ı doğrudan nerf; bu, oyuncunun kaynakla satın aldığı bir triyaj.
- **Ölçüm:** kayıpta harcanmamış taş/mana; rüşvet kullanımı; boss sızıntısı başına kayıp.
- **Risk:** orta; fiyat/limit ayarı; "her boss'u satın al" olmamalı.

### 5. S6 — Karmaşıklık bütçesi

- **Karar:** 3 legibility fix; yeni sistem yok.
  1. Craft önizlemesi **opsiyonel** ("göster" düğmesi; varsayılan kapalı, eski 2026-10-30 kararı korunur).
  2. Kule kartında destek/aşı katkısı + "tetiklenmeyen aşı" uyarısı.
  3. Dalga önizlemesine `armor / shield / control` etiketi; tam kompozisyon yok (D16).
- **Bütçe:** Bu 3 fix çıkmadan yeni rün ailesi/düşman/yapı yok. Mevcut: **14 rün ailesi, 17 düşman, 68 eser, 84 spec, 71 Grace düğümü**. Sorun içerik azlığı değil.
- **Ölçüm:** 5 oyuncu "neden kaybettim" açıklaması; `SILENT`/`DOMINANT` oranı (`tools/run_log_report.py:6–9`, ana depo).

### 6. S7 — 3 haftalık sıra + kapı

- **Hafta 1:** Legibility (düşük risk) + S4 halka tasarımı.
- **Hafta 2:** `roads_v2` halka prototipi + garantili KRP + kamp rüşveti.
- **Hafta 3:** Bot A/B + 5 insan koşusu; ancak o zaman düşman tanıtım sırası.
- **Kapı:** Her adımda `tests/run.sh`, `tests/python/run.sh`, `tools/sandbox.sh`; tasarım kabulü playlog + bot; GPU yoksa host gate.

**Kesinlikle yapmayın:**

1. **Harita başına 2–3 yeni tip eklemeyin.** Map 1'de zaten 8 tanıtım tipi var (w3–w12); yenilik öne yığılmış, sonrası boş.
2. **Fiyatı düşürmeyin / başlangıç parasını artırmayın.** 706 mana / 181 taş harcanmadan kalıyor; sorun arz değil, sink.
3. **Savaş içi müdahale eklemeyin.** Rün taşıma, dalga ortası buff, taktik pause — Model A nihai; Gemini'nin bu maddesi doğrudan çelişiyor.
4. **Sentinel'in hasarını tek başına kısmayın.** Raf `common` olduğu için tek common o; önce raf/rol düzeltin.
5. **İlk koşu kaybını hedef yapmayın.** 6 Ara brief'i "hardcore olmayan" diyor; kayıp olası, hedef değil.

---

## 5. Kaynaklar

- Hades FAQ (God Mode + kalıcı ilerleme): https://www.supergiantgames.com/blog/hades-faq/
- Kingdom Rush level design (sınırlı stratejik noktalar): https://www.gamedeveloper.com/design/kingdom-rush---the-wonderful-campaign-level-design
- Monster Train (3 dikey cephe, ortak sonuç): https://www.themonstertrain.com/
- Thronefall (kısa gece savunması, her gece yeniden kurma): https://checkpointgaming.net/features/2023/08/thronefall-hands-on-preview-a-small-game-packing-a-big-punch/

**Tek cümlelik karar:** Önce kapsama ve görünürlük (halka + atıf + armor etiketi), sonra garantili meta ve taş sink'i; yeni içerik yok.
