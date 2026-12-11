# Progression campaign experiments

Run commands from the game root. The driver finds and uses the shared Godot lock, runs headless, uses a 20 Hz simulation step, and gives every game process its own XDG data, config and cache under `tests/artifacts/progression/`. Each output directory is unique to an experiment. A failed child, script error, or unfinished campaign fails the batch. To continue a stopped batch, repeat the same arguments with `--resume`. The driver validates each reused result and restores the last settled account snapshot before the next run.

## Controlled measurements

```bash
python3 tools/progression/experiment.py --output heldout matrix \
  --accounts fresh/balanced developing/grades advanced/supporters \
  --tiers novice competent advanced --policies adaptive_generalist artifact_adapter \
  --versions legacy improved
```

The default held-out seeds are 73121, 73177 and 73237. The historical calibration seeds are 7, 11 and 19 (`--split tuning`). To select other seeds, use `--split custom --seeds 101 102 --output NAME` before the subcommand. Freeze the policy before measuring held-out seeds. With the same seed, account, tier, strategy and overlay, `--versions legacy improved` isolates the preparation policy change. The legacy runner retains the original action selection and executor. Its idle traces include a read-only evaluation of what the revised planner could have done in that exact state.

Use `--accounts all` for all 48 legal profiles, or pass named profiles as above. `diagnostic` uses the game's all-open test flag and has its own CSV and JSON. Every other state starts from the actual account unlock snapshot. The six budgets are documented in `account_plan.gd`. The generator creates explicit starting XP, HRP and any achievement history needed for the controlled fixtures, then buys each node through the tree API. A fixture is a controlled starting condition. Persistent fresh campaigns never receive the fixture history. The fresh directions have identical zero-budget starts.

To regenerate the receipts in an isolated workspace, set project-local XDG directories and run the generator under the shared lock:

```bash
flock /path/to/project/work/locks/godot.lock timeout 1200 nice -n 10 \
  godot --headless --path . --script res://tools/progression/generate_accounts.gd
```

## Persistent progression

```bash
python3 tools/progression/experiment.py --split custom --seeds 91129 \
  --output progression-20 persistent --runs 20 --spending families economy \
  --fixed-world --deliberate-loss
```

Each direction plays a fresh account, using the normal road director, adversaries, travel and reward code. The account is saved with the normal account writer, reopened for the next run, and advanced via real Grace and Specialization purchases. Death uses the game's existing settlement. The game travels indefinitely, so the instrument treats three map clears as campaign completion and ends the surviving run using the game's final abandonment settlement reason. The run ID is deterministic per world seed and run number so paired variants see the same account reward rolls. Each result retains its settlement and each successful iteration promotes its own account snapshot into the series account. Defeat and three-map completion are the terminal outcomes.

With `--fixed-world`, all runs start on the same map seed and the policy has no cross-run map memory. Otherwise, each spending direction shares the same matched sequence of varying map seeds. The intentional-loss control uses a single affordable G1 starter on the first front, then calls each wave without further investment. This tests early XP farming with a real defense. Its rates use the same denominator as the active policy. Gameplay hours use simulated combat plus probe flight. Wall hours include engine initialization and preparation policy computation, with lock wait excluded. Human preparation time is outside both denominators.

Run checkpoints are 1, 3, 5, 10, 15, and 20. A new best is evaluated lexicographically by highest biome, then global clears. The driver reports consecutive runs without a new best and action categories added or dropped since the preceding run.

## Data overlays

The driver uses the existing `RUNECRAFT_BALANCE_OVERRIDE` file loader in headless script runs. Pass `--overrides PATH` before the subcommand to add any number of labeled variants beside the default. Every variant applies to every matrix cell. Nested object keys merge recursively. Arrays and scalar values replace the original values.

```json
{
  "growth115": {
    "files": {
      "data/camps_v2.json": {
        "economy": {
          "tower_cost_growth": 1.15
        }
      }
    }
  }
}
```

After the new tower-price model merges, the same command can set its nested `economy.tower_price` keys in additional variants. Castle quotes and paid prices come from the engine. The telemetry uses role-specific counters and price multipliers when the runtime provides them.

## Output

- `matrix.csv`, `matrix.json` and `matched_policy_comparison.*` give the controlled grid and paired deltas. `diagnostic.*` holds all-open runs separately.
- `persistent.*` contains each consecutive run, checkpoint, account before and after, purchases and stagnation. `rates.*` contains XP per simulated gameplay and wall hour.
- `decisions.jsonl` records considered action candidates, their scores and quotes, rejected engine actions, selection, and idle reason. A legacy idle counterfactual shows candidate availability at the original balance and board. Candidate scores estimate expected value and do not establish survival gains.
- `result.json` contains the complete wave log and economy ledger. Currency totals are deltas sampled around individual preparation actions, modal choices and combat steps. Opposite flows in a single call can net within that call. Body acquisitions and upgrade costs retain their sources, and each board checkpoint includes remaining purchasing power, attacker/supporter counts and grade distributions. Front establishment measures the first wave when a socketed attacker can reach visible road cells, relative to the first observed activation.
- `stdout.log` and `engine.log` retain the engine output. Every persistent run has its own account and every run has isolated XDG paths beneath the experiment.


To turn completed matrix cells and persistent runs into separate trajectory, comparison, economy and timing exports:

```bash
python3 tools/progression/analyze.py --output tests/artifacts/progression/review   tests/artifacts/progression/heldout tests/artifacts/progression/progression-20
```

The analyzer accepts partial batch tables and emits matched deltas only for pairs with both completed cells. It exports action costs and sources in `economy_actions.*` using the same run, biome and wave keys as `wave_economy.*`. Diagnostic batches can contribute economy and decision evidence while remaining outside the controlled account tables. The input receipt records each source directory and the rows actually read.
