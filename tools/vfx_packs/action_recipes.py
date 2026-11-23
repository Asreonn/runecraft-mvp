"""Pack-authored contact/release recipes; rounds 7-10.

Only presentation: native pack silhouettes, readable contact, eroding remnants, no loot
pillars. `stones` is the kit's bounded action mesh, never a gameplay object.
Round 8 (REVIEW_7): per-scene core/periphery tunes instead of one shared template,
cause-specific death transitions (burning crumble -> ash, shards separating, melt to
ground), staged camp reward ladder from the loot family, portal summon/cast spines.
Round 9 (REVIEW_8): HEAD_PACKS/HEAD_CARDS give every element a distinct native
projectile head scene + looping toon card (MUZZLE_PACKS: poison's wave_02 pop), burst
beats are staged with an expanding ground ring, ash smoke is thin and staggered, rune
socket/unsocket gain pack beats, summon/unsummon open/close through bb_cast/bb_charge,
castle_leak gains a real pack hit; beam_layers/chain_body author the R9 body spines.
Round 10 (REVIEW_9): the pierce contact is a cut (no orientation-less beam stick), the
native beam's tip lands exactly on the target (vfx._beam_body), fire/electric bursts
split into rising tongues / directional branches, rune socket/unsocket beats anchor at
the REAL socket height, the summon portal lies on the ground around the model, the heal
accent lands on the ally, and the ash smoke climbs (rise).
"""


def flip(tex, size, life, **kw):
    return dict(dict(layer='flip', tex=tex, size=size, life=life, hdr=1.0,
                     tone='duo', blend='mix', ink=0.0, erosion=0.65), **kw)


def stones(motion, n=6, size=.1, life=.65, **kw):
    return dict(layer='mesh', mesh='stones', motion=motion, n=n, size=size,
                life=life, rock_dark='body', **kw)


# Main silhouette + trailing material; textures differ in topology, not colour alone.
MATERIALS = {
    'fire': ('fire_burst', 'flames'), 'ice': ('bb_shatter', 'shrapnel'),
    'electric': ('elec_impact', 'elec_bolt'), 'poison': ('splash_up', 'drops'),
    'water': ('splash', 'splash_ring'), 'physical': ('bb_impact_a', 'dust_dir'),
    'light': ('hit_arrow', 'spark_impact'), 'blood': ('bb_claw', 'drops'),
    'arcane': ('bb_swing', 'rune_ring'), 'impact': ('hit_spike', 'shrapnel'),
    'lava': ('fire_burst', 'cracks'), 'shield': ('bb_shield', 'spark_impact'),
    'wind': ('bb_swing', 'dust_dir'),
}
# Distinct per-element cut: the slash/cross silhouette of a single-target hit.
CUT = {
    'physical': 'bb_hit_a', 'light': 'bb_slash', 'impact': 'bb_hit_b',
    'wind': 'hit_slash', 'blood': 'bb_claw', 'fire': 'bb_swing',
    'ice': 'hit_spike', 'electric': 'bb_zap', 'poison': 'drops',
    'water': 'splash', 'arcane': 'bb_swing', 'lava': 'cracks', 'shield': 'bb_shield',
}
# R9 native projectile heads: every element flies a DIFFERENT Binbun silhouette (TASK.md mermi family).
# The thirteenth unused scene, wave_02, fires as poison's muzzle burst, so all fourteen unused native
# scenes (basic_01..04, javelin_01..04, wave_01..04, bb_evil_projectile_01, bb_fire_projectile_01) play.
HEAD_PACKS = {
    'fire': 'bb_mprojectile_basic_01', 'electric': 'bb_mprojectile_basic_02',
    'arcane': 'bb_mprojectile_basic_03', 'poison': 'bb_mprojectile_basic_04',
    'light': 'bb_mprojectile_javelin_01', 'ice': 'bb_mprojectile_javelin_02',
    'physical': 'bb_mprojectile_javelin_03', 'lava': 'bb_mprojectile_javelin_04',
    'water': 'bb_mprojectile_wave_01', 'wind': 'bb_mprojectile_wave_03',
    'shield': 'bb_mprojectile_wave_04', 'blood': 'bb_evil_projectile_01',
    'impact': 'bb_fire_projectile_01',
}
# Poison's launch pop is its splash-wave scene; every other element keeps a flip muzzle card.
MUZZLE_PACKS = {'poison': 'bb_mprojectile_wave_02'}
# Looping toon head card around the native scene (atlas swirl); the old head textures stay as the muzzle pop.
HEAD_CARDS = {
    'fire': 'bb_proj_basic_1', 'electric': 'bb_proj_basic_2', 'arcane': 'bb_proj_basic_3',
    'poison': 'bb_proj_basic_4', 'light': 'bb_proj_javelin_1', 'ice': 'bb_proj_javelin_2',
    'physical': 'bb_proj_javelin_3', 'lava': 'bb_proj_javelin_4', 'water': 'bb_proj_wave_1',
    'wind': 'bb_proj_wave_2', 'shield': 'bb_proj_wave_3', 'impact': 'bb_proj_wave_4',
    'blood': 'bb_claw',
}
# Muzzle flash card (the old head silhouettes keep this role so no authored texture is dropped).
MUZZLE_CARDS = {
    'fire': 'bb_fireball', 'ice': 'bb_proj_javelin_2', 'electric': 'bb_proj_basic_3',
    'poison': 'bb_proj_basic_2', 'water': 'bb_proj_wave_2', 'physical': 'shrapnel',
    'light': 'bb_proj_javelin_1', 'blood': 'bb_claw', 'arcane': 'bb_dark_projectile',
    'impact': 'hit_spike', 'lava': 'bb_fireball', 'shield': 'bb_shield', 'wind': 'bb_swing',
}
# Per-element native head tune: hide the vendor's soft wash, harden the toon edge.
HEAD_TUNE = {
    'fire': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.15}},
    'electric': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.3}},
    'arcane': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.1}},
    'poison': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.1}},
    'light': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.25}},
    'ice': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.0}},
    'physical': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.0}},
    'lava': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.2}},
    'water': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.0}},
    'wind': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.05}},
    'shield': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.0}},
    'blood': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.1}},
    'impact': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.25}},
}
GROUND_RESIDUE = {'water', 'arcane', 'lava'}


