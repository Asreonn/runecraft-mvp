<!-- opencode/beam-free -->
# RuneCraft V2 design critique

## 1. Contradictions

**C1. "Authoritative" DECISIONS.md vs. the newer V2 design.** `AGENTS.md` says "Read `docs/DECISIONS.md` first: it overrides older design documents and reports." But `DECISIONS.md` (last update 2026-11-04) is older than `docs/gameplay_v2/` (2026-12-01) and still mandates the old single-path game: "Passive income is 1.5 mana/s" (`DECISIONS.md` §"Implemented economy v2"), "Preparation regen is limited to the existing countdown (initial 20s, then 15s), which auto-starts the next wave", and the old `enemy_camps.gd` "WAVES_PER_CAMP = 5" (`SYSTEM_DEPENDENCY_MAP.md` §"Map and route"). V2's `GAMEPLAY_V2_DESIGN.md` D2 removes the countdown and D6 removes passive regen entirely. An implementer following the authoritative file builds the old loop; following V2 builds the new one. No document resolves which wins.

**C2. The 5-November Overhaul doc is a second, unreconciled game.** `docs/RuneCraft_Gameplay_Overhaul_v2.md` (5 Nov 2026) proposes "Tanrı Himayeleri" (God Blessings), "Seraph" 50/50 risk structures, "Son Hücum" (Time God rush attack), "Kadim Rün" (Ancient Rune), "Ortak Yazgı" legendary, and a 5.3 status-decay model (grace 1.5 s, decay 0.5 s). None of `GAMEPLAY_V2_DESIGN.md` D1–D23, `STRUCTURE_CATALOG_V2.md`, or `ARTIFACT_CATALOG_V2.md` reference any of it. Yet both claim to be the V2 design. The Overhaul doc even says "Her kampın son dalgası boss dövüşüdür" (5-wave camps, old system) while V2 uses independent camps with champions. An implementer cannot tell which features are in scope.

**C3. D16 "silence is not information" vs. observable front history.** `GAMEPLAY_V2_DESIGN.md` D16: "Silence of a road is not information: the peaceful road also gets no special treatment in UI." But D15's front banners and road glow (`CAMP_AND_WAVE_DIRECTOR.md` §6) are shown every prep for `schedule[w+1]`. Over 3–4 waves a player trivially records which roads never glow and identifies the peaceful road. The UI gives no "special treatment," but the information is free. The claim is false as stated.

**C4. "Store nothing but {seed, completed_wave, retries}" vs. state that must be stored.** `CAMP_AND_WAVE_DIRECTOR.md` §3: "Save: store nothing but `{seed, completed_wave, retries}` — the schedule is recomputed." But D14 champion retry requires knowing which camps are destroyed and each camp's `attacks_left`; D13 camp state includes `discovered` and `status`. Discovery state is player-specific, not seed-derived. Recomputing from seed + `{completed_wave, retries}` alone cannot reproduce destroyed-camp sets, so the schedule would be wrong on load. The contract is internally inconsistent.

**C5. parallel_cap ambiguity (roads vs. camps).** `CAMP_AND_WAVE_DIRECTOR.md` §3 point 2 defines `slots(w)` = "number of camps launched" and point 3 picks the top `slots(w)` camps, while `parallel_cap` is `[[1,1],[3,2],[9,3]]` and SIMULATION_RESULTS counts "2 fronts"/"3 fronts" = distinct roads. If `slots(w)` is camps, a wave can launch 4 camps on 3 roads (still 3 fronts, within cap) — but the feasibility check in point 1 uses `A = Σ attacks` against `Σ_w cap(w)` treating cap as camps. If cap is roads, the check is wrong. The same word "parallel" means two different quantities in two paragraphs.

**C6. D14 champion retry + "at most one champion per wave."** `CAMP_AND_WAVE_DIRECTOR.md` §3 point 3 restricts "at most one champion attack per wave" to "waves < 6." But champion retry appends a final attack to "the next wave" (point 6) with no restriction. A wave ≥ 6 can therefore contain two champions from the retry alone, and a wave < 6 can gain a second champion via retry, contradicting the restriction in the same wave it is applied.

