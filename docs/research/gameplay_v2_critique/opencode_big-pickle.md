<!-- opencode/big-pickle -->
## 1. Contradictions

### 1.1 V2 docs bypass the authoritative decision file
- `docs/DECISIONS.md`, "Precedence": "This file wins over every other document: `RUNE_MECHANICS.md`, the reports, the GDD and briefs in `source_package/`, and older TODO wording... Where they disagree, the older text is marked as superseded rather than deleted."
- `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`, "1. Core loop — preparation · combat · resolution" / D1-D6: defines `prep/combat/resolve`, manual start, combat read-only, unlimited genuine pause, and "No mana from waiting. `mana_regen_per_s` stops producing idle income."
- `docs/DECISIONS.md`, "Decisions" #9/#18 and "Save / load": still states "saving stays between waves only... Passive income is 1.5 mana/s; ... Preparation regen is limited to the existing countdown... An early call pays **all remaining countdown × regen**..." and shop/economy rules built around that model.
- Impact: V2 is written as decisions, but DECISIONS.md has not been superseded/updated. An implementer cannot tell which file is authoritative for loop, economy, pause, and save.

### 1.2 Pause/read-only model conflicts with current authoritative pause behavior
- `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`, D3: "In combat it refuses `build, sell, move, buy_rune, buy_body, combine, craft, graft, socket, unsocket, policy, merchant, structure, scout`. ... While any pause is active **every** gated action is refused, in any state. Read-only inspection... stays open in combat."
- `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`, D4: "Pause stays unlimited and free... pausing in combat only lets the player look. No pause budget."
- `docs/DECISIONS.md`, #9: "saving stays between waves only" is the only related settled pause/save rule; no read-only combat gate, no pause-during-any-state gate, no action list. `docs/gameplay_v2/SYSTEM_DEPENDENCY_MAP.md`, "Commands a combat lock must cover" lists a different live command surface (`try_build`, `sell_tower`, `buy_rune`, `buy_body`, `use_tower_body`, `set_tower_policy`, `combine_armory` direct calls, `swap_inventory`, `swap_armory` free, `send_probe`).
- Impact: the action gate is underspecified and contradicts the current command inventory; "every gated action is refused, in any state" while paused also conflicts with "prep is unlimited, nothing happens with time" unless prep is explicitly defined as non-interactive under pause.

### 1.3 Passive mana removal is incomplete and internally inconsistent
- `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`, D6: "`mana_regen_per_s` stops producing idle income. Income sources: kills, wave clear, camp destruction, mana-rune mechanics (siphon/mark), artifacts, structures, merchants... Artifacts/nodes/curses that scale regen or countdown are reworked..."
- `docs/gameplay_v2/ARTIFACT_CATALOG_V2.md`, "2. Audit of the current pool": S05 "obsolete (D6) → *Spring Tithe*"; `dry_spring` becomes "wave-clear reward −30 %"; `short_fuse` becomes "enemies move ×1.1 faster."
- `docs/gameplay_v2/STRUCTURE_CATALOG_V2.md`, "Existing structures, redesigned": Runestone "inserted rune for a wave (it attunes during the next wave)..." - timing is defined, but economy impact of "a wave" is not reconciled with D1 no-countdown/no-idle-mana prep.
- `docs/DECISIONS.md`, "Implemented economy v2": "Passive income is 1.5 mana/s... Preparation regen is limited to the existing countdown... An early call pays **all remaining countdown × regen**..."
- Impact: D6 is not a local change; it invalidates current economy, HUD, artifacts, curses, bots, tests, and save fields named in `SYSTEM_DEPENDENCY_MAP.md`, but only some downstream items are reworked.

### 1.4 Camp/wave map model contradicts current authoritative world model
- `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`, D19: "map 1 = 8 camps / 15 waves, map 2 = 9 / 15, map 3 = 10 / 16 *(start)*... Three maps (biomes) stay. Today's maps are 30 waves."
- `docs/gameplay_v2/CAMP_AND_WAVE_DIRECTOR.md`, "1. Data": `"waves_per_map": [15, 15, 16], "camps_per_map": [8, 9, 10]`.
- `docs/DECISIONS.md`, #14: "BD/D1 places six permanent camps at equal route intervals... One camp owns five consecutive waves... AQ4 ends the map after the final champion (no refill)."
- Impact: camp ownership, wave count, map length, save assumptions, and reward pacing all change, but the authoritative decision file still describes the opposite structure.

