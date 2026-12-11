#!/usr/bin/env python3
"""RuneCraft Run v3 biome tileset & decor factory (4 new biomes + reference meadow contract).

Generates 50x50 terrain tiles (15 canonical tiles matching assets/tiles/ roles and connection bits)
and 17 bespoke blocky decor props per biome for:
  - mountain  (Alpine Mountain Pass)
  - glacier   (Glacier & Ice Lake)
  - canyon    (Desert Canyon)
  - volcanic  (Ash & Volcanic Field)

Every asset is written to versioned paths:
  - Palettes:   production/tileset/design/biomes/<biome>_palette.json
  - VOX + JSON: production/tileset/generated/biomes/<biome>/{tiles,props}/
  - Raw GLB:    production/exports/v3_biomes_<ver>/<biome>/{tiles,props}/ (+ .export.json receipts)
  - Validation: docs/reports/tileset/biomes_v3_validation.json

Never touches production/vox/user/, production/vox/final/, production/approved_models/,
or production/exports/claude_terrain_v13/.

Usage:
  python3 production/tileset/pipeline/biomes_v3.py generate [--biomes mountain,glacier,canyon,volcanic]
  python3 production/tileset/pipeline/biomes_v3.py validate [--biomes ...]
  python3 production/tileset/pipeline/biomes_v3.py export-glb [--biomes ...] [--version v1]
  python3 production/tileset/pipeline/biomes_v3.py all [--version v1]
"""
from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent                                   # production/tileset
PROJECT = ROOT.parents[1]
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(PROJECT / "production" / "tools" / "voxel"))

import numpy as np  # noqa: E402

from voxcore.vox_io import Scene, Instance, write_vox, read_vox, palette_rgba, bottom_translation  # noqa: E402
from voxcore.volume import Volume, N, E, S, W, rotate_mask, mask_dict  # noqa: E402
from generator import tiles as tl  # noqa: E402
from generator import catalog as cat  # noqa: E402
from generator import decorations as deco  # noqa: E402
from validators import checks  # noqa: E402

SCALE = json.loads((PROJECT / "production" / "specs" / "voxel_scale.json").read_text())
VOX_UNIT = SCALE["voxel_world_units"]
GEN_ROOT = ROOT / "generated" / "biomes"
PAL_ROOT = ROOT / "design" / "biomes"

RENDER = [
    {"_type": "_inf", "_i": "0.85", "_k": "255 246 230", "_angle": "55 35", "_area": "0.07", "_disk": "0"},
    {"_type": "_uni", "_i": "0.6", "_k": "220 232 255"},
    {"_type": "_film", "_expo": "1", "_vig": "0", "_aces": "0", "_gam": "2.2"},
    {"_type": "_bg", "_color": "52 58 64"},
    {"_type": "_ground", "_color": "52 58 64", "_hor": "0.1"},
    {"_type": "_setting", "_ground": "0", "_grid": "0", "_edge": "0", "_bg_c": "1", "_bg_a": "0",
     "_scale": "1 1 1", "_cell": "1"},
]

BIOME_ORDER = ["mountain", "glacier", "canyon", "volcanic"]

# ------------------------------------------------------------------ palettes
# Semantic keys required by TileBuilder / checks:
#   grass, grass_b, grass_dark, soil, dirt, dirt_b, dirt_edge,
#   water, water_light, water_deep, riverbed, water_glint,
#   sand, sand_shadow, bank_wall, wood, wood_light, wood_dark, plank_seam,
#   stone, stone_dark, stone_light, earth, earth_b, earth_dark,
#   rock, rock_b, rock_dark
# Plus biome decor colours (indices 30..44).

