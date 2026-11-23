#!/usr/bin/env python3
"""F8 — Holy Rune Piece (KRP / hrp) economy simulation: how many runs until the GDD pacing milestones.

    python3 tools/meta/hrp_sim.py [--accounts 3000] [--runs 160] [--report docs/research/meta_economy/HRP_SIM.md]

Reward rules come from data/meta/meta_rules_v1.json `rewards` (boss table per map, first account boss guarantee, boss pity,
POI card chances, POI pity, cave minimum depth) and node costs from data/meta/meta_registry_v1.json — nothing is copied.
Player models (how far one run gets) come from the measured campaign deaths (docs/research/balance_v1/BALANCE_MODEL.md):
  novice  map 1, dies W23–26 (camp 5)
  average map 1 end is a coin flip (else dies W26–30); then map 2 W20–30; 1 in 3 of those reach map 3 (W20–25)
  expert  passes map 1 3 times in 4; map 2 W24–30; 2 in 5 reach map 3 (W20–28)
Assumptions (not measured; listed in the report): completed POIs per map (novice 3, average 5, expert 6, kinds uniform),
a cave counts for the card only when its depth reaches 2 (half of the caves), offered cards are taken (an 80 % variant is
reported too), meta power is ignored (no extra waves from bought nodes — a conservative pace). Charge (Hücum ×2) does not
exist yet and is not modelled.
GDD §1 pacing targets: first discovery in runs 1–3; a first clear build by runs 5–10; two developed builds by 15–25; the
whole Grace Tree + 48 capacity around 45–70 runs.
"""
import json
import random
import statistics
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RULES = json.loads((ROOT / "data/meta/meta_rules_v1.json").read_text())["rewards"]
if "--override" in sys.argv:                 # tuning trials: a JSON patch merged into `rewards` (never written back)
    def _merge(a, b):
        for k, v in b.items():
            if isinstance(v, dict) and isinstance(a.get(k), dict): _merge(a[k], v)
            else: a[k] = v
    _merge(RULES, json.loads(sys.argv[sys.argv.index("--override") + 1]))
META_WAVES_PER_KRP = 1.0 / 15.0              # assumption: bought nodes push a run +1 wave per 15 KRP earned (cap +10)
META_WAVES_CAP = 10
REG = json.loads((ROOT / "data/meta/meta_registry_v1.json").read_text())
TOT = REG["totals"]
WAVES_PER_CAMP = 5
CAMPS_PER_MAP = 6

PROFILES = {
    "novice": {"maps": [(1.0, (23, 26))], "pois": 3},
    "average": {"maps": [(0.5, (26, 30)), (1 / 3, (20, 30)), (0.0, (20, 25))], "pois": 5},
    "expert": {"maps": [(0.75, (26, 30)), (0.4, (24, 30)), (0.0, (20, 28))], "pois": 6},
}


