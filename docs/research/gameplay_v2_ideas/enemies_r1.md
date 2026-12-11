<!-- openrouter/nvidia/nemotron-3-ultra-550b-a55b:free -->
Now I have all the context I need. Let me create the 8 camp composition profiles.
Done. Created `/home/asreonn/uwu/Scripts/games/godot/project-TD/docs/gameplay_v2/CAMP_COMPOSITION_PROFILES.md` with 8 profiles:

| Profile | Core Identity | Kind Weights (top 3) | Punishes | Key Answers (rune families) | Champion Variant |
|---------|---------------|---------------------|----------|----------------------------|------------------|
| **Swarm** | Volume | normal 55%, fast 25%, support 10% | Single-target, consolidated DPS | Fire, Meteor, Volcano, Hive, Light | *Swarm King* — spawns minions, buffs nearby |
| **Raiders** | Speed/evasion | fast 50%, normal 20%, mage 15% | Slow turn, travel-time projectiles | Electric, Water, Ice, Stone, Blood | *Windwalker* — speed burst on hit |
| **Armored** | HP/armor | brute 40%, shielded 30%, normal 15% | Low per-hit DPS, pure DoT | Stone, Fire, Poison, Meteor, Volcano | *Iron Warlord* — reflects melee damage |
| **Healers** | Sustain | support 30%, normal 25%, shielded 20% | Burst-only, spread damage | Poison (heal_supp), Fire, Electric, Ice, Blood | *Matron of Mercy* — aura heal + guard at low HP |
| **Mage_Council** | Ranged AoE/status | mage 45%, fast 20%, shielded 15% | Clumped towers, single-element | Light, Electric, Stone, Volcano, Golem | *Archmage* — rotating element immunity |
| **Shielded_Wall** | Directional mitigation | shielded 50%, brute 20%, normal 15% | Front-loaded, single-lane | Water, Fire, Poison, Meteor, Hive | *Bulwark* — guard aura + death zone |
| **Split_Force** | Multi-lane/flank | fast 30%, normal 25%, brute 15% | Single-lane builds, no side coverage | Electric, Meteor, Volcano, Golem, Light | *Twin Warlords* — linked enrage |
| **Elite_Vanguard** | Quality over quantity | brute 25%, shielded 20%, mage 20% | Tower-count economy, low per-tower DPS | Stone, Fire, Poison, Electric, Blood | *Paragon* — accumulates traits per wave |

**Key constraints satisfied:**
- Each profile has ≥4 distinct rune-family answers (no single-family hard counter)
- Blindly copying the same tower to every road fails because 3–4 simultaneous fronts run different profiles
- Champion variants use existing mechanics only (no new systems)
- Assignment rules tie profiles to camp archetypes (outpost→light, fortress→heavy) with director-enforced diversity across roads in a wave
