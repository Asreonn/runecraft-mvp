"""Author functional VFX from the user's packs, one definition per composition.

Run with python3 -I tools/vfx_packs/author_from_packs.py. Gameplay data, palettes,
quality and budgets remain owned by data/vfx_styles_v1.json. No historical fixes
or repeated emitter-rate multiplications run after this authoring step.

Round 10 (REVIEW_9): socket-anchored rune beats, ground summon portal, burst
fire/electric recomposition, dimmer wakes on fire/physical/lava, stronger heal
accents; dead empty family keys dropped.
"""
import json
from pathlib import Path
import runpy

ROOT = Path(__file__).resolve().parents[2]
PATH = ROOT / 'data/vfx_styles_v1.json'
ACTION = runpy.run_path(str(ROOT / 'tools/vfx_packs/action_recipes.py'))
AREA = runpy.run_path(str(ROOT / 'tools/vfx_packs/area_recipes.py'))


def author():
    data = json.loads(PATH.read_text())
    for element, layers in ACTION['element_layers']().items():
        if element in data['elements']:
            data['elements'][element].update(layers)
    # R9 chain body spine (REVIEW_8-5): the zap scene maps onto the hop, the atlas bolt
    # card flows a->b; the ribbon keeps its strands/forks as the core. The same def is
    # every element's fallback (link() borrows electric's chain when it has none).
    data['elements']['electric']['chain'].update(
        {'forks': 1, 'contact': [
            dict(layer='flip', tex='elec_impact', size=.25, life=.22,
                 tone='duo', blend='mix', ink=0, erosion=.65, hdr=1.0)],
         **ACTION['chain_body']()})
    # GLM r8-6: wind's push gets the direction-reading pack spine water already has.
    data['elements']['wind']['push'] = [
        dict(layer='flow', tex='dust_dir', size=.26, life=.34, n=3),
        dict(layer='flip', tex='hit_slash', size=.35, life=.2, tone='duo',
             blend='mix', ink=0, erosion=.65, hdr=1.0)]
    data['families'] = ACTION['families']()
    data['deaths'] = ACTION['deaths']()
    data['events'] = ACTION['events']()
    # R10 (REVIEW_9-6): on fire/physical/lava flights the short glowing wake out-shouted
    # the native head silhouette — dimmer/smaller wake motes let the vendor head (sphere /
    # javelin / molten core) read at zoom 24. Rates stay authored so short flights still
    # leave a real trail (test_vfx_system wake check); presentation only, the trail
    # contract (length >= 0.8, bounded) is unchanged and still tested.
    WAKE_TUNE = {
        'fire': {'per_s': 8.0, 'hdr': 1.0},
        'physical': {'per_s': 8.0, 'alpha': 0.35, 'size': 0.07},
        'lava': {'per_s': 8.0, 'hdr': 0.95},
    }
    for el, tune in WAKE_TUNE.items():
        wake = data['elements'].get(el, {}).get('wake')
        if isinstance(wake, dict):
            wake.update(tune)
    for status, layers in ACTION['statuses']().items():
        data['statuses'][status].pop('loop', None)
        data['statuses'][status].pop('cue', None)
        data['statuses'][status].update(layers)
    areas = AREA['recipes']()
    for element, layers in areas.items():
        if element in data['elements']:
            data['elements'][element]['area'] = layers
    data['doc'] = ('Pack VFX: Binbun silhouettes and Vefects/TinyLantern flipbooks. '
                   'Round 12 (REVIEW_11: native status cut surfaces removed, mixed tick identity and simulation clock, raised area geometry): area interiors are opaque '
                   'toon surfaces with an opening disk flash, a thick two-tone edge and light '
                   'hexagram + pillar; persistent fields get real chevrons, a standing vortex '
                   'eye and full hot lava channels; status loops shrink to compact rising '
                   'silhouettes (the shared skin overlay owns the body); the DoT tick is a '
                   'body-wide hot flash bound to its status. Source: tools/vfx_packs/author_from_packs.py.')
    # Retired AN10 doc rule (GLM r7-9): the zoom-24 contract replaced body+0.03.
    data.get('budget', {}).pop('target_extent_scale', None)
    data.get('budget', {}).pop('doc_target_extent_scale', None)
    # Wind is mint again (GLM r7-7): saturated body/mid instead of pale sage.
    wind = data['elements'].get('wind', {}).get('palette')
    if isinstance(wind, dict):
        wind['mid'] = '#9BEFC9'
        wind['body'] = '#3FBF7F'
    PATH.write_text(json.dumps(data, indent=1, ensure_ascii=False) + '\n')
    print('authored', len(areas), 'areas;', len(data['events']), 'events; round 12')


if __name__ == '__main__':
    author()