# Native Binbun scene choices form the contact's motion and volume. The atlas
# adds an element-specific cut/residue, rather than replacing the pack scene.
CONTACT_PACK = {
    'fire': 'bb_hit_01', 'ice': 'bb_status_shatter', 'electric': 'bb_zap_lightning_01',
    'poison': 'bb_hit_02', 'water': 'bb_impact_02', 'physical': 'bb_impact_01',
    'light': 'bb_blank_slash', 'blood': 'bb_blank_claw', 'arcane': 'bb_blank_swing',
    'impact': 'bb_big_impact_01', 'lava': 'bb_fire_cast_01',
    'shield': 'bb_hit_02', 'wind': 'bb_blank_swing',
}
# Per-scene tunes (REVIEW_7 r2): every element edits its own pack, never one template.
CONTACT_TUNE = {
    'fire': {'hide': ['Glow'], 'params': {'emission': 1.15, 'edge_hardness': 1.0}},
    'ice': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.0}, 'life': .26},
    'electric': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.3}, 'life': .22},
    'poison': {'hide': ['Glow'], 'params': {'edge_hardness': 1.0, 'emission': 1.0}, 'life': .28},
    'water': {'hide': ['Glow', 'ImpactSphere'], 'squash': .75, 'life': .32},
    'physical': {'hide': ['Glow', 'ImpactSphere'], 'life': .34},
    'light': {'hide': ['Glow', 'Particles'], 'params': {'edge_hardness': 1.0, 'emission': 1.25}, 'life': .20},
    'blood': {'hide': ['Glow'], 'life': .24},
    'arcane': {'hide': ['Glow'], 'squash': .9, 'life': .28},
    'impact': {'hide': ['Glow', 'ImpactSphere', 'MeshInstance3D3'], 'params': {'emission': 1.2}, 'life': .26},
    'lava': {'hide': ['Glow'], 'squash': .8, 'params': {'flame_density': .3}, 'life': .30},
    'shield': {'hide': ['Glow'], 'life': .26},
    'wind': {'hide': ['Glow'], 'squash': .7, 'life': .22},
}
BURST_PACK = {
    'fire': 'bb_big_impact_02', 'ice': 'bb_status_shatter',
    'electric': 'bb_ball_lightning_01', 'poison': 'bb_ball_evil_01',
    'water': 'bb_impact_02', 'physical': 'bb_big_impact_01',
    'light': 'bb_impact_01', 'blood': 'bb_blank_claw',
    'arcane': 'bb_evil_area_01', 'impact': 'bb_big_impact_02',
    'lava': 'bb_fire_area_01', 'shield': 'bb_status_shatter', 'wind': 'bb_blank_swing',
}
# Short peak, eroding end, core/periphery separation per element (REVIEW_7 r2).
BURST_TUNE = {
    'fire': {'hide': ['Glow', 'ImpactSphere', 'MeshInstance3D3'],
             'params': {'emission': 1.15, 'flame_density': .25}, 'squash': .8, 'life': .34},
    'ice': {'hide': ['Glow'], 'life': .30, 'squash': .95},
    'electric': {'hide': ['Glow'], 'params': {'emission': 1.35}, 'life': .26},
    'poison': {'hide': ['Glow'], 'life': .34},
    'water': {'hide': ['Glow', 'ImpactSphere'], 'squash': .7, 'life': .30},
    'physical': {'hide': ['Glow', 'ImpactSphere'], 'life': .36},
    'light': {'hide': ['Glow', 'Particles'], 'params': {'emission': 1.3}, 'squash': .75, 'life': .24},
    'blood': {'hide': ['Glow'], 'life': .30},
    'arcane': {'hide': ['Glow'], 'squash': .85, 'life': .32},
    'impact': {'hide': ['Glow', 'ImpactSphere', 'MeshInstance3D3'], 'params': {'emission': 1.25}, 'life': .30},
    'lava': {'hide': ['Glow'], 'squash': .8, 'life': .40},
    'shield': {'hide': ['Glow'], 'life': .30},
    'wind': {'hide': ['Glow'], 'squash': .7, 'life': .28},
}
# Element-specific late residue topology: hollow licks, dark balls, eruptions.
BURST_RESIDUE = {
    'fire': ('bb_fire', .52, .5), 'electric': ('bb_ball_lightning', .42, .46),
    'arcane': ('bb_ball_dark', .46, .5), 'physical': ('bb_big_impact_a', .5, .55),
    'impact': ('bb_big_impact_b', .52, .55), 'lava': ('explosion', .56, .6),
}


