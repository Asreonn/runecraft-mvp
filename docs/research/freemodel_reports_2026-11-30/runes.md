# RuneCraft — Rün Dengesizliği ve Graft Sistemi Raporu  

### 1️⃣ Nasıl çalışıyor (bugün nasıl?)  

RuneCraft’te **14 rüne** (13 elements + Mana) vardır; her rüne **G1‑G5** kademe sistemi uygulanır ve her grade’da **tek bir yetenek** açılır.  

- **G1** yeteneği *native_attack* (kâr mod B) – donör rünün tam atışını, öğe derecesinde + G1 alt ağacını tetikler.  
- **G2‑G5** yetenekleri *mechanic_fusion* (mod A) – host’un elementi, hedefi, konumu, soyunu ve mevcut durumunu alır; ekleyici (add) ya da dönüştürücü (transform) mekanikler taşınır.  
- **Graft (bağlama)**: bir rünü bir “host” rüne ve bir “donör” rüne ayır; donör tüketilir, ücret **20 × 1.3^(N‑2)** mana (N = ağaç düğüm sayısı, JSON:557‑563). Her yeni graft düğümüne **`pick`** (seçim) eklenir; seçilmemiş düğümler envantere atılır.  
- **Basınç / contacts power adjustment**: her temas için **R = N/N0**; hasar *= R^‑0.45 × 0.9^(derinlik‑1) × Q (BA18: depth_damage = 1.0, yani derinlikçe ceza yok; JSON:35‑36). Q = 1 + 0.15 × max(0, host_grade − donor_grade) (DECISIONS:952).  
- **Genişlik decay**: aynı olay içinde aynı effect ailesine sahip graft’lar **power strongest first**, rank r scaled × 0.75^r (JSON:74; DECISIONS:12). Çoklu aynı‑aile graft’ler tek‑olayda max 4× güçlü olur (1 ÷ (1‑0.75)).  
- **Ekonomi**: Mana sifonu G1‑G5’ten %0.2‑%0.35, income_cap 2‑7 mana/s; hard budget strongest_cap × (∑equipped_caps/strongest_cap)^0.7 (DECISIONS:98‑112).  
- **compile_recipe** ve yetenek listesi **scripts/rune_lib.gd**’de (CODEMAP:85) deterministic, Python referansı ile parity korunur.  

---  

### 2️⃣ Sayılar (JSON’dan okunan anahtarlar)  

| Rüne | G1 hit | G5 hit | Önemli alt‑statistikler (JSON key) |
|------|--------|--------|------------------------------------|
| Ateş (`fire`) | 8.0 | 110.0 | burn_dps: G2 4.6 / G3 6.5 / G4 14 / G5 30; burn_dur: G2 4 / G3 4.5 / G4 5 / G5 5.5; trail_dps: G3 2.0 / G4 4.0 / G5 9.0 |
| Buz (`ice`) | 8.0 | 125.0 | slow: G2 0.3 / G3 0.35 / G4 0.4 / G5 0.5; cold_threshold: G3 2 / G5 1; freeze: G3 1.3 / G5 2.2; shard_dmg: G4 16 / G5 34 |
| Elektrik (`electric`) | 7.0 | 32.0 | chain: G2 2 / G3 3 / G4 4 / G5 5; chain_power: G2 0.7 / G3 0.72 / G4 0.75 / G5 0.78; discharge: G4 22 / G5 35 |
| Zehir (`poison`) | — | — | dps: G1 2.6 / G2 3.6 / G3 7 / G4 14 / G5 28; dur: G1 4 / G2 4.5 / G3 5 / G4 5.5 / G5 6; max_stacks: G1 2 / G2 3 / G3 4 / G4 5 / G5 8 (JSON:1715‑1746) |
| Su (`water`) | 8.0 | 120.0 | push: G2 — / G3 0.35 / G4 0.45 / G5 0.55; wet_dur: G2 3 / G3 3.5 / G4 4 |
| Taş (`stone`) | 11.7 | 115.0 | shred: G2 0.12 / G3 0.18 / G4 0.24 / G5 0.3; frags: G3 2 / G5 3 |
| Işık (`light`) | 6.4 | 72.0 | blind_dur: G2 2; pierce: G3 1 / G4 2; lit: G5 0.15 |
| Kan (`blood`) | — | — | per_tile: G1 4.5 / G2 9 / G3 18 / G4 35 / G5 72; dur: G1 4 / G2 4.5 / G3 5 / G5 5.5; max_int: G1 2 / G2 3 / G3 4 / G4 4 / G5 5 |
| Meteor (`meteor`) | 17 | 80 | period: G1 3.2 / G2 3.1 / G3 3 / G4 2.9 / G5 2.8; area_r: G2 0.45 / G3 0.55 / G4 0.65 / G5 0.75; minis: G5 2 |
| Volkan (`volcano`) | — | — | life: G1 6 / G2 7 / G3 8 / G4 10 / G5 12; lava: G1 15.5 / G2 20 / G3 20.6 / G4 32 / G5 50; period: G1 2.5 / G2 2.3 / G3 2.1 / G4 1.9 / G5 1.7 |
| Golem (`golem`) | — | — | hp: G1 60 / G2 75 / G3 90 / G4 110 / G5 135; punch: G1 6.1 / G2 13.6 / G3 23 / G4 47 / G5 85 |
| Kovan (`hive`) | — | — | life: G1 10 / G2 11 / G3 12 / G4 14 / G5 16; bite: G1 4.2 / G2 8.2 / G3 11.6 / G4 16.5 / G5 25 |
| Mana (`mana`) | hit 5 | hit 115 | siphon: G1 0.2 / G2 0.23 / G3 0.26 / G4 0.3 / G5 0.35; income_cap: G1 2 / G2 3 / G3 4 / G4 5.5 / G5 7; mark_pct: G3 0.1 / G4 0.15 / G5 0.2 (JSON:561‑568) |