BIOME_PALETTES: dict[str, dict] = {
    "mountain": {
        "id": "runecraft_biome_mountain_v1",
        "notes": "Alpine Mountain Pass: cool granite ground, warm cobble road, sapphire torrent, dark-teal pines, purple heather.",
        "colors": {
            "grass":        {"index": 1,  "hex": "#8E97A0", "role": "granite highland top A"},
            "grass_b":      {"index": 2,  "hex": "#969FA8", "role": "granite highland top B"},
            "grass_dark":   {"index": 3,  "hex": "#727C87", "role": "granite shadow"},
            "soil":         {"index": 4,  "hex": "#56606C", "role": "tile body / slate base"},
            "dirt":         {"index": 5,  "hex": "#CEB992", "role": "warm highland cobble road A"},
            "dirt_b":       {"index": 6,  "hex": "#D8C5A0", "role": "warm highland cobble road B"},
            "dirt_edge":    {"index": 7,  "hex": "#A58F6B", "role": "road curb"},
            "water":        {"index": 8,  "hex": "#2072D8", "role": "sapphire torrent mid"},
            "water_light":  {"index": 9,  "hex": "#58B4F2", "role": "torrent shallow foam rim"},
            "water_deep":   {"index": 10, "hex": "#144D9C", "role": "torrent deep channel"},
            "riverbed":     {"index": 11, "hex": "#183F73", "role": "submerged bed"},
            "water_glint":  {"index": 12, "hex": "#8CD4FA", "role": "torrent glint streaks"},
            "sand":         {"index": 13, "hex": "#B8BFC6", "role": "gravel bank strip"},
            "sand_shadow":  {"index": 14, "hex": "#9CA4AD", "role": "gravel shade"},
            "bank_wall":    {"index": 15, "hex": "#78828E", "role": "river bank slate wall"},
            "wood":         {"index": 16, "hex": "#9B7450", "role": "mountain bridge planks"},
            "wood_light":   {"index": 17, "hex": "#AE855F", "role": "bridge alternate planks"},
            "wood_dark":    {"index": 18, "hex": "#63462E", "role": "timber posts/trunks"},
            "plank_seam":   {"index": 19, "hex": "#6E4F34", "role": "bridge plank seam"},
            "stone":        {"index": 20, "hex": "#98A0AA", "role": "granite block"},
            "stone_dark":   {"index": 21, "hex": "#6B7684", "role": "cliff slate upper strata"},
            "stone_light":  {"index": 22, "hex": "#C2C9D1", "role": "lit granite cap"},
            "earth":        {"index": 23, "hex": "#7A8490", "role": "mid granite cliff"},
            "earth_b":      {"index": 24, "hex": "#858F9B", "role": "mid granite B"},
            "earth_dark":   {"index": 25, "hex": "#5E6976", "role": "sub-rim cliff slate"},
            "rock":         {"index": 26, "hex": "#B0B7BF", "role": "stairs granite tread"},
            "rock_b":       {"index": 27, "hex": "#BAC1C9", "role": "stairs tread B"},
            "rock_dark":    {"index": 28, "hex": "#505B68", "role": "cliff slate deep strata"},
            "grass_light":  {"index": 29, "hex": "#A2ACB6", "role": "granite highlight"},
            # decor
            "pine_mid":     {"index": 30, "hex": "#235E4A", "role": "alpine pine foliage sides"},
            "pine_top":     {"index": 31, "hex": "#337B60", "role": "alpine pine lit top"},
            "pine_dark":    {"index": 32, "hex": "#184637", "role": "alpine pine shaded band"},
            "trunk":        {"index": 33, "hex": "#694B38", "role": "weathered mountain trunk"},
            "heather":      {"index": 34, "hex": "#B86CC8", "role": "alpine purple heather"},
            "heather_lit":  {"index": 35, "hex": "#DC9EE8", "role": "heather bright bloom"},
            "lichen":       {"index": 36, "hex": "#6D9C7A", "role": "hardy highland lichen tuft"},
            "snow_dust":    {"index": 37, "hex": "#DCE6EE", "role": "high peak snow dusting"},
        },
    },
    "glacier": {
        "id": "runecraft_biome_glacier_v1",
        "notes": "Glacier & Ice Lake: crisp snowfield, dark frost-slate road, arctic fjord water, cyan ice spires & snow-capped pines.",
        "colors": {
            "grass":        {"index": 1,  "hex": "#DCEBF5", "role": "snowfield top A"},
            "grass_b":      {"index": 2,  "hex": "#E4F1FA", "role": "snowfield top B"},
            "grass_dark":   {"index": 3,  "hex": "#BBD4E6", "role": "snow shadow"},
            "soil":         {"index": 4,  "hex": "#8AAEC7", "role": "permafrost tile body"},
            "dirt":         {"index": 5,  "hex": "#728598", "role": "dark frost-slate road A"},
            "dirt_b":       {"index": 6,  "hex": "#8194A8", "role": "dark frost-slate road B"},
            "dirt_edge":    {"index": 7,  "hex": "#56697C", "role": "frost-slate curb"},
            "water":        {"index": 8,  "hex": "#1E6EC4", "role": "arctic fjord mid"},
            "water_light":  {"index": 9,  "hex": "#52B2EE", "role": "fjord ice rim"},
            "water_deep":   {"index": 10, "hex": "#11468A", "role": "fjord deep channel"},
            "riverbed":     {"index": 11, "hex": "#0E3466", "role": "submerged bed"},
            "water_glint":  {"index": 12, "hex": "#86D4FA", "role": "fjord ice shimmer"},
            "sand":         {"index": 13, "hex": "#BED9EB", "role": "ice-shelf bank strip"},
            "sand_shadow":  {"index": 14, "hex": "#9FC2DA", "role": "ice-shelf shade"},
            "bank_wall":    {"index": 15, "hex": "#7BAAC8", "role": "ice-shelf bank wall"},
            "wood":         {"index": 16, "hex": "#6B564A", "role": "dark weathered bridge planks"},
            "wood_light":   {"index": 17, "hex": "#7F695C", "role": "bridge alternate planks"},
            "wood_dark":    {"index": 18, "hex": "#4A3A32", "role": "dark timber posts/trunks"},
            "plank_seam":   {"index": 19, "hex": "#4E3E35", "role": "bridge plank seam"},
            "stone":        {"index": 20, "hex": "#92A8BC", "role": "frosted granite block"},
            "stone_dark":   {"index": 21, "hex": "#5A7088", "role": "permafrost rock upper strata"},
            "stone_light":  {"index": 22, "hex": "#C2D8E8", "role": "frosted stone cap"},
            "earth":        {"index": 23, "hex": "#72C6EB", "role": "glacier ice upper band"},
            "earth_b":      {"index": 24, "hex": "#84D2F2", "role": "glacier ice B"},
            "earth_dark":   {"index": 25, "hex": "#6BC4EA", "role": "glacier cyan cliff lip"},
            "rock":         {"index": 26, "hex": "#A4B8C9", "role": "frost-stone stairs tread"},
            "rock_b":       {"index": 27, "hex": "#B4C6D6", "role": "stairs tread B"},
            "rock_dark":    {"index": 28, "hex": "#465B72", "role": "deep alpine cliff rock"},
            "grass_light":  {"index": 29, "hex": "#EEF6FC", "role": "snow highlight"},
            # decor
            "ice_mid":      {"index": 30, "hex": "#5EC4EC", "role": "glacier crystal sides"},
            "ice_top":      {"index": 31, "hex": "#C8EEFC", "role": "glacier crystal lit top"},
            "ice_deep":     {"index": 32, "hex": "#3494C8", "role": "glacier crystal core/base"},
            "spruce":       {"index": 33, "hex": "#2B5B5E", "role": "arctic dark blue-spruce"},
            "spruce_dark":  {"index": 34, "hex": "#1E4347", "role": "arctic spruce shade"},
            "snow_cap":     {"index": 35, "hex": "#ECF6FC", "role": "thick snow cap on props"},
            "trunk":        {"index": 36, "hex": "#5B4438", "role": "frost-pine trunk"},
        },
    },
    "canyon": {
        "id": "runecraft_biome_canyon_v1",
        "notes": "Desert Canyon: terracotta red-rock plateau, bleached limestone road, turquoise oasis channel, saguaro cacti & flat mesa hoodoos.",
        "colors": {
            "grass":        {"index": 1,  "hex": "#D68046", "role": "terracotta desert top A"},
            "grass_b":      {"index": 2,  "hex": "#DE8A50", "role": "terracotta desert top B"},
            "grass_dark":   {"index": 3,  "hex": "#B86632", "role": "terracotta shadow"},
            "soil":         {"index": 4,  "hex": "#A8522E", "role": "red-sandstone tile body"},
            "dirt":         {"index": 5,  "hex": "#EDE0C2", "role": "bleached limestone road A"},
            "dirt_b":       {"index": 6,  "hex": "#F5EAD0", "role": "bleached limestone road B"},
            "dirt_edge":    {"index": 7,  "hex": "#C9B186", "role": "sandstone road curb"},
            "water":        {"index": 8,  "hex": "#1C9AB8", "role": "oasis water mid (blue-keyed)"},
            "water_light":  {"index": 9,  "hex": "#58CAE0", "role": "oasis shallow rim"},
            "water_deep":   {"index": 10, "hex": "#126D8E", "role": "oasis deep channel"},
            "riverbed":     {"index": 11, "hex": "#104E66", "role": "submerged bed"},
            "water_glint":  {"index": 12, "hex": "#8CE2F2", "role": "oasis shimmer"},
            "sand":         {"index": 13, "hex": "#EBC374", "role": "golden oasis sand bank"},
            "sand_shadow":  {"index": 14, "hex": "#D4A85B", "role": "sand shade"},
            "bank_wall":    {"index": 15, "hex": "#BD8E4A", "role": "sandstone bank wall"},
            "wood":         {"index": 16, "hex": "#A87B4C", "role": "palm-timber bridge planks"},
            "wood_light":   {"index": 17, "hex": "#BC8F5E", "role": "bridge alternate planks"},
            "wood_dark":    {"index": 18, "hex": "#744F2C", "role": "desert timber beams"},
            "plank_seam":   {"index": 19, "hex": "#7D5834", "role": "bridge plank seam"},
            "stone":        {"index": 20, "hex": "#D9B684", "role": "sandstone pier block"},
            "stone_dark":   {"index": 21, "hex": "#C4723C", "role": "ochre canyon cliff strata"},
            "stone_light":  {"index": 22, "hex": "#ECD0A4", "role": "lit sandstone cap"},
            "earth":        {"index": 23, "hex": "#C96A3A", "role": "burnt sienna rock"},
            "earth_b":      {"index": 24, "hex": "#D67746", "role": "burnt sienna B"},
            "earth_dark":   {"index": 25, "hex": "#B5532E", "role": "sub-rim red mesa band"},
            "rock":         {"index": 26, "hex": "#E4CCA0", "role": "carved sandstone stairs"},
            "rock_b":       {"index": 27, "hex": "#EED8B0", "role": "stairs tread B"},
            "rock_dark":    {"index": 28, "hex": "#8F3D20", "role": "deep canyon cliff strata"},
            "grass_light":  {"index": 29, "hex": "#E6985C", "role": "terracotta highlight"},
            # decor
            "cactus":       {"index": 30, "hex": "#4E9A48", "role": "saguaro cactus mid"},
            "cactus_top":   {"index": 31, "hex": "#6AB85C", "role": "saguaro lit top"},
            "cactus_dark":  {"index": 32, "hex": "#367534", "role": "saguaro shaded base"},
            "palm_trunk":   {"index": 33, "hex": "#9E7246", "role": "palm tree trunk"},
            "mesa_top":     {"index": 34, "hex": "#E39B5A", "role": "mesa hoodoo lit top"},
            "scrub":        {"index": 35, "hex": "#8A9C52", "role": "sage desert scrub"},
            "marigold":     {"index": 36, "hex": "#FFCA3A", "role": "golden desert bloom"},
            "reed_gold":    {"index": 37, "hex": "#D9A84E", "role": "oasis reed head"},
        },
    },
    "volcanic": {
        "id": "runecraft_biome_volcanic_v1",
        "notes": "Ash & Volcanic Field: dark charcoal basalt ground, light pumice road, glowing molten lava river, basalt columns & charred snags.",
        "colors": {
            "grass":        {"index": 1,  "hex": "#484A54", "role": "charcoal basalt ash A"},
            "grass_b":      {"index": 2,  "hex": "#50525C", "role": "charcoal basalt ash B"},
            "grass_dark":   {"index": 3,  "hex": "#363842", "role": "ash shadow"},
            "soil":         {"index": 4,  "hex": "#2D2F38", "role": "obsidian tile body"},
            "dirt":         {"index": 5,  "hex": "#968E88", "role": "light pumice road A"},
            "dirt_b":       {"index": 6,  "hex": "#A49C96", "role": "light pumice road B"},
            "dirt_edge":    {"index": 7,  "hex": "#706964", "role": "pumice road curb"},
            "water":        {"index": 8,  "hex": "#FF7E1A", "role": "molten lava mid (lava-keyed)"},
            "water_light":  {"index": 9,  "hex": "#FFC238", "role": "molten lava hot rim"},
            "water_deep":   {"index": 10, "hex": "#DE3E12", "role": "molten lava deep core"},
            "riverbed":     {"index": 11, "hex": "#8A1E0A", "role": "magma bed"},
            "water_glint":  {"index": 12, "hex": "#FFE268", "role": "molten gold glint"},
            "sand":         {"index": 13, "hex": "#343038", "role": "scorched obsidian bank"},
            "sand_shadow":  {"index": 14, "hex": "#28242C", "role": "scorched shade"},
            "bank_wall":    {"index": 15, "hex": "#232028", "role": "lava channel obsidian wall"},
            "wood":         {"index": 16, "hex": "#6E6C76", "role": "forged basalt bridge slab A"},
            "wood_light":   {"index": 17, "hex": "#7E7B86", "role": "forged basalt bridge slab B"},
            "wood_dark":    {"index": 18, "hex": "#3A3842", "role": "obsidian bridge rails"},
            "plank_seam":   {"index": 19, "hex": "#4A4852", "role": "basalt slab mortar seam"},
            "stone":        {"index": 20, "hex": "#54525E", "role": "obsidian pier block"},
            "stone_dark":   {"index": 21, "hex": "#383A44", "role": "basalt cliff upper strata"},
            "stone_light":  {"index": 22, "hex": "#787684", "role": "lit basalt cap"},
            "earth":        {"index": 23, "hex": "#5C5B66", "role": "ash mineral vein"},
            "earth_b":      {"index": 24, "hex": "#666570", "role": "ash vein B"},
            "earth_dark":   {"index": 25, "hex": "#3A3B45", "role": "sub-rim basalt"},
            "rock":         {"index": 26, "hex": "#88827E", "role": "pumice stairs tread"},
            "rock_b":       {"index": 27, "hex": "#96908C", "role": "pumice tread B"},
            "rock_dark":    {"index": 28, "hex": "#282A33", "role": "deep obsidian cliff strata"},
            "grass_light":  {"index": 29, "hex": "#5E606B", "role": "ash highlight"},
            # decor
            "basalt_mid":   {"index": 30, "hex": "#3E404C", "role": "basalt column sides"},
            "basalt_top":   {"index": 31, "hex": "#6A6C7A", "role": "ash-dusted column top"},
            "obsidian":     {"index": 32, "hex": "#24222E", "role": "obsidian spire dark"},
            "obsidian_lit": {"index": 33, "hex": "#49435E", "role": "obsidian purple-grey highlight"},
            "charred":      {"index": 34, "hex": "#3B3336", "role": "charred dead-wood snag"},
            "ash_light":    {"index": 35, "hex": "#8C8684", "role": "pale volcanic ash crust"},
            "ember":        {"index": 36, "hex": "#F5641A", "role": "glowing volcanic ember"},
            "ember_hot":    {"index": 37, "hex": "#FFD24A", "role": "bright molten ember core"},
        },
    },
}


# ------------------------------------------------------------------ custom biome tiles

