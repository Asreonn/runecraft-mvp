<!-- opencode/deepseek-v4.1-flash-free -->
I'll start by mapping the docs folder and reading everything in it.
All 11 files in `docs/gameplay_v2/` read. Let me verify a few claims against the code the docs cite, so the critique doesn't rest on misreadings.
Scope: all 11 `.md` files in `docs/gameplay_v2/` (GAMEPLAY_V2_DESIGN, CAMP_AND_WAVE_DIRECTOR, CAMP_COMPOSITION_PROFILES, STRUCTURE_CATALOG_V2, ARTIFACT_CATALOG_V2, OPEN_DECISIONS, DECISION_LOG, SIMULATION_RESULTS, SYSTEM_DEPENDENCY_MAP, IMPLEMENTATION_PLAN, WATER_REWORK_CANDIDATES), cross-checked against `docs/DECISIONS.md` and the code the dependency map cites.

---

# 1. Contradictions

**1.1 `parallel_cap` counts camps; `k` counts roads.**
- `CAMP_AND_WAVE_DIRECTOR.md §3` step 2: "`slots(w)` = number of camps launched, chosen so Σ slots = A … (respecting `parallel_cap`)".
- `GAMEPLAY_V2_DESIGN.md §D18`: "A front's threat in a k-front wave is `T(w) · k^(-0.6)`", and `CAMP_AND_WAVE_DIRECTOR.md §2`: "with `k` fronts (**distinct principal roads**)".
- `§D15`: "Camps on the **same road** launching together merge into one stream (one front)."

The cap binds on camps, the threat math binds on roads. Three camps on one road consumes the whole cap of 3 while producing one front; two camps on each of two roads is 2 fronts but 4 slots and is refused. The one number that governs "how many fronts" cannot express fronts.

**1.2 "Never two waves in a row" is a hard rule, a soft penalty, and a measured violation.**
- `§D15`: "a camp **never** attacks two waves in a row unless it is the only one left on its road".
- `CAMP_AND_WAVE_DIRECTOR.md §3` step 3: "× `repeat_penalty` if `c` attacked in `w-1`" — a ×0.25 score multiplier, not a filter.
- `SIMULATION_RESULTS.md §S1`: "a camp attacked twice in a row in **< 0.6 % of waves**."
- `CAMP_AND_WAVE_DIRECTOR.md §3` step 6: the champion retry is "appended to the next wave" — a repeat by construction, every time.

**1.3 D18's total-threat identity is broken by `threat_class`, and both readings are broken.**
- `§D18`: "so the total is `T(w) · k^0.4`".
- `CAMP_AND_WAVE_DIRECTOR.md §2`: "A camp attacking in wave `w` **alone** gets `T(w) · threat_class · (1 + local_step · (i-1))` … with `k` fronts … each front's share is `T(w) · k^(-front_exponent)` **split among the camps on that front by their threat class**."

If `threat_class` multiplies after the split (as the k=1 sentence does), total = `T(w)·k^0.4 × mean(class)`; a fortress wave is 1.7/0.75 = **2.27×** an outpost wave at the same `w`, and the director's score function (`§3` step 3) has no threat term to compensate. If it normalises inside the front, then `§D13`'s "threat ×" column and `§D18`'s "Camp threat class multiplies its share" do nothing at all. No reading satisfies the stated identity.

**1.4 Map 1 has 8 camps over 3 roads, and the start split says 7.**
- `§D9`: "At least **three** principal roads carry camps; one road may be peaceful (structures and exploration only). Minimum **7 camps** *(start: 2/2/3 over the hostile roads)*."
- `§D19`: "map 1 = **8 camps** / 15 waves".

2+2+3 = 7. Map 1 needs an eighth camp either on a hostile road (contradicting the 2/2/3 start split) or on the peaceful road (contradicting "structures and exploration only").

**1.5 "Silence is not information" while the algorithm pays for silence.**
- `§D16`: "Silence of a road is not information".
- `CAMP_AND_WAVE_DIRECTOR.md §3` step 3: "× `(1 + idle_front_bonus)` if its road was not active in `w-1` and `w-2`" (0.4 → ×1.4).

A road quiet for two waves is 40 % more likely to be the next front. The player will learn this in three waves; the UI then hides the one signal the director emits.

