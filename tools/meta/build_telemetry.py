#!/usr/bin/env python3
"""ST3 DevMode build telemetry (2026-11-23): representative Specialization builds measured in the REAL game runtime
(tools/sandbox.gd: real scene, combat, towers, statuses; endless enemy stream; castle never falls; crits on as in a new
run). Each build is compared with the same towers on the bare root build, so the ratio is the build's own effect.

    python3 tools/meta/build_telemetry.py [--only NAME] [--report docs/research/meta_economy/BUILD_TELEMETRY.md]

Runs one Godot process per experiment under the shared lock (work/locks/godot.lock); outputs in tests/artifacts/st3_builds/.
"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "tests/artifacts/st3_builds"
BASE = {"world": "classic", "seed": 3, "duration": 75, "warmup": 10, "speed": 3,
        "enemies": {"interval": 0.55, "kinds": ["normal"], "hp": 220}}

DOT = [{"recipe": "poison3", "at": 5.0, "body": "hunter", "grade": 2}, {"recipe": "poison3", "at": 7.0, "body": "hunter", "grade": 2},
       {"recipe": "fire3", "at": 9.0, "body": "sentinel", "grade": 2}]
AREA = [{"recipe": "meteor3", "at": 6.0}, {"recipe": "volcano3", "at": 8.0}, {"recipe": "meteor3", "at": 10.0}]
CRIT = [{"recipe": "stone3", "at": 5.0, "body": "hunter", "grade": 3}, {"recipe": "stone3", "at": 7.0, "body": "piercer", "grade": 3},
        {"recipe": "stone3", "at": 9.0, "body": "hunter", "grade": 3}]
CHAIN = [{"recipe": "electric3", "at": 6.0, "body": "ricochet", "grade": 2}, {"recipe": "electric3", "at": 8.0, "body": "ricochet", "grade": 2}]
MANY = [{"recipe": "stone2", "at": 3.0 + 1.5 * i, "body": "sentinel", "grade": 2} for i in range(7)]
FEW = MANY[:4]

EXPS = [  # name, towers, build (v3 node ids), note
    ("dot_base", DOT, [], "DoT kuleleri, kök yapı"),
    ("dot_tick", DOT, ["SD1", "SD2", "SD3", "SD4", "SD5", "SDP1", "SDP2"], "Tik Ustalığı + Derin Yara + Zehir Baskısı"),
    ("dot_rapid", DOT, ["SD1", "SD2", "SD3", "SD4", "SD5", "SD6"], "Hızlı Çürüme anahtar taşı"),
    ("dot_heavy", DOT, ["SD1", "SD2", "SD3", "SD4", "SD5", "SD7"], "Ağır Çürüme anahtar taşı"),
    ("area_base", AREA, [], "alan kuleleri, kök yapı"),
    ("area_build", AREA, ["SA1", "SA2", "SA3", "SA4", "SA5", "SA6", "SAM1"], "Alan Mimarisi + Uzun İz + Geniş Yıkım"),
    ("crit_base", CRIT, [], "Avcı/Delici, gövdenin kendi kritiği"),
    ("crit_build", CRIT, ["SC1", "SC2", "SC3", "SC4", "SC5", "SC8"], "kritik dalı + Tam Kritik"),
    ("crit_steady", CRIT, ["SC1", "SC9"], "Sabit El (kritik yok, +%12)"),
    ("chain_base", CHAIN, [], "zincir kuleleri, kök yapı"),
    ("chain_build", CHAIN, ["SZ1", "SZ2", "SZ3", "SZ4", "SZ5", "SZE1"], "Ek Halka + Sekme Rotası + Fırtına Ağı"),
    ("crown_many", MANY, [], "7 kule, kök yapı"),
    ("crown_few", FEW, ["ST1", "ST2", "ST3", "ST4", "ST6", "ST9"], "Tek Taç: 4 kule"),
    ("crown_few_base", FEW, [], "4 kule, kök yapı"),
]


def run(name, towers, build):
    exp = dict(BASE, towers=towers, build=build, crit=True)
    if towers is DOT:
        # DoT towers kill every 220 HP walker of the stream (supply-limited: every build measured the same 192 dps);
        # tougher walkers keep the stream alive so the build's own effect shows (Claude 2026-11-23)
        exp["enemies"] = dict(BASE["enemies"], hp=1500)
    OUT.mkdir(parents=True, exist_ok=True)
    ep = OUT / (name + ".exp.json")
    rp = OUT / (name + ".json")
    ep.write_text(json.dumps(exp, indent=1))
    cmd = ["flock", str(ROOT / "work/locks/godot.lock"), "timeout", "900", "nice", "-n", "10", "godot", "--headless", "--fixed-fps", "60",
           "--path", str(ROOT), "--script", "res://tools/sandbox.gd", "--", "--exp", str(ep), "--out", str(rp)]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if not rp.exists():
        print(name, "FAILED", r.stdout[-400:], r.stderr[-400:])
        return None
    return json.loads(rp.read_text())


def main():
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    res = {}
    for name, towers, build, note in EXPS:
        if only and not name.startswith(only):
            continue
        prev = OUT / (name + ".json")
        d = run(name, towers, build)
        if d is None:
            continue
        ev = d["events"]
        res[name] = {"note": note, "build": build, "real_dps": d["damage"]["real_dps"], "kills": d["enemies"]["killed"],
                     "leaked": d["enemies"]["leaked"], "crit_hits": ev.get("crit.hit", 0), "crit_rolls": ev.get("crit.roll", 0),
                     "crit_applied": ev.get("crit.applied", 0), "graft_excluded": ev.get("crit.graft_excluded", 0),
                     "dot_ticks": sum(v for k, v in ev.items() if k.startswith("tick.")), "chain_hits": ev.get("prop.ChainTransfer.hit", 0),
                     "area_mods": ev.get("mods.area_radius", 0), "field_mods": ev.get("mods.field", 0)}
        print(name, json.dumps(res[name]))
    (OUT / "summary.json").write_text(json.dumps(res, indent=1, ensure_ascii=False))
    rep = sys.argv[sys.argv.index("--report") + 1] if "--report" in sys.argv else ""
    if rep and res:
        def ratio(a, b):
            return "%.2f×" % (res[a]["real_dps"] / res[b]["real_dps"]) if a in res and b in res and res[b]["real_dps"] > 0 else "—"
        base_of = {"dot_tick": "dot_base", "dot_rapid": "dot_base", "dot_heavy": "dot_base", "area_build": "area_base",
                   "crit_build": "crit_base", "crit_steady": "crit_base", "chain_build": "chain_base", "crown_few": "crown_many"}
        lines = ["# ST3 yapı telemetrisi — gerçek oyun çalışma zamanı (23 Kas 2026)", "",
                 "`python3 tools/meta/build_telemetry.py --report %s` — `tools/sandbox.gd` (gerçek sahne/savaş, sonsuz akış, "
                 "kale düşmez, kritik açık), deney başına %d s (ilk %d s ısınma), hız 3×, düşman HP %d, aralık %.2f s." %
                 (rep, BASE["duration"], BASE["warmup"], BASE["enemies"]["hp"], BASE["enemies"]["interval"]), "",
                 "| Deney | Yapı | gerçek DPS | ×kök | öldürme | kaçan | kritik (vuruş/zar) | uygulanan kritik | aşıdan hariç | DoT tik | zincir | alan/zemin mod |",
                 "|---|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---|"]
        for k, v in res.items():
            lines.append("| %s | %s | %.1f | %s | %d | %d | %d/%d | %d | %d | %d | %d | %d/%d |" % (k, v["note"], v["real_dps"], ratio(k, base_of.get(k, k)),
                         v["kills"], v["leaked"], v["crit_hits"], v["crit_rolls"], v["crit_applied"], v["graft_excluded"], v["dot_ticks"],
                         v["chain_hits"], v["area_mods"], v["field_mods"]))
        lines += ["", "Okuma: ×kök = aynı kulelerle kök yapıya oranı (Tek Taç satırı 7 kuleli köke göre). Kritik sayaçları her saldırıda tek zar "
                  "atıldığını (`crit.roll` ≈ saldırı sayısı) ve sekme/delme/zincir hedeflerinin aynı anlık görüntüyü kullandığını gösterir."]
        (ROOT / rep).write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