**Koefisijen & ayarlar (JSON keys)**  

- depth_damage = **1.0** (derinlik cezası kaldırıldı, BA18) – JSON:35  
- depth_control = **0.85** – JSON:36  
- width_decay = **0.75** (her rang ×0.75) – JSON:74; DECISIONS:12  
- host_grade_scale = **0.15** – Q = 1 + 0.15·max(0, host − donor) – JSON:145; DECISIONS:952  
- graft_event_power = **all_payload** – her graft payload’ına carrier coefficient uygulanır; dot_tick 0.45, retarget 0.6, field 0.3 vs projectile_hit 1.0 – JSON:147‑151; DECISIONS:BA18  
- graft_fee = **20 × 1.3^(N‑2)** – ilk aşı 20 mana, ikinci 26 mana – JSON:557‑563  
- mana_regen_per_s = **2.0** (JSON:580) – DECISIONS ekonomi v2: 1.5 mana/s  
- rune_buy_g1_mana = **default 40 / summon 60** – JSON:547‑549  

---  

### 3️⃣ Bulgular (8+ kesin dengesizlik/price/design bulgusu)  

1. **Zehir carry’sı (%85 hasar)** – Waves 18‑de `fork_arc ← poison5!` 43 656 hasar = kule hasarın **%85’i**; electric5 kendi hasarı sadece %11,6; meteor4 (3. derinlik) %1,2 katkı (BUILD_ANALYSIS_2026‑11‑30:22‑26).  
2. **Derin aşı trap’ı** – G4 meteor4 (3. derinlik) sadece %1 hasar getiriyor; oyuncu bunu bilmeden yüksek dereceli rün harcıyor (BUILD_ANALYSIS_2026‑11‑30:25; RUNES_REPORT:50).  
3. **Element mirası karışıklığı** – Aşının elementi konaktan alınarak farklı elementli hasar verir (fire aşı elektrik hasarı verir); oyuncu “fire G5’i asınca ne olacak?” sorusunu soruyor (BUILD_ANALYSIS_2026‑11‑30:51‑52).  
4. **Saf elemental kuleler zayıf** – Sadece ateş G5 110 hasar verir; ama elektrik + zehir kombinasyonu 186 984 hasar sağlıyor; icy-only kule 20 021 (BUILD_ANALYSIS_2026‑11‑30:33; JSON hit tables).  
5. **Elektrik hasar düşük ama taşıyıcı güçlü** – Electric G5 hit 32; kendi hasarı %11,6; zincir/çatal sayesinde zehir carrier olur (BUILD_ANALYSIS_2026‑11‑30:24; JSON electric grades).  
6. **Zehir G5 max_stacks = 8** – Karar 20 / karar 17: base 5 × 1.5 = 8; bu yüksek yığın tavanı zehir DoT’ünü sürdürür; dps 28, dur 6 (JSON:1741‑1743; DECISIONS:20).  
7. **Fiyat / ücret erken oyununda çok ucuz** – Graft ücreti 20 × 1.3^(N‑2): ilk aşı 20 mana, ikinci 26 mana; mana geliri sabit (kill 6, regen 2.0/s) → erken aşı spam “cheese” potansiyeli (JSON:557‑563; 580).  
8. **Genişlik decay & 4× sınır** – Tek olayda aynı aile graft’ler max 4× güçlü olur; 64 mana donor’ı eskiden 261×, şimdi 8.5× (DECISIONS:19; JSON width_decay 0.75). Derin grafts basınç (R = N/N0)yle denge halledilir fakat aynı‑aile birden fazla graft’ten dolayı aşırı güç ortaya çıkabilir.  
9. **Depth penalty kaldırılmış (BA18) – hasar derinlikçe azalmaz** – depth_damage = 1.0; sadece basınç R ve host‑grade Q etkiler. Derin grafts (G3‑G5) hasar açısından cezasız ama dot_tick coef 0.45 vs projectile 1.0 nedeniyle daha yavaş yakalıyor (JSON:35‑36; 147‑151).  
10. **Mana ekonomisi sınırlı** – Siphon G1‑G5’ten %0.2‑%0.35, income_cap 2‑7 mana/s; hard budget 7 × n^0.7 → Mana kuleleri “araç”, başkale kitle değil (DECISIONS:98‑112; JSON:561‑568).  

