#!/usr/bin/env python3
"""Evidence-oriented static inventory of assets/ui PNG references."""
from __future__ import annotations
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSET_ROOT = ROOT / "assets/ui"
SOURCE_ROOTS = ("scripts", "ui", "data", "tests", "tools")
SOURCE_SUFFIXES = {".gd", ".py", ".json", ".tscn", ".tres", ".cfg"}
OUT = ROOT / "tests/artifacts"
# These families were already handled by the merged v8_leftovers task.
PREVIOUSLY_SUPERSEDED = {"badge_gold", "badge_mana"}
PREVIOUSLY_SUPERSEDED_PREFIXES = ("icon_class_", "pill_", "row_")

# Runtime constructs that cannot be resolved from a single literal. Keep these
# deliberately narrow and sourced from active texture-loading call sites.
DYNAMIC_PATTERNS = {
    "rune_%s_g%d": r"^rune_.+_g[1-5]$",
    "icon_ab_ + ability id": r"^icon_ab_.+$",
    "icon_cl_ + tower class": r"^icon_cl_.+$",
    "btn13_* button states": r"^btn13_(?:stone|gold|danger|disabled)(?:_(?:normal|hover|pressed|disabled|focus))?$",
    "coin_* button states": r"^coin_(?:normal|hover|active)$",
    "gem15_* rarity": r"^gem15_.+$",
    "enemy_<kind> portraits": r"^enemy_.+$",
    "passive15 relic-card tier assets": r"^passive15_(?:window|frame|glow_[1-5]|rim_[1-5])$",
    "medallion15 relic-card grade": r"^medallion15_[1-5]$",
    "rune/button__tab-craft|merchant__state": r"^rune/button__tab-(?:craft|merchant)__(?:off|on|hover|focus)$",
    "slot15_frame_* live states": r"^slot15_frame_(?:normal|selected)$",
    "slot5_* live glow/base/test state": r"^slot5_(?:normal|glow|glow_bad|selected)$",
    "rune/button__primary|secondary|danger__state": r"^rune/button__(?:primary|secondary|danger)__(?:normal|hover|pressed|disabled|focus)$",
    "rune/button__speed-kind__state": r"^rune/button__speed-(?:pause|play|speed1|speed2|speed3)__(?:normal|hover|pressed|on|focus)$",
    "rune/meta__title-banner__result": r"^rune/meta__title-banner__(?:defeat|victory)$",
    "rune/data__number-box__tone": r"^rune/data__number-box__(?:accent|neutral|muted)$",
    "rune/button__close|icon|icon-prev|icon-next__state": r"^rune/button__(?:close|icon|icon-prev|icon-next)__(?:normal|hover|pressed|disabled|focus|on)$",
    "rune/card__grade-beads__grade": r"^rune/card__grade-beads__g[1-5]$",
    "rune/pack__pouch__quality": r"^rune/pack__pouch__(?:common|uncommon|rare|epic|legendary)$",
}


def main() -> None:
    pngs = sorted(ASSET_ROOT.rglob("*.png"))
    sources: list[Path] = []
    for root_name in SOURCE_ROOTS:
        folder = ROOT / root_name
        if folder.exists():
            sources.extend(p for p in folder.rglob("*") if p.is_file() and p.suffix in SOURCE_SUFFIXES and "artifacts" not in p.parts)

    literal = re.compile(r'''["']([^"']+)["']''')
    by_key: dict[str, list[str]] = {}
    for asset in pngs:
        rel = asset.relative_to(ASSET_ROOT).with_suffix("").as_posix()
        path = asset.relative_to(ROOT).as_posix()
        by_key.setdefault(rel, []).append(path)
        by_key.setdefault(asset.stem, []).append(path)
    referenced: dict[str, list[str]] = {}
    for source in sorted(sources):
        try:
            content = source.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
        rel_source = source.relative_to(ROOT).as_posix()
        for line_no, line in enumerate(content.splitlines(), 1):
            # Keep comments: a match in a comment can only make the scan more
            # conservative; it cannot cause a live texture to be archived.
            for match in literal.finditer(line):
                value = match.group(1).replace("res://", "")
                value = value.removeprefix("assets/ui/")
                value = value.removesuffix(".png")
                for path in by_key.get(value, []):
                    referenced.setdefault(path, []).append(f"{rel_source}:{line_no}")

    # Apply only the explicit dynamic families above.
    dynamic_matches: dict[str, list[str]] = {}
    for asset in pngs:
        rel = asset.relative_to(ASSET_ROOT).with_suffix("").as_posix()
        for label, pattern in DYNAMIC_PATTERNS.items():
            if re.fullmatch(pattern, rel):
                path = asset.relative_to(ROOT).as_posix()
                dynamic_matches.setdefault(path, []).append(label)
                break

    previous: list[str] = []
    for asset in pngs:
        stem = asset.stem
        if stem in PREVIOUSLY_SUPERSEDED or any(stem.startswith(prefix) for prefix in PREVIOUSLY_SUPERSEDED_PREFIXES):
            previous.append(asset.relative_to(ROOT).as_posix())

    all_paths = {p.relative_to(ROOT).as_posix() for p in pngs}
    referenced_paths = set(referenced) | set(dynamic_matches) | set(previous)
    unreferenced = sorted(all_paths - referenced_paths)
    payload = {
        "searched_roots": list(SOURCE_ROOTS),
        "source_files": len(sources),
        "png_total": len(pngs),
        "static_referenced": sorted(set(referenced) | set(dynamic_matches)),
        "unreferenced": unreferenced,
        "previously_superseded_excluded": sorted(previous),
        "dynamic_patterns": {k: v for k, v in DYNAMIC_PATTERNS.items()},
        "dynamic_matches": {k: sorted(v) for k, v in sorted(dynamic_matches.items())},
        "literal_reference_sites": {k: sorted(set(v)) for k, v in sorted(referenced.items())},
    }
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "ui_texture_static_scan.json").write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    refs = []
    for path, sites in sorted(referenced.items()):
        refs.extend(f"{site}: {path}" for site in sorted(set(sites)))
    for path, labels in sorted(dynamic_matches.items()):
        refs.append(f"dynamic[{', '.join(sorted(labels))}]: {path}")
    (OUT / "ui_orphans_static_refs.txt").write_text("\n".join(refs) + "\n", encoding="utf-8")
    print(f"PNGS={len(pngs)} STATIC_REFERENCED={len(payload['static_referenced'])} STATIC_UNREFERENCED={len(unreferenced)} PREVIOUSLY_SUPERSEDED={len(previous)}")

if __name__ == "__main__":
    main()
