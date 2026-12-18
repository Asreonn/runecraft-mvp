extends RefCounted
## Enemy camp look (AQ10, user 2026-11-04: "a simple camp area, a few tiles: a gate on the path, tents around it").
## A palisade gate straddles the camp's path cell, across the road so every lane walks through it. Tents, a fire and
## crates sit on the neighbouring cells beside it and one step back (towards the spawn). A piece is placed only on
## a free, flat, generator-buildable cell. Those cells leave `buildable` while the camp stands and come back when
## it is destroyed (release()). Props are children of the camp node, so its fog visibility and collapse apply.
## Models: production/tileset/pipeline/generator/decorations.py (camp_*), optimised into assets/props/.
const Assets := preload("res://scripts/runtime_assets.gd")
const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const SealLooks := preload("res://scripts/seal_looks.gd")
const TILE := 2.0

## [cell offset (forward, side), prop, yaw: 0 = door faces the road, nudge along the road in tiles]
## VN3 (2026-11-19, user: "the enemy camp spreads to the right and left of the road"): tile-sized pieces
## (props/v2/camp4_*, production/units/pipeline/structures_v2.py). The 5th field "gate" turns a piece like the gate
## (palisade wings continue the gate line across the road); the others face the road from their side.
const GATE := "props/v2/camp4_gate.glb"
const VARIANT_GATES := [
	"props/v2/camp4_gate.glb",
	"props/v2/camp4_gate_b.glb",
	"props/v2/camp4_gate_c.glb",
]
const LEGACY_LAYOUT := [
	[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(-1, 1), "props/v2/camp4_tent_big.glb", 0.0, 0.0],
	[Vector2i(-1, -1), "props/v2/camp4_tower.glb", 0.0, 0.0],
	[Vector2i(-1, 2), "props/v2/camp4_tent_small.glb", 0.0, 0.0],
	[Vector2i(-1, -2), "props/v2/camp4_fire.glb", 0.0, 0.0],
	[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0],
	[Vector2i(1, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0],
]

## Symmetric 5-cell-wide camp (fallback base layout). Each static piece keeps its native voxel size and owns one full square.
## Opt in with structure_spread_v1; flagless saves retain their original dressing/buildable cells.
const LAYOUT := [
	[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(0, 2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(0, -2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(-1, 1), "props/v2/camp4_tent_big.glb", 0.0, 0.0],
	[Vector2i(-1, -1), "props/v2/camp4_tent_big.glb", 0.0, 0.0],
	[Vector2i(-1, 2), "props/v2/camp4_tent_small.glb", 0.0, 0.0],
	[Vector2i(-1, -2), "props/v2/camp4_tent_small.glb", 0.0, 0.0],
	[Vector2i(-2, 1), "props/v2/camp4_tower.glb", 0.0, 0.0],
	[Vector2i(-2, -1), "props/v2/camp4_tower.glb", 0.0, 0.0],
	[Vector2i(-2, 2), "props/v2/camp4_fire.glb", 0.0, 0.0],
	[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0],
	[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0],
	[Vector2i(1, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0],
]

## 2026-11-26: Three distinct camp archetypes over the same 14 spread cells (preserves cell/save contracts while
## giving each camp along the route a distinct composition and richer module variety). All variant GLBs live in
## assets/props/v2/ (structures/v11).
const VARIANT_LAYOUTS := [
	# 0: Fortified Outpost (timber archer towers, warlord pavilion, weapon rack, supply dump, banners)
	[
		[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, 2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(-1, 1), "props/v2/camp4_command_tent.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -1), "props/v2/camp4_tent_big.glb", 0.0, 0.0, ""],
		[Vector2i(-1, 2), "props/v2/camp4_rack.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -2), "props/v2/camp4_supplies.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 1), "props/v2/camp4_tower.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -1), "props/v2/camp4_tower_b.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 2), "props/v2/camp4_fire.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -2), "props/v2/camp4_banner.glb", 0.0, 0.0, ""],
		[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0, ""],
		[Vector2i(1, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0, ""],
	],
	# 1: Raider Warcamp (bone/stone arch, hide yurts, war drums, prisoner cage, war totem, sandbags)
	[
		[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, 2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(-1, 1), "props/v2/camp4_tent_round.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -1), "props/v2/camp4_tent_round.glb", 0.0, 0.0, ""],
		[Vector2i(-1, 2), "props/v2/camp4_drum.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -2), "props/v2/camp4_cage.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 1), "props/v2/camp4_tower_b.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -1), "props/v2/camp4_tower_c.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 2), "props/v2/camp4_totem.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0, ""],
		[Vector2i(1, 1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, ""],
		[Vector2i(1, -1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, ""],
	],
	# 2: Siege Vanguard (iron bastion gate, stone signal turret, catapult/ram, command tent, supply crates)
	[
		[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, 2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(-1, 1), "props/v2/camp4_siege.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -1), "props/v2/camp4_command_tent.glb", 0.0, 0.0, ""],
		[Vector2i(-1, 2), "props/v2/camp4_supplies.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -2), "props/v2/camp4_rack.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 1), "props/v2/camp4_tower_c.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -1), "props/v2/camp4_tower.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 2), "props/v2/camp4_banner.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0, ""],
		[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0, ""],
		[Vector2i(1, -1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, ""],
	],
]

## 2026-11-27 (CONTRACT §4.3, opt-in layout_v3): three silhouettes clearly distinct at near, mid and far zoom
## over the same 14 spread cells (preserving save/buildable contracts) and matched to actual wave-template tiers:
##   0 = Raider Warcamp (low, open nomadic yurt/banner/bonfire camp; zero tall watchtowers or solid wall bars)
##   1 = Fortified Outpost (tall 5-tile timber palisade wall + 3 towering watchtowers + garrison pavilion)
##   2 = Siege Vanguard (dark iron bastion gate + twin siege catapults + warlord command tent + heavy double barricades)
const V3_GATES := [
	"props/v2/camp4_gate_b.glb",
	"props/v2/camp4_gate.glb",
	"props/v2/camp4_gate_c.glb",
]
const V3_LAYOUTS := [
	# 0: Raider Warcamp — tents, supplies, banners, bonfires, drums, totem (low open silhouette)
	[
		[Vector2i(0, 1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, 2), "props/v2/camp4_banner.glb", 0.0, 0.0, ""],
		[Vector2i(0, -2), "props/v2/camp4_totem.glb", 0.0, 0.0, ""],
		[Vector2i(-1, 1), "props/v2/camp4_tent_round.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -1), "props/v2/camp4_tent_round.glb", 0.0, 0.0, ""],
		[Vector2i(-1, 2), "props/v2/camp4_supplies.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -2), "props/v2/camp4_tent_small.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 1), "props/v2/camp4_tent_big.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -1), "props/v2/camp4_tent_big.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 2), "props/v2/camp4_banner.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -2), "props/v2/camp4_supplies.glb", 0.0, 0.0, ""],
		[Vector2i(1, 1), "props/v2/camp4_fire.glb", 0.0, 0.0, ""],
		[Vector2i(1, -1), "props/v2/camp4_drum.glb", 0.0, 0.0, ""],
	],
	# 1: Fortified Outpost — full palisade wall + triple watchtowers + garrison (tall defensive silhouette)
	[
		[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, 2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(-1, 1), "props/v2/camp4_tower.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -1), "props/v2/camp4_tower_b.glb", 0.0, 0.0, ""],
		[Vector2i(-1, 2), "props/v2/camp4_rack.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -2), "props/v2/camp4_supplies.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 1), "props/v2/camp4_command_tent.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -1), "props/v2/camp4_tower.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 2), "props/v2/camp4_banner.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0, ""],
		[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0, ""],
		[Vector2i(1, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0, ""],
	],
	# 2: Siege Vanguard — heavy double barricades, twin catapults, warlord pavilion & stone turret
	[
		[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, 2), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
		[Vector2i(0, -2), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
		[Vector2i(-1, 1), "props/v2/camp4_siege.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -1), "props/v2/camp4_siege.glb", 0.0, 0.0, ""],
		[Vector2i(-1, 2), "props/v2/camp4_cage.glb", 0.0, 0.0, ""],
		[Vector2i(-1, -2), "props/v2/camp4_rack.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 1), "props/v2/camp4_command_tent.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -1), "props/v2/camp4_tower_c.glb", 0.0, 0.0, ""],
		[Vector2i(-2, 2), "props/v2/camp4_drum.glb", 0.0, 0.0, ""],
		[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0, ""],
		[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0, ""],
		[Vector2i(1, -1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, ""],
	],
]


## 2026-11-27 (layout_v4): rich per-camp & per-archetype composition variety over the existing camp4_* modules.
## Each threat tier (0=Raider, 1=Fortified, 2=Siege) has 4 distinct blueprints with varied piece counts (7..13),
## asymmetric footprints, intentional courtyard gaps, and varied quarter-turn orientations ("gate", "inward", "along")
## so neighbouring camps (and all 6 camps on a map) never repeat the same tent+tower+wall set.
## Row format: [offset (fwd, side), glb, extra_yaw, nudge, face_mode]
const V4_BLUEPRINTS := [
	# Archetype 0: Raider Warcamp (4 light, open, asymmetric compositions — zero watchtowers, zero red command tents)
	[
		# 0A: Scout Bivouac (8 pieces — compact, asymmetric single-flank barricade + tent cluster)
		{
			"id": "raider_bivouac",
			"gate": "props/v2/camp4_gate_b.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -2), "props/v2/camp4_banner.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 1), "props/v2/camp4_tent_small.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 2), "props/v2/camp4_tent_round.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, 1), "props/v2/camp4_supplies.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, -1), "props/v2/camp4_tent_small.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, -1), "props/v2/camp4_banner.glb", 0.0, 0.0, "inward"],
			],
		},
		# 0B: Warband Circle (10 pieces — tribal drums/totem + yurts framing an open central fire court)
		{
			"id": "raider_warband",
			"gate": "props/v2/camp4_gate_b.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_totem.glb", 0.0, 0.0, "inward"],
				[Vector2i(0, -1), "props/v2/camp4_drum.glb", 0.0, 0.0, "inward"],
				[Vector2i(0, 2), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
				[Vector2i(-1, 1), "props/v2/camp4_tent_round.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_tent_round.glb", 0.0, 0.0, "along"],
				[Vector2i(-1, -2), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, 1), "props/v2/camp4_tent_big.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, -1), "props/v2/camp4_supplies.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, 2), "props/v2/camp4_banner.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, 1), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
			],
		},
		# 0C: Ambush Outriders (9 pieces — staggered forward/flank barricades + weapon rack, zero round yurts)
		{
			"id": "raider_outriders",
			"gate": "props/v2/camp4_gate.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -2), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
				[Vector2i(-1, 1), "props/v2/camp4_tent_big.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_rack.glb", 0.0, 0.0, "along"],
				[Vector2i(-1, 2), "props/v2/camp4_drum.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -1), "props/v2/camp4_tent_small.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, -2), "props/v2/camp4_totem.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, 1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
				[Vector2i(1, -1), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
			],
		},
		# 0D: Plunder Depot (10 pieces — loot crates, prisoner cage & supply tents weighted to one flank)
		{
			"id": "raider_plunder",
			"gate": "props/v2/camp4_gate_b.glb",
			"rows": [
				[Vector2i(0, -1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, 2), "props/v2/camp4_supplies.glb", 0.0, 0.0, "along"],
				[Vector2i(-1, 1), "props/v2/camp4_supplies.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_tent_round.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 2), "props/v2/camp4_cage.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, 1), "props/v2/camp4_tent_small.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, -1), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -2), "props/v2/camp4_banner.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, 1), "props/v2/camp4_drum.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
			],
		},
	],
	# Archetype 1: Fortified Outpost (4 distinct defensive silhouettes — only 1 uses red command tent!)
	[
		# 1A: Twin-Tower Chokepoint (11 pieces — inner palisade + staggered twin towers, NO command tent)
		{
			"id": "fort_chokepoint",
			"gate": "props/v2/camp4_gate.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, 2), "props/v2/camp4_banner.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 1), "props/v2/camp4_tower.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_tent_big.glb", 0.0, 0.0, "along"],
				[Vector2i(-1, -2), "props/v2/camp4_rack.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -1), "props/v2/camp4_tower_b.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, 2), "props/v2/camp4_supplies.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
				[Vector2i(1, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
			],
		},
		# 1B: Palisade Garrison (12 pieces — asymmetric L-palisade + single command tent + 1 watchtower)
		{
			"id": "fort_garrison",
			"gate": "props/v2/camp4_gate.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, 2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(-1, 1), "props/v2/camp4_command_tent.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_rack.glb", 0.0, 0.0, "along"],
				[Vector2i(-1, 2), "props/v2/camp4_supplies.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, 1), "props/v2/camp4_tent_small.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, -1), "props/v2/camp4_tower_b.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, 2), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -2), "props/v2/camp4_banner.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
				[Vector2i(1, -1), "props/v2/camp4_banner.glb", 0.0, 0.0, "inward"],
			],
		},
		# 1C: Barricade Redoubt (10 pieces — ZERO palisade walls, heavy layered barricades + stone turret)
		{
			"id": "fort_redoubt",
			"gate": "props/v2/camp4_gate_c.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, 2), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
				[Vector2i(-1, 1), "props/v2/camp4_tower_c.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_tent_big.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -2), "props/v2/camp4_cage.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, 1), "props/v2/camp4_drum.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -1), "props/v2/camp4_tower_b.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, 2), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, -1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
			],
		},
		# 1D: Watchtower Keep (10 pieces — heavy tower wing on one flank, open supply yard on the other, NO command tent)
		{
			"id": "fort_watchkeep",
			"gate": "props/v2/camp4_gate.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, 2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
				[Vector2i(-1, 1), "props/v2/camp4_tower.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 2), "props/v2/camp4_tower_c.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_tent_round.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, 1), "props/v2/camp4_rack.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -1), "props/v2/camp4_supplies.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, -2), "props/v2/camp4_totem.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, 1), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
			],
		},
	],
	# Archetype 2: Siege Vanguard (4 heavy climax compositions — distinct war-machine vs citadel layouts)
	[
		# 2A: Catapult Battery (11 pieces — twin siege engines with open firing lanes, NO command tent, NO walls)
		{
			"id": "siege_battery",
			"gate": "props/v2/camp4_gate_c.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
				[Vector2i(-1, 1), "props/v2/camp4_siege.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_siege.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 2), "props/v2/camp4_supplies.glb", 0.0, 0.0, "along"],
				[Vector2i(-1, -2), "props/v2/camp4_rack.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, 1), "props/v2/camp4_tower_c.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -1), "props/v2/camp4_tent_big.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, 2), "props/v2/camp4_drum.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, 1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
			],
		},
		# 2B: Warlord Citadel (13 pieces — focal red command tent + wall wing + siege + mixed towers + cage)
		{
			"id": "siege_citadel",
			"gate": "props/v2/camp4_gate_c.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, 2), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -2), "props/v2/camp4_totem.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 1), "props/v2/camp4_command_tent.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_siege.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 2), "props/v2/camp4_cage.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, 1), "props/v2/camp4_tower_c.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -1), "props/v2/camp4_tower_b.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, 2), "props/v2/camp4_banner.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0, "gate"],
				[Vector2i(1, -1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
			],
		},
		# 2C: Iron Bastion (12 pieces — heavy 3-wall shield + stone/timber towers + single siege, NO command tent)
		{
			"id": "siege_bastion",
			"gate": "props/v2/camp4_gate_c.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
				[Vector2i(-1, 1), "props/v2/camp4_tower_c.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_siege.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 2), "props/v2/camp4_rack.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -2), "props/v2/camp4_supplies.glb", 0.0, 0.0, "along"],
				[Vector2i(-2, 1), "props/v2/camp4_drum.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -1), "props/v2/camp4_tower.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, 1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
				[Vector2i(1, -1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
			],
		},
		# 2D: Siege Staging Park (10 pieces — open siege yard with twin catapults, round/big tents, NO walls, NO command tent)
		{
			"id": "siege_park",
			"gate": "props/v2/camp4_gate_c.glb",
			"rows": [
				[Vector2i(0, 1), "props/v2/camp4_barricade_b.glb", 0.0, 0.0, "gate"],
				[Vector2i(0, -2), "props/v2/camp4_totem.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, 1), "props/v2/camp4_siege.glb", 0.0, 0.0, "inward"],
				[Vector2i(-1, -1), "props/v2/camp4_tent_round.glb", 0.0, 0.0, "along"],
				[Vector2i(-1, 2), "props/v2/camp4_cage.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, 1), "props/v2/camp4_tent_big.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -1), "props/v2/camp4_siege.glb", 0.0, 0.0, "inward"],
				[Vector2i(-2, -2), "props/v2/camp4_supplies.glb", 0.0, 0.0, "along"],
				[Vector2i(1, 1), "props/v2/camp4_banner.glb", 0.0, 0.0, "inward"],
				[Vector2i(1, -1), "props/v2/camp4_fire.glb", 0.0, 0.0, "inward"],
			],
		},
	],
]


