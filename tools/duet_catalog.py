"""Build the Duet model bindings from the shipped, unmodified GLBs."""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
BIOMES = ("meadow", "mountain", "glacier", "volcanic", "canyon")
SUPPORT = {
    "director": "lodestone",
    "resonator": "field_resonator",
    "annulus": "ring_seal",
    "sacrifice": "sacrifice_monolith",
}
# Turn the delivered connector masks into map_gen.CANONICAL and WATER before the map turn.
TURNS = {
    "bridge": 1,
    "path_corner": 1,
    "path_t": 1,
    "river_straight": 1,
    "river_corner": 1,
    "river_t": 2,
}
GROUND = [
    "grass",
    "grass_b",
    "path_straight",
    "path_corner",
    "path_t",
    "path_cross",
    "path_end",
    "river_straight",
    "river_corner",
    "river_t",
    "river_cross",
    "river_end",
    "bridge",
    "pond",
    "plateau",
    "plateau_high",
]


def pairs(keys, vals):
    return dict(zip(keys.split(), vals.split(), strict=True))


DECOR = {
    "meadow": pairs(
        "boulder_large bush_block_a bush_block_b bush_block_c bush_single bush_stack flower_single flower_tiny_white flower_tiny_yellow grass_cube grass_tiny log_short rock_block_a rock_block_b rock_block_c rock_mountain_a rock_mountain_b wood_marker tree_box_side tree_cubes_a tree_cubes_b tree_cubes_c",
        "boulder bush bush_cluster bush_stacked bush bush_stacked flower tiny_flowers tiny_flowers grass_tuft grass_tuft fallen_log rock_small_a rock_small_b rock_small_c boulder rock_outcrop trail_marker tree_lean tree_round tree_tall tree_small",
    ),
    "mountain": pairs(
        "grass_tiny bush_juniper_a bush_juniper_b", "grass_tuft juniper_a juniper_b"
    ),
    "glacier": pairs(
        "flower_frost grass_tiny arch_monolith drift_a glacier_a glacier_b rock_frost shard_pair spire_small spire_tall crystal_bush floe_bank block_a block_b",
        "frost_flowers frosted_tuft ice_arch snow_drift glacier_chunk_a glacier_chunk_b frosted_rock ice_shard_pair ice_spire_small ice_spire_tall ice_crystal_bush ice_floe_bank ice_block_a ice_block_b",
    ),
    "canyon": pairs(
        "flower_desert grass_tiny tree_palm_med bush_scrub_a bush_scrub_b mesa_a mesa_b slab_a slab_b",
        "desert_flowers dry_tuft palm scrub_a scrub_b mesa_rock_a mesa_rock_b sandstone_slab_a sandstone_slab_b",
    ),
    "volcanic": pairs(
        "flower_ember grass_tiny basalt_tall cinder_a cinder_b snag_med vent_mound",
        "ember_flowers ash_tuft basalt_cluster_tall cinder_rock_a cinder_rock_b snag_medium steam_vent",
    ),
}


def decor(biome, old):
    k = (
        old.removeprefix("deco_")
        .removeprefix("mtn_")
        .removeprefix("vol_")
        .removeprefix("cyn_")
        .removeprefix("ice_")
    )
    tone = (
        "_autumn" if k.endswith("_warm") else ("_cool" if k.endswith("_cool") else "")
    )
    k = k.removesuffix("_warm").removesuffix("_cool")
    k = DECOR[biome].get(k, k)
    return normalize(k) + tone


def normalize(k):
    return (
        k.replace("tree_box_", "tree_")
        .replace("flower_clover_", "clover_")
        .replace("tree_pine_", "pine_")
        .replace("tree_snow_", "snow_pine_")
        .replace("pine_med", "pine_medium")
        .replace("flower_heather", "heather")
    )


def glb(p):
    with p.open("rb") as f:
        f.seek(12)
        n = int.from_bytes(f.read(4), "little")
        f.read(4)
        return json.loads(f.read(n))


def extent(p):
    doc = glb(p)
    a = [
        doc["accessors"][pr["attributes"]["POSITION"]]
        for m in doc["meshes"]
        for pr in m["primitives"]
    ]
    return [max(x["max"][i] for x in a) - min(x["min"][i] for x in a) for i in (0, 2)]


