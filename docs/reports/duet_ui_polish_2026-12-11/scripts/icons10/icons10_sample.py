import sys; sys.path.insert(0, "/home/claude/work")
from iconlib import *
F = "/home/claude/runecraft-mvp/tools/asset_factory_2d/icons/"
I = {}
# ---- UI ----
def gear():
    pts = []
    for k in range(8):
        a = 45*k
        for da, r in ((-15, 13), (-8.5, 18), (8.5, 18), (15, 13)):
            t = math.radians(a+da); pts.append((r*math.cos(t), r*math.sin(t)))
    return Polygon(pts).difference(octo(0, 0, 5.5))
I["ui/gear"] = gear()
I["ui/lock"] = U(stroke([(-6.5,-2),(-6.5,-9),(-3,-13),(3,-13),(6.5,-9),(6.5,-2)],4.6), cbox(-12.5,-3,12.5,17,4)).difference(U(octo(0,4.5,3.2), box(-1.5,5,1.5,11.5)))
I["ui/mana"] = P(0,-18, 11,-3, 11,7, 5,15, -5,15, -11,7, -11,-3).difference(stroke([(-5.5,8),(-5.5,0),(-2,-5)],2.2))
I["ui/play"] = P(-11,-15, -7,-17.5, 14,-3, 14,3, -7,17.5, -11,15)
I["ui/pause"] = U(cbox(-12,-15,-3.5,15,3), cbox(3.5,-15,12,15,3))
I["ui/cross"] = U(stroke([(-12,-12),(12,12)],8), stroke([(12,-12),(-12,12)],8))
I["ui/check"] = stroke([(-14,1),(-5,10),(14,-9)],8)
I["ui/plus"] = U(stroke([(-15,0),(15,0)],8), stroke([(0,-15),(0,15)],8))
I["ui/warn"] = P(-3,-17,3,-17,18,13,15,16.5,-15,16.5,-18,13).difference(U(cbox(-2.3,-8,2.3,5,1.2), octo(0,10.2,2.6)))
I["ui/skull"] = U(octo(0,-3,14), cbox(-8,6,8,17,3)).difference(U(cbox(-10,-6,-2.5,2,2.2), cbox(2.5,-6,10,2,2.2), P(0,3.5,-2.5,8,2.5,8), box(-4.6,12,-2.9,17.5), box(-0.85,12,0.85,17.5), box(2.9,12,4.6,17.5)))
I["ui/gem"] = P(-8,-14,8,-14,16,-5,0,17,-16,-5).difference(U(stroke([(-17,-5),(17,-5)],1.8), stroke([(-6,-5),(0,13)],1.6), stroke([(6,-5),(0,13)],1.6), stroke([(-3.5,-15),(-6,-5)],1.6), stroke([(3.5,-15),(6,-5)],1.6)))
I["ui/crown"] = U(P(-16,-7, -9,0, 0,-12, 9,0, 16,-7, 13,10, -13,10), octo(-16,-9.5,2.6), octo(0,-14.5,2.8), octo(16,-9.5,2.6), cbox(-13,12,13,17,1.6)).difference(octo(0,3,2.6))
I["ui/eye_on"] = P(-18,0,-9,-9,9,-9,18,0,9,9,-9,9).difference(octo(0,0,6.6).difference(octo(0,0,3.4)))
# ---- abilities ----
A = "sigil/ability/"
I[A+"fire_hit"] = P(0,-18, 6,-8, 10,-12, 13,-2, 13,6, 7,15, -7,15, -13,6, -13,-3, -7,-9, -4,-4).difference(P(0,-1, 4.5,5, 4.5,9.5, 1.5,12, -1.5,12, -4.5,9.5, -4.5,5))
def flake():
    arm = U(stroke([(0,0),(0,-17)],4.4), stroke([(-5.5,-15),(0,-9.5),(5.5,-15)],3.2))
    return U(*[rot(arm, 60*k) for k in range(6)]).difference(octo(0,0,2.4))
