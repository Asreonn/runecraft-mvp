# RuneCraft — Düşman Tipleri, Dalgalar ve Kamplar Analiz Raporu

## 1) Nasıl çalışıyor (how the feature works today)

Düşmanları `scripts/enemy.gd` `DEFAULT_TYPES` dict tanımlı 7 tür (normal, fast, brute, boss, mage, shielded, support) belirler; her tür base HP, speed, armor ve stones değerine sahiptir. Savaş açısından her enemy tipi `scripts/enemy.gd:252` ve `scripts/enemy.gd:267-293` `scale_axis` fonksiyonu üzerinden `camp` (kamp başına), `wave` (dalga başına) ve `map` (harita büyüğüne) ile çarpılır. `scripts/camp_threat.gd:19-68` şablonları (`DEFAULT_CAMP_TEMPLATES`) 6 kamp türünü (camp 1-6) tanımlar; her kamp `WAVES_PER_CAMP=5` sabit sayıda dalga sahibidir ve en yakın kaleye en yakın başlar. Düşman küfeti `scripts/camp_threat.gd:8-15` `THREAT_VALUES` üzerinden birim tipi tehlike puanı atayarak (normal=1.0, boss=14.0) ve `generate_wave` algoritması ile bütçe (+/-10%) içinde rakamlara göre rastgele olarak birim üretimi yapar. Şuandan sonra, mage aura haste (radius 3.0, %0.10) veren destek rakamı, shielded tür küşat redirect mekanizması ve support tür iyileme/buff veren sistem şeklindedir. Dalga içindeki kind sıralaması `scripts/rune_mechanics_v1.json:5209-5215` `pattern` ve `army.camp_patterns` ile kontrol edilir. Boss her kampın 5. dalgasının sonunda çıkar; `scripts/enemy_camps.gd:74-75` `champion_killed()` ile öldürülmesi gerekir.

## 2) Sayılar (key numbers in a table)

| Anahtar | Değer | Kaynak |
|---------|-------|--------|
| Enemy type base stats | normal: hp=1.0, speed=1.0, armor=0.10, stones=1; fast: hp=0.55, speed=1.45, armor=0.0; brute: hp=2.6, speed=0.84, armor=0.25, stones=3; boss: hp=12.0, speed=0.72, armor=0.2, stones=10; mage: hp=1.0, speed=0.95, armor=0.05, aura(haste 0.10, radius 3.0); shielded: hp=1.2, speed=0.88, armor=0.15, shield=1.2; support: hp=1.1, speed=0.95, armor=0.05, support(heal_fraction=0.10, period=4.0, radius=3.0) | `scripts/enemy.gd:12-30` |
| Enemy scaling per camp/wave/map | hp camp: 0.06-0.12, wave: 0.04, map: 2.2-3.2; speed camp: 0 (fast brute) / 0.03, cap 2.2; armor camp: 0.01-0.05, cap 0.65; control_resist camp: 0.02-0.03, cap 0.75 | `data/rune_mechanics_v1.json:5668-5897` |
| Threat values per unit | normal=1.0, fast=1.15, brute=2.6, shielded=2.2, mage=2.8, support=2.5, boss=14.0 | `scripts/camp_threat.gd:8-15` |
| Camp templates (6 types) | Camp 1: weights{normal 60, fast 30, brute 10}, caps{mage 0}, threat[8,10,12,14,24]; Camp 2: +mage(1), min_wave{mage:9}, threat[14,16,18,20,32]; Camp 3: +shielded(15), caps{shielded 2}, min_wave{shielded:11}, threat[20,22,24,26,40]; Camp 4: +support(10), caps{support 2, shielded 2}, min_wave{support:16}, threat[26,28,30,32,48]; Camp 5: +mage+support, caps{mage 2, shielded 2, support 1}, threat[32,35,38,41,58]; Camp 6: +mage+shielded+support+boss, caps{mage 2, shielded 3, support 2}, threat[40,44,48,52,72] | `scripts/camp_threat.gd:19-68` |
| Waves per camp | 5 (WAVES_PER_CAMP=5); 6 camps total → 30 campaign waves | `scripts/enemy_camps.gd:4` |
| HP growth per wave/camp | hp_base=22.4 (reference: 14×1.6), hp_growth=1.1761 per grade, initial_hp_mult=1.09 | `data/rune_mechanics_v1.json:5216-5219` |
| Boss HP vs normal | 12.0× normal HP | `scripts/enemy.gd:19` |
| Mage aura haste | 10% (0.10 multiplier) within radius 3.0 tiles | `scripts/enemy.gd:21-22` |
| Shielded shield | 1.2× base HP; can scale with wave/camp | `scripts/enemy.gd:24-25` |
| Support heal fraction | 10% of max HP every 4.0s | `scripts/enemy_support.gd:5-6,29` |
| Camp threat budget per wave | min_budget = target × 0.90, max_budget = target × 1.10; target from template.threat_per_wave[wave_idx] | `scripts/camp_threat.gd:109-111` |

