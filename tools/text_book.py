#!/usr/bin/env python3
"""RuneCraft text book (Claude, 13 Dec 2026). User: "every description in the game — skills, skill trees, mechanics,
enemies, towers, artifacts — should be reworked by Duet in a way it can edit in ONE file".

    python3 tools/text_book.py export            # sources -> production/text/RUNECRAFT_TEXTS.json
    python3 tools/text_book.py check  [BOOK]     # validate an edited book against the sources, write nothing
    python3 tools/text_book.py import [BOOK]     # validate, then write every changed text back to its source

Sources: scripts/locale/{tr,en}.json (every string leaf: rune / ability texts, statuses, templates, the flat "ui"
table) and the inline [name, desc] pairs of data/artifacts_v3.json, kept in step with their artifact_<id>_* keys.
The book is the only file an editor touches. Import refuses any change that would break the game: a missing or new
id, an empty text, a {placeholder} or [bbcode] set that differs from the original, a text over its hard limit.
Texts edited through the book are locked (production/text/book_lock.json): tools/locale_put.py, which the text
generators (faith_tree_text_v3.py, v3_faith_locale.py) write through, leaves them alone unless --force.
"""
from __future__ import annotations

import fcntl
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOCALE = {lang: ROOT / "scripts" / "locale" / f"{lang}.json" for lang in ("tr", "en")}
ARTIFACTS = ROOT / "data" / "artifacts_v3.json"
BOOK = ROOT / "production" / "text" / "RUNECRAFT_TEXTS.json"
LOCK_FILE = ROOT / "production" / "text" / "book_lock.json"
WRITE_LOCK = ROOT / "work" / "locks" / "locale.lock"
SKIP_TOP = {"locale_id", "decimal"}
PLACEHOLDER = re.compile(r"\{[A-Za-z_][A-Za-z0-9_]*\}|%[sdf]|%\.\d+f")
BBCODE = re.compile(r"\[/?[a-z_]+(?:=[^\]]*)?\]")

# category, Turkish heading, where it shows (for the editor)
CATEGORIES = [
    ("runes", "Rünler ve yetenekler", "rune cards, craft table, tower details, tooltips"),
    ("mechanics", "Mekanikler, durumlar, şablonlar", "status badges, keyword tooltips, composed ability lines"),
    ("faith", "İnanç ağacı", "faith tree screen (node names, descriptions, ranks)"),
    ("artifacts", "Eserler", "artifact cards, relic picks, the relic belt"),
    ("enemies", "Düşmanlar ve şampiyonlar", "enemy intro cards, camp inspector, wave preview"),
    ("towers", "Kuleler ve destekler", "tower cards, armory, shop, tower details"),
    ("merchants", "Tüccarlar ve ekonomi", "merchant panel, castle stall, prices"),
    ("structures", "Yapılar", "structure decisions (runestone, altar, cave, caravan, tribe, seraph)"),
    ("events", "Kale mektupları ve olaylar", "castle letters, event cards and stories"),
    ("seals", "Mühürler (zorluk)", "next-map seal choice"),
    ("intro", "Tanıtımlar ve öğretici", "intro cards, tutorial coach"),
    ("ui", "Arayüz", "menus, HUD, settings, notices"),
]
UI_PREFIX = [
    ("artifact_", "artifacts"), ("ft_", "faith"), ("faith", "faith"), ("ev3_", "events"), ("story_", "events"),
    ("event_", "events"), ("enemy_", "enemies"), ("champion_", "enemies"), ("camp_", "enemies"), ("boss_", "enemies"),
    ("intro_role_", "enemies"), ("body_", "towers"), ("tower_", "towers"), ("tw_", "towers"), ("support", "towers"),
    ("bz", "merchants"), ("merchant", "merchants"), ("shop_", "merchants"), ("eco_", "merchants"),
    ("structure_", "structures"), ("v3_seal", "seals"), ("intro_", "intro"), ("coach_", "intro"), ("tut_", "intro"),
]
NESTED_CAT = {"runes": "runes", "tower_names": "towers"}