def catalog():
    out = {}

    def bind(key, src, mode, turn=0, scale=1.0):
        assert (ASSETS / src).is_file(), src
        out[key] = {"file": src, "mode": mode, "turn": turn, "scale": scale}

    for old in sorted((ASSETS / "units/bodies").glob("*_g[1-5].glb")):
        k, g = old.stem.rsplit("_g", 1)
        k = k.removeprefix("support_")
        src = f"units/bodies_duet/{SUPPORT.get(k, k)}_g{g}.glb"
        bind(str(old.relative_to(ASSETS)), src, "body", scale=2)
    for biome in BIOMES:
        tp = "tiles" if biome == "meadow" else "tiles/biomes/" + biome
        dp = "props" if biome == "meadow" else "props/biomes/" + biome
        for k in GROUND:
            old = {
                "bridge": "bridge_crossing",
                "plateau": "plateau_grass_l1",
                "plateau_high": "plateau_grass_l2",
            }.get(k, k)
            bind(
                f"{tp}/{old}.glb",
                f"tiles/duet/{biome}/{biome}_{k}.glb",
                "tile",
                TURNS.get(k, 0),
            )
        if biome in ("mountain", "glacier"):
            name = "frozen_log" if biome == "glacier" else "fallen_log"
            bind(
                f"{dp}/deco_log_short.glb",
                f"tiles/duet/{biome}/{biome}_{name}.glb",
                "prop",
                scale=0.64,
            )
        out[f"{tp}/path_straight_specks.glb"] = out[f"{tp}/path_straight.glb"]
        out[f"{tp}/plateau_grass_l1_b.glb"] = out[f"{tp}/plateau_grass_l1.glb"]
        for old in sorted(
            (ASSETS / dp).glob("deco_*.glb" if biome == "meadow" else "*.glb")
        ):
            name = decor(biome, old.stem)
            src = f"tiles/duet/{biome}/{biome}_{name}.glb"
            if not (ASSETS / src).exists():
                print("No replacement", old.stem, src)
                continue
            ratio = max(extent(old)) / max(extent(ASSETS / src))
            bind(
                str(old.relative_to(ASSETS)),
                src,
                "prop",
                scale=round(min(2.0, ratio), 5),
            )
    for p in sorted((ASSETS / "tiles/duet/features").glob("*.glb")):
        k = (
            p.stem.removeprefix("feat_")
            .replace("stone_gate_", "gate_")
            .replace("ruined_foundation_", "old_foundation_")
            .replace("wooden_raft", "raft_base")
            .replace("rock_ridge_long", "rock_ridge")
        )
        old = ASSETS / f"props/v3_{k}.glb"
        key = str(old.relative_to(ASSETS))
        # Keep both poses aligned over the same 34-voxel road band.
        scale = 0.68 if k.startswith("gate_") else max(extent(old)) / max(extent(p))
        bind(key, str(p.relative_to(ASSETS)), "prop", scale=round(scale, 5))
        # Tower bases run from the new water surface (-.08) to the original
        # deck height (+.16). Measure the actual deck, excluding bollards.
        deck_layers = {
            "raft_base": 3,
            "sandstone_pier": 3,
            "basalt_pedestal": 9,
            "frost_pedestal": 9,
        }
        if k in deck_layers:
            out[key]["scale_y"] = 0.24 / (deck_layers[k] * 0.125)
        elif k in ("ember_collar", "frost_collar"):
            out[key]["scale_y"] = 0.16 / (6 * 0.125)
        elif k == "rock_ridge":
            out[key]["scale_y"] = 0.88 / (7 * 0.125)
    for p in sorted((ASSETS / "props/duet/structures").glob("*.glb")):
        k = p.stem.replace("camp_", "camp4_")
        old = ASSETS / f"props/v2/{k}.glb"
        # CastleCourt and the castle gate use a -X front, while the camp,
        # world and merchant placement functions orient the +X axis.
        turn = 0
        if k.startswith("castle5"):
            turn = -1
        elif k.startswith(("camp4_", "stall_")) or k in (
            "altar2",
            "caravan3",
            "tribe3",
            "runestone2",
            "cave2",
            "seraph_standard",
        ):
            turn = 1
        factor = 2.0
        # New professions inherit the same frontage as the castle stall.
        template = old
        if k.startswith("stall_") and not old.exists():
            template = ASSETS / "props/v2/stall_castle.glb"
        if template.exists():
            legacy = extent(template)
            new = extent(p)[::-1] if turn else extent(p)
            factor = min([2.0] + [a / b for a, b in zip(legacy, new) if b])
        bind(
            str(old.relative_to(ASSETS)),
            str(p.relative_to(ASSETS)),
            "structure",
            turn,
            round(factor, 5),
        )
    for b in BIOMES:
        out["props/v2/castle5_" + b + ".glb"] = out["props/v2/castle5.glb"]
    for p in sorted((ASSETS / "props/duet/chests").glob("*.glb")):
        key = "mystery" if p.stem == "chest_gambler" else p.stem[6:]
        bind(f"props/chests/chest_{key}_full.glb", str(p.relative_to(ASSETS)), "chest")
    return out


if __name__ == "__main__":
    rows = catalog()
    used = {v["file"] for v in rows.values()}
    for p in sorted(ASSETS.glob("**/duet/**/*.glb")):
        if str(p.relative_to(ASSETS)) not in used:
            print("Unbound", p.name)
    print(len(rows), "paths", len(used), "unique models")
    (ROOT / "data/duet_models.json").write_text(
        json.dumps(rows, sort_keys=True, indent=2) + "\n"
    )
