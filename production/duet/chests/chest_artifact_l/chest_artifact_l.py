"""chest_artifact_l - RuneCraft loot chest (artifact family, tier l). Run: python3 chest_artifact_l.py
Builds body / lid (hinge pivot) / loot (+ ornament) and exports chest_artifact_l.glb with
glTF animations closed, opened, open, close, idle, plus closed/open renders.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import chestlib as C

C.make_chest("chest_artifact_l", "artifact", "l", HERE)
