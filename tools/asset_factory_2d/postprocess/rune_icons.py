#!/usr/bin/env python3
"""Icon-ready rune renders: image post-processing of the game's 3D voxel rune renders (user 2026-11-29).

Source: assets/ui/rune_<family>_g<grade>.png (256 px, tools/render_rune_icons.gd). Steps, all deterministic:
  1. colour grade  — saturation ×1.15, contrast ×1.08 (keeps hue; renders stay the game's colours)
  2. sharpen       — unsharp mask r 1.4 / 70 % / threshold 2
  3. rim light     — thin top-left edge highlight inside the silhouette (light from the UI's top-left)
  4. outline       — dark ink silhouette ring (crisp on light stone plates)
  5. halo          — soft family-colour glow outside the outline (separates from dark granite sockets)
  6. sizes         — 256 master + 128/96/64/48 via Lanczos, each re-sharpened for its size
Output: tests/artifacts/factory2d/icons/rune/<family>_g<grade>_<size>.png + manifest.json (sha256, params).

    python3 tools/asset_factory_2d/postprocess/rune_icons.py [--families fire,ice] [--out DIR]
    python3 tools/asset_factory_2d/postprocess/rune_icons.py --chests      # 3D chest renders, same processing
"""
import hashlib
import json
import re
import sys
from io import BytesIO
from pathlib import Path

from PIL import Image, ImageChops, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[3]
if not __package__:
    sys.path.insert(0, str(ROOT / "tools"))

from asset_factory_2d.core.cache import Cache
from asset_factory_2d.core.errors import atomic_write, write_json

SRC = ROOT / "assets" / "ui"
OUTPUT = Path("tests/artifacts/factory2d/icons/rune")
RUNE_SOURCE = re.compile(r"assets/ui/rune_([a-z0-9_]+)_g([1-5])\.png")
CHEST_SOURCE = re.compile(r"assets/ui/chest_(supply|merchant|sealed|satchel|crate|tower|relic|warchest|mystery)\.png")
CHEST_OUTPUT = Path("tests/artifacts/factory2d/icons/chest")
BODY_OUTPUT = Path("tests/artifacts/factory2d/icons/body")
BODY_SOURCE = re.compile(r"assets/ui/bodies/([a-z0-9_]+_g[1-5])\.png")
WORLD_SOURCE = re.compile(r"assets/ui/(enemy|structure)_([a-z0-9_]+)\.png")
BODY_TINT = "#7FE3F0"
FAMILY = {"fire": "#FF9A3C", "ice": "#A6E2F7", "electric": "#B79BFF", "poison": "#A6E35C", "water": "#5AA8F0",
          "stone": "#C9B796", "light": "#F6E08A", "blood": "#E4505E", "meteor": "#FF74DA", "volcano": "#FF6A1A",
          "golem": "#6FF0D0", "hive": "#F7C452", "mana": "#D6FFF4", "wind": "#B7D9C1"}   # = color.element.* tokens
INK = (28, 28, 32)
PARAMS = {"saturation": 1.15, "contrast": 1.08, "unsharp": [1.4, 70, 2], "rim_offset": 3, "rim_alpha": 0.32,
          "outline_px": 5, "halo_px": 14, "halo_alpha": 0.5, "sizes": [256, 128, 96, 64, 48], "version": 1}


def hex_rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def process(img: Image.Image, fam_col: str) -> Image.Image:
    img = img.convert("RGBA")
    rgb, a = img.convert("RGB"), img.getchannel("A")
    rgb = ImageEnhance.Color(rgb).enhance(PARAMS["saturation"])
    rgb = ImageEnhance.Contrast(rgb).enhance(PARAMS["contrast"])
    r, p, t = PARAMS["unsharp"]
    rgb = rgb.filter(ImageFilter.UnsharpMask(radius=r, percent=p, threshold=t))
    body = Image.merge("RGBA", (*rgb.split(), a))
    # rim light: silhouette minus itself shifted down-right = top-left edge band
    o = PARAMS["rim_offset"]
    shifted = ImageChops.offset(a, o, o)
    rim = ImageChops.subtract(a, shifted).filter(ImageFilter.GaussianBlur(0.8))
    rim = rim.point(lambda v: int(v * PARAMS["rim_alpha"]))
    white = Image.new("RGBA", img.size, (255, 255, 255, 0))
    white.putalpha(rim)
    body = Image.alpha_composite(body, white)
    # outline ring
    k = PARAMS["outline_px"] * 2 + 1
    grown = a.filter(ImageFilter.MaxFilter(k))
    outline = Image.new("RGBA", img.size, INK + (0,))
    outline.putalpha(grown)
    # halo
    halo_mask = a.filter(ImageFilter.MaxFilter(k)).filter(ImageFilter.GaussianBlur(PARAMS["halo_px"]))
    halo_mask = halo_mask.point(lambda v: int(v * PARAMS["halo_alpha"]))
    halo = Image.new("RGBA", img.size, hex_rgb(fam_col) + (0,))
    halo.putalpha(halo_mask)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    for layer in (halo, outline, body):
        out = Image.alpha_composite(out, layer)
    return out