def run_progress(rng, prof, earned=0):
    """[(map_index, camps_completed)] of one run; meta power (earned KRP) adds waves before the measured death."""
    out = []
    bonus = min(META_WAVES_CAP, earned * META_WAVES_PER_KRP)
    for i, (p_pass, (lo, hi)) in enumerate(prof["maps"]):
        m = i + 1
        if rng.random() < p_pass:
            out.append((m, CAMPS_PER_MAP))
            continue
        death = rng.randint(lo, hi) + bonus
        if death > CAMPS_PER_MAP * WAVES_PER_CAMP and i + 1 < len(prof["maps"]):
            out.append((m, CAMPS_PER_MAP))
            bonus = 0                                    # the bonus carried this run past the wall once
            continue
        out.append((m, min(CAMPS_PER_MAP, int(death - 1) // WAVES_PER_CAMP)))
        break
    return out


class Account:
    def __init__(self):
        self.earned = 0
        self.boss_seen = False
        self.boss_fails = 0
        self.poi_misses = 0


def boss_reward(rng, acc, m):
    t = RULES["boss"]
    tab = t["by_map"][str(min(m, 3))]
    if not acc.boss_seen and int(t.get("first_account_boss_guarantee", 1)) > 0:
        acc.boss_seen = True
        hit = True
    else:
        acc.boss_seen = True
        hit = rng.random() < float(tab["chance"]) or acc.boss_fails >= int(t["pity_failures"])
    if not hit:
        acc.boss_fails += 1
        return 0
    acc.boss_fails = 0
    r, q = rng.random(), 0.0
    for qty, w in tab["quantity"]:
        q += float(w)
        if r <= q:
            return int(qty)
    return int(tab["quantity"][-1][0])


def poi_reward(rng, acc, take):
    p = RULES["poi"]
    kind = rng.choice(list(p["kinds"]))
    k = p["kinds"][kind]
    if kind == "cave" and rng.random() < 0.5:          # depth < min_depth: not eligible, not a miss
        return 0
    offered = rng.random() < float(k["chance"]) or acc.poi_misses >= int(p["pity_misses"])
    if not offered:
        acc.poi_misses += 1
        return 0
    acc.poi_misses = 0
    return int(p["quantity"]) if rng.random() < take else 0


def simulate(name, accounts, runs, take, seed=1):
    prof = PROFILES[name]
    rng = random.Random(f"{seed}|{name}|{take}")
    milestones = {"first_node": 1, "build_15": 15, "two_builds_40": 40, "spendable_now": int(TOT["hrp_spendable_now"]), "all_226": int(TOT["hrp_full"])}
    hit = {k: [] for k in milestones}
    per_run10 = []
    for _ in range(accounts):
        acc = Account()
        got = {}
        first10 = 0
        for r in range(1, runs + 1):
            gain = 0
            for m, camps in run_progress(rng, prof, acc.earned):
                for _c in range(camps):
                    gain += boss_reward(rng, acc, m)
                for _p in range(prof["pois"] if camps >= 3 else max(1, prof["pois"] * camps // 6)):
                    gain += poi_reward(rng, acc, take)
            acc.earned += gain
            if r <= 10:
                first10 += gain
            for k, v in milestones.items():
                if k not in got and acc.earned >= v:
                    got[k] = r
            if len(got) == len(milestones):
                break
        per_run10.append(first10 / 10.0)
        for k in milestones:
            hit[k].append(got.get(k, runs + 1))
    out = {"krp_per_run_first10": round(statistics.mean(per_run10), 2)}
    for k, xs in hit.items():
        xs.sort()
        out[k] = {"median": xs[len(xs) // 2], "p10": xs[len(xs) // 10], "p90": xs[len(xs) * 9 // 10]}
    return out


def main():
    a = sys.argv
    accounts = int(a[a.index("--accounts") + 1]) if "--accounts" in a else 3000
    runs = int(a[a.index("--runs") + 1]) if "--runs" in a else 160
    report = Path(a[a.index("--report") + 1]) if "--report" in a else ROOT / "docs/research/meta_economy/HRP_SIM.md"
    res = {(n, t): simulate(n, accounts, runs, t) for n in PROFILES for t in (1.0, 0.8)}
    lines = ["# KRP ekonomisi simülasyonu (F8)", "",
             f"`python3 tools/meta/hrp_sim.py --accounts {accounts} --runs {runs}` — kurallar `data/meta/meta_rules_v1.json` "
             f"(`rewards`, tablo {RULES['table_version']}), maliyetler registry (Lütuf tam {TOT['grace_cost_full']} KRP, "
             f"kapasite {TOT['spec_capacity']}, şu an harcanabilir {TOT['hrp_spendable_now']}, hepsi {TOT['hrp_full']}).", "",
             "Hedefler (GDD §1): ilk keşif 1–3. koşu · ilk belirgin build 5–10 (≈15 KRP) · iki gelişkin build 15–25 (≈40 KRP) · "
             "tamamı ≈45–70 koşu.", "",
             "| Oyuncu | kart alma | KRP/koşu (ilk 10) | ilk düğüm | 15 KRP | 40 KRP | şu an harcanabilir | hepsi (226) |",
             "|---|---:|---:|---|---|---|---|---|"]
    fmt = lambda d: f"{d['median']} ({d['p10']}–{d['p90']})"
    for (n, t), r in res.items():
        lines.append(f"| {n} | %{int(t * 100)} | {r['krp_per_run_first10']} | {fmt(r['first_node'])} | {fmt(r['build_15'])} | "
                     f"{fmt(r['two_builds_40'])} | {fmt(r['spendable_now'])} | {fmt(r['all_226'])} |")
    lines += ["", "Hücreler: medyan koşu (10.–90. yüzdelik). `" + str(runs + 1) + "` = süre içinde ulaşılamadı.", "",
              "Varsayımlar (ölçülmedi): harita başına tamamlanan POI (acemi 3, ortalama 5, uzman 6; türler eşit), mağara "
              "yarı yarıya 2. kata iner, meta güç kazanılan her 15 KRP için koşuyu +1 dalga uzatır (en çok +10; Lütuf G4/G5 "
              "ve uzmanlık bunun kaynağı — ölçülünce düzeltilecek), Hücum yok."]
    report.parent.mkdir(parents=True, exist_ok=True)
    report.write_text("\n".join(lines) + "\n")
    for (n, t), r in res.items():
        print(n, t, r["krp_per_run_first10"], "first", r["first_node"]["median"], "15:", r["build_15"]["median"], "40:", r["two_builds_40"]["median"], "all:", r["all_226"]["median"])
    print("report", report)


if __name__ == "__main__":
    main()
