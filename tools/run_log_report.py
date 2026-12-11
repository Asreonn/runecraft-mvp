#!/usr/bin/env python3
"""Turns a game log (user://logs/run_*.jsonl, scripts/run_log.gd) into a build / mechanic report.

For every wave: towers with their recipe, total / real damage, overkill, kills, damage share per ability and per graft
path, host-ability event counts. Flags (heuristics, for Claude's review — not verdicts):
  SILENT    a graft path in the recipe dealt nothing and its host ability had events (mechanic may not be firing)
  DOMINANT  one ability made > 80 % of a tower's damage (the rest of the build barely matters)
  OVERKILL  > 30 % of damage went past remaining HP
  IDLE      a tower dealt 0 damage in a wave where others dealt damage
  QUOTA     summons blocked by a quota; NO_TARGET propagators found no target often
Also lists the actions of the build phase (crafts, sockets, buys, structures, relics, curses).
Telemetry (scripts/telemetry.gd, 3 Dec): the session's hardware/settings, per wave the enemies by kind (spawned / killed /
leaked / life / progress at death — flags LEAKY kinds), income by source, explored %, camps, the director plan, and a
performance section (fps and frame-time percentiles over the session, worst windows with their CPU sections, hitches).

    python3 tools/run_log_report.py ~/.local/share/godot/app_userdata/RuneCraft/logs/run_....jsonl [--out FILE.md]
    python3 tools/run_log_report.py --latest         # newest log in the default user dir
"""
import argparse
import json
import re
import sys
from pathlib import Path

USER_DIRS = [Path.home() / ".local/share/godot/app_userdata" / n / "logs" for n in ("RuneCraft", "RuneCraft MVP")]
USER_LOGS = USER_DIRS[0]
ACTIONS = {"build", "sell", "buy_rune", "buy_body", "combine", "craft", "socket", "unsocket", "merchant_buy",
           "structure", "curse", "relics", "save", "load", "map_end", "run_end"}


def graft_paths(recipe):
    """'electric5{chain:[fire5:ember_splash{...}]}' -> ['chain>fire5', 'ember_splash>meteor4', ...] (slot>donor)."""
    out = []
    for m in re.finditer(r"(\w+):\[([^\[\]]*?)(?=[\]{,])", recipe or ""):
        slot = m.group(1)
        for donor in re.findall(r"([a-z]+\d)", m.group(2)):
            out.append(f"{slot}>{donor}")
    return out


def pct(a, b):
    return 0.0 if b <= 0 else 100.0 * a / b