def pack(fx, size, life, **kw):
    return dict(dict(layer='pack', fx=fx, size=size, life=life,
                colors={'primary_color': 'body', 'secondary_color': 'mid', 'tertiary_color': 'body'},
                params={'edge_hardness': 1.0, 'emission': 1.0}, hide=['Glow']), **kw)


def element_layers():
    out = {}
    for el, (body, residue) in MATERIALS.items():
        tune = dict(CONTACT_TUNE[el])
        life = tune.pop('life', .30)
        impact = [pack(CONTACT_PACK[el], 1.0, life, **tune),
                  flip('hit_star', .85, .14, roll=False),
                  flip(CUT[el], .62, .16, roll=False),
                  flip(body, .92, .30, roll=False),
                  flip(residue, .48, .52, n=2, scatter=.35,
                       ground=el in GROUND_RESIDUE, delay_step=.07)]
        if el == 'shield':
            # A true shell silhouette flashes at the aura bound, then erodes (REVIEW_7 r1).
            impact.append(pack('bb_blank_shield_01', .95, .22, squash=.9))
        if el in MUZZLE_PACKS:
            # A real native splash-wave pop at the tower muzzle (world size, short life).
            muzzle = [pack(MUZZLE_PACKS[el], .35, .18, world=True,
                           hide=['Glow'], params={'edge_hardness': 1.0, 'emission': 1.1})]
        else:
            muzzle = [flip(MUZZLE_CARDS[el], .22, .18, roll=False)]
        out[el] = {
            'impact': impact,
            'muzzle': muzzle,
            'onset': [flip(body, .32, .32)],
            'beam': beam_layers()[el],
        }
    out['shield']['break'] = [pack('bb_status_shatter', .9, .34),
                              flip('bb_shatter', .8, .3, grow=-.65),
                              flip('spark_impact', .45, .38, n=3, scatter=.4)]
    out['water']['push'] = [dict(layer='flow', tex='splash', size=.22, life=.34, n=3)]
    return out