**1.6 D16 forbids markers; D23 makes camps render above the fog.**
- `§D16`: "Undiscovered camps leak nothing: no label, **marker**, tooltip, minimap pin…".
- `§D23`: "Undiscovered structures and camps **render**; only geometry above the fog layer is visible (roof tips, **flags**, tall stones)."

A camp flag above the fog slab *is* a marker, and a flag is the single most legible one.

**1.7 D11 forbids universal castle defence; N20 exists to provide it.**
- `§D11`: "**No universal castle defense.**"
- `ARTIFACT_CATALOG_V2.md §3 N20`: "Chain propagators may jump between enemies on different roads within range (ignores route separation)."

Also, D11 only verifies that *one* tower covers one gate ("an ordinary tower (range 4) … covers at most the last stretch of one gate approach"). The player owns many towers; a four-tower ring at a central castle is trivially within mutual support and is not what the tool measures.

**1.8 Four simultaneous fronts are referenced but structurally impossible.**
- `CAMP_COMPOSITION_PROFILES.md §Profile Assignment Rules`: "across the **3–4 hostile roads in a wave**, no two active camps share the same profile".
- `CAMP_AND_WAVE_DIRECTOR.md §1`: `"parallel_cap": [[1, 1], [3, 2], [9, 3]]`, and `§D9` makes one road peaceful.

Max 3 fronts, and with a peaceful road only 3 hostile roads exist anyway. `SIMULATION_RESULTS.md §S1` shows 3-front waves at 0–6 %.

**1.9 A guarantee is attributed to a decision that does not contain it.**
- `CAMP_COMPOSITION_PROFILES.md`: "**Anti-homogenization guarantee (D15):** The director ensures that … no two active camps share the same profile".
- `§D15` lists: single front for waves 1–2, parallel count, threat budget, repeat rule, rear weighting, idle bonus, feasibility, same-road merge. No profile constraint.

**1.10 The coverage matrix's own claim is false, and its prose contradicts its matrix.**
- `CAMP_COMPOSITION_PROFILES.md §Tower Role Coverage Checklist`: "Every profile has **≥4 green checks** — no profile is solvable with one rune family."
- Same table, **Armored** column: only "Area DoT" and "Armor shred / bypass" are ticked — **2**.
- `§Profile 3` prose lists five answers: "Stone … Fire … Poison … Meteor … Volcano".

**1.11 Profile identifiers differ between the two files that must agree.**
- `CAMP_AND_WAVE_DIRECTOR.md §1`: `"profiles": ["swarm", "raiders", "armored", "distributed", "shielded", "healers"]`.
- `CAMP_COMPOSITION_PROFILES.md`: "Profile 5 — **SHIELDED_WALL**" and the assignment table uses `Shielded_Wall`.

`shielded` vs `SHIELDED_WALL` is a lookup that fails or silently defaults, in the one table that decides enemy composition.

**1.12 Frozen prep vs structures that need time to pass.**
- `§D1`: "`prep` … unlimited, **nothing happens with time**."
- `STRUCTURE_CATALOG_V2.md §Traveling merchants v2`: "Merchants … **walk in**, stall at a roadside anchor"; Caravan "Stays **2 waves**, then leaves the map."

Either time does not pass in prep (merchants never arrive) or it does (unlimited prep means the 2-wave stay is unenforceable — the player simply never presses Start).

**1.13 The save rule contradicts the camp data model it saves.**
- `CAMP_AND_WAVE_DIRECTOR.md §3`: "Save: store **nothing but** `{seed, completed_wave, retries}` — the schedule is recomputed."
- `CAMP_AND_WAVE_DIRECTOR.md §1`: camp has `discovered` and `status: waiting|attacking|destroyed`.

`discovered` is player-driven, not seed-derived. `destroyed` depends on whether a champion leaked, which is also not seed-derived. `STRUCTURE_CATALOG_V2.md §Implementation notes` says the opposite policy for structures: "Saves: structure state stays under `world.content.<id>`". Two save policies for one file.

**1.14 "No passive income" keeps a passive combat faucet.**
- `§D6`: "**No mana from waiting.** `mana_regen_per_s` stops producing idle income."
- `SYSTEM_DEPENDENCY_MAP.md §Loop and time`: "`_sim_step` (passive mana: `mana += effective_mana_regen() * min(dt, countdown)` in build, `* dt` in combat)" — confirmed in `scripts/game.gd:642`.

