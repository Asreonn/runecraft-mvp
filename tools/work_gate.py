"""Evidence for deleting old agent work copies (user, 11 Dec 2026: "let the free model check, delete accordingly";
docs: work/refactor_plan/REFACTOR_PLAN.md batch 1 gates R/D/N). For each work/<task>/ copy (protected ones skipped):
size, dates, files, REPORT/STATUS/resolution tails, and for repo copies every file changed between repo_base and repo
with whether the live game file equals the copy's version (merged) or a short diff of copy vs live; for *.diff files a
`patch -R --dry-run` against the live tree. A free model reads the evidence and decides DELETE / KEEP per copy.

    python3 tools/work_gate.py OUT_DIR
"""
import filecmp
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / "work"
PROTECTED = {"locks", "review_fixes", "trail_fixes", "refactor_plan", "muse_jobs", "effect_muse", "effect_audit",
             "rejected_models_2026-12-10", "struct_edit", "merchants_v4", "balance_free", "gate_muse"}
SKIP_DIRS = {".godot", "__pycache__", "artifacts", "node_modules", ".git"}


def sh(cmd: list[str], cwd=None, limit=4000) -> str:
    try:
        r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=600)
        return (r.stdout + r.stderr)[:limit]
    except Exception as e:  # noqa: BLE001
        return f"ERROR {e}"


def changed_files(base: Path, repo: Path) -> list[str]:
    out = []
    for p in repo.rglob("*"):
        if not p.is_file() or any(part in SKIP_DIRS for part in p.relative_to(repo).parts):
            continue
        rel = p.relative_to(repo)
        b = base / rel
        if not b.exists() or not filecmp.cmp(b, p, shallow=False):
            out.append(str(rel))
    for p in base.rglob("*"):
        if p.is_file() and not any(part in SKIP_DIRS for part in p.relative_to(base).parts):
            if not (repo / p.relative_to(base)).exists():
                out.append(str(p.relative_to(base)) + "  (deleted in copy)")
    return sorted(out)


def evidence(d: Path) -> str:
    L = [f"# {d.name}", ""]
    L.append("size: " + sh(["du", "-sh", str(d)]).split()[0])
    L.append("newest file: " + sh(["bash", "-c", f"find '{d}' -type f -printf '%TY-%Tm-%Td\\n' 2>/dev/null | sort | tail -1"]).strip())
    L.append("top level: " + ", ".join(sorted(p.name for p in d.iterdir())[:40]))
    for name in ("REPORT.md", "CLAUDE_RESOLUTION.md", "CHANGES.md", "DONE.md", "STATE.md", "QA.md", "RESULT.md"):
        f = d / name
        if f.exists():
            t = f.read_text(errors="ignore")
            L += ["", f"## {name} (first 25 + last 15 lines)", "```", "\n".join(t.splitlines()[:25]), "…",
                  "\n".join(t.splitlines()[-15:]), "```"]
    for f in sorted(d.glob("*.diff"))[:3]:
        L += ["", f"## {f.name}: reverse-apply check on the live tree (`patch -R --dry-run`)", "```",
              sh(["patch", "-p2" if "a/repo_base/" in f.read_text(errors="ignore")[:4000] else "-p1", "-R", "--dry-run", "-f",
                  "-i", str(f)], cwd=ROOT, limit=1500), "```"]
    repo, base = d / "repo", d / "repo_base"
    if repo.is_dir() and base.is_dir():
        ch = changed_files(base, repo)
        L += ["", f"## repo vs repo_base: {len(ch)} changed files"]
        for rel in ch[:60]:
            if rel.endswith("(deleted in copy)"):
                live = ROOT / rel.split("  (")[0]
                L.append(f"- {rel}: live {'EXISTS' if live.exists() else 'gone too'}")
                continue
            live = ROOT / rel
            if not live.exists():
                L.append(f"- {rel}: NOT IN LIVE TREE")
            elif filecmp.cmp(live, repo / rel, shallow=False):
                L.append(f"- {rel}: live == copy (merged)")
            else:
                dd = sh(["diff", "-u", str(repo / rel), str(live)], limit=900)
                L.append(f"- {rel}: live differs from copy; first lines of `diff copy live`:\n```\n{dd}\n```")
        if len(ch) > 60:
            L.append(f"- … {len(ch) - 60} more")
    elif repo.is_dir():
        L.append("\nrepo/ without repo_base: no baseline to diff")
    return "\n".join(L) + "\n"


def main() -> None:
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    n = 0
    only = set(sys.argv[2:])
    for d in sorted(WORK.iterdir()):
        if only and d.name not in only:
            continue
        if not d.is_dir() or d.name in PROTECTED:
            continue
        (out / f"{d.name}.md").write_text(evidence(d))
        n += 1
        print(d.name, flush=True)
    print("copies:", n)


if __name__ == "__main__":
    main()
