"""Which UI code and art can the game actually reach? (user, 11 Dec 2026: "remove every old UI element, old grade
indicators, old components — everything that is not visible in the game now").

Static reachability from the game's entry points (project.godot main scene + autoloads, main.tscn):
  * follows res:// paths in .gd / .tscn / .tres (preload, load, ext_resource), class_name uses, and directories
    loaded with a formatted path ("res://ui/%s.gd" marks every file of that directory as reachable);
  * an asset file (assets/ui, fonts, ui shaders) is reachable when a reachable script, scene or data JSON names its
    path, its file name or its stem, or when a literal prefix in reachable code ("icon_ab_", "rune/button__") plus an
    id that exists in data/ or reachable code forms the stem.
Output: tests/artifacts/ui_reach/report.json + report.md — reachable / test-only / tool-only / unreachable lists.
It never deletes anything.

    python3 tools/ui_reachability.py
"""
from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "tests/artifacts/ui_reach"
CODE_DIRS = ["scripts", "ui", "shaders", "addons"]
RES = re.compile(r'res://([A-Za-z0-9_./%\-]+)')
CLASS_DEF = re.compile(r'^class_name\s+(\w+)', re.M)
STR = re.compile(r'"([A-Za-z0-9_./\-]{3,})"')


def read(p: Path) -> str:
    try:
        return p.read_text(errors="ignore")
    except Exception:
        return ""


def main() -> None:
    files = [p for d in CODE_DIRS for p in (ROOT / d).rglob("*") if p.suffix in (".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc")]
    rel = {str(p.relative_to(ROOT)): p for p in files}
    classes = {}
    for r, p in rel.items():
        if p.suffix == ".gd":
            for m in CLASS_DEF.finditer(read(p)):
                classes[m.group(1)] = r
    proj = read(ROOT / "project.godot")
    roots = set(m.group(1) for m in RES.finditer(proj))
    roots.add("main.tscn")
    reach: set[str] = set()
    dyn_dirs: set[str] = set()
    queue = [r for r in roots]
    while queue:
        r = queue.pop()
        if r in reach:
            continue
        reach.add(r)
        p = ROOT / r
        text = read(p)
        for m in RES.finditer(text):
            target = m.group(1)
            if "%" in target:
                dyn_dirs.add(target.rsplit("/", 1)[0])
                continue
            for cand in (target, target.split("::")[0]):
                if (ROOT / cand).exists() and cand not in reach:
                    queue.append(cand)
        if p.suffix == ".gd":
            for name, cr in classes.items():
                if cr not in reach and re.search(r'\b' + name + r'\b', text):
                    queue.append(cr)
    for d in dyn_dirs:
        for p in (ROOT / d).glob("*"):
            r = str(p.relative_to(ROOT))
            if p.suffix in (".gd", ".tscn", ".tres") and r not in reach:
                reach.add(r)
    # reachable text corpus for asset names: reachable code + every data JSON
    corpus = "\n".join(read(ROOT / r) for r in reach)
    data_corpus = "\n".join(read(p) for p in (ROOT / "data").rglob("*.json"))
    words = set(STR.findall(corpus)) | set(STR.findall(data_corpus))
    ids = set(re.findall(r'"([a-z][a-z0-9_]{1,40})"', data_corpus + corpus))
    prefixes = set(w for w in words if w.endswith(("_", "/", "__")) and len(w) >= 3)
    full = corpus + "\n" + data_corpus
    assets = [p for d in ("assets/ui", "fonts") for p in (ROOT / d).rglob("*") if p.is_file() and p.suffix not in (".import", ".uid")]
    res = {"reachable": [], "unreachable": []}
    for p in assets:
        r = str(p.relative_to(ROOT))
        stem = p.stem
        name = p.name
        sub = str(p.relative_to(ROOT / r.split("/")[0])) if "/" in r else name
        stem_rel = str(Path(r).with_suffix("")).replace("assets/ui/", "")
        hit = r in full or name in full or stem_rel in full or re.search(r'(?<![A-Za-z0-9_])' + re.escape(stem) + r'(?![A-Za-z0-9_])', full)
        if not hit:
            for pre in prefixes:
                base = pre.rsplit("/", 1)[-1]
                if base and stem.startswith(base) and stem[len(base):] in ids:
                    hit = True
                    break
        res["reachable" if hit else "unreachable"].append(r)
    ui_code = [r for r in rel if r.startswith("ui/") and r.endswith((".gd", ".tscn"))]
    code_unreach = sorted(r for r in ui_code if r not in reach)

    def users(target: str, roots_dir: str) -> list[str]:
        out = []
        for p in (ROOT / roots_dir).rglob("*.gd"):
            if target in read(p):
                out.append(str(p.relative_to(ROOT)))
        return out
    code_rows = []
    for r in code_unreach:
        code_rows.append({"file": r, "tests": users(r, "tests")[:4], "tools": users(r, "tools")[:4]})
    OUT.mkdir(parents=True, exist_ok=True)
    report = {"reachable_scripts": len(reach), "dynamic_dirs": sorted(dyn_dirs), "ui_code_unreachable": code_rows,
              "assets_unreachable": sorted(res["unreachable"]), "assets_reachable_count": len(res["reachable"])}
    (OUT / "report.json").write_text(json.dumps(report, indent=1))
    size = sum((ROOT / r).stat().st_size for r in res["unreachable"])
    lines = [f"# UI reachability ({len(reach)} reachable game files)", "",
             f"Unreachable UI code: {len(code_rows)} · unreachable assets: {len(res['unreachable'])} "
             f"({size / 1048576:.1f} MB) · reachable assets: {len(res['reachable'])}", "", "## UI code not reachable from the game", ""]
    for row in code_rows:
        lines.append(f"- `{row['file']}` — tests: {', '.join(row['tests']) or '-'} · tools: {', '.join(row['tools']) or '-'}")
    lines += ["", "## Assets not named by reachable code or data", ""] + [f"- `{a}`" for a in sorted(res["unreachable"])]
    (OUT / "report.md").write_text("\n".join(lines) + "\n")
    print(lines[2])
    print("dynamic dirs:", sorted(dyn_dirs))


if __name__ == "__main__":
    main()