### 1.5 Save contract is self-contradictory
- `docs/gameplay_v2/CAMP_AND_WAVE_DIRECTOR.md`, "3. Schedule": "Save: store nothing but `{seed, completed_wave, retries}` — the schedule is recomputed."
- `docs/gameplay_v2/CAMP_AND_WAVE_DIRECTOR.md`, "7. Tests and simulations C1 delivers": "save/load between waves mid-map regenerates the identical schedule."
- `docs/gameplay_v2/STRUCTURE_CATALOG_V2.md`, "Implementation notes": "Saves: structure state stays under `world.content.<id>` (codec schema entries added). Tests per structure: interaction flow, reward booking, save/load mid-structure, D16 leaks."
- `docs/gameplay_v2/SYSTEM_DEPENDENCY_MAP.md`, "Save": "Saves happen between waves only; the map regenerates from seed + modifiers, so new world/camp features must be seed-derived or stored."
- `docs/DECISIONS.md`, "Save / load": "saving is allowed **only between waves**. A load always resumes at 'next wave'... corrupt, unknown-version or incomplete files are rejected without changing the running game."
- Impact: "nothing but seed, completed_wave, retries" cannot preserve discovered camps, structure usage, merchant stock/visits, caravan departure, runestone attunement, destroyed-but-undiscovered camps, relic/curse state, or mid-structure decisions. There is also a direct conflict between "saves happen between waves only" and "save/load mid-structure".

### 1.6 Direct-grade castle shop pricing/currency conflicts with current economy
- `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`, D21: "Castle shop sells unlocked grades directly... Price = the exact cost of assembling it by hand right now: the next `2^(g-1)` G1 prices from the current purchase counter... plus the combine fees (`10·(g'-1)` per combine...) buying advances the purchase counter by `2^(g-1)`. No discount, no exploit... Bought runes have no grafts. Manual combine stays..."
- `docs/DECISIONS.md`, "Shop and non-Mana income": "Rune price = base (40, summon 60) × min(1.08^k, 2)... Tower stone price = round(8 × min(1.2^owned, 5))... Graft fee stays 20 × 1.3^(N−2)..."
- `docs/gameplay_v2/ARTIFACT_CATALOG_V2.md`, "1. Rarity..." / C02: "Castle shop rule: merchant discounts never touch the castle shop... fixes C02 today discounting the castle shop."
- Impact: D21 gives mana-style rune math only, omits stone-bodied purchases, omits summon-rune base, and introduces another fee vocabulary next to existing combine/graft fees. "No discount, no exploit" is asserted, not proven against the live purchase counter and currency split.

### 1.7 Mana↔stone conversion has two incompatible designs
- `docs/gameplay_v2/STRUCTURE_CATALOG_V2.md`, "Traveling merchants v2": "Money changer *(new)* | mana ↔ stones at a rate that drifts each wave (11–16 mana/stone) | the brief's mana→stones strategy, only when found"
- `docs/gameplay_v2/ARTIFACT_CATALOG_V2.md`, N10: "Traveling merchants exchange mana → mana stones at 14 mana per stone (limit 6 per merchant visit)... rate above the castle's 12 → no arbitrage."
- Impact: two systems define different rates, directions, limits, and availability. N10's "no arbitrage" is false if Money changer can buy at 11 or sell in the other direction.

### 1.8 Information rules conflict with "permanent intel" structures
- `docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md`, D16: "In prep the player sees the **fronts**... of the next wave only... No compositions, no counts, no later schedule. Undiscovered camps leak nothing... Silence of a road is not information..."
- `docs/gameplay_v2/CAMP_AND_WAVE_DIRECTOR.md`, "6. Information": "Prep HUD: front banners on the gates of `schedule[w+1]`... never which camp, never counts, never later waves."
- `docs/gameplay_v2/STRUCTURE_CATALOG_V2.md`, "New structures": "Watchtower ruin... permanent sight post... the camp(s) on that road show their **next-attack banner** in prep (that road only)". Tribe "scout the road" reveals "whether a chosen principal road attacks **next wave**".
- Impact: one-wave scout can be D16-compliant; a permanent next-attack banner is persistent schedule intel. A scoutable "never attacks" result on the peaceful road also turns silence into information.

## 2. Exploits and degenerate strategies