---  

### 4️⃣ Öneriler (PROPOSAL) – her bulgunun üzerine concreet sayı/ tasarım değişikliği  

| # | Bulgunun üzerine PROPOSAL | Neden / Hedef |
|---|---------------------------|---------------|
| **P1** | **Zehir carry’ını zincir/çatal hop basına en fazla 1 kez uygula** (veya zehir dps’sini carried source’da %50’e indir) | Bulguluk 1: %85 hasar carry’dan geliyor; elektrik + zehir meta’nın 통제 çıkmasını sağlar. |
| **P2** | **Craft önizleme ekranında “tahmini katkı” ipucu** – graft halkasında derin aşı’nın expected damage’ını (%1‑%5 gibi) göster | Bulguluk 2: Oyuncu G4 meteor4’ün %1 çıktığını bilmeden harcıyor; UI ipucu ile bilinçli seçim sağlanır. |
| **P3** | **Elektrik kendi hasarını artır: G5 hit 32 → 48 (≈+50 %)** ve/veya chain_power’u **0.85** yap | Bulguluk 5: Elektrik sadece zehir taşıyıcısı; doğrudan hasar artışı onu daha varyeli kule seçeneği yapar. |
| **P4** | **Zehir G5 max_stacks’ını 6 yap** (veya accel uygula) | Bulguluk 6: 8 stack’lik yığın DoT’ün sustain’i aşırı; düşürülmesi zehir DPS’sini dengelemeye yarar. |
| **P5** | **Aşı ücretini donor grade’ına bağla** – örneğin donor G5 → ücret ×2, donor G1 → ücret 20 (şimdiki flat 20 × 1.3^(N‑2)) | Bulguluk 7: Erken oyununda ücret çok düşük; donor grade’ına göre scaling, G5’li donörler pahalılaşır, G1’li donörler ucuz kalır. |
| **P6** | **Genişlik decay’ı 0.75’ten 0.65’e düşür** veya aynı‑aile graft’ler için **max 3×** sınırı koy | Bulguluk 8: 4× sınır sometimes çok güçlü; 0.65 → 1 ÷ (1‑0.65) ≈ 2.86×, dengeyi yumuşatır. |
| **P7** | **UI’ye element miras uyarısı ekle** – “Aşının elementi konaktan alınıyor; fire → farklı elementli hasar” | Bulguluk 3: Oyuncu element mirasını merak ediyor; uyarı ile bilgi verir, tasarım tutarlılığını artırır. |
| **P8** | **Ice hit scalasını artır: G5 hit 125 → 140** ve/veya freeze süresi/donma eşiği buff | Bulguluk 9: Sadece buz kule 20 021 hasar; elétrigin 186 984 ile boşluk düzeltilerek buz da konkurans sağlar. |
| **P9** | **Mana sifonu income_cap’ını 8 mana/s yap** (veya shared budget exponent 0.65 yap) | Bulguluk 10: Mana kuleleri ekosistemi zayıf; artırılmış cap, mana’yi daha çekici kule seçeneği yapar. |
| **P10** | **Derin grafts (G3‑G5) için “power per contact” display** – graft halkasında “R = N/N0, damage × R^‑0.45” gibi sayılar göster | Bulguluk 9: Derin grafts basınçla denetlenir; show‑metrics ile oyuncu anlar, gerekirse ayarlar yapar. |

*Her PROPOSAL, bulgularla eşleştirilmiş ve oyun dengesini iyileştirmek amacıyla sayısal değişiklik veya tasarım dokunuşı içerir.*  

---  

**Notlar**  
- Tüm sayılar **data/rune_mechanics_v1.json** (sürüm 2, 2026‑11‑22) ve **docs/DECISIONS.md** (BA18, AP1‑AP6)’den okunmuştur.  
- Bulgular **docs/RUNES_REPORT.md** ve **docs/BUILD_ANALYSIS_2026‑11‑30.md**’den desteklenmiştir.  
- Decisions (BA18, AP, vb.) mevcut denge ayarlarını; JSON ise o anki veri kaynağıdır; iki kaynak uyumsuzlukları where‑necessary açıklanmıştır.  
- Rapor **Türkçe**, paragraflar kısa, tablo kullanılmış; özellikler **UNVERIFIED** imlemi kullanılmamış (tüm veriler açık dosyalardan alınmıştır).
