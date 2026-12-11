# Free-model research for the progression-aware balance pass (2026-12-02)

Isolated read-only copy (`work/fm_progression`, own git root, opencode edit/bash denied). Reports are model output;
Claude verified the items below before using them. Unverified statements stay hypotheses.

- `policy_critique.md` (deepseek-v4.1-flash-free). **Verified by Claude:** every Stage G bot ran with
  `GameScript.new_runs_all_unlocked = true` (`tools/strategy_bot.gd:47`, also `strategy_telemetry.gd:48`) — Neon's 57
  runs were fully unlocked diagnostic accounts, not fresh accounts. Verified: the G3→G4 root upgrade buys a new G4
  rune (`strategy_bot.gd _do_root_replace` → `g.buy_rune(family, grade)`), ≈ 582 mana at k = 0, while combining two
  owned G3 runes costs only the combine fee — the "G3→G4 cliff" is a bot action-generation gap first.
  Other findings (coverage model saturating at W8, 4/8 policies cannot scout, artifact adapter has no acquisition
  action, `choose_sell_candidate` unused) handed to C1 (`work/progression_sim`) for verification and fixes.
- `progression_grind.md` (nemotron-3-ultra). Unlock costs/prerequisites tabulated from `data/meta/grace_v3.json`;
  to be cross-checked by C1's account-state generator before use.
- Price model and exploit reports: first attempt hit the opencode free quota; price tables were computed by Claude
  instead (`tools/tower_econ_calc.py`); the exploit hunt was re-run with another model.
- `artifact_exploits.md` (nemotron-3-ultra, second attempt). Static audit: no mana↔stone loop at current tuning (Mint
  14–17 mana/stone; tower sell/rebuy always loses stones; pack removed_value is a refund), Mint quota persists across
  save/load and is wave-bound. Open hypothesis: N18 discoveries cleared on removal could be re-earned after
  re-acquiring — moot after the N18 Trade Favour redesign (Neon must keep "only discoveries made while held").
