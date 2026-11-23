#!/usr/bin/env python3
"""RuneCraft VN3 — Monte Carlo odds & economy report (merchant spec §2-§6).

Usage (from the repo root, or from the parent of a copy named repo/):

    python3 tools/vn3/odds_mc.py --samples 100000 --seed 1 \
        --out repo/docs/research/vn3_odds/REPORT.md

Writes the markdown report plus a REPORT.json next to it; a leading "repo/"
component in --out is anchored at the repo root derived from this script's
location, so the example command works from any cwd. All output stays inside
the repo. Pure Python 3 standard library; one random.Random(seed) flows
through every phase in a fixed order, so a seed fully determines the output.

Placeholder item pool: 4 open runes (fire/water/electric/ice) and the bodies
of data/tower_bodies_v2.json, with the Legendary body locked unless
--unlock-legendary. Item value for EV accounting = its single-sale price; the
player model keeps the K most valuable candidates of a pack.

--samples drives the per-phase draw budgets (documented in the report):
    quality tables   375 combos x max(1200, samples//375) draws
    G5 focus        25 combos  x max(15000, samples//25) draws
    format tables   5 levels   x max(20000, samples//5) draws
    normal pack EV  160 scen.  x max(10000, samples//160) opens
    gambler packs   28 scen.   x max(10000, samples//28) opens
    single die      4 scen.   x max(25000, samples//4) bets
"""
from __future__ import annotations

import argparse
import json
import math
import random
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "rules" / "python"))

import quality  # noqa: E402  (repo rules path inserted above)

RUNES = ("fire", "water", "electric", "ice")
QUALITIES = ("common", "uncommon", "rare", "epic", "legendary")
BGS = quality.RANKS
LEVELS = (1, 2, 3, 4, 5)
SWEEP_BIOMES = (1, 2, 3, 4)
KINDS_ALL = quality.KINDS
# (key, level mode, biome, bg) — the EV contexts; bg is fixed to common and
# documented as an ambiguity resolution (the spec fixes no EV context).
CONTEXTS = (
    ("A_min_level", "min_level", 1),
    ("B_l5_biome3", 5, 3),
)
GAMBLER_FORMATS = tuple(quality.QUALITY["gambler"]["formats"])


# ------------------------------------------------------------------- setup

def parse_args(argv=None):
    ap = argparse.ArgumentParser(
        description="RuneCraft VN3 Monte Carlo odds & economy report",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__.split("Usage")[1].split("Placeholder")[0] if __doc__ else None)
    ap.add_argument("--samples", type=int, default=100000,
                    help="base draw budget (default 100000)")
    ap.add_argument("--seed", type=int, default=1,
                    help="random.Random seed (default 1)")
    ap.add_argument("--out", default=None,
                    help="report path; default <repo>/docs/research/vn3_odds/REPORT.md; "
                         "a leading repo/ component is anchored at the repo root")
    ap.add_argument("--unlock-legendary", action="store_true",
                    help="include the Legendary body (executioner) in the tower pool")
    return ap.parse_args(argv)


def resolve_out(out_arg: str | None) -> Path:
    if out_arg is None:
        return REPO_ROOT / "docs" / "research" / "vn3_odds" / "REPORT.md"
    p = Path(out_arg)
    if p.is_absolute():
        return p
    if p.parts and p.parts[0] == "repo":
        return REPO_ROOT.joinpath(*p.parts[1:])
    return Path.cwd() / p


