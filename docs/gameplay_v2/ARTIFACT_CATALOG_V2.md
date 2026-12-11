# Artifact Catalog V2 — Complete Specifications (revised 2026-12-02)

Status key: `[Decided]` · `[Implemented]` · `[Verified]` · `[Proposed]` · `[Experimental]` · `[Rejected]` · `[Awaiting human playtest]`.
Supersedes the 2026-12-01 draft wherever revised by the user's 2026-12-02 Design Review (§6).
Cross-system rules, arbitrage checks, and removal semantics live in `ARTIFACT_INTERACTION_MATRIX.md`.

---

## 1. Capacity, Rarity & Shop Policies (`[Decided]` 2026-12-02)

| Rule | Status | Contract |
|---|---|---|
| **Belt capacity** | `[Decided]` | **6 initial slots / 8 max slots** (2 unlocked via Grace). Do **not** reduce to 3. A `5/8` variant is only a future controlled experiment if evidence proves 6 weakens selection decisions. Curses occupy belt slots under existing `CURSES_V1` rules. |
| **Rarity availability** | `[Decided]` | **Common:** meaningful strategic direction, Run 1. **Rare:** strong specialization, obtainable from Run 1 (`GA_first` opens Common+Rare; `GA_rare` boosts Rare weight +50 %). **Epic:** rule modifier, low starting weight from Run 1 (`boss 5 %`, `caravan 8 %`; `GA_epic` ×3 weight) — `[Experimental]` weights. **Legendary:** run-defining transformation, **Grace-gated (`GA_legendary`)**. |
| **Castle shop isolation** | `[Decided]` | Traveling-merchant discounts (`C02`, `N11`, etc.) **NEVER** apply to ordinary castle-shop purchases OR to Mint Licence's special castle conversion offer. Split `artifacts.merchant_price` into `traveling_price` only. |
| **Rejected concepts** | `[Rejected]` | **`Quiet Watch` (old N01):** REJECTED — do not artificially buff idle towers or neutralize front-investment risk. **`Second Line` (old N05):** REJECTED — do not reward leaking. **`N14` duplicate:** REMOVED (`S05` is reworked in place into *Spring Tithe*). |

---

## 2. Existing Pool Audit Summary (63 Entries in `data/artifacts_v1.json`)

| ID | Action | Status | V2 Change Summary |
|---|---|---|---|
| `C01` Journey Pouch | Keep + scale | `[Proposed]` | Per-map supply scales `+25 %` per map index. |
| `C02` Trader's Seal | **Rework** | `[Proposed]` | Traveling merchants **−20 %** price and stay **+1 wave**; castle shop & Mint Licence untouched. |
| `C03` Founding Hammer | **Rework** → *Front Founder* | `[Proposed]` | First tower placed per principal road's sector gains `×1.2` attack speed *(experimental)*. |
| `C04` Cracked Chalice | **Rework** → camp bounty | `[Proposed]` | Each destroyed camp pays bonus stones = `2 × attacks_total` (outpost 4 … fortress 10); routed camps pay 0. |
| `R01` Graft Ledger | **Rework** | `[Proposed]` | Graft fee growth exponent `1.3 → 1.15` while held (flat cap handled by `N17`). |
| `R02` Long Breath | Keep | `[Implemented]` | Timed statuses `×1.2` duration. |
| `R03` + `R04` | **Merge** → *Field Mastery* | `[Proposed]` | Fields `+1` path tile and `×1.25` duration (`R04` slot freed). |
| `R05` Salvage Seal | Keep (prep-only) | `[Implemented]` | 70 % sell refund in `prep`. |
| `R06` Castle Mender | Re-index to camps | `[Proposed]` | Heal **1** castle HP per destroyed camp (not routed). |
| `R07` Shared Target | Keep | `[Implemented]` | `+10 %` damage if another tower hit target within 2 s. |
| `R08` Sacred Bargain | Restrict to travelers | `[Proposed]` | `+1` pack option on traveling merchants only. |
| `E01–E03, E05` | Keep | `[Implemented]` | Mechanical rules (`E01` Death Mirage r 2→2.5, `E02` Echo Seed, `E03` Path Echo, `E05` Last Spark). |
| `E04` Boss Bounty | Re-index | `[Proposed]` | Relic choice every **3** destroyed camps (was every 2 bosses). |
| `L01–L05` | Keep | `[Implemented]` | Run-defining legendaries (`L03` body-counting already aligned). |
| `S01–S04` | Keep (`S02` → per destroyed camp) | `[Proposed]` | Utility relics. |
| `S05` Mana Spring | **Rework** → *Spring Tithe* | `[Proposed]` | Obsolete under D6 (no passive regen) → wave-clear mana reward `×1.25`. |
| `XU*` (35) | Audit in Stage E2 | `[Implemented]` | Resolve minor overlaps (`XUF07/XUF10`, `XUT23/C03`). |
| Curses `dry_spring`, `short_fuse` | **Rework** (D6/D2) | `[Proposed]` | `dry_spring`: wave-clear reward `−30 %`; `short_fuse`: enemy speed `×1.10`. |