def report(rows):
    out = []
    head = next((r for r in rows if r["ev"] == "run_start"), {})
    out.append(f"# Game log report\n\nseed {head.get('seed')} · run {json.dumps(head.get('run', {}), ensure_ascii=False)[:160]}\n")
    sess = next((r for r in rows if r["ev"] == "session"), None)
    if sess:
        st = sess.get("settings", {})
        out.append(f"Host: {sess.get('cpu')} ({sess.get('cpu_threads')} threads) · {sess.get('gpu')} · {sess.get('os')} · "
                   f"{sess.get('renderer')} · window {sess.get('window')} · max_fps {sess.get('max_fps')} · "
                   f"graphics {st.get('graphics', st.get('preset', '?'))} · upscale {st.get('upscale', '?')}\n")
    out.extend(perf_section(rows))
    pending = []
    flags_total = 0
    for r in rows:
        ev = r["ev"]
        if ev in ACTIONS:
            pending.append(r)
            continue
        if ev != "wave_end":
            continue
        out.append(f"\n## Wave {r['wave']} — {r.get('result')} · castle {r.get('castle_hp')} (−{r.get('castle_lost', 0)}) · "
                   f"mana {r.get('mana')} · stones {r.get('stones')}")
        if pending:
            out.append("Actions before/during this wave: " + "; ".join(_action(a) for a in pending))
            pending = []
        towers = r.get("towers", [])
        any_damage = any(t.get("total", 0) > 0 for t in towers)
        for t in towers:
            total = float(t.get("total", 0.0))
            flags = []
            out.append(f"- **T{t['tid']}** {t.get('body')} `{t.get('recipe')}` — {total:.0f} dmg ({t.get('real', 0):.0f} real), "
                       f"{t.get('kills', 0)} kills, overkill {pct(t.get('overkill', 0), total):.0f}%")
            ab = sorted(t.get("by_ability", {}).items(), key=lambda kv: -kv[1])
            if ab:
                out.append("  - abilities: " + ", ".join(f"{k} {pct(v, total):.0f}%" for k, v in ab[:8]))
                if pct(ab[0][1], total) > 80 and len(ab) > 1:
                    flags.append(f"DOMINANT {ab[0][0]} {pct(ab[0][1], total):.0f}%")
            nodes = t.get("by_node", {})
            if nodes:
                out.append("  - graft paths: " + ", ".join(f"{k} {pct(v, total):.1f}%" for k, v in sorted(nodes.items(), key=lambda kv: -kv[1])[:10]))
            ev_counts = t.get("events", {})
            if ev_counts:
                out.append("  - host events: " + ", ".join(f"{k} {v}" for k, v in ev_counts.items()))
            for gp in graft_paths(t.get("recipe", "")):
                slot, donor = gp.split(">")
                hit = any(slot in k and donor.rstrip("0123456789") in k for k in nodes) or any(donor.rstrip("0123456789") in k for k in nodes)
                if not hit and ev_counts.get(slot, 0) > 0:
                    flags.append(f"SILENT {gp} (host {slot} fired {ev_counts.get(slot)}×)")
            if pct(t.get("overkill", 0), total) > 30:
                flags.append("OVERKILL")
            if total == 0 and any_damage and t.get("recipe"):
                flags.append("IDLE")
            if flags:
                flags_total += len(flags)
                out.append("  - ⚑ " + " · ".join(flags))
        kinds = r.get("enemies", {})
        if kinds:
            parts = []
            for k, v in sorted(kinds.items(), key=lambda kv: -kv[1].get("spawned", 0)):
                parts.append(f"{k} {v.get('killed', 0)}/{v.get('spawned', 0)} killed, {v.get('leaked', 0)} leaked, "
                             f"life {v.get('life_s_avg', 0):.1f}s, died at {100 * v.get('progress_at_death_avg', 0):.0f}% of road")
                if v.get("spawned", 0) >= 4 and v.get("leaked", 0) / max(1, v.get("spawned", 1)) > 0.25:
                    flags_total += 1
                    parts[-1] += " ⚑ LEAKY"
            out.append("- enemies: " + "; ".join(parts))
        econ = r.get("economy", {})
        if econ:
            out.append("- income: " + ", ".join(f"{k} {v:.0f}" for k, v in sorted(econ.items(), key=lambda kv: -kv[1])))
        mp = r.get("map")
        if mp:
            out.append(f"- map: explored {mp.get('explored_pct', 0):.1f}% · structures used {mp.get('structures_used', 0)}")
        camps = r.get("camps", [])
        if camps:
            out.append("- camps: " + ", ".join(f"#{c['camp']} {c.get('archetype')} {c.get('status')} {c.get('attacks_left')}/{c.get('attacks_total')}" for c in camps))
        c = r.get("counters", {})
        quota = c.get("mini.blocked_quota", 0)
        no_target = {k: v for k, v in c.items() if k.endswith(".no_target") and v >= 10}
        if quota or no_target:
            flags_total += 1
            out.append(f"- ⚑ QUOTA blocked {quota:.0f} · NO_TARGET " + ", ".join(f"{k} {v:.0f}" for k, v in no_target.items()))
        top = sorted(((k, v) for k, v in c.items() if k.startswith(("graft_", "prop.", "status.", "kill"))), key=lambda kv: -kv[1])[:12]
        if top:
            out.append("- counters: " + ", ".join(f"{k} {v:.0f}" for k, v in top))
    if pending:
        out.append("\nActions after the last wave: " + "; ".join(_action(a) for a in pending))
    out.append(f"\n**{flags_total} flags.** Flags are heuristics for review, not verdicts.")
    return "\n".join(out) + "\n"


def _pct(vals, q):
    vals = sorted(vals)
    return vals[min(len(vals) - 1, int(len(vals) * q))] if vals else 0


