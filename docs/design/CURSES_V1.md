# Curses v1 (Claude's design, 30 Nov 2026)
> **SUPERSEDED IN PART:** On `roads_v1` runs, `dry_spring` / `short_fuse` use the roads axes (`roads_axis` in `data/structures_v1.json`; DECISIONS Stage E) instead of the universal effects in §2. In run_v3, inventory-lock effects do not apply (all slots open; DECISIONS). Classic definitions below remain the base layer.

User 30 Nov: "Curses must be in the game too — plan them, design them; they take slots in the artifact section.
Some structures should give curses but give artifacts instead. Hand the implementation to a Codex."

## 1. What a curse is

A curse is a **dark relic**: it sits in the relic belt (artifact section) and **occupies one relic slot** for the rest of
the run. That is its real cost besides its effect: every curse is one artifact fewer. Curses never stack beyond
`max_stacks` (1 each), are shown, saved and hovered like relics, and cannot be sold or discarded from the belt (the
discard action is disabled for them). They are removed only by the altar's cleansing (§4) or by Seal Breaker's existing
rule for `sealed_bag`.

Belt order: relics first, curses after them (rightmost slots), so the player sees "my belt is shrinking from the right".
`artifacts.is_full()` counts curses: `relics + curses >= slots`.

## 2. The curses (8; one line each, all on run/economy axes — no combat-sim change, so no Python parity work)

| id | Name EN / TR | Effect | Axis (data) |
|---|---|---|---|
| greed (exists) | Curse of Greed / Açgözlülük Laneti | Merchant prices +20% | merchant ×1.2 |
| heavy_magic (exists) | Heavy Magic / Ağır Büyü | Graft fees +25% | graft ×1.25 |
| sealed_bag (exists) | Sealed Bag / Mühürlü Çanta | 4 inventory slots locked | inventory 4 |
| fragile_throne (exists) | Fragile Throne / Kırılgan Taht | Max castle HP ×0.8 | castle ×0.8 |
| dry_spring (new) | Dry Spring / Kuru Pınar | Passive mana income ×0.8 | mana_regen ×0.8 |
| short_fuse (new) | Short Fuse / Kısa Fitil | Build countdown ×0.75 | countdown ×0.75 |
| hungry_crown (new) | Hungry Crown / Aç Taç | Camp boss mana/stone rewards ×0.5 | boss_reward ×0.5 |
| thin_stock (new) | Thin Stock / Kıt Tezgâh | Each merchant shows 1 fewer offer | merchant_stock −1 |

Numbers live in `data/structures_v1.json → curses` (existing table; add the 4 new rows with the same shape). Effects are
generic axis lookups through the existing `structures.modifier(axis)` (add `offset(axis)` for the additive
`merchant_stock`), applied at the one place each quantity is computed (mana regen, countdown start, camp boss reward,
merchant offer count). No curse-id-specific code outside the data table and its locale strings.

## 3. Where curses come from (fixes "structures give artifacts where they should give curses")

| Structure | Today | Curses v1 |
|---|---|---|
| Altar (blessing) | blessing **+ curse + an artifact token** | blessing **+ curse** only. The extra artifact token is removed: the blessing is the reward, the curse its price. |
| Cave, depth ≥ 3 | `artifact_token` weight 3, `empty` 15–22 | Add `curse` outcome (weight 6 at depth 3, +2 per depth, max 14), taken out of `empty`. The existing `artifact_token` outcome at depth ≥ 3 becomes **Cursed Cache**: the relic choice **plus** a random curse (risk/reward). Depths 1–2 unchanged. |
| Caravan | artifact token in pool | unchanged (trade, no curse) |
| Tribe, runestone | — | unchanged |

Every decision that can give a curse says so on its option before the player commits (existing `structure_curse_cost`
line style), never hidden odds beyond what the cave already hides (the cave keeps its gamble presentation).

## 4. Removing a curse

The altar gets a second option when the run has at least one curse: **Cleanse** — pay Mana Stones
(`altar.cleanse_stones`, 30, scaled by the existing progression table like the tribe cost) to remove one curse of the
player's choice. The slot frees immediately; `fragile_throne` removal restores castle max (not current HP).

## 5. Full belt

If a curse arrives while the belt is full, the existing replace flow opens with the curse as the incoming item: the
player picks which relic is destroyed (it is a curse; there is no "decline"). Headless/bots default to the
lowest-rarity relic.

## 6. Presentation (Claude owns the look; Codex wires it)

- Belt slot: the existing relic socket in a **cursed** state — dark red rim (`color.red.700`), a cracked overlay, the
  curse glyph. Claude adds `relic_slot.cursed` + 8 `icon.curse.*` glyphs to the 2D Factory; until then Codex uses the
  slot's existing `disabled`/danger state and the generic skull glyph and lists the need in REPORT.md.
- Hover: the normal relic tip with a red title and the one-line effect ("Merchant prices +20%"). No flavour text.
- Gaining a curse: the existing reward-fly into the belt, red tint, the `ui.notice_loss` sound.
- Run end / save: curses listed with relics.

## 7. Save

`structure_run.curses` already persists (v9+). New curse ids validate through the same table. No version bump; old
saves load unchanged (their curses simply appear in the belt; if that overfills an old belt, keep everything and allow
the overflow until a slot frees — never destroy a saved relic on load).