---

## 3. Core Revised & New Artifact Specifications (21-Point Standard, §6.8)

Every serious V2 artifact candidate below is specified to implementation depth. All numeric values marked *(exp)* are experimental starting parameters awaiting Stage D/E validation.

---

### A1. Mint Licence (`N10`) — `[Revised Concept, Proposed]`

1. **Name & Rarity:** Mint Licence — **Rare**
2. **Strategic Identity:** Converts combat/Mana-rune mana surplus directly into Mana Stones at the castle without relying on finding a traveling Money Changer.
3. **Player-Facing Description:** *"Unlocks a mana-to-Mana-Stone exchange at the castle merchant (up to 4 stones per wave)."*
4. **Activation Event:** Equip/hold in artifact belt → castle merchant UI dynamically appends a dedicated `mint_exchange` offer row (`prep` phase only).
5. **Eligibility Conditions:** Artifact held in belt; `game.can_act("merchant")`; player has sufficient mana; per-wave transaction cap not exhausted.
6. **Affected Gameplay Objects:** Castle merchant offer list (`scripts/merchants.gd`), player wallet (`mana`, `stones`).
7. **Exact Effect:** Unlocks a **one-way** conversion offer in the castle merchant: pay **`14 mana` → receive `1 Mana Stone`** *(exp)*, up to **`4` conversions per cleared wave** *(exp, max 4 stones/wave = 56 mana/wave)*. Independent traveling Money Changers can still offer better drifting rates (`11–13 mana/stone`) or two-way swaps so they remain exciting discoveries.
8. **Scaling Rules:** Rate scales slightly by `+1 mana` per conversion within the same wave (`14 / 15 / 16 / 17`, total `62 mana` for 4 stones) *(exp)* and resets at wave clear; no map-index scaling initially.
9. **Ownership Rules:** Bound to the artifact being held in the belt; castle merchant itself is permanent.
10. **Duration:** Passive while equipped; wave quota resets on wave resolve (`completed_wave` increment).
11. **Consumption / Reset Rules:** Per-wave counter `mint_used_wave` persists per wave and resets **only** when a wave finishes (`completed_wave` increases).
12. **Stacking Behavior:** Unique artifact (cannot hold duplicates).
13. **Removal Behavior:** Removing/replacing Mint Licence immediately hides the castle `mint_exchange` offer; **does NOT reset `mint_used_wave`** (re-equipping in the same wave cannot refresh the quota).
14. **Relevant Interactions:**
    - **Traveling discounts (`C02`, `N11`):** Strictly excluded (`traveling_price` only); never discount `mint_exchange`.
    - **Mana runes + `Siphon Ledger` (`N12`):** Strong intended synergy (mana-engine → stone engine → higher-grade tower bodies).
    - **Abandoned Forge / body sell:** Selling a tower body refunds 50 % stones (never mana); Forge melt refunds ≤ 75 % stones (never mana) → **zero mana→stone→mana loop**.
    - **Independent Money Changer:** If Money Changer buys stones for mana, its buyback price MUST stay strictly `< 14` (e.g., max `10–11` mana per stone sold) so `Mint (14) → Money Changer sell` is always negative EV.
