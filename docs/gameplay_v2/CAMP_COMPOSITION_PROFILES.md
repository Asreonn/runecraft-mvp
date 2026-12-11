# RuneCraft — Enemy Camp Composition Profiles (v2, verified against engine)

Source of truth: `scripts/enemy.gd` (`DEFAULT_TYPES`), `scripts/camp_threat.gd` (`THREAT_VALUES`), `data/rune_mechanics_v1.json` (14 rune families), `GAMEPLAY_V2_DESIGN.md` (D13–D16), `CAMP_AND_WAVE_DIRECTOR.md` (§1–§3).

Each camp draws one fixed **profile** at map generation from the canonical six IDs matching `CAMP_AND_WAVE_DIRECTOR.md §1`:
`["swarm", "raiders", "armored", "distributed", "shielded", "healers"]`.

Profiles are tuned so **no single rune family hard-counters all fronts**, while every profile has **≥ 4 distinct answers** across the 14 rune families.

---

## 1. Real Enemy Kind Reference (from `scripts/enemy.gd` & `scripts/camp_threat.gd`)

| Kind | Threat | Base HP × | Speed × | Armor | Control Resist | Real Engine Trait |
|---|---:|---:|---:|---:|---:|---|
| `normal` | 1.00 | 1.00 | 1.00 | 0.10 | 0.00 | Baseline infantry |
| `fast` | 1.15 | 0.55 | 1.45 | 0.00 | 0.00 | High speed, low HP, no armor |
| `brute` | 2.60 | 2.60 | 0.84 | 0.25 | 0.00 | High HP + high armor (scales to 0.65), slow |
| `shielded` | 2.20 | 1.20 | 0.88 | 0.15 | 0.10 | **Energy shield pool** (`shield: 1.2×`, absorbs hits before HP; `shield_broken` state) |
| `mage` | 2.80 | 1.00 | 0.95 | 0.05 | 0.10 | **Haste aura** (`radius 3.0`, `+10%` speed to nearby allies) |
| `support` | 2.50 | 1.10 | 0.95 | 0.05 | 0.05 | **Periodic heal & buff** (`period 4.0 s`, `radius 3.0`, heals `10%` max HP, `+0.10` armor, `+0.12` control resist for 3 s) |
| `boss` | 14.00 | 12.00 | 0.72 | 0.20 | 0.00 | Camp champion on the camp's final attack (archetype-scaled: `light / normal / escorted / warlord`) |

*(Note: an earlier unverified draft claimed `shielded` had directional front armor and `mage` fired ranged AoE. Both were false; the table above is verified directly from `scripts/enemy.gd:12-30`.)*

---

## 2. Canonical Six Profiles

### `swarm` — Volume & Attrition
- **Kind weights:** `normal 55, fast 25, brute 10, mage 5, support 5` · **Special caps:** `mage 1, shielded 0, support 1`
- **Identity:** High unit count of normals and fast runners, optionally pushed by a haste mage.
- **Punishes:** Pure single-target towers with slow attack cadence.
- **Answers (≥ 4):**
  - **Fire** (`burn`, `fire_trail`, `ember_splash`, `heat_wave`) — sustained AoE DoT
  - **Meteor** (`meteor_area`, `meteor_fragments`, `aftershock`) — high-radius burst
  - **Volcano** (`splash`, `wide_eruption`, `lava_pool`) — persistent ground denial
  - **Electric** (`chain`, `fork_arc`) — instant multi-target chaining
  - **Wind** (`confluence` path gather, `vortex`) — compresses crowds into AoE kill zones
  - **Light** (`pierce`, `prism`) — linear & split multi-target coverage

