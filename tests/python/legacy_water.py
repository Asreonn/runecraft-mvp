"""Frozen Water definition for regression tests of generic ForceMove and Replay."""
import json
from pathlib import Path

import resolver

archive = Path(__file__).resolve().parents[1] / "fixtures/crafting_v4/archive/legacy_water.json"
water = json.loads(archive.read_text())["rune"]
SPEC = dict(resolver.SPEC, runes=dict(resolver.SPEC["runes"], water=water), ability_migrations={})


def compile_recipe(recipe):
    return resolver.compile_recipe(recipe, SPEC)
