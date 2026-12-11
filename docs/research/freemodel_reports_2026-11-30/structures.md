Now I have all the data. Let me write the comprehensive Turkish report.

# RuneCraft — Yapılar ve Meta İlerleme Analiz Raporu

## 1) Nasıl Çalışıyor

**Yapılar (structures.gd:1-984, structures_v1.json)** — Haritada 5 POI türü spawn olur: **Altar ( kutsama+lanet)**, **Mağara (10 derinlik)**, **Kervan (şans tabanlı)**, **Kabile (mana taşı ile keşif açar)**, **Runetaşı (tek seçim)**. Her POI `structures_v1.json`'dan veri okur, `progression` blokundaki `per_map`/`per_camp`/`per_depth` katsayılarıyla maliyet/ödüller ölçeklenir (structures.gd:21-24). Mağara "çanta" mekanizması kullanır: her derinlikte ödül çantaya atılır, `trap` çıkarsa çanta yanar ve mağara kapanır (structures.gd:639-654). Altar `blessing.multiplier=1.5` ile rüne kutsama verir ama **her kutsama bir lanet çeker** (greed/heavy_magic/sealed_bag/fragile_throne) (structures_v1.json:193-214, structures.gd:314-333). Kabile 80 mana taşı ödeyip gizli POI'leri açar (structures_v1.json:58, structures.gd:300-306). Seraph %12 şansla doğar, %50 kazanma şansı; kayıp = POI kaybolur, kazanç = 2 hak (structures_v1.json:46-52). HRP kartları POI başına bir seferlik şansla eklenir (meta_rules_v1.json:189-220).

**Grace Ağacı (grace_v3.json)** — **Lütuf (kalıcı)** ağacı, Grace Point (GP) harcanır. 5 dal: rün aileleri (fire→meteor→volcano, water→poison→stone→wind, electric→light→blood→mana, ice→golem→hive), kule gövdeleri (4 başlangıç + destek çubuğu), eşya/rarity/grade kapıları (G4/G5, B4/B5, D2/D3, LEG). G4=2 GP (3 yeni aile + 1 cross-craft), G5=3 GP (5 aile + 1 cross-craft + 3 boss). Toplam ~80+ node, maliyet 0–3 GP.

**Specialization Web (spec_v3.json)** — **Uzmanlık (run-bazlı)** ağacı, HRP harcanır. 9 dal: DoT, Alan, Kontrol, Crit, Kule, Zincir, Aşı, Tüccar, Eser. Node tier: small(1), notable(2), keystone(3). Keystone'lar güçlü trade-off sunar (ör. SD6: tick rate +100% ama DoT hasarı -40%). Kapasite: 0→48 slot, slot başına 1 HRP (meta_rules_v1.json:134-138). Bridge bağlantıları dal arası geçiş sağlar (spec_v3.json:3123-3164).

---

## 2) Sayılar

