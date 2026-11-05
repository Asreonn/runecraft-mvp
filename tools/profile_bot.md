# Campaign profile measurement

## Phase 1.5 policy and evidence contract

The default seed set is **3,7,11,19,23**. Every mode now defaults to the
player-server step **1/60**; historical `--dt 0.05` is explicit opt-in only.
No difficulty outcome is part of the policy. The target ordering is evaluated
after behaviour and ledger validation, never used to adjust gameplay numbers.

Expert no longer reaches the historical persona's fixed five-position limit.
Its rolling tower plan grows with the camp, map, castle damage, recent/live
leaks and incoming boss; the public wave plan records the enemy composition.
Stone/focus positions address bosses, Ice/trapper adds control and electric /
fire positions cover crowds. Large spare wallets allow another complete intent
investment only when at most one existing intent remains unfinished. The plan
has no fixed tower-count ceiling. Actual building still needs a legal visible
cell and the real stone cost. Paid runes returned by an intent replacement are
resocketed into later bodies rather than accumulating unused while new G1s
are bought. An unaffordable intent falls through to grade upgrades or required
firing positions. The six authored intent families rotate (A,F,B,C,D,E), retaining
selected donor picks, including depth-two and depth-three trees. Native body
packs, eligible passives, merchants, and the conservative idle-tower relocation
remain enabled. This is a deterministic informed policy, not a blind human.

Schema 2 adds all successful purchases/orders with `reason` and `logical_wave`,
plus a `decisions` stream including **failed** attempts and before/after banks.
Each wave owns half-open `purchase_range` and `decision_range` slices, and
records start/end banks, exact income/outflow/sinks, real HP damage, defence
forecast and complete tower recipes/rarities/passives. W5/10/15/20/25
`checkpoints` expose both start and end wallets and cumulative investment.
Wallets are accessible cash, not an invented total campaign allowance; already
spent resources must be reported separately by a crafting comparison.
The Python validator checks every wave's conservation and sink sum, log range
partition, action attribution, reasons and final resource conservation. The
eight pure regression checks live in `tests/python/test_profile15.py`.

The paragraphs below describe the Phase 1 lineage; the 0.05 quick-mode and
three-seed defaults mentioned there are superseded by the Phase 1.5 defaults
above. Historical result claims remain historical, not new-run evidence.

```bash
python3 tools/profile_bot.py --quick --seeds 3,7,11 --out tests/artifacts/balance/profiles
python3 tools/profile_bot.py --smoke --profiles novice --seeds 3 --repeat-check --out tests/artifacts/profile-smoke
```

`--quick` and `--full` both run the complete campaign horizon: death, three cleared
maps (`--maps N`), 120 wave attempts, or an explicit 1,200 simulated second wave
cap. Only `--smoke` truncates at two attempts. A horizon/cap result is censored,
never a successful difficulty target. Runs are sequential, headless, under the
shared `work/locks/godot.lock`, `nice`, and hard process timeouts. The environment,
including `RUNECRAFT_BALANCE_OVERRIDE`, is inherited. All outputs must be inside
the project; failed reruns cannot reuse old JSON. `--repeat-check` requires exact
JSON equality for each repeated seed and profile.

`profile_bot.gd` extends the existing persona bot: novice uses the novice policy,
average uses builder, expert uses crafter_v2. Purchased runes, grade combines,
nested recipes, tower rolls and passives use existing game methods. A legal,
explored-cell placement policy replaces the historical classic-map placement.
Readers upgrade existing defenders when the planned tower purchase is blocked
by stone costs. Native exact affordability gets a tiny conservative reserve;
resources are never granted or rounded upward. The tool never modifies numbers.

The existing `player_session.gd` starts the real large world and advances the
same fixed-step game, projectile and tween processors. Between maps its native
`turn([], ...)` resumes the ordinary campaign rebuild. Castle death, champion
retries, exploration visibility and campaign ramps remain active. This is a
research policy with map/path knowledge, **not** the later blind-player test.
A novice chooses placement randomly; the other profiles maximize explored
route coverage. Scouting targets the nearest unexplored route cell and pays the
real flight cost. Known merchants are recruited only through real recruitment,
and affordable singles bought from their actual stock; paid singles may remain
unused in inventory. The inherited passive-pack policy remains active. This is
not an optimized merchant/pack valuation agent.

Compatibility with the later UI v15 stock rules is selected from actual public
stock, without changing game files: when the castle has no pack offers, body
and passive packs come only from active traveling merchants (stable ID order).
Native `offer_reason` and `confirm_pack` enforce capacity, including separate
body/passive limits. This branch buys advertised passive packs and equips their
results; it does not run the historical passive-combine heuristic. The older
snapshot retains its existing castle-pack and passive policy so earlier profile
measurements remain comparable. This compatibility branch still needs a run
against the merged main snapshot; this task does not import that snapshot.

