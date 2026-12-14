# RuneCraft VFX 4 · Four corners

Design written before implementation, 13 December. This is a visual proposal for Claude to review. Measurements belong in the handoff.

## Reading the pieces

The GL model study in `tests/artifacts/vfx_astra/study.png` arranges Bell, Current and the stone tower above Agnes, Bob, Morwen, Gruk, the altar, gate, tree, grass and road. Bell and Current share four raised stones and an inset well. The altar repeats those corner lights. The gate has a heavy lintel and a narrow bright centre. The heroes carry very little fine detail outside their faces. Even the tree is built in diminishing steps. The road has a quiet buff centre edged by grass.

Carry those proportions into motion. A square breaks at its four corners. A corner stretches into a pointed wedge. Bend a row of wedges around the vertical axis and it becomes a tapered, rising crescent. Each moving form has a dark underside, a saturated side and an ivory ridge. Let the models show through the negative space between strokes. Keep the strokes solid, including when viewed along a shot. At 1080p a world unit covers 45 pixels at size 24 and 135 at size 8. A contact should read from a radius of roughly 0.65 units, with the brightest edge only a few voxels wide.

## Colour and gesture

Use the rune cores as hue anchors. Fire is tangerine with a split climbing tip, ice pale cyan with a long cut point, electricity violet with sharp elbows, poison green with broken bead clusters, water blue with a curling crest, stone ochre with blunt chips, light yellow with long straight spines, blood carmine with falling points, mana turquoise with paired rotating diamonds, wind mint with open spirals. Meteor uses a dark violet stone and hot seam, lava a red-orange split. Keep the physical carrier for Golem and Hive. The summon model supplies the species. A graft's runtime element colours the entire stroke including the last contact. Show critical hits with an extra diagonal cut.

## Timing and coverage

| Moment | Motion |
| --- | --- |
| Projectile, shard, lava, pierce | A short pinch at the muzzle, a pointed solid with a narrowing prismatic wake, then contact. The authoritative flight clock owns the endpoints. |
| Beam, chain, fork, relay, status link | Stretch a faceted bar or jointed bolt between the endpoints. White ridge first, then narrow the cross section without shortening the reach. |
| Contact, tick, threshold | Separate a small four-point cut, a short single chip flick and a larger radial release. Most attacks resolve in 0.12–0.4 s. |
| Area, mark, meteor, route, field | A broken outer rim preserves the real radius. Fill it briefly with rising teeth or a swept edge. Telegraph the landing before impact. Follow actual route bends and strip widths. Keep sustained ground colour below the feet. |
| Status, guard, control | Band the actual body with stepped highlights. Attached ice, shield and stun shapes stay close. Preserve the HUD badges. Tick pulses, cast tells, aura recipients, suppression, portal endpoints, oil, time stop and slow each use the affected actor or real ground footprint. |
| Summons, traps, supporters | Raise paired arcs on birth, contract on exit. Punch throws a short cut. Give trap arm and release opposite directions. Distinguish a support pulse at source from contact on allies. |
| Spawn and ordinary death | Fold an open rim in and lift the corners. Reverse the direction on death and break the form up in the final damage colour. Freeze breaks into points, poison sinks, burn rises. |
| Champion | Separate the entrance and defeat from ordinary deaths. At defeat pull four corners in, break into a high crown of ivory and elemental shards, then let a second low wave run out beneath it. Allow about a second to settle. |
| Castle and camp | A short red fracture at the breach, broad chips at collapse, a rising signal on capture. Let the model change carry the permanent state. |
| Tower build, sale, socket, unsocket, combine | Key the placement to the actual square base. Lift four corner stones and sweep a gold edge up the tower. Fold the edges down on sale. Converge at orbit height for a socket, open on removal and cross two sweeps on fusion. Use wall time so paused purchases finish. |
| Loot | A compact fountain of cut gems, shorter with reduced motion. Leave pickup and payout entirely to gameplay. |
| Wave and run | Send an opening pulse from the entry. Raise a gold wave at the castle on clear, a larger crown on victory and a collapsing red frame on defeat. |

The event audit found existing hooks for placement, boss death, socket, camp, breach and loot. Give those hooks dedicated sequences. Add explicit world cues for wave start and clear, victory and loss. Avoid spawning world effects for inventory-only actions with no world position.

## Cost and safety

Build indexed families of solid shapes once at load. Reuse a fixed opaque shader and MultiMesh streams. Animate groups of chips as a single instance and contract the geometry to dissipate it. Keep short records in reusable slots, with separate clocks for gameplay and purchases. Keep the field topology, model attachment, audio and event observation contracts separate from the rendering code. Limit cosmetic admission independently of mover completion. No effect needs a light, texture atlas, camera card, post pass or random sample from the simulation. Compare the same fixed-step W25 trace, draw submissions, frame-time distribution and hitch probes before and after.

## Polish pass · 13 December

Give each carrier two colour roles. Keep the source on the broad faces and use the carried element on the raised seam. Mix distinct donors in equal shares. Resolve them from the active compiled branches at the source, including field entry and exit, without touching the combat context. A carried effect uses its own element on contact. The test case is a burning trail that acquires blue edges when it carries wetness.

Add a luminous skirt to the actual triangular cross sections. Use a single shared additive shell material with depth testing, hot ridges and a falloff toward the outside. Preserve the dark facets and geometry inside. Budget the skirt by primitive rather than allocating lights, sprites or a post pass. Break the meteor into a tumbling uneven mass with hot cracks and a forked tail. Increase contact, head, burst and death floors in world units. Keep measured gameplay areas and timing fixed. For captures, pose one real enemy past the first frame of its spawn clip before freezing its rig.
