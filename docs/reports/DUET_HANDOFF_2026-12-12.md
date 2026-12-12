# Hand-off to the integration agents: portrait renders (2026-12-12)

Decision (asrin, 2026-12-12): Duet pushes tower and structure **models only**. The integration agents make the UI portraits from those models. This is the one kind of asset the loop produces, and only from Duet's models with the repo's existing tools, so the camera, light, outline and sizes stay the same as today.

## What to run when new tower bodies arrive

1. Models land in `assets/units/bodies/<body>_g<n>.glb` (static per-grade body; `bodies_meta.json` lists them).
2. Render the 256 px portraits with the existing Godot tool, on a machine with a GPU:
   ```
   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" flock work/locks/godot.lock timeout 900 \
     gamescope --backend headless -w 800 -h 800 -- godot --path . --script res://tools/render_body_icons.gd
   ```
   Add `-- --only <body>` for one body. Output: `assets/ui/bodies/<body>_g<n>.png` and `assets/ui/bodies/bodies.receipt.json`.
3. Publish through the 2D factory (`tools/asset_factory_2d`, `exporters/runtime.py`, `_body_portraits`). It turns each 256 px render into `portrait.body` (96 px), `portrait.body72` (72 px) and their masks `portrait.body_mask` / `portrait.body_mask72`, at 1× and 2×, and writes the manifest entries.
4. Structures follow the same path with `tools/render_structure_icons.gd`.

## Status today

- The new tower bodies (28 bodies × G1–G5) are not in the repo yet. `assets/units/bodies` still holds the older files under the same 28 names, and the current portraits were made from those.
- Duet does not render portraits and will say so in each model hand-off note.