Only the build branch dies. Combat still pays mana per second for doing nothing, scaled by wave length. "No passive income" is true only for prep.

**1.15 D21's "no discount" is false against the price-decay mechanic it depends on.**
- `§D21`: "Price = the exact cost of assembling it by hand **right now** … **No discount, no exploit**: only the clicks disappear."
- `SYSTEM_DEPENDENCY_MAP.md §Economy`: "`scripts/economy.gd` (rune price **growth/decay**…)"; `scripts/economy.gd:13`: "`rune_buys` … (decays per cleared wave)".

"Right now" ≠ "over time". A patient manual buyer pays decayed prices between combines; a direct buyer pays today's 2^(g-1) prices in one block. One of the two routes is always cheaper, so "exact" is wrong in one direction by construction.

**1.16 The castle's 12:1 exchange rate appears in exactly one sentence and nowhere in the economy section.**
- `ARTIFACT_CATALOG_V2.md §3 N10`: "rate above **the castle's 12** → no arbitrage."
- `§D20–D22` (the entire economy chapter) never defines a mana↔stone exchange; `STRUCTURE_CATALOG_V2.md §Traveling merchants v2` gives the Money changer "11–16 mana/stone".

If the castle really converts at 12, the new Money-changer merchant is dominated most of the time — the merchant exists only to be worse than a rate the docs forgot to write down.

**1.17 One relic, two IDs.**
- `ARTIFACT_CATALOG_V2.md §2`, S05 row: "**obsolete (D6)** → *Spring Tithe*" / "each cleared wave's reward ×1.25".
- `ARTIFACT_CATALOG_V2.md §3 N14`: "**Spring Tithe (common, replaces S05).** Each cleared wave's reward ×1.25."

An implementer adding both gets ×1.5625 on every wave clear.

**1.18 The water migration contradicts itself: grades stay, effects move down.**
- `WATER_REWORK_CANDIDATES.md §Recommendation`: "Migration: `push` → `puddle`, `backflow` → `confluence`, `tide` → `flood` (**save migration keeps runes and grafts; grades unchanged**)."
- Same file: puddle is **G2**, confluence is **G3**, flood is **G5**; today `push` is G3, `backflow` G4, `tide` G5.

A G3 Water rune keeps G3 but now carries a G2 effect; a G4 keeps G4 with a G3 effect. Also G2 "shield regen ×0.5" references shield regeneration, which no enemy kind in `CAMP_COMPOSITION_PROFILES.md` has ("shielded … directional damage reduction").

**1.19 The only quantified economy target cannot be evaluated on the new map length.**
- `docs/DECISIONS.md` entry 18: "a no-Mana player earns roughly **12,000–15,000 mana by wave 25**".
- `§D19`: "Today's maps are 30 waves" → V2 maps are 15–16.

DECISIONS.md is declared authoritative and overriding, has no 2026-12-01 entry for any of D1–D23, and the one number an economy implementer must hit is defined on a wave that no longer exists.

**1.20 The threat-curve fit point is stated twice, differently.**
- `§D18`: "g fitted so **wave 16** ≈ today's wave 25 threat".
- `CAMP_AND_WAVE_DIRECTOR.md §2`: "`g` so `T(waves_per_map)` = today's wave-25 threat", with `waves_per_map = [15, 15, 16]`.

Maps 1–2 have no wave 16; one `g` is asked to hit three different endpoints.

---

# 2. Exploits and degenerate strategies

**2.1 Camp-mouth camping — the whole map becomes irrelevant.**
Rules: `§D10` "Any discovered, physically valid, unoccupied cell is buildable. Camp footprints, structures, road, water, castle compound stay blocked." `§D11` towers are range 4. `§D7` "parallel legs keep ≥ 3 cells between them (tower room)". `ARTIFACT_CATALOG_V2.md §3 N02`: "Enemies take ×1.3 damage during their first 8 s after leaving their camp."

