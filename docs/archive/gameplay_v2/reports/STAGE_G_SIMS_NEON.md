> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/STAGE_G_SIMS_NEON.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Stage G — Birleştirme Sonrası Çoklu Tohum Sefer Ölçüm Raporu (Yalnızca Ölçüm)

**Tarih:** 2026-12-02  
**Kapsam:** `work/stage_g_sims/repo/` kopyası üzerinde **hiçbir oyun sayısı, kuralı veya kodu değiştirilmeden** yürütülen 57 adet headless Model A sefer simülasyonu (`roads_rev = 2`, `roads.start_reveal_radius = 10.5`, birleştirilmiş Su Aday E: kafa sınırı 5 / +%35 / %35 sıçrama r 0.7–1.2 / yalnızca ıslak komşulara +1 kafa, Mint Licence, N18 ve yol metinleri).  
**Araçlar:** Mevcut adil bot beyni (`tools/player_obs.gd` + `tools/policy_brain.gd`) ile bit-düzeyinde birebir eşdeğer (seed 7 üzerinde `tools/strategy_bot.gd` ile doğrulandı) pasif telemetri koşucusu `tools/strategy_telemetry.gd`, toplu koşturucu `tools/run_stage_g_matrix.py`, özetleyici `tools/analyze_stage_g_matrix.py`. Tüm koşular paylaşımlı `work/locks/godot.lock` altında, `timeout 1500 nice -n 10`, en fazla 1 eşzamanlı Godot süreciyle çalıştırıldı (**57 / 57 başarılı, 0 zaman aşımı, 0 ölümcül hata, toplam 699,1 sn**).  
**Ham JSON çıktıları:** `repo/tests/artifacts/stage_g/` (`tier_ladder/`, `strategy_spread/`, `cap_ab/`, `overrides/`, `manifest.json`, `summary.json`).

> **Yöntem Notu:** Aşağıdaki **1–4. bölümlerin tamamı yalnızca ölçülen bulgulardır**. Denge değişiklik teklifleri 6. bölümde açıkça **Öneri** etiketiyle ayrılmıştır; hiçbiri alınmış karar değildir.

---

## 1. Kademe Merdiveni (`adaptive_generalist` × 3 kademe × 8 tohum, `--maps 3 --roads 1`)

Tohumlar: `1, 3, 7, 11, 19, 23, 42, 83244` (`n = 8` / kademe, toplam 24 koşu).

### 1A. Kademe Özeti (Medyan, Ortalama, IQR ve Min–Maks Yayılımı)

| Kademe | Harita-1 Geçiş | Ölüm Dalgası Medyan (Ort.) | Yayılım [IQR] / (Min–Maks) | Alınan Kule Medyan (Min–Maks) | Son Kule Taş Fiyatı Medyan (Min–Maks) | Tavan Bağlandı (`12×`) | Aşı Medyan (Min–Maks) | Aile Medyan (Min–Maks) | Şampiyon Kaçağı / Kale Hasarı Medyan (Min–Maks) | Kalan Mana Medyan (Harcanan %) | Kalan Taş Medyan (Harcanan %) | Eser / POI / Keşif (8 koşu top.) |
|---|---:|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `novice` | **0 / 8 (%0)** | **W10,0** (9,38) | [7,5–11,0] / (5–12) | 6,0 (3–8) | 19,0 (10–30) | 0 / 8 | 0,0 (0–0) | 1,0 (1–1) | 0 / 0,0 (0–4) | 266,5 (%87,6) | 20,0 (%74,4) | 0 / 0 / 0 |
| `competent` | **0 / 8 (%0)** | **W10,5** (10,75) | [10,0–11,8] / (9–13) | 6,5 (5–8) | 21,5 (16–30) | 0 / 8 | 10,0 (4–13) | 8,5 (6–10) | 1 / 4,0 (0–10) | 115,8 (%94,8) | 26,5 (%78,1) | 0 / 3 / 0 |
| `advanced` | **0 / 8 (%0)** | **W12,0** (11,50) | [10,3–12,0] / (10–13) | 7,0 (6–8) | 24,0 (19–30) | 0 / 8 | 12,0 (11–15) | 9,0 (8–10) | 1 / 5,0 (0–8) | 204,5 (%91,5) | 35,5 (%72,8) | 1 / 3 / 0 |

**Birleştirme öncesi S4 (3 tohum: `7, 11, 19`, `start_reveal_radius = 12.5` + eski Su Aday E) ile birebir karşılaştırma:**
- `novice`: `W12 / W5 / W7` → ortalama **8,00** (S4: 8,00; değişim **0,00**).
- `competent`: `W10 / W13 / W9` → ortalama **10,67** (S4: 12,33; düşüş **-1,67 dalga**).
- `advanced`: `W12 / W12 / W11` → ortalama **11,67** (S4: 12,33; düşüş **-0,67 dalga**).

### 1B. Kademe Merdiveni — Tüm 24 Koşunun Ayrıntılı Kaydı

*(Not: Her koşuda `Harita = 1` ve `H1 Geçiş = Hayır`; `Alınan Kule` toplam gövde alım sayısıdır, gövde birleştirmeleri nedeniyle final sahadaki kule sayısından yüksek olabilir. `En Çok Kaçak Veren Cephe` formatı: `R<yol> (<düşman>/<kale hasarı>)`.)*