**C7. D2 "no countdown" vs. DECISIONS.md's saved countdown.** `DECISIONS.md` §"Implemented economy v2": "Preparation regen is limited to the existing countdown (initial 20s, then 15s), which auto-starts the next wave… Saving … the early-call countdown." D2 removes the countdown and D3 makes combat read-only. Old saves (v7) store `countdown`. The migration path for that field is not specified in `SYSTEM_DEPENDENCY_MAP.md` §"Save" (which only says "v1–v13 migrations").

**C8. D18 threat conversion unspecified.** D18 defines `T(w)` in threat units but never defines how threat becomes enemy count/composition. `CAMP_COMPOSITION_PROFILES.md` gives kind weights per profile but no conversion from threat to spawn counts. `SYSTEM_DEPENDENCY_MAP.md` says the old `camp_threat.gd` has `threat_per_wave[5]` and `caps`. The new model's mapping from `T(w)` to `mix_release_plan` inputs is undefined; two implementers will produce different enemy counts from the same `T(w)`.

## 2. Exploits and degenerate strategies

**E1. Free wave-clear rewards after all camps die.** `GAMEPLAY_V2_DESIGN.md` D19 fixes maps at 15/15/16 waves; D20 pays "one global reward per wave" regardless of camps. If all camps are destroyed by wave 10, waves 11–16 spawn nothing but still pay wave-clear rewards (D20) — free mana with zero risk. Step: (1) kill all camps early, (2) let empty waves auto-clear, (3) collect 6 × wave-clear rewards. Fix: end the map when all camps are destroyed, or pay wave-clear only if at least one enemy spawned.

**E2. Champion leak death spiral with no cap.** D14: a leaking champion's "attack is repeated later." `CAMP_AND_WAVE_DIRECTOR.md` §3 point 6 appends it to the next wave and re-plans. Nothing caps retries. Step: (1) a fortress champion leaks, (2) it re-attacks next wave alongside that wave's planned camps, (3) if it leaks again, it appends again — every wave now carries an extra champion on top of the scheduled load. With T(w) growing exponentially (D18), this is unwinnable and also grants the player repeated kill rewards if they keep damaging it. Fix: cap retries at 1, or replace (not append) the next wave's lowest-urgency attack.

**E3. Overinvestment on a quiet front is rewarded, not punished.** D16 hides later waves; D15 gives `idle_front_bonus = 0.4` to roads inactive 2 waves, and N01 (Quiet Watch) gives ×1.4 damage for 12 s to towers that dealt no damage last wave. A player who over-builds one front and ignores others gets a strong bonus on the neglected towers when that front finally activates, and the hidden schedule means they cannot plan — but the bonus softens the failure. Combined, the "overinvestment risk" (`SIMULATION_RESULTS.md` S1: "a road can stay quiet 5–7 waves") is a reward, not a risk. Step: build 8 towers on road A, 0 on road B; road B is quiet for 5 waves; when it activates, those 0 towers don't benefit, but road A's towers got 5 waves of free upgrades? No — but N01 applies to road B's (nonexistent) towers. The real exploit: the player builds on ALL roads lightly to farm N01 bonuses on whichever front is quiet, gaining ×1.4 on every front rotation. Fix: N01 should not stack with idle_front_bonus, or one of them should be removed.

**E4. Save-scumming champion retries.** D15 says the schedule is recomputed from seed + state; saves store completed_wave. If a champion leaks, the player can reload the last between-wave save and replay the wave with different RNG (if any) or different play. The retry is deterministic from state, but the player's decisions (which towers, targeting) are not. Step: (1) save before a wave with a champion, (2) if the champion leaks, reload, (3) replay with better focus fire. No anti-scum rule exists (saves are between waves only, D3/D15). Fix: this is inherent to between-wave saves; either accept it or store a "retries consumed" counter that increments on reload. Currently `retries` is stored but its semantics on reload are undefined.

