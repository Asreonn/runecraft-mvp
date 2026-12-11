"""Pure per-type spawn stats; runtime world-unit conversion stays in Godot."""
from copy import deepcopy

BEHAVIOR_KEYS = ("on_death_children", "summon", "on_death_zone", "tower_aura",
                 "tower_pulse", "on_first_hit", "on_death_portal")


def scale_axis(base, cfg, camp, wave, map_idx, additive=False):
    value = float(cfg.get('base', base))
    c, w = float(cfg.get('camp', 0)) * camp, float(cfg.get('wave', 0)) * wave
    if cfg.get('mode', 'add' if additive else 'multiply') == 'add':
        value += c + w
    else:
        value *= max(0, 1 + c) * max(0, 1 + w)
    value *= max(0, float(cfg.get('map', 1))) ** map_idx
    return min(max(0, float(cfg.get('cap', float('inf')))), max(max(0, float(cfg.get('min', 0))), value))


def scaled_stats(t, hp_base, spec=None, wave=1, map_index=1):
    waves = (spec or {}).get('waves', {})
    enabled = waves.get('per_type_scaling', False) or waves.get('scaling_mode') == 'per_type' or t.get('scaling_mode') == 'per_type'
    scaling = t.get('scaling', {})
    per_camp = max(1, int(waves.get('waves_per_camp', 5)))
    camp, within = divmod(max(0, wave - 1), per_camp)
    map_idx = max(0, map_index - 1)
    out = dict(hp=hp_base * t['hp'], speed=t['speed'], armor=min(1, max(0, t['armor'])),
               control_resist=min(1, max(0, t.get('control_resist', 0))),
               aura=deepcopy(t.get('aura', {})), support=deepcopy(t.get('support', {})),
               speed_cap=3.5, armor_cap=1.0, control_resist_cap=1.0)
    out.update({key: deepcopy(t[key]) for key in BEHAVIOR_KEYS if key in t})
    out['shield'] = out['hp'] * t.get('shield', 0)
    if not enabled:
        return out
    for axis in ('hp', 'speed', 'armor', 'control_resist', 'shield'):
        cfg = scaling.get(axis, {})
        out[axis] = scale_axis(out[axis], cfg, camp, within, map_idx, axis in ('armor', 'control_resist'))
        if axis in ('speed', 'armor', 'control_resist'):
            limit = cfg.get('cap', t.get(axis + '_cap', 3.5 if axis == 'speed' else .95))
            if axis != 'speed':
                limit = min(.95, max(0, limit))
            out[axis + '_cap'] = limit
            out[axis] = min(out[axis], limit)
    for family in ('aura', 'support') + BEHAVIOR_KEYS:
        for parameter, cfg in scaling.get(family, scaling.get('special', {}).get(family, {})).items():
            if isinstance(out.get(family, {}).get(parameter), (float, int)):
                out[family][parameter] = scale_axis(out[family][parameter], cfg, camp, within, map_idx)
    return out