| Kademe | Tohum | Harita | Ölüm Dalgası | H1 Geçiş | Saha / Alınan Kule | Son Fiyat / Sonraki Teklif (Taş) | Tavan `12×` | Aşı / Aile | Şamp. Kaçak / Hasar | En Çok Kaçak Cephe | Mana Kazanılan / Harcanan (Son) | Taş Kazanılan / Harcanan (Son) | Kamp Yık/Bozg/Ayak | Eser |
|---|---:|---:|---:|---|---:|---:|---|---:|---:|---|---:|---:|---|---:|
| `novice` | 1 | 1 | 11 | Hayır | 5 / 7 | 24 / 30 | Hayır | 0 / 1 | 1 / 4 | R3 (10e/13hp) | 2153 / 1777 (496) | 83 / 95 (12) | 0/1/7 | 0 |
| `novice` | 3 | 1 | 10 | Hayır | 5 / 6 | 19 / 24 | Hayır | 0 / 1 | 0 / 0 | R1 (12e/12hp) | 1875 / 1814 (181) | 58 / 71 (11) | 0/0/8 | 0 |
| `novice` | 7 | 1 | 12 | Hayır | 6 / 8 | 30 / 38 | Hayır | 0 / 1 | 0 / 0 | R0 (8e/8hp) | 2448 / 2099 (469) | 127 / 125 (26) | 1/0/7 | 0 |
| `novice` | 11 | 1 | 5 | Hayır | 2 / 3 | 10 / 12 | Hayır | 0 / 1 | 0 / 0 | R2 (15e/15hp) | 692 / 782 (30) | 7 / 24 (7) | 0/0/8 | 0 |
| `novice` | 19 | 1 | 7 | Hayır | 3 / 4 | 12 / 15 | Hayır | 0 / 1 | 0 / 0 | R1 (13e/13hp) | 1191 / 1169 (142) | 31 / 36 (19) | 0/0/8 | 0 |
| `novice` | 23 | 1 | 9 | Hayır | 3 / 5 | 16 / 19 | Hayır | 0 / 1 | 0 / 0 | R1 (14e/14hp) | 1626 / 1161 (585) | 49 / 52 (21) | 0/0/8 | 0 |
| `novice` | 42 | 1 | 10 | Hayır | 5 / 6 | 19 / 24 | Hayır | 0 / 1 | 0 / 0 | R3 (9e/9hp) | 1905 / 1822 (203) | 78 / 71 (31) | 1/0/7 | 0 |
| `novice` | 83244 | 1 | 11 | Hayır | 4 / 7 | 24 / 30 | Hayır | 0 / 1 | 0 / 0 | R2 (10e/10hp) | 2237 / 2027 (330) | 109 / 95 (38) | 0/0/8 | 0 |
| `competent` | 1 | 1 | 12 | Hayır | 7 / 8 | 30 / 38 | Hayır | 13 / 9 | 0 / 0 | R3 (9e/9hp) | 2583 / 2590 (113) | 125 / 125 (24) | 1/0/7 | 0 |
| `competent` | 3 | 1 | 10 | Hayır | 5 / 6 | 19 / 24 | Hayır | 10 / 10 | 1 / 6 | R1 (14e/19hp) | 1902 / 1948 (74) | 62 / 71 (15) | 0/0/8 | 0 |
| `competent` | 7 | 1 | 10 | Hayır | 4 / 6 | 19 / 24 | Hayır | 4 / 7 | 1 / 4 | R0 (12e/12hp) | 1925 / 1364 (681) | 65 / 71 (18) | 0/1/7 | 0 |
| `competent` | 11 | 1 | 13 | Hayır | 4 / 8 | 30 / 38 | Hayır | 10 / 6 | 2 / 10 | R0 (6e/9hp) | 2234 / 2242 (112) | 131 / 125 (30) | 1/1/6 | 0 |
| `competent` | 19 | 1 | 9 | Hayır | 5 / 5 | 16 / 19 | Hayır | 7 / 8 | 0 / 0 | R1 (15e/15hp) | 1774 / 1708 (186) | 52 / 52 (24) | 0/0/8 | 0 |
| `competent` | 23 | 1 | 11 | Hayır | 5 / 7 | 24 / 30 | Hayır | 10 / 7 | 0 / 0 | R1 (11e/11hp) | 2382 / 2304 (198) | 118 / 95 (47) | 0/0/8 | 0 |
| `competent` | 42 | 1 | 10 | Hayır | 6 / 6 | 19 / 24 | Hayır | 11 / 9 | 1 / 4 | R1 (6e/9hp) | 2003 / 2004 (119) | 76 / 71 (29) | 0/1/7 | 0 |
| `competent` | 83244 | 1 | 11 | Hayır | 7 / 7 | 29 / 36 | Hayır | 9 / 10 | 1 / 8 | R2 (9e/9hp) | 2268 / 2328 (60) | 124 / 113 (35) | 0/0/8 | 0 |
| `advanced` | 1 | 1 | 13 | Hayır | 6 / 8 | 30 / 38 | Hayır | 15 / 10 | 1 / 4 | R0 (12e/15hp) | 2784 / 2690 (214) | 139 / 125 (38) | 2/0/6 | 0 |
| `advanced` | 3 | 1 | 10 | Hayır | 6 / 6 | 19 / 24 | Hayır | 12 / 9 | 1 / 6 | R1 (9e/14hp) | 1921 / 1968 (73) | 71 / 71 (24) | 0/0/8 | 0 |
| `advanced` | 7 | 1 | 12 | Hayır | 6 / 7 | 24 / 30 | Hayır | 12 / 9 | 1 / 6 | R0 (14e/14hp) | 2733 / 2308 (545) | 134 / 95 (63) | 1/0/7 | 0 |
| `advanced` | 11 | 1 | 12 | Hayır | 5 / 7 | 24 / 30 | Hayır | 12 / 9 | 2 / 8 | R0 (5e/8hp) | 2036 / 1972 (184) | 97 / 95 (26) | 0/2/6 | 0 |
| `advanced` | 19 | 1 | 11 | Hayır | 5 / 6 | 19 / 24 | Hayır | 11 / 8 | 1 / 4 | R1 (18e/21hp) | 2177 / 2102 (195) | 80 / 71 (33) | 0/0/8 | 0 |
| `advanced` | 23 | 1 | 12 | Hayır | 5 / 8 | 30 / 38 | Hayır | 12 / 10 | 0 / 0 | R1 (13e/13hp) | 2517 / 2348 (289) | 141 / 125 (40) | 1/0/7 | **1** (`XUF09`) |
| `advanced` | 42 | 1 | 10 | Hayır | 5 / 6 | 19 / 24 | Hayır | 13 / 10 | 1 / 4 | R1 (6e/9hp) | 2014 / 1960 (174) | 76 / 71 (29) | 0/1/7 | 0 |
| `advanced` | 83244 | 1 | 12 | Hayır | 5 / 7 | 29 / 36 | Hayır | 12 / 8 | 1 / 8 | R3 (1e/8hp) | 2592 / 2434 (278) | 159 / 113 (70) | 0/1/7 | 0 |

