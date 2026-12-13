#!/usr/bin/env python3
"""Concurrency-safe locale writer (Claude, 2026-12-09). Several agents edit scripts/locale/{tr,en}.json at the same time;
never rewrite those files from an old in-memory copy. This tool takes work/locks/locale.lock, re-reads both files,
sets/updates the given keys under "ui" (EN/TR parity enforced) and writes them back in the existing format.

    python3 tools/locale_put.py KEYS.json          # {"key": {"tr": "...", "en": "..."}, ...}
    python3 tools/locale_put.py --delete key1 key2  # remove keys from both languages
    python3 tools/locale_put.py --force KEYS.json   # also overwrite keys locked by the text book

Keys edited through the text book (production/text/book_lock.json, tools/text_book.py) are skipped unless --force,
so a text generator re-run never undoes an editor's wording (13 Dec 2026).
"""
import fcntl, json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOCK = ROOT / "work" / "locks" / "locale.lock"
FILES = {lang: ROOT / "scripts" / "locale" / f"{lang}.json" for lang in ("tr", "en")}
BOOK_LOCK = ROOT / "production" / "text" / "book_lock.json"


def main(argv):
    if not argv:
        print(__doc__); return 2
    force = argv[0] == "--force"
    if force:
        argv = argv[1:]
    locked = set() if force or not BOOK_LOCK.exists() else set(json.loads(BOOK_LOCK.read_text(encoding="utf-8")))
    LOCK.parent.mkdir(parents=True, exist_ok=True)
    with open(LOCK, "w") as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        data = {lang: json.loads(p.read_text(encoding="utf-8")) for lang, p in FILES.items()}
        if argv[0] == "--delete":
            n = 0
            for key in argv[1:]:
                for lang in FILES:
                    n += data[lang]["ui"].pop(key, None) is not None
            print(f"deleted {n} entries")
        else:
            keys = json.loads(Path(argv[0]).read_text(encoding="utf-8"))
            kept = sorted(k for k in keys if k in locked)
            if kept:
                print(f"locale_put: {len(kept)} keys are locked by the text book and keep their wording (use --force): {kept[:8]}")
                keys = {k: v for k, v in keys.items() if k not in locked}
            for key, row in keys.items():
                if not (isinstance(row, dict) and "tr" in row and "en" in row):
                    sys.exit(f"locale_put: {key} needs both tr and en")
                for lang in FILES:
                    data[lang]["ui"][key] = row[lang]
            print(f"set {len(keys)} keys")
        for lang, p in FILES.items():
            p.write_text(json.dumps(data[lang], ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
