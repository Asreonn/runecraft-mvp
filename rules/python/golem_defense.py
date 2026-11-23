"""Summon durability and incoming contacts, shared-spec twin of golem_defense.gd.

The reference is one-dimensional and has no runtime pace layer; contact geometry
uses x distance. Optional wave/map arguments exercise the same authored HP curves.
"""
from enemy_scaling import scaled_stats


def hp_scale(spec, wave=1, map_index=1):
    waves = spec['waves']
    wave = max(1, wave)
    curve = waves.get('hp_curve', {})
    growth = waves.get('hp_growth', 1.22) ** (wave - 1)
    if curve.get('mode') == 'power':
        growth = (1 + (wave - 1) / curve['k']) ** curve['power']
    elif curve.get('mode') == 'table' and curve.get('mult'):
        growth *= curve['mult'][min(wave, len(curve['mult'])) - 1]
    maps = curve.get('map_mult', [])
    if 1 <= map_index <= len(maps):
        growth *= maps[map_index - 1]
    base = waves['hp_base'] * growth * (waves.get('initial_hp_mult', 1) if wave == 1 else 1)
    normal = spec['enemies']['normal']
    first = scaled_stats(normal, waves['hp_base'] * waves.get('initial_hp_mult', 1), spec, 1, 1)['hp']
    return scaled_stats(normal, base, spec, wave, map_index)['hp'] / max(.001, first)


def start(world, state, params, ops):
    state.update(max_hp=params['hp'] * world.summon_hp_scale,
                 hp=params['hp'] * world.summon_hp_scale,
                 incoming=[o for o in ops if o.family == 'ModifyIncomingDamage'],
                 born=world.t, alive=True)
    world.stats['golem.spawn'] = world.stats.get('golem.spawn', 0) + 1


def step(world, state, dt, tower, power=1.0):
    from sim import Ctx, BUD, SPEC
    reduction = max([0.0] + [o.params['pct'] for o in state['incoming']])
    reactions = [child for o in state['incoming'] for child in o.slots.get('defense', [])]
    ward = state.get('guard', {})
    if ward.get('until', -1.0) > world.t:
        reduction = max(reduction, ward['pct'])
        reactions.extend(ward.get('reactions', []))
    reduction = min(1.0, reduction)
    radius = SPEC['summon_defense']['contact_radius_tiles']
    contacts = [e for e in world.alive() if abs(e.x - state['x']) <= radius]
    for e in contacts:
        if not e.alive or e.leaked or world.t < max(e.frozen_until, e.stun_until):
            continue
        dps = e.contact_dps
        if dps is None:
            dps = SPEC['enemies'].get(e.kind, {}).get('contact_dps', 0) * world.summon_hp_scale
        raw = dps * dt
        amount = min(state['hp'], max(0, raw * (1 - reduction)))
        if amount <= 0:
            continue
        state['hp'] = max(0, state['hp'] - amount)
        for key, value in [('golem.incoming', amount), ('golem.prevented', raw * reduction), ('golem.damaged', 1)]:
            world.stats[key] = world.stats.get(key, 0) + value
        if reactions:
            world.run_event(reactions, e, e.x, Ctx(0, {'left': BUD.get('applications_per_root_event', 1000000000)},
                                                  tower=tower, power=power, tag='golem_damaged'), carrier='defense')
        if state['hp'] <= 0:
            state['alive'] = False
            world.stats['golem.death'] = world.stats.get('golem.death', 0) + 1
            break
    return state['alive']


def ended(world, state):
    state['alive'] = False
    world.stats['golem.ended'] = world.stats.get('golem.ended', 0) + 1
    world.stats['golem.lifetime'] = world.stats.get('golem.lifetime', 0) + world.t - state['born']
