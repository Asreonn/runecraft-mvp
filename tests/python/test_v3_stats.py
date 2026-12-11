#!/usr/bin/env python3
"""Parity tests for Run v3 faith-tree stats (v3_*) and v3 combat artifacts in rules/python/sim.py."""
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "rules" / "python"))

import resolver
import sim
import v3_mods


def _make_world(recipes, hp=500.0, count=4, spacing=0.5, artifacts=None, faith_ranks=None, mods=None, tower_xs=None, seconds=10.0):
    w = sim.World(recipes, hp=hp, count=count, tower_xs=tower_xs or [6.0], seconds=seconds,
                  artifacts=artifacts, faith_ranks=faith_ranks, mods=mods)
    for i, e in enumerate(w.enemies):
        e.x = 6.0 - i * spacing
        e.spawn_s = -10.0
    return w


class TestV3StatsAndArtifacts(unittest.TestCase):
    def test_build_mod_caps_and_list_values_follow_runtime(self):
        bounds = v3_mods._cap("crit_chance", 1e6)
        self.assertLess(bounds, 1e6)
        entries = [
            {"stat": "crit_chance", "kind": "flat", "value": 1e6},
            {"stat": "rune_pool_exclude", "kind": "list", "value": "dot"},
            {"stat": "rune_pool_exclude", "kind": "list", "value": "dot"},
        ]
        mods = v3_mods.BuildMods(entries)
        self.assertEqual(mods.value("crit_chance", 0), bounds)
        self.assertEqual(v3_mods.BuildMods().value("crit_chance", 1e6), bounds)
        self.assertEqual(mods.values("rune_pool_exclude"), ["dot"])


    def test_burn_single_stack_and_death_splash(self):
        # FIRE_KEY: single burn stack cap (even with FIRE_K3 max_stacks+2) + x2.5 damage
        w0 = _make_world(["fire2"], hp=500.0, count=1, faith_ranks={"FIRE_K3": 2})
        w1 = _make_world(["fire2"], hp=500.0, count=1, faith_ranks={"FIRE_K3": 2, "FIRE_KEY": 1})
        for _ in range(4):
            w0.hit("fire2", w0.enemies[0], 0)
            w1.hit("fire2", w1.enemies[0], 0)
        b0 = w0.enemies[0].get("burn")[0]
        b1 = w1.enemies[0].get("burn")[0]
        self.assertGreater(b0["stacks"], 1)
        self.assertEqual(b1["stacks"], 1)

        # FIRE_N1: burning death splashes 2 burn stacks to neighbor within 1 tile
        ws = _make_world(["fire2"], hp=50.0, count=2, spacing=0.6, faith_ranks={"FIRE_K3": 2, "FIRE_N1": 1})
        ws.hit("fire2", ws.enemies[0], 0)
        ws.deal(ws.enemies[0], 999.0, "fire", ws.ctx_new(0))
        self.assertFalse(ws.enemies[0].alive)
        self.assertGreater(ws.stats.get("v3.burn_death_splash", 0), 0)
        self.assertTrue(ws.enemies[1].has("burn"))
        self.assertGreaterEqual(ws.enemies[1].get("burn")[0]["stacks"], 2)

    def test_ice_slow_freeze_cold_and_shards(self):
        # ICE_K1 + AXIS_CONTROL_E2: v3_slow_potency
        w0 = _make_world(["ice2"], hp=500.0, count=1)
        w1 = _make_world(["ice2"], hp=500.0, count=1, faith_ranks={"ICE_K1": 5, "AXIS_CONTROL_E2": 5})
        w0.hit("ice2", w0.enemies[0], 0)
        w1.hit("ice2", w1.enemies[0], 0)
        self.assertGreater(w1.enemies[0].get("slow")[0]["pct"], w0.enemies[0].get("slow")[0]["pct"])

        # ICE_K3: v3_cold_stacks_per_hit (+1 cold stack per hit -> 1 hit immediately reaches cold threshold & freezes)
        c0 = _make_world(["ice3"], hp=500.0, count=1)
        c1 = _make_world(["ice3"], hp=500.0, count=1, faith_ranks={"ICE_K3": 1})
        c0.hit("ice3", c0.enemies[0], 0)
        c1.hit("ice3", c1.enemies[0], 0)
        self.assertLess(c0.enemies[0].frozen_until, c0.t)
        self.assertGreater(c1.enemies[0].frozen_until, c1.t)

        # ICE_K2 vs ICE_KEY: v3_freeze_duration
        f0 = _make_world(["ice3"], hp=500.0, count=1)
        f1 = _make_world(["ice3"], hp=500.0, count=1, faith_ranks={"ICE_K2": 5})
        f2 = _make_world(["ice3"], hp=500.0, count=1, faith_ranks={"ICE_KEY": 1})
        for _ in range(5):
            f0.hit("ice3", f0.enemies[0], 0)
            f1.hit("ice3", f1.enemies[0], 0)
            f2.hit("ice3", f2.enemies[0], 0)
        self.assertGreater(f1.enemies[0].frozen_until, f0.enemies[0].frozen_until)
        self.assertLess(f2.enemies[0].frozen_until, f0.enemies[0].frozen_until)

        # ICE_N1: v3_frozen_death_shards
        s1 = _make_world(["ice3"], hp=200.0, count=3, spacing=0.5, faith_ranks={"ICE_N1": 1})
        for _ in range(5):
            s1.hit("ice3", s1.enemies[0], 0)
        hp_before = s1.enemies[1].hp
        s1.deal(s1.enemies[0], 999.0, "ice", s1.ctx_new(0))
        self.assertGreater(s1.stats.get("v3.frozen_death_shards", 0), 0)
        self.assertLess(s1.enemies[1].hp, hp_before)

    def test_water_head_and_flood_trail(self):
        # WATER_K3: v3_hydrostatic_head_damage (water3 has HeadReader)
        w0 = _make_world(["water3"], hp=500.0, count=1)
        w1 = _make_world(["water3"], hp=500.0, count=1, faith_ranks={"WATER_K3": 2})
        w0.hit("water3", w0.enemies[0], 0)
        w1.hit("water3", w1.enemies[0], 0)
        w0.enemies[0].wet_head = 4
        w1.enemies[0].wet_head = 4
        d0 = w0.stats["damage"]
        d1 = w1.stats["damage"]
        w0.hit("water3", w0.enemies[0], 0)
        w1.hit("water3", w1.enemies[0], 0)
        self.assertGreater(w1.stats["damage"] - d1, w0.stats["damage"] - d0)

        # WATER_KEY: v3_water_flood_trail
        wf = _make_world(["water1"], hp=500.0, count=1, faith_ranks={"WATER_KEY": 1})
        wf.hit("water1", wf.enemies[0], 0)
        self.assertGreater(wf.stats.get("v3.water_flood_trail", 0), 0)
        self.assertTrue(wf.enemies[0].has("wet"))
        self.assertTrue(any(f.kind == "conductive_trail" for f in wf.fields))

    def test_electric_chain_stats(self):
        # ELECTRIC_K2 (v3_chain_hop_power) & AXIS_CHAIN_E1 (v3_chain_pierce_power)
        w0 = _make_world(["electric2"], hp=500.0, count=4, spacing=0.5)
        w1 = _make_world(["electric2"], hp=500.0, count=4, spacing=0.5, faith_ranks={"ELECTRIC_K2": 5})
        w2 = _make_world(["electric2"], hp=500.0, count=4, spacing=0.5, faith_ranks={"AXIS_CHAIN_E1": 5})
        w0.hit("electric2", w0.enemies[0], 0)
        w1.hit("electric2", w1.enemies[0], 0)
        w2.hit("electric2", w2.enemies[0], 0)
        self.assertGreater(w1.stats["damage"], w0.stats["damage"])
        self.assertGreater(w2.stats["damage"], w0.stats["damage"])

        # ELECTRIC_KEY: v3_chain_bounces_mult (double bounces)
        wb = _make_world(["electric2"], hp=500.0, count=8, spacing=0.3, faith_ranks={"ELECTRIC_KEY": 1})
        w0b = _make_world(["electric2"], hp=500.0, count=8, spacing=0.3)
        w0b.hit("electric2", w0b.enemies[0], 0)
        wb.hit("electric2", wb.enemies[0], 0)
        self.assertGreater(wb.stats.get("prop.ChainTransfer.hit", 0), w0b.stats.get("prop.ChainTransfer.hit", 0))

        # ELECTRIC_N1: v3_chain_first_fork (electric2 has ChainTransfer)
        wf = _make_world(["electric2"], hp=500.0, count=4, spacing=0.4, faith_ranks={"ELECTRIC_N1": 1})
        wf.hit("electric2", wf.enemies[0], 0)
        self.assertGreater(wf.stats.get("v3.chain_first_fork", 0), 0)

        # AXIS_CONDUCT_E1: v3_electric_vs_wet_damage
        wc0 = _make_world(["electric1"], hp=500.0, count=1)
        wc1 = _make_world(["electric1"], hp=500.0, count=1, faith_ranks={"AXIS_CONDUCT_E1": 5})
        wet_op = resolver.Op(uid="t_wet", family="ApplyStatus", params={"status": "wet", "dur": 4.0}, rune="water", grade=1, depth=0, abilities=[])
        wc0.apply_status(wc0.enemies[0], wet_op, wc0.ctx_new(0))
        wc1.apply_status(wc1.enemies[0], wet_op, wc1.ctx_new(0))
        wc0.hit("electric1", wc0.enemies[0], 0)
        wc1.hit("electric1", wc1.enemies[0], 0)
        self.assertGreater(wc1.stats["damage"], wc0.stats["damage"])

    def test_blood_and_poison_stats(self):
        # BLOOD_K2: v3_bleed_intensity_add
        w0 = _make_world(["blood2"], hp=500.0, count=1)
        w1 = _make_world(["blood2"], hp=500.0, count=1, faith_ranks={"BLOOD_K2": 2})
        w0.hit("blood2", w0.enemies[0], 0)
        w1.hit("blood2", w1.enemies[0], 0)
        self.assertGreater(w1.bleed_max_int(w1.enemies[0].get("bleed")[0]), w0.bleed_max_int(w0.enemies[0].get("bleed")[0]))

        # BLOOD_N1: v3_rupture_threshold_mult
        r0 = _make_world(["blood3"], hp=500.0, count=1)
        r1 = _make_world(["blood3"], hp=500.0, count=1, faith_ranks={"BLOOD_N1": 1})
        r0.hit("blood3", r0.enemies[0], 0)
        r1.hit("blood3", r1.enemies[0], 0)
        for _ in range(3):
            r0.move(r0.enemies[0], 1.1, forced=False)
            r1.move(r1.enemies[0], 1.1, forced=False)
        self.assertGreaterEqual(r1.stats.get("rupture", 0), r0.stats.get("rupture", 0))
        # Direct counter threshold test
        tc_op = resolver.Op(uid="t_rup", family="ThresholdCounter", params={"counter_kind": "rupture", "threshold": 4, "burst": 20.0, "element": "blood"}, rune="blood", grade=1, depth=0, abilities=[])
        t0 = _make_world(["blood1"], hp=500.0, count=1)
        t1 = _make_world(["blood1"], hp=500.0, count=1, faith_ranks={"BLOOD_N1": 1})
        for i in range(3):
            t0.threshold_counter(t0.enemies[0], tc_op, t0.contact_ctx(t0.ctx_new(0), 0, f"c{i}"))
            t1.threshold_counter(t1.enemies[0], tc_op, t1.contact_ctx(t1.ctx_new(0), 0, f"c{i}"))
        self.assertEqual(t0.stats.get("rupture", 0), 0)
        self.assertEqual(t1.stats.get("rupture", 0), 1)

        # BLOOD_KEY: v3_bleed_move_only (no forced bleed, x2 walk bleed)
        m0 = _make_world(["blood1"], hp=500.0, count=1)
        m1 = _make_world(["blood1"], hp=500.0, count=1, faith_ranks={"BLOOD_KEY": 1})
        m0.hit("blood1", m0.enemies[0], 0)
        m1.hit("blood1", m1.enemies[0], 0)
        m0.move(m0.enemies[0], 1.0, forced=True)
        m1.move(m1.enemies[0], 1.0, forced=True)
        self.assertGreater(m0.stats["bleed_forced"], 0.0)
        self.assertEqual(m1.stats["bleed_forced"], 0.0)
        m0.move(m0.enemies[0], 1.0, forced=False)
        m1.move(m1.enemies[0], 1.0, forced=False)
        self.assertGreater(m1.stats["bleed_walk"], m0.stats["bleed_walk"])

        # POISON_KEY: v3_poison_acid_shred
        p0 = _make_world(["poison1"], hp=500.0, count=1)
        p1 = _make_world(["poison1"], hp=500.0, count=1, faith_ranks={"POISON_KEY": 1})
        p0.enemies[0].armor = 0.4
        p1.enemies[0].armor = 0.4
        for _ in range(3):
            p0.hit("poison1", p0.enemies[0], 0)
            p1.hit("poison1", p1.enemies[0], 0)
        self.assertLess(p1.enemies[0].effective_armor(), p0.enemies[0].effective_armor())

    def test_stone_light_wind_mana_stats(self):
        # STONE_K1 (v3_shred_potency), STONE_K2 (v3_stone_fragments_add), STONE_N1 (v3_stone_fracture_arc), STONE_KEY (v3_stone_hit_stun)
        s0 = _make_world(["stone3"], hp=500.0, count=4, spacing=0.4)
        s1 = _make_world(["stone3"], hp=500.0, count=4, spacing=0.4, faith_ranks={"STONE_K1": 5, "STONE_K2": 2, "STONE_N1": 1, "STONE_KEY": 1})
        s0.hit("stone3", s0.enemies[0], 0)
        s1.hit("stone3", s1.enemies[0], 0)
        self.assertGreater(s1.enemies[0].get("shred")[0]["pct"], s0.enemies[0].get("shred")[0]["pct"])
        self.assertGreater(s1.stats.get("fragment", 0), s0.stats.get("fragment", 0))
        self.assertGreater(s1.enemies[0].stun_until, s1.t)
        # Apply shred to enemy 1 then hit enemy 0 -> fracture arc fires
        sh_op = resolver.Op(uid="t_sh", family="ApplyStatus", params={"status": "shred", "pct": 0.2, "dur": 4.0}, rune="stone", grade=1, depth=0, abilities=[])
        s1.apply_status(s1.enemies[1], sh_op, s1.ctx_new(0))
        s1.hit("stone1", s1.enemies[0], 0)
        self.assertGreater(s1.stats.get("v3.stone_fracture_arc", 0), 0)

        # LIGHT_N1 (v3_light_prism_split), LIGHT_KEY (v3_light_infinite_pierce), AXIS_CHAIN_E2 (v3_rune_pierce_targets)
        l0 = _make_world(["light3"], hp=500.0, count=6, spacing=0.3, tower_xs=[4.0])
        l1 = _make_world(["light3"], hp=500.0, count=6, spacing=0.3, tower_xs=[4.0], faith_ranks={"AXIS_CHAIN_E2": 2})
        lk = _make_world(["light3"], hp=500.0, count=6, spacing=0.3, tower_xs=[4.0], faith_ranks={"LIGHT_KEY": 1})
        for w in (l0, l1, lk):
            for i, e in enumerate(w.enemies):
                e.x = 5.0 + i * 0.3
            w.hit("light3", w.enemies[0], 0)
        self.assertGreater(l1.stats.get("prop.Pierce.hit", 0), l0.stats.get("prop.Pierce.hit", 0))
        self.assertGreater(lk.stats.get("prop.Pierce.hit", 0), l0.stats.get("prop.Pierce.hit", 0))
        self.assertTrue(l0.enemies[0].has("blind"))
        self.assertFalse(lk.enemies[0].has("blind"))

        lp = _make_world(["light1"], hp=500.0, count=4, spacing=0.4, faith_ranks={"LIGHT_N1": 1})
        for _ in range(4):
            lp.hit("light1", lp.enemies[0], 0)
        self.assertGreater(lp.stats.get("v3.light_prism_split", 0), 0)

        # WIND_K1 (v3_wind_gather_radius), WIND_N1 (v3_wind_gather_wet), WIND_KEY (v3_wind_gather_strength)
        wd0 = _make_world(["wind2"], hp=500.0, count=2, spacing=0.9)
        wd1 = _make_world(["wind2"], hp=500.0, count=2, spacing=0.9, faith_ranks={"WIND_K1": 5, "WIND_N1": 1, "WIND_KEY": 1})
        wd0.enemies[1].x = wd0.enemies[0].x + 0.6
        wd1.enemies[1].x = wd1.enemies[0].x + 0.6
        wd0.hit("wind2", wd0.enemies[0], 0)
        wd1.hit("wind2", wd1.enemies[0], 0)
        self.assertGreater(wd1.stats.get("v3.wind_gather_wet", 0), 0)
        self.assertTrue(wd1.enemies[1].has("wet"))
        self.assertGreater(wd1.stats.get("route.actual_travel", 0.0), wd0.stats.get("route.actual_travel", 0.0))

        # MANA_N1 (v3_mana_mark_kill_bonus), MANA_KEY (v3_mana_storm_spend)
        mn0 = _make_world(["mana3"], hp=50.0, count=1)
        mn1 = _make_world(["mana3"], hp=50.0, count=1, faith_ranks={"MANA_N1": 1})
        mn0.hit("mana3", mn0.enemies[0], 0)
        mn1.hit("mana3", mn1.enemies[0], 0)
        m_before = mn1.stats["mana"]
        mn1.deal(mn1.enemies[0], 999.0, "arcane", mn1.ctx_new(0))
        self.assertGreater(mn1.stats.get("v3.mana_mark_kill_bonus", 0.0), 0.0)
        self.assertGreaterEqual(mn1.stats["mana"] - m_before, 3.0)

        ms_rich = _make_world(["mana1"], hp=500.0, count=1, faith_ranks={"MANA_KEY": 1})
        ms_poor = _make_world(["mana1"], hp=500.0, count=1, faith_ranks={"MANA_KEY": 1})
        ms_rich.mana_pool = 50.0
        ms_poor.mana_pool = 0.0
        ms_rich.hit("mana1", ms_rich.enemies[0], 0)
        ms_poor.hit("mana1", ms_poor.enemies[0], 0)
        self.assertAlmostEqual(ms_rich.mana_pool, 45.0, places=3)
        self.assertAlmostEqual(ms_rich.stats["damage"], ms_poor.stats["damage"] * 2.0, places=3)

    def test_summon_and_crit_stats(self):
        # GOLEM_K1/KEY (v3_golem_hp, v3_golem_block_path), GOLEM_N1 (v3_golem_quake_step)
        g0 = _make_world(["golem1"], hp=500.0, count=2, spacing=0.3, seconds=6.0)
        g1 = _make_world(["golem1"], hp=500.0, count=2, spacing=0.3, seconds=6.0, faith_ranks={"GOLEM_K1": 5, "GOLEM_N1": 1, "GOLEM_KEY": 1})
        for _ in range(120):
            g0.step()
            g1.step()
        self.assertIsNotNone(g0.towers[0].entity)
        self.assertIsNotNone(g1.towers[0].entity)
        self.assertGreater(g1.towers[0].entity["max_hp"], g0.towers[0].entity["max_hp"])
        self.assertGreater(g1.stats.get("v3.golem_block_path", 0), 0)
        golem = g1.towers[0].entity
        enemy = g1.enemies[0]
        golem.update(x=enemy.x, target=enemy, step_acc=0.0, v3_quake_steps=0)
        before = g1.stats.get("v3.golem_quake_step", 0)
        for _ in range(4):
            golem["cd"] = 0.0
            g1.towers[0].update_golem(0.01)
        self.assertEqual(g1.stats.get("v3.golem_quake_step", 0), before)
        golem["x"] = enemy.x - 3.5
        for _ in range(65):
            g1.towers[0].update_golem(0.05)
        self.assertGreater(g1.stats.get("v3.golem_quake_step", 0), before)

        # HIVE_K2 (v3_hive_beetles_add), HIVE_N1 (v3_hive_swarm_focus), HIVE_KEY (v3_hive_giant_beetle)
        h0 = _make_world(["hive1"], hp=500.0, count=2, spacing=0.3, seconds=8.0)
        h_add = _make_world(["hive1"], hp=500.0, count=2, spacing=0.3, seconds=8.0, faith_ranks={"HIVE_K2": 2})
        h_giant = _make_world(["hive2"], hp=500.0, count=2, spacing=0.3, seconds=8.0, faith_ranks={"HIVE_KEY": 1})
        h_focus = _make_world(["hive1"], hp=500.0, count=2, spacing=0.3, seconds=8.0, faith_ranks={"HIVE_N1": 1})
        for _ in range(120):
            h0.step()
            h_add.step()
            h_giant.step()
            h_focus.step()
        self.assertGreater(h_add.stats["max_beetles"], h0.stats["max_beetles"])
        self.assertEqual(h_giant.stats["max_beetles"], 1)
        self.assertGreater(h_focus.stats["damage"], h0.stats["damage"])

        # METEOR_K1 (v3_summon_period), METEOR_N1 (v3_meteor_aftershock_ring), METEOR_KEY (v3_meteor_densest_target)
        mt0 = _make_world(["meteor1"], hp=5000.0, count=4, spacing=0.2, seconds=20.0)
        mt1 = _make_world(["meteor1"], hp=5000.0, count=4, spacing=0.2, seconds=20.0, faith_ranks={"METEOR_K1": 5, "METEOR_N1": 1, "METEOR_KEY": 1})
        for w in (mt0, mt1):
            for e in w.enemies:
                e.base_speed = 0.0
        for _ in range(320):
            mt0.step()
            mt1.step()
        self.assertGreater(mt1.stats["summons"].get("meteor", 0), mt0.stats["summons"].get("meteor", 0))
        self.assertGreater(mt1.stats.get("v3.meteor_aftershock_ring", 0), 0)
        self.assertGreater(mt1.stats.get("v3.meteor_densest_target", 0), 0)

        # VOLCANO_N1 (v3_volcano_extra_splash), VOLCANO_KEY (v3_volcano_permanent)
        v0 = _make_world(["volcano1"], hp=500.0, count=2, spacing=0.3, seconds=14.0)
        v1 = _make_world(["volcano1"], hp=500.0, count=2, spacing=0.3, seconds=14.0, faith_ranks={"VOLCANO_N1": 1})
        vp = _make_world(["volcano1"], hp=500.0, count=2, spacing=0.3, seconds=14.0, faith_ranks={"VOLCANO_KEY": 1})
        for _ in range(240):
            v0.step()
            v1.step()
            vp.step()
        self.assertGreater(v1.stats["damage"], v0.stats["damage"])
        self.assertEqual(vp.stats["summons"].get("volcano", 0), 1)
        self.assertIsNotNone(vp.towers[0].entity)

        # TW_MARK_N1: v3_crit_hunt_mark
        cm = _make_world(["fire1"], hp=500.0, count=1, faith_ranks={"TW_MARK_N1": 1})
        cm.crit_on = True
        cm.crit_mods["crit_chance_set"] = 1.0
        cm.towers[0].body_id = "hunter"
        cm.step()
        cm.run_event(cm.towers[0].hit_ops, cm.enemies[0], cm.enemies[0].x, cm.towers[0].root_ctx())
        self.assertGreater(cm.stats.get("v3.crit_hunt_mark", 0), 0)
        self.assertGreater(getattr(cm.enemies[0], "v3_hunt_mark_until", -1.0), cm.t)

    def test_v3_combat_artifacts(self):
        # V3_POISON_TRAIL + V3_GROWING_FIELD
        w_pt = _make_world(["poison1"], hp=500.0, count=1, artifacts=["V3_POISON_TRAIL", "V3_GROWING_FIELD"])
        w_pt.hit("poison1", w_pt.enemies[0], 0)
        self.assertGreater(w_pt.stats.get("v3.poison_trail", 0), 0)
        f0_r = w_pt.fields[0].r
        w_pt.step()
        self.assertGreater(w_pt.fields[0].r, f0_r)

        # V3_STEAM
        w_st = _make_world(["fire1"], hp=500.0, count=2, spacing=0.4, artifacts=["V3_STEAM"])
        wet_op = resolver.Op(uid="t_w", family="ApplyStatus", params={"status": "wet", "dur": 4.0}, rune="water", grade=1, depth=0, abilities=[])
        w_st.apply_status(w_st.enemies[0], wet_op, w_st.ctx_new(0))
        hp1_before = w_st.enemies[1].hp
        w_st.hit("fire1", w_st.enemies[0], 0)
        self.assertGreater(w_st.stats.get("v3.steam", 0), 0)
        self.assertLess(w_st.enemies[1].hp, hp1_before)
        self.assertTrue(w_st.enemies[1].has("burn"))

        # V3_STORM_CLOUD
        w_sc = _make_world(["wind2"], hp=500.0, count=2, spacing=0.5, artifacts=["V3_STORM_CLOUD"])
        w_sc.enemies[1].x = w_sc.enemies[0].x + 0.4
        w_sc.hit("wind2", w_sc.enemies[0], 0)
        self.assertGreater(w_sc.stats.get("v3.storm_cloud", 0), 0)
        self.assertTrue(w_sc.enemies[1].has("conductive") and w_sc.enemies[1].has("wet"))

        # V3_ECHO_ARC + V3S_FLAME_CHAIN + V3S_STORM_SEED
        w_ea = _make_world(["electric2"], hp=500.0, count=3, spacing=0.5, artifacts=["V3_ECHO_ARC", "V3S_FLAME_CHAIN", "V3S_STORM_SEED"])
        w_ea.hit("electric2", w_ea.enemies[0], 0)
        self.assertGreater(w_ea.stats.get("v3.echo_arc", 0), 0)
        self.assertGreater(w_ea.stats.get("v3.flame_chain", 0), 0)
        self.assertTrue(w_ea.enemies[1].has("burn"))

        # V3_STONE_GIANT & V3_QUEEN_BEE
        self.assertAlmostEqual(v3_mods.golem_hp_mult(_make_world(["golem1"], artifacts=["V3_STONE_GIANT"])), 1.5, places=3)
        self.assertEqual(v3_mods.hive_beetle_bonus(_make_world(["hive1"], artifacts=["V3_QUEEN_BEE"])), 2)

        # V3_ROCK_BREAKER & V3_BARE_TARGET & V3_DOCK_MASTER & V3_BRITTLE_ICE & V3S_WET_GROUND & V3S_ASH_RITE
        rb0 = _make_world(["stone2"], hp=500.0, count=1)
        rb1 = _make_world(["stone2"], hp=500.0, count=1, artifacts=["V3_ROCK_BREAKER", "V3_BARE_TARGET"])
        rb0.hit("stone2", rb0.enemies[0], 0)
        rb1.hit("stone2", rb1.enemies[0], 0)
        self.assertGreater(rb1.enemies[0].get("shred")[0]["pct"], rb0.enemies[0].get("shred")[0]["pct"])

        dm0 = _make_world(["water2"], hp=500.0, count=1)
        dm1 = _make_world(["water2"], hp=500.0, count=1, artifacts=["V3_DOCK_MASTER"])
        dm0.hit("water2", dm0.enemies[0], 0)
        dm1.hit("water2", dm1.enemies[0], 0)
        self.assertAlmostEqual(dm1.enemies[0].get("wet")[0]["left"], dm0.enemies[0].get("wet")[0]["left"] * 2.0, places=3)

        bi = _make_world(["ice3"], hp=500.0, count=1, artifacts=["V3_BRITTLE_ICE"])
        bi.enemies[0].frozen_until = bi.t + 3.0
        self.assertAlmostEqual(v3_mods.v3_hit_mult(bi, bi.enemies[0], "fire"), 2.0, places=3)
        self.assertLess(bi.enemies[0].frozen_until, bi.t)

        wg = _make_world(["electric1"], hp=500.0, count=1, artifacts=["V3S_WET_GROUND"])
        self.assertGreater(wg.stats.get("v3.wet_ground", 0), 0)
        self.assertTrue(any(f.kind == "wet_ground" for f in wg.fields))

        ar = _make_world(["fire2"], hp=50.0, count=1, artifacts=["V3S_ASH_RITE"])
        ar.hit("fire2", ar.enemies[0], 0)
        ar.enemies[0].hp = 1.0
        ar.advance(1.5, dt=0.1)
        self.assertGreater(ar.stats.get("v3.ash_rite", 0.0), 0.0)



