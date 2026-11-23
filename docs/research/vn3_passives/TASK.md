# Task VN3-2b: remove the tower passive system, switch the live game to tower bodies V2 (RuneCraft, opencode GLM 5.3)

Work only in `work/vn3_passives/repo/` (your copy; `repo_base/` is the untouched base). Never use /tmp. Every Godot
run goes through the slot script with the main project's absolute path, from inside `repo/`:
`GODOT_SIM_TIMEOUT=3000 /home/asreonn/uwu/Scripts/games/godot/project-TD/tools/godot_sim_slot.sh bash tests/run.sh [-- --only X]`
(headless only; no gamescope/GPU). Read first: `repo/AGENTS.md`, `repo/docs/design/vn3/VN3_PLAN.md` (decisions K1–K8),
`repo/docs/design/vn3/RuneCraft_Kule_Govdeleri_Kodeksi_V2.md` §0, `repo/scripts/bodies.gd`, `repo/scripts/unlocks.gd`,
and in `repo/scripts/game.gd` the new `buy_body`, `body_price`, `use_tower_body` / `_v2_body_action`, and in
`repo/scripts/save_system.gd` `migrate_bodies_v12` (all already done by Claude; do not redesign them).

## Background (decided, do not re-discuss)

The user's VN3 spec removes the random tower passive system completely ("Eski rastgele pasif sistemi tamamen
kalkacak … Eski pasiflerin görünmez şekilde çalışmaya devam etmesine izin verme"). A tower's identity is now its
**body** (`data/tower_bodies_v2.json`, 14 bodies, fixed rarity, grade G1–G5). Body items are
`{"tower": body_id, "grade": G[, "paid": n]}` (`Towers.is_v2_body`). Old saves already migrate (passives refunded in
Mana Stones). Legacy class towers (`configure(class, rarity, rolls)`) stay only as the neutral sim tower
(`body_id == ""`, used by `tools/vnext/balance_sims.gd`) and inside old-save migration.

## Do

1. **No passive anywhere in live play:** remove passive generation (castle/merchant passive offers and passive packs in
   `merchant_pools.gd`, `merchants.gd`, `packs.gd`, `data/shop_v1.json` passive kinds, `data/merchants_v1.json`
   passive weights; structure/cave rewards of kind `passive` in `structures.gd` and its data → replace each with the
   SAME expected Mana Stone value, computed by the existing quote/price code, documented), passive equip/remove
   (`rune_store.gd`, `game.gd equip_passive/remove_passive`), passive combat effects (`Towers.effective/value/echo_due`
   users in `tower.gd`, `combat.gd`: momentum, echo, blood_oath, harvest, chain_master, expanse, swift_decay,
   lingering, breaking_point, soul_tether), and passive UI (armory passive cells, tower card passive rows, tower ring
   passive slots, passive tooltips, `effect_explain` passive context, card faces, drag preview, dev lab passive
   controls). A paid pack escrow or merchant offer from an old save that still holds a passive must deliver its Mana
   Stone value instead (never a passive item, never a lost payment).
2. **Bodies in live play:** the castle tower shelf sells the OPEN bodies at G1 through `game.buy_body` (filter with
   `game.unlocks.body_open(id, Bodies.rarity(id))`, price `game.body_price`); merchant/structure/pack tower outputs
   produce v2 body items (grade = the rolled rarity rank + 1, body = a random OPEN body whose fixed rarity matches the
   rolled rarity, else the nearest lower rarity that has an open body; deterministic from the existing rng). The
   tower card shows the body name (EN/TR from `tower_bodies_v2.json` "en"/"tr"), its rarity colour and `G<n>`, damage
   (`Bodies.damage`) and attacks/s (`Bodies.aps`); no passive rows. Keep the existing Penpot skin; add no new art.
3. **Tests:** update or delete the tests that assert the removed behaviour (passive tests, class-build tests:
   e.g. `test_passive_v1.gd`, `test_passive_v2.gd`, parts of `test_towers.gd`, `test_tower_bodies.gd`, `test_armory.gd`,
   `test_save.gd`, `test_packs.gd`, `test_shop.gd`, `test_v8.gd`, `tests/ui/run_ui.gd`, Python tests that model passives).
   For every deleted/rewritten check, list it in the report with the reason. Never weaken a test that is about
   something else; never change a fixture to hide a real regression.
4. EN/TR locale parity for any new key (`scripts/locale/en.json` / `tr.json`, keep their format: `json.dumps(…,
   ensure_ascii=False, indent=2)` + trailing newline). Remove now-unused passive locale keys only if nothing reads them.

## Do not

Do not change rune mechanics, `data/rune_mechanics_v1.json`, `tools/vnext/*`, `scripts/bodies.gd` mechanics,
`scripts/unlocks.gd`, the save migration logic, merchant V2 design (levels, formats, gambler — a later phase), the
neutral sim tower, or anything under `production/`, `assets/`. No commits.

## Acceptance

From `repo/`: full `bash tests/run.sh` via the slot script (report the last `N/M checks passed` line and every FAIL),
`bash tests/python/run.sh` (exact totals), and `grep -rn -i passive repo/scripts repo/ui` must show only: save
migration, legacy sim/class code paths kept on purpose, and comments explaining the removal (list them). Write
`work/vn3_passives/REPORT.md` (Turkish): files changed, removed behaviours, value replacements, test list, totals,
open questions. Last line `DONE`.