def families():
    # R10 (GLM-9-3): the empty "*" fallback row and the dead empty hit/area keys are gone —
    # every element carries its own rows, and a missing row now fails loudly in the
    # pack-usage tests instead of silently drawing nothing.
    rows = {}
    for el, (body, residue) in MATERIALS.items():
        birth = [flip(body, .38, .65, world=True, lift=.65, n=3, scatter=.65,
                      delay_step=.09, grow=.65),
                 flip(residue, .26, .8, world=True, ground=el in GROUND_RESIDUE,
                      n=3, scatter=1.0, delay_step=.08)]
        if el in {'physical', 'ice', 'impact'}:
            birth = [stones('settle', n=5, size=.10, spread=.42, height=.65,
                            world=True, el=el), *birth[:1]]
        if el in {'water', 'poison', 'blood'}:
            birth = [flip('splash_up', .38, .65, world=True, n=3, scatter=.65,
                          delay_step=.07, grow=.5), *birth[1:]]
        tune = dict(BURST_TUNE[el])
        # Staged peak (REVIEW_8-4): star -> cut -> body -> residue read as separate beats, not one blob.
        burst = [pack(BURST_PACK[el], 1.25, tune.pop('life', .44), world=True, **tune),
                 flip('hit_star', .88, .14, world=True, roll=False),
                 flip(CUT[el], .8, .2, world=True, roll=False, delay=.03),
                 flip(body, .95, .46, world=True, roll=False, delay=.06),
                 flip(residue, .48, .74, world=True, n=3, scatter=.65,
                      ground=el in GROUND_RESIDUE, delay_step=.07, delay=.1)]
        if el == 'fire':
            # R10 (REVIEW_9-7): the filled single-colour lobe still dominated burst_017 —
            # the body is four thin rising tongues AROUND an open centre (flames, not
            # fire_burst's filled lobes) that climb on their own clocks, and the late fire
            # erodes as sparse licks instead of a second blob.
            burst[3] = flip('flames', .52, .5, world=True, roll=False, n=4, scatter=.55,
                            delay_step=.05, delay=.06, alpha=.85, rise=.5)
            burst[4] = flip(residue, .34, .62, world=True, n=3, scatter=.9, delay_step=.1, delay=.12)
        if el == 'electric':
            # R10 (REVIEW_9-7): burst_016 collapsed into a thick purple knot — the body is
            # a few DIRECTIONAL bolt branches leaving the centre (the ball pack alone holds
            # the core), the residue thins to short sparks.
            burst[3] = flip('elec_bolt', .5, .42, world=True, roll=False, n=3, scatter=.8,
                            delay_step=.06, delay=.05)
            burst[4] = flip(residue, .34, .55, world=True, n=2, scatter=.95, delay_step=.1, delay=.12)
        if el in BURST_RESIDUE:
            tex, size, life = BURST_RESIDUE[el]
            burst.append(flip(tex, size, life, world=True, n=3, scatter=.7,
                              delay_step=.08, erosion=.8, delay=.14))
        # Threshold release reads as a boundary: an expanding ground ring under the pop (REVIEW_8-4).
        burst.append(flip('splash_ring', .9, .7, world=True, ground=True,
                          grow=.55, delay=.08, roll=False))
        # A packed silhouette replaces the multi-node projectile core. The mover scales this
        # local head to its established body-safe size. R10 (REVIEW_9-6): the looping toon card
        # is smaller and translucent — it is an accent AROUND the native scene, and the vendor
        # head's solid core (sphere / javelin / wave) reads as the flight silhouette.
        head = [dict(layer='pack', fx=HEAD_PACKS[el], size=1.0, hide_core=True,
                     hide=HEAD_TUNE[el]['hide'], params=HEAD_TUNE[el]['params']),
                flip(HEAD_CARDS[el], .8, .5, roll=False, hide_core=False, alpha=.8,
                     **({'align': -35.0} if el in {'fire', 'ice', 'electric', 'poison', 'water', 'light', 'arcane', 'lava'} else {}))]
        rows[el] = {
            'burst': burst,
            'head': head,
            'birth': birth,
            'dissolve': [flip(residue, .28, .55, world=True, n=3, scatter=.6,
                              ground=el in GROUND_RESIDUE, grow=-.55)],
        }
    rows['electric']['link_impact'] = [pack('bb_zap_lightning_01', .8, .18),
                                       flip('bb_zap', .3, .14, roll=False)]
    # R10 (REVIEW_9-1): the pierce contact is a short cut + energy flash, never the beam
    # SCENE — an orientation-less beam cylinder at the target read as a stray yellow stick
    # (claude_r9 chain_004). The beam body itself (beam_layers) still plays the real scene.
    rows['light']['link_impact'] = [flip('bb_slash', .55, .16, roll=False),
                                    flip('bb_beam', .38, .18, roll=False)]
    return dict(doc=('Round 8: contact cut + per-scene tunes, staged deaths, loot/portal/cast spines; '
                     'birth follows carried element. Round 10: the dead empty hit/area family '
                     'keys are gone (GLM-9-3); hit and area come straight from '
                     'elements.X.impact / elements.X.area.'),
                burst=[], element_flip=rows,
                link_impact=[flip('hit_star', .28, .12)])


