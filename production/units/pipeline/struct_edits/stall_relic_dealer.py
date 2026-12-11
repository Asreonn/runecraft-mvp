"""Relic dealer stall (reviews: blank rear, litter; relics small). Rear cloth sign in the purple awning colour with a
gold faceted gem emblem; litter removed (stallkit)."""
from _common import load, finish, drop_floating
from stallkit import rear_sign, specks, join_awning

m = load("stall_relic_dealer")


def gem(p):
    G, GL, GD = "#f2c251", "#fde9ad", "#b9811a"
    for k, (y, h) in enumerate(((22, 2), (20, 4), (18, 6), (16, 5), (14, 4), (12, 3), (10, 1))):
        p(y, y + 1, 35 - h, 36 + h, G if k % 2 else GL)
    p(16, 17, 31, 32, GD)
    p(16, 17, 39, 40, GD)


rear_sign(m, "#7e4fc9", "#523096", gem)
specks(m)
join_awning(m)
drop_floating(m, 8)               # loose platform-edge bits
finish(m, "stall_relic_dealer")
