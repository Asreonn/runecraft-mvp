# Run v3 artifacts audit — chunk 03

| id | verdict | one-line reason |
|---|---|---|
| V3_HOT_GROUND | WEAK | Direct Damage ops in non-route fields get ×1.2, but route-flow fields are excluded and DoT ticks bypass hit_mult. |
| V3_BRITTLE_ICE | OK | Direct hits on frozen_until enemies get ×2 and thaw in the same hit_mult call; visual shell follows frozen_until. |
| V3_BLIND_AIM | OK | Blinded targets get ×1.25 on direct Damage ops via the shared hit_mult caller. |
| V3_GROUNDING | OK | Electric Damage ops on wet targets get the artifact ×1.5 (stacking on the built-in wet-electric ×1.5 in deal()). |
| V3_FLOOD_BED | OK | status_duration more=1.0 with status=wet filter is read in mods_status_params and doubles wet dur. |
| V3_STEAM | OK | Fire Damage on wet captures was_wet before deal, then consumes wet, bursts at the same radius used for VFX, and burns. |
| V3_STORM_CLOUD | OK | PathGather moved enemies receive conductive (and wet) for params.s=2.0 s. |
| V3_BOUNCE_MASTER | WEAK | Rune ChainTransfer hops +2 via chain_bounces, but the ricochet body bounce mechanic never reads chain_bounces. |
| V3_PIERCING_LIGHT | WEAK | Body pierce mechanic gets +1 via body_targets, but rune Pierce/beam propagator reads v3_rune_pierce_targets instead. |
| V3_ECHO_ARC | OK | ChainTransfer adds one transfer from the last hop back to a living first target, with a matching link VFX. |
| V3_STAR_RAIN | OK | Meteor towers get attack_speed ×1.33 through _mod(rune=meteor), dividing the meteor period by 1.33 ≈ ×0.75. |
| V3_BOILING_LAVA | OK | field_duration more=0.5 with rune=volcano matches lava_pool creation and multiplies fdur by 1.5. |
| V3_STONE_GIANT | OK | HP ×1.5 in golem_defense.start and punch ×1.25 via damage mod filter rune=golem on golem ops. |
| V3_QUEEN_BEE | OK | hive_beetle_bonus +2 feeds both the tower hive cap/respawn and the minis grafted-hive starting count. |
| V3_ROCK_BREAKER | OK | status_power more=0.5 with status=shred multiplies stored shred pct by 1.5 in mods_status_params. |
| V3_BARE_TARGET | WEAK | Direct hits at effective_armor ≤0.001 get ×1.25, but DoT ticks bypass hit_mult; naturally armourless enemies also qualify. |
| V3_HEAVY_HAMMER | WEAK | Radius/stun numbers match, but body_attacks is read at projectile landing time, not captured at launch, so cadence can drift. |
| V3_HIGH_TOWER | WEAK | Direct Damage from high-ground towers gets ×1.2, but that tower's DoT ticks/threshold bursts bypass hit_mult. |
| V3_DOCK_MASTER | WEAK | Wet duration doubles correctly for water towers, but the +10% damage half is direct-Damage only (DoT ticks bypass). |
| V3_MASTER_GRAFTER | OK | ×0.7 feeds graft price, rune combine fee, and body combine fee at their actual charge sites. |

Common wiring for all `mods` entries below: data rows are in `game/data/artifacts_v3.json`; owned v3 artifact mods are collected by `game/scripts/v3_artifacts.gd:58` and merged only in run v3 by `game/scripts/game.gd:2148`; `game/scripts/meta/build_mods.gd:40` stores them and `game/scripts/meta/build_mods.gd:84`/`game/scripts/meta/build_mods.gd:111` compute value/flat with filter matching at `game/scripts/meta/build_mods.gd:59`. Common wiring for all `hit_mult` hooks below: the only live caller is the Damage branch at `game/scripts/combat.gd:636`, gated by `RunV3.active(game)`; status DoT ticks at `game/scripts/combat_statuses.gd:723` use only mods_damage and direct deal at `game/scripts/combat_statuses.gd:735`, and threshold bursts deal directly at `game/scripts/combat_statuses.gd:152` and `game/scripts/combat_statuses.gd:238`, so none of them pass through hit_mult.

