# Modeling guide

Tips for building detailed voxel models with the tools, written for both
people and MCP agents.

## Start simple, then refine

1. Set the scale first: how many voxels long, wide and high the model is.
   For a car, 60–100 voxels long gives room for details such as lights,
   intakes and rims.
2. Block out the big volumes with `goxel_draw_primitive`, then look at them
   with `goxel_render_preview` in several views (`front`, `right`, `back`,
   `top`, `iso`).
3. Add the details part by part, one layer per part.
4. Compare with the references after every change, and correct.  This loop
   matters more than anything else for a faithful result.

## Working from reference images

When you have orthographic references (front, side, rear, top):

- Measure in pixels: overall length, wheel centers, wheel radius, height of
  the roof, of the hood and of the tail, maximum width.  Convert them with a
  single pixels-per-voxel scale, taken from the side view.
- Read the X / Z profiles in the side view, the widths in the front, rear and
  top views, and the plan shape (waist, fender bulges) in the top view.
- Render the same views with `goxel_render_preview` and compare them side by
  side.  The built-in renderer is orthographic, like the references.

## Primitives, clip planes and mirroring

- `box`, `sphere`, `cylinder`, `cone` and `line` cover most hard-surface
  parts.
- Clip planes cut slopes: a hood going down to the nose, a windshield, a
  bevel.  The voxels on the side the normal points to are removed:

  ```json
  {"shape": {"type": "box", "min": [-30, 0, 3], "max": [30, 11, 9]},
   "clip": [{"point": [22, 0, 9.5], "normal": [3, 0, 9]}]}
  ```

- For symmetric models, draw the half `y >= 0` and add
  `mirror: [{"axis": "y", "center": -0.5}]`.
- To replace part of one layer with another layer (for example headlights set
  into the body), send the same shape twice: `mode: "remove"` on the old
  layer, then `mode: "add"` on the new one.
- `mode: "paint"` recolors only the voxels that already exist, which is handy
  for stripes and panels.
- To make wheel arches, cut cylinders out of the body (axis `y`), then add
  the tires.

## Computed geometry with `goxel_add_voxels`

For organic or sculpted shapes, compute the voxels in a script and send them
with one `goxel_add_voxels` call per layer (up to 200,000 voxels per call).
The `examples/` folder shows how to do it with the official MCP client.

Useful techniques:

- **Height profiles.** For each column `(x, y)`, compute the height of the
  top surface from functions of `x` (hood, fenders, belt line, cabin) and of
  the distance to the center (rounded shoulders, narrower cabin).  Then fill
  from the ground up to that height.
- **Surface painting.** Find the front-most, rear-most, outer-most or top
  voxel of a row, and paint lights, grilles and windows there.  For a
  recessed intake, delete one voxel and paint the next.  Alternating two
  dark colors row by row gives slats.
- **Hollowing.** Before sending, remove the voxels whose six neighbors are all
  filled.  The model looks the same, with far fewer voxels.
- **Deterministic randomness.** Use a seeded pseudo random generator for
  grass, reeds and texture variation, so that the model is the same every
  time it is built.

## Live mode tips

- Each tool call is one undo step in Goxel.  A big batch can be reverted with
  a single Ctrl+Z.
- The bridge serves one client at a time.  A script that starts its own
  server must not run while another client is connected: disconnect first
  (`goxel_live {action: "disconnect"}`).
- `goxel_render_preview {engine: "goxel"}` shows the model with Goxel's own
  lighting.  Files written by goxel-mcp store the model's bounding box, so
  Goxel frames its camera on the model when you open them.

## Layers that work well for vehicles

`body`, `glass`, `tires`, `rims`, `headlights`, `taillights`, `air_intakes`,
`aero` (splitter, skirts, diffuser, exhausts), `rear_wing`, `mirrors`.

With one layer per part, requests such as "make the rims black" or "hide the
wing" act directly on the right part.
