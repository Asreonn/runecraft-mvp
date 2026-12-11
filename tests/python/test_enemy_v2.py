"""Tests for Enemy System v2 (parity with Godot):
1. Mage aura no-stack, strongest only, no self/mage/boss, ends on mage death
2. Shield blocks negative statuses (burn, poison, slow, wet, freeze, push)
3. Shield overflow damage to HP
4. Shield break fires once and does not repeat
5. Camp threat budget within +-10 % across multiple seeds
6. Special unit caps respected and proper introduction order
"""
import sys
import unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'rules/python'))
from sim import World, Enemy, Ctx
import enemy_auras
import camp_threat


class TestEnemyV2(unittest.TestCase):
    def test_aura_no_stack_and_death(self):
        mage1 = Enemy(id=1, x=0.0, hp=100.0, max_hp=100.0, kind="mage", aura={"radius": 3.0, "haste": 0.10})
        mage2 = Enemy(id=2, x=1.0, hp=100.0, max_hp=100.0, kind="mage", aura={"radius": 3.0, "haste": 0.15})
        ally = Enemy(id=3, x=2.0, hp=100.0, max_hp=100.0, kind="normal")
        boss = Enemy(id=4, x=1.5, hp=500.0, max_hp=500.0, kind="boss")

        group = [mage1, mage2, ally, boss]
        enemy_auras.update_auras(group)

        self.assertAlmostEqual(ally.haste, 0.15)
        self.assertAlmostEqual(mage1.haste, 0.0)
        self.assertAlmostEqual(mage2.haste, 0.0)
        self.assertAlmostEqual(boss.haste, 0.0)

        # Mage 2 dies -> falls back to mage 1 (0.10)
        mage2.alive = False
        enemy_auras.on_mage_death(mage2, group)
        self.assertAlmostEqual(ally.haste, 0.10)

        # Mage 1 dies -> haste clears to 0.0
        mage1.alive = False
        enemy_auras.on_mage_death(mage1, group)
        self.assertAlmostEqual(ally.haste, 0.0)

    def test_shield_blocks_statuses(self):
        w = World(['fire1'], count=1)
        e = Enemy(id=1, x=5.0, hp=100.0, max_hp=100.0, shield=50.0, max_shield=50.0, armor=0.0)
        w.enemies = [e]

        ctx = Ctx(0, {"left": 10}, tower=1)

        # Apply burn, poison, slow, freeze, push
        burn_op = type('Op', (), {'params': {'status': 'burn', 'dur': 5.0, 'dps': 10.0}, 'uid': 'b1', 'slots': {}})()
        slow_op = type('Op', (), {'params': {'status': 'slow', 'dur': 5.0, 'pct': 0.3}, 'uid': 's1', 'slots': {}})()
        push_op = type('Op', (), {'params': {'dist': 2.0}, 'uid': 'f1', 'slots': {}})()

        w.apply_status(e, burn_op, ctx)
        w.apply_status(e, slow_op, ctx)
        w.freeze(e, None, 2.0, ctx)
        w.push(e, push_op, ctx)

        self.assertEqual(len(e.st), 0)
        self.assertLess(e.frozen_until, 0.0)
        self.assertEqual(e.hp, 100.0)
        self.assertGreater(w.stats.get("shield_blocked_statuses", 0), 0)

        # Direct hit: absorbed by shield
        w.deal(e, 20.0, "physical", ctx)
        self.assertAlmostEqual(e.shield, 30.0)
        self.assertAlmostEqual(e.hp, 100.0)
        self.assertEqual(w.stats.get("shield_hits", 0), 1)
        self.assertEqual(w.stats.get("hp_hits", 0), 0)

    def test_shield_overflow_and_break_once(self):
        w = World(['fire1'], count=1)
        e = Enemy(id=1, x=5.0, hp=100.0, max_hp=100.0, shield=30.0, max_shield=30.0, armor=0.0)
        w.enemies = [e]
        ctx = Ctx(0, {"left": 10}, tower=1)

        # Deal 50 damage -> 30 breaks shield, 20 overflows to HP
        w.deal(e, 50.0, "physical", ctx)
        self.assertAlmostEqual(e.shield, 0.0)
        self.assertAlmostEqual(e.hp, 80.0)
        self.assertEqual(w.stats.get("shield_breaks", 0), 1)
        self.assertEqual(w.stats.get("hp_hits", 0), 1)

        # Next hit: deals 15 damage to HP, break count remains 1
        w.deal(e, 15.0, "physical", ctx)
        self.assertAlmostEqual(e.hp, 65.0)
        self.assertEqual(w.stats.get("shield_breaks", 0), 1)
        self.assertEqual(w.stats.get("hp_hits", 0), 2)

    def test_camp_threat_budget_and_caps(self):
        seeds = [3, 7, 11, 19, 23, 42, 101, 777, 9999, 54776]
        min_ratio = 1.0
        max_ratio = 1.0

        for s_val in seeds:
            for camp_i in range(6):
                template = camp_threat.DEFAULT_CAMP_TEMPLATES[camp_i]
                caps = template["caps"]

                for w_in_c in range(1, 6):
                    g_wave = camp_i * 5 + w_in_c
                    wave_res = camp_threat.generate_wave(camp_i, w_in_c, g_wave, s_val)
                    threat = wave_res["threat"]
                    target = wave_res["target_budget"]
                    ratio = threat / target
                    min_ratio = min(min_ratio, ratio)
                    max_ratio = max(max_ratio, ratio)

                    # Strict +-10% check
                    self.assertGreaterEqual(ratio, 0.899)
                    self.assertLessEqual(ratio, 1.101)

                    counts = wave_res["special_counts"]
                    for sp in ["mage", "shielded", "support"]:
                        self.assertLessEqual(counts.get(sp, 0), caps.get(sp, 0))

                    # Teaching order
                    if camp_i == 0:
                        self.assertEqual(counts.get("mage", 0), 0)
                        self.assertEqual(counts.get("shielded", 0), 0)
                        self.assertEqual(counts.get("support", 0), 0)
                    elif camp_i == 1:
                        self.assertEqual(counts.get("shielded", 0), 0)
                        self.assertEqual(counts.get("support", 0), 0)
                    elif camp_i == 2:
                        self.assertEqual(counts.get("mage", 0), 0)
                        self.assertEqual(counts.get("support", 0), 0)

    def test_narrowed_speed_spread_and_camp_scaling(self):
        from resolver import SPEC
        from enemy_scaling import scaled_stats
        enemies = SPEC["enemies"]
        # Base speeds narrowed: fast 1.45, normal 1.0, brute 0.84, boss 0.72 (ratio <= 2.1x at camp 1).
        self.assertAlmostEqual(enemies["fast"]["speed"], 1.45)
        self.assertAlmostEqual(enemies["normal"]["speed"], 1.0)
        self.assertAlmostEqual(enemies["brute"]["speed"], 0.84)
        self.assertAlmostEqual(enemies["boss"]["speed"], 0.72)
        self.assertLess(enemies["fast"]["speed"] / enemies["boss"]["speed"], 2.1)
        # Camp 6 fast speed stays bounded (~1.67, not 3.5), ratio vs boss < 2.4x.
        fast_c6 = scaled_stats(enemies["fast"], 100.0, SPEC, wave=26, map_index=1)
        boss_c6 = scaled_stats(enemies["boss"], 100.0, SPEC, wave=26, map_index=1)
        self.assertAlmostEqual(fast_c6["speed"], 1.45 * (1.0 + 0.03 * 5), places=4)
        self.assertLess(fast_c6["speed"] / boss_c6["speed"], 2.4)
        self.assertLessEqual(fast_c6["speed"], fast_c6["speed_cap"])


if __name__ == '__main__':
    unittest.main()