class BiomeTileBuilder(tl.TileBuilder):
    """TileBuilder with biome-specific plateau cliff strata and clean greedy-friendly rivers."""

    def __init__(self, pal: dict, biome: str, height: int = 4):
        super().__init__(pal, height=height)
        self.biome = biome

    def river(self, mask, glint_seed=7):
        """Same 3-band water depth channel & bank wall as tiles.py, without random voxel glint streaks
        (ground_tiles.gdshader renders animated swells/crests from the 3 depth bands directly)."""
        d = tl.channel_distance(mask)
        water = d <= tl.WATER_HALF
        bank = (d <= tl.WATER_HALF + tl.SAND) & ~water
        self.set_region(bank, tl.H_GRASS, "sand")
        self.body = np.where(bank, self.p["bank_wall"], self.body).astype(np.uint8)
        self.set_region(water, tl.H_WATER, "water")
        self.set_region(water & (d <= 4), tl.H_WATER, "water_deep")
        self.set_region(water & (d > tl.WATER_HALF - tl.RIM), tl.H_WATER, "water_light")
        self.water |= water
        return d

    def build_layered(self, top_depth: int = 2) -> Volume:
        v = Volume(tl.T, tl.T, self.zsize)
        p = self.p
        z = np.arange(self.zsize)[None, None, :]
        h = self.h[:, :, None]
        depth = h - 1 - z

        if self.biome == "mountain":
            # 2-vox granite cap, 4-vox sub-rim slate, thick 6-vox alternating granite/dark-slate blocks
            strata = np.where(((z // 6) % 2) == 0, p["rock_dark"], p["stone_dark"])
            body = np.where(depth < 6, p["earth_dark"], strata)
            cap = 2
        elif self.biome == "glacier":
            # 3-vox crisp snow cap, 5-vox bright cyan glacier ice band, thick 6-vox deep blue permafrost rock
            strata = np.where(((z // 6) % 2) == 0, p["rock_dark"], p["stone_dark"])
            body = np.where(depth < 8, p["earth_dark"], strata)
            cap = 3
        elif self.biome == "canyon":
            # 2-vox terracotta cap, bold horizontal desert strata bands (burnt-sienna / ochre / deep red)
            band = (z // 6) % 3
            strata = np.where(band == 0, p["rock_dark"], np.where(band == 1, p["stone_dark"], p["earth_dark"]))
            body = np.where(depth < 7, p["earth_dark"], strata)
            cap = 2
        elif self.biome == "volcanic":
            # 2-vox charcoal ash cap, stark dark basalt cliff with one crisp mineral ash vein at z=14..16
            strata = np.where((z >= 14) & (z < 17), p["earth"], np.where(z >= 17, p["stone_dark"], p["rock_dark"]))
            body = strata
            cap = 2
        else:
            return super().build_layered(top_depth=top_depth)

        body = np.where(z < 2, p["soil"], body)
        col = np.where(depth < cap, self.top[:, :, None], body)
        v.v[...] = np.where(z < h, col, 0).astype(np.uint8)
        for fn in self.extra:
            fn(v)
        return v


def add_stone_slab_bridge(tb: tl.TileBuilder):
    """Volcanic forged-basalt stone slab bridge (wider 6-voxel slabs, heavy obsidian piers, <= meadow tris)."""
    p = tb.p

    def build(v: Volume):
        x0, x1 = 10, 40
        y0, y1 = 7, 43
        dz = 4
        for ya, yb in ((y0, 12), (38, y1)):
            v.fill_box(x0, ya, 2, x1, yb, dz, p["stone"])
            v.fill_box(x0, ya, 2, x1, yb, 3, p["stone_dark"])
        for y in range(y0, y1):
            col = p["plank_seam"] if (y - y0) % 6 == 5 else (p["wood"] if ((y - y0) // 6) % 2 == 0 else p["wood_light"])
            v.fill_box(x0, y, dz, x1, y + 1, dz + 1, col)
        for px in (x0, x1 - 4):
            for py in (y0, y1 - 4):
                v.fill_box(px, py, dz + 1, px + 4, py + 4, dz + 4, p["stone"])
                v.fill_box(px, py, dz + 3, px + 4, py + 4, dz + 4, p["stone_light"])
        for ya, yb in ((y1, y1 + 2), (y0 - 2, y0)):
            v.fill_box(x0 + 2, ya, 3, x1 - 2, yb, 4, p["wood"])
    tb.extra.append(build)


def build_tile(biome: str, pal: dict, entry: dict) -> np.ndarray:
    tid = entry["id"]
    if tid == "grass":
        tb = BiomeTileBuilder(pal, biome)
    elif tid.startswith("path_"):
        tb = BiomeTileBuilder(pal, biome)
        tb.path(entry["land"], specks_seed=entry["kw"].get("specks_seed"))
    elif tid.startswith("river_"):
        tb = BiomeTileBuilder(pal, biome)
        tb.river(entry["water"])
    elif tid == "bridge_crossing":
        tb = BiomeTileBuilder(pal, biome, height=8)
        tb.river(E | W)
        tb.path(N | S)
        if biome == "volcanic":
            add_stone_slab_bridge(tb)
        else:
            tl.add_bridge(tb, rails=True)
    elif tid == "plateau_grass_l1":
        tb = BiomeTileBuilder(pal, biome, height=tl.level_height(1))
        tb.h[:] = tl.level_height(1)
        tb.top[:] = pal["grass"]
        tb.layered = True
    elif tid == "stairs_stone":
        tb = BiomeTileBuilder(pal, biome, height=tl.level_height(1))
        for i, y0 in enumerate(range(10, 42, 8)):
            band = (tl.Y >= y0) & (tl.Y < y0 + 8)
            tb.h[band] = tl.H_GRASS + (tl.LEVEL_STEP // 4) * (i + 1)
            tb.top[band] = pal["rock"]
        north = tl.Y >= 42
        tb.h[north] = tl.level_height(1)
        tb.top[north] = pal["grass"]
        tb.layered = True
    else:
        raise KeyError(tid)
    return (tb.build_layered() if tb.layered else tb.build()).v


# Exact 15 tiles shipped in assets/tiles/
SHIPPED_TILE_IDS = [
    "grass",
    "path_straight", "path_straight_specks", "path_corner", "path_t", "path_cross", "path_end",
    "river_straight", "river_corner", "river_t", "river_cross", "river_end",
    "bridge_crossing",
    "plateau_grass_l1", "stairs_stone",
]


# ------------------------------------------------------------------ shared voxel prop primitives

def _box_top(v: Volume, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, side: int, top: int, band: int | None = None, band_h: int = 2):
    v.fill_box(x0, y0, z0, x1, y1, z1, side)
    if band is not None and z1 - z0 > band_h + 1:
        v.fill_box(x0, y0, z0, x1, y1, z0 + band_h, band)
    v.fill_box(x0, y0, z1 - 1, x1, y1, z1, top)


def _stepped_pine(v: Volume, cx: int, cy: int, trunk_half: int, trunk_h: int, tiers: list[tuple[int, int]],
                  trunk_col: int, side_col: int, top_col: int, band_col: int, cap_h: int = 1):
    """Chunky flat-topped stepped square conifer (no cones, strictly boxy terraces)."""
    v.fill_box(cx - trunk_half, cy - trunk_half, 0, cx + trunk_half, cy + trunk_half, trunk_h, trunk_col)
    z = trunk_h - 1
    for half, h in tiers:
        v.fill_box(cx - half, cy - half, z, cx + half, cy + half, z + h, side_col)
        if h >= 5:
            v.fill_box(cx - half, cy - half, z, cx + half, cy + half, z + 2, band_col)
        v.fill_box(cx - half, cy - half, z + h - cap_h, cx + half, cy + half, z + h, top_col)
        z += h - 1


# ------------------------------------------------------------------ MOUNTAIN PROPS (17)

def p_mtn_crag_a(pal):
    v = Volume(44, 44, 46)
    _box_top(v, 0, 2, 0, 44, 42, 14, pal["rock_dark"], pal["stone_dark"])
    _box_top(v, 4, 6, 14, 38, 38, 28, pal["stone_dark"], pal["stone_light"])
    _box_top(v, 10, 10, 28, 30, 32, 39, pal["stone_dark"], pal["stone_light"])
    _box_top(v, 14, 14, 39, 26, 28, 46, pal["stone_light"], pal["snow_dust"])
    return v.v


def p_mtn_crag_b(pal):
    v = Volume(42, 42, 42)
    _box_top(v, 0, 4, 0, 42, 38, 12, pal["rock_dark"], pal["stone_dark"])
    _box_top(v, 2, 6, 12, 24, 34, 30, pal["stone_dark"], pal["stone_light"])
    _box_top(v, 6, 10, 30, 20, 28, 42, pal["stone_light"], pal["snow_dust"])
    _box_top(v, 22, 10, 12, 40, 32, 26, pal["stone_dark"], pal["stone_light"])
    _box_top(v, 26, 14, 26, 36, 26, 34, pal["stone_dark"], pal["stone_light"])
    return v.v


def p_mtn_tree_small_a(pal):
    v = Volume(16, 16, 32)
    _stepped_pine(v, 8, 8, 2, 7, [(8, 9), (6, 9), (3, 9)], pal["trunk"], pal["pine_mid"], pal["pine_top"], pal["pine_dark"])
    return v.v


def p_mtn_tree_small_b(pal):
    v = Volume(18, 18, 28)
    _stepped_pine(v, 9, 9, 2, 6, [(9, 11), (6, 9), (3, 5)], pal["trunk"], pal["pine_mid"], pal["pine_top"], pal["pine_dark"])
    return v.v


def p_mtn_tree_med_a(pal):
    v = Volume(22, 22, 44)
    _stepped_pine(v, 11, 11, 2, 8, [(11, 10), (8, 10), (6, 10), (3, 9)], pal["trunk"], pal["pine_mid"], pal["pine_top"], pal["pine_dark"])
    return v.v


def p_mtn_tree_med_b(pal):
    v = Volume(26, 22, 40)
    _stepped_pine(v, 15, 11, 2, 8, [(11, 10), (8, 10), (5, 9), (3, 6)], pal["trunk"], pal["pine_mid"], pal["pine_top"], pal["pine_dark"])
    _stepped_pine(v, 6, 11, 2, 6, [(6, 9), (4, 8)], pal["trunk"], pal["pine_mid"], pal["pine_top"], pal["pine_dark"])
    return v.v


def p_mtn_tree_big_a(pal):
    v = Volume(30, 30, 48)
    _stepped_pine(v, 15, 15, 3, 9, [(15, 11), (11, 11), (8, 11), (4, 10)], pal["trunk"], pal["pine_mid"], pal["pine_top"], pal["pine_dark"])
    return v.v


def p_mtn_tree_big_b(pal):
    v = Volume(34, 26, 44)
    _stepped_pine(v, 13, 13, 3, 8, [(13, 10), (10, 10), (7, 10), (4, 9)], pal["trunk"], pal["pine_mid"], pal["pine_top"], pal["pine_dark"])
    _stepped_pine(v, 26, 13, 2, 6, [(8, 9), (5, 9), (3, 7)], pal["trunk"], pal["pine_mid"], pal["pine_top"], pal["pine_dark"])
    return v.v


def p_mtn_cairn(pal):
    v = Volume(16, 16, 24)
    _box_top(v, 0, 0, 0, 16, 16, 7, pal["stone_dark"], pal["stone"])
    _box_top(v, 2, 2, 7, 14, 14, 14, pal["stone"], pal["stone_light"])
    _box_top(v, 4, 4, 14, 12, 12, 20, pal["stone_dark"], pal["stone_light"])
    _box_top(v, 6, 6, 20, 10, 10, 24, pal["stone"], pal["stone_light"])
    return v.v


def p_mtn_boulder_a(pal):
    v = Volume(24, 20, 16)
    _box_top(v, 0, 2, 0, 18, 18, 11, pal["stone_dark"], pal["stone"])
    _box_top(v, 4, 5, 11, 15, 15, 16, pal["stone"], pal["stone_light"])
    _box_top(v, 16, 0, 0, 24, 12, 7, pal["rock_dark"], pal["stone"])
    return v.v


def p_mtn_boulder_b(pal):
    v = Volume(18, 16, 12)
    _box_top(v, 0, 0, 0, 12, 12, 12, pal["stone_dark"], pal["stone_light"])
    _box_top(v, 10, 6, 0, 18, 16, 7, pal["rock_dark"], pal["stone"])
    return v.v


def p_mtn_bush_a(pal):
    v = Volume(16, 14, 9)
    _box_top(v, 0, 0, 0, 12, 12, 9, pal["pine_mid"], pal["pine_top"], pal["pine_dark"], 2)
    _box_top(v, 9, 5, 0, 16, 14, 6, pal["pine_mid"], pal["pine_top"], pal["pine_dark"], 2)
    return v.v


def p_mtn_bush_b(pal):
    v = Volume(12, 12, 8)
    _box_top(v, 0, 0, 0, 12, 12, 8, pal["pine_mid"], pal["pine_top"], pal["pine_dark"], 2)
    return v.v


def p_mtn_bank_stones(pal):
    v = Volume(10, 8, 7)
    _box_top(v, 0, 0, 0, 6, 6, 7, pal["stone_dark"], pal["stone_light"])
    _box_top(v, 5, 3, 0, 10, 8, 4, pal["rock_dark"], pal["stone"])
    return v.v


def p_mtn_stone_pair(pal):
    v = Volume(12, 10, 7)
    _box_top(v, 0, 0, 0, 7, 7, 7, pal["stone_dark"], pal["stone_light"])
    _box_top(v, 7, 4, 0, 12, 10, 4, pal["stone_dark"], pal["stone"])
    return v.v


def p_mtn_flower_heather(pal):
    v = Volume(8, 8, 5)
    v.fill_box(1, 1, 0, 7, 7, 2, pal["pine_mid"])
    v.fill_box(0, 2, 2, 8, 6, 4, pal["heather"])
    v.fill_box(2, 0, 2, 6, 8, 4, pal["heather"])
    v.fill_box(2, 2, 4, 6, 6, 5, pal["heather_lit"])
    return v.v


def p_mtn_grass_tiny(pal):
    v = Volume(6, 5, 4)
    v.fill_box(0, 0, 0, 6, 5, 2, pal["pine_dark"])
    v.fill_box(1, 1, 2, 5, 4, 4, pal["lichen"])
    return v.v


# ------------------------------------------------------------------ GLACIER PROPS (17)

def p_ice_glacier_a(pal):
    v = Volume(44, 44, 48)
    _box_top(v, 0, 2, 0, 44, 42, 14, pal["ice_deep"], pal["snow_cap"])
    _box_top(v, 5, 5, 14, 37, 37, 28, pal["ice_mid"], pal["snow_cap"])
    _box_top(v, 10, 10, 28, 32, 30, 40, pal["ice_mid"], pal["ice_top"])
    _box_top(v, 15, 14, 40, 27, 26, 48, pal["ice_top"], pal["snow_cap"])
    return v.v


def p_ice_glacier_b(pal):
    v = Volume(42, 42, 42)
    _box_top(v, 0, 2, 0, 42, 40, 12, pal["rock_dark"], pal["snow_cap"])
    _box_top(v, 4, 6, 12, 24, 34, 30, pal["ice_mid"], pal["snow_cap"])
    _box_top(v, 8, 12, 30, 20, 28, 42, pal["ice_mid"], pal["snow_cap"])
    _box_top(v, 24, 8, 12, 38, 32, 26, pal["ice_deep"], pal["snow_cap"])
    return v.v


def p_ice_spire_small(pal):
    v = Volume(16, 16, 30)
    _box_top(v, 0, 0, 0, 16, 16, 10, pal["ice_deep"], pal["ice_mid"])
    _box_top(v, 3, 3, 10, 13, 13, 22, pal["ice_mid"], pal["ice_top"])
    _box_top(v, 5, 5, 22, 11, 11, 30, pal["ice_top"], pal["snow_cap"])
    return v.v


def p_ice_tree_small(pal):
    v = Volume(18, 18, 30)
    _stepped_pine(v, 9, 9, 2, 7, [(9, 10), (6, 9), (3, 7)], pal["trunk"], pal["spruce"], pal["snow_cap"], pal["spruce_dark"], cap_h=3)
    return v.v


def p_ice_spire_tall(pal):
    v = Volume(22, 22, 44)
    _box_top(v, 0, 0, 0, 22, 22, 12, pal["ice_deep"], pal["ice_mid"])
    _box_top(v, 3, 3, 12, 19, 19, 26, pal["ice_mid"], pal["ice_top"])
    _box_top(v, 6, 6, 26, 16, 16, 38, pal["ice_mid"], pal["ice_top"])
    _box_top(v, 8, 8, 38, 14, 14, 44, pal["ice_top"], pal["snow_cap"])
    return v.v


def p_ice_tree_med(pal):
    v = Volume(24, 24, 42)
    _stepped_pine(v, 12, 12, 2, 8, [(12, 10), (9, 10), (6, 10), (3, 8)], pal["trunk"], pal["spruce"], pal["snow_cap"], pal["spruce_dark"], cap_h=3)
    return v.v


def p_ice_arch_monolith(pal):
    v = Volume(32, 26, 44)
    _box_top(v, 0, 4, 0, 14, 22, 28, pal["ice_mid"], pal["snow_cap"], pal["ice_deep"], 6)
    _box_top(v, 10, 2, 0, 24, 24, 44, pal["ice_mid"], pal["snow_cap"], pal["ice_deep"], 10)
    _box_top(v, 20, 6, 0, 32, 20, 22, pal["ice_deep"], pal["ice_top"])
    return v.v


def p_ice_tree_big(pal):
    v = Volume(30, 30, 46)
    _stepped_pine(v, 15, 15, 3, 9, [(15, 11), (11, 11), (8, 10), (4, 9)], pal["trunk"], pal["spruce"], pal["snow_cap"], pal["spruce_dark"], cap_h=3)
    return v.v


def p_ice_block_a(pal):
    v = Volume(22, 20, 16)
    _box_top(v, 0, 0, 0, 14, 14, 16, pal["ice_mid"], pal["snow_cap"], pal["ice_deep"], 4)
    _box_top(v, 12, 6, 0, 22, 20, 10, pal["ice_deep"], pal["ice_top"])
    return v.v


def p_ice_rock_frost(pal):
    v = Volume(24, 20, 15)
    _box_top(v, 0, 2, 0, 18, 18, 12, pal["stone_dark"], pal["snow_cap"], pal["rock_dark"], 3)
    _box_top(v, 4, 5, 12, 14, 15, 15, pal["snow_cap"], pal["snow_cap"])
    _box_top(v, 16, 0, 0, 24, 12, 8, pal["stone_dark"], pal["snow_cap"])
    return v.v


def p_ice_block_b(pal):
    v = Volume(16, 14, 12)
    _box_top(v, 0, 0, 0, 10, 10, 12, pal["ice_mid"], pal["ice_top"], pal["ice_deep"], 3)
    _box_top(v, 8, 5, 0, 16, 14, 7, pal["ice_deep"], pal["snow_cap"])
    return v.v


def p_ice_drift_a(pal):
    v = Volume(18, 14, 8)
    _box_top(v, 0, 0, 0, 18, 14, 5, pal["grass_dark"], pal["snow_cap"])
    _box_top(v, 3, 2, 5, 13, 11, 8, pal["snow_cap"], pal["snow_cap"])
    return v.v


def p_ice_crystal_bush(pal):
    v = Volume(14, 14, 11)
    _box_top(v, 0, 2, 0, 8, 10, 11, pal["ice_mid"], pal["ice_top"], pal["ice_deep"], 3)
    _box_top(v, 7, 0, 0, 14, 8, 8, pal["ice_deep"], pal["ice_top"])
    _box_top(v, 6, 7, 0, 13, 14, 6, pal["ice_mid"], pal["snow_cap"])
    return v.v


def p_ice_floe_bank(pal):
    v = Volume(10, 8, 5)
    _box_top(v, 0, 0, 0, 7, 6, 5, pal["ice_mid"], pal["snow_cap"])
    _box_top(v, 5, 3, 0, 10, 8, 3, pal["ice_deep"], pal["ice_top"])
    return v.v


def p_ice_shard_pair(pal):
    v = Volume(10, 8, 8)
    _box_top(v, 0, 0, 0, 6, 6, 8, pal["ice_mid"], pal["ice_top"], pal["ice_deep"], 2)
    _box_top(v, 6, 3, 0, 10, 8, 5, pal["ice_deep"], pal["snow_cap"])
    return v.v


def p_ice_flower_frost(pal):
    v = Volume(8, 8, 6)
    v.fill_box(2, 2, 0, 6, 6, 2, pal["ice_deep"])
    v.fill_box(0, 2, 2, 8, 6, 4, pal["ice_mid"])
    v.fill_box(2, 0, 2, 6, 8, 4, pal["ice_mid"])
    v.fill_box(2, 2, 4, 6, 6, 6, pal["snow_cap"])
    return v.v


def p_ice_grass_tiny(pal):
    v = Volume(6, 6, 3)
    _box_top(v, 0, 0, 0, 6, 6, 3, pal["ice_mid"], pal["snow_cap"])
    return v.v


# ------------------------------------------------------------------ CANYON PROPS (17)

def p_cyn_mesa_a(pal):
    v = Volume(44, 44, 46)
    _box_top(v, 0, 2, 0, 44, 42, 16, pal["rock_dark"], pal["earth_dark"])
    _box_top(v, 4, 6, 16, 40, 38, 30, pal["stone_dark"], pal["mesa_top"])
    _box_top(v, 6, 8, 30, 38, 36, 46, pal["earth_dark"], pal["mesa_top"])
    return v.v


def p_cyn_mesa_b(pal):
    v = Volume(42, 42, 40)
    _box_top(v, 0, 2, 0, 42, 40, 14, pal["rock_dark"], pal["stone_dark"])
    _box_top(v, 2, 6, 14, 24, 34, 40, pal["earth_dark"], pal["mesa_top"])
    _box_top(v, 24, 10, 14, 40, 32, 28, pal["stone_dark"], pal["mesa_top"])
    return v.v


def p_cyn_cactus_single(pal):
    v = Volume(12, 12, 28)
    _box_top(v, 3, 3, 0, 9, 9, 28, pal["cactus"], pal["cactus_top"], pal["cactus_dark"], 4)
    _box_top(v, 9, 4, 12, 12, 8, 22, pal["cactus"], pal["cactus_top"])
    return v.v


def p_cyn_hoodoo_small(pal):
    v = Volume(20, 18, 28)
    _box_top(v, 2, 2, 0, 18, 16, 7, pal["rock_dark"], pal["earth_dark"])
    _box_top(v, 6, 5, 7, 14, 13, 18, pal["earth_dark"], pal["stone_dark"])
    _box_top(v, 1, 1, 18, 19, 17, 28, pal["stone_dark"], pal["mesa_top"])
    return v.v


def p_cyn_cactus_arms(pal):
    """Symmetric twin-arm chunky saguaro cactus."""
    v = Volume(24, 12, 36)
    _box_top(v, 9, 3, 0, 15, 9, 36, pal["cactus"], pal["cactus_top"], pal["cactus_dark"], 5)
    # Left arm (lower)
    v.fill_box(2, 4, 12, 9, 8, 16, pal["cactus"])
    _box_top(v, 2, 4, 16, 6, 8, 28, pal["cactus"], pal["cactus_top"])
    # Right arm (slightly higher)
    v.fill_box(15, 4, 16, 22, 8, 20, pal["cactus"])
    _box_top(v, 18, 4, 20, 22, 8, 32, pal["cactus"], pal["cactus_top"])
    return v.v


def p_cyn_palm_med(pal):
    """Chunky blocky oasis palm: sturdy stepped trunk + thick cross-frond boxy crown."""
    v = Volume(28, 28, 40)
    # Chunky stepped tan trunk
    v.fill_box(11, 11, 0, 17, 17, 12, pal["palm_trunk"])
    v.fill_box(12, 12, 12, 16, 16, 28, pal["palm_trunk"])
    # Thick cross-frond blocky crown (symmetric 4-way arms + drooping tips)
    _box_top(v, 10, 10, 28, 18, 18, 40, pal["cactus"], pal["cactus_top"], pal["cactus_dark"], 2)
    _box_top(v, 0, 11, 30, 28, 17, 36, pal["cactus"], pal["cactus_top"])
    _box_top(v, 11, 0, 30, 17, 28, 36, pal["cactus"], pal["cactus_top"])
    # Drooping boxy frond ends (4 voxels thick)
    for x0, y0, x1, y1 in ((0, 11, 4, 17), (24, 11, 28, 17), (11, 0, 17, 4), (11, 24, 17, 28)):
        v.fill_box(x0, y0, 26, x1, y1, 30, pal["cactus_dark"])
    return v.v


def p_cyn_hoodoo_big(pal):
    """Grand flat-topped desert mesa hoodoo monolith (signature top-heavy silhouette)."""
    v = Volume(32, 28, 42)
    _box_top(v, 4, 4, 0, 28, 24, 10, pal["rock_dark"], pal["earth_dark"])
    _box_top(v, 10, 8, 10, 22, 20, 26, pal["earth_dark"], pal["stone_dark"])
    _box_top(v, 0, 0, 26, 32, 28, 38, pal["stone_dark"], pal["mesa_top"])
    _box_top(v, 4, 4, 38, 28, 24, 42, pal["stone_dark"], pal["mesa_top"])
    return v.v


def p_cyn_cactus_cluster(pal):
    v = Volume(28, 24, 38)
    # Main tall saguaro
    _box_top(v, 10, 8, 0, 16, 14, 38, pal["cactus"], pal["cactus_top"], pal["cactus_dark"], 5)
    v.fill_box(3, 9, 14, 10, 13, 18, pal["cactus"])
    _box_top(v, 3, 9, 18, 7, 13, 30, pal["cactus"], pal["cactus_top"])
    v.fill_box(16, 9, 18, 23, 13, 22, pal["cactus"])
    _box_top(v, 19, 9, 22, 23, 13, 32, pal["cactus"], pal["cactus_top"])
    # Companion young saguaro
    _box_top(v, 18, 2, 0, 24, 8, 20, pal["cactus"], pal["cactus_top"], pal["cactus_dark"], 3)
    return v.v


def p_cyn_slab_a(pal):
    v = Volume(24, 20, 14)
    _box_top(v, 0, 2, 0, 20, 18, 9, pal["rock_dark"], pal["stone_dark"])
    _box_top(v, 4, 5, 9, 16, 15, 14, pal["earth_dark"], pal["mesa_top"])
    _box_top(v, 18, 0, 0, 24, 12, 6, pal["rock_dark"], pal["stone_dark"])
    return v.v


def p_cyn_slab_b(pal):
    v = Volume(18, 16, 10)
    _box_top(v, 0, 0, 0, 12, 12, 10, pal["earth_dark"], pal["mesa_top"])
    _box_top(v, 10, 6, 0, 18, 16, 6, pal["rock_dark"], pal["stone_dark"])
    return v.v


def p_cyn_rock_arch(pal):
    """Chunky symmetric sandstone arch grounded on twin pillars."""
    v = Volume(26, 14, 18)
    _box_top(v, 0, 2, 0, 8, 12, 12, pal["rock_dark"], pal["earth_dark"])
    _box_top(v, 18, 2, 0, 26, 12, 12, pal["rock_dark"], pal["earth_dark"])
    _box_top(v, 0, 0, 12, 26, 14, 18, pal["stone_dark"], pal["mesa_top"])
    return v.v


def p_cyn_bush_a(pal):
    v = Volume(16, 14, 9)
    _box_top(v, 0, 0, 0, 11, 11, 9, pal["scrub"], pal["cactus_top"], pal["cactus_dark"], 2)
    _box_top(v, 9, 5, 0, 16, 14, 6, pal["scrub"], pal["cactus_top"], pal["cactus_dark"], 2)
    return v.v


def p_cyn_bush_b(pal):
    v = Volume(12, 12, 8)
    _box_top(v, 1, 1, 0, 11, 11, 5, pal["cactus"], pal["cactus_top"], pal["cactus_dark"], 2)
    _box_top(v, 3, 3, 5, 9, 9, 8, pal["cactus"], pal["marigold"])
    return v.v


def p_cyn_oasis_reeds(pal):
    v = Volume(8, 6, 12)
    v.fill_box(0, 0, 0, 8, 6, 2, pal["cactus_dark"])
    for x, y, h in ((1, 1, 10), (4, 3, 12), (6, 1, 8)):
        v.fill_box(x, y, 2, x + 2, y + 2, h - 2, pal["cactus"])
        v.fill_box(x, y, h - 2, x + 2, y + 2, h, pal["reed_gold"])
    return v.v


def p_cyn_stone_pair(pal):
    v = Volume(12, 10, 6)
    _box_top(v, 0, 0, 0, 7, 7, 6, pal["rock_dark"], pal["mesa_top"])
    _box_top(v, 7, 4, 0, 12, 10, 4, pal["earth_dark"], pal["stone"])
    return v.v


def p_cyn_flower_desert(pal):
    v = Volume(7, 7, 4)
    v.fill_box(1, 1, 0, 6, 6, 2, pal["scrub"])
    v.fill_box(0, 2, 2, 7, 5, 4, pal["marigold"])
    v.fill_box(2, 0, 2, 5, 7, 4, pal["marigold"])
    return v.v


def p_cyn_grass_tiny(pal):
    v = Volume(6, 5, 4)
    v.fill_box(0, 0, 0, 6, 5, 2, pal["scrub"])
    v.fill_box(1, 1, 2, 5, 4, 4, pal["sand"])
    return v.v


# ------------------------------------------------------------------ VOLCANIC PROPS (17)

def p_vol_crag_a(pal):
    v = Volume(44, 44, 48)
    _box_top(v, 0, 2, 0, 44, 42, 14, pal["obsidian"], pal["basalt_mid"])
    v.fill_box(16, 0, 0, 26, 44, 4, pal["ember"])  # subtle molten fissure at base
    _box_top(v, 6, 6, 14, 38, 38, 30, pal["basalt_mid"], pal["basalt_top"])
    _box_top(v, 12, 12, 30, 30, 30, 48, pal["obsidian"], pal["basalt_top"])
    return v.v


def p_vol_crag_b(pal):
    v = Volume(42, 42, 42)
    _box_top(v, 0, 4, 0, 22, 26, 30, pal["obsidian"], pal["basalt_top"])
    _box_top(v, 18, 2, 0, 40, 24, 42, pal["basalt_mid"], pal["basalt_top"])
    _box_top(v, 8, 20, 0, 32, 42, 22, pal["obsidian"], pal["obsidian_lit"])
    return v.v


def p_vol_basalt_small(pal):
    v = Volume(18, 18, 28)
    _box_top(v, 0, 0, 0, 10, 10, 28, pal["basalt_mid"], pal["basalt_top"], pal["obsidian"], 6)
    _box_top(v, 9, 2, 0, 18, 11, 20, pal["obsidian"], pal["basalt_top"])
    _box_top(v, 3, 9, 0, 12, 18, 15, pal["basalt_mid"], pal["basalt_top"])
    return v.v


def p_vol_snag_small(pal):
    """Stark leafless charred dead-wood trunk with geometric branch fork."""
    v = Volume(16, 16, 30)
    _box_top(v, 5, 5, 0, 11, 11, 22, pal["charred"], pal["ash_light"], pal["obsidian"], 4)
    _box_top(v, 1, 6, 14, 15, 10, 18, pal["charred"], pal["ash_light"])
    _box_top(v, 1, 6, 18, 5, 10, 26, pal["charred"], pal["ember"])
    _box_top(v, 11, 6, 18, 15, 10, 30, pal["charred"], pal["ash_light"])
    return v.v


def p_vol_basalt_tall(pal):
    """5-column staggered basalt pillar cluster (signature volcanic silhouette)."""
    v = Volume(24, 24, 42)
    _box_top(v, 7, 7, 0, 17, 17, 42, pal["basalt_mid"], pal["basalt_top"], pal["obsidian"], 8)
    _box_top(v, 0, 6, 0, 8, 14, 30, pal["obsidian"], pal["basalt_top"])
    _box_top(v, 16, 6, 0, 24, 14, 26, pal["obsidian"], pal["basalt_top"])
    _box_top(v, 6, 0, 0, 14, 8, 22, pal["basalt_mid"], pal["basalt_top"])
    _box_top(v, 6, 16, 0, 14, 24, 18, pal["basalt_mid"], pal["basalt_top"])
    return v.v


def p_vol_snag_med(pal):
    """Symmetric forked charred snag tree with glowing ember knot."""
    v = Volume(24, 18, 38)
    _box_top(v, 9, 6, 0, 15, 12, 26, pal["charred"], pal["ash_light"], pal["obsidian"], 5)
    v.fill_box(10, 7, 12, 14, 11, 16, pal["ember"])
    # Forked upper arms
    v.fill_box(2, 7, 20, 22, 11, 24, pal["charred"])
    _box_top(v, 2, 7, 24, 6, 11, 36, pal["charred"], pal["ash_light"])
    _box_top(v, 18, 7, 24, 22, 11, 38, pal["charred"], pal["ash_light"])
    _box_top(v, 10, 1, 16, 14, 6, 26, pal["charred"], pal["ember"])
    return v.v


def p_vol_obsidian_spire(pal):
    v = Volume(30, 30, 46)
    _box_top(v, 0, 0, 0, 30, 30, 12, pal["obsidian"], pal["obsidian_lit"])
    _box_top(v, 5, 5, 12, 25, 25, 28, pal["obsidian"], pal["basalt_top"])
    v.fill_box(12, 5, 12, 18, 25, 22, pal["ember"])  # vertical magma vein
    _box_top(v, 9, 9, 28, 21, 21, 46, pal["obsidian"], pal["obsidian_lit"])
    return v.v


def p_vol_basalt_cluster(pal):
    v = Volume(34, 30, 44)
    cols = [
        (11, 9, 23, 21, 44, "basalt_mid"),
        (2, 6, 12, 16, 32, "obsidian"),
        (22, 8, 32, 18, 34, "obsidian"),
        (10, 0, 20, 10, 24, "basalt_mid"),
        (12, 20, 22, 30, 26, "basalt_mid"),
        (0, 16, 10, 26, 18, "obsidian"),
        (24, 18, 34, 28, 20, "obsidian"),
    ]
    for x0, y0, x1, y1, h, c in cols:
        _box_top(v, x0, y0, 0, x1, y1, h, pal[c], pal["basalt_top"])
    return v.v


def p_vol_vent_mound(pal):
    """Flat-topped stepped ash vent with glowing molten crater centre."""
    v = Volume(22, 22, 14)
    _box_top(v, 0, 0, 0, 22, 22, 8, pal["obsidian"], pal["basalt_mid"])
    _box_top(v, 4, 4, 8, 18, 18, 14, pal["obsidian"], pal["basalt_mid"])
    v.fill_box(7, 7, 12, 15, 15, 14, pal["ember"])
    v.fill_box(9, 9, 13, 13, 13, 14, pal["ember_hot"])
    return v.v


def p_vol_cinder_a(pal):
    v = Volume(22, 18, 14)
    _box_top(v, 0, 0, 0, 14, 14, 14, pal["obsidian"], pal["basalt_top"])
    _box_top(v, 12, 6, 0, 22, 18, 8, pal["basalt_mid"], pal["ash_light"])
    return v.v


def p_vol_cinder_b(pal):
    v = Volume(16, 14, 10)
    _box_top(v, 0, 0, 0, 10, 10, 10, pal["obsidian"], pal["basalt_top"])
    v.fill_box(3, 0, 3, 7, 10, 5, pal["ember"])
    _box_top(v, 9, 5, 0, 16, 14, 6, pal["basalt_mid"], pal["basalt_top"])
    return v.v


def p_vol_ember_cluster(pal):
    v = Volume(16, 14, 10)
    _box_top(v, 0, 0, 0, 10, 10, 7, pal["obsidian"], pal["ember"])
    _box_top(v, 3, 3, 7, 8, 8, 10, pal["ember"], pal["ember_hot"])
    _box_top(v, 9, 5, 0, 16, 14, 5, pal["obsidian"], pal["basalt_top"])
    return v.v


def p_vol_ash_mound(pal):
    v = Volume(14, 14, 8)
    _box_top(v, 0, 0, 0, 14, 14, 5, pal["basalt_mid"], pal["ash_light"])
    _box_top(v, 3, 3, 5, 11, 11, 8, pal["basalt_top"], pal["ash_light"])
    return v.v


def p_vol_lava_crystal(pal):
    v = Volume(8, 8, 10)
    _box_top(v, 0, 0, 0, 8, 8, 4, pal["obsidian"], pal["ember"])
    _box_top(v, 2, 2, 4, 6, 6, 10, pal["ember"], pal["ember_hot"])
    return v.v


def p_vol_slag_pair(pal):
    v = Volume(12, 10, 6)
    _box_top(v, 0, 0, 0, 7, 7, 6, pal["obsidian"], pal["basalt_top"])
    _box_top(v, 7, 4, 0, 12, 10, 4, pal["basalt_mid"], pal["ash_light"])
    return v.v


def p_vol_flower_ember(pal):
    v = Volume(7, 7, 4)
    v.fill_box(0, 0, 0, 7, 7, 2, pal["obsidian"])
    v.fill_box(1, 2, 2, 6, 5, 3, pal["ember"])
    v.fill_box(2, 1, 2, 5, 6, 3, pal["ember"])
    v.fill_box(2, 2, 3, 5, 5, 4, pal["ember_hot"])
    return v.v


def p_vol_grass_tiny(pal):
    v = Volume(6, 5, 3)
    _box_top(v, 0, 0, 0, 6, 5, 3, pal["basalt_mid"], pal["ash_light"])
    return v.v


# ------------------------------------------------------------------ biome water-tower bases & collars (Run v3 A7)
# Same footprint/height contract as v3_raft_base (48x48, deck top z=10 -> y=+0.16 when placed at y=-0.24)
# and v3_raft_foam (56x56x2 placed at y=-0.12). Zero horizontal top faces at z=6 (y=0.0) to avoid bank Z-fighting.

def p_v3_frost_pedestal(pal):
    """Glacier water base: 2 stacked chunky pale-cyan ice slabs (top 4 vox smaller per side) + 4 white snow corner blocks."""
    v = Volume(48, 48, 12)
    # Lower slab: 48x48, z=0..7 (submerged 0..3, exposed above water 3..7, rises 1 vox above bank)
    v.fill_box(0, 0, 0, 48, 48, 3, pal["ice_deep"])
    v.fill_box(0, 0, 3, 48, 48, 6, pal["ice_mid"])
    v.fill_box(0, 0, 6, 48, 48, 7, pal["ice_top"])
    # Upper slab: 40x40 (4 vox smaller per side), z=7..10 (deck top at z=10 -> y=+0.16)
    v.fill_box(4, 4, 7, 44, 44, 9, pal["ice_mid"])
    v.fill_box(4, 4, 9, 44, 44, 10, pal["ice_top"])
    # 4 white snow-cap blocks on the top corners (5x5x2, strictly outside 28.8x28.8 tower base [9.6..38.4])
    for x0 in (4, 39):
        for y0 in (4, 39):
            v.fill_box(x0, y0, 10, x0 + 5, y0 + 5, 12, pal["snow_cap"])
    return v.v


def p_v3_frost_collar(pal):
    """Glacier water collar: flat pale-ice ring framing the 48x48 pedestal at water level (56x56x2, no foam)."""
    v = Volume(56, 56, 2)
    v.fill_box(0, 0, 0, 56, 56, 1, pal["ice_mid"])
    v.fill_box(0, 0, 1, 56, 56, 2, pal["ice_top"])
    # Inner cutout tucked 2 vox under pedestal so the collar is one solid continuous ice shelf
    v.carve_box(6, 6, 0, 50, 50, 2)
    # Chunky 4x4 stepped outer corner chamfers
    for x0 in (0, 52):
        for y0 in (0, 52):
            v.carve_box(x0, y0, 0, x0 + 4, y0 + 4, 2)
    return v.v


def p_v3_basalt_pedestal(pal):
    """Volcanic lava base: 3 stepped dark basalt tiers + 4 glowing orange ember blocks in lowest tier's side recesses."""
    v = Volume(48, 48, 10)
    # Tier 1 (lowest): 48x48, z=0..7 (4 vox above lava, 1 vox above bank)
    v.fill_box(0, 0, 0, 48, 48, 6, pal["obsidian"])
    v.fill_box(0, 0, 6, 48, 48, 7, pal["basalt_mid"])
    # 4 symmetric side recesses in Tier 1 with chunky glowing orange ember blocks (grounded on z=0..3 obsidian)
    v.carve_box(18, 0, 3, 30, 3, 7)
    v.fill_box(20, 1, 3, 28, 3, 7, pal["ember"])
    v.carve_box(18, 45, 3, 30, 48, 7)
    v.fill_box(20, 45, 3, 28, 47, 7, pal["ember"])
    v.carve_box(0, 18, 3, 3, 30, 7)
    v.fill_box(1, 20, 3, 3, 28, 7, pal["ember"])
    v.carve_box(45, 18, 3, 48, 30, 7)
    v.fill_box(45, 20, 3, 47, 28, 7, pal["ember"])
    # Tier 2 (middle): 42x42, z=7..9
    v.fill_box(3, 3, 7, 45, 45, 9, pal["basalt_mid"])
    # Tier 3 (top deck): 36x36, z=9..10 (deck top at z=10 -> y=+0.16, holds [9.6..38.4] tower cleanly)
    v.fill_box(6, 6, 9, 42, 42, 10, pal["basalt_top"])
    return v.v


def p_v3_ember_collar(pal):
    """Volcanic lava collar: 6 broken dark-crust chunks with glowing orange tops at lava level (56x56x2)."""
    v = Volume(56, 56, 2)
    chunks = [
        # South and North pairs inside the 26-vox channel band [15..41], leaving gap in front of center ember recess
        (15, 0, 25, 4, (16, 1, 24, 3)),
        (31, 0, 41, 4, (32, 1, 40, 3)),
        (15, 52, 25, 56, (16, 53, 24, 55)),
        (31, 52, 41, 56, (32, 53, 40, 55)),
        # West and East centered chunks
        (0, 18, 4, 38, (1, 19, 3, 37)),
        (52, 18, 56, 38, (53, 19, 55, 37)),
    ]
    for (x0, y0, x1, y1, top_rect) in chunks:
        v.fill_box(x0, y0, 0, x1, y1, 2, pal["obsidian"])
        tx0, ty0, tx1, ty1 = top_rect
        v.fill_box(tx0, ty0, 1, tx1, ty1, 2, pal["ember"])
    return v.v


def _chamfer_box(v: Volume, x0: int, y0: int, x1: int, y1: int, z0: int, z1: int, ch: int, col: int):
    v.fill_box(x0, y0, z0, x1, y1, z1, col)
    if ch > 0:
        v.carve_box(x0, y0, z0, x0 + ch, y0 + ch, z1)
        v.carve_box(x1 - ch, y0, z0, x1, y0 + ch, z1)
        v.carve_box(x0, y1 - ch, z0, x0 + ch, y1, z1)
        v.carve_box(x1 - ch, y1 - ch, z0, x1, y1, z1)


def p_v3_sandstone_pier(pal):
    """Canyon oasis water base: terracotta sandstone pier with 2 full-block darker strata bands (48x48x10)."""
    v = Volume(48, 48, 10)
    # Strata band 1 (full 5-vox dark red-ochre base block, 2 vox above water)
    _chamfer_box(v, 0, 0, 48, 48, 0, 5, 4, pal["rock_dark"])
    # Main terracotta sandstone block (2 vox thick, rises 1 vox above bank)
    _chamfer_box(v, 0, 0, 48, 48, 5, 7, 4, pal["grass"])
    # Strata band 2 (stepped-in 44x44 full 2-vox darker terracotta block)
    _chamfer_box(v, 2, 2, 46, 46, 7, 9, 2, pal["earth_dark"])
    # Lit sandstone pier top deck (z=9..10 -> deck top at z=10, y=+0.16)
    _chamfer_box(v, 2, 2, 46, 46, 9, 10, 2, pal["stone"])
    return v.v


BIOME_WATER_BASES: dict[str, list[tuple[str, object, str]]] = {
    "glacier": [
        ("v3_frost_pedestal", p_v3_frost_pedestal, "Run v3 glacier water-tower base"),
        ("v3_frost_collar",   p_v3_frost_collar,   "Run v3 glacier flat pale-ice collar"),
    ],
    "volcanic": [
        ("v3_basalt_pedestal", p_v3_basalt_pedestal, "Run v3 volcanic lava-tower basalt pedestal"),
        ("v3_ember_collar",    p_v3_ember_collar,    "Run v3 volcanic lava-tower dark-crust ember collar"),
    ],
    "canyon": [
        ("v3_sandstone_pier", p_v3_sandstone_pier, "Run v3 canyon oasis-tower sandstone pier"),
    ],
}


# ------------------------------------------------------------------ per-biome prop registry

BIOME_PROPS: dict[str, list[tuple[str, object, str]]] = {
    "mountain": [
        ("mtn_crag_a",              p_mtn_crag_a,         "outer mountain massif"),
        ("mtn_crag_b",              p_mtn_crag_b,         "outer mountain twin crag"),
        ("deco_tree_pine_small_a",  p_mtn_tree_small_a,   "forest edge small pine"),
        ("deco_tree_pine_small_b",  p_mtn_tree_small_b,   "forest edge stout spruce"),
        ("deco_tree_pine_med_a",    p_mtn_tree_med_a,     "forest mid tall pine"),
        ("deco_tree_pine_med_b",    p_mtn_tree_med_b,     "forest mid twin pine"),
        ("deco_tree_pine_big_a",    p_mtn_tree_big_a,     "forest core grand cedar"),
        ("deco_tree_pine_big_b",    p_mtn_tree_big_b,     "forest core pine cluster"),
        ("mtn_cairn",               p_mtn_cairn,          "outer highland cairn"),
        ("mtn_boulder_a",           p_mtn_boulder_a,      "outer granite boulder"),
        ("mtn_boulder_b",           p_mtn_boulder_b,      "outer twin rock"),
        ("mtn_bush_juniper_a",      p_mtn_bush_a,         "understory juniper"),
        ("mtn_bush_juniper_b",      p_mtn_bush_b,         "compact juniper cube"),
        ("mtn_bank_stones",         p_mtn_bank_stones,    "river bank cobbles"),
        ("mtn_stone_pair",          p_mtn_stone_pair,     "small granite stones"),
        ("deco_flower_heather",     p_mtn_flower_heather, "tiny alpine purple heather"),
        ("deco_grass_tiny",         p_mtn_grass_tiny,     "tiny highland lichen tuft"),
    ],
    "glacier": [
        ("ice_glacier_a",           p_ice_glacier_a,      "outer glacier massif"),
        ("ice_glacier_b",           p_ice_glacier_b,      "outer frost ridge"),
        ("ice_spire_small",         p_ice_spire_small,    "small glacier ice spire"),
        ("deco_tree_snow_small",    p_ice_tree_small,     "small snow-shelved spruce"),
        ("ice_spire_tall",          p_ice_spire_tall,     "tall glacier ice monolith"),
        ("deco_tree_snow_med",      p_ice_tree_med,       "medium snow-shelved pine"),
        ("ice_arch_monolith",       p_ice_arch_monolith,  "triple glacier ice columns"),
        ("deco_tree_snow_big",      p_ice_tree_big,       "grand snow-laden pine"),
        ("ice_block_a",             p_ice_block_a,        "outer ice cube cluster"),
        ("ice_rock_frost",          p_ice_rock_frost,     "outer frosted granite boulder"),
        ("ice_block_b",             p_ice_block_b,        "outer twin ice block"),
        ("ice_drift_a",             p_ice_drift_a,        "snow-drift slab"),
        ("ice_crystal_bush",        p_ice_crystal_bush,   "frost crystal cluster"),
        ("ice_floe_bank",           p_ice_floe_bank,      "fjord bank ice floe"),
        ("ice_shard_pair",          p_ice_shard_pair,     "small ice shard pair"),
        ("deco_flower_frost",       p_ice_flower_frost,   "tiny frost crystal star"),
        ("deco_grass_tiny",         p_ice_grass_tiny,     "tiny snow cushion"),
    ],
    "canyon": [
        ("cyn_mesa_a",              p_cyn_mesa_a,         "outer flat-topped mesa"),
        ("cyn_mesa_b",              p_cyn_mesa_b,         "outer canyon bluff"),
        ("cyn_cactus_single",       p_cyn_cactus_single,  "small saguaro cactus"),
        ("cyn_hoodoo_small",        p_cyn_hoodoo_small,   "small sandstone hoodoo"),
        ("cyn_cactus_arms",         p_cyn_cactus_arms,    "twin-arm saguaro cactus"),
        ("deco_tree_palm_med",      p_cyn_palm_med,       "chunky oasis palm"),
        ("cyn_hoodoo_big",          p_cyn_hoodoo_big,     "grand mesa hoodoo monolith"),
        ("cyn_cactus_cluster",      p_cyn_cactus_cluster, "tall saguaro cluster"),
        ("cyn_slab_a",              p_cyn_slab_a,         "outer sandstone slab"),
        ("cyn_slab_b",              p_cyn_slab_b,         "outer ochre boulders"),
        ("cyn_rock_arch",           p_cyn_rock_arch,      "outer sandstone arch"),
        ("cyn_bush_scrub_a",        p_cyn_bush_a,         "desert sage scrub"),
        ("cyn_bush_scrub_b",        p_cyn_bush_b,         "prickly-pear cluster"),
        ("cyn_oasis_reeds",         p_cyn_oasis_reeds,    "oasis bank reeds"),
        ("cyn_stone_pair",          p_cyn_stone_pair,     "small sandstone pebbles"),
        ("deco_flower_desert",      p_cyn_flower_desert,  "tiny desert marigold"),
        ("deco_grass_tiny",         p_cyn_grass_tiny,     "tiny dry tussock"),
    ],
    "volcanic": [
        ("vol_crag_a",              p_vol_crag_a,         "outer caldera obsidian spire"),
        ("vol_crag_b",              p_vol_crag_b,         "outer basalt column mesa"),
        ("vol_basalt_small",        p_vol_basalt_small,   "small 3-pillar basalt group"),
        ("vol_snag_small",          p_vol_snag_small,     "small charred snag"),
        ("vol_basalt_tall",         p_vol_basalt_tall,    "tall 5-pillar basalt cluster"),
        ("vol_snag_med",            p_vol_snag_med,       "forked charred snag"),
        ("vol_obsidian_spire",      p_vol_obsidian_spire, "grand obsidian magma spire"),
        ("vol_basalt_cluster",      p_vol_basalt_cluster, "grand 7-pillar basalt massif"),
        ("vol_vent_mound",          p_vol_vent_mound,     "smoldering ash vent mound"),
        ("vol_cinder_a",            p_vol_cinder_a,       "outer basalt cinder rock"),
        ("vol_cinder_b",            p_vol_cinder_b,       "outer ember-cracked rock"),
        ("vol_ember_cluster",       p_vol_ember_cluster,  "glowing slag ember cluster"),
        ("vol_ash_mound",           p_vol_ash_mound,      "pumice ash rubble mound"),
        ("vol_lava_crystal",        p_vol_lava_crystal,   "lava bank magma crystal"),
        ("vol_slag_pair",           p_vol_slag_pair,      "small cinder stones"),
        ("deco_flower_ember",       p_vol_flower_ember,   "tiny glowing ember spark"),
        ("deco_grass_tiny",         p_vol_grass_tiny,     "tiny ash crust pebbles"),
    ],
}


def pal_maps(biome: str):
    doc = BIOME_PALETTES[biome]
    pal = {k: v["index"] for k, v in doc["colors"].items()}
    pal_hex = {v["index"]: v["hex"] for v in doc["colors"].values()}
    return doc, pal, pal_hex


def shipped_tile_entries():
    return [cat.tile_by_id(tid) for tid in SHIPPED_TILE_IDS]


def tile_vox_path(biome: str, tid: str) -> Path:
    return GEN_ROOT / biome / "tiles" / f"{tid}.vox"


def prop_vox_path(biome: str, pid: str) -> Path:
    return GEN_ROOT / biome / "props" / f"{pid}.vox"


def cmd_generate(biomes: list[str]) -> int:
    PAL_ROOT.mkdir(parents=True, exist_ok=True)
    for biome in biomes:
        doc, pal, pal_hex = pal_maps(biome)
        (PAL_ROOT / f"{biome}_palette.json").write_text(json.dumps(doc, indent=2) + "\n")
        rgba = palette_rgba(pal_hex)
        t_count = 0
        for e in shipped_tile_entries():
            vol = build_tile(biome, pal, e)
            f = tile_vox_path(biome, e["id"])
            sc = Scene(models=[vol], instances=[Instance(0, bottom_translation(vol.shape), name=e["id"])],
                       palette=rgba, render=RENDER, layers=[{"_name": "terrain"}], notes=[f"{biome}:{e['id']}"])
            write_vox(f, sc, overwrite=True)
            meta = {
                "id": e["id"], "biome": biome, "kind": "tile", "file": str(f.relative_to(ROOT)),
                "sha256": hashlib.sha256(f.read_bytes()).hexdigest(),
                "dimensions_voxels": list(vol.shape), "occupied_voxels": int(np.count_nonzero(vol)),
                "palette": doc["id"], "palette_indices": sorted(np.unique(vol[vol > 0]).tolist()),
                "voxel_world_units": VOX_UNIT, "scale_contract_revision": SCALE["contract_revision"],
                "land_mask": e["land"], "water_mask": e["water"], "level": e.get("level", 0),
                "path_connections": mask_dict(e["land"]), "water_connections": mask_dict(e["water"]),
                "source": "AI-generated (Neon, procedural via biomes_v3.py)",
                "approval_status": "candidate",
            }
            f.with_suffix(".json").write_text(json.dumps(meta, indent=2) + "\n")
            t_count += 1
        p_count = 0
        for pid, fn, placement in BIOME_PROPS[biome]:
            vol = fn(pal)
            f = prop_vox_path(biome, pid)
            sc = Scene(models=[vol], instances=[Instance(0, bottom_translation(vol.shape), name=pid)],
                       palette=rgba, render=RENDER, layers=[{"_name": "props"}], notes=[f"{biome}:{pid}"])
            write_vox(f, sc, overwrite=True)
            meta = {
                "id": pid, "biome": biome, "kind": "prop", "file": str(f.relative_to(ROOT)),
                "sha256": hashlib.sha256(f.read_bytes()).hexdigest(),
                "dimensions_voxels": list(vol.shape), "footprint_voxels": list(vol.shape[:2]),
                "occupied_voxels": int(np.count_nonzero(vol)),
                "palette": doc["id"], "palette_indices": sorted(np.unique(vol[vol > 0]).tolist()),
                "voxel_world_units": VOX_UNIT, "scale_contract_revision": SCALE["contract_revision"],
                "placement": placement,
                "source": "AI-generated (Neon, procedural via biomes_v3.py)",
                "approval_status": "candidate",
            }
            f.with_suffix(".json").write_text(json.dumps(meta, indent=2) + "\n")
            p_count += 1
        print(f"generated {biome:10s}: {t_count} tiles + {p_count} props")
    return 0


def cmd_validate(biomes: list[str]) -> int:
    import vox_scene
    report = {"biomes": {}, "summary": {"total": 0, "pass": 0, "fail": 0}}
    total_fails = 0
    for biome in biomes:
        _, pal, _ = pal_maps(biome)
        checks.CLASS.clear()
        checks.CLASS_ID.clear()
        checks.init_classes(pal)
        pal_idx = set(pal.values())
        cn = checks.canonical_strips({
            "grass": read_vox(tile_vox_path(biome, "grass"))["models"][0],
            "path": read_vox(tile_vox_path(biome, "path_straight"))["models"][0],
            "river": read_vox(tile_vox_path(biome, "river_straight"))["models"][0],
        })
        b_res = {}
        # Rotation consistency check for path (exact) and river (channel class symmetry, ignoring seeded glint streaks)
        rot_ok = True
        for fam, builder in (
            ("path", lambda l, w: build_tile(biome, pal, {"id": "path_straight", "land": l, "water": 0, "kw": {}})),
            ("river", lambda l, w: checks.classed(build_tile(biome, pal, {"id": "river_straight", "land": 0, "water": w, "kw": {}}))),
        ):
            for m in (1 | 4, 1 | 2, 1 | 2 | 4, 15, 4):
                rc = checks.rotation_consistency(builder, m if fam == "path" else 0, m if fam == "river" else 0)
                if not all(rc.values()):
                    rot_ok = False
        b_res["_rotation_consistency"] = {"status": "PASS" if rot_ok else "FAIL"}
        if not rot_ok:
            total_fails += 1

        for e in shipped_tile_entries():
            f = tile_vox_path(biome, e["id"])
            r = {"id": e["id"], "kind": "tile", "file": str(f.relative_to(ROOT)), "errors": [], "checks": {}}
            parsed = read_vox(f)
            vol = parsed["models"][0]
            try:
                ind = vox_scene.read_scene(f)
                im = ind["models"][0]
                ok_ind = (tuple(im["dimensions"]) == vol.shape
                          and len(im["voxels"]) == int(np.count_nonzero(vol))
                          and all(int(vol[k]) == c for k, c in im["voxels"].items()))
                r["checks"]["independent_parser"] = ok_ind
                if not ok_ind:
                    r["errors"].append("independent parser mismatch")
            except Exception as ex:  # noqa: BLE001
                r["errors"].append(f"independent parser error: {ex}")
            meta = {"id": e["id"], "land_mask": e["land"], "water_mask": e["water"], "level": e.get("level", 0),
                    "edge_levels": e.get("edge_levels"), "uneven": e.get("uneven", False)}
            v = checks.validate_tile(vol, meta, cn, pal_idx, parsed["problems"])
            r["errors"] += v["errors"]
            r["checks"].update(v["checks"])
            r["status"] = "PASS" if not r["errors"] else "FAIL"
            report["summary"]["total"] += 1
            if r["errors"]:
                report["summary"]["fail"] += 1
                total_fails += 1
                print(f"FAIL  {biome}/{e['id']:28s} {'; '.join(r['errors'])}")
            else:
                report["summary"]["pass"] += 1
            b_res[f"tile:{e['id']}"] = r

        for pid, _, _ in BIOME_PROPS[biome] + BIOME_WATER_BASES.get(biome, []):
            f = prop_vox_path(biome, pid)
            if not f.exists():
                continue
            r = {"id": pid, "kind": "prop", "file": str(f.relative_to(ROOT)), "errors": [], "checks": {}}
            parsed = read_vox(f)
            vol = parsed["models"][0]
            try:
                ind = vox_scene.read_scene(f)
                im = ind["models"][0]
                ok_ind = (tuple(im["dimensions"]) == vol.shape
                          and len(im["voxels"]) == int(np.count_nonzero(vol))
                          and all(int(vol[k]) == c for k, c in im["voxels"].items()))
                r["checks"]["independent_parser"] = ok_ind
                if not ok_ind:
                    r["errors"].append("independent parser mismatch")
            except Exception as ex:  # noqa: BLE001
                r["errors"].append(f"independent parser error: {ex}")
            r["checks"].update(deco.validate_prop(vol, pal_idx, parsed["problems"], r["errors"]))
            r["status"] = "PASS" if not r["errors"] else "FAIL"
            report["summary"]["total"] += 1
            if r["errors"]:
                report["summary"]["fail"] += 1
                total_fails += 1
                print(f"FAIL  {biome}/{pid:28s} {'; '.join(r['errors'])}")
            else:
                report["summary"]["pass"] += 1
            b_res[f"prop:{pid}"] = r

        report["biomes"][biome] = b_res
        b_pass = sum(1 for k, v in b_res.items() if not k.startswith("_") and v["status"] == "PASS")
        b_tot = sum(1 for k in b_res if not k.startswith("_"))
        print(f"validated {biome:10s}: {b_pass}/{b_tot} PASS  rot_consistency={rot_ok}")

    out_rep = PROJECT / "docs" / "reports" / "tileset" / "biomes_v3_validation.json"
    out_rep.parent.mkdir(parents=True, exist_ok=True)
    out_rep.write_text(json.dumps(report, indent=2, default=str) + "\n")
    print(f"\nTOTAL: {report['summary']['pass']}/{report['summary']['total']} passed -> {out_rep.relative_to(PROJECT)}")
    return 1 if total_fails else 0


def cmd_export_glb(biomes: list[str], version: str) -> int:
    tool = PROJECT / "production" / "tools" / "export" / "vox_to_glb.py"
    base_out = PROJECT / "production" / "exports" / f"v3_biomes_{version}"
    fails = 0
    for biome in biomes:
        t_dir = base_out / biome / "tiles"
        p_dir = base_out / biome / "props"
        t_dir.mkdir(parents=True, exist_ok=True)
        p_dir.mkdir(parents=True, exist_ok=True)
        ok = 0
        for e in shipped_tile_entries():
            src = tile_vox_path(biome, e["id"])
            dst = t_dir / f"{e['id']}.glb"
            if dst.exists():
                ok += 1
                continue
            p = subprocess.run([sys.executable, str(tool), str(src), str(dst), "--kind", "terrain"], capture_output=True, text=True)
            if p.returncode != 0:
                print(f"FAIL export {biome}/tiles/{e['id']}: {p.stderr[-300:]}")
                fails += 1
            else:
                ok += 1
        for pid, _, _ in BIOME_PROPS[biome]:
            src = prop_vox_path(biome, pid)
            dst = p_dir / f"{pid}.glb"
            if dst.exists():
                ok += 1
                continue
            p = subprocess.run([sys.executable, str(tool), str(src), str(dst), "--kind", "prop"], capture_output=True, text=True)
            if p.returncode != 0:
                print(f"FAIL export {biome}/props/{pid}: {p.stderr[-300:]}")
                fails += 1
            else:
                ok += 1
        print(f"exported {biome:10s}: {ok} GLBs -> {(base_out / biome).relative_to(PROJECT)}")
    return 1 if fails else 0


def cmd_water_bases(version: str) -> int:
    """Generate, validate, raw-export, optimize (1-surface sRGB vcol), and install biome water bases with receipts."""
    sys.path.insert(0, str(PROJECT / "tools"))
    sys.path.insert(0, str(PROJECT / "work" / "models_cleanup"))
    import opt_v3_models as OPT  # noqa: E402
    import vox_opt as VO  # noqa: E402

    tool = PROJECT / "production" / "tools" / "export" / "vox_to_glb.py"
    raw_root = PROJECT / "production" / "exports" / f"v3_biomes_{version}"
    opt_root = PROJECT / "production" / "exports" / f"v3_biomes_{version}_opt"
    opt_root.mkdir(parents=True, exist_ok=True)
    game_props = PROJECT / "assets" / "props"
    game_props.mkdir(parents=True, exist_ok=True)

    summary = []
    for biome, items in BIOME_WATER_BASES.items():
        doc, pal, pal_hex = pal_maps(biome)
        rgba = palette_rgba(pal_hex)
        raw_dir = raw_root / biome / "props"
        raw_dir.mkdir(parents=True, exist_ok=True)
        for pid, fn, placement in items:
            vol = fn(pal)
            vox_path = prop_vox_path(biome, pid)
            sc = Scene(models=[vol], instances=[Instance(0, bottom_translation(vol.shape), name=pid)],
                       palette=rgba, render=RENDER, layers=[{"_name": "props"}], notes=[f"{biome}:{pid}"])
            write_vox(vox_path, sc, overwrite=True)
            vox_sha = hashlib.sha256(vox_path.read_bytes()).hexdigest()
            meta = {
                "id": pid, "biome": biome, "kind": "prop", "file": str(vox_path.relative_to(ROOT)),
                "sha256": vox_sha,
                "dimensions_voxels": list(vol.shape), "footprint_voxels": list(vol.shape[:2]),
                "occupied_voxels": int(np.count_nonzero(vol)),
                "palette": doc["id"], "palette_indices": sorted(np.unique(vol[vol > 0]).tolist()),
                "voxel_world_units": VOX_UNIT, "scale_contract_revision": SCALE["contract_revision"],
                "placement": placement,
                "source": "AI-generated (Neon, procedural via biomes_v3.py)",
                "approval_status": "candidate",
            }
            vox_path.with_suffix(".json").write_text(json.dumps(meta, indent=2) + "\n")

            raw_glb = raw_dir / f"{pid}.glb"
            p = subprocess.run([sys.executable, str(tool), str(vox_path), str(raw_glb), "--kind", "prop"],
                               capture_output=True, text=True)
            if p.returncode != 0:
                print(f"FAIL raw export {biome}/{pid}: {p.stderr[-300:]}")
                return 1
            raw_sha = hashlib.sha256(raw_glb.read_bytes()).hexdigest()

            g, vpal, _ = VO.load_vox_grid(vox_path, kind="prop", rot_y_deg=0)
            piv = (g.shape[0] / 2.0, g.shape[1] / 2.0, 0.0)
            verts, norms, cols, idx = OPT.mesh_vcol_best(g, vpal, piv, drop_down=True)
            opt_glb = opt_root / f"{pid}.glb"
            tris = VO.write_glb(opt_glb, pid, verts, norms, cols, idx)
            out_glb = game_props / f"{pid}.glb"
            out_glb.write_bytes(opt_glb.read_bytes())
            out_sha = hashlib.sha256(out_glb.read_bytes()).hexdigest()

            wmin = [round(-g.shape[0] * VOX_UNIT * 0.5, 4), 0.0, round(-g.shape[1] * VOX_UNIT * 0.5, 4)]
            wmax = [round(g.shape[0] * VOX_UNIT * 0.5, 4), round(g.shape[2] * VOX_UNIT, 4),
                    round(g.shape[1] * VOX_UNIT * 0.5, 4)]
            receipt = {
                "id": pid,
                "biome": biome,
                "source_vox": str(vox_path.relative_to(PROJECT)),
                "source_vox_sha256": vox_sha,
                "raw_glb": str(raw_glb.relative_to(PROJECT)),
                "raw_glb_sha256": raw_sha,
                "output": str(out_glb.relative_to(PROJECT)),
                "sha256": out_sha,
                "kind": "prop",
                "dimensions_voxels": [int(s) for s in g.shape],
                "occupied_voxels": int(np.count_nonzero(g)),
                "triangles": int(tris),
                "voxel_world_units": VOX_UNIT,
                "world_min": wmin,
                "world_max": wmax,
                "optimizer": "opt_v3_models.mesh_vcol_best (1-surface sRGB vcol, best-cover greedy, drop_down)",
                "approval_status": "candidate",
                "versioned_export": str(opt_glb.relative_to(PROJECT)),
            }
            (game_props / f"{pid}.export.json").write_text(json.dumps(receipt, indent=2) + "\n")
            summary.append(receipt)
            print(f"water-base {biome:8s} {pid:20s} vox={list(g.shape)} occ={int(np.count_nonzero(g)):6d} tris={tris:4d}")

    (opt_root / "water_bases_receipt.json").write_text(json.dumps({
        "schema": "runecraft.v3_water_bases.receipt.v1",
        "version": version,
        "items": summary,
    }, indent=2) + "\n")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["generate", "validate", "export-glb", "water-bases", "all"])
    ap.add_argument("--biomes", default=",".join(BIOME_ORDER))
    ap.add_argument("--version", default="v1")
    a = ap.parse_args()
    if a.cmd == "water-bases":
        rc = cmd_water_bases(a.version)
        if rc:
            return rc
        return cmd_validate(BIOME_ORDER)
    biomes = [b.strip() for b in a.biomes.split(",") if b.strip()]
    for b in biomes:
        if b not in BIOME_PALETTES:
            sys.exit(f"unknown biome: {b}")
    if a.cmd == "generate":
        return cmd_generate(biomes)
    if a.cmd == "validate":
        return cmd_validate(biomes)
    if a.cmd == "export-glb":
        return cmd_export_glb(biomes, a.version)
    rc = cmd_generate(biomes)
    if rc:
        return rc
    rc = cmd_validate(biomes)
    if rc:
        return rc
    return cmd_export_glb(biomes, a.version)


if __name__ == "__main__":
    sys.exit(main())
