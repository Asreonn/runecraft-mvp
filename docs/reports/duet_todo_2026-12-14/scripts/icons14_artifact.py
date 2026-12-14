"""37 rune-family relic icons (Duet 14 Dec, TODO_DUET "37 yeni rün eseri ikonu"), in the round 10 carved 45-degree
language (iconlib: solid silhouette, lit face + carved shade from the top left). Each icon = the family's motif plus
a mark for what the relic changes: power = impact burst, range = long arrow, speed = motion strokes,
wider = rings/arcs, duration = hourglass. Emits factory specs into tools/asset_factory_2d/icons/sigil/artifact/."""
import json, math, pathlib, sys
from motifs import *
from shapely.affinity import scale as _scxy

REPO = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parents[4]
F = REPO / "tools/asset_factory_2d/icons/sigil/artifact"
I = {}

# ---- shared marks (small, set in a corner so the motif keeps the body of the icon)
def burst(cx, cy, r):                       # power: a four-point impact star with a small hole
    return star(4, r, r * 0.34, cx, cy, a0=-90)
def far_arrow(y=15, x0=-17, x1=17, w=2.6):  # range: a long shaft with a head
    return U(stroke([(x0, y), (x1 - 4, y)], w), P(x1 - 6, y - 4.2, x1 + 0.5, y, x1 - 6, y + 4.2))
def speed(cx, cy, n=3, L=7, gap=4.2, w=2.2):   # speed: motion strokes trailing to the left
    return U(*[stroke([(cx - L + (i % 2) * 2, cy + (i - (n - 1) / 2) * gap), (cx, cy + (i - (n - 1) / 2) * gap)], w) for i in range(n)])
def widen(cx, cy, r0, w=2.2):               # wider: two outward arcs either side
    return U(arc_ring(r0, w, 150, 210, cx, cy), arc_ring(r0 + 5, w, 145, 215, cx, cy),
             arc_ring(r0, w, -30, 30, cx, cy), arc_ring(r0 + 5, w, -35, 35, cx, cy))
def hourglass(cx, cy, s=1.0):               # duration
    g = U(cbox(-6, -9, 6, -7, 0.6), cbox(-6, 7, 6, 9, 0.6), P(-5, -7, 5, -7, 1, 0, 5, 7, -5, 7, -1, 0))
    g = g.difference(P(-3, -5.6, 3, -5.6, 0.4, -1.4, -0.4, -1.4))
    return M(g, s, cx, cy)

shard = P(0, -18, 6, -6, 4, 14, 0, 18, -4, 14, -6, -6)
sun = lambda cx, cy, r: U(octo(cx, cy, r), *[rot(stroke([(cx, cy - r - 2.2), (cx, cy - r - 6)], 2.4), 45 * k, (cx, cy)) for k in range(8)])
eye = lambda s=1.0: M(P(-15, 0, -7, -7, 7, -7, 15, 0, 7, 7, -7, 7).difference(octo(0, 0, 4.2)).union(octo(0, 0, 2)), s)
person = U(octo(0, -6, 3.6), cbox(-5, -1, 5, 10, 3))
bee_small = lambda cx, cy, s: M(U(_scxy(octo(0, 2, 5), 1, 1.3, origin=(0, 2)), octo(0, -6, 2.8),
                                 P(-4, -2, -11, -7, -10, 0, -4, 1), P(4, -2, 11, -7, 10, 0, 4, 1)).difference(box(-6, 2, 6, 3.4)), s, cx, cy)