15. **UI Feedback:** Dedicated gold-accented "Mint Exchange" row at bottom of Castle Merchant tab showing `14 mana → 1 stone` and remaining wave uses (`4/4`).
16. **Save/Load Behavior:** Persist `mint_used_wave: int` and `mint_last_wave: int` in `run.merchants` (save codec schema).
17. **Exploit Prevention:** (a) One-way mana→stone only at castle; (b) `mint_used_wave` tied to `completed_wave`, never cleared on unequip/re-equip; (c) strictly immune to merchant discounts; (d) Money Changer stone-buyback rate hard-capped `< min(mint_rate)`.
18. **Expected Strategic Decisions:** Build Mana runes / Overkill Tithe and convert combat mana into extra towers/body packs instead of purely upgrading rune grades; decide whether to spend 14–17 mana/stone now or scout for a cheaper Money Changer.
19. **Example Use Case:** Economy Specialist sockets Mana G3+ on a front Volley tower, earns +60–100 extra mana/wave, converts 4 stones/wave via Mint Licence to fund a 3rd defensive front and G2/G3 body upgrades.
20. **Required Automated Tests:** `test_mint_licence`: offer appears only while held; exact 14/15/16/17 pricing; cap of 4/wave enforced; unequip + re-equip preserves `mint_used_wave`; `C02`/`N11` discounts do not alter price; save/load preserves remaining uses; arbitrage invariant check against Money Changer & Forge.
21. **Balance Metrics:** Stones acquired via Mint per map, total tower count delta, Mana-build vs no-Mana win rate delta.

---

### A2. Ancient Foundation (`N22`) — `[Revised Concept, Proposed]`

1. **Name & Rarity:** Ancient Foundation — **Epic** *(rule modifier)*
2. **Strategic Identity:** Transforms tower-body progression by removing the same-type requirement when combining bodies in the armory.
3. **Player-Facing Description:** *"Tower bodies of different types with matching grade can be combined in the armory; the chosen target body upgrades one grade and consumes the donor."*
4. **Activation Event:** Active while held; checked inside armory body-combine eligibility (`scripts/rune_store.gd` / `ui/hud_armory.gd`).
5. **Eligibility Conditions:**
   - Both items are **armory tower bodies** (not placed towers on the map — placed tower recovery belongs to Abandoned Forge).
   - Both bodies have the **same body grade** (`g1 == g2`, `g1 < unlocked_body_grade_cap`, `g1 < 5`).
   - **Role compatibility rule:** Attacker + Attacker or Supporter + Supporter *(default, prevents ambiguous attacker↔supporter stat translation; evaluate cross-role only if body stat tables map cleanly)*.
   - Normal stone/mana combine fee (if any) and atomic slot checks pass.
6. **Affected Gameplay Objects:** Two armory body items (target = surviving body, donor = consumed body).
7. **Exact Effect:** Allows combining `Target(type A, grade g)` + `Donor(type B, grade g)` → `Target(type A, grade g+1)`. Target retains its **exact `body_id`, archetype identity, and legitimate upgrade rules**; Donor is atomically consumed.
8. **Scaling Rules:** Preserves normal grade caps (`unlocks` + max grade 5) and normal rarity/stat roll rules for `grade g+1` of `Target`'s type. Never duplicates passives, never copies donor's unique trait, never elevates rarity beyond standard combine rules.
9. **Ownership Rules:** Checked at combine execution time; upgraded bodies stay permanently upgraded even if Ancient Foundation is later removed.
10. **Duration:** Passive while held in artifact belt.
11. **Consumption / Reset Rules:** Unlimited legal combines while held (each consumes a real same-grade body).
12. **Stacking Behavior:** Unique artifact.
13. **Removal Behavior:** Unequipping removes cross-type combine permission; already-upgraded bodies remain intact.
14. **Relevant Interactions:**
    - **Body packs / Traveling Tower Smith:** Dramatically increases value of off-archetype body drops from packs because any same-grade body becomes upgrade fodder for your core carry body.
    - **Abandoned Forge:** Dismantling a placed tower into the armory lets you feed that recovered body into an Ancient Foundation combine (legitimate multi-system synergy!).