**E5. Direct-grade shop advances the purchase counter by 2^(g-1).** D21: buying a G5 advances the counter by 16, making future G1s cost more. Step: (1) buy G1s early (cheap, counter low), (2) combine them into G5 by hand (counter unchanged by crafting), (3) or buy G5 directly (counter +16). The manual combine path avoids the counter penalty entirely, so direct-grade is strictly worse than crafting for the same mana — the "no exploit" claim holds, but the feature is dominated and will be ignored. Not an exploit, but a dead feature. Worse: a player who crafts can later sell the G5 for 50% refund of min(paid, rebuild) (`DECISIONS.md` §"Implemented economy v2"), where "rebuild" uses the current (inflated) prices — refund can exceed what they paid. Step: (1) craft G5 cheaply when counter is low, (2) inflate counter by buying G1s, (3) sell G5 for 50% of the now-higher rebuild cost. Exploit if "rebuild" is computed at current prices. Fix: refund uses min(paid, rebuild) where paid is stored (DECISIONS.md already stores "the paid price" per `AM8`), but V2's D22 only says "50% of min(paid, rebuild)" without specifying whether rebuild uses current or stored prices.

**E6. Mana conversion "strongest converter" + shared budget allows zero-sum arbitrage.** `DECISIONS.md` §"Mana conversion": "Each real HP removal chooses one strongest eligible converter… All equipped Mana nodes additionally share a hard budget strongest_cap × (sum_equipped_caps / strongest_cap)^0.7." N12 (Siphon Ledger) raises caps ×1.5 and converts 80 mana → 1 stone. Step: (1) equip 3 G5 Mana nodes, (2) their shared budget ceiling is 7 × 3^0.7 ≈ 7 × 2.03 = 14.2 mana/s, (3) N12 raises caps to 10.5 each but the shared budget still uses base caps? Undefined whether N12 scales the shared budget. If it does, ceiling becomes 10.5 × 3^0.7 ≈ 21.3; if not, the per-node cap (10.5) exceeds the shared ceiling (14.2) and one node can never reach its cap. The interaction is unspecified — a likely bug.

**E7. Quiet road observation + N06 Wayfinder's Lantern.** N06 discovers structures within 3 tiles of the scout wisp path. Combined with free prep time (D1, unlimited prep) and no passive income (D6, so no time pressure), a player can scout the entire map in prep before wave 1, discovering all camps and structures. "Undiscovered camps leak nothing" (D16) becomes moot — everything is discovered before any wave starts. Fix: limit scout wisp range per prep, or make exploration cost scale with distance beyond a small radius.

## 3. Missing cases / undefined behaviour

**M1. All camps destroyed before the map ends.** (See E1.) Also: does the map end, or do empty waves continue? If empty waves continue, do they count for "waves_per_map" in D19? Undefined.

**M2. One camp left.** D15 allows a camp to attack consecutive waves if it is "the only one left on its road." But if it is the only camp left on the entire map, it attacks every wave. With k=1 front, per-front threat = T(w) (full wave threat). A lone fortress (5 attacks, 1.7× threat, warlord champion) attacking 5 consecutive waves at full T(w) is a massive spike. No tuning or special handling is specified.

**M3. Champion retry state storage.** (See C4.) What exactly is stored? `destroyed_camps[]`, `attacks_left` per camp, `retries` counter per camp? Undefined.

**M4. Save/load mid-wave.** D3 says combat is read-only; saves are between waves only (`DECISIONS.md`). If the player quits mid-wave, the wave is replayed. But `serialize()` in `enemy_camps.gd` (per `DECISIONS.md` AM9) "preserves the interrupted wave's replay contract; does not save half-reserves." So mid-wave save exists at the engine level but V2's policy forbids it. Contradiction between engine capability and design policy. Undefined which wins.

**M5. Zero camps on a road (peaceful road + all hostile camps destroyed).** If a hostile road's camps are all destroyed, that road becomes quiet. Does it still count as a "hostile road" for the director's road-activity tracking? Does the idle_front_bonus apply? Undefined.

**M6. Empty road (no camps ever).** A peaceful road has structures but no camps. The director's feasibility check (§3 point 1) sums attacks over camps; a peaceful road contributes 0. But the "fronts not active recently" bonus applies to roads, including peaceful ones. A peaceful road is always inactive → always gets the bonus → if a camp is somehow added later (it can't be), it would attack at boosted threat. Dead code, but undefined.

