"""Native display sizes for the open Duet requests (Duet, 13 Dec 2026, production/duet/DUET_REQUESTS.md 3-25).

Every state here is drawn at its exact seat (user 29 Nov: "scale is always 1:1"), with its 2x twin:

* vector icons (carved-shade 48 px sigils) re-rendered at 8x, tight-cropped and fitted to small square seats
  (`icon.ui.*` / `icon.ability.*` state `default_<size>`),
* the approved voxel renders (legacy 256 px rune / structure / chest PNGs) resampled to their seats with the same
  visible framing the game draws today (`render.<kind><size>` / `render.chest_card` / `render.structure_card`),
* the legacy resource medallions resampled to price, ledger and medallion seats (`glyph.*`, `render.resource84`,
  `render.krp<size>`, `render.emblem<size>`).

Glyph states are tight: the art fills the square minus a 1 px (1x) breathing ring. Render states keep the whole
canvas so the game's existing KEEP_ASPECT_CENTERED framing is unchanged.
"""
from io import BytesIO

from PIL import Image, ImageFilter

from ..postprocess import rune_icons

VERSION = "duet-sizes-v1"
FAMILIES = ("fire", "ice", "electric", "poison", "water", "stone", "light", "blood", "meteor", "volcano", "golem",
            "hive", "mana", "wind")
STRUCTURES = ("altar", "caravan", "cave", "runestone", "tribe", "seraph", "stall_castle", "stall_rune_trader",
              "stall_tower_architect", "stall_relic_dealer", "stall_gambler")

# --- vector glyph seats ------------------------------------------------------------------------------------------
# request 9 (HUD tabs + castle HP), 12 (account sidebar), 7 (faith sigil), 22 (corner-socket plus, whole canvas)
ICON_SEATS = {
    "icon.ui.hammer": (22,), "icon.ui.scales": (22,), "icon.ui.skull": (22,), "icon.ui.castle": (18,),
    "icon.ui.play": (18,), "icon.ui.gear": (18,), "icon.ui.faith": (52, 18),
    # 13 Dec playtest list: letter sources (list row 18 / 22), camp exit, path marker, end run
    **{f"icon.ui.letter_{g}": (18, 22) for g in ("city", "trade", "military", "rune", "temple", "mine", "blood", "merchants")},
    "icon.ui.camp_exit": (18, 24), "icon.ui.path_marker": (18, 24), "icon.ui.end_run": (18, 22),
}
WHOLE_CANVAS = {"icon.ui.plus": (36,)}
ABILITY_SEATS = (10, 9, 8)          # request 21: glyphs inside the 16/14/12 px craft seats
TREE_SEATS = (10, 12, 16, 22)       # request 23: spec small 10 / notable 16 / keystone 22, grace 12
# tree glyphs that are not body (tw_*) or rune glyphs: scripts/meta/tree_text.gd ICONS + node fallbacks
TREE_ICONS = ("icon.ui.st_burn", "icon.ability.meteor_strike", "icon.ui.st_slow", "icon.ui.cl_sharpshooter",
              "icon.ui.tower", "icon.ability.chain", "icon.ability.confluence", "icon.ui.mana", "icon.ui.shop",
              "icon.artifact.s01", "icon.ui.play", "icon.ability.fire_hit", "icon.ui.gear")


def _png(image):
    return rune_icons.encoded(image)


def _sharpen(image, size):
    rgb = image.convert("RGB").filter(ImageFilter.UnsharpMask(radius=0.6, percent=55 if size <= 24 else 40,
                                                                threshold=1))
    return Image.merge("RGBA", (*rgb.split(), image.getchannel("A")))


