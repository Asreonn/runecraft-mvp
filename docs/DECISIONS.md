# RuneCraft — current decisions (authoritative)

Last update: 2026-12-14 (append-only dated sections below through 14 Dec; newest: "Oyun testi sonrası kararlar (13–14 Aralık 2026)" at the end).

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
| 12 | **Rune Mechanics v2** (user brief 2026-11-01): unlimited grafts and nested donors stay; numeric power falls with **depth ×0.72** per graft level and with **width**: on one event (or one sub-event slot) grafted contributions of the same effect family are ranked strongest first and scaled **×0.75^rank**, with **no floor**. Host ops are never scaled; utility statuses keep strongest-wins; **activation is separate from power** (hop / pierce / fragment counts, durations, radii never scale). Propagators get one extra generation per authored recipe level (hard cap 8), propagation stops when the event budget is spent, and every target of a propagator receives its payload before nested sub-events run. Details: `RUNE_MECHANICS.md` §5, measurements `archive/reports/mechanics_v2_measure.md`. | decided (brief); implemented in Godot and the Python reference, tested; numbers provisional |
| 13 | **Large world** (user brief 2026-11-01): 64×64 deterministic world (configurable, `data/world_v1.json`), castle near one edge, one long precomputed route (2.6–4.2 × width), 1–2 rivers with bridges, 4–9 plateaus, mountains, forests, explorable side regions and future content points (merchant / chest / event ids). The **classic 22×14 map stays available** (`--world classic`; old v1/v2 saves load on it). | decided (brief); implemented, 300/300 seeds valid |
| 14 | **Enemy entries:** the whole route is precomputed. **BD/D1** places six permanent camps at equal route intervals, first 24 tiles from the castle and last at path[0] (far start). **Exploration never moves an entry.** Enemies under fog are simulated but not drawn. One camp owns five consecutive waves, nearest castle first; **AQ4** ends the map after the final champion (no refill). The earlier fixed 24/34/46/60/76/96 schedule is historical. | implemented; BD/D1 headless acceptance below |
| 15 | **Fog of war v1:** exploration is a data layer (unexplored / explored; "currently visible" reserved) separate from its drawing. Look per the user's feedback: a **flat, opaque, minimal slab** with soft tile-by-tile mist tones; only the **border moves** (edge tiles heave as 2×2 blocks, small cubes bubble up). Unexplored terrain, path, props and content are not drawn at all. Only the **scout wisp** (right-click the ground with nothing selected) and the start area explore; the camera never does. **Towers target only explored cells** (AO7: explicitly confirmed by the user, 2026-11-04). | implemented; decided |
| 16 | **Every graft works** (user, 2026-11-01: "summons can't be grafted … make everything possible, but not too strong"). Nothing is rejected for compatibility any more. **Grafted summons** (Volcano, Golem, Hive, Meteor) arrive as **mini summons** at the event's target: half lifetime, half damage (the donor's own Damage of that ability after depth / carrier falloff), volcano 1 blob, hive 1 beetle, golem without slam; one per graft node at a time (cooldown = life + 2 s, meteor 2 × period). A family the carrier does not natively allow (push on a burn tick, pierce on a tick, chain on stone skin, …) runs **off-carrier**: damage / control numbers ×0.5 and at most once every 2 s per tower and graft node. Measured (Python, no-kill wave): a G5 mini summon on Fire G3 adds +1.5 … +4.6 DPS, 7–21 % of the same rune as a native host. Principle 3 ("the vehicle never travels") now has this one exception. Spec: `graft_everywhere`. | decided by the user; implemented in Godot and the Python reference, compiler parity 714/714, tested |
| 17 | **Faster, more crowded pace** (user, 2026-11-02: "more enemies, faster towers, higher stack requirements, the same balance, more to look at"). In data `scale`: tower attack ×2, power of each attack ×0.40, enemies per wave ×1.5, enemy HP ×0.67. Thresholds ×1.5, except Ice: Ice cold threshold 3 → **4** (the research's 5 broke freeze combos); Electric charge 3 → 5; Poison stacks and Blood intensity ×1.5. Burn, poison and bleed damage per second are compensated. The W01 kind order remains; **AM9 makes every release lane-admitted; AN9 removes the long pack gaps for a continuous army** (see below). Research: `docs/research/scale_v1/REPORT.md`, 1,984 waves. Balance stays close on average (kill rate within 3.8 points), not per setup. Frame rate in the late-game stress test: iGPU 65 → 45 fps (accepted "for now"), NVIDIA 260 → 287 fps. The Python reference does not model `scale`; it is a Godot runtime layer. | decided by the user; implemented; tested |
| 18 | **Economy principle** (user, 2026-11-02): investing in Mana is a strong strategic choice, never a tax required to reach the end. A player without Mana can still build strong setups; a Mana player gives up early combat power for more combinations later. The economy exists to force interesting decisions on the way to the late-game power fantasy, not to block it. Targets: income multiplier versus a no-Mana player of ×1.7 / ×2.1 / ×2.5 for 1 / 2 / 3 Mana investments; a no-Mana player earns roughly 12,000–15,000 mana by wave 25 (first target). Mana marks keep converting other towers' damage, limited by the damage dealt to the marked enemy and by an income budget, with diminishing returns; several Mana grafts never convert the same damage twice. Kills and wave completion pay more, passive income less; early wave calls are never penalised. Measurements use a real purchase flow with a castle that can fall. | decided; in progress (TODO §R) |
| 19 | **Closed and pending mechanics** (user, 2026-11-02): **M02 is cancelled for good** — a frozen death never starts a new root event by itself; chains stay limited by the recipe structure and the event budget (do not ask again). **T02 is closed**: the proposal to lower Poison G5's max stacks (5 → 3) is rejected; the cap keeps its pre-pace base 5, which decision 17's stack scaling (×1.5) makes **8** in data (reconciled in decision 20). **T01 waits**: the old ice numbers are not applied; first measure the real trigger rates and freeze durations of ice combos under the current pace (threshold 4) and M01. **M09 is approved** as infrastructure: field enter/exit events usable by future rune abilities; existing fire/ice/other fields are not rewired to it; no new rune or UI. **Tower class icons**: one Penpot icon per class showing its attack character. **Economy v2 values are kept**: one Mana investment ×1.64 is inside the wanted ×1.5–2 band; three investments need not reach ×2.5; before any new numbers, study net return, lost defence and affordable builds. No new numbers for economy, ice or combat scale without test results. |
| 20 | **Passive decisions and the Poison G5 cap** (user, 2026-11-02, from `docs/research/passive_v2/REPORT.md`). **Echo T3** alternates 5 / 4 attacks (twice in 9); T1 / T2 / T4 / T5 stay 6 / 5 / 4 / 3 (`echo.cycle` in `data/towers_v1.json`). The rhythm is deterministic from the tower's attack count, which saves now store (older saves start at 0, so a load never gives an early Echo). **Echo on damage-over-time** no longer keeps a doubled program for the status' life: burn / poison / bleed store the canonical program, and an Echo application leaves **one** deferred right for the next natural tick (bleed: the next walked tile; fire trail: the next trail's first field delivery). The right lives until that application's own end, is not stacked or extended by another Echo or by refreshes, and ICD / budget rejections use it up; immediate events of the Echo application (threshold, rupture) still repeat at once. **Breaking Point on poison** lowers only the threshold (`stack_threshold`); the stack cap stays the compiled `max_stacks` (cold / charge / bleed unchanged: their cap is their threshold). **Poison G5 max stacks = 8** is kept: decision 17 scaled the base 5 by ×1.5; T02 was the rejected 5 → 3 cut and is not reopened. Threshold and cap are separate numbers: never change both by accident. Tests: `tests/test_passive_v2.gd` (Echo rhythm and save, Echo-DoT acceptance N / E 3 / 4 / 5 → 4 / 5, ten seconds 11 grafts, Breaking Point G1 … G5). | decided by the user; implemented in Godot (the Python reference has no tower passives); tested |
| 21 | **Crafting v3: graft ONE chosen donor ability** (user, 2026-11-02; design `docs/CRAFTING_V3.md`, implementation notes in the section "Crafting v3 — tek seçilmiş donör yeteneği" below). A new graft node carries `pick` (recipe `donor<grade>:<ability>`); only that ability's export and its own branch travel. **Legacy rule:** pickless nodes (v1–v4 saves) keep their all-ability export where they already are, but never enter a new graft that way: every new graft carries a pick (callers without a picker, i.e. bots / dev sessions / tests, get the donor's highest open ability), and inside the picked branch every pickless node returns to the inventory with its subtree, like an unpicked branch. Returns are checked against inventory capacity and the whole graft is refused atomically when they do not fit. Fees, 0.72 and every number are unchanged; measured difference against the legacy graft in `docs/research/crafting_v3/REPORT.md` (same fee, less power per graft). Save v5. | decided by the user; implemented in Godot and Python (parity 2185 legacy + 171 picked + 29 field); tested |

> **Navigation:** Numbers in table rows 1–21 are amended by dated sections below (AP, BA18, RuneKit vNext, VN3, Gameplay V2/Model A, Run v3) — latest section wins. Rows are kept as originally decided.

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
`archive/reports/mana_economy.md` has the details and the placement comparison.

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

- ~~**Recipe width × Mana siphon:** 1 → 64 Mana donors on one Fire hit gave 7 → 940 mana per hit.~~ **Resolved by decision 12** (width ×0.75^rank applies to Mana siphon): 64 donors now give **8.5×** one donor's siphon per hit in the reference (v1: 261×), `archive/reports/mechanics_v2_measure.md`. The per-tower total Mana cap is no longer needed.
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
tam rapor `docs/archive/reports/enemy_lanes.md`. Bu, her kule kombinasyonunun dengesi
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
kombinasyonunun aynı kazanma oranı anlamına gelmez. Ölçümler `docs/archive/reports/camps_vfx.md` içindedir.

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
> **SUPERSEDED — 13 Aralık 2026:** VFX V4 (`docs/design/vfx/VFX_V4.md`) bu bölümün sprite/flipbook/paket/`vfx_styles_v1` hattını kaldırdı; yalnız tarih.

**Uygulama adayı; GPU görsel onayı kullanıcıda.** Bütün savaş VFX'i veri odaklı bir kite taşındı
(`docs/VFX_ARCHITECTURE.md`): `scripts/vfx.gd` aynı API'yi korur; mover'lar ve oyun geri çağrıları aynı zamanda bir
kez çalışır; `combat.gd` değişmedi; durum/kalkan/aura/destek/doğuş/kale görselleri salt-okur `vfx_monitor` ile
çizilir. Kozmetik kapalı / low / ultra ile savaş izi aynıdır (`tests/test_vfx_system.gd`).

**Öneri (karar değil):** AN10 boyut kuralı ×1,6 çizili gövdeye göre yeniden ölçülür. Durum görselleri çizili gövde
+ 0,03 içinde kalır; tek hedef **vuruş** geri bildirimi çizili gövde × 1,75 + 0,03'e kadar büyüyebilir
(`budget.target_extent_scale`; 1,0 eski sıkı sınırdır). Eski "AN10 öncesi tabandan küçük" kontrolü ×1,0 gövdeyi
ölçtüğü için kaldırıldı. Python referansı etkilenmez (VFX yalnız Godot'tadır).

### BE / M01, M06, M07 — meteor ve tetik sıklığı (09 Kasım, c2 görev kopyası)

**Kullanıcının istediği genel denge kuralı uygulandı; katsayı kalibrasyonu provisional.**
`coefficients.graft_event_power.mode = all_payload`, mevcut `carriers.*.coef` değerini
yalnız anlık Damage yerine bütün aşı yükünün mevcut damage/control sınıfı sayılarına bir kez uygular.
Alanların native hasarı, çağrı saldırıları, DoT, kontrol gücü ve yayıcı power/frac aynı yolu kullanır.
Bu, mevcut taşıyıcı katsayılarını beklenen tetik sıklığı ağırlığı olarak seçen modeldir;
dinamik `1/sqrt(gerçekleşen sekme)` hesabı değildir. Örneğin RETARGET 0,6,
DOT_TICK 0,45, FIELD 0,3; ters kareleri 2,78 / 4,94 / 11,11 beklenen olay ağırlığına denktir.
Bu sayılar yeni ölçülmüş tetik tahminleri veya kesin denge onayı değildir. Ana rünlerin sayıları,
grade büyümesi, adet/süre/yarıçap, derinlik/genişlik ve mevcut ICD değerleri değiştirilmedi.
Seçim önizlemesi gerçek alıcı tarif üzerinden grade/genişlik/kutsama dahil derlenir; yeni açıklama metni yoktur.

**M06 bulgusu:** beş elektrik sekmesinde bir mini meteor çağrısı + dört node ICD reddi;
Meteor G3 ICD'si 3×2=6 sn. Karar 16'daki düğüm başına tek aktif çağrı ve ICD korunur.
Her sekmede ayrı meteor aktörü üretmek bu kuralın ayrıca değiştirilmesini gerektirir;
bu görev bunu gizlice kaldırmaz. Seçili çağrının ayrıca mevcut anlık graft yükü vardır
(`picked_plus_hit`); çağrı kapalıyken bu yükün çalışması mevcut crafting sözleşmesidir.
Bütçe yokken çağrı üretimi, kota reddinde boşa ICD tüketimi ve gecikmeli çağrıda olay gücünün
kaybolması düzeltildi. Mini, tetikleyici `ctx.power` değerini saklar; Godot pace ve sekme
düşüşü artık gecikmeli saldırıda da korunur. Rün/owner temizlenince eski meteor/lav geri çağrısı hasar vermez.
Hedefsiz çağrı da bir uygulama öder; kota reddi kabul edilmiş aşı sayılmaz.

**M01 yalnız görüntü:** `meteor_rock_v2` yeni VOX/GLB ve hash makbuzudur; eski kaynaklar durur.
Kayanın 12³ voxel şekli, paleti ve 0,04 ölçeği korunur; kuyruk işleminin örttüğü taş geri kazanılır.
Kuyruk bağımsız ateş şeridi + mevcut ortak parçacık batch'idir (`vfx_styles_v1.movers.meteor`).
Uçuş süresi/varış callback'i değişmez. GPU/kullanıcı görünüş kabulü Claude'a aittir.

Godot/Python aynı derleyici ve çağrı gücü/bütçe kurallarını kullanır. Mevcut bilinçli farklar sürer:
Godot hücre/rota/şerit hedeflemesi ve runtime pace; Python 1B sürekli hedefleme ve pace'siz referans.
Python owner temizleme API'si test içindir; normal referans kuleleri rün sökmez/satılmaz.
Save v10 ve eşya/para biçimi değişmez; aktif çağrılar zaten kaydedilmez.
Ölçüm kapsamı ve GPU kontrol listesi: `research/meteor_graft/README.md`.

## Rune Kit vNext — mekanik motoru, denge modeli, Geliştirici Modu (09 Kasım, Claude)

**Kullanıcı kararı (iki belge: `RUNECRAFT_RUNE_KIT_VNEXT.md`, `RUNECRAFT_ONE_SHOT_OVERHAUL_PROMPT.md`); uygulandı.
Bu bölüm daha eski graft/denge kararlarının (karar 16 mini çağrı, taşıyıcı dışı ICD, M07 olay ağırlığı, genişlik/derinlik
çarpanları, bütçe/kuşak/alan sınırları) önüne geçer.** Ayrıntı ve ölçümler: `docs/RUNE_VNEXT_IMPLEMENTATION_REPORT.md`.

- **65 yetenek veri olarak:** 13 rün × G1–G5, her grade ayrı fiil (`runes.*.abilities[].vnext`, `graft`). Kaynak
  `tools/vnext/build_spec.py` (bütçe tabloları + tanımlar) → tek mekanik dosyası `data/rune_mechanics_v1.json`
  (`version 2`, `coefficients.model = "vnext"`, yeni `vnext` bölümü). Dosya adı geriye uyumluluk için korundu.
- **Aşı = seçilmiş fiil + alt ağaç.** `graft.mode = add` yeni etki ekler (element `@element` ile ev sahibinden);
  `transform` ev sahibinin mevcut DoT/işaret durumunu değiştirir (Yığılma, Yoğunluk, Bulaşma, Dirençli Toksin, İyileşme
  Baskısı, Açık Yara, Yırtılma, Mana Yankısı, Kristalleşme). Ev sahibinde durum yoksa `imprint` (3 sn, hasarsız taşıyıcı;
  sahibinin o hedefe hasarı yığın/yoğunluk başına +%8) ya da mana için küçük işaret oluşur. `summon_patch`: ev sahibinde
  aynı tür çağrı varsa (golem/volkan/kovan) mekanik o çağrıya eklenir. Seçimsiz eski verici, açık her yeteneğini ayrı
  seçim gibi taşır (eski paket; kayıtlar bozulmaz). Rün çifti kodu yok.
- **Güç modeli (tek yer):** her aşı düğümü için derlemede N (ev sahibi yuvasının 6 sn tetik hızı × fiilin temas sayısı) ve
  N0 (aynı fiilin doğal bağlamı) hesaplanır; R = max(1, N/N0); temas başına hasar × R^-0,45 × 0,9^(d−1) × Q,
  Q = 1 + 0,15·max(0, kök grade − verici grade) (BA18 ev sahibi grade terimi Q'ya taşındı); ekonomi R^-0,70. Çalışırken
  düğümün son 6 sn'deki gerçek temasları projeksiyonu aşarsa ek (R_gerçek/R_proj)^-0,45 uygulanır; planlanmış
  patlamalar (meteor) planlandığı anda sayılır. Sayı, süre, yarıçap, çağrı ömrü hiç ölçeklenmez. Dönüştürücü yığınlama
  F = (yeni tavan/eski)/hızlanma ise ev sahibi dps × F^-0,45 (spec örneği: Yanma+Yığılma 4,15b → 2,19b).
- **Kaldırılan oyun sınırları:** kök olay başına 16 uygulama, kule başına 8 alan, yayılım kuşağı tavanı, taşıyıcı dışı
  ICD/×0,5, mini çağrı ICD/×0,5 güç/×0,5 ömür/tek top/tek böcek/slam yok, meteor ×2 periyot, kovan üreme tavanı (2),
  durumun yalnız ilk tikte yayılması, sersemletme ICD'si. `budgets.*` anahtarları çalışma zamanında sınırsız değere
  çekilir (eserler ve alan üyeliği aynı API'yi kullanmaya devam eder). Döngü önleme = **soy (lineage)**: tetikleyici düğüm
  kendi soyunda yeniden çalışmaz; doğal sonraki olaylar (tik, birim saldırısı, alan tiki, ölüm) yeni soy başlatır.
  Aynı kaynağın aynı hücredeki alanı aynı mantıksal alan sayılır (yenilenir, `field.merged` sayılır).
- **Durum motoru:** yanma/zehir/kanama/imprint tek genel kayıt: yığın başına zamanlayıcı, tavan + `extra_max_stacks`,
  yığın başına tik hızlanması (`accel`), tavanda: tek yığın yenilenir / `persist` en eskiyi yeniler / yoksa harcanır;
  yoğunluk ayrı eksen (`int`, tik ya da karo başına); eşik/yırtılma/bulaşma/yara uzatma parametre. Tik yaşlanmadan önce
  atılır (4 sn yanma = 4 tik). Ölüm atfı: öldüren tik ya da öldüren olayın uyguladığı durum (`source_effect`).
- **Kontrol doygunluğu:** donma/sersemletme/tutma hedefte direnç biriktirir (`vnext.control`); olay asla reddedilmez.
- **Yeni aileler:** Fork, Line, Wave, Ring, Replay, Volley, Relay, MeteorFall, Aura (yayıcı), OnDeath, OnKill, Link, Guard
  (yük); her yayıcıda `every`/`every_scope` sayacı, `scale`, `native`. Gecikmeli oyun olayları `combat.schedule` ile
  simülasyon zamanında; VFX yalnız görüntü (meteor görsel bütçesi 48, birim modeli bütçesi 160 — üstü mantıkta tam).
- **Doğal yerel ölçek:** DoT tik alt olayları artık kulenin olay gücüyle (`pace.hit_damage` × sınıf) çalışır; tikin kendi
  hasarı değişmedi (tik dalına aşılanan meteor, isabete aşılananla aynı güçte vurur).
- **Kayıt v11:** biçim aynı; v1–v10 yüklenir, `vnext_migration` raporu ve oyuncu mesajı; diskten yüklenen eski kayıt bir
  kez `*.pre_v11.json` olarak yedeklenir.
- **Geliştirici Modu:** Ayarlar → Geliştirici Modu (yerel tercih) → Geliştirici Test Haritası (`scripts/dev/`,
  `ui/dev_lab.gd`). Kampanya dalga arasında park edilir (bellek + `user://runecraft_dev_parked_run.json`), çıkışta
  aynen geri gelir; harita sandbox, sınırsız cüzdan, kayıt kapalı. Dalga laboratuvarı gerçek `wave_schedule`/`wave_hp`
  ile "Map M / Camp C / Wave N" üretir. Geliştirici araç metinleri yalnız İngilizce ve `ui/dev_lab.gd` içinde merkezi.
- **Python:** derleyici ikizi tam (eşleşme 2.683 + 204 + 29 tarif). `sim.py` çalışma zamanı portu ayrı (agy, Claude
  inceler); kalan farklar raporda.
- **Bilinen açıklar:** 18 yeni yeteneğin kendi glifi Penpot'ta yok (Penpot sunucusu kapalıydı) → `ui/skin.gd`
  aile içindeki en yakın Penpot glifini gösterir; denge sayıları prototip (bkz. rapor, ölçümler).
- **Denge ölçümü (10 Kas):** `tools/vnext/balance_sims.gd` gerçek oyunda koşar: ana harita, rota boyunca sis açık,
  sandbox kale, yolun girişinden 12 karo sonra TEK kule; DPS kulenin ilk menzil temasından son düşmanın menzili geçmesine
  kadar (çatışma süresi) ölçülür; "kaçak" = tek kuleyi geçen düşman. Mermi/meteor hareketi VFX taşıyıcısında olduğundan
  başsız koşu `vfx._process(dt)` çağırır. 26 yapı × 10 senaryo + 3 ekonomi kolu = 263 simülasyon
  (`docs/research/vnext_balance/BALANCE_SIMS.md`, `python3 tools/vnext/balance_report.py`).
- **Ayar (10 Kas, ölçüme göre, yalnız `build_spec.py`):** Ateş G3 tek başına baskındı → yanma/iz dps G3 6,5/2,0,
  G4 14/4, G5 30/9 (bütçe içine); Elektrik G3 isabet 16 → 20 (G3'te geride kalıyordu); Mana gelir tavanı
  G1–G5 3/5/10/19/22, sifon G4 0,42 / G5 0,45 → ekonomi kolu Mana G4 1,43×, G5 1,67× (hedef 1,5–2×; G4 hedefin
  biraz altında, bilerek bırakıldı: G4 kulesi hasarını da veriyor).
- **Meteor/volkan (10 Kas, ölçüme göre):** 280 manalık yerli meteor3/volkan3 kalabalıkta 200 manalık ateş3'ün üçte biri
  kadardı. Meteor çağrı aralığı G3–G5 2,0/1,8/1,6 sn (eski 3,0/2,9/2,8), isabet G4 60 / G5 110; volkan lav hasarı ×1,6
  (G1–G5 25/32/33/51/80). Aşılanmış meteor düşüşü (MeteorFall) artık yerli meteor gibi hedefin 0,9 × gecikme sonraki
  yerine nişan alır (Godot + Python, Python 1-B ekseninde) ve yayılma mesafesi Python ikiziyle aynı kural:
  1–2 meteorda spread/2, sonra spread/2 halkalar (Godot eskiden tam spread kullanıyordu → 2'li Meteor Yağmuru tek
  hedefi hiç vurmuyordu: 0,6 > r 0,45). Sonuç: meteor3 kalabalık 11,8 → 15,0, volkan3 9,0 → 14,5, ateş3+Meteor Yağmuru
  (1.440 mana) tek boss 10,8 → 23,0, kalabalık 44,4 → 62,5. Pahalı meteor aşıları mana başına hâlâ ateş5/zehir5'in
  altında (açık denge sorusu, bkz. rapor).
- **Test önbelleği:** `tests/python/test_graft_modes.py` Godot dökümünü yalnız tarif listesi + spec/derleyici
  (`rune_lib.gd`) dökümden eski değilse yeniden kullanır (eski döküm, spec değişince 63 sahte eşleşmezlik veriyordu).

## VN3 — Kule gövdeleri V2, unlock, ortak kalite roll'u (18 Kasım, Claude)

Kaynak: kullanıcının VN3 görevi + `docs/design/vn3/*_V2.md`; plan ve kararlar `docs/design/vn3/VN3_PLAN.md` (K1–K8).

- **Gövde = kulenin kimliği** (`data/tower_bodies_v2.json`, `scripts/bodies.gd`): 14 gövde, sabit nadirlik, G1–G5
  gövdeye özel hasar/APS çarpanları; G yalnız sayıları büyütür. Temel atış rünsüz de vardır.
- **Tek zamanlayıcı, ayrı kredi (K1):** gövde vuruşu `src.body`, rün olayı `src.rune` olarak aynı saldırıda ayrı yük;
  rün hasarı gövdeyle çarpılmaz. Periyot = (rün attack_s / 1,5) / gövde APS. Çağırıcı rünler kendi teslimatını korur.
- **Destek ayrı (K3):** İşaretçi'nin "lit" işareti ve Rezonans aurası `support.<tid>` sayılır, kendi hasarına eklenmez.
- **Runtime-only:** gövdeler Godot çalışma zamanındadır; Python referans simülatörü rün mekaniğinin referansı olarak
  gövdesiz kalır (nötr kule = `body_id ""`, denge simleri bununla VN2 tabanıyla kıyaslanabilir).
- **Unlock (K6/K7):** `data/unlocks_v1.json` + `scripts/unlocks.gd`; yeni koşu Ateş/Su/Elektrik/Buz, 1 aşı katmanı,
  eser yok, Legendary gövde yok. Tüm üreticiler filtreden geçer; kilit yalnız yeni içeriği keser. VN3 öncesi kayıtlar
  her şey açık yüklenir. Lütuf Ağacı ilerleme ekonomisi tasarlanmadı.
- **Kayıt v12 (K5):** sınıf→gövde haritası, eski rarity derecesi → G, pasifler mağaza fiyatıyla Mana Taşı iadesi.
- **Ortak kalite roll'u:** `rules/python/quality.py` referans, `scripts/quality.gd` port (tablo+fiyat paritesi testli),
  sayılar `data/quality_v1.json` (provisional). MC: Kumarbaz gövde paketleri provisional sayılarla oyuncu lehine →
  kalibrasyon VN3-4b'de.
- **Görseller ertelendi (kullanıcı, 18 Kas):** prosedürel gövde modelleri reddedildi; gövdeler geçici olarak standart
  kuleyi kullanır.
- **V1 tüccar taş kotası (VN3-2b sonrası):** gövde tekleri yerli gövde fiyatıyla (`game.body_price`, nadirlik ×
  derece) satıldığından, eski "yeni ziyaretin taş kotası eski ziyarete birebir eşit" kuralı yalnız ulaşılabilir
  olduğunda geçerli (sabit tekler kotayı aşıyorsa paketler ≥ 1 taşta kalır). V1 tüccar mantığı V2 tüccarlarla
  (`scripts/merchant_offers.gd`) değişecek; testler bu sınırla güncellendi.
- **Yapılar, kamplar, tüccar tezgâhları (VN3-6b, 19 Kas):** kullanıcı referans setine göre `assets/props/v2/`
  kompozisyonları; yapı/kamp parçası/tezgâh çevresindeki 3×3 hücrede büyük dekor da kaldırılır
  (`clear_decor`) → hiçbir model suya, kendi karesi dışına ya da dekora değmez (`test_vn3_structure_clearance`).
- **Tüccar V2 yalnız yeni koşularda (VN3-4, 19 Kas):** `merchants.v2` bayrağı yeni koşuda açılır ve kayıtta
  saklanır; bayraksız kayıtlar ile dondurulmuş fikstürler V1 tüccarda kalır (`layout_v2` ile aynı yaklaşım; test
  koşucusu `fresh_merchants_v2`). V2 tüccar, ikon/tezgâh/yenileme süresi için türünün V1 arketipini kullanır
  (Rün Taciri → runesmith, Kule Mimarı → tower_smith, Kumarbaz → pack_trader); **Eser Sahafı = V1 eser satıcısı
  değişmeden** (bir eser satar, sonra gider). V2 tekleri Mana Taşı ile satılır (V1 rün teki mana ile kalır). Paket
  içeriği teklifin kendi tohumundan açılır; kumar boş çıkarsa ödeme alınır, ürün ve emanet yoktur; zar sonucu
  doğrudan çanta/cephaneliğe girer. Kaleye en fazla iki tüccar, tür başına bir. Kalede yenilenen V2 tüccar
  satılmamış eski teklifleri taşımaz, yeni tohumla tam stok açar. Rün paketi ikonu Penpot'ta yok → şimdilik mana glifi.
- **Hasar defteri (VN3-5c/5d):** yalnız gösterim; `combat.deal`'in zaten saydığı uygulamayı kaydeder. Kuleler haritalar
  arası taşınmadığından (kimlikler yeniden başlar) harita geçişinde koşu satırları kuleye bağlı olmayan `past`
  toplamına katlanır; panel yalnız haritadaki kuleleri listeler.
- **Gövde modeli görünümü (VN3-6a):** simülasyon `SIM_RUNE_Y` ile aynı kalır; yalnız görünen rün yüksekliği ve
  mermi çıkış noktası gövdenin yuvasından (`bodies_meta.json` `rune_y`) okunur.
- **Kulenin kendi vuruşu yok (kullanıcı, 19 Kas — VN3 K1'i değiştirir):** "kulelerin base vuruşları olmamalı, rün vuruşu
  olacak sadece ama rün vuruşuna çarpan olacak". Rünsüz kule saldırmaz; rünlü kulede yalnız rün vurur. Gövdenin hasar
  değeri rün vuruşuna çarpan olur: `rune_mult = 1 + 0,5 × (gövde hasarı / 9) × (1 + 0,25 × (G − 1))`
  (`data/tower_bodies_v2.json` `rune_power`; Avcı G1 ×1,5 / G5 ×2,0, Cellat G5 ×2,6). **Geçici:** aynı grade'de eski
  toplamı yaklaşık korur (eski gövde vuruşu rün vuruşunun ~yarısıydı); oyunda ölçülecek. Saldırı hızı (APS) ve 14
  mekanik rün saldırısını şekillendirmeye devam eder; mermi/ışın rünleri gövdenin ritmiyle atar, diğer rün türleri kendi
  teslimatlarıyla aynı çarpanı `tower.power_mult()` üzerinden alır. Gövde kaynağı (`src.body`) artık hasar üretmez.
  **20 Kas (araştırma B2):** yanma/zehir/kanama tikleri de aynı `rune_mult` ile ölçeklenir (`combat.dot_body_mult`;
  eski sınıf kuleleri ×1). Yalnız Godot: Python referansında gövde yoktur.
- **Yayıcı aşılar ve taşınan etki (20 Kas, araştırma G1–G4):** kendi yükü olmayan alt olaylar (durum uygulama, işaret,
  sersemletme, eşik boşalması, dondurma, kanama adımı, itme) tetikleyen etkiyi taşır (`host_ctx`) — üstlerindeki
  zincir/delme/dalga/halka o etkiyi yayar; statü-yalnız alan (aşılanmış buz halkası) kendi soğutmasını korur. Ölümcül
  DoT tiki tik aşılarını yine çalıştırır (cesede yük yok). Hasarsız olaydaki Mana Emme her tetiklenişte taban gelir
  verir: emme × Mana rününün o dereceki vuruşu, olağan saniyelik gelir bütçesinden (kullanıcı: "mana gibi şeylerin
  base'i olsun"). Link bu olaylarda yansıtacak hasar olmadığından etkinin kendisini (itme, yavaşlatma, sersemletme)
  en yakın bağlı düşmana aktarır (kullanıcı, 20 Kas: "hasar değil CC'yi de aktarabilir"). Destek düşmanının durum kısaltması yığınlı DoT'ların
  yığın zamanlayıcılarını da kısaltır. Godot + Python birlikte.
- **Duraklatma sahipliği (19 Kas):** oyuncunun duraklatması ile modalların (menü, yapı kararı) duraklatmaları ayrı
  tutulur (`game.set_menu_pause(on, owner)`); bir modal kapanınca diğerinin arkasında oyun sürmez. Kullanıcının
  "3× hızda 15. dalgayı durduramadım" bildirimi üzerine (15. dalga bir kampın son dalgası, ardından yapı kararı açılır).
- **Destek düşmanları arkada (19 Kas):** "supportlar ana enemylerin arkasında olmalı" → v2 ordu dizilişinde destek ve
  büyücüler sona alınır (diğerlerinin sırası korunur, şampiyon önde), destek hızı 1,05 → 0,95 (normalden yavaş).
- **Kalıcı hesap ve KRP (F2/F3, 20 Kas):** kalıcı para Kutsal Rün Parçası (KRP; kod `hrp`) koşu kaydında değil ayrı
  hesap dosyasında tutulur (`user://runecraft_account.json`, `scripts/meta/account.gd`): her değişiklik tekil işlem
  kimlikli deftere yazılır ve anında atomik kaydedilir (tmp → bak → rename), cüzdan defterden hesaplanır. Ölüm,
  kapanış, eski kaydı yükleme veya dalga tekrarı kazanılmış KRP'yi silmez ve tekrar ödemez. `--script` süreçleri ve
  Developer Test Map bellek/sandbox hesabı kullanır. Ödüller (`scripts/meta/meta_rewards.gd`, tablolar
  `data/meta/meta_rules_v1.json`): kamp bossu (harita tablosu, hesabın ilk bossu garanti, 3 boşta sonra pity, Hücum ×2
  alanı) ve beş POI'de yapının seçeneklerine **eklenen** KRP kartı (POI pity; görülen kartı reddetmek kaçırma değil).
  Meta ekonomisi yalnız Godot'ta (savaş kuralı değil, Python referansı yok). Godot test koşucusu ödülleri kapalı başlatır
  (dondurulmuş yapı fixture'ları seçenek sayar); `tests/test_meta_account.gd` açar.
- **Merkezi önkoşul kuralı (20 Kas):** Lütuf önkoşulları tek kuralla değerlendirilir (`policy.channel`): geliştirmede
  uygulanmamış ara önkoşul loglanarak atlanır (kalıcı sahiplik yazmaz, bedel düşmez), release'te tam denetlenir;
  geliştirici katmanı hazır düğümü yalnız oturumda açar, hesaba yazmaz; `planned` düğüm hiçbir yoldan satılmaz.
  G4/G5 KRP + hesap geneli deneyim şartıyla açılır (`grade_gates`), belirli aile/gövde satın alma şartı yok.
- **İngilizce kod adları (20 Kas, proje geneli):** kod, değişken, JSON anahtarı, kimlik ve tag'ler İngilizce;
  oyuncuya görünen metin EN/TR yerelleştirmesinden.
- **Ana menü (20 Kas):** oyun `ui/meta_menu.tscn` ile açılır (Devam Et / Yeni Koşu / Hesap ve Profil / Çıkış); oyun
  içi menüde "Ana menü" (arada kaydeder). Düzen geçicidir, Penpot exportlarından kurulu; tasarlanmış meta ekranları UI
  kitinden sonra. `--seed/--world/--econ/--demo` argümanlı başlatmalar menüyü atlar.
- **Lütuf → kilitler (F4, 20 Kas):** yeni koşunun kilit anlık görüntüsü hesaptan kurulur (`Unlocks.from_account`:
  `data/unlocks_v1.json` başlangıcı + sahip olunan her Lütuf düğümünün registry `effect_id`'si). Başlangıç: 4 aile,
  4 gövde, rün/gövde G1–G3, rare/epic gövde, aşı derinliği 1, eser yok. Tavanlar içeriğin **üretildiği** yerde uygulanır
  (teklif, paket, zar, ödül, birleştirme, gövde yükseltme); koşunun zaten sahip olduğu üst grade eşyalar çalışmaya devam
  eder. Eser: DA01 sıradan havuz + DA02–DA08 yuva + DA14–16 rarity; Eser Sahafı DM08 ister. Satın alma koşu dışında
  (ana menü → Lütuf Ağacı); süren/kayıtlı koşu kendi anlık görüntüsünü korur. F4 öncesi anlık görüntüler ve eski
  kayıtlar açık yüklenir; Developer Mode ve araç/test süreçleri her şeyi açar.
- **Rarity / grade gösterimi (20 Kas, kullanıcı):** rarity renkle (rarity renk merdiveni eşyanın ışığı/çerçevesi),
  grade eşyanın altındaki boncuk sayısıyla gösterilir; grade için renk kullanılmaz. Kemik taş önerisi (B) düştü.
- **Koşu sonu akışı (F5, 20 Kas):** kale düşünce ekranı karartmayan koşu sonu paneli açılır (harita/dalga, bu koşunun
  KRP'si boss/yapı ayrımıyla, kamp bossları); Ana menü / Yeni Koşu / Tekrar Oyna (aynı tohum, yeni koşu kimliği →
  ödüller yeni koşuya ait). Görünüm geçici; tasarım UI kitinden (Penpot sayfa 14).

- **Uzmanlık motoru (F6, 20 Kas):** `scripts/meta/spec_web.gd`. Profil = yemin + aktif düğümler (ekleme sırası) +
  planlanan (hayalet) rota. GDD §5.2 denetimi: kullanılan puan ≤ kapasite ≤ 48 (seçili köken bedelsiz), her aktif düğüm
  kökene aktif düğümlerle bağlı (atlama yok), keşif kapıları (merkezi muafiyet kuralı), hibrit "+" iki ucu aktif,
  dışlayıcı grupta en fazla bir. Ek kural: **etkisi oyunda olmayan düğüm aktif edilemez, yalnız planlanır**
  (`meta_rules_v1.json` → `spec.ready_effects`; F7 her etkiyi testi geçince ekler). Geçersiz profil `needs_review` olur,
  koşu son geçerli build'i kullanır, onarım ücretsiz ve hiçbir şey eklemez; yemin değişince düğüm silinmez. Koşu başında
  build `unlocks.spec_build` ile kayda sabitlenir.
- **Hedefleme politikası (F7, 20 Kas; Lütuf DT15 → `unlock.flag:targeting_policies`):** kule başına önde / arkada /
  en güçlü / en zayıf (`scripts/targeting.gd`, Python ikizi `sim.choose_target`). Hedef menzilde kaldıkça korunur
  (yapışkan); yalnız YENİ hedef seçimi politikaya uyar. Çok hedefli şekiller (volley/nova/split) ve çağrı yerleşimi yol
  sırasını korur. DT15 yoksa her kule "önde" (eski kural). Politika kule kaydına yazılır (`policy`, yoksa "önde").
  Geçici arayüz: kule kartında dördüncü düğme (tıkla: sonraki kural; U06 sağ tık: koşu varsayılanı; U11 Shift: tüm
  kuleler); tasarım Penpot kitinden gelecek.
- **İlk uzmanlık efektleri (F7 1. parti, 20 Kas):** U06 koşu varsayılanı (yeni kulelere), U09 iki hat (kaleye ≤4 karo
  "önde", diğerleri "arkada"), U11 toplu değişim (yapım evresinde bir kez), UT01 Saha Planı (koşunun ilk kulesi
  menzildeki bossu alır; ilk kule `campaign.run.first_tower_tid`), UT13 İlk Tehdit (dalganın ilk görülen elitine —
  boss + kalkanlı/büyücü/destek, `Targeting.ELITE_KINDS` — menzilindeki kuleler 2 sn odaklanır, dalgada bir kez), UT06
  Uzun Nişan (hedefi ölen/kaçan mermi bir kez menzildeki yeni hedefe uçar), UT10 Boş Atış Yok (vuruş anında menzil
  dışında kalacak hedef yerine kalan bir hedef). Etkiler savaş sayaçlarında görünür (`target.*`). UT06/UT10 yalnız
  Godot: Python 1-B simülatörde mermi uçuşu yok (bilinçli fark). Yüklenen koşu Uzmanlık etkilerini kayıttaki build'den
  yeniden kurar (`save_system.restore` → `spec_fx`).
- **Elektrik zinciri uzmanlıkları (F7 2. parti, 20 Kas):** yalnız kulenin kendi zincirinde (etkileşim sekmelerinde değil),
  Godot `combat.chain_mods` / `_chain_pick` = Python `chain_mods` / `chain_pick`. UE06 +1 sekme ×0,9; UE07 −1 sekme
  (en az 1), sekme düşüşü +0,10 (tavan 1,0); UE10 +2 sekme, 2. sekmeden sonra her sekme −%15; UE02 ilk sekme ×1,10;
  UE01 2. sekmeden itibaren kulenin son 1,5 sn'de vurmadığı düşman önce (yoksa en yakın); UE05 pencere 3 sn ve 1.
  sekmeden itibaren; UE03 son 0,5 sn'de bu kulenin zincirlediği düşmana sekme yok; UE04 hedef yoksa zincir başına bir kez
  ×1,5 menzilli köprü araması; UE08 zincir yuvasındaki aşılar zincir başına bir kez (ilk sekmede) ×1,25, taşınan yük
  sekmeye devam eder. Kule başına "son vuruş / son zincir" belleği `combat.hit_memory` / `chain_memory` (yalnız ilgili
  düğüm aktifken yazılır). Uzmanlık yokken zincir birebir eskisi gibi (sekme gücü yalnız düğüm değiştirirse 1,0 ile sınırlanır).
- **Ateş uzmanlıkları (F7 3. parti, 20 Kas; Godot `combat._burn_fx` / `_fire_hit_mult` / `_fire_death` = Python
  `burn_fx` / `fire_hit_mult` / `fire_death`):** UF05 5 sn yanmamış hedefe ilk yanma ×1,4 süre; UF02 yanan hedefe ateş
  vuruşu ×1,15 ve o olayın yanması mevcut yanmayı tazelemez; UF03 iki kulenin yanmasından dps'i güçlü olan kalır
  (zayıf yeni yanma düşer, güçlüsü eskiyi siler); UF04 süresi biten Ateş İzi parçası aynı yerde 1,5 sn kül bırakır
  (izin dps'inin %30'u; kül kül bırakmaz); UF07 yanarken ölen düşman 1 karo/2 sn kül tacı bırakır, içindeki düşmanlar
  ×1,10 ateş hasarı alır, taç içindeki ölüm yeni taç bırakmaz; UF09 kule 3 sn'de 4 yeni tutuşturma yaparsa sonraki iz
  parçası ×1,5 geniş (6 sn bekleme); UF10 yanmayla ölüm 1 karo/2 sn kül alanı (öldüren yanmanın dps'inin %40'ı), bedeli
  hedef başına ilk doğrudan ateş vuruşu ×0,8; UF01 alandaki yanan düşmana 2 sn ısı işareti, sonraki ateş vuruşu ×1,10
  (hedef başına 4 sn'de bir; "alana girme" alan tikinde ölçülür). Vuruş çarpanları yalnız Damage yükünde (DoT tikinde
  değil). Python izi zamanla, Godot mesafeyle bırakır (önceki bilinçli fark); kül/taç alan türleri `ash` / `ash_crown`.
- **Uzmanlık Ağı düzeni (20 Kas, kullanıcı: "PoE2 gibi düzgün, sistemsel kötü bağları düzelt; uygun gördüğünü uygula"):**
  konumlar artık veride (`data/meta/specialization_layout_v1.json`, üretici `tools/meta/spec_layout.py`, deterministik):
  sektör kamaları, merkezden halka halka dallar, kesişmeyi azaltan kardeş sırası, sektörler arası bağlar ve hibritler dış
  köprü halkasında (radyal çıkış + yay). Yapısal sorun: 24 hibrit 19 sektör çiftini bağlıyordu, halkada en fazla 10 komşu
  çift olur. Kural: **hibrit yalnız komşu iki sektörü bağlar**; sıra Ateş–Buz–Zehir–Yapılar–Tüccar–Eser–Kule–Crafting–
  Elektrik–Su; 10 hibrit, temasını taşıyan sektör korunarak yeniden bağlandı (GDD v1.2 satırları, eski önkoşullar
  `revisions.HYBRIDS_V12`; ad değişenler: UX10 Sur Emaneti (UT09 ile çakışmasın diye), UX13 Buhar Topçusu, UX14 Kırağı Damarı, UX19 Salgın Avcısı).
  Sonuç: uzak hibrit 11 → 0, düz bağ kesişmesi 284 → 17. Hibritlerin hepsi `planned` (etkisi yok), oynanış değişmedi.
- **Zehir uzmanlıkları (F7 4. parti, 20 Kas; Godot `combat._poison_death` / `_poison_mark` + `_dot_tick` /
  `_apply_dot` kancaları = Python `poison_death` / `poison_mark`):** UP07 tavandaki uygulama yığın kaybı yerine +1
  yoğunluk (kayıt başına en çok +2); UP09 zehir tikine takılı aşılar hedef başına 0,5 sn'de bir, ×1,2 güçle (arada
  kalan tiklerin aşısı atlanır); UP10 zehirli ölüm tüm yığınları en yakın 2 düşmana geçirir (1,5 karo), zehir tikleri
  ×0,8; UP06 zehirli ölüm yığınların yarısını (en az 1) en yakına geçirir; kopya alan kayıt (o kulenin zehiri) bir daha
  yayılmaz (`no_spread`), UP10 varken UP06 yerine UP10 işler; UP05 eşik−1 yığında görsel işaret; UP01 zehirli kuleye
  iki hedef kuralı daha: "eşiğe yakın" (tavanın altındaki en çok yığın) ve "temiz" (zehirsiz önce), Python
  `choose_target` aynı; UP03 düşman denetçisinde kaynak kule başına zehir satırı; UP08 hasar kaydı zehir tik / uygulama
  hasarını hep ayrı sayar (`poison_tick` / `poison_hit`), Ekstra Detaylar'da satırlar düğüm varken görünür (UP03/UP08
  yalnız Godot arayüzü).
- **Crafting uzmanlıkları (F7 6. parti, 20 Kas; Godot `combat._graft_gate` / `_late_graft` = Python `graft_gate` /
  `late_graft`):** her teslimat (kök olay) bir `delivery` kimliği taşır (alt bağlamlara geçer). UC03 bir aşı düğümü
  teslimat başına yalnız bir kez (en erken) ×1,15 tetiklenir; UC09 aynı düğüm aynı hedefte 0,2 sn içinde tekrar
  gelirse birleşir: tekrar düşer, gücü o düğümün o hedefteki sonraki tetiğine eklenir (toplam en çok ×2 — anlık
  birleştirme yerine "sonraki tetiğe aktarma", gecikme eklemez); UC07 aynı aşı aynı hedefe 1 sn içinde tekrar gelirse en
  yakın başka düşmana gider (1,5 karo); UC05 aşılanmış gecikmeli düğümler (meteor düşüşü, halka, tekrar) +0,25 sn, ×1,15;
  UC01 her kule için ana yeteneklerin olay sayısı dalga başına tutulur, rün ipucunda son dalganın sayıları görünür (UI
  yalnız Godot; Penpot tasarımı UI kitinden). Ayrı çalıştırılan aşılar `graft_gated` bayrağıyla ikinci kez süzülmez.
- **Kule yerleşim/sayı uzmanlıkları (F7 7. parti, 20 Kas; `scripts/meta/spec_towers.gd`, yalnız Godot — 2-B harita,
  kale uzaklığı, yol bölümleri, gövde türleri Python 1-B simde yok):** UT02 kaleye ≥6 karo kule yolun ilk yarısındaki
  düşmana +1 menzil; UT04 menzili yolun iki bölümünü kapsayan kule ilk bölümde işaretler, sonraki bölümde işaretli
  düşmana ×1,15; UT08 iki farklı kule 1 sn içinde aynı düşmanı vurursa o vuruş ×1,10 (hedef başına 2 sn); UT11 2 karo
  içindeki farklı gövde hedefini paylaşır; UT14 Rezonans aurası +1 karo; UT15 2 karo içinde farklı gövde türü varsa
  ×1,08 (yığılmaz); UT16 ≥4 karo uzaktaki kulenin hedefinden, başka seçenek varsa kaçınılır; UT17 İşaretçi ışığı +1 sn
  (Rezonans aurasının süresi yok); UT19 kulenin kendi yol üçte birindeki düşmana ×1,06; UT20 yanında (≤2 karo) kule
  olan kulenin alanları ×1,15 yarıçap; UT22 (kilit taşı) kule tavanı = max(3, 10 × 0,6) = 6 (oyunda tavan yoktu; 10
  geçici referans, F8'de ölçülecek), rün gücü ×1,35; UT23 (kilit taşı) her kuleden ≥5 karo uzak ×1,15, ≤2 karo komşu
  ×0,9. Güç çarpanları `tower.power_mult`, vuruş bonusları Damage yükünde, tavan oyuncunun kurma yollarında (yükleme değil).
- **Tüccar + eser uzmanlıkları (F7 8. parti, 20 Kas):** UM02 gezgin V2 tüccarın ilk ziyaretinde bir teklif uygun havuzdan
  yeniden çekilir (tüccar başına bir kez; paket = yeni tohum); UM06 bu yeniden çekim, tüccara özgü iki rün ailesinden
  birini göstermek zorunda (geçici arayüz: teklife sağ tık = 1. aile, Shift+sağ tık = 2. aile; Penpot tüccar kitine kadar);
  UM10 oyuncunun hiç rünü olmayan aileler ×1,5, UM14 seçilen iki etiket (rün ailesi; seçilmemişse en çok sahip olunan iki
  aile) ×1,6 — ağırlık havuzda tekrar eden girişlerle (çekiliş tekdüze; kilitli aile zaten süzülü, hiçbiri 0'a düşmez);
  UA01 eser ipucunda bu koşunun olay sayısı (`artifacts_v1.json` `counter`, 8 olaylı eser; sürekli bonuslu eserlerde sayı
  yok); UA03 eserler edinme sırasıyla çalışır (`campaign.run.artifact_acquired`); UA07 oyuncunun öncelik listesiyle
  (`campaign.run.ua07_order`); UA05 baş eser (seçilmemişse ilk edinilen) parametreleri ×1,2, diğerleri ×0,95 — yalnız bonus
  türü parametreler (`*_mult` bonus kısmı, `*_frac`/`*_bonus`/`*_pct`/`*discount*`), sayılar/listeler/bayraklar değişmez
  (Python `artifacts.focus_scale` aynı kural). Tüccar ağırlıkları ve eser sırası yalnız Godot (Python MC'de yok).
- **F7 tamam (20 Kas):** 64 `scheduled` uzmanlık düğümünün 58 etkisi oyunda ve `spec.ready_effects` içinde (+6 yapısal
  merkez/köken düğümü); her birinin kendi testi var, etkiler savaş sayaçlarında görünür.
- **KRP ekonomisi (F8, 20 Kas; `tools/meta/hrp_sim.py`, `docs/research/meta_economy/HRP_SIM.md`):** oyuncu modelleri
  ölçülmüş ölümlerden (acemi 1. harita W23–26; ortalama 1. harita sonu yazı-tura, 2. harita W20–30; uzman biraz ileri),
  meta güç varsayımı +1 dalga / 15 KRP (en çok +10). GDD §1.3'ün pity 3/4 değerleri hedefle çelişiyordu (garanti her 4.
  bossta ≥4,5 KRP/koşu → her şey ≈35 koşu). Tablo `hrp_v2`: boss %14/%16/%24 (harita ≥3'te %10 ihtimalle 2), boss pity 8,
  POI kartı %5–7, POI pity 10 → ortalama oyuncu 15 KRP ≈6. koşu, tamamı ≈57 (hedef 45–70), uzman ≈46. 40 KRP (≈iki gelişkin
  build) ≈13. koşuda, hedefin (15–25) biraz önünde. Bot koşuları yapılmadı; Hücum (×2) yok. Testler pity/oranları veriden okur.
- **VN3-2e erken crafting (20 Kas; `tools/vn3/early_craft_probe.gd`, `docs/research/vn3_early_craft/REPORT.md`):** başlangıç
  kilitleriyle ilk aşı dalga 2 hazırlığından alınabilir (8/8 tohum; ~150 manada 60 mana), 16 başlangıç aşı çiftinin hepsi
  geçerli. Oyun değişikliği ve tanıtım metni yok (açıklama yazısı yok kararı).
- **VN3-5a tüccar risk yüzdesi gösterilmez (20 Kas):** spec "risk % ödeme öncesi görünür" diyor; kullanıcının kalıcı tercihi
  "kumarda oranlar ve sonraki adımlar gizli" öncelikli. Görünen: N aday / K seçim, fiyat, tüccar seviyesi + nadirliği.
- **VN3-5b kule kartı (20 Kas):** üçüncü satır bu dalganın hasarı ve gerçek can kısmı (`damage_ledger`); döküm Ekstra Detaylar'da.
- **VN3-8 denge simi belirlenimciliği (20 Kas):** VN2'deki "alt küme ≠ tam koşu" sapmasının beş kök nedeni bulundu,
  hepsi `tools/vnext/balance_sims.gd` simleri arasında taşınan durum: (1) kampanya senaryoları (`wave_m3_w12`)
  `game.wave`/`campaign.run`'ı 12 / harita 3'te bırakıyordu → sonraki yapıların yapay senaryoları dalga 12 / harita 3 hızı,
  hız tavanı ve kalkanıyla koştu (en büyük etki); (2) şerit kabulü (`enemy_lanes.gd`) seri/sıra üyeliklerini tutuyordu →
  yeni düşmanın şeridi önceki simlerin düşman sayısına bağlıydı; (3) uçuştaki ok/meteorlar (`vfx.movers`, oyun geri
  çağrılarını taşır) bir sonraki simde düştü; (4) `enemy.gd` yana kaçış yönünü `eid % 2` ile seçiyor → kayan eid sayacı
  aynı düşmanı ters yöne kaçırdı; (5) aura yenileme fazı ve gelir kovaları. `_clear` artık hepsini geri yükler
  (`vfx.drop_movers()` yeni, yalnız araçlar çağırır); kule kimlikleri artmaya devam eder (kuleye bağlı belleklerde çakışma
  olmasın). Kontrol `tools/vnext/determinism_check.sh` (tek başına = başka yapılardan sonra = ikinci süreç, float 1e-9):
  golem5, chain4+frags (3 yapıdan sonra), deep volcano (7 yapıdan sonra) PASS; `--legacy-carry` eski davranışı yeniden
  üretir (golem5 tek boss hasarı 1116 → 4091). `--state` sim başı durum dökümünü satıra ekler. Sonuç: VN2 tam koşularında
  ilk yapı dışındaki yapıların yapay senaryo satırları dalga 12 / harita 3 düşmanlarıyla ve kaymış şerit/eid durumuyla
  ölçülmüştü; denge tablosu yeniden ölçülmeli.
- **VN3-8 gövde dengesi (20 Kas; `docs/research/vn3_balance/BODIES.md`):** ölçüldü, değer değiştirilmedi (gövde sayıları
  tasarım kodeksinden birebir). Sekme baskın (G5/G1 2,11; 6 senaryonun 5'inde birinci), nadirlik fiyata göre güç getirmiyor
  (efsanevi Cellat en iyi sıradandan %8 güçlü, 3,75× fiyat), derece büyümesi düz (1,3–1,5×), destek gövdeleri karma üçlüde
  fark yaratmıyor. Öneriler raporda; karar kullanıcıda.

## AF12 — Uzak kamera sınırı (22 Kasım, çalışma kopyası)

**Kullanıcı isteği:** Daha çok uzaklaşabilme; performansı ölçme.
**Uygulama:** Rig varsayılanı ve büyük dünyadaki gerçek üst sınır 40 → **52**
(+%30). Başlangıç görüşü 24, 45° eğim, çapraz köşeler ve Q/E geçişi korunur.
Görüntünün tamamı mevcut harita + 24 karoluk apron içinde sınırlanır; küçük
haritada/dar sınırlarda geometrik sığma üst sınırdan önce gelir. AC13'teki
21:9 çapraz kaydırma istisnası için apron genişletilmez.

AW kararı geçerlidir: küçük dekor uzak zoomda kaybolmaz; `terrain.set_zoom`
uyumluluk kancasıdır. VFX'in mevcut 30 üstünde ×0,6 uzaklık bütçesi 52'de de
devrededir; eşikler değiştirilmez. Gölge kapsamı 60 + 52/2 için 85 → **86**
olur; önceki 90 mesafe bütçesinin içinde kalır.

**Ölçüldü (tur 2):** `tools/vfx_bench.gd --cpu-only` sabit adımlı W25
simülasyonu + VFX + kamera CPU süresini ölçer; eski 40 ve yeni 52 görüşü aynı
kaynak/fixture üzerinde karşılaştırılır. High, seed 3, 14 kule, kozmetikler
açık; beş dönüşümlü tekrar/görüş, tekrar başına 420 ısınma + 600 ölçüm adımı.
Her tekrarın yüzdeliklerinin medyanı (ms):

| Kamera boyutu | CPU p50 | CPU p95 | CPU p99 |
| --- | ---: | ---: | ---: |
| 40 (önceki sınır) | 10,019 | 15,049 | 17,066 |
| 52 (yeni sınır) | 9,918 | 15,386 | 17,429 |

Ölçüm kontrolleri **31/31**, on koşunun savaş izi SHA256 değeri aynıdır.
Bu, çizim/GPU kare süresi veya FPS kabulü değildir; küçük farklar bu deneyde
CPU dağılımını gösterir, istatistiksel performans eşitliği iddiası değildir.
Ham sonuç: `tests/artifacts/af12/round2-cpu-before-after.json`.
Kamera testleri tur 2'de **283/283**, son tam başsız paket **19641/19641**
(124 dosya), çıkış 0; GDScript/parse/harness hatası 0. Başsız kapanışta
447 ObjectDB (kamera koşusu) / 2379 ObjectDB (tam paket) ve Dummy renderer RID
sızıntıları vardır; kesin döküm görev `ROUND_2.md` raporundadır.
GPU ve beş boyutlu görsel inceleme Claude'a kalır. Genel import kontrolünün
editör soketi engeli ve layout kontrolünün eksik `standartTower.vox` kaynağı
ayrı host kapılarıdır; AF12'nin başsız işçi kabulü bunları geçmiş saymaz.

## Crafting Engine V4 — onaylı tasarım sözleşmesi (2026-11-22)

**Durum:** `decided` (kullanıcı tarafından `K-V4-01`..`K-V4-10` tek tek onaylandı; **henüz uygulanmadı**, P0→P8 uygulama onayı bekleniyor). Kaynak belgeler ve canlı kod boşluk analizi: `docs/design/crafting_v4/` (`GAP_ANALYSIS_AND_DECISIONS.md`).

- **Üç crafting modu (`K-V4-09`, istisnasız):**
  - **Mode A — `MECHANIC_FUSION` (G2–G5 donör seçimi):** Yalnız seçilen yeteneğin davranış operatörü ve o yeteneğin kendi alt graft dalı taşınır; element, hasar/durum sahipliği ve hedef konaktan miras alınır. Donörün doğal G1 hasarı, elementi, çağrısı veya diğer açık yetenekleri sızmaz (`Heating Crater` G5 = yalnız konak hızlanma `RampCadence`, asla `SummonVolcano` çağırmaz).
  - **Mode B — `NATIVE_ATTACK` (G1 donör seçimi):** Poison G1 dahil **tüm G1 seçimleri** donör rünün **gerçek item grade'inde** açık tüm doğal yetenekleriyle tam doğal saldırısını (donörün kendi doğal elementiyle) tetikler; yalnız G1 yuvasındaki alt graftlar taşınır, G2–G5 yuvalarındaki üçüncü taraf graftlar envantere iade edilir. Her geçerli konak tetiğinde bir doğal saldırı çalışır; güç dengesi basınç modeliyle (`R = N/N0`) kurulur.
  - **Mode C — `ROOT_REPLACEMENT` (aynı aileden hazırlanmış tam rün devri):** Hazırlanmış `A` rünü, aynı aileden ve `B.grade >= max_used_grade(A)` şartını sağlayan `B` rününün G1/kökünü **değiştirir** (asla `A + B` çift ateş etmez). `A`'nın açık tüm doğal yetenekleri ve bütün açık yuvalarındaki hazırlanmış graftlar tek saldırı olarak çalışır; `B:G1` başka rüne Mode B ile aşılanabilir (`M-ROOT-001` kabul senaryosu).
- **Geometri ve alan ayrıştırması (`K-V4-01`):** `Crater Impact` = anlık dolu disk (`PointDisc`); `Volcano Splash` = dar lokal sıçrama (`LocalSplash`); `Frost Ring` / `Heat Wave` / `Aftershock` = zamanla genişleyen halka cephesi (`ExpandingRing`, tek geçişte hedef başına tek temas; `Frost Ring` zorunlu `slow` sızıntısı kaldırılır); `Water Tide` / `Golem Quake Step` = yönlü ilerleyen dalga (`TravelingWave`, `Quake Step`'te donör fiziksel stun/VFX sızıntısı yok); `Meteor Shower` (G5) = meteor modeli çağırmadan dağınık gecikmeli konak darbeleri (`ScatteredImpacts`).
- **Golem G3 `Ground Slam` (`K-V4-02`):** Geleceğe hazırlık için `grounded` hedef etiketi taşır; bugün oyundaki 7 düşman türünün 7'si de yerde yürüdüğünden gerçek davranış farkı olarak **her 2. temasta tetiklenen kısa sarsmalı zemin şoku** şeklinde `Crater Impact`'ten (her temasta temiz anlık disk) ayrılır.
- **Su G2 `Wet` (`K-V4-03`):** G2+ Su aşısı saf V4 kuralıyla generic `PrimeStatus(HOST)` (sonraki konak darbesine/uygulamasına hassasiyet hazırlığı) olur; gerçek `Wet` durumu ve çapraz-element etkileşimleri (`wet_conducts`, `wet_freezes_faster`, `wet_douses_burn`) yalnız doğal ve Mode B (G1) Su saldırılarında çalışır.
- **Ölüm yetenekleri (`K-V4-04`):** `Contagion` (Zehir G4) = hedefteki kalan konak yığın/süresini devreder; `Mana Echo` (Mana G4) = yeni hedefte sıfırdan taze konak işareti/durumu kurar; `Brood` (Kovan G2) = ölümde tek çocuk konak olayı üretir (böcek yalnız yerli Kovan çağrısında doğar).
- **Kan G4 `Rupture` (`K-V4-05`):** Yığınsız/utility konaklarda donör Kanama uydurmadan `(kaynak, hedef, geçerli_olay)` anahtarlı `valid_event_counter` tutulur; her N (3–4) geçerli konak olayı/tikinde konak elementli Rupture patlaması tetiklenir.
- **Eşik sayaçları, alan ilk tiki ve CC (`K-V4-06`):** Her geçerli temas benzersiz `valid_hit_uid` taşır (tek AoE veya aynı kare çift sayımı engellenir); `field_enter` ile ilk `field_tick` ayrılır (ilk tik alan aralığı sonunda atılır); yüksek frekansta perma-CC oluşmadığı otomatik testle kanıtlanır.
- **Hedefleme, bağlantı ve topoloji (`K-V4-07`):** `Conductive` = yerel `TargetLinkGraph` yönlendirme ağı; `Swarm Focus` = tüm yayıcı/parçacıklarda öncelikli odak + en yakın hedef fallback'i; `Swarm Relay` = işaretli hedefler arası yerel ağ iletimi (ağ yoksa hedef konumu fallback'i); `Pierce` = gerçek doğrultu hattı delmesi; `Prism` = çıkıştan açılı bölünme.
- **Müttefik destek yetenekleri (`K-V4-08`):** Kesin ally-only (asla düşmanı buff'lamaz). `Stone Skin` = tüm dost çağrılar (golem/kovan/volkan) → kule → kale sırasıyla koruma; `Intercept` = dost koruma / tehdit engelleme (birim varsa müdahale, yoksa koruyucu engel); `Mother Hive` = `uid` bazlı tek tazelenen dost aurası (birim yoksa kule desteği).
- **Crafting UX ve önizleme (`K-V4-10`, Karar 5 güncellemesi):** Yeni ekran açılmadan mevcut yetenek seçicisi genişletilir: G1 = Mode B, G2–G5 = Mode A, aynı aileden hazırlanmış `A` rünü `B`'nin (`B.grade >= max_used_grade(A)`) G1 yuvasına bırakılınca Mode C seçeneği sunulur; seçicide tek satırlık net mod/sonuç özeti ve uyumsuzluk gerekçesi gösterilir.
- **Kayıt ve parite sözleşmesi:** Canlı kayıt sürümü halihazırda `v12` olduğundan V4 şeması **Save `v13`** olarak tasarlanır (v12 ve önceki kayıtlar kırılmadan göç eder); rün çifti `if/else` yasağı sürer; Godot (`scripts/`) ve Python (`rules/python/`) derleyici/simülasyon paritesi birlikte korunur.

### Uyarlanabilir VFX aileleri + anime "impact" kartları (22 Kasım, Claude — orkestrasyon C9)
> **SUPERSEDED — 13 Aralık 2026:** VFX V4 (`docs/design/vfx/VFX_V4.md`) bu bölümün sprite/flipbook/paket/`vfx_styles_v1` hattını kaldırdı; yalnız tarih.

**Uygulandı; kullanıcı görsel onayı bekliyor.** VFX şekli olay ailesinden (hit / area / burst, `data/vfx_styles_v1.json`
`families`), rengi taşınan elementin paletinden gelir; aşı/mod bir mekaniğin şeklini ya da elementini değiştirince efekt
kendiliğinden uyar, kombinasyon başına veri yoktur. Anime vuruş karesi için iki kameraya dönük Blender-CLI kartı
(`production/vfx/blender/make_vfx_meshes.py`: `impact` 8 ışınlı yıldız, `slash` sivri uçlu kesik; enerji shader'ı
mod 8/9) eklendi. Boyut kuralı: tek atış **hit** kartı çizili gövde sınırında kalır (AN10); **eşik patlamaları**
(aşırı yük boşalması, rupture, kalkan kırılması) seyrek, büyük anlar olduğu için meteor iniş / volkan püskürmesi gibi
"aktör" kapsamında sayılır (≤ 1,0 dünya birimi, `tools/vfx_size_probe.gd` `ACTOR`). Blender MCP bağlanamadı → CLI.

## VFX from the user's packs (2026-11-22)
> **SUPERSEDED — 13 Aralık 2026:** VFX V4 (`docs/design/vfx/VFX_V4.md`) bu bölümün sprite/flipbook/paket/`vfx_styles_v1` hattını kaldırdı; yalnız tarih.
User: "build the VFX from scratch directly with the assets I gave you". Every in-game VFX recipe in
`data/vfx_styles_v1.json` is authored by `tools/vfx_packs/author_from_packs.py` from the user's packs only:
BinbunVFX scenes (`vfx_packs/`, played by `scripts/vfx/vfx_packfx.gd` as pooled, element-coloured instances;
lights/audio off, local-space particles) and Vefects/TinyLantern flipbooks (`assets/vfx/flipbooks/`). Desktop
renderer is Forward+ (the pack shaders need it). Size rules (AN10 body cap, half-tile actor scope) still apply.
The earlier procedural pipeline is archived under `production/vfx/styles_history/`.

### İşlev odaklı alan dili — vfx_rebuild Tur 1 (23 Kasım 2026)

**Görev kopyasında uygulama adayı; GPU/eleştirmen/kullanıcı görsel kabulü bekliyor.**
Kullanıcının paketlerinden alınan Vefects/TinyLantern siluetleri, alan içinde gerçek
yarıçap birimleriyle dağıtılır: alev sütunları, buz dişleri, mor dallanan boşalma,
zehir bacaları, su tacı, taş kırığı, altın ışınlar, kan kesikleri, arcane emiş
mührü, meteor kırığı, lav çatlakları ve nane spirali. Her anlık alanın dış sınırı
ilk kareden gerçek R'dedir; yayılan bir hasar cephesi uydurulmaz. İç siluetler iki
doygun element tonu ve aşınarak çözülme kullanır; siyah kontur/beyaz çekirdek yoktur.
Kaynak `tools/vfx_packs/area_recipes.py`; üreticide tarihsel tarif ezme zinciri
kaldırılmıştır. Diğer VFX gruplarının bu tur öncesindeki paket tarifleri korunur;
onların sıfırdan yeniden tasarımı bu kaydın tamamlanmış işi değildir.

Kart köşeleri ve ömür boyunca yatay hareketleri alan içinde tutulur; kalite/LOD
kopya sayısını azaltırken gerçek sınır kalır. Birleştirme yalnız aynı yarıçap ve
en çok bir voxel uzaklıktaki merkezler içindir. Oyun mekaniği, renk paleti,
hasar/denge, kayıtlar ve Penpot UI sanatı değiştirilmez. Başsız kontroller görüntü
kalitesi veya GPU shader kabulü anlamına gelmez; ölçümler tur raporundadır.

**Tur 2 düzeltmesi (23 Kasım; uygulama adayı):** Yukarıdaki sabit sınır yalnız
anlık disk içindir. Frost Ring / Heat Wave / Aftershock `ExpandingRing` cephesi
ayrı `vfx_waves.gd` gözlemcisiyle `combat.active_waves` durumundan salt-okur çizilir.
`cur_r`, `front_width`, `center_exclude`, gecikme ve bitiş gerçek dalgaya bağlıdır;
görsel saat dalgayı ilerletemez. İç bölge dolmaz; iki tonlu cephe ve kullanıcının
paket kartları yalnız o anki hasar bandındadır. Tek eski disk VFX çağrısı kaldırılır;
hareket/temas/hasar/zamanlama kodu, spec ve Python referansı değişmez. En fazla 24
cephe × (1 zemin mesh'i + 8 kart) havuzlanır; kozmetik sınır dalga mantığını kesmez.
GPU render, temas sayfaları ve grup başına ≥9/10 bağımsız eleştirmen puanı ayrı
kabul kapılarıdır; başsız kontroller bu kapıları kapatmaz. Diğer VFX grupları hâlâ
sonraki turlarda yeniden tasarlanacaktır.

**Tur 3 düzeltmesi (23 Kasım; uygulama adayı, görsel kabul açık):** Claude'un
`claude_r2/sheets/1_areas.jpg` ve `1_wavefronts.jpg` GPU sayfaları açılarak
incelendi: ince sınır ve küçük kartlar uzak görünüşte zayıf, halka düz bir bant.
Anlık disk artık kullanıcı paket dokusunu gerçek R çapına yayarak **dairesel
kesimle** sınırlar (`area_surface`). İki tonlu iç akış/çatlak/sıvı desenleri ve
aşınma disk içinde okunur kütle sağlar; bu bir hasar yayılma animasyonu değildir.
Kare kartların köşe zarfı kuralı kaldırılmaz; yüzey ayrı, dairesel bir shader'dır.
Birleşen darbelerde yüzey tekrarlanmaz; bir saniyelik kabul penceresinde en çok
8 ayrıntılı yüzey, yükte mevcut batch sınırı kalır. Duraklama kit saatini korur.

Gerçek ExpandingRing'deki küçük kartlar, kullanıcı paket dokusunu çevresine
saran tek ortak halka mesh'iyle değiştirildi. Zemin teması ve yükselen omuz aynı
`inner_radius`/`outer_radius` değerlerini izler; yatay geometri hasar bandından
çıkmaz. Artık cephe başına 2 havuz düğümü, en fazla 24 cephe vardır. Görsel
yükseklik hasar alanını veya hedeflemeyi değiştirmez. Oynanış, spec, paletler,
diğer VFX tarifleri ve UI değişmez. Yeni GPU çekimi Claude tarafından
`tests/artifacts/vfx_stage/claude_r3/` altında alınmalı; bağımsız eleştirmenin
≥9/10 puanı ve diğer grupların yeniden tasarımı olmadan genel görev kapanmaz.


**Tur 4 düzeltmesi (23 Kasım; uygulama adayı, REVIEW_3 sonrası):** Önceki
paragraflardaki "diğer tarifler değişmedi" sınırı bu tur için geçersizdir.
Temas kısa element yıldızı + elementin kendi paket silueti + aşınan artıkla
kurulur. Yanma gövde boyunca birkaç dik alev bölgesidir; zehir/su/kan damlaları
ve elektrik boşalmaları gövdeye bağlı döngülerdir, baş üstü paket küresi yoktur.
Döngü kareleri kit'in duraklamaya uyan simülasyon saatini okur. Kül dumanı,
parçalanan buz, sıvıya erime ve kan ölümü ayrı erken/geç kompozisyonlardır.
Kurma taşların yerleşmesi, satış içe çöküş, rün takma/çıkarma ters yönlü soket
hareketiyle gösterilir; genel loot sütunu kaldırılır. Küçük yeşil/beyaz kamp
ödülü korunur. Çağrı doğuşları taş/kristal yerleşmesi ve element siluetleriyle
ilgili varlığa bağlanır. Beyaz şeritler yerine doygun gövdeli ince bağlar vardır.

Anlık alan yüzeyinin üzerine gerçek R içinde kalan çapraz paket siluetleri
yükselir: alevin yukarı kıvrılması, buzun asimetrik kırık yüzeyi ve suyun taç
hareketi ayrı shader dallarıdır. Dalga cepheleri canlı iç/dış yarıçapa bağlı
kalır; ortak sürekli omuz yerine aralıklı alev dilleri/kırık buz sırtı kurulur.
Buz mid/core, su body/mid, rüzgâr body/mid kullanır; mevcut paletler değişmez.
Kalıcı ateş alanı bağlı alevler ve tüketilen yamalar, lav ise sabit kabuk
adaları arasındaki akış ve kabarcıklarla ayrılır. Bitiş gerçek field_end'dir.

Çekimler `--fixed-fps 60` ile her simülasyon tikine bir gerçek motor karesi
ayırır; indeks istenen yaşı, 1/60'a yuvarlanmış yaşı ve motor karesi farkını
ayrı kaydeder. Her örnek alanları, durumları, gecikmiş işleri ve geçici
katmanları temizler. Yakın/oyun kamerası ve erken/tepe/geç kareler ayrı
kayıtlardır; temas sayfası bütün indeksi kırpmadan sayfalar.
**Tur 4 ölçümü (başsız; görsel kabul değildir):** Sekiz zorunlu VFX hedefi
yeşil; test_vfx 1880/1880, perf 11/11, kapsam 242/242, düşman 371/371,
boyut 147/147, element akışı 1159/1159, kamp 881/881, gövde 86/86.
Tam paket 21801/21802; tek açık hata meta_run_end'deki Play again kontrolüdür.
Run-id üreticisinde saniyelik zaman + tekrar tohumlanan RNG çakışması salt
okunur probda tekrarlandı; kayıt/oynanış koduna müdahale edilmedi.
Import soketi ve yerleşimdeki 8 kaynak hatası da açık. Tam kanıt ROUND_4.md'de.

**Görsel kabul açık:** Bu tur işçi GPU çalıştırmadı. Eski tur 3'ün 164 karesini
19 sayfada yeniden sunmak yeni shader/kalite onayı değildir. Claude tur 4
çekiminden sonra bağımsız her grup ≥9/10 puan almadan genel görev kapanmaz.

## Kamp/yapı yayılımı — tur 1 (22 Kasım 2026)

- **Kullanıcı kararı:** kamp yolun iki yanına tam kareler üzerinde yayılsın; model ölçeği büyütülmeden mevcut
  kalın bloklu parçalarla daha geniş yapı kompozisyonları kurulsun. Yol ve çarpışma kuralları değişmez.
- **Uygulama:** yeni koşunun kaydedilen `structure_spread_v1` bayrağı kampın iki tarafında aynı düzeni açar
  (kapı, dört çit kanadı, ikişer gözcü/büyük çadır/küçük çadır/ateş/barikat). Yan parçalar yalnız mevcut serbest,
  düz, yol dışı hücrelere konur; uygunsuz hücrede parça atlanır. Kampın mevcut hücre ayırma/geri verme ve sis
  yaşam döngüsü korunur. Yapılar aynı bayrakla 3×3 hücre ayırır; yerel `dressing_version: 2` beş parçalı düzeni seçer.
  3×3 için bölge açıklığının pozitif X/Y yönündeki iki hücrelik zarfı orman/dekor çiziminden önce ayrılır;
  su, dağ, yükselti, yol ve bölge verileri değişmez. Bu ayırma da yalnız yeni bayraktadır.
  Mevcut `assets/props/v2/` modelleri ölçeklenmeden, statik parçalarda çeyrek dönüş ve `voxel_snap` ile kullanılır;
  mevcut boşta efekt animasyonları sürer. Ödül, savaş, yol, arazi ve çarpışma kodu değişmez.
- **Kayıt uyumluluğu:** bayraksız/eski kayıtlar özgün ayak izi, POI kimlikleri ve kamp düzenini kullanır; kayıt
  sürümü değişmez. `layout_v2` tek başına geniş yerleşimi açmaz.
- **Ölçüm/onay ayrımı:** headless doğrulama sayıları `work/camp_spread/ROUND_1.md` teslim raporundadır;
  görsel onay henüz yoktur. GPU harita çekimi Claude’a aittir; yeni Penpot sanatı gerekmez.

### Wind — yol kontrolü uygulama adayı (22 Kasım, wind_impl tur 1)

**Durum: provisional; görev kopyasında uygulama, birleşim/GPU/varlık kabulü bekliyor.** Kaynak
`docs/design/wind_rune.md`; bu kayıt yeni sayıların kullanıcı tarafından tek tek onaylandığı
veya dengenin ölçüldüğü anlamına gelmez. Wind G1–G5 sırasıyla Air Cut, Confluence,
Countercurrent, Wind Tunnel ve Vortex açar. Katalog 14 aile / 70 yetenektir. Önceki 13 rünün,
ortak basınç katsayılarının ve başlangıç kilitlerinin sayıları değiştirilmez.

- Genel `PathGather` ve `PathStream` aileleri ile `CreateGroundField.route_flow` kullanılır;
  rün çifti tablosu yoktur. Alan sabit rota çapası, aynı rota üyeliği ve 0,5 saniye tik
  takvimi taşır. Toplama yalnız gerçek hareketten sonra alt olay üretir; hortum merkezinde
  hareket sıfırken alan yükü yine teslim edilir. Yenileme fazı, çapa ve taşınan yükü korur.
- Yeni genel `vnext.route_control` yalnız bu yol kontrol sınıfını etkiler: hedef başına
  1 karo geri taşıma kredisi, gerçek doğal ileri yürüyüşün 0,25'i kadar dolum ve mevcut
  kredinin tavanına oranlı yumuşak azalma. Farklı kaynaklar aynı krediyi paylaşır; ileri
  çekiş kredi üretmez. Eski Su `ForceMove` davranışı değişmez. Alt sınır hedefin kamp/doğum
  ilerlemesi, üst sınır rota sonundan 0,02 karo öncesidir. Kanama gerçek mutlak yolu alır.
  Henüz doğum ilerlemesine ulaşmamış hedefler rota hareketinden, alan üyeliğinden ve
  taşınan alan/tünel yükünden iki motorda da dışlanır.
- Basınç ortak spec'ten gelir; `route_density=1` hedef/karo yalnız yol temas tahminidir.
  Çekiş mesafesi en çok 1 olan güç çarpanıyla azalır; yarıçap/süre/tik sayısı/hız değişmez.
  Belgedeki tarihsel alpha/depth ile canlı spec farkı bu görevde uzlaştırılmaz.
- Python yol kimliği/doğum sınırı/takvim/kredi/soy modelini taşır. Godot şerit çarpışması,
  iki boyutlu görünürlük ve runtime `scale` katmanları bağımsız kabul kapısıdır.
- DR04 mevcut `rune_family:wind` kilidi kullanılabilir olur; yeni koşuların başlangıç
  havuzu açılmaz, v13 kayıt şeması değişmez. Var olan Wind eşyası yüklemede silinmez.
- VFX paleti ve genel olay kancaları uygulama tabanıdır; görsel onay değildir. Kopyada
  kanonik voxel üretim skill'i/kaynakları yoktur ve ortak kural GPU çalıştırmayı yasaklar.
  Model/ikonlar üretilmiş/onaylanmış sayılmaz: eksik isteğe bağlı rün GLB'si uyarılı boş
  düğümdür. Zorunlu model yükleme hataları hata olarak kalır; başka rünün sanatı ödünç alınmaz.

### VFX element bağlamı — uygulandı; başsız kabul doğrulandı (22 Kasım 2026, vfx_element_flow Tur 2)
> **SUPERSEDED — 13 Aralık 2026:** VFX V4 (`docs/design/vfx/VFX_V4.md`) bu bölümün sprite/flipbook/paket/`vfx_styles_v1` hattını kaldırdı; yalnız tarih.

**Kapsam kararı değişmez:** `ctx.element` yalnız sunumdur; hasar elementi, direnç,
durum kuralları, denge sayıları ve derleyici op şeması değişmez. Mode A konağı,
Mode B doğal donörü izler; Mode C aynı ailede kalır ve görsel dereceyi
`effective_root.grade` üzerinden alır. Yeni kök açan durum/alan/yayılım/çağrı
olayları kayıttaki elementi taşır. Dinamik durum elementi, eski durum-adı renk
varsayımından önce gelir. `mana_mark` elementi kaydeder, `imprint` monitöre dahildir.

**Uygulama:** `docs/VFX_ARCHITECTURE.md` element akışı bölümü ve
`tests/test_vfx_element_flow.gd`. `link_impact` mevcut kullanıcı-paketi `hit_star`
kartıdır; gövde sınırında kalır ve paketten yeniden üretimde korunur. Yeni sanat
üretilmedi; önceki kullanıcı-paketi kararı ve tüm oyun sayıları korunur.

**Ölçüm ve sınır:** Tur 2 tam başsız paket 20495/20495, element akışı 1067/1067;
Python 406 geçti / 3 atlandı, derleyici eşliği 2683/2683. Gerçek sandbox JSON
sonucu alındı (60 öldürme, 0 kaçış, 35,52 gerçek DPS). Komutlar ve ayrıntılı
kanıtlar çalışma turu raporunda tutulur. Import soketi ve kopyadaki eksik kullanıcı
VOX kaynağı nedeniyle yerleşim kontrolü ayrı host kapılarıdır; geçiş sayılmaz.
GPU/gamescope çalıştırılmadı (orkestrasyon kuralı); görsel kullanıcı onayı veya
fiziksel makine kabulü iddia edilmez. Bu kayıt yeni bir görsel onay değildir.

- **Uzmanlık Ağacı v2 (23 Kas 2026, kullanıcı: "skill tree anlaşılır, basit, gelişim hissi veren, yoğun olmayan; çoğu şey
  artefakt olabilir"; Claude tasarımı `docs/archive/design/skill_tree_v2.md`):** 202 düğümlük ağ yerine merkez + 4 düz dal = 23
  düğüm (37 puan, tavan 48). Dallar: Komutan (hedefleme), Tüccar, Eser Ustası, Bilge (bilgi/düzen). 36 savaş kuralı ince
  ayarı `X*` eser oldu (`grants_effect`, aynı etki kodu; etkin küme = ağaç ∪ eserler, Godot `SpecEffects.sync_artifacts` /
  Python `World.sync_artifact_effects`). Eski profiller: v1 kimlikleri düşer, puan iade, U00 köken. Lütuf ağacı değişmedi.

- **İki skill tree v3 — ST3 (23 Kas 2026, kullanıcı promptu `RuneCraft_Iki_Skill_Tree_Rework_Uygulama_Promptu.md`; v2'nin
  yerini alır):** tek kompozisyon, iki ekonomi. **Lütuf (aşağı)** `data/meta/grace_v3.json` 61 düğüm (51 satın alınabilir,
  73 puan): rünler/gövdeler tek tek, eser grupları, tüccarlar tek tek (Rün Taciri açık), özellikler (hedef seçimi, reroll,
  5× hız). Puan = oyuncu seviyesi; seviye = koşularda kesinleşmiş gerçek öldürme toplamı (1 XP/öldürme, elit/boss bonusu
  yok), `xp_to_next(L)=round(38.84·L^1.1)`, en yüksek seviye = 1 + satın alınabilir puan toplamı (ağaç hep tamamlanır).
  Settlement run id ile idempotent: kale düşünce, koşu terk edilince (kayıtlı koşunun üstüne yeni koşu, "Koşuyu
  Bitir") ve yeni koşu eskisinin yerini alınca; menüye dönmek ya da çökme koşuyu açık bırakır (Devam). **Uzmanlık
  (yukarı)** `data/meta/spec_v3.json` 82 düğüm, 142 puan, tahsis tavanı 60 KRP: yatır/iade/tümünü sıfırla yalnız koşu
  dışında, koşu başında anlık görüntü; dışlama grupları + bütün build üzerinden türetilmiş kısıt (eser yuvası, Legendary
  kapasitesi, rün havuzu dışlama). Değiştirici sırası base → flat → inc (toplamsal) → more (çarpımsal) → set/cap.
  **Kritik:** gövde başına şans/çarpan (`tower_bodies_v2.json`), saldırı oluşturulurken tek zar, snapshot bağımlı tüm
  vuruşlara taşınır; varsayılan yalnız yerli (depth 0) işlemler, aşı yalnız "Tam Kritik" ile; DoT yığını kendi çarpanını
  saklar; kritik yalnız yeni koşularda (`crit_v1` modifier) — eski kayıtlar ve donmuş fixture'lar eskisi gibi. Godot +
  Python ikizi (`rules/python/crit.py`). Hesap v1 → v2 göçü: eski Lütuf alımları `legacy` olarak bedava sahip, eski
  build kimlikleri `migration_key` ile eşlenir, eşlenemeyenin puanı iade.
- **ST3 aura pasifleri bekletiliyor (kullanıcı 23 Kas 02:49):** aura kuleleri için ayrı geniş bir dal gelecek; o güne
  kadar Uzmanlık ağacında aura düğümü yok (ST8 Komuta Merkezi çıkarıldı, `tower.command_post` çalışma zamanı etkisi
  yerinde, eski UT14 build'i göçte puan iadesi alır).
- **ST3 5× hız alt adımı:** yalnız hız > 3 iken bir kare `MAX_SIM_DT = 0,05` sn'lik alt adımlara bölünür; 1–3× her karede
  tek adım (yavaş karelerde de) — mevcut davranış ve testler birebir.

## Oyuncu seviyesi UI yedirmesi — st3_level_ui tur 1 (23 Kasım 2026)

**Kullanıcı isteği ("bu seviye sistemini oyuna yedir, hem UI hem backend"); mevcut ST3 backend'i korundu, denge sayıları
değişmedi.** Seviye motoru (`scripts/meta/progression.gd`) menüye tam gömülür: ana menü üst plaketinde KRP yanında
oyuncu seviyesi rozeti (ağaç glifi + sayı) ve sonraki seviyeye ince XP çubuğu (ipucu "Seviye N — X / Y öldürme",
EN/TR `st3_level_tip`); sol menü Lütuf düğmesinin köşesinde harcanmamış Lütuf puanı sayısı (`badge8` Penpot rozet
dokusu, 0 iken rozet yok); menü açılışında `take_level_notice` ile TEK kısa "+N seviye · +N Lütuf puanı" satırı üst
plaket altında ~3,4 sn yumuşak giriş/çıkış yapar (popup/modal yok, ikinci açılışta yok); Lütuf ağacı üst çubuğundaki
puan sayısı görünür boş puan varken açılış başına bir kez parlar. Yeni çizilmiş sanat yok: yalnız mevcut Penpot
dokuları ve RU/S/HW yardımcıları. Koşu kesinleşmesi yolları (kale düşüşü, kayıtlı koşunun üstüne yeni koşu, Koşuyu
Bitir, menüden çıkış) gerçek oyun üzerinden "tam bir kez" diye sınanır (`tests/test_trees_v3.gd` settle_paths,
`tests/test_meta_level_ui.gd` yeni). `data/meta/*`, `tools/meta/trees_v3*`, savunma ve VFX dosyaları değişmedi;
kayıt şeması ve mekanik sayıları aynı. Görsel/GPU kabul Claude'un host kapısıdır.

**Tur 2 (QA REVIEW_1 #1): ipuçları yalnız yazılı değil ERİŞİLEBİLİR olmalı.** Godot 4.7'de `gui_find_control`
`MOUSE_FILTER_IGNORE` denetimleri atladığından (bu, `S.label` ve `RU.segmented_bar` varsayılanıdır) tur 1'de yazılan
"Seviye N — X / Y öldürme" ipucu canlı oyunda hiç görünmüyordu. Düzeltme: üst plaket seviye rozeti + XP çubuğu
`MOUSE_FILTER_STOP`; hesap sayfası tamamlama çubuğu (`gr_bar.tooltip_text` aynı sebepten ölüydü) `MOUSE_FILTER_PASS`
(ipucu canlanır, ScrollContainer'a iletilmemiş sürükleme/tekerlek korunur). `tests/test_meta_level_ui.gd` bunu
başsız gerçek imleç simülasyonuyla sabitler (`Viewport.push_input`; yöntem kanıtı `tests/artifacts/probe_hover.gd`
— `Input.parse_input_event` başsızta ölüdür): simüle imleç rozetin/çubuğun üzerinde tam olarak onları bulur.

**Tur 5 düzeltmesi (23 Kasım; REVIEW_4 sonrası, görsel kabul açık):**
Yükselen `area_sculpt` silueti artık yüzeyle aynı normalize ömür saatini okur;
ara yaş, geç aşınma ve havuza dönüş başsız regresyonla doğrulanır. Tur 4'teki
"gerçek Tower.RUNE_Y" ifadesi hatalıydı: bu sabit yalnız tarihsel kule içindir.
Takma/çıkarma, ilgili kulenin görünüşteki `orbit.position.y` soketini kullanır;
araç çağrısında açık `socket_y` önceliklidir. Oyun ve kayıt çağrıları değişmez.

Kalkan vitrini önce canlı kalkanı gözlemletir, sonra ayrı zamanda vuruş ve
kırılma üretir. Destek aktörü gerçek sahneye eklendi; ilk destek saat örneği
kurulup sonradan atım oynatılır. Her kamera başlangıcı bu fixture'ları sıfırlar.
İndeks yalnız katalog etiketini değil olayın gerçek katman emisyonunu kaydeder.
Çekim aracı sabit 60 motor karesi, oyun/kit yaş eşliği, her örnekte iki kamera
ve en az üç yaş ile kalkan/destek emisyonlarını sayfa üretmeden doğrular.
Bu teknik kanıt görsel kalite puanı değildir. Claude'un yeni GPU çekimi ve
bütün gruplarda bağımsız ≥9/10 kabulü olmadan genel görev tamamlanmaz.

**Tur 5 ölçümü (başsız; görsel kabul değildir):** Sekiz zorunlu hedef yeşil;
VFX 1944/1944, performans 11/11, kapsam 242/242, düşman 371/371,
boyut 147/147, element akışı 1159/1159, kamp 881/881, gövdeler 86/86.
Tam paket 21864/21865; tek hata meta_account ödül örneklemindeki çift ödül
sayısının 2 olup >3 koşulunu sağlayamamasıdır. Önceki turdaki run-id testi
bu koşuda geçti; herhangi bir oyun/kayıt düzeltmesi yapılmadı. Python 446
geçti / 2 atlandı; yeni çekim doğrulayıcısı 10/10, sayfalama 5/5. Sandbox
gerçek sonuç üretti. Import soketi, 8 yerleşim hatası ve yeni GPU kabulü açık.


**Tur 6 düzeltmesi (23 Kasım; REVIEW_5 sonrası, görsel kabul açık):**
Destek atımı mekanik yarıçapını karo→dünya ×2 dönüşümüyle tam disk ve
sabit dış sınır olarak gösterir; müttefik iyileşmesi ve zehir baskılanması
gerçek atım saatinden gözlenir. Destek oyuncusu kendi pulsu ile iyileştirilmez;
ölü/sızmış/görünmeyen müttefiklerde kozmetik temas üretilmez.

İtme artık hareket öncesi konumu kaydeder, hareket sonrası gözlemde gerçek
rota örnekleri boyunca kullanıcı paketi kartlarını taşır. Yakınsama son gözlenen
rota konumundan yeni konuma iz bırakır; tünel teması canlı akışın yönünü ve
rota teğetini okur. Görsel yön kamera dönüşünden bağımsızdır. Oyun hareketi,
hasar, çağrı zamanı ve mekanik sayılar değişmez; örnek yoksa yön uydurulmaz.

Vitrinde Wind mermisi, imprint/prime/trailing/haste, crystal ölümü, destek baskılanması/iki
yarıçap, tuzak kurma/tetiklenme, iki yön ve iki kamera köşesinde üç rota
kontrolü ve gerçek ömürlü route_current/route_vortex bulunur. Bağımsız
`tests/visual/vfx_inventory.json` 12 grupta 104 zorunlu örneği tanımlar.
Çekim doğrulayıcısı örneğin tümü eksilince de başarısızdır; iki yakınlık,
erken/tepe/geç kareler, gerçek emisyon, destek temas sınırı ve yönlü yol
kanıtı aranır. Bu başsız yapısal kabul, premium görünüş veya ≥9/10 puan
anlamına gelmez. GPU çekimi yalnız Claude üzerinde güncel
`bash tools/vfx_stage.sh claude_r6` ile yapılır; 60 sabit motor karesi
koruması korunur ve varsayılan çağrı 12 grubun tümünü içerir.

**Tur 6 çekim saati düzeltmesi (Claude'un 08:15 talimatı):** Godot motor
seçeneklerini komut satırı API'sinde bırakmadığı için `--fixed-fps` argümanı
aranmaz. Çekim başlamadan sekiz gerçek `_process(delta)` örneği ölçülür;
her biri 1/60 saniye değilse çekim çıkış 2 ile reddedilir. Ölçümler GPU
indeksine yazılır ve doğrulayıcı tarafından da zorunlu tutulur. Aynı stage
girişi `--clock-check-only` ile GPU olmadan sınanır; bu seçenek görüntü
kanıtı üretmez. Araç oturumun `XDG_RUNTIME_DIR` değerini korur; uzun proje
yolunda Wayland soketi oluşturmayı dayatmaz. GPU çekimi ve bağımsız puan
kapısı açık kalır.

**Tur 6 ölçümü (başsız; görsel kabul değildir):** Sekiz zorunlu hedef yeşil;
VFX 2065/2065, performans 11/11, kapsam 242/242, düşman 371/371,
boyut 147/147, element akışı 1159/1159, kamp 881/881, gövdeler 86/86.
Python 471 geçti / 2 atlandı; çekim doğrulayıcısı 17/17, sayfalama 5/5,
aynı stage girişinde ölçülen saat regresyonu 3/3. Tam paket 132 dosyada
21985/21986; tek hata `meta_run_end` yeni run-id kontrolü. Sandbox gerçek
sonuç üretti; import 4 soket hatası, layout 8 hata girdisi ve yeni GPU
çekimi/bağımsız ≥9 puan kapısı açık. Kesin kanıtlar
`tests/artifacts/vfx_stage/round_6/current/` ve `ROUND_6.md` raporundadır.

**Tur 7 — Claude 23 Kasım 09:40 kapsam/boyut kararı (önceki AN10 VFX sınırını geçersiz kılar):**
Oyun mekaniği, hedefleme ve onaylı modeller değişmeden tek hedef temasının görünüş
yarıçapı 0,55–0,9; threshold burst 1,0–1,8; ölüm ≥0,8 dünya birimidir.
Mermi başı ≥0,25, iz ≥0,8 dünya birimi. Durum hedefi gövdeye sarılı,
gövdenin 1,5–2,5 katı yükseklik ve zoom 24'te ayırt edilir siluettir;
eski gövde+0,03 kuralı bütün VFX'e artık uygulanamaz. Gerçek mekanik alan
R'si ve kalkan kabuğunun gövde sınırı korunur. Vuruş yorumlayıcısının hedef
birimi 0,72 ve tavanı 0,9'dur; kart köşegeni, saçılma ve yükselme bütçelenir.
Paketler omurgadır: Binbun doğal hacim/hareketi ve kullanıcının flipbook kesitleri
birlikte oynar. Paletler ve Penpot UI sanatı değişmez.

**Uygulama adayı / ölçüm ayrımı:** Tur 7 temas ve burst tarifleri yeniden kuruldu;
bütün element burst örnekleri, steam/cast_ring ve eksik zemin girişleri vitrinde.
Aktörün doğuş tween'i çekim temizliğinde erken kesilince kalan yassı kök ölçeği
fixture'da gerçek Vector3.ONE'a geri yüklenir; kaynak/model ölçeği değiştirilmez.
Close=8, game=24; her örnekte altı farklı gerçek motor karesi ve ölçülen basis/yaw
vardır. Turned kamera gerçek rotate_step ile döner. Destek varsayılanı spec'ten
2,5 karo→5 dünya birimidir. Zıt stream yönü yeni ziyaret farkından okunur.
Rota UV'sindeki kalıcı akım teğet boyunca geriye akar; girdap gerçek anchor'a
iki yandan toplanır ve merkezde döner. Bunlar GPU kalite kabulü değildir.

Paket eşleme: `docs/design/vfx_pack_map.md`. R8 durum/ölüm, R9 mermi/bağ/kule/çağrı,
R10 alan içi ve eksik kapsam planı sürer. ≥30 Binbun / ≥45 flipbook kullanım testi
kayıt sayısından değil açık runtime katmanlarından ölçer; mevcut 17/34 eksikliği
başarısızlık olarak tutulur. Bağımsız her grupta ≥9 puan ve host kapıları olmadan
genel görev kapanmaz. Kesin komut/ölçümler ROUND_7.md teslim raporundadır.

**Tur 7 ölçümü (başsız; görsel kabul değildir):** Son kaynakla VFX 2610/2612;
iki hata yeni kullanım eşiğidir (17/30 Binbun, 34/45 flipbook). Performans 11/11,
kapsam 242/242, düşman 371/371, boyut 297/297, element akışı 1159/1159,
kamp 881/881, gövdeler 86/86. Tam paket 135 dosyada 22531/22533; aynı iki eşik
dışında başarısız kontrol ve script/parse hatası yok. Python 485 geçti / 2 atlandı;
çekim doğrulayıcısı 31/31, sayfalama 5/5 ve gerçek stage saat girişi 3/3 buna dahildir.
Sandbox 52 saniyede 71 doğan, 60 öldürülen, 0 sızan ve 1847,2 gerçek hasar üretti.
Import 4 soket ERROR, layout 8 hata girdisi; yeni GPU sayfaları ve bağımsız ≥9 puan
kapısı açık. Kesin kanıt `tests/artifacts/vfx_stage/round_7/current/` altındadır.

**Tur 8 — durum/ölüm uygulama adayı (REVIEW_7):** Bağlayıcı 1,5–2,5 H
sözleşmesinde H, onaylı düşman modelinin import/yerel dönüşümleri uygulanmış
mesh sınırıdır; gövde yarıçapı değildir. Durumlar gövde kartları + ayrı baş üstü
siluetle toplam 1,94 H kaplar. Atlasın yalnız dolu first/last aralığı oynar,
saydam kenarlar UV crop ile kaldırılır; kaynak pikseller değişmez. Kartların
fazları roll'dan ayrıdır. Burn gövde alevi/taç, poison kabaran sıvı, blind
başta çapraz kesit + duman kullanır; frozen dışındaki durumlar modeli boyamaz.
Gerçek model boyut probu burn/poison/blind için altı modeli ölçer. Bu geometrik
kanıt, zoom 24 GPU okunurluk kabulünün yerine geçmez.

Ash kısa yanma → çöken koyu parçalar → gecikmeli duman/zemin külü;
shatter erken kırılma → dışa ayrılan kırıklar; melt dik sıçrama → yere yayılan
sıvı olarak kuruldu. Ölüm ≥0,8 yarıçapı korunur; bütün ölümlere tek paket
sütunu eklenmez. Fire burst'te kapalı ImpactSphere ve merkez dolgusu gizlenir;
ışık temasının parçacık kapağı çıkarılır. Bunlar yeni GPU dizisiyle
karşılaştırılacak kompozisyon adaylarıdır, premium puan kararı değildir.

**Saat kararı / teknik uygulama:** Paket AnimationPlayer'ları manual advance(sdt)
ile ilerler; native parçacık speed_scale'ı oyun hızına (pause=0) bağlanır.
Vendor shader'larının kaynak kopyalarında TIME yerine kit'in yaşlandırdığı
pack_time kullanılır; relatif include'lar aynı kaynak konumundan çözülür.
Kaynak paketler değişmez. Tekrar kullanım native fazı sıfırlar; vendor'ın
animation_finished üzerinde kendi kendini çağıran play döngüsü kullanılmaz.
Eski motor CLI `--only "beam "`/`"death "` boşluğu kaybetse de tam grup seçer;
örnek adına göre arama tam örnek adıyla, yeni araçlar --group ile yapılır.

**Tur 8 tamamlama ölçümü (başsız + gerçek CLI; görsel ≥9 puan kapısı ayrı):**
Paket omurgası hedefi aşıldı ve ölçüldü: **33/30 Binbun, 48/45 flipbook**
(vfx_pack_usage 168/168; test_vfx 3869/3869). Boyut probu 8 yeni olay vakası
ekledi (rune/tower ≥0,45, kamp ödülü ≥0,55, çağrı ≥0,8; vfx_sizes 392/392).
Kamp ödülü artık kademeli bir tören: anlık flaş + simülasyon saatinde
gecikmeli 12 sahnelik ödül merdiveni (bb_loot_* yükselen, bb_ground_loot_*
zemin); tower_sell taş iadesi iki zemin ödülü çizer. Summon/unsummon
bb_simple_portal + bb_portal doğuş/çözülme anı; cast_ring gerçek paket dökümü
+ gerçek menzil R'de magic_circle zemin rune'u; charge bb_blank_charge kısa
ön oynaması; stun bb_hit_a döngüsü; çözülme bb_status_shatter mini (r 0,45).
Rüzgâr paleti nane yeşiline döndü (mid #9BEFC9, body #3FBF7F); iptal edilen
AN10 `target_extent_scale`/doc alanları veriden kaldırıldı; ateş/arcane/poison
alan yüzeyleri gerçek paket dokularına (bb_fire_area/bb_dark_area) taşındı.
Gerçek motor CLI sınırı `tests/python/test_vfx_cli_selection.py` ile 12 grubun
herbirinde kancanın birebir çağrısıyla sınıyor; beam/death GPU'da yeniden çekildi
(beam 12 PNG yalnız light beam; death 84 PNG yalnız 7 ölüm; doğrulayıcı
96 kare/16 dizi ok, sayfalar `tests/artifacts/vfx_stage/claude_r8/`).

**Açık genel kapılar:** R9 mermi native başları (bb_mprojectile_* 14 sahne),
zincir gövdesi ve kule/çağrı görsel detayı; R10 alan içi/rota paket
kompozisyonları ve kalan eşleme. R7'nin düşük grup puanları kapanmış sayılmaz;
Claude'un R8 tam grup çekimi, her grupta bağımsız ≥9 puan ve host kabulü beklenir.
Dış teslim artefaktı işçinin yazma kapsamı dışındadır; içeride CODEMAP dahil
66/66 replay makbuzu üretilir (SHA-256
55ce58355e65f369d6f0f5bf562b402c2942afece2c6c4cf28978a33ea18656c).

**Tur 9 — mermi/zincir/ışın/kule/çağrı paket omurgası (REVIEW_8):** Her elementin
mermi BAŞI artık farklı bir native Binbun sahnesi: basic_01..04 küre, javelin_01..04
mızrak, wave_01/03/04 dalga, bb_evil_projectile_01 kan, bb_fire_projectile_01 impact;
wave_02 zehirin namlu patlaması oynar — kayıtlı 47 sahnenin tamamı çağrılıyor ve her
baş ≥0,25 dünya yarıçapında ölçülüyor (lava blob/lav bağları 0,034'ten 0,30'a çıktı;
bullet bağı 0,36). Işın GÖVDESİ bb_base_beam sahnesi beam_length özelliğiyle
kaynaktan hedefe gerilir; zincir GÖVDESİ bb_zap_lightning_01 hop mesafesinde
ölçeklenir (taban sıçraması gizli) ve bolt atlas kartı a→b akar; ribbon yalnız
çekirdek çizgiyi tutar. Havuz hijyeni: take() durum döngüsünün atlas penceresini
(loop_first/last/uv_crop/loop_phase) her materyal altında koşulsuz sıfırlar; shader
kırpması yalnız kimlik dışı crop'ta çalışır — test_vfx_round9 aynı düğümün tek atım
ve döngülü başta tam pencereyle kullanıldığını kanıtlar. Durum silüetleri yeniden
kuruldu (burn ayrık diller, blind üç açık kesit, stun başta yıldız, imprint çift
sigil; 1,5–2,5 H korunur), kül ince aşınan dumana, burst kademeli star→cut→body→
residue + zemin halkasına döndü. vfx.mark() prosedürel torus yerine gerçek
yarıçapta dönen rune_ring zemin kartı; haste aurası arcane palet + zemin sigili
(boyut probunda haste_aura vakası); wind.push yön okuyan akış kartı; castle_leak
paket vuruşu; stun onset küp/literal kaldırıldı. Kamp ödülünün altı karesi artık
törenin BİTİŞİNİ kapsar (1,75 s; doğrulayıcı age ≥1,70 ve sıfır canlı paket şartı).
Bunlar uygulama adayıdır; zoom-24 görsel puan Claude'un r9 çekimiyle verilir.

**Tur 9 ölçümü (başsız; görsel kabul değil):** test_vfx 4134/4134 (içinde
pack_usage 216/216: 47/47 Binbun, 58 açık flip katmanı; sizes 411/411 —
link_lava/lava_blob/link_bullet 0,30/0,30/0,36 ≥0,25; round9 185/185), perf_vfx
11/11, visual_coverage 242/242, düşman 371/371, element akışı 1158/1158, kamp
881/881, gövdeler 86/86. Python 491 çalıştırılan / 2 atlanan / 0 hata (çekim
doğrulayıcısı kamp bitiş kurallarını da sınıyor). Ayrıntılar ROUND_9.md'dedir.

**Tur 10 — REVIEW_9 düzeltmeleri; işlev/okunurluk kapanışı (23 Kasım 2026):**

1. **Işın ucu dünyada tam hedefe oturur.** `_beam_body` yerel `beam_length`'i spawn'ın
   kök ölçeğine böler; native uç her kalınlık rampında (0,55–1,0) ve her mesafede
   `BeamEndPivot.global_position ≈ hedef` (test_vfx_round10 dört ramp/uzunlukta dünyada
   ölçer). Işın delme TEMASI artık yönsüz ışın silindiri değil: kesik + kısa flaş
   (`bb_slash` + `bb_beam` kart); ışın GÖVDESİ gerçek sahne olarak kalır, kullanım
   sayımına gövde omurgası (elements.X.beam / chain.body) dâhildir (47/47 sahneye dönük).
2. **Rün tak/çıkar GERÇEK soket yüksekliğinde.** `socket: true` katmanları çağıranın
   `socket_y`'sine (tower.orbit.position.y; current/prism G1 = 0,864/1,9008 dünya)
   bağlanır; zemin magic_circle zeminde kalır. Takma sokette TOPLANIR (charge AT
   sokette, yıldız taç, dönen rune_ring), çıkarma soketten AYRILIR (ring rise ile
   yukarı kalkar). Vitrin izolasyonu kule modelini `Tower.VIEW_SCALE`'e, rünü kanonik
   ölçeğine geri getirir (pop tween'i düz platform bırakıyordu) ve çekim indeksi
   `tower_evidence` taşır; doğrulayıcı gerçek gövde + gerçek soket konumunu şart koşar.
3. **Durum silüetleri (REVIEW_9-2):** blind = baş üstü AÇIK çapraz (iki bb_slash ±45°)
   + alçak pus; stun = başın çevresinde AYRI dönen hit_star yıldızları + altın taç;
   imprint = okunur rune taç sigili (0,6 H) + zemin dairesi; burn = gövdeyi ÖRTMEYEN
   dar yükselen diller (gövde görünür kalır) + alçak titreme; poison = sarma + üstünde
   damla taç TEK birim. Zarflar 1,5–2,5 H testte ölçülür; ölçek şişirme yok.
4. **Burst kompozisyonu (REVIEW_9-7):** ateş gövdesi = açık merkez çevresinde dört İNCE
   yükselen alev kartı (flames, rise ile tırmanır), geç artık seyrek lick; elektrik
   gövdesi = merkezden AYRILAN az sayıda yönlü elec_bolt dalı (çekirdeği ball pack
   taşır). Alt/üst boyut sınırları aynen testte.
5. **Ölüm külü İNEREK yükselir (REVIEW_9-8):** flip katmanlarına `rise` (dünya
   birim/saniye) eklendi; ash dumanı/yönlü kül simülasyon saatinde gerçekten yukarı
   taşır (test dünyada konum değişimini ölçer), yerinde büyüyüp sönmüyor.
6. **Çağrı (REVIEW_9-5):** portal ZEMİNDE açılır (bb_portal ground halkası) ve doğuş
   kesitleri modelin yanında küçük/alfa ile açılır — model örtülmez. Golem çekimi
   unsummon penceresinin İÇİNDE kare taşır (1,70/2,05 s ∈ 1,60–2,05); doğrulayıcı
   aktif unsummon karesi + emission kanıtı ister, python reddi/onay testleri vardı.
7. **Alan/rota içleri (REVIEW_9-9):** akım şeridi parlak merkez şerit + yumuşak kenar
   (yönlü akış), girdap İKİ yandan merkeze sıkışan intake + ayrı göz hacmi (shader
   mod 2/3 yeniden yazıldı); rota bantları 0,45 s'de bir İÇ flow kartı atar — akım
   gerçek teğet boyunca, girdap iki uçtan anchor'a (test yakınsamayı ölçer).
   tick üç element için iki vuruşlu kendi aksanı (fire/poison ≥ blood okunurlukta);
   support_heal müttefik gövdesinde yıldız + yükselen kıvılcım.
8. **Tam matris + temizlik (GLM-9):** vfx_size_probe 13 elementin HER impact/burst
   girişini ölçer (impact_<el>/burst_<el>; minimum 0,55/1,0, tavan 0,9/1,8 testte),
   tick_fire/poison/blood ve support_heal dâhil. Boş families.hit/area/"*" anahtarları
   ve ölü çağrılar kaldırıldı (unutulan satır artık testte düşer). Mermi döngü kartı
   küçük/alfa (native baş silueti okunur), fire/physical/lava wake'i daha az/düşük.
   Bilinçli istisnalar pack_map'te: focus prosedürel nişan UI'si; punch/golem_hurt
   tabansız küçük ipucu; camp_cleared hot = yeşil-beyaz ödül anı.
   Bunlar uygulama adayıdır; zoom-24 görsel puan orkestratör claude_r10 çekimiyle
   bağımsız verilir.

## VFX Tur 11 — RADİKAL YÖN kararları (23 Kasım 2026; TASK 17:00/17:10, REVIEW_10/GLM-10)
> **SUPERSEDED — 13 Aralık 2026:** VFX V4 (`docs/design/vfx/VFX_V4.md`) bu bölümün sprite/flipbook/paket/`vfx_styles_v1` hattını kaldırdı; yalnız tarih.

Öncelik dört grupta: ALAN + DURUM + KALICI ZEMİN + TICK. Diğer gruplar bunlar ≥8 görsel
puanı almadan sıraya girmez.

1. **Durumlar gövde malzemesiyle de boyanır (eski "modeller statüyle boyanmaz, yalnız
   frozen" kararı KALDIRILDI).** Her görünür durum düşmanı TEK paylaşımlı ShaderMaterial'i
   (`shaders/vfx/status_skin.gdshader`) `material_overlay` olarak taşır; mod, element iki
   tonu, gövde yüksekliği ve tik nabzı instance uniform'lardır — düşman başına materyal
   yoktur. Üstte ekran-sabit Penpot durum glifi + açık hale plakası durumu 24 zoom'da
   okutur. Durum paket döngüleri gövdeyi sarmaz: 1–1,5× gövde dar yükselen siluetlerdir
   (yanma dili, zehir kabarcık kolonu); native pack yalnız küçük yükselen parçacık
   katmanıdır. Öncelik: frozen > stun > burn > charge > poison > bleed > wet > cold/slow >
   blind > işaret ailesi. Durum bitince overlay, glif, hale ve fx kaydı kalkar.
2. **Tick = durumun nabzı.** DoT tik anında gövde-skin sıcak tonda TÜM gövdede çakar
   (st_pulse), üstteki glif büyüyüp söner, iki vuruşlu küçük aksan tamamlar (tek hedef vuruşunun 0,55 tabanı
   bu bağlı aksana uygulanmaz; üst sınır 0,9); hangi durumun tik attığı tek bakışta okunur. Vitrin tik satırı
   hedeflerinde gerçek yanma/zehir/kanama durumu kurar.
3. **Alan içi opak toon yüzeydir, ince çerçeve değil.** Gerçek yarıçapın tüm içi: açılışta
   kısa parlak dolu disk flaşı → merkezden kenara yayılan TAM opak sert kenarlı element
   deseni (aralar boş, gövde tonu koyu + parlak ikinci ton) → aşınma. Kenar kalın iki tonlu
   banttır (dış üçte biri hot). Işık alanının kimliği dönen heksagram + dikey ışık
   sütunudur. Dikey hacim (sculpt) 24 zoom'da siluet verir.
4. **Kalıcı zemin yaşayan yüzeydir.** Akım = rota boyunca GERÇEK şevron ok başları + dar
   parlak çekirdek; girdap = iki uçtan besleme + dönen sarmal + anchor'da duran göz;
   lav = koyu kabuk arası dolu sıcak kanallar; ateş izi = sert diller + dönen alev
   kartları. Rota iç nabzı eğriyi örnekleyerek atar (üç nokta uydurma yok).
5. **Çekim doğrulayıcı gerçek kanıt ister, uydurma eşik değil:** kule gövdesi = görünür
   (is_visible_in_tree) mesh + gerçek 3B bounds + gerçek soket yüksekliği; sabit "üç
   mesh" eşiği kalktı (gerçek current/prism gövdeleri iki mesh gösterir).
6. **Bilinçli taban kararları:** tick (tur 11 ölçümü: fire/poison 0,576, blood 0,5184) ve support_heal
   (tur 11 ölçümü: 0,3024; tarif yıldızı 0,42) tabansız küçük aksanlardır — asıl okumayı skin nabzı ve glif taşır
   (pack_map'te belgeli). Meteor izinin ölçülen uzunluğu 0,55 < 0,8; bu açık mermi grubunun işidir, bu turun kapsamı
   dışında sıradadır.

## VFX Tur 12 — REVIEW_11 düzeltme adayı (23 Kasım 2026)
> **SUPERSEDED — 13 Aralık 2026:** VFX V4 (`docs/design/vfx/VFX_V4.md`) bu bölümün sprite/flipbook/paket/`vfx_styles_v1` hattını kaldırdı; yalnız tarih.

Bu bölüm uygulanan tasarımı kaydeder; GPU ölçümü ve sanat kabulü değildir. Öncelik dört
grupta kalır; diğer sekiz grubun açıkları bunlar ≥8 olmadan ertelenir.

- Durum: burn/poison native dolu yüzeyleri render katmanından çıkarılır (zehirde Aura,
  Ball ve Core dahil); sahnenin 12 seyrek parçacığı sonlu 0,6 s yükselen yörüngededir.
  Ölçüm artık istek yarıçapını kullanmaz: alt ağaç mesh köşeleri + parçacıkların ömür
  boyunca muhafazakâr yörünge zarfı. Shader piksel taşması için host GPU çekimi gerekir.
- Tik: kalıcı overlay önceliği korunur; tik elementi instance renk VE desen moduna
  taşınır. Kısa tik glifi sönerken kalıcı glif geri gelir. Farklı element tikleri aynı
  düşmanın tek debounce anahtarı yüzünden birbirini yutmaz. Küçük aksana yeni/keyfî taban
  eklenmez; 0,55–0,9 vuruş sözleşmesinde olduğu iddiası kaldırıldı.
- Skin deseni kit.time ortak uniform'uyla duraklar ve 3× ilerler. Kozmetikler kapatılınca
  skin/glif/hale ve pulse/loop kayıtları temizlenir; açılış yalnız canlı durumları kurar.
  Öncelik: frozen > stun > burn > charge > poison > bleed > wet > cold/slow > lit/blind
  > shred/prime/imprint/mana_mark.
- Alan: ateşin opak koyu kabuğunda parlak çatlak + ayrık dar alev; arcane üç gerçek
  yükseklikte ters yönlü dönen paket rün yüzeyi; ışıkta tek merkezî dar sütun. Gerçek R
  korunur, açılış diski kalıcı kompozisyonun yerine geçmez.
- Kalıcı zemin: girdapta anchor'da tutulan ayrı göz ve açık sarmal kaburgalı 1,3 birim
  huni; iki uçtan akış oraya beslenir. Lavda opak koyu kabuk + sıcak kanallar + dört
  kabarcık hacmi; ateş izinde dar dik diller + bitişte kül rengi/aşınma. Rota testi her
  bacak/kartı ve virajda hareketin ara konumlarını sınar.
- Dış teslim: kopyadaki mkdiff CODEMAP'i korur. Bu işçi ana orkestratör dosyasını
  değiştiremez; iç patch makbuzu dış diff eşitliği diye sunulmaz. Dış üretim/yeniden
  oynatma ve GL Compatibility çekimi orkestratör kapısıdır.

**Tur 12 başsız ölçümü (görsel kabul değil):** son test_vfx 4765/4765 (16 dosya,
round12 173/173), perf_vfx 11/11, visual_coverage 242/242, test_enemy 371/371,
vfx_sizes 692/692, vfx_element_flow 1159/1159, camp 881/881, bodies 86/86;
her pakette script/parse 0 ve bilinen Dummy kapanış ERROR 5. Python 493 unittest:
491 PASS / 2 SKIP / 0 hata, çıkış 0. Boyut makbuzu 413 satır; gerçek model/native
zarfıyla 18 durum satırı yaklaşık 1,60–1,80 H. Tikler 0,576/0,576/0,5184;
support_heal 0,3024. Sandbox gerçek JSON verdi; import soket ve tabandan eksik
varlıkların layout kapısı açık. Ayrıntı/komut/loglar ROUND_12.md'de.

## Supporter sistemi v1 — yalnız backend (24 Kasım 2026)

Kaynak: kullanıcı isteği (24 Kas) + `docs/design/supporter/RuneCraft_Supporter_Sistemi_14_Kule_Uygulama_Plani.md`.
Ayrıntı ve tablo: `docs/design/supporter/SUPPORTER_V1.md`.

**Kararlar**
- `role` kaydı: `data/tower_bodies_v2.json` içindeki 14 gövdenin hepsi `role: attacker`. 14 Supporter gövdesi
  `data/supporter_bodies_v1.json` içinde; `scripts/bodies.gd` bunları yükleme anında aynı gövde kaydına `role: supporter`
  olarak ekler (envanter, birleştirme, mağaza havuzu, açılım, kayıt yeni kod istemez). Eski Rezonans (aura) gövdesi
  Attacker olarak kalır; `support_resonator` ayrı kimliktir.
- Supporter hiç saldırmaz: `tower.step` erken döner; `combat.deal` kaynağı Supporter olan hasarı reddeder
  (`support.invariant.blocked_damage`). Eklenen hasar payı Attacker'ındır; pay `support.<tid>` ve
  `damage_ledger.support` olarak ayrıca yazılır (İşaretçi/Rezonans ile aynı kanal).
- Rün → destek: ikinci bir rün kataloğu yok. `data/support_projections_v1.json` her yeteneğin **v4 operatörüne** göre tek
  genel projeksiyon tablosu tutar (plan §3.4'teki “operatör tabanlı varsayılan projeksiyon”). 14 rün × 5 = 70 yeteneğin
  hepsi dost ve düşman modunda çözülür; bilinmeyen operatör `UNRESOLVED_SUPPORT_PROJECTION` hatasıdır (test).
- SupportProgram: derinlik 0 = ana rün (koşulsuz; dost: Attacker'ın zaten o etiketi taşıyan hasarına çarpan,
  düşman: alandaki düşmanlara o etiketten fazla hasar). Derinlik 1 = ilk graft (dost: Attacker ebeveyn etiketlerini
  üretmeli; düşman: düşman son `window_s` = 3 sn içinde ebeveyn etiketli hasar almış olmalı). Derinlik ≥ 2 = ebeveynin
  kendi olayında çalışır (dost: ebeveyn ailesinin olay yuvasında küçük dönüşüm; düşman: ebeveyn olay ops'unun hedefinde).
- Operatör türleri (genel, kule/rün çifti kodu yok): dost `amp`, `extend` (+tamsayı / ×çarpan, gerekirse 0→1 `grant`),
  `status_patch`, `speed`, `range`; düşman `vuln`, `slow`, `armor_down`, `heal_cut`, `control_taken`, `hop_refund`, `jolt`.
- Kapsama sağlayıcıları (gövde verisi): circle, annulus, cone (8 yön, en yoğun yöne otomatik, 1 sn histerezis),
  attacker_area (yakın Attacker'ların gerçek zemin alanları), overlap (en az iki başka Supporter'ın gerçek kapsaması),
  graph (en yakın Attacker zinciri), triangle (kendisi + en yakın iki Supporter; yoksa “eksik bağlantı” düşük etkinlik).
  Saat: always / pulse / dwell / threshold. Hedef politikası: kapasite, (mesafe², id) sıralaması, tutma süresi, İz
  Sürücü'de hedef değişim boşluğu. Oyuncu yalnız Dost/Düşman seçer (kule kartındaki mevcut hedef düğmesi).
- Yenileme 5 Hz (`refresh_s` 0,2) + yapı/satış/rün/mod değişiminde anında (invalidate); kare başına tarama yok.
- Yığılma C: amp/vuln etiket başına toplanır (tavan 0,8 / 0,6), tamsayı ekleri toplanır (tavan 2), çarpanlarda güçlü
  olan, aile başına tek grant/dönüşüm (güçlü olan), yavaşlatma/zırh/iyileşme kesme/kontrol en güçlü; Sarsıntı
  durma sürerken birleşir. Supporter → Supporter doğrudan sayısal buff yok (dost hedefler yalnız Attacker).
- **Sarsıntı (Jolt)**: 0,12 sn durma (`combat.control_dur` direncinden geçer) + 0,9 sn smoothstep toparlanma; diğer
  yavaşlatmalar üstünde kalır, donma/sersemleme 0'da tutar.
- Ağaçlar: Lütuf'a 14 tekil Supporter açılımı (`sub: supporter`; Çekirdek 1 puanla kökten erken erişim, Alan
  Rezonatörü eski Rezonans hattından da açılır, Takımyıldız efsanevi erişim ister). Uzmanlık'a ST8'in beklediği aura
  dalı yerine iki genel düğüm: ST11 Destek Yoğunluğu (`support_potency` +%10), ST12 Geniş Kapsama (`support_radius`
  +0,5 kare). Lütuf toplamı 73 → 90 puan; seviye eğrisi `tools/meta/level_sim.py --write` ile yeniden ölçüldü
  (a 37,63, p 1,00, en yüksek seviye 91).
- Görsel: model standart kule (yer tutucu), ikon mevcut gövde glifleri (yer tutucu), Sarsıntı VFX olayı
  `support_jolt` (görüntü kancası; şimdilik özel efekt yok). Kapsama önizlemesi/aura VFX sonraki tur.

**Bilinçli farklar / sınırlar (v1)**
- Python referans simülatörü Supporter'ı modellemez; Supporter içeren tarif Python paritesinin dışında
  (tüm mevcut parite testleri Supporter'sız).
- Crater dönüşümü olayın gücünün küçük bir payını (`transform.share` 0,35, yarıçap ×0,6) alan olarak verir; hop
  hasarının kendisi düşürülmez (bütçe paylaşımı yaklaşık). Kritik yeniden atılmaz (aynı anlık görüntü).
- Eşik gövdesinin koşulu hedefi bilinen sorgularda (hasar, uzatma) değerlendirilir; hedefsiz hız/menzil katkısı yok.
- Sarsıntı ve Supporter durumları kayda yazılmaz (yalnız gövde, derece, rün, mod); yüklemede yeniden hesaplanır.
- Sayılar plan başlangıçlarıdır; denge ölçümü yapılmadı.
- **Kale rafı (kullanıcı, 24 Kas):** koşu başına tohumdan 4 rastgele **common** gövde, en az 2'si Attacker, kalan ikisi
  her iki rolden olabilir (Supporter yalnız `supporters_v1` koşularında). Açık common Attacker 2'den azsa Attacker
  yuvaları en düşük açık Attacker nadirliğinden dolar (yeni hesapta yalnız Nöbetçi common olduğu için). Veri:
  `tower_bodies_v2.json` `castle_shelf`; kod `Bodies.castle_shelf`. Tüccar/paket havuzları değişmedi.

## Oyun testi geri bildirimi — mekanik kararları (24 Kasım 2026)

Kullanıcı: "ıslanma, chill, yanma gibi elementler şekil değiştirmemeli (elektrik bounce'a yanma ekliyorsam sektiğinde
yanma uygulasın, elektrik yaması değil)"; "ateş açıklamasında şartsız iz bırakır diyor ama böyle olmuyor — açıklamayı
değil mekaniği düzelteceğiz".
- **K-V4-09 değişti:** aşılanan (Mode A, G2–G5) **statü** ops'u (ApplyStatus: yanma, ıslatma/prime, yük, …) donörün
  kendi elementini korur; diğer yükler (vuruş, alan, çatal, dalga) ev sahibinin elementini almaya devam eder.
  `rune_lib._compile_graft` + `resolver._compile_graft`; 130 senaryo fikstürü üreteçten yeniden üretildi.
- **Prime (aşı ıslatması) tüketimi:** artık yalnız sahibi kuleyle eşleşir (element şartı kalktı, çünkü ıslatma suda
  kalıyor); uygulandığı simülasyon anında tüketilmez (aynı olayın alt isabeti kendi ıslatmasını yemez).
- **Ateş İzi:** yanan düşman izi koşulsuz bırakır — ilk parça tutuşma anında düşer, sonra yürüdükçe / beklerken devam
  eder (Godot `combat_statuses.apply_dot`, Python `sim.burn_trail_piece`). Donmuş Python eser-öncesi taban
  (`tests/fixtures/artifact_no_owned_python.json`) fire3 satırında yeniden donduruldu (iz hasarı 28,8 → 41,4).
- Yapı ödülleri: mağara rünü koşunun rün derece sınırına kırpılır; C01 erzak eseri yalnız açık aileleri verir.
- Kale rafı / Supporter kapsama göstergesi / radyal ağaç eşit açı / hız butonu oranı / fiyat plakası: UI düzeltmeleri.

## Düşman hissi, hız aralığı ve daha kompakt harita (26 Kasım 2026)

**Kullanıcı kararı (provisional hız sayıları):** yeni düşman modellerine göre VFX/durum ankrajları gerçek AABB'den
türetilir; düşmanlara yalnız görüntü amaçlı yürüyüş/bekleme/darbe-sarsıntısı/ölüm animasyonları eklenir; gruplar
yan yana tek çizgide ve köşeyi birlikte dönmez; hızlı/orta/yavaş hız farkı biraz daraltılır; büyük harita biraz küçültülür.

- **Gerçek AABB ankrajları (görüntü):** `Enemy.metrics_for(kind)` her onaylı düşman GLB'sinin ölçeklenmiş dinlenme AABB'sini
  (boss ×1,15, shielded ×1,05 dâhil) önbellekler. `Kit.body`, `VFX.hit_point`/`hit_height`, `burst`/`puff` (düşman çağrılarında),
  `freeze` buz kabuğu, `mark`/`focus` baş üstü işareti, `_shield` küresi, HP/kalkan çubukları (`bar_home`), `StatusGlyph`
  ve `status_skin` `st_y0` sabit sayılar yerine gerçek model sınırlarını kullanır.
- **Düşman animasyonları (görüntü):** yürüyüş/bekleme/darbe-sarsıntısı `model` düğümünde çalışır (kök `position` zeminde
  kalır; gölge, aura halkaları ve zemin glifleri zıplamaz). Tür karakteri: fast hızlı zıplamalı, brute/boss ağır sallantılı,
  mage süzülen. Altın açı fazı eşzamanlı sallanmayı önler; sis altındaki görünmeyen düşmanlarda animasyon atlanır.
- **Doğal yürüyüş + hız farkı (oynanış; Godot + Python ortak spec `data/rune_mechanics_v1.json`):**
  - İki kök neden çözüldü: (1) taban hız makası (`fast` 2,10 vs `brute` 0,80 / `boss` 0,60 → 3,5×) ve (2) yalnız `fast`
    türündeki kamp başı +%20 hız ölçeklemesi (`camp: 0.2, cap: 3.5` → 6. kampta 3,50 vs 0,60 = 5,83×).
  - Yeni ortak hız tablosu: `fast` **1,45** (`camp: 0.03, cap: 2.2` → 6. kampta 1,67), `normal` **1,00**, `mage`/`support`
    **0,95**, `shielded` **0,88**, `brute` **0,84**, `boss` **0,72** (tavan **2,2**).
  - Godot'ta her düşman (boss hariç) kimliğinden deterministik **±%4 hız varyantı**, **±0,045 karo yanal sapma** ve çoklu
    sıra doğuşunda küçük güvenli boylam kaydırması (0–0,12 karo) alır; böylece gruplar doğal çözülür ve köşeleri tek
    blok dönmez. `Enemy.scaled_stats` ve Python `enemy_scaling.scaled_stats` saf tür istatistiklerinde birebir kalır;
    per-enemy varyant yalnız Godot çalışma zamanı katmanıdır (1B Python referansında şerit/sıra yoktur).
- **Daha kompakt büyük harita:** `data/world_v1.json` `compact_size: 52` (eski `size: 64` korunur). Yeni koşular
  `campaign.run.modifiers["compact_world_v1"] = true` bayrağıyla **52×52** haritada başlar (`game.new_runs_compact_world`).
  Eski 64×64 kayıtlar ve donmuş test fikstürleri (`tests/run_all.gd`) 64×64'te kalır; 300/300 tohum `validate_worlds` ile
  doğrulandı (yol 136–175 karo, ortalama 147 ms).


## Tılsım Çantası (S02) artık ayrı bir eser (27 Kasım 2026, Claude)
**Kullanıcı:** "bu ikisinin olayı ne, aynı şeyi yapıyorlar; aynı işi yapan iki farklı artefakt var, bir de farklı
yazımları var — bağlı olduğu her yerde düzeltelim." S01 Geniş Heybe ve S02 Tılsım Çantası ikisi de 4 kule cephanelik
yuvası açıyordu (S02'nin pasif yuvaları VN3-2b'de kuleye çevrilmişti, "denge incelemesi bekliyor" notuyla). Karar:
S01 tek cephanelik eseri kalır; S02 Tılsım Çantası = her kamp bossu, açık rün ailelerinden rastgele bir G1 rünü (hesap
derece sınırıyla) rün çantasına bırakır, çanta doluysa 40 mana. Kamp bossunda tetiklenen diğer eserlerle çakışmaz (C04
mana taşı, R06 kale iyileştirme, S03 taş). Koşu tohumu + boss dalgasıyla belirlenir. Yalnız ekonomi/Godot tarafı;
Python savaş referansı etkilenmez. Etkilenen: `data/artifacts_v1.json`, `scripts/artifacts.gd` `_charm_bag_rune`,
yerel EN/TR (`artifact_S02_desc/_short`, `artifact_charm_rune`), `tests/test_artifacts_v2.gd`.


## Her koşu 6 açık eser yuvasıyla başlar (27 Kasım 2026, Claude — kalite sözleşmesi §2)
**Kullanıcı onaylı sözleşme:** temiz hesapta bile koşu 6 kullanılabilir, boş eser yuvasıyla başlar; kapasite, eser
kazanımı/rarity/aile açılımından ayrıdır. Karar:
- Taban kapasite `data/meta/progression_v1.json` `artifacts.base_slots = 6`; tek hesap yeri
  `scripts/meta/tree_engine.gd` `derived()` = `clamp(max(base, Lütuf yuvası) + Uzmanlık farkı, 0, 8)`. HUD kemeri,
  ödül/değiştirme akışı, `artifacts.slot_limit()`, kayıt anlık görüntüsü hepsi bunu okur.
- Gerçek üst sınır 8 kalır (`data/artifacts_v1.json` `slots`). `GA_first` artık yuva vermez, yalnız kazanımı açar
  (common + temel aile) — mevcut "ilk kutsal eser" kazanım kuralı korunur, yalnız kapasite kısmı ayrıldı.
- Anlamsızlaşan `GA_slot3..GA_slot6` silindi; `GA_slot7` önkoşulu `GA_first`, `GA_slot8` önkoşulu `GA_slot7`.
  `grace_spent()` yalnız var olan düğümleri saydığı için bu düğümleri almış hesaplar puanlarını kendiliğinden geri
  alır (göç idempotent); v1 DA08 sahibi 8 yuvasını korur. Kayıtta kapasiteden fazla eser varsa hepsi kalır, yeni
  eser sığmaz (eşyalar önce).
- Uzmanlık SE5 (−1 yuva) artık 6 tabandan düşer (5); SE6 hâlâ türetilmiş 8 ister.
- Ekonomi: seviye eğrisi (a = 37,63) DEĞİŞMEDİ (`tools/meta/level_sim.py --keep-curve`); ağaç 5 puan küçüldüğü
  için en yüksek seviye 91 → 86, ortalama oyuncu tüm alt ağacı 35 yerine ~32 koşuda bitirir (ölçüm:
  `progression_v1.json level.measured`). Açık karar olarak raporlandı.
Testler: `tests/test_relic_capacity.gd` (yeni), `test_meta_unlocks`, `test_trees_v3`, `tests/python/test_trees_v3.py`.


## Kalite geçişi — inşa blokları, karışık dalga salımı, rozet LOD, E02, oynak testler (27 Kasım 2026, Claude — sözleşme §3/§6/§7/§9)
- **İnşa animasyonu (§3):** tek boru hattı korunur, blok 2³ → 6³ voksel; her blok içerdiği model vokseline kırpılır,
  rün (GLOW) hücreleri ayrı blok olup en son yuvaya oturur; beyaz parlama yok (sıcak yerleşme 0,45). Süre 1,45 → 1,5 s.
  Ölçüm (`tools/voxel_build_stats.gd`, 84 model): kule başına kutu 1918 → 256, havadaki en çok kutu 903 → 171.
  Yalnız görünüm; kule ilk andan çalışır.
- **Karışık dalga salımı (§6):** ölçülen neden sıralama değil zamanlamaydı (ordu ~6–30 s'lik patlamayla çıkıyor, 1,45×
  hızlı birimler yolun ortasında %92–96 ordunun önünde). Spec `waves.mix_release` (yok/kapalı = eski akış): hızlı
  birimler ordu sırasına eşit dağıtılır (tohumlu) ve her biri yolunun %60'ında orduyla buluşacak kadar bekletilir;
  bekletilen birim eski anında kadans payını harcar, böylece diğer birimler eski zaman çizelgesini korur. Sayı, tür,
  HP, ödül, hız, hedefleme değişmez; kayıt ortasında dalga baştan başlar (plan tohumdan). Python referansında spawn
  zamanlaması yok (yalnız birlik listesi, değişmedi).
- **Rozet LOD (§7):** kamera boyutunun sürekli fonksiyonu (28 → 48), uzakta rozet %68 boyut ve 4 → 2 yuva; boss ve
  seçili düşman her zaman tam sıra; durum/süre verisine dokunulmaz.
- **E02 `stun_icd`:** güncel stun kuralında ICD yok (eski rün op'unun `icd` parametresi vNext'te kalktı); hiçbir yer
  yazmadığı ölü kontrol iki çalışma zamanından da silindi, davranış aynı. Yeni kural uydurulmadı.
- **Oynak/kırık testler:** `meta_run_end` — koşu kimliği global RNG'den geliyordu (test koşucusu her oyundan önce
  tohumluyor) → kendi üreteci + süreç sayacı. F114 — mekanizma doğru (yalnız zincir sekmesiyle gelen öldürme OnKill
  tetikler; ayrı test eklendi), senaryo penceresi sınırdaydı (ilk sekme öldürmesi ~13,7/15 s) → F008/F113 gibi 1200 kare.
- **Neon entegrasyon düzeltmeleri:** VFX duraklatma kısayolu LOD'u ve alan görsel senkronunu atlıyordu; düşman tür
  önbelleği spec içeriğini izlemiyordu; yapı ekranı her HUD yenilemesinde tüm ipuçlarını kapatıyordu — üçü düzeltildi.

## UI tasarım kuralları — yerleşim ve kartlar (27 Kasım 2026, kullanıcı; Final Polish Pass)
Bağlayıcı; her yeni/yenilenen panelde uygulanır.
- **Rozet / hap / fiyat etiketi çerçeveye değmez:** FREE, fiyat, miktar, nadirlik ve benzeri her rozet kart ya da panel
  çerçevesinin iç kenarından en az **10 px** içeride durur (kartın dış kenarından 16 px). Kenara yapışık tam genişlik
  bant yok. (Kullanıcı: "Free ya da price badge'i border'a değmesin, bu tarz şeyleri tasarım kurallarına ekle.")
- **Başlık bandı paneli aşmaz, ortalıdır:** yazı panel genişliğine sığana kadar küçülür; bant hiçbir zaman panelden geniş
  olmaz ve kaymaz. Yapı/olay pencerelerinde bant yüksekliği **64 px** (2x Penpot görselinden eşit oranda küçültülür,
  emblem ezilmez); büyük ekranlar (koşu sonu, boss eser ödülü) 88 px.
- **Kartlarda kısayol numarası (1 2 3 4) gösterilmez;** klavye kısayolları çalışmaya devam eder.
- **Seçim kartları dolu ve canlı:** kartın asıl görseli (yapı render'ı, ikon) kartın büyük kısmını kaplar; boş kuyu, ince
  alt hap ve yan yana tekrar eden çerçeve yok. Yapılar zemin karosu (çim kaidesi) üstünde durur; miktar büyük rakamdır.
- **Tek seçenekli olay = kompakt pencere:** kart + aynı şeyi söyleyen ikinci metin yok; eylemi altın buton bir kez söyler,
  maliyet de butonun içinde.
- **Kırmızı yalnızca risk:** kırmızı başlık/çerçeve yalnız risk olaylarında (Sunak, Seraph, kayıp); yapı seçim kartları nötr.
- **Pasif buton metni okunur** (gri yüzeyde koyu mürekkep, ≥ 4:1); lore metni açık ve konturlu.
- **Boş eser yuvaları altıgen** (eser kimliği); rün ve kule yuvaları sekizgen kalır.

## Final Polish Pass — oynanış ve arayüz kararları (27 Kasım 2026, Claude; kullanıcının ilettiği değerlendirme + pass içi istekler)
- **İlk Kutsal Eser başlangıçta açık:** `GA_first` 0 maliyetli `start_open` düğüm; temiz profil ilk kamp boss'undan common
  temel eser kazanır. Nadirlik arşivleri ve aile paketleri Lütuf düğümü olarak kalır; düğümü almış hesaplar 1 puanını geri
  alır. Ağaca düğüm eklenmedi, XP eğrisi aynı (`level_sim.py --keep-curve`) → en yüksek seviye 86 → 85.
- **Karışık salım v2:** fast birimlerin buluşma noktaları tek %60 yerine `waves.mix_release.meet` [0,2–0,95] bandına
  katmanlı + tohumlu karışık dağılır (`game.gd mix_meet_points`); `at` v1 yedeği. Sayı/tür/hız/HP/ödül aynı.
- **Mağara:** derinlik plakası bulunulan derinliği gösterir, sonraki derinlik ve fiyatı yalnız eylem butonunda
  ("N. derinliğe in" + mana/taş). Taşınan ganimet panelin üstünde belirip altyazısız torbaya düşer (envantere değil).
- **Hasar paneli:** bu dalgada hasar yokken son dalganın kuleleri ("Hasar · Son Dalga"), yükleme sonrası harita toplamı;
  satır hover'ı dünyadaki kuleyi işaretler (gövde nabzı + kule tepesinde altın voksel elmas).
- **Düşman seçimi:** tıklama kapsülü ölçülen modelin ayak→baş sınırı ve yarıçapı (eski sabit 0,25 birim yeni uzun
  modellerde gövde/kafa tıklamalarını kaçırıyordu), uzak zoomda ≥ 10 px.
- **Kullanılmış yapı:** düz gri yerine modelin kendi renkleri doygunluğu düşük + ışık sönük (`shaders/structure_spent.gdshader`).
- **Büyücü hız aurası:** daha soluk; üst üste binen halkalar 1/√n soluklaşır (yarıçap gerçek kalır).
- **Ödül uçuşu:** çoklu ödül 0,24 s arayla, inişte kısa v8 PCM sesi (nadirlik/derece kalitesinde), eser kemerinde yuva nabzı.
- **Destek kulesi ikonları:** 14 destek kulesi saldırı kulelerinin ikonlarını ödünç alıyordu; ortak taban çizgili 14 yeni
  Rün Dili glifi (`production/ui_design/tools/support_rune_glyphs.py` → `tower_rune_glyphs.json`). Penpot panosu + export
  (`build_tower_runes.py`, `export_icons.py`) Penpot eklentisi tarayıcıda açıkken yapılır.

## RuneCraft 2D Factory — UI kaynağı Penpot'tan JSON tanımlarına geçer (29 Kasım 2026, kullanıcı)
- **Yeni 2D varlıkların tek kaynağı** `tools/asset_factory_2d/` içindeki insan-okunur JSON tanımları (tokenlar, primitifler,
  bileşenler, ikonlar, hareketler, desenler, ekranlar); CLI öncelikli, deterministik, içerik adresli önbellek. Penpot, Figma ve
  tarayıcı tabanlı editörler artık kaynak değil ("UI yalnız Penpot" kuralının yerini alır).
- **Göç kademeli:** mevcut Penpot exportları (`assets/ui/`) ve `ui/skin.gd` yolları, karşılığı fabrikada onaylanıp
  yayınlanana kadar oyunda kalır; başarılı öğeler erken değiştirilmez. Palet, Cinzel + Noto fontları ve Rün Dili kimliği korunur.
- **Onay kapısı:** tasarım dili + token sistemi (1. ana sayfa) kullanıcı onayından önce kilitlenmez; bileşen seri üretimi ve
  ekran değişimi onaydan sonra başlar. Altyapı işleri (şema, önbellek, render işçisi, QA) kapıyı beklemez.
- **3D/voksel hattı değişmez** (`work/tower_forge`, `structure_forge`, `production/tools`); 2D fabrika yalnız onun mimari
  kalıplarını (küçük DSL, parça kiti, kodda sert kural denetimi, hızlı CPU önizleme, makbuz/manifest) örnek alır.
- **UI ölçeği gerçeği:** `hud.gd DESIGN_SCALE = 1.0`, ölçek ayarı yok (AO1); pencere 1920×1080 tabanından `canvas_items` +
  `expand`. Çekimlerdeki 75/85/100/125 % yalnız araçta taklit edilir.
- **Penpot tamamen kaldırıldı (kullanıcı, 29 Kas):** bir daha kullanılmayacak. Araçlar `production/archive/penpot_2026-11-29/`
  (geçmiş için); Python takımından Penpot testi çıktı. `assets/ui/` PNG'leri eski varlık olarak oyunda kalır.
- **Sıfırdan tasarım dili (kullanıcı, 29 Kas):** mevcut UI tasarımları referans değil — yalnız **renk paleti** korunur.
  Çerçeve/panel geometrisi, butonlar, yuvalar, kartlar, bantlar, tooltip, tipografi, ikon stili ve hareket karakteri
  yeniden tasarlanır. İstisna: craft alanı (radyal masa + ritüel) beğeniliyor, referans alınabilir.
- **Yön F — Kadim Rün Taşı (kullanıcı, 29 Kas):** yeni UI dili F: koyu benekli granit + oyma oluklar + parlayan camgöbeği rün
  kanalları + element renginde parlayan oyma yuvalar; başlık Eczar 700, metin Nunito. Rün ikonları oyunun 3D voksel render'ları
  olarak kalır. Bileşenler tek malzemeyi tekrar etmez: granit+kanal yalnız ana paneller; açık lavanta rün taşı plakalar/lentolar/
  aktif sekme; kabartma tablet kartlar; obsidyen cam tooltip; altın metal birincil eylem. Kurdele/kırlangıç kuyruk ve piksel basamak yok.

### RuneCraft 2D Factory — 1. onay kapısı geçti, uygulama başlar (29 Kasım 2026)
- Kullanıcı: "UI konseptleri tamam, şimdi uygulamaya başla; tokenlerini gözden geçir, komponentlerini oluştur, elementlerini oluştur." → `docs/asset_factory/review/01_design_system/APPROVED`.
- Onaylanan: yön F (Kadim Rün Taşı), işlenmiş 3D rün ikonları + yörünge boncukları, craft sekmesi = "Orbit Seal" sunağı (D+C: açık taş kenar + oyma yazı, demir tekne + kazınmış mühür, ana rün renginde erimiş halka, pota) ve katmanlı aşı yayları (1. katman yetenek yuvasında, 2. ve 3. katman dış yaylarda, kısa kanal + yay, ışık halesi yok).
- Tasarım yetkisi yalnız Claude'da; ajanlar `docs/asset_factory/COMPONENT_CATALOG.md`'deki girdileri birebir uygular, belirsizliği rapora soru olarak yazar.
- Token revizyonu: 16 v1 kalıntısı silindi (`color.brick.*`, `color.frame.*` (face hariç), `border.rim*`, `border.lip*`), `craft.*`, `inventory.*`, `motion.craft.*` eklendi (445 token).

### R‑1 HUD kabul geometrisi (29 Kasım 2026)

- `tests/ui/run_ui.gd` kule kartı konum ve alt boşluk denetimleri Batch D v2 `card.tower/f2_hud` değerlerini kullanır.
  Onaylı kart 420×316 px, ekranın sol/alt kenarlarından 24 px içeride. Eylemler y=258–302 px, alt boşluk 14 px.
  Önceki 456×372 × 0,84 ölçüsü ve 24 px Penpot taş kenarı seçili kule tasarımından çıktığı için bu iki görsel beklenti değişti.
- `tests/test_toast.gd` artık `RichTextLabel` üzerinden aynı satır, konum ve saydamlık denetimlerini yapar.
  Fabrika toast'ında sayılar ve mesaj farklı yazı stillerine sahip olduğu için metin bileşeni değişti.

### No scrollbars in the game (29 November 2026)
The user's words: "Oyunun hiçbir yerinde scroll bar istemiyorum; ölçekleri ona göre ayarla" ("I don't want a
scrollbar anywhere in the game; adjust the scales to fit").
- Every panel and list fits its content without scrolling. Cells shrink to fit (the craft panel uses 8 columns of
  50 px for 24 runes, 16 tower cells and 8 artifact slots). Long lists show the top N or page with arrows.
- Slot counts always come from the data (`INV_SIZE`, `armory.per_kind`, `MAX_ARTIFACT_SLOTS`) and are never
  reduced for layout.

### HUD v3 in the game (29 November 2026)
The user said: "tasarımları oyuna sen aktar" ("you move the designs into the game yourself"). Claude is implementing
HUD v3 directly in `ui/`. The spec is COMPONENT_CATALOG "HUD + panels v3". The art comes from the factory
(`hudv3.*` components, `icon.ui.{skull,hammer,scales,castle}`).
- Top row:
  - The keeper (`ResourcesPlaqueV8` band + `RunMetaPlaque` hexagon medallion; XP on its border).
  - The wave crest (`WavePlaque` band + `WaveMedallion`; wave progress on its border; boss pip + enemy cells).
  - The top-right `TopKeys` band, holding the tab keys and the menu key.
  - The `BossBanner` under the crest while a boss is alive.
  - The castle medallion (`castle_bar.gd`, option B).
- `style_v8.PANEL_TOP` / `rune_ui.PANEL_TOP` moved from 76 to 112, because the right panel starts under the 76-high
  top band.
- The camp inspector no longer has its own scaled boss view. Bosses show the normal health row, and the banner
  carries the boss HP.
- Test changes, with reasons:
  - `test_campaign` "map and boss text fit existing plaque" became "boss wave: number fits the crest medallion,
    boss text in its tooltip, lit pip". The old single text plaque no longer exists. The wave number has a fixed
    96 px medallion, and the map · wave · boss text is the medallion tooltip (`hud.wave_plaque_text`).
  - `test_hud_al` tabs: the first tab key sits 14 px inside the panel edge, and the last tab key ends ≥ 8 px before
    the menu key, all inside the TopKeys band. The old tabs started exactly at the panel edge.

### QOL-N — Kule fiyatı, pazar soğuması ve itiş direnci

- N8: Doğrudan inşa ve yerel cephanelik gövde fiyatı, mevcut fiyat eğrisi üzerine
  `economy.shop.tower_body_price_mult = 0.85` uygular. İnşa en yakın taşa,
  cephanelik gövdesi yukarı yuvarlanır. Önceden ödenen bedeller ve eski escrow
  iade hesabı korunur. Tüccar V2 rün teklifinin mana karşılığı doğrudan
  alım ve birleştirme maliyetidir. Baz fiyat
  `ceil(mana / economy.mana_per_stone × economy.merchant_premium)`, prim 1,25.
  **`economy.mana_per_stone = 12`** (Claude, 29 Kas; kullanıcı: "geçmiş oyun kayıtlarını ve testleri kullanarak
  mana–taş kurunu sen belirle"). Kaynak: C2'nin değişiklik öncesi dengedeki Expert bot ölçümü
  (`work/qol_notes_c2/repo/tests/artifacts/qol-n/income-summary.json`): ilk haritada D5/D10/D20 birikimli brüt
  mana/taş medyanları 22,0 / 12,4 / 9,1; 11 ortak tohumun (3–13) 33 oranının medyanı 12,42 → 12. Tüccar gövdesinin baz taş fiyatı `ceil(yerel fiyat × 1,25)`.
  Paket, zar ve eserler mevcut taş etiketlerinden fiyatlanır. V1 kayıtlarında
  mana bedelli rün tekliflerinin para birimi korunur.
- N11: Dalga başlatmak rün alım sayacını değiştirmez. Başarıyla tamamlanan
  dalga her rün için `floor(sayaç × rune_price_decay_keep)` uygular
  (mevcut koruma %50). Tek alım, sonraki tamamlanmada sıfıra iner.
- N14: Küçük yörünge taşlarının uyduları 3B dünyada kesintisiz hareket eder.
  Hareketli konumlar 0,04 ızgarasına yuvarlanmaz. GPU incelemesi Claude'a ait.
- N15: Her geçerli itiş, düşmanın mevcut direncine göre mesafeyi
  `push_resistance.distance_multiplier ^ yığın` ile çarpar ve sonra
  bir yığın ekler. Birikim varken her `decay_seconds` simülasyon saniyesinde
  bir yığın düşer. Kalkanla engellenen veya sıfır mesafeli itiş yığın eklemez.
  Godot ve Python aynı ayarları kullanır.
  - `test_v8` "craft feedback frees itself": after N4 the craft ritual runs on real time, and the test now waits up
    to 3 real seconds for it. The runner's game-time timers can outrun the wall clock.
  - The damage panel is closed by default (HUD v3; critic rounds 1–2 found the always-on table read as a dashboard).
    The bottom-left damage key opens it, and the choice is stored in `settings.damage_panel_open`.
    `test_vn3_damage_ui` now checks "closed by default, key visible", then opens the panel and runs the old checks.
  - `tests/ui/run_ui.gd`: the tower-card geometry checks wait 0.45 s of real time instead of 0.2 s. After N4 the
    card's open motion runs on real time, and slow GPU frames left it mid-scale at 0.2 s.
  - Merchant v3 header: the merchant title is in mixed case (Eczar 26, bone), no longer upper case.
    `test_merchant_pools` compares the title case-insensitively.
  - N7: the merchant panel no longer shows the player's bag (runes / towers / artifacts). Owned items live only in the
    Craft panel. `merchant_panel._sync_bag_dock` hides the dock.
  - **Merchant / offer tiles v3 (29 Nov).** The shared card face (`ui/card_v8.gd`) is now the fixed HUD v3 tile,
    98×134, with no shrink-to-fit. It uses:
    - the factory `hudv3.tile` frame (default / hover / selected / sold) and the `hudv3.price` well (default / poor);
    - the 3D chest render for packs (by quality; tower packs use the tower chest);
    - the die face as an ordinary item;
    - the name in mixed case.

    The merchant grid is 4 columns with gaps of 11 / 8, the castle's 18 runes included, and the header is 72.

    Test changes:
    - `test_v8`, `test_card_slots` and `test_hud_al` check the factory frames, the 98×134 size, the chest meta and the
      case-insensitive merchant title.
    - The rarity halo sits just above the frame (index 1).
    - Selection switches the frame to "selected" instead of a separate highlight node.
    - The `test_v8` merchant-height check now measures the contents inside the right panel's frame directly. The old
      screen − PANEL_TOP − 24 − 2·PAD budget predates the v3 body margins.

- **UI is drawn 1:1** (user, 29–30 Nov: "scale her zaman 1:1 olacak; gerekiyorsa tasarımı değiştir").
  - **Rule.** Every UI texture is drawn at its own pixels.
    - Nine-slice is allowed only with tiled centre and edges.
    - A resizable piece's centre is a multiple of its material period (granite speckle 64).
    - There are no scale tweens on UI art.
    - 3D renders are published by the factory at their display sizes: `render.chest72`, `render.chest128`,
      `render.stall84`.
  - **Root bug (fixed).** In `exporters/runtime.py`, `Selection(margins=…)` replaced the component's stretch block,
    so `hudv3.band` was published as "stretch" and its 128×64 granite centre was smeared across big panels. The block
    is now merged, and every `hudv3` nine-slice is "tile".
  - **Titles.** One native 44 px `hudv3.lintel` (stone / gold / red). `RU.title_banner` routes to it, `RU.BANNER_H` is
    44, and the structure `BANNER_H` is 44. This was the user's "castle fell / structure titles look vertically
    stretched".
  - **Panels.** The structure stage is native `hudv3.stage` (300×172) instead of a 0.8 scale. Every big panel body
    (pack, artifact reward, run end, menu, damage report, craft graph, tower card, meta menu) is the v3 granite via
    `V3.body_like` (same content margins). Modals get `V3.dress`: rune channel, corner keystones, side pips. Every
    stone / gold / danger button is `hudv3.button`.
  - **Pack opening.** Cards are the native 134 px tile (was 220, a 1.64× scale-up).
  - **Audit.** `tools/ui_scale_audit.gd` writes `scale_audit.txt` at every UI-suite capture.
- **Loot ritual (pack opening v4, user 29 Nov: "kumarımsı, loot game'ler gibi").**
  - **Sequence.**
    1. The sealed chest rises with an underglow in the best rarity inside.
    2. It shakes 2 to 7 beats, scaled by the best rarity, with a held breath before an epic or legendary.
    3. It bursts in that colour, with a panel shake from epic up.
    4. Cards deal out face down on the factory `hudv3.card_back`, each with a glow in its own rarity behind it.
    5. They turn in ascending rarity, best last, with a light sweep (`hudv3.sweep`). The burst grows with rarity;
       epic or better shakes the panel; a legendary holds a beat, then a gold beam.
  - **Skips.** Clicking the chest speeds the sequence up 4×. Clicking a face-down card turns it at once.
    `_select` still refuses face-down cards, so escrow is safe.
  - **Test change.** `test_ui_motion` uses `stage.finish_ritual()`, which runs every remaining step through its real
    callbacks, instead of stepping each tween by `POP`; the sequence is longer than one flip. A common pack stays
    under 2 s, so the 2 s real-time waits in `test_qol` and `test_v8` still hold.
  - Test changes for the v3 buttons and the 1:1 rule:
    - `test_v8`: Craft and Cancel check the `hudv3.button` textures (primary / disabled / secondary). Ritual cards
      are exactly 134 tall; the old check required ≥ 140, which was a scale-up.
    - `test_artifacts_v2`: decision buttons are in mixed case, matching the v3 token button font.
  - **No scale motion** (1:1 rule):
    - `Motion.SCALE_MOTION = false`. Panels open with a fade (`START_SCALE` 1.0), `pop` is a brief brightness flash,
      and button hover / press only tint.
    - The bottom-left camp / enemy inspector is laid out natively at 383×312, scale 1. Before, it was 456×372 drawn
      at 0.84.
    - The camp boss meter takes the view width; its bar tiles, so nothing is scaled.
    - Test changes: `test_ui_motion` (`START_SCALE` 1.0, no hover scale) and `test_structure_modal` (titles are the
      44 px lintel).
- **30 Nov user round.** Implemented in the game:
  - **Materials (corrected the same night).** The user likes the textured granite on every panel; "smooth" meant a
    softer, less dense texture. Granite stays on all panels (HUD, menus, modals, structure, right panel, inspectors)
    with speckle density 120 → 70 per 64 px tile and opacity 0.55 → 0.40. `hudv3.slab` exists, but the game does not
    use it.
  - **Dressing.** `V3.dress` uses small cyan corner studs (`hudv3.keystone/stud`) instead of lightstone keystones. The
    top channel splits around a title gap.
  - **Titles.** Titles sit inside the panel (`V3.title`: Eczar 22, bone / gold / red, 36 tall). There is no hanging
    stone plate, and `RU.BANNER_H` is 36.
  - **Structure decisions.** The diorama sits inside the panel's top, centred; the title is under it and the channel
    splits around the stage. Panels never go above y = 116 (the HUD). With no room, the title shows alone.
  - **Story line.** The structure story line uses the body font at 17 (it was the decorative serif at 15).
  - **Craft panel.** The artifact grid shows the data's `slots` (8) cells, not 16.
  - **Test changes.**
    - `test_artifacts`: 8 cells, from the data.
    - `test_structure_modal`: title height 36.
  - More test changes for the 30 Nov round:
    - `test_ui_motion`: the landing "pop" is a light flash (no scale).
    - `test_ui_inspect_layout`: a structure panel with its in-panel diorama may be up to 190 taller; a full-height
      panel is centred horizontally and sits below the HUD (y ≥ 116).
  - **Notifications.** `game.notify(t, kind)` and `notify_key(key, t)` take kinds from `NOTICE_KIND`:
    blocked / spent / gain / warning / info. 60 call sites pass their key. The toast is `hudv3.toast` (accent by kind,
    tiled 1:1) with the kind's icon: `icon.ui.blocked / spent / gain / warn / info`, drawn at native size.
  - **Merchant header.** The stall render is published at 72 px (`render.stall72`) and sits inside its well; it no
    longer breaks into the awning.
  - **Tower card.** Laid out natively at 340×256 (was 420×316; the user said "too big, the proportions are good"):
    granite body, a `hudv3.portrait` well (76), a 72 px body render (`portrait.body72` / `body_mask72`),
    `hudv3.beads` g1–g5 (76), and v3 secondary / danger buttons.
  - **Settings.** They have their own panel (`hud.settings_modal`). The menu's Settings key swaps the pause menu for
    it; Back or `close_menu` returns. `settings_box` stays the rows' container.
  - **Top HUD.** The wave band's right wing moved 18 px left so it ends 22 px inside the band. Enemy cells use 44 px
    renders (`render.enemy44`).
  - Test changes:
    - `run_ui`: the tower card is `CARD_W × CARD_H`.
    - `visual_scenarios`: the settings toggle lives in the settings panel.
    - `final_polish`: 8 artifact cells.
    - `ui_inspect_layout`: a compact decision is < 480; the v3 buttons (44) and the 17 px story font are larger.
- **30 Nov user round 2.**
  - **One type system.** `S.font` maps every old role onto the token fonts:
    - head / display → `panel_title` (Eczar);
    - story → `story` (Eczar);
    - bold → `body_strong` (Nunito);
    - medium / body → `body` (Nunito).

    Cinzel and Noto are no longer used anywhere. The user's complaint was that "panels use different fonts for the
    same role".
  - **UI canvas 1:1.** `window/stretch=canvas_items` scaled the 1920×1080 layout UP with the window (×1.33 at
    2560×1440, the user's "HUD too big"). `hud._one_to_one` sets `content_scale_size` so 1 UI px = 1 screen px at
    1080p and above. Only windows shorter than 1080 shrink, so the layout still fits.
  - **Settings panel.** Rows share one left edge and a 190 px label column; toggles have no inner pad; panel
    padding is 28 / 30; the title glyph is `prism` (`gear` did not exist).
  - **Craft arena.** The centre rune is smaller (`host_d` 84 → 70, expanded 88 → 76; `craft_table.HOST_S` 70).
    The socket collars are thinner (+12 → +6, locked +9 → +5), which leaves more room for the nested runes.
  - **Rune inspector.** It draws the craft arena's orbital branch arcs (`graph_layout.arcs`) and straight
    host → ability spokes, like the craft table.
  - **Skill trees.** `tools/tree_layout_fix.py` untangles `ui.pos` (display data only) so edges do not cross, do not
    pass through a node, and nodes keep 96 px apart.
    - spec: 1 crossing → 0;
    - grace: 20 crossings + 8 pass-throughs → 9 + 0.
- **30 Nov user round 3.** The general rules are now `docs/UI_RULES.md`, linked from AGENTS.md. Changes:
  - **Top centre.** The wave band, medallion, start key and boss banner centre on any width (`status.center_top`).
  - **Tower card.** One bottom row: Details · Remove rune (new `remove_rune` key) · Sell. The name is 18 px.
    Tower details uses a 24 px title.
  - **Channel.** The left half is mirrored, so the glyphs are symmetric about the centre.
  - **Wave herald.** A small granite band under the top centre (y 176), Eczar 28, with corner studs. It replaces the
    mid-screen `banner.wave` ribbon.
  - **Craft page.** Laid out bottom-up: the inventory is exactly its height on the bottom edge, and the altar table
    takes the rest.
  - **Merchant awning.** It hangs inside the right panel frame (8 px in, 456×28, with a rod), clear of the chamfers.
    The header is 64 (`render.stall64`), the tile row gap is 6 and the section heading gap is 6.
  - **Agent audit.** `tools/ui_rules_audit.py` has free vision models check captures against UI_RULES. Findings
    are verified before use.
  - **Test changes.**
    - `test_hud_al`: header → runes order is found by name.
    - `test_merchant_categories`: the overlap check uses the visible `RuneHead`.
    - `test_v8`: the merchant fit is measured inside the frame.
- **30 Nov user round 4.**
  - **Start wave.** The start key is the gold `hudv3.button` (244×44), in mixed case and the token button font. The
    early-call bonus uses the factory mana glyph (`icon.ui.mana`) at native size.
  - **Tower card.** It opens up to 360×282: wider gaps, 26 px stat rows, a 104 px policy key, and the bottom row
    Details · Remove rune · Sell at 98 / 118 / 96.
  - **Structure / artifact modals.**
    - Bug: the first layout pass pinned the option scroll to the stale grid minimum (2-column height), so the
      replace panel stood full height at 1440p.
    - Fix: `_settle_layout` re-measures one frame later and re-lays out. Panels now hug their content and centre;
      the replace panel at 1440 is 728 tall, down from 1316.
  - **Rune inspector.** Every depth hangs from an orbital arc around the host (radial drop, arc across the
    children's angles, radial ticks). The detail plaque has 16 px body text, line spacing 4, paragraph spacing 10,
    brighter text and more padding.
  - **Resolutions.** The UI suite runs at 1280×720, 1920×1080, 2560×1440 and 3440×1440.

## Ses (Audio Factory), kayıt devamı, ipucu hatası — 2026-11-30

- **Kayıt / Devam.** Ana menü "Devam" en yeni *oynanabilir* koşuyu elle kayıt + `user://autosave/*` arasından seçer
  (değişiklik zamanına göre); yoksa elle kaydı döndürür (Yeni koşu onu kapatabilsin diye). Sebep: kullanıcının canlı
  koşusu yalnız otomatik kayıtlardaydı, elle kayıtta biten eski koşu vardı → düğme kapalıydı. Test: `run_meta_ui`
  (+2 kontrol). Test beklentisi değişmedi, yalnız eklendi.
- **İpucu "son dalga olayları"** yalnız mevcut rünün yeteneklerini adlandırır (sayılar kuleye aittir, rün değişince eski
  rünün kimlikleri `rune_lib._lookup` iddiasını düşürüyordu). Test: `meta_craft` (+1).
- **Ses üretim yöntemi.** Üretken ses modeli yok. Arka uçlar: SFX = `owoevan-dev/sfx-skill` (MIT, sabitlenmiş commit
  `.claude/skills/sound-effects/UPSTREAM`), müzik = `owoevan-dev/music-skill` (MIT; Surge XT/pedalboard GPL ama ayrı
  süreç, çıktı bize ait) ile CC0 bankalar (VCSL, VSCO 2 CE, Karoryfer). Kayıt kütüphanesi = FSD50K'nin elenmiş CC0
  kayıtları (sfx-skill sürüm paketleri, SHA-256). Kenney otomatik indirmeyi 403 ile engelliyor → atlanıyor (elle indirilirse
  `sfx.py samples --add`). Lisanssız depolar (genny, sfx-api, sound-design-skill) yalnız fikir kaynağı.
- **Ses kimliği ve tarifler Claude'undur** (`tools/audio_factory/design/SOUND_BIBLE.md`, `audio_tokens.json`,
  `audio_event_registry.json`, `recipes/**`). C1 yalnız altyapı (sarmalayıcı, QA, Review Studio, Godot yönetmeni).
  Anahtar D Dorian; 14 element ayrı jest/malzeme; derece = katman zenginliği (≤ +1 dB/derece); dinleme sağlığı
  kuralları (birleştirme, ses/kategori bütçesi, öncelik çalma, ekran dışı kesme, T0/T1 bastırma, ≥9 kHz raf, DoT tikleri
  seslendirilmez) çalışma zamanında zorlanır.
- **Onay.** Oyunda yalnız Review Studio'da kullanıcının onayladığı ses çalar; aday sesler yalnız Dev Audio Lab ve
  `audio_candidates` geliştirici ayarıyla. Eski `ui/ritual_audio_v8.gd` sinüs bipleri, onaylı karşılıkları gelince kalkar.


### TEST-R — Başsız test sözleşmelerinin güncellenmesi (29 Kasım 2026)

- Ekonomi ve persona botları başlangıç bakiyesini etkin spec ile karşılaştırır. Güncel başlangıç 80 mana, 20 taş, 20 kale canı ve N8 kuru 12 mana/taştır.
- Bot gelir dökümü canlı tür ödüllerini ve tamamlanma ödemelerini kullanır. Kamp kararları gerçek seçim çağrılarıyla kapanır.
- Profil botu taş değerini canlı N8 kurundan alır. Savunucusu yeterli profil taşın fırsat değerine önceki 0,25 ağırlığını uygulamayı sürdürür.
- `test_player_turn` Grace özelliği kapalıyken 5× reddini, açıldıktan sonra yerel 5× davranışını denetler. Oyun aracı gövde alımı için G1–G5 doğrulamasını kullanır.
- CLI duman testi kesilip sürdürülen dalganın sayaçlarını aynı tohumdaki kesintisiz dalgayla karşılaştırır. Kaçış sayısını güncel düşman planı belirler.
- Oyuncu duman testi güncel gövde satın alımını, üretilen haritanın yasal hücrelerine inşayı ve canlı kamp/gezgin tüccar akışını kullanır. Kayıttan devam aynı koşu kimliğini korur.
- `test_vfx_punch_scale` sabit kare/süre tahmini yerine tween durumunu ve doğal silinmeyi gözler. Ara küçülme adımı belirlenimlidir.
- Tüccar ekonomi probu güncel V2 stok üretimini, yerel teklif fonksiyonunu ve gerçek paket adetlerini kullanır. V1 karşılaştırması açık `--legacy` seçeneğidir.
- Simülasyon profili yerel oyun/VFX işlemcisini ölçer ve süreleri yerel çağrı düzeyinde toplar.
- Çağrı temizleme testi satılan kule ve görsel çağrıların silinmesini zayıf referanslar üzerinden bekler.
- N4 beklemeleri animasyonun kendi tamamlanma koşulunu, kamp ve harita testleri bitiş durumunu bekler.
- Aşı kontrolü W10 ve daha ileri kontrol noktaları için yerel büyük kampanyayı kullanır. Yeni aşıda tasarlanan alt dalı planın seçtiği verici yeteneği taşır.
- ST3 Python testi üreticileri salt okunur `--check` modunda çağırır. Ağaç verisi ve üretilen EN/TR değerleri doğrulanır. Paylaşılan locale dosyalarında elle düzenlenmiş satır yerleşimi korunur.
- Botların kule hasarı, canlı DPS kaydının içerdiği can ve kalkan kaybını ayrı canlı sayaçlarla uzlaştırır. Dalga DPS ve mana başına DPS, mevcut sözleşmedeki gibi can kaybından hesaplanır.
- Persona ve aşı devam probları gerçek harita bitişindeki son dalgayı da yazar. Persona kayıtla aynı dünyada gerçek kamp kararlarını kullanır ve Hasat için yerel ödemeyi sayar. VN3-2b sonrası canlı pasif soketi bulunmadığı için pasif ablasyon isteği açık hata verir.
- Persona makbuzunun dalga ufku, istenen dalga ile haritanın doğal bitişinden erken olanıdır. Çözümleyici bu ufukta terminal dalgayı ve sıralı kapsamı doğrular.
- Arazi probunun tarihsel karşılaştırması arşivlenmiş arazi betiğini açıkça alır. Eksik arşiv ayrı hata verir. Canlı varsayılan ölçüm güncel araziyi sayar.
- Oyuncu sunucu kabulü V2 gövdeyi gözlenen fiyatla alır, açık yol ve yasal hücreleri kullanır. Doğal kamp kararları ayrı komut olarak aynı şekilde tekrarlanır ve journal her komut için bir kez büyür.
- Sunucunun boşken kilidi bıraktığı hâlâ gerçek kilit alımıyla doğrulanır. Başka görevlerin kullanabildiği ortak kilit için bekleme zamanla sınırlıdır.
- Hedefli aşı deneyinde mevcut savunma G2 olduğunda ücretli Buz derece hazırlığı başlar. Güncel taş akışı sekizinci kuleyi kontrol noktasının sonrasına bırakabilir.- **Ses modeli (kullanıcı 30 Kas):** derece varyantı yok; her rün mekaniğine (70 yetenek) tek ses `ab.<rün>.<yetenek>`,
  yeteneğin olayı (konak ya da aşılanmış donör) çalıştığında; durum türü taşıyıcılar uygulama başına bir kez. Tonlu
  malzeme örneklenmiş akustik enstrüman (VCSL/VSCO CC0), malzeme sesleri FSD50K CC0 kayıtları; FM çan / testere pad /
  tremolo vızıltı kullanılmaz ("tekno"). `el.*` olayları emekli (`recipes/_retired/`).
- **Ses oyunda (30 Kas, kullanıcı "oyuna ekle, oyunda deneyeyim"):** AUDIO-INFRA (C1 başlattı, C2 bitirdi) birleştirildi:
  `scripts/audio/audio_director.gd` (bus'lar, havuz, bütçe/birleştirme/bastırma, müzik durumları, ortam yatakları),
  131 olaylık çalışma zamanı kaydı, 487 aday Ogg (`assets/audio/candidates/`, Linux paketinden hariç), kancalar
  (70 yetenek, UI, craft, paket, tüccar, kule, dalga, kale, boss, düşman, yapı, müzik). Bu test için aday sesler
  **varsayılan açık** (Ayarlar → "Test sesleri"); yayın kuralı hâlâ "yalnız onaylı". Oynanış kodundaki değişiklikler
  yalnız görüntü katmanına ses çağrısı (ctx_new saf; `graft_trigger`'a konum parametresi).
- **Toast testi:** sağ panel varsayılan kapalı başlıyor; boşluk kuralı panel görünürken denetlenir (test paneli açıp
  ölçer). Toast artık yerel genişliği sığmazsa kart ile panel arasındaki boşluğa daralıp sarar ve yüksekliğini
  yeniden hesaplar (AU6).
- **TEXT-V2 birleştirildi + aşı satırı sadeleştirmesi (30 Kas, kullanıcı: "anlaşılır olsun, duvar metin olmasın,
  mağara adamı gibi de yazmayalım"):** C1'in 63 eser / 14 rün / 70 yetenek / 7 düşman metni (`scripts/enemy_info.gd`)
  ana ağaca alındı; ST3 üreticisine onaylı düğüm konumlarını koruyan `keep_authored_positions` eklendi (ana ağacın
  `--check` sürümü korunarak). Claude'un ek kararı — aşı ağacı satırı tek kalıp:
  `↳ tetik → Rün G# · Yetenek: etki. Element konaktan/donörden gelir: X. Tetiklenme sıklığına göre güç ×N.`
  Kaldırılanlar: "N. katman" (girinti derinliği zaten gösterir), "(G4 yeteneği)", "kendi durum ailesini korur",
  konağın kendi satırında zaten yazan güç aktarımı ("Aşıya daha az güç ulaşır…"), ×1'e 0,05'ten yakın güç ayarı.
  Ağaç özetinde aşı etkisi ilk 3 cümle + "…"; tam metin aşının kendi detayında (node_story) kalır. Godot
  (`rune_describe.gd`) ve Python (`resolver.py`) aynı kuralla. Değişen test beklentileri: `test_describe` (derinlik
  etiketi yok + satır kısa; durum ailesi cümlesi yok), `test_craft_explain` (güç ifadesi yeni kalıp), golden 34 özet
  yeniden üretildi ve Claude tarafından satır satır okundu. C1'in `test_meta_level_ui`/`test_toast` 1920×1080 pencere
  kurulumu bilinen hesap sayfası hover hatasını giderdi.
- **Refactor planı uygulaması (30 Kas, kullanıcı: "refactor planını Codex'lerle uygula, önemli kısımları sen yap"):**
  C1 REFACTOR-SAVE (S1 doğrulamadan yazma + atomik yayım, L1 saf kayıt kodeği, L2 ilk dilim aynı harita işlemsel
  yükleme), C2 REFACTOR-EVIDENCE (S3 bağımsız kalabalık kahini, S5 içerik özetli parite önbelleği, S2 kalan sandbox
  girdi doğrulaması, S12 düşman metrik önbelleği, S9 Destekçi durum ömrü, S10 katalog kabul denetimi). İki motor
  arasındaki kural farkları (L3a–d) Claude'un kararıdır; ajanlar yalnız raporlar. L9 (UI) "UI v3 sonrası".
- **Refactor S1 — kayıt doğrulanmadan yazılmaz (30 Kas, Claude; C1 kota sınırında):** `SaveSystem.publish()` adayı
  kodlar, yükleyicinin kendi `check()`'inden geçirir, `.tmp`'ye yazar, baytları geri okuyup karşılaştırır ve ancak
  sonra yeniden adlandırır. Herhangi bir adım başarısızsa eski kayıt bayt bayt aynı kalır, otomatik kayıt döndürmesi
  çalışmaz; yükleyicinin reddedeceği aday `<yol>.rejected.json` olarak saklanır. Koşu kaydı (`runecraft_last_run.json`)
  da atomik. Testler: `test_save_robust` +9 (kodlama / yazma / yeniden adlandırma hata enjeksiyonu).
- **Refactor L4 — gecikmeli teslim görselden bağımsız (30 Kas, Claude):** kule mermisi, kule meteoru, volkan topu,
  gövde mermisi ve Lejyon meteoru hasarı `combat.schedule` ile simülasyon zamanında indirir (süre formülleri aynı:
  mermi `max(0,18, mesafe/15)`, meteor `delay`, top `flight`); VFX hareketlisine boş geri çağrı verilir.
  `step_scheduled` sahibi serbest kalmış (satılmış kule) bir geri çağrıyı atlar. Ölçüm: sandbox kullanıcı kombosu
  önce/sonra aynı (gerçek hasar 1.846,7, 60 öldürme, 0 kaçak; yalnız `route.walked` 230,9 → 233,9). Değişen test
  beklentileri: `test_meta_targeting` ve `test_vfx_element_flow` mermi/meteor inişini VFX karesi yerine simülasyon
  zamanı ilerleterek bekler (davranış denetimi aynı). Yeni `test_delivery_scheduler` (görsel düşse de vuruş iner,
  uçuş süresinden önce inmez, satılan kulenin mermisi düşer).
- **L03 Kırık Lejyon kotası (30 Kas, kullanıcı: "tavsiyeni uygula"):** kule başına etkin birim kotası artık saldıran
  her gövdeyi sayar — kovan, kovanın kendi böcekleri ve öldürmeden doğan yavrular (+ bekleyen meteorlar). Python
  referansıyla (`sim.py active_units`) aynı kural; Godot daha önce kovanı tek birim sayıyordu (aynı atışta 3'e karşı 9).
  Sonuç: Kovan + Lejyon kuleleri 24 birim sınırına daha erken ulaşır (bilinçli zayıflatma). Test beklentisi
  (`test_artifacts_combat`) "her gövde sayılır" olarak güncellendi.
- **Oyun günlüğü (30 Kas, kullanıcı):** `scripts/run_log.gd`, Ayarlar → "Oyun günlüğü" (varsayılan açık). Her oturum
  `user://logs/run_<tarih>_seed<S>_map<M>.jsonl` (son 30 dosya). Eylem satırları (inşa, satış, rün/gövde alımı,
  birleştirme, zanaat, soket, tüccar, yapı kararı, eser, lanet, kayıt/yükleme), dalga başında tam anlık görüntü ve
  dalga sonunda kule başına hasar defteri satırı (yetenek / element / aşı yolu dağılımı, aşırı hasar, öldürme, CC,
  yetenek olay sayıları) + dalganın sayaç farkı. İsabet başına satır yazılmaz. Betik koşularında (test/bot),
  geliştirici haritasında ve sandbox'ta kapalı (`forced` ile açılır; ayar kapalıysa `forced` da yazmaz).
  `tools/run_log_report.py --latest` raporu üretir ve sezgisel işaretler koyar (SILENT, DOMINANT, OVERKILL, IDLE,
  QUOTA/NO_TARGET) — karar değil, inceleme ipucu.
- **Lanetler v1 tasarımı (30 Kas, Claude; `docs/design/CURSES_V1.md`):** lanet = eser kuşağında bir yuva kaplayan
  kara eser; 8 lanet (4 mevcut + Kuru Pınar, Kısa Fitil, Aç Taç, Kıt Tezgâh), hepsi ekonomi/koşu ekseninde (savaş
  simülasyonu değişmez). Sunak kutsaması artık ek eser jetonu vermez (yalnız kutsama + lanet); mağara derinlik ≥ 3'te
  lanet sonucu ve "Lanetli Sandık" (eser seçimi + lanet); sunakta Arınma (mana taşıyla bir laneti kaldır). Uygulama
  ilk boşalan Codex'e (`work/curses_v1/`).
- **Ses seviyeleri (30 Kas, kullanıcı oynadıktan sonra: "ortam sesleri — rüzgâr vb. — çok yüksek, kulak
  kırıyor; menü sesleri çok yüksek ve hoş değil; müzik iyi"):** geçici düzeltme — Ambience bus −6 → −18 dB, UI bus
  −3 → −13 dB, `ui.*` olay kazançları +1,5 → 0 (hover / tooltip / tab / drag_pick −6), `amb.wind` −6. Müzik
  değişmedi. Çalışma zamanı kaydı + fabrika kaynakları (`audio_tokens.json`, `audio_event_registry.json`) birlikte.
  Kalıcı çözüm C2 AUDIO-POLISH (ortam yatakları ve UI seslerinin yeniden yazımı, ücretsiz model eleştiri döngüsü).
- **REFACTOR-LOAD birleştirildi (30 Kas, C1):** `scripts/save_codec.gd` (saf kodek: v1–v13 göçleri, alan yolu
  tablosu, yinelemeli aşı doğrulaması — derinlik sınırı yok) ve aynı haritada işlemsel yükleme (aday canlı koşu dışında
  hazırlanır, tek commit; hata olursa oynanan koşu, hesap ve kayıt baytları değişmez). Kullanıcı isteğiyle yalnız
  hedefli testler (C1: 372/372, 16 kayıt iki yolda tabanla aynı, 2 bozuk kayıt reddedildi); `load_game` çakışması elle
  (C1 akışı + oyun günlüğü satırı).

### CURSES-V1 — Koşu lanetleri

Lanetler eser kemerinde sağdan birer yuva kaplar. Bu hüküm BB’nin eski yuva
kuralını günceller. Dolu kemere gelen lanet, oyuncunun seçtiği eserin yerini
alır; başsız koşuda en düşük nadirlikteki ilk eser seçilir. Kutsama bir lanetle
birlikte gelir. Arındır, mana taşı karşılığında seçilen laneti kaldırır.
Mühür Kırıcı mevcut S03 kuralıyla envanter kilidini dengeler. Mağara 3. kattan
itibaren lanet ve Lanetli Sandık verebilir. Koşu eksenleri Godot’a aittir.
Kayıt biçimi aynı kalır ve eski koşuların dolu kemerlerindeki eşyalar korunur.
- **Ücretsiz model kaçağı geri alındı (1 Ara):** tasarım tartışması (`tools/design_debate.py`, opencode) salt okunur
  kopyada değil **ana ağaçta** dosya değiştirdi (opencode proje kökünü git'ten buldu; kopya ana deponun içinde, kendi
  `opencode.json` yasakları yüklenmedi). Değişenler: `tower_range_tiles` 4→5, `rune_price_growth` 1,09→1,07,
  `tower_cost_growth` 1,5→1,3, `tower_sell_refund` 0,5→0,3, `tower_price_max_mult` 80→5, envanter 24→32 ve
  `game.gd` duraklatma bütçesi. **Hepsi onaysızdı ve geri alındı** (kopyayla birebir karşılaştırma; başka dosya yok).
  `REPORT.md`'deki "zaten uygulandı" satırları bu kaçağa dayanıyor, geçersiz. Kural: ücretsiz model kopyası ana depo
  dışında (scratchpad) ya da kendi `git init`'iyle çalışır; koşudan sonra ana ağaç değişmemiş olmalı.
- **Gameplay V2 Model A — taktik duraklatma tamamen kaldırıldı (kullanıcı, 1 Ara, nihai):** Boşluk tuşu, HUD duraklatma
  tuşu, `toggle_pause`, oyuncu duraklatma durumu ve her türlü bütçe/sayaç yok. Hazırlık sınırsız, dalga yalnız komutla
  başlar, savaş müdahalesiz akar. Yalnız **Esc** klasik duraklatma menüsünü açar: simülasyon durur ve tüm oynanış
  eylemleri kilitlidir (`game.can_act`). Yapı kararı modalı simülasyonu tutar. Testler/araçlar dahili `paused`
  (`_tool_freeze`) ile dondurur; oyuncu girdisi ona ulaşmaz. Dev Mode'un kendi "duraklat/adım" düğmeleri yalnız
  geliştirici haritasında (oyun değil).
- **Gameplay V2 Aşama A birleştirildi (1 Ara):** sınırsız hazırlık + elle başlatma (`waves.manual_start`), pasif mana yok
  (`economy.passive_mana: false`; geçici telafi: dalga ödülüne 50 sn regen eşdeğeri, başlangıç mana 80 → 120),
  savaşta komut düzeyinde kilit (`waves.combat_lock`, `game.can_act`/`gate`: inşa, satış, alım, zanaat, birleştirme,
  soket, hedefleme, tüccar, yapı, keşif; envanter sıralama serbest, zanaat masasında planlama serbest), kale dükkânında
  açık dereceleri doğrudan satın alma (fiyat = sıradaki 2^(g−1) G1 fiyatı + birleştirme ücretleri; sayaç 2^(g−1)
  ilerler). Dondurulmuş testler `fresh_loop_v2 = false` ile eski döngüde; V2 kendi testinde (`test_loop_v2`).
- **Gameplay V2 belgeleri (1 Ara):** `docs/gameplay_v2/` sözleşmeleri V2 kapsamında eski oynanış önerilerinin
  (`docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v1.md` / `docs/research/gameplay_overhaul_2026-11/RuneCraft_Gameplay_Overhaul_v2.md`, 4–5 Kas) önüne geçer; çakışmada V2 + bu dosyanın 1 Ara girdileri geçerlidir.
- **Gameplay V2 Aşama B (`roads_v1`) birleştirildi (1 Ara):** Merkezde kale alanı (yarıçap 7, `data/world_v1.json` `roads`),
  4 kapı ve 4 ana yol ağacı + yan dallar + ≥ 7 kamp (`scripts/world/road_net.gd`, `road_route.gd`), yapı/tüccarların
  veri güdümlü yol yerleşimi (D12), çoklu rota hareket/itme/alan/kuyruk hizalaması ve geçici yol-dönüşümlü kamp
  takvimi (Aşama C'de küresel dalga yönetmeniyle değişecek). 300/300 tohum geçerli, 100 tohum kapsama ölçümünde
  246.738 geçerli hücreden 0'ı iki ana yolu birden ≥ 3 karo görüyor; klasik harita sandbox SHA-256 ve bayraksız 6
  harita bayt özeti birebir aynı. GPU galeri çekimleri (tohum 1/2/3/7) `path_t` kavşak ve köprülerin temiz okunduğunu
  doğruladı; kale alanı çevresi (yarıçap 7 sınır duvar/avlu/kapı görselleri) açık görsel tasarım kalemidir.
- **Gameplay V2 Revize Kararlar (kullanıcı, 2 Ara — çelişen önceki V2 önerilerinin önüne geçer):**
  - **Model A nihai** (sınırsız hazırlık, elle dalga başlatma, pasif mana yok, taktik duraklatma yok, ESC menüde eylemler kilitli, savaş otomatik, 1×/2×/3×/5× hızlar, kale dükkânında açık dereceler doğrudan satılır).
  - **Keşfedilen kamp incelemesi (düzeltme):** Keşfedilmiş kamp **kalan saldırı sayısını (`attacks_left`)** gösterir (önceki gizleme önerisi geçersiz). Kesin gelecek dalga takvimi ve keşfedilmemiş kamp bilgisi gizli kalır.
  - **Deneysel (nihai değil):** Kale alanı yarıçap 7 (alternatif yarıçaplar metrik + GPU ile karşılaştırılacak; sıfır iki-yol hücresi hedef değil), 8/15–9/15–10/16 kamp/dalga sayıları, Su **Basin Share** (çoklu G1–G5 alternatif incelenecek), başlangıç manası 120.
  - **Eser kararları:** Kapasite **6 başlangıç / 8 tavan** (Grace ile) korunur (3'e düşürülmez); **Quiet Watch reddedildi**; **Mint Licence** kale tüccarında özel mana→taş dönüşüm teklifi açar (gezen tüccar indirimi bunu ve kale dükkânını etkilemez); **Ancient Foundation** farklı tür kule gövdelerini birleştirip seçilen hedefi yükseltir; **Merchant Kingdom** mevcut tüccar stokunu bozmayan ek Kraliyet Teklifi ekler.
  - **Yapı kararları:** **Watchtower Ruin** 1–2 keşfedilmemiş kampı açar (Kabile farklı kimlik kazanır); **Abandoned Forge** kurulu kuleyi söküp gövdesini cephaneliğe kurtarır (melez gövde birleştirme reddedildi); **Shrine of Two Roads reddedildi**; **Echo Stone** kürasyonlu doğrulanmış rün inşa keşif havuzuyla yeniden düşünülür; **Caravan** kumar/sürpriz kimliğini korur.
  - **Ajan kuralı:** **C2 kullanıcı izin verene kadar duraklatılmıştır** (çağrılmaz). Mühendislik yalnız C1 + ana orkestratör; araştırma/eleştiri yalıtılmış ücretsiz modellerle.
- **Rüzgâr ortam sesi kaldırıldı (kullanıcı, 2 Ara):** `scripts/game.gd` içindeki sürekli `audio.bed("amb.wind", true)` çağrısı kaldırıldı (`false` olarak kapalı); ayrıca varsayılan açık olan `data/audio/audio_candidates_dev.json` dosyasında eksik kalan `Ambience` (−6 → −18 dB) ve `UI` (−3 → −13 dB) bus düşüşleri `audio_events_v1.json` ile eşitlendi.
- **Kale alanı yarıçapı `r=5`, şampiyon ilk kaçış kuralı ve Su Aday E/B/A yarışı onaylandı (kullanıcı, 2 Ara):**
  - `data/world_v1.json` `roads.compound_radius` `7 → 5`, `roads.start_reveal_radius` `12 → 10.5`; `road_net.gd` kavşak derinliği paralel yol aralığını (`≥3` boş karo) koruyacak biçimde uyarlandı.
  - **Şampiyon kaçış kuralı (nihai):** Kamp şampiyonu (boss) ilk kaçışta kaleye çok ağır hasar verir (`data/camps_v2.json` `castle_damage`: outpost `4`, camp `6`, town `8`, fortress `10` / 20 kale HP; geçici sayılar Stage D2'de ölçülür), kamp **tekrar saldırı yapmadan doğrudan düşer/dağılır (`status = "routed"`, `attacks_left = 0`)** ve **sıfır ödül** verir (taş/eser yok).
  - Aşama F Su yeniden tasarımı için 3'lü sandbox yarışı (Aday E Hydrostatic Head + Aday B tavanlı Waterlog + Aday A sabit bütçeli Basin Share vs mevcut Su) onaylandı.
- **Gameplay V2 Aşama D2, E, F ve G tamamlandı ve doğrulandı (2 Ara):**
  - **Aşama D2 (Ekonomi & zorluk eğrisi):** `data/world_v1.json` `roads.start_reveal_radius` `10.5 → 12.5` (r=5'te yol kavşaklarını açarken bütün kampları sis arkasında bırakır, A2 doğrulandı). `data/camps_v2.json` içinde `roads_v1` çok-cephe ekonomisi (`start_mana = 120`, `start_stones = 24`, `tower_cost_base = 7`, `tower_cost_growth = 1.26`, `tower_body_price_mult = 0.85`) ve `bounded_exp` tehdit/HP eğrileri (`threat_base = 7.2`, `threat_rate = 1.09`, `threat_cap_mult = 3.7`; `hp_curve.growth = 1.095`, `cap_mult = 4.0`) uygulandı (`docs/archive/gameplay_v2/SIMULATION_RESULTS.md` §S4).
  - **Aşama E (Eser V2 & Yapı V2):** 5 yeni `roads_only` V2 eseri eklendi (`N10` Mint Licence — 14/15/16/17 mana→1 taş, dalga başı 4, indirimden muaf, çıkar/tak sıfırlamaz; `N15` Ancient Foundation — farklı gövde türlerini cephanelikte birleştirme; `N18` Roadside Fortune — her 2 fiziksel yol keşfine +%3 hasar, tavan +%18, Gözcü Kulesi kamp açılışları hariç; `N25` Elemental Covenant — rün ağacındaki her ek farklı aileye +%8 hasar, tavan +%40; `L06` Merchant Kingdom — her aktif tüccara mevcut stoku bozmadan +1 Kraliyet Teklifi). `C02` kale dükkânından yalıtıldı (yalnız gezginlerde −%20 ve +1 dalga ömrü); `S05` (×1,25) ve `dry_spring` (×0,70) pasif mana kapalıyken `wave_clear_reward`'a, `short_fuse` `roads_v1`'de düşman hızına (×1,10), `C03` yol başı ilk kuleye (×1,20), `C04` yıkılan kampta `2 × attacks_total` taşa bağlandı. İki yeni `roads_only` yapı eklendi: `watchtower` (30 mana → 1–2 gizli kampı açar, N18 saymaz) ve `forge` (tek kullanımlık kule sökümü, tam gövdeyi cephaneliğe kurtarır); `roads_v1` `runestone` `data/curated_builds_v1.json`'dan 3 işlenmiş rün sunar; `roads_v1` `tribe` Erzak/Sözleşme/Kılavuz kimliğine ayrıldı.
  - **Aşama F (Su — Aday E `Hydrostatic Head`):** Aday E seçildi (`docs/archive/gameplay_v2/WATER_BENCHMARK_RESULTS.md`). Godot ve Python aynı spec’i okur. Sürekli `wet` durumunda baş 1’den başlar, her 0,5 sn +1 artar ve 5’te durur. Doğrudan hasar baş başına G3/G4/G5 için %5/%6/%7 artar. `wet` bitince veya Fire douse ile baş sıfırlanır. G4/G5 Su isabeti yalnız baş tavandayken +%35 hasar ve %35 sıçrama üretir (yarıçap 0,7/1,2 karo). Sıçrama zincirlenmez, kaynak başı korunur. G5, yalnız aktif baş verisi taşıyan ıslak komşulara tavana kadar +1 baş verir. Godot dünya karosundaki uzaklığı, Python rota eksenindeki uzaklığı kullanır. Komşu sorgusu düşman listesini sırayla ve ek filtre dizisi oluşturmadan tarar (O(N)). Tarihsel 130 QA füzyon senaryosu ve mevcut tarifler için `push`/`backflow`/`wave` slot kimlikleri korunur.
  - **Aşama G (Doğrulama toplamları):** Godot tam başsız **179/179 dosya (33.112/33.112 kontrol PASS, 0 FAIL, 0 SCRIPT ERROR)**; `tests/python/run.sh` **EXIT 0** (4.633/4.633 derleyici paritesi, 462 monotonluk 0 düşüş, 13/13 eser paritesi); `tools/sandbox.sh` `SANDBOX_RESULT_OK`; `tools/import_check.sh` PASS; `tools/verify_layout.py` 0 hata; GPU `director_gpu_final` doğrulandı; `tests/rendered.sh` `1920x1080` + `1280x720` EN/TR UI+World **8/8 PASS** (9. koşu `1440x1080` EN UI'da ağaçta önceden değiştirilmiş `ui/meta_menu.gd` hesap sayfası kart taşması ayrı mevcut bulgu olarak raporlandı).

### 2026-12-02 14:20 — Claude takeover after Neon's Gameplay V2 run
- `roads.start_reveal_radius` back to **10.5** (the user's 2026-12-02 decision; Neon had raised it to 12.5 on its own
  during D2). Targeted Godot `roads_v1`, `director_v1`, `policy_validate` stay green at 10.5.
- `ui/meta_menu.gd` account page: below a 1300 px panel width (4:3, 1440×1080) the two-column rows stack into one
  column (`ACC_TWO_COL_W`), fixing the content-outside-panel failure Neon reported.
- C2's `work/audio_polish` (17 re-authored amb/ui recipes + 62 candidate Oggs + manifest hashes) merged three-way;
  the stopgap bus levels (Ambience −18 dB, UI −13 dB) and the disabled `amb.wind` bed stay.
- C1's independent review of Neon's Stage D2/E/F (`work/neon_review/REVIEW_r1.md`) — Claude's rulings:
  - **Mint Licence UI:** castle shop section "MINT  left/max" + one "MINT A STONE [mana price]" cost button (the KATIL
    component); sold out = disabled. Never rendered as an item card.
  - **Roads wording:** C02/C03/C04/S05 and the Dry Spring / Short Fuse curses show `*_roads` texts on roads_v1; the
    curse numbers are data (`structures_v1.json curses.*.roads_multiplier`), not code literals.
  - **Curated Runestone:** two start-family recipes added (Rime Soak `ice2{chill:[water2:wet]}`, Frostburn
    `fire2{burn:[ice2:chill]}`) so a new account sees three different hosts; the card shows the real rune render with
    grade beads, names localized (`curated_<id>`), no "G2" text.
  - **N18 Roadside Fortune:** counts only discoveries made while held; removing it clears its stacks.
  - **L06 Merchant Kingdom:** the Artifact Keeper is excluded on purpose (its stock is relics; a royal rune/body would
    blur its identity). "Every active merchant" = castle + traveling merchants.
  - **N25** stays +8 % per extra family, cap +40 % (2 Dec summary). **N15** keeps summing both bodies' paid value
    (no standard-price cap): selling/combining never loses paid currency.
  - **Structure contract gaps** (watchtower same-road priority, forge "smelt" alternative, tribe battle pact, Money
    Changer): the implemented subset is V2; the rest stays backlog until playtest shows a need.
  - **Open (needs data, not opinion):** `tower_price_max_mult = 12` and whether an advanced player can clear map 1 —
    Stage G multi-seed campaign runs after the water and save-compat merges.
  - **Water G5 decompression:** back to the documented Candidate E (decompress at head cap 5, +35 %, 35 % splash in
    r 0.7 / r 1.2, +1 head only to wet neighbours, no wet copy onto dry ones), allocation-free neighbour scan (C2).

### 2026-12-02 ~16:30 — Progression-aware balance pass (user correction + Claude decisions)
- **User:** fresh-account failure in Biome 1 is intentional (roguelike with persistent Grace/Specialization). The
  0/57 map-1 clears are not evidence of excessive difficulty by themselves. The current threat/HP curve is the
  experimental **control**; Neon's curve relaxation is NOT applied. The question is whether competence + strategy +
  legitimate progression improve campaign results over successive runs; losing must still progress, quick deliberate
  failure must not be the best progression path. Biomes 2–3 are judged with legitimately developed accounts.
- **User:** tower-body acquisition must become more affordable, especially after the first few purchases (the old
  1.50 growth hurt; 1.26 is the current control; 1.10–1.22 and other functions are candidates).
- **Claude (implemented, behaviour-neutral until data changes):** the tower price is a data model
  `camps_v2.economy.tower_price {model exp|piecewise|linear, growth, knee, growth_after, step, max_mult,
  counters shared|split, supporter_growth, supporter_base_mult}`; without the block the legacy flat keys apply.
  `economy.supporter_buys` (saved) tracks supporter purchases for the split counter. Verified: combining owned
  bodies (same type, or N15 cross-type) never advances a purchase counter; only `buy_body` and `try_build` do, by
  exactly one per body whatever its grade (`tests/test_tower_price_model.gd`). Calculator `tools/tower_econ_calc.py`.
- **Claude design:** Water G3/G4/G5 graft slots become `hydrostatic_head` / `decompression` / `pressure_wave`
  (replacing `push` / `backflow` / `wave`, same grades) with donor/host semantics and a save/fixture migration (C2
  `work/water_grafts`). Artifact/structure completion: `docs/gameplay_v2/ARTIFACTS_STRUCTURES_V2B.md`.
- Measurement order before any curve change: current policies → improved policies → account states → price
  candidates → split counters → artifact access (incl. outpost relic chance 0 / 0.15 / 0.25) → justified rune economy
  fixes → combined configuration. Results: `docs/gameplay_v2/PROGRESSION_BALANCE.md`.

### 2026-12-02 ~20:10 — Tutorial V1 and first-sighting introductions (user request, Claude design)
- Design: `docs/design/TUTORIAL_V1.md`. The tutorial is a separate run kind (`tutorial-` id: no autosave, no XP, no
  Specialization lock, account effects off) on an opt-in world modifier `tutorial` (one map, 6 waves, 3 camps).
- First-sighting introductions (enemy kinds, structure kinds, merchant archetypes, tower bodies) play once per account
  in the normal game too (Settings toggle, default on). During an intro the simulation runs at ×0.12 and all player
  input is ignored for ≤ 4 s: this is presentation, **not** a tactical pause (the player cannot act), so the
  "no tactical pause / no pause budget" decision stands.
- The tutorial is the only place with explanatory text; normal panels keep "title + decision".

### 2026-12-02 ~22:00 — Water grafts merged (C2 work, completed by Claude)
- Native Water and the craft catalogue use only Candidate E: G3 `hydrostatic_head` (direct-hit reader), G4 `decompression`,
  G5 `pressure_wave` (one splash at head cap; splash children hang on `decompression_splash` and carry the non-decompressive
  lineage). Every wet source feeds the one target head. Legacy Water slot ids `push`/`backflow`/`wave` migrate to the new id at
  the same grade on save and recipe load (`scripts/rune_slot_migrations.gd`, `docs/gameplay_v2/WATER_MIGRATION.md`); the
  historical 130-scenario and Wind parity corpora are archived unchanged, only the affected cases were replaced. Native Water
  no longer pushes (Blood forced-movement bleed from Water is gone; Wind still provides it). No engine family left Godot/Python
  (ForceMove / Replay / TravelingWave remain for future use). Godot measures splash distance in world tiles with an O(N) scan
  of the enemy list; Python uses the route axis. Report: `docs/archive/gameplay_v2/reports/WATER_GRAFTS_C2.md`.

### 2026-12-02 ~22:45 — Artifacts/structures V2b merged (Neon, reviewed by Claude)
- Implemented as designed in `docs/gameplay_v2/ARTIFACTS_STRUCTURES_V2B.md`; report `docs/archive/gameplay_v2/reports/ARTIFACTS_V2B_NEON.md`.
- Claude accepts one deviation: the Charm Seller's Royal Offer is a rune one grade above its best stock rune (charms no
  longer exist since VN3-2b). Forge Melt shipped because the armory had no sell path.
- Curated runestone pool +10 recipes (21 → 31), each measured ≥ the plain rune of its root grade.
## 2026-12-02 — Eğitim V1 ve ilk karşılaşma

- **Tasarım kararı (Claude)** — Eğitim kendi tohumu, başlangıç kaynakları ve altı dalgasıyla ayrı bir koşudur.
  Hesap ilerlemesi, Uzmanlaşma kilidi ve koşu kaydı yoktur. Eğitim bittiğinde veya geçildiğinde ana menüdeki
  yeni hesap rozeti kalkar. Adımlar, kabul edilmiş oyun eylemlerini dinler. Ayrıntılar `docs/design/TUTORIAL_V1.md` içindedir.
- **Tasarım kararı (Claude)** — İlk karşılaşma boyunca oyuncu girdisi kapanır, simülasyon mevcut hızın
  0,12 katıyla sürer. Bu kısa gösterim en çok 3,7 saniye sürer. Atlanabilir ve tür başına hesapta bir kez çalışır.
  Eğitim ayrı bir karşılaşma kümesi kullanır. Kamera, gösterim öncesi hedefe, boyuta ve yöne geri döner.

### 2026-12-02 ~24:00 — Tutorial review fixes (Neon read-only review, Claude fixes)
- Intros never close a reward/reveal/receipt modal and never start during camp resolution (they wait); a queued enemy
  that died or leaked is skipped and stays unseen; any intro ends at once on run end / map travel / save load (queue
  cleared); a loaded run marks already-visible structures as observed without intros.
- Tutorial: the scout marker floats on the fog top, so any cell adjacent to the scout target accepts the click; Esc
  (clear selection → pause menu) is never gated; read-only previews and held camera keys ask the gate silently (no
  per-frame "Not yet" toast); coach anchors for castle HP, next-wave preview and champion point at visible controls
  (roads_v1 front chips); "New run" from the tutorial's end screen goes through the menu path that settles a saved run;
  the tutorial writes no run-log files. EN/TR texts corrected (button names, Charm Seller, champion rout, calques).
- Open asset gap (corrected 2026-12-03): the watchtower and the forge have no 3D models of their own — the world uses
  the runestone / caravan models (`scripts/structure_dressing.gd`), so the intro portraits match the world. Proper
  models (voxel factory) are a separate asset task.

### 2026-12-03 ~04:30 — Skill trees V5 layout (user: readable, PoE-like, never overlapping; Claude implemented)
- Generator `tools/meta/trees_v3.py` writes layout `v5_regions`: every category is a region (Grace towers split into
  Towers / Supporters); inside a region a tidy radial fan grows from the hub (contiguous angle slice per subtree → no
  crossing edges); regions sit on a wide half-ellipse placed by arc length (discs never overlap); root edges are stored
  as `ui.route` highways (root → shared group gate → region gate → entry) so the tree visibly branches.
- View (`ui/meta_trees_view.gd`): tinted region discs with a carved rim and a stone title plate outside the disc,
  highways, names on opaque pills, readable minimum stone size, secondary prerequisites / bridges / exclusive pairs only
  for the hovered or selected stone (or both ends lit), exclusive badge on keystones, focus views frame a half's regions.
- Bug fixed: `scripts/meta/tree_text.gd` lost the "%" of unsigned numbers, so every Turkish percentage line read
  "-%,0f". Hard checks `tests/test_skill_tree_layout.gd` (overlap, texts, number formats, name widths, EN/TR).
- Node content unchanged in this pass (same ids, costs, effects, prerequisites; saves unaffected).

### 2026-12-03 ~04:00 — Level curve rescaled for Gameplay V2 (measured; reversible)
`data/meta/progression_v1.json` level curve a 37.63 → 3.763 (1 XP per kill unchanged). Evidence: revised advanced bot,
real persistent progression (`tests/artifacts/progression/q1n_persistent20`): biome 2 / 21 waves from run 3 to run 20,
130–190 XP per run, 0–1 Grace point per run after run 3 — "repeated failure without meaningful progression". The curve
was fitted to ~2,000–5,000 kills per pre-V2 run. Existing accounts keep their XP and gain the levels it now buys.
Fast deliberate loss stays inefficient (4 XP vs ~170 per run). Re-measure q1 with the new curve before final calibration.
### 2026-12-03 — Castle road approaches

- New `roads_v1` runs, including the tutorial, opt in to `roads_rev = 3`. Four straight approaches run from the
  castle footprint to the compound gates and join the road tiles. These cells are reserved for roads.
- The compound radius is 5 and the start reveal radius is 10.5. Enemy routes still end at the compound gates.
  Earlier saves retain their resolved road layout, including saves created before the revision flag.


## 2026-12-03 — Castle v4, summon models v2, skill tree V7 (Claude)
- **Castle v4 (user: "redo the castle for the 4 roads; place the castle merchant accordingly").** Road maps draw
  `props/v2/castle4.glb`: 4-fold symmetric core with a gatehouse on every road axis (scale 1.0, ramps land on the
  approach tiles), plus four modules in the diagonal quadrants of the unbuildable compound (smithy, store, watchtower,
  market) — never on a road. Source `production/units/pipeline/castle4.py`. Maps without `road_net` keep castle2.
  The castle merchant's stall stands on the market plaza (castle cell + (3, −3), camera-facing quadrant) on maps with
  castle approaches (roads_rev ≥ 3); older road saves keep their merchant's original physical cell.
- **Summon models v2 + elemental variants (user: "a fire golem, an electric volcano, if the game can").** Golem,
  volcano, hive and meteor rock remade in the structure voxel language (`production/units/pipeline/summons_v2.py`,
  2-voxel cell, same footprints) with fire / ice / electric / poison / water variants. Display only: `vfx.summon_variant`
  picks `summons/<kind>_<element>.glb` from the element the creating event already carries (lava → fire; a volcano's
  own lava stays base); missing file → base model. Old GLBs backed up in `_build/summons_v1_backup/`.
- **Skill tree V7** (round-2 decision, `docs/design/SKILL_TREE_V4.md` §6): trunk + crown/roots, three boughs, tidy
  radial categories, tapered curved branches; positions only, content unchanged.
- **VFX per ability** (user: "did you really make every VFX its own?" — no): design `docs/design/vfx/VFX_PER_ABILITY_V1.md`,
  C2 implements (`work/vfx_abilities`); engine v2 (Neon + C1 review) merged.
- **Castle town (user, 3 Dec ~14:00: "the buildings around the castle look bad and disconnected; an outer wall, small houses
  between it and the castle — a castle people live in").** The four loose modules were replaced: an outer curtain wall
  at 8.8 u from the centre (8 wall segments, 4 corner towers, a town gate over every road — enemies pass under it) and
  four L-shaped town quarters between the keep and the wall (two rows of plastered houses facing the two roads with
  flagstone lanes; an outer yard each: market square with the castle merchant, smithy, storehouse + well, watchtower +
  stable). All inside the unbuildable compound (radius 5 tiles); decor is cleared there. Pieces from
  `production/units/pipeline/castle4.py`, placement `world_builder._build_castle4`.
- **Tower price model (progression pass, reversible):** `camps_v2.economy.tower_price = exp 1.18 + split counters`;
  biome-2 HP stays ×2 (q5: insensitive); the biome-2 wall goes to the bot (Neon `work/bot_fronts`). PROGRESSION_BALANCE §3.4.
- **UI text sweep (Neon, merged):** 15 real UI fixes (tower name plate, action row, stat rows, wave medallion, resource
  plaque, tab badges, locked-drag caption on the tip layer, mana fee cost pills, craft label avoidance, graft ring
  caption, nested Alt tips, trees top bar, relic replace text, pack title, toast width) and a calibrated
  `tools/ui_text_audit.gd` + `tests/test_ui_text_audit.gd`. Open design question kept for Claude: the top HUD needs
  1,548 px at 1:1 — at 1440×1080 / portrait the wave plaque overlaps the side bands (compact variant needed).

## 2026-12-03 (afternoon) — loot feel, front markers, N12, static world, bot fronts, VFX v3 (Claude)
- **VFX v3 (user: "2D VFX in 3D, no shader, assets unused — I want 3D VFX").** C2's per-ability pass rejected; Neon
  rebuilds every family the Gatekeeper way (`docs/design/vfx/VFX_V3_3D.md`). Fire approved on the GPU (Claude, user
  agreed: "I liked Fire too"); review rules for all families in `work/vfx_v3/REVIEW_FIRE.md` (no flat crescents lying on
  the ground, enemies stay readable inside persistent fields, flames hold volume from the diagonal camera, bright red
  ground splats belong to Blood only).
- **Loot feel v1 (user: "packs, the boss reward — more looting effect, reward feeling, dopamine")**, binding design
  `docs/design/LOOT_FEEL_V1.md`: the player opens rare+ pack cards (click → rarity-scaled charge → flip; Space/Enter opens
  all; 3.2 s idle opens them), rarity sparks / legendary screen wash, best card pre-selected in keep-one packs (a click on
  any card takes it); bosses drop loot in the world (`scripts/vfx/loot_burst.gd`: pillar, ring, voxel shards in the five
  loot colours, display only); relic cards charge the same way; payouts count up (`hud._update_live`).
- **Front markers (user: "where they come from must not be in the top bar; a UI element on the road in the 3D world").**
  The top-bar gate chips are gone. `scripts/world/front_markers.gd` (owned by the game root, driven by
  `hud_status.update_director_fronts`): per front road a billboard danger plate (boss cell + skull, never depth-hidden,
  constant on-screen size) over the road where it leaves the explored area, plus three chevrons on the road that pulse
  towards the castle. The existing explored-road glow (`world_rt.front_glow`) stays.
- **N12:** the rune analysis graph is a map — wheel/pinch zoom around the cursor (0.6× fit … 2.5×), drag to pan (left past
  5 px, middle, right), double-click on empty space refits; the content cannot be lost off-screen.
- **Static world (user: "the sun, the light and the objects are fixed; no physics should run").** Measured
  (`docs/research/static_world_perf_2026-12-03.md`): no physics exists on static objects, decor is batched, the frame
  costs ~5 ms GPU at 1080p/4060 and goes to the real-time lighting stack, not static geometry. Baking static data would
  save ≤ ~0.5 ms; runtime auto-LOD is rejected (no effect on flat-shaded voxels). Fixed: tree tint moved from MultiMesh
  per-instance custom data to a per-batch material uniform — GL Compatibility (Intel iGPU) drew those trees black/neon.
- **Bot front coverage (Neon, merged):** fair-information `is_hostile`, opening front reserve, zero-mana supporter
  placement, fronts before second attackers; bf_after2 vs bf_before: 18/18 reach biome 2 (same), mean waves 20.7 → 21.7,
  open-front deaths 12/18 → 0/18, no account state worse. Report `docs/archive/gameplay_v2/reports/BOT_FRONTS_NEON.md`.
- **Description scan (C2, merged):** only Water G3–G5 texts were stale (hard-coded numbers → `{param}`);
  `tools/vnext/locale_vnext.py` re-synced with the live locale. Report `docs/archive/gameplay_v2/reports/DESC_SCAN_C2.md`.
- **Codex batch:** C1 `work/summon_crowd` (crowd MultiMesh tier above the 160-unit visual budget, display only) and C2
  `work/summon_rework` (golem / hive / volcano / meteor rework for crafting: phase A measure + options → Claude decides →
  phase B). Ready-made combo recipes (item 3) wait.
- **Front markers v2 (user: "no marker on the road; one polished UI element whose look follows the wave size, like
  military ranks; colours from red to black").** One billboard rank badge per front road (2D Factory `hudv3.threat`
  v1.3): R0 raid (one camp, early attack) → R1 warband (its 3rd+ attack) → R2 two or more camps → R3 a champion (a
  camp's final attack) → R4 two or more champions; chevrons 1/2/3, then skull(s), crown on R4; red → black; R2+ glow.
  Rank from the public schedule (`front_markers.rank_for`). The road chevrons are gone.
- **Baked shadow mode (user: "render the shadows once along the light and play them instead of computing").** Low /
  medium / high presets: static casters baked once into a ground mask (`scripts/world/baked_shadows.gd`), moving things
  draw planar shadows (`scripts/planar_shadow_node.gd`), the real-time sun shadow map is off (−1.1…−1.3 ms of ~5.3 ms,
  `docs/research/static_world_perf_2026-12-03.md`). Ultra keeps real-time shadows (objects shading each other).

## Enemy look and motion v3 (2026-12-03)
- All enemy models are built in the tower / structure forge language (4-voxel cells, bosses 6; forge materials and baked
  light; no sub-cell detail) by `production/units/pipeline/enemies_v3.py`; the 2-voxel first pass was rejected.
- Models stay one rigid mesh (user: "do not split them"); motion is per-kind procedural gaits and deaths (ENEMIES_V3 §6).
- Enemies draw through per-model MultiMesh batches (`scripts/vfx/enemy_batch.gd`, C1, merged); effects that need their
  own material (hit flash, frozen, death) borrow a pooled node model.

## Profile reset and level curve (2026-12-04)
- Main menu → Settings → "Reset profile" (two clicks) wipes the account, run saves, autosaves and the last-run record;
  settings and game logs stay (`scripts/meta/account.gd` `wipe_profile`).
- Player level curve is front-loaded: `xp_to_next(L) = round(35 · L^0.25)` (was 3.763 · L): every level is a Grace point,
  i.e. a new mechanic, so run 1 gives ~3 (level 4), then ~3 per run easing to ~2; the whole tree needs 7,165 XP (data/meta/progression_v1.json).
- Playtest telemetry rides on the game log switch (default on): `scripts/telemetry.gd`, report `tools/run_log_report.py`.

## World spread v5 and camp kit v6 (2026-12-04)
- New runs carry `layout_v5` (scripts/world/world_spread.gd): spacing ×1.15 (spacing rules, not map growth), a 4-cell open build ring around the castle,
  human structures 1–2 cells from a road and facing it, wild ones ≥ 3 cells off-road; the map grows from 64 in 2-cell
  steps when the content does not fit. Flagless saves are unchanged.
- The director never sends a rear camp down a road while a camp ahead on it is unfinished.
- Enemy camps use kit v6 (`production/units/pipeline/camp_v6.py`) and turn into their generated ruins when they fall.
- Structure introductions are world-anchored panels (ui/structure_tag.gd); enemy / tower intros pause and wait for input.

## Enemies v3 in the game (2026-12-04)
- Ten new kinds, data-keyed generic behaviours (`scripts/enemy_v3_runtime.gd`: death children, summon pause, death zone,
  tower slow / stop, first-hit haste, death portal) with Python parity; Agnes / Tobias are constant 2-tile auras
  (`blessed` / `marching`), strongest-wins. Commanders carry their own names and models. New saves also keep the
  reserved next army (`wave_armies`).
- Their cues go through `scripts/vfx/enemy_fx.gd` (display only, called from the runtime).

## Summons wear down (2026-12-04)
- Golems and hives have one HP pool that decays at `max_hp / (life × summon_decay.stretch)` (stretch 1.6); enemy hits
  take from the same pool. At 0 a native summon goes and the tower calls it again after 1.5 s; event-born (grafted)
  units decay the same way and never respawn. Godot ↔ Python parity.

## Koşu v3 (kullanıcı, 6–7 Ara 2026; Claude tasarımı)
- **Plan:** `docs/design/RUN_V3_MASTER_PLAN.md`, katalogları `docs/design/run_v3/` altında (BALANCE, TREE, ARTIFACTS,
  EVENTS, MAPS). Kullanıcı kararları K1–K48 orada listeli; çelişen eski kararların önüne geçer, ama yalnız
  `campaign.run.modifiers.run_v3` taşıyan koşularda. Bayraksız kayıtlar ve testler eski kurallarla kalır.
- **Kapsam:**
  - 6 küçük şerit harita (3 normal + 3 boss); kademe + Mühür (PoE 2 tarzı, düşman oyuncuya göre ölçeklenmez).
  - Harita geçişinde yalnız mana ve taş taşınır; kuleler % 60 söküm, söküm animasyonu.
  - Yapılar, sis açma ve 4 yollu harita kalkar; sis yalnız çevrede.
  - Kale olayları (mektup) ve çarşı (8 → 16 satır) + gezgin tüccar ("bir kez al / ticarete aç") + vitrin paketi.
  - Sıfırdan 45 + 16 eser; bütün yuvalar açık.
  - İnanç parası + seviye (iki koşu arası en çok 1 yeni mekanik) + dereceli düğümlü tek İnanç Ağacı.
  - Hesap düzeyinde düşman tanıtımı; dalga bütçeleri × 1,6.
- **Ertelenenler:** aktif yetenekler (K27), biyomlar ve elemental araziler (K45).
- **Sayılar:** `data/run_v3.json` (tek ayar dosyası; kullanıcı oynayarak test eder, uzun bot ölçümü yok, K32).
- **Bayrak:** `game.gd new_runs_v3` gerçek oyunda 2026-12-08'den beri açıktır (`scripts/game.gd`: varsayılan `not --script`); `--script` süreçleri eski akışta kalır, kayıtlar kendi bayrağını taşır.
- **Model A** sürer: savaşa müdahale yok.

### Koşu v3 — çift dalga kuralı (Claude, 8 Ara 2026)
- Çift dalga yalnız iki dalganın kampları ayrıysa ve hiçbiri şampiyon (son) saldırısı değilse açılır: normal haritada W1+W2,
  boss haritasında hiç. Böylece her kamp bir dalgada tek saldırı çözer. Ödül: öldürme manası/taşı, İnanç ve iki dalganın
  dalga sonu ödülü ×1,25. (MASTER_PLAN §5 "boss W6'da kapalı" bunun özel hâli.)
- v3 haritalarında keşif yok (K15): şerit baştan açık, gözcü ruhu kapalı; sis yalnız kenarda.

### Koşu v3 — İnanç ağacı v2 ve HUD (Claude, 8 Ara 2026)
- Ağaç "rün dünya ağacı": rünler taç (yukarı), diğerleri kök (aşağı). Her başlangıç rünü iki dala ayrılır; eksen düğümleri
  komşu rünlerin birbirine bakan ilk dal düğümlerinden çıkar (Alan: Ateş_K1+Buz_K1, Kontrol: Buz_K2+Su_K1, İletim:
  Su_K2+Elektrik_K1; Tik Ateş_K2'den, Zincir Elektrik_K2'den) ve iki kilitli rüne çatallanır. Kilitli rünler de iki kısa
  dal. Düğüm kimlikleri, maliyetler, etkiler değişmedi; yalnız kenarlar/konumlar/ikonlar (`tools/faith_tree_build.py`).
- v3 HUD: eserler sağ panelde (sol alt kuşak yok); kale mektubu sol üst bildirim; sol üst altıgen İnanç seviyesi; çift dalga
  Başlat'ın yanında kare.
- v3 haritalarında merdiven karosu yok.

### Koşu v3 — 9 Ara oyun testi kararları (Claude, 9 Ara 2026)
- **Tam belge:** `docs/design/run_v3/PLAYTEST_2026-12-09.md` (H1–H25 → D1–D13 arayüz, G1–G7 oynanış, B1–B2 sayılar).
- **Tek kapatma mekaniği:** her panel/sayfa yalnız sağ üst X + Esc ile kapanır; alt sırada yalnız birincil eylem kalır.
- **Tüccar:** Kale Tezgâhı (boş yuvalar boş kart), Gezgin Tüccar (kartta "Al" + "Tezgâha ekle", sağ tıkla gizli eylem yok),
  Sandık (Fabrika sandık sanatı); can yenileme kalktı; takas grid dışına; ürün ipucu = satın alma kartı, öneri satırı yok.
- **Kale mektupları v2** (`docs/design/run_v3/EVENTS_V2.md`): kısa hikâye, "Yok say" kartı yok (X erteler), her olayda en az
  2 gerçek seçim, sonuç satırları veriden (bedel/kazanç/kayıp/gecikmeli/olası), gecikmeli etkiler ve devam aşamaları,
  bazı olaylarda "cevapsız kalırsa" sonucu. Eski "hikâye satırı yok" kararının yerine geçer. Şans yüzdeleri gizli kalır.
- **İnanç ağacı v3 görünümü:** düğüm tek taş (çerçeve içinde ikinci yuva yok); tür boyut + kenar + kenar içi taş/çivi ile;
  dereceler "2/5" rozeti; adlar yalnız sığdığı yerde (önem sırasıyla, hiç üst üste binmez); tüccar ve olay kökleri 4'er kısa
  dallı küme (önceden tek uzun zincir), kökler zikzak; ipucu tam cümle + anahtar kelime + şu an/sonraki değer + bedel +
  "önce bağlı taş"; koşu sürerken ağaç salt okunur (`FT.run_locked`). Düğüm kimlikleri, bedeller ve etkiler değişmedi;
  tüccar/olay kümelerinde bazı ön koşullar kısaldı (dallar kökten başlar).
- **Zorluk:** kademe can ×1,55, sayı ×1,10, harita içi ×1,14, yeni bütçeler, boss haritası 2 kamplı (ön kamp + kale);
  ekonomi biraz kısıldı. Zehir İzi özyinelemesi (gücün büyük kısmı) hata olarak düzeltilir.

### Koşu v3 — 9 Ara oyun testi 2. tur kararları (Claude, 9 Ara 2026)
- **Profil = bütün kayıt yuvası** (`scripts/meta/slots.gd`): hesap (İnanç, ağaç, seviye, istatistik), koşu kaydı, otomatik
  kayıtlar ve son koşu kaydı yuvaya aittir. İlk yuva eski kök dosyaları kullanır (göç yok); diğerleri `user://slots/<id>/`.
  Hesap içindeki eski "profiller" (Uzmanlık yük düzenleri) v3'te gösterilmez. Script/test süreçleri yuvaları görmez.
- **v3'te Kutsal Rün Parçası (KRP) yok:** menü plakası, hesap sayfası ve kamp bossu ödülü İnanç dilinde; KRP motoru eski mod için durur.
- **Menünün sol üstü oyundaki "bekçi" bandıdır** (`ui/meta_keeper.gd`): altıgen madalyonda İnanç seviyesi + kenarında XP; bantta İnanç
  (+ mekanik hakkı) ve profil. Menü, hesap ve ağaç ekranlarında aynı pikselde sabit; oyunda aynı bant mana + taş gösterir.
- **Ağaç düğümleri:** altlarında ad yok (ad ipucunda); derece, taşın altındaki yayda boncuklar (alınan = altın); kilit taşı ışınlı 8
  köşeli yıldız plakası + bölge renginde ışıma, önemli taş 4 köşeli yıldız, mekanik taşı camgöbeği ışıma; ikonlar kırpılmış ve büyük.
- **Kuleye aynı rün bırakılırsa yerinde birleşir** (aynı rün + derece; aynı ücret, sınır ve aşı kuralı; farklı rün eskisi gibi değiştirilir).
- **Kale avlusu** (`scripts/castle_court.gd`): kaleye yalnız kale mektubu grupları kanat ekler (EV_M2 tapınak → `castle5_temple`,
  EV_M4 maden/kan → `castle5_mine`); dünyadaki yapılar (sunak, mağara, POI tezgâhları) kaleye monte edilmez. Gezgin tüccarlar her
  haritanın başında (1. harita dahil) kale köşkü kurar (`castle5_booth_<tür>`); tıklayınca o tüccar açılır. Yerleşim rastgele
  değil, kalenin kendi eksenine göre SABİT bir plan (kullanıcı: "rastgele bina atılmış gibi"): kanatlar kalenin iki yanında
  (0, ±3) kapısı yola dönük, kapı önünden kanatlara taş sokak (2, ±1..3) ve kapıda fener çifti, her kanadın arkasında bir küçük
  ev (−2, ±3), köşkler yolun iki yanında karşılıklı çarşı sokağı (3/4, ±1). Uymayan yuva (yamaç, su, başka seviye) boş kalır,
  yerine başka hücre aranmaz. Parçalar `production/units/pipeline/castle5_court.py` (castle5 dili, makbuzlu).

### Rün mekaniği — Zehir ve Su (Claude, 9 Ara 2026; kullanıcı: "iyileştirme azaltması pasif olsun, oraya başka mekanik")
- **Zehir:** zehirli düşman her derecede daha az iyileşir (heal_supp G1 %20 … G5 %40, zehrin doğal saldırısında). G3 mekaniği
  **Aşındırma** (`corrosion`, StatusArmorCorrode): taşıdığı hasar-zamanla durumunun her yığını zırhtan `acid_shred` eritir
  (G3 0,02 / G4 0,025 / G5 0,03; aşı olarak her DoT barındırıcısında çalışır; Godot `enemy.effective_armor` = Python `sim.effective_armor`).
  Eski `heal_suppression` kimliği `ability_migrations.poison` ile `corrosion`a göçer.
- **Su:** "Hidrostatik Baş" oyuncuya anlamsızdı → oyuncu dili **Su Basıncı** (iç kimlik `hydrostatic_head` aynı).

### Sandıklar (Claude, 9 Ara 2026 akşam; kullanıcı: "common ile rare aynı paketten çıkmasın", "biraz kumar")
- Her sandık dar bir nadirlik bandından çeker (kule: küçük common/uncommon, büyük uncommon/rare, mega rare/epic/legendary;
  eser: küçük common, büyük rare, mega epic/legendary). Derece ayrı tablodan; kule ve rün sandıkları G5'e kadar çıkar ve
  ağacın derece sınırını aşabilir (kumar). Bandında açık öğe yoksa sandık satılmaz.
- Eser sandığı tek eserden ucuzdur: fiyat = bandın eser fiyatı × 0,6 / 0,75 / 0,9 (2 / 3 / 4 kart).
- Açılış: yelpaze dağıtım, kenardan dönen kart, süzülme, üstüne gelince kalkma + eğilme; ölçek hiçbir zaman 1'i aşmaz.

### Tüccarlar v4 (Claude, 9 Ara 2026; kullanıcının tüccar mesajı)

`docs/design/MERCHANTS_V4.md`, uyuşmadığı yerlerde koşu v3 çarşısının (RUN_V3_MASTER_PLAN §6) yerini alır:
- **Kale tüccarı.**
  - 8 kale rünü satar. 8'den fazla rün açıksa mektupla kategori seçilir: element ya da çağrı.
  - 4 kale kulesiyle başlar; her yeni haritada 1 kule eklenir, en çok 8.
  - Şampiyon sandıkları artık kule, rün ya da eser olur.
  - Kalede takas yok.
- **Meslekler:** kule tüccarı, rün tüccarı, dövizci, paketçi, kumarbaz, rahip, demirci. Eser bekçisi kalktı.
- **Ziyaretçi ve kalede yaşayan tüccar.**
  - Ziyaretçi bir kez satar, fiyatı ×1,25.
  - "Kaleye ekle" bütün tüccarı kaleye yerleştirir: tüccar koşu boyunca kalır, her haritada stoğunu yeniler ve kendi
    olay havuzunu açar.
  - Kalede 1 yer var; Kale Konağı düğümleri ve Tüccar Dostu eseri yer ekler.
- **Fiyat.**
  - Harita içinde düşüş yok; sayaçlar harita başında sıfırlanır.
  - Tüccar fiyatı ×(1 + 0,12 × (harita − 1)).
  - Veriden tahmin edilen gelir artışı haritalara göre ×1,27 / 1,57 / 1,93 / 2,82 / 3,37.
- **Demirci sökmesi.** Seçili kuleyi kayıpsız geri verir: gövde cephaneye, rün çantaya.
- **Kod:**
  - `scripts/bazaar_v3.gd`, `data/merchants_v4.json`
  - olay grubu `merchants`, koşulu `resident`
  - ağaçta `MERCH_M4`–`M6`; K1/K4/K6 artık `resident_capacity`

## Run v3 düşman canı: tek ölçek (10 Aralık 2026)

- **Hata düzeltildi (uygulandı):** run v3'te düşman canı hem kademe büyümesiyle (`RunV3.hp_mult`, `wave_hp`) hem de
  klasik tür başına harita üssüyle (`Enemy.scaled_stats`, `map^(harita−1)`: normal 2,2, iri/boss 3,2…) büyüyordu;
  6. haritada normal ×52, iri ×335 fazladan can. Bulgu: kullanıcının istediği bedava model ajanlarının analitik denge
  hesabı (`tools/balance_calc/`, `docs/research/BALANCE_CALC_V1.md`); Claude kodda doğruladı. Artık
  `game.enemy_map_index()` run v3'te 1 döner (kamp/dalga tür çarpanları sürer); klasik koşular değişmez.
  Test: `test_v3_stats` (2 kontrol).
- **Uygulandı (kullanıcı, 10 Ara akşam: "önerilerini uygula"):** `tier.hp_growth` 1,55 → 1,35 (`data/run_v3.json`).
  Hesap aracı v2'ye göre M6D6 talebi 18.642 → 8.138 EHP (−%56); G3 sınırında son dalgalar hâlâ zor (odaklı 6 kule
  oran 1,97, kalabalık 12 kule 1,17; M1–M4 ≤ 1), G4 erişimiyle odaklı 0,77. Kesin ayar oyun testiyle.
  Test: `test_run_v3_flow` "tier HP growth 1.35".
- **Kale kulesi fiyatı tek kaynak (uygulandı, 10 Ara):** koşu v3'te `game.castle_body_price` pazarın fiyatını
  (`BazaarV3.castle_body_price`, `merchants.v3_castle_body_price`) döndürür; kart, cephane düğmesi ve tahsilat aynı
  sayıyı okur. Önceden tahsilat eski yollar ekonomisinden geçiyordu (6. haritada 12. gövde: teklif 59, tahsil 37 taş).
  Kural MERCHANTS_V4: 6 × 1,18^(bu haritada alınan) × nadirlik × derece × harita ölçeği. Klasik koşular değişmedi.
  Test: `test_v3_stats` (2 kontrol), hesap aracı `paid_body_price` = katalog.

### Trail ikinci tur — Godot portal koordinatları

- **Uygulandı:** iki kamp eğrisi kale önünden aynı yol bölümünü paylaştığında Wanda'nın portalı o bölümden geçen
  iki koldaki düşmanları da taşıyabilir. Giriş ve çıkış, düşmanın kendi eğrisindeki mesafeye çevrilir.
  Ayrı bir koldaki portal o kolda kalır. Python referans simülasyonu tek doğrusal rota kullandığı için
  birleşen yol testi Godot'ta çalışır (`tests/test_v3_seals.gd`).

## Harita cilası: plato tonu ve kıvrılan nehir (10 Aralık 2026, kullanıcı: "map generatoru polish et")

- **Platolar:** yükseltilmiş tepeler (dünya y > 0,5) biyoma göre ayrı bir yayla tonu alır (`biomes_v3.json` `shader.highland_tint`; çayır açık ada çayı, buzul serin, kanyon açık sıcak); aşağı bakan kenarlarda çim dudağı ve ara sıra kıyı taşı (görsel ayrıntı katmanı). Yalnız çizim; kayıtlar değişmez.
- **Nehir (üretici 2):** `v3_map.gen = 2` olan yeni haritalarda nehir her 4–7 satırda 2–3 karo kıvrılır; `gen` taşımayan kayıtlı haritalar üretici 1 ile aynı haritayı üretir (kayıt kuralı).

## Harita üreticisi 3: yalnız şerit + sapma engelleri (10 Aralık 2026 akşam, kullanıcı)

> "Sisle kaplı alanı generate etmeye gerek yok, bir iki tile yeter; asıl dekorasyonları koy; alttaki kampın yolu üste
> çıkıp diğer kampın yoluyla birleşip tekrar aşağı iniyor — neden düz gitmediğini açıklamak için oraya orman, yükselti,
> taş koyalım."

- **Yalnız görünen alan üretilir:** `v3_map.gen ≥ 3` olan haritalarda karolar yalnız şerit + 2 hücre (`map_v3.json`
  `terrain.gen3.margin`), dekor yalnız şerit + 1 hücrede (başlangıçta açık çerçeve) üretilir. Geri kalanı opak sisin
  altındadır ve zaten çizilmiyordu. Dış dağlar ve orman bu 1 hücrelik çerçeveye iner (şeridi saran orman kenarı);
  kullanılmayan dekor bütçesi şerit içine 3 ek koru olarak gider. Kale çevresindeki başlangıç açılım diski gen 3'te
  uygulanmaz (şeridin dışını, karosu olmayan hücreleri açardı); şerit + 1 zaten açık.
- **Sapma engelleri:** kamp rotalarındaki her U (bacak, koşu, ters yönde bacak) için yolun düz gideceği çizgi (U'nun
  ağzı) üzerine engel konur: ağzın 1 satır içinden dışa doğru 3 satır (şerit kenarı ≤ 5 satırsa kenara kadar, dış
  ormana bağlanır), uzun ağızlarda yalnız ortadaki %70 (6–12 hücre; uçlar kule için açık kalır). %55 orman, %45 ortası
  taş çıkıntılı orman. Yola, nehre, merdivene 1 hücre boşluk; plato, kale avlusu, kamp çevresi korunur.
- **Kayıt kuralı:** yeni koşular `gen: 3` alır (`game.v3_map_modifier`); gen 1/2 haritaları birebir aynı üretilir
  (960 haritada eski üreticiyle `var_to_str` karşılaştırması, fark 0).

## Eser ve İnanç ağacı etki denetimi (11 Aralık 2026, kullanıcı: "gerçekten etki ediyor mu — VFX ve hitbox olarak")

Muse Ember 215 maddeyi (61 v3 eseri + 154 ağaç düğümü) kodda izledi (`tools/effect_items.py`, `tools/effect_review.py`,
rapor `docs/research/effect_audit_2026-12-11/`): 144 OK, 13 bekleyen düzeltmeyle çözülmüş, 46 zayıf, 7 VFX uyuşmazlığı,
2 bozuk, 2 etkisiz. Claude doğruladı; kararlar:

- **Tüccar düğümleri** kapıyı gerçekten açar: İnanç koşusunda pazara yalnız ağacın tüccar listesi (+ kule tüccarı) gelir
  (`bazaar_v3._open_types`; listesi olmayan eski kayıtlar eskisi gibi).
- **Buz Kırığı** yerel parçalanmanın (buz G4+) erken hâlidir; ikisi üst üste binmez (Godot + Python).
- **Görünen etki görünür:** alan yarıçapı bonusu alan dairesini de büyütür (`vis_base_r`); kurulum önizleme halkası
  yerleşik kulenin bütün menzil bonuslarını gösterir; dev böcek ×1,6 boyutta; yanma sıçraması ve av işareti görünür.
- **Sekme ve delme oyuncu için tek stat:** rün ve gövde sekmesi/delmesi aynı bonusları alır.
- **Yol boyu akan alanlar da alandır:** alan yarıçapı/süresi eserleri onlara da uygulanır.
- **"Hasar" kulenin bütün hasarıdır:** hasar çarpanı veren eserler o kulenin zamanla hasarına da uygulanır.
- **Durum süresi** zamanla hasar, donma ve sersemletme sürelerini de kapsar (yığın sayıları ve eşikler hariç).
- **Elemental Araziler (EV_M5)** yalnız **Kül Toprağı**'nı açar (MAPS.md §3: yolun 4 karoluk kesiminde zemin alanları
  ×1,5 süre, yalnız `v3_map.gen ≥ 3` haritalarda); biyoma bağlı elemental araziler sonraki iş (MAPS.md §2.3).
- Kale tezgâhının yalnız sıradan ürün satması kuraldır, eksiklik değildir.

### Etki denetimi — çalışma kopyası uygulaması

- Alan ve durum süreleri ile isabet, tik ve eşik hasarı aynı koşullarda hesaplanır. Godot yol alanları şerit ve gerçek
  rota geometrisi üzerinde çalışır. Python referansı tek boyutlu rota üyeliğini kullanır. Godot'a özgü gövde
  mekanikleri, Kül Toprağı konumu, su üstü ve yükselti konumu Python referansında modellenmez.
- İlk kule eseri, takılı gövde ve rünün etkin derecesini yükseltir. Envantere dönen eşyanın asıl derecesi korunur.
  Kayıtlardaki isteğe bağlı derece alanları asıl dereceyi taşır. Önceki kayıtlarda bulunan dereceler korunur.

## İnceleme sonrası açık tasarım kararları (Claude, 11 Aralık 2026)

Codex'in "ürün/tasarım kararı" diye bıraktığı bulgular (`docs/research/game_review_2026-12-10/`):

- **Şampiyon canı (E03):** run v3'te tek kaynak `data/run_v3.json` şampiyon tablosu (× kademe can çarpanı) ve oradaki
  kale eskortları; eski `boss × 12 × camps_v2` yolu yalnız klasik koşularda kalır. Uygulayan önce/sonra harita başına
  şampiyon canını raporlar.
- **Temas hasarı (E06):** v3'ün 10 yeni türünün `contact_dps` değeri en yakın eski arketipten gelir (hızlı → koşucu,
  iri/kalkanlı → iri, destek/büyücü → normal); golem savunması onları görür.
- **Yavrular (E11):** bölünen düşmanın çocukları ve nekromant kemikleri mana ödemez (taş zaten 0); ödeme ebeveynin
  ölümündedir.
- **Mektup seçimleri (L-09, L-10):** "N taneden birini seç" ve eser kurbanı oyuncuya sorulur; yeni ekran yok,
  başlangıç eseri seçimindeki kart seçimi (structure_decision) kullanılır. Kurban edilecek eser sahip olunan eserler
  arasından seçilir.
- **Lanetli kart (AE-07, TLC-04):** paket/sandık kartındaki lanet görünür: kartın sol üstünde lanet sigili, ödül
  satırının altında lanetin adı (tek satır, açıklama yok); kart kenarı lanet kırmızısı. Yeni sanat yok, mevcut lanet
  ikonu ve renk token'ı.
- **Destekçi rün açıklaması (TXT-02):** destekçiye takılı rün saldırı hasarı göstermez; derlenmiş SupportProgram'ın
  etkilerini gösterir ("komşu saldırganlara +%X hasar", uzatmalar, verilen durumlar) — aynı ipucu bileşeni.
- **Mektup eksenleri (TF-04):** tüketicisi olmayan defter eksenleri yeni mekanik icat edilerek bağlanmaz; kartlardan ve
  veriden çıkarılır. Eski katalog satırı laneti ve simya takası da (v4'te karşılığı yok) emekliye ayrılır.
- **Sonraki haritada iyileşme (TLC-02):** harita geçişi kaleyi zaten tam cana döndürdüğü için bu seçenek anlamsız;
  "sonraki harita +2 azami kale canı" olur.
- **5× hız (TF-06):** run v3'te ağaç düğümü gerektirmez, herkese açık (oynanış ödülü değil, rahatlık).
- **Kale avlusu (ND-6):** 4 tezgâh yuvası bilinçli; pazar aynı anda 4'ten fazla yerleşik tüccar önermez, fazlası
  sonraki haritaya kalır.
- **Ödül penceresi (structure T05):** modal tıklamayı tamamen keser; boşluğa tıklama altındaki dünyaya geçmez.
- **Gözcü (S04):** gözcü kulesi yalnız klasik/büyük dünyada var (run v3 şeridi baştan açık); değişiklik yok.
- **Rekor ödemesi (skill T08):** rekor = bu profilin aynı ya da daha yüksek kademede ulaştığı en ileri harita; onu
  geçen koşu öder.

## Duet incelemesi sonrası kararlar (kullanıcı onayı + Claude tasarımı, 11 Aralık 2026)

Kaynak: Claude Duet game-designer incelemesi (https://claude.ai/artifact/Cpe5X4CbaJmrZTU7sD1v7s): ilk 4 haritada en
zor dalganın talep/savunma oranı ≤ 0,75, 6. haritanın son dalgası 2,35; eserlerin yalnız 5'i dizilimi değiştiriyor.

1. **Zorluk testere dişi.** Her harita kendi içinde tırmanır: ilk dalga oranı ≈ 0,6, son dalga ≈ 1,2; sonraki
   harita yine ≈ 0,6'dan başlar (oran = `tools/balance_calc` talep / referans savunma). Boss haritalarında son dalga
   ≈ 1,3. Ayar yalnız `data/run_v3.json` dalga/kademe eğrileriyle yapılır (harita içi büyüme, kademe adımı, dalga
   bütçesi); kod sabiti yok. Hedef: M1–M6 her harita için ilk ve son dalga oranı ±0,1 içinde.
2. **Eserler yeni element/gövdeye yönlendirir.** v3 havuzuna altı eser (sayılar `artifacts_v3.json` params'tan,
   metin `{param}` ile):
   - *Elementler Arası* (nadir): sahip olunan her farklı kule elementi için bütün kulelere +%6 hasar (en çok 5).
   - *Yabancı Rün* (sıradan): her harita başında hiç kurmadığın bir aileden ücretsiz G1 rün.
   - *Fırtına Kuyusu* (nadir): Islak düşmana vuran elektrik ×1,3 ve +1 sekme (su + elektrik).
   - *Kor ve Zehir* (nadir): zehirli düşmandaki yanma tikleri ×1,25 (ateş + zehir).
   - *Buz Kırıcı* (nadir): donmuş düşmana taş/çarpma hasarı ×1,5 (buz + taş).
   - *Karma Tabur* (sıradan): 3 farklı gövde türün varsa destekçilere +1 menzil.
   Simgeler Claude'un 2D fabrika işi; o gelene kadar aynı eksenin mevcut simgesi.
3. **Mühür: zorluk + ödül eşli 3 kart.** Kolay (değiştiricisiz, temel ödül), orta (1 değiştirici, +ödül), zor
   (2 değiştirici, daha çok ödül + kademe adımı). Değiştirici havuzu İnanç ağacındaki ilerlemeyle sırayla açılır
   (başta yalnız can/sayı değiştiricileri; ağaç ilerledikçe hız, zırh, şampiyon, iki giriş). Seçim yine atlanamaz.
4. **Görsellerde önce bozuk efektler.** Yeni görsel işten önce efekt denetiminin VFX bulguları ve görünmeyen etkiler
   kapanır; yeni sanat ancak sonra.

Daha önce kararlaştırılıp sıraya alınanlar (Duet): boss aşamaları (%66 / %33), dalga ortası kale mektubu sözleşmesi,
rün/kule kodeksi + ilk açılışta duraklatmayan kısa açıklama; element zeminleri ve günlük tohum sonra.

## Oyun testi sonrası kararlar (13–14 Aralık 2026, kullanıcı oyun testleri; Claude tasarımı)

Bu bölüm aşağıdaki eski kayıtların yerine geçer: Kapalı Çarşı mührü, mühür ödül sayıları, İnanç ağacı bedelleri,
kale tüccarı kapasitesi, ilk girişte eşzamanlı dünya kurulumu, VFX paket/sprite hattı, eski ses adayları.

**Mühürler v2 ve denge (uygulandı; sayılar provisional).** `docs/design/run_v3/SEALS_V2.md`. Her harita sonunda üç yol:
Sakin (+0), Sınama (+1 kademe, 1 hafif/orta zorluk, +%50 mana/taş/İnanç), Kıyamet (+2 kademe, 2 zorluk biri ağır,
+%120 ve o haritada her şampiyon eser seçiminde +1 kart). "Kapalı Çarşı" kalktı (oynanış çıkmazıydı); yerine "Pahalı
Çarşı" (fiyat ×1,6); eski kayıtlarda `bazaar_closed` = `bazaar_expensive`. Denge (kullanıcı: "oyun çok kolay"; ölçüm:
düşmanlar yolun %6–25'inde ölüyordu, hedef %45–65): `wave.enemy_hp_scale` 0,8→2,4, `hp_growth_in_map` 1,16, bütçeler,
`money_growth` 0,18, dalga ödülü 45 + 14 × dalga. Kademe büyümesi aynı. Doğrulama: oyun testi / profil botu.

**Tüccarlar (uygulandı).** Her tüccar her haritada stok yeniler; İnanç ağacında açılmamış tüccar türü hiç gelmez (kule
tüccarı da `MERCHANT_ROOT` ister); satacak şeyi olmayan tüccar gösterilmez; kale kapasitesi tabanı 0 (`resident_capacity`,
ağaç açar). "Kaleye al" yer yoksa gizli, doluysa pasif; değiştirme sorusu yok. MERCHANTS_V4 başındaki not.

**Eser havuzu (uygulandı).** Run v3 eserleri yalnız oyundaki rünlere uyarsa gelir (`V3Artifacts.fits`, `runes_in_play`:
kale rünleri + çanta + kulelerdeki rünler, aşılar dahil). Havuz daralmasın diye her rün için 5 uyumlu eser: 37 yeni rün
eseri (`data/artifacts_v3.json`; ikonları Duet'te, şimdilik aynı rünün ikonu).

**İnanç ağacı (uygulandı, 14 Ara).** Bedeller: küçük derece 30/45/60/80/100, önemli 400, anahtar 1200 (kullanıcı:
"anahtar çok daha pahalı olmalı"), mekanik 300 + 1 hak. Koşu sürerken ağacın tamamı kilitli; koşular arasında bir yeni
mekanik ve bu pencere bir koşu **bittiğinde** açılır (hata düzeltmesi: yalnız yeni koşu başında açılıyordu,
`progression.settle`). İpucunda "Derece n/5 · şu an · sonraki" satırı yok: noktalar dereceyi, açıklama derece başı artışı
söyler. Ağaca "Koşuyu bitir" düğmesi (iki basış).

**Metinler (uygulandı).** Oyuncunun gördüğü her metin tek dosyada: `production/text/RUNECRAFT_TEXTS.json`
(`tools/text_book.py`; sözlük `GLOSSARY.md`: Kamaşma, taşıyıcı ≠ ana rün). Duet 837 metni elden geçirdi. Zanaat
açıklama örnekleri (`tests/fixtures/craft_explain/golden.json`) yalnız Godot çıktısından üretilir
(`tools/craft_golden_dump.gd`).

**Arayüz (uygulandı).** Duet'in eser ekranı v2 (çerçevesiz, yan panel kapanır, kuşak dar ekranda satır kırar), yükleme
ekranı v2, sekizgen kule yuvaları, kale mektupları risk renkli liste, üst barda sonraki dalganın düşman türleri ve
sayıları (yerli 22×16 sayı plakası), ortalama "hafif sol" hatası (ekran ortası, Craft'a 24 px pay), duraklatma başlığı
Ayarlar gibi, FPS alt ortada. Rün çarkının runik diski ve mekanik ikonları geri geldi (yerli boyutlu disk Duet'te).

**Yükleme (uygulandı).** İlk giriş dünyayı harita geçişi gibi karelere böler (`map["_staged_terrain"]`, yalnız oyuncu
yükleme ekranı altında; testler eşzamanlı): yükleme 12,7→5,3 sn, en uzun donma 10,3→1,5 sn
(`tools/load_freeze_probe.gd`). Isınma efektleri perde kalkmadan temizlenir (başlangıç noktasında görünüyordu).

**Görsel ve ses.** VFX V4 (Astra, `docs/design/vfx/VFX_V4.md`) eski sprite/flipbook/paket hattının yerini aldı. Dünya
(Astra): Duet yolları ve nehirleri (ışık çizgisi yok), nehir/lav/buz akışı, çöl doku çeşitlemesi, çölde palmiye yok,
kamp zemini, sallanan dekor gölgeleri, gerçek zamanlı düşman gölgeleri (kalabalıkta GPU 1,0→2,2 ms, 60 fps). Sesler:
eski adayların hepsi reddedildi; SFX V2 sıfırdan, doğal/akustik, VFX ile eşli (`docs/design/audio/SFX_V2.md`, Neon).