### 2.1 Cursed Coin + no passive mana + conversion = intentional curse farming
- Rules: `GAMEPLAY_V2_DESIGN.md` D6 removes idle mana; `ARTIFACT_CATALOG_V2.md` N15 gives "+15% kill mana per curse held (max 3)"; N10/Money changer convert mana to stones; `STRUCTURE_CATALOG_V2.md` Smuggler's den "Sells **curses**... and buys your curses..."; Altar can give curses.
- Step by step: 1) Player gets N15. 2) Player acquires 3 cheap/controllable curses via altar/smuggler/cave. 3) All kill income becomes +45%. 4) Player funnels combat mana into stones through N10 or Money changer. 5) Player cleanses worst curse only when needed (Penitent's Chain/N16 further rewards cleanse).
- Result: curses become a farmable economy buff, not a risk, especially because D6 removed the competing passive-income baseline.

### 2.2 Watchtower/Tribe intel breaks hidden-schedule commitment
- Rules: D16 hides later schedule; D22 makes wrong-front commitment costly; Watchtower gives permanent next-attack banner for a road; Tribe can scout next-wave road status.
- Step by step: 1) Player repairs/uses intel structure on a key road. 2) In prep, player sees that road will/won't attack next wave. 3) Player builds/sells only on confirmed fronts. 4) D22's "legitimate risk" is removed for that road.
- Result: optimal play becomes "find intel structure, eliminate uncertainty", collapsing the multi-front hidden-schedule identity.

### 2.3 Mana-stone arbitrage and merchant drift abuse
- Rules: Money changer rate drifts 11–16 mana/stone; N10 gives 14 mana/stone, 6 stones/visit; D21 prices castle rune grades by mana assembly cost.
- Step by step: 1) Player holds mana after a high-kill wave. 2) If Money changer is at 11–12, convert mana to stones cheaply. 3) If rate is 16, convert stones to mana (if bidirectional) or avoid. 4) With N10, convert at fixed 14 when profitable relative to drifting rate/castle value. 5) Repeat on merchant revisit/stay extensions (C02 rework gives traveling merchants +1 wave).
- Result: economy becomes exchange-rate timing, not defense planning. The design needs one currency-exchange rule, direction, cap, and rounding.

### 2.4 Runestone attune/duplication is an unbounded graft multiplier
- Rules: `STRUCTURE_CATALOG_V2.md` Runestone "attune — insert a rune; it returns one grade higher **with one of its grafts duplicated** if it has grafts... once per runestone per map. ... inserted rune for a wave (it attunes during the next wave)".
- Step by step: 1) Player crafts a rune with a high-value grafted ability. 2) Inserts it into Runestone before a quiet/safe wave. 3) Next wave gets grade+1 and duplicated graft. 4) Repeats at every runestone on the map. 5) Combined with D21 direct-grade buying (no grafts) and CRAFTING_V3 pick rules, attune becomes the only scalable way to mass-produce grafted high grades.
- Result: best strategy is to hunt Runestones and schedule "attunement downtime" on safe waves; graft duplication can bypass crafting cost/complexity limits.

### 2.5 "Exact manual assembly cost" can be exploited by purchase-counter manipulation
- Rules: D21 "the next `2^(g-1)` G1 prices from the current purchase counter... buying advances the purchase counter by `2^(g-1)`".
- Step by step: 1) Player needs a high grade late. 2) Buys/combines in an order that leaves the purchase counter low before a big buy, or intentionally inflates it when irrelevant. 3) Because the counter is global/recent-buy based in current economy (`DECISIONS.md` "recent per-rune buys k; clearing a wave retains floor(k × 0.5)"), timing purchases around wave clear can cheapen or spike the "exact cost now".
- Result: optimal play is counter bookkeeping, not tactical defense. D21 removes click friction but keeps/exposes a metagamey pricing exploit surface.

### 2.6 Free relocation via 50% sell/refund under read-only combat
- Rules: D3 forbids sell in combat; D22 allows sell in prep at 50% refund of min(paid, rebuild); D16 hides schedule.
- Step by step: 1) Player guesses wrong front and overbuilds. 2) In next prep, sells wrong towers at 50% and rebuilds on revealed next front. 3) Because no passive mana exists, the loss is painful but still a dominant correction if the alternative is leak/castle damage.
- Result: degenerate "sell half the base every prep" churn on harder seeds; economy becomes refund math, and hidden schedule punishes less-experienced players disproportionately.

## 3. Missing cases / undefined behaviour

### 3.1 Save/load scope is undefined
- `CAMP_AND_WAVE_DIRECTOR.md` §3: save only `{seed, completed_wave, retries}`.
- `STRUCTURE_CATALOG_V2.md`: save structure state in `world.content.<id>`; "save/load mid-structure".
- `SYSTEM_DEPENDENCY_MAP.md`: "Saves happen between waves only"; "new world/camp features must be seed-derived or stored."
- Missing: discovered/hidden camp state, undiscovered-destroyed ruins, merchant inventory/remaining stay/visited offers, caravan departure timer, runestone attunement-in-progress rune, watchtower repair state, shrine bindings/lock timers, forge conversions, smuggler one-per-map swap, camp attacks_left/local_attack index, champion retry appended to which wave, and front-banner visibility state.