**M7. Champion leaks and castle HP.** If a champion reaches the castle, does it deal castle damage? If yes, the player loses HP AND faces a retry. If no, leaking is free. Undefined.

**M8. Two champions in one wave (retry or late-game).** If two champions launch in one wave, the "at most one champion per wave" rule is violated (C6). Undefined whether the second champion's threat is added to the same front or a new front.

**M9. Camp on a branch whose trunk is also a front.** If camp A (on a branch) and camp B (on the trunk) launch in the same wave, they share trunk cells (D8). Do their enemies merge into one stream (D15 "same road")? A branch camp is on a different road (the branch) until the junction. "Same road" means same principal road. A branch is not a principal road. So they don't merge until the junction. At the junction, do they merge? Undefined — D15 says "Camps on the same road launching together merge into one stream (one front)." A branch camp and a trunk camp are on different roads (branch vs. principal) but share trunk cells. Undefined.

**M10. Structure on a cell that becomes a front.** Structures are interactable in prep (D3 gates `structure` in combat). If a structure is on a road that is a front this wave, the player can't interact during combat. But can they interact in prep before the wave starts? Yes. What if the structure's cell is on the path (enemies walk through)? D10 says structures block cells. So enemies can't walk through. But the structure is "roadside" (anchor: roadside), so it's adjacent, not on the path. Undefined for `dead_end` anchors where the structure might block the path end.

**M11. Merchant arrival during a wave.** Merchants walk in on roads. If a road is a front, do merchants get blocked by enemies? Undefined. Do merchants die? Undefined.

**M12. Discovery of a camp that is already destroyed.** If a camp is destroyed while undiscovered, it becomes ruins. When discovered later, "shows as ruins when found" (`GAMEPLAY_V2_DESIGN.md` D23 / `CAMP_AND_WAVE_DIRECTOR.md` §5). But does the player learn the camp's archetype, profile, or that it was destroyed? "An undiscovered camp destroyed earlier shows as ruins when found." No other info. OK, but undefined whether ruins block building (D10 says camp footprints stay blocked).

**M13. What if the player never explores?** With unlimited prep (D1) and no passive income (D6), the player can sit in prep forever. But they need to start waves to earn mana. If they never explore, all camps are undiscovered. The game is playable but the player misses structures and intel. No penalty. OK, but undefined whether the game forces exploration (it doesn't).

**M14. What counts as "discovered" for building?** D10: "Any discovered, physically valid, unoccupied cell is buildable." If a cell is discovered but its road is a front this wave, can the player build there in prep? Yes (prep allows build). In combat, D3 gates `build`. OK.

**M15. Save format and road graph regeneration.** D8: "Everything derives from the seed (saves regenerate it)." But if the generator is non-deterministic (uses system time, or floating point), saves won't reproduce the same map. Undefined whether the generator is strictly deterministic and whether the seed is stored. (It is, per C4, but the generator's determinism is assumed, not verified.)

**M16. What if a saved tower cell is on a road that no longer exists in the regenerated map?** `DECISIONS.md` §"Save / load": "if a saved tower cell is no longer buildable, the tower moves to the nearest buildable cell." But V2's road graph might place the castle differently. The "nearest buildable cell" might be on a different road. Undefined whether the tower's rune is preserved (it is, per DECISIONS.md, but the road context is lost).

**M17. What if the player builds on a cell that is later covered by a new road (branch)?** Roads are generated at map start. Building happens during the run. A cell buildable at wave 1 might be on a road generated at map start. No new roads are generated mid-run. OK.

**M18. What if two camps on the same road launch in the same wave but one is a champion and one isn't?** D15 merges them into one stream. Does the champion's threat get added to the stream's threat budget? Yes (D18). But the "at most one champion per wave" rule (waves < 6) might be violated if the merged stream contains a champion from a camp that was scheduled. Undefined.

**M19. What if a camp's final attack is scheduled for a wave but the camp is already destroyed?** A camp is destroyed only when its final attack's champion dies. So a destroyed camp has no pending attacks. OK.