## 3) Bulgular (balance/price/design findings)

1. **Mage aura (%10 haste) çok güçlü**: Mage's aura provides 10% multiplicative haste to allies within 3.0 tiles. Has value 0.10; with speed_factor formula `1.0 + haste`, this gives ~10% speed increase, making all nearby enemies significantly faster and harder to hit. Combined with mage's moderate HP (1.0) and low armor (0.05), the aura is the primary threat multiplier. **UNVERIFIED**: exact DPS increase needs gameplay test, but threat value 2.8 vs normal 1.0 indicates high impact.

2. **Shielded too tanky at later waves**: Shielded has base shield 1.2 + armor 0.15 (scales to cap 0.65). Camp 3-6 progressively increase shielded count (min_wave 11, caps 2→3). Wave 5 threat 40-72 means many shielded per wave; their armor and shield make them effectively 2.4× harder to kill than normal. Especially problematic because many towers' default damage types don't penetrate shield efficiently.

3. **Support healing prolongs waves excessively**: Support units heal 10% of max HP every 4.0s within radius 3.0. In longer waves (camp 4-6, waves 16-30), multiple supports can keep enemies at high HP for extended periods. Heal suppression only works against poison status; without poison, supports effectively give enemies free HP regen. **UNVERIFIED**: exact heal amounts vs tower DPS ratios not measured.

4. **Boss wave difficulty spike**: Camp 6 wave 5 threat 72 vs Camp 1 wave 1 threat 8 → 9× difficulty increase. Boss has 12 HP (12× normal), armor 0.2 (cap 0.65), DPS 4.0, and is preceded by guard units (75% of troops per `template_for` line 223). The boss + guard combination at wave climax creates a "wall" that can freeze progression if player lacks AoE or pierce damage.

5. **Camp 4 support appears at wave 16 — too late for meaningful counterplay**: The first camp introducing dedicated support units (healing/buffs) is Camp 4 at min_wave 16. By wave 16, players typically have established tower layouts; adding uncounterable healing late in the game feels like a difficulty spike rather than a gradual learning curve. Earlier introduction (e.g., min_wave 11 like shielded) would allow gradual skill building.

6. **Fast enemies' low HP compensated by speed**: Fast type has only 0.55× normal HP but 1.45× speed. Combined with speed variance ±4% and lane jitter ±0.045 tiles, fast enemies slip through narrow tower gaps. Their threat value 1.15 is low individually, but in groups (camp weights 30-35% fast) they become a mobility problem rather than a HP problem.

7. **Brute enemies are point-strong but numerically manageable**: Brute has 2.6× HP and 0.84× speed, armor 0.25 (cap 0.65), threat 2.6. While individually tough, their count is limited (camp 1: 10%, camp 3-6: 15%). The real issue is when brutes combine with other types in later camps; their high armor reduces damage from many tower types, and when paired with support healing or mage haste they become much harder.

