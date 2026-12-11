"""Ally-only support pulses matching scripts/enemy_support.gd.

World.step ages st entries; runtime geometry uses world_pos/2, reference uses x.
Support never changes base armor/resistance. Effective traits take the strongest
active armor_up/control_resist_up field, while ordinary status ticking expires it.
"""
from __future__ import annotations


def heal_suppression(ally, now=None):
    suppression = 0.0
    for key, status in ally.st.items():
        kind = key[0] if isinstance(key, tuple) else key.split('|', 1)[0]
        if kind not in ('poison', 'burn', 'bleed', 'imprint') or status.get('left', 0) <= 0:
            continue
        op = status.get('op')
        params = op.get('params', {}) if isinstance(op, dict) else getattr(op, 'params', {})
        suppression = max(suppression, status.get("support_params", {}).get("heal_supp", params.get("heal_supp", 0.0)))
    if now is not None:
        body = getattr(ally, "body_heal_cut", {})
        if body.get("until", -1) > now:
            suppression = max(suppression, body.get("pct", 0.0))
    suppression = max(suppression, getattr(ally, "sup_heal", 0.0))
    return min(1.0, max(0.0, suppression))


def step(source, allies, now, dt=0.0, stats=None):
    cfg = getattr(source, 'support', {})
    if not source.alive or source.leaked or not cfg:
        return 0
    period = float(cfg.get('period', 0))
    if period <= 0:
        return 0
    next_at = getattr(source, 'support_next_at', -1.0)
    if next_at < 0:
        source.support_next_at = now + period
        return 0
    if now < source.frozen_until or now < source.stun_until:
        return 0
    if now + 1e-9 < next_at:
        return 0
    source.support_next_at = next_at + period
    if source.support_next_at <= now:
        source.support_next_at = now + period
    return pulse(source, allies, now, stats)


def pulse(source, allies, now, stats=None):
    if not source.alive or source.leaked or now < source.frozen_until or now < source.stun_until:
        return 0
    if stats is None:
        stats = {}
    stats['support.casts'] = stats.get('support.casts', 0) + 1
    cfg = source.support
    radius = max(0.0, cfg.get('radius', 0))
    affected = 0
    for ally in allies:
        if ally is source or not ally.alive or ally.leaked:
            continue
        if (source.x - ally.x) ** 2 > radius ** 2 + 1e-9:
            continue
        affected += 1
        heal = max(0.0, cfg.get('heal_flat', 0)) + ally.max_hp * max(0.0, cfg.get('heal_fraction', 0))
        missing = max(0.0, ally.max_hp - ally.hp)
        actual = min(missing, heal * (1 - heal_suppression(ally, now)))
        ally.hp += actual
        stats['support.healed'] = stats.get('support.healed', 0) + actual
        stats['support.heal_suppressed'] = stats.get('support.heal_suppressed', 0) + min(missing, heal) - actual
        shorten = min(1.0, max(0.0, cfg.get('status_shorten', 0)))
        if shorten > 0:
            for key, status in ally.st.items():
                if key[0] != 'support_buff' and 'left' in status:
                    status['left'] = max(0.0, status['left']) * (1 - shorten)
                if key[0] != 'support_buff' and 'stack_left' in status:   # E1: stacking DoTs expire by their stack timers
                    status['stack_left'] = [max(0.0, x) * (1 - shorten) for x in status['stack_left']]
            ally.frozen_until = now + max(0.0, ally.frozen_until - now) * (1 - shorten)
            ally.stun_until = now + max(0.0, ally.stun_until - now) * (1 - shorten)
        duration = max(0.0, cfg.get('buff_duration', 0))
        if duration > 0:
            ally.st[('support_buff', str(source.id))] = {
                'left': duration,
                'armor_up': max(0.0, cfg.get('armor_up', 0)),
                'control_resist_up': max(0.0, cfg.get('control_resist_up', 0)),
            }
    stats['support.affected'] = stats.get('support.affected', 0) + affected
    return affected