15. **UI Feedback:** Existing drag-and-drop / click-order combine interaction where **drop target = surviving primary body** and **dragged item = consumed donor**. Shows an **explicit result preview** (`Hunter G2 + Golem G2 → Hunter G3 (Golem G2 consumed)`) with a swap-target toggle before confirming.
16. **Save/Load Behavior:** No extra persistent state beyond belt ownership; upgraded bodies use standard v2 body item schema.
17. **Exploit Prevention:** (a) Atomic transaction — failed check leaves both items & currency untouched; (b) `paid` value caps at `min(target.paid + donor.paid, standard_grade_cost)` so resale cannot profit; (c) never bypasses grade unlock cap; (d) no passive/rarity duplication; (e) never silently removes placed towers.
18. **Expected Strategic Decisions:** Buy cheaper mixed tower packs instead of sniping one body type; decide whether to place a G2 body now or feed it into a G3 core carry; pair with Abandoned Forge to pivot mid-run.
19. **Example Use Case:** Player finds Hunter G2 (main carry) and draws an unwanted Siege G2 from a merchant pack → combines `Siege G2 → Hunter G2` into `Hunter G3`.
20. **Required Automated Tests:** `test_ancient_foundation`: cross-type same-grade combine succeeds and keeps target identity; reverse order keeps the other body; mismatched grade rejected; grade-cap enforced; attacker+supporter guard verified; failed combine atomic; removal reverts eligibility without corrupting upgraded bodies; sell-value arbitrage check.
21. **Balance Metrics:** Average peak body grade by wave 12, body-pack purchase rate, stone efficiency.

---

### A3. Merchant Kingdom (`N23`) — `[Revised Concept, Proposed]`

1. **Name & Rarity:** Merchant Kingdom — **Legendary** *(Grace-gated via `GA_legendary`)*
2. **Strategic Identity:** Transforms every merchant into a high-impact destination by adding an additive, merchant-specific **Royal Offer** slot without disrupting or overwriting existing stock.
3. **Player-Facing Description:** *"Every merchant gains an extra archetype-specific Royal Offer slot without altering existing stock."*
4. **Activation Event:** Checked dynamically when building a merchant's visible offer list (`scripts/merchants.gd`), keyed by stable `merchant_id + map_index + stock_epoch`.
5. **Eligibility Conditions:** Held in belt; merchant is active/discovered (or Castle merchant, if included — see §7 below).
6. **Affected Gameplay Objects:** Traveling merchants (and optionally recruited merchants) offer lists.
7. **Exact Effect:** Appends **1 additive `royal_offer`** slot tailored to the merchant's archetype while leaving all existing normal slots untouched:
   - **Alchemist / Charm Seller:** Royal Elixir / Purified Blessing (strong rune blessing with **no curse**, or half-cost curse cleanse + bonus stat).
   - **Gambler:** Royal Wager (high-stakes sealed roll with guaranteed Rare+ floor, hidden odds per user rule).
   - **Tower Architect / Body Merchant:** Royal Chassis (guaranteed G2–G3 body offer or curated supporter body).
   - **Rune Trader / Runesmith:** Royal Crafted Rune (draws from the validated **Curated Build Pool**, `CURATED_BUILD_POOL.md`, scaled to unlocked grades).
   - **Relic Dealer:** Royal Relic Exchange (1 extra Epic/Rare relic offer, or trade 1 held relic + stones for a curated choice).
   - **Money Changer:** Royal Bullion (high-cap favorable mana↔stone lot once per stay).