### V3_HOT_GROUND
1. Claim: Enemies standing in a ground field take ×1.2 damage (`game/data/artifacts_v3.json:212`).
2. Wiring: Hook `hot_ground`, mult=1.2 (`game/data/artifacts_v3.json:215`). Read in shared hit_mult at `game/scripts/v3_artifacts.gd:92` when `_in_field(cb,e)`; `_in_field` at `game/scripts/v3_artifacts.gd:112` skips any field with `route_flow` and otherwise uses `inside_field` at `game/scripts/combat_fields.gd:67` (strip distance, cell equality, or expand>0 radius). Caller is Damage-only at `game/scripts/combat.gd:636`.
3. Gameplay: A direct Damage op (including a field's own native Damage tick, which re-enters the Damage branch) against an enemy in a non-route field cell/strip is multiplied by exactly 1.2 — this is the same membership notion fields tick with. Two exclusions fall short of the unqualified claim: route-flow fields never count, and status DoT ticks on an enemy standing in a field bypass hit_mult completely.
4. Visual: No size/count change is claimed; the field VFX is unchanged, correctly, since only damage scales. No VFX-MISMATCH.
5. Verdict: WEAK — apply hit_mult (or at least this check) in dot_tick/deal and include route-flow fields, or reword to “direct hits in a ground field”.

### V3_BRITTLE_ICE
1. Claim: A frozen enemy takes ×2 from the first hit and thaws (`game/data/artifacts_v3.json:229`).
2. Wiring: Hook `brittle_ice`, mult=2.0 (`game/data/artifacts_v3.json:232`). Read at `game/scripts/v3_artifacts.gd:93` when `game.now < e.frozen_until or e.has("frozen")`; the same block sets `frozen_until=-1` and erases one `frozen|…` key via `game/scripts/v3_artifacts.gd:95`/`game/scripts/v3_artifacts.gd:106`. Freeze is stored as `frozen_until` by `game/scripts/combat_statuses.gd:522`, so the first clause is the live one.
3. Gameplay: The first direct Damage op delivered to a frozen enemy is multiplied by 2.0 and the freeze is cleared in the same call, before deal at `game/scripts/combat.gd:643`, so later ops in the same delivery do not re-trigger it. DoT ticks while frozen do not shatter it (they bypass hit_mult), which matches the “first hit” (direct hit) phrasing.
4. Visual: Thaw is visible: the ice shell lives exactly while `frozen_until` is in the future (`game/scripts/vfx.gd:957`) and is removed with thaw shards when it ends (`game/scripts/vfx.gd:2160`). Matches gameplay.
5. Verdict: OK

### V3_BLIND_AIM
1. Claim: Blinded enemies take ×1.25 damage (`game/data/artifacts_v3.json:246`).
2. Wiring: Hook `blind_aim`, mult=1.25 (`game/data/artifacts_v3.json:249`). Read at `game/scripts/v3_artifacts.gd:89` when `e.has("blind")`; blind is stored as a utility status record at `game/scripts/combat_statuses.gd:64` and erased on expiry at `game/scripts/combat_statuses.gd:659`, so `has()` is a sound liveness test within a frame. Caller: Damage branch `game/scripts/combat.gd:636`.
3. Gameplay: Every direct Damage op landing while the blind record exists is multiplied by exactly 1.25. The blind-applying hit itself normally precedes the status op in the same delivery, so the bonus starts on the next hit; DoT ticks while blinded are not multiplied (direct-hit scope, code comment `game/scripts/v3_artifacts.gd:82`).
4. Visual: Damage-only change; blind itself has the generic status skin/badge (`game/scripts/vfx/status_skin.gd:16`), duration unchanged. No size mismatch.
5. Verdict: OK

### V3_GROUNDING
1. Claim: Electric hits on wet enemies ×1.5 (`game/data/artifacts_v3.json:263`).
2. Wiring: Hook `grounding`, mult=1.5 (`game/data/artifacts_v3.json:266`). Read at `game/scripts/v3_artifacts.gd:90` when `element=="electric" and e.has("wet")`; element is the Damage op's params element passed at `game/scripts/combat.gd:637`. Wet records are stored at `game/scripts/combat_statuses.gd:80`.
3. Gameplay: Direct electric Damage ops (native hits, chain-hop natives, grafted electric ops — element comes from the op, not the host tower) get the artifact's ×1.5. Note stacking: deal() independently applies the built-in wet-conducts interaction at `game/scripts/combat.gd:978`, so total wet-electric damage with the artifact is ×2.25 versus a dry target; the artifact's own factor is the claimed 1.5.
4. Visual: Damage-only; chain link VFX per hop at `game/scripts/combat_propagators.gd:191` is unchanged in size/count, correctly since no reach change is claimed.
5. Verdict: OK

### V3_FLOOD_BED
1. Claim: Wet lasts twice as long (`game/data/artifacts_v3.json:280`).
2. Wiring: Mod `status_duration`, more=1.0, filter `{status: wet}` (`game/data/artifacts_v3.json:285`). Wet is a non-DoT utility status, so mods_status_params takes the else branch at `game/scripts/combat.gd:285` with context `c={status:"wet",…}` built at `game/scripts/combat.gd:278`; BuildMods computes (1+0)·(1+0)·(1+1.0)=2.0 at `game/scripts/meta/build_mods.gd:102`, under the status_duration cap 2.5 (`game/data/meta/progression_v1.json:141`). All wet applications funnel through apply_status → mods_status_params at `game/scripts/combat_statuses.gd:23`.
3. Gameplay: `q.dur` is multiplied by that 2.0 at `game/scripts/combat.gd:291` and stored as the wet record's `left` at `game/scripts/combat_statuses.gd:74` — exactly ×2 duration on every wet application (native, field, grafted), before any other wet multipliers (e.g. Dock Master) stack on top.
4. Visual: The wet badge ring drains with remaining duration (`game/scripts/vfx/status_skin.gd:7`), and the record life is the doubled value, so the visible duration follows. No mismatch.
5. Verdict: OK

### V3_STEAM
1. Claim: A fire hit on a wet enemy consumes wet: a 1-tile steam burst + 1 burn (`game/data/artifacts_v3.json:303`).
2. Wiring: Hook `steam`, radius=1.0 (`game/data/artifacts_v3.json:306`). Caller captures `was_wet_for_steam` (fire element, wet, owned, not already a steam burst) before deal at `game/scripts/combat.gd:642` and calls the hook after deal at `game/scripts/combat.gd:645`. Hook at `game/scripts/v3_artifacts.gd:449` re-checks wet, erases all `wet|` keys and wet_head at `game/scripts/v3_artifacts.gd:452`, optionally scales r by area_radius mods at `game/scripts/v3_artifacts.gd:459`, deals the full final hit amount to every enemy within r at `game/scripts/v3_artifacts.gd:473`, and applies one burn stack op at `game/scripts/v3_artifacts.gd:464`.
3. Gameplay: The pre-deal capture is the key correctness point: a following burn op would otherwise be doused by wet (interaction at `game/scripts/combat_statuses.gd:268`), but steam runs first, erases wet, then burns — so the original target gets a full-duration burn. Neighbours in the burst that are themselves wet get burn applied but immediately doused to half duration by that same interaction (still 1 stack). Burst damage equals the triggering fire hit's final amount, matching the “×1 hit” design comment at `game/scripts/v3_artifacts.gd:448`.
4. Visual: `vfx.area(pos, r, "fire", grade)` at `game/scripts/v3_artifacts.gd:468` uses the identical r as the damage loop at `game/scripts/v3_artifacts.gd:474`; vfx.area treats r as tiles (R=r·2 world units, `game/scripts/vfx.gd:792`), plus a white puff at `game/scripts/v3_artifacts.gd:469`. Size matches hitbox.
5. Verdict: OK

### V3_STORM_CLOUD
1. Claim: Enemies gathered by wind count as conductive for 2 s (`game/data/artifacts_v3.json:320`).
2. Wiring: Hook `storm_cloud`, params s=2.0 (`game/data/artifacts_v3.json:323`). Read only in PathGather at `game/scripts/combat_routes.gd:249`, after `move_route` actually moved the enemy (`game/scripts/combat_routes.gd:237`); it applies a conductive status (dur=sc_s) at `game/scripts/combat_routes.gd:251` and also a wet status of the same duration at `game/scripts/combat_routes.gd:253`.
3. Gameplay: Exactly the enemies wind actually gathered (requested>0 and actual move>EPS; rejected/stationary rows `continue` at `game/scripts/combat_routes.gd:238`) become conductive for 2.0 s, which is what chain targeting prefers (`game/scripts/combat_propagators.gd:249`). The extra wet is beyond the claim (the gd test expects both), and makes them also count for wet interactions — stronger, not weaker.
4. Visual: No storm-specific size call; the gather event fires at `game/scripts/combat_routes.gd:243` and the new statuses are picked up by the generic status monitor (`game/scripts/vfx/vfx_monitor.gd:78` kinds, onset at `game/scripts/vfx/vfx_monitor.gd:282`), with a conductive style row at `game/data/vfx_styles_v1.json:19922`. Conductive 2 s is visible via wet status visuals at minimum; no size mismatch.
5. Verdict: OK

### V3_BOUNCE_MASTER
1. Claim: Every chain bounces 2 more times (`game/data/artifacts_v3.json:337`).
2. Wiring: Mod `chain_bounces`, flat=2, no filter (`game/data/artifacts_v3.json:342`). Rune-chain reader: `chain_mods` adds `bm.flat("chain_bounces")` at `game/scripts/meta/spec_combat.gd:243`, and `_chain_transfer` applies it to hops when hops>0 at `game/scripts/combat_propagators.gd:137`. Body-bounce reader instead uses `_extra_targets` → `bm.flat("body_targets",{mechanic})` at `game/scripts/bodies.gd:329`, applied to ricochet bounces at `game/scripts/bodies.gd:282` — it never asks for `chain_bounces`.
3. Gameplay: Rune ChainTransfer (electric/light chains, including grafted chains on a tower) gets hops+2 exactly, before any v3_chain_bounces_mult faith multiplier at `game/scripts/combat_propagators.gd:139`. The ricochet body (`game/data/tower_bodies_v2.json:69`, mechanic bounce at `game/data/tower_bodies_v2.json:91`) gets +0 from this artifact despite its attacks being a bounce sequence.
4. Visual: Extra rune hops each draw a link at `game/scripts/combat_propagators.gd:191` — count follows. Ricochet body bounces draw beam VFX at `game/scripts/bodies.gd:290` per bounce, but that count does not grow here: visible shortfall matches the gameplay shortfall.
5. Verdict: WEAK — add `chain_bounces` (or a body_targets entry) in the Bodies bounce branch at `game/scripts/bodies.gd:282`.

### V3_PIERCING_LIGHT
1. Claim: Beams and pierces reach 1 more target (`game/data/artifacts_v3.json:357`).
2. Wiring: Mod `body_targets`, flat=1, filter `{mechanic:["pierce"]}` (`game/data/artifacts_v3.json:360`). Body reader passes `{mechanic: mech}` at `game/scripts/bodies.gd:329` and the pierce branch adds it to max_hits at `game/scripts/bodies.gd:301` — filter matches. Rune reader `pierce_v4` instead increments max_n only from `v3_rune_pierce_targets` at `game/scripts/combat_geometry.gd:218` (or infinite pierce at `:220`); it never reads `body_targets`. Supporter pierce extension is separate via patch_params at `game/scripts/combat_propagators.gd:31`.
3. Gameplay: Piercer-body towers (instant line at `game/scripts/bodies.gd:307` and bolt at `game/scripts/bodies.gd:311`) hit exactly 1 more target. Light/beam runes using the Pierce propagator (`game/scripts/combat_propagators.gd:73` dispatch) gain nothing — that is the “beams” half of the claim, and it is also the natural home of a piercing-light effect.
4. Visual: Body pierce bolt length is reach-based (`game/scripts/bodies.gd:543`), not hit-count, so the extra body hit shows only through its own landing VFX; rune pierce would draw one more link per hit at `game/scripts/combat_geometry.gd:243` but never gets the extra hit. Partial VFX-MISMATCH for the rune path (no extra link because no extra hit).
5. Verdict: WEAK — read `body_targets` with mechanic/rune context in pierce_v4 or add a `v3_rune_pierce_targets` entry to this artifact.

### V3_ECHO_ARC
1. Claim: The last bounce returns to the first target (`game/data/artifacts_v3.json:382`).
2. Wiring: Hook `echo_arc`, no params (`game/data/artifacts_v3.json:385`). Read at the end of `_chain_transfer` at `game/scripts/combat_propagators.gd:225` when not a reaction, artifact owned, a last hop and a living/non-leaked first target exist, and last≠first.
3. Gameplay: One extra ChainTransfer delivery is made from the last hop target back to the first target at the next hop's power (`game/scripts/combat_propagators.gd:228`), delivering the jump slots at `game/scripts/combat_propagators.gd:238` — bypassing the visited set by direct transfer, which is the point. Scope is rune chains only (ChainTransfer); ricochet body bounces do not echo.
4. Visual: The echo draws its own link from last hop to first target at `game/scripts/combat_propagators.gd:234`, matching the extra delivery exactly.
5. Verdict: OK

### V3_STAR_RAIN
1. Claim: Meteors fall every ×0.75 of the time (`game/data/artifacts_v3.json:397`).
2. Wiring: Mod `attack_speed`, more=0.33, filter `{rune:meteor}` (`game/data/artifacts_v3.json:402`). Tower `_mod` builds ctx `{body, mechanic, rune:host rune}` at `game/scripts/tower.gd:488`; `attack_speed()` folds it in at `game/scripts/tower.gd:459` for both body and non-body towers. The meteor timer divides by attack_speed at `game/scripts/tower.gd:674` (and the L03 legion path at `game/scripts/tower.gd:1133`). BuildMods value = 1.33, under the attack_speed cap 3.0 (`game/data/meta/progression_v1.json:145`).
3. Gameplay: interval = period/(pace·attack_speed) → ×1/1.33 ≈ ×0.752 of the base period — the claimed ×0.75. This is the native meteor-tower path (the meteor kind never uses Bodies.period, so the pending Bodies.period fix is irrelevant here). A meteor graft on a non-meteor host does not get it, because _mod's rune is the host rune; grafted MeteorCall frequency is the host's hit rate anyway.
4. Visual: Each fall spawns its meteor VFX at `game/scripts/tower.gd:832` on that shortened timer; frequency follows gameplay, size unchanged (none claimed).
5. Verdict: OK

### V3_BOILING_LAVA
1. Claim: Lava pools last ×1.5 (`game/data/artifacts_v3.json:420`).
2. Wiring: Mod `field_duration`, more=0.5, filter `{rune:volcano}` (`game/data/artifacts_v3.json:425`). Field creation builds fc=`{rune:o.rune, kind:p.kind}` at `game/scripts/combat_fields.gd:151` and multiplies fdur at `game/scripts/combat_fields.gd:153`. The lava pool op is CreateGroundField kind=lava_pool under the volcano rune (`game/data/rune_mechanics_v1.json:3578`), and op.rune is the ability node's rune (`game/scripts/rune_lib.gd:683`), so native and grafted volcano pools both match. The trailing-strip duplicate at `game/scripts/combat.gd:1359` uses the same context.
3. Gameplay: fdur×1.5 becomes the field's left/dur at `game/scripts/combat_fields.gd:158`; merging into an existing same-cell pool refreshes left/dur to the max (`game/scripts/combat_fields.gd:196`), so pools genuinely last 1.5×. Cap is field_duration ≤3.0 (`game/data/meta/progression_v1.json:133`); 1.5 alone is inside it. R04 (if also owned) stacks separately via prepare_field at `game/scripts/artifact_effects.gd:182`.
4. Visual: Lava-pool field nodes persist for the field's life; the monitor fades by left/dur at `game/scripts/vfx/vfx_monitor.gd:696` and lava mode is selected at `game/scripts/vfx.gd:1401`. Duration on screen follows the multiplied left.
5. Verdict: OK

### V3_STONE_GIANT
1. Claim: Golem HP ×1.5, punch ×1.25 (`game/data/artifacts_v3.json:443`).
2. Wiring: HP hook `golem_hp` hp_mult=1.5 (`game/data/artifacts_v3.json:456`) read in `golem_hp_mult` at `game/scripts/v3_artifacts.gd:220`. Punch mod `damage` more=0.25 filter `{rune:golem}` (`game/data/artifacts_v3.json:446`) read by mods_damage with op_ctx rune=op.rune at `game/scripts/meta/build_mods.gd:171` via `game/scripts/combat.gd:262`. Punch op is the golem rune's Damage op (`game/data/rune_mechanics_v1.json:3922`) with rune=golem.
3. Gameplay: HP: `max_hp = hp·hp_scale·hp_mult` at `game/scripts/golem_defense.gd:27` on both golem paths — native tower golem (`game/scripts/tower.gd:938`) and minis grafted golem (`game/scripts/minis.gd:139`). Punch: every golem-rune Damage op (punch and ground-slam natives, which filter depth==summon depth at `game/scripts/summon_runtime.gd:118`) is ×1.25; grafted non-golem damage in the golem's attack slots is correctly excluded by the rune filter.
4. Visual: HP is shown as the hp/max_hp fraction (`game/scripts/golem_defense.gd:35`), so the longer bar is visible in time-to-empty, not size — no size claim. Punch VFX (`game/scripts/tower.gd:981`) unchanged, correctly.
5. Verdict: OK

### V3_QUEEN_BEE
1. Claim: Hives hold 2 more beetles (`game/data/artifacts_v3.json:470`).
2. Wiring: Hook `hive_beetles`, add=2 (`game/data/artifacts_v3.json:473`). `hive_beetle_bonus` at `game/scripts/v3_artifacts.gd:204` sums faith flat (ctx rune=hive, `:208`) plus artifact +2 (`:210`). Readers: tower hive bonus_b at `game/scripts/tower.gd:999`, initial count at `game/scripts/tower.gd:1013`, respawn cap at `game/scripts/tower.gd:1022`; minis grafted hive starting count at `game/scripts/minis.gd:155`.
3. Gameplay: Tower hive: cap = beetles+extra+bonus_b and respawn at (`game/scripts/tower.gd:1023`) refills to that cap — holds 2 more continuously. Minis hive: total_b includes +2 at spawn and that many beetle nodes are created (`game/scripts/minis.gd:156`); it holds 2 more from spawn (no respawn-to-cap logic exists in the minis path, offspring on kill are extra).
4. Visual: Beetles are real nodes — one bug node per beetle (`game/scripts/minis.gd:153` main plus `_add_beetle` at `game/scripts/minis.gd:186`; tower `_spawn_beetle` loop at `game/scripts/tower.gd:1016`). Visible count matches the gameplay cap.
5. Verdict: OK

### V3_ROCK_BREAKER
1. Claim: Armour shred ×1.5 (`game/data/artifacts_v3.json:487`).
2. Wiring: Mod `status_power`, more=0.5, filter `{status:shred}` (`game/data/artifacts_v3.json:492`). Shred is non-DoT; mods_status_params' shred branch at `game/scripts/combat.gd:297` reads `m.value("status_power", pct, c)` with c.status="shred" (`game/scripts/combat.gd:278`) and stores the result as pct at `game/scripts/combat.gd:301`.
3. Gameplay: Stored shred pct = base·1.5 exactly (no status_power cap in progression caps). Effective armour subtracts the strongest live shred pct at `game/scripts/enemy.gd:712`, so armour reduction scales 1.5× until the armour floor at `game/scripts/enemy.gd:724`. Scope note: poison-corrosion acid shred (a separate per-stack value, `game/scripts/combat_statuses.gd:250`) is not a shred status and is not boosted.
4. Visual: Shred has the generic status badge (`game/scripts/vfx/status_skin.gd:22` order, `:28` icons); pct is numeric with no size/duration claim. No mismatch.
5. Verdict: OK

### V3_BARE_TARGET
1. Claim: Enemies with no armour left take ×1.25 (`game/data/artifacts_v3.json:510`).
2. Wiring: Hook `bare_target`, mult=1.25 (`game/data/artifacts_v3.json:513`). Read at `game/scripts/v3_artifacts.gd:91` when `effective_armor() ≤ 0.001`; effective armour clamps armour minus strongest shred/acid to [0,cap] at `game/scripts/enemy.gd:709`. Caller: Damage branch `game/scripts/combat.gd:636`, before deal's own armour reduction at `game/scripts/combat.gd:965`.
3. Gameplay: Direct hits on armourless targets get ×1.25 exactly, including targets shredded to zero and (broader than “left”) targets that spawned with zero armour. The shred-applying hit itself does not benefit (shred is applied after Damage in the same delivery) — correct for “no armour left”. Status DoT ticks on an armourless target bypass hit_mult and get no ×1.25, which is a real slice of damage taken.
4. Visual: Damage-only; no size/count VFX claim. No mismatch.
5. Verdict: WEAK — apply the multiplier in dot_tick/deal as well, or reword to direct hits.

### V3_HEAVY_HAMMER
1. Claim: Every 3rd siege-body attack stuns 1 tile for 0.5 s (`game/data/artifacts_v3.json:527`).
2. Wiring: Hook `heavy_hammer`, every=3, stun_s=0.5, radius=1.0 (`game/data/artifacts_v3.json:530-535`). Called from Bodies landing at `game/scripts/bodies.gd:392`; hook at `game/scripts/v3_artifacts.gd:679` requires body in SIEGE_BODIES (`:678` sentinel/bell/trapper/resonance), suppresses echo/secondary ctx (`:682`), then checks `t.body_attacks % every` at `game/scripts/v3_artifacts.gd:685` and stuns within r at `:693` with control_dur(`stun_s·control_factor`) at `:695`.
3. Gameplay: Numbers and radius are exact, and echo/secondary suppression prevents double-counting within one attack. Defect: `body_attacks` is incremented at launch (`game/scripts/bodies.gd:244`) but the land closure captures only ctx/power/rides (`game/scripts/bodies.gd:358`) and the counter is read live at landing (`game/scripts/bodies.gd:392` → `:685`). For beam/instant attacks landing is immediate and cadence is correct; for projectile attacks whose flight (distance/15 at `game/scripts/bodies.gd:370`) exceeds the body period, the check runs against a later attack's count, so the stun can fire on the wrong (even consecutive) attacks.
4. Visual: When it fires, `vfx.area(pos, r, "physical")` at `game/scripts/v3_artifacts.gd:691` uses the same r as the stun loop at `:694`, plus per-enemy stun VFX at `:698` (`game/scripts/vfx.gd:992`). Size matches whenever it triggers.
5. Verdict: WEAK — snapshot body_attacks into ctx at launch in Bodies.step/_hit and check the snapshot.

### V3_HIGH_TOWER
1. Claim: Towers on high ground deal +20% damage (`game/data/artifacts_v3.json:546`).
2. Wiring: Hook `high_tower`, mult=1.2 (`game/data/artifacts_v3.json:549`). Read at `game/scripts/v3_artifacts.gd:99` when the ctx tower owner (`:97`) is on a plateau (`game.cell_level>0`, `game/scripts/game.gd:792`) or on v3 high terrain/rock ridge (`game/scripts/v3_terrain.gd:57`). Caller: Damage branch only, `game/scripts/combat.gd:636`.
3. Gameplay: All direct Damage ops delivered for that tower (including its summons'/field natives, whose ctx tower is the owner) are ×1.2. But the tower's status DoT ticks — the main damage of poison/burn/bleed towers — bypass hit_mult (`game/scripts/combat_statuses.gd:723`), as do threshold bursts (`game/scripts/combat_statuses.gd:152`), so total tower damage rises by less than the claimed flat +20% for DoT towers.
4. Visual: Damage-only change; no size VFX claimed. No mismatch.
5. Verdict: WEAK — fold this factor into mods_damage/dot_tick for the tower's ops, or reword to direct hits.

### V3_DOCK_MASTER
1. Claim: Towers on water deal +10% and wet for twice as long (`game/data/artifacts_v3.json:563`).
2. Wiring: Hook `dock_master`, mult=1.1, wet_mult=2.0 (`game/data/artifacts_v3.json:566`). Damage half: `game/scripts/v3_artifacts.gd:101` when `on_water(tower.cell)` (`game/scripts/v3_terrain.gd:114`), via Damage-only caller `game/scripts/combat.gd:636`. Wet half: mods_status_params multiplies wet duration by wet_mult when the ctx tower is on water at `game/scripts/combat.gd:287`, with a dedicated early-return guard at `game/scripts/combat.gd:274` so it applies even with no other mods; the terrain auto-wet from `game/scripts/v3_terrain.gd:126` also flows through apply_status and gets doubled.
3. Gameplay: Wet part is exact: every wet application attributable to a water tower gets dur×2 (×2 stacks with Flood Bed if owned), stored at `game/scripts/combat_statuses.gd:74`. Damage part is direct-Damage only: DoT ticks from a water tower bypass hit_mult, so its total damage gain is under the claimed +10%.
4. Visual: Wet duration doubling is visible through the wet record life/badge ring (`game/scripts/vfx/status_skin.gd:7`); damage has no size VFX. No mismatch.
5. Verdict: WEAK — apply the ×1.1 in dot_tick/mods_damage for water towers, or reword damage to direct hits.

### V3_MASTER_GRAFTER
1. Claim: Graft and combine fees −30% (`game/data/artifacts_v3.json:581`).
2. Wiring: Hook `graft_fee`, mult=0.7 (`game/data/artifacts_v3.json:584`). Three multipliers in `game/scripts/v3_artifacts.gd:121` (graft), `:130` (rune combine), `:139` (body combine), each from the same params mult (plus any faith-tree fee entries). Callers: graft price inside `craft_fee_for` at `game/scripts/game.gd:3452`; rune combine fee at `game/scripts/game.gd:3292`; body combine fee at `game/scripts/rune_store.gd:159` (run-v3 only, `:156`).
3. Gameplay: ×0.7 is applied at the actual charge sites, not just display: graft charge `game.mana -= fee` from craft_fee() at `game/scripts/rune_store.gd:690`, rune combines at `game/scripts/rune_store.gd:300` and `:356`, body combines at `game/scripts/rune_store.gd:181`. Rounding to whole mana (roundi at `game/scripts/game.gd:3292`, graft_price min-fee floor for tiny R01 fees at `game/scripts/artifacts.gd:450`) can shave fractions on very small fees, immaterial to the −30%.
4. Visual: No world VFX; the fee numbers shown in craft/combine UI are these same functions. No mismatch.
5. Verdict: OK

REPORT COMPLETE