"""VN3-3a quality/odds reference tests (data/quality_v1.json + rules/python/quality.py).

Covers the TASK VN3-3a acceptance list:
  * level table rows sum to 100; 5->2 only at L5 with 2%; 2->1 at every level;
  * weights move the expected direction with level / background / quality;
  * G5 exactly 0 outside L5+biome3 and <= 0.5% inside; gambler never G5;
  * blank gambler pack gives 0 items; no duplicate item+grade in a pack;
  * same seed -> identical results; base_rarity and grade independent
    (Common G5 and Legendary G1 both possible);
plus spec price examples, the locked-Legendary leak guard and feasibility.
"""
from __future__ import annotations

import json
import random
import sys
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "rules" / "python"))

import quality  # noqa: E402

RANKS = quality.RANKS
QUALITIES = ("common", "uncommon", "rare", "epic", "legendary")
LEVELS = (1, 2, 3, 4, 5)
FIDS = quality.FORMAT_ORDER


def rune_pool():
    return [{"item_id": r} for r in ("fire", "water", "electric", "ice")]


def tower_pool(unlock_legendary=False):
    with open(REPO / "data" / "tower_bodies_v2.json", encoding="utf-8") as fh:
        bodies = json.load(fh)["bodies"]
    return [{"item_id": bid, "rarity": b["rarity"]} for bid, b in bodies.items()
            if unlock_legendary or b["rarity"] != "legendary"]


def e_rank(kind, level, bg, q, biome=1):
    p = quality.probs(kind, level, bg, q, biome=biome)
    assert p is not None
    return sum(r * pr for r, pr in enumerate(p))


class TestFormatTable(unittest.TestCase):
    def test_rows_sum_to_100(self):
        for lvl in LEVELS:
            row = quality.QUALITY["format_frequencies"][str(lvl)]
            self.assertEqual(len(row), len(FIDS))
            self.assertEqual(sum(row), 100, f"level {lvl} row sums to {sum(row)}")

    def test_5to2_only_at_l5_with_2pct(self):
        idx = FIDS.index("5to2")
        for lvl in (1, 2, 3, 4):
            self.assertEqual(quality.QUALITY["format_frequencies"][str(lvl)][idx], 0)
        self.assertEqual(quality.QUALITY["format_frequencies"]["5"][idx], 2)

    def test_2to1_at_every_level(self):
        idx = FIDS.index("2to1")
        for lvl in LEVELS:
            self.assertGreater(quality.QUALITY["format_frequencies"][str(lvl)][idx], 0)

    def test_min_levels_consistent(self):
        for f in quality.QUALITY["formats"]:
            idx = FIDS.index(f["id"])
            for lvl in LEVELS:
                freq = quality.QUALITY["format_frequencies"][str(lvl)][idx]
                if lvl < f["min_level"]:
                    self.assertEqual(freq, 0, f"{f['id']} offered below its min level")

    def test_mc_pack_format_matches_table(self):
        draws = 40000
        for lvl in LEVELS:
            rng = random.Random(1000 + lvl)
            counts = {fid: 0 for fid in FIDS}
            for _ in range(draws):
                counts[quality.pack_format(rng, lvl)["id"]] += 1
            idx52 = FIDS.index("5to2")
            if lvl < 5:
                self.assertEqual(counts["5to2"], 0)
            else:
                freq = counts["5to2"] / draws
                sigma = (0.02 * 0.98 / draws) ** 0.5
                self.assertLess(abs(freq - 0.02), 5 * sigma, f"L5 5to2 freq {freq}")
            self.assertGreater(counts["2to1"], 0)
            for fid in FIDS:
                exact = quality.QUALITY["format_frequencies"][str(lvl)][FIDS.index(fid)] / 100.0
                if exact == 0.0:
                    self.assertEqual(counts[fid], 0, f"{fid} appeared at L{lvl}")
                elif exact == 1.0:
                    self.assertEqual(counts[fid], draws, f"{fid} missing at L{lvl}")
                else:
                    sigma = (exact * (1 - exact) / draws) ** 0.5
                    self.assertLess(
                        abs(counts[fid] / draws - exact), 5 * sigma,
                        f"L{lvl} {fid}: mc {counts[fid]/draws:.4f} vs exact {exact:.4f}")