8. **Scaling Rules:** Royal Offer tier/price scales with `map_index` and unlocked grades; deterministically seeded from `hash(run_seed, map_index, merchant_id, stock_epoch, "royal")`.
9. **Ownership Rules:** Each merchant tracks `royal_purchased: bool` per `stock_epoch` independently of the artifact.
10. **Duration:** Active while equipped; each merchant's Royal Offer is purchasable once per stock refresh/stay.
11. **Consumption / Reset Rules:** Purchasing sets `merchant_state[id].royal_purchased[epoch] = true`. Only natural map transition or legitimate stock refresh increments `stock_epoch`.
12. **Stacking Behavior:** Unique legendary artifact.
13. **Removal Behavior:** Removing Merchant Kingdom hides unpurchased Royal Offers; re-equipping reveals the **exact same seeded Royal Offer** (or keeps it marked sold if already bought). **Never rerolls!**
14. **Relevant Interactions:**
    - **Obtained before/after discovering merchants:** Works identically in both cases because the Royal Offer is additive and seeded from `merchant_id + epoch`.
    - **Partially or fully exhausted stock:** Normal sold slots stay sold; Royal Offer appears cleanly as an extra slot even if normal stock is empty!
    - **Recruited merchants:** Recruited merchants keep their Royal Offer (refreshes once per map transition).
    - **Discounts (`C02`, `N11`):** Traveling discounts apply to traveling Royal Offers (capped at `-30 %` combined) and NEVER create positive-EV resale loops.
15. **UI Feedback:** Visually distinct gold-framed "Royal Offer" card appended after normal stock with a crown/sigil header; existing cards keep their exact indices/positions.
16. **Save/Load Behavior:** Persist `royal_purchased` map per merchant ID + `stock_epoch` in save codec.
17. **Exploit Prevention:** (a) Deterministic seed per `merchant_id + epoch` prevents equip/unequip rerolling; (b) `royal_purchased` persists across unequip/re-equip and save/load; (c) existing stock never rerolled without player consent; (d) Royal Offer resale value strictly `< purchase price` even at max discount.
18. **Expected Strategic Decisions:** Revisit previously discovered or already-exhausted merchants after acquiring Merchant Kingdom; prioritize scouting/recruiting traveling merchants to multiply Royal Offers across maps.
19. **Example Use Case:** Player obtains Merchant Kingdom from a Map 1 Fortress champion, revisits a previously emptied Runesmith and Alchemist on the map, buys a curated grafted rune and a curse-free blessing to snowball Map 2.
20. **Required Automated Tests:** `test_merchant_kingdom`: covers ALL 10 lifecycle scenarios from §6.5 (obtained before discovery, after discovery, after partial purchase, after exhausted stock, multiple merchants, recruited merchants, remove+re-equip zero-reroll, map transition refresh, stock refresh, save/load round-trip).
21. **Balance Metrics:** Royal offers purchased per run, explorer/merchant-strategy clear rate delta, average mana/stone sink.

---

### A4. Roadside Fortune (`N24`) — `[Proposed]`