static func _camp_index(n: Node3D) -> int:
	var nm := str(n.name)
	if nm.begins_with("EnemyCamp"):
		return int(nm.trim_prefix("EnemyCamp")) - 1
	return -1


static func _variant_index(idx: int, at: Vector2i) -> int:
	# Deterministic across camps: parse EnemyCamp<N> index when present, else hash cell.
	if idx >= 0:
		return idx % VARIANT_LAYOUTS.size()
	return posmod(at.x * 7 + at.y * 13, VARIANT_LAYOUTS.size())


## Honest threat-backed archetype selection for layout_v3 (CONTRACT §4.3): reads the camp's real
## CampThreat template (never misleading random props).
##   - Climax camps (Camps 5-6: full synergy/triple specials) -> Siege Vanguard (2)
##   - Defensive camps introducing Shielded / Support (Camps 3-4) -> Fortified Outpost (1)
##   - Early fast / light vanguard camps (Camps 1-2: no shielded/support) -> Raider Warcamp (0)
static func _v3_archetype(game, idx: int, at: Vector2i) -> int:
	if idx >= 0:
		if idx >= 4:
			return 2
		var spec_val = game.get("spec")
		var spec: Dictionary = spec_val if spec_val is Dictionary else {}
		var tpl: Dictionary = preload("res://scripts/camp_threat.gd").template_for(idx, 1, spec)
		var caps: Dictionary = tpl.get("caps", {})
		if int(caps.get("shielded", 0)) > 0 or int(caps.get("support", 0)) > 0:
			return 1
		return 0
	return posmod(at.x * 7 + at.y * 13, V3_LAYOUTS.size())


