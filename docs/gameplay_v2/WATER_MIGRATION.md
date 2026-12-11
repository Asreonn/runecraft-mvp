# Water crafting migration

Water's active catalogue is Water Strike, Soak, Hydrostatic Head, Decompression, and Pressure Wave. The G3–G5 replacements keep their slot order.

| Grade | Saved ability ID | Current ID | Existing build change |
|---|---|---|---|
| 3 | `push` | `hydrostatic_head` | A direct-hit reader replaces displacement. Attached grafts receive the direct impact instead of the forced-movement contact. |
| 4 | `backflow` | `decompression` | The 0.8 s replay is retired. Attached grafts run on enemies struck by the full-head splash. |
| 5 | `wave` | `pressure_wave` | The old wave is retired. Attached grafts run on enemies struck by the full-head splash within 1.2 tiles. |

Native Water also loses displacement, delayed replay and the former area wave. In particular, Water no longer supplies the forced movement that paid Blood's forced-movement bleed. Wind still supplies route displacement, and ordinary Bleed can coexist with Wet. Fire's existing modifier for forced movement no longer has a Water push to amplify. Builds using a retired Water donor in a periodic, field, secondary-chain or summon slot keep the item and branch, but the new modifier only operates when its compiled delivery has direct Damage. A G3 reader sits on the direct-impact event and does not apply Wet itself.

A run loads its original tree through the data-defined aliases. Picks, nested slot keys, prepared roots, and pending crafted branches migrate without a format revision. Both branches are kept if a mixed ID tree supplies the old and new keys. Item grades, order within each branch, sockets, owners, paid prices and wallet fields are preserved. The next normal save writes the canonical IDs. Legacy-format backups preserve the original bytes. Persistent accounts apply the same tree conversion if they contain saved-build extension data. The account wallet and ledger follow their existing rules. Imported recipe text in Godot and Python canonicalises the same aliases without exposing the old slots in the catalogue.

## Combat semantics

Head is a single state per target. Any active Wet source starts head at 1, and overlapping sources continue the same clock. Continuous Wet adds one head per 0.5 s, up to 5. Wet expiry and Fire douse clear it. Wet's existing Electricity damage and chain range bonuses, Ice threshold reduction, and control resistance effects still apply.

A direct delivery is a root projectile, beam or primary meteor impact that carries the attacker's direct-hit context. The attacker's own program and its eligible supporter carry can contribute modifiers. A companion's Wet alone supplies head and the existing elemental interactions. Damage needs an eligible reader to receive the head bonus. DoT ticks, fields, secondary chains, secondary impacts, replay deliveries and mini-summon deliveries do not read head. The highest available reader grants +5/+6/+7% per head at source grades 3/4/5. A specifically picked G4/G5 donor supplies its full-head modifier. A separate reader is required for the per-head bonus.

One qualifying hit adds +35% at cap and splashes 35% of its amplified damage in the hit's element. When several burst sources qualify, the widest splash supplies the damage and head spread once. Participating graft branches remain scoped to their own splash radius. Native Water G5 upgrades the shared splash and can deliver children from both open pressure slots. The target retains its head. After damage settles, Pressure Wave adds one head to surviving actively wet neighbours. The wave applies no Wet of its own. Splash neighbours receive the normal defenses and interactions for the inherited element. The splash and its descendant events cannot read or decompress head.

The graft compiler uses the existing vNext contact budget for the new carrier and its downstream ops. The design's hit percentages, splash share, radius and head increment are fixed. Godot uses world-tile distance across roads and corners. Python uses route-axis distance. Godot applies runtime pace and real SupportProgram coverage, while Python's support benchmark supplies the compiled carry to the reference hit.

## Fixture provenance

The original 130-case Crafting V4 matrix, Wind parity recipes and craft-explanation fixtures are archived beside their active fixtures. The active matrix keeps each case ID. Only affected Water cases are updated, and Water donor cases formerly on secondary carriers now exercise the replacement on eligible direct hits. Frozen run saves, including `roads_legacy`, retain their historical bytes.
