"""Publish the factory selections used by the game, without preview copy or dynamic data."""
from dataclasses import dataclass
from io import BytesIO

from PIL import Image

from ..core.cache import digest
from ..core.errors import atomic_write, canonical, write_json
from ..postprocess import rune_icons
from ..renderer.svg import SVG, pixel_size
from . import duet_parts, duet_sizes, duet_todo, godot_tokens, nine_slice


@dataclass(frozen=True)
class Selection:
    id: str
    state: str = "default"
    source_state: str | None = "default"
    params: dict | None = None
    layers: tuple | None = None
    crop: tuple | None = None
    margins: tuple | None = None


def selections(service):
    # Indices select authored layers after resolving the specified parameters.
    # Dynamic text, renders and bar values are supplied by the runtime.
    yield Selection("plaque.resource", layers=(0, 1, 2, 4, 5))
    yield Selection("plaque.wave", layers=(0,))
    yield Selection("button.start_wave", params={"label": ""}, margins=(12, 8, 12, 8))
    for state in ("default", "hover", "pressed", "disabled"):
        yield Selection("button.icon", state, state, {"sigil": "menu"})
    for state in ("default", "hover", "pressed", "disabled"):
        yield Selection("button.icon", f"remove_{state}", state, {"sigil": "minus"})
    for state, active in (("default", 1), ("paused", 0), ("double", 2), ("triple", 3), ("inactive", -1)):
        for hover in (-1, 0, 1, 2, 3):
            key = state if hover == -1 else f"{state}_hover{hover}"
            yield Selection("control.speed", key, params={"active": active, "hover": hover})
    for state, active, hover in (("extra", -1, -1), ("extra_hover", -1, 3), ("extra_active", 3, -1)):
        yield Selection("control.speed", state, params={"active": active, "hover": hover},
                        layers=(0, 10, 11), crop=(177, 0, 57, 46))
    yield Selection("chip.enemy_count", layers=(0, 2), params={"frame": 56})
    yield Selection("toast", layers=(0, 1, 2, 3), margins=(56, 10, 12, 10))
    yield Selection("banner.wave", params={"title_width": 180}, layers=(0, 2, 3),
                    margins=(46, 0, 46, 0))
    yield Selection("badge.level", layers=(0, 1))
    yield Selection("bar.xp", layers=(0, 1))
    yield Selection("bar.xp", "fill", params={"progress": 1}, layers=(2, 3), crop=(2, 22, 260, 14))
    yield Selection("bar.xp", "gain", params={"progress": 0, "gain": 1}, layers=(4,), crop=(2, 22, 260, 14))
    yield Selection("bar.castle", layers=(0, 1, 2))
    yield Selection("bar.castle", "fill", layers=(3, 4), crop=(41, 12, 124, 10))
    yield Selection("bar.boss", layers=(0, 1, 3, 4))
    yield Selection("bar.boss", "fill", params={"progress": 1}, layers=(5, 6), crop=(80, 33, 560, 22))
    yield Selection("bar.boss", "caps", layers=(7, 8))
    yield Selection("card.tower", source_state="f2_hud", layers=(0, 1, 2, 3))
    yield Selection("card.tower", "lintel", "f2_hud", {"name": ""}, layers=(9,),
                    crop=(130, 30, 40, 44), margins=(10, 8, 10, 8))
    for grade in range(1, 6):
        yield Selection("card.tower", f"beads{grade}", params={"grade": grade}, layers=(6,),
                        crop=(7, 11, 122, 122))
    for family in ("neutral", "fire", "ice", "electric", "poison", "water", "stone", "light",
                   "blood", "meteor", "volcano", "golem", "hive", "mana", "wind"):
        token = f"color.element.{family}" if family != "neutral" else "color.rune.cyan"
        params = {"color": godot_tokens._rgba(service.registry.tokens.values[token])}
        yield Selection("card.tower", f"halo_{family}", params=params, layers=(4,),
                        crop=(24, 28, 88, 88))
        yield Selection("card.tower", f"badge_{family}", params=params, layers=(7,),
                        crop=(82, 86, 40, 40))
    yield Selection("card.tower", "details", "f2_hud", {"details": ""}, layers=(13,), crop=(22, 258, 178, 44))
    yield Selection("card.tower", "sell", "f2_hud", {"sell": ""}, layers=(14,), crop=(220, 258, 178, 44))
    yield Selection("row.stat", params={"leader_start": 0, "leader_end": 376},
                    layers=(1,), crop=(0, 13, 376, 2))
    yield Selection("tooltip.rich", layers=(0, 1, 2, 3), margins=(12, 16, 12, 16))
    # HUD v3 (Claude, 29 Nov): granite bands, carved keys, wells, medallions, enemy cells, boss banner.
    yield Selection("hudv3.band", margins=(16, 16, 16, 16))
    for state in ("default", "hover", "pressed", "active"):
        yield Selection("hudv3.key", state, state, margins=(10, 8, 10, 8))
    yield Selection("hudv3.well", margins=(8, 8, 8, 8))
    # Joined speed control (Claude, 11 Dec, duet polish round 6): one trough, flush segments, lit chosen speed.
    yield Selection("hudv3.speed_track", margins=(12, 10, 12, 10))
    for state in ("default", "hover", "pressed", "active"):
        yield Selection("hudv3.speed_seg", state, state, margins=(8, 8, 8, 8))
    # Tempo rail (Claude, 11 Dec, duet polish round 9, asrin: "1x 5x much more distinct"): a groove (nine-slice, lit
    # up to the chosen stop), one octagon stop per speed and the cyan gem knob on the chosen one. Numbers are labels.
    for state in ("default", "lit"):
        yield Selection("hudv3.speed_groove", state, state, margins=(8, 6, 8, 6))
    for state in ("default", "hover", "pressed", "passed"):
        yield Selection("hudv3.speed_stop", state, state)
    for state in ("default", "hover"):
        yield Selection("hudv3.speed_knob", state, state)
    # Recipe rows (Claude, 11 Dec, duet polish round 9): one row per ability of the rune on the altar; selected = cyan light.
    for state in ("default", "hover", "selected", "locked"):
        yield Selection("hudv3.recipe_row", state, state, margins=(8, 8, 8, 8))
    # Loot reveal (Claude, 11 Dec, duet polish round 7, asrin: a clean glow, no rays): the rarity glow behind the chest
    # (320), behind each card (240) and on a merchant chest tile (96), and the rarity edge on a face-down 98x134 card. 1:1, never scaled.
    for rarity in ("common", "uncommon", "rare", "epic", "legendary"):
        src = "default" if rarity == "common" else rarity
        yield Selection("hudv3.loot_glow", rarity, src, {"d": 320})
        yield Selection("hudv3.loot_glow", "card_" + rarity, src, {"d": 240})
        yield Selection("hudv3.loot_glow", "tile_" + rarity, src, {"d": 96})
        yield Selection("hudv3.card_tell", rarity, src)
    for name in ("medallion_level", "medallion_wave", "medallion_castle"):
        yield Selection(f"hudv3.{name}")
    for state in ("default", "boss"):
        yield Selection("hudv3.cell", state, state)
    for state in ("default", "r1", "r2", "r3", "r4"):          # in-world front threat rank (front_markers.gd)
        yield Selection("hudv3.threat", state, state)
    yield Selection("hudv3.boss_banner")
    yield Selection("hudv3.boss_banner", "fill", "fill", crop=(120, 58, 614, 26))
    yield Selection("hudv3.boss_banner", "gain", "gain", crop=(120, 58, 614, 26))
    yield Selection("hudv3.boss_banner_compact")
    yield Selection("hudv3.boss_banner_compact", "fill", "fill", crop=(75, 39, 470, 12))
    yield Selection("hudv3.boss_banner_compact", "gain", "gain", crop=(75, 39, 470, 12))
    for state in ("default", "lit"):
        yield Selection("hudv3.gem", state, state)
    for state in ("castle", "rune_trader", "tower_architect", "relic_dealer", "gambler"):
        yield Selection("hudv3.awning", state, state)
    for state in ("default", "hover", "selected", "sold"):
        yield Selection("hudv3.tile", state, state)
    for state in ("default", "poor"):
        yield Selection("hudv3.price", state, state)
    # Settings controls (Claude, 6 Dec menu overhaul): switch, slider track / fill / knob in the hudv3 language
    for state in ("default", "off_hover", "on", "on_hover", "off_disabled", "on_disabled"):
        yield Selection("hudv3.switch", state, state)
    yield Selection("hudv3.slider_track", margins=(7, 6, 7, 6))
    yield Selection("hudv3.slider_fill", margins=(7, 6, 7, 6))
    for state in ("default", "hover", "disabled"):
        yield Selection("hudv3.slider_knob", state, state)
    yield Selection("hudv3.keystone", "default", "default")
    yield Selection("hudv3.keystone", "pip", "pip")
    yield Selection("hudv3.keystone", "stud", "stud")
    yield Selection("hudv3.slab", "default", "default")
    for state in ("default", "info", "blocked", "spent", "gain", "warning"):
        yield Selection("hudv3.toast", state, state)
    yield Selection("hudv3.portrait", "default", "default")
    yield Selection("hudv3.channel", "default", "default")
    for state in ("default", "gold", "red"):
        yield Selection("hudv3.lintel", state, state)
    yield Selection("hudv3.stage", "default", "default")
    yield Selection("hudv3.card_back", "default", "default")
    yield Selection("hudv3.sweep", "default", "default")
    for kind in ("primary", "secondary", "danger"):
        for suffix in ("", "_hover", "_pressed"):
            yield Selection("hudv3.button", kind + suffix, kind + suffix)
    yield Selection("hudv3.button", "disabled", "disabled")
    # Modular kit (Claude, 11 Dec, duet polish round 2): panel shell, title plate, rule, section strip, page tab,
    # item slots (below) and the craft altar ground. Variants are states; sizes are nine-slice or 1:1.
    for state in ("default", "gold", "rune", "deep", "danger"):
        yield Selection("hudv3.frame", state, state, {"w": 120, "h": 120}, margins=(28, 28, 28, 28))
    for state in ("default", "gold", "rune", "danger"):
        yield Selection("hudv3.header", state, state, {"w": 120, "h": 40}, margins=(24, 12, 24, 12))
    for state in ("default", "gold", "rune"):
        yield Selection("hudv3.divider", state, state, {"w": 64}, margins=(12, 5, 12, 5))
    for state in ("default", "rune", "gold", "danger"):
        yield Selection("hudv3.section", state, state, {"w": 96}, margins=(12, 8, 12, 8))
    for state in ("default", "hover", "active"):
        yield Selection("hudv3.tab", state, state, {"w": 140, "h": 40}, margins=(12, 12, 12, 12))
    # Item slots (round 3, asrin 11 Dec: keep the live shapes): rune = 45-degree chamfered square, tower = octagon
    # plate, artifact = pointy-top hexagon; grade frames g1-g5; light overlays per shape. Name suffix = size in px.
    def sized(cid, states, sizes, default_size):
        for size in sizes:
            for state in states:
                yield Selection(cid, state if size == default_size else f"{state}_{size}", state, {"s": size})
    grades = ("default", "g1", "g2", "g3", "g4", "g5", "locked")
    yield from sized("hudv3.rune_slot", grades, (48, 64, 84), 48)
    yield from sized("hudv3.tower_slot", grades, (48, 64, 92), 48)   # 92: tower card portrait frame
    yield from sized("hudv3.relic_slot", ("default", "r_common", "r_uncommon", "r_rare", "r_epic", "r_legendary",
                                          "cursed", "locked"), (48, 64), 64)
    lights = tuple(f"{shape}_{kind}" for shape in ("rune", "tower", "relic")
                   for kind in ("hover", "selected", "drop_ok", "drop_bad", "new"))
    yield from sized("hudv3.slot_light", lights, (48, 64, 84), 48)
    # Rune family wash for the well (round 4, asrin 11 Dec): over the slot, under the rune icon.
    yield from sized("hudv3.rune_tint", ("fire", "ice", "electric", "poison", "water", "stone", "light", "blood", "meteor",
                                         "volcano", "golem", "hive", "mana", "wind"), (48, 64, 84), 48)
    for state in ("g1", "g2", "g3", "g4", "g5"):
        yield Selection("hudv3.grade_tab", state, state)
    for state in ("default", "charged"):
        yield Selection("hudv3.altar", state, state)
    # Merchant chests (D5, 9 Dec): flat front walnut+iron chests in 3 sizes × 2 kinds × 5 rarity lock gems, 1:1
    for chest_kind, is_rune in (("rune", True), ("tower", False), ("artifact", False)):   # artifact: hexagon emboss
        for tier, dims, rivets, mega in (
            ("small", (48, 40), False, False),
            ("big", (56, 44), True, False),
            ("mega", (64, 48), True, True),
        ):
            for rarity in ("common", "uncommon", "rare", "epic", "legendary"):
                gem_val = godot_tokens._rgba(service.registry.tokens.values[f"color.gem.{rarity}"])
                yield Selection(
                    "merchant.chest",
                    f"{chest_kind}_{tier}_{rarity}",
                    "default",
                    {"w": dims[0], "h": dims[1], "has_rivets": rivets, "is_mega": mega, "is_rune": is_rune, "gem": gem_val,
                     "emboss_sides": 6 if chest_kind == "artifact" else 8, "emboss_rot": -90 if chest_kind == "artifact" else 22.5},
                )
    for id in ("coach.frame", "coach.frame_gem", "coach.line", "coach.line_inlay", "coach.halo", "coach.pointer",
               "coach.narrator", "coach.emblem", "coach.pip", "coach.action", "coach.badge",
               "coach.ground", "coach.ground_inner", "coach.ground_core", "coach.pillar",
               "intro.body", "intro.lintel", "intro.portrait", "intro.line", "intro.dot", "intro.letterbox"):
        yield Selection(id)
    for state in ("enemy", "tower"):
        yield Selection("intro.lintel", state, state)
    for state in ("active", "done"):
        yield Selection("coach.pip", state, state)
    yield Selection("chip.label", params={"label": "", "w": 112}, layers=(0,), margins=(8, 8, 8, 8))
    # structure decision stage (option A, framed diorama): frame only; the runtime adds the structure render and lintel
    yield Selection("stage.structure", layers=(0, 1, 2, 3))
    prefixes = ("icon.sigil.ability.", "icon.sigil.artifact.", "icon.ui.")
    for asset in sorted(service.registry.sources):
        if asset.startswith(prefixes):
            yield Selection(asset, source_state=None, params={"color": "#FFFFFF"})


