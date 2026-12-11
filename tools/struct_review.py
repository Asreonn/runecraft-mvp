"""Structure review by free models (user, 10 Dec 2026): every structure module critiqued one by one in four areas by
three different free vision models each (12 reviews per module), then a text model merges them into an edit list that
keeps only issues several reviewers saw. Models run only through tools/oc_cage.sh (bubblewrap, --standalone, no tools
for reviewers). Nothing here touches the game; Claude reviews and installs.

    python3 tools/struct_review.py review [--jobs 4] [--only a,b]   # 12 reviews per module (resumable)
    python3 tools/struct_review.py merge  [--only a,b]               # reviews -> EDITS per module
    python3 tools/struct_review.py status                             # progress (for status reports)

Inputs: work/struct_review/cage/renders/<module>.png (two corner views, tools/struct_review_shots.gd + compose.py) and
cage/renders/family_<family>.png. Outputs: work/struct_review/cage/reviews/<module>/<area>__<model>.md, cage/edits/<module>.md.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / "work/struct_review"
CAGE = W / "cage"
CAGE_SH = ROOT / "tools/oc_cage.sh"
LOG = W / "log.jsonl"
_lock = threading.Lock()

GAME = ("Game: RuneCraft, a bright fantasy VOXEL tower-defence game seen from a FIXED 45-degree diagonal camera; a "
        "structure is about 150-300 px tall on screen. The image shows ONE structure model inside the real game scene "
        "(grass, a dirt road, game light) from two opposite corners: view A (left half) and view B (right half). The "
        "road and grass are the game's ground, not part of the model.")

FAMILY = {
    "castle": "the player's castle family: cream stone walls, marble cornices, stepped royal-blue roofs, gold accents, "
              "cyan rune magic; one noble, warm castle town.",
    "world": "world structures found on the map: weathered stone, timber, cloth, moss, rune light; friendly fantasy "
             "landmarks, chunky and readable.",
    "stall": "travelling merchant stalls: timber frame, coloured cloth awning, goods on the counter; friendly market.",
    "camp": "the enemy war-camp kit: dark weathered timber, crimson war-cloth, cream canvas, black iron; menacing but "
            "chunky and readable.",
}

MODULES = {
    "castle5": ("castle", "the player's royal castle, the heart of the base: crenellated walls with four corner towers, a "
                "big gate facing the road, a central keep taller than the towers, a glowing cyan rune crystal above it."),
    "castle5_temple": ("castle", "the castle's temple wing: white columns in front of a hall under a blue tiled gable "
                       "roof, a lit doorway up steps, two empty braziers (their fire is a later VFX)."),
    "castle5_mine": ("castle", "the castle's treasury mine: a timber-framed mine mouth in a rock face, a rail cart full of "
                     "glowing cyan crystals and gold coming out of it, a winch."),
    "castle5_booth_smith": ("castle", "a castle-town market booth of the tower merchant / smith: a forge and anvil are its goods."),
    "castle5_booth_runesmith": ("castle", "a castle-town market booth of the rune merchant: shelves of glowing rune cubes."),
    "castle5_booth_packer": ("castle", "a castle-town market booth of the chest packer: a pile of treasure chests."),
    "castle5_booth_keeper": ("castle", "a castle-town market booth of a curiosity dealer (also gambler, priest, money "
                             "changer): a glowing orb on a pedestal with relics."),
    "castle5_house_a": ("castle", "a small cosy one-storey town house: door, two lit windows, a chimney, a flower box."),
    "castle5_house_b": ("castle", "a narrow two-storey town house with a timber-framed upper floor and a small balcony."),
    "castle5_lamp": ("castle", "a street lamp of the castle town: a post with a lantern head."),
    "altar2": ("world", "an ancient altar of blessing: a stepped stone plaza up to a carved altar with glowing runes, "
               "corner pillars, a golden frame over the altar."),
    "cave2": ("world", "a cave in a rocky hill (a dungeon to delve): a dark arched mouth framed with timber, glowing "
              "crystals and a mine cart at the entrance, a path leading in."),
    "caravan3": ("world", "a merchant caravan: a covered wagon with a big cream canvas hood and wooden wheels, cargo "
                 "crates and barrels."),
    "tribe3": ("world", "a nomad tribe's camp: two or three small huts around a fire, a carved totem, a low fence."),
    "runestone2": ("world", "a holy runestone: a tall narrow monolith with big glowing cyan rune glyphs on a stepped base."),
    "seraph_standard": ("world", "the seraph's standard: a small holy white-and-gold standard with a winged emblem, "
                        "marking a seraph trial."),
    "stall_castle": ("stall", "the castle merchant's own stall: a royal blue-roofed stone booth selling towers and runes."),
    "stall_rune_trader": ("stall", "a rune trader's stall: shelves of glowing rune cubes are the goods."),
    "stall_tower_architect": ("stall", "a tower architect's stall: miniature towers and a blueprint, a little crane."),
    "stall_relic_dealer": ("stall", "a relic dealer's stall: relics and a glowing artifact on display."),
    "stall_gambler": ("stall", "a gambler's stall: giant dice and games of chance."),
    "camp4_gate": ("camp", "the enemy camp's entrance: a heavy log gate between two palisade posts, war cloth on top."),
    "camp4_gate_b": ("camp", "an enemy camp gate (variant b)."),
    "camp4_gate_c": ("camp", "an enemy camp gate (variant c), reinforced with iron."),
    "camp4_wall": ("camp", "a straight log palisade of sharpened stakes of uneven height bound with iron bands."),
    "camp4_tower": ("camp", "an enemy watchtower: a platform on braced log legs, a ladder, a roof, a fire basket."),
    "camp4_tower_b": ("camp", "an enemy watchtower (variant b)."),
    "camp4_tower_c": ("camp", "a lower enemy lookout tower (variant c)."),
    "camp4_tent_big": ("camp", "a big red A-frame war tent with an open door flap."),
    "camp4_tent_small": ("camp", "a small cream A-frame tent with red trim and a bedroll in front."),
    "camp4_tent_round": ("camp", "a ROUND yurt: circular canvas wall, low stepped round red roof, a door."),
    "camp4_command_tent": ("camp", "the warlord's command pavilion, the biggest tent, with a war-map table and banners."),
    "camp4_fire": ("camp", "a camp fire: a fire in a ring of stones, a cooking pot, log benches."),
    "camp4_barricade": ("camp", "a cheval-de-frise: crossed sharpened stakes pointing outwards on a low mound."),
    "camp4_barricade_b": ("camp", "a barricade (variant b) of stakes and planks."),
    "camp4_banner": ("camp", "a war banner: a pole on a heavy base with a large red banner."),
    "camp4_rack": ("camp", "an OPEN weapon rack holding spears, axes and a round shield."),
    "camp4_supplies": ("camp", "a pile of camp supplies: crates, barrels and sacks under a red tarp."),
    "camp4_cage": ("camp", "a prisoner cage of thick dark bars with a door."),
    "camp4_drum": ("camp", "a big round war drum on a stand."),
    "camp4_siege": ("camp", "a catapult: a throwing arm with a boulder in its bucket on a wheeled frame."),
    "camp4_totem": ("camp", "a tall carved war totem of stacked fierce faces with horns on top."),
}

OUT_FMT = ("Answer in English, concise. Format:\n"
           "SCORE: <1-10>\n"
           "FINDINGS:\n"
           "1. [high|med|low] <where: which part, view A/B> — <what is wrong> — FIX: <concrete change in voxel/block "
           "terms: add/remove/move/resize/recolour which part>\n"
           "(at most 6 findings, most important first; only things you can actually SEE in the image; no praise, no "
           "generic advice)")

AREAS = {
    "readability": lambda m: (
        f"{GAME}\nTASK (readability, blind): first write GUESS: what this structure is, in at most five words, without "
        f"any hint. Then list what makes it hard to identify at game zoom: ambiguous silhouette, unclear main object, "
        f"orphan or floating cubes nobody can name, clutter, parts too small to read.\n{OUT_FMT}"),
    "intent": lambda m: (
        f"{GAME}\nTHIS STRUCTURE IS MEANT TO BE: {MODULES[m][1]}\nTASK (intent): does the model tell this story at a "
        f"glance? Which intended elements are missing, too small, hidden or wrong; what reads as something else; what "
        f"would make its purpose obvious in one second?\n{OUT_FMT}"),
    "consistency": lambda m: (
        f"{GAME}\nTHIS STRUCTURE IS: {MODULES[m][1]}\nIt belongs to the family: {FAMILY[MODULES[m][0]]}\nThe SECOND "
        f"image is a contact sheet of the other pieces of the same family.\nTASK (consistency): does this piece match "
        f"its family in style, palette, materials, level of detail, proportions and scale (relative sizes)? List what "
        f"breaks the family look.\n{OUT_FMT}"),
    "quality": lambda m: (
        f"{GAME}\nTHIS STRUCTURE IS: {MODULES[m][1]}\nTASK (construction quality): inspect it like a voxel artist. "
        f"Parts floating in the air or not touching what holds them, holes/gaps, broken or accidental asymmetry, "
        f"noisy single-voxel speckle, poles too thin, clipping/overlapping parts, awkward proportions, messy edges, "
        f"empty unused areas.\n{OUT_FMT}"),
}

AREAS["general"] = lambda m: (
    f"{GAME}\nTHIS STRUCTURE IS MEANT TO BE: {MODULES[m][1]}\nIt belongs to the family: {FAMILY[MODULES[m][0]]}\n"
    f"The SECOND image is a contact sheet of the other pieces of the same family.\n"
    f"TASK (general review): write GUESS: what you would call it at first sight. Then judge it as a voxel artist on: "
    f"readability (one-second test at game zoom), intent (does it tell what it is meant to be; missing or wrong "
    f"elements), consistency with its family (style, palette, proportions, scale), and construction quality (parts "
    f"floating in the air, gaps, accidental asymmetry, single-voxel noise, too-thin parts, clipping, empty areas).\n"
    f"{OUT_FMT}")

# Free vision models that read images inside the cage (probed 10 Dec 2026). Three distinct models per area, rotating.
V = {"muse": "opencode/muse-ember-1.1-free", "muse_go": "opencode-go/muse-ember-1.1-free",
     "nemotron": "opencode/nemotron-3.5-super-vl-free", "hy4": "opencode/hy4-flash-free",
     "subq": "opencode/subq-savant-1.4-free"}
# Muse Ember is kept for the edits (its free quota ran out once during reviews): reviews use the three other models;
# files already written by Muse keep their slot names.
AREA_MODELS = {"readability": ["nemotron", "hy4", "subq"], "intent": ["nemotron", "hy4", "subq"],
               "consistency": ["hy4", "subq", "nemotron"], "quality": ["subq", "nemotron", "hy4"]}
FALLBACK = ["hy4", "subq", "nemotron"]
# User (10 Dec 2026, after the shared opencode free quota ran out): "these two models do it directly, two general
# reviews per module" -> one general review each by the two free vision models still open on opencode-go.
V["subq_go"] = "opencode-go/subq-savant-1.4-free"
AREA_MODELS["general"] = ["muse_go", "subq_go"]
GENERAL_FALLBACK = {"muse_go": "subq_go", "subq_go": "muse_go"}
MERGER = ["opencode/deepseek-v4.1-flash-free", "opencode/seaglass-alpha-free", "opencode/muse-ember-1.1-free"]


def log(row: dict) -> None:
    row["t"] = time.strftime("%H:%M:%S")
    with _lock, LOG.open("a") as f:
        f.write(json.dumps(row) + "\n")


def cage_call(model: str, prompt: str, files: list[str], cfg: str = "cfg_review", timeout: int = 420) -> str:
    try:
        r = subprocess.run([str(CAGE_SH), str(CAGE), str(W / cfg), model, prompt, *files], capture_output=True,
                           text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return ""
    out = r.stdout.replace("\x1b[0m", "")
    lines = [ln for ln in out.splitlines() if not ln.startswith("> ") and "build ·" not in ln]
    text = "\n".join(lines).strip()
    if "Error:" in r.stdout[:400] or not text:
        return ""
    return text


def review_one(m: str, area: str, key: str) -> None:
    dst = CAGE / "reviews" / m / f"{area}__{key}.md"
    if dst.exists() and dst.stat().st_size > 40:
        return
    dst.parent.mkdir(parents=True, exist_ok=True)
    files = [f"renders/{m}.png"]
    if area in ("consistency", "general"):
        files.append(f"renders/family_{MODULES[m][0]}.png")
    if area == "general":
        tried = [key, key, GENERAL_FALLBACK[key]]
    else:
        tried = [key] + [k for k in FALLBACK if k != key and k not in AREA_MODELS[area]] + [k for k in FALLBACK if k != key]
    for k in tried:
        t0 = time.time()
        text = cage_call(V[k], AREAS[area](m), files)
        ok = "FINDINGS" in text.upper() or "SCORE" in text.upper()
        log({"module": m, "area": area, "slot": key, "model": V[k], "ok": ok, "s": round(time.time() - t0)})
        if ok:
            dst.write_text(f"<!-- model: {V[k]} area: {area} -->\n{text}\n")
            return
    log({"module": m, "area": area, "slot": key, "failed": True})


def cmd_general(jobs: int, only: list[str]) -> None:
    tasks = [(m, "general", k) for m in MODULES if (not only or m in only) and m != "castle5_mine"
             for k in AREA_MODELS["general"]]
    with ThreadPoolExecutor(max_workers=jobs) as ex:
        list(ex.map(lambda t: review_one(*t), tasks))
    cmd_status()


def cmd_review(jobs: int, only: list[str]) -> None:
    tasks = [(m, a, k) for m in MODULES if (not only or m in only) for a in AREAS for k in AREA_MODELS[a]]
    with ThreadPoolExecutor(max_workers=jobs) as ex:
        list(ex.map(lambda t: review_one(*t), tasks))
    cmd_status()


MERGE_PROMPT = (
    "You merge {n} independent reviews of ONE voxel structure model of the game RuneCraft (files under reviews/{m}/, "
    "areas: readability (blind guess), intent, consistency, quality). THIS STRUCTURE IS MEANT TO BE: {intent}\n"
    "Free reviewers sometimes hallucinate. Keep an issue ONLY if at least two reviewers report the same visible problem "
    "(same part, same kind of problem), or if it is a floating/disconnected part reported by anyone in a way that is "
    "precise. Merge duplicates. Then write the file edits/{m}.md with exactly this structure:\n"
    "# {m}\nBLIND GUESSES: <the readability reviewers' guesses, comma separated>\nSCORES: <all scores>\n"
    "## Edits (most important first, at most 6)\n1. [agreed by N] <part> — <problem> — EDIT: <concrete voxel edit: "
    "add/remove/move/resize/recolour, keep everything else>\n## Rejected\n- <single-reviewer or contradictory claims, "
    "one line each>\nDo not invent issues. Do not propose rebuilding the model. Write only that file.")


def merge_one(m: str) -> None:
    dst = CAGE / "edits" / f"{m}.md"
    if dst.exists() and dst.stat().st_size > 40:
        return
    n = len(list((CAGE / "reviews" / m).glob("*.md")))
    if n < 6:
        log({"module": m, "merge": "skipped", "reviews": n})
        return
    dst.parent.mkdir(parents=True, exist_ok=True)
    prompt = MERGE_PROMPT.format(n=n, m=m, intent=MODULES[m][1])
    for model in MERGER:
        cage_call(model, prompt, [], cfg="cfg_edit", timeout=600)
        if dst.exists() and dst.stat().st_size > 40:
            log({"module": m, "merge": "ok", "model": model})
            return
    log({"module": m, "merge": "failed"})


def cmd_merge(jobs: int, only: list[str]) -> None:
    with ThreadPoolExecutor(max_workers=jobs) as ex:
        list(ex.map(merge_one, [m for m in MODULES if not only or m in only]))
    cmd_status()


def cmd_status() -> None:
    done = {m: len(list((CAGE / "reviews" / m).glob("general__*.md"))) for m in MODULES}
    total = sum(done.values())
    edits = len(list((CAGE / "edits").glob("*.md"))) if (CAGE / "edits").exists() else 0
    models = {}
    if LOG.exists():
        for ln in LOG.read_text().splitlines():
            r = json.loads(ln)
            if "ok" in r:
                key = r["model"].split("/")[-1]
                models.setdefault(key, [0, 0])
                models[key][0 if r["ok"] else 1] += 1
    print(json.dumps({"general_reviews": f"{total}/{(len(MODULES) - 1) * 2}", "modules_complete": sum(v >= 2 for v in done.values()),
                      "edit_lists": edits, "model_ok_fail": models}, indent=1))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["review", "general", "merge", "status"])
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    only = [s for s in a.only.split(",") if s]
    {"review": lambda: cmd_review(a.jobs, only), "general": lambda: cmd_general(a.jobs, only), "merge": lambda: cmd_merge(a.jobs, only), "status": cmd_status}[a.cmd]()


if __name__ == "__main__":
    sys.exit(main())