def deaths():
    # Each cause transforms early material into a different late residue (REVIEW_7 r4):
    # burning crumbles into ash smoke, frozen shards separate and fall, the melt
    # dissolves into a widening ground pool. No generic native pillar is prepended.
    return {
        'poof': [pack('bb_impact_02', .85, .18, world=True, hide=['Glow', 'ImpactSphere']),
                 flip('dust_dir', .65, .32, world=True, n=3, scatter=.65, tone='smoke'),
                 flip('dust', .64, .65, world=True, tone='smoke', grow=.35)],
        'ash': [pack('bb_basic_fire_01', .55, .14, world=True, hide=['Core', 'Glow'],
                     params={'emission': 1., 'flame_density': .1, 'edge_hardness': 1., 'proximity_fade': False}),
                flip('bb_fire', .38, .16, world=True, n=3, scatter=.6, roll=False, erosion=.85),
                flip('flames', .40, .18, world=True, n=2, scatter=.55, roll=False, delay=.05),
                stones('collapse', n=10, size=.075, life=.8, spread=.65, height=.6, tone='smoke', world=True),
                # REVIEW_8-3 + R10 (REVIEW_9-8): a few thinning puffs on their own clocks —
                # and they now CLIMB (rise) through their whole life in simulation time
                # instead of growing in place, so the ash reads as rising smoke, not a low stain.
                flip('smoke', .4, .9, world=True, delay=.22, lift=.85, n=2,
                     scatter=1.0, delay_step=.18, tone='smoke', alpha=.5, grow=.45, erosion=.75,
                     rise=.55),
                flip('dust_dir', .42, .7, world=True, n=3, scatter=1.1, delay_step=.1,
                     delay=.28, lift=.35, tone='smoke', alpha=.55, erosion=.6, rise=.3),
                flip('dust', .5, .8, world=True, ground=True, tone='smoke', delay=.34, alpha=.5, grow=.35)],
        'shatter': [pack('bb_status_shatter', .9, .28, world=True, hide=['Glow']),
                    flip('bb_shatter', .65, .22, world=True),
                    stones('scatter', n=10, size=.13, life=.95, spread=.85, height=.5, world=True),
                    flip('shrapnel', .40, .55, world=True, n=4, scatter=1., delay=.10)],
        'melt': [pack('bb_ball_evil_01', .6, .14, world=True, hide=['Glow']),
                 flip('splash_up', .5, .2, world=True, grow=-.7),
                 flip('drops', .28, .4, world=True, n=4, scatter=1., delay=.06),
                 flip('splash_ring', .7, .95, world=True, ground=True, delay=.12, grow=.6),
                 flip('splash', .45, .8, world=True, ground=True, delay=.2, grow=.5)],
        'spark': [pack('bb_zap_lightning_01', .9, .20, world=True),
                  flip('elec_impact', .65, .20, world=True),
                  flip('elec_bolt', .38, .5, world=True, n=3, scatter=1., delay_step=.06)],
        'blood': [pack('bb_blank_claw', .85, .18, world=True),
                  flip('bb_claw', .65, .18, world=True),
                  flip('drops', .45, .5, world=True, n=4, scatter=1.),
                  flip('splash_ring', .7, .9, world=True, ground=True, delay=.1)],
        'crystal': [pack('bb_status_shatter', .85, .23, world=True),
                    stones('scatter', n=7, size=.13, life=.8, spread=.85, height=.45, world=True),
                    flip('spark_impact', .35, .5, world=True, n=3, scatter=1.)],
        'boss': [pack('bb_big_impact_01', 1.2, .26, world=True, hide=['Glow', 'ImpactSphere']),
                 stones('collapse', n=12, size=.16, life=1., spread=1., height=1., world=True),
                 flip('dust', .8, .9, world=True, n=3, scatter=.8, tone='smoke', delay=.1)],
    }