### `raiders` — Speed & Haste
- **Kind weights:** `fast 50, normal 20, mage 15, brute 10, support 5` · **Special caps:** `mage 2, shielded 0, support 1`
- **Identity:** Fast squads accelerated by `mage` haste auras (`+10%` speed in radius 3.0).
- **Punishes:** Delayed impact fields without control; narrow coverage windows.
- **Answers (≥ 4):**
  - **Ice** (`chill`, `freeze`, `frost_nova`) — hard speed reduction & freeze stops sprints
  - **Electric** (`chain`, `overload` stun) — instant hitscan-style chain + stun
  - **Blood** (`bleed`, `open_wound`) — movement-driven DoT directly punishes speed
  - **Wind** (`countercurrent`, `vortex`) — pushes runners back along the route
  - **Water** (`wet` lowers control resist, `push`) — enables CC and buys time
  - **Golem** (`intercept`, `ground_slam`) — stalls front-runners on the road

### `armored` — High HP & Armor Wall
- **Kind weights:** `brute 40, normal 25, shielded 15, support 10, fast 10` · **Special caps:** `mage 0, shielded 2, support 1`
- **Identity:** Slow, heavy-armor `brute` columns (armor scaling up to 0.65) backed by occasional shield/heal support.
- **Punishes:** Unmodified low-per-hit physical/direct damage without shred, bypass, or status scaling.
- **Answers (≥ 4):**
  - **Stone** (`armor_shred`, heavy `stone_hit`, `fracture_line`) — strips armor for all towers
  - **Poison** (`poison_tick`, `toxic_stack`, `resistant_toxin`) — stacking DoT with armor bypass
  - **Fire** (`burn`, `heat_wave`) — elemental DoT & burn-softens-shred interaction
  - **Light** (`illuminate` +15% team damage, `dazzle` lowers support & control resist) — amplifies all towers
  - **Blood** (`bleed`, `rupture`) — percentage/stacking pressure over long walk time
  - **Volcano / Meteor** — high raw elemental damage and ramping pools

### `distributed` — Balanced Mixed Pressure
- **Kind weights:** `normal 30, fast 25, brute 15, mage 10, shielded 10, support 10` · **Special caps:** `mage 1, shielded 1, support 1`
- **Identity:** Mixed squads with wider spacing and varied speeds, naturally stretching into a long column along the road.
- **Punishes:** Over-specialized single-choke builds that rely on tight clumping.
- **Answers (≥ 4):**
  - **Electric** (`chain`, `fork_arc`) — bridges spaced targets
  - **Light** (`pierce`, `prism`) — long range + multi-angle hits
  - **Hive** (`beetle_bite`, `brood`, `swarm_focus`) — mobile summons pursue stretched targets
  - **Wind** (`confluence` gather, `wind_tunnel`) — pulls stretched squads back together
  - **Stone** (`fragments`, `fracture_line`) — long linear/fragment reach

### `shielded` — Energy Shield Vanguard
- **Kind weights:** `shielded 40, brute 20, normal 20, mage 10, support 10` · **Special caps:** `mage 1, shielded 3, support 1`
- **Identity:** Heavy energy-shield pools (`shield: 1.2×` scaling with progression) absorbing initial burst before HP takes damage.
- **Punishes:** Single slow-cadence burst shots wasted on overkilling shields; pure on-HP-loss triggers before shields break.
- **Answers (≥ 4):**
  - **Electric** (`chain`, `conductive`, `overload`) — rapid multi-hit strips shields fast
  - **Hive** (`beetle_bite`, `brood`, `swarm_relay`) — high hit frequency chews through shields
  - **Fire** (`burn`, `fire_trail`) — sustained multi-tick pressure
  - **Stone** (`armor_shred`, `fragments`) — breaks shields + shreds underlying 0.15+ armor
  - **Poison** (`poison_tick`, `contagion`) — keeps ticking through and past shield break
  - **Light** (`dazzle`, `illuminate`) — team damage amp accelerates shield break

