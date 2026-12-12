# Hand-off: craft graft layer should look like the SVG mockup (12 Dec 2026)

asrin asked (12 Dec 11:45) for the craft graft parts as SVG with a mockup, and a note that the game should look like it.

**The in-game craft table should look like `docs/reports/duet_ui_polish_2026-12-11/craft_graft_svg/craft_graft_mockup.svg`**
(preview PNG next to it). Parts, sizes, colours and draw order are in that folder's `README.md`.

- Code that draws it: `ui/craft_graft_view.gd` (called from `ui/craft_table.gd` `_draw`: `draw_altar_veil` after the
  altar, `draw_under` before satellites and collars, `draw_over` at the very end). Duet wrote it; it has not run in
  Godot yet, so please check it in game and adapt code only where it doesn't match the mockup.
- Only mechanics that carry a graft show (no text, no names). The centre rune stays big (70 px).
- Things to check in game: seats never covered by a socket or collar; arcs with round ends and a gap between
  neighbours; connectors land on the grafted rune's frame; hover on a grafted rune lights its seat gold; pending
  grafts pulse.
- Known tight spot: with the canonical layout (depth-2 orbit 72 px) a root seat touches the grafted rune's frame by
  about half a pixel. If it looks cramped in game, raising that orbit to about 78 px in `ui/craft_graph_layout.gd`
  clears it.
- Don't redraw these parts as PNGs per screen; the SVGs are reference, the factory and `craft_graft_view.gd` are the source.