def beam_layers():
    """R9 beam BODY spine: the user's Binbun base-beam scene stretched source->target at its natural
    thickness (node scale 1 => 0.2 world core, 0.4 world end sphere), coloured by the carried element.
    The ribbon keeps only its pale core line; vfx._beam_body() drives beam_length per shot."""
    out = {}
    for el in HEAD_PACKS:
        out[el] = {'fx': 'bb_base_beam', 'radius': 2.242, 'width': 1.0, 'life': .22,
                   'params': {'edge_softness': .35, 'pulse_strength': .05}}
    return out


def chain_body():
    """R9 chain BODY spine: the zap scene's 6-unit cylinder maps onto the hop, its base splash parts
    hidden; the atlas 'bolt' card flows a->b so the transfer direction reads (TASK.md chain family)."""
    return {'body': {'fx': 'bb_zap_lightning_01', 'span': 6.0, 'life': .3,
                     'hide': ['ZapImpact', 'ZapSphere', 'ZapGlow'],
                     'params': {'edge_hardness': .9, 'emission': 1.2}},
            'flow': {'layer': 'flow', 'tex': 'bolt', 'size': .18, 'life': .3, 'n': 2, 'air': True}}


def statuses():
    import runpy
    from pathlib import Path
    return runpy.run_path(str(Path(__file__).with_name('status_recipes.py')))['recipes']()


