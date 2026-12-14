#!/usr/bin/env python3
"""Duet integration loop (user, 12 Dec 2026: "Duet renews the 3D and 2D HUD assets and pushes them; integrate all of it
into the game, fix broken sizes, check tiles/towers/UI fit, no overflow, overlap or errors; Muse implements, c1 checks,
in a loop, slowly, without stopping, independent of Claude; you tell me the state when I look").

Work copy: work/duet_int/repo — a separate git clone on branch `duet-int` (nothing is ever pushed; Claude reviews and
merges). Brief: work/duet_int/TASK.md. Per round:
  1. poll   — new commits on GitHub `duet-*` branches are fetched and merged into duet-int (a conflict goes to Codex);
  2. audit  — deterministic checks in the clone: manifest/size/reference check, import, verify_layout, full Godot
              tests, the GPU UI suite at 1920×1080 with captures (world suite too when 3D files changed);
  3. muse   — Muse Ember (#max, bwrap cage, text copy, no keys) implements the next items of NEXT.md;
  4. codex  — Codex c1 reviews Muse's diff in the clone, fixes or reverts, runs targeted checks, looks at the captures,
              writes rounds/N/REVIEW.md and a new NEXT.md (first line STATE: CONTINUE or STATE: DONE);
  5. commit — the round is committed locally in the clone; STATUS.md is updated at every phase.
Codex out of quota → Muse's own next list is used and the loop goes on (user rule: never wait for a reset).

    python3 tools/duet_int_loop.py setup
    tools/bg.sh start duet_int 86400 -- python3 tools/duet_int_loop.py run --hours 24
    python3 tools/duet_int_loop.py status
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/duet_int"
REPO = W / "repo"
ROUNDS = W / "rounds"
CAGE = W / "muse/cage"
STATE = W / "state.json"
STATUS = W / "STATUS.md"
NEXT = W / "NEXT.md"
LOGF = W / "log.jsonl"
GH = "https://github.com/Asreonn/runecraft-mvp.git"
LOCK = ["flock", str(ROOT / "work/locks/godot.lock"), "timeout", "5400", "nice", "-n", "10"]
MUSE_MODEL = "opencode-go/muse-ember-1.1-free#max"
MUSE_CFG = ROOT / "work/effect_muse/cfg"
CODEX_HOME = Path.home() / ".codex-account1"
CODEX_MODEL = "gpt-6.2-sol"
TEXT_EXT = [".gd", ".tscn", ".tres", ".json", ".md", ".py", ".sh", ".gdshader", ".gdshaderinc", ".cfg", ".txt",
            ".godot", ".csv", ".toml", ".yaml", ".yml", ".gdignore"]
UI_PREFIX = ("hudv3", "icon", "render", "portrait", "bar", "badge", "banner", "button", "card", "chip", "plaque",
             "row", "stage", "toast", "tooltip", "merchant", "intro", "coach", "control")
MODEL_EXT = (".glb", ".gltf", ".vox", ".obj", ".res", ".mesh")


# ---------------------------------------------------------------- helpers
def now() -> str:
    return time.strftime("%Y-%m-%d %H:%M:%S")


def sh(cmd, cwd=None, timeout=3600, out: Path | None = None, env=None) -> tuple[int, str]:
    try:
        r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout, env=env,
                           shell=isinstance(cmd, str))
        text, rc = r.stdout + ("\n--- stderr ---\n" + r.stderr if r.stderr.strip() else ""), r.returncode
    except subprocess.TimeoutExpired as e:
        text, rc = f"TIMEOUT after {timeout}s\n{(e.stdout or b'')[-4000:]!r}", 124
    if out:
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(text)
    return rc, text


def git(*args, timeout=600) -> tuple[int, str]:
    return sh(["git", "-C", str(REPO), *args], timeout=timeout)


def load_state() -> dict:
    if STATE.exists():
        return json.loads(STATE.read_text())
    return {"round": 0, "duet": {}, "codex_block_until": 0, "pending_merge": [], "history": []}


def save_state(st: dict) -> None:
    STATE.write_text(json.dumps(st, indent=1))


def log(rec: dict) -> None:
    rec["t"] = now()
    with open(LOGF, "a") as f:
        f.write(json.dumps(rec) + "\n")


def status(st: dict, phase: str, note: str = "") -> None:
    hist = st.get("history", [])[-8:]
    lines = [f"# Duet integration loop — status", "", f"Updated {now()} · round **{st['round']}** · phase **{phase}**",
             "", note, "", "## Duet branches merged", ""]
    for b, s in st.get("duet", {}).items():
        lines.append(f"- `{b}` @ `{s[:8]}`")
    if st.get("pending_merge"):
        lines.append(f"- pending merge (conflict, for Codex): {', '.join(st['pending_merge'])}")
    blk = st.get("codex_block_until", 0)
    lines += ["", f"Codex c1: {'blocked until ' + time.strftime('%d %b %H:%M', time.localtime(blk)) if blk > time.time() else 'available'}",
              "", "## Rounds", "", "| round | tests | layout | import | muse | codex | next |", "|---|---|---|---|---|---|---|"]
    for h in hist:
        lines.append(f"| {h.get('round')} | {h.get('tests', '-')} | {h.get('layout', '-')} | {h.get('import', '-')} | "
                     f"{h.get('muse', '-')} | {h.get('codex', '-')} | {h.get('next', '-')} |")
    if NEXT.exists():
        lines += ["", "## NEXT.md (head)", "", "```", *NEXT.read_text(errors="ignore").splitlines()[:25], "```"]
    STATUS.write_text("\n".join(lines) + "\n")


# ---------------------------------------------------------------- setup
def setup() -> None:
    W.mkdir(parents=True, exist_ok=True)
    if not REPO.exists():
        sh(["git", "clone", "--shared", "--no-checkout", str(ROOT), str(REPO)], timeout=1800)
        git("remote", "add", "gh", GH)
    rc, refs = sh(["git", "-C", str(ROOT), "for-each-ref", "--format=%(refname:short) %(objectname)", "refs/remotes/origin/duet-*"])
    st = load_state()
    branches = [l.split() for l in refs.splitlines() if l.strip()]
    if not branches:
        sys.exit("no origin/duet-* branch fetched in the main repo yet")
    first = True
    for name, sha in branches:
        b = name.split("/", 1)[1]
        git("fetch", str(ROOT), f"+refs/remotes/origin/{b}:refs/remotes/gh/{b}", timeout=1800)
        if first and git("rev-parse", "--verify", "-q", "duet-int")[0] != 0:
            git("checkout", "-b", "duet-int", f"gh/{b}", timeout=1800)
            first = False
        else:
            git("merge", "--no-edit", f"gh/{b}", timeout=1800)
        st["duet"][b] = sha
    git("config", "user.name", "duet-int loop")
    git("config", "user.email", "duet-int@localhost")
    for d in ("work", "_build", "tests/artifacts"):
        (REPO / d).mkdir(parents=True, exist_ok=True)
        (REPO / d / ".gdignore").touch()
    lk = REPO / "work/locks"
    if not lk.exists():
        lk.symlink_to(ROOT / "work/locks")
    st.setdefault("last_commit", sh(["git", "-C", str(ROOT), "rev-parse", "HEAD"])[1].strip())
    if not NEXT.exists():
        NEXT.write_text("STATE: CONTINUE\n\nStart with work list A–F of TASK.md, in order (A first).\n")
    save_state(st)
    status(st, "setup done")
    print("setup ok:", st["duet"])


# ---------------------------------------------------------------- 1 poll
def poll(st: dict) -> list[str]:
    rc, out = sh(["git", "ls-remote", "--heads", GH, "refs/heads/duet-*"], timeout=180)
    if rc != 0:
        return []
    merged = []
    for line in out.splitlines():
        if "\t" not in line:
            continue
        sha, ref = line.split("\t")
        b = ref.replace("refs/heads/", "")
        if st["duet"].get(b) == sha:
            continue
        for attempt in range(6):
            frc, _ = git("fetch", "gh", f"+refs/heads/{b}:refs/remotes/gh/{b}", timeout=7200)
            if frc == 0:
                break
            time.sleep(60)
        else:
            continue
        dirty = git("status", "--porcelain")[1].strip()
        if dirty:
            git("add", "-A")
            git("commit", "-q", "-m", f"duet-int: uncommitted work before merging {b}")
        mrc, mout = git("merge", "--no-edit", f"gh/{b}", timeout=1800)
        if mrc != 0:
            git("merge", "--abort")
            if b not in st["pending_merge"]:
                st["pending_merge"].append(b)
            log({"poll": b, "sha": sha, "merge": "conflict"})
        else:
            st["pending_merge"] = [x for x in st["pending_merge"] if x != b]
            merged.append(b)
            log({"poll": b, "sha": sha, "merge": "ok"})
        st["duet"][b] = sha
        save_state(st)
    return merged


# ---------------------------------------------------------------- 2 audit
def manifest_audit() -> str:
    lines = []
    mpath = REPO / "assets/ui/f2d/manifest.json"
    try:
        entries = json.loads(mpath.read_text())["entries"]
    except Exception as e:  # noqa: BLE001
        return f"manifest unreadable: {e}"
    ids = set(entries)
    missing, wrong = [], []
    try:
        from PIL import Image
    except ImportError:
        Image = None
    for pid, states in entries.items():
        for state, scales in states.items():
            for scale, rec in scales.items():
                f = REPO / "assets/ui/f2d" / rec["path"]
                if not f.exists():
                    missing.append(rec["path"])
                elif Image and scale == "1":
                    with Image.open(f) as im:
                        if list(im.size) != list(rec["size"]):
                            wrong.append(f"{rec['path']} file {im.size} manifest {rec['size']}")
    lines.append(f"manifest ids: {len(ids)}; missing files: {len(missing)}; size mismatches (1×): {len(wrong)}")
    lines += [f"  MISSING {m}" for m in missing[:40]] + [f"  SIZE {w}" for w in wrong[:40]]
    pat = re.compile(r'"((?:' + "|".join(UI_PREFIX) + r')\.[a-z0-9_.]+[a-z0-9_])"')
    refs = {}
    for d in ("ui", "scripts"):
        for p in (REPO / d).rglob("*.gd"):
            for m in pat.finditer(p.read_text(errors="ignore")):
                refs.setdefault(m.group(1), set()).add(str(p.relative_to(REPO)))
    unknown = {k: v for k, v in refs.items() if k not in ids and not any(i.startswith(k + ".") for i in ids)}
    lines.append(f"factory ids referenced by code: {len(refs)}; not in manifest: {len(unknown)}")
    lines += [f"  UNKNOWN {k} ← {', '.join(sorted(v))[:160]}" for k, v in sorted(unknown.items())[:60]]
    unused = sorted(i for i in ids if i not in refs and not any(i.startswith(k + ".") for k in refs))
    lines.append(f"manifest ids with no literal reference in code (may be built dynamically): {len(unused)}")
    lines.append("  " + ", ".join(unused[:120]))
    return "\n".join(lines)


def changed_files(since: str) -> list[str]:
    rc, out = git("diff", "--name-only", since, "HEAD")
    return [l for l in out.splitlines() if l.strip()] if rc == 0 else []


def gpu_suite(script: str, shots: Path, out: Path) -> tuple[int, str]:
    art = REPO / "tests/artifacts"
    env_prefix = (f"XDG_DATA_HOME={art}/xdg-data XDG_CONFIG_HOME={art}/xdg-config XDG_CACHE_HOME={art}/xdg-cache "
                  f"GODOT_SILENCE_ROOT_WARNING=1 ")
    shots.mkdir(parents=True, exist_ok=True)
    cmd = (" ".join(LOCK) + f" env {env_prefix} gamescope --backend headless -w 1920 -h 1080 -- godot --audio-driver Dummy "
           f"--path {REPO} --resolution 1920x1080 --script res://{script} -- --lang tr --shots {shots}")
    return sh(cmd, timeout=3600, out=out)


def audit(st: dict, n: int, since: str) -> dict:
    d = ROUNDS / f"{n:02d}"
    d.mkdir(parents=True, exist_ok=True)
    res = {}
    parts = [f"# Audit round {n} ({now()})", "", "## Commits since last round", "```",
             git("log", "--oneline", f"{since}..HEAD")[1][:4000] if since else "", "```", "",
             "## Factory manifest / references", "```", manifest_audit(), "```"]
    rc, out = sh(LOCK + ["bash", "tools/import_check.sh"], cwd=REPO, timeout=5400, out=d / "import.log")
    res["import"] = "ok" if rc == 0 else f"rc {rc}"
    parts += ["", f"## import_check (rc {rc})", "```", out[-2500:], "```"]
    rc, out = sh(["python3", "tools/verify_layout.py"], cwd=REPO, timeout=1200, out=d / "layout.log")
    m = re.search(r'"errors":\s*\[(.*?)\]', out, re.S)
    nerr = len(re.findall(r'"[^"]+"', m.group(1))) if m else "?"
    res["layout"] = f"{nerr} err"
    parts += ["", f"## verify_layout (rc {rc}, {nerr} errors)", "```", out[-3000:], "```"]
    rc, out = sh(LOCK + ["bash", "tests/run.sh"], cwd=REPO, timeout=5400, out=d / "tests.log")
    tot = re.findall(r"(\d+)/(\d+) checks passed", out)
    res["tests"] = f"{tot[-1][0]}/{tot[-1][1]}" if tot else f"rc {rc}"
    fails = sorted(set(l[:220] for l in out.splitlines() if l.startswith(("FAIL", "SCRIPT ERROR", "Parse Error", "ERROR:", "HARNESS_ERROR"))))
    parts += ["", f"## Godot tests (rc {rc}, {res['tests']})", "```", *fails[:120], "```"]
    rc, out = gpu_suite("tests/ui/run_ui.gd", d / "shots_ui", d / "ui_suite.log")
    uf = [l[:220] for l in out.splitlines() if re.search(r"FAIL|overlap|overflow|SCRIPT ERROR|clipp", l, re.I)]
    utot = re.findall(r"(\d+)/(\d+) checks passed", out)
    res["ui"] = f"{utot[-1][0]}/{utot[-1][1]}" if utot else f"rc {rc}"
    parts += ["", f"## GPU UI suite 1920×1080 (rc {rc}, {res['ui']}); captures in {d.relative_to(W)}/shots_ui", "```",
              *uf[:120], "```"]
    models = [f for f in changed_files(since) if f.endswith(MODEL_EXT)] if since else []
    if models:
        rc, out = gpu_suite("tests/world/run_world.gd", d / "shots_world", d / "world_suite.log")
        wf = [l[:220] for l in out.splitlines() if re.search(r"FAIL|SCRIPT ERROR", l)]
        parts += ["", f"## 3D files changed ({len(models)}) — GPU world suite (rc {rc}); captures in {d.relative_to(W)}/shots_world",
                  "```", *models[:80], "---", *wf[:80], "```"]
    (d / "audit.md").write_text("\n".join(parts) + "\n")
    return res


# ---------------------------------------------------------------- 3 muse
def build_cage(n: int) -> None:
    if CAGE.exists():
        shutil.rmtree(CAGE)
    game, base = CAGE / "game", W / "muse/b/game"
    if base.exists():
        shutil.rmtree(base)
    filt = ["--exclude=.git/", "--exclude=.godot/", "--exclude=tests/artifacts/", "--exclude=work/", "--exclude=_build/",
            "--exclude=node_modules/", "--exclude=__pycache__/", "--include=*/"]
    filt += [f"--include=*{e}" for e in TEXT_EXT] + ["--exclude=*", "--prune-empty-dirs"]
    for dst in (game, base):
        dst.mkdir(parents=True, exist_ok=True)
        sh(["rsync", "-a", *filt, f"{REPO}/", f"{dst}/"], timeout=1800)
    inp = CAGE / "inputs"
    inp.mkdir(parents=True)
    (CAGE / "reports").mkdir()
    shutil.copy(W / "TASK.md", inp / "TASK.md")
    shutil.copy(NEXT, inp / "NEXT.md")
    if (W / "DUET_REQUESTS.md").exists():
        shutil.copy(W / "DUET_REQUESTS.md", inp / "DUET_REQUESTS.md")
    shutil.copy(ROUNDS / f"{n:02d}/audit.md", inp / "audit.md")
    prev = ROUNDS / f"{n - 1:02d}/REVIEW.md"
    if prev.exists():
        shutil.copy(prev, inp / "previous_review.md")
    try:
        from PIL import Image
    except ImportError:
        Image = None
    rows = []
    for p in sorted(REPO.joinpath("assets").rglob("*")):
        if p.is_file() and p.suffix.lower() in (".png", ".webp", ".jpg") + MODEL_EXT:
            size = ""
            if Image and p.suffix.lower() in (".png", ".webp", ".jpg"):
                try:
                    with Image.open(p) as im:
                        size = f"{im.size[0]}x{im.size[1]}"
                except Exception:  # noqa: BLE001
                    size = "?"
            rows.append(f"{p.relative_to(REPO)} {size} {p.stat().st_size}B")
    (inp / "asset_index.txt").write_text("\n".join(rows) + "\n")


MUSE_PROMPT = """./game is a WRITABLE text copy of the Godot 4 game RuneCraft (code, data, docs, tests, tools, factory
JSON specs; binary assets are NOT in it — inputs/asset_index.txt lists every PNG/model with its pixel size). You cannot
run anything and cannot delete files.