1. Walk the road until the fog lifts and a camp appears (discovery is permanent).
2. Build off-road towers in the cells beside the camp's first road tile — outside the footprint, so D10 permits it.
3. The camp's entire stream, including the champion, is inside range 4 from its first step.
4. Stack N02 (+30 % on spawn), N19 (+1 range after 8 waves), N03 (supporter coverage) and N04 (permanent damage for champion kills).
5. Every subsequent attack from that camp dies at the mouth. The camp dies on its final attack (`§D14`) and pays stones + a relic (`§D20`).
6. Repeat camp by camp. The castle, the four gates and D11's coverage invariant are never tested.

The verification tool named in D11 ("for every buildable cell, path tiles covered per principal road") measures *castle-adjacent* coverage and will report a clean pass while this strategy exists. Nothing in D7–D11 prevents building at a camp's exit.

**2.2 Front-banner churn — D22's stated risk does not exist.**
Rules: `§D16` "In prep the player sees the **fronts** … of the next wave only — gate banners and the road glowing up to the discovered edge." `§D3` sell is legal in prep. `§D22` "Selling refunds 50 % … Relocation without loss is not added: committing towers to a front that then goes quiet is a legitimate risk (D16)." `ARTIFACT_CATALOG_V2.md §2 R05`: 70 % refund, "the V2 answer to a wrong front guess".

1. Read the gate banners in prep (free, exact, every wave).
2. Sell everything on the non-bannered roads (50 %, or 70 % with R05).
3. Rebuild on the bannered gate.
4. Repeat. With k ≤ 3 and one peaceful road, you never hold more than three positions and you always know which.

There is no guess to be wrong about. The cost is a 30–50 % rebuild bill per wave — a *tax on correct play*, not a risk. D22 argues the opposite of what D16 enables.

**2.3 Forge mana→stone arbitrage.**
Rules: `STRUCTURE_CATALOG_V2.md §New structures`: "Melt a tower body (**sold value ×1.5 as stones**)". `§D22`: "Selling refunds 50 % of min(paid, rebuild)". `ARTIFACT_CATALOG_V2.md §3 N10`: stones at 14 mana each, "rate above the castle's 12 → no arbitrage".

1. Buy a body for B mana.
2. Melt it: sold value = 0.5·B (mana-denominated per D22), ×1.5 = **0.75·B stones**.
3. That is **1.33 mana per stone**, against the Money changer's 11–16.
4. Repeat.

If the units are as written, the forge beats every stone source by roughly an order of magnitude and the entire stone economy is a body-melting loop. If the units are wrong, the doc still has no stone faucet that can pay for `Cleanse 30 stones` + `Tribe: Pay stones` + `Watchtower: Repair (stones)` — 8 camps × 4–14 stones ≈ 48–60 stones per map against a 30-stone cleanse. Either reading makes exploration a single verb.

**2.4 Runestone free grade-up.**
Rules: `STRUCTURE_CATALOG_V2.md §Existing structures`: "**attune** — insert a rune; it returns **one grade higher** … Once per runestone per map." `ARTIFACT_CATALOG_V2.md §3 N08`: "Each structure can be used **once more per map**." `§D21`: G4 = 8×G1 + 110, G5 = 16×G1 + 260.

1. Buy G4 directly (D21 price).
2. Attune → G5 for free.
3. With N08, do it a second time.
4. If the generator places more than one runestone, multiply again — `STRUCTURE_CATALOG_V2.md` gives `per_map` counts only for Smuggler's den ("≤ 1 per map") and the Watchtower distance; every other structure's count is undefined.

The top grade is available at roughly half price, and the only guard is a limit whose denominator is unspecified.

**2.5 Runestone soft-lock.** Same section: "the inserted rune for a wave (it attunes during the next wave)". If the player has one tower, attuning its rune means defending the next wave without it; if the player never presses Start (`§D2`, prep unlimited), the rune never returns. No cancel is specified.

**2.6 Champion snipe — leaking is cheaper than clearing.**
Rules: `§D14` "the camp is destroyed only when that attack is cleared **with the champion dead**". `ARTIFACT_CATALOG_V2.md §2 R06` "heal 1 per destroyed camp", `S04` "+3 castle max HP", `§3 N21` "The first leak each wave is reflected".

1. On a camp's final attack, arrange coverage so only the champion's tile band is covered.
2. Let the escorts walk into the castle — D14's condition is the champion, not the stream.
3. Camp destroyed → stones + relic + R06 heal.
4. R06 and S04 repay the HP.

