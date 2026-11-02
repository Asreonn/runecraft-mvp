# Task: "faster and more crowded" global scale — sandbox study + frame-time check (RuneCraft MVP)

The user wants the game to feel livelier and more spectacular ("göz doyuruculuk"): more enemies, towers that attack
faster, and rune stack / threshold requirements that grow with it — with the SAME overall balance. The game now has
global pace multipliers in `repo/data/rune_mechanics_v1.json` "scale" (read by `game.pace()`):
`attack_speed` (every tower / summon attack rate), `hit_damage` (root power of every attack event; DoT and field
dps are per second and unchanged), `enemy_count` (enemies per wave), `enemy_hp` (every enemy's HP). Thresholds are
grade stats: ice `cold_threshold` (3), electric `charge_max` (3), poison `max_stacks` (5), blood `max_int` (4).
Waves now arrive in packs (`"waves"` in the same file). Tools: `repo/docs/SANDBOX.md` (`repo/tools/sandbox.sh`,
`"enemies": {"mode": "waves", "from": N}`, `spec` overrides with dotted paths such as `scale.attack_speed` or
`runes.ice.grades.3.cold_threshold`, reports with `real_dps`, kills, leaks and event counters).

## Questions
1. Find a scale set that keeps balance close to today (kills / leaks / real damage per wave stage over a fixed set of
   tower setups) while roughly doubling the number of attack events and raising enemies on screen. Start from
   candidates such as {attack 2, hit 0.5, enemies 1.5, hp 0.67} and {attack 2, hit 0.5, enemies 2, hp 0.5}; try
   threshold multipliers ×1, ×1.5, ×2 (per rune, all grades that define the key). Note: grafts that fire on every hit
   fire twice as often at attack ×2 — check whether graft-heavy recipes get stronger than plain ones, and find what
   compensates (e.g. a lower `carriers.projectile_hit.coef`, or hit_damage alone).
2. Use a fixed benchmark of tower setups covering the families: plain fire3 / ice3 / electric3 / poison3 / stone3,
   a hit-graft recipe (e.g. `fire3{fire_hit:[electric3,electric3,electric3]}`), a DoT-graft recipe, a threshold recipe
   (ice5 freeze grafts), a summon (hive3, volcano3), meteor; 1 and 3 towers; stages from 3, 8, 13, 20.
3. Does the user's failed combo `ice5{ice_shards:[electric3{chain:[ice3]}]}` start working at the new pace (frozen
   kills, shards, chain hits)?
4. Frame time: the sandbox is headless. Measure rendering cost of the candidate vs today with
   `gamescope --backend headless -w 1920 -h 1080 -- godot --path <copy> --resolution 1920x1080 --script res://tools/stress_probe.gd`
   on a copy of `repo/` whose `data/rune_mechanics_v1.json` "scale" holds the candidate (keep a pristine copy too).
   Report fps / p95 / max frame time and enemies / projectiles on screen. This machine's GPU may be the Intel iGPU.

## Rules
- Work only inside `docs/research/scale_v1/` (copies are fine). Never touch `production/tileset/`.
  No commits. Keep every experiment input/output in `runs/`. No game code changes — spec overrides only.
## Deliverable: `REPORT.md` in Turkish
Kısa özet; önerilen ölçek değerleri (eski → yeni) ve eşik çarpanları; denge tablosu (aşama × kurulum: öldürme / kaçan
/ gerçek DPS, eski vs yeni); aşı ağırlıklı tariflerin güç değişimi ve dengeleyici; oyuncunun kombosu; FPS ölçümü;
riskler. Finish with a short final message.
