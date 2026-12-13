import sys; sys.path.insert(0, __import__("os").path.dirname(__file__))
from iconlib import *
def M(g, s=1.0, x=0, y=0, a=0): return tr(rot(sc(g, s), a), x, y)
def flame(inner=True):
    g = P(0,-18, 6,-8, 10,-12, 13,-2, 13,6, 7,15, -7,15, -13,6, -13,-3, -7,-9, -4,-4)
    return g.difference(P(0,-1, 4.5,5, 4.5,9.5, 1.5,12, -1.5,12, -4.5,9.5, -4.5,5)) if inner else g
def drop(): return P(0,-17, 10,-2, 10,7, 4,14, -4,14, -10,7, -10,-2)
def flake(arms=6, L=17, w=4.4):
    arm = U(stroke([(0,0),(0,-L)],w), stroke([(-L*0.32,-L*0.88),(0,-L*0.56),(L*0.32,-L*0.88)],w*0.72))
    return U(*[rot(arm, 360/arms*k) for k in range(arms)]).difference(octo(0,0,w*0.55))
def bolt(): return P(4,-18, -10,2, -1,2, -5,18, 11,-4, 2,-4, 8,-18)
def rock(): return P(-15,4,-10,-9,-2,-15,9,-12,16,-2,12,11,-1,16,-12,12)
def crystal(): return P(0,-18, 9,-8, 9,8, 0,18, -9,8, -9,-8).difference(U(stroke([(0,-14),(0,14)],1.6), stroke([(-9,-8),(0,-3),(9,-8)],1.6)))
def shield(): return P(-13,-15, 13,-15, 13,0, 6,12, 0,17, -6,12, -13,0)
def wave(y=0, amp=6, w=4.2):
    return stroke([(-17,y+amp*0.5),(-11,y-amp*0.5),(-5,y+amp*0.5),(1,y-amp*0.5),(7,y+amp*0.5),(13,y-amp*0.5),(17,y-amp*0.17)], w)
def arc_ring(r, w, a0, a1, cx=0, cy=0, n=24):
    pts = [(cx+r*math.cos(math.radians(a0+(a1-a0)*i/n)), cy+r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
    return stroke(pts, w)
def oct_ring(r, w, cx=0, cy=0): return octo(cx,cy,r+w/2).difference(octo(cx,cy,r-w/2))
def beetle():
    body = U(cbox(-8,-6,8,14,5), octo(0,-9,4.6))
    legs = U(*[stroke([(sx*7,y),(sx*13,y+dy)],2.4) for sx in (-1,1) for y,dy in ((-2,-5),(4,0),(10,5))], stroke([(-2,-12),(-6,-17)],2), stroke([(2,-12),(6,-17)],2))
    return U(body, legs).difference(stroke([(0,-4),(0,14)],1.6))
def fist():
    palm = cbox(-12,-6,10,14,4)
    fingers = U(*[cbox(x,-15,x+5.2,-3,2) for x in (-12,-6.4,-0.8,4.8)])
    thumb = cbox(8,-2,15,8,2.5)
    g = U(palm, fingers, thumb)
    return g.difference(U(*[box(x-0.8,-15,x+0.8,-6) for x in (-6.8,-1.2,4.4)]))
def volcano():
    return P(-18,16, -7,-4, -3,-2, 0,-5, 3,-2, 7,-4, 18,16)
def tick_dots(n, y=15, gap=6):
    x0 = -(n-1)*gap/2
    return U(*[octo(x0+i*gap, y, 1.8) for i in range(n)])
def ring_dashes(r, w, n, L, cx=0, cy=0, a0=0):
    return U(*[stroke([(cx+(r)*math.cos(math.radians(a0+360/n*k)), cy+r*math.sin(math.radians(a0+360/n*k))),
                       (cx+(r+L)*math.cos(math.radians(a0+360/n*k)), cy+(r+L)*math.sin(math.radians(a0+360/n*k)))], w) for k in range(n)])
def chevron_up(cx, cy, s, w=2.6): return stroke([(cx-s,cy+s*0.6),(cx,cy-s*0.6),(cx+s,cy+s*0.6)], w)
def cut(g, *c): return g.difference(U(*c))
def halo(g, d=1.6): return g.buffer(d, join_style="mitre")
