# Tool reference

All tools return a JSON text result.  Some also return a PNG image.  On
error, the result has `isError: true` and a message that explains what to fix.

Common argument types:

- **color**: `"#rrggbb"`, `"#rrggbbaa"`, `[r, g, b]`, `[r, g, b, a]` (0–255),
  or a name: `black`, `white`, `red`, `darkred`, `green`, `darkgreen`,
  `blue`, `darkblue`, `lightblue`, `yellow`, `orange`, `amber`, `purple`,
  `pink`, `brown`, `gray`, `darkgray`, `lightgray`, `silver`, `chrome`,
  `gold`, `cyan`, `magenta`, `glass`, `tinted`.
- **layer**: a layer name or id.  When omitted, the active layer is used.
  Drawing tools create the layer if the name does not exist.
- **region**: `{min?: [x,y,z], max?: [x,y,z], shape?: <shape>}`.  The corners
  are inclusive.  With both a box and a shape, a voxel must be inside both.
- **path**: relative to the workspace.

## Shapes

Shapes are used by `goxel_draw_primitive` and in regions.

| Shape | Fields |
|---|---|
| `box` | `min`, `max` (inclusive), `hollow?` (shell thickness) |
| `sphere` | `center`, `radius` (number, or `[rx, ry, rz]` for an ellipsoid), `hollow?` |
| `cylinder` | `center` (middle of the length), `radius`, `length`, `axis` (`x`, `y` or `z`, default `z`), `inner_radius?` (tube, tire) |
| `cone` | `base_center`, `radius`, `height` (negative: opposite direction), `axis` |
| `line` | `from`, `to`, `radius` (0 = one voxel wide) |
| `points` | `points: [[x, y, z], ...]` (up to 200,000) |

---

### goxel_info

No arguments.  Returns the server version and workspace, the Goxel versions
found (sources, official app, build with the bridge), the mode (`file` or
`live`), the capabilities, and a summary of the scene.

### goxel_new_scene

| Argument | Default | |
|---|---|---|
| `layer_name` | `"Layer 1"` | Name of the first layer |

If the current scene has unsaved voxels, it is first saved to
`.goxel-mcp/backups/`.

### goxel_open_scene

| Argument | |
|---|---|
| `path` | `.gox`, `.vox` or `.txt` file |

Returns a summary of the scene and a preview image.  In live mode, the file is
opened in the editor.

### goxel_add_voxels

| Argument | |
|---|---|
| `voxels` | `[{x, y, z, color?}, ...]`, from 1 to 200,000 voxels |
| `color` | Default color, for voxels without one |
| `layer` | Target layer (created if needed) |

### goxel_draw_primitive

| Argument | |
|---|---|
| `operations` | 1 to 500 operations, applied in order |
| `default_color` | Color for operations without one |
| `preview` | `true` to also return an image |

Each operation has these fields:

| Field | |
|---|---|
| `shape` | One of the shapes above |
| `color` | Needed for `add` and `paint` |
| `mode` | `add` (default), `remove` or `paint` (recolor existing voxels only) |
| `layer` | Target layer |
| `clip` | Up to 16 planes `{point, normal}`: voxels on the side the normal points to are removed |
| `mirror` | Up to 3 `{axis, center}`: also draw the copy mirrored by `v -> 2*center - v` |
| `label` | Free text, for readability |

All the operations are validated before anything changes.  If one is
invalid, the scene is left unchanged.

### goxel_erase_region

| Argument | Default | |
|---|---|---|
| `region` | | Region to erase |
| `color_filter` | | Only erase voxels of this color |
| `tolerance` | `0` | RGB tolerance (sum of the channel differences, 0–765) |
| `layer` | active | |
| `all_layers` | `false` | |

A region or a color filter is required.  To clear a whole layer, use
`goxel_layers {action: "clear"}`.

### goxel_recolor_region

| Argument | Default | |
|---|---|---|
| `to_color` | | New color |
| `region` | whole layer | |
| `from_color` | | Only recolor voxels of this color |
| `tolerance` | `0` | |
| `layer` | active | |
| `all_layers` | `false` | |

### goxel_transform

| Argument | |
|---|---|
| `offset` | `[dx, dy, dz]` integers |
| `region` | Only move the voxels in this region |
| `layer` | |

### goxel_layers

| Argument | |
|---|---|
| `action` | `list`, `create`, `delete`, `rename`, `set_visible`, `set_active`, `duplicate`, `clear`, `merge_into` |
| `layer` | Layer to act on |
| `name` | For `create`, `rename` and `duplicate` |
| `visible` | For `set_visible` |
| `target` | For `merge_into`: the layer that receives the voxels |

### goxel_get_voxels

| Argument | Default | |
|---|---|---|
| `layer` | active | |
| `region` | | |
| `list` | `false` | Include `[x, y, z, "#rrggbbaa"]` entries |
| `limit` | `2000` | Maximum number of voxels listed (up to 20,000) |

### goxel_render_preview

| Argument | Default | |
|---|---|---|
| `view` | `iso` | `iso`, `iso_back`, `front` (+X face), `back`, `left`, `right` (seen from −Y), `top`, `game` (65° down, 45° yaw) |
| `size` | `512` | Image size in pixels (64–1024) |
| `save_to` | | Also save the image as a `.png` file |
| `overwrite` | `false` | |
| `engine` | `internal` | `internal`: built-in orthographic renderer.  `goxel`: the Goxel editor renders its current view (live mode) |

### goxel_save_scene

| Argument | Default | |
|---|---|---|
| `path` | the scene's file | `.gox` destination |
| `overwrite` | `false` | Needed to replace another existing file |
| `validate` | `true` | Validate the saved file |

### goxel_export

| Argument | Default | |
|---|---|---|
| `path` | | Destination; the format is deduced from the extension |
| `format` | | `gox`, `vox`, `obj`, `txt`, `png`, `gltf`, `glb`, `ply`, `qubicle`, `kv6`, `kvx`, `vxl`, `povray` |
| `overwrite` | `false` | |
| `merge_layers` | `false` | `.vox`: one model for all layers, instead of one model per layer |
| `scale` | `1` | `.obj`: size of one voxel |
| `validate` | `true` | For `.gox` and `.vox` |

`gltf`, `glb`, `ply`, `qubicle`, `kv6`, `kvx`, `vxl` and `povray` use Goxel's
own exporters, and need the Goxel build.

### goxel_validate_scene

| Argument | Default | |
|---|---|---|
| `path` | the scene in memory | File to check |
| `use_goxel` | `true` | Also load the file with Goxel and compare it voxel by voxel |

The report includes `compatible: true` only when the file parses cleanly and,
if Goxel was used, Goxel reads exactly the same voxels and colors.

### goxel_open_in_app

| Argument | Default | |
|---|---|---|
| `path` | the scene's file | File to open |
| `live` | `true` if the Goxel build exists | Start Goxel with the bridge and switch to live mode |
| `timeout_s` | `40` | |

With `live: false`, the file is handed to the official Goxel app, which the
server does not control.

### goxel_live

| Argument | |
|---|---|
| `action` | `status`, `connect` (to an already running Goxel with the bridge), `disconnect` |

### goxel_undo

| Argument | Default | |
|---|---|---|
| `steps` | `1` | 1–30 |
| `redo` | `false` | |
