#!/usr/bin/env python3
"""Move UI textures absent from both source and recorded runtime evidence."""
from __future__ import annotations
import hashlib
import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STATIC = ROOT / "tests/artifacts/ui_texture_static_scan.json"
RUNTIME = ROOT / "tests/artifacts/ui_texture_runtime_requested.txt"
ARCHIVE = ROOT / "production/ui_design/_superseded_assets/ui_orphans_2026-11-22"
OUT = ROOT / "tests/artifacts/ui_orphan_move_manifest.json"
VARIANT = re.compile(r"(?:__|_)(?:normal|hover|pressed|disabled|focus|selected|locked|pending|output|invalid|active|idle|off|on|empty|filled|bad|good|valid|open|closed|sold|current|done|success|fail)$")


def family(path: str) -> str | None:
    p = Path(path)
    stem, parent = p.stem, p.parent.as_posix()
    match = VARIANT.search(stem)
    if match:
        return f"{parent}/{stem[:match.start()]}"
    for pattern in (r"__g[1-5]$", r"[_-](?:common|uncommon|rare|epic|legendary)$", r"__[0-9]+$", r"_[0-9]+$"):
        match = re.search(pattern, stem)
        if match:
            return f"{parent}/{stem[:match.start()]}"
    return None


def sha(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def main() -> None:
    static_doc = json.loads(STATIC.read_text(encoding="utf-8"))
    static = set(static_doc["static_referenced"])
    requested = {f"assets/ui/{name}.png" for name in RUNTIME.read_text(encoding="utf-8").splitlines() if name}
    assets = {p.relative_to(ROOT).as_posix() for p in (ROOT / "assets/ui").rglob("*.png")}
    previous = set(static_doc["previously_superseded_excluded"])
    used = static | requested
    candidates = assets - used - previous
    families: dict[str, set[str]] = {}
    for path in assets:
        key = family(path)
        if key:
            families.setdefault(key, set()).add(path)
    suspects = {path for family_paths in families.values() if family_paths & used for path in family_paths & candidates}
    moving = sorted(candidates - suspects)
    held = sorted(suspects)

    if not RUNTIME.is_file() or not static_doc:
        raise SystemExit("Both static and runtime evidence must exist before archiving.")
    ARCHIVE.mkdir(parents=True, exist_ok=True)
    collisions = [p for rel in moving for p in [ARCHIVE / rel, Path(str(ARCHIVE / rel) + ".import")] if p.exists()]
    if collisions:
        raise SystemExit("Archive destination already contains files: " + ", ".join(p.as_posix() for p in collisions[:5]))

    manifest_rows = []
    for rel in moving:
        src = ROOT / rel
        dest = ARCHIVE / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        digest = sha(src)
        shutil.move(src.as_posix(), dest.as_posix())
        manifest_rows.append({"path": rel, "sha256": digest, "bytes": dest.stat().st_size, "sidecar": False})
        sidecar = Path(src.as_posix() + ".import")
        if sidecar.exists():
            side_dest = Path(dest.as_posix() + ".import")
            shutil.move(sidecar.as_posix(), side_dest.as_posix())
            manifest_rows.append({"path": rel + ".import", "sha256": sha(side_dest), "bytes": side_dest.stat().st_size, "sidecar": True})

    (ARCHIVE / "LIST_SHA256.txt").write_text(
        "# UI assets absent from the static source scan and RC_TEX_AUDIT runtime trace.\n"
        "# Paths are relative to the game project root; hashes cover archived bytes.\n" +
        "".join(f"{row['sha256']}  {row['path']}\n" for row in manifest_rows), encoding="utf-8")
    (ARCHIVE / "REVIEW_NOTES.md").write_text(
        "# Sahipsiz UI dokuları — 2026-11-22\n\n"
        f"İki kanıtta da bulunmayan ve kardeş durum/grade dosyası uyarısı almayan {len(moving)} PNG arşivlendi. "
        f"{len(held)} aile içi şüpheli dosya yerinde bırakıldı. Daha önce `v8_leftovers` tarafından işlenmiş "
        f"{len(previous)} dosya bu listeden çıkarıldı. Her PNG için SHA-256 makbuzu `LIST_SHA256.txt` içindedir.\n",
        encoding="utf-8")
    result = {
        "static_evidence": "tests/artifacts/ui_texture_static_scan.json",
        "runtime_evidence": "tests/artifacts/ui_texture_runtime_requested.txt",
        "archive": ARCHIVE.relative_to(ROOT).as_posix(),
        "pngs_archived": len(moving),
        "sidecars_archived": sum(row["sidecar"] for row in manifest_rows),
        "previously_superseded_excluded": sorted(previous),
        "family_suspects_left_in_place": held,
        "files": manifest_rows,
    }
    OUT.write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"ARCHIVED_PNG={len(moving)} SIDECAR={result['sidecars_archived']} FAMILY_SUSPECTS_LEFT={len(held)} PREVIOUSLY_SUPERSEDED_EXCLUDED={len(previous)}")

if __name__ == "__main__":
    main()