Each JSON records every wave attempt (including champion retry), map/camp/wave,
death, kills/leaks, castle health, wallet balances, income, spending by sink,
purchase details and merchant discoveries with cumulative exploration cost.
Tick income is the actual wallet delta plus measured exploration spending;
build purchases are recorded individually with the existing persona hooks,
and merchant fees separately. Thus no assumed reward formula hides changed
income or costs. Mana and stone conservation are checked after each run by the
Python wrapper. Output intentionally excludes wall-clock timings. `summary.json`
is updated after each successful run. Rendering and UI acceptance are separate.

Known host limitation: Godot's dummy renderer can print shutdown RID/dependency
leak diagnostics after producing a real result. The wrapper requires process
success, a new nonempty result, and balanced wallets; these diagnostics still
need to be reported with host acceptance, rather than counted as a clean log.

Expert recipes are the authored A/F trees from
`docs/sandbox/intent_combos/intent_combos.json` (two/three selected layers).
Recipe construction passes every child `pick` to native `craft_add`; quotes
include every purchased G1, combine and graft fee. An unaffordable tree is never
fabricated. Novice scouts rarely (seeded 25% chance at wave 3 modulo 5), and
ignores merchant offers. Expert may sell and rebuild once per map during build,
only with at least two towers, zero cumulative damage from the old tower,
more than double explored-path coverage at the new cell, sufficient real refund
plus stones, and room for all returned items. Its paid rune is resocketed;
returned passives remain in armory. Refunds are income and logged as sales.

Canonical sink names are `towers`, `runes`, `grafts`, `combine`, `packs`,
`merchant_join`, `merchant_single`, and `scouting/light`. The last bucket is one
implemented flight-mana expense with two names for the same feature; no separate
light charge currently exists, and it must not be added twice. Script, parse,
load and invalid-purchase errors are fatal even if Godot exits zero. Engine
shutdown errors/warnings are recorded separately in `summary.json`, outside the
deterministic game-result comparison.

Runtime diagnostics print `PROFILE_START` before synchronous game startup,
`PROFILE_READY` after startup, and `PROFILE_PROGRESS` every 600 ticks with the
actual clock, pause state, phase and enemy count. Native clock stagnation for
120 consecutive ticks stops as `simulation_stalled`; a separate `ceil(1200 / dt)` tick
per-wave cap also protects against a frozen game clock. Neither guard resumes
or changes the game. `--quick` limits each engine to 1,200 wall seconds and asks
the game to stop gracefully after 1,185 seconds of post-startup simulation work.
`--full` defaults to 1,800 engine seconds; `--timeout N` overrides the budget.
The outer timeout additionally bounds lock waiting (engine budget plus 60s).
`wall_time_cap`, `simulation_stalled` and `wave_timeout` are censored outcomes,
not death/progression targets. Wall-censored runs cannot prove repeatability.
Startup may itself consume the engine budget before a graceful result exists;
then the runner correctly reports failure instead of accepting a partial file.

`--dt 0.05` is an optional research step matching the historical persona bot;
the default is 0.05 only in `--quick` full-campaign runs; `--full`, no mode,
and `--smoke` default to 1/60. Explicit `--dt` overrides every mode. An inner tool-owned `ProfileSession` overrides only
`tick()`, driving the same game, projectile and tween processors with the chosen
step. The player adapter itself is unchanged. Results and summaries record `dt`;
comparisons across different `dt` values are not deterministic replay checks.
No numerical combat rule is patched, but a different integration step can change
target admission, timing, damage and outcomes, so its results require that caveat.

The paired seed-3 two-wave smoke (`tests/artifacts/profile-dt-pair/comparison.json`)
kept mechanics/tower/campaign hashes equal and matched all four HP/kill/leak rows.
Novice spending matched, with +0.125 mana from one extra integration step.
Average's shopping trajectory differed: final wallet +29.042 mana / −14 stones
at 0.05, including one extra tower purchase in wave 2. Thus this establishes early
outcome agreement only, not resource/campaign equivalence or difficulty targets.

Quick mode is an intentionally coarse real-runtime policy experiment, matching
the existing persona bot measurement step. It does **not** reproduce a 60 Hz
trajectory: the measured economy/action drift above is material. Quick and full
both retain the complete campaign horizon (death, map limit or attempt limit),
except explicit `--smoke`. Nine profile/seed runs can therefore measure actual
outcomes without truncating each at two waves. Per-seed engine budget is 1,200s
in quick mode; fifteen minutes for the entire suite is a soft runtime goal,
never a claimed result. Two agreeing early waves do not establish the final
balance acceptance bar. Before/after comparisons must use equal `dt`.
