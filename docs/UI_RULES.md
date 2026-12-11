# RuneCraft UI rules

These rules come from the user's design feedback (Nov 2026). They apply to every screen, HUD element, panel and
component. Each rule carries the user's words that set it. If a design breaks a rule, change the design, never the
rule. Claude owns design. Other agents implement designs and audit them against this file.

## 1. Scale is always 1:1

- Every UI texture is drawn at its own pixel size.
  - No stretching, and no scaling up or down.
  - A component that has to fit another size gets a design at that size, published by the factory.
  - User: "scale her zaman 1:1 olacak; gerekiyorsa tasarımı değiştir" ("scale is always 1:1; change the design if
    you have to").
- Nine-slice is the only resizing allowed, with the centre and edges **tiled**, never stretched.
  - The tiled centre of a textured material is a multiple of its period (granite speckle: 64 px).
  - User: "en fazla 9-slice, ama scale değişimi olmadan" ("at most nine-slice, but with no change of scale").
- 3D renders (runes, chests, stalls, bodies, enemies, structures) are published by the factory at the exact size
  the UI shows them.
- No scale motion on UI art.
  - Panels open with a fade, a "pop" is a light flash, and hover is a tint.
  - Effects such as glows and halos are light, not UI art.
- The UI canvas is 1:1 with the screen at 1080p and above, so it never upscales on a large screen. Only a window
  shorter than 1080 shrinks it.
- Audit: `tools/ui_scale_audit.gd` writes `scale_audit.txt` at every UI-suite capture. The list must end up empty,
  apart from effects.

## 2. Nothing overlaps; decor sits in its geometry

- No element crosses another element, a panel border or the HUD.
  - Modals stay below the top HUD (y ≥ 116).
  - User: "çakışmalar, sündürmeler yapılmayacak" ("no overlaps, no stretching").
- Decor belongs to the shape it decorates. An awning, a channel or a stage sits inside the panel frame and follows
  its 45° chamfers, never thrown on top.
  - User: "tente panelin üst geometrisine tam otursun" ("the awning should sit exactly on the panel's top
    geometry"); "sonradan eklenmiş gibi olmasın" ("it must not look added on afterwards").
- Decor is symmetric and aligned.
  - The top channel's glyphs mirror about the centre.
  - Corner studs and side pips sit at equal insets.
- Readable spacing.
  - Content keeps ≥ 12 px inside borders.
  - Rows share one left edge and one label column.
  - Badges sit ≥ 10 px inside their frame.

## 3. One material, one type system, one component set

- **Panels.** Every panel (HUD bands, menus, modals, structure panels, right panel, inspectors) uses the granite
  material, which is soft and not too dense. Modals carry the dressing: the rune channel, corner studs and side
  pips.
  - User: "dokulu paneli seviyordum, texture daha yumuşak olsun, paneli değiştirme" ("I liked the textured panel;
    make the texture softer, don't change the panel").
- **Titles.** Titles sit inside the panel, small, in the channel's gap: Eczar 22. There are no hanging plates.
  - User: "header ucuz, başlıklar çok büyük" ("the header looks cheap, the titles are too big").
- **Fonts.**
  - Eczar for titles and story text; Nunito for everything else.
  - There are no other faces, and no font differs between panels for the same role.
  - Names and titles stay modest in size.
  - User: "fontlarda tutarsızlık var"; "isim fontu çok büyük" ("the fonts are inconsistent"; "the name font is too
    big").
- **Components.** The same role always uses the same component:
  - buttons are `hudv3.button` (primary gold, secondary stone, danger red);
  - offer and item cards are the 98×134 `hudv3.tile`;
  - notifications are `hudv3.toast`, with an icon per kind;
  - keys are `hudv3.key`.

## 4. Layout

- HUD groups are anchored to their own place: the top-left corner, the top centre (truly centred on any width),
  the top-right corner and the bottom-left corner.
- Panels fill their space with content. No large empty areas: the craft altar takes the remaining height, and on
  big screens content grows natively (bigger designs, not scaled).
  - User: "altta çok boşluk kalmış… içerikler ölçek bozulmadan büyüsün, daha dolu görünsün" ("too much empty space
    at the bottom… let the content grow without breaking scale, so it looks fuller").
- Small detail panels stay small. The tower card has one bottom row of three actions: Details · Remove rune · Sell.
- Slot counts come from the data and are never reduced; there are no scrollbars.
- No helper or explainer text. A panel is its title plus the decision.

## 5. Feel

- Rewards feel like loot (the pack ritual): anticipation, a rarity tell, an escalating reveal, the best one last.
- Colours are lively; UI is a game, not a dashboard.

## 6. Audit

After a UI change, Claude runs the UI suite with captures at 1920×1080 **and** 2560×1440. An agent then reviews the
captures and `scale_audit.txt` against this file, and reports each violation with the screen, element and rule
number. Free-model critics are verified before anything is applied.
