# Task: hands-on gameplay research for RuneCraft runes (headless sandbox)

You are a game designer + balance researcher. RuneCraft is a 3D voxel tower defense: towers hold one rune; runes
(13 kinds, grades G1-G5) can be grafted into each other's abilities without limit (a rule compiler resolves every
combination). Read first: `repo/docs/SANDBOX.md` (your tool), `repo/design/RUNE_MECHANICS.md` (rules, Turkish),
`repo/design/DECISIONS.md`, `repo/docs/sandbox/catalog.json` (rune/ability ids, grade stats).

## What the player reported (Turkish, translated)
"I tried a few combos and we have problems. Example: on Ice's shard bounce I grafted an Electric that has Ice
inside. My intent: every time a frozen enemy dies, the enemies around it freeze too — at least get slowed. But dying
while frozen is very hard, enemies are never next to each other, bounces almost never happen. First, enemy density
must increase; then rune functions and mechanics must be reviewed."
A first sandbox run of exactly that combo (`repo/docs/sandbox/user_combo.json`) gave in 52 s: 32 cold applications,
**0 freezes, 0 frozen kills, 0 shards, 0 chain hops**, 2 kills, 66 enemies piling up.

## Your job
Play the game through the sandbox like a designer: think up combos with a clear INTENT, run them, check whether the
intent happened (event counters), find out WHY not, and propose fixes; then test the fixes with `spec` overrides (and,
where a number cannot express it, with small code prototypes in YOUR copy — see rules). Questions to answer with data:
1. **Enemy density**: what spacing / pack structure makes neighbour-based mechanics (chain, shards, frost nova, area,
   contagion, pierce, fields) matter, while single-target runes stay fine? Measure `neighbours_within_chain_range_avg`
   vs. chain hits / shard hits. Propose concrete wave structures (interval, packs, gaps, kinds mix) per wave stage.
2. **Enemy HP and tower damage**: with today's wave HP curve (14 × 1.22^(n-1)) and grade stats, do status thresholds
   (freeze at 3 cold, poison stacks, bleed, charge) ever get reached before the enemy dies? Find HP ranges where
   control/combos matter; propose an HP curve and/or stat changes.
3. **The player's combo** and its family: freeze → frozen death → shards → chain → freeze. Make it work as intended
   with the smallest, most general change (e.g. freeze threshold, cold per hit, shard reach, nested ice semantics,
   chain range, "frozen death" window). Verify each proposal in the sandbox.
4. **At least 12 more combos** across all 13 runes (incl. summons as donors, off-carrier grafts, deep nesting):
   intent → result → why → fix idea. Note mechanics that never trigger, feel pointless, or are overpowered.
5. Whether some mechanics themselves should change (not only numbers) — say exactly how, and show a prototype result.

## Rules
- Work ONLY inside this directory (`docs/research/sandbox_research/`). Never touch
  `production/tileset/` or anything outside this folder. No git commits.
- Run experiments with `repo/tools/sandbox.sh`. Keep EVERY experiment file and its output under `experiments/`
  (e.g. `experiments/e012_freeze_threshold2.json` + `.out.json`) so results are reproducible.
- Prefer `spec` overrides. Code prototypes are allowed only in `repo/` (your copy); for each one keep a diff in
  `prototypes/<name>.diff` and its experiment results. Run `bash repo/tests/run.sh` after a prototype to see what
  breaks (report it, do not "fix" tests to pass).
- Be quantitative: every claim in the report must point to an experiment file.
- Use `speed` 3 (default); 60-120 s runs; repeat important results with 2-3 seeds.

## Deliverable: `REPORT.md` (in Turkish — the player is Turkish), plus `experiments/`, `prototypes/`
1. Kısa özet (5-8 madde): en önemli bulgular ve öneriler.
2. Yoğunluk: ölçümler tablosu + önerilen dalga yapısı (aşama aşama).
3. Can / hasar / eşikler: ölçümler + önerilen sayılar (eski → yeni) ve gerekçe.
4. Oyuncunun kombosu: ne oldu, neden, hangi değişiklikle istendiği gibi çalıştı (öncesi/sonrası sayılar).
5. Kombo tablosu (≥12): niyet | sonuç | neden | öneri | deney dosyası.
6. Mekanik değişiklik önerileri (sayı dışı), prototip sonuçlarıyla.
7. Riskler: neyi güçlendirmek neyi bozabilir (tek hedefli rünler, ekonomi, performans).
Finish with a final message summarising the top recommendations.
