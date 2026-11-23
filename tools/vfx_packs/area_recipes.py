"""Round 3 area compositions, rebuilt from the user's pack motifs.

The edge is the actual instantaneous area, not an invented expanding damage wave.
Interior motifs occupy that disk in radius units, rather than scattering around a
small centre sprite. No gameplay, UI art, palette or balance values live here.
"""


def edge(life=0.72):
    # R11 (TASK 17:00): the boundary is a THICK two-tone band (see shape 12 in
    # vfx_ground_body.gdshaderinc) at full strength — not a thin translucent ring.
    return {"layer": "decal", "shape": "area_edge", "size": 1.0,
            "life": life, "color": "body", "blend": "mix", "alpha": 1.0}


def motif(tex, size, life, **options):
    return dict({"layer": "flip", "tex": tex, "size": size, "life": life,
                 "tone": "duo", "blend": "mix", "alpha": 0.92,
                 "ink": 0.0, "erosion": 0.85, "roll": False}, **options)


def spread(tex, size, life, count, **options):
    placement = options.pop("placement", "disk")
    return motif(tex, size, life, n=count, placement=placement, reach=0.8,
                 delay_step=0.018, **options)


def chips(n, size):
    return {"layer": "mesh", "mesh": "rocks", "n": n, "size": size,
            "life": 0.48, "rock_dark": "body"}


def recipes():
    # One hero silhouette per element: combustion columns, ice teeth, branching
    # discharge, toxic vents, a water crown, stone fracture, gold rays, blood
    # cuts, a siphoning seal, crater ejecta, molten fissures, protective sigil,
    # and a mint spiral. The thin edge stays secondary to these motifs.
    rows = {
        "fire": [edge(), spread("flames", 0.22, 0.58, 7, lift=0.75),
                 motif("fire_burst", 0.34, 0.3, lift=0.5)],
        "ice": [edge(), {"layer": "mesh", "mesh": "spikes", "n": 6,
                         "size": 0.16, "life": 0.6, "mode": 2,
                         "hdr": 1.1, "blend": "mix"},
                spread("hit_spike", 0.17, 0.4, 5, lift=0.35)],
        "electric": [edge(0.5), {"layer": "arcs", "n": 5, "life": 0.2},
                     spread("elec_impact", 0.22, 0.26, 4, lift=0.3)],
        "poison": [edge(), motif("splash", 0.55, 0.48, ground=True),
                   spread("smoke", 0.18, 0.62, 5, lift=0.7)],
        "water": [edge(0.58), motif("splash_ring", 0.86, 0.46, ground=True),
                  spread("splash_up", 0.2, 0.42, 5, placement="rim", lift=0.6, drift=0.07)],
        "physical": [edge(0.62), motif("cracks", 0.8, 0.6, ground=True),
                     # R10 (REVIEW_9-9): the interior acted only as small crumbs far from the
                     # centre — a rising shrapnel beat plus bigger, more numerous rocks make
                     # the fracture read inside the true radius (mesh/flip bounds stay R-capped).
                     motif("shrapnel", 0.2, 0.38, lift=0.35),
                     chips(8, 0.16), spread("dust_dir", 0.17, 0.32, 4, lift=0.25, drift=0.06)],
        "light": [edge(0.55),
                  # R11 (GLM-10-4, TASK 17:00): light = readable hexagram + beam pillar —
                  # the turning gold star on the ground is the element's identity; the
                  # radial surface carries the disk and the raised sculpt adds the column.
                  {"layer": "decal", "shape": "hexagram", "size": 0.92,
                   "life": 0.6, "color": "hot", "hdr": 1.35},
                  spread("hit_star", 0.13, 0.28, 5, lift=0.6)],
        "blood": [edge(0.6), motif("splash", 0.56, 0.45, ground=True),
                  spread("hit_spike", 0.18, 0.28, 4, lift=0.3)],
        "arcane": [edge(), motif("rune_ring", 0.9, 0.66, ground=True, spin=-1.4),
                   motif("fire_swirl", 0.56, 0.54, ground=True, spin=2.0)],
        "impact": [edge(0.6), motif("hit_star", 0.45, 0.24, lift=0.5),
                   motif("cracks", 0.78, 0.58, ground=True), chips(5, 0.1)],
        "lava": [edge(0.84), motif("cracks", 0.86, 0.78, ground=True),
                 spread("flames", 0.15, 0.64, 5, lift=0.65)],
        "shield": [edge(0.6), motif("rune_ring", 0.86, 0.56, ground=True, spin=-1.0)],
        "wind": [edge(0.64), motif("fire_swirl", 0.85, 0.58, ground=True, spin=-3.0),
                 spread("dust_dir", 0.16, 0.4, 4, lift=0.3, drift=0.08)],
    }

    # A full-footprint pack surface gives distant cameras broad readable action;
    # the existing upright motifs supply the element's raised silhouette.
    # Dedicated area sheets read as real ground coverage at zoom 24 (GLM r7-2):
    # flame-area for fire, dark pools for arcane/poison instead of motif repeats.
    surfaces = {
        "fire": ("bb_fire_area", 0), "ice": ("hit_spike", 1),
        "electric": ("elec_impact", 2), "poison": ("bb_dark_area", 3),
        "water": ("splash_ring", 3), "physical": ("cracks", 1),
        "light": ("radial", 1), "blood": ("splash", 0),
        "arcane": ("bb_dark_area", 5), "impact": ("cracks", 1),
        "lava": ("cracks", 0), "shield": ("rune_ring", 4),
        "wind": ("fire_swirl", 4),
    }
    for element, (tex, flow) in surfaces.items():
        rows[element][0]["color"] = "mid" if element in {"ice", "physical", "impact"} else "body"
        rows[element].insert(1, {"layer": "area_surface", "tex": tex,
                                 "flow": flow, "life": rows[element][0]["life"]})
    return rows
