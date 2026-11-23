#!/usr/bin/env bash
# Rebuild the pack-based VFX data from scratch (Claude 2026-11-22, user: "build from zero directly with my assets").
#   flipbooks (Vefects / TinyLantern / rendered Binbun) -> PackFX registry (Binbun scenes in vfx_packs/) -> recipes.
# The earlier procedural + critic-fix pipeline is archived in production/vfx/styles_history/.
set -e
cd "$(dirname "$0")/../.."
python3 -I tools/vfx_packs/build_flipbooks.py > /dev/null
python3 -I tools/vfx_packs/make_packfx_registry.py > /dev/null
python3 -I tools/vfx_packs/author_from_packs.py
