#!/usr/bin/env python3
"""ST3 player level curve (Claude 2026-11-23): fit + report the Grace (Lütuf) level economy.

    python3 tools/meta/level_sim.py [--accounts 2000] [--write] [--report docs/research/meta_economy/LEVEL_SIM.md]

Inputs (nothing copied by hand):
  * real enemy counts per wave of maps 1-3 on a new run: tests/artifacts/meta/wave_kills.json
    (godot --headless --path . --script res://tools/meta/wave_kill_probe.gd)
  * how far a run gets per player model: tools/meta/hrp_sim.py PROFILES (measured campaign deaths, BALANCE_MODEL.md)
  * purchasable Grace points: data/meta/grace_v3.json (start-open nodes cost nothing)
Rules: 1 XP per real kill (no elite / boss bonus: the game has none); +1 Grace point per level; the curve
xp_to_next(L) = round(a · L^p). Kills of the lost wave: a uniform 0-60 % of that wave died before the castle fell.
Meta power: every 6 Grace points bought add one wave before the measured death (cap +8) — an assumption, listed.
--write stores a, p and the measured table in data/meta/progression_v1.json.
--keep-curve re-measures with the stored a, p instead of refitting (quality pass 2026-11-27: the tree lost its
5 relic-slot points when every run got 6 base slots; the per-level XP must not change silently).
"""
import json
import math
import random
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "meta"))
from hrp_sim import PROFILES, CAMPS_PER_MAP, WAVES_PER_CAMP  # noqa: E402

WAVES = json.loads((ROOT / "tests/artifacts/meta/wave_kills.json").read_text())["maps"]
GRACE = json.loads((ROOT / "data/meta/grace_v3.json").read_text())
PROG_PATH = ROOT / "data/meta/progression_v1.json"
POINTS = sum(int(n["cost"]) for n in GRACE["nodes"] if not n["start_open"])
MAX_LEVEL = 1 + POINTS
META_POINTS_PER_WAVE = 6
META_WAVES_CAP = 8
TARGET_AVG_RUNS = 35        # whole lower tree: average player ≈ 35 runs (GDD meta target 45–70 runs for both trees)


def xp_to_next(level, a, p):
    return max(1, round(a * level ** p))


def level_of(xp, a, p):
    lv, need = 1, 0
    while lv < MAX_LEVEL:
        step = xp_to_next(lv, a, p)
        if xp < need + step:
            break
        need += step
        lv += 1
    return lv