**M20. What if a champion leaks but the camp has no remaining attacks_left?** Shouldn't happen (attacks_left stays 1 until champion dies). But if it does (bug), the camp is in an invalid state. Undefined.

**M21. What if the director's feasibility check fails?** D15 says "if not, take the most urgent camps instead." But "most urgent" is defined as `urgency = attacks_left / max(1, waves_left_where_c_can_go)`. If all camps are equally urgent, the tie-break is seeded. But what if even the most urgent camps can't fit? The feasibility check is a "simple flow check"; if it fails, the director takes the most urgent camps anyway, which might still not fit. Undefined whether the director adds waves ("never drop attacks" per §3 point 1) or overflows. The doc says "add waves (never drop attacks)" in point 1, but point 4 says "take the most urgent camps instead" — these could conflict.

**M22. What if parallel_cap is exceeded by retries?** (See C6.) Undefined.

**M23. What if a camp is on a road that has no other camps and it is the only camp left?** D15 allows consecutive attacks. But with k=1 front, T(w) is full. The camp attacks every wave. If it has 5 attacks, that's 5 consecutive waves of full-threat attacks on one front. The player must defend one front for 5 waves. Is that balanced? Undefined tuning.

**M24. What if the player has no towers on the front that is active this wave?** Enemies reach the castle. Castle HP drops. If multiple fronts are active and the player has towers on only some, the undefended fronts leak. The castle has 20 HP (`DECISIONS.md`). With 3 fronts leaking, that's 3 HP per wave. 7 waves to die. Is that enough time to build? The player can build in prep (unlimited time, D1). But they need mana. Early-game mana is limited (start 80). So the player might not be able to defend all fronts early. This is a potential difficulty spike. Undefined tuning.

**M25. What if the player builds a tower with a range that covers two roads (long-range body)?** D11 allows this "with investment." But the coverage tool (`tools/road_coverage.py`) only flags cells near the castle. A mid-map tower covering two roads is not flagged. Undefined whether the tool should also check mid-map, or whether the player is expected to discover this.

**M26. What if a road has a junction where two branches meet?** D7 says roads are trees. A junction connects a principal road and side roads. If two side roads meet at a junction, enemies from both can be on the same cell. Undefined whether they merge or stay separate.

**M27. What if a structure's placement rule (D12) produces no valid cell?** `per_map` count might exceed available anchors. Undefined whether the generator retries, reduces count, or fails.

**M28. What if the generator produces a map with fewer than 3 hostile roads?** D9 requires at least 3. If the generator fails to place camps on 3 roads, the map is invalid. Undefined whether the generator retries or the run fails.

**M29. What if a camp's route is blocked by a structure or water?** Routes are on roads. Structures are roadside. Water has bridges. So routes are never blocked. OK.

**M30. What if the player's scout wisp explores a cell that contains a camp?** The camp becomes discovered. Does the wisp reveal the camp's tall parts (D23) or the full camp? D23 says "geometry above the fog layer is visible." The wisp explores cells, so the camp's cell becomes discovered, revealing the full camp. OK.

**M31. What if the player explores a camp's cell but the camp is destroyed?** Ruins are visible. OK.

**M32. What if two camps have the same profile on the same road?** `CAMP_COMPOSITION_PROFILES.md` §"Profile Assignment Rules": "no two camps on the same road share a profile when avoidable." If unavoidable (same road has 3 camps and only 2 profiles available), they share. The director's "no two active camps share the same profile unless forced by camp count > 8" (anti-homogenization) applies across roads, not within. Undefined whether within-road sharing is allowed.

**M33. What if the director schedules a camp that has already been destroyed?** Shouldn't happen (destroyed camps have 0 attacks_left). But if a retry adds an attack to a destroyed camp (bug), undefined.

**M34. What if a wave has 0 scheduled camps (all destroyed)?** (See E1.) Undefined.

**M35. What if the player sells all towers mid-prep?** D3 allows sell in prep. The player can have 0 towers. Then the next wave leaks everything. Castle HP drops. If castle HP reaches 0, game over. OK.

**M36. What if the player has 0 mana and 0 stones at wave 1?** Start is 80 mana / 18 stones. The player can build 2 towers. If they spend all mana, they can't buy runes. But they can still fight with base towers. OK.