def _write_entry(output, entries, id, state, scale, blob, dims, content, **metadata):
    suffix = "" if scale == 1 else "@2x"
    path = f"{id}/{state}{suffix}.png"
    target = output / path
    if not target.is_file() or target.read_bytes() != blob:
        atomic_write(target, blob)
    entry = entries.setdefault(id, {}).setdefault(state, {})
    entry[str(scale)] = {"path": path, "size": dims, "content_rect": content,
                         "sha256": digest(blob), **metadata}


def _body_portraits(root, output, entries, cache):
    index = cache.read_index()
    records = {}
    for source in sorted((root / "assets/ui/bodies").glob("*_g[1-5].png")):
        payload = source.read_bytes()
        derivative = stencil = None
        for logical, suffix in ((96, ""), (72, "72")):
          for scale in (1, 2):
            size = logical * scale
            for id in ("portrait.body" + suffix, "portrait.body_mask" + suffix):
                key = digest(canonical(["r1-body-v1", id, size, digest(payload), rune_icons.PARAMS]))
                blob = cache.get(key, "png", index.get(key))
                if blob is None:
                    if derivative is None:
                        with Image.open(BytesIO(payload)) as image:
                            tinted, stencil = rune_icons.rune_tint(image, rune_icons.BODY_TINT)
                        derivative = rune_icons.process(tinted, "#C9B796")
                    image = (rune_icons.resize(derivative, size) if not id.startswith("portrait.body_mask")
                             else stencil.resize((size, size), Image.Resampling.LANCZOS))
                    blob = rune_icons.encoded(image)
                    cache.put(key, "png", blob)
                    records[key] = {"format": "png", "sha256": digest(blob)}
                _write_entry(output, entries, id, source.stem, scale, blob, [size, size], [0, 0, size, size])
    cache.record(records)