### 3.2 Champion leak/retry timing is undefined
- `GAMEPLAY_V2_DESIGN.md` D14: "If the champion survives (leaks), that attack is repeated later."
- `CAMP_AND_WAVE_DIRECTOR.md` §3: "Champion retry: if a champion leaks, that camp's final attack is appended to the next wave and the remainder is re-planned from the same seed + state..." §4: "global wave reward once."
- Missing: if appended, is it inside next wave's `T(w)` budget or added on top? Does it consume a parallel slot/cap? If the next wave already has max fronts, can it overflow? Is the retry "later" in same map or can it push beyond final wave? If champion leaks on final scheduled wave, is map end blocked? If champion is reflected by N21 Mirror Gate and later killed, is it "leaked"?

### 3.3 Zero/one camp left, empty road, peaceful road edge cases
- `GAMEPLAY_V2_DESIGN.md` D9: "At least **three** principal roads carry camps; one road may be peaceful..." D15: "a camp never attacks two waves in a row unless it is the only one left on its road".
- `OPEN_DECISIONS.md` #3: peaceful road may be absent on maps 2–3.
- Missing: when all camps on a road are destroyed, does that road become permanently silent? If one camp remains on the whole map, can it attack every wave despite repeat penalty/cap? If peaceful road exists, can structures/merchants still spawn there and can intel reveal it as permanently safe? If no peaceful road exists, are four-front waves possible despite parallel cap wording "≤3 from wave 9"?

### 3.4 All-fronts-at-once and same-road merge behavior
- `GAMEPLAY_V2_DESIGN.md` D15: "parallel count rises... ≤ 2 from wave 3, ≤ 3 from wave 9"; "Camps on the **same road** launching together merge into one stream (one front)."
- `CAMP_AND_WAVE_DIRECTOR.md` §4: "each camp gets its own spawn stream on its route... Same-road camps share the trunk crowd..."
- Missing: are merged same-road camps one front for threat split (`k^(-0.6)`) but two streams for spawn/crowd? How are spawn timings interleaved? If two camps on same road have different profiles/speeds, whose pacing governs trunk crowding? How is per-camp booking resolved when enemies die on shared trunk? Can three hostile roads plus a fourth hostile road (OPEN_DECISIONS 3) create k=4?

### 3.5 Undiscovered camp destruction and reward messaging
- `GAMEPLAY_V2_DESIGN.md` D16: "Undiscovered camps leak nothing... An undiscovered camp destroyed earlier shows as ruins when found."
- `CAMP_AND_WAVE_DIRECTOR.md` §5: "Undiscovered camp destroyed: reward is still paid, the message says \"a camp fell\" without naming or locating it; its node switches to ruins silently."
- Missing: if reward includes relic choice, the choice screen itself leaks that a camp was destroyed; can the player infer road/front from timing? Does "a camp fell" appear during combat, in resolve, or delayed? If the camp was on an undiscovered branch behind an undiscovered front camp, when does ruin become discoverable?

### 3.6 Structure timing windows under prep/combat/read-only rules
- D3 gates `structure` in combat and every gated action while paused. D1 gives unlimited prep.
- `STRUCTURE_CATALOG_V2.md`: Runestone "inserted rune for a wave (it attunes during the next wave)"; Caravan "Stays 2 waves, then leaves the map"; Watchtower "permanent".
- Missing: when exactly can a structure be interacted with - only prep, or resolve? Does "stays 2 waves" count waves launched, waves cleared, or prep cycles? If attuning rune is unavailable during next wave, is it locked in inventory, visible, stealable by save/load? Can caravan leave while its decision modal is open?

### 3.7 Castle shop, currency, and direct-grade edge cases
- D21 defines direct-grade buy for runes with mana-like G1 price/counter/fees; current economy also has stones, bodies, summon rune base 60 (`DECISIONS.md`).
- Missing: can G1/G2/G3 bodies be bought directly? What currency? Does buying direct grade affect "rune already bought" unlock logic, shop stock, or craft achievements? If a grade is unlocked by meta but family not unlocked, can it be bought? What happens at price cap/max multiplier? Can the player buy while inventory is full?

