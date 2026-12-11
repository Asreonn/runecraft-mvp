"""Gambler stall (reviews: blank rear, litter, chance-game cues only on the roof). Rear cloth sign in the red awning
colour with a big white die (five dark pips); litter removed (stallkit)."""
from _common import load, finish, drop_floating
from stallkit import rear_sign, specks, join_awning

m = load("stall_gambler")


def die(p):
    W, P = "#f5f0e4", "#2a2430"
    p(10, 24, 29, 42, W)
    for (y, z) in ((12, 31), (12, 39), (16, 35), (20, 31), (20, 39)):
        p(y, y + 1, z, z + 1, P)


rear_sign(m, "#c21f2a", "#82131c", die)
specks(m)
join_awning(m)
drop_floating(m, 8)               # loose platform-edge bits
finish(m, "stall_gambler")
