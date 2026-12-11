# Rune Kit vNext — Developer Mode guide (user acceptance checklist)

Developer Mode opens an isolated **Developer Test Map** inside the normal game. It uses the same towers, runes,
compiler, combat, enemies and campaign wave generator as a run. Nothing you do there reaches your saves, your
campaign, progression or the shop/economy of your run.

## 1. Turn it on

1. Start the game normally. Open the right panel → **Menu** (the game pauses).
2. Press **Settings** → tick **Developer Mode**. The choice is remembered on this computer
   (`user://runecraft_settings.json`).
3. A new button appears under it: **Enter Developer Test Map**.
   - It works **between waves** only (the run must be parked at a clean point). During a wave you get the message
     "The Developer Test Map opens between waves…" — finish the wave first.
4. Press it. The scene reloads into the test map. Your run is parked in memory and in
   `user://runecraft_dev_parked_run.json` (never in your save slot). If the game is closed while on the test map, the
   parked run is restored automatically on the next start.

Check: a gold **DEVELOPER SANDBOX** badge at the top; a message saying nothing is saved; mana and mana stones show
huge numbers; Save is refused ("Saving is disabled in the Developer Sandbox").

## 2. The Developer Lab panel (left side)

Each section header folds open/closed. **Hide panel** leaves only the badge and a "Show Developer Lab" button.

| Section | Controls | What to verify |
|---|---|---|
| View & simulation | Fog, Path overlay, Placement cells, Tower ranges, Damage numbers, Event IDs above targets, Slow motion, Record telemetry; Pause / Resume / Step 1 frame; speed ×0.25 ×1 ×2 ×3 ×6 | Step advances exactly one frame while paused |
| Resources & items | Grant rune (rune, grade 1–5, count); Grant all 14 runes (G5); Grant tower body (class, rarity); Add artifact; Clear temporary effects | Items appear in the real inventory/armory; the shop sells with the unlimited wallet |
| Rune / graft builder | Example builds; editable recipe; Host ability + Donor rune/grade/ability → **Add graft**; preview; tower class/rarity; **Build tower with this rune**, **Put on selected tower**, **Grant to inventory**, Copy/Paste recipe; Attack speed ×, Damage × → **Apply to selected tower**; Remove selected / all towers | The preview is the compiled graph combat runs: transforms, counts ("2 meteors"), N / N0 → R and the per-contact multiplier |
| Wave Lab (campaign waves) | Map, Camp, Wave, Run seed → **Preview source wave**; overrides (count, count ×, simultaneous group, interval, duration, subwaves, HP ×, enemy damage ×, armor, speed ×, healing ×, control resist, difficulty ×, boss auto/on/off, composition `kind:weight,…`, entry distance); **Run original wave** / **Run customized wave**; Pause, Resume, Step, Stop, Restart same seed, Clear all enemies, Reset test | The label reads e.g. **Map 3 / Camp 2 / Wave 8** with the source composition, boss flag, map seed, count multiplier and the camp's route stage; live progress shows spawned / alive / killed / leaked / remaining / bosses and the outcome |
| Unit spawner & benchmarks | Enemy type, number, path distance, Invulnerable dummy, Stand still; Spawn; benchmarks Single boss, 3 targets, 10 targets, 25 crowded, Healing test, Freeze / bleed conflict, Large load (500) | 500 requested = 500 spawned (progress line) |
| Diagnostics | Window (current 6 s / lifetime), filter; FPS, frame time, sim time, enemies, towers, units (+ LOD), fields, scheduled events, telemetry size; graft nodes (N, N0, R, ×, realized contacts, runtime ×); selected enemy (status keys, owner tower, stacks, intensity, time left, tick interval); counters; event timeline; **Export JSON / CSV**; **Export / Import scenario** | Files land in `user://dev_lab/` (path shown in the message line) |
| Rune vNext validation | **Run Rune vNext Validation Suite** | Every scenario T01–T16 lists PASS/FAIL with measured expected/actual counts. The suite resets the sandbox (enemies, effects and towers it placed). |

## 3. Acceptance walk-through (10 minutes)

1. Builder → example **Meteor rain on every burn tick (T05)** → **Build tower with this rune**. Wave Lab → Map 1,
   Camp 1, Wave 3 → **Run original wave**. Watch two small fire meteors fall for each burn tick.
2. Builder → **Electric Shrapnel (T04)** → Put on selected tower. Unit spawner → 25 crowded. Diagnostics → filter
   `fragment` → about 3 fragments per bounce.
3. Builder → **Deep tree ending in Volcano Call**. Spawn 25 crowded: many real volcanoes appear (units counter).
4. Builder → **Burn + Toxic Stacks (T02)**. Spawn 3 targets, select one enemy: its burn shows 3 stacks and a 0.723 s
   tick at full stacks; there is no poison key.
5. Wave Lab → Map 3 / Camp 2 / Wave 3 (= Wave 8) → set Count 500, Simultaneous group 25, Interval 0.02 → **Run
   customized wave**. The progress line reaches spawned 500/500. FPS is visible in Diagnostics.
6. **Run Rune vNext Validation Suite** → all PASS.
7. Menu → Settings → **Exit Developer Test Map**. Your run is back exactly where you left it (same wave, wallet,
   inventory, towers). Load/Save work again.
8. Untick Developer Mode: the Enter button disappears.

## 4. Limits worth knowing

- The test map is the classic short lane ("lane") or the 64×64 arena with fog off ("arena", default). It uses its
  own scratch campaign state; the Wave Lab sets that scratch state to the selected map/seed while it spawns.
- The original camp **position** is described (camp number = route stage, camp 1 nearest the castle); enemies enter
  on the test map's own route. Composition, HP, scaling and boss flags are the real ones.
- Ability icons come from the RuneCraft 2D Factory (`tools/asset_factory_2d/`); Penpot is retired (2026-11-29) — the old Penpot glyph fallback note is void. See the implementation report for the dated snapshot.
