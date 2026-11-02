# Task: rebalance the RuneCraft economy around the user's decisions (mechanics + purchase-bot measurement + tuning)

Read: `USER_DECISIONS.md` (the user's decisions, Turkish — they are the contract), `ECONOMY_V1_REPORT.md` (the last
measurement), `repo/runes/../` is not used: the Python reference lives in `runes/` (`runes/mechanics/resolver.py`,
`sim.py`, tests), the game in `repo/` (Godot 4.7, GDScript: `scripts/economy.gd`, `scripts/combat.gd`, `scripts/game.gd`,
`scripts/dev/session_modes.gd`, `data/rune_mechanics_v1.json` "economy" and the mana rune, `data/towers_v1.json`).
`runes/data/rune_mechanics_v1.json` and `repo/data/rune_mechanics_v1.json` must stay identical.

## Do, in this order (the user's priority)
R1. Mana mechanics:
  - Mark income comes only from real damage (overkill excluded) dealt to the marked enemy, through an income budget
    with diminishing returns: 8 strong towers around one mark must not give 8x mana.
  - Several Mana grafts / nodes must never convert the same damage event twice. One event converts once: the
    strongest converter fully, the others with a falloff, or not at all — choose and justify.
  - Multiple Mana investments give diminishing returns (targets below).
  - G5 crystal: +2 → +1 stone.
  - Siphon / mark shares and per-node caps: lower, tuned by measurement.
  - Implement the same rules in Godot AND the Python reference (sim.py / resolver.py where the mana rules live). Keep
    `tests/run.sh`, `runes/tests/python/test_mechanics.py` and `test_monotone_v2.py` green; update expectations only
    where the rule change is intended, and say which.
R2. Economy without Mana:
  - Lower passive income (now 3 mana/s).
  - Raise kill rewards and add a wave-completion reward that grows with the wave.
  - No unlimited waiting for mana between waves: check how the build countdown and the early-call bonus work today and
    make sure waiting is not a strategy.
  - Calling a wave early must never lose money compared to waiting.
R4. A purchase bot (new measuring tool, e.g. `repo/tools/econ_bot.gd`):
  - plays real runs headless: 80 starting mana, buys everything with the real shop prices and growth, builds towers,
    crafts / grafts with real fees;
  - the castle CAN fall;
  - strategies at least: no-Mana, 1 / 2 / 3 Mana investments (bought when affordable, not free), each with a sensible
    build order (keep it simple and documented);
  - records per wave: gross / net mana, stones, spending, castle HP, tower setup power (real DPS, kills, leaks), the
    wave lost (if any);
  - snapshots at waves 5 / 10 / 15 / 20 / 25;
  - Mana payback counted from the wave the Mana investment was actually bought.
Tuning: iterate the numbers until, with the bot:
  - a no-Mana player earns roughly 12,000–15,000 gross mana by wave 25 and can afford a big late build;
  - income multipliers vs no-Mana are ~×1.7 (1 investment), ~×2.1 (2), ~×2.5 (3);
  - neither strategy is forced: the no-Mana strategy must also be able to reach late waves.
If the bot cannot survive 25 waves with any sensible strategy, report that (it is a balance finding) instead of
weakening the enemies yourself.
R3 (only if time remains): test prices separately — passive pack 80, graft fee (the user does NOT want the first
grafts more expensive), G1 price (keep 40 unless the data says otherwise), tower growth ×1.15 cap ×3 and shop growth
×1.08 cap ×2 (both approved by the user, apply them).

## Rules
- Work only inside `docs/research/economy_v2/`. Never touch `production/tileset/`. No commits.
- Do not change rune combat numbers other than the Mana rune and the economy section. Do not change towers/passives
  except their prices.
- Keep runs reproducible under `runs/`.
## Deliverable
`REPORT.md` in Turkish (kısa özet; uygulanan mekanik değişiklikler; bot stratejileri; dalga 5/10/15/20/25 tabloları
— Mana'sız ve 1/2/3 Mana; hedeflere uyum; eski → yeni sayılar; riskler). Also `economy_v2.diff` (repo vs repo_base
and runes vs runes_base, unified diff) and the exact test result lines. End with a short final message.
