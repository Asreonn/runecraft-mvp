#!/usr/bin/env python3
"""Validate the current project instead of the removed bootstrap archive."""
from pathlib import Path
import runpy
runpy.run_path(str(Path(__file__).resolve().parents[3] / "tools" / "verify_layout.py"), run_name="__main__")