## Deterministic per-camp & per-archetype composition for layout_v4.
## Guarantees adjacent camps within the same threat tier pick distinct blueprints, mirrors asymmetric wings
## deterministically, and preserves the exact threat-tier silhouette (Raider / Fortified / Siege).
static func v4_camp_spec(seed_val: int, camp_idx: int, archetype: int, at: Vector2i) -> Dictionary:
	var tier: int = clampi(archetype, 0, V4_BLUEPRINTS.size() - 1)
	var pool: Array = V4_BLUEPRINTS[tier]
	var pair_h := absi(hash([seed_val, tier, 9403]))
	var first_bp := pair_h % pool.size()
	var step_bp := 1 if (pair_h / 7) % 2 == 0 else 3    # coprime to 4 -> never repeats across adjacent camps in tier
	var slot_in_tier := camp_idx if camp_idx >= 0 else absi(at.x * 5 + at.y * 11)
	var bp_idx := (first_bp + slot_in_tier * step_bp) % pool.size()
	var bp: Dictionary = pool[bp_idx]
	var side_flip := -1 if (absi(hash([seed_val, camp_idx, at.x, at.y, 311])) % 2) == 1 else 1
	var rows: Array = []
	for row: Array in bp.rows:
		var off: Vector2i = row[0]
		var mirrored := Vector2i(off.x, off.y * side_flip)
		rows.append([mirrored, row[1], row[2], row[3], row[4]])
	return {"id": str(bp.id), "archetype": tier, "bp_idx": bp_idx, "side_flip": side_flip, "gate": str(bp.gate), "rows": rows}