gust = lambda y, x0, x1, curl=4, w=2.8: U(stroke([(x0, y), (x1 + 0.3, y)], w), arc_ring(abs(curl), w, 90, -150, x1, y - abs(curl)) if curl > 0 else arc_ring(-curl, w, -90, 150, x1, y - curl))
honey = lambda cx, cy, r: Polygon([(cx + r * math.cos(math.radians(30 + 60 * k)), cy + r * math.sin(math.radians(30 + 60 * k))) for k in range(6)])
ground = cbox(-17, 12, 17, 17, 1.8)
crater = cbox(-17, 6, 17, 16, 2).difference(P(-10, 6, 10, 6, 6, 11.5, -6, 11.5))
heart = P(0, 16, -15, 1, -16, -7, -11, -13, -5, -13, 0, -7, 5, -13, 11, -13, 16, -7, 15, 1)
cloud = U(octo(-7, -5, 6.5), octo(3, -9, 8.5), cbox(-16, -5, 16, 3, 3))
mana_gem = P(0, -16, 10, -4, 0, 16, -10, -4).difference(U(stroke([(-10, -4), (10, -4)], 1.6), stroke([(0, -16), (0, 16)], 1.4)))

# ---- ice
blade = P(0, -19, 7, -9, 6, 10, 0, 16, -6, 10, -7, -9)
I["v3_glacier_edge"] = U(rot(cut(blade, stroke([(0, -15), (0, 12)], 1.6), stroke([(-7, -9), (0, -5), (7, -9)], 1.4)), 30, (0, 0)), burst(-11, -11, 6.5))
# ---- water
I["v3_tide_caller"] = U(wave(2, 6, 3.8), wave(10, 6, 3.8).intersection(box(-17, 0, 17, 20)), widen(0, -8, 6, 2.2).intersection(box(-20, -20, 20, 0)))
I["v3_deep_current"] = U(cut(M(drop(), 0.7, -4, 0), oct_ring(4, 1.6, -4, 4)), burst(10, -10, 7.5), wave(15, 3, 2.6).intersection(box(-20, 12, 20, 20)))
I["v3_spring_rain"] = U(M(cloud, 0.95, 0, -4), *[stroke([(x, y), (x - 2.5, y + 5)], 2.4) for x, y in ((-9, 7), (-1, 9), (7, 7), (-5, 13), (3, 14))])
# ---- stone
I["v3_granite_fist"] = U(M(fist(), 0.86, 2, 3), burst(-12, -12, 6.5))
I["v3_quarry"] = U(M(rock(), 0.6, 0, 7), M(rock(), 0.22, -13, -2, 30), M(rock(), 0.18, 13, -4, -20), M(rock(), 0.16, 9, -13), widen(0, 7, 13, 2).intersection(box(-20, -20, 20, 20)))
I["v3_slingstone"] = U(stroke([(-16, -10), (-6, 6), (6, 6), (16, -10)], 2.4), cbox(-8, 3, 8, 9, 2.5), octo(0, -4, 5.2), far_arrow(15))
I["v3_shattered_armor"] = U(shield().intersection(P(-20, -20, 1, -20, -3, -2, 2, 6, -2, 20, -20, 20)).buffer(0),
                            tr(shield().difference(P(-20, -20, 1, -20, -3, -2, 2, 6, -2, 20, -20, 20)), 4, 2),
                            hourglass(13, -12, 0.7).difference(box(-30, -30, 30, -21)))
I["v3_shattered_armor"] = U(tr(shield().intersection(P(-20, -20, 1, -20, -3, -2, 2, 6, -2, 20, -20, 20)).buffer(0), -3, 1),
                            tr(shield().difference(P(-20, -20, 1, -20, -3, -2, 2, 6, -2, 20, -20, 20)), 1, 3), hourglass(13.5, -11, 0.66))
# ---- light
I["v3_sunstone"] = U(cut(octo(0, 0, 9), oct_ring(5, 1.4)), *[rot(stroke([(0, -11.5), (0, -17)], 2.6), 45 * k) for k in range(8)])
I["v3_long_ray"] = U(sun(-10, -9, 5), stroke([(-4, -3), (13, 14)], 3.4), P(17, 18, 8, 15, 15, 8))
I["v3_glare"] = U(eye(0.95), *[rot(stroke([(0, -10.5), (0, -16)], 2.4), a) for a in (-50, -25, 0, 25, 50)], hourglass(13, 13, 0.58))
I["v3_glare"] = U(eye(0.9).intersection(box(-20, -12, 20, 12)), *[rot(stroke([(0, -10), (0, -16)], 2.4), a) for a in (-50, 0, 50)], hourglass(13, 12, 0.6))
I["v3_dawn_prayer"] = U(octo(0, 8, 9).intersection(box(-20, -20, 20, 8)), cbox(-17, 10, 17, 14, 1.4),
                        *[rot(stroke([(0, -3.5), (0, -8)], 2.4), a, (0, 8)) for a in (-60, -30, 0, 30, 60)], speed(-6, -14, 2, 7, 4))