### 1C. Dalga Bazlı Mana & Taş Gelir / Harcama Profili (`advanced`, 8 tohum ortalaması)

*(Başlangıç cüzdanı: 120 mana, 24 taş. Tüm 24 koşunun dalga bazlı kayıtları ham JSON'ların `wave_logs` dizisinde bulunur.)*

| Dalga | Hayatta Kalan (`n`) | Mana Geliri | Mana Harcaması | Dalga Sonu Mana | Taş Geliri | Taş Harcaması | Dalga Sonu Taş | Ort. Kale Hasarı | Ort. Şamp. Hasarı | Ort. Saha Kulesi |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| W1 | 8 | 176,2 | 94,0 | 202,2 | 5,0 | 6,0 | 23,0 | 0,12 | 0,00 | 1,00 |
| W2 | 8 | 172,8 | 157,0 | 217,9 | 3,6 | 8,2 | 18,4 | 1,12 | 0,00 | 2,00 |
| W3 | 8 | 191,2 | 197,8 | 211,4 | 8,1 | 8,8 | 17,8 | 0,12 | 0,00 | 2,88 |
| W4 | 8 | 199,8 | 177,5 | 233,8 | 7,2 | 12,0 | 13,0 | 1,62 | 0,50 | 3,75 |
| W5 | 8 | 201,1 | 203,5 | 231,3 | 6,6 | 4,0 | 15,6 | 1,75 | 0,00 | 3,75 |
| W6 | 8 | 222,6 | 167,5 | 286,5 | 8,8 | 8,1 | 16,2 | 1,12 | 0,00 | 4,00 |
| W7 | 8 | 234,8 | 219,8 | 301,5 | 12,4 | 6,0 | 22,6 | 0,62 | 0,00 | 4,12 |
| W8 | 8 | 233,8 | 177,0 | 358,3 | 11,1 | 5,2 | 28,5 | 1,88 | 0,00 | 4,12 |
| W9 | 8 | 265,7 | 261,4 | 362,6 | 14,4 | 16,1 | 26,8 | 2,25 | 0,50 | 4,62 |
| W10 | 8 | 202,0 | 265,0 | 299,6 | 14,5 | 5,4 | 35,9 | 2,75 | 0,75 | 4,88 |
| W11 | 6 | 232,6 | 221,5 | 369,4 | 15,0 | 12,2 | 41,8 | **4,67** | **2,67** | 5,17 |
| W12 | 5 | 112,1 | 199,2 | 317,1 | 14,0 | 10,8 | 46,8 | **4,20** | 1,20 | 5,40 |
| W13 | 1 | 18,0 | 94,0 | 213,8 | 3,0 | 0,0 | 38,0 | 4,00 | 4,00 | 6,00 |

---

## 2. Strateji Yayılımı (8 politika × `advanced` × 3 tohum: `7, 11, 19`, `--maps 1 --roads 1`)

### 2A. Politika Özeti (Medyan Ölüm Dalgasına Göre Sıralı)

| Politika | H1 Geçiş | Ölüm Dalgası Medyan (7 / 11 / 19) | Alınan Kule Medyan | Son Fiyat Medyan (Taş) | Tavan `12×` | Aşı / Aile Medyan | Destekçi Medyan | Şamp. Hasarı Medyan | Kalan Mana Medyan | Kalan Taş Medyan | Rün Mana Geliri Medyan | Keşif / POI Medyan |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `explorer` | 0 / 3 | **W13** (10 / 13 / 13) | 8 | 30 | 0 / 3 | 15 / 10 | 0 | 4 | 181,6 | 30 | 0,0 | **9 / 1** |
| `mechanic_crafter` | 0 / 3 | **W12** (12 / 13 / 11) | 7 | 24 | 0 / 3 | **16 / 10** | 0 | 4 | 102,0 | 41 | 5,4 | 0 / 0 |
| `adaptive_generalist` | 0 / 3 | **W12** (12 / 12 / 11) | 7 | 24 | 0 / 3 | 12 / 9 | 0 | 6 | 195,1 | 33 | 0,0 | 0 / 0 |
| `multi_front_defender` | 0 / 3 | **W12** (12 / 12 / 11) | 7 | 24 | 0 / 3 | 11 / 9 | 0 | 6 | 517,8 | 34 | 6,1 | 0 / 0 |
| `artifact_adapter`* | 0 / 3 | **W12** (12 / 12 / 11) | 7 | 24 | 0 / 3 | 11 / 9 | 0 | 6 | 517,8 | 34 | 6,1 | 0 / 0 |
| `concentrated_builder` | 0 / 3 | **W11** (11 / 12 / 10) | 5 | 16 | 0 / 3 | 8 / 6 | 0 | 4 | **641,8** | **61** | 21,3 | 0 / 0 |
| `economy_specialist` | 0 / 3 | **W11** (11 / 11 / 9) | 7 | 24 | 0 / 3 | 14 / 9 | 0 | 4 | 223,3 | 23 | **165,6** | 0 / 0 |
| `support_architect` | 0 / 3 | **W9** (9 / 12 / 9) | 6 | 19 | 0 / 3 | 13 / 9 | **2** | 0 | 138,9 | 21 | 2,9 | 0 / 0 |

*\* `artifact_adapter` 3 tohumun hiçbirinde eser elde edemediği için (`artifacts = 0/3`) tüm eylemlerde `multi_front_defender` ile birebir aynı yolu izledi.*

### 2B. Strateji Yayılımı — Tüm 24 Koşunun Ayrıntılı Kaydı

| Politika | Tohum | Ölüm Dalgası | Saha (Dest.) / Alınan | Son Fiyat | Aşı / Aile | Şamp. Kaçak/Hasar | En Çok Kaçak Cephe | Mana Kaz./Harc. (Son) | Taş Kaz./Harc. (Son) | Rün Mana | Keşif/POI | Kamp Yık/Bozg | Eser |
|---|---:|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---|---:|
| `concentrated_builder` | 7 | 11 | 4 (0) / 5 | 16 | 8 / 8 | 1 / 4 | R0 (13e/13hp) | 2198 / 1676 (642) | 89 / 52 (61) | 20,8 | 0 / 0 | 0 / 1 | 0 |
| `concentrated_builder` | 11 | 12 | 3 (0) / 5 | 16 | 7 / 6 | 2 / 8 | R3 (7e/10hp) | 2609 / 1694 (1035) | 91 / 52 (63) | 36,5 | 0 / 0 | 0 / 2 | 0 |
| `concentrated_builder` | 19 | 10 | 4 (0) / 5 | 16 | 9 / 6 | 0 / 0 | R1 (14e/14hp) | 1962 / 1602 (480) | 67 / 52 (39) | 21,3 | 0 / 0 | 0 / 0 | 0 |
| `multi_front_defender` | 7 | 12 | 6 (0) / 7 | 24 | 12 / 9 | 1 / 6 | R0 (14e/14hp) | 2733 / 2308 (545) | 134 / 95 (63) | 0,0 | 0 / 0 | 1 / 0 | 0 |
| `multi_front_defender` | 11 | 12 | 5 (0) / 7 | 24 | 11 / 9 | 2 / 8 | R3 (6e/9hp) | 2666 / 2268 (518) | 105 / 95 (34) | 35,8 | 0 / 0 | 0 / 2 | 0 |
| `multi_front_defender` | 19 | 11 | 5 (0) / 6 | 19 | 11 / 8 | 1 / 4 | R1 (18e/21hp) | 2177 / 2102 (195) | 80 / 71 (33) | 6,1 | 0 / 0 | 0 / 0 | 0 |
| `mechanic_crafter` | 7 | 12 | 6 (0) / 8 | 30 | 19 / 10 | 1 / 4 | R0 (13e/13hp) | 2618 / 2442 (296) | 142 / 125 (41) | 5,7 | 0 / 0 | 0 / 1 | 0 |
| `mechanic_crafter` | 11 | 13 | 4 (0) / 7 | 24 | 16 / 10 | 2 / 10 | R2 (11e/11hp) | 2212 / 2230 (102) | 122 / 95 (51) | 0,0 | 0 / 1 | 1 / 1 | 0 |
| `mechanic_crafter` | 19 | 11 | 5 (0) / 7 | 24 | 16 / 9 | 1 / 4 | R1 (19e/22hp) | 2170 / 2211 (79) | 79 / 95 (8) | 5,4 | 0 / 0 | 0 / 0 | 0 |
| `economy_specialist` | 7 | 11 | 6 (0) / 7 | 24 | 17 / 10 | 1 / 4 | R0 (11e/11hp) | 3156 / 2971 (305) | 103 / 95 (32) | 165,6 | 0 / 0 | 0 / 1 | 0 |
| `economy_specialist` | 11 | 11 | 6 (0) / 7 | 24 | 14 / 9 | 2 / 8 | R3 (8e/11hp) | 2303 / 2200 (223) | 86 / 95 (15) | 187,2 | 0 / 1 | 0 / 1 | 0 |
| `economy_specialist` | 19 | 9 | 4 (0) / 5 | 16 | 12 / 9 | 0 / 0 | R1 (11e/11hp) | 1960 / 1913 (167) | 51 / 52 (23) | 74,4 | 0 / 0 | 0 / 0 | 0 |
| `explorer` | 7 | 10 | 5 (0) / 6 | 23 | 10 / 9 | 0 / 0 | R0 (12e/12hp) | 2053 / 2032 (141) | 88 / 82 (30) | 0,0 | 10 / 3 | 1 / 0 | 0 |
| `explorer` | 11 | 13 | 6 (0) / 8 | 30 | 15 / 10 | 3 / 14 | R3 (8e/16hp) | 2243 / 2116 (248) | 124 / 125 (23) | 0,0 | 9 / 1 | 0 / 2 | 0 |
| `explorer` | 19 | 13 | 7 (0) / 8 | 30 | 15 / 10 | 1 / 4 | R2 (7e/10hp) | 2786 / 2724 (182) | 141 / 125 (40) | 37,5 | 9 / 0 | 2 / 0 | 0 |
| `artifact_adapter` | 7 | 12 | 6 (0) / 7 | 24 | 12 / 9 | 1 / 6 | R0 (14e/14hp) | 2733 / 2308 (545) | 134 / 95 (63) | 0,0 | 0 / 0 | 1 / 0 | 0 |
| `artifact_adapter` | 11 | 12 | 5 (0) / 7 | 24 | 11 / 9 | 2 / 8 | R3 (6e/9hp) | 2666 / 2268 (518) | 105 / 95 (34) | 35,8 | 0 / 0 | 0 / 2 | 0 |
| `artifact_adapter` | 19 | 11 | 5 (0) / 6 | 19 | 11 / 8 | 1 / 4 | R1 (18e/21hp) | 2177 / 2102 (195) | 80 / 71 (33) | 6,1 | 0 / 0 | 0 / 0 | 0 |
| `support_architect` | 7 | 9 | 6 (3) / 6 | 19 | 13 / 9 | 0 / 0 | R2 (10e/10hp) | 1615 / 1680 (55) | 51 / 71 (4) | 1,0 | 0 / 0 | 0 / 0 | 0 |
| `support_architect` | 11 | 12 | 5 (1) / 7 | 24 | 13 / 9 | 2 / 8 | R3 (6e/9hp) | 2651 / 2564 (207) | 98 / 95 (27) | 35,3 | 0 / 0 | 0 / 2 | 0 |
| `support_architect` | 19 | 9 | 5 (2) / 5 | 16 | 11 / 9 | 0 / 0 | R1 (18e/18hp) | 1653 / 1634 (139) | 49 / 52 (21) | 2,9 | 0 / 0 | 0 / 0 | 0 |
| `adaptive_generalist` | 7 | 12 | 6 (0) / 7 | 24 | 12 / 9 | 1 / 6 | R0 (14e/14hp) | 2733 / 2308 (545) | 134 / 95 (63) | 0,0 | 0 / 0 | 1 / 0 | 0 |
| `adaptive_generalist` | 11 | 12 | 5 (0) / 7 | 24 | 12 / 9 | 2 / 8 | R0 (5e/8hp) | 2036 / 1972 (184) | 97 / 95 (26) | 0,0 | 0 / 1 | 0 / 2 | 0 |
| `adaptive_generalist` | 19 | 11 | 5 (0) / 6 | 19 | 11 / 8 | 1 / 4 | R1 (18e/21hp) | 2177 / 2102 (195) | 80 / 71 (33) | 6,1 | 0 / 0 | 0 / 0 | 0 |

---

## 3. Toplu Telemetri Bulguları (48 Birincil Koşu)

- **Harita-1 geçiş oranı:** **0 / 48 (%0)** (tavan A/B dâhil **0 / 57**). Ölüm dalgası dağılımı: `W5: 1`, `W7: 1`, `W9: 5`, `W10: 9`, `W11: 12`, `W12: 15`, `W13: 5` (`W10–13` arası **41 / 48 = %85,4**).
- **Şampiyon kaçakları:** 48 koşuda toplam **43 şampiyon kaçağı** ve **198 nominal kale hasarı** (`outpost: 32`, `camp: 9`, `town: 2`; `fortress: 0` çünkü koşular W13'ü geçemiyor). Şampiyon kaçak dalgaları: `W4: 2`, `W9: 12`, `W10: 3`, `W11: 17`, `W12: 4`, `W13: 5`. **18 / 48 (%37,5)** koşunun öldürücü son dalgasında şampiyon kaçağı var.
- **Cephe yoğunlaşması:** Her koşuda en çok hasar veren **tek cephe**, o koşudaki toplam kale hasarının medyan **%60,0**'ını (ortalama %61,2; aralık %36,0–%95,7; IQR %45,0–%70,0) oluşturuyor.
- **Kule alımı ve tavan:** 48 koşuda görülen en yüksek kule alım sayısı **8** (`n_before = 7`, `1.26^7 = 5,042`, en yüksek tek kule fiyatı **30 taş**). `tower_price_max_mult = 12` **0 / 48** koşuda bağlandı.
- **Kamp ve eser ekonomisi:** 48 haritada toplam 384 kamptan yalnızca **15'i yıkıldı (%3,9)**, **25'i bozguna uğradı (%6,5, 0 ödül)** ve **344'ü ayakta kaldı (%89,6)**. **47 / 48 (%97,9)** koşu **0 eser** ile bitti (yalnızca `advanced_s23` 1 eser aldı: `XUF09`).
- **Görüş / keşif:** `start_reveal_radius = 10.5` ile **45 / 48** koşuda `0` keşif probu gönderildi (yalnızca `explorer` keşif yaptı: 9–10/koşu) ve **37 / 48** koşuda `0` POI etkileşimi gerçekleşti.
- **Aile dağılımı (48 koşuda görülen sıklık):** `fire: 46`, `electric: 40`, `light: 40`, `water: 38`, `stone: 38`, `mana: 38`, `ice: 36`, `poison: 36`, `wind: 31`, `blood: 14`, `golem: 1`.

---

## 4. Kontrollü A/B Deneyi: `tower_price_max_mult` (`12` vs `8` vs Tavansız)

`RUNECRAFT_BALANCE_OVERRIDE` (`scripts/data_override.gd`) üzerinden `data/camps_v2.json` dosyasının kendisine dokunulmadan, `advanced adaptive_generalist`, tohumlar `7, 11, 19`, `--maps 3 --roads 1` ile 9 koşu (`cap12 = 12.0`, `cap8 = 8.0`, `nocap = 1000000.0`).

| Varyant | `tower_price_max_mult` | Tohum | Harita | Ölüm Dalgası | H1 Geçiş | Alınan Kule | Son Kule Fiyatı | Sonraki Teklif | Tavan Bağlandı (Alım / Sonraki) | Aşı / Aile | Şamp. Hasarı | Kalan Mana / Taş |
|---|---:|---:|---:|---:|---|---:|---:|---:|---|---:|---:|---:|
| `cap12` *(varsayılan)* | 12,0 | 7 | 1 | 12 | Hayır | 7 | 24 | 30 | Hayır / Hayır | 12 / 9 | 6 | 544,8 / 63 |
| `cap12` *(varsayılan)* | 12,0 | 11 | 1 | 12 | Hayır | 7 | 24 | 30 | Hayır / Hayır | 12 / 9 | 8 | 184,2 / 26 |
| `cap12` *(varsayılan)* | 12,0 | 19 | 1 | 11 | Hayır | 6 | 19 | 24 | Hayır / Hayır | 11 / 8 | 4 | 195,1 / 33 |
| `cap8` | 8,0 | 7 | 1 | 12 | Hayır | 7 | 24 | 30 | Hayır / Hayır | 12 / 9 | 6 | 544,8 / 63 |
| `cap8` | 8,0 | 11 | 1 | 12 | Hayır | 7 | 24 | 30 | Hayır / Hayır | 12 / 9 | 8 | 184,2 / 26 |
| `cap8` | 8,0 | 19 | 1 | 11 | Hayır | 6 | 19 | 24 | Hayır / Hayır | 11 / 8 | 4 | 195,1 / 33 |
| `nocap` | 1.000.000,0 | 7 | 1 | 12 | Hayır | 7 | 24 | 30 | Hayır / Hayır | 12 / 9 | 6 | 544,8 / 63 |
| `nocap` | 1.000.000,0 | 11 | 1 | 12 | Hayır | 7 | 24 | 30 | Hayır / Hayır | 12 / 9 | 8 | 184,2 / 26 |
| `nocap` | 1.000.000,0 | 19 | 1 | 11 | Hayır | 6 | 19 | 24 | Hayır / Hayır | 11 / 8 | 4 | 195,1 / 33 |

**Sonuç (net):** `cap12`, `cap8` ve `nocap` üç tohumda da **%100 özdeş** sonuç verdi (**0 / 9** bağlanma). Nedeni tamamen matematikseldir:
- `tower_cost_base = 7`, `tower_cost_growth = 1.26`, `tower_body_price_mult = 0.85` altında:
  - `8.0×` tavanı ancak **10. kule alımında** (`n = 9`, `1.26^9 = 8,005`, yaygın G1 fiyatı **48 taş**) devreye girer.
  - `12.0×` tavanı ancak **12. kule alımında** (`n = 11`, `1.26^11 = 12,708`, yaygın G1 fiyatı **72 taş**) devreye girer.
- 57 koşunun tamamında bir haritada ulaşılan en yüksek alım sayısı **8** (`n_before = 7`, `1.26^7 = 5,042`, 30 taş; sonraki teklif `n = 8` → `1.26^8 = 6,353`, 38 taş) olduğu ve yeni haritada `_clear_run()` ile `economy.tower_buys` sıfırlandığı için **ne `12×` ne de `8×` tavanı pratikte hiç bağlanmamaktadır**.

---

## 5. Sayıların Gösterdiği En Büyük 3 Denge Sorunu (Kanıt Satırlarıyla)

### Sorun 1 — Harita-1 "Dalga 10–13 Duvarı", %0 Harita-1 Geçişi ve Sıkışmış Kademe Ayrışması
- **Kanıt:**
  - Kademe merdiveninde **0 / 24** (`novice 0/8`, `competent 0/8`, `advanced 0/8`), strateji yayılımında **0 / 24** olmak üzere **48 birincil koşunun hiçbiri Harita 1'i geçemedi** (en ileri dalga `W13`: `competent_s11`, `advanced_s1`, `mechanic_crafter_s11`, `explorer_s11`, `explorer_s19`).
  - 8 tohum medyanlarında `novice` (**W10,0**; 0 aşı, 1 aile) ile `competent` (**W10,5**; 10 aşı, 8,5 aile) arasındaki fark yalnızca **+0,5 dalgaya**, `advanced` (**W12,0**; 12 aşı, 9 aile) ile fark **+2,0 dalgaya (1,20×)** düştü. Birleştirme öncesi S4'te (tohumlar `7, 11, 19`) `competent` 12,33 ve `advanced` 12,33 idi; `start_reveal_radius 12.5 → 10.5` ve Su Aday E dengelemesinden sonra `competent` **10,67'ye (-1,67)**, `advanced` **11,67'ye (-0,67)** gerilerken `novice` **8,00'da** sabit kaldı.
  - `advanced` 8 tohumunda dalga başına ortalama kale hasarı `W1–4`'te **0,75 HP/dalga** (toplam 3,00 HP/koşu) ve `W5–8`'de **1,34 HP/dalga** (5,38 HP/koşu) iken, 3 cepheli dalgaların açıldığı `W9–13` penceresinde **11,62 HP/koşuya** fırlıyor (`W11` ort. **4,67 HP**, `W12` ort. **4,20 HP**; toplam kale hasarının **%58,1**'i W9 sonrasında oluşuyor).
- **Kök neden:** `bounded_exp` tehdit (`1.09^w`) × HP (`1.095^w`) bileşik artışı `W9` 3-cephe açılışı ve şampiyon dalgalarıyla aynı pencerede üst üste biniyor; bu sırada savunmalar hâlâ G3 rün + 5–6 kule düzeyinde kalıyor.

### Sorun 2 — Şampiyon Kaçağı Cezalandırma Sarmalı ve Neredeyse Sıfır Eser Ekonomisi (%97,9 koşuda 0 eser)
- **Kanıt:**
  - 48 birincil koşuda **43 şampiyon kaçağı** toplam **198 nominal kale hasarı** verdi (tüm kaçak hasarının %20,0'ı; `advanced` `W9–13` penceresinde **36 / 93 HP = %38,7**). Koşuların **18 / 48 (%37,5)**'inde öldürücü son dalgada şampiyon kaçağı yer aldı (ör. `advanced_s83244` W11'de tek `town` şampiyonu 8 HP vurarak kaleyi 16→4'e düşürdü; `explorer_s11` 3 şampiyon kaçağından 14 HP yedi; `competent_s11` 2 şampiyon kaçağından 10 HP yedi).
  - İlk kaçakta anında bozgun (0 taş, 0 eser) + kamp saldırı sayaçlarının geç bitmesi birleşince 48 haritadaki **384 kamptan yalnızca 15'i (%3,9) yıkılabildi**, **25'i (%6,5) ödülsüz bozguna uğradı**, **344'ü (%89,6) ayakta kaldı**.
  - `outpost` kamplarının `relic = 0.0` olması (43 şampiyon kaçağının 32'si `outpost`) ve `camp`/`town`/`fortress` kamplarının çoğunlukla W11–15'e sarkması yüzünden **47 / 48 (%97,9) koşu 0 eserle bitti** (tek eser: `advanced_s23` → `XUF09`).
  - Doğrudan etki: `artifact_adapter` 3 tohumun hiçbirinde eser görmediği için `multi_front_defender` ile **satır satır özdeş** kaldı (`W12/12/11`, `M_end 544,8/517,8/195,1`, `S_end 63/34/33`). V2 eser katmanı Harita-1 akışında pratikte devreye giremiyor.

### Sorun 3 — Geç Dalga Harcanamayan Çift-Para Birikimi, Bağlanmayan Kule Tavanı ve Zayıf Arketip Getirisi (`support_architect` / `economy_specialist`)
- **Kanıt:**
  - `advanced` 8 tohumunda botlar ölürken medyan **204,5 mana** (en yüksek **544,8** `advanced_s7`; strateji yayılımında `concentrated_builder_s11` **1.034,5 mana**) ve medyan **35,5 taş** (en yüksek **70 taş** `advanced_s83244`, **63 taş** `advanced_s7`) harcamadan bırakıyor. `advanced` taş harcama oranı medyan **%72,8**; dalga sonu taş bakiyesi `W9` 26,8 → `W10` 35,9 → `W11` 41,8 → `W12` **46,8** şeklinde sürekli artıyor.
  - İki fiyat uçurumu W9–12'de kilit yaratıyor:
    1. **Mana tarafı:** Doğrudan G3→G4 kök yükseltmesi ~555–585 mana (`8×` artan G1 maliyeti + 110 birleştirme + 30 kök değişim) istediği için `200–550` mana aralığı ölü bölgeye dönüşüyor (ör. `advanced_s7` W11'de `583,5 mana` ve `53 taş` ile **0 eylem** yapıp W12'de öldü).
    2. **Taş tarafı:** Gövde birleştirme alımları da `economy.tower_buys` sayacını artırdığı için 7.–8. alımlar `24–30` taşa, G2 gövde birleştirmesi `57–70+` taşa çıkıyor; üstelik `tower_price_max_mult = 12` (ve `8`) hiç bağlanmıyor (**0 / 57**).
  - **Arketip dengesizliği:**
    - `support_architect` tüm 8 politika içinde **sonuncu** oldu (medyan **W9**: `9 / 12 / 9`, `adaptive_generalist`'ten -3 dalga geri). Destekçi kuleleri saldırganlarla aynı `1.26^n` taş merdivenini tükettiği için (`support_architect_s7` 3 destekçi alıp W9'da 4 taşla öldü) cephe ateşi yetersiz kalıyor.
    - `economy_specialist` sondan ikinci (medyan **W11**: `11 / 11 / 9`); tüm koşu boyunca ürettiği toplam rün manası yalnızca `74,4–187,2` (toplam mana gelirinin %3,8–%8,1'i), adadığı kule slotunun ateş gücü kaybını telafi edemiyor.
    - Buna karşılık `explorer`, `start_reveal_radius = 10.5` altında keşif yapan **tek** politika (`9–10` keşif/koşu) olarak en yüksek medyan dalgaya (**W13**: `10 / 13 / 13`) ulaştı; sıradan politikalar ise `r = 10.5`'te neredeyse hiç keşif/POI açmıyor (`45/48` sıfır keşif, `37/48` sıfır POI).

---

## 6. Öneriler *(Tümü yalnızca "Öneri"dir — kullanıcı/Claude onayı olmadan uygulanmaz)*

1. **Öneri (Harita-1 W9–15 eğrisi ve kademe ayrışması):** Harita-1 `bounded_exp` bileşik büyümesini hafifçe gevşetmek — ör. `hp_curve.growth` `1.095 → 1.075–1.080` ve/veya `threat_rate` `1.09 → 1.075` (Harita 2–3 `map_mult` korunarak) — böylece `novice` W8–10 bandında elenirken `competent` W12–14'e, `advanced` ise Harita-1'i %50–75 oranında geçip Harita 2'ye ulaşacak şekilde ayrışır.
2. **Öneri (Eser erişilebilirliği ve kamp temposu):** `outpost` şampiyonu kesildiğinde küçük bir eser şansı (`relic: 0.0 → 0.25–0.35`) veya ilk yıkılan kampa garantili bir ortak/nadir eser eşiği eklemek; ayrıca `camp` (3 saldırı) ödülünün en az 1–2 kez W7–10 aralığında oyuncunun eline geçmesiyle V2 eser katmanını Harita 1 ortasında gerçekten aktif kılmak.
3. **Öneri (Kule fiyat tavanı ve destekçi/birleştirme taşı ekonomisi):**
   - `tower_price_max_mult = 12` mevcut `growth = 1.26` ile hiç bağlanmadığından, ya kule fiyat büyümesini hafifletip (`1.26 → 1.20–1.22`) tavanı anlamlı bir üst sınıra çekmek (`max_mult = 6.0` → 9. alımda bağlanır) ya da **destekçi gövdeleri** ve/veya **gövde birleştirme alımları** için `tower_buys` artışını yarıya/ayrı sayaca almak (`support_architect`'in saldırgan kule maliyetini şişirmesini önlemek için).
4. **Öneri (G4 mana uçurumu ve Mana rünü ROI):** G4 doğrudan mağaza maliyetindeki `rune_price_growth` bileşmesini yumuşatmak veya G3→G4 kademesindeki `combine_fee` sıçramasını (`+110` → daha kademeli) incelemek; `economy_specialist` için Mana rünü erken-dalga gelir tavanını (`income_cap`) W1–8'de bir kule slotunu telafi edecek düzeyde ölçmek.
5. **Öneri (Bot gözlem / değerlendirme ayrımı):** Bir sonraki kalibrasyon turunda, `advanced` botun `stones = 50–70` ile `act = 0` kalmasının ne kadarının oyun maliyeti, ne kadarının `policy_brain.gd`'deki `stone_surplus` (`>= 2×tower_cost`) / `deficit <= 1.2` eşiğinden kaynaklandığını ayırmak için `policy_brain.gd` eşik hassasiyet testi yapılmalıdır.