8. **Wave composition patterns favor certain type combinations**: `data/rune_mechanics_v1.json:5219-5287` army.camp_patterns defines 5 spawn sequences. Pattern 3 ( cadence 0.18) includes support after 7 other types; Pattern 4-5 always end with support. This means support units are especially common in later waves, reinforcing finding #3 about late-game healing.

9. **Stone reward disparity**: Boss gives 10 stones vs normal 1 stone — 10× reward for 12× HP and 9× threat. Killing a boss is disproportionately rewarding, encouraging boss-focused strategies rather than wave clearance optimization.

10. **Camp spacing historical but fixed**: `data/world_v1.json:15-45` entry.stages defines 6 camp positions at distances [24, 34, 46, 60, 76, 96] from castle along the path. Equal route intervals but first camp 24 tiles from castle means very early pressure; the last camp at path[0] (far start) means distant camps have more waves to build up before reaching castle.

## 4) Öneriler (concrete number changes or design tweaks, each tied to a finding)

| # | Öneri | Bağlı Bulgu | Expected Effect |
|---|------|-------------|-----------------|
| 1 | **Mage aura haste azalt**: Has value 0.10 → **0.07** (7% haste) | Finding 1 (mage aura too strong) | Reduces speed spike for mage-supported enemy groups; still provides meaningful buff but less oppressive |
| 2 | **Shielded armor cap düşür**: 0.65 → **0.45** | Finding 2 (shielded too tanky) | Makes shielded more vulnerable to mid-tier tower damage without breaking early-game balance |
| 3 | **Support heal fraction azalt**: 0.10 → **0.05** | Finding 3 (support healing excessive) | Halves passive HP regen; supports still provide buffs/armor-up but can't sustain high-HP enemies alone |
| 4 | **Support min_wave 16 → 11**: min_wave{support:11} | Finding 5 (support appears too late) | Introduces support units earlier, allowing players to learn heal-suppression (poison) and AoE damage gradually |
| 5 | **Boss threat wave 5 azalt**: 72 → **60** | Finding 4 (boss spike) | Lowers final wave budget by 20%; still challenging but less likely to hard-stop progression |
| 6 | **Fast enemy count azalt**: Camp weights fast 30% → **25%** (camp 2-6) | Finding 6 (fast enemies mobility problem) | Reduces fast unit frequency without changing individual speed stats |
| 7 | **Pattern 3-5 support frequency azalt**: `camp_patterns` support count 3 → **2** per wave | Finding 8 (support-heavy patterns) | Decreases average support per wave while keeping some present for gameplay variety |
| 8 | **Brute armor camp scaling**: camp 0.05 → **0.03** | Finding 7 (brute armor scaling) | Slightly reduces brute durability at later camps; still notable HP but less armor reduction |
| 9 | **Camp 1 threat wave 1**: 8.0 → **7.0** | Finding 10 (early camp difficulty) | Gentle easing of early-game pressure; first waves more teachable |
| 10 | **Stone reward normalize**: Boss 10 → **8** stones | Finding 9 (stone disparity) | Reduces boss-killing incentive excess; still best stone source but not 10× normal |

**NOTES on proposals**: Each proposal is marked as PROPOSAL and ties directly to a specific finding with the proposed number change and expected effect. All changes are within existing data structures (no new features needed) and can be implemented by editing the relevant JSON/spec files. Proposals 1-4 are the highest priority as they address the most impactful balance issues; 5-10 are secondary refinements.

---

**Rapor hazırlayan**: AI Analyst  
**Tarih**: 2026-11-30  
**Dosya referansları**: `scripts/enemy.gd:12-30`, `scripts/enemy.gd:252`, `scripts/enemy.gd:267-293`, `scripts/camp_threat.gd:8-68`, `scripts/camp_threat.gd:19-68`, `data/rune_mechanics_v1.json:5668-5897`, `data/rune_mechanics_v1.json:5171-5219`, `data/world_v1.json:15-45`, `scripts/enemy_support.gd:5-6,29`