def resize(master: Image.Image, size: int) -> Image.Image:
    if size == master.width:
        return master
    im = master.resize((size, size), Image.LANCZOS)
    rgb = im.convert("RGB").filter(ImageFilter.UnsharpMask(radius=0.8, percent=60 if size <= 64 else 40, threshold=1))
    return Image.merge("RGBA", (*rgb.split(), im.getchannel("A")))


def select_size(display):
    return next((size for size in sorted(PARAMS["sizes"]) if size >= display), max(PARAMS["sizes"]))


def encoded(image):
    buffer = BytesIO()
    image.save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


def load_manifest(out):
    try:
        manifest = json.loads((out / "manifest.json").read_text())
    except (OSError, ValueError):
        manifest = {}
    if isinstance(manifest, dict) and manifest.get("params") == PARAMS and isinstance(manifest.get("files"), dict):
        return manifest
    return {"params": PARAMS, "files": {}}


def icon_bytes(root, src, display, manifest=None):
    """Return a fresh derived image and original-source provenance."""
    match = RUNE_SOURCE.fullmatch(src)
    if not match or match[1] not in FAMILY:
        raise ValueError(f"Unknown rune render {src!r}")
    family, grade = match.groups()
    return _derived_bytes(root, src, OUTPUT, f"{family}_g{grade}", FAMILY[family],
                          select_size(display), manifest)


def chest_bytes(root, src, manifest=None):
    """Use the concept's 256 px processed voxel chest, with a lazy cache refill."""
    match = CHEST_SOURCE.fullmatch(src)
    if not match:
        raise ValueError(f"Unknown chest render {src!r}")
    kind = match[1]
    return _derived_bytes(root, src, CHEST_OUTPUT, f"chest_{kind}", CHESTS[kind], 256, manifest)


def _derived_bytes(root, src, directory, name, halo, size, manifest):
    source = (root / src).read_bytes()
    source_hash = hashlib.sha256(source).hexdigest()
    out = root / directory
    target = out / f"{name}_{size}.png"

    def cached(document):
        prior = document["files"].get(target.name, {})
        if prior.get("src") == src and prior.get("src_sha256") in (source_hash, source_hash[:16]):
            try:
                data = target.read_bytes()
            except FileNotFoundError:
                return None
            checksum = hashlib.sha256(data).hexdigest()
            if prior.get("sha256") in (checksum, checksum[:16]):
                return data
        return None

    doc = manifest if manifest is not None else load_manifest(out)
    data = cached(doc)
    if data is None:
        with Cache(out).lock(f"{directory.name}-icons"):
            doc = load_manifest(out)
            data = cached(doc)
            if data is None:
                with Image.open(BytesIO(source)) as loaded:
                    master = process(loaded, halo)
                data = encoded(resize(master, size))
                atomic_write(target, data)
                doc["files"][target.name] = {"src": src, "src_sha256": source_hash,
                                              "sha256": hashlib.sha256(data).hexdigest()}
                write_json(out / "manifest.json", doc)
    return target, data, source_hash


CHESTS = {"supply": "#C9B796", "merchant": "#F6E08A", "sealed": "#7FE3F0",   # halo = stone / gold / rune cyan
          # chests v3 (Claude 29 Nov): satchel/crate = common/uncommon packs, tower = tower packs, relic = artifacts,
          # warchest = boss loot, mystery = gambles
          "satchel": "#C9B796", "crate": "#C9B796", "tower": "#7FE3F0", "relic": "#F6E08A", "warchest": "#F06A5A",
          "mystery": "#C79BFF",
          # chests v4 (9 Dec 2026): stone / rune cyan / gold halos per family
          "tower_s": "#C9B796", "tower_l": "#C9B796", "tower_m": "#C9B796",
          "rune_s": "#7FE3F0", "rune_l": "#7FE3F0", "rune_m": "#7FE3F0",
          "artifact_s": "#F6E08A", "artifact_l": "#F6E08A", "artifact_m": "#F6E08A"}


STRUCTURES = {k: "#C9B796" for k in ("altar", "caravan", "cave", "runestone", "seraph", "tribe",
                                   # merchant stalls (Claude 29 Nov, merchant overhaul headers)
                                   "stall_castle", "stall_rune_trader", "stall_tower_architect", "stall_relic_dealer", "stall_gambler", "stall_priest", "stall_blacksmith", "stall_money_changer")}