static func road_spec(seed: int, camp: Dictionary, roads_cfg: Dictionary) -> Dictionary:
	return v4_camp_spec(seed, int(camp.id), int(roads_cfg.archetypes[camp.archetype].dressing), camp.cell)


## Builds the dressing under `n` (placed at the camp's path point). Returns the cells it took.
## Without a display node, reserve the same cells on a detached placement grid.
static func build(game, n: Node3D, s: float, cell: Vector2i, planning_index := -1, road_camp: Dictionary = {}) -> Array:
	var index := _camp_index(n) if n != null else planning_index
	var road_layout := not road_camp.is_empty()
	var spot: Array
	if road_layout:
		var route: Array = game.map.road_net.routes[road_camp.route]
		spot = [route[0], route[1] - route[0]]
	else:
		spot = _gate_spot(game, s, cell)
	var at: Vector2i = spot[0]
	var fwd: Vector2i = spot[1]
	var side := Vector2i(-fwd.y, fwd.x)
	var taken := []
	var mods: Dictionary = game.campaign.run.modifiers
	var spread := bool(mods.get("structure_spread_v1", false))
	var v4 := bool(mods.get("layout_v4", false)) and spread
	var v3 := (bool(mods.get("layout_v3", false)) or v4) and spread
	var variant := _v3_archetype(game, index, at) if v3 else _variant_index(index, at)
	var v4_spec: Dictionary = {}
	if road_layout:
		v4 = true
		v4_spec = road_spec(game.seed_value, road_camp, game.world_rt.cfg.roads)
	elif v4:
		var seed_val := int(game.get("seed_value")) if game.get("seed_value") != null else 0
		v4_spec = v4_camp_spec(seed_val, index, variant, at)
	if n != null:
		var gate_rel: String = str(v4_spec.gate) if v4 else (V3_GATES[variant] if v3 else (VARIANT_GATES[variant] if spread else GATE))
		var gate := GLB.instance(gate_rel)
		gate.set_meta("rel", gate_rel)
		n.add_child(gate)                       # child 0: the tests read the first prop's visibility
		_orient(gate, fwd, 0.0)
		gate.position = game.cell_world(at) - n.position
		VoxelSnap.node(gate)
		SealLooks.dress_gate(game, gate, gate_rel)       # display only: the map's difficulty seals on the gate
		SealLooks.dress_camp(game, n, gate.position)
		for dy in range(-1, 2):                      # VN3: no decor canopy on or around the gate
			for dx in range(-1, 2):
				game.wb.clear_decor(at + Vector2i(dx, dy))
	cell = at
	var rows: Array = v4_spec.rows if v4 else (V3_LAYOUTS[variant] if v3 else (VARIANT_LAYOUTS[variant] if spread else LEGACY_LAYOUT))
	for row in rows:
		var off: Vector2i = row[0]
		var c: Vector2i = cell + fwd * off.x + side * off.y
		if (c not in road_camp.cells if road_layout else not _free(game, c, cell)):
			continue
		if n != null:
			var rel := str(row[1])
			var prop := GLB.instance(SealLooks.camp_rel(game, rel))   # seal variant; meta keeps the base key (ruins)
			prop.set_meta("rel", rel)
			n.add_child(prop)
			prop.set_meta("cell", c)            # hidden if an older save already has a tower here (enemy_camps._sync_props)
			var mode := str(row[4]) if row.size() > 4 else ""
			var face: Vector2i
			if mode == "gate":
				face = fwd
			elif mode == "along":
				face = _camera_side(fwd if posmod(hash([c.x, c.y, 17]), 2) == 0 else -fwd, c)
			else:
				face = _camera_side(side * off.y, c)
			_orient(prop, face, float(row[2]))    # model +X points away, so its front (door, VOX X = 0) faces the road
			preload("res://scripts/structure_dressing.gd").attach_idle(prop, rel.trim_prefix("props/").trim_suffix(".glb"))
			prop.position = game.cell_world(c) - n.position + _w(fwd) * float(row[3]) * TILE
			VoxelSnap.node(prop)
			for dy in range(-1, 2):                  # VN3: keep decor canopies off the camp pieces
				for dx in range(-1, 2):
					game.wb.clear_decor(c + Vector2i(dx, dy))
		taken.append(c)
		game.wb.take_cell(c)
		game.wb.buildable_all.erase(c)
	if n != null and not road_layout:
		# Standalone layout boards reserve the same cells without a terrain renderer.
		var terrain = game.wb.get("terrain")
		if terrain != null:
			terrain.dress_legacy_camp(at, taken)
	return taken


