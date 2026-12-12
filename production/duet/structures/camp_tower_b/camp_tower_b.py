"""camp_tower_b - war-camp watchtower variant b (taller, signal drum). Footprint 32x32 voxels = 4x4 m, voxel 0.125 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, ROOT); sys.path.insert(0, os.path.join(ROOT, "camp_tower_b"))
import voxlib as V, towerlib
g = towerlib.build("b")
body = V.grid_to_object(g, "camp_tower_b")
V.finish("camp_tower_b", [body], HERE)