| Kategori | Değer | Kaynak |
|----------|-------|--------|
| **Altar kutsama çarpanı** | 1.5× (hasana/main effect paramlarına) | structures_v1.json:61 |
| **Lanetler** | 4 tür (greed 1.2× tüccar, heavy_magic 1.25× aşı, sealed_bag 4 slot kilit, fragile_throne 0.8× kale HP) | structures_v1.json:193-214 |
| **Seraph** | %12 doğum, %50 kazanma, normal 1 hak / kazanç 2 hak | structures_v1.json:47-50 |
| **Kabile maliyeti** | 80 mana taşı (progression: per_map 0.75, per_camp 0.25) | structures_v1.json:58, 224-227 |
| **Mağara derinlik maliyetleri (10)** | Toplam 855 mana + 170 stone (ort. 85.5/17) | structures_v1.json:86-109 |
| **Mağara progression** | Mana per_map 1.0/per_camp 0.4, Stone per_map 0.5/per_camp 0.25 | structures_v1.json:228-235 |
| **Kervan havuzu** | mana %22, stone %22, rune %20, stones_quote %15, body %15, trap %6 | structures_v1.json:135-160 |
| **Mağara havuzu (base)** | empty %22, mana %25, stone %25, rune %15, stones_quote %10, artifact_token %3 | structures_v1.json:161-186 |
| **Mağara derinlik 3+ havuzu** | empty %15, rune %35, stones_quote %20, body %8, trap %2 | structures_v1.json:335-364 |
| **Mağara derinlik 7+ havuzu** | empty %32, rune %25, trap %15, artifact_token %3 (mana/stone %5'e düşer) | structures_v1.json:485-518 |
| **Runetaşı havuzu** | mana, stone, rune (eşit şans, ağırlık yok) | structures_v1.json:187-191 |
| **Ödül baz değerleri** | mana 160, stone 24, trap -50 mana, rune G1, body common | structures_v1.json:112-133 |
| **Grace G4/G5 maliyeti** | G4=2 GP, G5=3 GP (toplam 5 GP) | grace_v3.json:554-645 |
| **Grace G4/G5 gereksinimleri** | G4: 1 yeni aile + 1 cross-craft; G5: 3 aile + 1 cross-craft + 3 boss | grace_v3.json:592-644 |
| **Spec kapasite** | 0→48 slot, 1 HRP/slot | meta_rules_v1.json:134-138 |
| **HRP boss ödülü (Harita 1)** | %14 şans, 1 adet (ilk boss garanti 1) | meta_rules_v1.json:150-168 |
| **HRP boss ödülü (Harita 3)** | %24 şans, 1 adet (%90) / 2 adet (%10) | meta_rules_v1.json:170-182 |
| **HRP POI pity** | 10 POI sonrası garanti | meta_rules_v1.json:191 |
| **HRP POI şansları** | tribe %5, altar %6, caravan %7, cave %6 (min d2), runestone %6 | meta_rules_v1.json:193-219 |

---

## 3) Bulgular (min 8 somut bulgu)

| # | Bulgu | Neden (Sayılarla) | Kaynak |
|---|-------|-------------------|--------|
| 1 | **Altar dominant: kutsama 1.5× ama lanet maliyeti çok düşük** | 1.5× hasar çarpanı (damage_params 10, main_effect_params 9) devasa; lanetler: greed 1.2× tüccar fiyat, heavy_magic 1.25× aşı maliyeti, sealed_bag 4 slot (24 yuvanın %16.7'si), fragile_throne 0.8× kale HP. Lategame'de 4 lanet yığılır: 1.2×1.25×1×0.8=1.2 net zarar vs 1.5× kutsama = **net +25% güç**. Risk/ödül dengesiz. | structures_v1.json:61-83, 193-214; structures.gd:328-333 |
| 2 | **Mağara derinlik 1-2 "empty" ağırlıklı, ödüllsüz** | Derinlik 1-2: empty %22, mana/stone %25. Derinlik 3'te empty %15'e düşer, rune %35'e çıkar. **İlk 2 derinlik "maliyet öde, boş al" tuzağı**. Toplam 10 derinlikte 855 mana + 170 stone harcanır; ortalama ödül (beklenen değer hesaplaması): ~120 mana + 18 stone + %15 rune G2-3. **Net mana/stone kaybı**. | structures_v1.json:282-364, 112-133; structures.gd:76-96 |
| 3 | **Mağara trap = çanta yanar, TÜM yatırım kaybolur** | Trap weight: derinlik 1-2: %0, derinlik 3-6: %2, derinlik 7-10: %15. Derinlik 7+ trap %15 ile "high risk high reward" ama çanta yanması **önceki 6 derinliğin tüm kazancını siler**. Beklenen değer: derinlik 7'de trap olasılığı %15, çanta değerliyse catastrophic loss. | structures_v1.json:485-518; structures.gd:639-654 |
| 4 | **Kervan trap = -50 mana, weight %6 ama maliyet yok** | Kervan bedelsiz (costs: 0), trap weight %6 → -50 mana. **Bedelsiz yapı için trap kabul edilebilir** ama pozitif EV: mana %22 (160×0.22=35.2), stone %22 (24×0.22=5.3), rune %20 (G1≈40 mana), body %15, stones_quote %15. Toplam EV ≈ **+80 mana eşdeğeri** → **kervan net kazançlı, risk düşük**. | structures_v1.json:135-160, 112-133; structures.gd:35-44 |
| 5 | **Kabile 80 stone = pahalı, progression ile artar** | 80 stone = 10 kule (G1 kule 8/10 stone). Progression: per_map 0.75, per_camp 0.25 → Harita 3, Kamp 5'te 80×(1+2×0.75+4×0.25)=80×3=**240 stone**. Sadece 2-3 POI açar. **ROI düşük**, lategame'de erişilemez hale gelir. | structures_v1.json:58, 224-227; structures.gd:35-38 |
| 6 | **Runetaşı tek seçim, havuz dar (3 öğe), progression hiç yok** | Havuz: mana/stone/rune (eşit şans). `reward_config` progression uygular ama `pools.runestone` depth-based değil (structures_v1.json:187-191). Derinlik parametresi yok, her runestone aynı. **Runestone lategame'de G1 rune verir (progression grade max 5 ama base G1)** → zayıf ölçekleme. | structures_v1.json:187-191, 255-262; structures.gd:65-72 |
| 7 | **Grace G4/G5 gate'leri "varied play" ama ölçülebilir statler zayıf** | G4: 1 yeni aile + 1 cross-craft. G5: 3 aile + 1 cross-craft + 3 kamp bossu. `families_used_in_combat` set-based, `cross_family_crafts` count. **Yeni aile kazanımı RNG'ye bağımlı** (merchant/POI drop). 3 kamp bossu = 1 harita tamamlamak. G5 için ~3-4 harita gerek → **pacing yavaş, GP birikimi yavaş** (GP kaynağı: level-up, camp boss, map complete). | grace_v3.json:554-645; meta_rules_v1.json:31-61, 63-132 |
| 8 | **Spec keystone trade-off'lar dengesiz (SD6 vs SD7)** | SD6: tick rate +100% (more), DoT dmg -40% (more). SD7: tick rate -34%, DoT dmg +60%. **SD6 net DoT DPS: 2.0 × 0.6 = 1.2× (+%20)**. SD7 net: 0.66 × 1.6 = 1.056× (+%5.6%). **SD6 kesin üstün** → SD7 "dead option". Benzer: ST9 (4 kule, +75% rune power, +10% atk spd) vs ST10 (-30% kule maliyeti, -12% rune power) — ST9 lategame'de dominant. | spec_v3.json:239-306, 1751-1833 |
| 9 | **Spec mana dalı (SN4 keystone) -8% hasar trade-off çok hafif** | SN4: mana_income +30% (more), kill_mana +15% (more), damage -8% (more). Economy v2'de mana investment ×1.7-2.5 hedef (DECISIONS.md:18). +30% income +15% kill mana = **~+45% mana** için sadece -8% hasar → **kesin alınır, trade-off yok denecek kadar zayıf**. | spec_v3.json:3078-3121; DECISIONS.md:75-122 |
| 10 | **Seraph %12 şans, %50 kazanma = %6 expected value, ama kayıp = POI tamamen kaybolur** | Seraph win: 2 hak (extra reveal/altar/tribe). Loss: POI vanished. Expected value: 0.12 × (0.5 × 2_hak_value - 0.5 × POI_value). POI value (cave/altar) yüksek. **Risk asimetrik: kayıp çok ağır**. | structures_v1.json:46-52; structures.gd:294-298, 572-586 |
| 11 | **Artifact_token ödülü (weight %3 cave, %0 caravan base) "Kadim eser — yakında" placeholder** | structures_v1.json:131, 184, 306, 516. `artifact_token` reward_config boş (structures_v1.json:131). `Packs.removed_value` ile stone quote'a çevrilir ama artifacts henüz aktif değil (structures_v1.json:47: enabled:false). **Dead reward slot** — weight boşa harcanıyor. | structures_v1.json:131, 184, 306, 516, 47; structures.gd:404-409 |
| 12 | **Stones_quote (eski passive ödülü yerine) progression tier 5'e kadar ama cave pool'da derinlik 7+ weight %15** | structures_v1.json:124-127, 263-269, 472-483. Tier 5 = legendary body shop value. Cave derinlik 7+ weight %15 stones_quote + %15 trap = **%30 "high variance" slot**. Trap çantayı yakar, stones_quote stone verir — anti-synergy. | structures_v1.json:263-269, 472-483; structures.gd:398-409 |

---

## 4) Öneriler (PROPOSAL)

| # | Öneri | İlgili Bulgu | Tip |
|---|-------|--------------|-----|
| 1 | **Altar lanet çekme şansını azalt veya lanet etkilerini zayıflat** — örn. `max_stacks: 1` → `max_stacks: 1` kalsın ama `multiplier`ları: greed 1.1, heavy_magic 1.15, sealed_bag 2 slot, fragile_throne 0.9 yap. Veya kutsama çarpanını 1.5→1.35 indir. | #1 | PROPOSAL |
| 2 | **Mağara derinlik 1-2 empty weight %22→%10, mana/stone %25→%30; derinlik 3-6 rune weight %35→%25, body ekle %5** — erken derinlikler "boş" hissetmesin, orta derinlikler rune yoğunluğunu biraz dağıtsın. | #2 | PROPOSAL |
| 3 | **Mağara trap: çantayı yakmak yerine "çantadaki en değerli ödülü sil" veya "yarı mana/stone kaybı" yap** — total loss frustrasyonu azalır, risk hâlâ vardır. Veya trap weight derinlik 7+ %15→%10, stone_quote %15→%20. | #3 | PROPOSAL |
| 4 | **Kabile maliyeti: base 80→60 stone, progression per_map 0.75→0.5, per_camp 0.25→0.15** — lategame'de erişilebilir kalsın. Veya "kabile üyesi" passive: her kamp sonrası 1 stone income. | #5 | PROPOSAL |
| 5 | **Runetaşı: pool'a `stones_quote` ve `body` ekle, progression `per_depth: 0.2` ile grade/tier artsın** — lategame'de G3-4 rune / uncommon body verebilsin. Şu an sadece G1. | #6 | PROPOSAL |
| 6 | **Grace G5 gereksinimini "3 kamp bossu" → "2 kamp bossu + 1 harita tamamla" yap** — pacing 3-4 haritadan 2-3 haritaya düşer. GP kazanım hızı artırılmazsa gate erteleme. | #7 | PROPOSAL |
| 7 | **Spec SD7'yi buff et: tick rate -34%→-20%, DoT dmg +60%→+80% (net 1.32× vs SD6 1.2×)** — iki keystone dengeli olsun. ST10 için: -30% cost → -40%, -12% rune power → -5%. | #8 | PROPOSAL |
| 8 | **Spec SN4 damage penalty -8%→-15% veya mana_income +30%→+20%** — mana dalı "must pick" olmasın, trade-off anlamlı olsun. | #9 | PROPOSAL |
| 9 | **Seraph: loss durumunda POI vanished yerine "POI 1 dalga kilitli, sonra tekrar dene" veya "sadece 1 hak kaybı"** — asymmetrik risk düzelt. Win chance %50→%60, spawn chance %12→%10. | #10 | PROPOSAL |
| 10 | **Artifact_token reward: enabled=true olana kadar weight %3→%0, yerine stones_quote weight artır** — placeholder slot boşa gitmesin. Veya `artifact_token` reward_config'a `amount: 1` (HRP) ekle. | #11 | PROPOSAL |
| 11 | **Cave derinlik 7+ pool: trap %15→%8, stones_quote %15→%20, artifact_token %3→%5 (geleceğe)** — anti-synergy azalır, high depth reward hissiyatı artar. | #12 | PROPOSAL |
| 12 | **Kervan trap weight %6→%3, mana weight %22→%25** — kervan "safe net positive" kalsın ama trap hissi azalsın. | #4 | PROPOSAL |

---

**Özet:** Altar (kutsama/lanet) ve Mağara (derinlik maliyet/ödül eğrisi) **en dengesiz iki yapı**. Kervan güçlü, Kabile pahalı, Runetaşı zayıf ölçekleniyor. Grace G4/G5 gate'leri erişim hızı yavaş; Spec'te SD6/SD7 ve SN4 keystone'lar dominant/dead. HRP ekonomisi (boss/POI) placeholder artifact_token ile bozuluyor. Progression pacing: erken oyun (map 1-2) POI ödülleri tatmin edici, orta oyun (map 3-4) mağara/kabile maliyetleri zorlayıcı, lategame (map 5+) Grace/Spec gate'leri bottleneck.