I["v3_dawn_prayer"] = U(octo(0, 8, 8.5).intersection(box(-20, -20, 20, 8)), cbox(-17, 10, 17, 14, 1.4),
                        *[rot(stroke([(0, -11.5), (0, -16.5)], 2.4), a, (0, 8)) for a in (-62, -31, 0, 31, 62)], speed(-8, 17, 1, 9, 4, 2.2))
# ---- blood
I["v3_open_vein"] = U(cut(M(drop(), 0.82, -3, 1), stroke([(-12, -2), (6, 6)], 1.8)), hourglass(12, -11, 0.66))
link = lambda cx, cy, a: rot(cut(cbox(cx - 9, cy - 4.5, cx + 9, cy + 4.5, 4.4), cbox(cx - 5.5, cy - 1.5, cx + 5.5, cy + 1.5, 1.4)), a, (cx, cy))
I["v3_blood_pact"] = U(link(-5, -6, 30), link(5, -6, -30).difference(halo(link(-5, -6, 30).intersection(box(-20, -20, 0, -6)), 1.4)),
                       M(drop(), 0.42, 0, 9), speed(-9, 12, 3, 6, 4, 2))
# ---- meteor
def met(s, x, y): return U(octo(x, y, 6 * s), stroke([(x - 4 * s, y - 4 * s), (x - 15 * s, y - 15 * s)], 3.6 * s), stroke([(x - 1 * s, y - 7 * s), (x - 9 * s, y - 15 * s)], 2 * s))
I["v3_heavy_star"] = U(met(1.25, 4, 3), cbox(-12, 13, 16, 17, 1.4), burst(13, -11, 6))
I["v3_crater"] = U(crater, octo(0, -4, 4.5), stroke([(-3, -7), (-10, -14)], 3), widen(0, 8, 13, 2.2).intersection(box(-20, -6, 20, 20)))
I["v3_far_sky"] = U(met(0.62, 8, -8), star(4, 3.6, 1.3, -11, -12), far_arrow(13))
I["v3_ember_fall"] = U(ground, M(flame(False), 0.36, -6, 5), *[octo(x, y, r) for x, y, r in ((4, -10, 2.2), (10, -2, 1.8), (-12, -11, 1.6))],
                       *[stroke([(x, y), (x - 4, y - 4)], 1.6) for x, y in ((4, -10), (10, -2), (-12, -11))], hourglass(12, 6, 0.55))
# ---- volcano
I["v3_magma_heart"] = U(cut(heart, M(flame(False), 0.32, 0, 1)), burst(-12, -13, 5.5))
I["v3_magma_heart"] = U(cut(M(heart, 0.9, 1, 2), M(flame(False), 0.3, 1, 3)), burst(-12, -12, 5.5))
I["v3_wide_caldera"] = U(volcano().intersection(box(-20, -6, 20, 12)), cbox(-17, 12, 17, 16, 1.6),
                         arc_ring(5, 2.2, 200, 340, 0, -6), arc_ring(10, 2.2, 205, 335, 0, -6))
