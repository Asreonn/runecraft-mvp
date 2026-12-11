# Balance read of the user's playtests (6 Dec 2026)

Source: the game logs of the user's last three runs (`user://logs/run_2026-12-04_01-45`, `run_2026-12-05_14-14`,
`run_2026-12-05_14-44`), reports via `tools/run_log_report.py` (copies in `tests/artifacts/playlogs/`). Measured facts
first, then Claude's reading, then proposals. Nothing here has been applied.

## Measured

| Run | Result | Castle loss events (wave: HP lost, cause) |
|---|---|---|
| 4 Dec, map 1 | 12 waves, castle 9/20 (session ended) | w6: 3 (Tobias + 2 Bob), w10: 4 (2 bosses), w2/8/11/12: 1 each |
| 5 Dec A, map 1 | cleared 15 waves, castle 5/20 | w3: 4, w4: 5, w7: 5 — all three are boss leaks |
| 5 Dec A, map 2 | lost at wave 8 | w3: 4 (boss), w4: 10 (boss + 6 runners/infantry), w6: 5 (boss) |
| 5 Dec B, map 1 | lost at wave 13 | w10: 8, w11: 6 (boss leaks at 89 % damage dealt), w12: 2 |

- Outside boss waves the player kills **everything**: in every run the wave's damage dealt ≈ the wave's whole HP pool.
- **Boss leaks decide the run.** One champion leak costs 4–10 castle HP (20–50 % of the castle). Early champions
  (camp final attacks at waves 3–4) leaked with only 8–67 % of their HP taken; late ones with 89 %.
- **Damage comes from 1–3 towers.** Of 4–6 built towers, usually 1–3 deal damage in a wave; the rest are IDLE
  (on another road, out of range, or unsocketed). Sentinel is almost the only body used (it hits harder near the castle).
- **Resources pile up.** Late waves end with 300–800 unspent mana and 50–180 stones.
- Power ramps fast: G3 two-rune grafts by wave 4–7 (e.g. `electric3{chain:[poison3:poison_tick]}`), wave 15 damage
  ~1,650 per wave on 4 active towers.
- G1 runes: raw hits are similar (7–12; stone 11.7, light 6.4, wind 4.8). Poison G1 is DoT only (2.6/s, 2 stacks): in
  run 5 Dec B, wave 1 with `poison1` leaked a runner and an infantry; electric starts (G2 from the start shop) never leaked.

## Reading (Claude)

"Gaining power is easy, controlling the game is hard" matches the numbers: the power curve is generous (combines and
grafts arrive early, money piles up), but the threat is not a curve — it is a few binary events. Three roads + camp
champions with high HP and control resistance mean the run is decided by *whether a tower covers the road the
champion comes down*, and one miss costs a third of the castle. Power doesn't help where the towers are not.

## Proposals (for the user's choice)

1. **Smooth the champion spike.** Castle damage of an early champion (camp attacks 1–3 total) 2–3 instead of 4–6; keep
   late fortresses at 6+. Or cap one leak at 15 % of max castle HP.
2. **Give the first champion a readable fight.** No champion before wave 5 on map 1, or early champions without
   control resistance, so one G2 tower on that road can stop it.
3. **Let towers matter on more than one road.** Wider range for towers on cells next to junctions / the castle gate,
   or 1–2 "crossing" cells per map that cover two roads (already where Sentinel players build).
4. **Turn the surplus into control, not more damage.** Late mana/stone sinks that buy coverage: a cheap tower move
   (relocate once per wave), more tower slots, or a castle ballista per road. Lower late income only if sinks are not
   wanted.
5. **Poison G1:** dps 2.6 → ~3.5 or 3 stacks so a G1 poison start clears wave 1 like the others.
