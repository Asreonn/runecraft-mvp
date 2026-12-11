"""Summon durability and incoming contacts, shared-spec twin of golem_defense.gd.

The reference is one-dimensional and has no runtime pace layer; contact geometry
uses x distance. Optional wave/map arguments exercise the same authored HP curves.
"""
from enemy_scaling import scaled_stats
import summon_decay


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


def start(world, state, params, ops, intercept_reactions=()):
    from sim import SPEC
    import v3_mods
    hp = params['hp'] * world.summon_hp_scale * v3_mods.golem_hp_mult(world)
    state.update(max_hp=hp,
                 hp=hp,
                 incoming=[o for o in ops if o.family == 'ModifyIncomingDamage'],
                 intercept_reactions=list(intercept_reactions), reaction_until={},
                 born=world.t, alive=True)
    summon_decay.start(state, SPEC, params['life'])
    world.stats['golem.spawn'] = world.stats.get('golem.spawn', 0) + 1


def decay(world, state, dt):
    was_alive = state['alive']
    alive = summon_decay.step(state, dt)
    if was_alive and not alive:
        world.stats['golem.death'] = world.stats.get('golem.death', 0) + 1
    return alive


def step(world, state, dt, tower, power=1.0):
    from sim import Ctx, BUD, SPEC
    reduction = max([0.0] + [o.params['pct'] for o in state['incoming']])
    reactions = [child for o in state['incoming'] for child in o.slots.get('defense', [])]
    reactions.extend(state.get('intercept_reactions', []))
    ward = state.get('guard', {})
    if ward.get('until', -1.0) > world.t:
        reduction = max(reduction, ward['pct'])
        reactions.extend(ward.get('reactions', []))
    reduction = min(1.0, reduction)
    radius = SPEC['summon_defense']['contact_radius_tiles']
    contacts = [e for e in world.alive() if abs(e.x - state['x']) <= radius]
    active_ids = {e.id for e in world.alive()}
    for eid in list(state.get('reaction_until', {})):
        if eid not in active_ids or state['reaction_until'][eid] <= world.t:
            state['reaction_until'].pop(eid, None)
    contact_window = max(0.01, float(SPEC['summon_defense'].get('contact_window_s', 1.0)))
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
        react(world, state, e, tower, power, reactions, contact_window)
        if state['hp'] <= 0:
            state['alive'] = False
            world.stats['golem.death'] = world.stats.get('golem.death', 0) + 1
            break
    return state['alive']

def react(world, state, enemy, tower, power, reactions, window=None):
    from sim import Ctx, BUD, SPEC
    if not reactions:
        return
    if world.t + 1e-9 < state.get('reaction_until', {}).get(enemy.id, -1.0):
        world.stats['golem.defense_rate_limited'] = world.stats.get('golem.defense_rate_limited', 0) + 1
        return
    if window is None:
        window = max(.01, float(SPEC['summon_defense'].get('contact_window_s', 1.0)))
    state.setdefault('reaction_until', {})[enemy.id] = world.t + window
    world.run_event(reactions, enemy, state['x'], Ctx(0, {'left': BUD.get('applications_per_root_event', 1000000000)},
                    tower=tower, power=power, tag='golem_damaged', golem_damaged=True), carrier='defense')


def ended(world, state):
    state['alive'] = False
    state.get('reaction_until', {}).clear()
    world.stats['golem.ended'] = world.stats.get('golem.ended', 0) + 1
    world.stats['golem.lifetime'] = world.stats.get('golem.lifetime', 0) + world.t - state['born']