def event_replacements():
    # Zoom-24 event floors (GLM r7-8): tower/rune moments >= 0.45, camp reward >= 0.55.
    loot = ['common', 'uncommon', 'rare', 'epic', 'legendary', 'mythic']
    ladder = []
    ground = []
    for i, tier in enumerate(loot):
        size = .30 + .05 * i
        ladder.append(pack('bb_loot_' + tier, size, .8, world=True, delay=.12 + .12 * i,
                           lift=.8 + .4 * i, hide=['Glow'],
                           params={'emission': 1.0, 'edge_hardness': 1.0}))
        ground.append(pack('bb_ground_loot_' + tier, .45 + .017 * i, .9, world=True,
                           ground=True, delay=.18 + .12 * i, hide=['Glow'],
                           params={'emission': 1.0, 'edge_hardness': 1.0}))
    return {
        'tower_build': [stones('settle', n=8, size=.16, spread=.8, height=1.1, el='physical'),
                         flip('dust_dir', .5, .55, n=4, scatter=1.6, ground=True),
                         flip('hit_star', .4, .16, lift=1.8)],
        'tower_sell': [stones('collapse', n=9, size=.14, spread=.8, height=1.2),
                       flip('dust', .55, .65, blend='mix', alpha=.6, ground=True, grow=-.4),
                       pack('bb_ground_loot_common', .45, .7, world=True, ground=True, hide=['Glow']),
                       pack('bb_ground_loot_uncommon', .5, .7, world=True, ground=True, hide=['Glow'])],
        # R10 (REVIEW_9-4): the aerial beats anchor at the REAL socket height (socket: true
        # uses the caller's socket_y — the true orbit position of this body), while the
        # magic_circle stays on the ground: the socket GATHERS energy, the ground answers.
        'rune_socket': [stones('socket', n=1, size=.14, spread=.2, height=1.4),
                        pack('bb_blank_charge', .42, .26, world=True, squash=.8, socket=True,
                             params={'edge_hardness': 1.0, 'emission': 1.2}),
                        flip('hit_star', .40, .16, socket=True, lift=.25),
                        flip('rune_ring', .34, .55, socket=True, spin=2.2, roll=False, grow=-.3),
                        flip('magic_circle', .5, .6, ground=True, grow=.3, spin=1.2, roll=False)],
        # And the unsocket DEPARTS from the same real anchor: the ring lifts off the socket
        # (rise) instead of hovering at an invented height.
        'rune_unsocket': [stones('unsocket', n=1, size=.14, spread=.2, height=1.4),
                          pack('bb_blank_swing', .4, .22, world=True, squash=.8, socket=True,
                               params={'edge_hardness': 1.0, 'emission': 1.15}),
                          flip('bb_swing', .38, .34, socket=True, lift=.3, grow=-.3),
                          flip('rune_ring', .3, .5, socket=True, rise=.9, spin=-2.0, roll=False, erosion=.8),
                          flip('hit_star', .3, .12, socket=True, lift=.35)],
        # Staged reward ceremony (REVIEW_7 r1 / GLM r5): white-green flash, then a
        # rising rarity ladder and ground pops, inside the green/white reward beat.
        'camp_cleared': [pack('bb_hit_02', .55, .3, world=True, colors={'primary_color': 'hot', 'secondary_color': 'body', 'tertiary_color': 'mid'}),
                         flip('spark_impact', .3, .38, n=5, scatter=2.0),
                         *ladder, *ground,
                         flip('bb_loot', .5, .65, lift=1.2, n=6, delay_step=.07),
                         flip('bb_loot_ground', .5, .55, ground=True, n=3,
                              scatter=1.1, delay_step=.12, delay=.35, grow=.4),
                         flip('splash_ring', .65, .65, ground=True, grow=.5)],
        # R10 (REVIEW_9-5): the portal no longer occludes the newborn model — the big
        # camera-facing ovals are gone. The portal swirl lies on the GROUND as the summoning
        # circle the model rises through, and the cast cuts open beside the model.
        'summon': [pack('bb_simple_portal', 1.1, .9, world=True, squash=.9,
                        hide=['Glow'],
                        params={'edge_hardness': 1.0, 'emission': 1.15}),
                   flip('bb_portal', .8, .7, world=True, ground=True, grow=.4, roll=False, alpha=.9),
                   flip('bb_cast', .4, .5, world=True, lift=.45, grow=.4, roll=False,
                        alpha=.75, n=2, scatter=.55, delay_step=.05),
                   flip('dust_dir', .2, .3, ground=True, n=2, scatter=.8)],
        # The dissolve closes the same ground circle (grow < 0) instead of pasting cards
        # over the model.
        'unsummon': [flip('bb_portal', .8, .45, world=True, ground=True, erosion=.9, roll=False, grow=-.4),
                     flip('bb_charge', .4, .45, world=True, lift=.5, erosion=.7, grow=-.35),
                     flip('dust_dir', .25, .35, ground=True, n=3, scatter=.9)],
        # R11 (REVIEW_10-4): the heal is ONE clear repair sign on the ally — a bigger gold
        # star pop plus a taller rising spark column, so restoration reads inside the true
        # support radius at the opening zoom (still target-capped, no invented radius art).
        'support_heal': [flip('hit_star', .42, .2, lift=.32),
                         flip('spark_impact', .26, .55, n=3, scatter=.5, rise=.6)],
        'punch': [flip('hit_star', .17, .12), flip('bb_impact_a', .33, .27)],
        'golem_hurt': [flip('shrapnel', .18, .3, n=3, scatter=.8)],
        'camp_collapse': [stones('collapse', n=9, size=.12, spread=1.0, height=.8), flip('dust', .45, .8, n=3, scatter=1.3, tone='smoke')],
        # GLM r8-5: the castle breach moment gets a real pack hit + dust, not only stones.
        'castle_leak': [pack('bb_impact_02', .6, .22, world=True, hide=['Glow', 'ImpactSphere'],
                             params={'edge_hardness': 1.0, 'emission': 1.2}),
                        flip('bb_impact_b', .5, .3, world=True),
                        flip('dust_dir', .4, .5, world=True, n=3, scatter=.9, tone='smoke'),
                        stones('scatter', n=5, size=.12, spread=.5, height=.4)],
        'castle_hit': [flip('hit_star', .4, .14), flip('bb_impact_a', .55, .35)],
        'spawn': [flip('dust_dir', .4, .35, n=3, scatter=.8)],
        'boss_spawn': [stones('settle', n=6, size=.12, spread=.8, height=.8), flip('bb_impact_b', .7, .45)],
        'field_fire_trail': [flip('flames', .3, .65, n=3, scatter=1.0, lift=.5)],
        'field_fire_field': [flip('flames', .3, .65, n=3, scatter=1.0, lift=.5)],
        'field_lava_pool': [flip('splash_up', .35, .6, n=2, scatter=.8)],
        'field_crater': [stones('scatter', n=7, size=.1, spread=.6, height=.3), flip('cracks', .7, .7, ground=True)],
    }


