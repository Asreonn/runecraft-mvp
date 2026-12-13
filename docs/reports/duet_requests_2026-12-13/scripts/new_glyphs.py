"""New 48 px carved-shade glyphs for the 13 Dec playtest list (TODO_DUET.md): one castle-letter glyph per letter
source (data/events_v1.json groups), the camp-exit and path-marker glyphs and the end-run glyph."""
import sys, os, json, math, pathlib
sys.path.insert(0, os.path.dirname(__file__))
from motifs import *
ROOT = pathlib.Path(__file__).resolve().parents[4]
F = ROOT / "tools/asset_factory_2d/icons/ui"
T = json.loads((F / "tw_hunter.json").read_text())
I = {}
# city: three roofs of a town, the middle one a tower
I["letter_city"] = U(cut(U(cbox(-17, -2, -7, 15, 1), P(-18, -2, -12, -9, -6, -2)), box(-13.5, 7, -10.5, 15)),
                     cut(U(cbox(-5, -10, 5, 15, 1), P(-6.5, -10, 0, -19, 6.5, -10)), box(-1.6, 6, 1.6, 15), box(-1.6, -6, 1.6, -2)),
                     cut(U(cbox(7, 1, 17, 15, 1), P(6, 1, 12, -6, 18, 1)), box(10.5, 8, 13.5, 15)))
# trade: a coin stack and a single coin
I["letter_trade"] = U(*[cbox(-16, 10 - 6 * k, 2, 14 - 6 * k, 1.6) for k in range(4)], cut(octo(10, -3, 8), octo(10, -3, 4.6).difference(octo(10, -3, 3))))
# military: crossed swords
_sw = U(stroke([(0, -18), (0, 9)], 3.6), P(-1.8, -18, 0, -21, 1.8, -18), cbox(-6, 9, 6, 12, 1), stroke([(0, 12), (0, 18)], 3))
I["letter_military"] = U(rot(_sw, 40, (0, 0)), rot(_sw, -40, (0, 0)))
# rune: a standing rune stone with a carved stave
I["letter_rune"] = cut(P(-11, 17, -13, -8, -6, -18, 6, -18, 13, -8, 11, 17), stroke([(0, -11), (0, 11)], 2.6), stroke([(-5.5, -6), (0, -1), (5.5, -6)], 2.4), stroke([(-5, 6), (0, 1), (5, 6)], 2.4))
# temple: pediment on four columns, a step below
I["letter_temple"] = U(P(-18, -8, 0, -19, 18, -8), cbox(-16, -8, 16, -4.5, 0.5), *[box(x, -3, x + 3.6, 11) for x in (-14, -6, 2.4, 10.4)], cbox(-18, 12, 18, 16, 1))
# mine: pickaxe over a rock
I["letter_mine"] = U(P(-16, 16, -12, 6, -2, 3, 8, 7, 13, 16), rot(U(stroke([(0, -10), (0, 14)], 3.4), P(-15, -11, -6, -16, 0, -17, 6, -16, 15, -11, 6, -12.6, 0, -13, -6, -12.6)), 35, (0, -2)))
# blood: a drop with a carved fang mark
I["letter_blood"] = cut(drop(), P(-4, -3, 4, -3, 0, 6), P(-1.2, 8, 1.2, 8, 0, 11))
# merchants: a market awning over a stall
I["letter_merchants"] = U(cut(P(-15, -17, 15, -17, 19, -6, -19, -6), *[stroke([(x, -16), (x * 1.27, -6)], 1.6) for x in (-7.5, 0, 7.5)]),
                          *[octo(x, -5, 2.6) for x in (-14.25, -4.75, 4.75, 14.25)],
                          box(-15, -3, -12, 16), box(12, -3, 15, 16), cbox(-17, 5, 17, 9.5, 1), cbox(-8, 0.5, -2, 5, 1), octo(4, 2.6, 2.4))
# camp exit: a camp gate with an arrow coming out of it
I["camp_exit"] = U(cut(U(cbox(-17, -10, -1, 16, 1), P(-18, -10, -9, -19, 0, -10)), cbox(-13, 2, -5, 16, 3)),
                   stroke([(1, 7), (13, 7)], 4.4), P(10, 0, 19, 7, 10, 14))
# path marker: two stacked chevrons pointing along the road
I["path_marker"] = U(stroke([(-12, 2), (0, -10), (12, 2)], 5.2), stroke([(-12, 14), (0, 2), (12, 14)], 5.2))
# end run: a lowered banner on a broken pole
I["end_run"] = U(stroke([(-12, -18), (-12, 18)], 3.6), cut(P(-10, -16, 15, -16, 9, -8, 15, 0, -10, 0), stroke([(-4, -12), (8, -4)], 1.8)), cbox(-17, 15, -7, 19, 1))
for name, G in I.items():
    spec = json.loads(json.dumps(T)); spec["id"] = f"icon.ui.{name}"
    path = F / f"{name}.json"; path.write_text(json.dumps(spec, indent=2) + "\n"); emit(path, G)
print(len(I), "glyphs written")