"Cleared" is never defined. If "cleared" means zero enemies alive, D14 contradicts its own next sentence ("If the champion survives (leaks), that attack is repeated") — a leak means not cleared, yet the repeat rule is written as if only the champion matters.

**2.7 Altar curse loop.**
Rules: `STRUCTURE_CATALOG_V2.md §Existing structures` Altar: "Blessing + curse … Cleanse stays (**30 stones, scaling**)". `ARTIFACT_CATALOG_V2.md §3 N15`: "kill mana ×1.15 per curse held (max 3)". `§3 N16`: "Cleansing a curse also grants a relic choice from the next rarity up."

1. Take a curse for a ×1.5/×2.0 blessing.
2. Keep it for +15–45 % kill mana.
3. Cleanse for 30 stones → N16 pays a relic from the next rarity up.
4. Repeat. "Scaling" is undefined — by cleanse count (bounded, fine) or by altar (unbounded, relic printer). With N08 the altar is usable twice per map regardless.

**2.8 Smuggler's swap is free upside, not a gamble.**
`STRUCTURE_CATALOG_V2.md §New structures`: "once per map can swap a held relic for a **random one of the next rarity**", Risk column: "gamble". Per `ARTIFACT_CATALOG_V2.md §1`, Common = "a clear strategic direction", Rare = "a strong specialization", Epic = "changes a rule". Swapping your worst relic up a tier has strictly positive expected value and no stated cost. Always swap.

**2.9 Armored is a coin flip decided at map generation.** `CAMP_COMPOSITION_PROFILES.md §Profile 3`: brute 40 % / shielded 30 %, "2× effective HP of Swarm", answers limited to Fire/Volcano/Meteor/Poison/Stone. A run that unlocked Electric/Ice/Water/Light/Blood/Hive/Golem has no answer, profiles are "fixed for that camp's entire life", and the schedule is hidden — so the player cannot even choose to avoid the camp. This is a run-ending loss with no player decision in it.

---

# 3. Missing cases and undefined behaviour

**3.1 There is no win condition.** `§D1` defines `prep`, `combat`, `resolve`, `travel`, `lost` — no `won`. `§D19` fixes 15/15/16 waves. Nothing states what ends a map: last wave cleared, all camps destroyed, or castle HP. An implementer must invent it, and the two candidate answers disagree whenever a camp survives the last wave.

**3.2 Zero camps left before the last wave.** `CAMP_AND_WAVE_DIRECTOR.md §3` step 1: "`A = Σ attacks`. Feasibility: `A ≤ Σ_w cap(w)` else add waves (never drop attacks)". With A = 0 the director schedules nothing, yet `§D20` still pays "one global reward per wave" — waves 12–15 become free income for a player who already won. Either clearing all camps should end the map, or empty waves must not pay.

**3.3 One camp left on the map.** `§D15`'s exception is "unless it is the only one left on its **road**". If it is the only camp left on the *map*, the repeat rule is void forever and every remaining wave is single-front — exactly where S1 promises the peak of multi-front pressure. `SIMULATION_RESULTS.md §S1` never models camp destruction, so its histograms are an upper bound that decays as the player wins. The doc's "Reading" ("multi-front density grows with the map") is therefore false for the second half of a won map.

**3.4 Champion leak on the final wave.** `CAMP_AND_WAVE_DIRECTOR.md §3` step 6: "appended to the **next** wave". At w = W there is no next wave. Undefined: does the camp survive the map, is the map won with a live camp, does the leak end the run?

**3.5 Champion leak breaks the accounting and the feasibility guarantee.** `§4`: "per launched camp: `attacks_left -= 1`; if it was its final attack and the champion died → destroyed". If the champion leaked, `attacks_left` is already 0 and the camp is alive; step 6 then appends one more attack. `A = Σ attacks` was computed from the initial attacks and is never recomputed, so both "never drop attacks" and the deadlock check silently exclude every retry. `§7`'s test "schedule always complete, no deadlock" does not test the retry path.

**3.6 `retries` as a scalar cannot reconstruct the schedule.** `§3`: "Save: store nothing but `{seed, completed_wave, retries}`", and step 6: "re-planned from the same seed + state". Two retries in different orders, or on different camps, give the same `{seed, completed_wave, retries=2}` and different schedules. Minimum viable state is an ordered list of `{wave, camp_id}`.