I["v3_restless_peak"] = U(volcano().intersection(box(-20, -6, 20, 16)), octo(-2, -11, 3), octo(5, -15, 2.4), speed(-9, -12, 2, 6, 4, 2))
I["v3_scorch"] = U(M(flame(False), 0.55, 0, -2), *[octo(x, y, 2) for x, y in ((-13, 8), (13, 8), (-9, 14), (9, 14))], widen(0, 4, 14, 2).intersection(box(-20, -20, 20, 4)))
I["v3_scorch"] = U(M(flame(False), 0.52, 0, -3), *[octo(x, y, r) for x, y, r in ((-12, 9, 2.2), (12, 9, 2.2), (-6, 15, 1.8), (6, 15, 1.8), (0, 16, 1.6))],
                   arc_ring(17, 2.2, 160, 200), arc_ring(17, 2.2, -20, 20))
# ---- golem
golem = cut(U(cbox(-11, -13, 11, 6, 4), cbox(-15, 2, 15, 15, 3)), cbox(-7, -7, -2, -3, 1), cbox(2, -7, 7, -3, 1), box(-5, 3, 5, 5))
I["v3_bedrock"] = U(M(golem, 0.82, -2, -2), cbox(-17, 14, 17, 18, 1.4), burst(12, -12, 6))
I["v3_quake_line"] = U(cut(cbox(-17, 6, 17, 16, 2), stroke([(-17, 9), (-8, 12), (-2, 8), (6, 13), (17, 10)], 1.8)),
                       arc_ring(6, 2.4, 200, 340, 0, 4), arc_ring(11, 2.4, 205, 335, 0, 4), arc_ring(16, 2.4, 210, 330, 0, 4))