# 6 Dec: every rendered enemy portrait (tools/render_enemy_icons.gd writes assets/ui/enemy_<kind>.png for all models)
ENEMIES = {p.stem[len("enemy_"):]: "#E4505E" for p in sorted((__import__("pathlib").Path(__file__).resolve().parents[3] / "assets/ui").glob("enemy_*.png"))} \
    or {k: "#E4505E" for k in ("normal", "fast", "brute", "mage", "shielded", "support", "boss")}


def world_icon_bytes(root, src, size):
    match = WORLD_SOURCE.fullmatch(src)
    if not match:
        raise ValueError(f"Unknown world render {src!r}")
    kind, name = match.groups()
    table = ENEMIES if kind == "enemy" else STRUCTURES
    if name not in table or size not in PARAMS["sizes"]:
        raise ValueError(f"Unknown {kind} render or size: {name}, {size}")
    return _derived_bytes(root, src, OUTPUT.parent / kind, f"{kind}_{name}", table[name], size, None)


def renders(out, prefix, table, halo_alpha=None):
    """Generic: process assets/ui/<prefix>_<id>.png renders (structures, enemies) like the rune icons."""
    out.mkdir(parents=True, exist_ok=True)
    manifest = {"params": PARAMS, "files": {}}
    for kind, col in table.items():
        src = SRC / f"{prefix}_{kind}.png"
        if not src.exists():
            continue
        master = process(Image.open(src), col)
        for size in PARAMS["sizes"]:
            p = out / f"{prefix}_{kind}_{size}.png"
            resize(master, size).save(p, optimize=True)
            manifest["files"][p.name] = {"src": str(src.relative_to(ROOT)), "src_sha256": hashlib.sha256(src.read_bytes()).hexdigest()[:16],
                                         "sha256": hashlib.sha256(p.read_bytes()).hexdigest()[:16]}
    (out / "manifest.json").write_text(json.dumps(manifest, indent=1, sort_keys=True))
    print(f"{len(manifest['files'])} {prefix} icons -> {out.relative_to(ROOT)}")


def rune_tint(img, col):
    """Tower bodies carry magenta (#FF00FF-ish) where the game tints with the socketed rune's colour: recolour it,
    keeping the shading, and return (tinted image, mask) so the factory/runtime can tint per rune."""
    img = img.convert("RGBA")
    px = img.load()
    mask = Image.new("L", img.size, 0)
    mp = mask.load()
    tr, tg, tb = hex_rgb(col)
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a and r > 120 and b > 120 and g < 0.55 * min(r, b) and abs(r - b) < 90:
                k = max(r, b) / 255
                px[x, y] = (int(tr * k), int(tg * k), int(tb * k), a)
                mp[x, y] = 255
    return img, mask


def tint_body(image, mask, base_color, rune_color):
    """Recolour the socketed rune using the matching silhouette, preserving alpha and shading."""
    image = image.convert("RGBA")
    mask = mask.convert("L")
    if image.size != mask.size:
        raise ValueError("Tower portrait and tint mask dimensions must match")
    base = hex_rgb(base_color)
    target = hex_rgb(rune_color)
    if base == target:
        return image
    ratios = [new / max(1, old) - 1 for old, new in zip(base, target)]
    rgba = bytearray(image.tobytes())
    for index, opacity in enumerate(mask.tobytes()):
        if opacity:
            for offset, ratio in enumerate(ratios):
                channel = index * 4 + offset
                value = rgba[channel]
                rgba[channel] = max(0, min(255, value + round(value * ratio * opacity / 255)))
    return Image.frombytes("RGBA", image.size, bytes(rgba))


def body_icon_bytes(root, src, display, tint):
    match = BODY_SOURCE.fullmatch(src)
    if not match:
        raise ValueError(f"Unknown tower body render {src!r}")
    size = select_size(display)
    name = match[1]
    out = root / BODY_OUTPUT
    portrait = out / f"{name}_{size}.png"
    mask = out / f"{name}_mask_{size}.png"
    source = (root / src).read_bytes()
    source_hash = hashlib.sha256(source).hexdigest()
    manifest = load_manifest(out)
    prior = manifest["files"].get(portrait.name, {})
    base = manifest.get("tint", BODY_TINT)
    if (prior.get("src") == src and prior.get("src_sha256") in (source_hash, source_hash[:16])
            and portrait.is_file() and mask.is_file()):
        mask_bytes = mask.read_bytes()
        with Image.open(portrait) as image, Image.open(BytesIO(mask_bytes)) as stencil:
            result = encoded(tint_body(image, stencil, base, tint))
        return portrait, result, {src: source_hash, mask.relative_to(root).as_posix():
                                  hashlib.sha256(mask_bytes).hexdigest()}
    # A fresh checkout can reconstruct the same derivative and mask from the voxel render.
    with Image.open(BytesIO(source)) as image:
        tinted, stencil = rune_tint(image, BODY_TINT)
    derivative = resize(process(tinted, "#C9B796"), size)
    stencil = stencil.resize((size, size), Image.LANCZOS)
    return portrait, encoded(tint_body(derivative, stencil, BODY_TINT, tint)), {src: source_hash}


