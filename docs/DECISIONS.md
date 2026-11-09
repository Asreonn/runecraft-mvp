# RuneCraft — current decisions (authoritative)

Last update: 2026-11-04 (AP battle-feel candidate; headless measurements in army_balance, GPU acceptance pending; earlier playtest QoL and Mechanics v3).

**Precedence.** This file wins over every other document: `RUNE_MECHANICS.md`, the reports, the GDD and briefs in
`source_package/`, and older TODO wording. Older documents are kept for history. Where they disagree, the
older text is marked as superseded rather than deleted.

Status labels used here and in `TODO.md`:

| Label | Meaning |
|---|---|
| **decided** | the user decided it |
| **implemented** | in the Godot game, verified by tests or captures |
| **reference-only** | verified only in the Python reference simulation |
| **provisional** | implemented, but the numbers are not balance-proven |
| **evaluating** | an option, not a decision |
| **future** | planned, not built |

## Decisions

| # | Decision | Status |
|---|---|---|
| 1 | RuneCraft is a **3D voxel** tower-defense game, viewed from a high orthographic angle, minimalist. | decided |
| 2 | **Camera:** fixed **45° pitch** and a **diagonal view** — the camera always looks across a map corner (yaw 45° + k·90°), never along a map axis. **Q / E turn smoothly** (0.5 s, eased) to the next corner. The angle is no longer a setting (the user, 2026-11-01: "zoom-based is not a preference, it will be fixed"). Zoom (wheel) stays; the view never shows anything outside the tiled area. Earlier 45° / 30° / zoom-based options are removed. | decided; implemented |
| 3 | The **Mana rune stays** (an earlier suggestion to drop it is void). It is the economy rune: grafting or socketing it lets the player build a mana-heavy strategy. | decided; implemented; economy v2 numbers are provisional (decision 18) |
| 4 | **Shop prices grow multiplicatively** with purchases, for runes and towers. Economy v2 growth and caps are approved; income tuning is provisional (decision 18). | decided; implemented |
| 5 | The **grafting paradigm stays**: unlimited nested grafts, the automatic compiler, and no mandatory pre-craft preview. The output rune's description is shown after crafting. | decided, implemented |
| 6 | **Rune readability** must improve: rune identity, grade, which donor feeds which ability, nested grafts, active / locked / incompatible states — without cluttering the world. | decided; first pass implemented |
| 7 | **Light / Fog of War**, **Golem defence** and **Poison heal suppression** stay in the design. Fog of War and exploration are now built (decisions 13–15); light runes extending sight (`probe.sight_radius`, the reserved "currently visible" state) are prepared, not built. Golem defence now receives enemy contact damage (BD/D6 below); heal suppression gains meaning through healer enemies. Nothing here is removed. | fog: implemented (v1); light sight: future; golem defence: BD/D6 implemented, headless acceptance below; heal suppression: support enemies |
| 8 | **Roguelike scope** is the long-term goal, not built now: tower chassis / variety, global artifacts, local tower modifiers, post-wave rewards, map exploration + fog, chests / merchants / finds, multiple biomes, three castles / stages, god powers, run-based progression, the Demon God story and rebirth cycle. Nothing here is cancelled. | future |
| 9 | **Open questions settled by the user's "everything in F per Claude's recommendation" (2026-10-31):** the shop and Mana numbers below are the approved baseline (tune later with playtest data); the **high-ground +1 range bonus stays**; **saving stays between waves only**; **status stacking** follows rule 10. | decided |
| 10 | **Status stacking and credit:** damage-over-time statuses (**burn, poison, bleed**) are **one instance per tower** — two towers with the same recipe each burn the enemy with their own clock and credit. Utility statuses (**slow, wet, armor shred, blind, lit**) stay one instance per recipe node and the strongest wins, so they never multiply. Economy v2 keeps **mana mark** ownership per tower + recipe node to arbitrate competing converters, while each HP removal still converts once (decision 18). Death effects (**poison contagion, frozen-death shards, crystal grafts**) are credited to the tower that owns the effect, never to the killer. | decided; implemented in Godot and the Python reference, tested |
| 11 | **Rune readability (UI v6):** the rune is shown as a **radial stone tree** — the main rune in the middle, its abilities on an engraved glyph ring, donor runes branching outward through carved grooves, nested donors further out. The Craft tab shows abilities + direct donors; the floating Inspector shows the whole recipe. No metadata subtitles ("14 runes · depth 3"). **Grade reads like loot rarity**: the slot behind the rune glows grey / green / blue / purple / gold (G1–G5). Rune icons are renders of the in-game 3D voxel runes. | decided by the user's feedback; implemented |
| 12 | **Rune Mechanics v2** (user brief 2026-11-01): unlimited grafts and nested donors stay; numeric power falls with **depth ×0.72** per graft level and with **width**: on one event (or one sub-event slot) grafted contributions of the same effect family are ranked strongest first and scaled **×0.75^rank**, with **no floor**. Host ops are never scaled; utility statuses keep strongest-wins; **activation is separate from power** (hop / pierce / fragment counts, durations, radii never scale). Propagators get one extra generation per authored recipe level (hard cap 8), propagation stops when the event budget is spent, and every target of a propagator receives its payload before nested sub-events run. Details: `RUNE_MECHANICS.md` §5, measurements `reports/mechanics_v2_measure.md`. | decided (brief); implemented in Godot and the Python reference, tested; numbers provisional |
| 13 | **Large world** (user brief 2026-11-01): 64×64 deterministic world (configurable, `data/world_v1.json`), castle near one edge, one long precomputed route (2.6–4.2 × width), 1–2 rivers with bridges, 4–9 plateaus, mountains, forests, explorable side regions and future content points (merchant / chest / event ids). The **classic 22×14 map stays available** (`--world classic`; old v1/v2 saves load on it). | decided (brief); implemented, 300/300 seeds valid |
| 14 | **Enemy entries:** the whole route is precomputed. **BD/D1** places six permanent camps at equal route intervals, first 24 tiles from the castle and last at path[0] (far start). **Exploration never moves an entry.** Enemies under fog are simulated but not drawn. One camp owns five consecutive waves, nearest castle first; **AQ4** ends the map after the final champion (no refill). The earlier fixed 24/34/46/60/76/96 schedule is historical. | implemented; BD/D1 headless acceptance below |
| 15 | **Fog of war v1:** exploration is a data layer (unexplored / explored; "currently visible" reserved) separate from its drawing. Look per the user's feedback: a **flat, opaque, minimal slab** with soft tile-by-tile mist tones; only the **border moves** (edge tiles heave as 2×2 blocks, small cubes bubble up). Unexplored terrain, path, props and content are not drawn at all. Only the **scout wisp** (right-click the ground with nothing selected) and the start area explore; the camera never does. **Towers target only explored cells** (AO7: explicitly confirmed by the user, 2026-11-04). | implemented; decided |
| 16 | **Every graft works** (user, 2026-11-01: "summons can't be grafted … make everything possible, but not too strong"). Nothing is rejected for compatibility any more. **Grafted summons** (Volcano, Golem, Hive, Meteor) arrive as **mini summons** at the event's target: half lifetime, half damage (the donor's own Damage of that ability after depth / carrier falloff), volcano 1 blob, hive 1 beetle, golem without slam; one per graft node at a time (cooldown = life + 2 s, meteor 2 × period). A family the carrier does not natively allow (push on a burn tick, pierce on a tick, chain on stone skin, …) runs **off-carrier**: damage / control numbers ×0.5 and at most once every 2 s per tower and graft node. Measured (Python, no-kill wave): a G5 mini summon on Fire G3 adds +1.5 … +4.6 DPS, 7–21 % of the same rune as a native host. Principle 3 ("the vehicle never travels") now has this one exception. Spec: `graft_everywhere`. | decided by the user; implemented in Godot and the Python reference, compiler parity 714/714, tested |
| 17 | **Faster, more crowded pace** (user, 2026-11-02: "more enemies, faster towers, higher stack requirements, the same balance, more to look at"). In data `scale`: tower attack ×2, power of each attack ×0.40, enemies per wave ×1.5, enemy HP ×0.67. Thresholds ×1.5, except Ice: Ice cold threshold 3 → **4** (the research's 5 broke freeze combos); Electric charge 3 → 5; Poison stacks and Blood intensity ×1.5. Burn, poison and bleed damage per second are compensated. The W01 kind order remains; **AM9 makes every release lane-admitted; AN9 removes the long pack gaps for a continuous army** (see below). Research: `docs/research/scale_v1/REPORT.md`, 1,984 waves. Balance stays close on average (kill rate within 3.8 points), not per setup. Frame rate in the late-game stress test: iGPU 65 → 45 fps (accepted "for now"), NVIDIA 260 → 287 fps. The Python reference does not model `scale`; it is a Godot runtime layer. | decided by the user; implemented; tested |
| 18 | **Economy principle** (user, 2026-11-02): investing in Mana is a strong strategic choice, never a tax required to reach the end. A player without Mana can still build strong setups; a Mana player gives up early combat power for more combinations later. The economy exists to force interesting decisions on the way to the late-game power fantasy, not to block it. Targets: income multiplier versus a no-Mana player of ×1.7 / ×2.1 / ×2.5 for 1 / 2 / 3 Mana investments; a no-Mana player earns roughly 12,000–15,000 mana by wave 25 (first target). Mana marks keep converting other towers' damage, limited by the damage dealt to the marked enemy and by an income budget, with diminishing returns; several Mana grafts never convert the same damage twice. Kills and wave completion pay more, passive income less; early wave calls are never penalised. Measurements use a real purchase flow with a castle that can fall. | decided; in progress (TODO §R) |
| 19 | **Closed and pending mechanics** (user, 2026-11-02): **M02 is cancelled for good** — a frozen death never starts a new root event by itself; chains stay limited by the recipe structure and the event budget (do not ask again). **T02 is closed**: the proposal to lower Poison G5's max stacks (5 → 3) is rejected; the cap keeps its pre-pace base 5, which decision 17's stack scaling (×1.5) makes **8** in data (reconciled in decision 20). **T01 waits**: the old ice numbers are not applied; first measure the real trigger rates and freeze durations of ice combos under the current pace (threshold 4) and M01. **M09 is approved** as infrastructure: field enter/exit events usable by future rune abilities; existing fire/ice/other fields are not rewired to it; no new rune or UI. **Tower class icons**: one Penpot icon per class showing its attack character. **Economy v2 values are kept**: one Mana investment ×1.64 is inside the wanted ×1.5–2 band; three investments need not reach ×2.5; before any new numbers, study net return, lost defence and affordable builds. No new numbers for economy, ice or combat scale without test results. |
| 20 | **Passive decisions and the Poison G5 cap** (user, 2026-11-02, from `docs/research/passive_v2/REPORT.md`). **Echo T3** alternates 5 / 4 attacks (twice in 9); T1 / T2 / T4 / T5 stay 6 / 5 / 4 / 3 (`echo.cycle` in `data/towers_v1.json`). The rhythm is deterministic from the tower's attack count, which saves now store (older saves start at 0, so a load never gives an early Echo). **Echo on damage-over-time** no longer keeps a doubled program for the status' life: burn / poison / bleed store the canonical program, and an Echo application leaves **one** deferred right for the next natural tick (bleed: the next walked tile; fire trail: the next trail's first field delivery). The right lives until that application's own end, is not stacked or extended by another Echo or by refreshes, and ICD / budget rejections use it up; immediate events of the Echo application (threshold, rupture) still repeat at once. **Breaking Point on poison** lowers only the threshold (`stack_threshold`); the stack cap stays the compiled `max_stacks` (cold / charge / bleed unchanged: their cap is their threshold). **Poison G5 max stacks = 8** is kept: decision 17 scaled the base 5 by ×1.5; T02 was the rejected 5 → 3 cut and is not reopened. Threshold and cap are separate numbers: never change both by accident. Tests: `tests/test_passive_v2.gd` (Echo rhythm and save, Echo-DoT acceptance N / E 3 / 4 / 5 → 4 / 5, ten seconds 11 grafts, Breaking Point G1 … G5). | decided by the user; implemented in Godot (the Python reference has no tower passives); tested |
| 21 | **Crafting v3: graft ONE chosen donor ability** (user, 2026-11-02; design `docs/CRAFTING_V3.md`, implementation notes in the section "Crafting v3 — tek seçilmiş donör yeteneği" below). A new graft node carries `pick` (recipe `donor<grade>:<ability>`); only that ability's export and its own branch travel. **Legacy rule:** pickless nodes (v1–v4 saves) keep their all-ability export where they already are, but never enter a new graft that way: every new graft carries a pick (callers without a picker, i.e. bots / dev sessions / tests, get the donor's highest open ability), and inside the picked branch every pickless node returns to the inventory with its subtree, like an unpicked branch. Returns are checked against inventory capacity and the whole graft is refused atomically when they do not fit. Fees, 0.72 and every number are unchanged; measured difference against the legacy graft in `docs/research/crafting_v3/REPORT.md` (same fee, less power per graft). Save v5. | decided by the user; implemented in Godot and Python (parity 2185 legacy + 171 picked + 29 field); tested |

### Decision 19 — M09 implementation note (2026-11-02)

**Implemented as infrastructure, with Godot/Python tests.** Every active ground-field instance
tracks live membership; future authored slots can declare `field_enter` / `field_exit` carriers.
No shipped rune ability subscribes to them. Exit reasons are `walked_out`, `pushed_out`, `died`,
`field_expired`, `despawned`, `leaked`, `field_replaced`; reason filters and explicit terminal
opt-in belong to each slot. A corpse cannot receive direct damage/status payloads. Re-entry
admission uses `budgets.field_reentry_icd_s` (1 s, infrastructure default); an ICD-denied visit
suppresses both enter and exit payloads while membership observations continue. Callbacks share
the originating event/batch application budget and advance generation; terminal membership and
ICD records are cleaned. Full game reset discards pending observations.

Godot retains cell targeting (expanded fields retain their radius check); Python retains
continuous radius targeting and omits runtime scale. Current catalog fields remain fire trails
and lava pools; generic field kinds in tests do not add new shipped abilities. Headless test and
sandbox equality evidence is in the M09 task REPORT; GPU acceptance stays on the host. No combat,
economy or existing ability numbers changed.

## Mechanics v3 — event timing and mini payload delivery (2026-11-02)

**Decided by the user; implemented in Godot and Python, headless acceptance.**

- M01 uses `event_phases` in the shared spec. The compiler schedules selected enablers rather than moving every status before damage: cold before damage, wet before same-event electric damage/cold, tick cold before tick damage, and push-slot bleed before forced movement. Other statuses retain stable family order. This refines decision 12: a propagated target receives its compiled pre-phase together with the carried payload, for one target application; remaining nested sub-events stay breadth-first. Lethal hits and ticks contribute thresholds. Freeze reactions settle once after the enclosing payload, using its actual removed HP for a siphon reaction; ownership, budgets and generation caps remain.
- Graft slots show one localized trigger sentence, selected by ability metadata or carrier, in crafting, inspector and tooltips. Grafted operations have a pooled, rate-limited donor-color pulse using the existing Penpot ring. GPU appearance/performance acceptance remains with Claude on the host.
- M03: if a birth slot has no target at birth, one pending record belongs to the new unit and is consumed on its first valid contact. Expiry/removal drops the record.
- M08 extends decision 16: mini attacks carry the donor node's allowed compiled attack effects and sub-slots at the existing mini power. Summon families are recursively excluded from this attack payload; node ICD, owner and propagation caps remain. `mini_payload.status.*` identifies statuses actually delivered by mini attacks.

No balance values changed. T01 waits for measurements and M02 is cancelled (decision 19). Existing deliberate differences remain: Godot uses cell targeting and runtime `scale` (decision 17); Python uses continuous targeting and unscaled reference numbers. UI/VFX exist only in Godot.

## Implemented economy v2 (2026-11-02)

The economy principle and shop growth/caps are **decided**. Income tuning is **provisional**;
headless purchase measurements live in `tools/econ_bot.md` and the task's `REPORT.md`.
Earlier measurement tables below describe the previous economy and are historical.

### Shop and non-Mana income

- Rune price = base (40, summon 60) × min(1.08^k, 2), with recent per-rune buys k;
  clearing a wave retains floor(k × 0.5). Tower stone price = round(8 × min(1.2^owned, 5)) (2026-11-05, user: stones piled up unused;
  was round(4 × min(1.15^owned, 3))). Merchant packs/bodies scale from it; joining a traveling
  merchant costs 24 stones (was 12).
- Selling refunds 50% of min(actual price paid, rebuilding after the sale), rounded down.
- Starting resources: 80 mana / **18 stones** (two towers: 8 + 10; was 6) / 20 castle HP.
- Passive income is 1.5 mana/s; a kill pays 8 mana. Clearing wave n pays 40 + 5n mana once.
- Preparation regen is limited to the existing countdown (initial 20s, then 15s), which auto-starts
  the next wave. An early call pays **all remaining countdown × regen**, including fractions;
  at the same preparation boundary it never pays less than waiting. Pause/loss do not earn mana.
- Normal G1 stays 40, passive pack stays 40, graft fee stays 20 × 1.3^(N−2): the first graft
  remains 20, the second 26. Pack 80 and alternative graft/G1 prices are experiments, not decisions.

### Mana conversion

- Siphon percentages G1–G5: 25 / 30 / 35 / 40 / 50%; mark G3–G5: 15 / 20 / 25%.
  Mark duration and all Mana combat numbers remain unchanged. A mark converts only HP removed
  **from its own victim**, from any tower; the old radius no longer collects neighbouring damage.
- Each real HP removal chooses **one strongest eligible converter** across that payload's siphons
  and the victim's marks. Overkill earns nothing; lethal hits and lethal ticks still pay.
  Equal strength selects the least-used normalized producing-node budget, then lexical source key.
  A source is a tower + recipe node; duplicate ops are deduplicated before selection.
- Marks preserve separate tower + node ownership so equal recipes cannot overwrite another tower's
  claim. Other utility-status policies are unchanged. Mark credit competition never sums percentages.
- Per-node caps G1–G5 are 2 / 3 / 4 / 5.5 / 7 mana/s. For raw input a with previous raw use u
  and cap c in the current integer simulation second, payout = c × (exp(−u/c) − exp(−(u+a)/c)).
  This integral is bounded by c and cannot be bypassed by splitting damage into smaller hits.
- All equipped Mana nodes additionally share a hard budget
  strongest_cap × (sum_equipped_caps / strongest_cap)^0.7 per simulation second.
  Equal G5 investments therefore have ceiling 7 × n^0.7, not 7n. Unused income does not carry over.
  Siphon and mark share their producing node's budget; grades and nested donors use the same rules.
- Merge of mechanics v3 (M01 reactions) with economy v2: a reaction of a hit or tick (e.g. a freeze slot after a
  lethal hit, C31) may convert only the enclosing event's HP that **no converter already took**; the first reaction
  siphon converts it once with its own strongest siphon and node budget. Reactions still run on a lethal hit.
- G5 crystal gives **+1 stone**; multiple crystal marks still crystallize once per death.
- Godot and Python use the same specification and arbitration/budget rules. The intentional existing
  differences remain: Python continuous targeting and no runtime `scale`; Godot cell targeting and
  global pace. The purchase bot uses the actual Godot game, unchanged pace and wave packs.
- HUD income shows passive regen plus actual recent rune payouts; source/tower attribution uses
  only the amount paid after both budgets.

### Historical pre-v2 measurements

**Measured in the Godot game:** 8 waves, seed 3, 3 fixed towers plus one variant tower placed first on the path;
`reports/mana_economy.md` has the details and the placement comparison.

| Variant tower | Rune mana | Total mana gained | vs none |
|---|---|---|---|
| none | 0 | 1904 | — |
| Mana G1 | 244 | 2101 | +10 % |
| Mana G3 | 689 | 2467 | +30 % |
| Mana G5 | 1256 | 2873 | +51 % |
| Fire G3 with Mana G5 on `fire_hit` | 1053 | 2561 | +35 % |

Interpretation:
- The economic contribution grows clearly with grade.
- Placement matters: a Mana tower behind strong towers earns far less.
- There is no runaway loop.
- These are measurements, not final balance.

### Save / load (format v2; v1 files still load)

- **Contents:** everything owned is saved — inventory, towers with full graft trees, craft table, mana, stones,
  castle HP, shop price state and the early-call countdown.
- **When:** saving is allowed **only between waves**. A load always resumes at "next wave", so no wave can be
  skipped and no resources duplicated.
- **Bad files:** corrupt, unknown-version or incomplete files are rejected without changing the running game.
- **Old maps:** if a saved tower cell is no longer buildable (an older map generator), the tower moves to the
  nearest buildable cell. Its rune is never lost.

### Grid

- Towers target enemies whose cell is within range (cell-centre distance), and ground fields cover one cell.
- This differs on purpose from the Python reference's continuous radius. The differences are measured in the
  parity report.
- The **high-ground bonus** (+1 range on plateaus) **stays** (decision 9).

## Measurements after the UI revision (Codex c1, commit 5065a12, before rule 10)

108 complete eight-wave runs on seeds 3 / 17 / 42 (`docs/ECONOMY_STACKING.md`):
- Mana G1 / G3 / G5 at the **front** of the path: +19.8 % / +55.4 % / +97.7 % total mana; in the **middle** +10.5 / +31.8 / +51.0 %; at the **back** +4.0 / +10.9 / +15.1 %. Placement matters ~5×.
- 1 → 6 towers carrying the same Mana recipe grow **sublinearly** (Mana G3: 2.93× for 6×). No reinvestment loop was found in eight waves.
- Shop: no profit loop in buy / combine / build / sell cycles (448 refund fixtures; selling always loses stones).

## Known open design questions

- ~~**Recipe width × Mana siphon:** 1 → 64 Mana donors on one Fire hit gave 7 → 940 mana per hit.~~ **Resolved by decision 12** (width ×0.75^rank applies to Mana siphon): 64 donors now give **8.5×** one donor's siphon per hit in the reference (v1: 261×), `reports/mechanics_v2_measure.md`. The per-tower total Mana cap is no longer needed.
- **Towers and fog:** towers ignore enemies on unexplored cells (decision 15). Alternative: let towers see a radius around themselves (a future "currently visible" layer, light runes).
- **World size and entry stages:** 64×64 and the stage table are first values; tune with playtests.
- Long-horizon economy (more than eight waves, reinvestment, net return of buying high-grade grafts) is not measured yet.


### Passive v1 implementation audit — 2026-11-02

**Implemented bug fix; no new balance decision.** Echo expands graft repetitions before
per-node cooldown admission, so mini summons and off-carrier ops still obey decision 16's
ICD. The regression reproduced two simultaneous mini Golems before the fix and one after.
Pure passive transforms remain outside the shared rune compiler/Python reference, which
has no tower-passive runtime. Deterministic paired sandbox/waves measurements and the
controlled tests distinguish eligibility, execution and actual HP removal. Agony's bleed
clock is distance-based; Fracture's lower poison cap can reduce sustained damage. These
existing strengths and tradeoffs have not been changed.


## Crafting v3 — tek seçilmiş donör yeteneği (2026-11-02)

**Kullanıcı kararı; Godot/Python uygulandı.** `docs/CRAFTING_V3.md` tablosundaki 47 yeteneğin
`graft_export` tanımı ortak mekanik dosyasındadır. Yeni graft düğümü `pick` taşır;
`fire3:fire_trail` yalnız seçilen işlemleri ve seçili yeteneğin graft dalını ihraç eder.
Seçili düğümlerde gerçek yetenek kimliğiyle çakışmayan slot adı bir takma addır:
`fire3:fire_trail{trail:[ice2:chill]}` kanonik metinde `fire_trail:[…]` olur.
`pick` taşımayan düğümler eski derleyici yolundadır. UI yeni graft için seçim ister;
seçilmeyen yeteneklerdeki donör alt ağaçları envantere bütünüyle döner. Yer yoksa
işlem atomik olarak reddedilir. Kayıt sürümü v5; v1–v4 düğümler seçimsiz/legacy kalır.

Seçili `fire_trail` ve `lava_pool`, olay konumunda `CreateGroundField` üretir.
Yerel alan hasarı ve seçili slot alt programı her alan tikinde içerideki hedeflere
çalışır; M09 yaşam döngüsü slotları tikten ayrıdır. Ölümcül donma sonrası da olay
konumu geçerlidir. Yeni alanlar taşıdıkları gücü korur; bir tikteki hedefler ortak
uygulama bütçesi kullanır ve alt olay nesli ilerler. Aynı kaynak/hücre alanı yenilenir;
farklı seçili kaynakların alt programları birbirini silmez. Mevcut alan/kule sınırı,
ICD, derinlik ×0,72, genişlik, ücret ve bütün mevcut sayılar korunur.

Seçili mini çağrıda çoklu lav, slam, brood ve focus yalnız o yetenek verileriyle
açılır; seçili slot çağrıya bağlanır, temel saldırı hasarına kaymaz. Eski mini
parametreleri ve davranışı korunur. Zehir ihracı temel mevcut G1 yığılmasını taşır;
yalnız `toxic_stack` donör grade'inin yığın sınırını açar. Rupture kendi mevcut
yoğunluk eşiğiyle, cold+ kendi donma eşiğiyle ihraç edilir. Bunlar yeni denge
sayıları değildir. Savunma değiştiricisi gelen hasar alan çağrı gerektirir; UI bunu belirtir.

**Ölçüm ve kabul sınırı:** görev `REPORT.md` dosyasında kesin toplamlar ve koşu
kanıtları vardır. Godot'un hücre hedeflemesi, Python'un sürekli yarıçap hedeflemesi
ve runtime `scale` farkı korunur. Python ayrıca eski alan yenileme/örnekleme modelini
korur; yeni seçili kaynaklar tikte ayrı kimlik taşır. GPU görünümü, beş viewport
ve editör soketi host kabul kapısıdır. Fiyat/güç dengesi yeniden ölçümü ayrı iştir;
bu görevde denge ayarı yapılmadı.


## Tüccarlar, paketler ve kule gövdeleri — 2026-11-02 kararı, 2026-11-03 uygulaması

**Kullanıcı kararı:** 6 pasif tema + 7 kule paketi; boyut gösterilen/tutulan
sayısını, kalite tier/gövde nadirlik havuzunu belirler. Rün paketi yoktur.
Tüm paketler, gövde sözleşmeleri ve gezgin ürünleri **mana taşı** ile alınır;
rün teklerinin mana ekonomisi korunur. `data/shop_v1.json` fiyatları
`placeholder: true` taşır; küçük common paket başlangıç kule bedelinden türetilir.
Bu bir denge ölçümü değildir.

**Uygulandı, CPU testleriyle doğrulandı:** normal inşa seçilen sınıfta Common
gövde üretir. Satın alınan gövde ücretsiz yerleştirilir veya eşit/daha yüksek
nadirlikte yükseltme olarak uygulanır; hücre, rün ağacı, saldırı sayacı ve sığan
pasifler korunur. Taşma envantere döner; yer yoksa işlem atomik reddedilir.
Kale tüccarı kalıcıdır, paket stoku seed + tamamlanan dalga ile yenilenir.
Gezginler keşifle belirlenmiş POI stoklarını açar, teklifler bir kez alınır ve
verideki dalga ömrü dolunca ayrılır. Dalga başlangıcı süreyi erken bitirmez.

Kayıt artık **v6**: gövde eşyaları, tüccar stokları, keşif/ayrılma dalgaları ve
ücreti ödenmiş paketin henüz tutulmamış seçenekleri de saklanır. v5 ve daha
eski kayıtlar taze kale stoku ve keşfedilmemiş gezginlerle yüklenir. Paket
satın almadan tutulabilecek eşya sayısı kadar envanter yeri ayrılır.

**Uygulama tercihi / sınır:** rare+ temalı pasif paketinin havuzundaki hiçbir
pasif mevcut kulelerde `Towers.has_effect` sağlayamıyorsa teklif ödeme öncesi
neden gösterilerek kilitlenir (boş rün yuvası / eksik taşıyıcı dahil). Tema dışı
pasif eklenmez. Uyabilen bir kule varsa üretilen seçeneklerden en az biri uygundur.

**Açık kabul:** sağdan kayan panelin kamera hedefini değiştirmemesi, Penpot
paket görselleri ve kart açılışı için GPU testleri eklendi; bu makinede kullanıcı
isteğiyle çalıştırılmadı. Görsel kabul ve fiyat botlarının denge ölçümü Claude’a
kalır. Godot/Python mekanik dosyaları ve önceki denge sayıları değiştirilmedi.

## Ayrı kule/pasif cephaneliği, UI inşa modu yok — 2026-11-03

**Kullanıcı kararı (AD16):** paneldeki inşa düğmesi, inşa modu ve sınıf seçicinin
inşa rolü kaldırılır. Kale tüccarının tekler rafında altı sınıfın Common kule
ürünü bulunur. Alışveriş mevcut `tower_cost()` kadar mana taşı alır ve
`economy.tower_buys` sayacını bir artırır; fiyat eğrisi ve Common roll dağılımı
değişmez. Alınan gövde cephaneliğe girer; yerleştirme ayrıca ücret almaz.

**Uygulama:** `inventory` 24 yuvalı, yalnız rün çantasıdır. `armory` kule gövdesi
ve pasif tutar; `data/shop_v1.json` içindeki `armory.size = 12` **geçici kapasite**
(`placeholder: true`), denge ölçümü değildir. Paket rezervasyonu, sözleşme,
pasif paketi, sökme, satıştan dönen pasifler ve gövde yükseltme taşmaları yalnız
cephaneliği kullanır. Çantalar arası sürükleme reddedilir. Sağ panelde
Towers/Kuleler sekmesi cephaneliği ve tüccarı açma düğmesini içerir.

Gövde seçip hücreye tıklamak veya sürüklemek ücretsiz yerleştirir; kuleye
uygulamak mevcut eşit/yüksek nadirlik kuralını korur. Önizleme gövdenin gerçek
sınıf/roll menzilini kullanır. Bot API'si `try_build(cell)` UI'dan erişilmez;
eski doğrudan satın al/yerleştir, fiyat, sayaç ve `next_tid` roll davranışını
korur. Yeni `buy_base_tower(cls)` için kayıtlı `base_tower_serial` ile
`max(next_tid, base_tower_serial)` kullanılır; alınan gövdenin roll'ları yerleştirme
sırasından bağımsız kalır. Temel gövdedeki `paid` satış iadesinin eski maliyetini
korur. Rune mekaniği ve Python referansı değişmez.

**Kayıt v7:** `armory` ve `base_tower_serial` saklanır. v6 ve önceki geçerli
kayıtlardaki envanter/kurtarma listesinin gövde ve pasifleri cephaneliğe taşınır;
rünlerin yuva indeksleri korunur. Gerekirse 12 üzerinde yuva tutulur, eşya
kaybolmaz. Sahip olunan eşya sayısı rezervasyonla birlikte kapasiteye ulaşınca
yeni ekleme reddedilir. Eski ödenmiş paket rezervasyonu taşsa da korunur ve
seçimleri teslim edilebilir. Taşan yuvalar UI'da kaydırılarak erişilir.

**Kabul sınırı:** CPU/Python sonuçları görev `REPORT.md` dosyasındadır. Beş
viewport için UI/world senaryoları güncellendi; kullanıcı talimatıyla GPU,
rendered ve gamescope çalıştırılmadı. Görsel kabul Claude'a aittir.


## Oyun testi QoL — AF1, AF3–AF10 (2026-11-03, görev kopyası)

**Kullanıcı kararı:** Sağ panel Tab / kenar tutamacıyla kapanır; kamera hedefi ve
merkez yazıları tüm viewport'a göre kalır. Panel tercihi ayarlarda saklanır,
oyun kaydına yazılmaz. F / T ilgili sayfayı açar ve paneli genişletir.

Craft tamamlanınca sonuç ilk boş rün yuvasına doğrudan gider. Yer yoksa ücret ve
bütün girdiler korunarak reddedilir. Açık İptal düğmesi bütün masayı atomik iade
eder; masanın taban rününü çantaya sürüklemek aynı işlemdir. Bekleyen donörü
sürüklemek yalnız onu iade eder; kökteki seçim etiketi kaldırılır, iç seçilmiş
dallar korunur (karar 21). Takılmış donörü sürüklemek mevcut sökme kuralını kullanır.
Eski kaydın çıktı rünü geri alma düğmesiyle erişilebilir. Botların eski çıktı
API'leri son üretilen eşyanın kimliğini izleyen uyumluluk yolu üzerinden çalışır;
eşya zaten çantadadır, kopyalanmaz.

Mana ile rün tekleri Craft sayfasındadır; mana taşı ile kule, gövde, pasif ve
paketler tüccardadır. Tek ürün doğrudan doğru çantaya teslim edilir. Paket,
tutulacak sayıda açılmış kart seçilince otomatik teslim edilir; kalan tek onay
akışı hiçbirini tutmadan vazgeçme sorusudur. Açılmamış/yarım seçim ve kapanış
ödenmiş paket kaydını tüketmez; rezervasyon ve kayıt formatı korunur.

**Uygulama:** Rün çantası sabit; craft ayrıntıları ile alttaki rün rafı ayrı
kaydırılır. Tüccar tekleri ortak OfferCard, paketler PackView kullanır; görünür
tür yazısı, ayrı tür rengi ve mevcut Penpot görselleri korunur. İpuçları ayrı
CanvasLayer 100, kozmetik uçuşlar 90, ana HUD 10 katmanındadır. Tetik rozeti
çizimi kaldırıldı; savaş olay verisi araçlara açık kaldı. Roll değerleri değişmedi:
attack saldırı hızını, power hasarı çarpar; range_add karo menziline eklenir
(sonra mevcut sınıf menzil çarpanı uygulanır). EN/TR aynı bilgiyi ve TR ondalık
virgülünü kullanır.

**Kabul sınırı:** Görev raporunda CPU/Python sonuçları verilir. Beş viewport'ta
GPU UI/world kontrolleri kodlandı; kullanıcı talimatıyla bu görevde çalıştırılmaz.
Görsel kalite/kart kırpılması ve gerçek fare hissi Claude'un host kabul kapısıdır.
Mekanik dosyası, Python referansı, fiyat/roll/kapasite sayıları değiştirilmedi.

### Tooltips v2 / menu modal / tower actions (AG6–AG10, 2026-11-03)

User-decided scope, implemented in the tips work copy; rendered five-viewport acceptance remains a Claude gate.
Ability presentations lead with their own effect, followed by a labelled graft line. Actual graft conversions
use the existing compiler and `op_text`, including mini lifetime / per-tower-per-node ICD and the shared field
cap. No mechanics spec, reference simulation, coefficients or combat code changes.

`data/keywords_v1.json` owns EN/TR glossary names, definitions and aliases; `ui/keyword_text.gd` owns BBCode
links, family tints and number highlighting. `hud.tip` and its nested panels stay on CanvasLayer 100. Holding
Alt freezes the tooltip and enables keyword hover; nested panels use the same data and clamp to the viewport.
Release Alt or leave the tooltip group to close it (250 ms traversal grace across gutters).

Menu is an independent centered, scrolling modal, opened by the top-right icon button or idle Esc. It owns
pause until dismissed, preserving an existing manual pause. `hud.select_tab("menu")` remains a compatibility
forwarder for tools; there is no menu tab. The right panel, crafting and merchant layouts are retained.
Tower world actions are Remove / Sell followed by passive slots below the tower base; identity remains in
the automatic bottom-left card, with no world name plaque or Inspect action. Socket right-click still opens
the full rune inspector. Screen-edge clamping and avoidance of the bottom-left card keep targets reachable.


## UI v8 — onaylı Penpot HUD uygulaması (2026-11-03)

**Karar kaynağı:** `ui_overhaul/STYLE_V8.md` (kullanıcının v8 kararları ve kesin koordinatları).
Önceki UI v6/v7 yerleşim notlarıyla çelişirse v8 geçerlidir: oyun başlangıcında kapalı tek sağ panel,
Craft C (tezgâh + rünler + ortak cephanelik) ve Merchant B, bağımsız sağ üst menü; kamera kaymaz.
Panel 604 px, sağdan 24 px ve y=76; 1920×1080'de x=1292, yükseklik en fazla980 px.
Eski çökertme tutamacı ve bağımsız tüccar kayması kaldırıldı. Kart yüzleri ve seçim vurguları
Penpot kit8 dokularıdır; nadirlik kartta yalnız renktir. Seçili kule bilgi kartında da nadirlik sözcüğü
yoktur, sınıf amblemi nadirlik rengindedir (karar 3; yerleşim tablosundaki çelişkili satır düzeltildi).

**Uygulama:** `ui/style_v8.gd` ortak stil, `card_v8.gd` ortak kule/pasif/paket/rün yüzü;
oyma arena katmanları ayrı hızlarla döner ve sekiz anahtar glif merkeze bakar. Mevcut craft,
seçilmiş yetenek, iç içe aşı, envantere otomatik teslim ve ücretli paket escrow işlemleri kullanılır.
Oyun sayıları, tek mekanik spec ve Python referansı değiştirilmedi.

**Kabul durumu:** CPU sonuçları görev `REPORT.md` dosyasında; GPU matrisi ve beş viewport
ekran görüntüsü Claude'un host kabul kapısıdır. Başsız test gerçek görsel kabul yerine geçmez.
Ritüelin kısa tap/chime/hum/bell sinyalleri `ritual_audio_v8.gd` içinde üretilir; gerçek çıkışta ses dengesi host kabulüdür.


## UI v8 — son kullanıcı düzeltmesi: eski yuvarlak tezgâh (2026-11-03)

**Karar:** Açık Claude oturumunda kullanıcı eski yuvarlak büyü çemberinin geri gelmesini seçti.
Bu seçim, yukarıdaki v8 sekizgen arena ve elmas yuva notlarının yerine geçer.
Ortada ana rün, çevresinde kare yetenek yuvaları; dolu yuvanın dışında donörün aynı
Penpot `craft_circle` tasarımından küçük çemberi ve kendi aşılarında daha küçük çemberler vardır.
Ana etkileşim hedefleri sabittir; yalnız görsel dallar arena içine sığdırılır.
Çok küçük dalların ayrıntıları tam tarif denetçisinde kalır; mekanik derinlik sınırlanmaz.

**Çerçeve düzeltmesi:** `panel8` Penpot ihracatının köşeleri korunur; kenar ve yüzey
parçaları doğal ölçülerinde tekrarlanır. Böylece kaynakta kısa olan taşlar uzun
sağ panelde ve kaynak/kule levhalarında sündürülmez. Yeni UI çizimi üretilmedi.

**Kabul:** Devam görevinin ölçümleri `tests/artifacts/claude-resume-20261103/REPORT.md`
dosyasına kaydedilir; başsız başarı görsel veya fiziksel ses kabulü sayılmaz.


### Penpot aktarımındaki eksikler (kullanıcı düzeltmesi, 2026-11-03)

Canlı S1–S5 ile karşılaştırmada iki ayrı kaynak kutusu, büyük kule kartı ve
ikon/kısayol rozetleri olmayan sekmelerin tasarımdan saptığı doğrulandı.
Yedi mevcut Penpot görsel dolgusu `production/ui_design/hud8_media.json`
manifestiyle `pull_penpot_exports.sh --manifest …` üzerinden alındı; medya kimliği
ve SHA-256 makbuzları manifestin yanında. Kaynaklar artık tek 196×104 levhada;
kule kartı 332×182; dalga levhası 462×84. Sağ panel Craft/kale/gezgin için kendi
tam boy ihracatını kullanır. Metin ve canlı değerler Godot'ta kalır.
Sekmeler ikon + başlık + C/B rozeti taşır. Rarity sözcüğü geri eklenmez,
çember yuvarlak ve yuvalar kare kalır: bunlar daha sonraki kullanıcı kararlarıdır.


## Oyun testi düzeltmesi — Yayılım yayılmaları da artırır (2026-11-03)

**Kullanıcı kararı:** Yayılım pasifinin parça bonusu yalnız meteor/taş parçalarına
değil elektrik sekmelerine, delme hedeflerine ve açılmış buzun donmuş-ölüm
parçalarına da uygulanır. Yarıçap bonusu ve mevcut kademe değerleri aynıdır
(adet bonusu I–V: 0/0/1/1/2). Pasif kilitli bir yeteneği açmaz; örneğin Buz G2
yavaşlatması buz parçaları üretmez. Aşıların içindeki uygun yayılmalar da
etkilenir. Zincir Ustası kendi yayılma gücü bonusunu korur.

Bu, `scripts/towers.gd` kule-pasif katmanıdır. Python rün referansında kule
pasifleri bulunmadığından ortak rün spec'i/derleyici sayıları değişmez; bu
bilinçli fark karar 20 ile aynıdır. Kayıt ve eşya biçimi değişmez.


### AJ — Son görsel kabul düzeltmesi (2026-11-03)

Kullanıcı gerçek oyunda panel altlarının kesildiğini gösterdi. Eski tam boy
Penpot slab PNG'lerinin kendi alt kenarı eksikti: negatif yosun/outline sınırları
SVG grubunun hizalanmasına dahil olup alt çerçeveyi dışa aktarımda kesiyordu.
`penpot_repair9.js` görünmez tam SVG kutusu ve güvenli iç payla mevcut taş
kitini Penpot'ta dışa aktarır. Yeni `panel9_v2` ve 15 düğme durumu gerçek
9-dilimdir; örnekleme kenarları ile içerik payı ayrıdır. Önceki "tam PNG
doğrudan kullanıldı, o hâlde kenar tamdır" kabulü yetersizdi.

Craft siyah isim şeritleri kaldırılır; yazı satırları fontun tam yüksekliğini
alır. Yaprak donör büyük yuvada görünür; yalnız kendi aşısı olan donöre
daha okunur küçük çember açılır. Boş minyatür çemberler kaldırılır.
Rün/pasif ipuçları kısa sonuç açıklaması gösterir; aynı kartın fotoğrafını
tekrar etmek yerine seçili kulenin gerçek değişimi açıklanır. Eski ayrıntılı
tarif/denetçi API'leri korunur. Kullanıcının kaydı yalnız proje içi kopyayla
incelenir ve orijinal dosya hash'i korunur.


### AJ8–AJ9 — Özgün Penpot düğmesi ve craft ritüeli (2026-11-03)

Kullanıcı sarı Penpot düğmesinin birebir kullanılmasını istedi. Craft için
`v8art btn gold normal 384x50`, İptal için `v8art btn stone normal 156x50`
medyası doğrudan alındı; doğal boyutta tam yüz olarak çizilir, generik doku
tile edilmez. Dalga/menü/hız düğmelerinin tasarımdaki doğal boyut medyaları
da aynıdır. Yeniden boyutlanan menü satırları ve paneller 9-dilimi kullanır.
`original_button_media.receipt.json` gerçek Penpot medya kimliği ve hash'ini taşır.

Kullanıcı mevcut craft animasyonunu kısa/basit buldu: görsel dizi **1,95 sn**
enerji toplama → kavisli donör çekimi → sonuç rünü gösterimi → envantere uçuş
olarak uzatıldı (`ui/craft_ritual.gd`). İşlem görselden önce tek seferde atomik
tamamlanır; animasyon eşyayı veya ücreti tutmaz, tekrar uygulayamaz. Aynı
Penpot çember/rün/halka/zerre görselleri kullanılır; görsel düğüm süre sonunda
kapanır. Klip otomatik gerçek render çekimidir; insan eliyle fare hissi kabulü
yerine geçmez.

### AK — Craft ritüeli masanın içinde, UI ışığı additive (2026-11-03)

AJ9'un 1,95 sn'lik ayrı kaplaması (ikinci disk kopyası, düz turuncu halka, ilk
karede kaybolan soketler, zaten dolu yuvaya iniş) geçersizdir. Kullanıcı
"eskisi gibi ama daha cilalı" istedi: ritüel **gerçek masada** oynar (disk
`charge` ile hızlanır, glifleri aile renginde yanar), **2,46 sn**: toplama →
donör çekimi (ışık izi) → kısa tutulan an → patlama → sonuç **derece ışığında**
(ışınlar yalnız G3+, G5 ışık sütunu) → envantere uçuş; hedef yuva varışa kadar
boş görünür (`slot.conceal`). İşlem hâlâ görselden önce atomiktir. UI ışık
efektleri (`ui/ui_fx.gd`, ritüel, HUD kıvılcımları, paket açılışı) additive
karışımla ve yalnız Penpot VFX dokularıyla çizilir; kalıcı parlama yoktur
(istisna: ritüel açıkken dönen legendary ışınları). Paket açılışında her
nadirlik kendi renginde iner.

### AL — Paket yüzü v12, tüccar seçici, tekrar eden taş yüzeyler (2026-11-03)

- **Paket kartı** `pack12_<nadirlik>` (Penpot `penpot_pack12.js`, 129×196): mühürlü rün sandığı;
  sayılar tek satır "K / N seç" olarak oyulmuş yuvada, yan yazılar yok. `pack8_*` geçersiz.
- **Tüccar seçici:** bir anda tek tüccar; başlıkta ‹ › ve sayfa işaretleri yalnız birden çok
  tüccar varken. Sıra: kale, sonra keşif sırası. Üst Tüccar sekmesi / B her zaman kaleyi açar.
  Rünler tüccar listesinin en üstündedir.
- **Sekmeler** panel genişliğini eşit paylaşır (menü düğmesine kadar).
- **9-dilim:** taş kenarlar tam sayıda tekrar (yarım taş yok; çok kısa kenar ezilmez, kırpılır);
  yüzey ortası ve dudaklar doğal boyutta tekrar eder, hiçbir benekli yüzey sündürülmez. Yeni
  yüzeyler tekrar edilebilir orta bölgeyle Penpot'ta üretilir (ör. `tab12_on/off`).
- **Derece ışığı** (karar 11) tüm rün/kule/pasif yuvalarında zorunludur.


### AM9–AM10 — Düşman şeritleri ve kamplar (2026-11-04, c1 çalışma kopyası)

**Tarihsel hareket sözleşmesi:** BD/D1 aşağıda sert kuyruk, sabit şerit ve
engellenen itişi geçersiz kılar; model/köşe geometrisi korunur.

**Kullanıcı kararı:** modeller ayrık ve daha küçük olsun; yol üzerinde birkaç şerit,
alan rünlerinin anlamını koruyan yoğunluk; doğuş noktaları sıralı çalışan kamplar,
sağ altta kamp incelemesi. GPU kabulü Claude'da bekliyor.

**Uygulanan geçici seçim:** tek karo (2 dünya birimi) yolda **3 şerit**;
yanal konum −0,16 / 0 / +0,16 karo, kaynak model ölçeğine **×0,28**.
Minimum merkez aralığı 0,16 karo; büyük gövdelerde iki çevrel çemberin toplamı
+0,02 karo. Köşelerde 0,4 karoluk kuadratik dönüş ve türevin normali kullanılır.
`s` ve `path_point(s)` merkez yol ilerlemesi olarak kalır. Vuruş, zincir ve
alan sorguları gerçek yanal konumu görür; meteor/hücre alanları mevcut hücre
hedeflemesini korur. İtme de süpürülmüş boşluk kontrolünden geçer; kanın
hareket hasarı yalnız gerçekleşen `s` mesafesini sayar.

W01 zamanlaması **şerit farkındalıklı** tutulur: boş şerit yoksa birlik
kampın içinde kalır, çıkış kuyruğu ve kamp sayacı birlikte azalır. Öndeki
birlikten daha hızlı bir birlik başka şeritte ilerleyebilir; aynı şeritte
sıraya girer. Otomatik şerit değiştirme yoktur. Dalga tür/adet, temel HP,
hız ve taş sayıları, rün yarıçapları ve ortak mekanik spec'i değişmez.
Bu trafik/yerleşim katmanı, karar 17'deki runtime ölçek gibi Python rün
referansında yoktur; derleyici paritesi değişmez.

Büyük dünyada mevcut 1/4/7/10/14/18 aşama girişleri sabit kamplardır.
**AN9 bu paragraftaki dilim paylaşımını ve her dalgada rezerv sıfırlamayı geçersiz kılar.**
Önceki AM10 uygulamasında dalga n'de açılmış kamplar, dalganın aynı sıralı listesini eşit sayıya yakın
ardışık dilimler olarak paylaşır. Kale tarafındaki kamp önce gönderir;
iç rezervi bitince arkadaki başlar (yürüyenlerin ölmesi beklenmez).
Keşif bu sırayı veya girişleri değiştirmez; sis altındaki kamplar çizilmez
ve seçilmez. Klasik haritada tek kamp, gerçek `map.spawn` hücresinde bütün
dalgayı gönderir. Dalga bittiğinde rezervler sonraki dalga için hazırlanır.
Kart mevcut Penpot taş panelini kullanır, sağ alta sabittir; EN/TR eşittir.

Kayıt hâlâ **yalnız dalgalar arasında**, v7'ye eklenen isteğe bağlı `camps`
alanıyla tamamlanan/sonraki dalgayı saklar. Rezerv, sıra ve bekleme durumları
aynı seed + dalgadan yeniden kurulur. Eski kayıtta alan yoksa aynı hazırlık
uygulanır; eşya/para taşınması yoktur. Çatışma ortası `serialize()` mevcut
kesilmiş dalgayı tekrar oynatma sözleşmesini korur; yarım rezerv kaydetmez.

**Ölçüm ile karar ayrı:** `tools/enemy_lane_probe.gd` aynı seed ve 1/5/11/20
dalgalarını öldürmesiz, tüm hedef merkezlerine 0,25 sn arayla sanal AoE
uygulayarak önce/sonra kıyaslar; mevcut 11 alan yarıçapı, vuruş sayısına
göre ağırlıklı ortalamada ±%15 kabulüne tabidir. Dalga bazında sapma olabilir;
tam rapor `docs/reports/enemy_lanes.md`. Bu, her kule kombinasyonunun dengesi
veya GPU görsel kabulü değildir. Çubuklar kompaktlaştırılır; dört kamera
köşesi ve 8/24/40 yakınlaştırmada ekran dikdörtgenleri çakışınca yukarı alınır.

## AM8 — Kaleye katılan tüccarlar ve ayrı havuzlar (2026-11-04, c2 görev kopyası)

**Kullanıcı kararı:** Keşfedilen tüccarlar kaleye katılabilir, mevcut ‹ › / sayfa
seçicisiyle açılır ve kendi ürün/nadirlik havuzlarını taşır. Kale genel mağaza
olarak kalır. Alt yardımcı açıklamalar yoktur; nadirlik kartta yalnız renktir.
Artefakt satıcısı geleceğe ayrılmıştır, sahte artefakt üretilmez.

**Uygulandı, öneri olan kurallar:** İlk ziyarette “Kaleye kat” ücretsiz sözleşmedir
(`data/merchants_v1.json`, `provisional: true`). Katılmayan gezgin mevcut üç dalgalık
ziyaretini sürdürür. Katılan tüccarın teklifleri ve alınmış yuvaları aynen kalır;
yol tezgâhı kapanır, kale seçicisinden kalıcı erişilir. Kule/rün ustası iki,
tılsımcı üç, paketçi bir tamamlanan dalgada yalnız **satılmamış** teklifleri
aynı ürün türü, derece, paket boyutu ve taş fiyatıyla yeniler. Rün fiyatları
mevcut rün kimliği ve alım sayacından canlı hesaplanır; alınan rünün ödenmiş
fiyatı ayrıca korunur. Satılan yuva tekrar
ürün vermez. Bu, yeni sınırsız arz eklemeden kalıcı uzmanlaşma önerisidir;
normal, tükenen stokları tekrar doldurma için kullanıcı denge kararı gerekir.

Veri ürün ağırlıklarını stok boyuna paylaştırır; her uzman tanımlayıcı ürününü
mutlaka alır. Paketlerin alt havuzu da uzmana göre kule / pasif / genel olabilir.
Fiyat çarpanları veridedir. Yeni ziyaretlerin toplam **taş fiyat kotası**, aynı
seed/POI'nin eski ziyaret kotasına tam eşitlenir; farkı yalnız paket fiyatları
paylaşır. Bu fiyat kotası eşitliğidir, aynı savaş gücü veya eşya sayısı iddiası
**değildir**. Yeni rün tekleri mana kullanır: mevcut G1 alım artışı + bütün
birleştirme ücretleriyle fiyatlanır ve alım sayacına gereken G1 adedi eklenir.
Kalenin sınırsız G1/kule rafı, dalgalık paketleri, gelir ve mekanik sayıları değişmez.
Öncesi/sonrası ölçüm ve kabul sınırları `research/merchant_pools/REPORT.md` içindedir.

**Kayıt:** Üst biçim v7 kalır; tüccara eklenen `archetype`, `joined`,
`joined_wave`, `restock_wave`, `stock_cycle` alanları doğrulanır. Eski v6/v7
ziyaretlerine arketip ve katılmamış durumu eklenir; teklifler, fiyatlar, sold
bayrakları ve ödenmiş paket seçenekleri yeniden üretilmez. Eski ürün türleri
kazanılmış teklif olarak korunur; arketip dışındaki eski bir tek ürün de
satılmamış yenilemede aynı tür/derece kalır. v5 ve öncesinin mevcut geçişi korunur.
Başsız kabul görsel kabul değildir; beş viewport GPU incelemesi Claude'a kalır.


## AN8 / AN11 — Tekil ürün garantisi ve tüccar kategorileri (2026-11-04, c2 görev kopyası)

**Kullanıcı kararı:** Her gerçek tüccar kule ve/veya rün tekleri satar. Paketler
kule paketleri ile rün/pasif paketleri olarak ayrılır; boş başlık ve onun boşluğu
çizilmez. %85 ölçeğin ek mantıksal yüksekliği tüccar/rün aralıklarında kullanılır.
Geleceğe ayrılmış devre dışı artefakt arketipi hâlâ ürün üretmez.

**Uygulanan yerleşim önerisi:** Okuma sırası Rünler → Kuleler → Kule paketleri →
Rün paketleri. Son iki bölüm aynı satırda soldan sağa durur; %100 ölçekte kale
kataloğunu küçültmeden sığdırmak için dört paket sütununu paylaşır. Pasif tekleri
Rünler başlığının altında ayrı kart ızgarasındadır; alt açıklama eklenmez.
`tower_any` herhangi bir kule sınıfıdır; `passive_wild` herhangi bir pasiftir.
Bu paketlerden aktif rün çıkmaz; havuz içerikleri değiştirilmez.

**Veri:** Kalenin mevcut sınırsız 13 G1 rün / 6 kule kataloğu korunur. Diğer
etkin arketiplerde `single_guarantee` alt sınırı stok ağırlıklarından bağımsızdır.
Tılsımcı 3 paket + 2 pasif + 1 rün; paketçi 4 paket + 1 kule + 1 rün sunar.
Kule/rün ustası aynı karışımı korur. Ziyaret taş kotası aynı seed/POI'nin eski
kotasıyla yine tam eşitlenir. Bu, eşit eşya adedi veya güç ölçümü değildir;
azalan paket seçeneği ve artan mana teklifi arz değişikliğidir.

**Kayıt geçişi:** Şema v7 kalır; mevcut teklif türleri kullanılır. Eski tılsımcı
ve paketçi stoğunda hiç kule/rün teklifi yoksa `legacy_single: rune` kuralı tek
bir mana fiyatlı rün ekler. Eski teklifler, satılan yuvalar, taş fiyatları,
cüzdan, seri ve ödenmiş paket emaneti korunur. Tekil teklif zaten varsa
(satılmış olsa da) ek yapılmaz; tekrar yüklemek yeni ürün üretmez. Eski stok
6 yerine 7 ürün olabilir; yeni ziyaretlerin boyu 6 kalır.

**Kabul sınırı:** Gerçek Control geometrisi başsız sınanır; görsel/GPU kabulü
bu görevde çalıştırılmaz ve Claude'un birleştirme sonrası kontrolünü bekler.
Ölçümler ve tam sonuçlar görevdeki `REPORT.md` içindedir.

### AN9–AN10 — Beş dalgalık kamp zinciri ve düşman ölçeğinde temas VFX (2026-11-04)

**Kullanıcı kararı:** Bir anda yalnız kaleye rota boyunca en yakın, rezervi tükenmemiş
kamp gönderir. Bir dalga tek kamptan, sürekli bir ordu akışıyla çıkar. Kamp yaklaşık
4–5 dalga sonra yıkılır; arkadaki kamp sonraki dalgayla başlar. VFX, AM9 ×0,28
modelleriyle tek hedefi açıkça göstermelidir. Sis/keşif kuralları korunur.

**Uygulanan seçim:** Her kamp **5 tam dalga** tutar: 1–5 / 6–10 / 11–15 / …;
mekânsal yakınlık yerine kaleye kalan rota mesafesi (`s` büyükten küçüğe) kullanılır.
Eski aşama uzaklıkları sadece kalıcı kamp konumlarıdır; eski açılma dalgaları artık
kamp seçmez. Tür sırası, adet, HP, hız, zırh, ödüller ve rün sorguları değişmez.
Son dalganın son birliği gönderilince kamp yıkılır (askerlerin ölmesi beklenmez).
Var olan sandık/işaret propsları 0,6 sn'de çöker ve gizlenir; yalnız keşfedilmiş
kampta mevcut parçacık sistemiyle 0,55 sn toz çıkar. Harita hücresi yıkılmış kampı
incelemek için seçilebilir kalır. Kalıcı yıkım sonraki dalgadan/kayıttan türetilir.

**Zincir sonu seçimi, geçici:** Sonsuz dalgaları korumak için son konum beş dalgalık
rezervlerle tekrar dolar. Son kampın son dalgasında yıkım görünür; dalga bitince
sonraki beş dalga için aynı propslar geri gelir. Klasik tek kamp da aynı kuralı izler.
İnceleyici sonraki kamp olarak kendisini gösterir. Bu, yeni kamp sanatı gerektirmeyen
bir devam kuralıdır; kullanıcı isterse ileride harita genişletme ile değişebilir.

**Akış:** Eski W01 tür bloklarının sırası korunur, blok sonundaki uzun bekleme
kaldırılır. Eski iç çıkış ritmi en çok 0,24 sn'dir; tek sürekli grup hedeflenir.
Şerit doluysa birlik kaybolmadan kampta bekler. `X = 0,75 sn` kabul eşiği seed 3,
1–35 öldürmesiz dalgada gerçek şerit kabulü için ölçülür; 0,6 sn üzeri aralar alt grup
sınırıdır, üst sınır 3 gruptur. Buz/sersemletme veya uzun trafik blokajı bu zaman
sınırının dışındadır; böyle durumda üst üste model doğurmak yerine çıkış bekler.
Yoğunluk ve giriş uzaklığı dolaylı dengeyi etkiler; sayıların eşitliği her kule
kombinasyonunun aynı kazanma oranı anlamına gelmez. Ölçümler `docs/reports/camps_vfx.md` içindedir.

**VFX:** Mermi/çağrı meshleri, kuyruklar, ışın kalınlığı ve durum simgeleri ×0,28;
parlama/burst ×0,06; parçacık taneleri ×0,28 (en az 0,012 dünya birimi), hız
×0,06 (önceden kompakt durum parçacıkları ×0,28) ve tüm yaşam süresini kapsayan
yayılım en küçük gövde + 0,026 dünya birimiyle sınırlıdır. Zincir sapması uzunlukla sınırsız
büyümez (ilk sapma en çok 0,02 dünya birimi). Buz kabuğu düşman türünün gövdesine
uyar, eski 0,23 küp kenarını aşmaz. Temas noktası küçültülmüş gövdenin merkezidir;
uçuş süresi ve geri çağrılar değişmez. Meteor mesh/kuyruğu da kozmetiktir ve küçülür. Kuyruk uzunluğu en çok 0,224 dünya birimidir.
Gerçek AoE halkası `r × 2` dünya birimi yarıçapındadır, animasyon aşması yoktur;
alan hücresi, alan marker yarıçapı ve tüm hasar/hedef sorguları korunur. Eski sahte
meteor/mini-meteor patlama halkaları kaldırılır; gerçek alan yarıçapını `area()` gösterir.
`tools/vfx_size_probe.gd` gerçek mesh/emitter değerlerini, parçacık yaşam süresi ve
maksimum animasyon büyümesini ölçer: tek hedef kozmetiği ≤ gövde yarıçapı + 0,03
dünya birimi. GPU'da doku parlama algısı ve okunabilirlik ayrıca doğrulanmalıdır.

**Kayıt/parite:** Save v7 korunur; kamp rezervleri seed + tamamlanmış dalgadan
tekrar türetilir. Eski `camps` alanı olmayan kayıtlar aynı yoldan yüklenir.
Dalga ortası `serialize()` son tamamlanan dalgayı kaydeder; yarım çatışmayı sürdürmez,
kesilmiş dalgayı tekrar oynatır. Disk kaydı hâlâ yalnız dalgalar arasındadır.
Godot'a özgü kamp/trafik/VFX katmanı değişmiştir; ortak mekanik spec ve Python
referansındaki rün sayıları değişmemiştir.


### AQ3–AQ6 / AQ8–AQ9 — Keşif bedeli ve ardışık haritalar (2026-11-04, c1 çalışma kopyası)

**Kullanıcı kararı:** Işığın hareketi mana harcar; her kampın beşinci dalgası
şampiyon dövüşüdür. Son kamp yıkılınca aynı karo seti ve üreticiyle başka haritaya
doğrudan geçilir. Kamplar kendi içlerinde, birbirlerine ve haritaya göre zorlaşır.
Yalnız artefaktlar taşınacak; artefakt sistemi henüz olmadığından şimdilik mana ve
mana taşı da taşınır. Tüccara katılım ücretlidir. Q7 gelir azaltma önerisi geçersizdir:
keşif giderine rağmen harcanabilir mana artırılır.

**Uygulandı; sayı seçimi geçici:** `world_v1.json probe.mana_per_tile = 2`.
Hareket edilen gerçek mesafe ödenir; kısmi uçuşta cüzdan sıfırda durur, hedef
iptal edilir ve EN/TR bildirim çıkar. Hedefte mevcut mana sayı efekti toplam
rotanın tahmini bedelini gösterir. Yenilenme 1,5 → 2,5/sn; dalga temizleme
40 + 5n → 65 + 7n; öldürme ve Mana rünü katsayıları aynı kalır.

`campaign.ramp`: kamp içi HP ×1,04 / adet ×1,01; kamp başına HP ×1,08 /
adet ×1,02; harita başına HP ×1,60 / adet ×1,08; şampiyon HP ×1,20 /
son dalga eskortu ×1,10. Bunlar temel dalga/HP sayılarına ek katmandır; AP
savaş ayarı ayrı kalır. Haritada dalga numarası yeniden 1'den başlar; yeni harita
öncekinin başlangıcından zor, sonundan kolaydır. Şampiyon ölmeden ve tüm ordu
bitmeden kamp yıkılmaz. Kaçan şampiyonun son dalgası aynı kamp üzerinden yeniden
çağrılır; temizleme ödülü verilmez. Kale normal kaçak hasarını korur.

AQ4, AN9'un **son kampı tekrar doldurma** seçimini geçersiz kılar. Harita tohumu
`(run.seed + (map_index-1)*104729) mod 2147483647` olur. Yeni haritada kurulmuş
kuleler, envanter/cephanelik rünleri, gövdeler/pasifler, craft, keşif ve tüccarlar
sıfırlanır; başlangıç kale sağlığı ve sayaçlar yenilenir. Para aynen kalır;
`run.carry.artifacts = []` geleceğe ayrılmış boş kancadır. Envanterin taşınmaması,
kullanıcının yalnız artefakt + geçici para aktarımı sözünün varsayılan yorumudur.

**Kayıt v8:** run tohumu, harita indeksi ve boş taşıma alanı eklenir. Eski v1–v7
kayıtları aynı tohum/haritada **harita 1** olarak açılır; yükleme sırasında sahip
olunan hiçbir eşya veya para silinmez. Eski sonsuz dalga kaydı da korunur; sonraki
başarılı temizlemede harita zincirine girer. Disk kaydı geçiş sırasında kapalıdır.

**Tüccar:** Katılım 12 taş; yetersizlikte `merchant_stones`, düğmede fiyat.
AQ8, AM8'in ücretsiz ilk katılımını ve AM18'in ücretsiz otomatik yerleşmesini
geçersiz kılar. Süresi dolan yol tezgâhı gizlenir; keşfedilmiş sayfası ve stoğu
kalır, oyuncu açıkça ödeme yapınca kalıcı katılım/yenileme başlar. Eski kayıtta
zaten katılmış tüccardan geriye dönük ücret alınmaz.

**Referans sınırı:** Kamp/harita/keşif Godot dünya katmanıdır; Python savaş
referansında dünya veya dalga-sonu ekonomi modeli bulunmaz. İkisi aynı mechanics
JSON'unu okumaya devam eder; rün katsayıları ve derleyici değişmez. Render/GPU
kabulü Claude'da yapılır. Ölçümler ve açık savaş dengesi sınırı görev raporundadır.

### AP1–AP6 / AO4 — Savaş hissi denge adayı (2026-11-04)

**Kullanıcı kararı:** TASK2 kapsamındaki savaş sayıları ayarlanabilir; aşı yalnız
tek seçilmiş yetenek taşır. **Aşağıdaki sayılar uygulanan, geçici denge adayıdır;**
görsel his/FPS veya bütün tariflerde katkı kabulü anlamına gelmez. Bu bölüm
karar 12/17 ve crafting v3 notundaki eski sayısal değerlerin yerine geçer.

- Birlik sayısı ölçeği 1,5 → 2,25; HP 0,67 → 0,4466667; ilk dalga HP ×1,09.
  Temel HP 14 ve dalgalık büyüme 1,22 değişmeden ortak veriye taşındı.
  Saldırı hızı ×2 kalır; isabet gücü ×0,40 → ×0,25. Doğrudan hasar değerleri
  beş dalgalık kademe bandının HP büyümesini izler. Kamp/keşif ilerleme işi
  bu kopyanın dışında; onun çarpanları bu temel değerlerin üzerine uygulanır.
- Buz G3/G4/G5: eşik 2/1/1, donma 2/2,2/2,5 sn. G2 hâlâ yalnız yavaşlatır.
  AF2'de ana kulenin saldırısı tekrar donma olayını başlatır; iz kendi başına
  soğuk üretmez. M02 yasağı (donmuş ölümden yeni kök olay yok) sürer.
- Elektrik G2–G5: 2/3/4/5 ek sekme; menzil ve kademe kilitleri korunur.
  Ateş/zehir/kan ve alan süre/hasarları ortak spec'te; saniyelik tik, kanın
  mesafe saati, nesil/olay/alan bütçeleri korunur. Zehir G5 tavanı hâlâ 8.
- Aşı hasar derinliği 0,72 → 0,80; ekonomi ayrı 0,72; kontrol 0,85 ve
  aynı aile genişliği 0,75 korunur. Tik/durum/alan katsayıları
  0,35/0,50/0,20 → 0,45/0,60/0,30. Alanın genel hasar katsayısı 1,0:
  ayrıca bir alan cezası uygulanmaz. Godot ve Python aynı spec'i derler.
- AO4: aynı türler üçlü saf halinde birlikte çıkar; eksik saflar simetriktir.
  Hasar/kontrol/itme/kayıp saf bağını çözer, bireysel hareketi korur.
  Artan ordu için başsız kabul sınırı en çok 1 sn doğal kabul arası ve dört
  alt gruptur; önceki 0,75 sn/üç grup sınırının artışı açık bir ödünleşimdir.

**Kasıtlı referans farkı:** Python sürekli yarıçaplı hedefleme kullanır;
Godot'un runtime hız/HP ölçeği, hücre sorguları ve saf trafiği yoktur. Bu yüzden
aynı AF2'nin Python hasar artışı daha küçüktür; referans testi gerçek alan
hasarı ve göreli kontrol artışını, Godot eşli deneyi +%15 hasar/öldürme veya
+5 yüzde puanı kontrol eşiğini ayrı sınar. Bu, derleyici paritesi istisnası değildir.

Kaynak ölçümleri `tests/artifacts/army_balance/`; Türkçe devralma raporu görev
kökündeki `REPORT.md`, aktarım yaması `army_balance.diff`. Kayıt şeması v7
kalır, eşya/para geçişi gerekmez. Savunma/iyileşme koşulu bulunmayan veya
anlamlı katkı eşiğinin altında kalan tarifler raporda açıkça listelenir.

**Son ölçüm (karar değil):** Başsız Godot 8440/8440; Python 42 birim test,
203 mekanik kontrol, 403 monotonluk eklemesi (en kötü düşüş %0),
derleyici paritesi 2185/171/29. Sandbox 52 sn: 63 öldürme / 0 kaçak.
AP5 katkı eşiği geçenler 144 → 123 / 229; sıfır katkı 51 → 51.
Dolayısıyla genel kombo hedefi sağlanmadı. Klasik p95 en kötü 13,092 ms;
büyük harita 17,494 ms ve ilk kurulum tek-adım tepesi 80,02 ms ile CPU
kapısı açık. Editör TCP soketi nedeniyle import geçmedi; GPU çalıştırılmadı.
Bu sonuçlar adayın bütün kabul kapılarını geçtiği anlamına gelmez.

### AU — Başsız oyuncu turları ve açıklamalar (2026-11-05)

**Uygulama; yeni denge kararı değil.** Oyuncu açıklamaları ortak verinin çalışan
sayılarını kullanır. Seçimli aşı önizlemesi gerçek derleyiciden donörün varsa
kendi kademesindeki element vuruşunu ve seçilen yeteneği gösterir. Doğal/aşılı
iz, yürürken kesintisiz yanan şerit bırakmayı ve duran/donmuş hedefin altını
yenilemeyi anlatır. Dalga levhası yapı evresinde sıradaki dalgayı gösterir.
Mekanik sayıları, ücretler ve derleyici kuralları değiştirilmez.

`tools/play_turn.gd` gerçek UI işlemlerini ve sabit adımla oyunun savaş/mermi
işlemcilerini kullanır. Gözlem yalnız keşfedilmiş hücre ve POI'lerden kurulur.
Şema v8 korunur; araç kaydındaki isteğe bağlı `player_turn` eki işlem günlüğüdür.
Normal kayıt sistemi uçuşları/aktif alanları/saldırı beklemelerini saklamadığından, eşya
imhası veya kaynak çoğaltma yaratmadan aynı geçici durumu elde etmek için, araç
devam ederken günlüğü başlangıçtan tekrar oynatır ve gerçek kayıt görüntüsüne
eşitliğini sınar. Uyuşmazlıkta yeni işlem uygulanmaz. Terminal veya süreyle
kesilen turda gerçek serializer + günlük birlikte kullanılır; bu özellik normal
oyunun yalnız dalga arasında disk kaydı kararını değiştirmez. Günlük uzadıkça
devam maliyeti artar; her çağrının duvar saati ve simülasyon sınırı vardır.

Altı dalgalık betik kabulü kör oyuncu değerlendirmesi değildir. Kör oturum yalnız
`docs/PLAYER_GUIDE.md` ve kendi `observation.json` çıktısını okuyacaktır. GPU ve
arayüzün görsel kabulü bu görevde yürütülmez.


### AX — Kalıcı başsız oyuncu oturumu (2026-11-05)

**Uygulama; denge kararı değil.** `tools/play_turn.sh --serve` aynı
`player_session.gd` nesnesini turlar arasında tutar. Python gözetmeni ortak
`godot.lock` dosyasını `flock` ile başlangıç/tekrar oynatma, tur ve kapanış
sırasında tutar; gelen kutusunu beklerken bırakır. Sabit adım ve oyuncu
eylem/gözlem beyaz listesi korunur. Başsız harita geçişi de yalnız sonraki
turda, kilit altındayken yürür; boşta ertelenmiş dünya üretimi olmaz.

Kayıt v8 ve günlük uzantısı v1 kalır; uzantıda isteğe bağlı `request_id`
son tamamlanan isteği gösterir. Her yapı evresinde yerel oyun kaydı yazılır;
atomik `save.json` gerçek serializer görüntüsünü ve günlüğü birlikte taşır.
Gözlem ve `done` bundan sonra yayımlanır. Çökme sonrası günlük yalnız
başlangıçta bir kez tekrar oynatılır, serializer eşitliği sınanır ve eksik
onay yeniden oluşturulur. Disk kaydının bildirimi canlı oyun durumunu
değiştirmez. Normal oyunun dalgalar arası kayıt kuralı ve eşyaları değişmez.
AU'daki her turda baştan tekrar oynatma sınırı yalnız eski `--load` yolunda
kalır. Süreç ömrü sert sınırlıdır; uzun aradan sonra aynı dizinden sürdürülebilir.

### AW — Küçük dünya dekorları (2026-11-05, c2 çalışma kopyası)

**Kullanıcı kararı:** Küçük dekor uzak zoomda kaybolmaz; çiçek, küçük çalı ve
taşlar daha küçük, hücre merkezinden bağımsız ve yer yer kümeli olur. Ağaçlar
ve oynanış yerleşimi korunur. Sis hâlâ keşfedilmemiş dekoru gizler.

**Uygulanan görsel ayar (GPU/görsel kabulü bekliyor):** Harita RNG'sinden ayrı,
hücre tohumlu son geçiş; serbest yaw ve sürekli hücre içi konum. Ana küçük
model ×0,60–0,80; eşlikçi ×0,45–0,65 (dar alanda taşın ölçeği ayrıca küçülür).
En fazla dört küçük model/hücre; harita ve apron için ayrı ayrı en fazla %50
ek örnek. Dört hücrelik alanlar küme olasılığını değiştirir; yalnız çim/çiçek
yerine çalı/taş aileleri de kullanılır. Su kıyısının sazları mevcut bantlarında,
ağaç ve büyük engeller eski dönüş/ölçeklerinde kalır.

POI hücresindeki küçük dekor son geçişte temizlenir; kamp/tüccar/inşa hücreleri
mevcut `take_cell` ile bütün eşlikçileri kaldırır. Satış dekoru geri getirmez.
Kayıt şeması değişmez; oynanış haritası ve tüccar/kamp yerleri tabanla aynıdır.
Başsız kanıt, sayaçlar ve sınırlar görevdeki `REPORT.md` dosyasındadır; maksimum
uzaklaştırmada iGPU FPS ve doğal görünüm Claude'un host kabul kapısıdır.

### BB — Overhaul v1 keşif yapıları (2026-11-05, görev kopyası)

**Kullanıcı kararı; CHANGES.md düzeltmeleri önceliklidir:** v1 §8'in beş yapısı
keşifte bulunur; Göçebe Kabile bilgi için **mana taşı** alır. Merkez karar ekranı
oyunu durdurur. Mağara en fazla **10 derinlik**, kat başına veride artan mana
bedeli kullanır. Sunak seçenek listesi gelecekte eser eklenmesine açıktır;
bugün yalnız kutsama + bağlı lanet sunulur. v2 ocakları ve eser motoru kapsam dışıdır.

**Seraph ve kamp sonrası bilgi varsayılan mekanik değildir.** Veride
`seraph.enabled: false`, `boss_reveal.enabled: false`. Ortak kapı
`campaign.run.modifiers[feature] = true` / `structures.feature_enabled(feature)`;
gelecek eser burayı açar. Seraph'ın etkin doğuş olasılığı kapalıyken sıfır,
açıkken verideki geçici %12'dir. Kapalı haritada varyant/sancak çıkmaz. Özellik
etkinken açık risk onayı, ilk onayda bir kez zar, kayıtlı sonuç ve çift ödül
hakları korunur. Boss bilgisi etkinken yalnız gerçek/gizli/kullanılmamış POI'ler
sunulur; varsayılan oyunda keşif sis ve Kabile üzerinden yapılır.

**Uygulama; bütün yeni sayılar geçici:** `data/structures_v1.json` ve
`placeholder: true`; eski denge spec'i değişmez. Yapı türü veri kayıtçısı ve tek
ortak işlem denetleyicisi kullanılır. Her ayrı Sunak kutsaması ayrı lanet alır;
lanetler eser yuvası kullanmaz. Aynı lanetin veri sınırı ve güvenli lanet
kalmayınca işlem reddi ilk saha varsayımıdır, denge kararı değildir.

Kutsama `blessed: true` / kanonik `!` işaretiyle korunur. Derleyici derinlik ve
genişlik uyguladıktan sonra kutsanmış alt ağaçların birleşimindeki somut hasarı
bir kez çarpar; taşıyıcı oranlarını tekrar çarpmaz. Kökün ana güç parametreleri
aynı veriyi kullanır. Süre/yarıçap/aktivasyon adetleri ve temel fiyatlar değişmez.
Godot ve Python aynı yapı verisini okur; hücre/sürekli hedefleme ve runtime
scale farkları korunur.

Kayıt v9; koşu değiştiricileri, lanetler, tokenlar, açık karar/ganimet,
kullanımlar, Seraph sonucu ve derinlik saklanır. Yapılara özel eski harita
üretim/kurtarma yolu kaldırıldı. Var olan eski kayıt okuyucusu eski sürümü
kabul ederse yapı ilerlemesi boş başlar; eski harita düzeni için yeni bir
uyumluluk garantisi verilmez. Geliştirme evresinde bu kurtarma gerekli değildir.
Ödül eşyaları kapasite yoksa kayıtlı emanette bekler; para ve haklar atomik
işlemden önce harcanmaz. Mağaradan ayrılmak kullanımı bitirir; ganimet kalır.
`artifact_token` yalnız “Kadim eser — yakında” makbuzudur. Başsız ölçümler görev
`REPORT.md` dosyasındadır; GPU/görsel kabulü Claude'un host kapısıdır.

## Simülasyon adımı ve test hızı — BA8 (2026-11-05, Claude)

- **Bekleme sayaçları artığı taşır.** Kule atışı, meteor, volkan püskürmesi, golem / böcek
  vuruşu, kovan doğuşu, çağrı bitişi ve yer alanlarının 1 sn tiki, sayaç sıfırı geçtiğinde
  bu adımın taşan kısmını bir sonraki beklemeye ekler (`tower.gd` / `minis.gd` `carry`;
  `combat.gd` alan tiki). Önce artık atılıyordu: her atış sonraki adım sınırına kayıyordu,
  bu yüzden atış hızı adım boyuna (ve oyun hızına: ×3 hız = 3/60 sn adım) bağlıydı. Sayaç
  hedef beklerken zaten sıfırın altındaysa yarım adım sayılır (tetik adımın içinde bir
  yerde oldu). Bu oyun sayısı değişikliği değil, adım bağımsızlığı düzeltmesidir; 60 Hz
  sonuçları da çok az değişir (tahmini ≈ +%0,5 atış hızı: yarım adım / 1,5 sn).
- **Kalabalık hareketi hızlandırıldı, sonuç birebir aynı.** `enemy_lanes.gd`: bir süpürmenin
  hiçbir sondasına yetişemeyecek kadar uzak adaylar baştan elenir (sınır: rota karo başına en
  çok 2 dünya birimi + yanal normalin dönüşü + 0,05), konum hesabı tek girdili bellekle
  tekrar kullanılır; `enemy.gd` yavaşlatma döngüsü dizi kurmaz. 12 dalgalık ortalama profil
  koşusu (tohum 3, 1/60) değişiklik öncesi ve sonrası bayt bayt aynı.
- **Kaba adım yalnız araştırma için.** `tools/dt_equivalence.py` (gerçek dalgalar, sabit
  kuleler, `--fixed-fps 60/30/20`): tek koşular kaotik (aynı adımda bile tohumlar arası
  kaçak 0–25), 4 tohumun ortalamasında 1/20 sn hasarda +%0,5 / +%1,5, öldürmede −%1,8 /
  +%4,0. Bu yüzden 1/30 ve 1/20 (`profile_bot --dt`) çok tohumlu keşif içindir; kabul ve
  rapor sayıları 1/60'ta doğrulanır. Ateş izi / çağrılar / kalabalık şeritleri hâlâ adıma
  biraz duyarlı (tek tohumda +%24'e kadar); ×2 / ×3 oyun hızında alt adım (≤ 1/60) açık bir
  tasarım sorusudur (kalabalık CPU bütçesi ×3'te).
- **Paralel profil koşusu.** `tools/profile_bot.py --jobs N` (≤ 4): yuva 1 ortak Godot kilidi,
  yuva 2..N `work/locks/sim_slotK.lock`. Her koşu kendi deterministik sürecidir; sonuç sıra
  ile aynı, yalnız duvar süresi kısalır. Varsayılan 1 (sıralı).

## BA10 — Faz 2 araştırma altyapısı (2026-11-05, çalışma kopyası)

**Uygulama; nihai denge kararı değil.** Düşman türlerinin HP/hız/zırh, isteğe bağlı
`control_resist` ve tür başına mana değerleri ortak mechanics verisinden okunabilir.
Öldürme taşları ortak spec'teki mevcut normal/hızlı=1, iri=3, boss=10 değerlerinden
okunur. Veri belirtilmemişse eski tür varsayımları korunur.
Kontrol direnci `[0,1]` aralığına sıkıştırılır: yavaşlatma gücü, donma/sersemletme süresi
ve zorunlu itiş mesafesi `1−direnç` ile çarpılır; eşikler, DoT süreleri, tetik adetleri ve
zırh kırma değişmez. Godot ve Python aynı genel kuralı uygular; Python düşmanının
varsayılan direnci 0, isteğe bağlı `reference.wave.control_resist` teşhis girdisidir.
Python hâlâ kampanya/tür üretimini veya runtime ölçeğini modellemez.
`waves.army` isteğe bağlı sayım/çıkış ritmi ve dönen kamp bileşimlerini taşır.
Eksik alanların varsayımları eski `6+2n`, tavan34, hızlı her3, iri her5 davranışıdır.
Mevcut oyun JSON'ları henüz değiştirilmedi; nihai sayılar kabul ölçümlerini bekler.

### BA10 — geçmiş monotonluk açıklamasının kaynak denetimi

**Bulgu; yeni denge kararı değil.** `PHASE15_MONOTONE.md` içindeki donma↔ateş izi
takası korunur. Ancak “donmuş hedef elektrik zincirine uygun değildir” çıkarımı
bu kopyanın kodunda yoktur: `combat.propagate` → `nearest` yalnız ölü/kaçmış/önceden
ziyaret edilmiş hedefi ve menzil dışını eler. Azalan iz/alt olay fırsatı zincir
sayısını azaltabilir; bunu donmuş hedef yasağı olarak anlatmıyoruz. Eski ölçümler
tarihsel belgededir; bu görevde beş vakayı gizli bir güçlendirmeyle düzeltme yoktur.

## BA10 — karşı etkiler ve destek düşmanı (2026-11-06, denge kopyası)

**Kullanıcı kararı; altyapı başsız doğrulandı, sayılar hâlâ adaydır.**
Islaklık ve körlük genel `control_resist_down` alanını taşır; iki karşı etki birlikte
toplanmaz, en güçlüsü kazanır. Geçici destek direnci önce eklenir, en güçlü azaltma
çıkarılır ve sonuç [0,1] aralığına sıkıştırılır. Körlük ayrıca `slow_pct` verir.
Yeni kontrol gücü aşıdaki mevcut derinlik/katsayı cezasına tabidir. Zehirin yalnız
DoT tikleri `armor_bypass` kadar zırhı aşar; doğrudan Zehir öğeli hasar bu ayrıcalığı
almaz. Taşın mevcut zırh kırması destek zırhına da uygulanır. Öneriler 08 override'ında
0,20 / 0,05 / 0,50'dir; kaynak mechanics JSON'una henüz yazılmadı.

Veri tabanlı destek rolü yaşayan yakındaki dostlarını dönemsel iyileştirir,
kalan olumsuz etki sürelerini kısaltır ve geçici zırh/kontrol direnci verir.
Kendine uygulamaz, ölü veya kaçmış aktörü diriltmez. Donma/sersemletme atışı bekletir;
zaman artığı korunur, uzun bekleyiş sonrası toplu atış yapılmaz. Zehrin en güçlü
aktif iyileşme baskısı iyileşmeden önce uygulanır. Bufflar ana tür değerini kalıcı
değiştirmez ve kendi sürelerinde sona erer. İyileşen/engellenen gerçek HP, atış ve
etkilenen dost sayısı savaş istatistiğine girer. Godot/Python aynı aile kuralını
kullanır; referans hâlâ 1B sürekli hedefleme ve kampanyasız dünyadır.

Kamp kompozisyonu isteğe bağlı `formation: sequence` ile authored sırayı koruyabilir;
eski varsayılan normal→hızlı→iri blokları aynıdır. Yeni tür mevcut normal GLB'sini
kendi materyal kopyasında tint ile kullanır. Yeni onaylı sanat üretilmedi; destek
modeli/okunabilirliği Claude'un görsel kabulüne kalır. Taş geliri eski dört türde
1/1/3/10, destek için normal varsayılanı 1'dir. Kayıt şeması v9 değişmez; canlı
düşman/statuslar zaten yalnız dalgalar arası kayıt kapsamına girmez.

Kontrol kanıtı: phase2 başsız 59/59, destek 18/18, V5 native politika 18/18.
Bunlar beş tohum / 60 Hz denge kabulü veya crowd CPU/GPU kabulü değildir.

## BA10 — seçilmiş element etkileşimleri ve araştırma botu düzeltmesi (2026-11-06)

**Kullanıcı kararı; genel kod uygulandı, sayılar hâlâ adaydır.** Ortak `interactions` verisi, `if_target` koşulu ve aile/etki seçicisiyle yanan hedefte `ApplyStatus:shred` gücünü çarpar; Light hasarı alan önceden donmuş aktör en yakın başka yaşayan hedefe yeniden hedefleyebilir. Aday11: shred×1,5; en fazla2ışın sekmesi,2,5karo, her çıkışta güç×0,7. Bütün aynı kök olayın teslimatları ortak hak ve ziyaret kümesini kullanır; yalnız donmuş aktörden yeni sekme çıkar, donmamış alıcı hasarı alıp durdurur. Işık taşıyan native zincir/delme, aynı ışının önceden vurduğu aktöre geri dönmez. Normal uygulama bütçesi, sert nesil sınırı ve tekrar giriş koruması geçerlidir. İlgisiz zincirler değişmez; rune-pair kodu yoktur. Python aynı kuralı uygular.

Shred'ın eski kodda toplandığı tespit edildi. Karar10'a uygun olarak artık en güçlü **aktif** zırh kırma kazanır; süresi bitmiş kayıt dikkate alınmaz. Bu yeni gizli hasar bonusu değildir; Godot/Python paritelidir. Kaynak mechanics JSON'u nihai denge kabulüne kadar değişmedi; yeni satırlar aday override'ında ve test fixture'ındadır.

Araştırma uzmanı bir düz kökü yeniden satın almak yerine mevcut ücretli G2/G3 köke native işlemlerle donörleri ekler; aynı tam fiyat/kapsam ön kontrolü ve lanet yuvarlaması rezervde de kullanılır. İlk dört sinerji gövdesi, `craft_target` ölçümüyle aynı sharpshooter rolünü kullanır. Native81/81 işlem ve10/10 sınıf/tarif kontrolü geçti; bunlar kör oyuncu veya60Hz kampanya kabulü değildir.

Canlı etkileşim testleri21/21runnerkontrolü (16asıl etkileşim iddiası), Python10/10 geçti. Yeni destek için ayrı voxel sanat ve GPU görünürlük kabulü Claude'a aittir; bu görev yalnız başsız kalır.

## BA10 — Düşman v2, denge kabulü bekliyor (06 Kasım devamı)

**Kullanıcı kararı:** yedi arketip; tip başına eğriler ve sınırlar; istiflenmeyen Büyücü hız aurası, ayrı havuzlu Kalkanlı, iyileştiren/temizleyen Destek; tohumlu tehdit bütçeli kamp şablonları. Nihai sayılar yalnız aday override'larında; mevcut data JSONlarına yazılmadı. Özel türler önce yalnız, sonra ikili, sonra üçlü tanıtılır.

**Altyapı uygulaması:** tip modu açıkken kampanyanın ortak HP çarpanı atlanır; `wave_hp` içindeki ortak grade-bandı büyümesi korunur. Her tip HP/hız/zırh/kontrol direnci/kalkan ve isteğe bağlı aura/destek parametrelerini kendi `base/camp/wave/map/min/cap` eğrisinden alır. Zırh/direnç varsayılan toplamsal; diğer eksenler çarpımsaldır. Kalkan kendi başlangıç HP değerinden ölçeklenir; HP eğrisi ikinci kez eklenmez. Adayların zırh/direnç sınırları 0,65/0,75'tir; genel motor güvenlik sınırı tür modunda0,95. Tür modu kapalı eski yol korunur.

Kamp bütçesi adet çarpanını **çekilişten önce** alır, sonra ordu tekrar çoğaltılmaz. Açık LCG akışı Godot/Python aynıdır. `wave_overrides` ile kamp içi tür ağırlıkları ve sınırlar, `minimum` ile öğretici ilk karşılaşma veriden belirlenir. Gerçek giriş, yaşayan/kaçmamış özel sayısı tavana ulaştığında kuyruğu bekletir; özel adetler normal sayı ile katlanmaz. Bütçe puanları ölçümden kalibre edilene kadar yazar önerisidir; ±%10 puan sınırı tek başına dar gerçek zorluk dağılımı kanıtlamaz.

Aura0,20sn üyelik yenilemesi dünya X/Z karo kovalarını kullanır; en güçlü aktif kaynak kazanır; kendisi/mage/boss dışlanır, ölüm/kaçışta anında yenilenir. Son hareket taban×(1+haste)×(1−slow), hız sınırı sonucun üstündedir. Python1B sürekli mesafe kullanır; Godot2B hücre/rota/trafik ve runtime pace katmanları referansta hâlâ yoktur. Referansın saf tip ölçekleme yardımcısı aynı eğrileri hesaplar; normal Python rune-wave senaryosu kampanya üretmez.

Kalkan varken başlayan bir **teslimat** `shield_hit` bağlamı taşır: kırılma/taşma olsa da aynı teslimatta negatif status, itiş ve hedefe bağlı ateş izi uygulanmaz. Sonraki bağımsız teslimat `hp_hit` olabilir; zincir alıcıları ayrı sınıflanır. Kırılma tek sayaçtır, yeni kök aşı olayı başlatmaz; taşan hasar gerçek HP'ye ve mana dönüşümü muhasebesine gider. Pozisyon alanı bağımsız kalır. Aynı utility statusların en güçlü aktif örneği kazanır; lit'in eski çarpılan birikimi bu mevcut karar doğrultusunda düzeltildi.

**Başsız doğrulama:** hedefli phase2 suite313/313, kalkan56/56, kamp159/159, ölçekleme18/18; Python hedefli kontroller geçti. Bunlar nihai kampanya/crafting/CPU veya GPU kabulü değildir. Büyücü/Kalkanlı/Destek mevcut GLB+tint yer tutucudur; onaylı yeni voxel sanatı ve GPU okunabilirliği Claude'a kalır. Savev9 ve sahip olunan eşyalar değişmez.

## BA18 — Denge kilidi ve dalga can tablosu (2026-11-06, Claude)

**Kullanıcı kararı:** Faz 2 adayı 22 + bot V10 "şimdilik bu case" olarak kilitlendi ve sayıları "test yapmadan,
matematikle" bulunup oyuna yazıldı. Override'lar artık veri dosyalarının kendisi
(`rune_mechanics_v1`, `world_v1`, `merchants_v1`, `structures_v1`); kilit öncesi veri `tests/fixtures/pre_ba18/`.

- **Aşı:** derinlik hasar cezası yok (`depth_damage` 0,80 → **1,0**; kontrol ×0,85 kalır). Yeni genel katsayı
  `host_grade_scale` **0,15**: aşılı düğümün hasar sınıfı sayıları ×(1 + 0,15·max(0, kule ana grade'i − donör grade'i)),
  iç içe düğümler de kule grade'ine bakar. Godot `rune_lib._host_grade_scale` = Python `resolver._host_grade_scale`,
  parite 2254/171/29.
- **Düşman:** `waves.hp_base` 14 → **22,4** (×1,6). `waves.hp_curve` "table": yerel dalga başına çarpan (W1–12 ×1,
  kamp 4 ×1,8–2,0, W30 ×1,18); türetme ve kanıt `docs/research/balance_v1/BALANCE_MODEL.md` (141 kampanya, dalga
  tabloları gerçek hasarla medyan 1,000; acemi kapasite yasası R² 0,984). Modlar: üstel (varsayılan), "power", "table",
  `map_mult`; test `tests/test_hp_curve.gd`.
- **Tahmin (koşulmadı):** acemi 1. harita W23–26; ortalama ve uzman için 1. haritanın sonu yazı-tura, geçerlerse
  2. harita W20–29. Tecrübe farkı eğriyle yaratılamaz; beceriyi ödüllendiren mekaniklerden (aşı, karşı-tür, eserler)
  gelir. Tam meta bütçesi: 6 haritada ≈ ×2, 3 haritada ≈ ×1,4 güç.
- **Testler:** kilitli sayıları eski haliyle sabitleyen kontroller veriye bağlandı; eski ordu üzerine yazılmış kod-yolu
  regresyonları (`army_waves`, `waves`, `army_ranks`, `enemy_lanes`, `army_feel`, `enemy_camps` engelli şerit)
  `tests/fixtures/pre_ba18.gd` ile tarihsel orduda koşar; kamp bütçesinde tek askerden dar pencere toleransı.
### BC — Kutsal Eser çekirdeği (2026-11-06, görev A çalışma kopyası)

**Uygulama; denge onayı değil.** `data/artifacts_v1.json` 22 kimliği, sekiz
sahiplik yuvasını, geçici parametreleri ve nadirlik ağırlıklarını taşır. Yeni koşu
boştur; başlangıç Legendary teklif ağırlığı sıfırdır. Sahip olunan kopya tekrar
alınmaz; dolu listede yeni eser ancak açık replace işlemiyle girer. `offer` yalnız
sinyal yayar; oyuncunun eser seçimi ve ödül kaynakları görev C'ye aittir.

Kayıt v10, sahiplik sırası, çekiliş serisi, koşu boss makbuzları, R01 birikimi,
E04 ara sayacı/bekleyen seçimler ve harita haklarını saklar. Eski kayıtlar boş
eser listesiyle açılır. AQ4'ün ayrılmış `run.carry.artifacts` alanı artık gerçek
sahiplik listesidir; para ve eserler haritalar arasında korunur. Yeni haritada
C01 ikmali, C03 ilk kule ve R08 tüccar hakları yenilenir. R01 ve E04 koşu boyunca
sürer. Satış C03'ü sonraki kuleye taşımaz. Eseri çıkarıp takmak tüketilmiş harita
haklarını yenilemez. Aynı harita/boss yerel dalgası bir kez sayılır.

C01 üç alternatiften birini atomik verir; kapasite engelinde hak tüketmez.
C02 son alış fiyatını tek kez değiştirir, para türünü değiştirmez. R05 gerçek
satışta ödenmiş uygun tabanı aşmadan iadeyi artırır. R06 azami kale sağlığını
aşmaz. R08 alınan paket alternatifini bir artırır, tutulacak eşya sayısını
artırmaz; ücretli emanet ve tüccar makbuzu kaydedilir. R01 ücret tabanı ve üst
sınırı dahil yeni sayılar yalnız geçici eser verisindedir; eski denge verileri
değişmez. Diğer 13 eserin bu kopyada savaş davranışı yoktur (görev B).

C01 `supply_requested` / `choose_supply`; E04 kayıtlı `reward_offers`,
`request_extra_reward` / `claim_extra_reward` ile seçim katmanına sunulur.
Eser oyuncu metinlerini yalnız görev C ekler; HUD anahtar yoksa ID gösterir.
GPU/görsel kabul bu yalnız başsız görev kapsamında yürütülmez.

**Güncel ölçüm ve sınır (2026-11-07, BA18 senkronu sonrası):** Görev A
zorunlu tam başsız Godot **11232/11232**, çıkış 0; 73 dosya ve keşif kontrolü,
eser kapsamı **160/160**. Python tam paket çıkış 0: 28 unittest grubu / 201
vaka (**199 başarılı, 2 isteğe bağlı kanıt testi atlandı**), mekanik **203/203**,
derleyici paritesi **2254 + 171 + 29 = 2454/2454**, üç aşı modunda ayrı
ayrı **491/491**, temel ve üç mod monotonluğu ayrı ayrı **403/403**.
G5 ileri kontrol deneyleri tanısaldır: modlara göre 25 / 5 / 6 düşüş; denge
onayı değildir. İki paket boyunca 276 kaynak/veri/test dosyası SHA256 ile
aynı kaldı. Önceki 223 başlangıç hatası BA18 veri/test senkronuyla kapanmıştır.
Görev A başsız kabulü geçer; bu, B/C birleşimi veya GPU kabulü anlamına gelmez.
Loglar `tests/artifacts/bg/artifacts-resume-{godot,python}.log` ve sayım
makbuzları `tests/artifacts/artifacts-resume-*-summary.json` içindedir.


### Task B — Kutsal Eser savaş motoru (uygulama, provisional)

`data/artifacts_v1.json` bu görevde yalnız R02/R03/R04/R07/E01/E02/E03/E05/L01–L05
parametrelerini içerir; edinim/slotlar A, bütün yerelleştirme C kapsamındadır.
Sahiplik yalnız `artifact_effects.gd.owned(game)` üzerinden okunur. Aynı bonus tek
katmanda uygulanır: R02 durum oluşturma/donma, R04 bütün alan üreticilerinin ortak
`add_field` girişi. Denge sayıları eser JSON dosyasında provisional kalır; mevcut
mekanik/economy verileri değiştirilmez.

- Godot gerçek grid rotasının ardıl hücresini kullanır (yol dışı/son hücrede
  ardıl yok); Python mevcut 1D yolunda x+1 kullanır. Alan hedefleme ve runtime
  `scale` farkları mevcut kararlar gibi bilinçlidir. Paylaşılan sentetik senaryolar
  ortak sayısal durum/olay sonuçlarını karşılaştırır; geometri Godot'ta sınanır.
- Mevcut motorun kademeli grace/decay modeli yoktur. E05, pozitif birikimli
  ailenin son kaydı doğal süre sonunda silinirken çalışır; tüketim ve utility
  süre sonu tetiklemez. Son gerçek uygulayıcıya gider, hedef+aile başına tek hak
  ve kule ICD'si vardır. Gelecekte kademeli decay gelirse aynı kanca son 1→0'da
  çağrılmalıdır.
- L04 gerçek poison/cold/charge/bleed kayıtlarını toplar; hasar için veri tavanı,
  eşik için tam toplam kullanılır. Yeni gerçek uygulama olmadan eşik doğmaz.
- E01/L05 kopyaları kaynak kuleyi korur ve çocuk işaretini taşır; kopyalanan
  durumun aşı programı kopyalanmaz. Çocuk durumlu ölüm yeni miras/bahçe doğurmaz.
  E01 kalan süreyi ve gerçek yığını yarıya indirir; seeded seçim genel RNG'yi
  tüketmez. E03 çocuk alanı yeni kopya oluşturmaz ve gücü/ömrü bir kez azaltılır.
- E02 bir olay/teslimattaki aynı donör düğümünün kabul edilmiş op grubunu bir aşı tetiklemesi sayar; host op ve ICD/bütçe/nesil
  reddi sayılmaz. Tekrar aynı root bütçesini tüketir ve kendisini saymaz.
  İsteğe bağlı kule sayacı mevcut save'e yazılır; eski kayıtta sıfırdır.
- L03 mevcut summon aktör hattını üç bağımsız görsel birim için kullanır.
  Mevcut mini/node ICD'leri korunur; provisional kule başına 24 aktif birim
  kotası üçlü grubu bütünüyle kabul/reddeder. Mevcut summonlarda can yoktur;
  bu görev can sistemi eklemez. GPU/FPS kabulü headless sözleşmesi kapsamında
  yürütülmez; birleştirme sonrası host ölçümüdür.

### Kutsal Eser v2 — kaynaklar ve basit eserler (07 Kasım, artifacts_v2 çalışma kopyası)

**Kullanıcı talebi uygulaması; sayılar provisional, denge onayı değildir.**
`artifacts_v1.json.sources` her kaynağın teklif sayısını, nadirlik ağırlıklarını ve
boss kamp numaralarını belirler. Mağara derinliği sıfır tabanlıdır; son kaynak
satırı daha derin katlarda tekrarlanır. BA18'in mevcut mağara maliyetleri korunur.
Yapılar artık yalnız ortak `artifacts.roll` API'sini kullanır. E04 ek ödülü ayrı
veri havuzuyla sürer. Sahip olunan kimlikler ve aynı teklifte tekrarlar elenir;
bir nadirliğin adayları tükenirse kalan açık nadirlikler yeniden normalize edilir.

`rarity_luck` koşuya ait, varsayılan sıfır ve kayıtlıdır. Her açık kademenin
**başlangıç** ağırlığından `min(luck * transfer_per_luck, max_transfer)` oranı bir
üst açık kademeye bir kez aktarılır. Toplam ağırlık korunur; başlangıç ağırlığı
sıfır olan kademe açılmaz. Şimdilik hiçbir içerik luck vermez.

S01/S02 mevcut `armory_unlocked` tabanına sahiplik bonusu ekler; ayrı envanter
oluşturmaz. Kullanılan hücreler bir eser değişiminde eşyaları silmez; yeni boş
hücre kabulü mevcut `rune_store` üzerinden sınırlanır. S03 lanet kaydını silmeden
envanter kilidini dengeler; envanter kilit laneti yoksa boss başına tek taş bonusu
verir. S04 edinimde azami/mevcut sağlığı artırır; yükleme yeniden iyileştirmez.
S05 pasif mana ve erken dalga gelirinde aynı katsayıyı kullanır. Bu beş eser
Godot ekonomi/kapasite kapsamındadır; Python savaş referansına eklenmez.

Eser Bekçisi normal tüccar akışını bozmayan ayrı seeded doğuş kontrolüyle,
yalnız eser özelliği açıkken seçilir. Kaleye katılmaz, stok yenilemez; tek taş
alışverişi veya ayrılma kalıcıdır. Dolu eser yuvasında ücret yalnız seçilen
eski yuva değiştiğinde kesilir; bekleyen seçim ve teklif referansları kaydedilir.
Bekçi fiyatı kendi veri tablosudur, mevcut C02 indirimini/lanet çarpanını kullanmaz.

Oyuncu değişimi yalnız sekiz yuva doluyken mümkündür. Eser slotları taşınabilir
item payload'u üretmez; satış/atım/değiş tokuş işlemi yoktur. `remove` yalnız
mevcut test/feda altyapısı API'si olarak korunur; hiçbir oyuncu UI'sına bağlı
değildir. İkonlar mevcut Penpot `icon_pa_harvest` ihracıdır; yeni sanat yoktur.
`structures.artifacts.enabled` **false** kalır. Bu çalışma yalnız başsız kabul
kapsamındadır; görsel/GPU kabulü veya denge ölçümü iddiası yoktur.

### Kamp/düşman inspector ve kompakt yapı kararları — 2026-11-07

**Kullanıcı kararı:** Kamp ve düşman bilgisi oyuncunun kule/rün için kullandığı
**tek sol alt inspector kartında** gösterilir. Bu, AM10'un sağ alt bağımsız kamp
paneli konumunu geçersiz kılar. Mevcut Penpot `hud8_tower` çerçevesi ve kule
etkileşimleri korunur; ortadaki tam rün ağacı modalı ayrı ayrıntı akışıdır.

**Uygulama:** Kamp seçimi numara, dalga/rezerv, tür/adet (boss dahil), durum ve
sonraki kampı gösterir. Düşman tıklaması mevcut dünya seçim yolunu kullanır;
kule/gövde önceliği korunur, keşfedilmemiş veya çizilmeyen düşman seçilemez.
Yalnız seçili düşmanın anlık/azami canı ve kalkanı, etkin zırh/direnç, mevcut
hareket hızı, aktif durumları ve varsa aura/destek bilgisi mevcut HUD canlı
hattında güncellenir. Ölüm/kaçış/free/load veya görünmezlik seçimi temizler.
Uzun metin kartın içinden kaydırılır; ikinci bir taş panel oluşturulmaz.
Düşman model ölçeği ve dünya can barı bu görevin kapsamı dışındadır.

Yapı, Seraph, eser teklifi/değişimi, Eser Bekçisi ve makbuz aynı karar modalını
kullanmayı sürdürür. Kısa kararlar içerik kadar büyür; uzun açıklama/listeler
tek dikey alanda kayar ve onay/iptal görünür kalır. Yeni sanat veya mekanik,
ekonomi, ödül, kayıt biçimi değişikliği yoktur. Başsız Control geometrisi gerçek
GPU görünümü kabulü değildir; beş çözünürlükte görsel inceleme Claude'a kalır.
Kesin doğrulama sayıları görev klasörünün `REPORT.md` dosyasındadır.

### Visual v1 — sunum adayı ve görsel kabul sınırı (07 Kasım)

**Uygulama adayı, GPU/görsel onay değil.** Düşmanın yalnız modeli ve HP/kalkan
barı ölçeği 1,3 → **1,6**; şerit yarıçapları, seçme/hedefleme, hız, can, dalga ve
denge verileri değişmez. 1,5/1,6/1,8 karşılaştırma kareleri ve gerçek W25 ordusunda
AABB/projeksiyon ölçümü test araçlarında hazırdır; görünüş seçiminin kesin kabulü
host kare incelemesine aittir.

Tek güneş −48°/−22°, enerji 0,58; soğuk ortam 0,24; iki gölge kademesi, mesafe
85 (maksimum görünüm için gereken 80'in üstü, önceki 90'ın altı), normal bias 1,6 (08 Kasım: 0,6 düz voksel yüzlerde çizgili gölge lekesi — "tırtık" — yapıyordu, 1,0 da yetmedi; 2,2 avlu gölgelerini silikleştirdi).
Yeni dinamik ışık/post-process katmanı yoktur; GL Compatibility yolu korunur.
Bu değerler ölçülmüş iGPU performansı veya onaylı sanat olarak sunulmaz.

Kale hasarı ve büyük gerçek alan darbeleri kısa zemin düzlemi ötelemesi ister:
0,24 sn, en çok görünüm boyunun %0,25'i, 0,35 sn yeniden tetikleme sınırı. Pitch,
yaw, zoom ve kalıcı odak değişmez; bütün kamera ayak izi dünya sınırında yeniden
sınırlanır. EN/TR **Kamera efektleri** ayarı hareketi hemen temizler ve kaydeder.
Sunum saati ve deterministik sinüs kullanılır; oyun RNG'si tüketilmez.

Temas/ölüm/durum parlamaları mevcut Penpot VFX dokularını ve element renklerini
kullanır. Geçici mesh/parçacık havuzları ve kozmetik üst sınırlar yoğun savaşta
yükü sınırlar; mermi uçuş/hasar geri çağrıları atılmaz. Eski `flash()` RNG tüketimi
aynı tohum sonuçlarını korumak için değiştirilmez. Giriş animasyonu sırasında
kamp/düşman seçimi, eski kule yüksekliği tween'ini iptal eder; metin kaydırması
yeniden başa dönmez. Sanat, onaylı voxel/model, kayıt şeması ve mekanikler korunur.

Başsız geometri, havuz, callback ve kamera kontrolleri GPU görünümü değildir.
Beş boyut × EN/TR × UI/dünya, önce/sonra karelerinin **açılarak incelenmesi** ve
iGPU/dGPU gerçek frame-time kabulü host kapısıdır. Kesin sonuçlar `work/visual_v1/REPORT.md`.

### BD / D8 — Grid mantıkta kalır, görüntüden kalkar; Forward+ ve grafik ön ayarları (08 Kasım, Claude)
Kullanıcı: "Dekorlar mobil oyun gibi; FPS'i koruyarak görsel kaliteyi son seviyeye çıkaralım" + "grid tabanlı sistemleri
kaldırsak daha mı iyi olur?" → Claude önerisi onaylandı: **Aşama 1 (görsel)** + **Aşama 2 (menzil yarıçapı)**.
- **Renderer Forward+** (`project.godot`; `.mobile` GL Compatibility kalır). Grafik ön ayarları `scripts/graphics.gd`
  (Düşük/Orta/Yüksek/Ultra, ayar `graphics`, varsayılan Yüksek, Ayarlar menüsünde): SSAO, SSIL (Ultra), MSAA, gölge
  bölmesi/bulanıklığı. Yönlü gölge atlası 8192, yumuşak gölge filtresi yüksek. Ölçüm (RTX 4060 Laptop, 1080p,
  `tools/lookdev.gd`): GPU kare süresi Düşük ≈2,4 ms, Orta ≈3,5, Yüksek ≈5,0, Ultra ≈5,5 ms. PCSS (light_angular_distance)
  ve derinlik sisi denendi, reddedildi (gürültülü gölge; ortografik kamerada bütün ekranı sisliyor).
- **Zemin**: dama deseni yalnız görüntüden kalktı (harita verisi `_b` kimliklerini tutar; `terrain_view` aynı tabanı çizer),
  `shaders/ground_tiles.gdshader`: üst yüzlerde olgun doygunluk (0,74) + dünya uzayında yavaş ton/renk kayması + ince
  doku; su yüzleri derin ton + hareketli ışık kırılması; dekor aynı shader ile soluk (0,8). Kural: **çevre sakin, oynanış
  öğeleri (düşman, kule, rün, efekt) en doygun öğeler**.
- **Menzil** artık gerçek yarıçap: `tower.in_range` kule hücre merkezinden düşmanın gerçek konumuna uzaklık (önce
  düşmanın yuvarlanmış hücresi). Bu Godot'yu Python'un sürekli yarıçap hedeflemesine yaklaştırır; sis görünürlüğü hücre
  bazlı kalır. Menzil/kapsama gösterimi hücre karesi değil yumuşak kenarlı daire (`grid_overlay.show_circles`).
- **Yer alanları** mekanik olarak tek hücre kalır; görüntüsü kare levha değil hücrenin içinde organik parlayan leke
  (`shaders/field_blob.gdshader`).
- **Kule ve rün görünüşü ×0,72** (`tower.VIEW_SCALE`; kullanıcı: "kuleler ve rünler düşmanlara göre çok büyük"). Mermi
  uçuş süresi simülasyonda eski namlu yüksekliğinden (`SIM_RUNE_Y` 2,05) ölçülür, görüntü ölçeği vuruş zamanını değiştirmez.
- Golem/çağrı/meteor görünüşü ×1,6 (`vfx.SUMMON_VIEW_SCALE`), punch ölçek kayması düzeltildi (D2).
### BD / D1 — Kilitlenmeyen düşman akışı ve eşit kamp aralığı (08 Kasım)

**Kullanıcı kararı:** durmuş/yavaş düşmanlar arkadakileri bekletemez; hızlı tür
nominal hızında ilerler. Zorla hareket başka gövdeler tarafından kesilmez.
Bu bölüm AM9'un sabit şerit, sert kuyruk ve engellenen itiş sözleşmesini
geçersiz kılar. Üç şerit ve mevcut model/hız/HP/ödül sayıları korunur.

**Son kullanıcı netleştirmesi (EK):** tam hayalet geçiş yok. Her gövdenin
kenarı %35 sıkışabilir; merkezler arası yumuşak çekirdek mesafesi
0,65 × (r1+r2). Boş komşu şerit tercih edilir; üçü doluysa teğet ara
koridorlarla yanından sıyrılır. Normal yürüme süpürmeli küçük alt adımlarla
gerçek dünya merkezlerini korur; kısa bir yanal düzeltme bir karede s
ilerlemesini azaltabilir, kalıcı kuyruk oluşturamaz. Zorla hareket tam s
mesafesini uygular; dar geçitte gerekirse temas ettiği gövdeleri de iter.
Kanın per_tile hasarı gerçek s değişimini sayar. Sağlam eşit hızlı ordu
sıraları birlikte yürür; hasar, kontrol, zorla hareket, gövde nedeniyle
bozulan adım/yanal sıkıştırma ve kayıplar üyeliği dağıtır. Donmuş kapıda yeni sıra, çıkış boyunca ilk boş sıra konumuna
salınır; dalga ritmi, tür sınırları ve rezerv sahipliği korunur.

Yanal karar deterministiktir, RNG tüketmez. Rota kovalarına ek yerel
merkez hücreleri süpürmeli yakın sorgu yapar. Bir hücrede 24'ten fazla
gövde varsa tüm hücre konservatif dolu sayılır; örnek dışında kalan
merkezlerden geçişe izin verilmez. Kova değişimi sabit maliyetli takastır.

**Kamp kararı:** büyük haritada ilk kamp kaleden 24 karo uzakta kalır; altı
kampın geri kalanı o nokta ile rotanın uzak başı (path[0]) arasında eşit
bölünür. 24 ilk dalga yürüyüşünü korur; sonraki kamplar haritanın boş kalan
rota bölümünü kullanır. Hücreye yuvarlama hatası en çok 0,5 karo, ardışık
aralıkların farkı en çok 1 karodur. Kısa rotada ilk uzaklık rota boyuna
sınırlanır. Keşif girişleri değiştirmez; her kamp yine beş dalganın sahibidir,
boss/yıkım kapısı ve AQ4'ün son kampı yeniden doldurmama kararı korunur.
Klasik haritanın tek kampı aynı spawn hücresinde kalır.

Kayıt v10 değişmez: kamp koordinatları zaten tohumdan yeniden hesaplanır.
Eski kayıt yüklendiğinde kamp yerleri değişir, keşif hücreleri korunur.
Yeni kampın dekor rezervine rastlayan eski kule kendi hücresinde kalır;
dekor o hücreyi bırakır ve kule üstündeki parçalar gizlenir. Para, eşya,
kule kimliği, rune ağacı ve ilerleme bu yer değiştirmeyle değiştirilmez.

**Kasıtlı çalışma zamanı / Python farkı:** Python referansı şeritsizdir;
yanal kaçınma, doğuş geometrisi, kamp dekoru ve hücre hedeflemesi Godot'a
aittir. Godot runtime scale farkı da sürer. Rün mekanikleri, derleyici ve
ortak spec değişmez. Denge sayıları kalibre edilmedi; BA18, eski kuyrukla
ölçüldüğü için yeni akışın denge kabulü agy/Claude yeniden ölçümüne aittir.
GPU/görsel kabul bu başsız görevin dışında host kapısıdır.


### BD / D6 — Golem canı ve temas savunması (08 Kasım, görev kopyası)

**Kullanıcı kararı:** ana ve mini golemler temas eden düşmanlardan hasar alır;
canı bitince erken söner. D1 düşman hareketi, geçiş ve itiş kuralları değişmez;
golem yol engellemez. Temas merkez uzaklığı yumruk menziliyle aynı **0,5 karo**.
Donmuş/sersemlemiş, ölü veya kaçmış düşman temas saldırısı yapmaz.

**Uygulama:** grade taban canı spec'teki **60/75/90/110/135**. Doğuş canı =
`grade.hp × S`; `S = normal düşmanın o dalga/haritadaki max_hp / normal W1/M1 max_hp`.
Pay, gerçek `wave_hp` (hp_curve/table, runtime pace, sandbox override), normal türün
`Enemy.scaled_stats` HP eğrisi ve kampanya çarpanını içerir. Payda spec'in başlangıç
HP'si, başlangıç çarpanı, runtime enemy_hp ve W1/M1 normal tür eğrisidir. Böylece
W1'de sayı grade.hp'dir; sonraki dalga/haritalarda golem anında erimez. Can doğuşta
sabitlenir. Her düşmanın doğuş temas DPS'i = `enemies[kind].contact_dps × S`;
birbirini dengeleyen aynı büyüme ölçeği kalabalık başına dayanıklılığı korur.
Hasar `DPS × dt × (1 − azaltma)`; tür taban DPS'leri tek spec'tedir, denge probuyla ölçülür.

`ModifyIncomingDamage` op'larının en güçlü azaltması geçerlidir (toplanmaz,
[0,1] aralığı). Gerçek HP kaybının her birinde **DAMAGED** kök olayı açılır;
`defense` yuvası saldıran düşmana, son öldürücü temasta da bir kez uygulanır.
Aşılar mevcut derleyicinin taşıyıcı dışı **×0,5** ve kule/düğüm başına **2 sn ICD**
kuralını, olay bütçesini ve kuşak sınırlarını kullanır. Savunma taşıyıcısındaki
`off_carrier_min_icd_s=2`, genel alan ailesinin 0,25 sn istisnasına da en az
2 sn uygular; diğer taşıyıcıların alan ritmi değişmez. Savunmanın eski `coef=0`
değeri, henüz çalışmayan taşıyıcıdan kalmıştı; doğrudan hasarı sıfırlamaması için
**1** oldu (taşıyıcı dışı ×0,5 zaten ayrıca uygulanır). Ana golem erken ölümde
normal **1,5 sn** yeniden çağırma beklemesini kullanır; mini düğümün yaşam+2 sn
ICD'si erken ölümle sıfırlanmaz. Mini savunması yalnız seçilen/derlenen yeteneklerden
gelir; seçili yumruk Taş Deri'yi kendiliğinden kazanmaz. Legion ana golemleri de
aynı savunma yolundadır.

Can barı düşmanın mevcut küçük billboard stili, kısa hasar flaşı malzeme
kopyalarıdır; yeni UI artı veya kaynak model değişikliği yoktur. GPU/görsel
kabul Claude'da açık host kapısıdır.

**Kayıt v10 değişmez:** geçici çağrı state'i kaydedilmez. Tarif, envanter, para
ve dalga mevcut sözleşmeyle geri yüklenir; yeni çağrı tam canla doğar. Devam eden
dalgadan kurtarma dalgayı tekrar oynatır; eski kayıtlar savunma tariflerini korur.

**Python eşleniği:** referans ana ve mini golem canı, temas hasarı, zırh,
saldırana DAMAGED, ICD ve erken ölümü modeller. `World(..., wave=, map_index=)`
ortak HP eğrisini kullanır. Kasıtlı farklar: Python tek boyutlu x mesafesi kullanır;
hücre/şerit geometrisi, kampanya v1 rampı ve Godot runtime pace/sandbox HP override'ı
referansa ait değildir. Varsayılan referans W1/M1, ölçek 1'dir; gerçek oyun
HP/temas oranları ayrı çapraz ölçek probuyla karşılaştırılır.


**D6 ölçümü ve başsız kabul (görev kopyası):** `tools/golem_defense_probe.gd`,
seed 3, klasik harita, 75 sn, dt=0,05; her koşuda 300 doğuş. G1/W1 yalın,
G3/W11 ve G5/W21 Taş Deri→Zehir G4→Buz G2; normal/iri kalabalık, temas DPS'i
kapalı eski davranışla 6 A/B çiftinin tamamı geçti. En düşük ömür oranı
**%76,75 ≥ %70**, en düşük fiziksel golem hasarı korunumu **%94,27 ≥ %75**.
G1 iri koşusunda 8, G3 iri koşusunda 5 erken ölüm görüldü; G3/G5 Taş Deri
**33/35/36/35** kez tetiklendi (eski davranışta 0). Yeni DPS sayıları bu
kapsamda ölçülmüş uygulama sayılarıdır; tüm kampanya/insan oyun testi kabulü değildir.
Ham veri: `tests/artifacts/golem-defense-balance.json`.

Son kaynak: Godot **14.120/14.120**, D6 dosyası **54/54**; Python **281 birim
+ 203 mekanik**, derleyici **2.454/2.454**, aşı modu paritesi **1.473/1.473**,
HP ölçek paritesi **15/15**, standart/kabul monotonluğu **1.612 eklemede 0 ihlal**.
Gerçek sandbox smoke ve layout geçti. GPU/rendered yapılmadı; import yalnız
editör TCP soketi nedeniyle rc=1: görevde tanımlanan açık host kapılarıdır.

### VFX overhaul — görsel sistem ve boyut kuralı (08 Kasım, görev kopyası `work/vfx_overhaul`)

**Uygulama adayı; GPU görsel onayı kullanıcıda.** Bütün savaş VFX'i veri odaklı bir kite taşındı
(`docs/VFX_ARCHITECTURE.md`): `scripts/vfx.gd` aynı API'yi korur; mover'lar ve oyun geri çağrıları aynı zamanda bir
kez çalışır; `combat.gd` değişmedi; durum/kalkan/aura/destek/doğuş/kale görselleri salt-okur `vfx_monitor` ile
çizilir. Kozmetik kapalı / low / ultra ile savaş izi aynıdır (`tests/test_vfx_system.gd`).

**Öneri (karar değil):** AN10 boyut kuralı ×1,6 çizili gövdeye göre yeniden ölçülür. Durum görselleri çizili gövde
+ 0,03 içinde kalır; tek hedef **vuruş** geri bildirimi çizili gövde × 1,75 + 0,03'e kadar büyüyebilir
(`budget.target_extent_scale`; 1,0 eski sıkı sınırdır). Eski "AN10 öncesi tabandan küçük" kontrolü ×1,0 gövdeyi
ölçtüğü için kaldırıldı. Python referansı etkilenmez (VFX yalnız Godot'tadır).