**M37. What if a tower has no rune?** Towers need runes to attack. If a tower has no rune, it doesn't attack. The player wasted a tower slot. OK.

**M38. What if the player combines runes in combat?** D3 gates `combine`. So no. OK.

**M39. What if the player uses a dev key to bypass can_act?** D3 says "Every command function checks it first (not just the UI)." So dev keys are also gated. OK.

**M40. What if pause is active during a speed change?** D4 says pause refuses all gated actions. Speed change is not gated (it's not in the list). So the player can change speed while paused. OK.

**M41. What if the player pauses during a structure interaction?** The structure interaction is a prep action. If paused in prep, the interaction is refused (D4: "while any pause is active every gated action is refused, in any state"). But structure interaction is gated (`structure`). So yes, refused. OK.

**M42. What if the player pauses during combat and then the wave ends?** The wave ends when all streams are empty and no enemy is alive. If paused, sim time stops, so enemies don't move. The wave can't end while paused. When unpaused, sim resumes. OK.

**M43. What if the player changes speed to 5× (unlocked) and the sim can't keep up?** D5 says "Simulation step is bounded by MAX_SIM_DT." So the sim steps in chunks. The equivalence test ensures same results. But if MAX_SIM_DT is too large, precision degrades. Undefined value.

**M44. What if a camp's profile is "healers" but the camp has no support enemies?** `CAMP_COMPOSITION_PROFILES.md` gives kind weights. Healers profile has 30% support. If the camp's threat budget is very small, it might spawn 0 support enemies (rounding). Undefined whether the profile is enforced (at least 1 support) or probabilistic.

**M45. What if a camp's threat share is less than one enemy?** D18 splits T(w) among camps. If a camp's share is 0.5 enemy-equivalents, it might spawn 0 enemies. Undefined whether camps can spawn 0 enemies (effectively skipping an attack).

**M46. What if the director schedules a camp to attack but the camp has 0 attacks_left?** Shouldn't happen. Undefined.

**M47. What if the player discovers a camp during combat?** D3 gates `scout` in combat. But discovery can also happen by the wisp exploring cells. The wisp is a prep action (scout). So no discovery during combat. But what if an enemy's death reveals a cell? No — only the wisp explores. OK.

**M48. What if the player's tower is on a cell that becomes a front?** The tower is already built. It can attack enemies on that front. OK.

**M49. What if the player builds a tower on a cell that is on a road that is currently a front?** D3 gates `build` in combat. In prep, the player can build anywhere discovered. If the road is a front next wave, the player can still build there in prep. OK.

**M50. What if the camp's route passes through a cell with a tower?** Towers are on cells adjacent to roads (roadside). Roads are path cells. Towers don't block paths. OK.

## 4. Decisions that will feel bad to a player

**B1. Read-only combat removes all agency.** `GAMEPLAY_V2_DESIGN.md` D3 locks build/sell/craft/socket/policy/merchant/structure/scout in combat; D4 makes pause genuine (look only). The player watches fights with zero input. For a tower defense, the "set and forget" feel can be satisfying, but removing even targeting policy (OPEN_DECISIONS 2 admits this is debated) means a player who mis-placed a tower cannot fix it during the wave. A player who realizes mid-wave that a tower is targeting the wrong enemy has no recourse. Feels bad: "I saw it going wrong and couldn't do anything."

**B2. Hidden schedule + no info = helpless early game.** D16 reveals only next wave's fronts. The player cannot know which fronts will be active in 3 waves. With 15-wave maps (D19) and 7–8 camps, the player must build defenses on all fronts blindly. A player who guesses wrong (builds on road A, which is quiet for 5 waves per SIMULATION_RESULTS S1) wastes mana. Feels bad: "I didn't know, and I was punished for not knowing."

**B3. Champion leak retry is opaque.** D14: if the champion leaks, the attack repeats "later." The player doesn't know when. The schedule is hidden (D16). So a player who leaks a champion has no idea when the retry hits. Feels bad: "I leaked it, and now I'm waiting for a surprise attack I can't predict."

**B4. No relocation without loss.** D22: "Relocation without loss is not added: committing towers to a front that then goes quiet is a legitimate risk." But with a hidden schedule, the player cannot make an informed commitment. The risk is uninformed, not strategic. Feels bad: "I committed to a front, it went quiet, and I lost 50% selling the tower."

**B5. 15-wave maps with exponential threat.** D18: T(w) grows so wave 16 ≈ today's wave 25. Today's game has 30 waves. V2 compresses 25 waves of difficulty into 16. The late game will be extremely hard. A player who barely survived wave 10 faces wave 16 at wave-25 difficulty with no time to adjust (read-only combat). Feels bad: "It was fine and then it was impossible."

**B6. Mana from combat only, no passive regen.** D6 removes passive regen. A player who is struggling (few kills) earns almost no mana. The rich get richer (more kills → more mana → stronger towers → more kills). A player who falls behind has no catch-up mechanic. Feels bad: "I'm losing, so I earn less, so I lose more."

**B7. Discovery costs mana with no time pressure.** D1: prep is unlimited. D6: no passive income. But exploration (scout wisp) costs mana. A player who explores extensively has less mana for towers. With unlimited prep, the player can explore, but the mana cost is the only limit. Early-game, 80 mana is barely enough for 2 towers. Exploration is a luxury. Feels bad: "I can't afford to explore because I need every mana for defense."

**B8. "Quiet Watch" (N01) rewards failure.** A tower that dealt no damage last wave (because its front was quiet) gets ×1.4 damage. This rewards the player for having towers on quiet fronts. But the player didn't choose to have a quiet front — the schedule did. So the bonus is random, not strategic. Feels bad: "I got lucky with a quiet front and my towers are now stronger for no reason."

**B9. Castle shop direct-grade price is a trap.** D21: direct-grade costs the same as manual assembly. But it advances the purchase counter by 2^(g-1), making future G1s more expensive. A player who doesn't understand the counter will buy G5 directly and accidentally inflate prices. Feels bad: "I bought a G5 and now everything is more expensive."

**B10. Save between waves only + read-only combat = no recovery from mistakes.** If the player makes a mistake mid-wave (misplaced tower, wrong targeting), they can't fix it. And they can't save mid-wave. So they must either finish the wave (possibly losing) or quit and replay the entire wave. Feels bad: "I made one mistake and lost 10 minutes of progress."

## 5. The 5 most important changes (ranked)

**1. Fix the save contract (C4).** The claim "store nothing but {seed, completed_wave, retries}" is false. The schedule cannot be recomputed without destroyed-camp state and per-camp attacks_left. Either store the full camp state (destroyed IDs, attacks_left, discovered flags) or change the recompute to be stateless (which requires deterministic destruction order, which doesn't exist because champion deaths depend on player actions). This is a blocking implementation issue: without it, save/load is broken. Highest priority.

**2. Resolve the "authoritative" document conflict (C1).** `AGENTS.md` says `DECISIONS.md` overrides everything, but V2 is newer and contradicts it on passive income, countdown, wave count, and camp structure. Either update `DECISIONS.md` to reflect V2 decisions, or add an explicit precedence rule ("V2 docs override DECISIONS.md for V2 runs"). Without this, implementers will build the wrong game. Second priority.

**3. Cap champion retries (E2).** Uncapped retries create death spirals and undefined threat spikes. Cap at 1 retry per camp, or replace (not append) the next wave's lowest-urgency attack. This is a gameplay-breaking exploit if left uncapped. Third priority.

**4. Fix the empty-wave exploit (E1).** If all camps die early, remaining waves pay free rewards. Either end the map when all camps are destroyed, or pay wave-clear only if enemies spawned. This is a degenerate strategy that trivializes the economy. Fourth priority.

**5. Reconcile the Overhaul v2 doc (C2).** Decide which features from `RuneCraft_Gameplay_Overhaul_v2.md` (God Blessings, Seraph, Son Hücum, Kadim Rün, status decay, etc.) are in V2 scope. Either incorporate them into the V2 docs with D-numbers, or mark the Overhaul doc as superseded. Leaving two unreconciled designs guarantees implementation confusion. Fifth priority.
