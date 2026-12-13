"""wall_straight_3 - modular castle wall (sur) kit piece; see ../surlib.py for the grid rules."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import surlib
surlib.make("wall_straight_3", HERE)