def events():
    """Every event has one authoritative composition, without historical overrides."""
    return dict(event_replacements(), **{
        'support_cast': [dict(layer='decal', shape='area_edge', size=1.0,
                              radius=True, life=.55, color='body', blend='mix', alpha=.8),
                         dict(layer='area_surface', tex='rune_ring', flow=0, life=.55),
                         flip('bb_swing', .25, .32, lift=.8, world=True)],
        'support_suppressed': [flip('bb_shatter', .23, .28),
                               flip('elec_bolt', .16, .35, n=2, scatter=.6)],
        'trap_set': [flip('rune_ring', .4, .45, ground=True, grow=.3)],
        'trap_fire': [flip('hit_star', .22, .12),
                      flip('hit_spike', .38, .36, n=3, scatter=.6)],
        # Nova cast spine (GLM r4): the cast burst around the tower plus a true-range
        # rune circle on the ground; the procedural mot ring is gone.
        'cast_ring': [pack('bb_fire_cast_01', .8, .5, world=True, squash=.75,
                           params={'edge_hardness': 1.0, 'emission': 1.2}),
                      dict(layer='decal', shape='area_edge', size=1.0,
                           radius=True, life=.5, color='body', blend='mix', alpha=.7),
                      dict(layer='flip', tex='magic_circle', size=1.0, radius=True,
                           ground=True, life=.8, grow=.35, spin=-1.4, roll=False,
                           hdr=1.0, tone='duo', blend='mix', ink=0.0, erosion=.7)],
        # Charge-up: a short pre-play of the cast scene at the muzzle (<= .22 s).
        'charge': [pack('bb_blank_charge', .5, .18, squash=.8,
                        params={'edge_hardness': 1.0, 'emission': 1.2})],
        'death_wave': [dict(layer='area_surface', tex='splash', flow=3, life=.6),
                        dict(layer='decal', shape='area_edge', size=1.0,
                             life=.6, color='body', blend='mix', alpha=.7)],
        'steam': [flip('smoke', .26, .65, n=3, scatter=.5,
                       lift=.7, tone='smoke', alpha=.6)],
        'field_ash': [flip('smoke', .24, .75, n=3, scatter=1.1,
                           lift=.8, tone='smoke', alpha=.65)],
        'field_ash_crown': [flip('smoke', .25, .8, n=4, scatter=1.5,
                                 lift=.8, tone='smoke', alpha=.65)],
        'tornado': [flip('bb_swing', .48, .6, n=3, lift=1.2,
                         scatter=.4, delay_step=.07),
                    flip('dust_dir', .32, .65, ground=True, n=3, scatter=1.0)],
        'route_gather': [dict(layer='flow', tex='bb_swing', size=.22, life=.34, n=3)],
        'route_stream': [dict(layer='flow', tex='hit_arrow', size=.20, life=.30, n=3)],
        'field_route_current': [flip('splash_ring', .5, .55, ground=True,
                                     spin=-1.0, grow=.3)],
    })