class TestWeightsDirection(unittest.TestCase):
    def test_expected_rank_rises_with_level(self):
        for kind in ("grade", "tower_base_rarity"):
            for bg in RANKS:
                for q in QUALITIES:
                    es = [e_rank(kind, lvl, bg, q) for lvl in LEVELS]
                    for a, b in zip(es, es[1:]):
                        self.assertLessEqual(a, b, f"{kind} bg={bg} q={q}: {es}")

    def test_expected_rank_rises_with_background(self):
        for kind in ("grade", "tower_base_rarity"):
            for lvl in LEVELS:
                for q in QUALITIES:
                    es = [e_rank(kind, lvl, bg, q) for bg in RANKS]
                    for a, b in zip(es, es[1:]):
                        self.assertLessEqual(a, b, f"{kind} L{lvl} q={q}: {es}")

    def test_expected_rank_rises_with_pack_quality(self):
        for kind in ("grade", "tower_base_rarity"):
            for lvl in LEVELS:
                for bg in RANKS:
                    es = [e_rank(kind, lvl, bg, q) for q in QUALITIES]
                    for a, b in zip(es, es[1:]):
                        self.assertLessEqual(a, b, f"{kind} L{lvl} bg={bg}: {es}")

    def test_pack_rarity_ignores_pack_quality(self):
        # q = 1 for the pack_rarity roll itself (no recursion).
        for lvl in LEVELS:
            for bg in RANKS:
                base = quality.weights("pack_rarity", lvl, bg, "common")
                for q in QUALITIES:
                    self.assertEqual(quality.weights("pack_rarity", lvl, bg, q), base)

    def test_probabilities_sum_to_one(self):
        for kind in quality.KINDS:
            for lvl in LEVELS:
                for bg in RANKS:
                    for q in QUALITIES:
                        p = quality.probs(kind, lvl, bg, q, biome=3)
                        self.assertAlmostEqual(sum(p), 1.0, places=9)
                        self.assertTrue(all(x >= 0.0 for x in p))

    def test_formula_transcription_by_hand(self):
        # grade, L3, rare bg, uncommon quality, biome=1: rank 4 is gated to 0.
        w = quality.weights("grade", 3, "rare", "uncommon")
        q = 1.12
        expected = [
            89.00 * 1.00 * 1.00 * q ** 0,
            9.50 * 1.20 * (1 + 0.08 * 2 * 1) * q ** 1,
            1.30 * 1.70 * (1 + 0.08 * 2 * 2) * q ** 2,
            0.19 * 2.40 * (1 + 0.08 * 2 * 3) * q ** 3,
            0.0,
        ]
        for got, exp in zip(w, expected):
            self.assertAlmostEqual(got, exp, places=9)
        # tower_base_rarity has no extra gates: full 5-rank hand check.
        w2 = quality.weights("tower_base_rarity", 2, "epic", "rare", biome=1)
        q2 = 1.27
        expected2 = [
            55.00 * 1.00 * 1.00 * q2 ** 0,
            28.00 * 1.40 * (1 + 0.08 * 1 * 1) * q2 ** 1,
            12.00 * 2.20 * (1 + 0.08 * 1 * 2) * q2 ** 2,
            4.50 * 4.00 * (1 + 0.08 * 1 * 3) * q2 ** 3,
            0.50 * 9.00 * (1 + 0.08 * 1 * 4) * q2 ** 4,
        ]
        for got, exp in zip(w2, expected2):
            self.assertAlmostEqual(got, exp, places=9)

    def test_empty_eligible_is_no_offer(self):
        mask = (False, False, False, False, False)
        self.assertIsNone(quality.probs("grade", 3, "rare", "rare", eligible=mask))
        rng = random.Random(3)
        self.assertIsNone(quality.roll_quality(rng, "grade", 3, "rare", "rare", eligible=mask))
        self.assertIsNone(quality.open_pack(
            rng, "rune", "2to1", 3, "rare", rune_pool(), eligible=mask))
        # ...and no rank is force-promoted when only one rank is eligible.
        p = quality.probs("grade", 3, "rare", "rare", eligible=(True, False, False, False, False))
        self.assertAlmostEqual(p[0], 1.0)