Read first: inputs/TASK.md (binding brief and Claude's decisions), inputs/NEXT.md (your work list for this round, set by
the reviewer), inputs/audit.md (this round's real test/layout/import/manifest results from the game),
inputs/previous_review.md if present (what the reviewer accepted, fixed or reverted last round — do not repeat a
reverted change), game/AGENTS.md, game/docs/UI_RULES.md.

Implement the items of NEXT.md in order, as many as you can finish carefully this round. Fix the real failures in
audit.md first (parse errors, failing checks, missing manifest ids, size mismatches, overflow/overlap). Keep every
edited GDScript parseable (no dangling names, preloads or vars; Godot 4.7 syntax). For a size problem compare the size
in code with the published size (asset_index.txt / the manifest `size`) and fix the code or the factory JSON spec at
1:1 — never stretch. Add or extend a regression check in the matching tests/test_*.gd for each code fix. Do not make
visual design decisions: list open visual questions instead. NEVER edit, regenerate or add files under assets/ or
tools/asset_factory_2d/ (we use Duet's art exactly as delivered): make the code fit the asset; a wrong or missing
asset goes into reports/duet_requests.md (asset id, problem, evidence). Only exception: tower/structure portraits
rendered from Duet's models by the steps in inputs/TASK.md (you cannot run them; list them for the reviewer). To remove a file, empty it and list it in
reports/delete_list.txt (`path # reason`).

Write reports/muse.md: table item → done (files, what) / skipped (why); open visual questions; then a section
"## Proposed next" (the next concrete items with file and acceptance). End the report with the line REPORT COMPLETE."""


def muse(st: dict, n: int) -> str:
    build_cage(n)
    status(st, "muse", "Muse Ember is implementing NEXT.md items")
    t0 = time.time()
    rc, out = sh([str(ROOT / "tools/oc_cage.sh"), str(CAGE), str(MUSE_CFG), MUSE_MODEL, MUSE_PROMPT],
                 timeout=3 * 3600)
    d = ROUNDS / f"{n:02d}"
    (d / "muse_transcript.txt").write_text(out[-200000:])
    rep = CAGE / "reports/muse.md"
    done = rep.exists() and "REPORT COMPLETE" in rep.read_text(errors="ignore")
    if rep.exists():
        shutil.copy(rep, d / "muse.md")
    if (CAGE / "reports/duet_requests.md").exists():
        shutil.copy(CAGE / "reports/duet_requests.md", d / "duet_requests.md")
    diff = subprocess.run(["diff", "-ruN", "--exclude=.gdignore", "b/game", "cage/game"], cwd=W / "muse",
                          capture_output=True, text=True, timeout=900).stdout
    (d / "muse.diff").write_text(diff)
    applied = "no diff"
    if diff.strip():
        prc, pout = sh(["patch", "-p2", "--forward", "--no-backup-if-mismatch", "-r", str(d / "muse.rej"), "-d", str(REPO),
                        "-i", str(d / "muse.diff")], timeout=900)
        applied = "applied" if prc == 0 else f"patch rc {prc}"
        (d / "muse_patch.log").write_text(pout)
    dl = CAGE / "reports/delete_list.txt"
    if dl.exists():
        shutil.copy(dl, d / "delete_list.txt")
        for line in dl.read_text(errors="ignore").splitlines():
            path = line.split("#")[0].strip().removeprefix("game/")
            tgt = (REPO / path).resolve()
            if path and str(tgt).startswith(str(REPO) + "/") and tgt.is_file() and ".git" not in tgt.parts:
                tgt.unlink()
                uid = tgt.with_name(tgt.name + ".uid")
                if uid.exists():
                    uid.unlink()
    log({"round": n, "muse": "done" if done else "incomplete", "s": round(time.time() - t0), "patch": applied})
    return ("ok" if done else "incomplete") + f", {applied}"


# ---------------------------------------------------------------- 4 codex
CODEX_PROMPT = """You are the reviewer/fixer (Codex c1) of the Duet integration loop, round {n}. Work ONLY in this git
clone (work/duet_int/repo, branch duet-int). You may use git here for status/diff/checkout/merge; never commit, never
push, never touch any other folder except writing your two output files.

Read: {w}/TASK.md (binding brief + Claude's decisions), {d}/audit.md (this round's real results: tests, layout, import,
manifest, GPU UI suite), {d}/muse.md (what Muse says it did), {w}/NEXT.md (the list Muse worked from).
{merge}
1. Review Muse's uncommitted changes (`git status`, `git diff`) hunk by hunk against TASK.md. Keep correct ones, fix
   wrong ones, revert harmful ones (`git checkout -- <file>` or edit). Muse cannot run anything: check every edited
   GDScript parses.
2. Fix what audit.md shows broken if Muse did not (parse errors and failing checks first). Keep fixes small and generic.
3. Verify with targeted runs, always under the lock:
   `flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 bash tests/run.sh -- --only <name>`,
   `python3 tools/verify_layout.py`. No GPU runs (the loop does them next round). Look at the captures in
   {d}/shots_ui/ (open the PNGs) for overflow, overlap, clipping, stretched art, wrong sizes; note each finding with
   the capture name.
4. Write {d}/REVIEW.md (English, short): per Muse item accepted / fixed / reverted (why); your own fixes; checks you ran
   with exact results; capture findings; open visual questions (do not decide them).
4b. Never edit, regenerate, publish or add art (anything under assets/, tools/asset_factory_2d/, no factory publish or
   render tools) — except the portrait renders from Duet's models that TASK.md describes: Duet's assets are used exactly as delivered and the loop reverts such changes. A wrong or missing
   asset → append it to {w}/DUET_REQUESTS.md (id, problem, evidence, what Duet should deliver); also merge in any
   items from {d}/duet_requests.md (Muse's list).
5. Overwrite {w}/NEXT.md: first line exactly `STATE: CONTINUE` or `STATE: DONE` (DONE only when TASK.md work list
   A–F has nothing left for the current Duet push and the audit is clean), then the next 5–15 concrete items for Muse,
   most important first, each with file(s), what to change and how to verify. Keep a section "## Open visual
   questions (for Claude)" that carries over unanswered ones."""


def codex(st: dict, n: int) -> str:
    if st.get("codex_block_until", 0) > time.time():
        return "blocked"
    d = ROUNDS / f"{n:02d}"
    merge = ""
    if st.get("pending_merge"):
        merge = ("0. A Duet merge conflicted: run `git merge --no-edit gh/" + "`, `git merge --no-edit gh/".join(st["pending_merge"])
                 + "` and resolve every conflict (keep Duet's art and the loop's fixes; when unsure keep Duet's side and "
                 "note it), then continue. Do not commit; the loop commits.\n")
    prompt = CODEX_PROMPT.format(n=n, w=W, d=d, merge=merge)
    status(st, "codex", "Codex c1 is reviewing Muse's diff and running checks")
    env = {k: v for k, v in __import__("os").environ.items() if not k.startswith("CLAUDE")}
    env["CODEX_HOME"] = str(CODEX_HOME)
    t0 = time.time()
    cmd = ["nice", "-n", "5", "codex", "--no-daemon", "exec", "-C", str(REPO), "--add-dir", str(W), "--add-dir",
           str(ROOT / "work/locks"), "--skip-git-repo-check", "-m", CODEX_MODEL, "-c", "model_reasoning_effort=high",
           "-c", 'sandbox_mode="danger-full-access"', "-c", 'approval_policy="never"', "--json", "-o", str(d / "codex_last.md"),
           prompt]
    try:
        r = subprocess.run(cmd, cwd=REPO, capture_output=True, text=True, timeout=4 * 3600, env=env, stdin=subprocess.DEVNULL)
        out, rc = r.stdout + "\n--- stderr ---\n" + r.stderr, r.returncode
    except subprocess.TimeoutExpired:
        out, rc = "TIMEOUT", 124
    (d / "codex.jsonl").write_text(out[-400000:])
    if re.search(r"usage limit|rate.?limit|hit your limit|quota", out[-20000:], re.I) and not (d / "REVIEW.md").exists():
        st["codex_block_until"] = time.time() + 3 * 3600
        save_state(st)
        log({"round": n, "codex": "quota", "s": round(time.time() - t0)})
        return "quota"
    if st.get("pending_merge") and git("rev-parse", "-q", "--verify", "MERGE_HEAD")[0] == 0 and "<<<<<<<" not in git("diff")[1]:
        st["pending_merge"] = []
    log({"round": n, "codex": rc, "s": round(time.time() - t0), "review": (d / "REVIEW.md").exists()})
    return "ok" if (d / "REVIEW.md").exists() else f"rc {rc}, no review"


# ---------------------------------------------------------------- 5 commit
GUARDED = ["assets", "tools/asset_factory_2d", ".gitignore"]


# User decision 12 Dec (docs/reports/DUET_HANDOFF_2026-12-12.md): the loop renders portraits from Duet's models.
RENDER_OK = ("assets/ui/bodies/", "assets/ui/structures/", "assets/ui/f2d/portrait.", "assets/ui/f2d/render.structure",
             "assets/ui/f2d/manifest.json")


def guard_assets() -> list[str]:
    """User, 12 Dec: Duet's assets are used as they are; the loop never produces or edits art (portrait renders from
    Duet's models excepted). Undo any other change."""
    ok = lambda f: f.startswith(RENDER_OK)  # noqa: E731
    changed = [l for l in git("diff", "--name-only", "HEAD", "--", *GUARDED)[1].splitlines() if l.strip() and not ok(l)]
    if changed:
        git("checkout", "HEAD", "--", *changed)
    new = [l for l in git("ls-files", "--others", "--exclude-standard", "--", *GUARDED)[1].splitlines()
           if l.strip() and not ok(l)]
    for f in new:
        (REPO / f).unlink(missing_ok=True)
    return changed + new


def commit(n: int, summary: str) -> None:
    if "<<<<<<<" in git("diff")[1]:
        return
    undone = guard_assets()
    if undone:
        log({"round": n, "guard_reverted": undone[:50]})
    git("add", "-A")
    git("commit", "-q", "-m", f"duet-int round {n}: {summary}"[:200])


def next_state() -> str:
    return NEXT.read_text(errors="ignore").splitlines()[0].strip() if NEXT.exists() else "STATE: CONTINUE"


def run(hours: float) -> None:
    deadline = time.time() + hours * 3600
    st = load_state()
    me = Path(__file__).resolve()
    stamp = me.stat().st_mtime
    while time.time() < deadline:
        if me.stat().st_mtime != stamp:          # the script was edited: continue with the new code
            log({"reexec": True})
            os.execv(sys.executable, [sys.executable, str(me), "run", "--hours", str(max(0.1, (deadline - time.time()) / 3600))])
        merged = poll(st)
        if next_state() == "STATE: DONE" and not merged and not st.get("pending_merge"):
            status(st, "idle", "Work list done for the current Duet push; polling GitHub for new Duet commits every 20 min.")
            time.sleep(1200)
            continue
        if merged and next_state() == "STATE: DONE":
            NEXT.write_text("STATE: CONTINUE\n\nNew Duet commits merged: " + ", ".join(merged)
                            + ". Integrate them: work list A–F of TASK.md for the new files.\n")
        st["round"] += 1
        n = st["round"]
        since = st.get("last_commit") or ""
        save_state(st)
        status(st, "audit", "deterministic checks: manifest, import, layout, full Godot tests, GPU UI suite")
        rec = {"round": n, **audit(st, n, since)}
        rec["muse"] = muse(st, n)
        rec["codex"] = codex(st, n)
        d = ROUNDS / f"{n:02d}"
        if rec["codex"] in ("blocked", "quota") or not (d / "REVIEW.md").exists():
            rep = (d / "muse.md").read_text(errors="ignore") if (d / "muse.md").exists() else ""
            prop = rep.split("## Proposed next", 1)[1].replace("REPORT COMPLETE", "") if "## Proposed next" in rep else ""
            NEXT.write_text("STATE: CONTINUE\n\n(Codex unavailable this round; Muse's own proposal + audit failures)\n"
                            + prop + "\n\nAlso fix every failure in the next audit.md first.\n")
        rec["next"] = next_state().replace("STATE: ", "")
        commit(n, f"tests {rec.get('tests')} layout {rec.get('layout')} muse {rec['muse']} codex {rec['codex']}")
        st["last_commit"] = git("rev-parse", "HEAD")[1].strip()
        st.setdefault("history", []).append(rec)
        save_state(st)
        log(rec)
        status(st, "round done", f"round {n} committed in the clone")
    status(st, "stopped", "deadline reached")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["setup", "run", "status"])
    ap.add_argument("--hours", type=float, default=24)
    a = ap.parse_args()
    if a.cmd == "setup":
        setup()
    elif a.cmd == "run":
        run(a.hours)
    else:
        print(STATUS.read_text() if STATUS.exists() else "no status yet")


if __name__ == "__main__":
    main()