I["v3_tireless"] = U(M(fist(), 0.72, 5, 2), speed(-6, 2, 3, 9, 5, 2.4))
# ---- hive
I["v3_stinger"] = U(P(-3, -15, 3, -15, 4, 3, 0, 18, -4, 3), M(bee_small(0, 0, 1), 0.7, -10, -9), burst(11, -10, 5.5)).difference(halo(P(-3, -15, 3, -15, 4, 3, 0, 18, -4, 3).intersection(box(-20, -20, 20, -15.5)), 0.1))
I["v3_stinger"] = U(P(-3.5, -14, 3.5, -14, 4.5, 2, 0, 18, -4.5, 2).difference(box(-5, -6, 5, -4.4)), bee_small(-10, -9, 0.75), burst(11, -10, 5.5))
I["v3_swarm_sky"] = U(bee_small(-9, -7, 0.65), bee_small(4, -11, 0.55), bee_small(10, 0, 0.6), far_arrow(14))
I["v3_busy_hive"] = U(*[cut(honey(x, y, 6), honey(x, y, 3.2)) for x, y in ((-5.4, -4), (5.4, -4), (0, 5.4))], speed(-9, 13, 3, 7, 3.6, 2))
I["v3_busy_hive"] = U(*[cut(honey(x, y, 6.2), honey(x, y, 3.2)) for x, y in ((-2, -9), (8.8, -9), (3.4, 0.4))], speed(-6, 2, 3, 9, 4.6, 2.2))
# ---- mana
I["v3_crystal_lens"] = U(cut(mana_gem, octo(0, -2, 0.1)), oct_ring(17, 2.2).intersection(box(-20, -20, -10, 20)), oct_ring(17, 2.2).intersection(box(10, -20, 20, 20)), burst(12, -12, 5))
I["v3_crystal_lens"] = U(M(mana_gem, 0.86, -2, 2), burst(11, -11, 6.5))
I["v3_deep_mark"] = U(cut(oct_ring(10, 3, -3, 2), stroke([(-3, -8), (-3, 12)], 0.1)), stroke([(-3, -4), (-3, 8)], 2.6), stroke([(-3, -1), (2, -5)], 2.2), stroke([(-3, 4), (-8, 0)], 2.2), hourglass(12, -11, 0.62))
from shapely.geometry import Point
sickle = U(Point(2, -2).buffer(13, 32).difference(Point(6, 1).buffer(11.5, 32)).intersection(box(-20, -20, 20, 1)).buffer(0), stroke([(-9, 0), (-14, 16)], 3.4))
I["v3_long_harvest"] = U(sickle, M(mana_gem, 0.32, 3, 8), hourglass(13, 11, 0.58))
I["v3_mana_spring"] = U(M(mana_gem, 0.62, 0, 0), cbox(-12, 14, 12, 17, 1.2), *[octo(x, y, 1.7) for x, y in ((-9, -11), (9, -13), (-12, 0), (12, 2))], speed(-9, -16, 1, 6, 4, 2))
I["v3_mana_spring"] = U(M(mana_gem, 0.62, 0, 1), arc_ring(9, 2.4, 20, 160, 0, 6), cbox(-14, 15, 14, 18, 1.2), speed(-9, -13, 2, 7, 4.2, 2.2))
I["v3_wide_sight"] = U(eye(0.9), arc_ring(16, 2.4, 150, 210), arc_ring(16, 2.4, -30, 30), M(mana_gem, 0.22, 0, -13))
# ---- wind
I["v3_gale"] = U(gust(-8, -17, 6, 4.5, 3), gust(1, -14, 10, 4, 3), gust(10, -17, 2, 3.5, 2.6), burst(13, 12, 5.5))
I["v3_gale"] = U(gust(-4, -17, 4, 4, 3), gust(6, -13, 9, 3.5, 3), gust(14, -17, -1, 3, 2.6).difference(box(-30, 17.5, 30, 30)), burst(12, -13, 5.5))
I["v3_high_wind"] = U(gust(-2, -17, 3, 4, 3), gust(7, -14, 8, 3.5, 2.6), far_arrow(15, -17, 17, 2.4), chevron_up(11, -12, 4.5, 2.6))
I["v3_high_wind"] = U(gust(-2, -17, 3, 4, 3), gust(6, -14, 8, 3.2, 2.6), far_arrow(15, -17, 17, 2.4))
spiral = U(arc_ring(4, 2.6, 0, 300), arc_ring(9, 2.6, 60, 330), arc_ring(14, 2.6, 120, 350))
I["v3_eye_of_storm"] = U(spiral, octo(0, 0, 1.8), widen(0, 0, 16.5, 2).intersection(box(-20, -6, 20, 6)).difference(octo(0, 0, 16)))
I["v3_eye_of_storm"] = U(arc_ring(5, 2.6, 0, 300), arc_ring(10, 2.6, 50, 340), arc_ring(15, 2.6, 110, 360), octo(0, 0, 1.8))
arrowhead = P(4, -7, 15, 0, 4, 7, 7, 0)
I["v3_tailwind"] = U(arrowhead, gust(-6, -17, 0, 3.5, 2.6), gust(6, -17, 0, -3.5, 2.6).intersection(box(-20, -20, 20, 20)), stroke([(-8, 0), (5, 0)], 2.8))
I["v3_tailwind"] = U(arrowhead, stroke([(-6, 0), (6, 0)], 2.8), stroke([(-17, -6), (-2, -6)], 2.4), stroke([(-14, 6), (-2, 6)], 2.4), stroke([(-17, 12), (-8, 12)], 2), stroke([(-12, -12), (-4, -12)], 2))

IDS = "glacier_edge tide_caller deep_current spring_rain granite_fist quarry slingstone shattered_armor sunstone long_ray glare dawn_prayer open_vein blood_pact heavy_star crater far_sky ember_fall magma_heart wide_caldera restless_peak scorch bedrock quake_line tireless stinger swarm_sky busy_hive crystal_lens deep_mark long_harvest mana_spring wide_sight gale high_wind eye_of_storm tailwind".split()
assert sorted("v3_" + i for i in IDS) == sorted(I), set(I) ^ {"v3_" + i for i in IDS}

if __name__ == "__main__":
    tpl = json.loads((F / "v3_steam.json").read_text())
    for k, G in I.items():
        spec = json.loads(json.dumps(tpl))
        spec["id"] = f"icon.sigil.artifact.{k}"
        spec["layers"] = layers(G)
        (F / f"{k}.json").write_text(json.dumps(spec, indent=2) + "\n")
    print(len(I))