class TestG5(unittest.TestCase):
    def test_g5_zero_outside_l5_biome3(self):
        for lvl in LEVELS:
            for biome in (1, 2, 3, 4):
                for bg in RANKS:
                    for q in QUALITIES:
                        p = quality.probs("grade", lvl, bg, q, biome=biome)
                        if lvl >= 5 and biome >= 3:
                            continue
                        self.assertEqual(p[4], 0.0, f"L{lvl} biome{biome} bg={bg} q={q}")

    def test_g5_capped_inside(self):
        cap = quality.QUALITY["g5"]["cap_per_offer"]
        hit_cap = False
        for biome in (3, 4):
            for bg in RANKS:
                for q in QUALITIES:
                    p = quality.probs("grade", 5, bg, q, biome=biome)
                    self.assertLessEqual(p[4], cap + 1e-12, f"bg={bg} q={q} p5={p[4]}")
                    self.assertAlmostEqual(sum(p), 1.0, places=9)
                    if abs(p[4] - cap) < 1e-12:
                        hit_cap = True
        self.assertTrue(hit_cap, "no combo reached the 0.5% G5 cap")

    def test_g5_mc_frequency_l5_biome3(self):
        draws = 200000 // 5  # 5 combos sampled below keep this fast
        for bg, q in (("legendary", "legendary"), ("epic", "legendary"),
                      ("common", "common"), ("legendary", "common"), ("rare", "epic")):
            rng = random.Random(7)
            p = quality.probs("grade", 5, bg, q, biome=3)
            hits = sum(1 for _ in range(draws)
                       if quality.roll_quality(rng, "grade", 5, bg, q, biome=3) == 4)
            freq = hits / draws
            sigma = (max(p[4], 1e-9) * (1 - p[4]) / draws) ** 0.5
            self.assertLessEqual(freq, p[4] + 5 * sigma,
                                 f"bg={bg} q={q}: mc {freq} > exact {p[4]}")


class TestGambler(unittest.TestCase):
    def test_gambler_never_g5(self):
        for lvl in LEVELS:
            for biome in (1, 2, 3, 4):
                for bg in RANKS:
                    for q in QUALITIES:
                        p = quality.probs("grade", lvl, bg, q, biome=biome, gambler=True)
                        self.assertEqual(p[4], 0.0, f"L{lvl} b{biome} bg={bg} q={q}")
        rng = random.Random(11)
        for _ in range(300):
            res = quality.open_pack(rng, "rune", "5to1", 5, "legendary", rune_pool(),
                                    pack_quality="legendary", biome=3, gambler=True)
            for cand in res:
                self.assertLess(cand["grade"], 5)

    def test_gambler_g4_gate(self):
        gates = quality.QUALITY["gambler_grade_gates"]
        for lvl in LEVELS:
            for biome in (1, 2, 3, 4):
                for bg in RANKS:
                    p = quality.probs("grade", lvl, bg, "rare", biome=biome, gambler=True)
                    allowed = lvl >= gates["g4_min_level"] and biome >= gates["g4_min_biome"]
                    if allowed:
                        self.assertGreater(p[3], 0.0)
                    else:
                        self.assertEqual(p[3], 0.0)

    def test_blank_gambler_pack_gives_zero_items(self):
        blanks = 0
        for seed in range(64):
            res = quality.open_pack(random.Random(seed), "rune", "2to1", 1, "common",
                                    rune_pool(), gambler=True)
            if res == []:
                blanks += 1
                self.assertEqual(len(res), 0)
            else:
                self.assertEqual(len(res), 2)  # N candidates, never fewer
        self.assertGreater(blanks, 0, "no blank pack in 64 seeds (blank rate is 30%)")

    def test_single_die_blank_gives_zero_items(self):
        blanks = 0
        for seed in range(64):
            res = quality.open_single_die(random.Random(seed), "tower", 1, "common",
                                          tower_pool())
            if res == []:
                blanks += 1
                self.assertEqual(len(res), 0)
            else:
                self.assertEqual(len(res), 1)
        self.assertGreater(blanks, 0, "no blank single die in 64 seeds (45% blank)")

    def test_gambler_blank_matches_table_rate(self):
        opens = 20000
        rng = random.Random(13)
        blanks = sum(1 for _ in range(opens)
                     if quality.open_pack(rng, "rune", "3to1", 2, "common", rune_pool(),
                                          biome=1, gambler=True) == [])
        exact = quality.QUALITY["gambler"]["blank_chance"]["3"]
        sigma = (exact * (1 - exact) / opens) ** 0.5
        self.assertLess(abs(blanks / opens - exact), 5 * sigma)