class TestTrailCombat(unittest.TestCase):
    @staticmethod
    def op(family, params=None, slots=None, rune="electric"):
        return resolver.Op(uid="trail_" + family, family=family, params=params or {}, slots=slots or {}, rune=rune, grade=3, depth=0, abilities=[])

    def test_build_caps_cover_low_high_and_filtered_paths(self):
        import json
        bounds = json.loads((ROOT / "data/meta/progression_v1.json").read_text())["mods"]["caps"]
        for stat, (low, high) in bounds.items():
            self.assertEqual(v3_mods.BuildMods().value(stat, low - 10), low, stat)
            self.assertEqual(v3_mods.BuildMods().value(stat, high + 10), high, stat)
            mods = v3_mods.BuildMods([{"stat": stat, "kind": "set", "value": low - 1, "filter": {"rune": "ice"}}])
            self.assertEqual(mods.value(stat, high + 1, {"rune": "ice"}), low, stat)
            self.assertEqual(mods.value(stat, high + 1, {"rune": "fire"}), high, stat)

    def test_chain_range_modifier_reaches_spaced_target(self):
        gap = float(sim.BUD["chain_range_tiles"]) * 1.2
        for bonus, expected in ((0.0, 0), (0.5, 1)):
            w = _make_world(["electric3"], count=2, spacing=gap, mods=[{"stat": "chain_range", "kind": "inc", "value": bonus}])
            w.hit("electric3", w.enemies[0], 0)
            self.assertEqual(w.stats.get("prop.ChainTransfer.hit", 0), expected)

    def test_chain_and_pierce_multiplier_once_on_every_hop(self):
        for family in ("ChainTransfer", "Pierce"):
            w = _make_world(["electric1"], hp=10000.0, count=4,
                            mods=[{"stat": "v3_chain_pierce_power", "kind": "more", "value": 0.5}])
            for i, e in enumerate(w.enemies):
                e.x, e.base_speed, e.armor = 6.0 + i * 0.4, 0.0, 0.0
            damage = self.op("Damage", {"amount": 100.0, "element": "electric"})
            prop = self.op(family, {"hops": 3, "n": 3, "power": 0.5, "range": 3.0, "directional": True})
            ctx = w.ctx_new(0)
            ctx.dir = 1.0
            w.run_event([damage, prop], w.enemies[0], 6.0, ctx)
            for k in (1, 2, 3):
                self.assertAlmostEqual(10000.0 - w.enemies[k].hp, 100.0 * 0.5 ** k * 1.5)

    def test_threshold_reduction_precedes_rupture_multiplier_floor(self):
        w = _make_world(["blood1"], count=1, mods=[
            {"stat": "threshold_reduce", "kind": "flat", "value": 2},
            {"stat": "v3_rupture_threshold_mult", "kind": "more", "value": -0.25}])
        op = self.op("ThresholdCounter", {"threshold": 6, "counter_kind": "rupture", "burst": 10.0, "element": "blood"}, rune="blood")
        for i in range(3):
            w.threshold_counter(w.enemies[0], op, w.ctx_new(0))
            self.assertEqual(w.stats.get("threshold.counter", 0), int(i == 2))

    def test_ally_aura_follows_live_anchor_and_stops_on_death(self):
        w = _make_world(["hive1"], count=1)
        anchor = {"tower": 0, "x": 6.0, "left": 4.0, "alive": True}
        w.minis.append(anchor)
        w.add_aura(self.op("Aura", {"ally_only": True, "r": 1.0, "dur": 3.0, "mult": 0.5}), 6.0, w.ctx_new(0))
        anchor["x"] = 10.0
        self.assertEqual(w.aura_interval(0, 10.0), 0.5)
        self.assertEqual(w.aura_interval(0, 6.0), 1.0)
        anchor["alive"] = False
        self.assertEqual(w.aura_interval(0, 10.0), 1.0)

    def test_hive_quota_reserves_child_bodies_at_18_and_24(self):
        for occupied, beetles, expected in ((18, 2, True), (18, 3, False), (24, 1, False)):
            w = _make_world(["hive1"], artifacts=["L03"], count=1)
            w.minis = [{"tower": 0, "children": []} for _ in range(occupied)]
            op = self.op("SummonHive", {"beetles": beetles, "life": 5.0}, rune="hive")
            self.assertEqual(w.spawn_mini(op, w.enemies[0], 6.0, w.ctx_new(0)), expected)
            self.assertLessEqual(w.active_units(0), 24)

    def test_hive_bonus_follows_initial_spawn_in_time(self):
        w = _make_world(["hive1"], count=1, mods=[{"stat": "v3_hive_beetles_add", "kind": "flat", "value": 2}])
        tw = w.towers[0]
        tw.timer = 0.0
        tw.update_hive(0.01)
        self.assertIsNotNone(tw.entity)
        self.assertEqual(len(tw.beetles), int(tw.summon.params.get("initial_beetles", 1)))
        for _ in range(200):
            w.t += 0.02
            tw.update_hive(0.02)
        self.assertGreater(len(tw.beetles), int(tw.summon.params.get("initial_beetles", 1)))

    def test_nested_effective_root_mana_caps_and_cycle_guard(self):
        inside = resolver.Node("mana", 2, {"mana_hit": [resolver.Node("mana", 1)]})
        outer = resolver.Node("mana", 5, {"mana_hit": [resolver.Node("mana", 3)]}, root_replacement=resolver.Node("mana", 4, root_replacement=inside))
        actual = sorted(sim.World.mana_caps(outer))
        expected = sorted(sim.SPEC["runes"]["mana"]["grades"][str(g)]["income_cap"] for g in (1, 2, 3))
        self.assertEqual(actual, expected)
        inside.root_replacement = outer
        self.assertEqual(sim.World.mana_caps(outer), [])

    def test_legion_native_meteor_is_pending_then_single_impact(self):
        w = _make_world(["meteor1"], artifacts=["L03"], hp=10000.0, count=1)
        tw, e = w.towers[0], w.enemies[0]
        e.base_speed = 0.0
        tw.timer = 0.0
        tw.update(0.01)
        self.assertEqual(len(w.minis), 0)
        self.assertEqual(w.pending_meteors.get(0), 3)
        self.assertEqual(e.hp, 10000.0)
        w.t = float(tw.summon.params["delay"]) + 0.01
        w._step_timers(0.01)
        self.assertEqual(w.pending_meteors.get(0), 0)
        self.assertLess(e.hp, 10000.0)
        hp = e.hp
        w.t += 10.0
        w._step_timers(0.01)
        self.assertEqual(e.hp, hp)

    def test_pending_meteor_owner_cancellation(self):
        w = _make_world(["meteor1"], artifacts=["L03"], hp=10000.0, count=1)
        e = w.enemies[0]
        e.base_speed = 0.0
        w.towers[0].timer = 0.0
        w.towers[0].update(0.01)
        w.clear_mini_owner(0)
        w.t = 20.0
        w._step_timers(0.01)
        self.assertEqual(e.hp, 10000.0)

    def test_spec_currency_description_and_report_current(self):
        import subprocess
        e = sim.SPEC["economy"]
        prose = e["currencies"]["mana"]
        self.assertIn("+" + str(e["mana_per_kill"]), prose)
        self.assertIn(str(e["wave_clear_mana"]["base"]) + "+" + str(e["wave_clear_mana"]["per_wave"]) + "×dalga", prose)
        self.assertFalse(e["passive_mana"])
        self.assertIn("pasif gelir kapalı", prose)
        subprocess.run([sys.executable, str(ROOT / "tools/rune_report.py"), "--check"], check=True, cwd=ROOT, timeout=30)

if __name__ == "__main__":
    unittest.main()