### `healers` — Sustain & Resistance Buffs
- **Kind weights:** `support 25, normal 25, brute 20, shielded 15, fast 15` · **Special caps:** `mage 0, shielded 2, support 2`
- **Identity:** Overlapping `support` units (`10%` max HP heal every 4 s + `+0.10` armor + `+0.12` control resist in radius 3.0).
- **Punishes:** Chip damage spread thinly across many targets without focus burst or heal suppression.
- **Answers (≥ 4):**
  - **Poison** (`heal_suppression` G3) — directly suppresses support healing
  - **Light** (`dazzle` G2: `support_down 0.15`, `control_resist_down 0.20`) — directly weakens support auras
  - **Ice** (`freeze`) — hard CC interrupts sustain windows
  - **Electric** (`overload` stun) — interrupts and bursts clustered healers
  - **Blood** (`rupture`) / **Meteor** — high burst outpaces 4 s heal ticks

---

## 3. Assignment & Progression Rules (Stage C Director)

| Camp archetype | Allowed profiles | Notes |
|---|---|---|
| `outpost` (2 attacks, near) | `swarm`, `raiders`, `distributed` | Never introduces heavy specials on wave 1–2 |
| `camp` (3 attacks) | `swarm`, `raiders`, `armored`, `distributed`, `shielded` | Broad mid-map variety |
| `town` (4 attacks, outer) | `armored`, `distributed`, `shielded`, `healers` | Heavy/sustain pressure |
| `fortress` (5 attacks, road end, ≤ 1/map) | `armored`, `shielded`, `healers` | Climax camp with warlord champion |

- **Special unit introduction guard:** `shielded` and `healers` camps do not have their first attack scheduled before wave 5 (`CAMP_AND_WAVE_DIRECTOR.md §1`). `mage` does not spawn before wave 3.
- **Road diversity:** Seeded assignment avoids assigning the same profile to two camps on the same principal road whenever available; across active fronts in a multi-front wave, the director prefers distinct profiles when tie-breaking (soft variety bonus, never a deadlock risk).
- **Champion variants (data-driven, Stage C):** Use the existing `boss` unit with archetype scaling (`light` 0.75×, `normal` 1.0×, `escorted` 1.15× + escort pair, `warlord` 1.4×) rather than bespoke boss scripts in Stage C. Profile-specific champion traits stay a Stage F/G polish candidate.

---

## 4. Role Coverage Matrix (14 Canonical Rune Families)

| Role / Rune Family | `swarm` | `raiders` | `armored` | `distributed` | `shielded` | `healers` |
|---|:---:|:---:|:---:|:---:|:---:|:---:|
| **Area DoT** (`fire`, `volcano`) | ✓ | | ✓ | | ✓ | ✓ |
| **Chain / Stun** (`electric`) | ✓ | ✓ | | ✓ | ✓ | ✓ |
| **Armor Shred / Heavy** (`stone`) | | | ✓ | ✓ | ✓ | |
| **DoT Bypass / Anti-Heal** (`poison`) | | | ✓ | | ✓ | ✓ |
| **Hard CC** (`ice`) | | ✓ | | | | ✓ |
| **Wet / Control Enable** (`water`) | | ✓ | | | | |
| **Route Gather / Pushback** (`wind`) | ✓ | ✓ | | ✓ | | |
| **Beam / Team Amp / Anti-Support** (`light`) | ✓ | | ✓ | ✓ | ✓ | ✓ |
| **Movement Bleed / Rupture** (`blood`) | | ✓ | ✓ | | | ✓ |
| **High-Radius Burst** (`meteor`) | ✓ | | ✓ | | | ✓ |
| **Summon Stall / Pursuit** (`golem`, `hive`) | | ✓ | | ✓ | ✓ | |
| **Economy Conversion** (`mana`) | (econ) | (econ) | (econ) | (econ) | (econ) | (econ) |
| **Total distinct combat answers** | **5** | **6** | **6** | **5** | **6** | **7** |

Every profile has **5–7 distinct rune-family answers**. Notice `water` currently checks only 1 column (`raiders` via wet/push) — directly confirming why Water needs a distinct identity rework in Stage F (`RUNE_IDENTITY_AUDIT.md`).