class TestOpenPack(unittest.TestCase):
    def test_no_duplicate_item_grade(self):
        rng = random.Random(17)
        for kind, pool in (("rune", rune_pool()), ("tower", tower_pool())):
            for fid in FIDS:
                fmt = quality.get_format(fid)
                for gambler in (False, True):
                    for _ in range(40):
                        res = quality.open_pack(
                            rng, kind, fmt, fmt["min_level"], "legendary", pool,
                            pack_quality="epic", biome=3, gambler=gambler)
                        self.assertNotEqual(res, None)
                        if res == []:
                            continue
                        self.assertEqual(len(res), fmt["n"])
                        keys = [(c["item_id"], c["grade"]) for c in res]
                        self.assertEqual(len(keys), len(set(keys)),
                                         f"{kind} {fid} duplicates: {keys}")

    def test_locked_legendary_never_appears(self):
        rng = random.Random(19)
        pool = tower_pool(unlock_legendary=False)
        for _ in range(2000):
            res = quality.open_pack(rng, "tower", "5to2", 5, "legendary", pool,
                                    pack_quality="legendary", biome=3)
            for cand in res:
                self.assertNotEqual(cand["rarity"], "legendary",
                                     "locked Legendary body leaked into a pack")

    def test_infeasible_format_returns_none(self):
        # 2 runes x only-G1 = 2 unique combos < N=3 -> format not offered.
        small_runes = [{"item_id": "fire"}, {"item_id": "water"}]
        only_g1 = (True, False, False, False, False)
        rng = random.Random(23)
        self.assertIsNone(quality.open_pack(rng, "rune", "3to1", 3, "rare",
                                             small_runes, eligible=only_g1))
        # 1 body x only-G1 = 1 combo < N=2.
        small_towers = [{"item_id": "sentinel", "rarity": "common"}]
        self.assertIsNone(quality.open_pack(rng, "tower", "2to1", 3, "rare",
                                            small_towers, eligible=only_g1))

    def test_exact_fit_pool_succeeds(self):
        # 2 runes x only-G1 = 2 combos = N -> both candidates distinct G1s.
        small_runes = [{"item_id": "fire"}, {"item_id": "water"}]
        only_g1 = (True, False, False, False, False)
        rng = random.Random(29)
        for _ in range(50):
            res = quality.open_pack(rng, "rune", "2to1", 1, "common",
                                    small_runes, eligible=only_g1)
            self.assertIsNotNone(res)
            self.assertEqual(sorted(c["item_id"] for c in res), ["fire", "water"])
            self.assertTrue(all(c["grade"] == 1 for c in res))

    def test_normal_pack_never_blank(self):
        rng = random.Random(31)
        for _ in range(1000):
            res = quality.open_pack(rng, "rune", "3to2", 3, "rare", rune_pool())
            self.assertNotEqual(res, [])   # blank is a gambler-only event
            self.assertEqual(len(res), 3)

    def test_empty_pool_returns_none(self):
        rng = random.Random(37)
        self.assertIsNone(quality.open_pack(rng, "rune", "2to1", 1, "common", []))
        self.assertIsNone(quality.open_pack(rng, "tower", "2to1", 1, "common", []))


class TestDeterminism(unittest.TestCase):
    def test_same_seed_identical_results(self):
        def workload(seed):
            rng = random.Random(seed)
            out = []
            for _ in range(300):
                out.append(quality.roll_quality(rng, "grade", 5, "legendary",
                                                 "legendary", biome=3))
            for lvl in LEVELS:
                for _ in range(60):
                    out.append(quality.pack_format(rng, lvl)["id"])
            for _ in range(40):
                out.append(quality.open_pack(rng, "tower", "4to2", 4, "rare",
                                             tower_pool(), pack_quality="rare"))
            for _ in range(40):
                out.append(quality.open_pack(rng, "rune", "2to1", 1, "common",
                                             rune_pool(), biome=1, gambler=True))
            for _ in range(20):
                out.append(quality.open_single_die(rng, "rune", 5, "legendary",
                                                    rune_pool()))
            return out

        self.assertEqual(workload(7), workload(7))
        self.assertNotEqual(workload(7), workload(8))