def _flatten(node, path, out):
    if isinstance(node, dict):
        for k, v in node.items():
            _flatten(v, path + [str(k)], out)
    elif isinstance(node, list):
        for i, v in enumerate(node):
            _flatten(v, path + [str(i)], out)
    elif isinstance(node, str):
        out[".".join(path)] = node


def _category(key: str) -> str:
    top, _, rest = key.partition(".")
    if top == "ui":
        for pfx, cat in UI_PREFIX:
            if rest.startswith(pfx):
                return cat
        return "ui"
    return NESTED_CAT.get(top, "mechanics")


def _marks(text: str) -> list:
    return sorted(PLACEHOLDER.findall(text)) + sorted(BBCODE.findall(text))


def _limit(tr: str, en: str) -> int:
    return int(max(len(tr), len(en)) * 1.5) + 8


def load_sources() -> dict:
    """id -> {"tr", "en"} for every editable text, plus the artifact inline pairs mapped onto their ui keys."""
    flat = {}
    for lang, path in LOCALE.items():
        data = json.loads(path.read_text(encoding="utf-8"))
        leaves = {}
        for top, node in data.items():
            if top not in SKIP_TOP:
                _flatten(node, [top], leaves)
        flat[lang] = leaves
    ids = sorted(set(flat["tr"]) | set(flat["en"]))
    return {i: {"tr": flat["tr"].get(i, ""), "en": flat["en"].get(i, "")} for i in ids}


