# Summon combos — can a player build a golem army, a volcano valley, a bee swarm? (Claude, 2026-12-03)

User (3 Dec): "did you research whether I can make a golem army, fill the place with volcanoes for a volcano valley, a
bee swarm — not special mechanics, combos I want to be able to build?"

Rules that allow it [M, code + spec]: `budgets.note` / `vnext.removed_caps` — no gameplay caps on summons; grafted units
are never rate-limited (`scripts/minis.gd` header); each eligible host event (a chain jump, a pierce contact…) calls one
mini summon (power ×0.44–0.87 scaled to trigger rate). Only limits: the artifact L03 quota and a VISUAL budget of 160
units (`minis.UNIT_VISUAL_BUDGET`; above it a unit still fights but gets no model).

Measured [M] with the real game in the sandbox (`tests/artifacts/combos/*.json|out.json`, `tools/sandbox.sh`), one tower,
60 s, warm-up 8 s, a dense stream (1 enemy / 0.35 s, 1500 HP):

| Build | Real DPS | Kills | Summons |
| --- | ---: | ---: | ---: |
| electric5 (base) | 217 | 1 | — |
| golem army: `electric5{chain:[golem3]}` | 865 (×4.0) | 31 | 425 golems (~100 alive) |
| golem army: `electric5{chain:[golem5]}` | 1321 (×6.1) | 66 | 375 golems |
| volcano valley: `electric5{chain:[volcano4]}` | 731 (×3.4) | 8 | 385 volcanoes (~75 alive) |
| light5 (base) | 73 | 0 | — |
| bee swarm: `light5{pierce:[hive5]}` | 272 (×3.7) | 5 | 163 hives (×5 beetles) |
| golem5 / volcano5 / hive5 alone | 260 / 172 / 44 | 2 / 0 / 2 | — |
Easy stream (220 HP): every build clears it (≈100 kills, 0 leaks) — the armies form: 215 golems, 199 volcanoes, 119 hives.

Findings:
- [M] All three fantasies are buildable today without special mechanics: put the summon rune as a graft on a host event
  that fires often and on many targets (Chain, Fork, Pierce, Prism). Chain hosts give the biggest armies.
- [M] Golem army is the strongest (×4–6 of its host) — a balance watch item, not a bug (power scales down per trigger).
- [M] Hive is weak as a standalone tower (44 DPS at G5 vs golem 260 / volcano 172) and only good as a graft;
  beetles have 1.5 s spawn spacing and short reach — [H] tune hive5 standalone (beetle count/attack speed) later.
- [H] Visual: a golem army of ~100 + beetles can pass the 160-unit visual budget in late game; beyond it new units are
  invisible. Raise the budget with a cheap MultiMesh path for minis, or draw the army as one batch, before players
  build mega-armies on purpose.
- [J] Make these combos discoverable: curated Runestone recipes / Tribe guidance ("Golem Legion", "Volcano Valley",
  "Swarm Lance") and the summon-element model variants (fire golem from a fire host etc., merged today) give them a look.