def perf_section(rows):
    # windows with alt-tab time ran at the background cap (12 fps): judge only fully focused windows
    perf = [r for r in rows if r["ev"] == "perf" and r.get("background_s", 0) == 0]
    hitches = [r for r in rows if r["ev"] == "hitch" and 140 > r.get("ms", 0) or r["ev"] == "hitch" and "sections_ms" in r and sum(r["sections_ms"].values()) > 20]
    hitches = [h for h in hitches if sum(h.get("sections_ms", {}).values()) > 5]   # old logs: keep only frames the game itself made slow
    if not perf:
        return []
    out = ["\n## Performance"]
    fps = [p.get("fps", 0) for p in perf]
    p95 = [p.get("frame_ms", {}).get("p95", 0) for p in perf]
    gpu = [p.get("gpu_ms", 0) for p in perf if p.get("gpu_ms", 0) > 0]
    out.append(f"- {len(perf)} windows · fps median {_pct(fps, 0.5):.0f}, worst 5% {_pct(fps, 0.05):.0f}, min {min(fps):.0f} · "
               f"frame p95 median {_pct(p95, 0.5):.1f} ms, worst {max(p95):.1f} ms · GPU median {_pct(gpu, 0.5):.2f} ms, max {max(gpu or [0]):.2f} ms")
    out.append(f"- draw calls max {max(p.get('draw_calls_max', 0) for p in perf)} · video mem max {max(p.get('video_mem_mb', 0) for p in perf):.0f} MB · "
               f"nodes max {max(p.get('nodes', 0) for p in perf)} · orphans max {max(p.get('orphans', 0) for p in perf)} · "
               f"enemies max {max(p.get('enemies', 0) for p in perf)}")
    for p in sorted(perf, key=lambda p: p.get("fps", 0))[:5]:
        secs = ", ".join(f"{k} {v:.2f}" for k, v in p.get("sections_ms_per_frame", {}).items())
        out.append(f"  - wave {p.get('wave')} ×{p.get('speed')} zoom {p.get('zoom')}: {p.get('fps')} fps, p95 {p.get('frame_ms', {}).get('p95')} ms, "
                   f"GPU {p.get('gpu_ms')} ms, {p.get('enemies')} enemies ({p.get('enemies_on_screen')} on screen), draws {p.get('draw_calls_max')} — CPU ms/frame: {secs}")
    stuck = [r for r in rows if r["ev"] == "stuck"]
    if stuck:
        out.append(f"- ⚑ {len(stuck)} STUCK enemies (no progress for 5 s while free to walk):")
        for r in stuck[:10]:
            out.append(f"  - wave {r.get('wave')} {r.get('kind')} #{r.get('eid')} s={r.get('s')} lane {r.get('lane')} camp {r.get('camp')} pos {r.get('pos')} hp {r.get('hp')}/{r.get('max_hp')}")
    if hitches:
        out.append(f"- {len(hitches)} hitches (> 50 ms); worst:")
        for h in sorted(hitches, key=lambda h: -h.get("ms", 0))[:8]:
            secs = ", ".join(f"{k} {v:.1f}" for k, v in h.get("sections_ms", {}).items())
            out.append(f"  - {h.get('ms')} ms · wave {h.get('wave')} ×{h.get('speed')} · {h.get('enemies')} enemies — {secs}")
    return out


def _action(a):
    keep = {k: v for k, v in a.items() if k not in ("ev", "wave", "t", "clock")}
    return f"{a['ev']} {json.dumps(keep, ensure_ascii=False)[:140]}"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("log", nargs="?")
    ap.add_argument("--latest", action="store_true")
    ap.add_argument("--out")
    a = ap.parse_args()
    path = Path(a.log) if a.log else None
    if a.latest or path is None:
        logs = sorted((p for d in USER_DIRS for p in d.glob("run_*.jsonl")), key=lambda p: p.stat().st_mtime)
        if not logs:
            sys.exit(f"no logs in {USER_LOGS}")
        path = logs[-1]
    rows = [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]
    text = report(rows)
    if a.out:
        Path(a.out).write_text(text, encoding="utf-8")
    print(text)


if __name__ == "__main__":
    main()