class TestIndependence(unittest.TestCase):
    def test_exact_marginals_allow_both_corners(self):
        # Common-class body and G5 grade are both reachable at L5+biome3.
        p_rar = quality.probs("tower_base_rarity", 5, "legendary", "common", biome=3)
        p_gr = quality.probs("grade", 5, "legendary", "legendary", biome=3)
        self.assertGreater(p_rar[0], 0.0)               # Common body possible
        self.assertGreater(p_gr[4], 0.0)                # G5 possible (capped)
        self.assertGreater(p_rar[4], 0.0)               # Legendary body possible
        self.assertGreater(p_gr[0], 0.0)                # G1 possible

    def test_common_g5_and_legendary_g1_both_observed(self):
        pool = tower_pool(unlock_legendary=True)
        rng = random.Random(1234)
        common_g5 = legendary_g1 = 0
        packs = 6000
        for _ in range(packs):
            res = quality.open_pack(rng, "tower", "2to1", 5, "legendary", pool,
                                    pack_quality="legendary", biome=3)
            self.assertNotEqual(res, None)
            for cand in res:
                if cand["rarity"] == "common" and cand["grade"] == 5:
                    common_g5 += 1
                if cand["rarity"] == "legendary" and cand["grade"] == 1:
                    legendary_g1 += 1
        self.assertGreaterEqual(common_g5, 1,
                                f"Common G5 never drawn in {packs} packs")
        self.assertGreaterEqual(legendary_g1, 1,
                                f"Legendary G1 never drawn in {packs} packs")


class TestPrices(unittest.TestCase):
    def test_spec_examples(self):
        self.assertEqual(quality.price_pack("rune", "2to1", "common"), 66)
        self.assertEqual(quality.price_pack("tower", "2to1", "common"), 132)
        self.assertEqual(quality.price_pack("artifact", "2to1", "common"), 264)
        self.assertEqual(quality.price_pack("rune", "5to2", "epic"), 490)
        self.assertEqual(quality.price_pack("tower", "5to2", "epic"), 980)
        self.assertEqual(quality.price_pack_gambler("rune", "2to1", "common"), 57)
        self.assertEqual(quality.price_pack_gambler("tower", "2to1", "common"), 113)
        self.assertEqual(quality.price_single("rune", 0), 60)              # G1 rune
        self.assertEqual(quality.price_single("tower", 0, "common"), 100)  # G1 Sentinel
        self.assertEqual(quality.price_single("tower", 0, "legendary"), 375)  # G1 Executioner
        self.assertEqual(quality.price_single("tower", 2, "rare"), 561)    # G3 Ricochet
        self.assertEqual(quality.gambler_single_die("rune")["price"], 45)
        self.assertEqual(quality.gambler_single_die("tower")["price"], 75)

    def test_single_price_ladders(self):
        self.assertEqual([quality.price_single("rune", r) for r in range(5)],
                         [60, 111, 204, 384, 720])
        self.assertEqual([quality.price_single("tower", r, "common") for r in range(5)],
                         [100, 185, 340, 640, 1200])
        self.assertEqual([quality.price_single("tower", r, "uncommon") for r in range(5)],
                         [125, 232, 425, 800, 1500])  # ceil(100*1.25*grade_mult)
        # Artifacts: no grade multiplier (spec: artifact grade not assumed).
        for r in range(5):
            self.assertEqual(quality.price_single("artifact", r), 240)
        # markup is a plain multiplier on the raw price.
        self.assertEqual(quality.price_single("rune", 1, markup=1.15), 128)  # ceil(111*1.15)

    def test_price_validation(self):
        with self.assertRaises(ValueError):
            quality.price_single("rune", 5)          # rank out of 0..4
        with self.assertRaises(ValueError):
            quality.price_single("tower", 0)          # tower needs body_rarity
        with self.assertRaises(ValueError):
            quality.price_single("rune", 0, body_rarity="common")

    def test_pick_best_k_keeps_most_valuable(self):
        cands = [
            {"kind": "rune", "item_id": "fire", "grade": 1},
            {"kind": "rune", "item_id": "water", "grade": 3},
            {"kind": "tower", "item_id": "sentinel", "rarity": "common", "grade": 2},
        ]
        keep = quality.pick_best_k(cands, 2)
        self.assertEqual([c["item_id"] for c in keep], ["water", "sentinel"])
        self.assertEqual(quality.pack_keep_value(cands, 2), 204 + 185)


if __name__ == "__main__":
    unittest.main(verbosity=2)