**3.7 `discovered` and `destroyed` are lost on load** (see 1.13). Concrete symptom: discover a camp, save, reload — the camp card (`§6`: "Camp card (discovered camps only)") is gone, and `§D16`'s "An undiscovered camp destroyed earlier shows as ruins when found" cannot be honoured because the load has forgotten the discovery.

**3.8 Save-scumming a champion leak.** `SYSTEM_DEPENDENCY_MAP.md §Save`: "Saves happen between waves only", and the wave-end pipeline is "`camps.finish_wave`, economy/merchants/meta hooks, wave reward, `structures.after_camp`, autosave". `CAMP_AND_WAVE_DIRECTOR.md §4`: camp results resolve "in one pass at wave end, in camp-id order". Nothing states the autosave fires *after* the resolve pass. If it fires before, a leak is erased by reload: the wave is complete, the camp is alive, and `attacks_left` recomputes as if the attack never happened.

**3.9 All fronts at once, when the cap and the feasibility check disagree.** `§3` step 1 says "else add waves"; step 4 says "if not, take the most urgent camps instead". One of these overrides `parallel_cap` or `waves_per_map` without saying which, and `§D19` fixes the wave count that step 1 is allowed to exceed.

**3.10 Which pause blocks what.** `§D3`: "While any pause is active **every** gated action is refused, **in any state**." `SYSTEM_DEPENDENCY_MAP.md §Loop and time`: "pause (`_player_paused` + `_pause_owners`, `time_mult()`)". No doc defines which owners exist (modal, menu, focus loss, dev overlay) or that they clear reliably. A stale owner is a silent, permanent "Build does nothing" in prep with no visible cause.

**3.11 Two gated verbs do not exist.** `§D3` gates `move` and `scout`. `§D22`: "Relocation without loss is **not added**" (so `move` has no command). The only scouting in V2 is `ARTIFACT_CATALOG_V2.md §3 N06`'s relic-gated "scout wisp" — `§D10` grants building anywhere *discovered*, but nothing in the design defines how discovery is paid for or paced. The gate list documents verbs the design never specifies.

**3.12 Ability activation is outside the gate.** `§D3`'s list omits graft/ability activation and summons, yet the engine has both (`ARTIFACT_CATALOG_V2.md §2 E02`: "every 3rd **graft activation** repeats"; `SYSTEM_DEPENDENCY_MAP.md` lists `summon_runtime.gd`). Either activation is a live player verb (combat is not read-only, D3/D4 are false) or it is automatic (say so, because "read-only" is the whole justification for unlimited pause).

**3.13 Resolve modal pile-up.** `§D20`: "Wave clear = one global reward per wave" and camp destruction "a chance at an artifact choice". `CAMP_AND_WAVE_DIRECTOR.md §5`: "choice of 3". Three camps can finish their final attack in one wave (`§D15` permits multiple champion attacks from wave 6 on), plus `structures.after_camp` triggers. Up to four choice modals open in one resolve pass with no defined order, no cap, and no defined interaction with `§D3`'s pause rule.

**3.14 Merchant/structure timing.** A merchant "spawn[s] at road nodes beyond the discovered edge" and walks in; `§D3` gates `merchant` in combat. If it arrives mid-combat it cannot be traded with, and "leave after their stay" may expire before the next prep. If the road it walks is the player's own structure anchor, pathing around a blocked cell is undefined. Caravan "Stays 2 waves" — undefined whether the counter advances on waves the player never started.

**3.15 Altar HP sacrifice has no floor.** `STRUCTURE_CATALOG_V2.md §Existing structures`: sacrifice "5 castle max HP". Undefined below 5, and undefined whether `S04` (+3 max) or `R06` (heal 1 per camp) can restore sacrificed maximum.

**3.16 Abandoned forge "1 grade lower" from G1.** Fusing two G1 bodies "keeps the higher grade and both bodies' passive traits for 1 grade lower" = grade 0, which does not exist. Undefined.

**3.17 Starting wallet vs wave 1.** `§D17`: "threat sized for the starting wallet". The wallet is 80 mana / 20 stones (`SYSTEM_DEPENDENCY_MAP.md §Economy`) and a G1 rune is 40. No doc states the wave-1 loadout (body + rune + supporter) or a minimum viable defence, so D17's threat cannot be sized.