## Destroyed camp (user 4 Dec: "every model should also have its destroyed state"): each piece is swapped in place
## for its generated ruin (`<piece>_ruin.glb`, production/units/pipeline/camp_v6.py) — same transform, idle parts
## (flames, flags) gone. Idempotent; pieces without a ruin stay as they are.
static func ruin(n: Node3D) -> void:
	for prop in n.get_children():
		if not (prop is Node3D) or not prop.has_meta("rel") or prop.has_meta("ruined"):
			continue
		var rel := str(prop.get_meta("rel")).trim_suffix(".glb") + "_ruin.glb"
		if not Assets.exists("res://assets/" + rel):
			continue
		var r := GLB.instance(rel)
		r.set_meta("rel", rel)
		r.set_meta("ruined", true)
		if prop.has_meta("cell"): r.set_meta("cell", prop.get_meta("cell"))
		r.transform = prop.transform
		r.visible = prop.visible
		n.add_child(r)
		n.move_child(r, prop.get_index())
		prop.queue_free()
		n.remove_child(prop)


## Cells come back to the builder when the camp falls (and on a full refresh after load).
static func release(game, cells: Array) -> void:
	for c in cells:
		game.wb.buildable_all[c] = true
		game.wb.release_cell(c)


static func _free(game, c: Vector2i, camp: Vector2i) -> bool:
	return game.in_map(c) and game.wb.buildable_all.has(c) and not game.wb.path_set.has(c) \
		and game.tower_at_cell(c) == null and game.cell_level(c) == game.cell_level(camp)


