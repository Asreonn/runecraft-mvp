#!/usr/bin/env python3
"""Concurrency-safe locale writer (Claude, 2026-12-09). Several agents edit scripts/locale/{tr,en}.json at the same time;
never rewrite those files from an old in-memory copy. This tool takes work/locks/locale.lock, re-reads both files,
sets/updates the given keys under "ui" (EN/TR parity enforced) and writes them back in the existing format.

    python3 tools/locale_put.py KEYS.json          # {"key": {"tr": "...", "en": "..."}, ...}
    python3 tools/locale_put.py --delete key1 key2  # remove keys from both languages
"""
import fcntl, json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOCK = ROOT / "work" / "locks" / "locale.lock"
FILES = {lang: ROOT / "scripts" / "locale" / f"{lang}.json" for lang in ("tr", "en")}


def main(argv):
    if not argv:
        print(__doc__); return 2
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