def bodies(out, tint=BODY_TINT):
    """Tower body portraits (assets/ui/bodies/<body>_g<n>.png, tools/render_body_icons.gd): rune-colour parts tinted
    (default rune cyan) + a tint mask, then the same processing as the rune icons."""
    out.mkdir(parents=True, exist_ok=True)
    manifest = {"params": PARAMS, "tint": tint, "files": {}}
    for src in sorted((SRC / "bodies").glob("*_g[1-5].png")):
        img, mask = rune_tint(Image.open(src), tint)
        master = process(img, "#C9B796")
        for size in PARAMS["sizes"]:
            p = out / f"{src.stem}_{size}.png"
            resize(master, size).save(p, optimize=True)
            mask.resize((size, size), Image.LANCZOS).save(out / f"{src.stem}_mask_{size}.png", optimize=True)
            manifest["files"][p.name] = {"src": str(src.relative_to(ROOT)), "src_sha256": hashlib.sha256(src.read_bytes()).hexdigest()[:16],
                                         "sha256": hashlib.sha256(p.read_bytes()).hexdigest()[:16]}
    (out / "manifest.json").write_text(json.dumps(manifest, indent=1, sort_keys=True))
    print(f"{len(manifest['files'])} body icons -> {out.relative_to(ROOT)}")


def chests(out):
    """Same processing for the 3D voxel chest renders (assets/ui/chest_<kind>.png, tools/render_structure_icons.gd)."""
    out.mkdir(parents=True, exist_ok=True)
    manifest = {"params": PARAMS, "files": {}}
    for kind, col in CHESTS.items():
        src = SRC / f"chest_{kind}.png"
        master = process(Image.open(src), col)
        for size in PARAMS["sizes"]:
            p = out / f"chest_{kind}_{size}.png"
            resize(master, size).save(p, optimize=True)
            manifest["files"][p.name] = {"src": str(src.relative_to(ROOT)), "src_sha256": hashlib.sha256(src.read_bytes()).hexdigest()[:16],
                                         "sha256": hashlib.sha256(p.read_bytes()).hexdigest()[:16]}
    (out / "manifest.json").write_text(json.dumps(manifest, indent=1, sort_keys=True))
    print(f"{len(manifest['files'])} chest icons -> {out.relative_to(ROOT)}")


def main(argv):
    if "--chests" in argv:
        return chests(ROOT / CHEST_OUTPUT)
    if "--bodies" in argv:
        return bodies(ROOT / BODY_OUTPUT)
    if "--structures" in argv:
        return renders(ROOT / "tests/artifacts/factory2d/icons/structure", "structure", STRUCTURES)
    if "--enemies" in argv:
        return renders(ROOT / "tests/artifacts/factory2d/icons/enemy", "enemy", ENEMIES)
    out = (ROOT / (argv[argv.index("--out") + 1] if "--out" in argv else OUTPUT)).resolve()
    if not out.is_relative_to(ROOT):
        raise ValueError("Rune icon output must stay inside the project")
    fams = argv[argv.index("--families") + 1].split(",") if "--families" in argv else list(FAMILY)
    n = 0
    with Cache(out).lock("rune-icons"):
        manifest = load_manifest(out)
        for fam in fams:
            for grade in range(1, 6):
                src = SRC / f"rune_{fam}_g{grade}.png"
                source = src.read_bytes()
                source_hash = hashlib.sha256(source).hexdigest()
                with Image.open(BytesIO(source)) as loaded:
                    master = process(loaded, FAMILY[fam])
                for size in PARAMS["sizes"]:
                    target = out / f"{fam}_g{grade}_{size}.png"
                    data = encoded(resize(master, size))
                    atomic_write(target, data)
                    manifest["files"][target.name] = {"src": str(src.relative_to(ROOT)),
                                                       "src_sha256": source_hash,
                                                       "sha256": hashlib.sha256(data).hexdigest()}
                    n += 1
        write_json(out / "manifest.json", manifest)
    print(f"{n} icons -> {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main(sys.argv[1:])