### 3.8 Multi-front targeting/read-only combat removes meaningful response
- D3 locks targeting policy and all combat interventions. D15 allows parallel fronts; D16 hides schedule.
- Missing: if a tower's chosen policy is bad for a spawned profile, the player has no legal correction. If all fronts spawn at once, how are priority calls, camera, and notifications presented without becoming unreadable? OPEN_DECISIONS 2 defers policy, but no fallback rule is defined for "wrong policy makes fight unwinnable".

## 4. Decisions that will feel bad to a player

### 4.1 Read-only combat removes the player's agency at the exact moment the game becomes interesting
- `GAMEPLAY_V2_DESIGN.md` D3/D4: combat refuses build/sell/move/combine/craft/graft/socket/unsocket/policy/merchant/structure/scout; pausing only allows looking.
- Why bad: multi-front attacks are the new core fantasy, but the player can only watch. Hidden schedule already creates commitment risk; removing all combat response turns surprise into helplessness, especially for new players and mobile/interruptible sessions.

### 4.2 No passive mana + expensive correction makes early mistakes snowball
- D6 removes idle income. D22 makes selling 50% refund, prep only. D16 hides schedule.
- Why bad: a wrong early commitment cannot be recovered by waiting, scouting freely, or adapting in combat. Players who misread fronts will bleed economy and castle HP in a way that feels punitive, not strategic.

### 4.3 Hidden information is undermined by permanent intel structures
- D16 promises hidden schedule and "silence of a road is not information". Watchtower gives permanent next-attack banner; Tribe scout reveals next-wave road status.
- Why bad: players without intel feel randomly punished; players with intel trivialize the system. The mechanic becomes "did you find the right structure?" rather than "can you defend uncertain fronts?"

### 4.4 Direct-grade shop solves click fatigue but flattens crafting identity
- D21 sells unlocked grades directly at exact assembly cost, no grafts. `STRUCTURE_CATALOG_V2.md` Runestone/merchants become graft sources.
- Why bad: the most readable progression path becomes buying plain grades, while grafted power moves to special structures. This risks splitting the game into "shop for stats, hunt structures for real runes", reducing the central craft table fantasy.

### 4.5 Rare/epic access from run 1 can break onboarding and run-to-run coherence
- `ARTIFACT_CATALOG_V2.md` "1. Rarity and availability policy": "Rare **from the first run**... Epic from the first run at a low weight..."
- Why bad: new players will encounter rule-changing relics before understanding base systems, making defeats feel arbitrary. It also increases balance variance: a run can be defined by an early epic rather than by player adaptation.

## 5. The 5 most important changes, ranked

1. **Fix the authority/save contract before any implementation.**
   - Change: update `DECISIONS.md` to explicitly supersede or adopt V2 D1-D23; publish one save schema. Replace "store nothing but {seed, completed_wave, retries}" with a complete seed-derived + state-stored model (schedule progress, camp states, discoveries, ruins, structure/merchant state, in-progress attunements, rewards, retries). Keep "between waves only" unless mid-structure save is fully specified.
   - Why first: current docs are not implementable without contradictory assumptions.

2. **Make combat readable and responsive, not read-only.**
   - Change: keep the no-micro principle, but allow a narrow live response set: targeting policy changes, one emergency sell/relocate penalty, or a limited "command point" action. Keep pause unlimited but inert for the allowed live actions except policy inspection/queueing rules that are explicit.
   - Why: V2's main risk is player helplessness during parallel hidden-front attacks.

3. **Replace permanent schedule intel with limited, costly, ambiguous intel.**
   - Change: Watchtower should give local sensing (earlier spawn warning, fog/range, or one-wave banner), not permanent next-attack banners. Tribe scout should give delayed/partial information with a cost and cooldown. No structure should reveal "this road never attacks."
   - Why: preserves D16 tension and prevents intel-structure degenerate play.

4. **Unify economy: one currency exchange rule, one castle-shop rule, one counter rule.**
   - Change: pick either mana-only or mana+stones with explicit conversion; remove/merge N10 vs Money changer; define D21 for runes, bodies, summons, caps, inventory-full, and purchase-counter timing. Make direct-grade buying a convenience layer, not a counter-manipulation minigame.
   - Why: D6 removed idle mana; any exchange ambiguity becomes the dominant exploit.

5. **Define the failure/reward edges for camps, champions, and fronts.**
   - Change: specify champion leak retry as either "same-wave unresolved attack" or "extra attack appended with explicit budget/slot/reward rules"; cap appended attacks so final waves cannot deadlock; define k-front cap when 4 roads are hostile; define same-road merge for threat, spawn, crowd, and per-camp booking; define undiscovered-destroyed reward presentation so it does not leak location.
   - Why: these are the cases implementers will hit first, and they determine fairness in the new multi-front system.
