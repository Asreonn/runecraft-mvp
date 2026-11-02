# C2 cleanup decision

Scope: supplied `files.tsv` snapshot and script bundle only. Every inventory path
is assigned exactly once in `manifest.json`; paths preserve the input `./` prefix
and are relative to the MVP root. `keep` contains strings; `drop` and `unsure`
contain `{path, reason}` records. These are copy/exclusion decisions; no source
file was changed or deleted. No runtime playtest was performed.

## Snapshot totals

| Decision | Files | Bytes | MiB |
| --- | ---: | ---: | ---: |
| Keep | 298 | 51,537,789 | 49.150 |
| Drop | 142 | 7,700,153 | 7.343 |
| Unsure | 1 | 754 | 0.001 |
| **Total** | **441** | **59,238,696** | **56.494** |

Byte totals use the original TSV sizes, including the original README size; they
do not include these four deliverables or a replacement README's size.
`captures/` and `codex_tasks/` were already excluded from the supplied inventory.
No logs, Python cache files or Noto licence texts were present in that inventory.

## Evidence and decisions

- Retain all 65 rune GLBs and 65 rune UI textures: the 13 rune ids, `COLOR_ID`
  mappings and supported grades 1–5 expand to these exact names.
- Retain 44 prop GLBs: map generator selections, explicit mountain/reed placements,
  and every warm/cool tree variant. Merely mentioning a footprint is not a loader.
- Retain 20 tile GLBs including `_b` variants. The current generator emits grass,
  straight/corner/end paths, speckled straight paths, bridge crossings, straight/
  corner rivers, plateau grass and stairs. Path T/cross entries cannot occur in
  the validated simple route. River T/cross/end are dictionary metadata only:
  `_tile_v2` only selects straight/corner river ids. Bridge posts and river landing
  have no construction branch.
- Retain all six unit and six summon GLBs referenced by enemy/tower/world/VFX code.
- Expand UI button, coin, tab, slot, chip, bar and icon callers. Retain the three
  VFX sprites actually requested: glow, ring and spark. Other VFX functions draw
  native geometry/particles and do not imply loading identically named PNGs.
  `panel_9slice` occurs only in slicing metadata and is never requested.
- Retain Cinzel and NotoSans Regular/Medium/Bold, `OFL-Cinzel.txt`, and both runtime
  `.gdignore` markers. NotoSerifDisplay is shadowed by the unconditional Cinzel
  head-font cache assignment before fallback selection.
- Keep all `data/` files by explicit policy, including `prop_meta.json` even though
  the supplied runtime scripts do not read it. Keep both locale tables, runtime
  scripts, shader, README, TODO and the two specified Penpot pipeline files.
- Drop unreferenced procedural `ui/frame.gd` and `ui/glyph.gd`, generated VOX,
  scratch tests, the external-dependent generator and superseded Python UI work.

## Unsure

- `./ui/stone_box.gd` (754 bytes): style.gd explicitly loads this file from stone_box(), used by its legacy box/button helpers; no caller of those helpers appears in the supplied entry-point graph. Resolve with the code-cleanup worker: retain this dependency or remove the dormant helpers and their load before dropping it.

Keep unsure files in staging until resolved. The uncertain StyleBox is only 754
bytes; retaining it preserves the explicit dormant load in `ui/style.gd`.

## Integration notes

- Add the matching Noto copyright and OFL licence text(s) alongside the three kept
  NotoSans fonts before packaging. Only `fonts/OFL-Cinzel.txt` appears in the
  inventory; the Noto licensing omission cannot be repaired by a keep decision.
  Missing files are not added to the manifest, whose universe is exactly the TSV.
- Coordinate with code cleanup on the legacy style helpers and stale font fallback
  path. The NotoSerifDisplay mapping is unreachable in the supplied implementation;
  remove that dead mapping if the font is omitted.
- Install the proposed `.gitignore` and replacement `README.md` at the new repo
  root. The ignore rules preserve `.gdignore`; no blanket `*.import` rule is needed
  for this Godot 4 snapshot. Retain future import configuration if introduced.
- Verify a clean staged copy with Godot after combining the workers' changes;
  this report establishes static dependency decisions, not gameplay acceptance.

Validation: JSON parsed successfully; inventory coverage, uniqueness, category
exclusivity, byte conservation and expanded required asset sets were asserted.
