# Task: economy research with Mana runes (RuneCraft MVP) — the new pace, tower classes and passive runes

Context: the game just got a faster pace (data/rune_mechanics_v1.json "scale": attack x2, hit x0.40, enemies x1.5,
HP x0.67; DECISIONS 17), wave packs, tower classes + rarity, and passive runes (docs/TOWERS_AND_PASSIVES.md;
data/towers_v1.json; provisional prices: passive pack 40 mana, combines 4/8/12/16). A previous player study found:
strong late-game setups cost ~10,000+ mana while a player earns only ~1,400 mana by wave 7 (without Mana runes), and
real shop prices grow 1.15^k (max x3). The player designed the MANA RUNE as the answer (like Plants vs Zombies
sunflowers): socket / graft a Mana rune into a damage rune and income grows 1.5-2x or more. Nobody tested it yet.

## Questions (answer with data)
1. Income per wave and cumulative mana / stones up to wave 25 with 0, 1, 2, 3 Mana investments (Mana as a tower
   rune, and Mana grafted into a strong damage rune), at the new pace. Include mana regen, kill rewards, wave bonus,
   mana marks / siphon / crystals, Harvest passive. Read `scripts/economy.gd`, `scripts/dev/session_modes.gd`
   (`--econ` probe), `data/rune_mechanics_v1.json` "economy".
2. When can a player afford typical builds: one G3 tower, a G5 rune, a 3-node graft recipe, three G5 summon towers
   (~10,000 mana), passive packs / combines, rarer towers? Show the wave reached for each, with and without Mana.
3. Is the Mana rune's payback fair (cost vs extra income, waves to pay back)? Is it a trap or mandatory?
4. Propose economy numbers (kill reward, wave bonus, regen, rune / tower / pack prices, shop growth, Mana rune
   numbers) so that: early waves need choices, mid game can afford 2-3 graft recipes, late game (15-25) can afford a
   "power fantasy" build if the player invested in economy, and not otherwise. Old -> new with reasons.

## How
- The `--econ` probe builds a fixed defence; it lost at wave 8 last time. In YOUR copy you may add a stronger fixed
  defence or an invulnerable-castle variant (like tools/sandbox.gd uses `game.sandbox`) so the probe reaches wave 25;
  measuring code only, keep game rules unchanged; document every change. Headless:
  `godot --headless --fixed-fps 60 --path repo -- --econ <variant> --seed 3 --waves 25` (see session_modes.gd).
- Keep every run's input / output under `runs/`. Work only inside `docs/research/economy_v1/`; never touch
  `production/tileset/`; no commits.
## Deliverable: `REPORT.md` in Turkish (kısa özet, gelir tabloları, alınabilirlik tablosu, Mana rünü geri ödemesi,
önerilen ekonomi sayıları eski → yeni, riskler). End with a short final message.
