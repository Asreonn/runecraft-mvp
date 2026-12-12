"""tribe_fence_corner - modular tribe village kit piece; see ../tribelib.py for the grid rules."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import tribelib
tribelib.make("tribe_fence_corner", HERE)
