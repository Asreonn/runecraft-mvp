"""camp_gate_b - enemy war-camp gate (variant b). Footprint 48x24 voxels = 6x3 m, voxel 0.125 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, ROOT); sys.path.insert(0, os.path.join(ROOT, "camp_gate"))
import voxlib as V, gatelib
g = gatelib.build("b")
body = V.grid_to_object(g, "camp_gate_b")
V.finish("camp_gate_b", [body], HERE)