def run_kills(rng, prof, points):
    bonus = min(META_WAVES_CAP, points // META_POINTS_PER_WAVE)
    kills = 0
    for i, (p_pass, (lo, hi)) in enumerate(prof["maps"]):
        counts = WAVES[str(min(3, i + 1))]
        if rng.random() < p_pass:
            kills += sum(counts)
            continue
        death = rng.randint(lo, hi) + bonus
        last = CAMPS_PER_MAP * WAVES_PER_CAMP
        if death > last and i + 1 < len(prof["maps"]):
            kills += sum(counts)
            bonus = 0
            continue
        death = min(death, last)
        kills += sum(counts[: death - 1]) + int(counts[death - 1] * rng.uniform(0.0, 0.6))
        break
    return kills


def simulate(a, p, accounts, runs=200, seed=7):
    out = {}
    for name, prof in PROFILES.items():
        rng = random.Random(seed)
        done, first_run_levels, per_run = [], [], []
        for _ in range(accounts):
            xp = 0
            got = None
            for r in range(1, runs + 1):
                lv = level_of(xp, a, p)
                k = run_kills(rng, prof, lv - 1)
                per_run.append(k)
                xp += k
                lv2 = level_of(xp, a, p)
                if r == 1:
                    first_run_levels.append(lv2 - 1)
                if got is None and lv2 >= MAX_LEVEL:
                    got = r
                    break
            done.append(got or runs + 1)
        out[name] = {"runs_to_complete_median": statistics.median(done),
                     "runs_to_complete_p10": sorted(done)[len(done) // 10], "runs_to_complete_p90": sorted(done)[len(done) * 9 // 10],
                     "levels_after_first_run_median": statistics.median(first_run_levels),
                     "kills_per_run_median": statistics.median(per_run)}
    return out


def fit(accounts):
    best = None
    for p in [1.0, 1.1, 1.2, 1.3, 1.4]:
        lo, hi = 1.0, 400.0
        for _ in range(18):
            a = (lo + hi) / 2
            m = simulate(a, p, max(60, accounts // 10))["average"]["runs_to_complete_median"]
            if m > TARGET_AVG_RUNS: hi = a
            else: lo = a
        a = round((lo + hi) / 2, 2)
        res = simulate(a, p, max(60, accounts // 10))
        first = res["novice"]["levels_after_first_run_median"]
        score = abs(first - 8)      # first run (novice): ~8 levels = a clear "fast start"
        if best is None or score < best[0]:
            best = (score, a, p)
    return best[1], best[2]


def main():
    accounts = int(sys.argv[sys.argv.index("--accounts") + 1]) if "--accounts" in sys.argv else 2000
    if "--keep-curve" in sys.argv:
        cur = json.loads(PROG_PATH.read_text())["level"]["curve"]
        a, p = float(cur["a"]), float(cur["p"])
    else:
        a, p = fit(accounts)
    res = simulate(a, p, accounts)
    table = [{"level": L, "xp_to_next": xp_to_next(L, a, p)} for L in (1, 2, 3, 5, 10, 20, 30, 40, 50, 60, MAX_LEVEL - 1)]
    total = sum(xp_to_next(L, a, p) for L in range(1, MAX_LEVEL))
    print("curve a=%.2f p=%.2f, max level %d, total xp %d" % (a, p, MAX_LEVEL, total))
    for k, v in res.items():
        print(k, v)
    if "--write" in sys.argv:
        prog = json.loads(PROG_PATH.read_text())
        prog["level"]["curve"] = {"a": a, "p": p, "formula": "xp_to_next(L) = max(1, round(a * L^p))"}
        prog["level"]["measured"] = {"source": "tools/meta/level_sim.py", "grace_points": POINTS, "max_level": MAX_LEVEL,
                                     "total_xp": total, "profiles": res, "table": table}
        PROG_PATH.write_text(json.dumps(prog, indent=1, ensure_ascii=False) + "\n")
    rep = sys.argv[sys.argv.index("--report") + 1] if "--report" in sys.argv else ""
    if rep:
        lines = ["# Oyuncu seviyesi / Lütuf puanı ekonomisi (ST3, 23 Kas 2026)", "",
                 "`python3 tools/meta/level_sim.py --write --report %s` — girdiler: gerçek dalga düşman sayıları "
                 "(`tools/meta/wave_kill_probe.gd`, yeni koşu, harita 1–3), oyuncu modelleri (`tools/meta/hrp_sim.py`, ölçülmüş "
                 "kampanya ölümleri), Lütuf ağacı satın alınabilir puanı (`data/meta/grace_v3.json`)." % rep, "",
                 "Kural: 1 gerçek öldürme = 1 XP (oyunda elit/boss ek XP'si yok, eklenmedi); seviye başına +1 Lütuf puanı; "
                 "eğri `xp_to_next(L) = round(a·L^p)`, a = %.2f, p = %.2f; en yüksek seviye %d = 1 + %d puan "
                 "(ağaç tam açılır); toplam %d XP." % (a, p, MAX_LEVEL, POINTS, total), "",
                 "| Seviye | sonraki seviyeye XP |", "|---:|---:|"]
        lines += ["| %d | %d |" % (r["level"], r["xp_to_next"]) for r in table]
        lines += ["", "| Oyuncu | öldürme/koşu (medyan) | ilk koşuda seviye | tüm alt ağaç (medyan koşu, %10–%90) |",
                  "|---|---:|---:|---|"]
        for k, v in res.items():
            lines.append("| %s | %d | %d | %s (%s–%s) |" % (k, v["kills_per_run_median"], v["levels_after_first_run_median"],
                         v["runs_to_complete_median"], v["runs_to_complete_p10"], v["runs_to_complete_p90"]))
        lines += ["", "Varsayımlar (ölçülmedi): kaybedilen dalganın %0–60'ı ölmüş sayılır; her 6 Lütuf puanı koşuya +1 dalga "
                  "ekler (en çok +8). Ağaç büyürse en yüksek seviye ve tablo `grace_v3.json`'dan yeniden hesaplanır."]
        (ROOT / rep).parent.mkdir(parents=True, exist_ok=True)
        (ROOT / rep).write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
