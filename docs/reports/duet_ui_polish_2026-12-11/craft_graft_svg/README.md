# Craft graft layer: SVG parts and mockup (round 21, 12 Dec 2026)

Reference art for the craft table's graft layer. The game draws this layer in code (`ui/craft_graft_view.gd`); these
SVGs show exactly what that code should produce, at 1x game pixels. Examples use the ice rune colour; in the game every
rim, arc and sigil takes the colour of the rune it belongs to (`S.FAMILY_TINT`).

| File | What it is | Numbers (game px) |
|---|---|---|
| `craft_graft_mockup.svg` | Whole craft table, canonical layout, layers in draw order (`altar_and_under`, `satellites`, `collars_and_sockets`, `seats`) | altar d 256 @70%, centre rune 70, sockets 46 (locked 42) at 118, collar r 29 |
| `craft_graft_mockup_preview.png` | resvg render of the mockup | |
| `graft_components_sheet.png` | all parts below at 3x | |
| `graft_seat_{hub,root,nest}_{default,lit}.svg` | Mechanic seat on a rune's ring | 24 / 22 / 17; ink octagon +1.5; well `#1B1D2A`; rim 1.4 rune colour, lit = gold 2.0; sigil 76%; soft glow r = seat size |
| `graft_arc.svg` | Arc of one grafted mechanic | ink 10 (night.800), bed 6 (night.700), body 3.4 rune colour, round caps; rim 1 px stone.50 @28% at r+2.6 over 78% of the span |
| `graft_ring.svg` | Faint full ring of a rune that carries grafts | ink 3 @40%, rune colour 1.2 @26% |
| `graft_connector_{default,lit}.svg` | Seat edge to the grafted rune's frame | 2.0 (lit gold 2.6) over ink +3, bowed outward up to 6 px |
| `graft_spoke_{filled,open,locked}.svg` | Centre rune to root socket | filled 3 over ink 7; open #7FE3F0 @40% 1.8 over ink 5; locked night.300 |
| `altar_veil.svg` | Dims the altar's inner art once a rune is placed | r = slot_r - 34, night.800 @30% + inner disc r-10 @18% |

Ring radius: frame + gap (centre 13, root 11, nested 9), kept 2.5 px clear of the rune's own frame and of the rune
grafted on it; if both can't be kept, it sits halfway. Arc half-span: centre ring = 180°/mechanics - 4° - cap; others
1.5 x seat / r, clamped 8°-48°, and never closer than 4° + cap to a neighbouring arc.

Draw order: altar, veil, spokes, faint rings, connectors, arcs (ink then bed then colour over all rings), rims,
nested runes, collars and sockets, centre rune, **seats last**.

Factory parts inside the mockup (altar, rune slots, tints, ability sigils) are the factory's own SVG compiled from
`tools/asset_factory_2d`; rune pictures are the game's `assets/ui/rune_<family>_g<grade>.png`.
