"""Validate staged renders and build only the associated RuneCraft factory entries.

Run after both --duet-stage Godot tools. No writes to runtime assets unless
--publish is passed. Retain unrelated artwork and manifest states byte-for-byte.
"""

import argparse
import hashlib
import json
import shutil
from pathlib import Path

from asset_factory_2d.core.cache import Cache
from asset_factory_2d.core.errors import atomic_write, write_json
from asset_factory_2d.exporters import runtime
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "tests/artifacts/soft15"
SOURCE = ART / "stage"
BUILD = ART / "factory"
STAGED_UI = BUILD / "assets/ui"
UI = ROOT / "assets/ui"
MANIFEST = UI / "f2d/manifest.json"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def validate_sources():
    delivered = json.loads((ROOT / "data/duet_models.json").read_text())
    specs = [
        ("bodies", "bodies.receipt.json", "bodies", 140, "bodies/", "units/bodies/"),
        (
            "structures",
            "structure_chest_renders.receipt.json",
            "structures",
            14,
            "structure_",
            "props/v2/",
        ),
        (
            "structures",
            "structure_chest_renders.receipt.json",
            "chests",
            10,
            "chest_",
            "props/chests/",
        ),
    ]
    models = set()
    outputs = {}
    for folder, receipt, section, count, prefix, base in specs:
        records = json.loads((SOURCE / folder / receipt).read_text())[section]
        if len(records) != count:
            raise ValueError(f"{section} expected {count} models, found {len(records)}")
        for state, rec in records.items():
            rel = f"{prefix}{state}.png"
            asset = rec["source"].removeprefix("assets/")
            master = SOURCE / folder / Path(rel).name
            if rec["output"] != "assets/ui/" + rel or asset in models:
                raise ValueError(f"Duplicate or mismatched render {state}")
            if not any(
                k.startswith(base) and row["file"] == asset
                for k, row in delivered.items()
            ):
                raise ValueError(f"Unexpected GLB {asset}")
            if (
                sha(ROOT / "assets" / asset) != rec["source_sha256"]
                or sha(master) != rec["output_sha256"]
            ):
                raise ValueError(f"Digest mismatch {state}")
            with Image.open(master) as image:
                if image.mode != "RGBA" or image.size != (256, 256):
                    raise ValueError(f"Invalid dimensions {state}")
                bounds = image.getchannel("A").getbbox()
                if not bounds or min(bounds[:2]) <= 0 or max(bounds[2:]) >= 256:
                    raise ValueError(f"Empty or clipped {state} {bounds}")
            models.add(asset)
            outputs[rel] = master
    return outputs


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    existing = sha(MANIFEST)
    outputs = validate_sources()
    for rel, source in outputs.items():
        dest = STAGED_UI / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, dest)
    cache = Cache(ART / "factory-cache")
    generated = {}
    out = STAGED_UI / "f2d"
    runtime._body_portraits(BUILD, out, generated, cache)
    runtime._render_icons(BUILD, out, generated, cache)
    expected = {
        k: 140
        for k in (
            "portrait.body",
            "portrait.body72",
            "portrait.body_mask",
            "portrait.body_mask72",
        )
    }
    expected["render.structure72"] = 5
    expected.update({f"render.stall{n}": 8 for n in (64, 72, 84)})
    expected.update({f"render.chest{n}": 10 for n in (56, 72, 128)})
    if {k: len(v) for k, v in generated.items()} != expected:
        raise ValueError(
            f"Unexpected factory outputs {[(k, len(v)) for k, v in generated.items()]}"
        )
    manifest = json.loads(MANIFEST.read_text())
    # Some G1/G2 models have no emissive material, and some emissive faces
    # can be completely occluded at the portrait angle. Such a source needs
    # a zero tint stencil, while the colour portrait must always be visible.
    unmasked = set()
    for ident, states in generated.items():
        for name, scales in states.items():
            if set(scales) != {"1", "2"}:
                raise ValueError(f"Missing scale {ident} {name}")
            for rec in scales.values():
                item = out / rec["path"]
                if rec["sha256"] != sha(item):
                    raise ValueError(item)
                with Image.open(item) as im:
                    is_mask = ident.startswith("portrait.body_mask")
                    if (
                        im.mode != ("L" if is_mask else "RGBA")
                        or list(im.size) != rec["size"]
                    ):
                        raise ValueError(f"Incorrect mode or size {item}")
                    if not im.getbbox():
                        if not is_mask:
                            raise ValueError(f"Empty portrait {item}")
                        if name not in unmasked:
                            with Image.open(outputs[f"bodies/{name}.png"]) as master:
                                icons = runtime.rune_icons
                                if icons.rune_tint(master, icons.BODY_TINT)[
                                    1
                                ].getbbox():
                                    raise ValueError(f"Missing tint mask {item}")
                            unmasked.add(name)
                outputs["f2d/" + rec["path"]] = item
            manifest["entries"][ident][name] = scales
    if len(unmasked) == 140:
        raise ValueError("No tower tint markers visible in the entire set")
    print("Bodies without visible tint markers:", sorted(unmasked))
    write_json(out / "manifest.json", manifest)
    print(f"Validated 164 masters and {len(outputs) - 164} factory PNGs")
    if args.publish:
        if sha(MANIFEST) != existing:
            raise RuntimeError("Runtime manifest changed during export")
        for rel, source in outputs.items():
            atomic_write(UI / rel, source.read_bytes())
        atomic_write(
            UI / "bodies/bodies.receipt.json",
            (SOURCE / "bodies/bodies.receipt.json").read_bytes(),
        )
        receipt = UI / "structure_chest_renders.receipt.json"
        merged = json.loads(receipt.read_text()) if receipt.exists() else {}
        for name, data in json.loads(
            (SOURCE / "structures" / receipt.name).read_text()
        ).items():
            if isinstance(data, dict):
                merged.setdefault(name, {}).update(data)
            else:
                merged[name] = data
        write_json(receipt, merged)
        write_json(MANIFEST, manifest)
        print("DUET_PORTRAITS_PUBLISHED")


if __name__ == "__main__":
    main()
