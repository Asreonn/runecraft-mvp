"""Temple edits after the free-model reviews (approved temple kept; braziers stay EMPTY, the flames come later as VFX).

- Lit doorway: the slate back panel of the door recess (x31, y13..42, z34..53) becomes a warm amber glow, framed by a
  2-voxel gold door frame on the cella front (x22).
- Braziers (x0..10, z1..12 and z75..86, top y13): a raised 2-voxel stone rim y14..17 with a gold lip around a dark
  empty bowl, so they read as bowls instead of crates.
- Gable emblem: the irregular gold splat on the front gable becomes a compact round gold sun with a blue gem, and the
  same emblem goes on the back gable (both reviewers: one-sided, splat)."""
from _common import load, finish

m = load("castle5_temple")
GOLD, GOLD_D, BLUE, AMBER, AMBER_L, AMBER_D = "#e9b949", "#bf851a", "#3e7cc9", "#ffc75a", "#ffe39a", "#e8973a"
STONE, STONE_L, CHAR, CREAM = "#6e737d", "#aeb3bb", "#33313b", "#d2c5a8"

# --- lit doorway
for y in range(13, 43):
    for z in range(34, 54):
        edge = min(z - 34, 53 - z, 42 - y)
        col = AMBER_D if edge < 2 else (AMBER if edge < 5 else AMBER_L)
        m.box(31, 31, y, y, z, z, col)
for x in range(23, 31):                                     # glow spills onto the recess sides and floor
    t = (x - 23) / 7.0
    for z in (33, 54):
        for y in range(13, 43):
            if m.color(x, y, z) is not None:
                m.box(x, x, y, y, z, z, AMBER if t > 0.5 else AMBER_D)
    for z in range(34, 54):
        if m.color(x, 12, z) is not None:
            m.box(x, x, 12, 12, z, z, AMBER_L if t > 0.5 else AMBER)
for z in (32, 33, 54, 55):
    m.box(22, 22, 13, 44, z, z, GOLD)
m.box(22, 22, 43, 44, 32, 55, GOLD)

# --- braziers: empty bowls
for z0, z1 in ((1, 12), (75, 86)):
    m.box(0, 10, 14, 17, z0, z1, STONE_L)
    m.carve(2, 8, 14, 17, z0 + 2, z1 - 2)
    m.box(2, 8, 13, 13, z0 + 2, z1 - 2, CHAR)
    m.box(0, 10, 17, 17, z0, z1, GOLD)
    m.carve(2, 8, 17, 17, z0 + 2, z1 - 2)
    m.box(0, 10, 14, 14, z0, z1, STONE)
    m.carve(2, 8, 14, 14, z0 + 2, z1 - 2)

# --- gable emblems
shape = {(y, z) for y in range(56, 75) for z in range(30, 58) if m.color(81, y, z) is not None}
m.carve(4, 7, 57, 72, 36, 51)
for (y, z) in shape:
    if 57 <= y <= 72 and 36 <= z <= 51:
        m.box(7, 7, y, y, z, z, CREAM)
cy, cz = 63.0, 43.5
for xf, xb in ((5, 6), (82, 83)):
    face = 7 if xf == 5 else 81
    for y in range(57, 71):
        for z in range(37, 51):
            d = ((y + 0.5 - cy - 0.5) ** 2 + (z + 0.5 - cz - 0.5) ** 2) ** 0.5
            if d <= 4.6 and m.color(face, y, z) is not None:
                col = BLUE if d <= 1.8 else (GOLD if d <= 3.6 else GOLD_D)
                m.box(xf, xb, y, y, z, z, col)
finish(m, "castle5_temple")