def export() -> int:
    src = load_sources()
    entries = []
    order = {c[0]: n for n, c in enumerate(CATEGORIES)}
    for key, row in src.items():
        entries.append({"id": key, "cat": _category(key), "tr": row["tr"], "en": row["en"],
                        "keep": _marks(row["tr"]) or None, "max": _limit(row["tr"], row["en"])})
    entries.sort(key=lambda e: (order[e["cat"]], e["id"]))
    for e in entries:
        if e["keep"] is None:
            del e["keep"]
    book = {
        "doc": "RuneCraft text book. Edit only 'tr' and 'en'. Keep every token listed in 'keep' ({placeholder} numbers "
               "the game fills in, [bbcode] keyword colours) exactly, in both languages. Stay under 'max' characters "
               "(panels have fixed room). Never add, remove or rename an 'id'. Turkish is the primary language; English "
               "must say the same thing. Check: python3 tools/text_book.py check; apply: python3 tools/text_book.py import.",
        "categories": {c[0]: {"tr": c[1], "where": c[2], "count": sum(1 for e in entries if e["cat"] == c[0])} for c in CATEGORIES},
        "entries": entries,
    }
    BOOK.parent.mkdir(parents=True, exist_ok=True)
    BOOK.write_text(json.dumps(book, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"text book: {len(entries)} texts in {len(CATEGORIES)} categories -> {BOOK.relative_to(ROOT)}")
    return 0


def validate(book_path: Path) -> tuple[list, list, dict]:
    """(errors, warnings, changes {id: {"tr","en"}}) of an edited book against the current sources."""
    book = json.loads(book_path.read_text(encoding="utf-8"))
    src = load_sources()
    errors, warnings, changes = [], [], {}
    seen = set()
    for e in book.get("entries", []):
        key = str(e.get("id", ""))
        if key in seen:
            errors.append(f"{key}: listed twice"); continue
        seen.add(key)
        if key not in src:
            errors.append(f"{key}: unknown id (ids are never added or renamed in the book)"); continue
        old = src[key]
        tr, en = e.get("tr"), e.get("en")
        if not isinstance(tr, str) or not isinstance(en, str):
            errors.append(f"{key}: tr and en must both be text"); continue
        if (tr == "") != (old["tr"] == "") or (en == "") != (old["en"] == ""):
            errors.append(f"{key}: a text became empty (or an empty one was filled)")
        want = _marks(old["tr"])
        for lang, text in (("tr", tr), ("en", en)):
            if _marks(text) != want and _marks(text) != _marks(old[lang]):
                errors.append(f"{key} [{lang}]: placeholders/bbcode {_marks(text)} differ from the original {want}")
            hard = max(int(e.get("max", 0) or 0), _limit(old["tr"], old["en"]))
            if len(text) > hard:
                errors.append(f"{key} [{lang}]: {len(text)} characters, the limit is {hard}")
            elif len(text) > max(len(old[lang]), 1) * 1.25 + 6:
                warnings.append(f"{key} [{lang}]: {len(old[lang])} -> {len(text)} characters (check the panel)")
        if tr != old["tr"] or en != old["en"]:
            changes[key] = {"tr": tr, "en": en}
    missing = sorted(set(src) - seen)
    if missing:
        errors.append(f"{len(missing)} ids missing from the book, e.g. {missing[:5]}")
    return errors, warnings, changes


def _set_path(data: dict, key: str, value: str) -> None:
    # Some locale keys contain dots themselves (verbs: "carrier.entity_attack"), so at each dict level
    # take the longest run of parts that is an existing key.
    parts = key.split(".")
    node = data
    i = 0
    while True:
        if isinstance(node, list):
            if i == len(parts) - 1:
                node[int(parts[i])] = value
                return
            node = node[int(parts[i])]
            i += 1
            continue
        for j in range(len(parts), i, -1):
            name = ".".join(parts[i:j])
            if name in node:
                if j == len(parts):
                    node[name] = value
                    return
                node = node[name]
                i = j
                break
        else:
            raise KeyError(key)


def import_book(book_path: Path, dry: bool) -> int:
    errors, warnings, changes = validate(book_path)
    for w in warnings[:40]:
        print("warning:", w)
    if errors:
        for e in errors[:80]:
            print("error:", e)
        print(f"text book: {len(errors)} errors, nothing written")
        return 1
    print(f"text book: {len(changes)} changed texts, {len(warnings)} warnings")
    if dry or not changes:
        return 0
    WRITE_LOCK.parent.mkdir(parents=True, exist_ok=True)
    with open(WRITE_LOCK, "w") as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        for lang, path in LOCALE.items():
            data = json.loads(path.read_text(encoding="utf-8"))
            for key, row in changes.items():
                _set_path(data, key, row[lang])
            path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        # data/artifacts_v3.json inline [name, desc] pairs follow their artifact_<id>_name / _desc keys
        arts = json.loads(ARTIFACTS.read_text(encoding="utf-8"))
        touched = False
        for group in ("keep", "new", "start"):
            for aid, row in arts.get(group, {}).items():
                for idx, suffix in ((0, "name"), (1, "desc")):
                    key = f"ui.artifact_{aid}_{suffix}"
                    if key in changes:
                        for lang in ("tr", "en"):
                            if isinstance(row.get(lang), list) and len(row[lang]) > idx:
                                row[lang][idx] = changes[key][lang]
                                touched = True
        if touched:
            ARTIFACTS.write_text(json.dumps(arts, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        lock = set(json.loads(LOCK_FILE.read_text(encoding="utf-8"))) if LOCK_FILE.exists() else set()
        lock |= {k.removeprefix("ui.") for k in changes if k.startswith("ui.")}
        LOCK_FILE.write_text(json.dumps(sorted(lock), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"text book: wrote {len(changes)} texts; {len(lock)} keys locked against the text generators")
    return 0


def main(argv) -> int:
    if not argv or argv[0] not in ("export", "check", "import"):
        print(__doc__)
        return 2
    if argv[0] == "export":
        return export()
    path = Path(argv[1]) if len(argv) > 1 else BOOK
    return import_book(path, dry=argv[0] == "check")


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