def _fit(image, box_w, box_h, pad=0):
    """Scale `image` (already cropped) into box_w x box_h minus `pad` per side, centred, aspect kept."""
    aw, ah = box_w - 2 * pad, box_h - 2 * pad
    k = min(aw / image.width, ah / image.height)
    w, h = max(1, round(image.width * k)), max(1, round(image.height * k))
    scaled = image.resize((w, h), Image.LANCZOS)
    canvas = Image.new("RGBA", (box_w, box_h), (0, 0, 0, 0))
    canvas.alpha_composite(scaled, ((box_w - w) // 2, (box_h - h) // 2))
    return _sharpen(canvas, max(box_w, box_h))


def _tight(image):
    box = image.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    return image.crop(box) if box else image


def _glyph(image, size, scale):
    """Tight glyph fitted to a square seat with a 1 px (per scale) breathing ring; tiny seats keep 0 px."""
    px = size * scale
    pad = 0 if size <= 12 else scale
    return _fit(_tight(image), px, px, pad)


def _whole(image, size, scale):
    px = size * scale
    return _sharpen(image.resize((px, px), Image.LANCZOS), px) if image.width != px else image


class _Writer:
    def __init__(self, output, entries, write_entry):
        self.output, self.entries, self.write_entry = output, entries, write_entry

    def put(self, id, state, scale, image):
        blob = _png(image)
        dims = [image.width, image.height]
        self.write_entry(self.output, self.entries, id, state, scale, blob, dims, [0, 0, *dims])


def _icon_master(service, svg, runner, id):
    """The 48 px sigil rendered at 8x (384 px), white, as published (params color #FFFFFF)."""
    spec = service.compiler.compile(id, state=None, params={"color": "#FFFFFF"})
    size = (spec["size"]["w"], spec["size"]["h"])
    document = svg.compile(spec, size, 8, include_bleed=False)
    raster = runner.batch([document])[0]
    return Image.open(BytesIO(raster.png)).convert("RGBA")


def publish_vector(service, svg, runner, output, entries, write_entry):
    writer = _Writer(output, entries, write_entry)
    sources = set(service.registry.sources)
    plan = {}
    for id, sizes in ICON_SEATS.items():
        plan.setdefault(id, set()).update(sizes)
    for id in sorted(s for s in sources if s.startswith("icon.sigil.ability.")):
        plan.setdefault(id, set()).update(ABILITY_SEATS)
    tree = set(TREE_ICONS) | {s.replace("icon.sigil.", "icon.") for s in sources if s.startswith("icon.ui.tw_")}
    for id in tree:
        source = id.replace("icon.ability.", "icon.sigil.ability.").replace("icon.artifact.", "icon.sigil.artifact.")
        if source in sources:
            plan.setdefault(source, set()).update(TREE_SEATS)
    for source, sizes in sorted(plan.items()):
        master = _icon_master(service, svg, runner, source)
        key = source.replace("icon.sigil.", "icon.")
        for size in sorted(sizes):
            for scale in (1, 2):
                writer.put(key, f"default_{size}", scale, _glyph(master, size, scale))
    for id, sizes in WHOLE_CANVAS.items():
        master = _icon_master(service, svg, runner, id)
        for size in sizes:
            for scale in (1, 2):
                writer.put(id, f"default_{size}", scale, _whole(master, size, scale))
    return sum(len(v) for v in plan.values()) * 2


def _open(path):
    with Image.open(path) as image:
        return image.convert("RGBA")


def _used_grown(image, grow=6):
    """The rect StructureFrameView samples today: alpha used rect grown 6 px, clipped to the canvas."""
    box = image.getchannel("A").getbbox()
    if not box:
        return image
    x0, y0, x1, y1 = box
    return image.crop((max(0, x0 - grow), max(0, y0 - grow), min(image.width, x1 + grow), min(image.height, y1 + grow)))


def publish_raster(root, output, entries, write_entry):
    writer = _Writer(output, entries, write_entry)
    ui = root / "assets/ui"
    rune = ui / "rune"
    count = 0

    def both(id, state, make):
        nonlocal count
        for scale in (1, 2):
            writer.put(id, state, scale, make(scale))
            count += 1

    # 4, 22, 25: rune slot renders, whole canvas (same framing as the 256 px draw); 23: tight tree glyphs (g1)
    for fam in FAMILIES:
        for grade in range(1, 6):
            src = ui / f"rune_{fam}_g{grade}.png"
            if not src.is_file():
                continue
            image = _open(src)
            for size in (48, 44, 34, 28, 27):
                both(f"render.rune{size}", f"{fam}_g{grade}", lambda s, i=image, z=size: _whole(i, z, s))
            if grade == 1:
                for size in TREE_SEATS:
                    both(f"render.rune{size}", f"{fam}_g1", lambda s, i=image, z=size: _glyph(i, z, s))

    # 6: structure stage at 210 (whole canvas, as drawn inside hudv3.stage)
    for kind in STRUCTURES:
        src = ui / f"structure_{kind}.png"
        if src.is_file():
            image = _open(src)
            both("render.structure210", kind, lambda s, i=image: _whole(i, 210, s))

    # 16: caravan chest cards, the sampled rect (used rect + 6 px) at 114 px high
    for chest in ("supply", "merchant", "sealed"):
        image = _used_grown(_open(ui / f"chest_{chest}.png"))
        w = round(image.width * 114 / image.height)
        both("render.chest_card", chest, lambda s, i=image, w=w: _fit(i, w * s, 114 * s))

    # 17: structure choice cards, the sampled rect fitted to the measured visible seat
    for kind, (bw, bh) in {"cave": (162, 135), "altar": (163, 147), "caravan": (162, 125), "tribe": (163, 102),
                           "seraph": (153, 177)}.items():
        image = _used_grown(_open(ui / f"structure_{kind}.png"))
        k = min(bw / image.width, bh / image.height)
        w, h = round(image.width * k), round(image.height * k)
        both("render.structure_card", kind, lambda s, i=image, w=w, h=h: _fit(i, w * s, h * s))

    # 3, 7: price / ledger glyphs (tight), default state = the most used seat
    glyphs = {
        "glyph.mana": ("resource__icon__mana.png", 18, (15, 16, 18, 40)),
        "glyph.mana_stone": ("resource__icon__mana-stone.png", 18, (15, 16, 18, 40)),
        "glyph.krp": ("resource__icon__krp.png", 18, (18, 20, 22, 24)),
        "glyph.enemy": ("resource__icon__enemy.png", 20, (20, 36)),
        "glyph.relic": ("resource__icon__relic.png", 20, (20,)),
        "glyph.wave": ("resource__icon__wave.png", 20, (20, 22)),
    }
    for id, (name, default, sizes) in glyphs.items():
        image = _open(rune / name)
        for size in sizes:
            state = "default" if size == default else f"default_{size}"
            both(id, state, lambda s, i=image, z=size: _glyph(i, z, s))

    # 10: runestone decision resources at 84 (whole 112 canvas, as drawn today)
    for state, name in (("mana", "resource__icon__mana.png"), ("mana_stone", "resource__icon__mana-stone.png")):
        image = _open(rune / name)
        both("render.resource84", state, lambda s, i=image: _whole(i, 84, s))

    # 7, 11: KRP medallion at 72 (run end) and 64 (account), whole 160 canvas
    image = _open(rune / "resource__icon__krp-64.png")
    for size in (72, 64):
        both(f"render.krp{size}", "medallion", lambda s, i=image, z=size: _whole(i, z, s))

    # 13, 23: meta emblem at 132 (sidebar), 54 (reward fly), whole canvas; 26 (tree centre) tight
    image = _open(rune / "meta__emblem.png")
    for size in (132, 54):
        both(f"render.emblem{size}", "default", lambda s, i=image, z=size: _whole(i, z, s))
    both("render.emblem26", "default", lambda s, i=image: _glyph(i, 26, s))
    return count