## 3D renders published at their exact display sizes (user 29 Nov: "scale is always 1:1"): the game draws each one
## at its own pixels instead of shrinking the 256 px render. id = render.<kind><size>, state = the render's name.
RENDER_SIZES = {"structure": ((72,), "structure_{}", {k: "#C9B796" for k in ("altar", "caravan", "cave", "runestone", "tribe")}),
                "chest": ((56, 72, 128), "chest_{}", rune_icons.CHESTS),     # 56: shop cards (chests v4, 9 Dec)
                "enemy": ((32, 44, 72), "enemy_{}", rune_icons.ENEMIES),     # 32: wave count badge (Duet request, 13 Dec)
                "stall": ((64, 72, 84), "structure_stall_{}", {k: "#C9B796" for k in ("castle", "rune_trader", "tower_architect", "relic_dealer", "gambler", "priest", "blacksmith", "money_changer")})}


def _render_icons(root, output, entries, cache):
    index = cache.read_index()
    records = {}
    for kind, (sizes, pattern, table) in RENDER_SIZES.items():
        for name, halo in sorted(table.items()):
            source = root / "assets/ui" / (pattern.format(name) + ".png")
            if not source.is_file():
                continue
            payload = source.read_bytes()
            master = None
            for logical in sizes:
                for scale in (1, 2):
                    size = logical * scale
                    key = digest(canonical(["r1-render-v1", kind, size, digest(payload), halo, rune_icons.PARAMS]))
                    blob = cache.get(key, "png", index.get(key))
                    if blob is None:
                        if master is None:
                            with Image.open(BytesIO(payload)) as image:
                                master = rune_icons.process(image.convert("RGBA"), halo)
                        blob = rune_icons.encoded(rune_icons.resize(master, size))
                        cache.put(key, "png", blob)
                        records[key] = {"format": "png", "sha256": digest(blob)}
                    _write_entry(output, entries, f"render.{kind}{logical}", name, scale, blob, [size, size], [0, 0, size, size])
    cache.record(records)