I[A+"freeze"] = flake()
def chain():
    link = cbox(-10,-6.5,10,6.5,4.5).difference(cbox(-5.6,-2.2,5.6,2.2,1.5))
    a, b = tr(link,-5.5,0), tr(link,5.5,0)
    ga = a.buffer(1.5, join_style="mitre").difference(a)
    gb = b.buffer(1.5, join_style="mitre").difference(b)
    top, bot = box(-20,-20,20,0), box(-20,0,20,20)
    return U(a.difference(gb.intersection(top)), b.difference(ga.intersection(bot)))
I[A+"chain"] = rot(chain(), -45)
I[A+"meteor_strike"] = U(octo(5,5,9.5), stroke([(-17,-9),(-5,3)],3.2), stroke([(-11,-16),(0,-5)],3.8), stroke([(-4,-18),(3,-11)],2.6)).difference(U(octo(8,2,2.3), octo(2.5,8.5,1.7)))
I[A+"poison_tick"] = P(0,-17, 10,-2, 10,7, 4,14, -4,14, -10,7, -10,-2).difference(U(octo(-3,4,3), octo(4,-1,2), octo(3,8.5,1.6)))
I[A+"stone_hit"] = P(-15,4,-10,-9,-2,-15,9,-12,16,-2,12,11,-1,16,-12,12).difference(stroke([(-2,-15),(1,-5),(-3,2),(2,9)],1.8))
I[A+"wind_hit"] = U(stroke([(-17,-6),(8,-6),(12,-10),(12,-13),(9,-16),(6,-14)],3.4), stroke([(-12,1.5),(16,1.5)],3.4), stroke([(-17,9),(4,9),(8,13),(6,16)],3.4))
I[A+"light_beam"] = U(P(0,-18,3.5,-3.5,18,0,3.5,3.5,0,18,-3.5,3.5,-18,0,-3.5,-3.5), rot(sc(P(0,-18,3.5,-3.5,18,0,3.5,3.5,0,18,-3.5,3.5,-18,0,-3.5,-3.5),0.55),45)).difference(octo(0,0,2.4))
I[A+"water_hit"] = U(stroke([(-17,-4),(-11,-10),(-5,-4),(1,-10),(7,-4),(13,-10),(17,-6)],4.2), stroke([(-17,7),(-11,1),(-5,7),(1,1),(7,7),(13,1),(17,5)],4.2))
I[A+"electric_hit"] = P(4,-18, -10,2, -1,2, -5,18, 11,-4, 2,-4, 8,-18)
# ---- artifacts ----
R = "sigil/artifact/"
I[R+"v3_heavy_hammer"] = rot(tr(U(cbox(-12,-7,12,7,2.5).difference(U(box(-6,-4.5,-4.4,4.5), box(4.4,-4.5,6,4.5))), cbox(-2.3,8.5,2.3,24,1.5)), 0, -5), -45)
def shoot(cx, cy, r):
    return U(star(4, r, r*0.36, cx, cy), stroke([(cx+r*0.5, cy-r*0.5), (cx+r*1.6, cy-r*1.6)], r*0.55))
I[R+"v3_star_rain"] = U(shoot(-6,6,11), shoot(8,-6,6.5), shoot(13,10,4.5))
def storm():
    cloud = U(octo(-7,-5,6.5), octo(3,-9,8.5), cbox(-16,-5,16,3,3))
    bolt = P(2,1, -6,11, -1,11, -4,19, 8,7, 3,7, 6,1)
    return U(cloud.difference(bolt.buffer(1.6, join_style="mitre")), bolt)
I[R+"v3_storm_cloud"] = storm()
I[R+"v3_blood_moon"] = U(octo(0,0,16).difference(octo(7,-4,12.5)), star(4,5,1.6,9,6))
for k, G in I.items(): emit(F + k + ".json", G)
print(len(I))
