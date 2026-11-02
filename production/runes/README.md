# Rune production

Current editable kit: v4.1, built on the unchanged user G1 template at
`production/vox/user/runeG1Template.vox`. Shared static grade shapes differ by
palette; there are no orbiting parts. Commands below run from the game root.

```bash
python3 production/runes/pipeline/template_kit.py
python3 production/runes/pipeline/iso_preview.py
python3 production/runes/pipeline/game_scene.py --glb-version v4
```

Sources: `production/runes/generated/`; current colors: `data/rune_colors_v4.json`;
visual grammar: `production/runes/spec/rune_visual_grammar.json`. Generated
previews belong in `production/runes/previews/`. Reusable renderer helpers live
in `tools/production_preview/runes/` and run through the root Godot project.
The latest retained rune export is `production/exports/claude_runes_v4/`.

The mechanics reference is now `rules/python/`, tests are in `tests/python/`,
and the only mechanics spec is `data/rune_mechanics_v1.json`. Current design is
in `docs/DECISIONS.md` and `docs/RUNE_MECHANICS.md`; older briefs are in
`docs/source_package/`. The superseded rune kits, prebalance spec copy and old
preview projects are omitted. Follow root AGENTS.md and docs/ASSET_WORKFLOW.md.
