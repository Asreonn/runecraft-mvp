"""chest_tower_s - RuneCraft loot chest (tower family, tier s). Run: python3 chest_tower_s.py
Builds body / lid (hinge pivot) / loot (+ ornament) and exports chest_tower_s.glb with
glTF animations closed, opened, open, close, idle, plus closed/open renders.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import chestlib as C

C.make_chest("chest_tower_s", "tower", "s", HERE)
