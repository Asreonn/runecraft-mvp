#!/usr/bin/env python3
import json
from pathlib import Path

DIR = Path(__file__).resolve().parent.parent / "tests/artifacts/balance_p2/step5"

def load(name):
    p = DIR / name
    if not p.exists():
        return None
    return json.loads(p.read_text())

def main():
    print("=== STEP 5: ENEMY SYSTEM V2 TARGETED SANDBOX RESULTS ===")
    
    # 1. Mage vs No Mage
    no_mage = load("out_no_mage.json")
    with_mage = load("out_with_mage.json")
    if no_mage and with_mage:
        print("\n--- 1. Mage vs No Mage (Equal Troops, 40s Simulation) ---")
        print(f"No Mage:   Spawned={no_mage['enemies']['spawned']}, Killed={no_mage['enemies']['killed']}, Leaked={no_mage['enemies']['leaked']}, Real DPS={no_mage['damage']['real_dps']}")
        print(f"With Mage: Spawned={with_mage['enemies']['spawned']}, Killed={with_mage['enemies']['killed']}, Leaked={with_mage['enemies']['leaked']}, Real DPS={with_mage['damage']['real_dps']}")
        leak_diff = with_mage['enemies']['leaked'] - no_mage['enemies']['leaked']
        print(f"Observation: Leak difference = {leak_diff} (no leak spike: {leak_diff <= 2})")

    # 2. Shielded vs Normal at Equal Threat
    th_norm = load("out_threat_normal.json")
    th_sh_fire = load("out_threat_shielded_fire.json")
    th_sh_stone = load("out_threat_shielded_stone.json")
    if th_norm and th_sh_fire and th_sh_stone:
        print("\n--- 2. Shielded vs Normal at Equal Threat (1.0 threat/s) ---")
        print(f"Normal (Fire):          Spawned={th_norm['enemies']['spawned']}, Killed={th_norm['enemies']['killed']}, Leaked={th_norm['enemies']['leaked']}, Real DPS={th_norm['damage']['real_dps']}")
        print(f"Shielded (Fire):        Spawned={th_sh_fire['enemies']['spawned']}, Killed={th_sh_fire['enemies']['killed']}, Leaked={th_sh_fire['enemies']['leaked']}, Real DPS={th_sh_fire['damage']['real_dps']}")
        print(f"  Shielded Fire Events: Shield Hits={th_sh_fire['events'].get('shield_hit', 0)}, HP Hits={th_sh_fire['events'].get('hp_hit', 0)}, Shield Breaks={th_sh_fire['events'].get('shield_break', 0)}, Blocked Statuses={th_sh_fire['events'].get('shield.blocked_status', 0)}")
        print(f"Shielded (Stone):       Spawned={th_sh_stone['enemies']['spawned']}, Killed={th_sh_stone['enemies']['killed']}, Leaked={th_sh_stone['enemies']['leaked']}, Real DPS={th_sh_stone['damage']['real_dps']}")
        print(f"  Shielded Stone Events: Shield Hits={th_sh_stone['events'].get('shield_hit', 0)}, HP Hits={th_sh_stone['events'].get('hp_hit', 0)}, Shield Breaks={th_sh_stone['events'].get('shield_break', 0)}, Blocked Statuses={th_sh_stone['events'].get('shield.blocked_status', 0)}")
        print(f"Observation: Stone breaks shields and scores {th_sh_stone['events'].get('shield_break', 0)} shield breaks vs Fire's {th_sh_fire['events'].get('shield_break', 0)}")

    # 3. Armoured Brute: Fire vs Stone
    brute_fire = load("out_fire_vs_brute.json")
    brute_stone = load("out_stone_vs_brute.json")
    if brute_fire and brute_stone:
        print("\n--- 3. Armoured Brute (Fire vs Stone at Equal Cost) ---")
        print(f"Fire on Brute:  Spawned={brute_fire['enemies']['spawned']}, Killed={brute_fire['enemies']['killed']}, Leaked={brute_fire['enemies']['leaked']}, Real DPS={brute_fire['damage']['real_dps']}, Shred Applied={brute_fire['events'].get('status.shred', 0)}")
        print(f"Stone on Brute: Spawned={brute_stone['enemies']['spawned']}, Killed={brute_stone['enemies']['killed']}, Leaked={brute_stone['enemies']['leaked']}, Real DPS={brute_stone['damage']['real_dps']}, Shred Applied={brute_stone['events'].get('status.shred', 0)}")

    # 4. Support Healing: Fire vs Poison
    sup_fire = load("out_support_fire.json")
    sup_poison = load("out_support_poison.json")
    if sup_fire and sup_poison:
        print("\n--- 4. Support Healing (Fire vs Poison) ---")
        print(f"Fire on Support Army:   Killed={sup_fire['enemies']['killed']}, Leaked={sup_fire['enemies']['leaked']}, Healed={sup_fire['events'].get('support.healed', 0):.1f}, Heal Suppressed={sup_fire['events'].get('support.heal_suppressed', 0):.1f}")
        print(f"Poison on Support Army: Killed={sup_poison['enemies']['killed']}, Leaked={sup_poison['enemies']['leaked']}, Healed={sup_poison['events'].get('support.healed', 0):.1f}, Heal Suppressed={sup_poison['events'].get('support.heal_suppressed', 0):.1f}")

    # 5. Mixed Pairs
    pair_ms = load("out_pair_mage_shielded.json")
    pair_mu = load("out_pair_mage_support.json")
    pair_su = load("out_pair_shielded_support.json")
    if pair_ms and pair_mu and pair_su:
        print("\n--- 5. Mixed Pairs (Mage+Shielded, Mage+Support, Shielded+Support) ---")
        print(f"Mage + Shielded:     Spawned={pair_ms['enemies']['spawned']}, Killed={pair_ms['enemies']['killed']}, Leaked={pair_ms['enemies']['leaked']}, Real DPS={pair_ms['damage']['real_dps']}")
        print(f"Mage + Support:      Spawned={pair_mu['enemies']['spawned']}, Killed={pair_mu['enemies']['killed']}, Leaked={pair_mu['enemies']['leaked']}, Real DPS={pair_mu['damage']['real_dps']}")
        print(f"Shielded + Support:  Spawned={pair_su['enemies']['spawned']}, Killed={pair_su['enemies']['killed']}, Leaked={pair_su['enemies']['leaked']}, Real DPS={pair_su['damage']['real_dps']}")

    # 6. Mixed Triples: Wrong vs Right
    tri_wrong = load("out_triple_wrong.json")
    tri_right = load("out_triple_right.json")
    if tri_wrong and tri_right:
        print("\n--- 6. Mixed Triples (Mage + Shielded + Support Combo) ---")
        print(f"Wrong Combo (Fire only):      Killed={tri_wrong['enemies']['killed']}, Leaked={tri_wrong['enemies']['leaked']}, Real DPS={tri_wrong['damage']['real_dps']}")
        print(f"Right Combo (Stone + Poison): Killed={tri_right['enemies']['killed']}, Leaked={tri_right['enemies']['leaked']}, Real DPS={tri_right['damage']['real_dps']}")
        ratio = tri_right['damage']['real_dps'] / max(0.1, tri_wrong['damage']['real_dps'])
        print(f"Observation: Right combo DPS={tri_right['damage']['real_dps']} vs Wrong combo DPS={tri_wrong['damage']['real_dps']} (Ratio: {ratio:.2f}x)")

if __name__ == "__main__":
    main()
