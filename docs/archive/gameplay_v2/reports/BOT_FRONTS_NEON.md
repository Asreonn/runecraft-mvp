> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/BOT_FRONTS_NEON.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# BOT-FRONTS — Strateji Botunun Biyom-2 Cephe Kapsama ve Destekçi Düzeltmesi Raporu

## 1. Özet

Strateji botunun yeni harita geçişlerinde (özellikle Biyom 2'de) cepheleri açık bırakması, taşınan taşları harcamada dengesiz davranması, `support_architect` stratejisinin destekçi yerleştirememesi ve açılmış içerikleri yeterince değerlendirmemesi sorunları yalnızca adil gözlem (`player_obs.gd`) kullanılarak giderildi.

İlk düzeltme denemesi (`bf_after`) botu belirgin şekilde kötüleştirdi (18 koşudan 7'si Biyom 1'de öldü, ortalama dalga 20.72 → 14.83'e, Biyom-2 destekçi ortalaması 1.50 → 0.18'e düştü). Her koşunun `decisions.jsonl` ve `result.json` izleri üzerinden kök nedenler teşhis edilip düzeltildi; yeniden ölçülen `bf_after2` sürümü **tüm hesap durumlarında ve her iki politikada `bf_before`'u geçti**, Biyom 2'ye ulaşımı yeniden **18/18** yaptı ve Biyom-2'deki açık cephe ölümlerini **5/18 (herhangi açık cephe 12/18) → 0/18 (0/18)** düzeyine indirdi.

---

## 2. `bf_after` Neden Kötüleşti? (`decisions.jsonl` Kök Neden Teşhisi)

Karar izlerinin (`tests/artifacts/progression/bf_after/*/decisions.jsonl`) incelenmesi dört doğrudan tasarım hatasını ortaya çıkardı:

1. **Tüm 4 yolun Dalga 1'de sahte şekilde "düşman" (`is_hostile`) işaretlenmesi (7/18 Biyom-1 ölümünün ana nedeni):**
   - `tools/policy_brain.gd` içinde `is_hostile = is_next or attacks_left_sum > 0 or not frontier.is_empty() or camps_on_road.is_empty()` yazılmıştı. Her haritada 4 yolun **1'i tamamen barışçıl (kamp yok)**, diğer 3'ü ise Dalga 1–7 arasında sırayla açılıyor (`next_wave_fronts`).
   - Dalga 1'de keşfedilmemiş tüm 4 yol `is_hostile = true` göründüğü için, 24 taşla başlayan `advanced/supporters` ve `fully_developed/balanced` hesapları Dalga 1'de 1 aktif + **2 rastgele pasif yola** kule dikip (`0009`: `roads={2:1, 0:1, 1:1}`) tüm taş ve manasını tüketti, kule fiyatını 6 → 11 taşa şişirdi. Dalga 2'de gerçek 2. cephe (ör. 73177'de Yol 3, 73237'de Yol 2) açıldığında botun ne taşı ne manası kaldı; 73177'de 4/4 koşu Dalga 3'te öldü, 73237'de 3/4 koşu Biyom 1'de öldü.
   - Biyom 2 Dalga 1'de de aynı hata (`0007`: 119 taş, 332 mana) pasif/barışçıl yollara (ör. 73177 Yol 3) G2 rünler (2×94 mana) harcatarak gerçek Dalga 2 cephesi Yol 0'ı G1 `water` rünle bıraktı ve Dalga 24 → 19'a düşürdü.

2. **Destekçilerin kaybolması (`b2_sup`: 1.50 → 0.18):**
   - `tools/progression/policy.gd` içinde destekçi yerleşimine yapay `sup_mana_cost = float(rune_needed) * cheapest_rune` (40 mana) maliyeti konmuştu (`bf_before`'da 0.0 idi).
   - Hazırlık aşamasının başında yüksek skorlu rün birleştirme ve aşı (`combine_tower_rune` / `graft_tower`, skor 80–105) manayı 40'ın altına indirdiği anda, yalnızca 6 taş ve 0 mana gerektiren destekçiler `insufficient_mana` ile bloke oldu (`0006` Biyom 2 Dalga 1–5 izlerinde `support_core` ve `support_horizon` her dalgada `insufficient_mana` nedeniyle elendi).
   - Ayrıca sahte 4-yol `uncov` listesi nedeniyle `opening_reserve = atk_cost * uncov.size()` tüm destekçileri kilitledi.

3. **Dalga 1'de erken gövde birleştirme (`merge_matching_body`) ve 2. kule taş/fiyat şişirmesi:**
   - `bf_after` gövde birleştirme skorunu agresifçe artırdığı için 4 yol dolar dolmaz (Biyom 2 Dalga 1'de) kalan taşların tamamını (ör. `0007`'de 78 → 10 taş) G2→G3 gövde birleştirmeye harcadı, kule maliyetini Dalga 2 başlamadan 24 taşa fırlattı.
   - İlk `bf_after2` ara iterasyonunda ayrıca iki ek kusur daha yakalandı: (i) ayrık sayaçlı (`split_counters`) ucuz destekçi gövde birleştirmeleri saldırgan kule/birleştirmeleriyle aynı skor formülünü kullanıp taşları emiyordu; (ii) `higher_grade_root` destekçideki uyumlu müttefik rününü uyumsuz bir G2 rünle eziyordu; (iii) `support_architect` kümeleme ağırlığı destekçisiz (`fresh`) hesaplarda bile yol kaplamasından feragat ediyordu; (iv) `CARRY_HOST_WEIGHT["blood"] = 1.12` tek kuleli cephede düşük solo-DPS'li `blood` seçimini tetikliyordu.

4. **İkinci saldırgan vs. G3/G4 rün önceliği:**
   - Biyom 2'deki `1.85x` tehdit ölçeği sınırsız şekilde `expand_front` skoruna eklenince 2. saldırgan (skor ~90) mevcut taşıyıcıyı G2→G3'e çıkarmayı (skor ~82) bastırdı ve tahtayı çok sayıda zayıf G1/G2 kuleyle doldurdu.

---

## 3. Yapılan Değişiklikler ve Tasarım Gerekçeleri

Tüm değişiklikler yalnızca adil gözlem (`player_obs.gd`) ve oyun kurallarına dokunmadan yapıldı:

- **`tools/player_obs.gd`**:
  - Kule gözlemine `covered_roads` (menzil içi görünür yollar), ekonomiye `attacker_cost`, `supporter_cost`, `split_counters`, `supporter_buys`, açılışlara (`unlocks`) `bodies`, `attackers`, `supporters` alanları eklendi (yalnızca arayüzde görünür kamu bilgisi; keşfedilmemiş kamplar ve gelecek dalga programı kesinlikle gizli kalır).
- **`tools/policy_brain.gd`**:
  - `is_hostile` kesin adil aktiflik tanımına daraltıldı: `is_next or attacks_left_sum > 0 or prev_leaks > 0 or not seen.is_empty()`. Duyurulmamış/kampı görünmemiş yollara körlemesine kule dikilmez.
  - `opening_front_reserve(obs, fronts, extra_attacker_buy)` eklendi: ilk 6 dalgada 3 açılış cephesine ulaşana dek (veya bilinen açık cephe varken) gelecek cephelerin `1.18` büyüme adımlı taş maliyetini korur; böylece taşınan taşlar harcanırken yeni açılacak 2. ve 3. cephe asla taşsız kalmaz.
  - `supporter_covered_list()` tüm destekçi kapsam sağlayıcılarını (`circle`, `cone`, `graph`, `triangle`, `overlap`) adil geometriyle değerlendirir; `supporter_covered_families()` müttefik modunda destekçinin kapsadığı saldırganların ana rün ailelerini ağırlıklandırır (`mana` aşısını ana aile sanmaz).
  - `choose_build_cell()` `support_architect` kümelemesini yalnızca destekçi kilidi açık hesaplarda ve yol kaplamasını bozmayan ılımlı bir bağ-kırıcı olarak uygular.
  - `choose_castle_body()` ve `choose_rune_family()` sabit başlangıç (`hunter`/`fire`) yedeği yerine açılmış tüm gövde/aile havuzunu değerlendirir.
  - `plan_prep_step()` (`strategy_bot.gd` için) aynı cephe-önce, açılış rezervi ve destekçi kurallarına hizalandı.
- **`tools/craft_advisor.gd`**:
  - Veri güdümlü `score_body()` eklendi (APS, `rune_mult`, mekanik, nadirlik, destekçi `potency`/saat/kapsam).
  - `score_rune_for_need()` müttefik destekçiler için kapsanan saldırganların rün aileleriyle eşleşmeyi ödüllendirir; `CARRY_HOST_WEIGHT` tüm açılmış taşıyıcı aileleri (poison/stone/light/meteor/volcano/hive vb.) değerlendirirken tek kuleli cephede kontrol/enabler ailelerinin (`blood`/`wind`/`water`/`mana`) yanlışlıkla tek taşıyıcı seçilmesini önler.
  - Tüccar gövde/paket değerlemesi açılmış nadir gövdeleri ve destekçileri hesaba katar.
- **`tools/progression/policy.gd`**:
  - **Önce tüm aktif düşman cepheler:** `uncov` boş değilken hiçbir cepheye 2. saldırgan (`cover_all_hostile_fronts_first`) ve ücretli gövde birleştirme (`establish_opening_fronts_before_paid_merges`) yapılmaz; açılış cepheleri tamamlanmadan (`defended < 3`) açılış rezervi (`opening_reserve_atk`) korunur.
  - **Destekçiler:** Yerleşimde `mana_cost = 0.0` (gerçek oyun kuralıyla uyumlu), `empty_supporters > 0` kilidiyle aynı anda birden fazla rünsüz destekçi yığılması engellendi; `split_counters` desteklendi; `support_architect` ≥ 2 saldırganda destekçi kurar; destekçiler önce 40 manalık uyumlu G1 rün takar ve uyumlu müttefik rünleri uyumsuz yüksek seviye rünle ezilmez; destekçi gövde birleştirmeleri (`0.42x`) saldırganları boğmaz.
  - **Ölçeklenme ve sızıntı tepkisi:** G2→G3 ve G3→G4 rün birleştirmeleri (`_offer_tower_combine`) 2. saldırgan spam'ından önce gelir; ancak tek kuleyle sızdıran cephelere (`attackers == 1` ve `prev_leaks > 0`) acil 2. kule bonusu verilir.
- **`tools/strategy_bot.gd`**:
  - Harita geçişinde `g._next_map()` çift çağrısı yerine `travel`→`build` beklemesi, hazırlık adım limiti 24→48, `graft_tower` konak rün eşleştirmesi iyileştirildi.
- **`tests/test_bot_front_coverage.gd` (yeni test)**:
  - Biyom 2 geçişinde aktif cephe önceliği, pasif yola körlemesine kule dikilmemesi, açılış taş rezervinin 3. cepheyi anında karşılaması, taşınan taşların harcanması, `support_architect` destekçi yerleşimi, `PolicyBrain.plan_prep_step` uyumu, başlangıç-dışı açılmış aile/gövde seçimi ve müttefik destekçi rün eşleşmesi doğrulanır.

---

## 4. Ölçümler (`bf_before` vs `bf_after` vs `bf_after2`)

Komut matrisi: `accounts = fresh/balanced, advanced/supporters, fully_developed/balanced`, `tiers = advanced`, `policies = adaptive_generalist, support_architect`, `versions = improved`, 3 held-out seed (`73121`, `73177`, `73237`) → **18 koşu / grup**.

### 4.1 Genel Özet

| Metrik | `bf_before` | `bf_after` | `bf_after2` | Değişim (`after2` vs `before`) |
|---|---:|---:|---:|---:|
| Biyom 2'ye ulaşan koşu | 18/18 | 11/18 | **18/18** | 0 (100% korundu) |
| Biyom 3'e ulaşan koşu | 0/18 | 0/18 | **0/18** | 0 (sınır notuna bkz.) |
| Ortalama geçilen dalga | 20.72 | 14.83 | **21.67** | **+0.95** (+6.84 vs `after`) |
| Biyom-2 ortalama toplam kule | 5.00 | 4.64 | **5.50** | **+0.50** |
| Biyom-2 ortalama saldırgan | 3.50 | 4.45 | **4.50** | **+1.00** |
| Biyom-2 ortalama destekçi (tüm koşular) | 1.50 | 0.18 | **1.00** | -0.50 (aşırı 4–5 destekçi spam'ı kalktı) |
| Biyom-2 en çok hasar veren cephesi açık ölüm | 5/18 | 0/11 (4/7 B1) | **0/18** | **-5 (sıfırlandı)** |
| Biyom-2 herhangi aktif cephesi açık ölüm | 12/18 | 0/11 | **0/18** | **-12 (sıfırlandı)** |
| Biyom-2 sonu elde kalan ortalama taş | 14.7 | 15.8 | **14.4** | -0.3 |
| Koşu başı farklı gövde türü | 2.94 | 2.83 | **4.06** | **+1.12** |
| Koşu başı farklı rün ailesi | 6.00 | 5.56 | **6.00** | 0.00 |

### 4.2 Hesap Durumuna Göre Karşılaştırma

| Hesap Durumu | Metrik | `bf_before` | `bf_after` | `bf_after2` |
|---|---|---:|---:|---:|
| `fresh/balanced` | Biyom 2 / Ort. dalga | 6/6 / 21.83 | 6/6 / 20.33 | **6/6 / 22.00** (+0.17) |
| `fresh/balanced` | B2 kule / destekçi / açık-cephe ölüm | 3.67 / 0.00 / 4/6 | 4.50 / 0.00 / 0/6 | **5.00 / 0.00 / 0/6** |
| `advanced/supporters` | Biyom 2 / Ort. dalga | 6/6 / 19.67 | 3/6 / 12.67 | **6/6 / 22.17** (+2.50) |
| `advanced/supporters` | B2 kule / destekçi / açık-cephe ölüm | 6.17 / 2.83 / 0/6 (6/6 herhangi) | 5.33 / 0.67 / 0/3 | **6.00 / 1.50 / 0/6 (0/6)** |
| `fully_developed/balanced` | Biyom 2 / Ort. dalga | 6/6 / 20.67 | 2/6 / 11.50 | **6/6 / 20.83** (+0.16) |
| `fully_developed/balanced` | B2 kule / destekçi / açık-cephe ölüm | 5.17 / 1.67 / 1/6 (2/6 herhangi) | 4.00 / 0.00 / 0/2 | **5.50 / 1.50 / 0/6 (0/6)** |

### 4.3 Politikaya Göre ve Destekçi Kilidi Açık Hesaplarda Destekçi Kullanımı

| Politika | Grup | Biyom 2 | Ort. Dalga | Destekçi Açık B2 Ort. Destekçi | 0-Destekçili B2 Koşu |
|---|---|---:|---:|---:|---:|
| `adaptive_generalist` | `bf_before` | 9/9 | 21.00 | 2.00 | 0/6 |
| `adaptive_generalist` | `bf_after` | 6/9 | 15.56 | 0.33 | 2/3 |
| `adaptive_generalist` | **`bf_after2`** | **9/9** | **22.00** | **1.17** | **0/6** |
| `support_architect` | `bf_before` | 9/9 | 20.44 | 2.50 | 1/6 |
| `support_architect` | `bf_after` | 5/9 | 14.11 | 0.50 | 1/2 |
| `support_architect` | **`bf_after2`** | **9/9** | **21.33** | **1.83** | **0/6** |

> Not: `bf_before`'da `advanced/supporters` + `support_architect` koşuları Biyom 2 Dalga 1'de 4–5 boş destekçi yığıp 300–470 manayı destekçilere harcadığı için Dalga 5'te ölüyordu (73177'de W19). `bf_after2`'de destekçiler 1–3 aralığında dengelendi, sıfır-destekçi hatası tamamen giderildi (`0/6`) ve `support_architect` 73177 `advanced/supporters`'ta W19 → **W22**'ye çıktı.

### 4.4 Koşu Bazlı Tablo (`bf_before` / `bf_after` / `bf_after2`)

(`U` = en çok kale hasarı veren Biyom-2 cephesi kulesiz, `u` = en az bir aktif Biyom-2 cephesi kulesiz, `.` = tüm aktif cepheler kuleli)

| Seed | Hesap | Politika | `bf_before` | `bf_after` | `bf_after2` | Δ Dalga (`after2-before`) |
|---|---|---|---|---|---|---:|
| 73121 | fresh/balanced | adaptive_generalist | M2 W21 (t4 s0 st20 U) | M2 W22 (t5 s0 st21 .) | M2 W22 (t6 s0 st4 .) | +1 |
| 73121 | fresh/balanced | support_architect | M2 W21 (t4 s0 st20 U) | M2 W22 (t5 s0 st21 .) | M2 W22 (t6 s0 st4 .) | +1 |
| 73121 | advanced/supporters | adaptive_generalist | M2 W20 (t7 s3 st19 u) | M2 W21 (t6 s1 st6 .) | M2 W22 (t7 s2 st10 .) | +2 |
| 73121 | advanced/supporters | support_architect | M2 W20 (t6 s3 st18 u) | M2 W21 (t5 s1 st17 .) | M2 W22 (t6 s1 st23 .) | +2 |
| 73121 | fully_developed/balanced | adaptive_generalist | M2 W21 (t6 s2 st10 .) | M2 W19 (t4 s0 st6 .) | M2 W22 (t5 s1 st26 .) | +1 |
| 73121 | fully_developed/balanced | support_architect | M2 W19 (t7 s4 st3 u) | M2 W19 (t4 s0 st18 .) | M2 W21 (t6 s2 st17 .) | +2 |
| 73177 | fresh/balanced | adaptive_generalist | M2 W24 (t4 s0 st27 .) | M2 W19 (t4 s0 st25 .) | M2 W23 (t4 s0 st16 .) | -1 |
| 73177 | fresh/balanced | support_architect | M2 W24 (t4 s0 st27 .) | M2 W19 (t4 s0 st25 .) | M2 W23 (t4 s0 st16 .) | -1 |
| 73177 | advanced/supporters | adaptive_generalist | M2 W20 (t7 s3 st13 u) | M1 W3 (t3 s0 st5 U) | M2 W25 (t6 s1 st44 .) | +5 |
| 73177 | advanced/supporters | support_architect | M2 W19 (t8 s5 st8 u) | M1 W3 (t3 s0 st5 U) | M2 W22 (t7 s3 st7 .) | +3 |
| 73177 | fully_developed/balanced | adaptive_generalist | M2 W21 (t6 s2 st15 .) | M1 W3 (t3 s0 st5 U) | M2 W21 (t5 s1 st20 .) | 0 |
| 73177 | fully_developed/balanced | support_architect | M2 W22 (t3 s0 st24 .) | M1 W3 (t3 s0 st5 U) | M2 W20 (t7 s3 st12 .) | -2 |
| 73237 | fresh/balanced | adaptive_generalist | M2 W21 (t3 s0 st20 U) | M2 W21 (t4 s0 st19 .) | M2 W21 (t5 s0 st8 .) | 0 |
| 73237 | fresh/balanced | support_architect | M2 W20 (t3 s0 st11 U) | M2 W19 (t5 s0 st8 .) | M2 W21 (t5 s0 st8 .) | +1 |
| 73237 | advanced/supporters | adaptive_generalist | M2 W20 (t4 s1 st5 u) | M2 W20 (t5 s0 st8 .) | M2 W21 (t5 s1 st12 .) | +1 |
| 73237 | advanced/supporters | support_architect | M2 W19 (t5 s2 st10 u) | M1 W8 (t5 s1 st15 .) | M2 W21 (t6 s2 st6 .) | +2 |
| 73237 | fully_developed/balanced | adaptive_generalist | M2 W21 (t5 s1 st7 .) | M1 W12 (t5 s0 st73 .) | M2 W21 (t5 s1 st7 .) | 0 |
| 73237 | fully_developed/balanced | support_architect | M2 W20 (t4 s1 st7 U) | M1 W13 (t6 s1 st48 .) | M2 W20 (t5 s1 st11 .) | 0 |

---

## 5. Test Sonuçları

Godot headless kilit altında (`flock .../work/locks/godot.lock`):
- `test_bot_front_coverage.gd`: **22/22 PASS**
- `test_policy_validate.gd`: **19/19 PASS** (A1–A4 adil gözlem + V1–V9 held-out senaryolar)
- `test_progression_sim.gd`: **74/74 PASS**
- Toplam hedefli Godot politika ve ilerleme testleri: **115/115 PASS**, 0 hata.
- `bash tests/python/run.sh` (oyun kuralları/`rules/python/` değişmedi): 180s zaman aşımına kadar tüm birim testleri, monotonluk (`462/462`) ve derleyici eşliği (`3098/3098`, `219/219`, `31/31`, `650/650`, `635/635`) geçti; son adım olan `test_Z_godot_parity` 180s sınırında kesildi (kural kodu değişmediği için yeniden çalıştırılmadı).

GPU / rendered testleri (`tests/rendered.sh`) ve editör import kontrolü (`tools/import_check.sh`) `COMMON.md` kuralları gereği ana makine kapısıdır (host gate), burada çalıştırılmadı.

---

## 6. Sınırlamalar, Kayıt Göçü, Sanat İhtiyacı ve Açık Sorular

- **Oyun kuralları / denge / kayıt göçü:** Oyun mekaniği, denge sayıları, kayıt sürümü ve UI/sanat dosyalarına hiç dokunulmadı; kayıt göçü veya yeni sanat gereksinimi yoktur.
- **Biyom 3'e ulaşım (0/18) hakkında dürüst gözlem:** Tüm cepheler %100 kapatılmasına (0/18 açık cephe) ve bot daha fazla kule/gövde/destekçi kullanmasına rağmen Biyom 3'e ulaşan koşu hâlâ 0/18'dir (en iyi koşu W25 = Biyom 2 Dalga 10). Bunun iki nedeni görünüyor:
  1. `fully_developed/balanced` (ort. 20.83) hâlâ `fresh/balanced` (22.00) ve `advanced/supporters` (22.17) seviyesinin çok üzerine çıkamıyor; bunun başlıca sebebi Biyom 1'de G3→G4 yükseltmelerine harcanan mananın Biyom 2'ye taşınan başlangıç manasını `fresh`'e kıyasla azaltması ve 14 ailelik geniş havuzda düşük taşıyıcı kombinasyonlarının oluşması.
  2. Biyom 2'nin W6–W10 arası düşman HP/yoğunluk rampası, tüm 3 cephe kuleli olsa bile oyun-içi denge açısından çok sert; bu oyun denge parametresi kapsam dışı olduğu için değiştirilmedi (yalnızca gözlem olarak not düşülür).
- **Kullanıcı / Claude için açık soru (öneri):** İleride Biyom 2→3 geçişini ayrıca incelemek istenirse, `fully_developed` hesapların açtığı yüksek rün kademesi / gövde nadirliklerinin Biyom 2'de `fresh` hesaba belirgin üstünlük sağlayıp sağlamadığı ayrı bir denge geçişinde (`PROGRESSION_BALANCE.md`) değerlendirilebilir.