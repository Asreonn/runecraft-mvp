"""chest_gambler - RuneCraft gambler's chest: one third stone, one third wood, one third purple,
question-mark emblem, rainbow glow from the lid seam, floating die. Run: python3 chest_gambler.py
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import chestlib as C

C.make_chest("chest_gambler", "rune", "l", HERE, gambler=True, seed=7)
