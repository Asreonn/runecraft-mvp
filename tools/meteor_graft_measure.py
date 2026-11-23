#!/usr/bin/env python3
"""Bounded M07 measurements using existing craft_value_ab and balance_metrics actors."""
import argparse
from balance_combat import run_probe


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out', required=True)
    a = p.parse_args()
    recipes = {
        'electric_alone': 'electric3',
        'chain_meteor': 'electric3{chain:[meteor3:meteor_strike]}',
        'chain_volcano': 'electric3{chain:[volcano3:lava_blob]}',
        'chain_golem': 'electric3{chain:[golem3:golem_punch]}',
        'burn_meteor': 'fire3{burn:[meteor3:meteor_strike]}',
        'fragments_fire': 'meteor3{meteor_fragments:[fire3:burn]}',
    }
    cases = [dict(id=k, recipes=[v], repeat=False, map_index=1, wave=15,
                  mana_budget=12000, stone_budget=300, max_towers=1, max_waves=1,
                  duration_s=45) for k, v in recipes.items()]
    craft = run_probe('tools/craft_value_ab.gd', dict(cases=cases, metadata={
        'scope': 'M07 paired version comparison; identical paid recipes and wallets',
        'limits': ['Six authored builds, one tower, W15/M1, 45s censor; not campaign balance acceptance']}),
        a.out, 'craft', timeout=240)
    metrics = run_probe('tools/balance_metrics.gd', dict(seconds=12, cases=[
        dict(rune=r, grade=3, tower_class='sharpshooter', wave=15, map_index=1,
             kind='normal', formation=f) for r in ['electric', 'meteor', 'golem']
        for f in ['single', 'crowd']], metadata={'scope': 'Unchanged base rune control group'}),
        a.out, 'metrics', timeout=240)
    print('MEASURE_OK', len(craft['rows']), len(metrics['rows']))


if __name__ == '__main__':
    main()
