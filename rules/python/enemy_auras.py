"""Tile-bucket aura queries; 1D continuous positions are the reference contract."""
from math import floor


def update_auras(enemies):
    buckets, sources = {}, []
    for e in enemies:
        e.haste = 0.0
        if not getattr(e, 'alive', True) or getattr(e, 'leaked', False):
            continue
        if getattr(e, 'aura', None):
            sources.append(e)
        if getattr(e, 'kind', '') not in ('mage', 'boss'):
            x = getattr(e, 'x', 0.0)
            buckets.setdefault(floor(x), []).append((e, x))
    for source in sources:
        if source.aura.get('type', 'haste') != 'haste':
            continue
        radius = max(0.0, float(source.aura.get('radius', 3.0)))
        haste = max(0.0, float(source.aura.get('haste', .10)))
        x = getattr(source, 'x', 0.0)
        for key in range(floor(x - radius), floor(x + radius) + 1):
            for ally, ax in buckets.get(key, ()):
                if ally is not source and abs(x - ax) <= radius + 1e-9:
                    ally.haste = max(ally.haste, haste)


def on_mage_death(_dead_mage, enemies):
    update_auras(enemies)
