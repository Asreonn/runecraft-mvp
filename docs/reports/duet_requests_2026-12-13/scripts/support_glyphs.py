"""14 supporter body glyphs (DUET_REQUESTS 15), same language as the attacker icon.ui.tw_* set:
solid 45-degree silhouettes, carved shade, light from the top left. Each glyph draws the body's coverage idea."""
import sys, os, json, math, pathlib
sys.path.insert(0, os.path.dirname(__file__))
from motifs import *
ROOT = pathlib.Path(__file__).resolve().parents[4]
F = ROOT / "tools/asset_factory_2d/icons/ui"
T = json.loads((F / "tw_hunter.json").read_text())

def gem(cx, cy, r):
    return cut(octo(cx, cy, r), stroke([(cx - r * 0.45, cy - r * 0.15), (cx, cy + r * 0.35), (cx + r * 0.45, cy - r * 0.15)], max(1.4, r * 0.22)))

def node(cx, cy, r=3.2): return octo(cx, cy, r)

I = {}
# Core: a cut gem in a close aura ring (small circle coverage, always on)
I["core"] = U(gem(0, 0, 8.2), oct_ring(14.5, 3.2))
# Horizon: a small core under a wide arc and a long horizon line (large radius)
I["horizon"] = U(cut(octo(0, 10, 9), box(-12, 10, 12, 22)), cbox(-19, 10, 19, 15, 1.5), *[rot(stroke([(0, -4), (0, -10)], 3.2), a, (0, 10)) for a in (-50, 0, 50)], stroke([(-12, 19), (12, 19)], 2.4))
# Lodestone (director): a stone at the apex of a cone that it aims
def _sector(r0, r1, a0, a1, cy, n=12):
    o=[(r1*math.cos(math.radians(a0+(a1-a0)*i/n)), cy+r1*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
    inn=[(r0*math.cos(math.radians(a1-(a1-a0)*i/n)), cy+r0*math.sin(math.radians(a1-(a1-a0)*i/n))) for i in range(n+1)]
    return Polygon(o+inn)
I["director"] = U(_sector(9, 15, -125, -55, 10), _sector(17, 23, -122, -58, 10), cbox(-7, 5, 7, 17, 3))
# Pulse: a core with a beat line through it and two pulse arcs
I["pulse"] = U(octo(0, 0, 6.5), *[arc_ring(r, 3.4, a - 40, a + 40) for r in (11.5, 17) for a in (0, 180)])
# Field resonator: a tuning fork whose ring links attacker areas
I["resonator"] = U(stroke([(-6, -17), (-6, 1), (0, 7), (6, 1), (6, -17)], 4.4), stroke([(0, 7), (0, 18)], 4.4), arc_ring(15.5, 3, 155, 205), arc_ring(15.5, 3, -25, 25))
# Ring seal: a thick seal ring, hollow centre (annulus coverage), four seal notches
I["annulus"] = cut(oct_ring(12, 7.2), *[rot(box(-1, -17, 1, -8), 45 + 90 * k, (0, 0)) for k in range(4)])
# Twins: two cut gems side by side, joined by a short bond
I["twins"] = U(gem(-8, 0, 7.2), gem(8, 0, 7.2))
# Accumulator: a vessel filling in three rising steps
I["accumulator"] = U(stroke([(-14, -14), (-14, 15), (14, 15), (14, -14)], 3.2), cbox(-9, 7, -3.5, 11, 1), cbox(-2.75, 1, 2.75, 11, 1), cbox(3.5, -6, 9, 11, 1))
# Crossing: two overlapping circles, the overlap lit
_a, _b = octo(-6, 0, 11), octo(6, 0, 11)
I["crossing"] = U(oct_ring(10, 2.6, -6, 0), oct_ring(10, 2.6, 6, 0), _a.intersection(_b).buffer(-3.2, join_style="mitre"))
# Tracker: a reticle locked on one target
I["tracker"] = U(oct_ring(12, 3), *[rot(stroke([(0, -19), (0, -8)], 3), 90 * k, (0, 0)) for k in range(4)], octo(0, 0, 3.6))
# Weaver: a web of four nodes bound by threads around a centre
_pts = [(-12, -10), (12, -12), (13, 10), (-11, 12)]
I["weaver"] = U(*[stroke([_pts[i], _pts[(i + 1) % 4]], 2.8) for i in range(4)], stroke([_pts[0], _pts[2]], 2.8), stroke([_pts[1], _pts[3]], 2.8), *[node(x, y, 3.8) for x, y in _pts], octo(0.5, 0, 2.8))
# Sacrifice monolith: a tall standing stone with a carved drop
I["sacrifice"] = U(cut(P(-8, 15, -9, -12, -4, -18, 4, -18, 9, -12, 8, 15), P(0, -11, 3.6, -3, 3.6, 1, 0, 4, -3.6, 1, -3.6, -3)), cbox(-14, 13, 14, 18, 1.5))
# Threshold: a gauge bar, the low part filled, a notch line at the threshold
I["threshold"] = U(cut(cbox(-8, -17, 8, 17, 3), cbox(-4.6, -13.6, 4.6, 13.6, 1.5)), cbox(-3, 2.5, 3, 12, 0.8), stroke([(-16, -1), (-11, -1)], 3.2), stroke([(11, -1), (16, -1)], 3.2))
# Constellation: three stars bound in a triangle
_tri = [(0, -15), (14, 11), (-14, 11)]
I["constellation"] = U(*[stroke([_tri[i], _tri[(i + 1) % 3]], 2.6) for i in range(3)], *[star(4, 7, 2.6, x, y, -90) for x, y in _tri])

for name, G in I.items():
    spec = json.loads(json.dumps(T))
    spec["id"] = f"icon.ui.tw_support_{name}"
    path = F / f"tw_support_{name}.json"
    path.write_text(json.dumps(spec, indent=2) + "\n")
    emit(path, G)
print(len(I), "supporter glyphs written")