def publish(service, *, output=None):
    service.refresh()
    service.fonts.refresh()
    output = output if output is not None else service.root / "assets/ui/f2d"
    svg = SVG(service.fonts, service.root)
    items = []
    for choice in selections(service):
        source_id = choice.id if choice.id.startswith("icon.") else f"component.{choice.id}"
        spec = service.compiler.compile(source_id, state=choice.source_state, params=choice.params)
        if choice.layers is not None:
            spec = spec | {"layers": [spec["layers"][index] for index in choice.layers]}
        if choice.margins is not None:
            # merge, never replace: the component's own centre/edge modes (tile) and content margins must survive
            spec = spec | {"stretch": {"center": "tile", "edges": "tile"} | spec.get("stretch", {}) | {"mode": "nine_slice", "margins": list(choice.margins)}}   # tile by default (UI 1:1 rule)
        size = (spec["size"]["w"], spec["size"]["h"])
        key = choice.id.replace("icon.sigil.", "icon.")
        for scale in (1, 2):
            document = svg.compile(spec, size, scale, include_bleed=False)
            items.append((key, choice, spec, scale, document))
    runner = service._runner()
    cache = service.cache
    entries = {}
    rendered = {}
    def renderer_key(document):
        return digest(runner.version.encode() + b"\0" + document)


    with cache.lock("runtime-publish"):
        index = cache.read_index()
        records = {}
        missing = {renderer_key(item[-1]): item[-1] for item in items}
        for key in tuple(missing):
            blob = cache.get(key, "png", index.get(key))
            if blob is not None:
                rendered[key] = blob
                del missing[key]
        for key, raster in zip(missing, runner.batch(missing.values())):
            cache.put(key, "png", raster.png)
            rendered[key] = raster.png
            records[key] = {"format": "png", "sha256": digest(raster.png)}
        cache.record(records)
        for id, choice, spec, scale, document in items:
            blob = rendered[renderer_key(document)]
            size = (spec["size"]["w"], spec["size"]["h"])
            if choice.crop:
                x, y, w, h = choice.crop
                with Image.open(BytesIO(blob)) as image:
                    buffer = BytesIO()
                    image.crop(tuple(v * scale for v in (x, y, x + w, y + h))).save(buffer, format="PNG")
                blob = buffer.getvalue()
                size = (w, h)
            dims = list(pixel_size(size, scale))
            margins = None
            content = [0, 0, *dims]
            mode = spec.get("stretch", {}).get("mode")
            if mode == "nine_slice":
                # Crop selections describe a new source canvas.
                meta = nine_slice.metadata(spec | {"size": dict(zip(("w", "h"), size))}, scale)
                margins = meta["margins"]
                left, top, right, bottom = meta["content_margins"]
                content = [left, top, dims[0] - left - right, dims[1] - top - bottom]
            metadata = {"margins": margins, "edges": meta["edges"]} if margins is not None else {}
            _write_entry(output, entries, id, choice.state, scale, blob, dims, content, **metadata)
        _body_portraits(service.root, output, entries, cache)
        _render_icons(service.root, output, entries, cache)
        # Duet 13 Dec: native seats for the open requests (production/duet/DUET_REQUESTS.md 3-25)
        duet_sizes.publish_vector(service, svg, runner, output, entries, _write_entry)
        duet_sizes.publish_raster(service.root, output, entries, _write_entry)
        duet_parts.publish(runner, output, entries, _write_entry)
        # Duet 14 Dec: open items of production/duet/TODO_DUET.md (runic disc, tall count plate, legacy replacements)
        duet_todo.publish(runner, output, entries, _write_entry)
        manifest = output / "manifest.json"
        write_json(manifest, {"version": 1, "entries": entries})
    return {"out": [str(manifest)], "published": sum(len(scales) for states in entries.values() for scales in states.values())}