1. **Name & Rarity:** Roadside Fortune — **Rare**
2. **Strategic Identity:** Connects active fog exploration directly to high-value commercial discoveries.
3. **Player-Facing Description:** *"Discovering new roads, camps, or structures builds Fortune (max 4 stacks); your next newly visited traveling merchant upgrades one offer rarity and adds a 25 % bonus discount on that slot, consuming stacks."*
4. **Activation Event:** First-time discovery of a structure POI or hostile camp (tracked by permanent `discovered_ids` set on the map) → increments `fortune_stacks` (cap `4`). Consumed when opening a **newly visited** traveling merchant (`visited_fortune_merchants` set).
5. **Eligibility Conditions:** Held in belt; discovery must be genuinely new (never re-triggered by revisiting or reloading) and for camps must be an **active/standing** camp (revealing an already `destroyed`/`routed` camp as ruins via Watchtower grants `0` Fortune stacks — critique fix 2026-12-02).
6. **Affected Gameplay Objects:** Traveling merchant offer generation (1 deterministic slot upgraded by +1 rarity tier and discounted `10 % + 5 % × stacks`, max `30 %` at 4 stacks; never applies to Money Changer currency exchange rates).
7. **Exact Effect:** Each first-time structure or **standing** camp discovery grants `+1` Fortune stack (cap 4). Opening a traveling merchant while `stacks > 0` offers an explicit **opt-in toggle/button** (*"Spend N Fortune stacks to upgrade 1 slot"*) so players are never forced to waste stacks on an unwanted merchant; confirming consumes all stacks and marks that merchant in `fortune_used_merchants`.
8. **Scaling Rules:** Hard cap `4` stacks (`30 %` max slot discount); never upgrades Legendary beyond Grace unlock.
9. **Ownership Rules:** `fortune_stacks` and `fortune_credited_ids` stored on run state while held.
10. **Duration:** Stacks persist across waves on the current map and **reset to `0` on map transition** (prevents front-loading Map 2+ without scouting).
11. **Consumption / Reset Rules:** Consumed atomically upon triggering on a merchant's first visit; that merchant ID is added to `fortune_used_merchants` so revisiting never consumes or triggers again.
12. **Stacking Behavior:** Unique artifact.
13. **Removal Behavior:** Unequipping pauses stack gain and prevents triggering; existing stacks are cleared on unequip (prevents swap-banking).
14. **Relevant Interactions:** Synergizes strongly with `Wayfinder's Lantern` (`N06`) and `Watchtower Ruin` (Watchtower camp discoveries count as valid first-time discoveries!). Discounts never touch castle shop.
15. **UI Feedback:** Stack badge (`0–4`) on artifact belt icon; upgraded merchant slot displays a subtle gold star badge.
16. **Save/Load Behavior:** Persist `fortune_stacks`, `fortune_credited_ids`, `fortune_used_merchants`.
17. **Exploit Prevention:** (a) Permanent `fortune_credited_ids` prevents re-discovery farming; (b) `fortune_used_merchants` prevents revisit farming; (c) cap 4 stacks and `≤ 30 %` slot discount prevents arbitrage; (d) Grace lock respected.
18. **Expected Strategic Decisions:** Scout 3–4 POIs/camps *before* opening a traveling Relic Dealer or Runesmith so your Fortune stacks upgrade its highest-impact slot.
19. **Example Use Case:** Explorer scouts a Cave, Watchtower (2 camps revealed → 3 stacks), then opens a Relic Dealer to roll an upgraded Epic relic at −25 %.
20. **Required Automated Tests:** `test_roadside_fortune`: first discovery grants stack; revisiting does not; Watchtower reveal counts once; opening merchant consumes stacks and upgrades 1 slot deterministically; revisiting same merchant does not re-trigger; save/load preserves state.
21. **Balance Metrics:** Average exploration mana spent, merchant conversion rate, Epic relic acquisition curve.

---

### A5. Elemental Covenant (`N25`) — `[Proposed]`