def derive_budgets(samples: int) -> dict:
    return {
        "quality_draws_per_combo": max(1200, samples // 375),
        "g5_draws_per_combo": max(15000, samples // 25),
        "format_draws_per_level": max(20000, samples // 5),
        "pack_opens_per_scenario": max(10000, samples // 160),
        "gambler_opens_per_scenario": max(10000, samples // 28),
        "single_die_draws": max(25000, samples // 4),
    }


def build_pools(unlock_legendary: bool):
    with open(REPO_ROOT / "data" / "tower_bodies_v2.json", encoding="utf-8") as fh:
        bodies = json.load(fh)["bodies"]
    rune_pool = [{"item_id": r} for r in RUNES]
    tower_pool = [{"item_id": bid, "rarity": b["rarity"]} for bid, b in bodies.items()
                  if unlock_legendary or b["rarity"] != "legendary"]
    return rune_pool, tower_pool


# ------------------------------------------------------------------ phases

def build_exact_quality():
    """Exact probability tables at biome=1 for every kind x level x bg x quality."""
    out = {}
    for kind in KINDS_ALL:
        rows = []
        for level in LEVELS:
            for bg in BGS:
                for q in QUALITIES:
                    rows.append({"level": level, "bg": bg, "quality": q,
                                 "p": quality.probs(kind, level, bg, q, biome=1)})
        out[kind] = {"biome": 1, "rows": rows}
    return out


def run_mc_quality(rng, draws):
    """Empirical rank frequencies for every table combo (validation of the
    reference roll path; the exact tables above carry the rare-tail precision)."""
    out = {}
    for kind in KINDS_ALL:
        rows = []
        for level in LEVELS:
            for bg in BGS:
                for q in QUALITIES:
                    counts = [0] * 5
                    for _ in range(draws):
                        counts[quality.roll_quality(rng, kind, level, bg, q, biome=1)] += 1
                    p = quality.probs(kind, level, bg, q, biome=1)
                    rows.append({"level": level, "bg": bg, "quality": q,
                                 "exact": p, "counts": counts,
                                 "freq": [c / draws for c in counts]})
        out[kind] = {"draws_per_combo": draws, "rows": rows}
    return out


def build_g5_sweep():
    """Exact G5 gate check over levels x biomes; max over bg x quality."""
    cap = quality.CAP_PER_OFFER
    cells = []
    for biome in SWEEP_BIOMES:
        for level in LEVELS:
            allowed = level >= quality.QUALITY["g5"]["level"] and biome >= quality.QUALITY["g5"]["biome"]
            max_capped = max_uncapped = 0.0
            cap_active = False
            for bg in BGS:
                for q in QUALITIES:
                    w = quality.weights("grade", level, bg, q, biome=biome)
                    tot = sum(w)
                    unc = (w[4] / tot) if (tot > 0 and w[4] > 0) else 0.0
                    max_uncapped = max(max_uncapped, unc)
                    if allowed:
                        p = quality.probs("grade", level, bg, q, biome=biome)
                        max_capped = max(max_capped, p[4])
                        cap_active = cap_active or unc > cap
            cells.append({"level": level, "biome": biome, "allowed": allowed,
                          "max_p_g5_capped": max_capped,
                          "max_p_g5_uncapped": max_uncapped,
                          "cap_active": cap_active})
    return {"cap_per_offer": cap, "cells": cells}


def run_mc_g5(rng, draws):
    """Focused MC at L5 + biome3 (the only place G5 can occur), per bg x quality."""
    rows = []
    for bg in BGS:
        for q in QUALITIES:
            counts = [0] * 5
            for _ in range(draws):
                counts[quality.roll_quality(rng, "grade", 5, bg, q, biome=3)] += 1
            rows.append({"level": 5, "biome": 3, "bg": bg, "quality": q,
                         "exact": quality.probs("grade", 5, bg, q, biome=3),
                         "counts": counts,
                         "freq": [c / draws for c in counts]})
    return {"draws_per_combo": draws, "rows": rows}


def run_format_mc(rng, draws):
    mc = {}
    for level in LEVELS:
        counts = {fid: 0 for fid in quality.FORMAT_ORDER}
        for _ in range(draws):
            counts[quality.pack_format(rng, level)["id"]] += 1
        mc[level] = {"draws": draws, "counts": counts,
                     "freq": {fid: counts[fid] / draws for fid in quality.FORMAT_ORDER}}
    return mc


def build_price_tables():
    single = {
        "rune": [quality.price_single("rune", r) for r in range(5)],
        "tower": {rar: [quality.price_single("tower", r, body_rarity=rar) for r in range(5)]
                  for rar in BGS},
        "artifact": [quality.price_single("artifact", r) for r in range(5)],
    }
    pack = {}
    for kind in ("rune", "tower", "artifact"):
        pack[kind] = {f["id"]: {q: quality.price_pack(kind, f, q) for q in QUALITIES}
                      for f in quality.QUALITY["formats"]}
    gambler = {}
    for kind in ("rune", "tower"):
        gambler[kind] = {fid: {q: quality.price_pack_gambler(kind, fid, q) for q in QUALITIES}
                         for fid in GAMBLER_FORMATS}
    die = {kind: quality.gambler_single_die(kind) for kind in ("rune", "tower")}
    return {"single": single, "pack": pack, "gambler_pack": gambler, "single_die": die}


def check_spec_examples(prices):
    pack, gp = prices["pack"], prices["gambler_pack"]
    cases = [
        ("price_pack rune 2to1 common (spec §4)", 66, pack["rune"]["2to1"]["common"]),
        ("price_pack tower 2to1 common (spec §4)", 132, pack["tower"]["2to1"]["common"]),
        ("price_pack artifact 2to1 common (spec §4)", 264, pack["artifact"]["2to1"]["common"]),
        ("price_pack rune 5to2 epic (spec §4)", 490, pack["rune"]["5to2"]["epic"]),
        ("price_pack tower 5to2 epic (spec §4)", 980, pack["tower"]["5to2"]["epic"]),
        ("price_pack_gambler rune 2to1 common (spec §6)", 57, gp["rune"]["2to1"]["common"]),
        ("price_pack_gambler tower 2to1 common (spec §6)", 113, gp["tower"]["2to1"]["common"]),
        ("price_single rune G1 (spec §4)", 60, prices["single"]["rune"][0]),
        ("price_single tower G1 common (spec §4)", 100, prices["single"]["tower"]["common"][0]),
        ("price_single tower G1 legendary (spec §4)", 375, prices["single"]["tower"]["legendary"][0]),
        ("price_single tower G3 rare (spec §4)", 561, prices["single"]["tower"]["rare"][2]),
    ]
    return [{"name": n, "expected": e, "computed": c, "ok": e == c} for n, e, c in cases]


def run_pack_ev(rng, opens, rune_pool, tower_pool):
    """EV per stone for every kind x format x quality in both contexts.

    Player model: keep the K most valuable candidates; item value = single
    price. A scenario returning None (infeasible format) is a bug with these
    pools and aborts the tool.
    """
    contexts = {}
    for ckey, clevel, cbiome in CONTEXTS:
        table = {}
        for kind, pool in (("rune", rune_pool), ("tower", tower_pool)):
            rows = {}
            for f in quality.QUALITY["formats"]:
                level = f["min_level"] if clevel == "min_level" else clevel
                per_q = {}
                for q in QUALITIES:
                    price = quality.price_pack(kind, f, q)
                    total_value = 0.0
                    for i in range(opens):
                        res = quality.open_pack(rng, kind, f, level, "common", pool,
                                                pack_quality=q, biome=cbiome)
                        if res is None:
                            raise RuntimeError(
                                f"infeasible pack scenario {kind} {f['id']} L{level} "
                                f"biome{cbiome} q={q} — pool cannot fill N")
                        total_value += quality.pack_keep_value(res, f["k"])
                    per_q[q] = {
                        "level": level, "biome": cbiome, "bg": "common",
                        "price": price, "opens": opens,
                        "mean_keep_value": total_value / opens,
                        "ev_per_stone": total_value / (opens * price),
                    }
                rows[f["id"]] = per_q
            table[kind] = rows
        contexts[ckey] = table

    # bg sensitivity: 2->1 common quality at L5+biome3 for every background.
    f = quality.get_format("2to1")
    sweep = {}
    for kind, pool in (("rune", rune_pool), ("tower", tower_pool)):
        per_bg = {}
        for bg in BGS:
            price = quality.price_pack(kind, f, "common")
            tv = 0.0
            for _ in range(opens):
                res = quality.open_pack(rng, kind, f, 5, bg, pool,
                                        pack_quality="common", biome=3)
                tv += quality.pack_keep_value(res, f["k"])
            per_bg[bg] = {"price": price, "opens": opens,
                          "ev_per_stone": tv / (opens * price)}
        sweep[kind] = per_bg
    return contexts, sweep


def run_gambler(rng, opens, die_draws, rune_pool, tower_pool):
    """Gambler packs (quality common) and single-die bets in both contexts.

    Reported per scenario: blank rate, EV/stone, mean stones lost per stone
    spent, jackpot rates conditional on a non-blank pack (kept item grade G3/G4
    for runes+towers; kept Epic/Legendary body for towers). 5->2 is only
    simulated at L5 (its min level).
    """
    contexts = {}
    for ckey, clevel, cbiome in CONTEXTS:
        packs = {}
        for kind, pool in (("rune", rune_pool), ("tower", tower_pool)):
            rows = {}
            for fid in GAMBLER_FORMATS:
                f = quality.get_format(fid)
                level = f["min_level"] if clevel == "min_level" else clevel
                price = quality.price_pack_gambler(kind, f, "common")
                expected_blank = quality.QUALITY["gambler"]["blank_chance"][str(f["n"])]
                blanks = nonblank = grade_j = body_j = 0
                tv = 0.0
                for _ in range(opens):
                    res = quality.open_pack(rng, kind, f, level, "common", pool,
                                            pack_quality="common", biome=cbiome,
                                            gambler=True)
                    if res == []:
                        blanks += 1
                        continue
                    nonblank += 1
                    keep = quality.pick_best_k(res, f["k"])
                    tv += sum(quality.item_price(c) for c in keep)
                    if any(c["grade"] >= 3 for c in keep):
                        grade_j += 1
                    if kind == "tower" and any(quality.RANK_INDEX[c["rarity"]] >= 3 for c in keep):
                        body_j += 1
                rows[fid] = {
                    "n": f["n"], "k": f["k"], "level": level, "biome": cbiome,
                    "bg": "common", "quality": "common", "price": price,
                    "opens": opens, "blank_rate": blanks / opens,
                    "expected_blank": expected_blank,
                    "mean_keep_value_nonblank": tv / nonblank if nonblank else None,
                    "ev_per_stone": tv / (opens * price),
                    "stones_lost_per_stone": 1.0 - tv / (opens * price),
                    "jackpot_grade_rate_nonblank": grade_j / nonblank if nonblank else None,
                    "jackpot_body_rate_nonblank": (body_j / nonblank
                                                   if (kind == "tower" and nonblank) else None),
                }
            packs[kind] = rows

        die = {}
        for kind, pool in (("rune", rune_pool), ("tower", tower_pool)):
            level = 1 if clevel == "min_level" else clevel
            dd = quality.gambler_single_die(kind)
            blanks = nonblank = grade_j = body_j = 0
            tv = 0.0
            for _ in range(die_draws):
                res = quality.open_single_die(rng, kind, level, "common", pool,
                                              pack_quality="common", biome=cbiome)
                if res == []:
                    blanks += 1
                    continue
                nonblank += 1
                tv += quality.item_price(res[0])
                if res[0]["grade"] >= 3:
                    grade_j += 1
                if kind == "tower" and quality.RANK_INDEX[res[0]["rarity"]] >= 3:
                    body_j += 1
            price = dd["price"]
            die[kind] = {
                "level": level, "biome": cbiome, "bg": "common", "quality": "common",
                "price": price, "opens": die_draws,
                "blank_rate": blanks / die_draws, "expected_blank": dd["blank"],
                "mean_keep_value_nonblank": tv / nonblank if nonblank else None,
                "ev_per_stone": tv / (die_draws * price),
                "stones_lost_per_stone": 1.0 - tv / (die_draws * price),
                "jackpot_grade_rate_nonblank": grade_j / nonblank if nonblank else None,
                "jackpot_body_rate_nonblank": (body_j / nonblank
                                               if (kind == "tower" and nonblank) else None),
            }
        contexts[ckey] = {"packs": packs, "single_die": die}
    return contexts


# ------------------------------------------------------------------ checks

def build_checks(exact_quality, mc_quality, g5_sweep, prices, examples,
                 pack_ev, bg_sweep, gambler, formats_mc):
    freqs = quality.QUALITY["format_frequencies"]
    checks = {
        "level_rows_sum_100": all(sum(freqs[str(l)]) == 100 for l in LEVELS),
        "format_min_levels_consistent": all(
            freqs[str(l)][quality.FORMAT_ORDER.index(f["id"])] == 0
            for f in quality.QUALITY["formats"] for l in LEVELS if l < f["min_level"]),
        "spec_examples_ok": all(x["ok"] for x in examples),
    }

    # G5: exactly zero outside L5+biome3, capped at 0.5% inside; gambler zero.
    cap = quality.CAP_PER_OFFER
    zero_outside = True
    cap_ok = True
    for cell in g5_sweep["cells"]:
        if cell["allowed"]:
            cap_ok = cap_ok and cell["max_p_g5_capped"] <= cap + 1e-12
        else:
            zero_outside = zero_outside and cell["max_p_g5_capped"] == 0.0 \
                and cell["max_p_g5_uncapped"] == 0.0
    gambler_zero = True
    for lvl in LEVELS:
        for biome in SWEEP_BIOMES:
            for bg in BGS:
                for q in QUALITIES:
                    p = quality.probs("grade", lvl, bg, q, biome=biome, gambler=True)
                    if p[4] != 0.0:
                        gambler_zero = False
    checks["g5_zero_outside"] = zero_outside
    checks["g5_cap_inside_max"] = max(c["max_p_g5_capped"] for c in g5_sweep["cells"])
    checks["g5_cap_ok"] = cap_ok
    checks["gambler_g5_zero"] = gambler_zero

    # MC quality validation: 5-sigma on every rank; exact-0 ranks must not appear.
    mc_ok = True
    worst = {"kind": None, "level": None, "bg": None, "quality": None,
             "rank": None, "z": 0.0}
    for kind, block in mc_quality.items():
        draws = block["draws_per_combo"]
        for row in block["rows"]:
            for r in range(5):
                exact, freq = row["exact"][r], row["freq"][r]
                if exact == 0.0:
                    if row["counts"][r] != 0:
                        mc_ok = False
                    continue
                sigma = math.sqrt(exact * (1 - exact) / draws)
                z = abs(freq - exact) / sigma if sigma > 0 else 0.0
                if z > 5.0:
                    mc_ok = False
                if z > worst["z"]:
                    worst.update({"kind": kind, "level": row["level"], "bg": row["bg"],
                                  "quality": row["quality"], "rank": r, "z": round(z, 2)})
    checks["mc_quality_consistent_5sigma"] = mc_ok
    checks["mc_quality_worst_z"] = worst

    # Blank rates within 4 sigma of the table.
    blank_ok = True
    blank_worst = 0.0
    for ckey in ("A_min_level", "B_l5_biome3"):
        for kind in ("rune", "tower"):
            for fid, row in gambler[ckey]["packs"][kind].items():
                p = row["expected_blank"]
                sigma = math.sqrt(p * (1 - p) / row["opens"])
                dev = abs(row["blank_rate"] - p)
                if dev > 4 * sigma:
                    blank_ok = False
                blank_worst = max(blank_worst, dev / sigma if sigma else 0.0)
            for kind, row in gambler[ckey]["single_die"].items():
                p = row["expected_blank"]
                sigma = math.sqrt(p * (1 - p) / row["opens"])
                if abs(row["blank_rate"] - p) > 4 * sigma:
                    blank_ok = False
    checks["blank_rates_within_4sigma"] = blank_ok
    checks["blank_worst_z"] = round(blank_worst, 2)

    # Format MC within 5 sigma where exact > 0.
    fmt_ok = True
    for lvl in LEVELS:
        draws = formats_mc[lvl]["draws"]
        for fid in quality.FORMAT_ORDER:
            exact = freqs[str(lvl)][quality.FORMAT_ORDER.index(fid)] / 100.0
            got = formats_mc[lvl]["freq"][fid]
            if exact == 0.0:
                fmt_ok = fmt_ok and got == 0.0
            elif exact < 1.0:
                sigma = math.sqrt(exact * (1 - exact) / draws)
                fmt_ok = fmt_ok and abs(got - exact) <= 5 * sigma
    checks["format_mc_consistent_5sigma"] = fmt_ok

    # Gambler economy: is the house edge positive everywhere?
    evs = []
    for ckey in ("A_min_level", "B_l5_biome3"):
        for kind in ("rune", "tower"):
            for fid, row in gambler[ckey]["packs"][kind].items():
                evs.append((row["ev_per_stone"], ckey, kind, fid))
            for kind, row in gambler[ckey]["single_die"].items():
                evs.append((row["ev_per_stone"], ckey, kind, "single_die"))
    ev_max, ev_max_ctx, ev_max_kind, ev_max_what = max(evs)
    checks["gambler_ev_below_one"] = ev_max < 1.0
    checks["gambler_ev_max"] = ev_max
    checks["gambler_ev_max_scenario"] = {
        "context": ev_max_ctx, "kind": ev_max_kind, "offer": ev_max_what}
    return checks


def build_headline(exact_quality, g5_sweep, mc_g5, pack_ev, gambler, checks,
                   runtime, timings):
    # Normal-pack EV ranges at common and legendary quality, per context.
    ev_common, ev_legend = {}, {}
    for ckey in ("A_min_level", "B_l5_biome3"):
        vals_c, vals_l = [], []
        for kind in ("rune", "tower"):
            for fid, per_q in pack_ev[ckey][kind].items():
                vals_c.append((per_q["common"]["ev_per_stone"], kind, fid))
                vals_l.append((per_q["legendary"]["ev_per_stone"], kind, fid))
        ev_common[ckey] = {"min": min(vals_c), "max": max(vals_c)}
        ev_legend[ckey] = {"min": min(vals_l), "max": max(vals_l)}
    g5_allowed = [c for c in g5_sweep["cells"] if c["allowed"]]
    g5_mc_max = max(row["freq"][4] for row in mc_g5["rows"])
    headline = {
        "g5_exact_max_inside": max(c["max_p_g5_capped"] for c in g5_allowed),
        "g5_cap_active_cells": sum(1 for c in g5_allowed if c["cap_active"]),
        "g5_mc_max_inside": g5_mc_max,
        "pack_ev_common": ev_common,
        "pack_ev_legendary": ev_legend,
        "gambler_ev_max": checks["gambler_ev_max"],
        "runtime_sec": round(runtime, 1),
        "timings_sec": {k: round(v, 2) for k, v in timings.items()},
    }
    return headline


# --------------------------------------------------------------- rendering

def pct(x, nd=4):
    return f"{100 * x:.{nd}f}%"


def md_table(headers, rows):
    out = ["| " + " | ".join(headers) + " |",
           "|" + "|".join(["---"] * len(headers)) + "|"]
    for row in rows:
        out.append("| " + " | ".join(str(c) for c in row) + " |")
    return "\n".join(out)


def fmt_label(fid):
    f = quality.get_format(fid)
    return f"{f['n']}→{f['k']}"


def render_markdown(payload):
    m = payload["meta"]
    c = payload["checks"]
    h = payload["headline"]
    L = []
    add = L.append

    add("# RuneCraft VN3 — tüccar olasılıkları ve ekonomi Monte Carlo raporu\n")
    add(f"* Üretici: `tools/vn3/odds_mc.py`, veri: `data/quality_v1.json` (provisional), "
        f"seed **{m['seed']}**, temel bütçe **{m['samples']}** çekiliş.\n"
        f"* Havuz: {len(m['pool']['runes'])} açık rün "
        f"({', '.join(m['pool']['runes'])}) + {m['pool']['tower_body_count']} gövde; "
        f"Legendary gövde {'AÇIK' if m['unlock_legendary'] else 'KİLİTLİ'}.\n"
        f"* Öğe değeri = tekli satış fiyatı; oyuncu paketteki en değerli K adayı tutar. "
        f"Bağlamlar: A = formatın asgari seviyesi + biome 1, B = L5 + biome 3 "
        f"(arka plan her yerde common).\n"
        f"* Toplam süre: **{m['runtime_sec']} sn**. Tüm sayılar provisional başlangıç "
        f"verisiyle hesaplandı.\n")

    # ---- 1. summary
    add("\n## 1. Özet (başlık sayıları)\n")
    ec, el = h["pack_ev_common"], h["pack_ev_legendary"]
    add(f"* **G5:** izinli tek hücre L5+biome≥3; kap içi kesin maks "
        f"**{pct(h['g5_exact_max_inside'])}** (tavan {pct(quality.CAP_PER_OFFER)}), "
        f"dışarıda tam **0**; MC (L5+biome3) maks {pct(h['g5_mc_max_inside'], 3)}. "
        f"Kap aktif izinli hücre sayısı: {h['g5_cap_active_cells']}/"
        f"{sum(1 for cell in payload['g5_sweep']['cells'] if cell['allowed'])} "
        f"(L×biome hücresi; bg×quality içinde).\n"
        f"* **Normal paket EV/taş (common kalite):** bağlam A "
        f"{ec['A_min_level']['min'][0]:.3f} … {ec['A_min_level']['max'][0]:.3f}, "
        f"bağlam B {ec['B_l5_biome3']['min'][0]:.3f} … {ec['B_l5_biome3']['max'][0]:.3f}.\n"
        f"* **Kalite vergisi:** legendary kalitede EV/taş "
        f"{el['A_min_level']['min'][0]:.3f} … {el['A_min_level']['max'][0]:.3f} "
        f"(bağlam A) — fiyat 3.30×'a çıktığı hâlde içerik olasılığı çok daha yavaş artıyor.\n")
    gm = c["gambler_ev_max_scenario"]
    if c["gambler_ev_below_one"]:
        add(f"* **Kumarbaz:** en cömert senaryoda bile EV/taş **{h['gambler_ev_max']:.3f}** "
            f"(< 1) — tasarım hedefi olan negatif beklenen getiri sağlanıyor.\n")
    else:
        add(f"* **Kumarbaz — DİKKAT:** en cömert senaryoda EV/taş **{h['gambler_ev_max']:.3f}** "
            f"≥ 1 ({gm['kind']} `{gm['offer']}`, {gm['context']} bağlamı). Spec'in "
            f"“negatif/denetimli beklenen getiri” hedefi provisional saylarla "
            f"**sağlanmıyor**; bölüm 7'deki senaryo listesine bakınız — fiyat/boş şansı "
            f"kalibrasyonu gerekli.\n")
    add(md_table(
        ["Denetim", "Sonuç"],
        [["Seviye tablosu satırları 100", "ok" if c["level_rows_sum_100"] else "FAIL"],
         ["Format asgari seviyeleri tutarlı", "ok" if c["format_min_levels_consistent"] else "FAIL"],
         ["G5 dışarıda tam 0", "ok" if c["g5_zero_outside"] else "FAIL"],
         [f"G5 kap içinde ≤ {pct(quality.CAP_PER_OFFER, 1)}", "ok" if c["g5_cap_ok"] else "FAIL"],
         ["Kumarbazda G5 = 0", "ok" if c["gambler_g5_zero"] else "FAIL"],
         ["Spec fiyat örnekleri", "ok" if c["spec_examples_ok"] else "FAIL"],
         ["MC olasılık tabloları (5σ)", f"ok (en kötü z={c['mc_quality_worst_z']['z']})"
          if c["mc_quality_consistent_5sigma"] else "FAIL"],
         ["MC format frekansları (5σ)", "ok" if c["format_mc_consistent_5sigma"] else "FAIL"],
         ["Kumarbaz boş paket oranları (4σ)", f"ok (en kötü z={c['blank_worst_z']})"
          if c["blank_rates_within_4sigma"] else "FAIL"],
         ["Kumarbaz EV < 1 (ev avantajı)", "ok" if c["gambler_ev_below_one"] else "FAIL"]]))
    add("\nBütçe haritası (çekiliş/açılış sayısı): " + ", ".join(
        f"{k}={v}" for k, v in m["budgets"].items()) + "\n")

    # ---- 2. probability tables
    add("\n## 2. `roll_quality` olasılık tabloları (biome=1, kesin değerler)\n")
    add("Formül: `w[r] = base[kind][r]·bias[bg][r]·(1+0.08·(L−1)·r)·q^r·eligible[r]`, "
        "normalize + G5 kapı/kap. `grade` rank = G−1; `tower_base_rarity` rank = gövde "
        "sınıfı; `pack_rarity` q=1 (kaliteden bağımsız).\n")
    labels = {"grade": ["G1", "G2", "G3", "G4", "G5"],
              "tower_base_rarity": ["Common", "Uncommon", "Rare", "Epic", "Legendary"],
              "pack_rarity": ["Common", "Uncommon", "Rare", "Epic", "Legendary"]}
    for kind in KINDS_ALL:
        add(f"\n### 2.{KINDS_ALL.index(kind) + 1} `{kind}`\n")
        seen_pack = set()
        rows = []
        for row in payload["exact_quality"][kind]["rows"]:
            if kind == "pack_rarity":  # q=1: dedupe identical quality rows
                key = (row["level"], row["bg"])
                if key in seen_pack:
                    continue
                seen_pack.add(key)
                rows.append([row["level"], row["bg"]] + [pct(x) for x in row["p"]])
            else:
                rows.append([row["level"], row["bg"], row["quality"]]
                            + [pct(x) for x in row["p"]])
        if kind == "pack_rarity":
            add("Kalite sütunu yok — `pack_rarity` çekilişi q=1 olduğu için beş "
                "kalitede de dağılım birebir aynı.\n")
            add(md_table(["L", "Arka plan"] + labels[kind], rows))
        else:
            add(md_table(["L", "Arka plan", "Paket kalitesi"] + labels[kind], rows))
    add("\nMC doğrulama (seçili kombinasyonlar, kesin / MC; "
        f"{payload['mc_quality']['grade']['draws_per_combo']} çekiliş per kombinasyon):\n")
    picks = [("grade", 1, "common", "common"), ("grade", 5, "legendary", "legendary"),
             ("grade", 3, "rare", "epic"), ("grade", 5, "common", "common"),
             ("tower_base_rarity", 2, "epic", "uncommon"),
             ("tower_base_rarity", 5, "common", "legendary"),
             ("tower_base_rarity", 1, "legendary", "common"),
             ("pack_rarity", 4, "legendary", "rare")]
    mcrows = []
    for kind, lvl, bg, q in picks:
        mrow = next(r for r in payload["mc_quality"][kind]["rows"]
                    if (r["level"], r["bg"], r["quality"]) == (lvl, bg, q))
        mcrows.append([kind, lvl, bg, q]
                      + [f"{pct(a, 2)} / {pct(b, 2)}"
                         for a, b in zip(mrow["exact"], mrow["freq"])])
    add(md_table(["kind", "L", "bg", "kalite"] + labels["grade"], mcrows))
    add("\nNadir kuyruk değerleri MC'te çekiliş başına bütçe nedeniyle gürültülüdür; "
        "kesin tablolar yukarıdadır. MC'in görevi referans yolunun yanlış "
        "örneklemesi olmadığını göstermek (5σ denetimi bölüm 1'de).\n")

    # ---- 3. G5
    add("\n## 3. G5 denetimi (kind=grade)\n")
    cells = payload["g5_sweep"]["cells"]
    add(md_table(
        ["L", "biome", "izinli", "maks P(G5) kaplı", "maks P(G5) kapsız", "kap aktif"],
        [[cell["level"], cell["biome"], "evet" if cell["allowed"] else "hayır",
          pct(cell["max_p_g5_capped"]), pct(cell["max_p_g5_uncapped"]),
          "evet" if cell["cap_active"] else "hayır"] for cell in cells]))
    add("\nL5 + biome 3 ayrıntısı (bg × kalite; kesin vs MC, "
        f"{payload['mc_g5']['draws_per_combo']} çekiliş per kombinasyon):\n")
    add(md_table(
        ["bg", "kalite", "P(G5) kesin", "MC G5 frekansı", "MC G5 sayısı"],
        [[row["bg"], row["quality"], pct(row["exact"][4]), pct(row["freq"][4]),
          row["counts"][4]] for row in payload["mc_g5"]["rows"]]))
    add(f"\nSonuç: izinli hücrelerde kesin maks {pct(h['g5_exact_max_inside'])} ≤ "
        f"{pct(quality.CAP_PER_OFFER)}; izinli olmayan tüm hücrelerde kesin 0. "
        f"Fazla olasılık G1–G4'e oranlı dağıtıldığı için P(G5) tam "
        f"{pct(quality.CAP_PER_OFFER)}'e kırpıldığında toplam 1 kalır (testlerde doğrulandı).\n")

    # ---- 4. format frequencies
    add("\n## 4. Paket format frekansları (seviye tablosu + MC)\n")
    rows = []
    for lvl in LEVELS:
        for fid in quality.FORMAT_ORDER:
            exact = quality.QUALITY["format_frequencies"][str(lvl)][
                quality.FORMAT_ORDER.index(fid)]
            mc = payload["formats_mc"][str(lvl)]
            rows.append([f"L{lvl}", fmt_label(fid), f"{exact}%",
                         pct(mc["freq"][fid], 2), mc["counts"][fid]])
    add(md_table(["Seviye", "Format", "Tablo", "MC", "MC sayı"], rows))
    add(f"\nHer satır toplamı 100; MC çekiliş sayısı: "
        f"{payload['formats_mc']['1']['draws']}/seviye. `5→2` yalnız L5'te ve %2.\n")

    # ---- 5. prices
    add("\n## 5. Fiyat tabloları (Mana Taşı, markup 1.00)\n")
    sp = payload["prices"]["single"]
    add("\nTekli satış (`price_single`):\n")
    rows = [["rün", "—"] + sp["rune"]]
    for rar in BGS:
        rows.append(["gövde", rar] + sp["tower"][rar])
    rows.append(["eser", "—"] + sp["artifact"])
    add(md_table(["Ürün", "Rarity", "G1", "G2", "G3", "G4", "G5"], rows))
    add("\nEser fiyatı grade'den bağımsız (spec §4: eser G'si varsayılmıyor).\n")
    for kind in ("rune", "tower", "artifact"):
        add(f"\nNormal paket fiyatı — `{kind}` (`price_pack`):\n")
        rows = [[fmt_label(f["id"])] + [payload["prices"]["pack"][kind][f["id"]][q]
                                        for q in QUALITIES]
                for f in quality.QUALITY["formats"]]
        add(md_table(["Format"] + [q.capitalize() for q in QUALITIES], rows))
    for kind in ("rune", "tower"):
        add(f"\nKumarbaz paket fiyatı — `{kind}` (`price_pack_gambler` = formül × 0.85):\n")
        rows = [[fmt_label(fid)] + [payload["prices"]["gambler_pack"][kind][fid][q]
                                    for q in QUALITIES] for fid in GAMBLER_FORMATS]
        add(md_table(["Format"] + [q.capitalize() for q in QUALITIES], rows))
    add("\nTek zar (sabit referans fiyatı, boş şansı %45):\n")
    add(md_table(["Bahis", "Ücret", "Boş şans"],
                 [["Tek Zar: rün", payload["prices"]["single_die"]["rune"]["price"], "%45"],
                  ["Tek Zar: kule", payload["prices"]["single_die"]["tower"]["price"], "%45"]]))
    add("\nSpec örnekleri (§4/§6): " + "; ".join(
        f"{'ok' if x['ok'] else 'FAIL'} {x['name']} = {x['computed']}"
        for x in payload["prices"]["spec_examples"]) + "\n")

    # ---- 6. normal pack EV
    add("\n## 6. Normal paketler: beklenen değer / taş (EV/taş)\n")
    add("`EV/taş = tutulan K adayın tekli fiyat toplamının beklenen değeri ÷ paket fiyatı`. "
        "Oyuncu en değerli K'yi tutar. Bağlam A = asgari seviye + biome 1, "
        "B = L5 + biome 3, arka plan common, markup 1.00.\n")
    ctx_names = {"A_min_level": "A (asgari seviye, biome 1)",
                 "B_l5_biome3": "B (L5, biome 3)"}
    for ckey, _mode, _biome in CONTEXTS:
        for kind in ("rune", "tower"):
            add(f"\n### {ctx_names[ckey]} — `{kind}`\n")
            rows = []
            for f in quality.QUALITY["formats"]:
                per_q = payload["pack_ev"][ckey][kind][f["id"]]
                rows.append([fmt_label(f["id"]), f"L{per_q['common']['level']}"]
                            + [f"{per_q[q]['ev_per_stone']:.3f}" for q in QUALITIES])
            add(md_table(["Format", "L"] + [q.capitalize() for q in QUALITIES], rows))
    add("\nArka plan duyarlılığı (2→1, common kalite, L5 + biome 3):\n")
    rows = []
    for kind in ("rune", "tower"):
        for bg in BGS:
            row = payload["bg_sweep"][kind][bg]
            rows.append([kind, bg.capitalize(), row["price"],
                         f"{row['ev_per_stone']:.3f}"])
    add(md_table(["Tür", "Arka plan", "Fiyat", "EV/taş"], rows))
    ec2 = h["pack_ev_common"]
    add(f"\nGözlemler:\n"
        f"* Common kalitede EV/taş {ec2['A_min_level']['max'][0]:.3f}'e kadar çıkar — "
        f"spec §4'ün “%60–100 kullanılabilir değer/fiyat” başlangıç hipotezinin "
        f"üzerinde (oyuncu lehine; en iyi K'yi rasyonel seçmek farkı yaratıyor).\n"
        f"* Kalite etiketi fiyatı ortalama {sum(payload['prices']['pack']['rune']['2to1'][q] for q in QUALITIES) / 5 / payload['prices']['pack']['rune']['2to1']['common']:.2f}× "
        f"ortalama büyütürken içerik olasılığı çok daha az artıyor: legendary kalitede "
        f"EV/taş {h['pack_ev_legendary']['B_l5_biome3']['min'][0]:.3f}'e kadar düşer.\n"
        f"* Spec'in hipotezi “kullanılabilir değer/fiyat %60–100” olarak kalibre "
        f"edilecekse format çarpanları ya da tablo ağırlıkları yeniden ayarlanmalı; "
        f"bu rapon sayıları ilk ölçümdür.\n")

    # ---- 7. gambler
    add("\n## 7. Kumarbaz\n")
    add("Boş paket: tüm adaylar kaybolur, iade yok. Jackpot oranı boş çıkmayan "
        "alışverişler üzerinden: G3/G4 (grade) ve gövdede ayrıca Epic/Legendary "
        "gövde. Kalite common.\n")
    for ckey, _mode, _biome in CONTEXTS:
        add(f"\n### {ctx_names[ckey]}\n")
        rows = []
        for kind in ("rune", "tower"):
            for fid in GAMBLER_FORMATS:
                r = payload["gambler"][ckey]["packs"][kind][fid]
                rows.append([
                    kind, fmt_label(fid), r["price"], f"L{r['level']}",
                    pct(r["blank_rate"], 2),
                    f"{r['ev_per_stone']:.3f}",
                    f"{r['stones_lost_per_stone'] * 100:.1f}%",
                    pct(r["jackpot_grade_rate_nonblank"], 2),
                    pct(r["jackpot_body_rate_nonblank"], 2)
                    if r["jackpot_body_rate_nonblank"] is not None else "—"])
        add(md_table(["Tür", "Format", "Fiyat", "L", "Boş (MC)", "EV/taş",
                      "Taş başına kayıp", "G3/G4 jackpot", "Epi/Leg gövde"], rows))
        drows = []
        for kind in ("rune", "tower"):
            r = payload["gambler"][ckey]["single_die"][kind]
            drows.append([kind, "Tek Zar", r["price"], f"L{r['level']}",
                          pct(r["blank_rate"], 2), f"{r['ev_per_stone']:.3f}",
                          f"{r['stones_lost_per_stone'] * 100:.1f}%",
                          pct(r["jackpot_grade_rate_nonblank"], 2),
                          pct(r["jackpot_body_rate_nonblank"], 2)
                          if r["jackpot_body_rate_nonblank"] is not None else "—"])
        add("\n" + md_table(["Tür", "Bahis", "Ücret", "L", "Boş (MC)", "EV/taş",
                             "Taş başına kayıp", "G3/G4 jackpot", "Epi/Leg gövde"],
                            drows))
    if c["gambler_ev_below_one"]:
        add(f"\nGözlemler:\n"
            f"* En cömert senaryo EV/taş {h['gambler_ev_max']:.3f} — tüm kumar teklifleri "
            f"negatif beklenen getiri (tasarım hedefi sağlanıyor).\n"
            f"* Boş oranları tablo değerleriyle 4σ içinde (bölüm 1). 5→2 kumar paketi "
            f"%42 boş riskiyle en pahalı kumar.\n")
    else:
        offenders = []
        for ckey in ("A_min_level", "B_l5_biome3"):
            for kind in ("rune", "tower"):
                for fid, row in payload["gambler"][ckey]["packs"][kind].items():
                    if row["ev_per_stone"] >= 1.0:
                        offenders.append(f"{kind} {fmt_label(fid)} ({ckey}, "
                                         f"L{row['level']}) EV/taş {row['ev_per_stone']:.3f}")
                row = payload["gambler"][ckey]["single_die"][kind]
                if row["ev_per_stone"] >= 1.0:
                    offenders.append(f"{kind} tek zar ({ckey}, L{row['level']}) "
                                     f"EV/taş {row['ev_per_stone']:.3f}")
        add("\nGözlemler — DİKKAT, kalibrasyon bulgusu:\n"
            "* Spec §1/§6'nın “nadir jackpot ama **negatif/denetimli** beklenen getiri” "
            "hedefi provisional sayılarla **ihlal**: şu teklifler oyuncu lehine:\n"
            "  * " + "\n  * ".join(offenders) + "\n"
            "* Neden: gövde fiyat merdiveni (rarity 3.75× + grade 12× kuyruğu) ve "
            "en-iyi-K seçimi, 0.85 indirim + %30–42 boş şansından daha çok değer "
            "üretiyor. Boş şansı ya da fiyat kalibrasyonu gerekli (spec §9.8 zaten "
            "canlı ekonomik kesinlik iddiasını MC raporuna bağlıyor).\n"
            "* Tek zar ve düşük seviyeli teklifler negatif kalıyor; sorun özellikle "
            "L5+biome3 bağlamındaki gövde kumar paketlerinde.\n")

    # ---- 8. limits
    add("\n## 8. Sınırlamalar ve belirsizlik çözümleri\n")
    add("* Veri `provisional`: spec'in ilk balans denemesi; gerçek taş geliri ve VN2 "
        "sonuçlarıyla kalibre edilecek.\n"
        "* Placeholder havuz: 4 açık rün + 13/14 gövde. Oyun içi unlock durumu ve "
        "gerçek stok yenileme simüle edilmedi; Eser Sahafı kilitli (eser fiyatları "
        "yalnız tablolaştırıldı).\n"
        "* EV bağlamı spec'te tanımlı değil: bağlam A (asgari seviye, biome 1) ve "
        "B (L5, biome 3), arka plan common seçildi; JSON'da ayrıca 2→1 için bg taraması var.\n"
        "* Oyuncu modeli: paketteki en değerli K adayı tutar. Ortalama bir seçim "
        "EV'yi düşürür; bu nedenle EV/taş üst sınırdır.\n"
        "* `weights()` imzasına `biome=1` anahtar sözcüğü eklendi (görev metni "
        "biome vermiyor); 6 argümanlı çağrılar aynı çalışır.\n"
        "* `price_single` `rank_grade` = 0..4 rank (G−1); eserlerde grade çarpanı yok.\n"
        "* Kumarbaz grade kapıları yalnız `kind=grade`'e uygulanır; Legendary gövde "
        "kilidi açıksa kumarbazda da çıkabilir (spec §6).\n"
        "* Kumarbaz paket fiyatı normal formülün 0.85 katı (paket kalite çarpanı dahil); "
        "tek zar ücreti (45/75) sabit veridir.\n"
        "* Kumarbazda 2→2 formatı yok (spec §6 tablosu); MC'te 7 kumar formatı ayrı ayrı "
        "simüle edildi, seviye tablosundan çekilmedi.\n"
        "* Paket içi tekrar yasaklandı; aday çakışınca tüm aday yeniden çekilir "
        "(spec: 5. aday farklı grade kullanır) — paket içi dağılım hafif koşullanır.\n"
        "* MC hata marjları: kalite tabloları çekiliş başına sınırlı bütçeyle gürültülü, "
        "G5 kuyruğu için kesin değerler esas alındı (bölüm 2-3).\n"
        "* Tam belirsizlik listesi ve gerekçeler: görev raporu "
        "(`work/vn3_odds/REPORT.md`).\n")
    return "\n".join(L) + "\n"


# -------------------------------------------------------------------- main

def main(argv=None):
    args = parse_args(argv)
    t_start = time.perf_counter()
    timings = {}

    rng = random.Random(args.seed)
    rune_pool, tower_pool = build_pools(args.unlock_legendary)
    budgets = derive_budgets(args.samples)

    def timed(key, fn):
        t0 = time.perf_counter()
        out = fn()
        timings[key] = time.perf_counter() - t0
        print(f"[vn3-odds] {key}: {timings[key]:.1f}s", flush=True)
        return out

    exact_quality = timed("exact_quality_tables", build_exact_quality)
    g5_sweep = timed("g5_exact_sweep", build_g5_sweep)
    mc_quality = timed("mc_quality_tables",
                       lambda: run_mc_quality(rng, budgets["quality_draws_per_combo"]))
    mc_g5 = timed("mc_g5_focus",
                  lambda: run_mc_g5(rng, budgets["g5_draws_per_combo"]))
    formats_mc = timed("format_frequencies",
                       lambda: run_format_mc(rng, budgets["format_draws_per_level"]))
    prices = timed("price_tables", build_price_tables)
    examples = check_spec_examples(prices)
    prices["spec_examples"] = examples
    pack_ev, bg_sweep = timed(
        "pack_ev",
        lambda: run_pack_ev(rng, budgets["pack_opens_per_scenario"], rune_pool, tower_pool))
    gambler = timed(
        "gambler",
        lambda: run_gambler(rng, budgets["gambler_opens_per_scenario"],
                            budgets["single_die_draws"], rune_pool, tower_pool))

    checks = build_checks(exact_quality, mc_quality, g5_sweep, prices, examples,
                          pack_ev, bg_sweep, gambler, formats_mc)
    runtime = time.perf_counter() - t_start
    headline = build_headline(exact_quality, g5_sweep, mc_g5, pack_ev, gambler,
                               checks, runtime, timings)

    payload = {
        "meta": {
            "tool": "tools/vn3/odds_mc.py",
            "spec": "docs/design/vn3/RuneCraft_Tuccar_Ekonomi_Tasarimi_V2.md",
            "data": "data/quality_v1.json (provisional)",
            "generated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
            "seed": args.seed,
            "samples": args.samples,
            "budgets": budgets,
            "unlock_legendary": args.unlock_legendary,
            "pool": {
                "runes": list(RUNES),
                "tower_bodies": [b["item_id"] for b in tower_pool],
                "tower_body_count": len(tower_pool),
                "legendary_locked": not args.unlock_legendary,
            },
            "ev_contexts": {"A_min_level": "format min level, bg common, biome 1",
                            "B_l5_biome3": "L5, bg common, biome 3"},
            "runtime_sec": round(runtime, 1),
            "timings_sec": {k: round(v, 2) for k, v in timings.items()},
        },
        "headline": headline,
        "checks": checks,
        "exact_quality": exact_quality,
        "g5_sweep": g5_sweep,
        "mc_quality": mc_quality,
        "mc_g5": mc_g5,
        "formats_mc": {str(k): v for k, v in formats_mc.items()},
        "prices": prices,
        "pack_ev": pack_ev,
        "bg_sweep": bg_sweep,
        "gambler": gambler,
    }

    out_path = resolve_out(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    json_path = out_path.with_suffix(".json")

    timed("write_json", lambda: (json.dump(payload, open(json_path, "w", encoding="utf-8"),
                                           ensure_ascii=False, indent=1)))
    md = render_markdown(payload)
    timed("write_md", lambda: open(out_path, "w", encoding="utf-8").write(md))

    print(f"[vn3-odds] wrote {out_path}")
    print(f"[vn3-odds] wrote {json_path}")
    failed = [k for k, v in checks.items() if isinstance(v, bool) and not v]
    print(f"[vn3-odds] total {runtime:.1f}s; "
          f"checks: {'ALL OK' if not failed else 'FAILED: ' + ', '.join(failed)}")
    return payload


if __name__ == "__main__":
    main()