**3.18 Bankruptcy is unendable.** `§D6` removes the passive floor. Income is "kills, wave clear, camp destruction, mana-rune mechanics … artifacts, structures, merchants" — every one of them requires either a kill or a purchase. A player with 0 mana, 0 towers and >0 castle HP cannot earn, cannot build, and cannot lose. The old regen was the floor that made this state impossible.

**3.19 `resolve` and the renamed states are a save-format change that is not listed.** `§D1` adds `resolve` and renames `build`→`prep`; `SYSTEM_DEPENDENCY_MAP.md §Loop and time` still lists "`build | spawning | fighting | travel | lost`", and `§Save` says `save_codec.gd` has "v1–v13 migrations". `IMPLEMENTATION_PLAN.md` covers this with one line: "Old saves must keep loading (they regenerate their old map)."

**3.20 Old saves meet the new director.** `§D8`: "flagless saves keep the old single path"; `IMPLEMENTATION_PLAN.md`: "Old saves must keep loading (they regenerate their old map)". An old save at `completed_wave = 22` on a 30-wave map now runs a 15-wave director over one road, with `camp_indices` / `WAVES_PER_CAMP = 5` camps and a `parallel_cap` that has no meaning. Nothing says whether the wave count is clamped, the run restarted, or the old path keeps old rules.

**3.21 Banner indexing is ambiguous.** `CAMP_AND_WAVE_DIRECTOR.md §6`: "front banners on the gates of `schedule[w+1]`". During the prep *before* wave 1, `w` is 0 and `schedule[1]` is wave 2. Whether `w` is the completed wave or the upcoming one is never stated.

---

# 4. Decisions that will feel bad

**4.1 Read-only combat removes the genre's feedback loop.** `§D3` removes every verb; `OPEN_DECISIONS.md` item 2 locks targeting ("D3 locks it (no interventions in the first prototype)"); `§D16` withholds composition and counts. The player now has strictly *less* information than today, where `OPEN_DECISIONS.md` item 1 records "the HUD shows the next wave's enemy kinds (with hover cards, user 30 Nov)". Tower defence is watch → diagnose → adjust; V2 keeps the watch and deletes the adjust. `§D5`'s 5× speed is the admission: the design expects players to skip the part the game is named after.

**4.2 The hidden schedule is a formality.** `§D16` reveals the exact gates one wave ahead. The only hidden facts are count and composition, so the strategic question collapses to "stack the announced gate" — and 2.2 then makes even that free. The player never experiences a guess, which is the one thing the headline feature was supposed to produce.

**4.3 Camp destruction has no player verb.** `§D14`: a camp dies only when *its* final attack is cleared. `§D10` only says you cannot build on it. There is no siege, no provoke, no sabotage, no way to bring a camp's attack forward. The map's stated objective is a timer; the correct play when you find a camp is to wait. That is the opposite of "strategic".

**4.4 Selling to move taxes correct play.** `§D22` refunds 50 %. A player who reads the banners and moves pays 30–50 % of their defence per wave; a player who ignores the banners and builds a static ring at the castle pays nothing and is never wrong by more than the k-split. The information the design provides is a liability, so the optimal behaviour is to ignore the feature.

**4.5 Armored profiles are a run-ending coin flip** (see 2.9). Two answers in the matrix, five in the prose, profiles fixed for life, schedule hidden. The player loses to a map-generation roll, not to a decision.

**4.6 Fifteen-wave maps of mostly menus.** `§D19` halves map length, `§D2` removes the countdown so prep has no pacing pressure, `§D3` removes combat verbs. The part that shrinks is the gameplay; the part that stays is the shop and armory UI.

**4.7 A reward for something you never saw.** `CAMP_AND_WAVE_DIRECTOR.md §5`: "Undiscovered camp destroyed: reward is still paid, the message says 'a camp fell' without naming or locating it". The player gets currency with no causal story — and the amount fingerprints the archetype the doc promised to hide (outpost 4 / camp 6 / town 9 / fortress 14, and `ARTIFACT_CATALOG_V2.md §2 C04` adds "2 × its attack count").

