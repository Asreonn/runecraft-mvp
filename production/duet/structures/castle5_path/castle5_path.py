"""castle5_path - pale cream flagstone paving tile, flat. Footprint 8x8 voxels = 1x1 m, 1 voxel (12.5 cm) thick.
Stones are flush; joints are only a darker colour on the left/front edges, so tiles placed side by
side give even joints and a level surface. Pivot is at the TOP surface centre, so the slab sits one
voxel into whatever it is placed on: put the pivot on the grass plane minus one voxel and it fills the
recessed 2 m path of the ground tiles (two paving tiles across), flush with the path surface."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(8, 8, 1)
g.box(0, 0, 0, 8, 8, 1, "cream_dark")
STONES = [  # x0, y0, x1, y1, material
    (1, 1, 4, 4, "cream_c"), (5, 1, 8, 4, "cream"),
    (1, 5, 3, 8, "cream"), (4, 5, 8, 8, "cream_b"),
]
for x0, y0, x1, y1, m in STONES:
    g.box(x0, y0, 0, x1, y1, 1, m)
body = V.grid_to_object(g, "castle5_path", pivot_xy=(4, 4, 1))
V.finish("castle5_path", [body], HERE, render=False)       # GLB keeps the top-surface pivot
body.location.z = V.VOXEL                                     # lift only for the preview render
V.render_iso(os.path.join(HERE, "castle5_path.png"), [body])