1. **Name & Rarity:** Elemental Covenant — **Epic**
2. **Strategic Identity:** Rewards genuine **mechanic fusion across distinct rune families** (not shallow duplicate low-cost spam).
3. **Player-Facing Description:** *"A tower's rune tree gains +12 % effect power for each distinct grafted rune family beyond its host that contributes at least a G2+ ability (max 3 distinct families = +36 %)."*
4. **Activation Event:** Evaluated at rune compilation time (`scripts/rune_compiler.gd` / `tower.gd` compile hook).
5. **Eligibility Conditions:** Grafted donor nodes in the tower's socketed rune tree whose **rune family** (`node.rune`, NOT inherited damage element!) differs from the host family AND from each other, AND whose **donor grade ≥ 2** (prevents cheap G1 spam!).
6. **Affected Gameplay Objects:** Compiled tower rune power multiplier (`power_mult` on the tower's compiled program).
7. **Exact Effect:** Count `D = unique_families(grafted_donors with grade >= 2 and family != host.rune)` capped at `3`. Tower gains `+(12 % × D)` power (`+12 % / +24 % / +36 %`) *(exp)*. Explicitly distinguishes **rune family** (`node.rune`, e.g., Fire grafted onto Electric counts as family `fire` even though damage element inherits `electric`!).
8. **Scaling Rules:** Linear up to cap `D = 3` (`+36 %`); duplicate donors of the same family or G1 donors add `0`.
9. **Ownership Rules:** Recomputed whenever belt changes or a tower's rune changes.
10. **Duration:** Passive while held.
11. **Consumption / Reset Rules:** None (continuous compile-time modifier).
12. **Stacking Behavior:** Unique artifact; stacks multiplicatively with normal tower stats and graft depth falloff (`0.72^depth` still applies, partially offset by diverse multi-family crafting).
13. **Removal Behavior:** Removing triggers tower recompile and removes the bonus immediately.
14. **Relevant Interactions:** Synergizes with `Grafter's Insight` (`N17`), `R01` Graft Ledger, and `Curated Crafted-Rune Discoveries` (which naturally combine 2–3 distinct families!). Does NOT stack with itself via duplicate low-cost G1 grafts.
15. **UI Feedback:** Tower card and Craft Inspector show active Covenant count (`Covenant: 3 families (+36 %)`).
16. **Save/Load Behavior:** Derived purely from held artifact + socketed rune trees; zero extra save fields needed.
17. **Exploit Prevention:** (a) Requires **donor grade ≥ 2** so filling 3 slots with 40-mana G1 donors gives 0 bonus; (b) deduplicated by `node.rune` family; (c) hard cap at 3 families (`+36 %`).
18. **Expected Strategic Decisions:** Build multi-family mechanical hybrids (e.g., Wind + Blood + Ice, or Fire + Stone + Poison) instead of mono-family or 1-donor Electric+Poison stacks; justifies deeper multi-family grafts against `0.72` depth falloff.
19. **Example Use Case:** Mechanic Crafter builds `wind3{countercurrent:[blood2:intensity]}` + `ice2:chill` → 2 distinct G2+ donor families → `+24 %` power across the whole tree.
20. **Required Automated Tests:** `test_elemental_covenant`: G1 donors give 0 %; same-family donor gives 0 %; 1/2/3 distinct G2+ families give +12/+24/+36 %; 4th family capped at +36 %; element inheritance still counts `node.rune` family; unequip recompiles cleanly.
21. **Balance Metrics:** Distinct rune families per tower, build diversity entropy across bot runs, DPS/mana efficiency vs pure high-grade mono runes.

---

### A6–A12. Preserved Strong V2 Candidates (Condensed 21-Point Contracts)

| ID | Name & Rarity | Trigger → Exact Effect *(exp)* | Ownership / Reset / Removal | Exploit Guard & Key Tests |
|---|---|---|---|---|
| `N02` | **Ambush Doctrine** (Common) | On enemy damage: if `enemy.age_s <= 8.0` (since spawn from camp), damage `×1.30`. | Passive while held; immediate on remove; no save state. | Time-based (`age_s`), not distance — cannot be farmed by pushing enemies back into range forever. Test: age 7.9s vs 8.1s, pushback doesn't reset `age_s`. |
| `N03` | **Relay Beacons** (Rare) | Supporter coverage extends `+2` tiles for attackers adjacent to the same principal road. | Recomputed on tower place/sell/remove; no save state. | Requires road adjacency on both supporter and attacker; never spans across unrelated roads. Test: same-road vs cross-road coverage. |
| `N04` | **War Banner** (Rare) | On camp `destroyed` (champion killed): every tower that damaged that champion gains permanent `+4 %` damage (cap `+20 %` per tower). | Stored on tower (`banner_stacks` 0–5); survives artifact removal; **routed** camps grant 0. | Hard cap 5 stacks; must have dealt > 0 real damage to champion; save/load persists `banner_stacks`. |
| `N06` | **Wayfinder's Lantern** (Common) | Scout wisp mana/tile `×0.50`; structures & camps within 3 tiles of wisp path are discovered (interactable). | Passive while held; immediate on remove. | Never reveals whole map; still uses normal fog-discovery pipeline. |
| `N07` | **Surveyor's Purse** (Common) | First interaction with each distinct structure POI pays `12 × map_index` mana. | Tracks `surveyor_paid_pois` per map; survives save/load. | First visit only; cancelling before interacting pays 0; never re-triggers on re-entry. |
| `N08` | **Living Map** (Epic) | Each structure POI can be used `+1` additional time per map (bounded: Cave re-entry, Altar 2nd ritual, Forge 2nd use). | Tracks `living_map_bonus_used` per POI; removing revokes unused extra charge. | **Explicitly excluded from infinite loops:** Altar cleanse cost keeps scaling run-wide; Runestone attune remains capped at G1–G3 free / G4 half fee; Smuggler swap stays 1/map max. |
| `N11` | **Haggler's Tongue** (Rare) | Each purchase at a traveling merchant lowers that merchant's next prices by `10 %` (cap `−30 %`) for that stay. | Per-merchant counter; castle shop & Mint Licence strictly excluded. | Cap `−30 %`; resale value always `< discounted price`. |
| `N12` | **Siphon Ledger** (Rare) | Mana-rune per-node & shared income caps `×1.50`; every `80` mana produced by Mana runes yields `+1` Mana Stone. | Persists `siphon_stone_bank: float` across waves; removal stops accumulation without losing banked stones. | Income caps still strictly enforced; `80` mana/stone rate is slower than Mint Licence (`14`), rewarding sustained Mana-rune investment. |
| `N13` | **Overkill Tithe** (Common) | On enemy kill: `10 %` of overkill damage converts to mana (hard cap `4` mana/kill). | Passive while held; zero save state. | Hard cap `4/kill` prevents boss-execute / crit overflow explosions. |
| `N15` | **Cursed Coin** (Rare) | On enemy kill: kill mana `×(1 + 0.15 × min(3, curses_held))`. | Dynamic from belt curses; removal immediate. | Curses still occupy 6/8 belt slots; cap 3 curses (`+45 %`). |
| `N16` | **Penitent's Chain** (Epic) | Cleansing a curse at an Altar grants a relic choice of the **same rarity tier** as the curse (max **once per map**). | Tracks `penitent_used_map`; cleanse cost scales `30 + 15 × run_cleanses`. | Once-per-map hard cap + run-wide scaling stone cost eliminates curse→cleanse relic printing loops. |
| `N17` | **Grafter's Insight** (Epic) | Graft fees become flat `20` mana regardless of rune tree size (replaces `1.3^(N-2)`). | Passive while held; immediate on remove. | Does not change combine fees or refund value (graft fees are never refunded on sell). |
| `N19` | **Old Guard** (Common) | Towers standing for `≥ 6` cleared waves gain `+1` range *(exp; was 8 waves for 30-wave maps, scaled for 15–16 wave maps)*. | Stored `tower.waves_lived` (persisted in save); removing revokes range bonus without deleting `waves_lived`. | Selling/rebuilding resets `waves_lived = 0`; Abandoned Forge dismantle preserves body grade but resets `waves_lived = 0` on re-placement. |
| `N20` | **Storm Crossing** (Legendary) | Chain propagators may jump between enemies on different roads within range (ignoring route separation). | Grace-gated (`GA_legendary`); passive while held. | Still obeys range, max hops, and event budget — never global teleport. |
| `N21` | **Mirror Gate** (Legendary) | First non-champion leak each wave is reflected to its camp gate side at 50 % HP (once per enemy). | Grace-gated (`GA_legendary`); resets per wave; **excludes champions** so it cannot cheese champion retry rules. | `enemy.reflected` flag prevents infinite reflection; champion exclusion prevents leak-loop exploits. |