**4.8 The altar's HP sacrifice is a blind bet.** "a relic, 5 castle max HP, or a G3+ rune → blessing ×1.5 → ×2.0". You cannot price 5 max HP without knowing the next wave's threat, which `§D16` hides. Every player will pick the relic or the rune, because HP is the only resource that ends the run — the choice is not a choice.

**4.9 Merchants you can never meet, caravans that never leave** (see 1.12). Either the walk-in never completes (the merchant is absent) or prep is infinite (the stay is meaningless). `STRUCTURE_CATALOG_V2.md §Traveling merchants v2`'s entire "Why detour" column is unrealisable until this is decided.

---

# 5. The five changes I would make, ranked

**1. Make the camp approach contested and give camps one player verb.**
Fixes 2.1 and 4.3, the strategy that deletes the rest of the design. Either forbid building within tower range of a camp's first N route tiles (N ≥ 5), or give camps a sally that destroys forward towers; and add exactly one offensive verb usable in prep — siege a *discovered* camp for mana/stones, or provoke its next attack forward one wave.
Acceptance: extend `tools/road_coverage.py` to flag every buildable cell within range 4 of a camp's first 4 route tiles, and require zero flags; a test asserting no legal build order can cover a camp mouth before its first attack.

**2. Decide what the front banner is allowed to reveal, and make commitment unavoidable if it reveals gates.**
Fixes 2.2, 4.2, 4.4. Either show only a *count* of fronts (or a two-wave-out hint with no gates), or keep exact gates and remove the churn: no sell of a tower that fought in the last wave, or a per-wave relocation budget, or refund 0 on a tower that has taken damage.
Acceptance: a bot that plays "churn to the banner" must not out-earn a bot that plays "static ring" by more than a stated margin. Today the design guarantees churn wins.

**3. Put threat, the parallel cap and `threat_class` on one unit.**
Fixes 1.1, 1.2, 1.3, 3.2, 3.9, 3.10. Define `k` = distinct roads with ≥ 1 camp this wave; cap `k`, not camps; define per-front threat as `T(w)·k^-0.6·norm(class, front)` so D18's total identity holds exactly; make the repeat rule a hard filter, not ×0.25; and decide whether step 1 or step 4 wins when the cap and feasibility disagree.
Acceptance: `tools/director_sim.py` reports total threat per wave within ±2 % of `T(w)·k^0.4` across 10 000 seeds, zero repeat violations outside the documented exception, and zero waves where `slots(w) > cap`.

**4. Define the map's terminal state, then make the save contract match it.**
Fixes 3.1, 3.2, 3.4, 3.5, 3.6, 3.7, 3.8, 3.19, 3.20. State the win condition (recommendation: all camps destroyed, or last wave cleared with castle alive, whichever first — not both). Replace the save rule with `{seed, completed_wave, camps: [{id, discovered, destroyed, attacks_left}], retries: [{wave, camp_id}], structures: {…}}`; fire the autosave strictly *after* the resolve pass; keep empty waves unpaid.
Acceptance: leak a champion, save, reload — the retry is still scheduled; discover a camp, save, reload — the card is still there; `completed_wave = 22` on an old 30-wave save reaches a terminal state without an assertion.

**5. Put a floor under the economy and define the stone faucet with units.**
Fixes 2.3, 2.4, 1.14, 1.15, 1.16, 1.17, 3.18. Choose one: keep a small guaranteed per-wave income (so a 0-tower state is recoverable), or add an explicit bankruptcy→`lost` transition. State stones per wave, give the forge an explicit unit and a cap, state whether the castle converts mana↔stone and at what rate (or delete N10's "the castle's 12"), merge S05/N14 into one relic, and decide whether `mana_regen` survives in combat at all.
Acceptance: a "spend everything, leak everything" bot reaches a terminal state in every seed — never an unendable run; measured stone income per map is checked against the structure price list; the forge's mana-per-stone is documented and compared against the Money changer's 11–16.

---

Two things I did not verify and that the docs leave open, so they are not counted above: whether the generator can actually place ≥ 7 camps and 4 gated roads on a 64×64 map with `≥ 3` cells between parallel legs and `distances 6–18` for side roads (no measurement exists in the folder), and whether `tools/road_coverage.py` exists yet — `§D11` calls it "Stage B" and `IMPLEMENTATION_PLAN.md` lists Stage B as "running".