## Where the gate stands: the camp's path cell, or the nearest path cell within two steps on a straight stretch, so
## a road turning inside the gate's cell never runs into a post. Returns [cell, forward towards the castle].
static func _gate_spot(game, s: float, cell: Vector2i) -> Array:
	var path: Array = game.map.path
	var i := path.find(cell)
	if i == 0 and game.world_rt != null: return [cell, _forward(game, s)]
	if i >= 0:
		for k in [0, -1, 1, -2, 2]:
			var j: int = i + k
			if j < 1 or j > path.size() - 2:
				continue
			var a: Vector2i = path[j] - path[j - 1]
			var b: Vector2i = path[j + 1] - path[j]
			var sd := Vector2i(-b.y, b.x)
			if a == b and not game.wb.path_set.has(path[j] + sd) and not game.wb.path_set.has(path[j] - sd):
				return [path[j], b]
	return [cell, _forward(game, s)]


## The road direction at the camp in cell steps (y = north), pointing towards the castle.
static func _forward(game, s: float) -> Vector2i:
	var a: Vector3 = game.path_point(maxf(0.0, s - 0.3))
	var b: Vector3 = game.path_point(s + 0.3)
	var d := Vector2(b.x - a.x, -(b.z - a.z))
	if d.length() < 0.001:
		return Vector2i(1, 0)
	return Vector2i(signi(roundi(d.x)) if absf(d.x) >= absf(d.y) else 0, signi(roundi(d.y)) if absf(d.y) > absf(d.x) else 0)


## User 2026-11-26: a camp piece's front shows on a side the player sees. Pieces face the road from their side; when
## that side is a back side at the starting camera (cell -x or +y), they turn to one of the two seen sides (cell +x or
## -y), picked per cell at random but stable. _orient points model +X at `dir`; a camp piece's front (door, VOX X = 0)
## is the model's -X, so its front faces -dir.
static func _camera_side(dir: Vector2i, c: Vector2i) -> Vector2i:
	if -dir == Vector2i(1, 0) or -dir == Vector2i(0, -1):
		return dir
	return Vector2i(-1, 0) if posmod(hash(c), 2) == 0 else Vector2i(0, 1)


static func _w(c: Vector2i) -> Vector3:
	return Vector3(c.x, 0.0, -c.y)


## Model X (VOX X = along the road / the door axis) onto the given cell direction, then an extra yaw.
static func _orient(node: Node3D, dir: Vector2i, extra: float) -> void:
	var d := _w(dir)
	node.rotation.y = atan2(-d.z, d.x) + extra
